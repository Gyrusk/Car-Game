class_name Drivetrain
extends RefCounted
## Engine -> clutch -> gearbox -> driven wheels -> road.
## The clutch and the tyre are friction couplings: each one transmits torque up to a
## limit. Within the limit it locks; beyond it, it slips. That's what makes the bite
## point, stalling, lugging, bump starts and wheelspin work.

const TO_RPM := 60.0 / TAU

var spec: Dictionary
var gears: Array
var n_gears := 5
var final_drive := 4.0
var reverse_ratio := 3.3
var idle_rpm := 800.0
var redline := 6500.0
var stall_rpm := 400.0
var inertia := 0.15
var wheel_inertia := 2.6
var peak_torque := 0.0
var load_fraction := 0.0
var last_road_speed := NAN
var idle_base := 0.1
var idle_assist := 0.3
var max_clutch := 200.0
var bite := 0.5
var bite_width := 0.2

# live state
var engine_w := 0.0 # rad/s
var wheel_w := 0.0 # driven wheels, rad/s
var gear := 0 # -1 = R, 0 = N, 1..n
var state := "off" # off, cranking, running, stalled
var crank_t := 0.0
var throttle := 0.0
var eff_throttle := 0.0
var clutch_pedal := 0.0
var engagement := 1.0
var fuel_cut := false
var slip_rpm := 0.0
var clutch_locked := false
var tire_slipping := false
var lug := 0.0
var over_rev := false
var pulse_phase := 0.0
var shudder := 0.0
var events: Array[String] = []


func _init(s: Dictionary) -> void:
	spec = s
	gears = s["gears"]
	n_gears = gears.size()
	final_drive = s["final"]
	reverse_ratio = s["reverse"]
	idle_rpm = s["idle"]
	redline = s["redline"]
	stall_rpm = s["stall"]
	inertia = s["inertia"]
	wheel_inertia = (4.0 if s["drive"] == "AWD" else 2.0) * 1.1 + 0.4
	for p in s["torque"]:
		peak_torque = maxf(peak_torque, float(p[1]))
	idle_assist = s["idle_assist"]
	idle_base = friction(idle_rpm) / (curve(idle_rpm) + friction(idle_rpm))
	max_clutch = peak_torque * float(s["clutch_mult"])
	bite = s["bite"]
	bite_width = s["bite_width"]


func curve(r: float) -> float:
	var t: Array = spec["torque"]
	if r <= float(t[0][0]):
		return float(t[0][1])
	for i in range(1, t.size()):
		if r <= float(t[i][0]):
			var r0: float = t[i - 1][0]
			var r1: float = t[i][0]
			return lerpf(float(t[i - 1][1]), float(t[i][1]), (r - r0) / (r1 - r0))
	return float(t[t.size() - 1][1])


func friction(r: float) -> float:
	if r <= 1.0:
		return 0.0
	return peak_torque * (0.032 + r * 0.000019)


func rpm() -> float:
	return engine_w * TO_RPM


func ratio() -> float:
	if gear > 0:
		return float(gears[gear - 1]) * final_drive
	if gear < 0:
		return -reverse_ratio * final_drive
	return 0.0


func speed_at_rpm(g: int, revs: float) -> float:
	if g == 0:
		return 0.0
	var reduction := reverse_ratio if g < 0 else float(gears[g-1])
	return revs * TAU * float(spec.wheel_radius) * 0.06 / (reduction*final_drive)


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
	events.append("crank")


## Returns true if the gear went in. speed = car forward speed (m/s).
func shift_to(target: int, need_clutch: bool, speed: float) -> bool:
	target = clampi(target, -1, n_gears)
	if target == gear:
		return false
	# Popping out to neutral without the clutch is possible in a real car.
	if need_clutch and target != 0 and engagement > 0.12:
		events.append("grind")
		return false
	if target == -1 and speed > 1.0:
		events.append("grind_rev")
		return false
	if target > 0 and speed < -1.0:
		events.append("grind_rev")
		return false
	gear = target
	events.append("shift")
	return true


