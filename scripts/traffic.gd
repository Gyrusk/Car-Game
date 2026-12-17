extends Node3D
## Indian city traffic: 192 vehicles on paired left-hand circuits with
## car-following, corner slowing, signal-controlled junctions, overtaking,
## brake/indicator lamps, player yielding and per-vehicle collision shapes.

class Vehicle:
	var route: Curve2D
	var ahead: int
	var behind: int
	var overtaking := false
	var pass_ahead_idx := -1
	var model: Node3D
	var distance := 0.0
	var speed := 0.0
	var cruise := 0.0
	var half_length := 0.0
	var radius := 0.0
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
	var length := 1.0

	func update_pose(dt: float) -> void:
		distance = fposmod(distance, length)
		base_pos = route.sample_baked(distance)
		var fwd := route.sample_baked(fposmod(distance + 0.8, length))
		heading = (fwd - base_pos).normalized()
		if lane_offset != target_offset:
			lane_offset = move_toward(lane_offset, target_offset, dt * 1.1)
		var left := Vector2(heading.y, -heading.x)
		pos = base_pos + left * lane_offset
		model.position = Vector3(pos.x, 0.12, pos.y)
		model.rotation.y = atan2(heading.x, heading.y)

var fleet: Array[Vehicle] = []
const Models = preload("res://scripts/models.gd")
const FLEET_MODELS := ["indian-state-transport-bus", "indian-auto-rickshaw", "black-cruiser-motorcycle", "realistic-modern-car", "blue-hatchback-car", "classic-indian-sedan-car", "compact-suv", "indian-decorated-truck"]
const HEIGHTS := [3.2, 1.78, 1.13, 1.46, 1.51, 1.59, 1.69, 3.15]
const HALF_LEN := [5.2, 1.35, 1.0, 2.05, 2.0, 2.05, 2.05, 3.7]
const RADIUS := [1.25, 0.72, 0.36, 0.87, 0.86, 0.86, 0.87, 1.13]
const LENGTHS := [10.4, 2.7, 2.0, 4.4, 4.1, 4.4, 4.35, 7.4]
const WIDTHS := [2.55, 1.42, 0.82, 1.82, 1.78, 1.80, 1.84, 2.55]
const CRUISE := [7.8, 8.8, 10.6, 11.0, 10.2, 9.9, 10.3, 7.4]
var _time := 0.0
const JUNCTIONS := [-240.0, -160.0, -80.0, 0.0, 80.0, 160.0, 240.0]

var lamps := ShaderMaterial.new()
var accumulated := 0.0
var _peak_material: StandardMaterial3D


func build() -> void:
	lamps.shader = Shader.new()
	lamps.shader.code = """
shader_type spatial;
uniform float brightness;
instance uniform vec4 tint : source_color;
void fragment() {
	ALBEDO = tint.rgb;
	EMISSION = tint.rgb * brightness;
}
"""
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
			for k in count:
				var car := Vehicle.new()
				var kind := (k * 3 + first) % 8
				if k % 19 == 0:
					kind = 7
				elif k % 11 == 5:
					kind = 1
				car.route = path
				car.length = path.get_baked_length()
				car.distance = (k + 0.9) * car.length / count
				car.kind = kind
				car.cruise = CRUISE[kind] * (0.92 + 0.16 * fposmod(k * 0.37 + first * 0.11, 1.0))
				car.half_length = HALF_LEN[kind]
				car.radius = RADIUS[kind]
				car.model = Node3D.new()
				add_child(car.model)
				var dims := Vector3(WIDTHS[kind], HEIGHTS[kind], LENGTHS[kind])
				Models.place(car.model, FLEET_MODELS[kind], dims, Transform3D.IDENTITY, 195)
				add_lights(car.model, dims, kind)
				car.update_pose(0.0)
				fleet.append(car)
			for k in count:
				fleet[first + k].ahead = first + (k + 1) % count
				fleet[first + k].behind = first + (k - 1 + count) % count


func set_atmosphere(night: float, wet: float) -> void:
	lamps.set_shader_parameter("brightness", 0.45 + 3.0 * night)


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
	# returns max permitted speed (m/s) for the next junction, or INF if clear.
	# Only the four grid junctions surrounding the vehicle can be ahead of it.
	var h := car.heading
	var right := Vector2(-h.y, h.x)
	var ns := absf(h.y) >= absf(h.x)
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
			if along < 1.0 or along > 17.0:
				continue
			if absf(dx * right.x + dz * right.y) > 5.0:
				continue
			var st := _signal_state(jx, jz, ns)
			if st == 0:
				continue
			if st == 1 and along < 5.5:
				continue
			var gap := along - 5.5
			return sqrt(maxf(0.0, 2.0 * 3.2 * maxf(0.0, gap)))
	return INF


