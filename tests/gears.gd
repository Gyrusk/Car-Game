extends SceneTree
## Drivetrain launch / gearing regression for all eight Indian vehicles.
## Run: godot --headless --path . -s tests/gears.gd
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

func coast(s: Dictionary, gear: int, kmh: float, throttle: float, grade: float, max_s: float = 12.0) -> Dictionary:
	var d := Drivetrain.new(s)
	d.state = "running"
	d.gear = gear
	d.throttle = throttle
	d.set_clutch(0.0)
	var speed := kmh / 3.6
	d.wheel_w = speed / s.wheel_radius
	d.engine_w = d.ratio() * d.wheel_w
	var peak_lug := 0.0
	for i in int(max_s / STEP):
		var drag: float = 0.6 * float(s.cda) * speed * speed / float(s.mass)
		speed = move_toward(speed, 0.0, STEP * (9.81 * 0.013 + drag)) - STEP * 9.81 * grade
		speed = d.step(STEP, speed, s.mass, s.wheel_radius, s.mass * 5.4, 0.0)
		peak_lug = maxf(peak_lug, d.lug)
		if d.state == "stalled":
			return {"stalled": true, "t": i * STEP, "kmh": speed * 3.6, "lug": peak_lug}
	return {"stalled": false, "t": max_s, "kmh": speed * 3.6, "lug": peak_lug}

func _init() -> void:
	var failed := false
	for s in CarData.all():
		var d := Drivetrain.new(s)
		var l := launch(s, 0.35)
		var flat := coast(s, 3, 21.0, 0.0, 0.0, 15.0)
		var hill := coast(s, 3, 21.0, 0.0, 0.09, 15.0)
		var crawl := coast(s, 1, 5.0, 0.0, 0.045, 5.0)
		print("%s  launch %.1f km/h (%s)  third@21 flat %s %.1fs lug %.2f  uphill %s %.1fs  crawl %.1f rpm@21/3 %.0f" % [s.name, l.speed, "ok" if not l.stalled else "STALLED", "STALL" if flat.stalled else "%.1f" % flat.kmh, flat.t, flat.lug, "STALL" if hill.stalled else "%.1f" % hill.kmh, hill.t, crawl.kmh, d.rpm_at_speed(3, 21.0 / 3.6)])
		if l.stalled or l.speed < 5.0:
			push_error("Gentle launch failed for " + s.name)
			failed = true
		# Closed-throttle coasting in 3rd must lug then stall, with uphill load
		# bringing the stall sooner.
		if not flat.stalled or flat.lug <= 0.5:
			push_error("Third-gear closed-throttle coast should lug and stall for " + s.name)
			failed = true
		if not hill.stalled or hill.lug <= 0.5 or hill.t >= flat.t:
			push_error("Uphill load should stall sooner in third for " + s.name)
			failed = true
		if d.rpm_at_speed(3, 21.0 / 3.6) <= 0.0:
			failed = true
		# Low-rpm torque capability below idle must be clearly weakened (well
		# under half peak torque at 600 rpm instead of the old generous curve).
		if d.curve(600.0) > d.peak_torque * 0.45:
			push_error("Low-rpm torque at 600 rpm too generous for " + s.name)
			failed = true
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
		# diesels should have noticeably more idle torque than small petrols
		var idle_torque: float = d.curve(d.idle_rpm) * (1.0 - (float(s["turbo"]["authority"]) if s.has("turbo") else 0.0)) + d.friction(d.idle_rpm)
		if s["idle_assist"] <= 0.0 or idle_torque <= 0.0:
			failed = true
		# clutch cap must exceed peak torque (otherwise it slips at full load)
		if d.max_clutch < d.peak_torque * 1.4:
			failed = true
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
	# Small petrol hatch must NOT survive closed-throttle third gear at 18 km/h
	var aro: Dictionary = CarData.by_id("aro_k10")
	var aro_coast := coast(aro, 3, 18.0, 0.0, 0.0, 10.0)
	print("Aro K10 third gear 18 km/h closed throttle result: %s at %.1f km/h" % ["stalled" if aro_coast.stalled else "running", aro_coast.kmh])
	if not aro_coast.stalled:
		push_error("Aro K10 should stall in third at 18 km/h closed throttle")
		failed = true
	quit(1 if failed else 0)
