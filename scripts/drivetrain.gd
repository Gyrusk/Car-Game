class_name Drivetrain
extends RefCounted
## Engine -> clutch -> gearbox -> driven axle.
##
## The engine is a full-load torque curve with closed-throttle friction,
## a torque-based idle governor, throttle lag, optional turbo spool and a
## combustion stability model that lets the engine lug and stall under load.
## The clutch is a limited-torque coupling solved implicitly against the
## driven axle so it can lock, slip, heat up, wear and drag the engine to a stall
## (or bump-start it) without numerical instability.

const TO_RPM := 60.0 / TAU
const COUPLE_K := 4500.0 # clutch coupling stiffness (Nm per rad/s)
const HEAT_CAPACITY := 85000.0 # J before clutch reaches fade temperature
const REV_MATCH_TOL := 140.0 # rpm for clutchless shifts
# Stall threshold as a fraction of idle rpm once the clutch is locked in gear.
# Petrol engines are less tolerant of low-speed lugging than torquey diesels.
const PETROL_STALL_IDLE_FRAC := 0.86
const DIESEL_STALL_IDLE_FRAC := 0.82
# First/reverse have idle-creep and launch help, so they tolerate a deeper dip.
const PETROL_FIRST_STALL_IDLE_FRAC := 0.62
const DIESEL_FIRST_STALL_IDLE_FRAC := 0.58
# Lug onset at zero load (fraction of idle); added load advances the onset.
const LUG_LOAD_BASE := 1.15
const LUG_LOAD_SPAN_PETROL := 0.20
const LUG_LOAD_SPAN_DIESEL := 0.16
# Time the engine may spend below the hard cutoff before it is declared stalled.
const STALL_GRACE := 0.06
const BUMP_COOLDOWN := 0.8 # s after a stall before a bump start is allowed
const BUMP_MIN_SPEED := 3.0 # m/s road speed required for a bump start
# Launch assistance (start-off gears only, while the clutch actually slips).
const LAUNCH_TQ_GAIN := 0.55 # fraction of peak torque available at full pedal
const LAUNCH_PEDAL_REF := 0.20 # throttle that requests full launch assistance
const LAUNCH_RPM_LO := 1.3 # fade launch torque out between these x idle
const LAUNCH_RPM_HI := 2.8
const LAUNCH_SPEED_LO := 4.0 # m/s; road speed guard for start-off assist
const LAUNCH_SPEED_HI := 12.0

var spec: Dictionary
var gears: Array
var n_gears := 5
var final_drive := 4.0
var reverse_ratio := 3.3
var idle_rpm := 800.0
var redline := 6500.0
var limiter_rpm := 6650.0
var stall_rpm := 400.0
var inertia := 0.15
var wheel_inertia := 2.6
var peak_torque := 0.0
var load_fraction := 0.0
var last_road_speed := NAN
var idle_assist := 0.1
var max_clutch := 200.0
var bite := 0.5
var bite_width := 0.2
var efficiency := 0.9
var friction_f0 := 3.0
var friction_f1 := 0.006
var throttle_tau := 0.06
var accessories := 2.0
var ac_torque := 3.5
var turbo: Dictionary = {}
var has_turbo := false
var turbo_boost := 0.0
var idle_kp := 0.0
var idle_tq_cap := 0.0
var idle_edge := 1.35
var coupled_edge_lo := 0.55
var coupled_edge_hi := 0.95
var diesel := false
var cyl := 4

# live state
var engine_w := 0.0 # rad/s
var wheel_w := 0.0 # driven axle reference (standalone tests / legacy)
var gear := 0 # -1 = R, 0 = N, 1..n
var state := "off" # off, cranking, running, stalled
var crank_t := 0.0
var throttle := 0.0
var driver_eff := 0.0
var eff_throttle := 0.0
var clutch_pedal := 0.0
var engagement := 1.0
var fuel_cut := false
var slip_rpm := 0.0
var clutch_locked := false
var tire_slipping := false
var lug := 0.0
var shudder := 0.0
var over_rev := false
var pulse_phase := 0.0
var events: Array[String] = []
var clutch_heat := 0.0
var clutch_wear := 0.0
var clutch_torque := 0.0
var clutch_capacity := 0.0
var ac_on := true
var running_time := 0.0
var stalls := 0
var engine_damage := 0.0
var overrev_timer := 0.0
var _prev_rpm := 0.0
var _prev_tq := 0.0
var _ref_wheel_w := 0.0
var _was_running := false
var _cutoff_timer := 0.0
var _bump_cooldown := 0.0
var _low_mult := 1.0


