extends RefCounted
## Shared motorcycle + rider helpers.
##
## One posed skinned citizen per rider (static pose, no per-frame skeleton work)
## is reused by the free-filtering bikes in riders.gd and by every motorcycle in
## the traffic fleet (traffic.gd). All coordinates are in the fitted bike space
## (BIKE_DIMS = 0.82 x 1.13 x 2.0 m, wheels on y = 0, +Z = forward) so the
## rider sits on the rendered saddle and holds the rendered grips exactly.

const Lib = preload("res://scripts/citizens_lib.gd")
const Models = preload("res://scripts/models.gd")

const BIKE_MODEL := "black-cruiser-motorcycle"
const BIKE_DIMS := Vector3(0.82, 1.13, 2.0)
const RIDER_POOL := [["casual-man", 30], ["casual-woman", 12], ["business-man", 14], ["runner-woman", 10], ["doctor", 6], ["construction-worker", 8], ["soldier", 4]]
const PILLION_POOL := [["casual-woman", 26], ["runner-woman", 16], ["casual-man", 22], ["business-man", 14], ["doctor", 8], ["construction-worker", 8]]

# Saddle / tank / grip measurements of the fitted cruiser (see .work/ride_geom.gd).
const SEAT_Y := 0.73
const SEAT_Z := -0.40
const GRIP := Vector3(0.352, 1.035, 0.20)
const PEG := Vector3(0.275, 0.245, 0.20)
const PILLION_SEAT_Y := 0.685
const PILLION_SEAT_Z := -0.75
const PILLION_FOOT := Vector3(0.255, 0.43, -0.16)

static var _poses := {}
static var _bike_mesh: Mesh
static var _bike_fit := Transform3D.IDENTITY
static var _bike_mats: Array = []
static var _fleet_meshes := {}
static var _fleet_fits := {}


static func bike_mesh() -> Mesh:
	if _bike_mesh == null:
		_bike_mesh = Models.mesh(BIKE_MODEL)
		var b := _bike_mesh.get_aabb()
		_bike_fit = Models.fit(_bike_mesh, BIKE_DIMS)
		var src: StandardMaterial3D = _bike_mesh.surface_get_material(0)
		for c in [Color(1, 1, 1), Color(0.58, 0.16, 0.14), Color(0.2, 0.27, 0.45), Color(0.22, 0.22, 0.24), Color(0.82, 0.76, 0.62), Color(0.16, 0.36, 0.3)]:
			var m: StandardMaterial3D = src.duplicate()
			m.albedo_color = c
			m.roughness = 0.55
			_bike_mats.append(m)
	return _bike_mesh


static func bike_fit() -> Transform3D:
	bike_mesh()
	return _bike_fit


static func bike_mat_count() -> int:
	bike_mesh()
	return _bike_mats.size()


static func bike_material(i: int) -> Material:
	bike_mesh()
	return _bike_mats[clampi(i, 0, _bike_mats.size() - 1)]


## ---------------------------------------------------------------------------
## Traffic fleet meshes: the source GLBs are normalised to unit length with
## non-real width/height ratios, so Models.fit stretches them non-uniformly to
## the traffic dimensions. That turns wheels into wide ellipses on the bus,
## truck, rickshaw and sedans. We keep the realistic body fit but pre-compress
## each model's wheel zones in local Z so the fitted wheels come out round
## (positions, normals and tangents adjusted; material/UVs preserved).
## ---------------------------------------------------------------------------
static func fleet_mesh(kind: int, model_name: String, dims: Vector3) -> Mesh:
	if _fleet_meshes.has(kind):
		return _fleet_meshes[kind]
	var src: Mesh = Models.mesh(model_name)
	var mesh: Mesh = src
	var zones := _wheel_zones(kind)
	if not zones.is_empty() and src.get_surface_count() == 1:
		mesh = _corrected_mesh(src, dims, zones)
	_fleet_meshes[kind] = mesh
	_fleet_fits[kind] = Models.fit(mesh, dims)
	return mesh


static func fleet_fit(kind: int, model_name: String, dims: Vector3) -> Transform3D:
	fleet_mesh(kind, model_name, dims)
	return _fleet_fits[kind]


