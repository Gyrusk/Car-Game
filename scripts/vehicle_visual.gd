class_name VehicleVisual
extends Node3D
## Detailed vehicle visual rig.
##
## Loads a mirrored (right-hand-drive) detailed GLB car, rescales the body to
## the real Indian vehicle dimensions, keeps the four wheel assemblies as
## independent steer/spin pivots, drives the steering wheel, body roll/pitch,
## suspension travel, lights, indicators, paint, glass, mirrors, skid smoke and
## headlight spotlights. Also exposes cockpit/hood/bumper camera anchors.

const WHEEL_NODE_NAMES := ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]
const PLACEHOLDER_COLORS := [Color(0.8, 0.2, 0.2), Color(0.2, 0.4, 0.8)]

var car: CarSim
var spec: Dictionary
var tilt_root: Node3D
var body_pivot: Node3D
var body_mesh: Node3D
var model_root: Node3D
var wheel_pivots: Array[Node3D] = []
var wheel_spinners: Array[Node3D] = []
var wheel_meshes: Array[Node3D] = []
var wheel_base_pos: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var steer_node: Node3D
var steer_base_basis := Basis.IDENTITY
var spin_angle: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_scale := 1.0
var body_scale := Vector3.ONE
var src_dims := Vector3(1.8, 1.5, 4.0)
var _has_model := false
var _fallback_nodes: Array = []

# materials
var paint_mats: Array[StandardMaterial3D] = []
var paint_secondary: Array[StandardMaterial3D] = []
var head_mats: Array[StandardMaterial3D] = []
var tail_mats: Array[StandardMaterial3D] = []
var amber_mats: Array[StandardMaterial3D] = []
var screen_mats: Array[StandardMaterial3D] = []
var glass_mats: Array[StandardMaterial3D] = []
var paint_color := Color(0.7, 0.7, 0.7)
var all_dup_mats: Array = []
var _mat_cache := {}
var _emit_base: Dictionary = {}

# lights
var head_spots: Array[SpotLight3D] = []
var brake_light: OmniLight3D
var indicator_state := 0.0
var _blink_clock := 0.0

# camera anchors (local to tilt root / car frame)
var cockpit_eye := Vector3(-0.35, 1.05, -0.1)
var cockpit_look_offset := Vector3(0.0, -0.02, 1.0)
var hood_pos := Vector3(0.0, 1.0, 0.8)
var bumper_pos := Vector3(0.0, 0.5, 2.0)
var steer_world_pos := Vector3(-0.35, 0.8, 0.2)
var seat_anchor := Vector3.ZERO
var mirror_anchors: Array[Vector3] = []
var _interior_ready := false

# smoke
var smokes: Array[GPUParticles3D] = []
var smoke_pm: ParticleProcessMaterial
var _view_mode := 0
var _model_loaded_ok := false
static var _manifest_cache: Dictionary = {}
var _primary_paint_names: Array = []
var _head_names := ["led", "projector", "bulb", "lens", "reflector"]
var _tail_names := ["led_red", "lamp_red", "lamp_reddark", "lens_red"]
var _amber_names := ["lamp_amber", "indicator", "turn_signal"]


static func _manifest_entry(id: String) -> Dictionary:
	if _manifest_cache.is_empty():
		for mf in ["res://assets/vehicles/manifest.json", "res://assets/traffic_vehicles/manifest.json"]:
			if FileAccess.file_exists(mf):
				var txt := FileAccess.get_file_as_string(mf)
				var parsed = JSON.parse_string(txt)
				if parsed is Dictionary:
					for k in parsed.keys():
						_manifest_cache[k] = parsed[k]
	return _manifest_cache.get(id, {})


func setup(c: CarSim, s: Dictionary) -> void:
	car = c
	spec = s
	paint_color = s["color"]
	tilt_root = Node3D.new()
	tilt_root.name = "TiltRoot"
	add_child(tilt_root)
	body_pivot = Node3D.new()
	body_pivot.name = "BodyPivot"
	tilt_root.add_child(body_pivot)
	_load_model()
	if not _model_loaded_ok:
		_build_placeholder()
	_compute_anchors()
	_build_lights()
	_build_smoke()
	set_paint(paint_color)


func _find_node_named(root: Node, key: String) -> Node3D:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and String(n.name).to_lower() == key.to_lower():
			return n
		for ch in n.get_children():
			stack.append(ch)
	return null


