class_name GameMenu
extends Control

var main: Node
var font: Font
var sel := 0
var car_sel := 0
var show_help := false
var first := true
var items := ["resume", "car", "layout", "time", "weather", "gfx", "clutch", "bite", "rumble", "steer", "units", "camera", "reset", "help", "quit"]
const LAYOUT_NAMES := ["Thumb shift (B up / X down)", "Shoulder / paddles (R1 up / L1 down)"]
const CAM_NAMES := ["Chase", "Far chase", "Hood", "Cockpit"]


func _ready() -> void:
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func open() -> void:
	visible = true
	show_help = false
	car_sel = main.settings["car"]


func _process(_d: float) -> void:
	if visible:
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
	var s: Dictionary = main.settings
	var it: String = items[sel]
	if dir != 0:
		match it:
			"car":
				car_sel = (car_sel + dir + main.cars.size()) % main.cars.size()
			"rumble":
				s["rumble"] = clampf(s["rumble"] + dir * 0.1, 0.0, 1.5)
			"steer":
				s["steer"] = clampf(s["steer"] + dir * 0.1, 0.4, 1.6)
				main.car.steer_sens = s["steer"]
			"clutch", "bite", "units":
				_toggle(it)
			"camera":
				s["cam"] = (int(s["cam"]) + dir + 4) % 4
			"layout", "time", "weather", "gfx":
				_cycle(it, dir)
	if inp.just("m_ok"):
		match it:
			"resume":
				main.close_menu()
			"car":
				main.change_car(car_sel)
				main.close_menu()
			"clutch", "bite", "units":
				_toggle(it)
			"camera":
				s["cam"] = (int(s["cam"]) + 1) % 4
			"layout", "time", "weather", "gfx":
				_cycle(it, 1)
			"reset":
				main.reset_car()
				main.close_menu()
			"help":
				show_help = true
			"quit":
				main.save_settings()
				get_tree().quit()
	elif (inp.just("m_back") or inp.just("menu")) and not first:
		main.close_menu()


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
			return "DRIVE!" if first else "Resume"
		"car":
			return "Car:   <  %s  >" % main.cars[car_sel]["name"]
		"layout":
			return "Controller:   %s" % LAYOUT_NAMES[int(s["layout"])]
		"time":
			return "Time of day:   %s" % Atmosphere.TIME_NAMES[int(s["time"])]
		"weather":
			return "Weather:   %s" % Atmosphere.WEATHER_NAMES[int(s["weather"])]
		"gfx":
			return "Graphics:   %s" % Atmosphere.QUALITY_NAMES[int(s["gfx"])]
		"clutch":
			return "Shifting needs the clutch:   %s" % ("ON (realistic)" if s["need_clutch"] else "OFF")
		"bite":
			return "Show bite zone on clutch bar:   %s" % ("ON" if s["bite_marker"] else "OFF")
		"rumble":
			return "Vibration strength:   %d%%" % roundi(s["rumble"] * 100.0)
		"steer":
			return "Steering sensitivity:   %d%%" % roundi(s["steer"] * 100.0)
		"units":
			return "Speed units:   %s" % ("mph" if s["mph"] else "km/h")
		"camera":
			return "Camera:   %s" % CAM_NAMES[int(s["cam"])]
		"reset":
			return "Reset car to nearest road"
		"help":
			return "Controls"
		"quit":
			return "Quit game"
	return it


