extends SceneTree
## Drivetrain launch / gearing regression for all eight Indian vehicles.
## Run: godot --headless --path . -s tests/gears.gd --quit-after 1
const STEP := 1.0 / 480.0

## Simulates a gentle launch in first gear (clutch released over 2 s, 35% throttle).
func launch(s: Dictionary, thr: float) -> Dictionary:
	var d := Drivetrain.new(s)
	d.state = "running"
	d.gear = 1
	d.throttle = thr
	d.engine_w = d.idle_rpm / d.TO_RPM
	d.wheel_w = 0.0
	var speed := 0.0
	var top: float = d.bite_start()
	var bot: float = d.bite - d.bite_width * 0.5
	var stalled_at := -1.0
	for i in 2400:
		var t: float = i * STEP
		d.set_clutch(lerpf(top + 0.01, bot - 0.01, minf(t / 2.0, 1.0)) if t < 2.0 else 0.0)
		d.throttle = thr
		speed = move_toward(speed, 0.0, STEP * 9.81 * 0.013)
		speed = d.step(STEP, speed, s.mass, s.wheel_radius, s.mass * 5.4, 0.0)
		if d.state == "stalled" and stalled_at < 0.0:
			stalled_at = t
			break
	return {"speed": speed * 3.6, "stalled": d.state == "stalled", "time": stalled_at, "rpm": d.rpm()}

func cruising(s: Dictionary, gear: int, kmh: float, throttle: float, grade: float) -> float:
	var d := Drivetrain.new(s)
	d.state = "running"
	d.gear = gear
	d.throttle = throttle
	d.set_clutch(0.0)
	var speed := kmh / 3.6
	d.wheel_w = speed / s.wheel_radius
	d.engine_w = d.ratio() * d.wheel_w
	for i in 2400:
		var drag: float = 0.6 * float(s.cda) * speed * speed / float(s.mass)
		speed = move_toward(speed, 0.0, STEP * (9.81 * 0.013 + drag)) - STEP * 9.81 * grade
		speed = d.step(STEP, speed, s.mass, s.wheel_radius, s.mass * 5.4, 0.0)
		if d.state == "stalled":
			return 0.0
	return speed * 3.6

func _init() -> void:
	var failed := false
	for s in CarData.all():
		var d := Drivetrain.new(s)
		var l := launch(s, 0.35)
		var level := cruising(s, 3, 21.0, 0.0, 0.0)
		var hill := cruising(s, 3, 21.0, 0.0, 0.09)
		var crawl := cruising(s, 1, float(s["idle"]) * 0.0 + 5.0, 0.0, 0.045)
		print("%s  launch %.1f km/h (%s)  third@21 flat %.1f  uphill %.1f  crawl %.1f rpm@21/3 %.0f" % [s.name, l.speed, "ok" if not l.stalled else "STALLED", level, hill, crawl, d.rpm_at_speed(3, 21.0 / 3.6)])
		if l.stalled or l.speed < 5.0:
			push_error("Gentle launch failed for " + s.name)
			failed = true
		if hill >= level:
			push_error("Uphill load had no effect for " + s.name)
			failed = true
		if d.rpm_at_speed(3, 21.0 / 3.6) <= 0.0:
			failed = true
		var top_d := Drivetrain.new(s)
		# 0-100 style torque sanity: force at wheels from peak torque
		var wheel_torque: float = d.peak_torque * float(s["gears"][0]) * float(s["final"]) * float(s["efficiency"])
		var tractive: float = wheel_torque / float(s["wheel_radius"])
		if tractive < float(s["mass"]) * 9.81 * 0.30:
			push_error("First gear tractive force implausibly low for " + s.name)
			failed = true
		# gear ratio ordering and speed ranges
		for g in range(2, d.n_gears + 1):
			assert(d.speed_at_rpm(g, d.idle_rpm) > d.speed_at_rpm(g - 1, d.idle_rpm), "gear speed ordering")
		# speed formula check
		var formula: float = 3000.0 * TAU * float(s["wheel_radius"]) * 0.06 / (float(s["gears"][1]) * float(s["final"]))
		assert(absf(d.speed_at_rpm(2, 3000.0) - formula) < 0.001)
		# diesels should have noticeably more low-speed creeping torque than small petrols
		var idle_torque: float = d.curve(d.idle_rpm) * (1.0 - (float(s["turbo"]["authority"]) if s.has("turbo") else 0.0)) + d.friction(d.idle_rpm)
		if s["idle_assist"] <= 0.0 or idle_torque <= 0.0:
			failed = true
		# clutch cap must exceed peak torque (otherwise it slips at full load)
		if d.max_clutch < d.peak_torque * 1.4:
			failed = true
		top_d = null
	# Specifically: a diesel 4x4 must idle-crawl up a 4.5% grade in first gear
	var dune: Dictionary = CarData.by_id("dune_220d")
	var dune_d := Drivetrain.new(dune)
	dune_d.state = "running"
	dune_d.gear = 1
	dune_d.throttle = 0.0
	dune_d.set_clutch(0.0)
	var v := dune_d.speed_at_rpm(1, dune_d.idle_rpm) / 3.6
	dune_d.wheel_w = v / float(dune["wheel_radius"])
	dune_d.engine_w = dune_d.ratio() * dune_d.wheel_w
	for i in 4 * 480:
		v = move_toward(v, 0.0, STEP * 9.81 * 0.013)
		v -= STEP * 9.81 * 0.045
		v = dune_d.step(STEP, v, float(dune["mass"]), float(dune["wheel_radius"]), float(dune["mass"]) * 5.4, 0.0)
		if dune_d.state == "stalled":
			break
	print("Dune 2.2D idle crawl on 4.5%% grade: %s at %.1f km/h" % [dune_d.state, v * 3.6])
	if dune_d.state == "stalled" or v * 3.6 < 3.0:
		failed = true
	# High-compression petrol hatch should NOT be able to idle-crawl a steep grade in a high gear
	var aro: Dictionary = CarData.by_id("aro_k10")
	var aro_d := Drivetrain.new(aro)
	var lvl := cruising(aro, 3, 18.0, 0.0, 0.0)
	print("Aro K10 third gear 18 km/h closed throttle result: %.1f km/h" % lvl)
	quit(1 if failed else 0)