func _init(s: Dictionary) -> void:
	spec = s
	gears = s["gears"]
	n_gears = gears.size()
	final_drive = s["final"]
	reverse_ratio = s["reverse"]
	idle_rpm = s["idle"]
	redline = s["redline"]
	limiter_rpm = float(s.get("limiter", redline + 150.0))
	stall_rpm = s["stall"]
	inertia = s["inertia"]
	wheel_inertia = (4.0 if s["drive"] == "AWD" else 2.0) * 1.1 + 0.4
	for p in s["torque"]:
		peak_torque = maxf(peak_torque, float(p[1]))
	idle_assist = float(s.get("idle_assist", 0.1))
	if s.has("friction"):
		friction_f0 = float(s["friction"][0])
		friction_f1 = float(s["friction"][1])
	else:
		friction_f0 = peak_torque * 0.03
		friction_f1 = peak_torque * 0.00006
	throttle_tau = float(s.get("throttle_tau", 0.06))
	accessories = float(s.get("accessories", 2.0))
	ac_torque = float(s.get("ac_torque", 3.5))
	efficiency = float(s.get("efficiency", 0.9))
	if s.has("turbo") and s["turbo"] != null:
		turbo = s["turbo"]
		has_turbo = true
	max_clutch = peak_torque * float(s.get("clutch_mult", 1.6))
	bite = float(s.get("bite", 0.5))
	bite_width = float(s.get("bite_width", 0.2))
	diesel = bool(s.get("diesel", false))
	cyl = int(s.get("cyl", 4))
	idle_tq_cap = idle_assist * peak_torque
	idle_kp = idle_tq_cap / maxf(1.0, idle_rpm * 0.30) # Nm per rpm below idle


func curve(r: float) -> float:
	var t: Array = spec["torque"]
	var raw := float(t[t.size() - 1][1])
	if r <= float(t[0][0]):
		raw = float(t[0][1])
	else:
		for i in range(1, t.size()):
			if r <= float(t[i][0]):
				var r0: float = t[i - 1][0]
				var r1: float = t[i][0]
				raw = lerpf(float(t[i - 1][1]), float(t[i][1]), (r - r0) / (r1 - r0))
				break
	return raw * low_rpm_factor(r)


## Closed-throttle mechanical friction + pumping loss (Nm).
func friction(r: float) -> float:
	if r <= 0.0:
		return friction_f0
	return friction_f0 + friction_f1 * r


func rpm() -> float:
	return engine_w * TO_RPM


func ratio() -> float:
	if gear > 0:
		return float(gears[gear - 1]) * final_drive
	if gear < 0:
		return -reverse_ratio * final_drive
	return 0.0


func ratio_for(g: int) -> float:
	if g > 0:
		return float(gears[g - 1]) * final_drive
	if g < 0:
		return -reverse_ratio * final_drive
	return 0.0


func speed_at_rpm(g: int, revs: float) -> float:
	if g == 0:
		return 0.0
	var reduction := reverse_ratio if g < 0 else float(gears[g - 1])
	return revs * TAU * float(spec.wheel_radius) * 0.06 / (reduction * final_drive)


func rpm_at_speed(g: int, speed_ms: float) -> float:
	if g == 0:
		return 0.0
	return absf(ratio_for(g)) * absf(speed_ms) / float(spec.wheel_radius) * TO_RPM


func gear_label() -> String:
	if gear < 0:
		return "R"
	if gear == 0:
		return "N"
	return str(gear)


func engagement_for(p: float) -> float:
	return clampf((bite + bite_width * 0.5 - p) / bite_width, 0.0, 1.0)


## Pedal position where the clutch starts to grab while you release it.
func bite_start() -> float:
	return bite + bite_width * 0.5


func set_clutch(p: float) -> void:
	clutch_pedal = p
	var old := engagement
	engagement = engagement_for(p)
	if old <= 0.0 and engagement > 0.0:
		events.append("bite")


func ignition() -> void:
	if state == "running" or state == "cranking":
		state = "off"
		events.append("off")
		return
	if gear != 0 and engagement > 0.15:
		events.append("need_clutch")
		return
	state = "cranking"
	crank_t = 0.0
	fuel_cut = false
	events.append("crank")


