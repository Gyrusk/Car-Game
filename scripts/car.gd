class_name CarSim
extends Node3D
## Four-wheel vehicle dynamics + manual drivetrain integration.
##
## Planar 3-DOF chassis (forward, lateral, yaw) with a 3-DOF sprung body
## (heave, roll, pitch) driven by four independent spring/damper corners.
## Each wheel has its own angular velocity, slip ratio, slip angle, surface
## grip and ABS pressure. Engine/clutch/gearbox power reaches the driven
## wheels through an open differential (or a locked centre in 4H/4L).
## Rendering is delegated to VehicleVisual, which loads the detailed GLB
## model, rotates wheels/steering wheel, moves the suspension and lights.

const G := 9.81
const WHEEL_COUNT := 4
const FL := 0
const FR := 1
const RL := 2
const RR := 3
const TO_RPM := 60.0 / TAU

# --- spec / configuration ---
var spec: Dictionary
var dt: Drivetrain
var world
var visual = null
var drive := "FWD"
var fourwd: Dictionary = {}
var fourwd_mode := 0 # 0 = 2H, 1 = 4H, 2 = 4L
var fourwd_enabled := false
var mass := 1000.0
var kerb_mass := 1000.0
var payload := 400.0
var load_factor := 0.15 # fraction of payload carried (driver + luggage)
var sprung_mass := 900.0
var wf := 0.6
var wb := 2.5
var a := 1.0
var b := 1.5
var cgh := 0.5
var iz := 1500.0
var track_f := 1.5
var track_r := 1.5
var R := 0.3
var mu := 1.0
var cda := 0.7
var max_steer := 0.6
var steer_ratio := 15.0
var wheel_inertia := 1.0
var brake_g := 1.0
var brake_bias := 0.65
var handbrake_g := 0.32
var crr_road := 0.013
var crr_offroad := 0.07
var spring: Array[float] = [20000.0, 20000.0, 12000.0, 12000.0]
var damp: Array[float] = [1500.0, 1500.0, 1200.0, 1200.0]
var arb_f := 8000.0
var arb_r := 4000.0
var static_load: Array[float] = [3000.0, 3000.0, 2000.0, 2000.0]
var max_corner_load := 20000.0
var h_roll := 0.35
var h_pitch := 0.4
var i_roll := 500.0
var i_pitch := 1500.0

# wheel positions in body frame (x = left positive, z = forward positive)
var lx_w: Array[float] = [0.75, -0.75, 0.75, -0.75]
var lz_w: Array[float] = [1.25, 1.25, -1.25, -1.25]

# --- pose / planar state ---
var px := 0.0
var pz := 0.0
var yaw := 0.0
var u := 0.0 # forward speed m/s
var v := 0.0 # lateral speed m/s (positive = left)
var r := 0.0 # yaw rate rad/s
var steer_angle := 0.0
var steer_sens := 1.0

# --- inputs ---
var in_throttle := 0.0
var in_brake := 0.0
var in_clutch := 0.0
var in_steer := 0.0
var in_handbrake := 0.0
var ac_on := true

# --- sprung body state ---
var z_s := 0.0
var roll := 0.0
var pitch := 0.0
var vz_s := 0.0
var vroll := 0.0
var vpitch := 0.0

# --- wheels ---
var omega: Array[float] = [0.0, 0.0, 0.0, 0.0]
var steer_w: Array[float] = [0.0, 0.0, 0.0, 0.0]
var Fz: Array[float] = [3000.0, 3000.0, 2000.0, 2000.0]
var kappa: Array[float] = [0.0, 0.0, 0.0, 0.0]
var alpha_w: Array[float] = [0.0, 0.0, 0.0, 0.0]
var tire_fx: Array[float] = [0.0, 0.0, 0.0, 0.0]
var tire_fy: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_slip: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_vx: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_travel: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_offset: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_road: Array[float] = [0.0, 0.0, 0.0, 0.0]
var wheel_lock: Array[bool] = [false, false, false, false]
var wheel_spin: Array[bool] = [false, false, false, false]
var wheel_grip: Array[float] = [1.0, 1.0, 1.0, 1.0]
var abs_pressure: Array[float] = [1.0, 1.0, 1.0, 1.0]
var abs_active: Array[bool] = [false, false, false, false]
var abs_timers: Array[float] = [0.0, 0.0, 0.0, 0.0]
var abs_timer := 0.0 # legacy max timer for HUD/haptics
var drive_split: Array[float] = [0.5, 0.5, 0.0, 0.0]
var n_driven := 2
var final_drive_mode := 1.0 # current low-range multiplier