func _find_node_contains(root: Node, key: String) -> Node3D:
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and String(n.name).to_lower().find(key.to_lower()) >= 0:
			return n
		for ch in n.get_children():
			stack.append(ch)
	return null


func _load_model() -> void:
	var path := "res://assets/vehicles/%s.glb" % String(spec.get("model", spec.get("id", "aro_k10")))
	if not ResourceLoader.exists(path):
		return
	var packed: PackedScene = load(path)
	if packed == null:
		return
	var scene: Node3D = packed.instantiate()
	model_root = scene
	model_root.name = "CarModel"
	var entry := _manifest_entry(String(spec.get("model", spec.get("id", "aro_k10"))))
	_primary_paint_names = []
	for pm in entry.get("paint_materials", []):
		var pml := String(pm).to_lower()
		if not (pml.contains("cream") or pml.contains("white") or pml.contains("grey")):
			_primary_paint_names.append(pml)
	# Find Body node (the main body mesh) and wheel/steering nodes.
	body_mesh = _find_node_named(scene, "Body")
	if body_mesh == null:
		body_mesh = _find_node_contains(scene, "Body")
	if body_mesh == null:
		# fallback: first MeshInstance3D
		for n in scene.find_children("*", "MeshInstance3D", true, false):
			body_mesh = n
			break
	if body_mesh == null:
		scene.queue_free()
		return
	# Make sure the body node is under a clean hierarchy.
	var wheels: Array[Node3D] = []
	var wheel_trans: Array[Transform3D] = []
	for nm in WHEEL_NODE_NAMES:
		var wn := _find_node_named(scene, nm)
		if wn == null:
			wn = _find_node_contains(scene, nm)
		wheels.append(wn)
		wheel_trans.append(wn.transform if wn else Transform3D.IDENTITY)
	steer_node = _find_node_named(scene, "Steering_Wheel")
	if steer_node == null:
		steer_node = _find_node_contains(scene, "Steering")
	# Source dimensions come from the manifest (whole car bounds) when available.
	if entry.has("bounds") and entry["bounds"].has("size"):
		var bs: Array = entry["bounds"]["size"]
		if float(bs[0]) > 0.5 and float(bs[1]) > 0.5 and float(bs[2]) > 1.5:
			src_dims = Vector3(float(bs[0]), float(bs[1]), float(bs[2]))
	else:
		var bb: AABB = _node_mesh_aabb(body_mesh)
		if bb.size.x > 0.1 and bb.size.y > 0.1 and bb.size.z > 0.1:
			src_dims = bb.size
	# target dims
	var target := Vector3(float(spec["width"]), float(spec["height"]), float(spec["length"]))
	body_scale = Vector3(target.x / src_dims.x, target.y / src_dims.y, target.z / src_dims.z)
	body_scale.x = clampf(body_scale.x, 0.62, 1.45)
	body_scale.y = clampf(body_scale.y, 0.62, 1.5)
	body_scale.z = clampf(body_scale.z, 0.62, 1.5)
	# Wheel source radius from manifest or the actual wheel mesh bounds.
	var src_wheel_r := 0.34
	if entry.has("wheels") and entry["wheels"].has("Wheel_FL"):
		src_wheel_r = float(entry["wheels"]["Wheel_FL"].get("radius", 0.34))
	else:
		for w in wheels:
			if w != null and w is MeshInstance3D:
				var wb := _node_mesh_aabb(w)
				if wb.size.y > 0.05:
					src_wheel_r = wb.size.y * 0.5
					break
	var target_r := float(spec["wheel_radius"])
	wheel_scale = target_r / maxf(src_wheel_r, 0.05)
	if entry.has("steering_wheel") and entry["steering_wheel"].has("translation"):
		var st: Array = entry["steering_wheel"]["translation"]
		steer_world_pos = Vector3(float(st[0]) * body_scale.x, float(st[1]) * body_scale.y, float(st[2]) * body_scale.z)
	# Detach wheels and steering wheel from the body so we can scale the body freely.
	body_pivot.add_child(model_root)
	model_root.transform = Transform3D.IDENTITY
	# Reparent wheel nodes into independent pivots under tilt_root.
	for c in model_root.find_children("*", "", true, false):
		c.owner = null
	model_root.owner = null
	for i in 4:
		var wn: Node3D = wheels[i]
		if wn == null:
			continue
		wn.owner = null
		var parent := wn.get_parent()
		if parent != null:
			parent.remove_child(wn)
		var t0: Vector3 = wheel_trans[i].origin
		# wheel_trans is relative to its original parent (Body), which had identity transform.
		var base := Vector3(t0.x * body_scale.x, target_r, t0.z * body_scale.z)
		var pivot := Node3D.new()
		pivot.name = "SteerPivot_" + WHEEL_NODE_NAMES[i]
		pivot.position = base
		tilt_root.add_child(pivot)
		var spinner := Node3D.new()
		spinner.name = "Spin_" + WHEEL_NODE_NAMES[i]
		pivot.add_child(spinner)
		# Normalise the wheel node's own transform origin
		wn.transform = Transform3D.IDENTITY
		spinner.add_child(wn)
		wn.scale = Vector3.ONE * wheel_scale
		# wheels are small rotating parts: skip their shadow/lightmap passes to cut draw calls
		if wn is GeometryInstance3D:
			wn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wn.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		wheel_pivots.append(pivot)
		wheel_spinners.append(spinner)
		wheel_meshes.append(wn)
		wheel_base_pos[i] = base
	# Body mesh scaling: find all mesh nodes under body_pivot (body root). Only the main
	# body mesh node itself gets the non-uniform fit scale; if model_root is the mesh, scale it.
	if body_mesh is MeshInstance3D and body_mesh == model_root:
		body_mesh.scale = body_scale
	elif body_mesh is Node3D:
		body_mesh.scale = body_scale
	# Some importers wrap the Body mesh; scale the top-level model_root only if it is the body.
	if model_root != body_mesh and body_mesh.get_parent() == model_root:
		model_root.scale = body_scale
		body_mesh.scale = Vector3.ONE
	# steering wheel: keep inside body hierarchy (so it scales & stays on dash)
	if steer_node != null:
		steer_base_basis = steer_node.transform.basis
		if not entry.has("steering_wheel"):
			steer_world_pos = steer_node.transform.origin * body_scale
		for sn in ([steer_node] + steer_node.find_children("*", "GeometryInstance3D", true, false)):
			if sn is GeometryInstance3D:
				sn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# apply material rework
	_rework_materials(model_root)
	_has_model = true
	_model_loaded_ok = true
	# white fallback if no wheels found
	if wheel_pivots.size() < 4:
		_build_missing_wheels()