## Returns true if the gear went in. speed = car forward speed (m/s).
func shift_to(target: int, need_clutch: bool, speed: float) -> bool:
	target = clampi(target, -1, n_gears)
	if target == gear:
		return false
	# Popping out to neutral without the clutch is possible in a real car.
	if need_clutch and target != 0 and engagement > 0.12:
		# Clutchless shift: only possible when engine speed is matched to the target gear.
		var ref_w := _ref_wheel_w
		if ref_w == 0.0 and absf(speed) > 0.1:
			ref_w = speed / maxf(float(spec["wheel_radius"]), 0.1)
		var target_rpm := absf(ratio_for(target) * ref_w) * TO_RPM
		if absf(target) > 0 and target_rpm > limiter_rpm * 0.97:
			events.append("grind")
			return false
		if target > 0 and speed < -1.0:
			events.append("grind_rev")
			return false
		if target == -1 and speed > 1.0:
			events.append("grind_rev")
			return false
		if absf(rpm() - target_rpm) > REV_MATCH_TOL:
			events.append("grind")
			return false
		gear = target
		events.append("clutchless")
		events.append("shift")
		return true
	if target == -1 and speed > 1.0:
		events.append("grind_rev")
		return false
	if target > 0 and speed < -1.0:
		events.append("grind_rev")
		return false
	gear = target
	events.append("shift")
	return true


func _clutch_capacity_now() -> float:
	if engagement <= 0.0:
		return 0.0
	var shape := 0.14 * engagement + 0.86 * pow(engagement, 8.0)
	var cap := max_clutch * shape
	var fade := clampf((clutch_heat - 0.70) / 0.30, 0.0, 1.0)
	cap *= 1.0 - 0.5 * fade
	cap *= 1.0 - 0.45 * clutch_wear
	return cap


func _update_turbo(dt: float, thr_for_boost: float) -> void:
	if not has_turbo:
		turbo_boost = 0.0
		return
	var r := rpm()
	var target := smoothstep(float(turbo["threshold"]), float(turbo["full"]), r)
	target *= smoothstep(0.04, 0.65, thr_for_boost)
	if fuel_cut:
		target = 0.0
	if target > turbo_boost:
		turbo_boost += (target - turbo_boost) * (1.0 - exp(-dt / maxf(0.05, float(turbo["lag_up"]))))
	else:
		turbo_boost += (target - turbo_boost) * (1.0 - exp(-dt / maxf(0.02, float(turbo["lag_down"]))))


func boost_torque_mult() -> float:
	if not has_turbo:
		return 1.0
	return 1.0 - float(turbo["authority"]) * (1.0 - turbo_boost)


func _accessory_torque() -> float:
	return accessories + (ac_torque if ac_on else 0.0)


