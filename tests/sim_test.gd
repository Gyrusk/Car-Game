extends SceneTree
## Headless drivetrain scenarios. Run:
## tools\Godot_v4.8-stable_win64_console.exe --headless --path . -s tests/sim_test.gd

var world: GameWorld
const DT := 1.0 / 120.0


func _init() -> void:
	world = GameWorld.new()
	root.add_child(world)
	world.build()
	for idx in CarData.all().size():
		_run_car(idx)
	quit()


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
	c.dt.gear = 0
	c.dt.ignition()
	_sim(c, 1.5, 0.0, 1.0)


func _ramp_clutch(c: CarSim, secs: float, thr: float) -> void:
	var n := int(secs / DT)
	for i in n:
		c.in_throttle = thr
		c.in_clutch = 1.0 - float(i) / n
		c.physics_step(DT)


## Like a person: quickly up to the bite point, then ease through the zone over ~2 s.
func _human_launch(c: CarSim, thr: float) -> void:
	var top := c.dt.bite_start()
	var bot := c.dt.bite - c.dt.bite_width * 0.5
	var n := int(2.0 / DT)
	for i in n:
		c.in_throttle = thr
		c.in_clutch = lerpf(top + 0.01, bot - 0.01, float(i) / n)
		c.physics_step(DT)


func _run_car(idx: int) -> void:
	var name: String = CarData.all()[idx]["name"]
	print("\n=== ", name, " ===")
	# 1. start + idle
	var c := _new_car(idx)
	_start(c)
	_sim(c, 2.0, 0.0, 1.0)
	print("idle rpm: %d  state: %s" % [c.dt.rpm(), c.dt.state])
	# 2. gentle pull-away with a little gas
	c.dt.shift_to(1, true, c.u)
	_human_launch(c, 0.35)
	_sim(c, 2.0, 0.3, 0.0)
	print("pull-away: state %s  speed %.1f km/h  rpm %d" % [c.dt.state, c.speed_kmh(), c.dt.rpm()])
	# 3. full throttle up through the gears
	var t := 0.0
	var hit100 := -1.0
	for g in range(2, c.dt.n_gears + 1):
		var guard := 0
		while c.dt.rpm() < c.dt.redline - 300.0 and guard < 2400:
			_sim(c, DT, 1.0, 0.0)
			t += DT
			guard += 1
			if hit100 < 0.0 and c.speed_kmh() >= 100.0:
				hit100 = t
		_sim(c, 0.25, 0.0, 1.0)
		c.dt.shift_to(g, true, c.u)
		_ramp_clutch(c, 0.3, 0.3)
		t += 0.55
		if t > 40.0:
			break
	_sim(c, 6.0, 1.0, 0.0)
	print("0-100: %.1fs   after gears: %.0f km/h in %s, rpm %d, state %s" % [hit100, c.speed_kmh(), c.dt.gear_label(), c.dt.rpm(), c.dt.state])
	# 4. brake to a stop without the clutch -> should stall
	_sim(c, 12.0, 0.0, 0.0, 0.8)
	print("brake w/o clutch: state %s speed %.1f" % [c.dt.state, c.speed_kmh()])
	c.queue_free()

	# 5. dump the clutch at idle in 1st, no gas
	c = _new_car(idx)
	_start(c)
	c.dt.shift_to(1, true, 0.0)
	_sim(c, 2.0, 0.0, 0.0)
	print("clutch dump, no gas: state %s" % c.dt.state)
	c.queue_free()

	# 6. pull away in 3rd -> lug/stall
	c = _new_car(idx)
	_start(c)
	c.dt.shift_to(3, true, 0.0)
	var max_lug := 0.0
	for i in int(2.0 / DT):
		c.in_throttle = 0.3
		c.in_clutch = 1.0 - float(i) / (2.0 / DT)
		c.physics_step(DT)
		max_lug = maxf(max_lug, c.dt.lug)
	_sim(c, 2.0, 0.3, 0.0)
	print("3rd-gear start: state %s, max lug %.2f, speed %.1f" % [c.dt.state, max_lug, c.speed_kmh()])
	c.queue_free()

	# 7. cruise in 2nd at ~40 then brake to 10 km/h without downshift -> lug
	c = _new_car(idx)
	_start(c)
	c.dt.shift_to(1, true, 0.0)
	_ramp_clutch(c, 2.0, 0.35)
	_sim(c, 2.0, 0.6, 0.0)
	_sim(c, 0.3, 0.0, 1.0)
	c.dt.shift_to(2, true, c.u)
	_ramp_clutch(c, 0.4, 0.3)
	_sim(c, 2.0, 0.5, 0.0)
	var spd0 := c.speed_kmh()
	max_lug = 0.0
	var guard2 := 0
	while c.speed_kmh() > 4.0 and c.dt.state == "running" and guard2 < 2000:
		c.in_throttle = 0.0
		c.in_clutch = 0.0
		c.in_brake = 0.35
		c.physics_step(DT)
		max_lug = maxf(max_lug, c.dt.lug)
		guard2 += 1
	print("2nd gear %.0f km/h, braking: state %s at %.1f km/h, max lug %.2f" % [spd0, c.dt.state, c.speed_kmh(), max_lug])
	# 8. grind check
	c.dt.events.clear()
	c.dt.shift_to(3, true, c.u)
	print("shift without clutch events: ", c.dt.events)
	c.queue_free()
