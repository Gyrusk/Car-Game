class_name InputMgr
extends Node
## Reads an Xbox-compatible controller (primary) plus a keyboard fallback.
##
## Controller bindings:
##   LT = clutch (analog), RT = throttle (analog), left stick = steer,
##   right stick = look (right stick down = brake), A = brake (plus menu OK)
##   D-pad left / right : indicators
##   D-pad up           : press = lights toggle; hold >= 0.55 s = high beam toggle
##   D-pad down         : press = neutral; hold >= 0.55 s = hazards toggle
##   Back / View        : short tap (< 0.60 s) = reset on release;
##                        hold >= 0.60 s = cycle 4WD once per hold
##   Start = menu, L3 = horn, R3 = look back
##   Layout 0 "thumb shift"  : B = up, X = down, RB = handbrake, LB = camera,
##                             Y = ignition
##   Layout 1 "shoulder shift": RB = up, LB = down, B = handbrake, Y = camera,
##                             X = ignition
##
## Keyboard fallback (silent fallback for menus / tests / no pad):
##   W/S/A/D or arrows = drive, Shift = clutch, Space = handbrake,
##   Q/E = shift, I = ignition, C = camera, R = reset, L = lights,
##   N = neutral, G = 4WD, V = high beam, J/K = indicators, M = hazards,
##   H = horn, B = look back, Z/X = look, Esc = menu, F11 = fullscreen.

# --- Controller tuning ------------------------------------------------------
const TRIGGER_DEADZONE := 0.05
const TRIGGER_SATURATION := 0.95
const THROTTLE_LINEAR := 0.70       # throttle = 0.70*t + 0.30*t^2 (mild progressive)
const CLUTCH_BITE_SHAPE := 0.35     # expands trigger travel across the bite zone
const STICK_STEER_DEADZONE := 0.08
const STICK_STEER_EXPO := 1.3
const STEER_SMOOTH_RATE := 30.0      # ~33 ms smoothing on steering output
const LOOK_DEADZONE := 0.28
const LOOK_SMOOTH_RATE := 18.0      # ~55 ms smoothing at 60 fps
const STICK_BRAKE_DEADZONE := 0.12
const STICK_BRAKE_SPAN := 0.85

# --- Controller hold-combo timing ------------------------------------------
const DPAD_HOLD_TIME := 0.55        # D-pad up/down: extra action after hold
const BACK_HOLD_TIME := 0.60        # Back/View: hold = 4WD, short tap = reset
const COMBO_PRIMARY := 1            # bit 0: tap / press action fires this frame
const COMBO_HOLD := 2               # bit 1: hold action fires this frame (once)

# --- Keyboard clutch fallback ----------------------------------------------
const KB_CLUTCH_PRESS_RATE := 6.0     # pedal/s -> full disengage in ~0.167 s
const KB_CLUTCH_RELEASE_FAST := 0.80  # pedal/s in free play (away from the bite)
const KB_CLUTCH_RELEASE_BITE := 0.70  # pedal/s through the friction / bite zone

var layout := 0 # 0 = thumb shift (B up / X down), 1 = shoulder shift (R1 up / L1 down)
var device := -1
var device_name := "No controller - keyboard fallback"
var steer := 0.0
var throttle := 0.0
var brake := 0.0
var clutch := 0.0
var handbrake := 0.0
var look_x := 0.0
var look_back := false
var horn := false
var raw_l2 := 0.0
var raw_r2 := 0.0
var pressed := {}
var _prev := {}
var kb_throttle := 0.0
var kb_brake := 0.0
var kb_clutch := 0.0
var kb_steer := 0.0
var _combo_dpad_up := {"was_down": false, "t": 0.0, "fired": false}
var _combo_dpad_down := {"was_down": false, "t": 0.0, "fired": false}
var _combo_back := {"was_down": false, "t": 0.0, "fired": false}


# --- Pure helpers (unit-testable headless, no hardware needed) --------------

## RT -> throttle pedal [0, 1]. Deadzone 0.05, full at 0.95, mild progressive
## curve (slope 0.70 at low travel -> 1.30 at full) for fine launch control.
static func map_trigger_throttle(raw: float) -> float:
	var t := clampf((raw - TRIGGER_DEADZONE) / (TRIGGER_SATURATION - TRIGGER_DEADZONE), 0.0, 1.0)
	return t * (THROTTLE_LINEAR + (1.0 - THROTTLE_LINEAR) * t)


