extends Node3D
## Indian city traffic: 192 vehicles on paired left-hand circuits with
## car-following, corner slowing, signal-controlled junctions, safe overtaking,
## brake/indicator lamps, rider-carrying motorcycles, player yielding and
## mass-based player collision response.

class Vehicle:
	var route: Curve2D
	var ahead: int
	var behind: int
	var overtaking := false
	var merging := false
	var pass_ahead_idx := -1
	var model: Node3D
	var distance := 0.0
	var speed := 0.0
	var cruise := 0.0
	var half_length := 0.0
	var radius := 0.0
	var mass := 1200.0
	var pos := Vector2.ZERO
	var base_pos := Vector2.ZERO
	var heading := Vector2.ZERO
	var kind := 0
	var lane_offset := 0.0
	var target_offset := 0.0
	var overtake_timer := 0.0
	var braking := false
	var indicator := 0.0 # -1 left, 1 right
	var blocker_time := 0.0
	var blocked_recheck := 0.0
	var stun := 0.0
	var length := 1.0
	var tail_lamp: MeshInstance3D
	var brake_boost := 1.0
	var lateral_hold := false
	# per-contact-tick samples for continuous (swept) player collision
	var contact_pos := Vector2.ZERO
	var contact_heading := Vector2.ZERO
	var contact_valid := false

	func update_pose(dt: float) -> void:
		distance = fposmod(distance, length)
		base_pos = route.sample_baked(distance)
		var fwd := route.sample_baked(fposmod(distance + 0.8, length))
		heading = (fwd - base_pos).normalized()
		if lane_offset != target_offset and not lateral_hold:
			lane_offset = move_toward(lane_offset, target_offset, dt * 1.1)
			if absf(lane_offset - target_offset) < 0.0001:
				lane_offset = target_offset
		var left := Vector2(heading.y, -heading.x)
		pos = base_pos + left * lane_offset
		model.position = Vector3(pos.x, 0.12, pos.y)
		model.rotation.y = atan2(heading.x, heading.y)

var fleet: Array[Vehicle] = []
const Models = preload("res://scripts/models.gd")
const TrafficRiders = preload("res://scripts/traffic_riders.gd")
const FLEET_MODELS := ["indian-state-transport-bus", "indian-auto-rickshaw", "black-cruiser-motorcycle", "realistic-modern-car", "blue-hatchback-car", "classic-indian-sedan-car", "compact-suv", "indian-decorated-truck"]
const HEIGHTS := [3.2, 1.78, 1.13, 1.46, 1.51, 1.59, 1.69, 3.15]
const HALF_LEN := [5.2, 1.35, 1.0, 2.05, 2.0, 2.05, 2.05, 3.7]
const RADIUS := [1.25, 0.72, 0.36, 0.87, 0.86, 0.86, 0.87, 1.13]
const LENGTHS := [10.4, 2.7, 2.0, 4.4, 4.1, 4.4, 4.35, 7.4]
const WIDTHS := [2.55, 1.42, 0.82, 1.82, 1.78, 1.80, 1.84, 2.55]
const CRUISE := [7.8, 8.8, 10.6, 11.0, 10.2, 9.9, 10.3, 7.4]
const MASSES := [12000.0, 650.0, 190.0, 1350.0, 1050.0, 1150.0, 1650.0, 9000.0]
var _time := 0.0
const JUNCTIONS := [-240.0, -160.0, -80.0, 0.0, 80.0, 160.0, 240.0]

# Player spawn: the streets beside it start clear and with rider-carrying bikes in view.
const SPAWN := Vector2(-157.35, -140.0)
const SPAWN_FWD := Vector2(0.0, 1.0)
const RIDER_VIEW_END := 120.0
const JUNCTION_HALF := 6.0
const STOP_MARGIN := 1.2
# Per-kind lamp target positions in fitted local space: [x, y, sx, sy, sz].
# Z is snapped to the real mesh surface (rear-most / front-most vertex near x,y)
# in _lamp_anchors() so lamps sit flush on the body instead of floating.
const LAMP_LAYOUT := [
	{"tail": [[-0.78, 1.10, 0.32, 0.12, 0.03], [0.78, 1.10, 0.32, 0.12, 0.03]], "head": [[-0.82, 0.97, 0.26, 0.10, 0.03], [0.82, 0.97, 0.26, 0.10, 0.03]]},
	{"tail": [[-0.39, 0.98, 0.14, 0.075, 0.028], [0.39, 0.98, 0.14, 0.075, 0.028]], "head": [[0.0, 0.88, 0.15, 0.10, 0.032]]},
	{"tail": [[0.0, 0.60, 0.10, 0.045, 0.02]], "head": []},
	{"tail": [[-0.58, 0.86, 0.30, 0.075, 0.026], [0.58, 0.86, 0.30, 0.075, 0.026]], "head": [[-0.62, 0.70, 0.25, 0.075, 0.026], [0.62, 0.70, 0.25, 0.075, 0.026]]},
	{"tail": [[-0.55, 0.88, 0.27, 0.075, 0.026], [0.55, 0.88, 0.27, 0.075, 0.026]], "head": [[-0.58, 0.68, 0.23, 0.075, 0.026], [0.58, 0.68, 0.23, 0.075, 0.026]]},
	{"tail": [[-0.55, 0.90, 0.27, 0.075, 0.026], [0.55, 0.90, 0.27, 0.075, 0.026]], "head": [[-0.58, 0.72, 0.23, 0.075, 0.026], [0.58, 0.72, 0.23, 0.075, 0.026]]},
	{"tail": [[-0.60, 1.00, 0.28, 0.08, 0.026], [0.60, 1.00, 0.28, 0.08, 0.026]], "head": [[-0.62, 0.80, 0.25, 0.08, 0.026], [0.62, 0.80, 0.25, 0.08, 0.026]]},
	{"tail": [[-0.79, 1.07, 0.28, 0.11, 0.03], [0.79, 1.07, 0.28, 0.11, 0.03]], "head": [[-0.83, 0.95, 0.26, 0.10, 0.03], [0.83, 0.95, 0.26, 0.10, 0.03]]},
]
# Traffic dynamics / collision tuning
const AI_STEP := 1.0 / 60.0
const MIN_GAP := 0.85           # minimum bumper gap kept behind same-band traffic
const LAT_MARGIN := 0.24        # lateral clearance for "same lane band"
const PASS_OFFSET := -2.48      # passing lane center offset (stays on our side of the centerline)
const MAX_SEP_PER_TICK := 0.075 # positional correction cap for player contacts (m/tick)
const TRAFFIC_IMPACT_E := 0.06  # low restitution car-vs-traffic
const TRAFFIC_IMPACT_TORQUE := 0.8
const CONTACT_RANGE2 := 13.5 * 13.5

