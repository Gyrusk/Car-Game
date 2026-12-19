extends SceneTree
const Exercise = preload("res://scripts/city_test.gd")
const Flat = preload("res://tests/support_flat_world.gd")


func _init() -> void:
	var world := Flat.new()
	root.add_child(world)
	var car := CarSim.new()
	car.setup(CarData.all()[0], world)
	root.add_child(car)
	var exam := Exercise.new()
	exam.begin(world)
	car.place(exam.START.x, exam.START.y, 0.0)
	car.dt.state = "running"
	car.dt.engine_w = car.dt.idle_rpm / car.dt.TO_RPM
	car.dt.gear = 1
	var shift := -1.0
	const DT := 1.0 / 120.0
	for i in 6000:
		var t := i * DT
		var speed := car.speed_kmh()
		var remaining := exam.FINISH + 7.0 - car.pz
		var target := minf(37.0, sqrt(maxf(0, remaining) * 3.0) * 3.6)
		car.in_throttle = clampf((target - speed) * 0.15, 0, 0.65)
		car.in_brake = clampf((speed - target) * 0.12, 0, 0.55)
		car.in_clutch = 0.0
		if t < 3.0:
			car.in_clutch = InputMgr.map_trigger_clutch(clampf(maxf(0.55, 1.0 - 0.7 * t) - maxf(0.0, t - 2.0) * 0.55, 0, 1))
			car.in_throttle = InputMgr.map_trigger_throttle(0.35)
		elif remaining < 24.0:
			car.in_clutch = 1.0
			if remaining < 1.0:
				car.in_brake = 0.55
				car.in_throttle = 0.0
		elif shift > 0:
			shift -= DT
			car.in_clutch = clampf(shift * 4.0, 0, 1)
			car.in_throttle = 0.0
		elif (car.dt.gear == 1 and speed > 23) or (car.dt.gear == 2 and speed > 33):
			car.in_clutch = 1.0
			car.dt.set_clutch(1.0)
			car.dt.shift_to(car.dt.gear + 1, true, car.u)
			shift = 0.4
		car.physics_step(DT)
		exam.tick(car, DT)
		car.dt.events.clear()
		if not exam.active:
			break
	print("Road exam: ", exam.result, " stage ", exam.stage, " z ", car.pz, " speed ", car.speed_kmh(), " ", car.dt.state)
	var ok := exam.result == "Passed" and exam.score == 100
	exam.begin(world)
	car.pz = exam.FINISH + exam.ZONE + 1
	exam.tick(car, DT)
	ok = ok and exam.result == "Off course"
	exam.begin(world)
	car.pz = exam.FINISH + 5
	car.u = 0.0
	for tick in 200:
		exam.tick(car, DT)
	ok = ok and exam.result == "Missed a gear"
	quit(0 if ok else 1)