## One physics sub-step. Returns the car's new forward speed.
## traction = max force the driven tyres can put down (N).
## brake_torque = brake torque acting on the driven wheels (Nm).
func step(dt: float, u: float, mass: float, radius: float, traction: float, brake_torque: float) -> float:
	var r := rpm()
	# Combustion stability falls as crank speed drops under sustained load.
	# Clutch reaction includes grade, brakes, resistance and reflected inertia.
	var coupled := smoothstep(0.63,0.98,engagement) if gear != 0 else 0.0
	var strain := maxf(load_fraction, throttle*coupled)
	var cutoff := lerpf(stall_rpm, idle_rpm*(0.72 if spec.diesel else 0.80), strain)
	pulse_phase = fmod(pulse_phase + engine_w*dt*0.5,TAU)
	var thr := 0.0
	if state == "running":
		if r > redline:
			fuel_cut = true
		elif r < redline - 220.0:
			fuel_cut = false
		# idle control valve: holds idle, but has limited strength, so a heavy load stalls it
		# Accelerator and idle governor share the same torque budget.
		# Launch support fades out before the pedal is fully released.
		var droop := clampf((idle_rpm-r)/105.0,0,1)
		var gov := idle_base * clampf(1.0+(idle_rpm-r)/140.0,0,1)
		var launch := (1.0-coupled)*minf(throttle,0.30) if gear!=0 else 0.0
		var stability := smoothstep(stall_rpm*0.88,idle_rpm*0.94,r)
		thr = maxf(throttle,gov+idle_assist*droop)
		thr = minf(1.0,thr+launch*droop)*stability
		if fuel_cut:
			thr = 0.0
		if lug>0.0:
			# Irregular firing under load, synchronous with the four-stroke cycle.
			var ripple := 0.5 + 0.32*sin(pulse_phase*spec.cyl) + 0.18*sin(pulse_phase)
			thr *= 1.0-lug*0.78*ripple
	else:
		fuel_cut = false
	eff_throttle = thr
	# Published full-load curves already include the engine's internal losses.
	var tq := (curve(r) + friction(r)) * thr - friction(r)
	if state == "cranking" and r < 300.0:
		tq += peak_torque * 0.4
	engine_w += tq / inertia * dt
	if engine_w < 0.0:
		engine_w = 0.0

	# brakes act on the driven wheels
	if brake_torque > 0.0:
		var dw := brake_torque * dt / wheel_inertia
		if absf(wheel_w) <= dw:
			wheel_w = 0.0
		else:
			wheel_w -= signf(wheel_w) * dw

	# --- coupled solve: engine <-clutch-> wheels <-tyre-> car ---
	var g := ratio()
	var cap_c := max_clutch * (0.24*engagement + 0.76*pow(engagement,6.0)) * dt
	var cap_t := traction * dt
	var ie := inertia
	var iw := wheel_inertia
	var rr := radius
	var rel_c := engine_w - g * wheel_w
	var rel_t := wheel_w * rr - u
	var j := 0.0 # clutch torque impulse (engine side)
	var p := 0.0 # tyre force impulse
	clutch_locked = false
	tire_slipping = false
	var a22 := rr * rr / iw + 1.0 / mass
	if g != 0.0 and cap_c > 0.0:
		var a11 := 1.0 / ie + g * g / iw
		var a12 := -g * rr / iw
		var det := a11 * a22 - a12 * a12
		j = (rel_c * a22 - a12 * rel_t) / det
		p = (a11 * rel_t - a12 * rel_c) / det
		var c_ok := absf(j) <= cap_c
		var t_ok := absf(p) <= cap_t
		if c_ok and t_ok:
			clutch_locked = true
		elif not c_ok:
			j = clampf(j, -cap_c, cap_c)
			var pf := (rel_t - a12 * j) / a22
			tire_slipping = absf(pf) > cap_t
			p = clampf(pf, -cap_t, cap_t)
		else:
			p = clampf(p, -cap_t, cap_t)
			tire_slipping = true
			var jf := (rel_c - a12 * p) / a11
			clutch_locked = absf(jf) <= cap_c
			j = clampf(jf, -cap_c, cap_c)
	else:
		p = rel_t / a22
		if absf(p) > cap_t:
			p = clampf(p, -cap_t, cap_t)
			tire_slipping = true
	# Loss of road speed between solves includes rolling resistance, grade,
	# aero and the undriven brakes. Convert that to crank torque demand.
	var transmitted := absf(j) / dt
	if not is_nan(last_road_speed) and clutch_locked and not tire_slipping and absf(g)>0.0:
		var decel := clampf((last_road_speed-u)*signf(u)/dt,0.0,12.0)
		var required := (mass*decel*radius+brake_torque)/absf(g)
		transmitted = maxf(transmitted,required)
	var demand := clampf(transmitted / maxf(curve(r),1.0),0.0,1.0)
	load_fraction = lerpf(load_fraction,demand,1.0-exp(-dt*18.0))
	engine_w -= j / ie
	wheel_w += g * j / iw - p * rr / iw
	u += p / mass
	last_road_speed = u
	if engine_w < 0.0:
		engine_w = 0.0

	slip_rpm = (engine_w - g * wheel_w) * TO_RPM if g != 0.0 else 0.0
	r = rpm()
	over_rev = r > redline * 1.08

	match state:
		"cranking":
			crank_t += dt
			if crank_t > 0.65:
				if r > 120.0:
					state = "running"
					engine_w = maxf(engine_w, (stall_rpm + 250.0) / TO_RPM)
					events.append("start")
				elif crank_t > 2.0:
					state = "stalled"
					events.append("crank_fail")
		"running":
			if r < cutoff:
				state = "stalled"
				events.append("stall")
		"stalled":
			# bump start: key is still on, rolling car spins the engine back up
			if gear != 0 and engagement > 0.6 and r > maxf(idle_rpm, cutoff + 200.0):
				state = "running"
				events.append("bump")

	if state == "running" and coupled>0:
		# Below idle even modest road load can upset combustion. At high
		# demand, lugging starts earlier, particularly on small petrol engines.
		var threshold := idle_rpm*(0.99 + (0.55 if spec.diesel else 0.82)*strain)
		var deficit := clampf((threshold-r)/maxf(1.0,threshold-cutoff),0,1)
		lug = coupled*deficit
		shudder = lug*(0.72*sin(pulse_phase)+0.28*sin(pulse_phase*spec.cyl))
	else:
		lug = 0.0
		shudder = 0.0
	return u