var lamps := ShaderMaterial.new()
var accumulated := 0.0
var _peak_material: StandardMaterial3D
var _player_prev := Vector2.ZERO
var _player_prev_valid := false


func build() -> void:
	lamps.shader = Shader.new()
	lamps.shader.code = """
shader_type spatial;
uniform float brightness;
instance uniform vec4 tint : source_color;
instance uniform float boost;
void fragment() {
	ALBEDO = tint.rgb * 0.35;
	EMISSION = tint.rgb * brightness * boost;
	ROUGHNESS = 0.5;
}
"""
	var bike_counter := 0
	for extent in [80, 160, 240]:
		for dir in [-1, 1]:
			var path := Curve2D.new()
			var radius: float = extent - dir * 2.65
			var bend: float = 8.0 - dir * 2.65
			for corner in 4:
				var rot: float = -dir * corner * PI / 2
				var center := Vector2(-radius + bend, dir * (radius - bend)).rotated(rot)
				for k in 13:
					path.add_point(center + Vector2(-bend, 0).rotated(rot - dir * k * PI / 24))
			path.add_point(path.get_point_position(0))
			var first := fleet.size()
			var count: int = extent / 5
			var route_len := path.get_baked_length()
			var spacing := route_len / count
			var kinds := []
			for k in count:
				var kk := (k * 3 + first) % 8
				if k % 19 == 0:
					kk = 7
				elif k % 11 == 5:
					kk = 1
				kinds.append(kk)
			# Initial spacing: pick a phase on routes through the spawn so the start is clear
			# and rider-carrying motorcycles are visible ahead / oncoming.
			var entries := []
			var showcase := {}
			var near := _route_near_spawn(path, route_len)
			var base_phase := 0.9
			if not near.is_empty():
				var s0: float = near["s0"]
				var tan: Vector2 = near["tan"]
				var same_dir := tan.dot(SPAWN_FWD) > 0.6
				var oncoming := tan.dot(SPAWN_FWD) < -0.6
				if same_dir or oncoming:
					var best_shift := 0.0
					var best_score := -1e9
					var shift := 0.0
					while shift < spacing:
						var ok := true
						var ahead_min := 1e9
						var behind_max := -1e9
						for k in count:
							var d: float = fposmod((k + base_phase) * spacing + shift, route_len)
							var pp := path.sample_baked(d)
							if pp.distance_to(SPAWN) < 9.5:
								ok = false
								break
							var dz := pp.y - SPAWN.y
							var dx := pp.x - SPAWN.x
							if same_dir:
								if absf(dx) < 2.8:
									if dz > 0.0:
										ahead_min = minf(ahead_min, dz)
									else:
										behind_max = maxf(behind_max, dz)
							else:
								if absf(dx) < 6.0 and dz > 0.0:
									ahead_min = minf(ahead_min, dz)
						if ok:
							var score := -absf(ahead_min - 23.5) if same_dir else -absf(ahead_min - 17.0)
							if same_dir:
								if behind_max > -8.5:
									score -= 1000.0
							else:
								if behind_max > -11.0:
									score -= 1000.0
							if ahead_min < 13.0:
								score -= 1000.0
							if score > best_score:
								best_score = score
								best_shift = shift
						shift += 0.25
					if best_score > -1e8:
						for k in count:
							var d: float = fposmod((k + base_phase) * spacing + best_shift, route_len)
							entries.append([d, k])
						entries.sort_custom(func(a, b): return a[0] < b[0])
						for e in entries:
							var d: float = e[0]
							var k: int = e[1]
							var pp := path.sample_baked(d)
							var dz := pp.y - SPAWN.y
							var dx := pp.x - SPAWN.x
							if same_dir:
								if dz > 0.0 and dz < 86.0 and absf(dx) < 3.2:
									kinds[k] = 2
									showcase[k] = {"pillion": dz < 42.0}
							else:
								if dz > 0.0 and dz < 28.0 and absf(dx) < 6.5:
									kinds[k] = 2
									showcase[k] = {"pillion": false}
			if entries.is_empty():
				for k in count:
					entries.append([fposmod((k + base_phase) * spacing, route_len), k])
				entries.sort_custom(func(a, b): return a[0] < b[0])
			for e in entries:
				var dist: float = e[0]
				var k: int = e[1]
				var car := Vehicle.new()
				var kind: int = kinds[k]
				car.route = path
				car.length = route_len
				car.distance = dist
				car.kind = kind
				car.cruise = CRUISE[kind] * (0.92 + 0.16 * fposmod(k * 0.37 + first * 0.11, 1.0))
				car.half_length = HALF_LEN[kind]
				car.radius = RADIUS[kind]
				car.mass = MASSES[kind]
				car.model = Node3D.new()
				add_child(car.model)
				var dims := Vector3(WIDTHS[kind], HEIGHTS[kind], LENGTHS[kind])
				var model_mi := MeshInstance3D.new()
				model_mi.mesh = TrafficRiders.fleet_mesh(kind, FLEET_MODELS[kind], dims)
				model_mi.transform = TrafficRiders.fleet_fit(kind, FLEET_MODELS[kind], dims)
				model_mi.lod_bias = 0.68
				model_mi.visibility_range_end = 195
				model_mi.visibility_range_end_margin = 6.0
				car.model.add_child(model_mi)
				var lamp_pair := add_lights(car.model, dims, kind)
				if lamp_pair.size() > 0:
					car.tail_lamp = lamp_pair[0]
				if kind == 2:
					var rng := RandomNumberGenerator.new()
					rng.seed = 50000 + bike_counter * 97
					var pillion := false
					if showcase.has(k):
						pillion = showcase[k]["pillion"]
					else:
						pillion = rng.randf() < 0.32
					TrafficRiders.add_random_rider(car.model, rng, false, RIDER_VIEW_END)
					if pillion:
						TrafficRiders.add_random_rider(car.model, rng, true, RIDER_VIEW_END)
					bike_counter += 1
				car.update_pose(0.0)
				car.contact_pos = car.pos
				car.contact_heading = car.heading
				car.contact_valid = true
				fleet.append(car)
			for k in count:
				fleet[first + k].ahead = first + (k + 1) % count
				fleet[first + k].behind = first + (k - 1 + count) % count


