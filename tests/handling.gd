extends SceneTree
## Vehicle dynamics regression on the real map: stall while braking in high gears,
## ABS braking dry/wet, load transfer, cornering roll, suspension bumps.
## Run: godot --headless --path . -s tests/handling.gd --quit-after 1
const DT := 1.0 / 120.0
const StubWorld = preload("res://tests/support_flat_world.gd")

var failed := false
var world: GameWorld

func check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		failed = true

func _init() -> void:
	world = GameWorld.new()
	root.add_child(world)
	world.build()
	for spec in CarData.all():
		var c := CarSim.new()
		c.setup(spec, world)
		root.add_child(c)
		# ---------- high gear braking without clutch side-effect (note: braking with clutch out)
		for gear in range(4, c.dt.n_gears + 1):
			c.place(-4.0, -200.0, 0.0)
			c.dt.state = "running"
			c.dt.gear = gear
			c.u = 16.0
			for i in 4:
				c.omega[i] = c.u / c.R
			c.dt.engine_w = c.dt.ratio() * c.u / c.R
			c.in_brake = 0.3
			c.in_clutch = 0.0
			c.in_throttle = 0.0
			var stalled_speed := -1.0
			for i in 1200:
				c.in_brake = 0.3
				c.physics_step(DT)
				if c.dt.state == "stalled":
					stalled_speed = c.speed_kmh()
					break
			print("%-22s gear %d brake w/o clutch -> %s at %.1f km/h" % [spec.name, gear, c.dt.state, c.speed_kmh()])
			if gear == 4:
				check(stalled_speed >= 25.0 and stalled_speed <= 30.0, spec.name + " fourth braking stall range")
			check(c.dt.state == "stalled" and absf(stalled_speed - c.dt.stall_speed_kmh(gear)) < 2.5, "%s stalls when braking to a stop in gear %d" % [spec.name, gear])
		# ---------- ABS braking from 90 km/h on dry and wet
		var stops := {}
		for wet in [0.0, 1.0]:
			world.set_wet(wet)
			c.place(-4.0, -200.0, 0.0)
			c.dt.state = "running"
			c.dt.gear = 0
			c.dt.engine_w = c.dt.idle_rpm / c.dt.TO_RPM
			c.in_clutch = 1.0
			c.u = 25.0
			for i in 4:
				c.omega[i] = c.u / c.R
			c.in_throttle = 0.0
			c.in_brake = 1.0
			var active := false
			var slip := 0.0
			var stop_d := 0.0
			var max_r := 0.0
			var max_pitch := 0.0
			var front_under_brake := 0.0
			for i in 900:
				c.in_brake = 1.0
				c.in_throttle = 0.0
				c.in_clutch = 1.0
				c.physics_step(DT)
				if i == 20:
					front_under_brake = c.Fz[0] + c.Fz[1]
				active = active or c.abs_timer > 0.0
				if c.u > 3.0:
					slip = maxf(slip, absf(1.0 - c.omega[0] * c.R / c.u))
				stop_d += absf(c.u) * DT
				max_r = maxf(max_r, absf(c.roll))
				max_pitch = maxf(max_pitch, absf(c.pitch))
				if absf(c.u) < 0.05:
					break
			stops[wet] = stop_d
			print("  %-20s wet %.0f  ABS %s  slip %.2f  stop %.1f m  pitch %.3f" % [spec.name, wet, active, slip, stop_d, max_pitch])
			check(c.dt.state == "running" and absf(c.u) < 0.05, "%s stops under full braking wet=%.0f" % [spec.name, wet])
			check(slip < 0.45, "%s ABS limits wheel slip (%.2f) wet=%.0f" % [spec.name, slip, wet])
			check(active or wet == 0.0, "%s ABS activates on wet road" % spec.name)
			check(stop_d > 20.0 and stop_d < 65.0, "%s 90-0 braking distance plausible (%.1f m)" % [spec.name, stop_d])
			check(front_under_brake > c._static_load[0] + c._static_load[1] + 200.0, "%s load transfers forward under braking" % spec.name)
		check(stops[1.0] > stops[0.0] + 1.0, "%s wet braking distance longer than dry" % spec.name)
		world.set_wet(0.0)
		# ---------- steady cornering roll & yaw response
		c.place(-4.0, -200.0, 0.0)
		c.dt.state = "running"
		c.dt.gear = 2
		c.u = 11.0
		for i in 4:
			c.omega[i] = c.u / c.R
		c.dt.engine_w = c.dt.ratio() * c.u / c.R
		var yaw0 := c.yaw
		for i in 180:
			c.in_throttle = 0.25
			c.in_brake = 0.0
			c.in_clutch = 0.0
			c.in_steer = -0.8
			c.physics_step(DT)
		print("  %-20s turn: yaw %.2f rad  speed %.1f km/h  roll %.3f rad  ay %.1f m/s2" % [spec.name, c.yaw - yaw0, c.speed_kmh(), c.roll, c.ay])
		check(absf(c.yaw - yaw0) > 0.25, "%s steering turns the car" % spec.name)
		check(c.roll > 0.008 and c.roll < 0.18, "%s body rolls outward in a left turn (%.3f)" % [spec.name, c.roll])
		check(absf(c.ay) > 2.0 and absf(c.ay) < 14.0, "%s lateral acceleration plausible" % spec.name)
		c.queue_free()
	# ---------- suspension / speed-breaker test on a bumpy surface (independent of map)
	var bump_world = StubWorld.new()
	root.add_child(bump_world)
	bump_world.bumps = 0.06
	var bc := CarSim.new()
	bc.setup(CarData.all()[0], bump_world)
	root.add_child(bc)
	bc.place(0.0, 0.0, 0.0)
	bc.dt.state = "running"
	bc.dt.gear = 2
	bc.u = 10.0
	for i in 4:
		bc.omega[i] = bc.u / bc.R
	bc.dt.engine_w = bc.dt.ratio() * bc.u / bc.R
	var max_z := 0.0
	var max_jolt := 0.0
	for i in 240:
		bc.in_throttle = 0.35
		bc.in_clutch = 0.0
		bc.physics_step(DT)
		max_z = maxf(max_z, absf(bc.z_s))
		max_jolt = maxf(max_jolt, bc.bump_jolt)
	print("Suspension over 6 cm bumps: body heave %.4f m, bump jolt %.2f m/s" % [max_z, max_jolt])
	check(max_z > 0.003 and max_z < 0.22, "bumps move the sprung body (%.4f m)" % max_z)
	check(max_jolt > 0.05, "bumps produce suspension jolt (%.2f)" % max_jolt)
	bc.queue_free()
	bump_world.queue_free()
	# ---------- confirm the real map exposes speed breakers / micro height
	var non_zero_micro := 0
	for x in range(-240, 241, 8):
		for z in range(-240, 241, 8):
			if absf(world.road_micro_height(float(x), float(z))) > 0.005:
				non_zero_micro += 1
	print("Map road micro-height samples non-zero: ", non_zero_micro)
	check(non_zero_micro > 0, "map has speed breakers / pothole micro relief")
	print("HANDLING TEST: ", "FAILED" if failed else "ALL PASSED")
	quit(1 if failed else 0)
