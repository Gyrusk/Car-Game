extends SceneTree
## Low-RPM lugging, stalling and bump-start regression (pure drivetrain).
## Run: godot --headless --path . -s tests/lugging.gd --quit-after 1
const H := 1.0 / 480.0

func run(s: Dictionary, g: int, kmh: float, grade: float, pedal: float, clutch: float) -> Dictionary:
	var d := Drivetrain.new(s)
	d.state = "running"
	d.gear = g
	d.throttle = pedal
	d.set_clutch(clutch)
	var speed := kmh / 3.6
	d.wheel_w = speed / float(s["wheel_radius"])
	d.engine_w = d.idle_rpm / d.TO_RPM if clutch > 0.0 else d.wheel_w * d.ratio()
	var peak := 0.0
	var shake := 0.0
	var stalls := 0
	for i in 12000:
		var drag: float = 0.6 * float(s["cda"]) * speed * speed / float(s["mass"])
		speed = move_toward(speed, 0.0, H * (9.81 * 0.013 + drag)) - H * 9.81 * grade
		speed = d.step(H, speed, float(s["mass"]), float(s["wheel_radius"]), float(s["mass"]) * 5.4, 0.0)
		peak = maxf(peak, d.lug)
		shake = maxf(shake, absf(d.shudder))
		if d.state == "stalled":
			return {"stall": true, "seconds": i * H, "peak": peak, "shake": shake, "kmh": speed * 3.6, "stalls": d.stalls}
	return {"stall": false, "peak": peak, "shake": shake, "kmh": speed * 3.6, "stalls": d.stalls}

func _init() -> void:
	var failed := false
	for s in CarData.all():
		var level := run(s, 3, 18.0, 0.0, 0.0, 0.0)
		var hill := run(s, 3, 18.0, 0.06, 0.08, 0.0)
		var open := run(s, 3, 18.0, 0.0, 0.0, 1.0)
		var first := run(s, 1, 4.0, 0.0, 0.0, 0.0)
		print("%s | 3rd 18 km/h closed: stall=%s t=%.1fs kmh=%.1f lug=%.2f | 6%% hill: stall=%s t=%.1fs | clutch in: stall=%s | 1st idle: stall=%s kmh=%.1f" % [s.name, level.stall, level.get("seconds", -1.0), level.kmh, level.peak, hill.stall, hill.get("seconds", -1.0), open.stall, first.stall, first.kmh])
		if open.stall or open.peak > 0.0:
			push_error("Clutch disengaged must never lug or stall: " + s.name)
			failed = true
		if not hill.stall or hill.peak < 0.5 or hill.shake < 0.2:
			push_error("6% grade in 3rd should lug and stall: " + s.name)
			failed = true
		# Idling in first gear on level ground is allowed for all cars as long as they do not stall
		# from an implausible speed: the car should either keep rolling or stall at low speed.
		if first.stall and first.kmh > 6.0:
			push_error("Stalled at an implausibly high speed in first: " + s.name)
			failed = true
		if s["diesel"] and level.stall:
			# Small petrol hatchbacks stall in third at 18 km/h; torquey diesels hold.
			push_error("Diesel should not stall in third at 18 km/h: " + s.name)
			failed = true
		if s["id"] in ["aro_k10", "saffron_120", "vega_120"] and not level.stall:
			push_error("Small petrol should stall in third at 18 km/h closed throttle: " + s.name)
			failed = true
	# Bump start test: stalled in 2nd at 25 km/h, release clutch
	for s in CarData.all():
		var d := Drivetrain.new(s)
		d.state = "stalled"
		d.gear = 2
		var u := 7.0
		d.wheel_w = u / float(s["wheel_radius"])
		d.engine_w = 0.0
		d.set_clutch(0.0)
		var started := false
		for i in 480:
			d.throttle = 0.0
			u = move_toward(u, 0.0, H * 9.81 * 0.013)
			u = d.step(H, u, float(s["mass"]), float(s["wheel_radius"]), float(s["mass"]) * 5.4, 0.0)
			if d.state == "running":
				started = true
				break
		print("  bump start 2nd @25 km/h %s: %s rpm %.0f" % [s.name, "OK" if started else "FAILED", d.rpm()])
		if not started:
			failed = true
	quit(1 if failed else 0)
