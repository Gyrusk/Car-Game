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
## (CC BY 4.0) posed astride by scripts/traffic_riders.gd (2-bone IK to saddle / grips / pegs,
## shared with the traffic fleet's motorcycles). Follows the same determinism, pause and
## distance-culling rules as pedestrians.gd.

const Ride = preload("res://scripts/traffic_riders.gd")
const Lib = preload("res://scripts/citizens_lib.gd")

const VIEW_END := 95.0
const UPDATE_R2 := 130.0 * 130.0

## Disabled by default: all traffic motorcycles in scripts/traffic.gd now carry
## posed riders from this same traffic_riders.gd helper, and the separate loops
## conflicted with overtaking traffic (0.18 m near-misses). main.gd's calls are
## harmless no-ops; the wiring can be removed there. Set `enabled = true` before
## setup() only for isolated visual probes.
var enabled := false
var riders := []
var path := PackedVector2Array()
var cum := PackedFloat32Array()
var total := 0.0
var closed := true
var elapsed := 0.0
var road_y := 0.12
var _primed := false


func _init() -> void:
	Lib.ensure()
	Ride.bike_mesh()


## centerline: world-space Vector2(x, z) points along the direction of travel.
## lane_offset: metres to the side the bikes keep (offset along Vector2(-dir.y, dir.x)).
func setup(centerline: PackedVector2Array, closed_loop: bool = true, count: int = 10, seed: int = 20261, lane_offset: float = 2.3, speed_range: Vector2 = Vector2(7.5, 11.0), y: float = 0.12) -> void:
	if not enabled:
		riders.clear()
		return
	path = centerline
	closed = closed_loop
	# city-grid asphalt is world height + 0.12 m (world.gd ROAD_CITY lift); older callers
	# pass 0.13/0.14 - keep the wheels on the actual road surface.
	road_y = 0.12 if absf(y - 0.12) < 0.05 else y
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
		var model := Ride.pick_model(rng)
		var look := Lib.random_look(model, rng)
		var s := rng.randf_range(0.94, 1.02)
		var mat_idx := rng.randi() % Ride.bike_mat_count()
		var node := Node3D.new()
		add_child(node)
		var bike := MeshInstance3D.new()
		bike.mesh = Ride.bike_mesh()
		bike.transform = Ride.bike_fit()
		bike.material_override = Ride.bike_material(mat_idx)
		bike.visibility_range_end = VIEW_END + 10.0
		node.add_child(bike)
		Ride.add_rider(node, model, s, look, false, VIEW_END)
		# every third filtering bike carries a pillion
		if i % 3 == 2:
			var p_model := Ride.pick_model(rng, true)
			var p_look := Lib.random_look(p_model, rng)
			Ride.add_rider(node, p_model, s * rng.randf_range(0.9, 0.97), p_look, true, VIEW_END)
		riders.append({
			"node": node, "speed": rng.randf_range(speed_range.x, speed_range.y),
			"offset": total * (i + rng.randf_range(0.1, 0.9)) / count,
			"lat": lane_offset + rng.randf_range(-0.28, 0.28), "lean": 0.0, "seg": 0,
		})


## Moves riders along the lane; delta 0 freezes everything (menu pause).
func advance(delta: float, focus: Vector3) -> void:
	if riders.is_empty():
		return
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
		# lean into upcoming bends (look 4 m ahead along the path and compare tangents)
		if delta > 0.0:
			var s2 := fposmod(s + 4.0, total)
			var tan0 := _sample(s + 0.6) - _sample(s)
			var tan1 := _sample(s2 + 0.6) - _sample(s2)
			var yaw_next := atan2(tan1.x, tan1.y)
			var bend := wrapf(yaw_next - atan2(tan0.x, tan0.y), -PI, PI)
			var target := clampf(bend * 0.62, -0.30, 0.30)
			r["lean"] = lerpf(r["lean"], target, 1.0 - exp(-delta * 4.0))
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), -float(r["lean"]))
		r["node"].transform = Transform3D(basis, wp)
	_primed = true


func _sample(s: float) -> Vector2:
	var segs := path.size() if closed else path.size() - 1
	var ss := fposmod(s, total) if closed else clampf(s, 0.0, total)
	for i in segs:
		if ss <= cum[i + 1] or i == segs - 1:
			var a := path[i]
			var b := path[(i + 1) % path.size()]
			var f := clampf((ss - cum[i]) / maxf(cum[i + 1] - cum[i], 0.001), 0.0, 1.0)
			return a.lerp(b, f)
	return path[0]