# internal per-substep scratch
var _spring: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _damp: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _static_load: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lx: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lz: Array[float] = [0.0, 0.0, 0.0, 0.0]
var prev_road: Array[float] = [0.0, 0.0, 0.0, 0.0]
var comps: Array[float] = [0.0, 0.0, 0.0, 0.0]
var df_corner: Array[float] = [0.0, 0.0, 0.0, 0.0]
var road_dot: Array[float] = [0.0, 0.0, 0.0, 0.0]
var fy_norm: Array[float] = [0.0, 0.0, 0.0, 0.0]
var fx_norm: Array[float] = [0.0, 0.0, 0.0, 0.0]
var surf_mu_fz: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _has_micro := false
var _has_grip := false
var _has_wheelh := false

# --- chassis / contact state ---
var surface := 1.0 # 1 road, 0 off-road
var water := 0.0
var slope_f := 0.0
var slope_l := 0.0
var ax := 0.0
var ay := 0.0
var impact := 0.0
var hit_pos := Vector3.ZERO
var slide := 0.0
var alpha_f := 0.0
var alpha_r := 0.0
var free_w := 0.0 # average non-driven wheel speed (rad/s)
var pressure: Array[float] = [1.0, 1.0]
var bump_jolt := 0.0

# --- electrical / driver ---
var lights_on := false
var high_beam := false
var night := 0.0
var indicator_left := false
var indicator_right := false
var hazards := false
var indicator_phase := 0.0
var horn_on := false
var engine_on_request := false

# --- trip / consumables ---
var fuel := 40.0
var odometer_m := 0.0
var trip_m := 0.0
var fuel_used_l := 0.0
var avg_fuel_lph := 0.0
var _fuel_t := 0.0
var stall_cooldown := 0.0

# --- legacy visual compatibility (old code referenced these) ---
var body: Node3D
var wheel_pivots: Array = []
var wheel_spinners: Array = []
var steering_wheel: Node3D
var hood_pos := Vector3.ZERO
var cockpit_pos := Vector3.ZERO


func setup(s: Dictionary, w) -> void:
	spec = s
	world = w
	dt = Drivetrain.new(s)
	load_factor = clampf(load_factor, 0.0, 1.0)
	_apply_spec_mass()
	drive = s["drive"]
	fourwd = s.get("fourwd", {})
	fourwd_enabled = not fourwd.is_empty()
	fourwd_mode = 0
	wf = s["weight_front"]
	wb = s["wheelbase"]
	a = wb * (1.0 - wf)
	b = wb * wf
	cgh = s["cg_height"]
	track_f = float(s.get("track_front", s["track"]))
	track_r = float(s.get("track_rear", s["track"]))
	R = s["wheel_radius"]
	mu = s["mu"]
	cda = s["cda"]
	max_steer = s["max_steer"]
	steer_ratio = float(s.get("steer_ratio", 15.0))
	wheel_inertia = float(s.get("wheel_inertia", 1.0))
	brake_g = s["brake_g"]
	brake_bias = float(s.get("brake_bias", 0.65))
	handbrake_g = float(s.get("handbrake_g", 0.32))
	var ln: float = s["length"]
	var wd: float = s["width"]
	iz = mass * (ln * ln + wd * wd) / 12.0 * 1.1
	sprung_mass = mass * 0.90
	var sus: Dictionary = s["sus"]
	spring = [float(sus["spring_f"]), float(sus["spring_f"]), float(sus["spring_r"]), float(sus["spring_r"])]
	damp = [float(sus["damp_f"]), float(sus["damp_f"]), float(sus["damp_r"]), float(sus["damp_r"])]
	arb_f = float(sus.get("arb_f", 6000.0))
	arb_r = float(sus.get("arb_r", 3000.0))
	lx_w = [track_f * 0.5, -track_f * 0.5, track_r * 0.5, -track_r * 0.5]
	lz_w = [a, a, -b, -b]
	_static_load = [mass * G * wf * 0.5, mass * G * wf * 0.5, mass * G * (1.0 - wf) * 0.5, mass * G * (1.0 - wf) * 0.5]
	static_load = _static_load.duplicate()
	max_corner_load = mass * G * 1.8
	h_roll = cgh * 0.55
	h_pitch = cgh * 0.75
	i_roll = sprung_mass * (track_f * track_f + cgh * cgh) / 12.0 * 1.1
	i_pitch = sprung_mass * (wb * wb + cgh * cgh) / 12.0 * 1.05
	_spring = spring.duplicate()
	_damp = damp.duplicate()
	_lx = lx_w.duplicate()
	_lz = lz_w.duplicate()
	_static_load = static_load.duplicate()
	fuel = float(s.get("tank", 40.0)) * 0.85
	_has_micro = world.has_method("road_micro_height")
	_has_grip = world.has_method("surface_grip_at")
	_update_drive_split()
	_build_visual()