func _node_mesh_aabb(node: Node) -> AABB:
	var out := AABB()
	var first := true
	var list: Array = []
	if node is MeshInstance3D:
		list.append(node)
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		list.append(mi)
	for mi in list:
		if mi.mesh == null:
			continue
		var a: AABB = mi.mesh.get_aabb()
		a = a * mi.transform if mi.transform != Transform3D.IDENTITY else a
		if first:
			out = a
			first = false
		else:
			out = out.merge(a)
	return out


func _rework_materials(root: Node) -> void:
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	# ensure Body itself is included
	if root is MeshInstance3D and not meshes.has(root):
		meshes.append(root)
	for mi in meshes:
		if mi.mesh == null:
			continue
		var surf_count: int = mi.mesh.get_surface_count()
		for si in surf_count:
			var mat = mi.mesh.surface_get_material(si)
			if mat == null:
				continue
			var dup: StandardMaterial3D = _mat_cache.get(mat)
			if dup == null:
				dup = _dup_and_tune(mat, mi)
				_mat_cache[mat] = dup
			mi.set_surface_override_material(si, dup)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _dup_and_tune(mat: Material, mi: MeshInstance3D) -> StandardMaterial3D:
	var nm := String(mat.resource_name)
	var dup := mat.duplicate() as StandardMaterial3D
	if dup == null:
		# Non-standard material: keep as is via a wrapper is not possible; return null is unsafe,
		# so convert to StandardMaterial3D with basic params.
		dup = StandardMaterial3D.new()
		dup.albedo_color = Color(0.5, 0.5, 0.5)
		return dup
	var low := nm.to_lower()
	if low == "glass" or low == "glass_dark" or low.begins_with("glass"):
		dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dup.albedo_color = Color(0.09, 0.12, 0.14, 0.34 if low == "glass" else 0.58)
		dup.metallic = 0.0
		dup.roughness = 0.04
		dup.metallic_specular = 0.9
		dup.cull_mode = BaseMaterial3D.CULL_DISABLED
		dup.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		glass_mats.append(dup)
	elif low.begins_with("paint"):
		dup.metallic = 0.55
		dup.roughness = 0.30
		dup.metallic_specular = 0.65
		if dup.has_method("set_clearcoat_enabled"):
			dup.clearcoat_enabled = true
			dup.clearcoat = 0.85
			dup.clearcoat_roughness = 0.07
		# primary body paint from the manifest; roof/accent paints keep factory colour
		if _primary_paint_names.has(low) or _primary_paint_names.is_empty():
			if not (low.contains("white") or low.contains("cream") or low.contains("grey")):
				paint_mats.append(dup)
			else:
				paint_secondary.append(dup)
		else:
			paint_secondary.append(dup)
	elif _head_names.has(low):
		_configure_emissive(dup, Color(1.0, 0.96, 0.88))
		head_mats.append(dup)
	elif _tail_names.has(low):
		_configure_emissive(dup, Color(1.0, 0.06, 0.03))
		tail_mats.append(dup)
	elif _amber_names.has(low):
		_configure_emissive(dup, Color(1.0, 0.48, 0.04))
		amber_mats.append(dup)
	elif low == "screens":
		dup.emission_enabled = true
		dup.emission = Color(0.35, 0.65, 1.0)
		dup.emission_energy_multiplier = 1.6
		screen_mats.append(dup)
	elif low.contains("chrome"):
		dup.metallic = 1.0
		dup.roughness = 0.08
	elif low.contains("tyre") or low.contains("tire") or low.contains("rubber") or low.contains("tread"):
		dup.roughness = 0.88
		dup.metallic = 0.0
	elif low.contains("leather") or low.contains("seat") or low.contains("cloth") or low.contains("fabric") or low.contains("carpet"):
		dup.roughness = 0.82
		dup.metallic = 0.0
	all_dup_mats.append(dup)
	return dup


