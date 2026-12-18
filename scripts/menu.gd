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
var items := ["resume", "car", "paint", "load", "ac", "time", "weather", "gfx", "layout", "clutch", "launch_assist", "bite", "rumble", "steer", "units", "camera", "seat", "fov", "hud", "reset", "help", "quit"]
var _mouse_down := false
var _last_mouse := Vector2.ZERO
var _lx := 28.0
var _lw := 606.0
var _cx := 1000.0


var _shade: GradientTexture2D


func _ready() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.01, 0.03, 0.06, 0.55))
	grad.set_color(1, Color(0.01, 0.03, 0.06, 0.55))
	grad.add_point(0.5, Color(0.01, 0.03, 0.06, 0.0))
	grad.set_offset(0, 0.0)
	grad.set_offset(1, 1.0)
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(1, 0)
	tex.width = 128
	tex.height = 4
	_shade = tex
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func open() -> void:
	visible = true
	show_help = false
	car_sel = int(main.settings["car"])


func _process(_d: float) -> void:
	if visible:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var mp := get_viewport().get_mouse_position()
			if _mouse_down:
				main._menu_user_orbit += (mp.x - _last_mouse.x) * 0.008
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
		"clutch", "launch_assist", "bite", "units":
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
		"launch_assist":
			s[it] = not s[it]
			main.car.dt.launch_assist = s[it]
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
			return "Vehicle:  < %s >" % main.cars[car_sel]["name"]
		"paint":
			return "Paint:  < %s >" % main.paint_name()
		"load":
			var nm := LOAD_NAMES[0]
			for i in LOAD_VALUES.size():
				if absf(float(s["load"]) - LOAD_VALUES[i]) < 0.03:
					nm = LOAD_NAMES[i]
			return "Vehicle load:  < %s >" % nm
		"ac":
			return "Air conditioning:  %s" % ("ON" if s.get("ac", true) else "OFF")
		"time":
			return "Time of day:  < %s >" % Atmosphere.TIME_NAMES[int(s["time"])]
		"weather":
			return "Weather:  < %s >" % Atmosphere.WEATHER_NAMES[int(s["weather"])]
		"gfx":
			return "Graphics preset:  < %s >" % Atmosphere.QUALITY_NAMES[int(s["gfx"])]
		"layout":
			return "Controller layout:  < %s >" % LAYOUT_NAMES[int(s["layout"])]
		"clutch":
			return "Shifting needs clutch:  %s" % ("ON (realistic)" if s["need_clutch"] else "OFF (free shifts)")
		"launch_assist":
			return "Launch assist    < %s >" % ("Assisted" if s[it] else "Manual")
		"bite":
			return "Bite zone marker on clutch bar:  %s" % ("ON" if s["bite_marker"] else "OFF")
		"rumble":
			return "Vibration strength:  < %d%% >" % roundi(s["rumble"] * 100.0)
		"steer":
			return "Steering sensitivity:  < %d%% >" % roundi(s["steer"] * 100.0)
		"units":
			return "Speed units:  < %s >" % ("mph" if s["mph"] else "km/h")
		"camera":
			return "Camera:  < %s >" % CAM_NAMES[int(s["cam"])]
		"seat":
			return "Driver seat position:  < %s >" % SEAT_NAMES[int(s.get("seat", 2))]
		"fov":
			return "Cockpit FOV:  < %s >" % FOV_NAMES[int(s.get("fov", 2))]
		"hud":
			return "HUD mode:  < %s >" % HUD_NAMES[int(s.get("hud", 0))]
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


func _bar_label(pos: Vector2, label: String, frac: float, col: Color, bar_w := 250.0) -> void:
	_t(label, Vector2(pos.x, pos.y + 13.0), 13, Color(1, 1, 1, 0.72))
	draw_rect(Rect2(pos.x + 92.0, pos.y, bar_w, 13.0), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(pos.x + 92.0, pos.y, bar_w * clampf(frac, 0.0, 1.0), 13.0), col)
	_t("%d%%" % roundi(frac * 100.0), Vector2(pos.x + 92.0 + bar_w + 10.0, pos.y + 12.0), 13, Color.WHITE)


