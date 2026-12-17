extends SceneTree
## Offline bake: packs Vinish.Dev rigged people (CC BY 4.0) into single-surface skinned
## scenes with a 1024x1088 atlas, vertex-colour tint groups and bakes shared animation clips.
## Run: Godot --headless --path . -s .work/bake_citizens.gd

const NAMES := ["business-man", "business-woman", "casual-man", "casual-woman", "construction-worker", "doctor", "runner-woman", "soldier"]
const OUT_DIR := "res://assets/people/packed/"
const ANIM_OUT := "res://scripts/citizens_anim.gd"
const ATLAS_W := 1024
const ATLAS_H := 1088
const FACE_W := 1024
const FACE_H := 512
const CELL := 256
const PAD := 4
const TINT_NORM := 0.9
const FRAMES := {"walk": 24, "idle": 16, "run": 16}
const BONES := ["Hips", "Spine", "Chest", "Neck", "Head", "UpperArm_L", "LowerArm_L", "Hand_L", "UpperArm_R", "LowerArm_R", "Hand_R", "UpperLeg_L", "LowerLeg_L", "Foot_L", "UpperLeg_R", "LowerLeg_R", "Foot_R"]

# material resource_name -> tint group (0 fixed, 1 top, 2 bottom, 3 accent a, 4 accent b, 5 hair)
const GROUPS := {
	"Suit_Charcoal": 1, "Shirt_White": 3, "Tie_Burgundy": 4, "Hair_Brown": 5,
	"Suit_Navy": 1, "Tights": 2, "Hair_Black": 5,
	"Tee_Navy": 1, "Denim": 2,
	"Knit_Mustard": 1, "Denim_Dark": 2, "Leather_Tan": 4, "Hair_Auburn": 5,
	"Shirt_Grey": 1, "Cargo_Khaki": 2,
	"Scrubs_Teal": 1, "Hair_Dark_Brown": 5,
	"Tee_Coral": 1, "Leggings_Black": 2, "Sneaker_Grey": 4, "Hair_Blonde": 5,
	"Olive_Drab": 0, "Camo": 0, "Helmet_Olive": 0,
}

func _srgb_lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var rot_ref := {}
	var hips := {}
	var models := {}
	for n in NAMES:
		var info := bake_model(n, rot_ref, hips)
		models[n] = info
		print("baked ", n, " -> ", info)
	write_anim(rot_ref, hips, models)
	print("DONE")
	quit()

