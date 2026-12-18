extends SceneTree
## Low-RPM lugging, stalling, coast-down thresholds and bump-start regression.
## Run: godot --headless --path . -s tests/lugging.gd
const H := 1.0 / 480.0
const MAX_SECONDS := 45.0

var failed := false


func check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		failed = true


func run(s: Dictionary, g: int, kmh: float, grade: float, pedal: float, clutch: float, seconds: float = MAX_SECONDS) -> Dictionary:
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
	var n := int(seconds / H)
	for i in n:
		var drag: float = 0.6 * float(s["cda"]) * speed * speed / float(s["mass"])
		speed = move_toward(speed, 0.0, H * (9.81 * 0.013 + drag)) - H * 9.81 * grade
		speed = d.step(H, speed, float(s["mass"]), float(s["wheel_radius"]), float(s["mass"]) * 5.4, 0.0)
		peak = maxf(peak, d.lug)
		shake = maxf(shake, absf(d.shudder))
		if d.state == "stalled":
			return {"stall": true, "seconds": i * H, "peak": peak, "shake": shake, "kmh": speed * 3.6, "stalls": d.stalls, "rpm": d.rpm(), "events": d.events.duplicate()}
	return {"stall": false, "seconds": seconds, "peak": peak, "shake": shake, "kmh": speed * 3.6, "stalls": d.stalls, "rpm": d.rpm(), "events": d.events.duplicate()}