func _route_near_spawn(path: Curve2D, length: float) -> Dictionary:
	var s0 := path.get_closest_offset(SPAWN)
	var p0 := path.sample_baked(s0)
	if p0.distance_to(SPAWN) > 8.5:
		return {}
	var tan := path.sample_baked(fposmod(s0 + 1.0, length)) - path.sample_baked(fposmod(s0 - 1.0 + length, length))
	if tan.length_squared() < 1e-8:
		return {}
	return {"s0": s0, "tan": tan.normalized()}


func set_atmosphere(night: float, wet: float) -> void:
	lamps.set_shader_parameter("brightness", 0.12 + 2.7 * night)


## 0 = green, 1 = amber, 2 = red for a junction and travel axis (true = north-south)
func _signal_state(jx: float, jz: float, ns: bool) -> int:
	var ix := int(round(jx / 80.0))
	var iz := int(round(jz / 80.0))
	var phase: float = fposmod(_time + (ix + iz) * 3.0, 28.0)
	# 0..11 NS green, 11..14 NS amber, 14..25 EW green, 25..28 EW amber
	if ns:
		if phase < 11.0: return 0
		if phase < 14.0: return 1
		return 2
	else:
		if phase < 14.0: return 2
		if phase < 25.0: return 0
		if phase < 28.0: return 1
		return 2


func _signal_cap(car: Vehicle) -> float:
	# max permitted speed (m/s) for the next junction, or INF if clear.
	# The stop line keeps the whole vehicle outside the 6 m junction box + 1.2 m.
	var h := car.heading
	var right := Vector2(-h.y, h.x)
	var ns := absf(h.y) >= absf(h.x)
	var stop_dist := JUNCTION_HALF + car.half_length + STOP_MARGIN
	var x0: float = floorf(car.pos.x / 80.0) * 80.0
	var z0: float = floorf(car.pos.y / 80.0) * 80.0
	for jx in [x0, x0 + 80.0]:
		if absf(jx) > 240.5:
			continue
		for jz in [z0, z0 + 80.0]:
			if absf(jz) > 240.5:
				continue
			var dx: float = jx - car.pos.x
			var dz: float = jz - car.pos.y
			var along: float = dx * h.x + dz * h.y
			if along < 1.0 or along > 28.0:
				continue
			if absf(dx * right.x + dz * right.y) > 5.0:
				continue
			var st := _signal_state(jx, jz, ns)
			if st == 0:
				continue
			if st == 1:
				# amber: stop if we can brake comfortably before the stop line;
				# otherwise proceed so the whole vehicle clears the junction.
				var brake_dist: float = car.speed * car.speed / 8.0
				if along < stop_dist + brake_dist:
					continue
			if along <= stop_dist:
				# already past the stop line: clear the junction, don't stop inside it
				continue
			var gap := along - stop_dist
			return sqrt(maxf(0.0, 2.0 * 3.2 * gap))
	return INF


func _signed_along(a: Vehicle, b: Vehicle) -> float:
	var l := a.length
	return fposmod(b.distance - a.distance + l * 0.5, l) - l * 0.5


func _near(lane: float, a_kind: int, b: Vehicle) -> bool:
	return absf(lane - b.lane_offset) < (WIDTHS[a_kind] + WIDTHS[b.kind]) * 0.5 + LAT_MARGIN


func _lead_ahead(idx: int, lane: float) -> int:
	var car := fleet[idx]
	var i := car.ahead
	for step in fleet.size():
		if i == idx:
			return -1
		var o := fleet[i]
		if _near(lane, car.kind, o):
			if _signed_along(car, o) > 0.0:
				return i
		i = o.ahead
	return -1


func _lead_behind(idx: int, lane: float) -> int:
	var car := fleet[idx]
	var i := car.behind
	for step in fleet.size():
		if i == idx:
			return -1
		var o := fleet[i]
		if _near(lane, car.kind, o):
			if _signed_along(car, o) < 0.0:
				return i
		i = o.behind
	return -1


## Swap car `idx` ahead of its current leader in the circular order list.
func _swap_with_ahead(idx: int) -> bool:
	var car := fleet[idx]
	var a_idx := car.ahead
	if a_idx == idx:
		return false
	var a := fleet[a_idx]
	var f_idx := a.ahead
	var b_idx := car.behind
	if f_idx == idx or b_idx == idx:
		return false
	fleet[b_idx].ahead = a_idx
	a.behind = b_idx
	a.ahead = idx
	car.behind = a_idx
	car.ahead = f_idx
	fleet[f_idx].behind = idx
	return true


## Keep the moved vehicle's position in the circular order list valid so every
## following update in the same AI step sees the true spatial order.
func _bubble_forward(idx: int) -> void:
	var guard := 0
	while guard < 8:
		var car := fleet[idx]
		var a_idx := car.ahead
		if a_idx == idx:
			return
		if _signed_along(car, fleet[a_idx]) >= 0.0:
			return
		if not _swap_with_ahead(idx):
			return
		guard += 1


