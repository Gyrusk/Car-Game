class_name GameMenu
extends Control

const LAYOUT_NAMES := ["Thumb shift (B up / X down)", "Shoulder / paddles (R1 up / L1 down)"]
const CAM_NAMES := ["Chase", "Far chase", "Hood", "Cockpit", "Bumper", "Rear", "Cinematic"]
const LOAD_VALUES := [0.0, 0.15, 0.5, 0.8, 1.0]
const LOAD_NAMES := ["Driver only", "Light load (15%)", "Half loaded (50%)", "Heavy load (80%)", "Full load (100%)"]
const SEAT_NAMES := ["Low & far", "Low", "Standard", "High & close"]
const FOV_NAMES := ["62 deg", "68 deg", "74 deg", "80 deg", "86 deg"]
const HUD_NAMES := ["Full HUD", "Minimal HUD", "HUD hidden"]

var main: Node
var font: Font
var sel := 0
var car_sel := 0
var show_help := false
var first := true
var items := ["resume", "car", "paint", "load", "ac", "time", "weather", "gfx", "layout", "clutch", "bite", "rumble", "steer", "units", "camera", "seat", "fov", "hud", "reset", "help", "quit"]
var _mouse_down := false
var _last_mouse := Vector2.ZERO


func _ready() -> void:
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func open() -> void:
	visible = true
	show_help = false
	car_sel = int(main.settings["car"])


func _process(_d: float) -> void:
	if visible:
		# drag anywhere on the live 3D background to rotate the vehicle preview
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var mp := get_viewport().get_mouse_position()
			if _mouse_down:
				main._menu_orbit += (mp.x - _last_mouse.x) * 0.008
			_last_mouse = mp
			_mouse_down = true
		else:
			_mouse_down = false
		queue_redraw()


func handle(inp: InputMgr) -> void:
	var n := items.size()
	if show_help:
		if inp.just("m_ok") or inp.just("m_back") or inp.just("menu"):
			show_help = false
		return
	if inp.just("m_up"):
		sel = (sel - 1 + n) % n
	if inp.just("m_down"):
		sel = (sel + 1) % n
	var dir := 0
	if inp.just("m_left"):
		dir = -1
	if inp.just("m_right"):
		dir = 1
	var it: String = items[sel]
	if dir != 0:
		_adjust(it, dir)
	if inp.just("m_ok"):
		match it:
			"resume":
				main.close_menu()
			"car":
				main.preview_car(car_sel)
				main.close_menu()
			"reset":
				main.reset_car()
				main.close_menu()
			"help":
				show_help = true
			"quit":
				main.save_settings()
				get_tree().quit()
			_:
				_adjust(it, 1)
	elif (inp.just("m_back") or inp.just("menu")) and not first:
		main.close_menu()


func _adjust(it: String, dir: int) -> void:
	var s: Dictionary = main.settings
	match it:
		"car":
			car_sel = (car_sel + dir + main.cars.size()) % main.cars.size()
			main.preview_car(car_sel)
		"paint":
			main.cycle_paint(dir)
		"load":
			var cur := 0
			for i in LOAD_VALUES.size():
				if absf(float(s["load"]) - LOAD_VALUES[i]) < 0.03:
					cur = i
			var nxt: int = (cur + dir + LOAD_VALUES.size()) % LOAD_VALUES.size()
			s["load"] = LOAD_VALUES[nxt]
			main.car.set_load(float(s["load"]))
		"ac":
			s["ac"] = not bool(s.get("ac", true))
			main.car.ac_on = bool(s["ac"])
		"rumble":
			s["rumble"] = clampf(float(s["rumble"]) + dir * 0.1, 0.0, 1.5)
		"steer":
			s["steer"] = clampf(float(s["steer"]) + dir * 0.1, 0.4, 1.6)
			main.car.steer_sens = float(s["steer"])
		"clutch", "bite", "units":
			_toggle(it)
		"camera":
			s["cam"] = (int(s["cam"]) + dir + CAM_NAMES.size()) % CAM_NAMES.size()
		"seat":
			s["seat"] = (int(s.get("seat", 2)) + dir + SEAT_NAMES.size()) % SEAT_NAMES.size()
		"fov":
			s["fov"] = (int(s.get("fov", 2)) + dir + FOV_NAMES.size()) % FOV_NAMES.size()
		"hud":
			s["hud"] = (int(s.get("hud", 0)) + dir + HUD_NAMES.size()) % HUD_NAMES.size()
		"layout", "time", "weather", "gfx":
			_cycle(it, dir)


