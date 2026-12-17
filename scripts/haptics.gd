class_name Haptics
extends Node
## Controller vibration. Weak = small high-frequency motor (right grip),
## strong = big low-frequency motor (left grip).

var device := -1
var strength := 1.0
var pulses: Array = [] # [weak, strong, time_left, duration, freq]
var t := 0.0
var send_t := 0.0
var impact_level := 0.0
var active_last := false


func add_pulse(weak: float, strong: float, dur: float, freq := 0.0) -> void:
	pulses.append([weak, strong, dur, dur, freq])


func _sq(f: float) -> float:
	return 1.0 if sin(t * TAU * f) > 0.0 else 0.0


func update(delta: float, car: CarSim, active: bool) -> void:
	t += delta
	if device < 0:
		return
	if not active or strength <= 0.0 or car == null:
		if active_last:
			Input.stop_joy_vibration(device)
			active_last = false
		pulses.clear()
		return

	var d := car.dt
	var w := 0.0
	var s := 0.0
	var rpm := d.rpm()
	if d.state == "running":
		w += 0.03 + 0.07 * d.eff_throttle * (rpm / d.redline)
		if d.spec["cyl"] >= 8 or d.spec["diesel"]:
			s += 0.05 * (1.0 - rpm / d.redline) # lumpy big engine at idle
	elif d.state == "cranking":
		s += 0.3 + 0.25 * _sq(11.0)
		w += 0.1

	# --- clutch: you feel the bite point and the slip ---
	if d.gear != 0 and d.engagement > 0.0 and d.engagement < 0.995 and (d.state == "running" or absf(car.u) > 0.5):
		var slipk := clampf(absf(d.slip_rpm) / 1500.0, 0.0, 1.0)
		w += 0.16 + 0.5 * slipk * (0.3 + 0.7 * d.engagement)
		s += 0.38 * slipk * d.engagement

	# --- lugging shudder ---
	if d.lug > 0.0:
		var f := 6.0 + 6.0 * (1.0 - d.lug)
		s += d.lug * (0.3 + 0.7 * _sq(f))
		w += d.lug * 0.2

	if d.fuel_cut and d.state == "running":
		w += 0.55 * _sq(16.0)
		s += 0.15
	if d.over_rev:
		s += 0.6
		w += 0.4

	if car.abs_timer > 0.0:
		w += 0.38 * _sq(13.0)
	w += car.slide * 0.3
	var spd := absf(car.u)
	if car.surface < 0.5 and spd > 0.5:
		s += minf(0.1 + spd * 0.012, 0.35) * (0.6 + 0.4 * randf())
		w += 0.08

	impact_level = maxf(impact_level * exp(-delta * 7.0), clampf(car.impact / 9.0, 0.0, 1.0))
	car.impact = 0.0
	s += impact_level
	w += impact_level * 0.6

	for p in pulses:
		p[2] -= delta
		var k: float = clampf(p[2] / p[3], 0.0, 1.0)
		var gate: float = _sq(p[4]) if p[4] > 0.0 else 1.0
		w += p[0] * k * gate
		s += p[1] * k * gate
	pulses = pulses.filter(func(p): return p[2] > 0.0)

	w = clampf(w * strength, 0.0, 1.0)
	s = clampf(s * strength, 0.0, 1.0)
	send_t -= delta
	if send_t <= 0.0:
		send_t = 0.033
		if w + s < 0.01:
			if active_last:
				Input.stop_joy_vibration(device)
				active_last = false
		else:
			Input.start_joy_vibration(device, w, s, 0.12)
			active_last = true


func stop() -> void:
	if device >= 0:
		Input.stop_joy_vibration(device)
	active_last = false
	pulses.clear()