## Keep each route's circular order sorted by distance along the road.
func _normalize_order() -> void:
	for pass_i in 3:
		var any := false
		for idx in fleet.size():
			var guard := 0
			while guard < 8:
				var car := fleet[idx]
				var a_idx := car.ahead
				if a_idx == idx:
					break
				if _signed_along(car, fleet[a_idx]) >= 0.0:
					break
				if not _swap_with_ahead(idx):
					break
				any = true
				guard += 1
		if not any:
			break


func tick(dt: float, player: CarSim) -> void:
	_time += dt
	if dt <= 0.0 or player == null:
		return
	var p_cur := Vector2(player.px, player.pz)
	var teleport := (not _player_prev_valid) or p_cur.distance_to(_player_prev) > 4.0
	accumulated += dt
	var steps := 0
	while accumulated >= AI_STEP - 0.0005 and steps < 4:
		var step_dt: float = minf(accumulated, 0.05)
		accumulated -= step_dt
		_ai_step(step_dt, player, p_cur)
		steps += 1
	# Traffic thinks at 60 Hz but the car and renderer sample at 120 Hz.
	# Fill the intervening tick visually without advancing contact state.
	if steps == 0 and accumulated < AI_STEP:
		for vehicle in fleet:
			if vehicle.pos.distance_squared_to(p_cur) < 10000.0:
				var shown := vehicle.pos + vehicle.heading * vehicle.speed * accumulated
				vehicle.model.position = Vector3(shown.x, 0.12, shown.y)
	if accumulated > 0.1:
		accumulated = 0.0
	var pushed := _resolve_player_contacts(player, p_cur, teleport)
	if pushed and player.has_method("_collide"):
		# Never let a traffic push leave the player inside a wall / building.
		player._collide()
	_player_prev = Vector2(player.px, player.pz)
	_player_prev_valid = true


func _ai_step(step_dt: float, player: CarSim, p: Vector2) -> void:
	_normalize_order()
	for idx in fleet.size():
		_update_vehicle(idx, step_dt, player, p)


func _update_vehicle(idx: int, dt: float, player: CarSim, p: Vector2) -> void:
	var car: Vehicle = fleet[idx]
	var length := car.length
	if car.stun > 0.0:
		car.stun = maxf(0.0, car.stun - dt)
	if car.blocked_recheck > 0.0:
		car.blocked_recheck = maxf(0.0, car.blocked_recheck - dt)
	var stunned := car.stun > 0.0
	if car.overtaking and not stunned:
		_overtake_decide(idx, car, dt)
	# Effective leader in our current lateral band (a merging car uses the lane it is entering).
	var band_lane: float = 0.0 if (car.overtaking and car.merging) else car.lane_offset
	var lead_idx := _lead_ahead(idx, band_lane)
	var lead: Vehicle = fleet[lead_idx] if lead_idx >= 0 else null
	var gap := 1e9
	if lead != null:
		gap = _signed_along(car, lead) - car.half_length - lead.half_length
	var target := car.cruise
	var sig := INF
	var p_along := -1.0
	var p_lat := 999.0
	var gap_p := 999.0
	var cap_lat := 0.0
	var yield_lat := 0.0
	if stunned:
		target = 0.0
	else:
		if lead != null:
			target = minf(target, lead.speed + (gap - 2.0 - car.speed * 0.95) * 0.7)
			if gap < 0.6:
				target = 0.0
		var future := car.route.sample_baked(fposmod(car.distance + 10.0, length))
		if (future - car.base_pos).normalized().dot(car.heading) < 0.95:
			target = minf(target, 4.4)
		sig = _signal_cap(car)
		if sig < target:
			target = sig
		# an aborted/unfinished pass falls back behind the target vehicle
		if car.overtaking and not car.merging and car.pass_ahead_idx >= 0 and car.pass_ahead_idx < fleet.size():
			var pv: Vehicle = fleet[car.pass_ahead_idx]
			if _signed_along(car, pv) >= 0.0 and (car.overtake_timer > 8.0 or (car.speed < 0.35 and sig < 0.5)):
				target = minf(target, maxf(0.0, pv.speed - 0.8))
		# yield to the player when the player is in our lane ahead (works on bends:
		# the player is projected onto a sampled lane-centre polyline ahead of us)
		if car.pos.distance_squared_to(p) < 3600.0:
			var pc := _player_corridor(car, player, p, length)
			if pc.x > 0.0:
				p_along = pc.x
				p_lat = pc.y
				gap_p = pc.z
				var half_sum: float = WIDTHS[car.kind] * 0.5 + float(player.spec["width"]) * 0.5
				yield_lat = half_sum + 0.30
				cap_lat = half_sum + 0.06
		if p_along > 0.0 and p_lat < yield_lat:
			var ycap := sqrt(maxf(0.0, 2.0 * 4.2 * maxf(0.0, gap_p - 1.0)))
			if ycap < target:
				target = ycap
		# overtaking: blocked behind a slower vehicle for a while -> safe pass
		if not car.overtaking and lead != null and lead.lane_offset > -0.5:
			var blocked := gap < 14.0 and lead.speed < car.cruise * 0.82 and car.speed < car.cruise * 0.9
			if blocked and car.stun <= 0.0:
				car.blocker_time += dt
			else:
				car.blocker_time = maxf(0.0, car.blocker_time - dt * 0.6)
			if car.blocker_time > 2.6 and sig == INF and car.blocked_recheck <= 0.0:
				if _try_start_overtake(idx, car, lead_idx, p, player):
					car.blocker_time = 0.0
				else:
					car.blocked_recheck = 0.8
					car.blocker_time = 2.6
		else:
			car.blocker_time = maxf(0.0, car.blocker_time - dt * 0.6)
	# speed integration / braking
	var prev_speed := car.speed
	var accel := 6.0 if target < car.speed else 2.2
	if stunned:
		accel = 7.5
	car.speed = move_toward(car.speed, maxf(0.0, target), dt * accel)
	car.braking = car.speed < prev_speed - 0.12 or (car.speed < 0.3 and target < 0.6) or stunned
	if car.tail_lamp != null:
		var want_boost := 2.3 if car.braking else 1.0
		if absf(car.brake_boost - want_boost) > 0.05:
			car.brake_boost = want_boost
			car.tail_lamp.set_instance_shader_parameter("boost", want_boost)
	var max_advance := car.speed * dt
	if lead != null:
		max_advance = minf(max_advance, maxf(0.0, gap - MIN_GAP))
	if p_along > 0.0 and p_lat < cap_lat:
		max_advance = minf(max_advance, maxf(0.0, gap_p - 0.55))
	# Don't sweep sideways into a player who is alongside/near the lane we are entering.
	car.lateral_hold = false
	if absf(car.lane_offset - car.target_offset) > 0.01 and car.pos.distance_squared_to(p) < 900.0:
		var off_h: float = car.route.get_closest_offset(p)
		var along_h: float = fposmod(off_h - car.distance + length * 0.5, length) - length * 0.5
		var proj_h: float = float(player.spec["length"]) * 0.5 + float(player.spec["width"]) * 0.5
		if absf(along_h) < car.half_length + proj_h + 0.9:
			var b_h: Vector2 = car.route.sample_baked(off_h)
			var t_h: Vector2 = car.route.sample_baked(fposmod(off_h + 0.5, length)) - car.route.sample_baked(fposmod(off_h - 0.5 + length, length))
			if t_h.length_squared() > 1e-8:
				t_h = t_h.normalized()
				var l_h := Vector2(t_h.y, -t_h.x)
				var pl_h := (p - b_h).dot(l_h)
				var band: float = (WIDTHS[car.kind] + float(player.spec["width"])) * 0.5 + 0.35
				if absf(pl_h - car.target_offset) < band:
					car.lateral_hold = true
	car.distance += max_advance
	car.update_pose(dt)
	_bubble_forward(idx)
	if car.overtaking:
		car.overtake_timer += dt