## LT -> clutch pedal [0, 1]; 0 = fully released (engaged), 1 = fully pressed
## (disengaged). Deadzone 0.05, full at 0.95. Linear-ish curve with slope 1.35
## in free play (near 0 and 1) and 0.65 around the middle, so more raw trigger
## travel maps onto the bite zone (~pedal 0.30..0.70) for finer slip control.
static func map_trigger_clutch(raw: float) -> float:
	var t := clampf((raw - TRIGGER_DEADZONE) / (TRIGGER_SATURATION - TRIGGER_DEADZONE), 0.0, 1.0)
	return clampf(t + CLUTCH_BITE_SHAPE / TAU * sin(TAU * t), 0.0, 1.0)


## Left-stick X -> steering [-1, 1]. Deadzone 0.08, gentle expo 1.3.
static func map_steer_stick(lx: float) -> float:
	var t := clampf((absf(lx) - STICK_STEER_DEADZONE) / (1.0 - STICK_STEER_DEADZONE), 0.0, 1.0)
	return signf(lx) * pow(t, STICK_STEER_EXPO)


## Right-stick X -> look [-1, 1]. Deadzone 0.28, linear after the deadzone.
static func map_look_stick(rx: float) -> float:
	var t := clampf((absf(rx) - LOOK_DEADZONE) / (1.0 - LOOK_DEADZONE), 0.0, 1.0)
	return signf(rx) * t


## Right-stick Y (down positive) -> brake axis [0, 1].
static func map_brake_stick(ry: float) -> float:
	return clampf((ry - STICK_BRAKE_DEADZONE) / STICK_BRAKE_SPAN, 0.0, 1.0)


## Right stick -> (x = look [-1, 1], y = brake axis [0, 1]) before smoothing
## and the A-button brake override. The stick is claimed for look when it is
## pushed sideways past LOOK_DEADZONE and is at least as horizontal as
## vertical; in that case the brake axis is suppressed so a diagonal look
## input never fights the brake, while straight-down still brakes cleanly.
static func map_right_stick(rx: float, ry: float) -> Vector2:
	var looking := absf(rx) > LOOK_DEADZONE and absf(rx) >= absf(ry)
	var look := map_look_stick(rx) if looking else 0.0
	var brk := 0.0 if looking else map_brake_stick(ry)
	return Vector2(look, brk)


## Keyboard clutch release speed (pedal units per second) at pedal position v.
## Free play (v near 1.0 and near 0.0) is quicker; the wide bite zone
## (pedal ~0.30..0.70) is slower so releasing Shift is progressive and
## controllable.
static func kb_clutch_rate(v: float) -> float:
	var w := smoothstep(0.16, 0.40, v) * (1.0 - smoothstep(0.60, 0.84, v))
	return lerpf(KB_CLUTCH_RELEASE_FAST, KB_CLUTCH_RELEASE_BITE, w)


## Advances the keyboard clutch pedal by delta seconds while Shift is held
## (fast press -> full disengage in ~0.167 s). Pure; returns pedal in [0, 1].
static func kb_clutch_press_step(v: float, delta: float) -> float:
	return move_toward(clampf(v, 0.0, 1.0), 1.0, maxf(delta, 0.0) * KB_CLUTCH_PRESS_RATE)


## Advances the keyboard clutch pedal by delta seconds while Shift is released.
## Pure; returns the new pedal value in [0, 1]. Sub-steps so the profile is
## independent of frame rate and large test deltas.
static func kb_clutch_release_step(v: float, delta: float) -> float:
	var out := clampf(v, 0.0, 1.0)
	if delta <= 0.0 or out <= 0.0:
		return out
	var steps := clampi(int(ceil(delta * 120.0)), 1, 1024)
	var dt := delta / float(steps)
	for i in steps:
		if out <= 0.0:
			break
		out = maxf(0.0, out - kb_clutch_rate(out) * dt)
	return out