## Wheel zones in raw mesh space: {y, z, ry, rz, xl, xh, sym}.
## ry/rz are the raw wheel radii along Y/Z; the hub Z is preserved while local
## Z offsets are scaled so that sy*ry == sz*rz' after fitting.
static func _wheel_zones(kind: int) -> Array:
	match kind:
		0: # bus: 2 axles x 2 sides
			return [
				{"y": -0.516, "z": 0.520, "ry": 0.155, "rz": 0.150, "xl": 0.22, "xh": 0.43, "sym": true},
				{"y": -0.516, "z": -0.435, "ry": 0.155, "rz": 0.150, "xl": 0.22, "xh": 0.43, "sym": true},
			]
		1: # auto rickshaw: single exposed front wheel (rear wheels sit inside the body shell)
			return [
				{"y": -0.67, "z": 0.73, "ry": 0.205, "rz": 0.18, "xl": -0.12, "xh": 0.12, "sym": false},
			]
		3: # modern car
			return [
				{"y": -0.163, "z": 0.61, "ry": 0.150, "rz": 0.145, "xl": 0.13, "xh": 0.39, "sym": true},
				{"y": -0.163, "z": -0.54, "ry": 0.150, "rz": 0.145, "xl": 0.13, "xh": 0.39, "sym": true},
			]
		4: # blue hatchback
			return [
				{"y": -0.27, "z": 0.56, "ry": 0.155, "rz": 0.150, "xl": 0.14, "xh": 0.43, "sym": true},
				{"y": -0.27, "z": -0.64, "ry": 0.155, "rz": 0.150, "xl": 0.14, "xh": 0.43, "sym": true},
			]
		5: # classic sedan
			return [
				{"y": -0.26, "z": 0.63, "ry": 0.17, "rz": 0.17, "xl": 0.27, "xh": 0.405, "sym": true},
				{"y": -0.26, "z": -0.50, "ry": 0.17, "rz": 0.17, "xl": 0.27, "xh": 0.405, "sym": true},
			]
		6: # compact SUV
			return [
				{"y": -0.21, "z": 0.57, "ry": 0.17, "rz": 0.165, "xl": 0.26, "xh": 0.41, "sym": true},
				{"y": -0.21, "z": -0.59, "ry": 0.17, "rz": 0.165, "xl": 0.26, "xh": 0.41, "sym": true},
			]
		7: # decorated truck
			return [
				{"y": -0.63, "z": 0.535, "ry": 0.20, "rz": 0.21, "xl": 0.31, "xh": 0.52, "sym": true},
				{"y": -0.63, "z": -0.56, "ry": 0.20, "rz": 0.21, "xl": 0.31, "xh": 0.52, "sym": true},
			]
	return []


static func _corrected_mesh(src: Mesh, dims: Vector3, zones: Array) -> Mesh:
	var arrays := src.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals = arrays[Mesh.ARRAY_NORMAL]
	var tangents = arrays[Mesh.ARRAY_TANGENT]
	var b := src.get_aabb()
	var sc := dims / b.size
	var kz: Array = []
	for zone in zones:
		kz.append((sc.y * float(zone["ry"])) / (sc.z * float(zone["rz"])))
	for zi in zones.size():
		var zone: Dictionary = zones[zi]
		var k: float = kz[zi]
		var zy: float = zone["y"]
		var zz: float = zone["z"]
		var zry: float = zone["ry"]
		var zrz: float = zone["rz"]
		var zxl: float = zone["xl"]
		var zxh: float = zone["xh"]
		var sym: bool = zone["sym"]
		for i in verts.size():
			var v := verts[i]
			var inx := false
			if sym:
				inx = absf(v.x) >= zxl and absf(v.x) <= zxh
			else:
				inx = v.x >= zxl and v.x <= zxh
			if not inx:
				continue
			if absf(v.y - zy) > zry * 1.15:
				continue
			var dz := v.z - zz
			if absf(dz) > zrz * 1.32:
				continue
			v.z = zz + dz * k
			verts[i] = v
			if normals is PackedVector3Array:
				var n: Vector3 = normals[i]
				n = Vector3(n.x, n.y, n.z / k)
				if n.length_squared() > 1e-8:
					normals[i] = n.normalized()
			if tangents is PackedFloat32Array and tangents.size() >= (i + 1) * 4:
				var ti := i * 4
				var t := Vector3(tangents[ti], tangents[ti + 1], tangents[ti + 2])
				t = Vector3(t.x, t.y, t.z * k)
				if t.length_squared() > 1e-8:
					t = t.normalized()
					tangents[ti] = t.x
					tangents[ti + 1] = t.y
					tangents[ti + 2] = t.z
	arrays[Mesh.ARRAY_VERTEX] = verts
	if normals is PackedVector3Array:
		arrays[Mesh.ARRAY_NORMAL] = normals
	if tangents is PackedFloat32Array:
		arrays[Mesh.ARRAY_TANGENT] = tangents
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, src.surface_get_material(0))
	return out


