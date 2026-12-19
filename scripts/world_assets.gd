extends RefCounted
## Asset helpers for the world overhaul: cached single-mesh GLB loading and MultiMesh placement.

static var _mesh_cache := {}


## sRGB hex -> linear Color (vertex colours are stored linear).
static func lin(h: String) -> Color:
	return Color(h).srgb_to_linear()


static func sign_uv(idx: int) -> Rect2:
	var c := posmod(idx, 8)
	var r := posmod(idx / 8, 16)
	return Rect2(float(c) / 8.0 + 0.0008, float(r) / 16.0 + 0.0008, 1.0 / 8.0 - 0.0016, 1.0 / 16.0 - 0.0016)


static func board_uv(idx: int) -> Rect2:
	var c := posmod(idx, 4)
	var r := posmod(idx / 4, 8)
	return Rect2(float(c) / 4.0 + 0.002, float(r) / 8.0 + 0.002, 0.25 - 0.004, 0.125 - 0.004)


static func hoard_uv(idx: int) -> Rect2:
	var c := posmod(idx, 2)
	var r := posmod(idx / 2, 2)
	return Rect2(float(c) * 0.5 + 0.004, float(r) * 0.5 + 0.004, 0.5 - 0.008, 0.5 - 0.008)


static func glb_mesh(rel_path: String) -> Mesh:
	if _mesh_cache.has(rel_path):
		return _mesh_cache[rel_path]
	var mesh: Mesh = null
	var full := rel_path if rel_path.begins_with("res://") else ("res://assets/world/" + rel_path)
	if ResourceLoader.exists(full):
		var ps: PackedScene = load(full)
		if ps != null:
			var root := ps.instantiate()
			var found: MeshInstance3D = root as MeshInstance3D
			if found == null:
				var nodes := root.find_children("*", "MeshInstance3D", true, false)
				if nodes.size() > 0:
					found = nodes[0] as MeshInstance3D
			if found != null:
				mesh = found.mesh
			root.free()
	_mesh_cache[rel_path] = mesh
	return mesh


## Transform that maps a mesh so its AABB is `dims` centred in XZ with base at y=0.
static func fit_dims(mesh: Mesh, dims: Vector3) -> Transform3D:
	var b := mesh.get_aabb()
	var sc := Vector3(dims.x / maxf(b.size.x, 0.001), dims.y / maxf(b.size.y, 0.001), dims.z / maxf(b.size.z, 0.001))
	var c := b.get_center()
	c.y = b.position.y
	return Transform3D(Basis.from_scale(sc), Vector3(-c.x * sc.x, -c.y * sc.y, -c.z * sc.z))


## Uniform scale so mesh height becomes target_h, base on y=0, origin centred.
static func fit_height(mesh: Mesh, target_h: float) -> Transform3D:
	var b := mesh.get_aabb()
	var s := target_h / maxf(b.size.y, 0.001)
	var c := b.get_center()
	c.y = b.position.y
	return Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(-c.x * s, -c.y * s, -c.z * s))


static func multimesh(parent: Node3D, mesh: Mesh, xforms: Array, mat: Material = null, range_end := 0.0, margin := 20.0, shadows := false, colors: Array = [], node_name := "", range_begin := 0.0, fade := false, lod_bias := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors.size() > 0
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if colors.size() > 0:
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if mat != null:
		mmi.material_override = mat
	if range_end > 0.0:
		mmi.visibility_range_end = range_end
		mmi.visibility_range_end_margin = margin
		if range_begin > 0.0:
			mmi.visibility_range_begin = range_begin
			mmi.visibility_range_begin_margin = margin * 0.55
		if fade:
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if lod_bias > 0.0:
		mmi.lod_bias = lod_bias
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if node_name != "":
		mmi.name = node_name
	parent.add_child(mmi)
	return mmi