func _apply_spec_mass() -> void:
	kerb_mass = float(spec["mass"])
	payload = float(spec.get("payload", kerb_mass * 0.4))
	mass = kerb_mass + 70.0 + payload * load_factor


func set_load(f: float) -> void:
	var was := load_factor
	load_factor = clampf(f, 0.0, 1.0)
	# preserve current suspension equilibrium approximately by recomputing static loads
	sprung_mass = mass * 0.9
	_apply_spec_mass()
	sprung_mass = mass * 0.9
	_static_load = [mass * G * wf * 0.5, mass * G * wf * 0.5, mass * G * (1.0 - wf) * 0.5, mass * G * (1.0 - wf) * 0.5]
	static_load = _static_load.duplicate()
	max_corner_load = mass * G * 1.8
	iz = mass * (float(spec["length"]) * float(spec["length"]) + float(spec["width"]) * float(spec["width"])) / 12.0 * 1.1
	i_roll = sprung_mass * (track_f * track_f + cgh * cgh) / 12.0 * 1.1
	i_pitch = sprung_mass * (wb * wb + cgh * cgh) / 12.0 * 1.05
	if was != load_factor:
		z_s = 0.0
		roll = 0.0
		pitch = 0.0


func _build_visual() -> void:
	visual = preload("res://scripts/vehicle_visual.gd").new()
	add_child(visual)
	visual.setup(self, spec)


func set_view(mode: int) -> void:
	if visual:
		visual.set_view(mode)


func set_steering_view(angle: float) -> void:
	# steering wheel rotation follows the physical steering input, even when not moving
	if visual:
		visual.set_steering_angle(angle)


func place(x: float, z: float, heading: float) -> void:
	px = x
	pz = z
	pitch = 0.0
	roll = 0.0
	surface = world.surface_at(x, z)
	yaw = heading
	u = 0.0
	v = 0.0
	r = 0.0
	ax = 0.0
	ay = 0.0
	steer_angle = 0.0
	z_s = 0.0
	vz_s = 0.0
	vroll = 0.0
	vpitch = 0.0
	for i in 4:
		omega[i] = 0.0
		steer_w[i] = 0.0
		kappa[i] = 0.0
		alpha_w[i] = 0.0
		wheel_slip[i] = 0.0
		wheel_travel[i] = 0.0
		wheel_lock[i] = false
		wheel_spin[i] = false
		abs_active[i] = false
		abs_pressure[i] = 1.0
		abs_timers[i] = 0.0
		prev_road[i] = 0.0
	steer_w = [0.0, 0.0, 0.0, 0.0]
	Fz = [_static_load[0], _static_load[1], _static_load[2], _static_load[3]]
	dt.wheel_w = 0.0
	dt.last_road_speed = NAN
	dt.load_fraction = 0.0
	free_w = 0.0
	abs_timer = 0.0
	pressure.fill(1.0)
	_update_slopes()
	_apply_transform()
	reset_physics_interpolation()
	if visual:
		visual.on_place()


func speed_kmh() -> float:
	return absf(u) * 3.6


func _update_drive_split() -> void:
	drive_split = [0.0, 0.0, 0.0, 0.0]
	final_drive_mode = 1.0
	if drive == "FWD":
		drive_split = [0.5, 0.5, 0.0, 0.0]
	elif drive == "AWD":
		drive_split = [0.25, 0.25, 0.25, 0.25]
	else: # RWD / part-time 4WD
		if fourwd_enabled and fourwd_mode >= 1:
			var mx := 0.5 if fourwd_mode == 1 else 0.5
			drive_split = [mx * 0.5, mx * 0.5, mx * 0.5, mx * 0.5]
			if fourwd_mode == 2:
				final_drive_mode = float(fourwd.get("low", 2.5))
		else:
			drive_split = [0.0, 0.0, 0.5, 0.5]
	n_driven = 0
	for s in drive_split:
		if s > 0.0:
			n_driven += 1
	n_driven = maxi(1, n_driven)