## Projects the player onto our lane-centre polyline up to 44 m ahead.
## Returns Vector3(along, lateral_distance, bumper_gap); along < 0 if not ahead.
func _player_corridor(car: Vehicle, player: CarSim, p: Vector2, length: float) -> Vector3:
	var best_d2 := 1e9
	var best_s := -1.0
	var prev_b := car.base_pos
	var s := 0.75
	while s <= 44.0:
		var b := car.route.sample_baked(fposmod(car.distance + s, length))
		var tan := b - prev_b
		if tan.length_squared() > 1e-8:
			tan = tan.normalized()
			var lft := Vector2(tan.y, -tan.x)
			var lc := b + lft * car.lane_offset
			var d2 := p.distance_squared_to(lc)
			if d2 < best_d2:
				best_d2 = d2
				best_s = s
		prev_b = b
		s += 2.0
	if best_s < 0.0 or best_d2 > 400.0:
		return Vector3(-1.0, 999.0, 999.0)
	# refine near the closest coarse sample
	var lo := maxf(0.2, best_s - 2.4)
	var hi := minf(44.5, best_s + 2.4)
	var best_d2f := 1e9
	var best_sf := best_s
	var best_lat := 999.0
	var best_tan := car.heading
	var fs := lo
	while fs <= hi + 0.001:
		var d := car.distance + fs
		var b0 := car.route.sample_baked(fposmod(d - 0.35, length))
		var bm := car.route.sample_baked(fposmod(d, length))
		var b1 := car.route.sample_baked(fposmod(d + 0.35, length))
		var tan := b1 - b0
		if tan.length_squared() > 1e-8:
			tan = tan.normalized()
			var lft := Vector2(tan.y, -tan.x)
			var lc := bm + lft * car.lane_offset
			var rel := p - lc
			var lat := absf(rel.dot(lft))
			var al := rel.dot(tan)
			var d2 := lat * lat + al * al
			if d2 < best_d2f:
				best_d2f = d2
				best_sf = fs
				best_lat = lat
				best_tan = tan
		fs += 0.5
	if best_d2f > 16.0:
		return Vector3(-1.0, 999.0, 999.0)
	var pl := float(player.spec["length"]) * 0.5
	var pw := float(player.spec["width"]) * 0.5
	var pf := Vector2(sin(player.yaw), cos(player.yaw))
	var pleft := Vector2(pf.y, -pf.x)
	var proj := absf(pf.dot(best_tan)) * pl + absf(pleft.dot(best_tan)) * pw
	var gap := best_sf - car.half_length - proj
	return Vector3(best_sf, best_lat, gap)


func _overtake_decide(idx: int, car: Vehicle, dt: float) -> void:
	if car.merging:
		if car.lane_offset < -0.55:
			var rb := _lead_behind(idx, 0.0)
			if rb >= 0:
				var rc := -_signed_along(car, fleet[rb]) - car.half_length - fleet[rb].half_length
				if rc < 0.25:
					car.merging = false
					car.target_offset = PASS_OFFSET
					car.indicator = -1.0
					return
			var rf0 := _lead_ahead(idx, 0.0)
			if rf0 >= 0:
				var fc0 := _signed_along(car, fleet[rf0]) - car.half_length - fleet[rf0].half_length
				if fc0 < 0.15:
					car.merging = false
					car.target_offset = PASS_OFFSET
					car.indicator = -1.0
					return
		if car.lane_offset > -0.12:
			car.overtaking = false
			car.merging = false
			car.pass_ahead_idx = -1
			car.target_offset = 0.0
			car.indicator = 0.0
			car.overtake_timer = 0.0
		return
	var rf := _lead_ahead(idx, 0.0)
	var front_clear := 999.0
	if rf >= 0:
		front_clear = _signed_along(car, fleet[rf]) - car.half_length - fleet[rf].half_length
	var rb2 := _lead_behind(idx, 0.0)
	var rear_clear := 999.0
	if rb2 >= 0:
		rear_clear = -_signed_along(car, fleet[rb2]) - car.half_length - fleet[rb2].half_length
	var pass_idx := car.pass_ahead_idx
	var passed_ok := true
	if pass_idx >= 0 and pass_idx < fleet.size() and pass_idx != idx:
		passed_ok = _signed_along(car, fleet[pass_idx]) < 0.0
	if passed_ok:
		if rear_clear >= 1.05 and front_clear >= 0.95:
			car.merging = true
			car.target_offset = 0.0
			car.indicator = 1.0
	else:
		# still approaching / alongside the vehicle we meant to pass: fall back
		# into a safe gap in lane 0 if the pass is taking too long or traffic stopped
		var abort := car.overtake_timer > 8.0 or (car.speed < 0.35 and _signal_cap(car) < 0.5)
		if abort and car.lane_offset <= -1.6 and front_clear >= 0.95 and rear_clear >= 1.3:
			car.merging = true
			car.target_offset = 0.0
			car.indicator = 1.0
			car.pass_ahead_idx = -1