## Computes net engine torque for this step (before clutch reaction) and updates
## engine state transitions that do not depend on the clutch.
func _combustion_torque(dt: float) -> float:
	var r := rpm()
	pulse_phase = fmod(pulse_phase + engine_w * dt * 0.5, TAU)
	if state == "cranking":
		crank_t += dt
		var cranking_tq := peak_torque * 0.36 - friction(r) * 0.5 - _accessory_torque() * 0.5
		eff_throttle = 0.0
		_update_turbo(dt, 0.0)
		if crank_t > 0.62:
			if r > 110.0:
				state = "running"
				engine_w = maxf(engine_w, (stall_rpm + 260.0) / TO_RPM)
				_cutoff_timer = 0.0
				events.append("start")
				running_time = 0.0
			elif crank_t > 2.0:
				state = "stalled"
				events.append("crank_fail")
		return cranking_tq
	if state != "running":
		eff_throttle = 0.0
		fuel_cut = false
		_update_turbo(dt, 0.0)
		lug = 0.0
		shudder = 0.0
		# An engine that is off or stalled still has mechanical drag when turned by the wheels.
		return -friction(r)
	running_time += dt
	# --- rev limiter ---
	if r > limiter_rpm:
		fuel_cut = true
	elif r < limiter_rpm - 180.0:
		fuel_cut = false
	# --- idle governor (torque based) ---
	var fr := friction(r)
	var boost_mult := boost_torque_mult()
	var curve_tq := curve(r)
	# WOT torque actually available right now (includes turbo authority), used as
	# the denominator for throttle requests so the idle governor is consistent.
	var effective_curve := maxf(curve_tq * boost_mult + fr, 1.0)
	var base_tq := fr + _accessory_torque()
	var droop_tq := clampf((idle_rpm - r) * idle_kp, 0.0, idle_tq_cap)
	# derivative damping keeps the electrically controlled idle dead-beat
	var accel_rpm := (r - _prev_rpm) / maxf(dt, 0.0001)
	var damp_tq := clampf(accel_rpm * idle_kp * 0.09, -droop_tq, droop_tq)
	var extra_tq := maxf(0.0, droop_tq - damp_tq * 0.6)
	var gov_thr := clampf((base_tq + extra_tq) / effective_curve, 0.0, 0.92)
	var driver := clampf(throttle, 0.0, 1.0)
	# --- throttle plate response (driver pedal lags; DBW idle governor is fast) ---
	driver_eff += (driver - driver_eff) * (1.0 - exp(-dt / maxf(0.01, throttle_tau)))
	var gov_final := 0.0
	if r < idle_rpm * idle_edge:
		gov_final = gov_thr
		if r > idle_rpm:
			var f := clampf((r - idle_rpm) / maxf(1.0, idle_rpm * (idle_edge - 1.0)), 0.0, 1.0)
			gov_final = lerpf(gov_thr, 0.0, f)
	# The idle governor loses authority once the clutch locks in gear, so a
	# manually shifted high gear cannot be rescued indefinitely by idle air.
	gov_final *= _governor_scale()
	# Launch assistance adds air/fuel on top of the driver's pedal only while
	# the clutch is actually slipping at low road speed during a start-off in
	# 1st, 2nd or reverse (never rescues a locked drivetrain in a high gear).
	var launch_thr := 0.0
	if (gear == 1 or gear == 2 or gear == -1) and engagement > 0.01:
		var slip_w := absf(engine_w - ratio() * _low_mult * _ref_wheel_w)
		var slipping := clampf((slip_w - 3.0) / 16.0, 0.0, 1.0)
		if slipping > 0.0:
			var road_speed := absf(_ref_wheel_w) * float(spec["wheel_radius"])
			var low_speed := 1.0 - smoothstep(LAUNCH_SPEED_LO, LAUNCH_SPEED_HI, road_speed)
			var pedal := clampf(throttle / LAUNCH_PEDAL_REF, 0.0, 1.0)
			var gear_gain := 1.0
			if gear == 2:
				gear_gain = 0.45
			elif gear == -1:
				# Compensate for reverse often being slightly taller than 1st.
				gear_gain = clampf(float(gears[0]) / maxf(reverse_ratio, 0.1), 0.8, 1.3)
			var rpm_fade := 1.0 - smoothstep(idle_rpm * LAUNCH_RPM_LO, idle_rpm * LAUNCH_RPM_HI, r)
			var assist_tq := peak_torque * LAUNCH_TQ_GAIN * pedal * slipping * low_speed * gear_gain * rpm_fade
			launch_thr = assist_tq / effective_curve
	eff_throttle = clampf(maxf(driver_eff, gov_final) + launch_thr, 0.0, 1.0)
	var stability := smoothstep(stall_rpm * 0.75, idle_rpm * 0.66, r)
	var thr := eff_throttle * stability
	var boost_control_thr := thr
	if fuel_cut:
		thr = 0.0
		boost_control_thr = 0.0
	# --- irregular firing when lugging ---
	# Combustion roughness hurts most at light throttle; opening the pedal steadies the burn.
	if lug > 0.0:
		var pedal_f := clampf(driver_eff / 0.30, 0.0, 1.0)
		var ripple := 0.34 * sin(pulse_phase * cyl) + 0.16 * sin(pulse_phase)
		var loss := 0.28 * lug * (1.0 - 0.5 * pedal_f)
		var fluct := ripple * lug * (1.0 - 0.65 * pedal_f)
		thr *= maxf(0.0, 1.0 - loss + fluct)
	_update_turbo(dt, boost_control_thr)
	# Partial throttle also reduces pumping losses, hence (curve + friction) * thr - friction.
	var tq := (curve_tq * boost_mult + fr) * thr - fr - _accessory_torque()
	return tq


## Combustion stability / volumetric efficiency falls away below idle rpm.
## Full-load torque is only trustworthy from slightly below idle upward; low
## engine speeds cannot deliver anywhere near the dyno-curve torque.
func low_rpm_factor(r: float) -> float:
	# Full-load torque falls away below idle as breathing and combustion quality
	# deteriorate; it recovers smoothly to 1.0 by ~0.8 x idle.
	var x := (r - idle_rpm * 0.15) / (idle_rpm * 0.65)
	return clampf(x, 0.0, 1.0)