func drive_mode_label() -> String:
	if not fourwd_enabled:
		return drive
	var modes: Array = fourwd.get("modes", ["2H", "4H", "4L"])
	return str(modes[clampi(fourwd_mode, 0, modes.size() - 1)])


func cycle_fourwd() -> String:
	if not fourwd_enabled:
		return drive
	if absf(u) > 3.0 and fourwd_mode != 0:
		return drive_mode_label() + " (stop to shift)"
	if fourwd_mode == 0:
		fourwd_mode = 1
	elif fourwd_mode == 1:
		fourwd_mode = 2
	else:
		fourwd_mode = 0
	_update_drive_split()
	return drive_mode_label()


func is_4lo() -> bool:
	return fourwd_enabled and fourwd_mode == 2


func physics_step(delta: float) -> void:
	dt.throttle = in_throttle
	dt.ac_on = ac_on
	dt.set_clutch(in_clutch)
	# steering: speed-sensitive lock and smooth actuator
	var spd := absf(u)
	var sk := lerpf(0.24, 1.0, 1.0 / (1.0 + pow(spd / 13.0, 1.6)))
	var target := clampf(-in_steer * max_steer * sk * steer_sens, -max_steer, max_steer)
	var rate := lerpf(3.2, 4.6, clampf(spd / 25.0, 0.0, 1.0))
	steer_angle = move_toward(steer_angle, target, rate * delta)
	surface = world.surface_at(px, pz)
	water = world.water_depth(px, pz)
	_update_slopes()
	_update_wheel_grip()
	var u0 := u
	var v0 := v
	var n := 4
	var h := delta / n
	for i in n:
		_substep(h)
	# body acceleration estimates (filtered) feed suspension & visuals
	var raw_ax := (u - u0) / delta
	ax = lerpf(ax, raw_ax, 0.25)
	ay = lerpf(ay, u * r, 0.25)
	# world collision (buildings, trees, props, map bounds) after chassis integration
	_collide()
	# legacy single-axle diagnostics
	alpha_f = alpha_w[FL]
	alpha_r = alpha_w[RL]
	var max_a := 0.0
	var long_max := 0.0
	var free_sum := 0.0
	var free_n := 0
	var any_abs := 0.0
	for i in 4:
		max_a = maxf(max_a, absf(alpha_w[i]))
		var slip_vel := omega[i] * R - wheel_vx[i]
		var lat := clampf((absf(alpha_w[i]) - 0.10) * 4.0, 0.0, 1.0) * clampf(spd / 6.0, 0.0, 1.0)
		var lon := clampf((absf(slip_vel) - 1.0) / 5.0, 0.0, 1.0) * clampf(absf(omega[i] * R) / 4.0 + 0.25, 0.0, 1.0)
		if in_handbrake > 0.3 and i >= 2 and spd > 2.0:
			lon = maxf(lon, 0.75)
		wheel_slip[i] = maxf(lat, lon)
		long_max = maxf(long_max, absf(slip_vel))
		if drive_split[i] <= 0.0:
			free_sum += omega[i]
			free_n += 1
		any_abs = maxf(any_abs, abs_timers[i])
	free_w = free_sum / maxf(1.0, float(free_n))
	abs_timer = any_abs
	slide = clampf((max_a - 0.12) * 5.0, 0.0, 1.0) * clampf(spd / 5.0, 0.0, 1.0)
	if long_max > 2.0 and dt.tire_slipping:
		slide = maxf(slide, 0.7 * clampf((long_max - 2.0) / 4.0, 0.0, 1.0))
	dt.tire_slipping = long_max > 1.5 and (in_throttle > 0.15 or in_brake > 0.2)
	# trip computer
	var dist := absf(u) * delta
	odometer_m += dist
	trip_m += dist
	if dt.state == "running":
		var disp_f := clampf(float(spec.get("displacement_cc", 1200)) / 1400.0, 0.55, 2.2)
		var lph := (0.35 + (dt.rpm() / 1000.0) * (0.30 + 2.4 * dt.eff_throttle)) * disp_f * (0.85 if spec["diesel"] else 1.0)
		var used := lph / 3600.0 * delta
		fuel_used_l += used
		fuel = maxf(0.0, fuel - used)
		_fuel_t += delta
		if _fuel_t > 2.0:
			avg_fuel_lph = lerpf(avg_fuel_lph, lph, 0.15)
			_fuel_t = 0.0
		if fuel <= 0.0 and dt.state == "running":
			dt.state = "stalled"
			dt.events.append("stall")
	if water > 0.7 and dt.state == "running":
		dt.state = "stalled"
		dt.events.append("flood")
	# visual transforms + animation
	_apply_transform()
	if visual:
		visual.sync(self, delta)
	# brake pressure mirror for legacy HUD
	pressure[0] = (abs_pressure[FL] + abs_pressure[FR]) * 0.5
	pressure[1] = (abs_pressure[RL] + abs_pressure[RR]) * 0.5
	# bump / speed-breaker jolt for haptics & audio
	bump_jolt = maxf(0.0, bump_jolt - delta * 4.0)