func _try_start_overtake(idx: int, car: Vehicle, lead_idx: int, p: Vector2, player: CarSim) -> bool:
	if lead_idx < 0:
		return false
	if car.lane_offset < -0.25 or car.lane_offset > 0.25:
		return false
	var lead: Vehicle = fleet[lead_idx]
	if car.cruise <= lead.speed + 1.8:
		return false
	# Never pull out into the passing lane right next to a stopped/slow player ahead.
	var pc := _player_corridor(car, player, p, car.length)
	if pc.x > 0.0 and pc.x < 36.0 and pc.y < (WIDTHS[car.kind] + float(player.spec["width"])) * 0.5 + 0.5:
		return false
	if absf(PASS_OFFSET) < (WIDTHS[car.kind] + WIDTHS[lead.kind]) * 0.5 + 0.25 + 0.02:
		return false
	# room ahead of the vehicle being passed (do not overtake into a stopped queue)
	var front_idx := _lead_ahead(lead_idx, 0.0)
	if front_idx >= 0:
		var front: Vehicle = fleet[front_idx]
		var front_gap := _signed_along(lead, front) - lead.half_length - front.half_length
		if front_gap < LENGTHS[car.kind] + 6.0:
			return false
		if front.speed < lead.speed - 0.2 and front_gap < 30.0:
			return false
	# passing lane near us on this route
	var p_ahead := _lead_ahead(idx, PASS_OFFSET)
	if p_ahead >= 0:
		var clr := _signed_along(car, fleet[p_ahead]) - car.half_length - fleet[p_ahead].half_length
		if clr < 18.0 + car.cruise * 0.8:
			return false
	var p_behind := _lead_behind(idx, PASS_OFFSET)
	if p_behind >= 0:
		var clr2 := -_signed_along(car, fleet[p_behind]) - car.half_length - fleet[p_behind].half_length
		if clr2 < 10.0 + maxf(0.0, fleet[p_behind].speed - car.speed) * 2.5:
			return false
	if not _pass_lane_clear(idx, car):
		return false
	car.overtaking = true
	car.merging = false
	car.pass_ahead_idx = lead_idx
	car.target_offset = PASS_OFFSET
	car.indicator = -1.0
	car.overtake_timer = 0.0
	return true


## Checks the predicted passing-lane path against all vehicles on other routes
## (oncoming lanes, crossing streets) to avoid head-on / junction conflicts.
func _pass_lane_clear(idx: int, car: Vehicle) -> bool:
	var l: float = car.length
	var v_our: float = clampf(maxf(car.speed + 1.0, car.cruise * 0.9), 5.0, 16.0)
	var times: Array = [0.0, 0.6, 1.2, 1.9, 2.6, 3.4, 4.2, 5.1, 6.0, 7.0, 8.0]
	var ours := PackedVector2Array()
	var ours_tan := PackedVector2Array()
	for tv in times:
		var t: float = tv
		var d := fposmod(car.distance + v_our * t, l)
		var bp := car.route.sample_baked(d)
		var tp := (car.route.sample_baked(fposmod(d + 0.9, l)) - bp)
		if tp.length_squared() < 1e-8:
			tp = car.heading
		tp = tp.normalized()
		ours.append(bp + Vector2(tp.y, -tp.x) * PASS_OFFSET)
		ours_tan.append(tp)
	var car_wi: float = WIDTHS[car.kind]
	var car_len: float = LENGTHS[car.kind]
	for j in fleet.size():
		if j == idx:
			continue
		var o: Vehicle = fleet[j]
		if o.route == car.route:
			continue
		var reach: float = (v_our + maxf(o.speed, 5.0)) * 8.0 + 30.0
		if o.pos.distance_squared_to(car.pos) > reach * reach:
			continue
		var o_len := o.length
		var o_lat := o.lane_offset
		var lat_lim: float = (car_wi + WIDTHS[o.kind]) * 0.5 + 0.45
		var along_lim: float = (car_len + LENGTHS[o.kind]) * 0.5 + 0.7
		for ti in times.size():
			var t: float = times[ti]
			var od := fposmod(o.distance + o.speed * t, o_len)
			var ob := o.route.sample_baked(od)
			var ot := o.route.sample_baked(fposmod(od + 0.9, o_len)) - ob
			if ot.length_squared() < 1e-8:
				ot = o.heading
			ot = ot.normalized()
			var op := ob + Vector2(ot.y, -ot.x) * o_lat
			var rel := op - ours[ti]
			var tp2 := ours_tan[ti]
			var along := absf(rel.dot(tp2))
			var lat := absf(rel.dot(Vector2(tp2.y, -tp2.x)))
			if along < along_lim and lat < lat_lim:
				return false
	return true