func tick(dt: float, player: CarSim) -> void:
	_time += dt
	# Update the route solver at 60 Hz. Contacts still use every 120 Hz
	# vehicle step so a collision cannot pass through on a skipped AI tick.
	accumulated += dt
	if accumulated < 1.0 / 60.0:
		var focus := Vector2(player.px, player.pz)
		for vehicle in fleet:
			if vehicle.pos.distance_squared_to(focus) < 64:
				resolve(player, vehicle)
		return
	var step_dt := accumulated
	accumulated = 0.0
	var p := Vector2(player.px, player.pz)
	var offsets := {}
	for car_idx in fleet.size():
		var car: Vehicle = fleet[car_idx]
		var length: float = car.length if car.length > 1.0 else car.route.get_baked_length()
		# If we are in the passing lane and have cleared the vehicle ahead, splice the
		# car into the circular order in front of it so followers keep proper spacing.
		if car.overtaking:
			var old_ahead_idx: int = car.ahead
			var old_ahead: Vehicle = fleet[old_ahead_idx]
			var along_ahead := fposmod(old_ahead.distance - car.distance, length)
			if old_ahead.route == car.route and along_ahead > length * 0.5 and old_ahead_idx != car_idx:
				var front_idx: int = old_ahead.ahead
				var back_idx: int = car.behind
				car.ahead = front_idx
				car.behind = old_ahead_idx
				old_ahead.ahead = car_idx
				old_ahead.behind = back_idx
				fleet[front_idx].behind = car_idx
				fleet[back_idx].ahead = old_ahead_idx
		var ahead_v: Vehicle = fleet[car.ahead]
		var gap := fposmod(ahead_v.distance - car.distance, length) - car.half_length - ahead_v.half_length
		var target := minf(car.cruise, ahead_v.speed + (gap - 2.0 - car.speed * 0.95) * 0.7)
		var future := car.route.sample_baked(fposmod(car.distance + 10.0, length))
		if (future - car.base_pos).normalized().dot(car.heading) < 0.96:
			target = minf(target, 4.4)
		# traffic signals
		var sig := _signal_cap(car)
		if sig < target:
			target = sig
		# yield to the player when the player is in our lane ahead
		if car.pos.distance_squared_to(p) < 900.0:
			if not offsets.has(car.route):
				offsets[car.route] = car.route.get_closest_offset(p)
			var along := fposmod(offsets[car.route] - car.distance + length * 0.5, length) - length * 0.5
			var lane := car.route.sample_baked(fposmod(car.distance + along, length))
			if along > 0.0 and lane.distance_to(p) < car.radius + 1.35:
				gap = minf(gap, along - car.half_length - 2.5)
				target = minf(target, sqrt(maxf(0.0, 10.0 * (gap - 4.6))))
		# overtaking: if stuck behind a slow leader for a while, pull out to the right and pass
		if gap < 12.0 and ahead_v.speed < car.cruise * 0.82 and ahead_v.lane_offset > -1.0 and car.overtake_timer <= 0.0:
			car.blocker_time += step_dt
		else:
			car.blocker_time = maxf(0.0, car.blocker_time - step_dt * 0.5)
		if car.overtake_timer > 0.0:
			car.overtake_timer -= step_dt
			# stay out while alongside the vehicle we are passing
			var rel_d := fposmod(ahead_v.distance - car.distance, length)
			if rel_d < ahead_v.half_length + car.half_length + 2.0 and rel_d > 1.0:
				car.overtake_timer = maxf(car.overtake_timer, 0.4)
			if car.overtake_timer <= 0.0:
				var safe_to_return := true
				if gap < 4.0:
					safe_to_return = false
				if safe_to_return:
					var behind_v: Vehicle = fleet[car.behind]
					var back_gap := fposmod(car.distance - behind_v.distance, length) - car.half_length - behind_v.half_length
					if back_gap < 1.8 and car.lane_offset < -0.5:
						safe_to_return = false
				if safe_to_return:
					car.target_offset = 0.0
					car.indicator = 0.0
					car.overtaking = false
					car.pass_ahead_idx = -1
				else:
					# hold the passing lane until there is a clear gap to merge back
					car.overtake_timer = 0.35
					if car.ahead == car.pass_ahead_idx and gap < 4.0:
						target = minf(target, maxf(0.0, ahead_v.speed - 0.8))
			else:
				if car.ahead == car.pass_ahead_idx:
					# alongside or closing on the car we are passing
					gap = maxf(gap, 12.0)
					target = maxf(target, car.cruise * 0.86)
				elif gap > 4.0:
					# already spliced in front: keep a safe distance to the new leader
					target = maxf(target, minf(car.cruise * 0.88, ahead_v.speed + (gap - 2.0 - car.speed * 0.6) * 0.7))
		elif car.blocker_time > 2.4 and sig == INF:
			var lane_free := true
			for other in fleet:
				if other == car or other == ahead_v:
					continue
				if other.route != car.route:
					continue
				if absf(other.lane_offset) > 0.5:
					# someone is already in the overtaking lane near us
					var dd := fposmod(other.distance - car.distance + length * 0.5, length) - length * 0.5
					if absf(dd) < 16.0:
						lane_free = false
						break
			if lane_free:
				car.target_offset = -2.15
				car.overtake_timer = 5.5
				car.indicator = -1.0
				car.blocker_time = 0.0
				car.overtaking = true
				car.pass_ahead_idx = car.ahead
				gap = maxf(gap, 12.0)
				target = maxf(target, car.cruise * 0.86)
		# lateral spacing: keep a safety gap from vehicles in the same lateral band
		var prev_speed := car.speed
		car.speed = move_toward(car.speed, maxf(0.0, target), step_dt * (6.0 if target < car.speed else 2.2))
		car.braking = car.speed < prev_speed - 0.15 or car.speed < 0.3
		var max_advance := car.speed * step_dt
		if car.lane_offset > -1.1 and ahead_v.lane_offset > -1.1:
			max_advance = minf(max_advance, maxf(0.0, gap - 0.3))
		car.distance += max_advance
		car.update_pose(step_dt)
		if car.pos.distance_squared_to(p) < 64.0:
			resolve(player, car)