func _cycle(it: String, dir: int) -> void:
	var s: Dictionary = main.settings
	var n := 2
	match it:
		"time":
			n = Atmosphere.TIME_NAMES.size()
		"weather":
			n = Atmosphere.WEATHER_NAMES.size()
		"gfx":
			n = Atmosphere.QUALITY_NAMES.size()
	s[it] = (int(s[it]) + dir + n) % n
	main.apply_settings()


func _toggle(it: String) -> void:
	var s: Dictionary = main.settings
	match it:
		"clutch":
			s["need_clutch"] = not s["need_clutch"]
		"bite":
			s["bite_marker"] = not s["bite_marker"]
		"units":
			s["mph"] = not s["mph"]


func _label(it: String) -> String:
	var s: Dictionary = main.settings
	match it:
		"resume":
			return "DRIVE!" if first else "Resume driving"
		"car":
			return "Vehicle:   <  %s  >" % main.cars[car_sel]["name"]
		"paint":
			return "Paint:   <  %s  >" % main.paint_name()
		"load":
			var nm := LOAD_NAMES[0]
			for i in LOAD_VALUES.size():
				if absf(float(s["load"]) - LOAD_VALUES[i]) < 0.03:
					nm = LOAD_NAMES[i]
			return "Vehicle load:   <  %s  >" % nm
		"ac":
			return "Air conditioning:   %s" % ("ON" if s.get("ac", true) else "OFF")
		"time":
			return "Time of day:   <  %s  >" % Atmosphere.TIME_NAMES[int(s["time"])]
		"weather":
			return "Weather:   <  %s  >" % Atmosphere.WEATHER_NAMES[int(s["weather"])]
		"gfx":
			return "Graphics preset:   <  %s  >" % Atmosphere.QUALITY_NAMES[int(s["gfx"])]
		"layout":
			return "Controller layout:   <  %s  >" % LAYOUT_NAMES[int(s["layout"])]
		"clutch":
			return "Shifting needs clutch:   %s" % ("ON (realistic)" if s["need_clutch"] else "OFF (auto clutch)")
		"bite":
			return "Bite zone marker on clutch bar:   %s" % ("ON" if s["bite_marker"] else "OFF")
		"rumble":
			return "Vibration strength:   <  %d%%  >" % roundi(s["rumble"] * 100.0)
		"steer":
			return "Steering sensitivity:   <  %d%%  >" % roundi(s["steer"] * 100.0)
		"units":
			return "Speed units:   <  %s  >" % ("mph" if s["mph"] else "km/h")
		"camera":
			return "Camera:   <  %s  >" % CAM_NAMES[int(s["cam"])]
		"seat":
			return "Driver seat position:   <  %s  >" % SEAT_NAMES[int(s.get("seat", 2))]
		"fov":
			return "Cockpit FOV:   <  %s  >" % FOV_NAMES[int(s.get("fov", 2))]
		"hud":
			return "HUD mode:   <  %s  >" % HUD_NAMES[int(s.get("hud", 0))]
		"reset":
			return "Reset car to nearest road"
		"help":
			return "Controls & driving tips"
		"quit":
			return "Save and quit game"
	return it


func _clutch_desc(c: Dictionary) -> String:
	var w: float = c["bite_width"]
	var b: float = c["bite"]
	var where := "low" if b < 0.42 else ("high" if b > 0.6 else "mid-pedal")
	var feel := "very wide & forgiving" if w >= 0.26 else ("progressive" if w >= 0.17 else ("narrow & sporty" if w >= 0.1 else "on/off racing"))
	return "bites %s, %s" % [where, feel]