## Deepest overlap between the player's 5-circle capsule and the NPC capsule.
## Returns Vector4(normal.x, normal.y, depth, sample_offset_along_forward).
func _deepest_contact(pos: Vector2, pyaw: float, pwidth: float, plen: float, opos: Vector2, oheading: Vector2, ohalf: float, orad: float) -> Vector4:
	var sy := sin(pyaw)
	var cy := cos(pyaw)
	var fwd := Vector2(sy, cy)
	var rad := pwidth * 0.5
	var half := maxf(0.0, plen * 0.5 - rad)
	var span := maxf(0.0, ohalf - orad)
	var best := Vector4(0.0, 0.0, 0.0, 0.0)
	var step := half * 0.5
	for i in 5:
		var off: float = -half + step * i
		var cc := pos + fwd * off
		var rel := cc - opos
		var t := clampf(rel.dot(oheading), -span, span)
		var q := opos + oheading * t
		var d := cc - q
		var dl := d.length()
		var depth := rad + orad - dl
		if depth > best.z:
			var n := Vector2.ZERO
			if dl > 1e-5:
				n = d / dl
			else:
				var fb := pos - opos
				if fb.length_squared() > 1e-8:
					n = fb.normalized()
				else:
					n = fwd
			best = Vector4(n.x, n.y, depth, off)
	return best


func _resolve_player_contacts(player: CarSim, p_cur: Vector2, teleport: bool) -> bool:
	var pushed := false
	for v in fleet:
		var d2 := v.pos.distance_squared_to(p_cur)
		if d2 > CONTACT_RANGE2:
			if v.contact_valid and v.pos.distance_squared_to(v.contact_pos) > 16.0:
				v.contact_valid = false
			continue
		var teleport_v := teleport
		if not v.contact_valid or v.contact_pos.distance_squared_to(v.pos) > 16.0:
			v.contact_pos = v.pos
			v.contact_heading = v.heading
			v.contact_valid = true
			teleport_v = true
		var pos := Vector2(player.px, player.pz)
		var w := float(player.spec["width"])
		var ln := float(player.spec["length"])
		var ct := _deepest_contact(pos, player.yaw, w, ln, v.pos, v.heading, v.half_length, v.radius)
		if ct.z > 0.0 and not teleport_v:
			var dp := pos - _player_prev
			var dv := v.pos - v.contact_pos
			var rel := dp - dv
			var rel_len := rel.length()
			if rel_len > 0.22 and rel_len < 6.0:
				var prev_ct := _deepest_contact(_player_prev, player.yaw, w, ln, v.contact_pos, v.contact_heading, v.half_length, v.radius)
				if prev_ct.z <= 0.0:
					# continuous sweep: find the first contact fraction along the relative motion
					var nsteps := clampi(int(ceil(rel_len / 0.4)), 4, 24)
					var s_hit := 1.0
					var s_prev := 0.0
					for k in range(1, nsteps + 1):
						var s := float(k) / float(nsteps)
						var pc_s := _player_prev + dp * s
						var pv_s := v.contact_pos + dv * s
						var vh_s := v.contact_heading.lerp(v.heading, s)
						if vh_s.length_squared() < 1e-8:
							vh_s = v.heading
						vh_s = vh_s.normalized()
						if _deepest_contact(pc_s, player.yaw, w, ln, pv_s, vh_s, v.half_length, v.radius).z > 0.0:
							s_hit = s
							break
						s_prev = s
					if s_hit < 1.0:
						var lo := s_prev
						var hi := s_hit
						for refine in 4:
							var mid := (lo + hi) * 0.5
							var pc_m := _player_prev + dp * mid
							var pv_m := v.contact_pos + dv * mid
							var vh_m := v.contact_heading.lerp(v.heading, mid)
							if vh_m.length_squared() < 1e-8:
								vh_m = v.heading
							vh_m = vh_m.normalized()
							if _deepest_contact(pc_m, player.yaw, w, ln, pv_m, vh_m, v.half_length, v.radius).z > 0.0:
								hi = mid
							else:
								lo = mid
						var back := 1.0 - hi
						var p_new := pos - rel * back
						var jump := p_new.distance_to(pos)
						if jump > 0.0 and jump < 2.5:
							player.px = p_new.x
							player.pz = p_new.y
							pushed = true
		var before := Vector2(player.px, player.pz)
		resolve(player, v)
		if Vector2(player.px, player.pz).distance_to(before) > 1e-6:
			pushed = true
		v.contact_pos = v.pos
		v.contact_heading = v.heading
		v.contact_valid = true
		p_cur = Vector2(player.px, player.pz)
	return pushed


## Resolves player-vs-vehicle contact: bounded positional separation and a
## mass-based impulse (with residual clamping) plus NPC stop/stun on impact.
func resolve(c: CarSim, other: Vehicle) -> void:
	if c == null or other == null:
		return
	var budget := MAX_SEP_PER_TICK
	var sy := sin(c.yaw)
	var cy := cos(c.yaw)
	var fwd := Vector2(sy, cy)
	var w := float(c.spec["width"])
	var ln := float(c.spec["length"])
	var rad := w * 0.5
	for iter in 4:
		if budget <= 0.0001:
			break
		var pos := Vector2(c.px, c.pz)
		var ct := _deepest_contact(pos, c.yaw, w, ln, other.pos, other.heading, other.half_length, other.radius)
		if ct.z <= 0.0004:
			break
		var n := Vector2(ct.x, ct.y)
		var push := minf(ct.z, budget)
		var cc := pos + fwd * float(ct.w)
		var cp := cc - n * rad
		var o := cp - pos
		var vw := Vector2(c.u * sy + c.v * cy, c.u * cy - c.v * sy)
		var vp := vw + Vector2(c.r * o.y, -c.r * o.x)
		var vnpc := other.heading * other.speed
		var vpn := (vp - vnpc).dot(n)
		if vpn < -0.02:
			var closing := -vpn
			var inv_mp := 1.0 / maxf(c.mass, 1.0)
			var inv_mn := 1.0 / maxf(other.mass, 1.0)
			var oc := o.y * n.x - o.x * n.y
			var iz := maxf(c.iz, 1.0)
			var ang := oc * oc / iz
			var j := (1.0 + TRAFFIC_IMPACT_E) * closing / (inv_mp + inv_mn + ang)
			var dv_npc := -j * inv_mn * n.dot(other.heading)
			var new_spd := other.speed + dv_npc
			if new_spd < 0.0 or new_spd > 32.0:
				new_spd = clampf(new_spd, 0.0, 32.0)
				inv_mn = 0.0
				j = (1.0 + TRAFFIC_IMPACT_E) * closing / maxf(inv_mp + ang, 1e-6)
			other.speed = new_spd
			vw += n * (j * inv_mp)
			c.r += oc * j / iz * TRAFFIC_IMPACT_TORQUE
			c.u = vw.x * sy + vw.y * cy
			c.v = vw.x * cy - vw.y * sy
			if closing > 0.3:
				c.impact = maxf(c.impact, closing)
				c.hit_pos = Vector3(cp.x, 0.72, cp.y)
				other.braking = true
				other.blocker_time = 0.0
				other.overtake_timer = 0.0
				if other.stun < 0.6:
					other.stun = maxf(other.stun, 1.5 + minf(closing, 9.0) * 0.14)
		if push > 0.0:
			pos += n * push
			budget -= push
			c.px = pos.x
			c.pz = pos.y