func _draw() -> void:
	if main == null or main.car == null:
		return
	var s: float = size.y / 900.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	var W: float = size.x / s
	# Lighter vignette so the live 3D car in the centre gap reads clearly.
	draw_texture_rect(_shade, Rect2(0, 0, W, 900), false, Color(1, 1, 1, 0.55))
	# ---------------------------------------------------------- left menu panel
	var lx := _lx
	var ly := 26.0
	var lw := _lw
	var lh := 848.0
	_panel(Rect2(lx, ly, lw, lh), Color(0.025, 0.05, 0.085, 0.90), 16.0, Color(1, 1, 1, 0.07), 1)
	for i in 3:
		draw_rect(Rect2(lx + 24 + i * 44, ly + 18, 40, 4), [Color("ff9239"), Color.WHITE, Color("16b88d")][i])
	_t("INDIAN DRIVING SIMULATOR", Vector2(lx + 24, ly + 60), 30, Color(1.0, 0.57, 0.18))
	_t("FREE ROAM  /  Keep left  /  Manual transmission  /  Right-hand drive", Vector2(lx + 26, ly + 84), 13, Color(1, 1, 1, 0.62))
	draw_line(Vector2(lx + 24, ly + 98), Vector2(lx + lw - 24, ly + 98), Color(1, 1, 1, 0.08), 1.0)
	if show_help:
		_help(lx + 26, ly + 122, lw - 52)
		return
	var row_h := 31.8
	var list_y := ly + 122.0
	for i in items.size():
		var on := i == sel
		var y := list_y + i * row_h
		if on:
			_panel(Rect2(lx + 16, y - 20, lw - 32, row_h - 3), Color(1.0, 0.57, 0.18, 0.20), 6.0)
			draw_rect(Rect2(lx + 16, y - 20, 4, row_h - 3), Color(1.0, 0.57, 0.18))
		_t(_label(items[i]), Vector2(lx + 32, y), 16, Color.WHITE if on else Color(1, 1, 1, 0.75))
	_t("D-pad / Left stick: navigate   A: select   B: back", Vector2(lx + 26, ly + lh - 18), 12, Color(1, 1, 1, 0.5))

	# ------------------------------------------------------- right car card panel
	var cx := _cx
	var cy := 40.0
	var cw := W - cx - 32.0
	if cw < 520.0:
		cw = 520.0
	var c: Dictionary = main.cars[car_sel]
	var ch := 448.0
	_panel(Rect2(cx, cy, cw, ch), Color(0.025, 0.05, 0.085, 0.88), 16.0, Color(1, 1, 1, 0.08), 1)
	draw_rect(Rect2(cx + 18, cy + 20, 6, 56), c["color"])
	_t(String(c["brand"]).to_upper(), Vector2(cx + 36, cy + 32), 13, Color(1.0, 0.65, 0.3))
	_t(String(c["name"]), Vector2(cx + 36, cy + 66), 28, Color.WHITE)
	_t("%s" % String(c["segment"]), Vector2(cx + cw - 20, cy + 38), 12, Color(1, 1, 1, 0.55), 180.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_t(String(c["price"]), Vector2(cx + cw - 20, cy + 60), 14, Color(1.0, 0.72, 0.36), 200.0, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_multiline_string(font, Vector2(cx + 20, cy + 96), String(c["blurb"]), HORIZONTAL_ALIGNMENT_LEFT, cw - 40, 14, 3, Color(0.88, 0.93, 1.0, 0.84))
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
	var drive_txt := String(c["drive"])
	if c.has("fourwd"):
		drive_txt = "RWD 4x4 (2H/4H/4L)"
	var lines := [
		"Engine   %d-cyl %d cc %s%s" % [int(c["cyl"]), int(c.get("displacement_cc", 0)), "turbo " if c.has("turbo") else "", asp.to_lower()],
		"Output   %d hp (%d kW) @ %d rpm · %d Nm @ %d rpm" % [roundi(peak_kw * 1.341), roundi(peak_kw), roundi(peak_kw_rpm), roundi(peak_nm), roundi(peak_nm_rpm)],
		"Gearbox   %d-speed manual · %s" % [c["gears"].size(), drive_txt],
		"Clutch   %s" % _clutch_desc(c),
		"Chassis   %d kg kerb · %d mm wheelbase · %d mm clearance" % [roundi(c["mass"]), roundi(float(c["wheelbase"]) * 1000.0), roundi(float(c.get("ground_clearance", 0.16)) * 1000.0)],
		"Tyres   %s · tank %d L · redline %d rpm" % [String(c.get("tyre_size", "185/65 R15")), int(c.get("tank", 40)), int(c["redline"])],
	]
	var ty := cy + 158.0
	for ln in lines:
		_t(ln, Vector2(cx + 20, ty), 13, Color(0.86, 0.91, 1.0, 0.93))
		ty += 22.0
	# torque & power curve mini graph
	_graph(Rect2(cx + 20, cy + 304, cw - 40, 78), c)
	# paint chips
	var paints: Array = c.get("paints", [])
	var paint_idx := 0
	var pid: String = String(c["id"])
	for i in paints.size():
		if int(main.settings.get("paint", {}).get(pid, 0)) % maxi(1, paints.size()) == i:
			paint_idx = i
	for i in paints.size():
		var px := cx + 26 + i * 30
		var py := cy + ch - 28
		draw_circle(Vector2(px, py), 11.0, paints[i][1], true, -1.0, true)
		draw_arc(Vector2(px, py), 11.0, 0, TAU, 24, Color.WHITE if i == paint_idx else Color(1, 1, 1, 0.25), 2.4 if i == paint_idx else 1.2, true)
	_t(String(main.paint_name()), Vector2(cx + 26 + paints.size() * 30 + 6, cy + ch - 23), 14, Color.WHITE)
	_t("Inspired by %s · original design" % String(c.get("model_ref", "")), Vector2(cx + cw - 18, cy + ch - 22), 11, Color(1, 1, 1, 0.42), cw - 200.0, HORIZONTAL_ALIGNMENT_RIGHT)

	# ------------------------------------------------------ controller monitor
	var my := cy + ch + 18.0
	_panel(Rect2(cx, my, cw, 158), Color(0.025, 0.05, 0.085, 0.85), 16.0, Color(1, 1, 1, 0.07), 1)
	var inp: InputMgr = main.inp
	_t("Controller:  " + inp.device_name, Vector2(cx + 20, my + 28), 15, Color(1, 1, 1, 0.9))
	_t("Drag to orbit · %d / %d vehicles" % [car_sel + 1, main.cars.size()], Vector2(cx + cw - 20, my + 28), 12, Color(1, 1, 1, 0.55), 240.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_t("Controller-first: LT clutch · RT throttle · B/X shift · A brake · Start menu", Vector2(cx + 20, my + 50), 11, Color(1, 1, 1, 0.45))
	_bar_label(Vector2(cx + 20, my + 66), "LT clutch", inp.raw_l2, Color("69b9ff"), cw - 170.0)
	_bar_label(Vector2(cx + 20, my + 92), "RT throttle", inp.raw_r2, Color("59f6d7"), cw - 170.0)
	_bar_label(Vector2(cx + 20, my + 118), "Steer", inp.steer * 0.5 + 0.5, Color("ffb647"), cw - 170.0)

	# ------------------------------------------------------------ help / tips strip
	var hy := my + 174.0
	if hy < 836.0:
		_panel(Rect2(cx, hy, cw, 900.0 - hy - 26.0), Color(0.025, 0.05, 0.085, 0.72), 12.0, Color(0, 0, 0, 0), 0)
		var lines2 := [
			"PULLING AWAY: hold LT → B for 1st → a little RT → release LT through the bite.",
			"Bands: 1st 0-20 · 2nd 20-30 · 3rd 30-50 · 4th 50-70 · 5th 70-90 · 6th 90+ km/h.",
			"Lugging: 4th under ~30 km/h stalls. Shift down (X) or hold LT in time.",
			"D-pad Up: lights (hold: high beam) · D-pad Down: neutral (hold: hazards).",
			"Hold Back: 2H/4H/4L · Tap Back: reset · RB: handbrake · LB: camera · Start: menu.",
		]
		for i in lines2.size():
			if hy + 22.0 + i * 20.0 < 880.0:
				_t(lines2[i], Vector2(cx + 18, hy + 24 + i * 20), 12, Color(0.9, 0.95, 1.0, 0.8))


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
	var shift_up := "B" if thumb else "RB"
	var shift_down := "X" if thumb else "LB"
	var ign := "Y" if thumb else "X"
	var cam := "LB" if thumb else "Y"
	var hb := "RB" if thumb else "B"
	var rows := [
		["LT", "Clutch (analog) - release steadily through the marked bite band"],
		["RT", "Throttle - ease in from 10-35% to pull away smoothly"],
		["A / Right stick down", "Brake"],
		[hb, "Handbrake"],
		["Left stick", "Steer (progressive lock with speed)"],
		[shift_up + " / " + shift_down, "Shift up / down - hold LT for clean clutch shifts"],
		[ign, "Engine start / stop"],
		[cam, "Change camera"],
		["D-pad Up", "Lights - hold 0.55 s for high beam"],
		["D-pad Down", "Neutral - hold 0.55 s for hazard lights"],
		["D-pad Left / Right", "Indicators"],
		["Back / View", "Tap: reset to road - hold 0.6 s: 2H / 4H / 4L (4x4)"],
		["Right stick / R3", "Look around / look back - L3: horn"],
		["Start", "Pause menu"],
		["Help toggle", "Clutchless shifts work when engine rpm matches the gear."],
	]
	for i in rows.size():
		var ry := y + i * 27.0
		_t(rows[i][0], Vector2(x, ry), 14, Color(1.0, 0.68, 0.3))
		_t(rows[i][1], Vector2(x + 170, ry), 14, Color.WHITE, w - 175.0)
	var ty := y + rows.size() * 27.0 + 14.0
	var tips := [
		"Pulling away: hold LT, tap %s for 1st, 35% RT, pause at 55% LT until moving, then ease LT out." % shift_up,
		"Speed bands: 1st 0-20 - 2nd 20-30 - 3rd 30-50 - 4th 50-70 - 5th 70-90 - 6th 90+ km/h. The HUD coach marks your band.",
		"4th below ~30 km/h lugs, shudders and stalls. Shift down with %s before the revs fall too far." % shift_down,
		"Diesels (Terra, Dune, Kalinga, Sahyadri) crawl strongly at idle. Small petrols need revs and clutch finesse.",
		"Dumping LT at idle stalls the engine. In gear while rolling, releasing LT can bump-start it.",
		"On steep hills use a lower gear, more throttle and %s handbrake hold. 4L multiplies wheel torque for off-road climbs." % hb,
	]
	for i in tips.size():
		_t(tips[i], Vector2(x, ty + i * 23.0), 13, Color(0.82, 0.9, 1.0, 0.85), w)
	_t("Press A or B to go back", Vector2(x, ty + tips.size() * 23.0 + 20.0), 13, Color(1, 1, 1, 0.55))
