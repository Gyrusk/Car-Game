extends Node3D
## Motorcycle riders for the city circuits (wired into main.gd).
##
## Integration:
##   var riders := preload("res://scripts/riders.gd").new()
##   add_child(riders)
##   riders.setup(centerline_world_xz, true, 10, 20261, 2.3)   # loop of Vector2(x, z) points
##   riders.advance(delta, car.position)                        # every frame (delta 0 pauses)
##
## Bikes: assets/black-cruiser-motorcycle.glb (Mint, CC0). Riders: packed Vinish.Dev citizens
## (CC BY 4.0) posed astride procedurally (2-bone IK to seat / grips / foot pegs).
## Follows the same determinism, pause and distance-culling rules as pedestrians.gd.

const Lib = preload("res://scripts/citizens_lib.gd")
const Models = preload("res://scripts/models.gd")

const BIKE_MODEL := "black-cruiser-motorcycle"
const BIKE_LEN := 1.95
const VIEW_END := 95.0
const UPDATE_R2 := 130.0 * 130.0
const RIDER_POOL := [["casual-man", 30], ["casual-woman", 12], ["business-man", 14], ["runner-woman", 10], ["doctor", 6], ["construction-worker", 8], ["soldier", 4]]

var riders := []
var path := PackedVector2Array()
var cum := PackedFloat32Array()
var total := 0.0
var closed := true
var elapsed := 0.0
var road_y := 0.13
var _bike_mesh: Mesh
var _bike_fit := Transform3D.IDENTITY
var _bike_mats := []
var _poses := {}
var _primed := false


func _init() -> void:
	Lib.ensure()
	_bike_mesh = Models.mesh(BIKE_MODEL)
	var b := _bike_mesh.get_aabb()
	_bike_fit = Models.fit(_bike_mesh, b.size * (BIKE_LEN / b.size.z))
	var src: StandardMaterial3D = _bike_mesh.surface_get_material(0)
	for c in [Color(1, 1, 1), Color(0.58, 0.16, 0.14), Color(0.2, 0.27, 0.45), Color(0.22, 0.22, 0.24), Color(0.82, 0.76, 0.62), Color(0.16, 0.36, 0.3)]:
		var m: StandardMaterial3D = src.duplicate()
		m.albedo_color = c
		m.roughness = 0.55
		_bike_mats.append(m)


## centerline: world-space Vector2(x, z) points along the direction of travel.
## lane_offset: metres to the side the bikes keep (offset along Vector2(-dir.y, dir.x)).
func setup(centerline: PackedVector2Array, closed_loop: bool = true, count: int = 10, seed: int = 20261, lane_offset: float = 2.3, speed_range: Vector2 = Vector2(7.5, 11.0), y: float = 0.13) -> void:
	path = centerline
	closed = closed_loop
	road_y = y
	cum = PackedFloat32Array()
	cum.append(0.0)
	var n := path.size()
	var segs := n if closed else n - 1
	for i in segs:
		cum.append(cum[i] + path[i].distance_to(path[(i + 1) % n]))
	total = cum[segs]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in count:
		var model := _pick(rng)
		var look := Lib.random_look(model, rng)
		var s := rng.randf_range(0.94, 1.02)
		var mat_idx := rng.randi() % _bike_mats.size()
		var node := Node3D.new()
		add_child(node)
		var bike := MeshInstance3D.new()
		bike.mesh = _bike_mesh
		bike.transform = _bike_fit
		bike.material_override = _bike_mats[mat_idx]
		bike.visibility_range_end = VIEW_END + 10.0
		node.add_child(bike)
		var skel: Skeleton3D = Lib.spawn(model)
		var body: MeshInstance3D = skel.get_node("Body")
		body.visibility_range_end = VIEW_END
		Lib.set_look(body, look)
		var pose := _riding_pose(model, s)
		for k in Lib.BONE_COUNT:
			skel.set_bone_pose_rotation(k, pose["rot"][k])
		skel.set_bone_pose_position(0, pose["hips"])
		skel.scale = Vector3(s, s, s)
		skel.position = pose["offset"]
		node.add_child(skel)
		riders.append({
			"node": node, "speed": rng.randf_range(speed_range.x, speed_range.y),
			"offset": total * (i + rng.randf_range(0.1, 0.9)) / count,
			"lat": lane_offset + rng.randf_range(-0.28, 0.28), "lean": 0.0, "seg": 0,
		})


func _pick(rng: RandomNumberGenerator) -> String:
	var total_w := 0.0
	for p in RIDER_POOL:
		total_w += p[1]
	var r := rng.randf() * total_w
	for p in RIDER_POOL:
		r -= p[1]
		if r <= 0.0:
			return p[0]
	return RIDER_POOL[0][0]


