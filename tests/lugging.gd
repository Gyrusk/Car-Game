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


func cutoff_frac(s: Dictionary, g: int) -> float:
	if s["diesel"]:
		return float(Drivetrain.DIESEL_FIRST_STALL_IDLE_FRAC) if (g == 1 or g == -1) else float(Drivetrain.DIESEL_STALL_IDLE_FRAC)
	return float(Drivetrain.PETROL_FIRST_STALL_IDLE_FRAC) if (g == 1 or g == -1) else float(Drivetrain.PETROL_STALL_IDLE_FRAC)


func _init() -> void:
	# Per-car coast-down table: closed throttle, clutch locked, flat road.
	var cases := [[3, 18.0], [4, 30.0], [4, 25.0], [5, 40.0], [6, 50.0]]
	var headers := ["3rd@18", "4th@30", "4th@25", "5th@40", "6th@50"]
	print("STALL TABLE (closed throttle coast, clutch locked, flat):")
	print("%-20s | %-18s | %-18s | %-18s | %-18s | %-18s" % ["car", headers[0], headers[1], headers[2], headers[3], headers[4]])
	for s in CarData.all():
		var d := Drivetrain.new(s)
		var row := "%-20s" % s.name
		for ci in cases.size():
			var g: int = cases[ci][0]
			var start_kmh: float = cases[ci][1]
			if g > d.n_gears:
				row += " | %-18s" % "n/a"
				continue
			var r := run(s, g, start_kmh, 0.0, 0.0, 0.0)
			var cell := "NO STALL %.1fkm/h" % r.kmh
			if r.stall:
				cell = "%.1fkm/h %.1fs" % [r.kmh, r.seconds]
			row += " | %-18s" % cell
			check(r.stall, "%s should stall coasting in gear %d from %.0f km/h" % [s.name, g, start_kmh])
			check(r.peak > 0.5, "%s should lug (>0.5) before stalling in gear %d from %.0f km/h (lug %.2f)" % [s.name, g, start_kmh, r.peak])
			if r.stall:
				var cut_speed := d.speed_at_rpm(g, d.idle_rpm * cutoff_frac(s, g))
				check(r.kmh <= cut_speed + 0.3, "%s gear %d stalled at %.1f km/h above cutoff speed %.1f" % [s.name, g, r.kmh, cut_speed])
		print(row)

	# Load-dependent lug + hill stall, clutch-in safety, idle first gear, diesels vs petrol.
	for s in CarData.all():
		var level := run(s, 3, 18.0, 0.0, 0.0, 0.0, 10.0)
		var hill := run(s, 3, 18.0, 0.06, 0.08, 0.0, 12.0)
		var open := run(s, 3, 18.0, 0.0, 0.0, 1.0, 6.0)
		var first := run(s, 1, 4.0, 0.0, 0.0, 0.0, 6.0)
		print("%-20s | 3rd 18 closed: stall=%s t=%.1fs lug=%.2f | 6%% hill: stall=%s t=%.1fs lug=%.2f shake=%.2f | clutch in: stall=%s | 1st idle: stall=%s kmh=%.1f" % [s.name, level.stall, level.seconds, level.peak, hill.stall, hill.seconds, hill.peak, hill.shake, open.stall, first.stall, first.kmh])
		check(not open.stall and open.peak <= 0.0, "Clutch disengaged must never lug or stall: " + s.name)
		check(hill.stall and hill.peak > 0.5 and hill.shake > 0.2, "6% grade in 3rd should lug and stall: " + s.name)
		# Idling in first gear on level ground is allowed as long as it either keeps
		# rolling at idle creep or stalls at a plausible very low speed.
		check(not first.stall or first.kmh <= 6.0, "Stalled at an implausibly high speed in first: " + s.name)

	# Diesels tolerate a deeper rpm dip than petrols before the hard stall cutoff,
	# but still stall when the gear is clearly too high (checked in the table above).
	for s in CarData.all():
		var g_cut := Drivetrain.new(s).speed_at_rpm(2, float(s["idle"]) * 0.84)
		var probe := run(s, 2, g_cut, 0.0, 0.0, 0.0, 0.12)
		if s["diesel"]:
			check(not probe.stall and probe.peak > 0.5, "Diesel should still be lugging at 0.84x idle in 2nd: " + s.name)
		else:
			check(probe.stall, "Small petrol should stall below 0.86x idle in 2nd: " + s.name)
	print("Diesel lugging-resistance window verified (petrol stalls at 0.84x idle in 2nd, diesel still lugging).")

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