func resolve(c: CarSim, other: Vehicle) -> void:
	var forward := Vector2(sin(c.yaw), cos(c.yaw))
	var left := Vector2(forward.y, -forward.x)
	var radius := float(c.spec["width"]) * 0.5
	var half := float(c.spec["length"]) * 0.5 - radius
	var span := other.half_length - other.radius
	for offset in [-half, 0.0, half]:
		var diff: Vector2 = Vector2(c.px, c.pz) + forward * offset - other.pos
		diff -= other.heading * clampf(diff.dot(other.heading), -span, span)
		var depth := radius + other.radius - diff.length()
		if depth <= 0.0:
			continue
		var n := diff.normalized()
		c.px += n.x * depth
		c.pz += n.y * depth
		var closing := n.dot(other.heading * other.speed - forward * c.u - left * c.v)
		if closing > 0.0:
			c.u += n.dot(forward) * closing
			c.v += n.dot(left) * closing
			c.impact = maxf(c.impact, closing)
			c.hit_pos = Vector3(c.px - n.x * radius, 0.65, c.pz - n.y * radius)
			other.speed = 0.0


var _lamp_mesh_cache := {}

func _lamp_pair(dims: Vector3, size: Vector3, y: float, z_end: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var bm := BoxMesh.new()
		bm.size = size
		st.append_from(bm, 0, Transform3D(Basis.IDENTITY, Vector3(dims.x * side * 0.33, y, z_end)))
	return st.commit()


func add_lights(parent: Node3D, dims: Vector3, kind: int = 0) -> void:
	# One merged rear-lamp mesh and one merged headlamp mesh per vehicle keeps
	# traffic lighting cheap (2 draw calls instead of 8 per vehicle).
	var key := str(kind)
	var pair = _lamp_mesh_cache.get(key)
	if pair == null:
		var y := minf(dims.y * 0.48, 0.9)
		var tail := _lamp_pair(dims, Vector3(dims.x * 0.13, 0.061, 0.04), y, -(dims.z / 2.0 - 0.035))
		var head := _lamp_pair(dims, Vector3(dims.x * 0.11, 0.055, 0.04), y, dims.z / 2.0 - 0.035)
		pair = [tail, head]
		_lamp_mesh_cache[key] = pair
	for i in 2:
		var lamp := MeshInstance3D.new()
		lamp.mesh = pair[i]
		lamp.material_override = lamps
		lamp.set_instance_shader_parameter("tint", Color("ff361b") if i == 0 else Color("fff4cf"))
		lamp.visibility_range_end = 80
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(lamp)