func bake_model(n: String, rot_ref: Dictionary, hips_out: Dictionary) -> Dictionary:
	var scene: PackedScene = load("res://assets/people/vinish/" + n + ".glb")
	var inst: Node3D = scene.instantiate()
	var src_skel: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	var src_mi: MeshInstance3D = inst.find_children("*", "MeshInstance3D", true, false)[0]
	var ap: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
	var mesh: ArrayMesh = src_mi.mesh
	# --- validate bones
	assert(src_skel.get_bone_count() == BONES.size())
	for i in BONES.size():
		assert(src_skel.get_bone_name(i) == BONES[i], "bone mismatch " + src_skel.get_bone_name(i))
	# --- extract animation clips (rotations shared, hips positions per model)
	for clip in ["walk", "idle", "run"]:
		var anim: Animation = ap.get_animation({"walk": "Walk", "idle": "Idle", "run": "Run"}[clip])
		var nf: int = FRAMES[clip]
		var length: float = anim.length
		var order := {}
		for t in anim.get_track_count():
			var path := str(anim.track_get_path(t))
			var bone_name := path.get_slice(":", 1)
			order[bone_name] = t
		var rots := PackedVector4Array()
		rots.resize(BONES.size() * nf)
		for b in BONES.size():
			var bn: String = BONES[b]
			for f in nf:
				var time := length * f / nf
				var q := Quaternion.IDENTITY
				if order.has(bn):
					var t: int = order[bn]
					if anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
						q = anim.rotation_track_interpolate(t, time)
				rots[b * nf + f] = Vector4(q.x, q.y, q.z, q.w)
		if not rot_ref.has(clip):
			rot_ref[clip] = rots
		else:
			var ref: PackedVector4Array = rot_ref[clip]
			var md := 0.0
			for i in rots.size():
				md = maxf(md, absf(rots[i].dot(ref[i])) - 1.0)
			if md > 1e-4:
				# keep per-model override
				rot_ref[clip + ":" + n] = rots
				print("  NOTE ", n, " clip ", clip, " differs by ", md)
		# hips positions
		var hp := PackedVector3Array()
		hp.resize(nf)
		var ht: int = -1
		for t in anim.get_track_count():
			if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and str(anim.track_get_path(t)).ends_with(":Hips"):
				ht = t
		for f in nf:
			var time := length * f / nf
			hp[f] = anim.position_track_interpolate(ht, time) if ht >= 0 else Vector3(0, src_skel.get_bone_rest(0).origin.y, 0)
		if not hips_out.has(n):
			hips_out[n] = {}
		hips_out[n][clip] = hp
	# --- natural stride from Walk clip
	var stride_walk := measure_stride(src_skel, ap.get_animation("Walk"))
	var stride_run := measure_stride(src_skel, ap.get_animation("Run"))
	# --- atlas
	var atlas := Image.create_empty(ATLAS_W, ATLAS_H, false, Image.FORMAT_RGB8)
	atlas.fill(Color(1, 1, 1))
	var white_uv := Vector2(0.02, 0.02) # overwritten below by a white patch; we place a 8px white square at reserved corner
	# reserve nothing: put a white 8x8 patch at face-block corner (0,0) is face; use separate patch at (1016, 512)? put at bottom-right corner outside cells
	# cells are 3 cols x 2 rows at y=512: x 0..792, y 512..1040. Reserve patch at (1016, 1080) 8x8.
	atlas.fill_rect(Rect2i(1012, 1076, 12, 12), Color(1, 1, 1))
	white_uv = Vector2((1012 + 6.0) / ATLAS_W, (1076 + 6.0) / ATLAS_H)
	var cell_rects := []
	for ci in 6:
		cell_rects.append(Rect2i((ci % 3) * (CELL + 2 * PAD), FACE_H + (ci / 3) * (CELL + 2 * PAD), CELL, CELL))
	var defaults := {}
	var comb_verts := PackedVector3Array()
	var comb_normals := PackedVector3Array()
	var comb_uvs := PackedVector2Array()
	var comb_colors := PackedColorArray()
	var comb_bones := PackedInt32Array()
	var comb_weights := PackedFloat32Array()
	var comb_indices := PackedInt32Array()
	var next_cell := 0
	var face_done := false
	var tint_mean := {}
	for s in mesh.get_surface_count():
		var mat: StandardMaterial3D = mesh.surface_get_material(s)
		var mname: String = mat.resource_name
		var group: int = GROUPS.get(mname, 0)
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uvs = arrays[Mesh.ARRAY_TEX_UV]
		var bones = arrays[Mesh.ARRAY_BONES]
		var weights = arrays[Mesh.ARRAY_WEIGHTS]
		var indices = arrays[Mesh.ARRAY_INDEX]
		var tex: Texture2D = mat.albedo_texture
		var n_verts := verts.size()
		var base := comb_verts.size()
		var col := mat.albedo_color
		var uv_map := {"kind": "const", "uv": white_uv}
		if tex != null:
			var img: Image = tex.get_image()
			img.convert(Image.FORMAT_RGB8)
			var is_face: bool = (mname.begins_with("Face")) or (img.get_width() == FACE_W and img.get_height() == FACE_H)
			if is_face and not face_done:
				face_done = true
				img.resize(FACE_W, FACE_H, Image.INTERPOLATE_LANCZOS)
				atlas.blit_rect(img, Rect2i(0, 0, FACE_W, FACE_H), Vector2i(0, 0))
				# inset UV by half texel so bilinear doesn't sample outside face block
				uv_map = {"kind": "face"}
			else:
				assert(next_cell < 6, "out of atlas cells in " + n)
				var cell: Rect2i = cell_rects[next_cell]
				next_cell += 1
				# resize to CELL x CELL (all garment textures are square 256/512)
				var src := img
				if src.get_width() != CELL or src.get_height() != CELL:
					src.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS)
				# padded cell with wrap-around borders
				var padded := Image.create_empty(CELL + 2 * PAD, CELL + 2 * PAD, false, Image.FORMAT_RGB8)
				padded.blit_rect(src, Rect2i(0, 0, CELL, CELL), Vector2i(PAD, PAD))
				for e in PAD:
					var t := e + 1
					# copy wrapped rows/cols into padding
					padded.blit_rect(src, Rect2i(0, CELL - t, CELL, 1), Vector2i(PAD, PAD - t))
					padded.blit_rect(src, Rect2i(0, t - 1, CELL, 1), Vector2i(PAD, PAD + CELL + (PAD - t)))
					padded.blit_rect(src, Rect2i(CELL - t, 0, 1, CELL), Vector2i(PAD - t, PAD))
					padded.blit_rect(src, Rect2i(t - 1, 0, 1, CELL), Vector2i(PAD + CELL + (PAD - t), PAD))
				# corners
				for cy in PAD:
					for cx in PAD:
						padded.set_pixel(cx, cy, src.get_pixel(CELL - PAD + cx, CELL - PAD + cy))
						padded.set_pixel(PAD + CELL + cx, cy, src.get_pixel(cx, CELL - PAD + cy))
						padded.set_pixel(cx, PAD + CELL + cy, src.get_pixel(CELL - PAD + cx, cy))
						padded.set_pixel(PAD + CELL + cx, PAD + CELL + cy, src.get_pixel(cx, cy))
				if group == 0:
					atlas.blit_rect(padded, Rect2i(0, 0, padded.get_width(), padded.get_height()), cell.position)
					uv_map = {"kind": "cell", "cell": cell, "group": 0}
				else:
					# neutralise: detail = TINT_NORM * lum / mean_lum
					var mean_l := 0.0
					for y in CELL:
						for x in CELL:
							mean_l += _srgb_lum(src.get_pixel(x, y))
					mean_l /= float(CELL * CELL)
					mean_l = maxf(mean_l, 0.02)
					var det := Image.create_empty(CELL, CELL, false, Image.FORMAT_RGB8)
					for y in CELL:
						for x in CELL:
							var l := _srgb_lum(src.get_pixel(x, y))
							var d := clampf(TINT_NORM * l / mean_l, 0.0, 1.0)
							det.set_pixel(x, y, Color(d, d, d))
					# rebuild padded from detail image
					var pad2 := Image.create_empty(CELL + 2 * PAD, CELL + 2 * PAD, false, Image.FORMAT_RGB8)
					pad2.blit_rect(det, Rect2i(0, 0, CELL, CELL), Vector2i(PAD, PAD))
					for e in PAD:
						var t := e + 1
						pad2.blit_rect(det, Rect2i(0, CELL - t, CELL, 1), Vector2i(PAD, PAD - t))
						pad2.blit_rect(det, Rect2i(0, t - 1, CELL, 1), Vector2i(PAD, PAD + CELL + (PAD - t)))
						pad2.blit_rect(det, Rect2i(CELL - t, 0, 1, CELL), Vector2i(PAD - t, PAD))
						pad2.blit_rect(det, Rect2i(t - 1, 0, 1, CELL), Vector2i(PAD + CELL + (PAD - t), PAD))
					for cy in PAD:
						for cx in PAD:
							pad2.set_pixel(cx, cy, det.get_pixel(CELL - PAD + cx, CELL - PAD + cy))
							pad2.set_pixel(PAD + CELL + cx, cy, det.get_pixel(cx, CELL - PAD + cy))
							pad2.set_pixel(cx, PAD + CELL + cy, det.get_pixel(CELL - PAD + cx, cy))
							pad2.set_pixel(PAD + CELL + cx, PAD + CELL + cy, det.get_pixel(cx, cy))
					atlas.blit_rect(pad2, Rect2i(0, 0, pad2.get_width(), pad2.get_height()), cell.position)
					uv_map = {"kind": "cell", "cell": cell, "group": 1}
					var mean_col := Color(col.r * mean_l / TINT_NORM, col.g * mean_l / TINT_NORM, col.b * mean_l / TINT_NORM, 1.0)
					var key: String = ["top", "bottom", "a", "b", "hair"][group - 1]
					tint_mean[key] = mean_col
		elif group > 0:
			# untextured tinted surface: detail via TINT_NORM grey -> set white_uv then shader would multiply 1.0 grey; rare; skip
			uv_map = {"kind": "const", "uv": white_uv}
		# vertex colour
		var c := Color(col.r, col.g, col.b, (float(group) + 0.5) / 6.0)
		if group > 0:
			c = Color(1, 1, 1, (float(group) + 0.5) / 6.0)
		# append
		for i in n_verts:
			comb_verts.append(verts[i])
			comb_normals.append(normals[i])
			comb_colors.append(c)
			var u := Vector2.ZERO
			if uvs != null and uv_map["kind"] != "const":
				var raw: Vector2 = uvs[i]
				if uv_map["kind"] == "face":
					u = Vector2(clampf(raw.x, 0.0, 1.0) * (FACE_W - 2.0) + 1.0, clampf(raw.y, 0.0, 1.0) * (FACE_H - 2.0) + 1.0)
					u = Vector2(u.x / ATLAS_W, u.y / ATLAS_H)
				else:
					var cell: Rect2i = uv_map["cell"]
					var w := Vector2(fposmod(raw.x, 1.0), fposmod(raw.y, 1.0))
					# note: fposmod of exact 1.0 gives 0.0 (wraps into cell, good)
					var inset := 0.5
					u = Vector2((cell.position.x + PAD + inset + w.x * (CELL - 2.0 * inset)) / ATLAS_W,
						(cell.position.y + PAD + inset + w.y * (CELL - 2.0 * inset)) / ATLAS_H)
			elif uv_map["kind"] == "const":
				u = uv_map["uv"]
			comb_uvs.append(u)
			for k in 4:
				comb_bones.append(bones[i * 4 + k])
				comb_weights.append(weights[i * 4 + k])
		for idx in indices:
			comb_indices.append(base + idx)
	# fix white patch (for untextured fixed surfaces: texture must be white so tex*COLOR = COLOR)
	# atlas.fill_rect already white; make sure a white block exists at white_uv
	# --- build mesh
	var out := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = comb_verts
	arr[Mesh.ARRAY_NORMAL] = comb_normals
	arr[Mesh.ARRAY_TEX_UV] = comb_uvs
	arr[Mesh.ARRAY_COLOR] = comb_colors
	arr[Mesh.ARRAY_BONES] = comb_bones
	arr[Mesh.ARRAY_WEIGHTS] = comb_weights
	arr[Mesh.ARRAY_INDEX] = comb_indices
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	atlas.convert(Image.FORMAT_RGBA8)
	atlas.generate_mipmaps()
	atlas.compress(Image.COMPRESS_BPTC)
	var atlas_tex := ImageTexture.create_from_image(atlas)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/citizen.gdshader")
	mat.set_shader_parameter("atlas", atlas_tex)
	out.surface_set_material(0, mat)
	out.resource_name = n
	# --- skeleton root node + skinned mesh child
	var skel: Skeleton3D = src_skel.duplicate()
	for ch in skel.get_children():
		skel.remove_child(ch)
		ch.free()
	skel.name = "Skeleton"
	skel.transform = Transform3D.IDENTITY
	skel.motion_scale = 1.0
	for b in skel.get_bone_count():
		skel.set_bone_pose_position(b, skel.get_bone_rest(b).origin)
		skel.set_bone_pose_rotation(b, skel.get_bone_rest(b).basis.get_rotation_quaternion())
		skel.set_bone_pose_scale(b, Vector3.ONE)
	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = out
	mi.skin = src_mi.skin
	mi.skeleton = NodePath("..")
	skel.add_child(mi)
	mi.owner = skel
	var packed := PackedScene.new()
	var err := packed.pack(skel)
	assert(err == OK, "pack failed %d" % err)
	err = ResourceSaver.save(packed, OUT_DIR + n + ".scn")
	assert(err == OK, "save failed %d" % err)
	var aabb := out.get_aabb()
	for key in ["top", "bottom", "a", "b", "hair"]:
		if not tint_mean.has(key):
			tint_mean[key] = Color(0.5, 0.5, 0.5)
	var info := {"height": aabb.size.y, "tris": comb_indices.size() / 3, "verts": comb_verts.size(), "stride_walk": stride_walk, "stride_run": stride_run}
	info["defaults"] = tint_mean
	var tmp := skel
	inst.free()
	return info