func _update_wheel_grip() -> void:
	var wet := 1.0
	if world.has_method("get_grip"):
		wet = float(world.get("grip"))
	else:
		wet = float(world.get("grip"))
	var sy := sin(yaw)
	var cy := cos(yaw)
	for i in 4:
		var wx := px + sy * lz_w[i] + cy * lx_w[i]
		var wz := pz + cy * lz_w[i] - sy * lx_w[i]
		var g: float = 1.0
		var on_road: bool = world.surface_at(wx, wz) > 0.5
		if not on_road:
			if _has_grip:
				g = float(world.surface_grip_at(wx, wz))
				g = clampf(g, 0.35, 0.9)
			else:
				g = 0.68
		var wd: float = world.water_depth(wx, wz)
		if wd > 0.08:
			g *= 0.62
		wheel_grip[i] = g * wet


func _update_slopes() -> void:
	var sy := sin(yaw)
	var cy := cos(yaw)
	var d := 1.4
	slope_f = (world.height(px + sy * d, pz + cy * d) - world.height(px - sy * d, pz - cy * d)) / (2.0 * d)
	slope_l = (world.height(px + cy * d, pz - sy * d) - world.height(px - cy * d, pz + sy * d)) / (2.0 * d)


func _micro_at(x: float, z: float) -> float:
	if _has_micro:
		return float(world.road_micro_height(x, z))
	return 0.0


