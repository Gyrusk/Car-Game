extends SceneTree
## Manual gearbox, clutch, engine and 4x4 behaviour regression.
## Run: godot --headless --path . -s tests/drivetrain_test.gd --quit-after 1
const DT := 1.0 / 120.0
const StubWorld = preload("res://tests/support_flat_world.gd")

var failed := false
var world: Node


func check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		failed = true


func sim(c: CarSim, secs: float, thr: float, clutch: float, brake := 0.0, steer := 0.0) -> void:
	var n := int(secs / DT)
	for i in n:
		c.in_throttle = thr
		c.in_clutch = clutch
		c.in_brake = brake
		c.in_steer = steer
		c.physics_step(DT)


func start(c: CarSim) -> void:
	c.dt.gear = 0
	c.dt.ignition()
	sim(c, 1.1, 0.0, 1.0)


func human_launch(c: CarSim, thr: float, secs := 2.0) -> void:
	var top: float = c.dt.bite_start()
	var bot: float = c.dt.bite - c.dt.bite_width * 0.5
	var n := int(secs / DT)
	for i in n:
		c.in_throttle = thr
		c.in_clutch = lerpf(top + 0.01, bot - 0.01, float(i) / n)
		c.physics_step(DT)
	c.in_throttle = thr
	c.in_clutch = 0.0


func new_car(idx: int) -> CarSim:
	var c := CarSim.new()
	c.setup(CarData.all()[idx], world)
	c.dt.launch_assist = true # assisted regression matrix, manual cases explicitly disable it
	root.add_child(c)
	c.place(0.0, 0.0, 0.0)
	return c


# Check the real trigger curves through the chassis, tyres and driveline.
# Ease LT out over two seconds, then keep RT steady for two more.
func controller_launch(idx: int, gear: int, rt: float) -> void:
	var c := new_car(idx)
	c.dt.state = "running"
	c.dt.engine_w = c.dt.idle_rpm / c.dt.TO_RPM
	c.in_clutch = 1.0
	c.dt.set_clutch(c.in_clutch)
	var tag := "%s gear %d RT %.0f%%" % [c.spec.name, gear, rt * 100.0]
	check(c.dt.shift_to(gear, true, c.u), tag + " shift")
	var peak := 0.0
	var jump := 0.0
	var slipping_until := 0.0
	for i in 480:
		var t := i * DT
		var lt := maxf(0.0, 1.0 - t / 2.0)
		var prev := c.ax
		c.in_clutch = lerpf(c.in_clutch, InputMgr.map_trigger_clutch(lt), DT * 40.0)
		c.in_throttle = InputMgr.map_trigger_throttle(rt)
		c.physics_step(DT)
		if not c.dt.clutch_locked:
			slipping_until = t
		peak = maxf(peak, absf(c.ax))
		jump = maxf(jump, absf(c.ax - prev))
	check(c.dt.stalls == 0 and c.dt.state == "running" and c.u * gear > 1.0, tag + " clean launch")
	check(slipping_until < 2.5 and absf(c.dt.slip_rpm) < 20.0, tag + " locks after take-up")
	check(peak < 4.5 and jump < 0.35, tag + " smooth acceleration %.2f step %.2f" % [peak, jump])
	c.free()


# Real manual mode with the default payload and trigger filtering.
func manual_launch(idx: int, gear: int, feather: bool) -> void:
	var c := new_car(idx)
	c.set_load(0.15)
	c.dt.launch_assist = false
	c.dt.state = "running"
	c.dt.engine_w = c.dt.idle_rpm / c.dt.TO_RPM
	c.dt.gear = gear
	c.in_clutch = 1.0
	for i in 420:
		var t := i * DT
		var lt := 0.0
		if feather:
			lt = maxf(0.55, 1.0 - t * 0.7) - maxf(t - 2.0, 0.0) * 0.55
		c.in_clutch = lerpf(c.in_clutch, InputMgr.map_trigger_clutch(maxf(0, lt)), DT * 40.0)
		c.in_throttle = InputMgr.map_trigger_throttle(0.35 if feather else 0.0)
		c.physics_step(DT)
	var tag := "%s manual gear %d" % [c.spec.name, gear]
	if feather and gear == 1:
		check(c.dt.state == "running" and c.u > 1.0 and c.dt.clutch_locked, tag + " feathered launch")
	else:
		check(c.dt.state == "stalled" and c.dt.stalls == 1, tag + " must stall")
	c.free()