## Idle-governor authority (0..1). Full in neutral; scaled down as the clutch
## locks in a gear so the governor cannot act as unlimited anti-stall.
func _governor_scale() -> float:
	if gear == 0:
		return 1.0
	var gear_auth := 1.0 # 1st and reverse: full idle-creep help
	if gear == 2:
		gear_auth = 0.30
	elif gear >= 3:
		gear_auth = 0.0
	# While the clutch is actually slipping during a start-off, full idle control
	# is available to keep the engine alive. Once the clutch hooks up, authority
	# is limited to this gear's budget (3rd+ gets none).
	var slip_rpm := absf(engine_w - ratio() * _low_mult * _ref_wheel_w) * TO_RPM
	var slipping_f := smoothstep(30.0, 90.0, slip_rpm) * smoothstep(0.01, 0.20, engagement)
	var hooked := smoothstep(0.55, 0.92, engagement)
	return lerpf(lerpf(1.0, gear_auth, hooked), 1.0, slipping_f)


func _update_lug_and_stall(dt: float) -> void:
	var r := rpm()
	_bump_cooldown = maxf(0.0, _bump_cooldown - dt)
	var coupled := 0.0
	if gear != 0:
		coupled = smoothstep(0.63, 0.98, engagement)
	if state == "running":
		var strain := clampf(maxf(load_fraction, throttle * coupled), 0.0, 1.0)
		var cut_frac := 0.0
		if gear == 1 or gear == -1:
			cut_frac = DIESEL_FIRST_STALL_IDLE_FRAC if diesel else PETROL_FIRST_STALL_IDLE_FRAC
		elif gear == 2:
			cut_frac = DIESEL_STALL_IDLE_FRAC if diesel else PETROL_STALL_IDLE_FRAC
		elif gear >= 3:
			cut_frac = DIESEL_STALL_IDLE_FRAC if diesel else PETROL_STALL_IDLE_FRAC
		var gear_cut := idle_rpm * cut_frac
		# Neutral/free-revving only stalls at the mechanical limit; once the
		# clutch hooks up, the gear cutoff dominates and demands a decisive stall.
		var cutoff := lerpf(stall_rpm, gear_cut, coupled)
		var threshold := idle_rpm * (LUG_LOAD_BASE + (LUG_LOAD_SPAN_DIESEL if diesel else LUG_LOAD_SPAN_PETROL) * strain)
		if coupled > 0.0 and gear != 0 and cut_frac > 0.0:
			var deficit := clampf((threshold - r) / maxf(1.0, threshold - idle_rpm * cut_frac), 0.0, 1.0)
			lug = coupled * deficit
			shudder = lug * (0.72 * sin(pulse_phase) + 0.28 * sin(pulse_phase * cyl))
		else:
			lug = 0.0
			shudder = 0.0
		if r < cutoff:
			# Hold the cutoff briefly so lugging/shudder registers and the engine
			# stumbles, then stall decisively (no equilibrium below the cutoff).
			_cutoff_timer += dt
			if _cutoff_timer >= STALL_GRACE:
				state = "stalled"
				stalls += 1
				events.append("stall")
				_cutoff_timer = 0.0
				_bump_cooldown = BUMP_COOLDOWN
				return
		else:
			_cutoff_timer = 0.0
	else:
		_cutoff_timer = 0.0
		lug = 0.0
		shudder = 0.0
		# bump start: rolling in gear with the clutch out spins the engine back to life
		if state == "stalled" and _bump_cooldown <= 0.0 and gear != 0 and engagement > 0.6:
			var restart_rpm := maxf(idle_rpm * 0.95, stall_rpm + 260.0)
			var dragged_rpm := absf(_ref_wheel_w) * absf(ratio() * _low_mult) * TO_RPM
			var road_speed := absf(_ref_wheel_w) * float(spec["wheel_radius"])
			if r > restart_rpm and dragged_rpm > restart_rpm and road_speed > BUMP_MIN_SPEED:
				state = "running"
				_cutoff_timer = 0.0
				events.append("bump")
	# over-rev protection / damage
	if state == "running":
		if r > redline * 1.05:
			if not over_rev:
				over_rev = true
			if r > redline * 1.08 and gear != 0 and engagement > 0.5:
				overrev_timer += dt
				if overrev_timer > 0.8:
					engine_damage = minf(1.0, engine_damage + dt * 0.04)
			else:
				overrev_timer = maxf(0.0, overrev_timer - dt)
		elif r < redline * 1.02:
			over_rev = false
			overrev_timer = maxf(0.0, overrev_timer - dt)
	else:
		over_rev = false


