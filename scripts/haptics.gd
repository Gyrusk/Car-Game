class_name Haptics
extends Node
## Controller vibration. Weak = small high-frequency motor (right grip),
## strong = big low-frequency motor (left grip).
## Feedback covers: clutch bite & slip, engine rpm/load, lugging, stall,
## ABS, wheelspin, road imperfections / speed breakers, gear shifts, impacts.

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
	# Always decay impact state and clear the car's impact, even without a device.
	impact_level *= exp(-delta * 7.0)
	var raw_impact := 0.0
	if car != null:
		raw_impact = clampf(car.impact / 9.0, 0.0, 1.0)
		impact_level = maxf(impact_level, raw_impact)
		car.impact = 0.0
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
	# --- engine character ---
	if d.state == "running":
		w += 0.025 + 0.07 * d.eff_throttle * (rpm / d.redline)
		if d.spec["cyl"] >= 8 or d.spec["diesel"]:
			s += 0.05 * (1.0 - rpm / d.redline) # lumpy big engine at idle
		if d.has_turbo and d.turbo_boost > 0.2:
			w += 0.04 * d.turbo_boost
	elif d.state == "cranking":
		s += 0.3 + 0.25 * _sq(11.0)
		w += 0.1
	# --- clutch: feel the bite point and the slip ---
	if d.gear != 0 and d.engagement > 0.0 and d.engagement < 0.995 and (d.state == "running" or absf(car.u) > 0.5):
		var slipk := clampf(absf(d.slip_rpm) / 1500.0, 0.0, 1.0)
		# A pressure-free pedal sends no bite vibration. Let the driver
		# feel the actual torque being transmitted as the plates take up.
		var bite_load := smoothstep(0.01, 0.26, absf(d.clutch_torque) / maxf(d.peak_torque, 1.0))
		w += bite_load * (0.12 + 0.35 * slipk)
		s += bite_load * 0.36 * slipk
	if d.clutch_heat > 0.68 and d.state == "running":
		var hot := clampf((d.clutch_heat - 0.68) / 0.32, 0.0, 1.0)
		w += 0.28 * hot
		s += 0.12 * hot * _sq(7.0)
	# --- lugging shudder ---
	if d.lug > 0.0:
		var f := 6.0 + 6.0 * (1.0 - d.lug)
		s += d.lug * (0.30 + 0.70 * _sq(f))
		w += d.lug * 0.2
	if d.fuel_cut and d.state == "running":
		w += 0.55 * _sq(16.0)
		s += 0.15
	if d.over_rev:
		s += 0.6
		w += 0.4
	# --- ABS ---
	if car.abs_timer > 0.0:
		w += 0.38 * _sq(13.0)
	# --- wheelspin ---
	var spin := 0.0
	for i in 4:
		if car.wheel_spin[i]:
			spin = maxf(spin, 1.0)
	if spin > 0.0:
		w += 0.30 * spin * (0.6 + 0.4 * _sq(9.0))
		s += 0.12 * spin * clampf(car.in_throttle, 0.0, 1.0)
	w += car.slide * 0.3
	# --- surface / bumps / speed breakers ---
	var spd := absf(car.u)
	if car.surface < 0.5 and spd > 0.5:
		s += minf(0.1 + spd * 0.012, 0.35) * (0.6 + 0.4 * randf())
		w += 0.08
	if car.bump_jolt > 0.02:
		var jolt := clampf(car.bump_jolt * 0.22, 0.0, 0.6)
		s += jolt
		w += jolt * 0.4
	# --- impact and queued events ---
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