func _init() -> void:
	world = StubWorld.new()
	root.add_child(world)
	# ---------------- per-car core behaviours
	for idx in CarData.all().size():
		var s: Dictionary = CarData.all()[idx]
		manual_launch(idx, 1, false)
		manual_launch(idx, 1, true)
		manual_launch(idx, 4, true)
		for rt in [0.10, 0.15, 0.25, 0.35]:
			controller_launch(idx, 1, rt)
			controller_launch(idx, -1, rt)
		var c := new_car(idx)
		start(c)
		sim(c, 3.5, 0.0, 1.0)
		check(c.dt.state == "running" and absf(c.dt.rpm() - c.dt.idle_rpm) < 45.0, "%s idle stability (rpm %.0f)" % [s.name, c.dt.rpm()])
		# idle A/C load changes throttle opening
		var thr_ac := c.dt.eff_throttle
		c.ac_on = false
		sim(c, 2.0, 0.0, 1.0)
		var thr_noac := c.dt.eff_throttle
		check(thr_noac < thr_ac - 0.003, "%s A/C load should raise idle throttle (%.3f vs %.3f)" % [s.name, thr_ac, thr_noac])
		c.ac_on = true
		sim(c, 1.0, 0.0, 1.0)
		# gentle launch succeeds
		c.dt.gear = 1
		human_launch(c, 0.35)
		sim(c, 1.5, 0.35, 0.0)
		check(c.dt.state == "running" and c.speed_kmh() > 4.0, "%s human launch (state %s %.1f km/h)" % [s.name, c.dt.state, c.speed_kmh()])
		c.queue_free()

		# Light-throttle 1st-gear launches from settled idle (25%, and 15% should
		# at least move off cleanly) must not stall.
		for launch_thr in [0.25, 0.15]:
			c = new_car(idx)
			start(c)
			sim(c, 2.0, 0.0, 1.0)
			c.dt.gear = 1
			human_launch(c, launch_thr)
			sim(c, 1.5, launch_thr, 0.0)
			check(c.dt.state == "running" and c.u > 0.2 and c.speed_kmh() > 2.0, "%s 1st-gear %d%% launch should move off (state %s %.1f km/h)" % [s.name, int(launch_thr * 100.0), c.dt.state, c.speed_kmh()])
			c.queue_free()

		# Reverse launches from settled idle at 25% and 35% throttle must succeed
		# and move backwards for every vehicle.
		for rev_thr in [0.25, 0.35]:
			c = new_car(idx)
			start(c)
			sim(c, 2.0, 0.0, 1.0)
			c.dt.gear = -1
			human_launch(c, rev_thr)
			sim(c, 1.5, rev_thr, 0.0)
			check(c.dt.state == "running" and c.u < -0.2 and c.speed_kmh() > 2.0, "%s reverse %d%% launch should move backwards (state %s u %.2f)" % [s.name, int(rev_thr * 100.0), c.dt.state, c.u])
			c.queue_free()

		# clutch dump at idle in 1st stalls
		c = new_car(idx)
		start(c)
		c.dt.gear = 1
		sim(c, 1.0, 0.0, 0.0)
		check(c.dt.state == "stalled", "%s clutch dump should stall" % s.name)
		c.queue_free()

		# third gear start with normal throttle stalls
		c = new_car(idx)
		start(c)
		c.dt.gear = 3
		human_launch(c, 0.30)
		sim(c, 1.5, 0.30, 0.0)
		check(c.dt.state == "stalled", "%s 3rd-gear start should stall" % s.name)
		c.queue_free()

		# Recover from lugging by opening the clutch before the stall.
		c = new_car(idx)
		start(c)
		c.dt.gear = 2
		c.u = (c.dt.stall_speed_kmh(2) + 0.6) / 3.6
		for j in 4:
			c.omega[j] = c.u / c.R
		c.dt.engine_w = c.dt.ratio() * c.u / c.R
		sim(c, 0.15, 0.0, 0.0)
		check(c.dt.state == "running" and c.dt.lug > 0.5, s.name + " lugs above second gear floor")
		sim(c, 1.0, 0.0, 1.0, 0.8)
		check(c.dt.state == "running" and c.dt.lug == 0.0 and absf(c.dt.rpm() - c.dt.idle_rpm) < 50.0,
			s.name + " clutch-in recovers idle")
		c.queue_free()

		# 4th gear closed-throttle coast-down from 30 km/h: must lug and stall, and
		# braking afterwards must not trigger a stall -> bump -> stall flap.
		c = new_car(idx)
		start(c)
		c.dt.gear = 4
		c.u = 30.0 / 3.6
		for j in 4:
			c.omega[j] = c.u / c.R
		c.dt.wheel_w = c.u / c.R
		c.dt.engine_w = c.dt.ratio() * (c.u / c.R)
		c.dt.set_clutch(0.0)
		var peak_lug := 0.0
		var stalled_at := -1.0
		for i in int(16.0 / DT):
			c.in_throttle = 0.0
			c.in_clutch = 0.0
			c.in_brake = 0.0
			c.in_steer = 0.0
			c.physics_step(DT)
			peak_lug = maxf(peak_lug, c.dt.lug)
			if c.dt.state == "stalled":
				stalled_at = i * DT
				break
		check(stalled_at >= 0.0 and peak_lug > 0.5, "%s should lug and stall coasting in 4th from 30 km/h (%.2fs lug %.2f)" % [s.name, stalled_at, peak_lug])
		check(c.speed_kmh() >= 25.0 and c.speed_kmh() <= 30.0, s.name + " fourth coast-down range")
		var stalls_before: int = c.dt.stalls
		for i in int(1.5 / DT):
			c.in_throttle = 0.0
			c.in_clutch = 0.0
			c.in_brake = 0.5
			c.physics_step(DT)
		check(c.dt.state == "stalled" and c.dt.stalls == stalls_before, "%s braking after stall must not flap bump/stall" % s.name)
		c.queue_free()

		# Same 4th gear coast-down with the clutch pressed must never lug or stall.
		c = new_car(idx)
		start(c)
		c.dt.gear = 4
		c.u = 30.0 / 3.6
		for j in 4:
			c.omega[j] = c.u / c.R
		c.dt.wheel_w = c.u / c.R
		c.dt.engine_w = c.dt.idle_rpm / c.dt.TO_RPM
		c.dt.set_clutch(1.0)
		var clutch_lug := 0.0
		for i in int(1.0 / DT):
			c.in_throttle = 0.0
			c.in_clutch = 1.0
			c.in_brake = 0.2
			c.physics_step(DT)
			clutch_lug = maxf(clutch_lug, c.dt.lug)
		check(c.dt.state == "running" and clutch_lug == 0.0, "%s clutch pressed should prevent lugging/stalling" % s.name)
		c.queue_free()

		# downhill engine braking in gear vs neutral coasting
		c = new_car(idx)
		start(c)
		c.dt.gear = 2
		c.u = 8.0
		for i in 4:
			c.omega[i] = c.u / c.R
		c.dt.engine_w = c.dt.ratio() * c.u / c.R
		c.dt.set_clutch(0.0)
		sim(c, 1.5, 0.0, 0.0)
		var in_gear_speed := c.speed_kmh()
		c.place(0.0, 0.0, 0.0)
		c.dt.gear = 0
		c.u = 8.0
		for i in 4:
			c.omega[i] = c.u / c.R
		sim(c, 1.5, 0.0, 1.0)
		var neutral_speed := c.speed_kmh()
		check(in_gear_speed < neutral_speed, "%s engine braking should slow more than neutral coasting" % s.name)
		c.queue_free()

	# ---------------- rev limiter in neutral (Aro)
	var c := new_car(0)
	start(c)
	c.dt.gear = 0
	sim(c, 2.5, 1.0, 1.0)
	var max_rpm := 0.0
	var saw_cut := false
	for i in 120:
		c.in_throttle = 1.0
		c.in_clutch = 1.0
		c.physics_step(DT)
		max_rpm = maxf(max_rpm, c.dt.rpm())
		saw_cut = saw_cut or c.dt.fuel_cut
	check(max_rpm <= c.dt.limiter_rpm + 250.0 and max_rpm > c.dt.redline * 0.75, "rev limiter caps engine rpm (%.0f)" % max_rpm)
	check(saw_cut, "rev limiter fuel cut activates")
	# release throttle drops rpm
	sim(c, 1.2, 0.0, 1.0)
	check(c.dt.rpm() < c.dt.limiter_rpm * 0.9, "rpm falls after lift (%.0f)" % c.dt.rpm())
	c.queue_free()

	# ---------------- clutchless shifts: rev matched works, mismatch grinds
	c = new_car(1)
	start(c)
	c.dt.gear = 1
	human_launch(c, 0.35)
	sim(c, 2.5, 0.4, 0.0)
	check(c.dt.gear == 1 and c.speed_kmh() > 8.0, "clutchless test setup (%.1f km/h, %s)" % [c.speed_kmh(), c.dt.state])
	var d := c.dt
	d.events.clear()
	var wheel_rpm: float = d.ratio_for(2) / d.ratio_for(1) * d.rpm()
	var mismatch_ok: bool = d.shift_to(2, true, c.u) # clutch out, rpm too high for 2nd unless matched -> may grind
	if mismatch_ok:
		# if accepted, it must have been within rev-match tolerance
		check(absf(d.rpm() - wheel_rpm) < 150.0, "mismatched clutchless shift must grind")
	else:
		check(d.events.has("grind"), "mismatch emits grind event")
	# now match engine rpm to 2nd gear speed and shift without clutch
	d.gear = 1
	d.engine_w = d.ratio_for(2) * (c.u / c.R)
	d.events.clear()
	var ok: bool = d.shift_to(2, true, c.u)
	check(ok and d.gear == 2 and not d.events.has("grind"), "rev-matched clutchless shift works")
	c.queue_free()

	# ---------------- reverse with clutch pressed; refuse above 1 m/s
	c = new_car(0)
	start(c)
	sim(c, 2.0, 0.0, 1.0)
	c.dt.gear = -1
	c.dt.shift_to(-1, true, 0.0)
	human_launch(c, 0.35)
	sim(c, 1.0, 0.35, 0.0)
	check(c.dt.state == "running" and c.speed_kmh() > 1.0 and c.u < 0.0, "reverse drives backwards (u %.2f state %s)" % [c.u, c.dt.state])
	c.place(0.0, 0.0, 0.0)
	c.dt.gear = 1
	c.u = 5.0
	c.dt.events.clear()
	check(not c.dt.shift_to(-1, true, 5.0) and c.dt.events.has("grind_rev"), "reverse blocked while moving forward")
	c.queue_free()

	# ---------------- money shift: high speed into 1st with clutch dump over-revs and stalls or triggers over-rev
	c = new_car(1)
	start(c)
	c.dt.gear = 4
	c.u = 26.0
	for i in 4:
		c.omega[i] = c.u / c.R
	c.dt.engine_w = c.dt.ratio() * c.u / c.R
	c.dt.events.clear()
	c.in_clutch = 1.0
	c.dt.set_clutch(1.0)
	c.dt.shift_to(1, true, c.u)
	c.in_clutch = 0.0
	c.dt.set_clutch(0.0)
	var saw_overrev := false
	for i in 240:
		c.in_throttle = 0.0
		c.in_brake = 0.0
		c.physics_step(DT)
		if c.dt.over_rev or c.dt.rpm() > c.dt.redline * 1.05:
			saw_overrev = true
			break
	check(saw_overrev, "money shift into 1st over-revs the engine")
	c.queue_free()

	# ---------------- clutch heat: slipping against a wall of inertia heats and fades capacity
	c = new_car(5) # Dune diesel
	start(c)
	c.dt.gear = 1
	c.in_throttle = 0.9
	c.in_clutch = c.dt.bite
	c.dt.set_clutch(c.in_clutch)
	var cold_capacity := c.dt._clutch_capacity_now()
	c.in_brake = 1.0
	for i in 120 * 7:
		c.physics_step(DT)
	check(c.dt.clutch_heat > 0.35, "clutch slip heats clutch (heat %.2f)" % c.dt.clutch_heat)
	check(c.dt._clutch_capacity_now() < cold_capacity * 0.95, "hot clutch fades/wears")
	c.queue_free()

	# ---------------- restart after stall
	c = new_car(0)
	start(c)
	c.dt.gear = 1
	sim(c, 0.5, 0.0, 0.0)
	check(c.dt.state == "stalled", "stalled for restart test")
	c.in_throttle = 0.0
	c.in_clutch = 1.0
	c.dt.set_clutch(1.0)
	c.dt.shift_to(0, true, 0.0)
	c.dt.ignition()
	sim(c, 1.2, 0.0, 1.0)
	check(c.dt.state == "running", "engine restarts after stall")
	c.queue_free()

	# ---------------- 4WD selectable modes
	c = new_car(5) # Dune
	check(c.has_fourwd() and c.drive_mode_label() == "2H", "Dune starts in 2H")
	check(c.cycle_fourwd() == "4H" and absf(c.drive_split[0] - 0.25) < 0.01, "4H locks centre 50/50")
	check(c.cycle_fourwd() == "4L" and c.is_4lo() and absf(c.final_drive_mode - 2.48) < 0.01, "4L engages low range")
	check(c.cycle_fourwd() == "2H" and accel_empty(c) >= 0.0, "cycle back to 2H")
	c.queue_free()

	# ---------------- vehicle load changes acceleration
	var c_light := new_car(6)
	var c_heavy := new_car(6)
	start(c_light)
	start(c_heavy)
	c_light.dt.gear = 2
	c_heavy.dt.gear = 2
	c_light.u = 10.0
	c_heavy.u = 10.0
	c_heavy.set_load(1.0)
	for i in 4:
		c_light.omega[i] = c_light.u / c_light.R
		c_heavy.omega[i] = c_heavy.u / c_heavy.R
	c_light.dt.engine_w = c_light.dt.ratio() * c_light.u / c_light.R
	c_heavy.dt.engine_w = c_heavy.dt.ratio() * c_heavy.u / c_heavy.R
	var v0 := c_light.u
	sim(c_light, 2.0, 0.7, 0.0)
	sim(c_heavy, 2.0, 0.7, 0.0)
	check((c_light.u - v0) > (c_heavy.u - v0) + 0.15, "loaded vehicle accelerates more slowly (%.2f vs %.2f m/s)" % [c_light.u - v0, c_heavy.u - v0])
	c_light.queue_free()
	c_heavy.queue_free()

	print("DRIVETRAIN TEST: ", "FAILED" if failed else "ALL PASSED")
	quit(1 if failed else 0)


func accel_empty(_c: CarSim) -> float:
	return 0.0