## Moves riders along the lane; delta 0 freezes everything (menu pause).
func advance(delta: float, focus: Vector3) -> void:
	if delta > 0.0:
		elapsed += delta
	var segs := path.size() if closed else path.size() - 1
	for r in riders:
		if _primed and delta <= 0.0:
			break
		var roff: float = r["offset"]
		var rspd: float = r["speed"]
		var lat: float = r["lat"]
		var s: float = fposmod(roff + elapsed * rspd, total)
		var si: int = r["seg"]
		if si >= segs or s + 2.0 < cum[si]:
			si = 0
		while si < segs - 1 and s >= cum[si + 1]:
			si += 1
		r["seg"] = si
		var a := path[si]
		var b := path[(si + 1) % path.size()]
		var seg_d := cum[si + 1] - cum[si]
		var t := (s - cum[si]) / maxf(seg_d, 0.001)
		var dir := (b - a) / maxf(seg_d, 0.001)
		var p: Vector2 = a.lerp(b, t) + Vector2(-dir.y, dir.x) * lat
		var wp := Vector3(p.x, road_y, p.y)
		var dx := wp.x - focus.x
		var dz := wp.z - focus.z
		if _primed and dx * dx + dz * dz > UPDATE_R2:
			continue
		var yaw := atan2(dir.x, dir.y)
		# lean into upcoming bends (look 4 m ahead along the path)
		if delta > 0.0:
			var s2 := fposmod(s + 4.0, total)
			var p2 := _sample(s2)
			var yaw2 := atan2(p2.x, p2.y)
			var bend := wrapf(yaw2 - yaw, -PI, PI)
			var target := clampf(bend * 0.75, -0.34, 0.34)
			r["lean"] = lerpf(r["lean"], target, 1.0 - exp(-delta * 4.0))
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), -float(r["lean"]))
		r["node"].transform = Transform3D(basis, wp)
	_primed = true


func _sample(s: float) -> Vector2:
	var segs := path.size() if closed else path.size() - 1
	for i in segs:
		if s <= cum[i + 1] or i == segs - 1:
			var a := path[i]
			var b := path[(i + 1) % path.size()]
			var f := clampf((s - cum[i]) / maxf(cum[i + 1] - cum[i], 0.001), 0.0, 1.0)
			return a.lerp(b, f)
	return path[0]


# ------------------------------------------------------------- riding pose --
## Procedural astride pose: torso leans to the bars, 2-bone IK puts hands on the grips
## and feet on the forward pegs. Returns {"rot": [17 quats], "hips": Vector3, "offset": Vector3}.
func _riding_pose(model: String, s: float) -> Dictionary:
	var key := "%s:%.2f" % [model, s]
	if _poses.has(key):
		return _poses[key]
	var skel: Skeleton3D = Lib.spawn(model)
	var rest := []
	for i in Lib.BONE_COUNT:
		rest.append(skel.get_bone_rest(i).origin)
	skel.free()
	var hy: float = rest[0].y
	# seat / grips / pegs in bike space (bike scaled to BIKE_LEN, wheels on y=0)
	var offset := Vector3(0.0, 0.84 - hy * s, -0.10)
	var to_model := func(p: Vector3) -> Vector3:
		return (p - offset) / s
	var q := []
	q.resize(Lib.BONE_COUNT)
	for i in Lib.BONE_COUNT:
		q[i] = Quaternion.IDENTITY
	var q_spine := Quaternion(Vector3.RIGHT, 0.17)
	var q_chest := Quaternion(Vector3.RIGHT, 0.15)
	q[Lib.B_SPINE] = q_spine
	q[Lib.B_CHEST] = q_chest
	q[Lib.B_NECK] = Quaternion(Vector3.RIGHT, -0.08)
	q[Lib.B_HEAD] = Quaternion(Vector3.RIGHT, -0.16)
	var chest_rot: Quaternion = q_spine * q_chest
	var spine_o: Vector3 = rest[0] + rest[1]
	var chest_o: Vector3 = spine_o + q_spine * rest[2]
	# arms: reach the grips
	for side in [1.0, -1.0]:
		var ua: int = Lib.B_UARM_L if side > 0.0 else Lib.B_UARM_R
		var la: int = Lib.B_LARM_L if side > 0.0 else Lib.B_LARM_R
		var shoulder: Vector3 = chest_o + chest_rot * rest[ua]
		var wrist: Vector3 = to_model.call(Vector3(0.36 * side, 1.0, 0.43))
		_ik_limb(q, rest, ua, la, shoulder, wrist, chest_rot, Vector3(0.55 * side, -0.8, -0.15))
	# legs: knees forward and out, feet on the pegs
	for side in [1.0, -1.0]:
		var ul: int = 11 if side > 0.0 else 14
		var ll: int = 12 if side > 0.0 else 15
		var ft: int = 13 if side > 0.0 else 16
		var hip: Vector3 = rest[0] + rest[ul]
		var ankle: Vector3 = to_model.call(Vector3(0.29 * side, 0.34, 0.22))
		var shin_world: Quaternion = _ik_limb(q, rest, ul, ll, hip, ankle, Quaternion.IDENTITY, Vector3(0.5 * side, 0.75, 0.45))
		# keep the sole roughly parallel to the road
		q[ft] = shin_world.inverse()
	var pose := {"rot": q, "hips": rest[0], "offset": offset}
	_poses[key] = pose
	return pose


## Two-bone IK for the chain bone_a -> bone_b (rest offsets are the limb segments).
## Writes local rotations for both bones into `q`; returns the world rotation of bone_b.
func _ik_limb(q: Array, rest: Array, bone_a: int, bone_b: int, root: Vector3, target: Vector3, parent_rot: Quaternion, pole: Vector3) -> Quaternion:
	# bone_b's rest offset is the upper segment; the next bone's offset is the lower segment + end effector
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