func _configure_emissive(dup: StandardMaterial3D, col: Color) -> void:
	dup.emission_enabled = true
	dup.emission = col
	dup.emission_energy_multiplier = 2.0
	_emit_base[dup] = col


func _build_placeholder() -> void:
	_has_model = false
	var ln: float = spec["length"]
	var wd: float = spec["width"]
	var ht: float = spec["height"]
	var shell := StandardMaterial3D.new()
	shell.albedo_color = spec["color"]
	shell.metallic = 0.5
	shell.roughness = 0.3
	paint_mats.append(shell)
	var bm := BoxMesh.new()
	bm.size = Vector3(wd, ht * 0.62, ln)
	var b := MeshInstance3D.new()
	b.mesh = bm
	b.position = Vector3(0, ht * 0.52, 0)
	b.material_override = shell
	body_mesh = b
	body_pivot.add_child(b)
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.03, 0.03, 0.03)
	wheel_mat.roughness = 0.9
	for i in 4:
		var pivot := Node3D.new()
		var spinner := Node3D.new()
		pivot.add_child(spinner)
		var cyl := CylinderMesh.new()
		cyl.top_radius = spec["wheel_radius"]
		cyl.bottom_radius = spec["wheel_radius"]
		cyl.height = 0.2
		var wmi := MeshInstance3D.new()
		wmi.mesh = cyl
		wmi.rotation.z = PI * 0.5
		wmi.material_override = wheel_mat
		spinner.add_child(wmi)
		tilt_root.add_child(pivot)
		wheel_pivots.append(pivot)
		wheel_spinners.append(spinner)
		wheel_meshes.append(wmi)
	var sx := float(spec.get("track_front", spec["track"])) * 0.5
	var szf := float(spec["wheelbase"]) * 0.5
	wheel_base_pos = [Vector3(sx, spec["wheel_radius"], szf), Vector3(-sx, spec["wheel_radius"], szf), Vector3(sx, spec["wheel_radius"], -szf), Vector3(-sx, spec["wheel_radius"], -szf)]
	for i in 4:
		wheel_pivots[i].position = wheel_base_pos[i]
	_has_model = true