func measure_stride(src_skel: Skeleton3D, anim: Animation) -> float:
	var skel: Skeleton3D = src_skel.duplicate()
	var order := {}
	for t in anim.get_track_count():
		order[str(anim.track_get_path(t)).get_slice(":", 1)] = t
	var length := anim.length
	var samples := 80
	var fl_min := INF
	var fr_min := INF
	var zl := []
	var zr := []
	var yl := []
	var yr := []
	var parents := []
	for b in BONES.size():
		parents.append(skel.get_bone_parent(b))
	for s in samples:
		var time := length * s / samples
		var globals := []
		globals.resize(BONES.size())
		for b in BONES.size():
			var bn: String = BONES[b]
			var q := skel.get_bone_rest(b).basis.get_rotation_quaternion()
			var pos := skel.get_bone_rest(b).origin
			if order.has(bn):
				var t: int = order[bn]
				if anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					q = anim.rotation_track_interpolate(t, time)
				elif anim.track_get_type(t) == Animation.TYPE_POSITION_3D:
					pos = anim.position_track_interpolate(t, time)
			var local := Transform3D(Basis(q), pos)
			var p: int = parents[b]
			globals[b] = local if p < 0 else globals[p] * local
		var l: Vector3 = globals[13].origin
		var r: Vector3 = globals[16].origin
		zl.append(l.z); yl.append(l.y)
		zr.append(r.z); yr.append(r.y)
		fl_min = minf(fl_min, l.y); fr_min = minf(fr_min, r.y)
	var res := 0.0
	for foot in 2:
		var zs = zl if foot == 0 else zr
		var ys = yl if foot == 0 else yr
		var mn = fl_min if foot == 0 else fr_min
		var zmax := -INF
		var zmin := INF
		var cnt := 0
		for i in samples:
			if ys[i] <= mn + 0.012:
				zmax = maxf(zmax, zs[i])
				zmin = minf(zmin, zs[i])
				cnt += 1
		var frac := float(cnt) / samples
		if frac > 0.05:
			var stride: float = (zmax - zmin) / frac
			res = maxf(res, stride)
	skel.free()
	return res

