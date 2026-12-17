class_name InputMgr
extends Node
## Reads an Xbox-compatible controller plus keyboard fallback.
## Existing Xbox mappings are preserved. New bindings:
##   D-pad left / right : indicators (hazard via keyboard M)
##   Keyboard G         : cycle 4WD (2H / 4H / 4L on 4x4 vehicles)
##   Keyboard V         : high beam toggle
##   Keyboard J / K     : left / right indicator; M: hazard lights
##   Keyboard B         : look back (hold)

var layout := 0 # 0 = thumb shift (B up / X down), 1 = shoulder shift (R1 up / L1 down)
var device := -1
var device_name := "No controller - keyboard"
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
		device_name = "No controller - keyboard"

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
		p_steer = signf(lx) * pow(clampf((absf(lx) - 0.06) / 0.94, 0.0, 1.0), 1.4)
		raw_r2 = Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT)
		raw_l2 = Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT)
		p_thr = clampf((raw_r2 - 0.02) / 0.96, 0.0, 1.0)
		p_clutch = clampf((raw_l2 - 0.02) / 0.96, 0.0, 1.0)
		var rx := Input.get_joy_axis(device, JOY_AXIS_RIGHT_X)
		var ry := Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)
		p_brake = clampf((ry - 0.12) / 0.85, 0.0, 1.0)
		if _btn(JOY_BUTTON_A):
			p_brake = 1.0
		if absf(rx) > 0.3 and absf(rx) > absf(ry):
			p_look = rx
		if layout == 0:
			# Thumb shift: left index finger stays on the L2 clutch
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
		st["reset"] = _btn(JOY_BUTTON_BACK)
		st["menu"] = _btn(JOY_BUTTON_START)
		st["lights"] = _btn(JOY_BUTTON_DPAD_UP)
		st["neutral"] = _btn(JOY_BUTTON_DPAD_DOWN)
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

	# keyboard (analog-ish ramps)
	var k_up := _key(KEY_W) or _key(KEY_UP)
	var k_dn := _key(KEY_S) or _key(KEY_DOWN)
	var k_cl := _key(KEY_SHIFT)
	kb_throttle = move_toward(kb_throttle, 1.0 if k_up else 0.0, delta * (3.0 if k_up else 6.0))
	kb_brake = move_toward(kb_brake, 1.0 if k_dn else 0.0, delta * 5.0)
	kb_clutch = move_toward(kb_clutch, 1.0 if k_cl else 0.0, delta * (6.0 if k_cl else 1.2))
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
	steer = p_steer if absf(p_steer) > absf(kb_steer) else kb_steer
	look_x = p_look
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