static func pick_model(rng: RandomNumberGenerator, pillion: bool = false) -> String:
	var pool: Array = PILLION_POOL if pillion else RIDER_POOL
	var total_w := 0.0
	for p in pool:
		total_w += p[1]
	var r := rng.randf() * total_w
	for p in pool:
		r -= p[1]
		if r <= 0.0:
			return p[0]
	return pool[0][0]


## Convenience: pick a model + garment look + scale from `rng` and attach it.
static func add_random_rider(parent: Node3D, rng: RandomNumberGenerator, pillion: bool = false, view_end: float = 0.0) -> Skeleton3D:
	var model := pick_model(rng, pillion)
	var look := Lib.random_look(model, rng)
	var s := rng.randf_range(0.94, 1.02)
	if pillion:
		s = rng.randf_range(0.90, 0.97)
	return add_rider(parent, model, s, look, pillion, view_end)


## Builds a fully posed rider and adds it under `parent` (the bike node, whose
## local space is the fitted bike space). Returns the Skeleton3D.
static func add_rider(parent: Node3D, model: String, scale: float, look: Dictionary, pillion: bool = false, view_end: float = 0.0) -> Skeleton3D:
	var skel: Skeleton3D = Lib.spawn(model)
	var body: MeshInstance3D = skel.get_node("Body")
	if view_end > 0.0:
		body.visibility_range_end = view_end
		body.visibility_range_end_margin = 8.0
	Lib.set_look(body, look)
	var p: Dictionary = riding_pose(model, scale, pillion)
	var rot: Array = p["rot"]
	for k in Lib.BONE_COUNT:
		skel.set_bone_pose_rotation(k, rot[k])
	skel.set_bone_pose_position(0, p["hips"])
	skel.scale = Vector3(scale, scale, scale)
	skel.position = p["offset"]
	parent.add_child(skel)
	return skel