func _substep(h: float) -> void:
	var sy := sin(yaw)
	var cy := cos(yaw)
	# ------------------------------------------------------------------ steering
	var delta_ref := steer_angle
	if absf(delta_ref) > 0.0005:
		var rt := wb / tan(absf(delta_ref))
		rt = maxf(rt, track_f * 0.5 + 0.18)
		if delta_ref > 0.0:
			steer_w[FL] = atan(wb / (rt - track_f * 0.5))
			steer_w[FR] = atan(wb / (rt + track_f * 0.5))
		else:
			steer_w[FL] = -atan(wb / (rt + track_f * 0.5))
			steer_w[FR] = -atan(wb / (rt - track_f * 0.5))
	else:
		steer_w[FL] = 0.0
		steer_w[FR] = 0.0
	steer_w[RL] = 0.0
	steer_w[RR] = 0.0

	# -------------------------------------------------------- suspension / loads
	var max_jolt := 0.0
	for i in 4:
		var wx := px + sy * lz_w[i] + cy * lx_w[i]
		var wz := pz + cy * lz_w[i] - sy * lx_w[i]
		var micro := _micro_at(wx, wz)
		wheel_offset[i] = micro
		var road_i := slope_f * lz_w[i] + slope_l * lx_w[i] + micro
		var rdot := clampf((road_i - prev_road[i]) / h, -5.0, 5.0)
		prev_road[i] = road_i
		wheel_road[i] = road_i
		road_dot[i] = rdot
		max_jolt = maxf(max_jolt, absf(rdot))
		var dy := z_s + roll * lx_w[i] - pitch * lz_w[i]
		var dyd := vz_s + vroll * lx_w[i] - vpitch * lz_w[i]
		var comp := road_i - dy
		comps[i] = comp
		df_corner[i] = spring[i] * comp + damp[i] * (rdot - dyd)
	# anti-roll bars
	var arb_t := arb_f * 0.5 * (comps[FL] - comps[FR])
	df_corner[FL] += arb_t
	df_corner[FR] -= arb_t
	arb_t = arb_r * 0.5 * (comps[RL] - comps[RR])
	df_corner[RL] += arb_t
	df_corner[RR] -= arb_t
	var sum_df := 0.0
	var roll_m := 0.0
	var pitch_m := 0.0
	for i in 4:
		Fz[i] = clampf(static_load[i] + df_corner[i], 0.0, max_corner_load)
		wheel_travel[i] = clampf(comps[i], -0.16, 0.16)
		sum_df += df_corner[i]
		roll_m += df_corner[i] * lx_w[i]
		pitch_m -= df_corner[i] * lz_w[i]
	var az := sum_df / sprung_mass
	var aroll := (roll_m + sprung_mass * ay * h_roll) / i_roll
	var apitch := (pitch_m - sprung_mass * ax * h_pitch) / i_pitch
	vz_s += az * h
	vroll += aroll * h
	vpitch += apitch * h
	# light artificial damping on the visual body modes to prevent resonance drift
	vz_s *= 1.0 - minf(0.5, 0.6 * h)
	vroll *= 1.0 - minf(0.5, 0.8 * h)
	vpitch *= 1.0 - minf(0.5, 0.8 * h)
	z_s += vz_s * h
	roll += vroll * h
	pitch += vpitch * h
	if z_s > 0.22:
		z_s = 0.22; vz_s = minf(vz_s, 0.0)
	elif z_s < -0.22:
		z_s = -0.22; vz_s = maxf(vz_s, 0.0)
	if roll > 0.17:
		roll = 0.17; vroll = minf(vroll, 0.0)
	elif roll < -0.17:
		roll = -0.17; vroll = maxf(vroll, 0.0)
	if pitch > 0.13:
		pitch = 0.13; vpitch = minf(vpitch, 0.0)
	elif pitch < -0.13:
		pitch = -0.13; vpitch = maxf(vpitch, 0.0)
	bump_jolt = maxf(bump_jolt, max_jolt)

	# ------------------------------------------------------------ tyre slip state
	var fwd_x := sy
	var fwd_z := cy
	for i in 4:
		var lx := lx_w[i]
		var lz := lz_w[i]
		var vl := u - r * lx # body longitudinal velocity at wheel
		var vlat := v + r * lz # body lateral velocity at wheel
		var sd := sin(steer_w[i])
		var cd := cos(steer_w[i])
		var vx := vl * cd + vlat * sd
		var vy := -vl * sd + vlat * cd
		wheel_vx[i] = vx
		var den_a := maxf(absf(vx), 1.2)
		alpha_w[i] = atan2(vy, den_a)
		var den_k := maxf(absf(vx), 1.8)
		kappa[i] = (omega[i] * R - vx) / den_k
		var lim := mu * Fz[i] * wheel_grip[i]
		surf_mu_fz[i] = lim
		var fxp := sin(1.5 * atan(14.0 * kappa[i])) # normalised pure longitudinal
		var fyp := -sin(1.35 * atan(16.0 * alpha_w[i])) # normalised pure lateral
		fx_norm[i] = fxp
		fy_norm[i] = fyp
		# combined slip via friction ellipse (similarity)
		var gm := sqrt(fxp * fxp + fyp * fyp)
		if gm > 1.0:
			fxp /= gm
			fyp /= gm
		tire_fx[i] = fxp * lim
		tire_fy[i] = fyp * lim

	# ------------------------------------------------------------------ drivetrain
	var w_ref := 0.0
	for i in 4:
		if drive_split[i] > 0.0:
			w_ref += omega[i]
	w_ref /= maxf(1.0, float(n_driven))
	# Tyre impulses below already react against the chassis mass.
	# Only the rotating axle inertia belongs in the clutch solve.
	var t_out := dt.drive_step(h, w_ref, wheel_inertia * float(n_driven), final_drive_mode)
	# ------------------------------------------------------------------ brakes + ABS
	var total_brake_tq := in_brake * brake_g * mass * G * R
	var hb_tq_each := in_handbrake * handbrake_g * mass * G * R * 2.2 * 0.5
	var service_tq := [total_brake_tq * brake_bias * 0.5, total_brake_tq * brake_bias * 0.5, total_brake_tq * (1.0 - brake_bias) * 0.5, total_brake_tq * (1.0 - brake_bias) * 0.5]
	for i in 4:
		var vx := wheel_vx[i]
		var k := kappa[i]
		if in_brake > 0.04 and absf(vx) > 1.5:
			if abs_active[i]:
				abs_timers[i] = maxf(0.0, abs_timers[i] - h)
				if k < -0.14:
					abs_pressure[i] = maxf(0.0, abs_pressure[i] - h * 17.0)
					abs_timers[i] = 0.12
				elif k > -0.06:
					abs_pressure[i] = minf(1.0, abs_pressure[i] + h * 4.6)
				if abs_timers[i] <= 0.0 and abs_pressure[i] > 0.985:
					abs_active[i] = false
			elif k < -0.165 and service_tq[i] > 1.0:
				abs_active[i] = true
				abs_pressure[i] = maxf(0.18, abs_pressure[i] - 0.45)
				abs_timers[i] = 0.1
		else:
			abs_active[i] = false
			abs_pressure[i] = 1.0
			abs_timers[i] = maxf(0.0, abs_timers[i] - h)
	# ------------------------------------------------------------ per-wheel omega
	for i in 4:
		var tdrive := drive_split[i] * t_out
		var b_tot: float = service_tq[i] * (abs_pressure[i] if abs_active[i] else 1.0)
		if i >= 2:
			b_tot += hb_tq_each
		var lim_i := surf_mu_fz[i]
		var den_k := maxf(absf(wheel_vx[i]), 1.8)
		# derivative of combined longitudinal force w.r.t. wheel speed
		var dk := 0.03
		var k2 := kappa[i] + dk
		var fxn2 := sin(1.5 * atan(14.0 * k2))
		var gy := fy_norm[i]
		var gm2 := sqrt(fxn2 * fxn2 + gy * gy)
		var fx2 := (fxn2 / maxf(1.0, gm2)) * lim_i
		var fx0 := tire_fx[i]
		var kslope := (fx2 - fx0) / (dk * den_k) * R
		kslope = clampf(kslope, 0.0, 90000.0)
		var w0 := omega[i]
		var iw := wheel_inertia
		var w_free := (w0 + h * (tdrive - fx0 * R + kslope * R * w0) / iw) / (1.0 + h * kslope * R / iw)
		var b_imp: float = b_tot * h / iw
		var w_new := w_free
		if absf(w_free) <= b_imp:
			w_new = 0.0
		else:
			w_new = w_free - signf(w_free) * b_imp
		if absf(wheel_vx[i]) > 0.8 and signf(w_new) != signf(wheel_vx[i]) and absf(w_new) < 2.0:
			w_new = 0.0
		omega[i] = w_new
		# recompute the actual longitudinal/lateral force at the new wheel speed
		var k_new := (w_new * R - wheel_vx[i]) / den_k
		kappa[i] = k_new
		var fxn := sin(1.5 * atan(14.0 * k_new))
		var gmn := sqrt(fxn * fxn + gy * gy)
		var fx_comb := (fxn / maxf(1.0, gmn)) * lim_i
		var fy_comb := (gy / maxf(1.0, gmn)) * lim_i
		tire_fx[i] = fx_comb
		tire_fy[i] = fy_comb
		var slip_vel := absf(w_new * R - wheel_vx[i])
		wheel_lock[i] = (in_brake > 0.05 or in_handbrake > 0.3) and slip_vel > 2.0 and wheel_vx[i] * w_new <= 0.01 and absf(wheel_vx[i]) > 1.5
		wheel_spin[i] = in_throttle > 0.12 and slip_vel > 2.2 and absf(w_new * R) > absf(wheel_vx[i]) * 1.08

	# ------------------------------------------------------------ planar dynamics
	var fx_sum := 0.0
	var fy_sum := 0.0
	var mz_sum := 0.0
	for i in 4:
		var sd := sin(steer_w[i])
		var cd := cos(steer_w[i])
		var fx := tire_fx[i]
		var fy := tire_fy[i]
		var f_long := fx * cd - fy * sd
		var f_left := fx * sd + fy * cd
		fx_sum += f_long
		fy_sum += f_left
		mz_sum += lz_w[i] * f_left - lx_w[i] * f_long
	var sin_f := slope_f / sqrt(1.0 + slope_f * slope_f)
	var sin_l := slope_l / sqrt(1.0 + slope_l * slope_l)
	var drag := -0.5 * 1.2 * cda * u * absf(u)
	if water > 0.05:
		drag -= u * absf(u) * 120.0 * minf(water, 1.0) + u * 400.0 * minf(water, 1.0)
	u += h * ((fx_sum + drag) / mass - G * sin_f + v * r)
	v += h * (fy_sum / mass - G * sin_l - u * r)
	r += h * mz_sum / iz
	if absf(u) < 2.0:
		var damp_v := minf((1.0 - absf(u) / 2.0) * h * 6.0, 1.0)
		v -= v * damp_v
		r -= r * damp_v
	# rolling resistance (road vs off-road), applied as friction on body speed
	var crr := crr_road if surface > 0.5 else crr_offroad
	u = _fric(u, crr * G * h)
	v = _fric(v, crr * G * h * 0.4)
	# aero / rolling drag should not reverse the car
	if absf(u) < 0.03 and in_throttle < 0.02 and in_brake < 0.02 and absf(fx_sum) < 200.0:
		# hold at rest on level ground; on slopes gravity still wins naturally
		pass
	# pose
	px += (u * sy + v * cy) * h
	pz += (u * cy - v * sy) * h
	yaw += r * h