## Pure hold-combo state machine for one controller button.
## state: Dictionary owned by caller, e.g. {"was_down": false, "t": 0.0, "fired": false}.
##   down       : button level this frame
##   delta      : frame time (s)
##   hold_sec   : seconds held before the hold action fires (once per hold)
##   on_release : false -> primary fires on press edge (lights / neutral)
##                true  -> primary fires on release if held < hold_sec (reset)
## Returns a bitmask: COMBO_PRIMARY (1) and/or COMBO_HOLD (2) firing this frame.
static func hold_combo_step(state: Dictionary, down: bool, delta: float, hold_sec: float, on_release: bool) -> int:
	var was_down: bool = state.get("was_down", false)
	var t: float = state.get("t", 0.0)
	var fired: bool = state.get("fired", false)
	var out := 0
	if down:
		if not was_down:
			t = 0.0
			fired = false
			if not on_release:
				out |= COMBO_PRIMARY
		was_down = true
		t += maxf(delta, 0.0)
		if not fired and t >= hold_sec:
			fired = true
			out |= COMBO_HOLD
	else:
		if was_down and on_release and not fired:
			out |= COMBO_PRIMARY
		was_down = false
		t = 0.0
		fired = false
	state["was_down"] = was_down
	state["t"] = t
	state["fired"] = fired
	return out


func _btn(b: JoyButton) -> bool:
	return device >= 0 and Input.is_joy_button_pressed(device, b)


func _key(k: Key) -> bool:
	return Input.is_key_pressed(k)