func _v4(q: Quaternion) -> String:
	return "Vector4(%.5f, %.5f, %.5f, %.5f)" % [q.x, q.y, q.z, q.w]

func write_anim(rot_ref: Dictionary, hips: Dictionary, models: Dictionary) -> void:
	var f := FileAccess.open(ANIM_OUT, FileAccess.WRITE)
	f.store_line("extends RefCounted")
	f.store_line("## GENERATED by .work/bake_citizens.gd - sampled rotation clips for the Vinish.Dev people.")
	f.store_line("## Shared bone rotations (17 bones x N frames, bone-major) + per-model Hips positions.")
	f.store_line("const FRAMES := {\"walk\": %d, \"idle\": %d, \"run\": %d}" % [FRAMES["walk"], FRAMES["idle"], FRAMES["run"]])
	f.store_line("const LENGTH := {\"walk\": 1.1, \"idle\": 4.0, \"run\": 0.7}")
	f.store_line("static var ROT := {")
	for key in rot_ref:
		var arr: PackedVector4Array = rot_ref[key]
		f.store_line("\t\"%s\": PackedVector4Array([" % key)
		var line := ""
		for i in arr.size():
			var v := arr[i]
			line += "Vector4(%.5f,%.5f,%.5f,%.5f)," % [v.x, v.y, v.z, v.w]
			if (i + 1) % 8 == 0:
				f.store_line("\t\t" + line)
				line = ""
		if line != "":
			f.store_line("\t\t" + line)
		f.store_line("\t]),")
	f.store_line("}")
	f.store_line("static var HIPS := {")
	for n in hips:
		f.store_line("\t\"%s\": {" % n)
		for clip in hips[n]:
			var hp: PackedVector3Array = hips[n][clip]
			var line := ""
			for i in hp.size():
				line += "Vector3(%.4f,%.4f,%.4f)," % [hp[i].x, hp[i].y, hp[i].z]
			f.store_line("\t\t\"%s\": PackedVector3Array([%s])," % [clip, line])
		f.store_line("\t},")
	f.store_line("}")
	f.store_line("const MODELS := {")
	for n in models:
		var info: Dictionary = models[n]
		var d: Dictionary = info["defaults"]
		f.store_line("\t\"%s\": {" % n)
		f.store_line("\t\t\"scene\": \"%s%s.scn\"," % [OUT_DIR, n])
		f.store_line("\t\t\"height\": %.4f, \"stride_walk\": %.4f, \"stride_run\": %.4f," % [info["height"], info["stride_walk"], info["stride_run"]])
		var ds := ""
		for key in ["top", "bottom", "a", "b", "hair"]:
			var c: Color = d[key]
			ds += "\"%s\": Color(%.4f, %.4f, %.4f), " % [key, c.r, c.g, c.b]
		f.store_line("\t\t\"defaults\": {%s}," % ds)
		f.store_line("\t},")
	f.store_line("}")
	f.close()