func _t(t: String, pos: Vector2, sz: int, col: Color, w := 900.0) -> void:
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, w, sz, col)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("08132099"))
	draw_rect(Rect2(52,42,682,737),Color("081423df"))
	for i in 3:
		draw_rect(Rect2(78+i*50,52,48,4),[Color("ff9239"),Color.WHITE,Color("16b88d")][i])
	var x := 90.0
	var y := 90.0
	_t("INDIAN DRIVING SIMULATOR", Vector2(x, y), 38, Color(1.0, 0.55, 0.15))
	_t("FREE ROAM     /     Keep left     /     Manual transmission", Vector2(x + 4, y + 32), 18, Color(1, 1, 1, 0.7))
	y += 80.0
	if show_help:
		_help(x, y)
		return
	for i in items.size():
		var on := i == sel
		if on:
			draw_rect(Rect2(x - 14, y + i * 38.0 - 26, 640, 34), Color(1.0, 0.55, 0.15, 0.25))
			draw_rect(Rect2(x - 14, y + i * 38.0 - 26, 5, 34), Color(1.0, 0.55, 0.15))
		_t(_label(items[i]), Vector2(x, y + i * 38.0), 20, Color.WHITE if on else Color(1, 1, 1, 0.75))
	_t("Arrows / D-pad to navigate     Enter / A to select     Esc / B to return", Vector2(x, y + items.size() * 38.0 + 14), 15, Color(1, 1, 1, 0.55))

	# car card
	var cx := 780.0
	var cy := 180.0
	var c: Dictionary = main.cars[car_sel]
	draw_rect(Rect2(cx - 20, cy - 40, 640, 330), Color("081423e0"))
	draw_rect(Rect2(cx - 20, cy - 40, 8, 330), c["color"])
	_t(c["name"], Vector2(cx, cy), 28, Color.WHITE)
	draw_multiline_string(font, Vector2(cx, cy + 34), c["blurb"], HORIZONTAL_ALIGNMENT_LEFT, 590.0, 17, -1, Color(1, 1, 1, 0.8))
	var peak_kw := 0.0
	var peak_nm := 0.0
	for p in c["torque"]:
		peak_nm = maxf(peak_nm, float(p[1]))
		if float(p[0]) <= float(c["redline"]):
			peak_kw = maxf(peak_kw, float(p[1]) * float(p[0]) / 9549.0)
	var lines := [
		"Drive: %s     Engine: %d-cyl %s" % [c["drive"], c["cyl"], "diesel" if c["diesel"] else "petrol"],
		"Power: %d hp     Torque: %d Nm     Weight: %d kg" % [roundi(peak_kw * 1.341), roundi(peak_nm), roundi(c["mass"])],
		"Gears: %d-speed manual + R     Idle %d / redline %d rpm" % [c["gears"].size(), roundi(c["idle"]), roundi(c["redline"])],
		"Clutch: %s" % _clutch_desc(c),
	]
	for i in lines.size():
		_t(lines[i], Vector2(cx, cy + 140 + i * 30), 18, Color(0.85, 0.9, 1.0))
	if car_sel != int(main.settings["car"]):
		_t("Press A to switch to this car", Vector2(cx, cy + 272), 17, Color(1.0, 0.7, 0.2))

	# live controller monitor
	var inp: InputMgr = main.inp
	var my := 560.0
	draw_rect(Rect2(cx - 20, my - 34, 640, 150), Color("081423e0"))
	_t("Controller: " + inp.device_name, Vector2(cx, my), 17, Color(1, 1, 1, 0.85))
	var bars := [["L2 clutch", inp.raw_l2], ["R2 gas", inp.raw_r2], ["Steer", inp.steer * 0.5 + 0.5]]
	for i in bars.size():
		var by := my + 26 + i * 28
		_t(bars[i][0], Vector2(cx, by + 14), 15, Color(1, 1, 1, 0.7))
		draw_rect(Rect2(cx + 110, by, 400, 16), Color(0.2, 0.2, 0.2))
		draw_rect(Rect2(cx + 110, by, 400 * clampf(bars[i][1], 0.0, 1.0), 16), Color(1.0, 0.55, 0.15))
		_t("%d%%" % roundi(float(bars[i][1]) * 100.0), Vector2(cx + 520, by + 14), 15, Color.WHITE)


func _clutch_desc(c: Dictionary) -> String:
	var w: float = c["bite_width"]
	var b: float = c["bite"]
	var where := "low" if b < 0.42 else ("high" if b > 0.6 else "mid-pedal")
	var feel := "very wide & forgiving" if w >= 0.26 else ("progressive" if w >= 0.17 else ("narrow & sporty" if w >= 0.1 else "on/off racing"))
	return "bites %s, %s" % [where, feel]


func _help(x: float, y: float) -> void:
	var thumb: bool = int(main.settings["layout"]) == 0
	var rows := [
		["L2", "Clutch (analog) - squeeze fully to shift, release slowly through the bite point"],
		["R2", "Throttle"],
		["Right stick down / A", "Brake"],
		["R1" if thumb else "B", "Handbrake"],
		["Left stick", "Steer"],
		["B / X" if thumb else "R1 / L1", "Shift up / down (sequential: R - N - 1 - 2 ...)"],
		["D-pad down", "Neutral"],
		["Y" if thumb else "X", "Engine start / stop (needs clutch in or neutral)"],
		["L1" if thumb else "Y", "Change camera"],
		["Right stick L/R, D-pad L/R", "Look around      R3: look back"],
		["L3", "Horn          D-pad up: headlights"],
		["View / Back", "Reset car to road          Menu / Start: this menu"],
		["Keyboard", "W/S gas/brake, A/D steer, Shift clutch, E/Q shift, I engine, Space handbrake,"],
		["", "C camera, R reset, N neutral, L lights, H horn, Esc menu, F11 fullscreen"],
	]
	for i in rows.size():
		_t(rows[i][0], Vector2(x, y + i * 34), 19, Color(1.0, 0.65, 0.25))
		_t(rows[i][1], Vector2(x + 300, y + i * 34), 19, Color.WHITE, 1150.0)
	var ty := y + rows.size() * 34 + 30
	var tips := [
		"Pulling away: clutch in, 1st gear, a little gas, then release L2 slowly. When the controller starts",
		"buzzing you're at the bite point - hold there until the car moves, then release fully.",
		"Too slow in a high gear and the engine lugs (heavy shudder) and stalls. Downshift or press the clutch.",
		"GameSir Connect: keep Hair Trigger OFF and the trigger curve linear for full analog travel.",
		"Shoulder layout tip: in GameSir Connect map the back buttons (M) to L1 / R1 and shift with your middle fingers.",
	]
	for i in tips.size():
		_t(tips[i], Vector2(x, ty + i * 28), 17, Color(0.8, 0.9, 1.0), 1400.0)
	_t("Press A or B to go back", Vector2(x, ty + tips.size() * 28 + 30), 16, Color(1, 1, 1, 0.6))