func _init() -> void:
	# Independent bounds, then check the actual coast-down against the HUD.
	var limits := [Vector2.ZERO, Vector2(4, 6), Vector2(10, 13), Vector2(17, 21),
		Vector2(26, 30), Vector2(34, 42), Vector2(42, 52)]
	var bands := [0, 0, 20, 30, 50, 70, 90, 130]
	print("Coast-down km/h     |  2nd |  3rd |  4th |  5th |  6th")
	for s in CarData.all():
		var d := Drivetrain.new(s)
		var row := "%-20s" % s.name
		for g in range(1, d.n_gears + 1):
			var tag := "%s gear %d" % [s.name, g]
			var band := d.gear_band_kmh(g)
			check(band == Vector2(bands[g], bands[g+1]), tag + " shift guide")
			var floor_kmh := d.stall_speed_kmh(g)
			var bounds: Vector2 = limits[g]
			check(floor_kmh >= bounds.x and floor_kmh <= bounds.y, tag + " floor %.2f" % floor_kmh)
			if g == 1:
				continue
			var r := run(s, g, floor_kmh + 3.0, 0.0, 0.0, 0.0)
			row += " | %4.1f" % r.kmh
			check(r.stall and r.peak > 0.5 and r.shake > 0.2, tag + " lug, shake, stall")
			check(r.kmh >= bounds.x and r.kmh <= bounds.y and absf(r.kmh - floor_kmh) < 0.5,
				tag + " coast %.2f vs HUD %.2f" % [r.kmh, floor_kmh])
			var cruise := run(s, g, band.x, 0.0, 0.32, 0.0, 3.0)
			check(not cruise.stall and cruise.kmh >= band.x - 0.5,
				tag + " should sustain %.0f km/h, ended %.1f" % [band.x, cruise.kmh])
		print(row)
		if s.has("fourwd"):
			var low: float = s.fourwd.low
			d.gear = 4
			d.state = "running"
			var road := d.stall_speed_kmh(4, low)
			check(absf(road * low - d.stall_speed_kmh(4)) < 0.01, s.name + " 4L readout")
			for delta in [1.5, -1.5]:
				var wheel: float = (road + delta) / 3.6 / s.wheel_radius
				d.engine_w = wheel * d.ratio() * low
				for tick in 120:
					d.drive_step(H, wheel, d.wheel_inertia, low)
				check((d.state == "running") == (delta > 0), s.name + " 4L cutoff")

	# Load-dependent lug + hill stall, clutch-in safety, idle first gear, diesels vs petrol.
	for s in CarData.all():
		var level := run(s, 3, 18.0, 0.0, 0.0, 0.0, 10.0)
		var hill := run(s, 3, 23.0, 0.06, 0.08, 0.0, 12.0)
		check(level.stall, s.name + " stalls at 18 km/h in third")
		var open := run(s, 3, 18.0, 0.0, 0.0, 1.0, 6.0)
		var first := run(s, 1, 4.0, 0.0, 0.0, 0.0, 6.0)
		print("%-20s | 3rd 18 closed: stall=%s t=%.1fs lug=%.2f | 6%% hill: stall=%s t=%.1fs lug=%.2f shake=%.2f | clutch in: stall=%s | 1st idle: stall=%s kmh=%.1f" % [s.name, level.stall, level.seconds, level.peak, hill.stall, hill.seconds, hill.peak, hill.shake, open.stall, first.stall, first.kmh])
		check(not open.stall and open.peak <= 0.0, "Clutch disengaged must never lug or stall: " + s.name)
		check(hill.stall and hill.peak > 0.5 and hill.shake > 0.2, "6% grade in 3rd should lug and stall: " + s.name)
		# Idling in first gear on level ground is allowed as long as it either keeps
		# rolling at idle creep or stalls at a plausible very low speed.
		check(not first.stall or first.kmh <= 6.0, "Stalled at an implausibly high speed in first: " + s.name)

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
		check(started, "Bump start in 2nd at 25 km/h should work: " + s.name)

	# Implausibly slow bump-start attempt in first must not fire.
	for s in CarData.all():
		var d := Drivetrain.new(s)
		d.state = "stalled"
		d.gear = 1
		var u := 7.0 / 3.6 # 7 km/h: too slow for a bump start
		d.wheel_w = u / float(s["wheel_radius"])
		d.engine_w = 0.0
		d.set_clutch(0.0)
		var bumped := false
		for i in 240:
			d.throttle = 0.0
			u = move_toward(u, 0.0, H * 9.81 * 0.013)
			u = d.step(H, u, float(s["mass"]), float(s["wheel_radius"]), float(s["mass"]) * 5.4, 0.0)
			if d.state == "running" and d.events.has("bump"):
				bumped = true
		check(not bumped, "Bump start should require a plausible rolling speed: " + s.name)

	# No stall -> bump -> stall flapping while rolling/braking in a high gear.
	for s in CarData.all():
		var d := Drivetrain.new(s)
		d.state = "running"
		d.gear = 3
		d.throttle = 0.0
		d.set_clutch(0.0)
		var speed := 18.0 / 3.6
		d.wheel_w = speed / float(s["wheel_radius"])
		d.engine_w = d.wheel_w * d.ratio()
		for i in int(12.0 / H):
			speed = move_toward(speed, 0.0, H * 9.81 * 0.013)
			# apply braking once the car has stalled
			var brake_tq := 0.0
			if d.state == "stalled":
				brake_tq = float(s["mass"]) * 9.81 * 0.4 * float(s["wheel_radius"])
			speed = d.step(H, speed, float(s["mass"]), float(s["wheel_radius"]), float(s["mass"]) * 5.4, brake_tq)
			if d.state == "stalled" and d.stalls >= 1:
				break
		var stalls_at_stall := d.stalls
		for i in int(2.0 / H):
			var brake_tq := float(s["mass"]) * 9.81 * 0.4 * float(s["wheel_radius"])
			speed = d.step(H, speed, float(s["mass"]), float(s["wheel_radius"]), float(s["mass"]) * 5.4, brake_tq)
		check(d.stalls == 1 and stalls_at_stall == 1 and not d.events.has("bump"), "Rolling/braking after stall must not flap bump/stall: " + s.name)
		check(d.state == "stalled", "Stays stalled after rolling stall: " + s.name)

	print("LUGGING TEST: ", "FAILED" if failed else "ALL PASSED")
	quit(1 if failed else 0)