func _font_px(c: Dictionary) -> float:
	var ln: float = c["length"]
	var wd: float = c["width"]
	var ht: float = c["height"]
	return ln * wd * ht * 10.0


# ------------------------------------------------------------------ drawing

func _panel(rect: Rect2, col: Color, radius: float = 12.0, border: Color = Color(0, 0, 0, 0), bw := 0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.corner_radius_top_left = int(radius)
	sb.corner_radius_top_right = int(radius)
	sb.corner_radius_bottom_left = int(radius)
	sb.corner_radius_bottom_right = int(radius)
	if border.a > 0.0:
		sb.border_width_left = bw
		sb.border_width_top = bw
		sb.border_width_right = bw
		sb.border_width_bottom = bw
		sb.border_color = border
	draw_style_box(sb, rect)


func _t(t: String, pos: Vector2, sz: int, col: Color, w := 900.0, align := HORIZONTAL_ALIGNMENT_LEFT, outline := 0) -> void:
	if outline > 0:
		draw_string_outline(font, pos, t, align, w, sz, outline, Color(0, 0, 0, col.a * 0.6))
	draw_string(font, pos, t, align, w, sz, col)


func _bar_label(pos: Vector2, label: String, frac: float, col: Color) -> void:
	_t(label, Vector2(pos.x, pos.y + 14.0), 14, Color(1, 1, 1, 0.72))
	draw_rect(Rect2(pos.x + 100.0, pos.y, 280.0, 14.0), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(pos.x + 100.0, pos.y, 280.0 * clampf(frac, 0.0, 1.0), 14.0), col)
	_t("%d%%" % roundi(frac * 100.0), Vector2(pos.x + 392.0, pos.y + 13.0), 14, Color.WHITE)
	_t(label, Vector2(pos.x + 442.0, pos.y + 14.0), 14, Color(1, 1, 1, 0.72))


func _draw() -> void:
	if main == null or main.car == null:
		return
	var s: float = size.y / 900.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	var W: float = size.x / s
	# gentle vignette over the live 3D background
	var grad := Gradient.new()
	grad.set_color(0, Color(0.01, 0.03, 0.06, 0.80))
	grad.set_color(1, Color(0.01, 0.03, 0.06, 0.10))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(1, 0)
	tex.width = 128
	tex.height = 4
	draw_texture_rect(tex, Rect2(0, 0, W, 900), false, Color(1, 1, 1, 0.55))
	# ---------------------------------------------------------- left menu panel
	var lx := 44.0
	var ly := 34.0
	var lw := 718.0
	var lh := 832.0
	_panel(Rect2(lx, ly, lw, lh), Color("081423ee"), 16.0, Color(1, 1, 1, 0.06), 1)
	for i in 3:
		draw_rect(Rect2(lx + 26 + i * 46, ly + 20, 42, 4), [Color("ff9239"), Color.WHITE, Color("16b88d")][i])
	_t("INDIAN DRIVING SIMULATOR", Vector2(lx + 26, ly + 66), 34, Color(1.0, 0.57, 0.18))
	_t("FREE ROAM  /  Keep left  /  Manual transmission  /  Right-hand drive", Vector2(lx + 28, ly + 92), 15, Color(1, 1, 1, 0.62))
	draw_line(Vector2(lx + 26, ly + 108), Vector2(lx + lw - 26, ly + 108), Color(1, 1, 1, 0.08), 1.0)
	if show_help:
		_help(lx + 28, ly + 132, lw - 56)
		return
	var row_h := 33.0
	var list_y := ly + 122.0
	for i in items.size():
		var on := i == sel
		var y := list_y + i * row_h
		if on:
			_panel(Rect2(lx + 18, y - 20, lw - 36, row_h - 3), Color(1.0, 0.57, 0.18, 0.20), 6.0)
			draw_rect(Rect2(lx + 18, y - 20, 4, row_h - 3), Color(1.0, 0.57, 0.18))
		_t(_label(items[i]), Vector2(lx + 36, y), 18, Color.WHITE if on else Color(1, 1, 1, 0.72))
	# selected-item arrows hint
	_t("Arrows / D-pad: navigate    Enter / A: select    Esc / B: back", Vector2(lx + 28, ly + lh - 24), 14, Color(1, 1, 1, 0.5))

	# ------------------------------------------------------- right car card panel
	var cx := 790.0
	var cy := 50.0
	var cw := W - cx - 44.0
	if cw < 520.0:
		cw = 520.0
	var c: Dictionary = main.cars[car_sel]
	var ch := 398.0
	_panel(Rect2(cx, cy, cw, ch), Color("081423e6"), 16.0, Color(1, 1, 1, 0.07), 1)
	draw_rect(Rect2(cx + 18, cy + 20, 6, 58), c["color"])
	_t(String(c["brand"]).to_upper(), Vector2(cx + 38, cy + 34), 14, Color(1.0, 0.65, 0.3))
	_t(String(c["name"]), Vector2(cx + 38, cy + 68), 32, Color.WHITE)
	_t("%s   ·   %s" % [String(c["segment"]), String(c["price"])], Vector2(cx + cw - 24, cy + 64), 16, Color(1, 1, 1, 0.68), 400.0, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_multiline_string(font, Vector2(cx + 28, cy + 102), String(c["blurb"]), HORIZONTAL_ALIGNMENT_LEFT, cw - 56, 16, 3, Color(0.88, 0.93, 1.0, 0.82))
	# derived specs
	var peak_kw := 0.0
	var peak_kw_rpm := 0.0
	var peak_nm := 0.0
	var peak_nm_rpm := 0.0
	for p in c["torque"]:
		if float(p[1]) > peak_nm:
			peak_nm = float(p[1])
			peak_nm_rpm = float(p[0])
		if float(p[0]) >= 1000.0 and float(p[0]) <= float(c["redline"]) + 50.0:
			var kw: float = float(p[1]) * float(p[0]) / 9549.0
			if kw > peak_kw:
				peak_kw = kw
				peak_kw_rpm = float(p[0])
	var asp := String(c.get("aspiration", "Petrol"))
	var lines := [
		"Engine   %d-cyl %d cc %s%s" % [int(c["cyl"]), int(c.get("displacement_cc", 0)), "turbo " if c.has("turbo") else "", asp.to_lower()],
		"Output   %d hp (%d kW) @ %d rpm   ·   %d Nm @ %d rpm" % [roundi(peak_kw * 1.341), roundi(peak_kw), roundi(peak_kw_rpm), roundi(peak_nm), roundi(peak_nm_rpm)],
		"Gearbox   %d-speed manual   ·   %s   ·   %s" % [c["gears"].size(), String(c["drive"]) + (" 4x4 with 2H/4H/4L" if c.has("fourwd") else ""), _clutch_desc(c)],
		"Chassis   %d kg kerb   ·   %d mm wheelbase   ·   %d mm ground clearance" % [roundi(c["mass"]), roundi(float(c["wheelbase"]) * 1000.0), roundi(float(c.get("ground_clearance", 0.16)) * 1000.0)],
		"Tyres   %d/%d R%.0f   ·   tank %d L   ·   redline %d rpm" % [int(c.get("tyre_width", 185)), roundi(int(c.get("tyre_width", 185)) * 0.6), float(c["wheel_radius"]) * 2.0 * 25.4 - int(c.get("tyre_width", 185)) * 0.6 * 0.7874, int(c.get("tank", 40)), int(c["redline"])],
	]
	var ty := cy + 168.0
	for ln in lines:
		_t(ln, Vector2(cx + 28, ty), 15, Color(0.86, 0.91, 1.0, 0.92))
		ty += 24.0
	# torque & power curve mini graph
	_graph(Rect2(cx + 28, cy + 292, cw - 56, 70), c)
	# paint chips
	var paints: Array = c.get("paints", [])
	var paint_idx := 0
	for i in paints.size():
		var pid: String = String(c["id"])
		if int(main.settings.get("paint", {}).get(pid, 0)) % maxi(1, paints.size()) == i:
			paint_idx = i
	for i in paints.size():
		var px := cx + 30 + i * 34
		var py := cy + ch - 26
		draw_circle(Vector2(px, py), 12.0, paints[i][1], true, -1.0, true)
		draw_arc(Vector2(px, py), 12.0, 0, TAU, 24, Color.WHITE if i == paint_idx else Color(1, 1, 1, 0.25), 2.5 if i == paint_idx else 1.2, true)
	_t(String(main.paint_name()), Vector2(cx + 30 + paints.size() * 34 + 10, cy + ch - 21), 15, Color.WHITE)
	_t("Inspired by %s  ·  original fictional design" % String(c.get("model_ref", "")), Vector2(cx + cw - 24, cy + ch - 18), 13, Color(1, 1, 1, 0.45), 400.0, HORIZONTAL_ALIGNMENT_RIGHT)

	# ------------------------------------------------------ controller monitor
	var my := cy + ch + 22.0
	_panel(Rect2(cx, my, cw, 150), Color("081423e0"), 16.0, Color(1, 1, 1, 0.06), 1)
	var inp: InputMgr = main.inp
	_t("Controller:   " + inp.device_name, Vector2(cx + 24, my + 30), 16, Color(1, 1, 1, 0.88))
	_t("Keyboard: W/S throttle/brake · A/D steer · Shift clutch · E/Q shift · I engine", Vector2(cx + 24, my + 54), 12, Color(1, 1, 1, 0.45))
	_bar_label(Vector2(cx + 24, my + 70), "L2 clutch", inp.raw_l2, Color("69b9ff"))
	_bar_label(Vector2(cx + 24, my + 94), "R2 gas", inp.raw_r2, Color("59f6d7"))
	_bar_label(Vector2(cx + 24, my + 118), "Steer", inp.steer * 0.5 + 0.5, Color("ffb647"))
	_t("Drag the background to rotate  ·  %s" % ("%d / %d vehicles" % [car_sel + 1, main.cars.size()]), Vector2(cx + cw - 24, my + 30), 13, Color(1, 1, 1, 0.5), 400.0, HORIZONTAL_ALIGNMENT_RIGHT)

	# ------------------------------------------------------------ help / tips strip
	var hy := my + 170.0
	if hy < 820.0:
		_panel(Rect2(cx, hy, cw, 900.0 - hy - 28.0), Color(0.04, 0.08, 0.13, 0.62), 12.0, Color(0, 0, 0, 0), 0)
		_t("PULLING AWAY:  clutch in (LT/Shift)  →  first gear (B/E)  →  a little gas (RT/W)  →  release LT slowly through the bite point.", Vector2(cx + 20, hy + 26), 13, Color(0.9, 0.95, 1.0, 0.85), cw - 40)
		_t("On a 4x4 press G to cycle 2H / 4H / 4L.  J / K indicators, M hazards, V high beam, L lights, C camera, R reset.", Vector2(cx + 20, hy + 50), 13, Color(0.9, 0.95, 1.0, 0.7), cw - 40)


func _graph(rect: Rect2, c: Dictionary) -> void:
	draw_rect(rect, Color(0.02, 0.04, 0.07, 0.75))
	draw_rect(rect, Color(1, 1, 1, 0.08), false, 1.0)
	var max_rpm: float = float(c["redline"]) + 800.0
	var pts: Array = c["torque"]
	var max_nm: float = 1.0
	var max_kw: float = 1.0
	for p in pts:
		max_nm = maxf(max_nm, float(p[1]))
		max_kw = maxf(max_kw, float(p[1]) * float(p[0]) / 9549.0)
	# torque curve (fill + line)
	var poly := PackedVector2Array()
	var poly_kw := PackedVector2Array()
	for p in pts:
		var x: float = rect.position.x + clampf(float(p[0]) / max_rpm, 0.0, 1.0) * rect.size.x
		var y: float = rect.position.y + rect.size.y - float(p[1]) / max_nm * (rect.size.y - 10.0) - 2.0
		poly.append(Vector2(x, y))
		var kw: float = float(p[1]) * float(p[0]) / 9549.0
		poly_kw.append(Vector2(x, rect.position.y + rect.size.y - kw / max_kw * (rect.size.y - 10.0) - 2.0))
	if poly.size() >= 2:
		draw_polyline(poly_kw, Color("ffb647"), 2.0, true)
		draw_polyline(poly, Color("59f6d7"), 2.2, true)
	draw_line(Vector2(rect.position.x + rect.size.x - 100.0, rect.position.y + 4), Vector2(rect.position.x + rect.size.x - 100.0, rect.position.y + rect.size.y - 4), Color(1, 1, 1, 0.12), 1.0)
	_t("TORQUE", rect.position + Vector2(8, 16), 11, Color("59f6d7"))
	_t("POWER", rect.position + Vector2(62, 16), 11, Color("ffb647"))
	_t("rpm", rect.position + Vector2(rect.size.x - 34, 16), 11, Color(1, 1, 1, 0.45), 40.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _help(x: float, y: float, w: float) -> void:
	var thumb: bool = int(main.settings["layout"]) == 0
	var rows := [
		["L2", "Clutch (analog) — squeeze to disengage, release slowly through the bite point"],
		["R2", "Throttle (analog)"],
		["Right stick down / A", "Brake"],
		["R1" if thumb else "B", "Handbrake"],
		["Left stick", "Steer"],
		["B / X" if thumb else "R1 / L1", "Shift up / down (sequential: R - N - 1 - 2 ...)"],
		["D-pad down", "Neutral"],
		["D-pad left / right", "Indicators (keyboard J / K)    M: hazards"],
		["Y" if thumb else "X", "Engine start / stop (clutch in or neutral)"],
		["L1" if thumb else "Y", "Change camera (chase, far, hood, cockpit, bumper, rear, cinematic)"],
		["Right stick L/R", "Look around    R3: look back"],
		["D-pad up", "Headlights    Keyboard V: high beam    G: 2H / 4H / 4L on 4x4"],
		["L3", "Horn"],
		["View / Back", "Reset to nearest road    Start / Esc: pause menu"],
		["Keyboard", "W/S throttle & brake · A/D steer · Shift clutch · E/Q shift · N neutral"],
		["", "I engine · Space handbrake · L lights · C camera · R reset · F11 fullscreen"],
	]
	for i in rows.size():
		var ry := y + i * 29.0
		_t(rows[i][0], Vector2(x, ry), 16, Color(1.0, 0.68, 0.3))
		_t(rows[i][1], Vector2(x + 196, ry), 16, Color.WHITE, w - 200.0)
	var ty := y + rows.size() * 29.0 + 18.0
	var tips := [
		"Pulling away: clutch in, 1st, a little gas, release the clutch slowly. Hold at the bite point while the car moves off.",
		"Below idle in a high gear the engine shudders, loses torque and can stall — downshift, or press the clutch.",
		"Diesels (Dune, Kalinga, Sahyadri) crawl strongly at idle. Petrol hatchbacks need revs and clutch finesse.",
		"Full throttle at very low rpm in 1st spins the wheels; ease onto the gas to get traction.",
		"Clutchless shifts work if you match engine rpm to the target gear. Dumping the clutch in a low gear can stall or over-rev.",
	]
	for i in tips.size():
		_t(tips[i], Vector2(x, ty + i * 25.0), 14, Color(0.82, 0.9, 1.0, 0.85), w)
	_t("Press A / Enter or B / Esc to go back", Vector2(x, ty + tips.size() * 25.0 + 26.0), 14, Color(1, 1, 1, 0.55))
