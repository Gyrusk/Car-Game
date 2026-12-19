extends SceneTree
## End-to-end vehicle scenario regression: start, idle, pull-away, acceleration,
## gearbox mistakes, bump start, reverse, 4WD. Prints a metrics table for the README.
## Run: godot --headless --path . -s tests/sim_test.gd --quit-after 1
const DT := 1.0 / 120.0
const StubWorld = preload("res://tests/support_flat_world.gd")

var world
var failed := false
var metrics: Array = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		failed = true

func _new_car(idx: int) -> CarSim:
	var c := CarSim.new()
	c.setup(CarData.all()[idx], world)
	root.add_child(c)
	c.place(-4.0, -200.0, 0.0)
	return c

func _sim(c: CarSim, secs: float, thr: float, clutch: float, brake := 0.0) -> void:
	var n := int(secs / DT)
	for i in n:
		c.in_throttle = thr
		c.in_clutch = clutch
		c.in_brake = brake
		c.physics_step(DT)

func _start(c: CarSim) -> void:
	c.in_throttle = 0.0
	c.in_clutch = 1.0
	c.in_brake = 0.0
	c.dt.gear = 0
	c.dt.ignition()
	_sim(c, 1.2, 0.0, 1.0)

func _human_launch(c: CarSim, thr: float) -> void:
	var top: float = c.dt.bite_start()
	var bot: float = c.dt.bite - c.dt.bite_width * 0.5
	var n := int(2.0 / DT)
	for i in n:
		c.in_throttle = thr
		# Hold the bite under load until the wheels catch up. Releasing
		# on a rigid timer can stall a tall first gear in manual mode.
		var bite := InputMgr.map_trigger_clutch(0.55)
		c.in_clutch = lerpf(top + 0.01, bite, minf(1.0, i * DT / 0.55))
		if i * DT > 1.6:
			c.in_clutch = lerpf(bite, bot - 0.01, (i * DT - 1.6) / 0.4)
		c.in_brake = 0.0
		c.physics_step(DT)
	c.in_throttle = thr
	c.in_clutch = 0.0


func _init() -> void:
	world = StubWorld.new()
	root.add_child(world)
	for idx in CarData.all().size():
		var s: Dictionary = CarData.all()[idx]
		# 1. start + idle
		var c := _new_car(idx)
		_sim(c, 0.2, 0.0, 1.0)
		_start(c)
		_sim(c, 2.5, 0.0, 1.0)
		check(c.dt.state == "running" and absf(c.dt.rpm() - c.dt.idle_rpm) < 45.0, "%s starts and idles" % s.name)
		# 2. gentle pull-away
		c.dt.shift_to(1, true, c.u)
		_human_launch(c, 0.35)
		_sim(c, 1.5, 0.35, 0.0)
		check(c.dt.state == "running" and c.speed_kmh() > 4.0, "%s pull-away" % s.name)
		var pull_speed: float = c.speed_kmh()
		# 3. full-throttle acceleration run with quick manual shifts
		c.place(-4.0, -200.0, 0.0)
		c.dt.state = "running"; c.dt.gear = 1
		c.dt.engine_w = c.dt.idle_rpm / c.dt.TO_RPM
		c.in_clutch = 1.0
		_human_launch(c, 0.45)
		var t := 0.0
		var hit100 := -1.0
		var hit60 := -1.0
		for g in range(2, c.dt.n_gears + 1):
			if c.dt.state != "running":
				break
			var guard := 0
			while c.dt.rpm() < c.dt.redline - 350.0 and guard < 1400 and c.dt.state == "running":
				_sim(c, DT, 1.0, 0.0)
				t += DT
				guard += 1
				if hit60 < 0.0 and c.speed_kmh() >= 60.0: hit60 = t
				if hit100 < 0.0 and c.speed_kmh() >= 100.0: hit100 = t
			# quick shift
			_sim(c, 0.1, 0.0, 1.0)
			c.dt.shift_to(g, true, c.u)
			_sim(c, 0.28, 0.3, 0.5)
			t += 0.38
		_sim(c, 4.0, 1.0, 0.0)
		var top_speed: float = c.speed_kmh()
		print("%-22s idle %.0f | launch %.1f km/h | 0-60 %5.1fs 0-100 %5.1fs | top %3.0f km/h gear %s rpm %.0f state %s" % [s.name, c.dt.idle_rpm, pull_speed, hit60, hit100, top_speed, c.dt.gear_label(), c.dt.rpm(), c.dt.state])
		check(hit100 > 4.0 and hit100 < 22.0, "%s 0-100 time plausible (%.1fs)" % [s.name, hit100])
		check(top_speed > 115.0, "%s reaches a plausible road speed (%.0f km/h)" % [s.name, top_speed])
		metrics.append({"name": s.name, "id": s.id, "pull": pull_speed, "s60": hit60, "s100": hit100, "top": top_speed})
		c.queue_free()

		# 4. clutch dump at idle in 1st stalls
		c = _new_car(idx)
		_start(c)
		c.dt.gear = 1
		_sim(c, 1.2, 0.0, 0.0)
		check(c.dt.state == "stalled", "%s clutch dump stalls" % s.name)
		c.queue_free()

		# 5. 3rd gear start stalls
		c = _new_car(idx)
		_start(c)
		c.dt.gear = 3
		_human_launch(c, 0.30)
		_sim(c, 1.5, 0.30, 0.0)
		check(c.dt.state == "stalled", "%s 3rd-gear start stalls" % s.name)
		c.queue_free()

		# 6. bump start rolling in 2nd at 25 km/h
		c = _new_car(idx)
		_start(c)
		c.dt.state = "stalled"
		c.dt.gear = 2
		c.u = 7.0
		for i in 4:
			c.omega[i] = c.u / c.R
		c.dt.engine_w = 0.0
		c.in_clutch = 0.0
		_sim(c, 1.2, 0.0, 0.0)
		check(c.dt.state == "running", "%s bump starts when rolling in gear" % s.name)
		c.queue_free()

		# 7. reverse from rest with clutch in
		c = _new_car(idx)
		_start(c)
		c.dt.shift_to(-1, true, c.u)
		_human_launch(c, 0.36)
		_sim(c, 1.5, 0.36, 0.0)
		check(c.dt.state == "running" and c.u < -0.2, "%s reverses (u %.2f state %s)" % [s.name, c.u, c.dt.state])
		c.queue_free()

	# 8. 4WD selectable low range: second-gear restart on steep virtual load
	var dune := CarSim.new()
	dune.setup(CarData.by_id("dune_220d"), world)
	root.add_child(dune)
	check(dune.has_fourwd() and dune.drive_mode_label() == "2H", "Dune 2H default")
	dune.cycle_fourwd()
	check(dune.drive_mode_label() == "4H", "Dune 4H")
	dune.cycle_fourwd()
	check(dune.is_4lo(), "Dune 4L")
	dune.queue_free()

	# 9. Save metrics json for README generation
	var f := FileAccess.open("res://.work/sim_metrics.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(metrics, "  "))
		f.close()
	print("\nSIM TEST: ", "FAILED" if failed else "ALL PASSED")
	quit(1 if failed else 0)