func _fric(val: float, dv: float) -> float:
	if absf(val) <= dv:
		return 0.0
	return val - signf(val) * dv


## Player car vs static world (buildings, trees, props, hoardings, map bounds).
## The chassis is covered by 5 overlapping circles along its centreline
## (radius = half width), each resolved with a rigid-body normal impulse,
## Coulomb friction and bounded restitution, so the car stops cleanly head-on
## and slides along walls instead of sticking. Position corrections are applied
## and re-queried over a few passes to settle corners.
func _collide() -> void:
	if world == null:
		return
	var wd: float = spec["width"]
	var ln: float = spec["length"]
	var rad := wd * 0.5
	var half := maxf(0.0, ln * 0.5 - rad)
	var step := half * 0.5
	var inv_m := 1.0 / maxf(mass, 1.0)
	var inv_iz := 1.0 / maxf(iz, 1.0)
	var hit := 0.0
	var hit_point := hit_pos
	var pos := Vector2(px, pz)
	for iter in 4:
		var sy := sin(yaw)
		var cy := cos(yaw)
		var fwd := Vector2(sy, cy)
		var best_depth := 0.0
		var best_n := Vector2.ZERO
		var best_off := 0.0
		for i in 5:
			var off: float = -half + step * i
			var c: Vector2 = pos + fwd * off
			var res: Vector3 = world.collide_circle(c, rad)
			if res.z > best_depth:
				best_depth = res.z
				best_n = Vector2(res.x, res.y)
				best_off = off
		if best_depth <= 0.0005:
			break
		var n := best_n
		if n.length_squared() < 1e-8:
			n = -fwd
		pos += n * best_depth
		# contact lever from the centre of mass (on the displaced circle boundary)
		var o := fwd * best_off - n * rad
		var vw := Vector2(u * sy + v * cy, u * cy - v * sy)
		var vp := vw + Vector2(r * o.y, -r * o.x)
		var vn := vp.dot(n)
		if vn < 0.0:
			var closing := -vn
			if closing > hit:
				hit = closing
				var cp: Vector2 = pos + fwd * best_off - n * rad
				hit_point = Vector3(cp.x, world.height(cp.x, cp.y) + 0.5, cp.y)
			var oc := o.y * n.x - o.x * n.y
			var kn := inv_m + oc * oc * inv_iz * 0.65
			var jn := (1.0 + 0.04) * closing / maxf(kn, 1e-6)
			vw += n * (jn * inv_m)
			r += oc * jn * inv_iz * 0.65
			# Coulomb friction along the wall (slides instead of sticking)
			var t := Vector2(-n.y, n.x)
			var vp2 := vw + Vector2(r * o.y, -r * o.x)
			var vt := vp2.dot(t)
			if absf(vt) > 0.0005:
				var oct := o.y * t.x - o.x * t.y
				var kt := inv_m + oct * oct * inv_iz * 0.65
				var jt := clampf(-vt / maxf(kt, 1e-6), -0.35 * jn, 0.35 * jn)
				vw += t * (jt * inv_m)
				r += oct * jt * inv_iz * 0.65
			u = vw.x * sy + vw.y * cy
			v = vw.x * cy - vw.y * sy
	px = pos.x
	pz = pos.y
	if hit > 0.0:
		impact = maxf(impact, hit)
		hit_pos = hit_point


func _apply_transform() -> void:
	var y: float = world.height(px, pz) + surface * 0.105
	transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(px, y, pz))


## World-space contact points + slip amount for each wheel (used by skid effects).
func wheel_contacts() -> Array:
	if visual:
		return visual.wheel_contacts()
	return []


func has_fourwd() -> bool:
	return fourwd_enabled


## Legacies for callers that ask for a tyre radius or wheel positions.
func wheel_world_position(i: int) -> Vector3:
	if visual:
		return visual.wheel_world_position(i)
	return global_position