func _build_missing_wheels() -> void:
	while wheel_pivots.size() < 4:
		var i := wheel_pivots.size()
		var pivot := Node3D.new()
		var spinner := Node3D.new()
		pivot.add_child(spinner)
		var cyl := CylinderMesh.new()
		cyl.top_radius = spec["wheel_radius"]
		cyl.bottom_radius = spec["wheel_radius"]
		cyl.height = 0.2
		var wmi := MeshInstance3D.new()
		wmi.mesh = cyl
		wmi.rotation.z = PI * 0.5
		spinner.add_child(wmi)
		tilt_root.add_child(pivot)
		wheel_pivots.append(pivot)
		wheel_spinners.append(spinner)
		wheel_meshes.append(wmi)
		wheel_base_pos.append(Vector3(0.75 if i % 2 == 0 else -0.75, spec["wheel_radius"], 1.3 if i < 2 else -1.3))


func _compute_anchors() -> void:
	var wd: float = spec["width"]
	var ln: float = spec["length"]
	var ht: float = spec["height"]
	var wb: float = spec["wheelbase"]
	if steer_node != null:
		# steering wheel position relative to the car root (model is at origin under body_pivot)
		var p: Vector3 = steer_world_pos
		cockpit_eye = Vector3(p.x, p.y + 0.355, p.z - 0.39)
	else:
		steer_world_pos = Vector3(-wd * 0.24, ht * 0.58, wb * 0.08)
		cockpit_eye = Vector3(-wd * 0.24, ht * 0.70, -wb * 0.02)
	cockpit_eye.x = clampf(cockpit_eye.x, -wd * 0.36, -wd * 0.16)
	cockpit_eye.y = clampf(cockpit_eye.y, ht * 0.58, ht * 0.82)
	seat_anchor = cockpit_eye + Vector3(0, -0.02, -0.35)
	hood_pos = Vector3(0.0, ht * 0.98, ln * 0.06)
	bumper_pos = Vector3(0.0, ht * 0.30, ln * 0.5 + 0.08)
	# mirror anchors near the A-pillar / front doors
	mirror_anchors = [Vector3(wd * 0.52, ht * 0.66, wb * 0.20), Vector3(-wd * 0.52, ht * 0.66, wb * 0.20)]


func _build_lights() -> void:
	var ln: float = spec["length"]
	var wd: float = spec["width"]
	var ht: float = spec["height"]
	for sx in [-1.0, 1.0]:
		var sp := SpotLight3D.new()
		sp.position = Vector3(sx * wd * 0.34, ht * 0.46, ln * 0.5 - 0.05)
		sp.rotation_degrees = Vector3(-5, 180, 0)
		sp.spot_range = 85.0
		sp.spot_angle = 32.0
		sp.spot_angle_attenuation = 0.55
		sp.light_energy = 0.0
		sp.visible = false
		sp.light_color = Color(1.0, 0.94, 0.84)
		sp.light_volumetric_fog_energy = 1.6
		sp.shadow_enabled = false
		tilt_root.add_child(sp)
		head_spots.append(sp)
	brake_light = OmniLight3D.new()
	brake_light.position = Vector3(0, ht * 0.45, -ln * 0.5 - 0.15)
	brake_light.light_color = Color(1.0, 0.08, 0.04)
	brake_light.omni_range = 4.5
	brake_light.light_energy = 0.0
	brake_light.visible = false
	tilt_root.add_child(brake_light)


func _build_smoke() -> void:
	smoke_pm = ParticleProcessMaterial.new()
	smoke_pm.direction = Vector3(0, 1, 0)
	smoke_pm.spread = 60.0
	smoke_pm.initial_velocity_min = 0.6
	smoke_pm.initial_velocity_max = 2.0
	smoke_pm.gravity = Vector3(0, 0.5, 0)
	smoke_pm.damping_min = 1.0
	smoke_pm.damping_max = 2.0
	smoke_pm.scale_min = 0.8
	smoke_pm.scale_max = 1.6
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.35))
	sc.add_point(Vector2(1, 3.2))
	var sct := CurveTexture.new()
	sct.curve = sc
	smoke_pm.scale_curve = sct
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.7))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	var fade_t := GradientTexture1D.new()
	fade_t.gradient = fade
	smoke_pm.color_ramp = fade_t
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var pg := Gradient.new()
	pg.set_color(0, Color(1, 1, 1, 1))
	pg.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = pg
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.albedo_texture = puff
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1.2, 1.2)
	quad.material = smat
	for i in 4:
		var gp := GPUParticles3D.new()
		gp.amount = 48
		gp.lifetime = 1.8
		gp.local_coords = false
		gp.process_material = smoke_pm
		gp.draw_pass_1 = quad
		gp.emitting = false
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gp.visibility_aabb = AABB(Vector3(-12, -3, -12), Vector3(24, 12, 24))
		gp.position = wheel_base_pos[i] + Vector3(0, 0.1, 0)
		tilt_root.add_child(gp)
		smokes.append(gp)