## Cached procedural astride pose: hands on the grips, feet on the pegs, knees
## gripping the tank, pillion holding the rider's waist. Returns
## {"rot": [17 quats], "hips": Vector3, "offset": Vector3}.
static func riding_pose(model: String, s: float, pillion: bool = false) -> Dictionary:
	var key := "%s:%.2f:%d" % [model, s, 1 if pillion else 0]
	if _poses.has(key):
		return _poses[key]
	var skel: Skeleton3D = Lib.spawn(model)
	var rest := []
	for i in Lib.BONE_COUNT:
		rest.append(skel.get_bone_rest(i).origin)
	skel.free()
	var q := []
	q.resize(Lib.BONE_COUNT)
	for i in Lib.BONE_COUNT:
		q[i] = Quaternion.IDENTITY

	var hips_y: float
	var hips_z: float
	var ankle_target: Vector3
	var wrist_target: Vector3
	if pillion:
		hips_y = PILLION_SEAT_Y + 0.105
		hips_z = PILLION_SEAT_Z
		ankle_target = PILLION_FOOT
		# hands rest on the main rider's waist
		wrist_target = Vector3(0.205, 0.99, -0.30)
	else:
		hips_y = SEAT_Y + 0.105
		hips_z = SEAT_Z
		# sole on the peg: ankle sits ~9 cm above the peg, slightly behind it
		ankle_target = PEG + Vector3(0.0, 0.09, 0.0)
		# palm on the grip: wrist slightly behind / inboard of the grip
		wrist_target = GRIP + Vector3(-0.010, -0.002, 0.040)
	var offset := Vector3(0.0, hips_y - float(rest[0].y) * s, hips_z)

	# Legs first: keep the sole level on the peg and the knee pointing
	# forward/up/outward beside the tank. Short-legged models get the saddle
	# position nudged forward just enough to reach the pegs.
	var leg_len: float = (rest[12] as Vector3).length() + (rest[13] as Vector3).length()
	var hip_local: Vector3 = rest[0] + rest[11]
	var dy: float = hip_local.y * s + offset.y - ankle_target.y
	var reach_leg := leg_len * s * 0.975
	var max_fwd := sqrt(maxf(0.0, reach_leg * reach_leg - dy * dy))
	var wanted_dz: float = ankle_target.z - hips_z
	if wanted_dz > max_fwd:
		offset.z += wanted_dz - max_fwd
	for side in [1.0, -1.0]:
		var ul: int = 11 if side > 0.0 else 14
		var ll: int = 12 if side > 0.0 else 15
		var ft: int = 13 if side > 0.0 else 16
		var hip: Vector3 = rest[0] + rest[ul]
		var ankle_m := (ankle_target - offset) / s
		ankle_m.x = absf(ankle_m.x) * side
		var knee_pole := Vector3(0.62 * side, 0.62, 0.42) if not pillion else Vector3(0.55 * side, 0.30, 0.80)
		var shin_world: Quaternion = _ik_limb(q, rest, ul, ll, hip, ankle_m, Quaternion.IDENTITY, knee_pole)
		# keep the sole roughly parallel to the road
		q[ft] = shin_world.inverse()

	# Torso: upright cruiser lean, automatically leaning a little further if a
	# short-armed model needs the extra reach so the hands always touch the grips.
	var arm_ua: int = Lib.B_UARM_L
	var arm_la: int = Lib.B_LARM_L
	var arm_len: float = (rest[arm_la] as Vector3).length() + (rest[arm_la + 1] as Vector3).length()
	var total_lean := 0.34 if not pillion else 0.16
	var spine_share := 0.62
	var lean_extra := 0.0
	var best_q_spine: Quaternion
	var best_q_chest: Quaternion
	var best_spine_o: Vector3
	var best_chest_o: Vector3
	for attempt in 8:
		var lean := total_lean + lean_extra
		var q_spine := Quaternion(Vector3.RIGHT, lean * spine_share)
		var q_chest := Quaternion(Vector3.RIGHT, lean * (1.0 - spine_share))
		var spine_o: Vector3 = rest[0] + rest[1]
		var chest_o: Vector3 = spine_o + q_spine * rest[2]
		best_q_spine = q_spine
		best_q_chest = q_chest
		best_spine_o = spine_o
		best_chest_o = chest_o
		var chest_rot := q_spine * q_chest
		var shoulder: Vector3 = chest_o + chest_rot * rest[Lib.B_UARM_L]
		var wrist_m := (wrist_target - offset) / s
		var reach_needed: float = (wrist_m - shoulder).length()
		if reach_needed <= arm_len * s * 0.965:
			break
		lean_extra += 0.07
	q[Lib.B_SPINE] = best_q_spine
	q[Lib.B_CHEST] = best_q_chest
	var chest_rot_f: Quaternion = best_q_spine * best_q_chest
	var head_base: float = (total_lean + lean_extra) * -0.45
	q[Lib.B_NECK] = Quaternion(Vector3.RIGHT, head_base * 0.35)
	q[Lib.B_HEAD] = Quaternion(Vector3.RIGHT, head_base * 0.65)
	# arms: reach the grips / waist
	for side in [1.0, -1.0]:
		var ua: int = Lib.B_UARM_L if side > 0.0 else Lib.B_UARM_R
		var la: int = Lib.B_LARM_L if side > 0.0 else Lib.B_LARM_R
		var shoulder: Vector3 = best_chest_o + chest_rot_f * rest[ua]
		var wrist_m: Vector3 = (wrist_target - offset) / s
		wrist_m.x = absf(wrist_m.x) * side
		var pole := Vector3(0.62 * side, -0.42, -0.30) if not pillion else Vector3(0.70 * side, -0.35, -0.25)
		_ik_limb(q, rest, ua, la, shoulder, wrist_m, chest_rot_f, pole)

	var pose := {"rot": q, "hips": rest[0], "offset": offset}
	_poses[key] = pose
	return pose


## Two-bone IK for the chain bone_a -> bone_b (rest offsets are the limb segments).
## Writes local rotations for both bones into `q`; returns the world rotation of bone_b.
static func _ik_limb(q: Array, rest: Array, bone_a: int, bone_b: int, root: Vector3, target: Vector3, parent_rot: Quaternion, pole: Vector3) -> Quaternion:
	var seg_a: Vector3 = rest[bone_b]
	var seg_b: Vector3 = rest[bone_b + 1]
	var l1 := seg_a.length()
	var l2 := seg_b.length()
	var v := target - root
	var d := clampf(v.length(), 0.05, (l1 + l2) * 0.995)
	var dir := v.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	var perp := pole - dir * pole.dot(dir)
	perp = perp.normalized() if perp.length_squared() > 1e-6 else Vector3.DOWN
	var joint := root + dir * x + perp * h
	var upper_world := Quaternion(seg_a.normalized(), (joint - root).normalized())
	var lower_world := Quaternion(seg_b.normalized(), (root + dir * d - joint).normalized())
	q[bone_a] = parent_rot.inverse() * upper_world
	q[bone_b] = upper_world.inverse() * lower_world
	return lower_world