var _lamp_mesh_cache := {}
var _lamp_anchor_cache := {}

func _lamp_mesh(boxes: Array) -> ArrayMesh:
	if boxes.is_empty():
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in boxes:
		var bm := BoxMesh.new()
		bm.size = Vector3(b[3], b[4], b[5])
		st.append_from(bm, 0, Transform3D(Basis.IDENTITY, Vector3(b[0], b[1], b[2])))
	return st.commit()


## Exact vertical raycast against every triangle of the fitted mesh: returns the
## rear-most (front=false) or front-most (front=true) Z at local (x, y).
func _surface_z(faces: PackedVector3Array, x: float, y: float, front: bool) -> float:
	var best := -INF if front else INF
	var hit := false
	var n := faces.size()
	var i := 0
	while i + 2 < n:
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		i += 3
		var minx := minf(a.x, minf(b.x, c.x))
		var maxx := maxf(a.x, maxf(b.x, c.x))
		if x < minx or x > maxx:
			continue
		var miny := minf(a.y, minf(b.y, c.y))
		var maxy := maxf(a.y, maxf(b.y, c.y))
		if y < miny or y > maxy:
			continue
		var v0x := b.x - a.x
		var v0y := b.y - a.y
		var v1x := c.x - a.x
		var v1y := c.y - a.y
		var den := v0x * v1y - v1x * v0y
		if absf(den) < 1e-9:
			continue
		var v2x := x - a.x
		var v2y := y - a.y
		var u := (v2x * v1y - v1x * v2y) / den
		var v := (v0x * v2y - v2x * v0y) / den
		if u < -0.002 or v < -0.002 or u + v > 1.002:
			continue
		var z := a.z + u * (b.z - a.z) + v * (c.z - a.z)
		if not hit:
			best = z
			hit = true
		elif front:
			best = maxf(best, z)
		else:
			best = minf(best, z)
	return best if hit else 0.0


func _lamp_anchors(kind: int) -> Array:
	if _lamp_anchor_cache.has(kind):
		return _lamp_anchor_cache[kind]
	var layout: Dictionary = LAMP_LAYOUT[kind]
	var dims := Vector3(WIDTHS[kind], HEIGHTS[kind], LENGTHS[kind])
	var mesh := TrafficRiders.fleet_mesh(kind, FLEET_MODELS[kind], dims)
	var fit := TrafficRiders.fleet_fit(kind, FLEET_MODELS[kind], dims)
	var raw_faces := mesh.get_faces()
	var faces := PackedVector3Array()
	faces.resize(raw_faces.size())
	for i in raw_faces.size():
		faces[i] = fit * raw_faces[i]
	var boxes := {"tail": [], "head": []}
	for mode in ["tail", "head"]:
		var front: bool = mode == "head"
		for spec in layout[mode]:
			var x: float = spec[0]
			var y: float = spec[1]
			var sz: float = spec[4]
			var zs := _surface_z(faces, x, y, front)
			# bury the box in the body and leave its outer face ~4 mm proud
			var zc := (zs - sz * 0.5 + 0.004) if front else (zs + sz * 0.5 - 0.004)
			boxes[mode].append([x, y, zc, spec[2], spec[3], sz])
	var result := [_lamp_mesh(boxes["tail"]), _lamp_mesh(boxes["head"])]
	_lamp_anchor_cache[kind] = result
	return result


func add_lights(parent: Node3D, dims: Vector3, kind: int = 0) -> Array:
	# One merged rear-lamp mesh and one merged headlamp mesh per vehicle, placed
	# flush on the model's real rear/front surface.
	var key := clampi(kind, 0, LAMP_LAYOUT.size() - 1)
	var pair = _lamp_mesh_cache.get(key)
	if pair == null:
		pair = _lamp_anchors(key)
		_lamp_mesh_cache[key] = pair
	var tail: MeshInstance3D = null
	if pair[0] != null:
		tail = MeshInstance3D.new()
		tail.mesh = pair[0]
		tail.material_override = lamps
		tail.set_instance_shader_parameter("tint", Color(0.88, 0.09, 0.06))
		tail.set_instance_shader_parameter("boost", 1.0)
		tail.visibility_range_end = 80
		tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(tail)
	var head: MeshInstance3D = null
	if pair[1] != null:
		head = MeshInstance3D.new()
		head.mesh = pair[1]
		head.material_override = lamps
		head.set_instance_shader_parameter("tint", Color(1.0, 0.94, 0.82))
		head.set_instance_shader_parameter("boost", 1.0)
		head.visibility_range_end = 80
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(head)
	return [tail, head]