func set_paint(col: Color) -> void:
	paint_color = col
	for m in paint_mats:
		m.albedo_color = col
		m.rim_enabled = false
	for m in paint_secondary:
		# keep the factory roof/accent colour for two-tone cars
		pass


func set_secondary_paint(col: Color) -> void:
	for m in paint_secondary:
		m.albedo_color = col


func set_view(mode: int) -> void:
	_view_mode = mode
	# In cockpit/bumper modes keep the detailed interior; hood mode keeps the car visible.
	if body_pivot:
		body_pivot.visible = true


func on_place() -> void:
	for i in 4:
		spin_angle[i] = 0.0
		if i < wheel_spinners.size() and wheel_spinners[i]:
			wheel_spinners[i].rotation.x = 0.0
	for gp in smokes:
		gp.restart()
		gp.emitting = false


func set_steering_angle(angle: float) -> void:
	# called with road-wheel steering angle (rad, left positive)
	if steer_node != null:
		var wheel_angle := -angle * float(spec.get("steer_ratio", 15.0))
		steer_node.transform.basis = steer_base_basis * Basis(Vector3(0, 0, 1), wheel_angle)


func sync(c: CarSim, delta: float) -> void:
	# ground-plane tilt from slopes (keeps wheels on the road while body rolls/pitches)
	if tilt_root:
		var sf := clampf(c.slope_f, -0.45, 0.45)
		var sl := clampf(c.slope_l, -0.45, 0.45)
		var fwd := Vector3(0.0, sf, 1.0).normalized()
		var left := Vector3(1.0, sl, 0.0).normalized()
		var up := fwd.cross(left).normalized()
		left = up.cross(fwd).normalized()
		tilt_root.basis = Basis(left, up, fwd)
	# body motion: heave with the average road micro-relief so speed breakers lift the
	# whole body with the wheels instead of pushing wheels up into the arches.
	if body_pivot:
		var mean_micro: float = (c.wheel_offset[0] + c.wheel_offset[1] + c.wheel_offset[2] + c.wheel_offset[3]) * 0.25
		body_pivot.position = Vector3(0.0, c.z_s + mean_micro, 0.0)
		body_pivot.rotation = Vector3(c.pitch, 0.0, c.roll)
	# wheels
	for i in 4:
		if i < wheel_pivots.size() and wheel_pivots[i]:
			var p := wheel_base_pos[i]
			p.y += c.wheel_offset[i]
			wheel_pivots[i].position = p
			if i < 2:
				wheel_pivots[i].rotation.y = c.steer_w[i]
			spin_angle[i] = fmod(spin_angle[i] + c.omega[i] * delta, TAU)
			if i < wheel_spinners.size() and wheel_spinners[i]:
				wheel_spinners[i].rotation.x = spin_angle[i]
	# steering wheel
	if steer_node != null:
		var sw_angle := -c.steer_angle * float(spec.get("steer_ratio", 15.0))
		steer_node.transform.basis = steer_base_basis * Basis(Vector3(0, 0, 1), sw_angle)
	# lights & indicators
	_update_lights(c, delta)
	# tyre smoke / dust
	_update_smoke(c)


func _update_lights(c: CarSim, delta: float) -> void:
	_blink_clock += delta
	var indicator_on := false
	if c.hazards:
		indicator_on = fmod(_blink_clock, 0.72) < 0.36
	elif c.indicator_left or c.indicator_right:
		indicator_on = fmod(_blink_clock, 0.72) < 0.36
	var braking := c.in_brake > 0.05 or c.in_handbrake > 0.3
	var head_on := c.lights_on
	var head_energy := 2.2 if head_on else 0.55
	if c.high_beam:
		head_energy = 3.6
	for m in head_mats:
		m.emission_energy_multiplier = head_energy
	for m in tail_mats:
		m.emission_energy_multiplier = 5.0 if braking else (1.5 if head_on else 0.35)
	if amber_mats.is_empty():
		# models without separate amber lenses flash their tail lamps as indicators
		if indicator_on:
			for m in tail_mats:
				m.emission_energy_multiplier = 5.0
	else:
		for m in amber_mats:
			m.emission_energy_multiplier = 5.0 if indicator_on else 0.12
	for m in screen_mats:
		m.emission_energy_multiplier = 1.6
	for i in head_spots.size():
		var sp := head_spots[i]
		sp.visible = head_on
		sp.light_energy = (7.5 if not c.high_beam else 11.0)
		sp.spot_range = 85.0 if not c.high_beam else 110.0
		sp.spot_angle = 32.0 if not c.high_beam else 38.0
	if brake_light:
		brake_light.visible = braking
		brake_light.light_energy = 1.2 if braking else 0.0