## Coupled engine/clutch/gearbox step.
## wheel_w_ref: reference angular speed of the driven axle (rad/s, positive forward).
## i_out: effective inertia at the gearbox output (n_driven * wheel inertia).
## low_mult: transfer-case low-range ratio (1.0 for normal).
## Returns torque delivered to the driven axle (Nm, before per-wheel splitting).
func drive_step(dt: float, wheel_w_ref: float, i_out: float, low_mult: float = 1.0) -> float:
	_ref_wheel_w = wheel_w_ref
	_low_mult = low_mult
	var g := ratio() * low_mult
	var tq_e := _combustion_torque(dt)
	clutch_capacity = _clutch_capacity_now()
	var can_couple := gear != 0 and g != 0.0 and clutch_capacity > 0.01
	var tq_clutch := 0.0
	var rel_after := 0.0
	if can_couple:
		var w_free := engine_w + dt * tq_e / inertia
		var rel := w_free - g * wheel_w_ref
		var denom := 1.0 + dt * COUPLE_K * (1.0 / inertia + (g * g) / maxf(i_out, 0.05))
		rel_after = rel / denom
		tq_clutch = clampf(COUPLE_K * rel_after, -clutch_capacity, clutch_capacity)
		# clutch heating / cooling (an engaged, non-slipping clutch sheds heat faster)
		var slip := absf(engine_w - g * wheel_w_ref)
		var power := absf(tq_clutch) * slip
		var cool := 0.11 + (1.20 if absf(tq_clutch) < clutch_capacity * 0.9 else 0.0)
		clutch_heat = clampf(clutch_heat + power * dt / HEAT_CAPACITY - clutch_heat * dt * cool, 0.0, 1.4)
		if clutch_heat > 1.0:
			clutch_wear = minf(1.0, clutch_wear + (clutch_heat - 1.0) * dt * 0.02)
	else:
		clutch_heat = maxf(0.0, clutch_heat - dt * 0.12)
	clutch_torque = tq_clutch
	# engine dynamics
	engine_w += dt * (tq_e - tq_clutch) / inertia
	if engine_w < 0.0:
		engine_w = 0.0
	slip_rpm = (engine_w - g * wheel_w_ref) * TO_RPM if gear != 0 else 0.0
	clutch_locked = can_couple and (absf(slip_rpm) < 12.0 or absf(tq_clutch) < clutch_capacity - 0.05)
	# load fraction feeds the lug / stall model
	var demand := clampf(absf(tq_clutch) / maxf(peak_torque, 1.0), 0.0, 1.2)
	load_fraction = lerpf(load_fraction, demand, 1.0 - exp(-dt * 18.0))
	_prev_rpm = rpm()
	_prev_tq = tq_e
	_update_lug_and_stall(dt)
	if has_turbo and state != "running" and turbo_boost > 0.0:
		turbo_boost = maxf(0.0, turbo_boost - dt * 2.0)
	# output torque at the driven axle (T * ratio * efficiency)
	return tq_clutch * g * efficiency


## Standalone single-axle step used by headless drivetrain tests.
## traction = max longitudinal force the driven axle can put down (N).
## brake_torque = brake torque acting on the driven wheels (Nm).
## Returns the car's new forward speed.
func step(dt: float, u: float, mass: float, radius: float, traction: float, brake_torque: float) -> float:
	# brakes act on the driven wheels
	if brake_torque > 0.0:
		var dw := brake_torque * dt / wheel_inertia
		if absf(wheel_w) <= dw:
			wheel_w = 0.0
		else:
			wheel_w -= signf(wheel_w) * dw
	# tyre <-> vehicle friction coupling (impulse, bounded by traction)
	var ie := inertia
	var iw := wheel_inertia
	var rr := radius
	var rel_t := wheel_w * rr - u
	var a22 := rr * rr / iw + 1.0 / mass
	var p := rel_t / a22
	tire_slipping = false
	if absf(p) > traction * dt:
		p = clampf(p, -traction * dt, traction * dt)
		tire_slipping = true
	wheel_w -= p * rr / iw
	u += p / mass
	# engine / clutch / gearbox
	var t_out := drive_step(dt, wheel_w, iw, 1.0)
	wheel_w += t_out * dt / iw
	last_road_speed = u
	return u


## Legacy helper used by old tests: reported driven-wheel angular speed.
func axle_speed() -> float:
	return wheel_w