func poll(delta: float) -> void:
	var pads := Input.get_connected_joypads()
	if pads.size() > 0:
		if not pads.has(device):
			device = pads[0]
			device_name = Input.get_joy_name(device)
	else:
		device = -1
		device_name = "No controller - keyboard fallback"

	var st := {}
	var p_steer := 0.0
	var p_thr := 0.0
	var p_clutch := 0.0
	var p_brake := 0.0
	var p_hb := 0.0
	var p_look := 0.0
	if device >= 0:
		var lx := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
		var ly := Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
		p_steer = map_steer_stick(lx)
		raw_r2 = Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT)
		raw_l2 = Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT)
		p_thr = map_trigger_throttle(raw_r2)
		p_clutch = map_trigger_clutch(raw_l2)
		var rx := Input.get_joy_axis(device, JOY_AXIS_RIGHT_X)
		var ry := Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)
		# Look claims the right stick whenever it is mostly horizontal, so a
		# diagonal look input never also drags the brake along.
		var rb := map_right_stick(rx, ry)
		p_look = rb.x
		p_brake = rb.y
		if _btn(JOY_BUTTON_A):
			p_brake = 1.0
		if layout == 0:
			# Thumb shift: left index finger stays on the LT clutch
			p_hb = 1.0 if _btn(JOY_BUTTON_RIGHT_SHOULDER) else 0.0
			st["ignition"] = _btn(JOY_BUTTON_Y)
			st["camera"] = _btn(JOY_BUTTON_LEFT_SHOULDER)
			st["down"] = _btn(JOY_BUTTON_X)
			st["up"] = _btn(JOY_BUTTON_B)
		else:
			# Shoulder / paddle shift (map the back buttons to L1 / R1 in GameSir Connect)
			p_hb = 1.0 if _btn(JOY_BUTTON_B) else 0.0
			st["ignition"] = _btn(JOY_BUTTON_X)
			st["camera"] = _btn(JOY_BUTTON_Y)
			st["down"] = _btn(JOY_BUTTON_LEFT_SHOULDER)
			st["up"] = _btn(JOY_BUTTON_RIGHT_SHOULDER)
		st["menu"] = _btn(JOY_BUTTON_START)
		st["ind_l"] = _btn(JOY_BUTTON_DPAD_LEFT)
		st["ind_r"] = _btn(JOY_BUTTON_DPAD_RIGHT)
		st["m_up"] = _btn(JOY_BUTTON_DPAD_UP) or ly < -0.6
		st["m_down"] = _btn(JOY_BUTTON_DPAD_DOWN) or ly > 0.6
		st["m_left"] = _btn(JOY_BUTTON_DPAD_LEFT) or lx < -0.6
		st["m_right"] = _btn(JOY_BUTTON_DPAD_RIGHT) or lx > 0.6
		st["m_ok"] = _btn(JOY_BUTTON_A)
		st["m_back"] = _btn(JOY_BUTTON_B)
		horn = _btn(JOY_BUTTON_LEFT_STICK)
		look_back = _btn(JOY_BUTTON_RIGHT_STICK)
	else:
		raw_l2 = 0.0
		raw_r2 = 0.0
		horn = false
		look_back = false

	# Controller hold-combos. Evaluated even with no pad so timers reset cleanly.
	#   D-pad up   : press = lights, hold >= 0.55 s = high_beam once per hold
	#   D-pad down : press = neutral, hold >= 0.55 s = hazards once per hold
	#   Back/View  : short tap = reset on release, hold >= 0.60 s = fourwd once
	# Menu navigation fields (m_up/m_down/m_back/...) are separate and unchanged.
	var c_up := hold_combo_step(_combo_dpad_up, _btn(JOY_BUTTON_DPAD_UP), delta, DPAD_HOLD_TIME, false)
	var c_dn := hold_combo_step(_combo_dpad_down, _btn(JOY_BUTTON_DPAD_DOWN), delta, DPAD_HOLD_TIME, false)
	var c_back := hold_combo_step(_combo_back, _btn(JOY_BUTTON_BACK), delta, BACK_HOLD_TIME, true)
	if c_up & COMBO_PRIMARY:
		st["lights"] = true
	if c_up & COMBO_HOLD:
		st["high_beam"] = true
	if c_dn & COMBO_PRIMARY:
		st["neutral"] = true
	if c_dn & COMBO_HOLD:
		st["hazards"] = true
	if c_back & COMBO_PRIMARY:
		st["reset"] = true
	if c_back & COMBO_HOLD:
		st["fourwd"] = true

	# keyboard fallback (analog-ish ramps)
	var k_up := _key(KEY_W) or _key(KEY_UP)
	var k_dn := _key(KEY_S) or _key(KEY_DOWN)
	var k_cl := _key(KEY_SHIFT)
	kb_throttle = move_toward(kb_throttle, 1.0 if k_up else 0.0, delta * (3.0 if k_up else 6.0))
	kb_brake = move_toward(kb_brake, 1.0 if k_dn else 0.0, delta * 5.0)
	if k_cl:
		kb_clutch = kb_clutch_press_step(kb_clutch, delta)
	else:
		kb_clutch = kb_clutch_release_step(kb_clutch, delta)
	var ks := 0.0
	if _key(KEY_A) or _key(KEY_LEFT):
		ks -= 1.0
	if _key(KEY_D) or _key(KEY_RIGHT):
		ks += 1.0
	kb_steer = move_toward(kb_steer, ks, delta * 3.0)

	# light smoothing (~25 ms) takes out sensor jitter without adding noticeable lag
	var sm := minf(1.0, delta * 40.0)
	throttle = lerpf(throttle, maxf(p_thr, kb_throttle), sm)
	brake = lerpf(brake, maxf(p_brake, kb_brake), sm)
	clutch = lerpf(clutch, maxf(p_clutch, kb_clutch), sm)
	handbrake = maxf(p_hb, 1.0 if _key(KEY_SPACE) else 0.0)
	var steer_target := p_steer if absf(p_steer) > absf(kb_steer) else kb_steer
	steer = lerpf(steer, steer_target, minf(1.0, delta * STEER_SMOOTH_RATE))
	look_x = lerpf(look_x, p_look, minf(1.0, delta * LOOK_SMOOTH_RATE))
	if _key(KEY_Z):
		look_x = -1.0
	if _key(KEY_X):
		look_x = 1.0
	look_back = look_back or _key(KEY_B)
	horn = horn or _key(KEY_H)

	_or(st, "ignition", _key(KEY_I))
	_or(st, "camera", _key(KEY_C))
	_or(st, "down", _key(KEY_Q))
	_or(st, "up", _key(KEY_E))
	_or(st, "reset", _key(KEY_R))
	_or(st, "menu", _key(KEY_ESCAPE))
	_or(st, "lights", _key(KEY_L))
	_or(st, "neutral", _key(KEY_N))
	_or(st, "fourwd", _key(KEY_G))
	_or(st, "high_beam", _key(KEY_V))
	_or(st, "ind_l", _key(KEY_J))
	_or(st, "ind_r", _key(KEY_K))
	_or(st, "hazards", _key(KEY_M))
	_or(st, "m_up", _key(KEY_UP) or _key(KEY_W))
	_or(st, "m_down", _key(KEY_DOWN) or _key(KEY_S))
	_or(st, "m_left", _key(KEY_LEFT) or _key(KEY_A))
	_or(st, "m_right", _key(KEY_RIGHT) or _key(KEY_D))
	_or(st, "m_ok", _key(KEY_ENTER) or _key(KEY_SPACE))
	_or(st, "m_back", _key(KEY_BACKSPACE))
	_or(st, "fullscreen", _key(KEY_F11))

	pressed.clear()
	for k in st:
		pressed[k] = st[k] and not _prev.get(k, false)
	_prev = st


func _or(st: Dictionary, k: String, v: bool) -> void:
	st[k] = st.get(k, false) or v


func just(k: String) -> bool:
	return pressed.get(k, false)