func _update_smoke(c: CarSim) -> void:
	var dusty := c.surface < 0.5 and c.water < 0.05
	var spd := absf(c.u)
	var bright := lerpf(0.85, 0.12, c.night)
	var col := Color(0.55 * bright + 0.1, 0.45 * bright + 0.08, 0.32 * bright + 0.06, 0.55) if dusty else Color(bright, bright, bright, 0.6)
	if smoke_pm:
		smoke_pm.color = col
	for i in smokes.size():
		var amt := c.wheel_slip[i] if i < 4 else 0.0
		if dusty:
			amt = maxf(amt * 0.8, clampf((spd - 6.0) / 25.0, 0.0, 0.6))
		smokes[i].emitting = amt > 0.12
		smokes[i].amount_ratio = clampf(amt, 0.15, 1.0)


const SEAT_OFFSETS := [
	Vector3(0.0, -0.035, -0.09),
	Vector3(0.0, -0.018, -0.04),
	Vector3(0.0, 0.0, 0.0),
	Vector3(0.0, 0.028, 0.05),
]


## Returns the camera transform in CAR-LOCAL space (car root faces +Z) for the
## rigid interior/exterior cameras. mode: 2 hood, 3 cockpit, 4 bumper, 5 rear.
func get_view_transform(mode: int, seat: int = 2) -> Transform3D:
	if car == null:
		return Transform3D(Basis(Vector3.UP, PI), cockpit_eye)
	var sf := clampf(car.slope_f, -0.45, 0.45)
	var sl := clampf(car.slope_l, -0.45, 0.45)
	var fwd_v := Vector3(0.0, sf, 1.0).normalized()
	var left_v := Vector3(1.0, sl, 0.0).normalized()
	var up_v := fwd_v.cross(left_v).normalized()
	left_v = up_v.cross(fwd_v).normalized()
	var tilt := Basis(left_v, up_v, fwd_v)
	var body_b := tilt * Basis.from_euler(Vector3(car.pitch, 0.0, car.roll))
	var body_o := tilt * Vector3(0.0, car.z_s, 0.0)
	var look_fwd := Basis(Vector3.UP, PI) # Godot cameras look down -Z; car nose is +Z
	var ht: float = spec["height"]
	var ln: float = spec["length"]
	match mode:
		2:
			# hood camera: just above the windscreen base, looking over the bonnet
			return Transform3D(body_b * look_fwd, body_o + body_b * hood_pos)
		3:
			var eye: Vector3 = cockpit_eye + SEAT_OFFSETS[clampi(seat, 0, 3)]
			return Transform3D(body_b * look_fwd, body_o + body_b * eye)
		4:
			return Transform3D(body_b * look_fwd, body_o + body_b * bumper_pos)
		5:
			# rear camera: behind the tailgate looking backwards (reversing aid)
			var rear_pos := Vector3(0.0, ht * 0.62, -ln * 0.5 - 0.18)
			return Transform3D(tilt, tilt * rear_pos)
	return Transform3D(body_b * look_fwd, body_o + body_b * Vector3(0.0, ht * 0.75, -0.2))


func wheel_contacts() -> Array:
	var out := []
	for i in wheel_pivots.size():
		var p: Vector3 = wheel_pivots[i].global_position
		# project to ground under wheel
		p.y = car.world.height(p.x, p.z) + (0.12 if car.surface > 0.5 else 0.05)
		out.append([p, car.wheel_slip[i]])
	return out


func wheel_world_position(i: int) -> Vector3:
	if i < wheel_pivots.size():
		return wheel_pivots[i].global_position
	return global_position
