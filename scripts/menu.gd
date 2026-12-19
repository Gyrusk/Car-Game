class_name GameMenu
extends Control
## PEAK EDITION garage / pause menu.
##
## Adaptive front-end: controller-first when an Xbox-style pad is connected,
## full keyboard-first mode when no pad is present (the game stays 100 % playable
## on keyboard). Draws in a 1600x900 reference space scaled to viewport height.
## Mouse: click rows / chevrons / paint chips, drag anywhere to orbit the live
## 3D garage preview. Controller: D-pad / left stick navigate, A select,
## B back, Start closes. Keyboard: WASD / arrows, Enter / Space, Backspace, Esc.

const LAYOUT_NAMES := ["Thumb shift (B up / X down)", "Shoulder / paddles (RB up / LB down)"]
const LAYOUT_SHORT := ["Thumb shift", "Shoulder / paddles"]
const LAYOUT_SHIFT_BRIEF := ["B up / X down", "RB up / LB down"]
const CAM_NAMES := ["Chase", "Far chase", "Hood", "Cockpit", "Bumper", "Rear", "Cinematic"]
const LOAD_VALUES := [0.0, 0.15, 0.5, 0.8, 1.0]
const LOAD_NAMES := ["Driver only", "Light load (15%)", "Half loaded (50%)", "Heavy load (80%)", "Full load (100%)"]
const LOAD_SHORT := ["Driver only", "Light 15%", "Half 50%", "Heavy 80%", "Full 100%"]
const SEAT_NAMES := ["Low & far", "Low", "Standard", "High & close"]
const FOV_NAMES := ["62 deg", "68 deg", "74 deg", "80 deg", "86 deg"]
const FOV_SHORT := ["62°", "68°", "74°", "80°", "86°"]
const HUD_NAMES := ["Full HUD", "Minimal HUD", "HUD hidden"]
const GEAR_ORD := ["1st", "2nd", "3rd", "4th", "5th", "6th"]
const GEAR_BANDS := ["0–20", "20–30", "30–50", "50–70", "70–90", "90+"]

## Item order is kept stable (index 0 = DRIVE!) for tests and input flow.
const GROUPS := [
	{"name": "DRIVE", "items": ["resume", "test", "car", "paint", "load", "ac", "time", "weather", "gfx", "pacing"]},
	{"name": "CONTROLS", "items": ["layout", "clutch", "launch_assist", "bite"]},
	{"name": "FEEL & VIEW", "items": ["rumble", "steer", "units", "camera", "seat", "fov", "hud"]},
	{"name": "SYSTEM", "items": ["reset", "help", "quit"]},
]

# Palette (shared with the HUD: amber saffron / teal / blue / red / green).
const C_PANEL := Color(0.031, 0.056, 0.096, 0.93)
const C_INNER := Color(1, 1, 1, 0.048)
const C_BORDER := Color(1, 1, 1, 0.085)
const C_BORDER_SOFT := Color(1, 1, 1, 0.07)
const C_SAFFRON := Color("ff9239")
const C_AMBER := Color("ffb647")
const C_TEAL := Color("59f6d7")
const C_BLUE := Color("69b9ff")
const C_RED := Color("ff5a48")
const C_OK := Color("5dff86")

# Reference-space geometry (1600 x 900 logical at 16:9).
const M_TOP := 22.0
const M_BOTTOM := 878.0
const M_RIGHT := 26.0
const CARD_H := 432.0
const PANEL_GAP := 12.0

var main: Node
var font: Font
var font_b: Font
var font_w: Font
var sel := 0
var car_sel := 0
var show_help := false
var first := true
var items := ["resume", "test", "car", "paint", "load", "ac", "time", "weather", "gfx", "pacing", "layout", "clutch", "launch_assist", "bite", "rumble", "steer", "units", "camera", "seat", "fov", "hud", "reset", "help", "quit"]
var _lx := 26.0
var _lw := 600.0
var _cx := 996.0

# Mouse state (device pixels for orbit, logical for clicks).
var _mouse_down := false
var _last_mouse := Vector2.ZERO
var _press_mouse := Vector2.ZERO
var _drag_dist := 0.0
var _hover := Vector2(-9999, -9999)
var _hover_row := -1
var _cursor_hand := false

# Hit regions refreshed every draw.
var _row_rects: Array = []
var _row_chev_l: Array = []
var _row_chev_r: Array = []
var _paint_hits: Array = []
var _help_close := Rect2()
var _paint_row := -1
var _paint_panel: Rect2 = Rect2()

var _shade: GradientTexture2D
var _style_cache := {}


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
	# Faux weights on top of the bundled Open Sans SemiBold for hierarchy.
	var fb := FontVariation.new()
	fb.base_font = font
	fb.variation_embolden = 0.55
	font_b = fb
	var fw := FontVariation.new()
	fw.base_font = font
	fw.variation_embolden = 0.35
	fw.set("spacing_glyph", 1)
	font_w = fw
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func open() -> void:
	visible = true
	show_help = false
	car_sel = int(main.settings["car"])
	_mouse_down = false
	_drag_dist = 0.0
	_hover_row = -1
	_help_close = Rect2()


# ------------------------------------------------------------------ input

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
		_activate(sel)
	elif (inp.just("m_back") or inp.just("menu")) and not first:
		main.close_menu()


## Runs the highlighted row (A / Enter / click on the selected row).
func _activate(i: int) -> void:
	var it: String = items[i]
	match it:
		"resume":
			main.road_test.finish("")
			main.car.dt.launch_assist = main.settings["launch_assist"]
			main.close_menu()
		"test":
			main.start_road_test()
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
		"pacing":
			s[it] = wrapi(int(s[it]) + dir, 0, main.PACING_NAMES.size())
			main.apply_frame_pacing()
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
			# Driven by Atmosphere.QUALITY_NAMES so extra presets added there work.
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


# ------------------------------------------------------------------ mode helpers

func _is_pad() -> bool:
	return main != null and main.inp != null and int(main.inp.device) >= 0


## Action glyphs for the active device (layout-aware for pads).
func _glyphs(pad: bool) -> Dictionary:
	if pad:
		var thumb: bool = int(main.settings.get("layout", 0)) == 0
		return {
			"up": "B" if thumb else "RB", "down": "X" if thumb else "LB",
			"ign": "Y" if thumb else "X", "cam": "LB" if thumb else "Y",
			"hb": "RB" if thumb else "B", "clutch": "LT", "gas": "RT",
		}
	return {"up": "E", "down": "Q", "ign": "I", "cam": "C", "hb": "Space", "clutch": "Shift", "gas": "W"}


func _paint_idx(ci: int) -> int:
	var c: Dictionary = main.cars[clampi(ci, 0, main.cars.size() - 1)]
	var paints: Array = c.get("paints", [])
	if paints.is_empty():
		return 0
	var pd = main.settings.get("paint", {})
	var idx := 0
	if pd is Dictionary:
		idx = int(pd.get(String(c["id"]), 0))
	return clampi(idx, 0, paints.size() - 1)


func _paint_name_for(ci: int) -> String:
	var c: Dictionary = main.cars[clampi(ci, 0, main.cars.size() - 1)]
	var paints: Array = c.get("paints", [])
	if paints.is_empty():
		return ""
	return String(paints[_paint_idx(ci)][0])


func _clean_pad_name(nm: String) -> String:
	var t := nm.strip_edges()
	if t == "" or t.to_lower().begins_with("no controller"):
		return "Xbox-compatible controller"
	return t


# ------------------------------------------------------------------ row models

func _row_model(it: String, pad: bool) -> Dictionary:
	var s: Dictionary = main.settings
	match it:
		"test":
			return {"label": "City driving test    /    Best %d" % int(s["best_test"]), "kind": "action"}
		"resume":
			return {"label": "Free roam" if first or main.road_test.active else "Resume driving", "kind": "action", "hot": first}
		"car":
			return {"label": "Vehicle", "value": String(main.cars[car_sel]["name"]), "kind": "cycle"}
		"paint":
			return {"label": "Paint", "value": _paint_name_for(car_sel), "kind": "cycle"}
		"load":
			var idx := 0
			for i in LOAD_VALUES.size():
				if absf(float(s["load"]) - LOAD_VALUES[i]) < 0.03:
					idx = i
			return {"label": "Load", "value": LOAD_SHORT[idx], "kind": "cycle"}
		"ac":
			var on := bool(s.get("ac", true))
			return {"label": "Air conditioning", "kind": "toggle", "value": "ON" if on else "OFF", "on": on}
		"time":
			var tn: Array = Atmosphere.TIME_NAMES
			return {"label": "Time of day", "value": String(tn[int(s["time"]) % tn.size()]), "kind": "cycle"}
		"weather":
			var wn: Array = Atmosphere.WEATHER_NAMES
			return {"label": "Weather", "value": String(wn[int(s["weather"]) % wn.size()]), "kind": "cycle"}
		"pacing":
			return {"label": "Frame pacing", "value": main.PACING_NAMES[int(s[it])], "kind": "cycle"}
		"gfx":
			var qn: Array = Atmosphere.QUALITY_NAMES
			return {"label": "Graphics preset", "value": String(qn[int(s["gfx"]) % qn.size()]), "kind": "cycle"}
		"layout":
			var ln: Array = LAYOUT_SHORT
			return {"label": "Controller layout", "value": String(ln[int(s["layout"]) % ln.size()]), "kind": "cycle"}
		"clutch":
			var on := bool(s["need_clutch"])
			return {"label": "Clutch shifting", "kind": "toggle", "value": "ON · realistic" if on else "OFF · free shifts", "on": on}
		"launch_assist":
			var on := bool(s["launch_assist"])
			return {"label": "Launch assist", "kind": "toggle", "value": "Assisted" if on else "Manual", "on": on}
		"bite":
			var on := bool(s["bite_marker"])
			return {"label": "Bite marker", "kind": "toggle", "value": "ON" if on else "OFF", "on": on}
		"rumble":
			return {"label": "Vibration", "value": "%d%%" % roundi(float(s["rumble"]) * 100.0), "kind": "cycle"}
		"steer":
			return {"label": "Steering sensitivity", "value": "%d%%" % roundi(float(s["steer"]) * 100.0), "kind": "cycle"}
		"units":
			return {"label": "Speed units", "kind": "toggle", "value": "mph" if bool(s["mph"]) else "km/h", "on": true}
		"camera":
			return {"label": "Camera", "value": String(CAM_NAMES[int(s["cam"]) % CAM_NAMES.size()]), "kind": "cycle"}
		"seat":
			return {"label": "Driver seat", "value": String(SEAT_NAMES[int(s.get("seat", 2)) % SEAT_NAMES.size()]), "kind": "cycle"}
		"fov":
			return {"label": "Cockpit FOV", "value": String(FOV_SHORT[int(s.get("fov", 2)) % FOV_SHORT.size()]), "kind": "cycle"}
		"hud":
			return {"label": "HUD mode", "value": String(HUD_NAMES[int(s.get("hud", 0)) % HUD_NAMES.size()]), "kind": "cycle"}
		"reset":
			return {"label": "Reset car to nearest road", "kind": "action"}
		"help":
			return {"label": "Controls & driving tips", "kind": "action"}
		"quit":
			return {"label": "Save and quit game", "kind": "action"}
	return {"label": it, "kind": "action"}


## One-line descriptor for the highlighted row (shown under the list).
func _desc(it: String, pad: bool) -> String:
	var s: Dictionary = main.settings
	var g := _glyphs(pad)
	match it:
		"test":
			return "Manual launch, shift to third and stop in the teal box. 70 points to pass."
		"resume":
			if first:
				if pad:
					return "Enter the road — hold LT, tap %s to start, %s for 1st." % [g["ign"], g["up"]]
				return "Enter the road — hold Shift, tap I to start, E for 1st."
			return "Close the garage and get back behind the wheel."
		"car":
			return "Pick from 8 Indian vehicles — the 3D preview updates live."
		"paint":
			return "Factory shades — click a paint chip on the card, or cycle here."
		"load":
			return "Payload weight — heavier loads blunt acceleration and braking."
		"ac":
			return "Air conditioning adds engine load and can dip idle rpm."
		"time":
			return "Live 24-minute day cycle, or fixed Morning to Night."
		"weather":
			return "Clear to monsoon — rain and fog cut grip and visibility."
		"pacing":
			return "Enable G-SYNC or FreeSync in your driver. Limit: %s." % (str(Engine.max_fps) + " FPS" if Engine.max_fps else "no game cap")
		"gfx":
			var qn: Array = Atmosphere.QUALITY_NAMES
			match String(qn[int(s["gfx"]) % qn.size()]):
				"Ultra":
					return "Native 1080p · TAA · 4-split shadows · volumetric fog."
				"High":
					return "Native 1080p · TAA · 2-split shadows · lighter load."
				"Performance":
					return "FSR 2.2 Quality upscaling — fastest frame times."
			return "Quality preset for lighting, shadows and upscaling."
		"layout":
			var lay: int = int(s["layout"]) % 2
			if pad:
				return "%s: %s" % [LAYOUT_SHORT[lay], LAYOUT_SHIFT_BRIEF[lay]]
			return "For a pad: %s — %s." % [LAYOUT_SHORT[lay], LAYOUT_SHIFT_BRIEF[lay]]
		"clutch":
			if pad:
				return "ON: hold LT to shift. OFF: shift freely without the clutch."
			return "ON: hold Shift to shift. OFF: shift freely without the clutch."
		"launch_assist":
			return "Assisted adds launch torque; Manual is pure clutch control."
		"bite":
			return "Marks the clutch bite zone on the HUD and monitor clutch bars."
		"rumble":
			return "Controller vibration strength — bite, slip, lug and ABS feel."
		"steer":
			return "Steering sensitivity — faster or slower front-wheel response."
		"units":
			return "Speed and distance readout in km/h or mph."
		"camera":
			if pad:
				return "Default driving camera — %s cycles views while driving." % g["cam"]
			return "Default driving camera — C cycles views while driving."
		"seat":
			return "Driver seat height and reach for cockpit and close views."
		"fov":
			return "Cockpit camera field of view — wider shows more of the cabin."
		"hud":
			return "Full cluster, minimal, or hidden for clean screenshots."
		"reset":
			return "Teleport the car to the nearest road, in neutral."
		"help":
			if pad:
				return "All controller bindings, pulling-away steps and pro driving tips."
			return "All keyboard bindings, pulling-away steps and pro driving tips."
		"quit":
			return "Save settings, odometer and paint, then exit the game."
	return ""


# ------------------------------------------------------------------ drawing helpers

func _round(rect: Rect2, col: Color, radius: float = 8.0, border: Color = Color(0, 0, 0, 0), bw: int = 0, shadow: int = 0) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var key := "%s|%.1f|%s|%d|%d" % [col.to_html(true), radius, border.to_html(true), bw, shadow]
	var sb: StyleBoxFlat = _style_cache.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = col
		sb.corner_radius_top_left = int(round(radius))
		sb.corner_radius_top_right = int(round(radius))
		sb.corner_radius_bottom_left = int(round(radius))
		sb.corner_radius_bottom_right = int(round(radius))
		sb.anti_aliasing = true
		if border.a > 0.0 and bw > 0:
			sb.border_width_left = bw
			sb.border_width_top = bw
			sb.border_width_right = bw
			sb.border_width_bottom = bw
			sb.border_color = border
		if shadow > 0:
			sb.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
			sb.shadow_size = shadow
			sb.shadow_offset = Vector2(0, 4)
		_style_cache[key] = sb
	draw_style_box(sb, rect)


func _panel(rect: Rect2, col: Color = C_PANEL, radius: float = 16.0, border: Color = C_BORDER, bw: int = 1, shadow: int = 12) -> void:
	_round(rect, col, radius, border, bw, shadow)


func _t(t: String, pos: Vector2, sz: int, col: Color, w: float = 900.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, outline: int = 0) -> void:
	if outline > 0:
		draw_string_outline(font, pos, t, align, w, sz, outline, Color(0.0, 0.0, 0.0, col.a * 0.6))
	draw_string(font, pos, t, align, w, sz, col)


func _tb(t: String, pos: Vector2, sz: int, col: Color, w: float = 900.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font_b, pos, t, align, w, sz, col)


func _tw(t: String, pos: Vector2, sz: int, col: Color, w: float = 1400.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(font_w, pos, t, align, w, sz, col)


func _sw(t: String, sz: int, f: Font = null) -> float:
	var ff: Font = f if f != null else font
	return ff.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


func _fit(t: String, max_w: float, sz: int, f: Font = null) -> String:
	var ff: Font = f if f != null else font
	if ff.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= max_w:
		return t
	var out := t
	while out.length() > 1 and ff.get_string_size(out + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > max_w:
		out = out.substr(0, out.length() - 1)
	return out.strip_edges() + "…"


func _wrap(text: String, max_w: float, sz: int) -> Array:
	var words := text.split(" ", false)
	var lines: Array = []
	var cur := ""
	for wd in words:
		var cand: String = wd if cur == "" else cur + " " + wd
		if cur == "" or _sw(cand, sz) <= max_w:
			cur = cand
		else:
			lines.append(cur)
			cur = wd
	if cur != "":
		lines.append(cur)
	return lines


## Key glyph chip; returns drawn width. base_y is the text baseline.
func _chip(x: float, base_y: float, label: String, sz: int = 10, h: float = 17.0) -> float:
	var tw := _sw(label, sz, font_b)
	var cw := tw + 12.0
	var cy := base_y - float(sz) * 0.34
	_round(Rect2(x, cy - h * 0.5, cw, h), Color(1, 1, 1, 0.09), 5.0, Color(1, 1, 1, 0.17), 1)
	_tb(label, Vector2(x + 6.0, base_y), sz, Color(0.95, 0.97, 1.0, 0.92))
	return cw


## "[chip] text  [chip] text ..." hint row; returns the x cursor after the last pair.
func _hint_seq(x: float, base_y: float, pairs: Array, fs: int = 11) -> float:
	for pair in pairs:
		x += _chip(x, base_y, String(pair[0]), 10, 17.0) + 6.0
		_t(String(pair[1]), Vector2(x, base_y), fs, Color(0.84, 0.90, 0.98, 0.72))
		x += _sw(String(pair[1]), fs) + 13.0
	return x


## Flow of ["k", label] key chips and ["t", text] runs with auto-wrap.
func _flow(x: float, base_y: float, x_right: float, segs: Array, line_h: float = 18.5, tsz: int = 11) -> float:
	var cx := x
	var by := base_y
	var first_seg := true
	for seg in segs:
		var kind := String(seg[0])
		var txt := String(seg[1])
		var sw := 0.0
		var gap_after := 12.0
		if kind == "k":
			sw = _sw(txt, 10, font_b) + 12.0
			gap_after = 5.0
		else:
			sw = _sw(txt, tsz)
		if not first_seg and cx + sw > x_right + 0.5:
			cx = x
			by += line_h
		if kind == "k":
			_chip(cx, by, txt, 10, 17.0)
		else:
			_t(txt, Vector2(cx, by), tsz, Color(0.85, 0.91, 0.98, 0.76))
		cx += sw + gap_after
		first_seg = false
	return by


func _set_cursor(hand: bool) -> void:
	if hand == _cursor_hand:
		return
	_cursor_hand = hand
	if DisplayServer.get_name() != "headless":
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)


# ------------------------------------------------------------------ mouse

func _process(_d: float) -> void:
	if not visible:
		if _cursor_hand:
			_set_cursor(false)
		_mouse_down = false
		return
	var s: float = maxf(size.y / 900.0, 0.01)
	var mp := get_viewport().get_mouse_position()
	var down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if down:
		if not _mouse_down:
			_mouse_down = true
			_press_mouse = mp
			_last_mouse = mp
			_drag_dist = 0.0
		else:
			var d := mp - _last_mouse
			_drag_dist = maxf(_drag_dist, mp.distance_to(_press_mouse))
			if _drag_dist > 6.0:
				main._menu_user_orbit += d.x * 0.008
			_last_mouse = mp
	elif _mouse_down:
		_mouse_down = false
		if _drag_dist <= 6.0:
			_on_click(mp / s)
		_last_mouse = mp
	_hover = mp / s
	_update_hover()
	queue_redraw()


func _update_hover() -> void:
	_hover_row = -1
	var hand := false
	if show_help:
		if _help_close.has_area() and _help_close.has_point(_hover):
			hand = true
	else:
		for hit in _paint_hits:
			if (hit[0] as Rect2).has_point(_hover):
				hand = true
				break
		if not hand:
			for i in _row_rects.size():
				var r: Rect2 = _row_rects[i]
				if r.has_area() and r.has_point(_hover):
					_hover_row = i
					hand = true
					break
	_set_cursor(hand)


func _on_click(p: Vector2) -> void:
	if show_help:
		if _help_close.has_area() and _help_close.has_point(p):
			show_help = false
		return
	for hit in _paint_hits:
		if (hit[0] as Rect2).has_point(p):
			_pick_paint(int(hit[1]))
			return
	for i in items.size():
		if i >= _row_rects.size():
			break
		var r: Rect2 = _row_rects[i]
		if not r.has_area() or not r.has_point(p):
			continue
		var on_r: bool = _row_chev_r.size() > i and (_row_chev_r[i] as Rect2).has_area() and (_row_chev_r[i] as Rect2).has_point(p)
		var on_l: bool = _row_chev_l.size() > i and (_row_chev_l[i] as Rect2).has_area() and (_row_chev_l[i] as Rect2).has_point(p)
		if sel != i:
			sel = i
			if on_r:
				_adjust(items[i], 1)
			elif on_l:
				_adjust(items[i], -1)
		elif on_r:
			_adjust(items[i], 1)
		elif on_l:
			_adjust(items[i], -1)
		else:
			_activate(i)
		return


func _pick_paint(idx: int) -> void:
	var c: Dictionary = main.cars[car_sel]
	var paints: Array = c.get("paints", [])
	if idx < 0 or idx >= paints.size():
		return
	if not (main.settings.get("paint") is Dictionary):
		main.settings["paint"] = {}
	var id := String(c["id"])
	main.settings["paint"][id] = idx
	if main.car != null and String(main.car.spec["id"]) == id:
		main._apply_paint()


# ------------------------------------------------------------------ main draw

func _draw() -> void:
	if main == null or main.car == null:
		return
	var s: float = maxf(size.y / 900.0, 0.01)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	var W: float = size.x / s
	var inp: InputMgr = main.inp
	var pad: bool = inp != null and int(inp.device) >= 0
	# Light edge vignette keeps the live 3D car in the centre gap bright.
	draw_texture_rect(_shade, Rect2(0, 0, W, 900), false, Color(1, 1, 1, 0.52))

	var lx := _lx
	var lw := _lw
	var top := M_TOP
	var bot := M_BOTTOM
	var lh := bot - top
	_panel(Rect2(lx, top, lw, lh), C_PANEL, 16.0, C_BORDER, 1, 14)
	_draw_header(lx, top, lw)
	if show_help:
		_draw_help(lx, top, lw, lh, pad, inp)
	else:
		_draw_list(lx, top, lw, lh, pad, inp)

	var rx := _cx
	var rw: float = W - rx - M_RIGHT
	if rw < 500.0:
		rw = 500.0
	if show_help:
		_draw_help_right(rx, top, rw, lh, pad, inp)
	else:
		_draw_right(rx, top, rw, lh, pad, inp)


func _draw_header(lx: float, top: float, lw: float) -> void:
	var tri := [C_SAFFRON, Color(0.95, 0.97, 0.99, 0.92), Color("1fbf7a")]
	for i in 3:
		_round(Rect2(lx + 24.0 + float(i) * 38.0, top + 18.0, 32.0, 4.0), tri[i], 2.0)
	var tag := "CONTROLS & TIPS" if show_help else "PEAK EDITION"
	var tw := _sw(tag, 10, font_w)
	var pw := tw + 22.0
	var pr := Rect2(lx + lw - 24.0 - pw, top + 11.0, pw, 19.0)
	_round(pr, Color(C_SAFFRON.r, C_SAFFRON.g, C_SAFFRON.b, 0.13), 9.5, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.52), 1)
	_tw(tag, Vector2(pr.position.x + 11.0, pr.position.y + 13.5), 10, Color(1.0, 0.80, 0.48, 0.95))
	_tb("INDIAN DRIVING SIMULATOR", Vector2(lx + 24.0, top + 58.0), 27, C_SAFFRON)
	_t("FREE ROAM  ·  KEEP LEFT  ·  MANUAL TRANSMISSION  ·  RIGHT-HAND DRIVE", Vector2(lx + 25.0, top + 80.0), 11, Color(0.84, 0.90, 0.98, 0.60))
	draw_line(Vector2(lx + 24.0, top + 94.0), Vector2(lx + lw - 24.0, top + 94.0), Color(1, 1, 1, 0.08), 1.0)


# ------------------------------------------------------------------ left list

func _draw_list(lx: float, top: float, lw: float, lh: float, pad: bool, inp: InputMgr) -> void:
	_help_close = Rect2()
	_paint_hits.clear()
	_row_rects.resize(items.size())
	_row_chev_l.resize(items.size())
	_row_chev_r.resize(items.size())
	for i in items.size():
		_row_rects[i] = Rect2()
		_row_chev_l[i] = Rect2()
		_row_chev_r[i] = Rect2()
	var y := top + 110.0
	var row_h := 23.4
	for gi in GROUPS.size():
		if gi > 0:
			y += 5.0
		var gname := String(GROUPS[gi]["name"])
		_tw(gname, Vector2(lx + 30.0, y + 12.5), 10, Color(0.62, 0.74, 0.90, 0.56))
		var gw := _sw(gname, 10, font_w)
		draw_line(Vector2(lx + 30.0 + gw + 10.0, y + 8.5), Vector2(lx + lw - 26.0, y + 8.5), Color(1, 1, 1, 0.055), 1.0)
		y += 20.0
		for key in GROUPS[gi]["items"]:
			var i := items.find(String(key))
			var rect := Rect2(lx + 14.0, y, lw - 28.0, row_h)
			_row_rects[i] = rect
			var on := i == sel
			var hov := i == _hover_row and not on
			if on:
				_round(rect, Color(C_SAFFRON.r, C_SAFFRON.g, C_SAFFRON.b, 0.20), 7.0, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.52), 1)
				_round(Rect2(lx + 16.0, y + 3.0, 3.5, row_h - 6.0), C_AMBER, 1.75)
			elif hov:
				_round(rect, Color(1, 1, 1, 0.055), 7.0)
			_draw_row(i, rect, lx, lw, on, pad, inp)
			y += row_h
	# Descriptor for the highlighted row.
	var dy := top + lh - 72.0
	_round(Rect2(lx + 16.0, dy, lw - 32.0, 28.0), Color(1, 1, 1, 0.05), 8.0, C_BORDER_SOFT, 1)
	draw_circle(Vector2(lx + 28.0, dy + 14.0), 3.0, C_AMBER, true, -1.0, true)
	_t(_desc(items[sel], pad), Vector2(lx + 40.0, dy + 18.5), 12, Color(0.88, 0.93, 1.0, 0.84))
	_draw_nav_hints(lx, lw, top + lh - 18.0, pad, false)


func _draw_row(i: int, rect: Rect2, lx: float, lw: float, on: bool, pad: bool, inp: InputMgr) -> void:
	var it: String = items[i]
	var m: Dictionary = _row_model(it, pad)
	var base_y := rect.position.y + 17.8
	var xl := lx + 32.0
	var xr := lx + lw - 26.0
	var kind := String(m.get("kind", "action"))
	var hot := bool(m.get("hot", false))
	var label := String(m.get("label", it))
	if kind == "action":
		if it == "resume" and first:
			_tb(label, Vector2(xl, base_y + 0.5), 15, Color(1.0, 0.80, 0.44) if on else Color(1.0, 0.76, 0.42, 0.94))
		else:
			if on:
				_tb(label, Vector2(xl, base_y), 14, Color.WHITE)
			else:
				_t(label, Vector2(xl, base_y), 14, Color(0.87, 0.92, 0.99, 0.80))
		# subtle affordance chevron on action rows
		_tb("›", Vector2(xr - 7.0, base_y), 15, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.9) if on else Color(1, 1, 1, 0.30))
		return
	if on:
		_tb(label, Vector2(xl, base_y), 14, Color.WHITE)
	else:
		_t(label, Vector2(xl, base_y), 14, Color(0.86, 0.91, 0.99, 0.80))
	var value := String(m.get("value", ""))
	if kind == "toggle":
		var vw := _sw(value, 11, font_b)
		var pw := vw + 20.0
		var pr := Rect2(xr - pw, rect.position.y + 3.6, pw, 19.0)
		var is_on := bool(m.get("on", false))
		if is_on:
			_round(pr, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.17), 9.5, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.50 if on else 0.34), 1)
			_tb(value, Vector2(pr.position.x + 10.0, base_y), 11, Color(1.0, 0.84, 0.56, 0.96))
		else:
			_round(pr, Color(1, 1, 1, 0.05), 9.5, Color(1, 1, 1, 0.14), 1)
			_tb(value, Vector2(pr.position.x + 10.0, base_y), 11, Color(0.82, 0.88, 0.96, 0.62))
		return
	# Cyclable value: < value >
	var chev := 9.0
	var vw := _sw(value, 14)
	var x_r := xr - 6.0
	var x_val := x_r - vw
	var x_l := x_val - chev - 6.0
	var ccol := Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.95) if on else Color(1, 1, 1, 0.36)
	_tb("‹", Vector2(x_l, base_y - 1.0), 15, ccol)
	_tb("›", Vector2(x_r - chev + 2.0, base_y - 1.0), 15, ccol)
	if on:
		_tb(value, Vector2(x_val, base_y), 14, Color(1.0, 0.90, 0.70))
	else:
		_t(value, Vector2(x_val, base_y), 14, Color(0.94, 0.97, 1.0, 0.84))
	_row_chev_l[i] = Rect2(x_l - 6.0, rect.position.y + 1.5, 24.0, rect.size.y - 3.0)
	_row_chev_r[i] = Rect2(x_r - 12.0, rect.position.y + 1.5, 26.0, rect.size.y - 3.0)


func _draw_nav_hints(lx: float, lw: float, base_y: float, pad: bool, help_mode: bool) -> void:
	var pairs: Array
	if help_mode:
		if pad:
			pairs = [["A", "Close help"], ["B", "Back"], ["Start", "Close"]]
		else:
			pairs = [["Enter", "Close"], ["Space", "Close"], ["Backspace", "Back"], ["Esc", "Close"]]
	else:
		if pad:
			pairs = [["D-pad / Stick", "Navigate"], ["A", "Select"], ["B", "Back"]]
		else:
			pairs = [["WASD / Arrows", "Navigate"], ["Enter", "Select"], ["Backspace", "Back"]]
		if not first:
			pairs.append(["Start" if pad else "Esc", "Close"])
	_hint_seq(lx + 26.0, base_y, pairs, 11)


# ------------------------------------------------------------------ right column (normal)

func _draw_right(rx: float, top: float, rw: float, _height: float, pad: bool, inp: InputMgr) -> void:
	_draw_card(rx, top, rw)
	var my := top + CARD_H + PANEL_GAP
	var mh := _draw_monitor(rx, my, rw, pad, inp)
	var cy := my + mh + PANEL_GAP
	_draw_coach(rx, cy, rw, M_BOTTOM - cy, pad, inp)


func _draw_card(rx: float, cy: float, rw: float) -> void:
	var c: Dictionary = main.cars[car_sel]
	_panel(Rect2(rx, cy, rw, CARD_H), C_PANEL, 16.0, C_BORDER, 1, 12)
	var x := rx + 20.0
	var w := rw - 40.0
	var xr := rx + rw - 20.0
	var paints: Array = c.get("paints", [])
	var pidx := _paint_idx(car_sel)
	var accent: Color = c["color"]
	if not paints.is_empty():
		accent = paints[clampi(pidx, 0, paints.size() - 1)][1]

	# Accent bar in the selected paint colour.
	_round(Rect2(x, cy + 18.0, 5.0, 58.0), accent, 2.5)
	_round(Rect2(x + 1.25, cy + 20.0, 2.5, 54.0), Color(1, 1, 1, 0.16), 1.25)

	# Brand + segment pill.
	_tw(_fit(String(c["brand"]).to_upper(), w - 170.0, 10, font_w), Vector2(x + 17.0, cy + 30.0), 10, Color(1.0, 0.73, 0.40, 0.95))
	var seg := String(c["segment"]).to_upper()
	var sw := _sw(seg, 9, font_w) + 20.0
	_round(Rect2(xr - sw, cy + 17.0, sw, 19.0), Color(1, 1, 1, 0.055), 9.5, Color(1, 1, 1, 0.14), 1)
	_tw(seg, Vector2(xr - sw + 10.0, cy + 30.5), 9, Color(0.84, 0.90, 0.98, 0.74))

	# Name, 4x4 chip, price.
	_tb(String(c["name"]), Vector2(x + 17.0, cy + 62.0), 26, Color.WHITE)
	var nw := _sw(String(c["name"]), 26, font_b)
	if c.has("fourwd"):
		var bx := x + 17.0 + nw + 12.0
		_round(Rect2(bx, cy + 40.0, 42.0, 20.0), Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.18), 5.0, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.72), 1)
		_tb("4x4", Vector2(bx, cy + 54.5), 11, Color(1.0, 0.84, 0.55), 42.0, HORIZONTAL_ALIGNMENT_CENTER)
	_tb(String(c["price"]), Vector2(x, cy + 62.0), 14, Color(1.0, 0.77, 0.43), w, HORIZONTAL_ALIGNMENT_RIGHT)

	# Blurb (up to 3 lines).
	draw_multiline_string(font, Vector2(x, cy + 84.0), String(c["blurb"]), HORIZONTAL_ALIGNMENT_LEFT, w, 13, 3, Color(0.86, 0.92, 1.0, 0.84))

	# Peak figures from the torque curve.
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

	# Stat tiles.
	var ty := cy + 142.0
	var tw := (w - 24.0) / 4.0
	var tiles := [
		["POWER", "%d hp" % roundi(peak_kw * 1.341)],
		["TORQUE", "%d Nm" % roundi(peak_nm)],
		["GEARBOX", "%d-spd manual" % (c["gears"] as Array).size()],
		["DRIVE", "RWD 4x4" if c.has("fourwd") else String(c["drive"])],
	]
	for i in 4:
		var tr := Rect2(x + float(i) * (tw + 8.0), ty, tw, 46.0)
		_round(tr, C_INNER, 8.0, C_BORDER_SOFT, 1)
		_tw(String(tiles[i][0]), Vector2(tr.position.x + 11.0, tr.position.y + 16.0), 9, Color(0.72, 0.82, 0.96, 0.58))
		var vcol := Color.WHITE
		if i == 3 and c.has("fourwd"):
			vcol = Color(1.0, 0.84, 0.55)
		_tb(String(tiles[i][1]), Vector2(tr.position.x + 11.0, tr.position.y + 35.5), 14, vcol)

	# Engineering detail rows.
	var fourwd_txt := String(c["drive"])
	if c.has("fourwd"):
		var fw: Dictionary = c["fourwd"]
		var modes: Array = fw.get("modes", ["2H", "4H", "4L"])
		fourwd_txt = "%s 4x4 · %s · %.2f:1 low" % [String(c["drive"]), "/".join(modes), float(fw.get("low", 1.0))]
	var b: float = float(c.get("bite", 0.5))
	var bwid: float = float(c.get("bite_width", 0.4))
	var where := "Mid-pedal" if b >= 0.42 and b <= 0.6 else ("Low-pedal" if b < 0.42 else "High-pedal")
	var feel := "progressive" if bwid >= 0.26 else ("progressive" if bwid >= 0.17 else ("narrow & sporty" if bwid >= 0.1 else "on/off racing"))
	var zone := "%s %d–%d%%" % [("LT" if _is_pad() else "pedal"), roundi((b - bwid * 0.5) * 100.0), roundi((b + bwid * 0.5) * 100.0)]
	var details := [
		["ENGINE", "%d-cyl · %d cc · %s" % [int(c["cyl"]), int(c.get("displacement_cc", 0)), String(c.get("aspiration", "Petrol")).to_lower()]],
		["OUTPUT", "%d kW (%d hp) @ %d rpm · %d Nm @ %d rpm" % [roundi(peak_kw), roundi(peak_kw * 1.341), roundi(peak_kw_rpm), roundi(peak_nm), roundi(peak_nm_rpm)]],
		["GEARBOX", "%d-speed manual · %s" % [(c["gears"] as Array).size(), fourwd_txt]],
		["CLUTCH", "%s bite · %s · %s" % [where, feel, zone]],
		["CHASSIS", "%d kg · %d mm wheelbase · %d mm clearance" % [roundi(float(c["mass"])), roundi(float(c["wheelbase"]) * 1000.0), roundi(float(c.get("ground_clearance", 0.16)) * 1000.0)]],
		["TYRES", "%s · tank %d L · redline %d rpm" % [String(c.get("tyre_size", "185/65 R15")), int(c.get("tank", 40)), int(c["redline"])]],
	]
	var ddy := cy + 204.5
	for i in details.size():
		_tw(String(details[i][0]), Vector2(x + 2.0, ddy), 9, Color(0.72, 0.82, 0.96, 0.55))
		_t(String(details[i][1]), Vector2(x + 68.0, ddy), 12, Color(0.88, 0.93, 1.0, 0.90))
		ddy += 17.5

	# Torque / power graph.
	_graph(Rect2(x, cy + 312.0, w, 74.0), c)

	# Paint chips (click to apply).
	_paint_hits.clear()
	var py := cy + 407.0
	_paint_panel = Rect2(rx, cy, rw, CARD_H)
	for i in paints.size():
		var px := x + 15.0 + float(i) * 28.0
		draw_circle(Vector2(px, py), 10.0, paints[i][1], true, -1.0, true)
		draw_arc(Vector2(px, py), 10.0, 0.0, TAU, 24, Color(1, 1, 1, 0.24), 1.0, true)
		if i == pidx:
			draw_arc(Vector2(px, py), 13.2, 0.0, TAU, 28, Color.WHITE, 2.0, true)
		_paint_hits.append([Rect2(px - 13.0, py - 14.0, 26.0, 28.0), i])
	_tb(_paint_name_for(car_sel), Vector2(x + 15.0 + float(paints.size()) * 28.0 + 8.0, py + 5.0), 13, Color.WHITE)
	var insp := "Inspired by %s · original design" % String(c.get("model_ref", ""))
	_t(insp, Vector2(x, py + 4.0), 10, Color(1, 1, 1, 0.42), w, HORIZONTAL_ALIGNMENT_RIGHT)


func _graph(rect: Rect2, c: Dictionary) -> void:
	_round(rect, Color(0.018, 0.032, 0.056, 0.72), 8.0, Color(1, 1, 1, 0.07), 1)
	var plot := Rect2(rect.position.x + 10.0, rect.position.y + 24.0, rect.size.x - 20.0, rect.size.y - 34.0)
	for i in 3:
		var gy := plot.position.y + plot.size.y * float(i + 1) / 4.0
		draw_line(Vector2(plot.position.x, gy), Vector2(plot.position.x + plot.size.x, gy), Color(1, 1, 1, 0.05), 1.0)
	draw_line(Vector2(plot.position.x, plot.end.y), Vector2(plot.end.x, plot.end.y), Color(1, 1, 1, 0.13), 1.0)
	var redline: float = float(c["redline"])
	var max_rpm: float = redline + 800.0
	var pts: Array = c["torque"]
	var max_nm := 1.0
	var max_kw := 1.0
	for p in pts:
		max_nm = maxf(max_nm, float(p[1]))
		max_kw = maxf(max_kw, float(p[1]) * float(p[0]) / 9549.0)
	var poly := PackedVector2Array()
	var poly_kw := PackedVector2Array()
	var best_nm := Vector2.ZERO
	var best_kw := Vector2.ZERO
	var best_nm_v := -1.0
	var best_kw_v := -1.0
	for p in pts:
		var x: float = plot.position.x + clampf(float(p[0]) / max_rpm, 0.0, 1.0) * plot.size.x
		var y_nm: float = plot.end.y - float(p[1]) / max_nm * (plot.size.y - 2.0)
		var kw: float = float(p[1]) * float(p[0]) / 9549.0
		var y_kw: float = plot.end.y - kw / max_kw * (plot.size.y - 2.0)
		var p_nm := Vector2(x, y_nm)
		var p_kw := Vector2(x, y_kw)
		poly.append(p_nm)
		poly_kw.append(p_kw)
		if float(p[1]) > best_nm_v:
			best_nm_v = float(p[1])
			best_nm = p_nm
		if kw > best_kw_v:
			best_kw_v = kw
			best_kw = p_kw
	if poly.size() >= 2:
		var fa := PackedVector2Array(poly)
		fa.append(Vector2(poly[poly.size() - 1].x, plot.end.y))
		fa.append(Vector2(poly[0].x, plot.end.y))
		draw_colored_polygon(fa, Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, 0.11))
		var fb := PackedVector2Array(poly_kw)
		fb.append(Vector2(poly_kw[poly_kw.size() - 1].x, plot.end.y))
		fb.append(Vector2(poly_kw[0].x, plot.end.y))
		draw_colored_polygon(fb, Color(1.0, 0.71, 0.28, 0.085))
		draw_polyline(poly_kw, C_AMBER, 2.0, true)
		draw_polyline(poly, C_TEAL, 2.2, true)
		draw_circle(best_nm, 3.0, C_TEAL, true, -1.0, true)
		draw_circle(best_kw, 3.0, C_AMBER, true, -1.0, true)
	var rlx: float = plot.position.x + clampf(redline / max_rpm, 0.0, 1.0) * plot.size.x
	draw_dashed_line(Vector2(rlx, plot.position.y), Vector2(rlx, plot.end.y), Color(1.0, 0.5, 0.4, 0.40), 1.0, 3.0)
	# Legend.
	var ly := rect.position.y + 15.5
	draw_circle(Vector2(rect.position.x + 14.0, ly - 3.4), 3.2, C_TEAL, true, -1.0, true)
	_tw("TORQUE", Vector2(rect.position.x + 22.0, ly), 9, Color(C_TEAL.r, C_TEAL.g, C_TEAL.b, 0.95))
	var lx2 := rect.position.x + 22.0 + _sw("TORQUE", 9, font_w) + 13.0
	draw_circle(Vector2(lx2 + 3.2, ly - 3.4), 3.2, C_AMBER, true, -1.0, true)
	_tw("POWER", Vector2(lx2 + 11.0, ly), 9, Color(1.0, 0.76, 0.42, 0.95))
	_t("redline %d rpm" % roundi(redline), Vector2(rect.position.x, ly), 9, Color(0.82, 0.89, 0.98, 0.48), rect.size.x - 11.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_monitor(rx: float, my: float, rw: float, pad: bool, inp: InputMgr) -> float:
	var rows: Array
	var mh := 126.0
	if pad:
		rows = [
			["LT clutch", clampf(inp.clutch, 0.0, 1.0), C_BLUE, true],
			["RT throttle", clampf(inp.throttle, 0.0, 1.0), C_TEAL, false],
			["Steer", clampf(inp.steer, -1.0, 1.0), C_AMBER, false],
		]
	else:
		mh = 146.0
		rows = [
			["Throttle", clampf(inp.throttle, 0.0, 1.0), C_TEAL, false],
			["Brake", clampf(inp.brake, 0.0, 1.0), C_RED, false],
			["Clutch", clampf(inp.clutch, 0.0, 1.0), C_BLUE, true],
			["Steer", clampf(inp.steer, -1.0, 1.0), C_AMBER, false],
		]
	_panel(Rect2(rx, my, rw, mh), C_PANEL, 16.0, C_BORDER, 1, 12)
	var x := rx + 20.0
	var w := rw - 40.0
	var xr := rx + rw - 20.0
	var lay: int = int(main.settings.get("layout", 0)) % 2
	if pad:
		# Connected controller: live name, layout and three analog bars.
		var dot_c := Color(C_OK.r, C_OK.g, C_OK.b, 0.95)
		draw_circle(Vector2(x + 5.0, my + 20.0), 4.0, dot_c, true, -1.0, true)
		draw_arc(Vector2(x + 5.0, my + 20.0), 6.6, 0.0, TAU, 20, Color(C_OK.r, C_OK.g, C_OK.b, 0.32), 1.2, true)
		var nm := _fit(_clean_pad_name(inp.device_name), w - 230.0, 14, font_b)
		_tb(nm, Vector2(x + 18.0, my + 25.0), 14, Color.WHITE)
		var lt := "%s · %s" % [LAYOUT_SHORT[lay], LAYOUT_SHIFT_BRIEF[lay]]
		var lw := _sw(lt, 9, font_w) + 18.0
		_round(Rect2(xr - lw, my + 11.0, lw, 19.0), Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.13), 9.5, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.42), 1)
		_tw(lt, Vector2(xr - lw + 9.0, my + 24.5), 9, Color(1.0, 0.82, 0.54, 0.92))
		var g := _glyphs(true)
		var sub := "Xbox pad · %s / %s shift · %s handbrake · %s camera · %s ignition · Start menu" % [g["up"], g["down"], g["hb"], g["cam"], g["ign"]]
		_t(_fit(sub, w, 11), Vector2(x, my + 44.0), 11, Color(0.84, 0.90, 0.98, 0.62))
	else:
		# Keyboard mode: friendly status + live throttle / brake / clutch / steer bars.
		draw_circle(Vector2(x + 5.0, my + 20.0), 4.0, C_AMBER, true, -1.0, true)
		draw_arc(Vector2(x + 5.0, my + 20.0), 6.6, 0.0, TAU, 20, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.32), 1.2, true)
		var title := "No controller detected — Keyboard mode"
		_tb(_fit(title, w - 150.0, 14, font_b), Vector2(x + 18.0, my + 25.0), 14, Color(0.98, 0.93, 0.84))
		var kt := "KEYBOARD"
		var kw := _sw(kt, 9, font_w) + 18.0
		_round(Rect2(xr - kw, my + 11.0, kw, 19.0), Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.13), 9.5, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.42), 1)
		_tw(kt, Vector2(xr - kw + 9.0, my + 24.5), 9, Color(1.0, 0.82, 0.54, 0.92))
		_t("W/S throttle & brake · A/D or arrows steer · Shift clutch · E/Q shift", Vector2(x, my + 44.0), 11, Color(0.84, 0.90, 0.98, 0.62))
	# Shared bar rows.
	var car: Dictionary = main.cars[car_sel]
	var b: float = float(car.get("bite", 0.5))
	var bwid: float = float(car.get("bite_width", 0.4))
	var show_zone: bool = bool(main.settings.get("bite_marker", false))
	for k in rows.size():
		var row: Array = rows[k]
		var label := String(row[0])
		var val: float = float(row[1])
		var col: Color = row[2]
		var is_clutch: bool = bool(row[3])
		var cyb := my + 64.0 + float(k) * 21.0
		_t(label, Vector2(x, cyb + 4.0), 11, Color(0.84, 0.90, 0.98, 0.80))
		var bx := x + 86.0
		var bw := w - 86.0 - 62.0
		var by := cyb - 5.0
		_round(Rect2(bx, by, bw, 10.0), Color(1, 1, 1, 0.085), 5.0)
		if is_clutch and show_zone:
			var z0: float = clampf(b - bwid * 0.5, 0.0, 1.0)
			var z1: float = clampf(b + bwid * 0.5, 0.0, 1.0)
			draw_rect(Rect2(bx + bw * z0, by - 1.5, bw * (z1 - z0), 13.0), Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.20))
			draw_line(Vector2(bx + bw * z0, by - 2.5), Vector2(bx + bw * z0, by + 12.5), Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.75), 1.0)
			draw_line(Vector2(bx + bw * z1, by - 2.5), Vector2(bx + bw * z1, by + 12.5), Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.75), 1.0)
		var vtxt := ""
		if label == "Steer":
			var mid := bx + bw * 0.5
			draw_line(Vector2(mid, by - 1.5), Vector2(mid, by + 11.5), Color(1, 1, 1, 0.28), 1.0)
			if val > 0.015:
				_round(Rect2(mid, by, bw * 0.5 * val, 10.0), col, 5.0)
			elif val < -0.015:
				_round(Rect2(mid + bw * 0.5 * val, by, -bw * 0.5 * val, 10.0), col, 5.0)
			if absf(val) <= 0.02:
				vtxt = "Center"
			elif val < 0.0:
				vtxt = "Left %d%%" % roundi(absf(val) * 100.0)
			else:
				vtxt = "Right %d%%" % roundi(absf(val) * 100.0)
		else:
			var frac: float = clampf(val, 0.0, 1.0)
			if frac > 0.005:
				_round(Rect2(bx, by, maxf(bw * frac, 4.0), 10.0), col, 5.0)
			vtxt = "%d%%" % roundi(frac * 100.0)
		var vw := _sw(vtxt, 11, font_b)
		_tb(vtxt, Vector2(xr - vw, cyb + 4.0), 11, Color(0.95, 0.97, 1.0, 0.92))
	return mh


func _draw_coach(rx: float, y: float, rw: float, h: float, pad: bool, _inp: InputMgr) -> void:
	_panel(Rect2(rx, y, rw, h), C_PANEL, 16.0, C_BORDER, 1, 12)
	var x := rx + 20.0
	var w := rw - 40.0
	var xr := rx + rw - 20.0
	var g := _glyphs(pad)

	# Pulling-away steps for the active device.
	_tw("PULLING AWAY", Vector2(x, y + 23.0), 10, Color(1.0, 0.74, 0.42, 0.92))
	var note := "LT clutch · RT throttle · manual gearbox" if pad else "Shift clutch · W/S pedals · manual gearbox"
	_t(note, Vector2(x, y + 23.0), 10, Color(0.82, 0.89, 0.98, 0.48), w, HORIZONTAL_ALIGNMENT_RIGHT)
	var steps := _launch_steps(pad)
	var sx := x
	var sby := y + 45.0
	for i in steps.size():
		draw_circle(Vector2(sx + 8.5, sby - 3.6), 8.5, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.95), true, -1.0, true)
		_tb(str(i + 1), Vector2(sx, sby - 0.2), 10, Color(0.07, 0.10, 0.15), 17.0, HORIZONTAL_ALIGNMENT_CENTER)
		var st := String(steps[i])
		_tb(st, Vector2(sx + 21.0, sby), 11, Color(0.93, 0.96, 1.0, 0.92))
		sx += 21.0 + _sw(st, 11, font_b) + 12.0
	draw_line(Vector2(x, y + 59.0), Vector2(xr, y + 59.0), Color(1, 1, 1, 0.07), 1.0)

	# Speed-band chips (active gear highlighted).
	_tw("SPEED BANDS · km/h", Vector2(x, y + 79.0), 10, Color(1.0, 0.74, 0.42, 0.92))
	_t("HUD coach tracks your live gear", Vector2(x, y + 79.0), 10, Color(0.82, 0.89, 0.98, 0.48), w, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_band_chips(x, y + 86.0, w, 42.0, 7.0, 12, 12, car_sel)

	# Lug / stall warning.
	var wy := y + 147.0
	_draw_warn_icon(Vector2(x + 8.0, wy), 7.5)
	var down := String(g["down"])
	var warn := "Lugging: 4th below ~30 km/h shudders and stalls — shift down with %s." % down
	_t(_fit(warn, w - 22.0, 11), Vector2(x + 22.0, wy + 4.0), 11, Color(1.0, 0.81, 0.54, 0.95))
	draw_line(Vector2(x, y + 163.0), Vector2(xr, y + 163.0), Color(1, 1, 1, 0.07), 1.0)

	# Hold combos / quick keys for the active device.
	var fy := y + 184.0
	if pad:
		fy = _flow(x, fy, xr, [["k", "D-pad Up"], ["t", "Tap lights · hold 0.55 s = high beam"]], 18.5, 11)
		fy += 18.5
		fy = _flow(x, fy, xr, [["k", "D-pad Down"], ["t", "Tap neutral · hold 0.55 s = hazards"]], 18.5, 11)
		fy += 18.5
		_flow(x, fy, xr, [["k", "Back"], ["t", "Tap reset · hold 0.6 s = 2H/4H/4L"], ["k", "L3"], ["t", "Horn"], ["k", "R3"], ["t", "Look back"]], 18.5, 11)
	else:
		fy = _flow(x, fy, xr, [["k", "Space"], ["t", "Handbrake"], ["k", "N"], ["t", "Neutral"], ["k", "R"], ["t", "Reset to road"]], 18.5, 11)
		fy += 18.5
		fy = _flow(x, fy, xr, [["k", "G"], ["t", "4x4 2H/4H/4L"], ["k", "C"], ["t", "Camera"], ["k", "I"], ["t", "Engine start"], ["k", "M"], ["t", "Hazards"]], 18.5, 11)
		fy += 18.5
		_flow(x, fy, xr, [["k", "L"], ["t", "Lights"], ["k", "V"], ["t", "High beam"], ["k", "J/K"], ["t", "Indicators"], ["k", "B"], ["t", "Look back"], ["k", "H"], ["t", "Horn"], ["k", "Esc"], ["t", "Menu"]], 18.5, 11)


func _draw_warn_icon(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array([Vector2(c.x, c.y - r), Vector2(c.x + r, c.y + r * 0.82), Vector2(c.x - r, c.y + r * 0.82)])
	draw_colored_polygon(pts, Color(1.0, 0.64, 0.26, 0.95))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(1.0, 0.78, 0.45, 0.95), 1.0, true)
	_tb("!", Vector2(c.x, c.y + r * 0.62), 10, Color(0.08, 0.10, 0.14), 0.0, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_band_chips(x: float, y: float, w: float, h: float, gap: float, ord_sz: int, band_sz: int, ci: int) -> void:
	var c: Dictionary = main.cars[clampi(ci, 0, main.cars.size() - 1)]
	var n_gears: int = (c["gears"] as Array).size()
	var cw := (w - gap * 5.0) / 6.0
	var active_gear := 0
	if ci == int(main.settings.get("car", -1)) and main.car != null and main.car.dt != null:
		active_gear = int(main.car.dt.gear)
	for g in range(1, 7):
		var r := Rect2(x + float(g - 1) * (cw + gap), y, cw, h)
		var fitted := g <= n_gears
		var act := active_gear == g and fitted
		if act:
			_round(r, Color(C_SAFFRON.r, C_SAFFRON.g, C_SAFFRON.b, 0.26), 8.0, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.92), 1)
		else:
			_round(r, Color(1, 1, 1, 0.05 if fitted else 0.022), 8.0, Color(1, 1, 1, 0.08 if fitted else 0.035), 1)
		var ocol := Color(1.0, 0.87, 0.60, 1.0) if act else (Color(0.95, 0.97, 1.0, 0.86) if fitted else Color(0.80, 0.86, 0.95, 0.30))
		_tb(GEAR_ORD[g - 1], Vector2(r.position.x, y + float(ord_sz) + 5.0), ord_sz, ocol, cw, HORIZONTAL_ALIGNMENT_CENTER)
		if fitted:
			var bcol := Color.WHITE if act else Color(0.80, 0.88, 0.98, 0.68)
			_t(GEAR_BANDS[g - 1], Vector2(r.position.x, y + h - 8.0), band_sz, bcol, cw, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			_t("not fitted", Vector2(r.position.x, y + h - 8.0), 8, Color(0.80, 0.86, 0.95, 0.32), cw, HORIZONTAL_ALIGNMENT_CENTER)


func _launch_steps(pad: bool) -> Array:
	var g := _glyphs(pad)
	if pad:
		return ["Hold LT", "Tap %s for 1st" % g["up"], "RT about 35%", "Pause at 55% LT"]
	return ["Hold Shift", "Tap E for 1st", "Tap W", "Release Shift through bite"]


# ------------------------------------------------------------------ help (left)

func _help_groups(pad: bool) -> Array:
	if pad:
		var thumb: bool = int(main.settings.get("layout", 0)) == 0
		var up := "B" if thumb else "RB"
		var dn := "X" if thumb else "LB"
		var ign := "Y" if thumb else "X"
		var cam := "LB" if thumb else "Y"
		var hb := "RB" if thumb else "B"
		return [
			{"name": "DRIVING", "rows": [
				["LT", "Clutch (analog) — release steadily through the bite band"],
				["RT", "Throttle — try 35% while holding LT near 55%"],
				["Left stick", "Steer — progressive lock with speed"],
				["A / R-stick down", "Brake"],
				[hb, "Handbrake"],
			]},
			{"name": "GEARBOX & VIEW", "rows": [
				["%s / %s" % [up, dn], "Shift up / down — hold LT (or rev-match) to shift"],
				[ign, "Engine start / stop"],
				[cam, "Change camera"],
			]},
			{"name": "LIGHTS & SIGNALS", "rows": [
				["D-pad Up", "Lights — hold 0.55 s for high beam"],
				["D-pad Down", "Neutral — hold 0.55 s for hazards"],
				["D-pad Left / Right", "Indicators"],
			]},
			{"name": "VEHICLE & SYSTEM", "rows": [
				["Back / View", "Tap: reset to road · hold 0.6 s: 2H / 4H / 4L"],
				["Right stick / R3", "Look around / look back · L3: horn"],
				["Start", "Pause menu"],
			]},
		]
	return [
		{"name": "DRIVING", "rows": [
			["W / S", "Throttle / brake (or Up / Down arrow keys)"],
			["A / D", "Steer left / right (or Left / Right arrow keys)"],
			["Shift", "Clutch — hold to press, release slowly through bite"],
			["Space", "Handbrake"],
		]},
		{"name": "GEARBOX", "rows": [
			["E / Q", "Shift up / down — clutch in with Shift first"],
			["N", "Neutral"],
			["I", "Engine start / stop"],
			["G", "4WD cycle 2H / 4H / 4L (4x4 models)"],
		]},
		{"name": "LIGHTS & SIGNALS", "rows": [
			["L", "Headlights on / off"],
			["V", "High beam"],
			["J / K", "Indicators left / right"],
			["M", "Hazard lights"],
		]},
		{"name": "VIEW & SYSTEM", "rows": [
			["C", "Change camera"],
			["Z / X / B", "Look left / right · look back"],
			["H", "Horn"],
			["R", "Reset car to nearest road"],
			["F11", "Toggle fullscreen"],
			["Esc", "Pause menu"],
		]},
	]


func _draw_help(lx: float, top: float, lw: float, lh: float, pad: bool, _inp: InputMgr) -> void:
	_row_rects.clear()
	_row_chev_l.clear()
	_row_chev_r.clear()
	_paint_hits.clear()
	var x := lx + 26.0
	var w := lw - 52.0
	var y := top + 110.0
	var groups := _help_groups(pad)
	var g_h := 24.0 if pad else 22.0
	var r_h := 34.0 if pad else 27.2
	var label_w := 172.0
	for gi in groups.size():
		var grp: Dictionary = groups[gi]
		if gi > 0:
			y += 4.0
		var gname := String(grp["name"])
		_tw(gname, Vector2(x + 4.0, y + 12.5), 10, Color(0.64, 0.76, 0.92, 0.60))
		var gw := _sw(gname, 10, font_w)
		draw_line(Vector2(x + 4.0 + gw + 10.0, y + 8.5), Vector2(x + w - 4.0, y + 8.5), Color(1, 1, 1, 0.055), 1.0)
		y += g_h
		for row in grp["rows"]:
			var r: Array = row
			var base_y := y + r_h * 0.5 + 4.8
			_tb(String(r[0]), Vector2(x + 6.0, base_y), 13, Color(1.0, 0.74, 0.40, 0.96))
			_t(String(r[1]), Vector2(x + label_w, base_y), 13 if pad else 12, Color(0.90, 0.94, 1.0, 0.87))
			draw_line(Vector2(x + 4.0, y + r_h - 0.5), Vector2(x + w - 4.0, y + r_h - 0.5), Color(1, 1, 1, 0.032), 1.0)
			y += r_h

	# Active-layout / menu-navigation box anchored above the footer.
	var bh := 62.0
	var by := top + lh - 138.0
	_round(Rect2(x, by, w, bh), Color(1, 1, 1, 0.045), 10.0, C_BORDER_SOFT, 1)
	if pad:
		var lay: int = int(main.settings.get("layout", 0)) % 2
		_tw("ACTIVE LAYOUT · " + String(LAYOUT_SHORT[lay]).to_upper(), Vector2(x + 14.0, by + 18.0), 10, Color(1.0, 0.76, 0.42, 0.92))
		var g := _glyphs(true)
		_hint_seq(x + 14.0, by + 38.0, [[g["up"] + " / " + g["down"], "Shift up / down"], [g["hb"], "Handbrake"], [g["cam"], "Camera"], [g["ign"], "Ignition"]], 10)
		_t("Keyboard fallback: W / S pedals · A / D steer · Shift clutch · E / Q gears · Esc menu", Vector2(x + 14.0, by + 55.0), 9, Color(0.80, 0.87, 0.97, 0.46))
	else:
		_tw("MENU NAVIGATION · KEYBOARD MODE", Vector2(x + 14.0, by + 18.0), 10, Color(1.0, 0.76, 0.42, 0.92))
		_hint_seq(x + 14.0, by + 38.0, [["WASD / Arrows", "Navigate"], ["Enter / Space", "Select"], ["Backspace", "Back"], ["Esc", "Close"]], 10)
		_t("Connect an Xbox controller at any time — bindings and tips switch automatically.", Vector2(x + 14.0, by + 55.0), 9, Color(0.80, 0.87, 0.97, 0.46))

	# Footer hints + clickable close pill.
	var fby := top + lh - 18.0
	_draw_nav_hints(lx, lw, fby, pad, true)
	var br := Rect2(lx + lw - 24.0 - 106.0, top + lh - 42.0, 106.0, 25.0)
	_help_close = br
	_round(br, Color(C_SAFFRON.r, C_SAFFRON.g, C_SAFFRON.b, 0.18), 12.5, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.60), 1)
	_tb("Close help", Vector2(br.position.x, br.position.y + 17.0), 11, Color(1.0, 0.85, 0.60), br.size.x, HORIZONTAL_ALIGNMENT_CENTER)


# ------------------------------------------------------------------ help (right)

func _draw_help_right(rx: float, top: float, rw: float, height: float, pad: bool, _inp: InputMgr) -> void:
	_paint_hits.clear()
	_paint_panel = Rect2()
	_help_close = Rect2()
	var x := rx + 20.0
	var w := rw - 40.0
	var xr := rx + rw - 20.0
	var g := _glyphs(pad)

	# ---- panel A: pulling away + gear bands + lug warning
	var pa_h := 292.0
	_panel(Rect2(rx, top, rw, pa_h), C_PANEL, 16.0, C_BORDER, 1, 12)
	_tw("LEARN TO DRIVE · MANUAL CLUTCH", Vector2(x, top + 26.0), 10, Color(1.0, 0.74, 0.42, 0.92))
	var steps: Array
	if pad:
		steps = [["Hold LT", "clutch fully in"], ["Tap %s" % g["up"], "select 1st gear"], ["Ease RT", "to about 35%"], ["Release LT", "pause at bite until moving"]]
	else:
		steps = [["Hold Shift", "clutch fully in"], ["Tap E", "select 1st gear"], ["Tap W", "add some throttle"], ["Release Shift", "pedal eases out automatically"]]
	for i in steps.size():
		var srow: Array = steps[i]
		var ry := top + 52.0 + float(i) * 25.5
		draw_circle(Vector2(x + 10.0, ry - 0.5), 9.5, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.95), true, -1.0, true)
		_tb(str(i + 1), Vector2(x + 0.5, ry + 3.2), 11, Color(0.07, 0.10, 0.15), 19.0, HORIZONTAL_ALIGNMENT_CENTER)
		_tb(String(srow[0]), Vector2(x + 27.0, ry + 4.0), 13, Color.WHITE)
		var tw := _sw(String(srow[0]), 13, font_b)
		_t(String(srow[1]), Vector2(x + 27.0 + tw + 7.0, ry + 4.0), 12, Color(0.84, 0.90, 0.98, 0.72))
	draw_line(Vector2(x, top + 154.0), Vector2(xr, top + 154.0), Color(1, 1, 1, 0.07), 1.0)
	_tw("SPEED BANDS · km/h", Vector2(x, top + 176.0), 10, Color(1.0, 0.74, 0.42, 0.92))
	_t("The HUD coach tracks your gear", Vector2(x, top + 176.0), 10, Color(0.82, 0.89, 0.98, 0.48), w, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_band_chips(x, top + 186.0, w, 46.0, 7.0, 13, 13, car_sel)
	var wy := top + 256.0
	_draw_warn_icon(Vector2(x + 8.0, wy), 7.5)
	var warn := "Lugging: 4th below ~30 km/h shudders and stalls — shift down with %s." % String(g["down"])
	_t(_fit(warn, w - 22.0, 12), Vector2(x + 22.0, wy + 4.0), 12, Color(1.0, 0.81, 0.54, 0.95))

	# ---- panel B: tips
	var py := top + pa_h + PANEL_GAP
	var ph := top + height - py
	_panel(Rect2(rx, py, rw, ph), C_PANEL, 16.0, C_BORDER, 1, 12)
	var t_eyebrow := "DRIVING TIPS & HOLD COMBOS" if pad else "DRIVING TIPS · KEYBOARD MODE"
	_tw(t_eyebrow, Vector2(x, py + 28.0), 10, Color(1.0, 0.74, 0.42, 0.92))
	var tips: Array = _tips(pad)
	var cy := py + 56.0
	for tip in tips:
		var lines := _wrap(String(tip), w - 22.0, 13)
		draw_circle(Vector2(x + 5.0, cy - 4.2), 2.6, Color(C_AMBER.r, C_AMBER.g, C_AMBER.b, 0.92), true, -1.0, true)
		for ln in lines:
			_t(String(ln), Vector2(x + 18.0, cy), 13, Color(0.88, 0.93, 1.0, 0.87))
			cy += 19.5
		cy += 10.0


func _tips(pad: bool) -> Array:
	var g := _glyphs(pad)
	if pad:
		var up := String(g["up"])
		var dn := String(g["down"])
		var hb := String(g["hb"])
		var ign := String(g["ign"])
		var cam := String(g["cam"])
		return [
			"Pulling away: hold LT, tap %s for 1st, bring RT to about 35%%. Pause LT near 55%% until the car pulls, then release it smoothly through the bite zone." % up,
			"Never dump LT at idle — it stalls every car. Hold it just inside the bite for a beat if the launch feels slow.",
			"Lugging: 4th below ~30 km/h shudders and stalls. Shift down with %s before the revs fall — 2nd pulls from ~12 km/h, 3rd from ~20." % dn,
			"Diesels (Terra, Dune, Kalinga, Sahyadri) crawl strongly at idle. Small petrols need a few more revs and careful clutch feathering.",
			"Bump start: in gear and rolling, ease LT out with the revs matched. Clutchless shifts work when engine rpm matches the gear — watch the HUD hint.",
			"Steep hills: drop a gear, add light throttle and hold %s handbrake. On 4x4s hold Back 0.6 s to cycle 2H / 4H / 4L; 4L multiplies wheel torque." % hb,
			"D-pad Up: tap lights, hold 0.55 s high beam. D-pad Down: tap neutral, hold 0.55 s hazards. D-pad Left / Right: indicators. L3 horn, R3 look back.",
			"Tap %s to start or stop the engine; tap %s to cycle Chase, Far chase, Hood, Cockpit, Bumper, Rear and Cinematic cameras. Tap Back to reset to the road." % [ign, cam],
		]
	return [
		"Pulling away: hold Shift (clutch in), tap E for 1st, tap W, then release Shift. The keyboard eases the pedal out automatically.",
		"Never dump the clutch at idle — it stalls every car. Release Shift gently: quick outside the bite, slow through the middle.",
		"Lugging: 4th below ~30 km/h shudders and stalls. Shift down with Q before the revs fall — 2nd pulls from ~12 km/h, 3rd from ~20.",
		"Diesels (Terra, Dune, Kalinga, Sahyadri) crawl strongly at idle. Small petrols need a few more revs and careful clutch feathering.",
		"Bump start: in gear and rolling, release Shift with the revs matched. Clutchless shifts work when engine rpm matches the gear — watch the HUD hint.",
		"Steep hills: drop a gear, add light W and hold Space handbrake. On 4x4s tap G to cycle 2H / 4H / 4L; 4L multiplies wheel torque for climbs.",
		"Lights: L toggles headlights, V high beam. J / K indicators, M hazards, H horn, Z / X look, B look back, C camera, F11 fullscreen.",
		"Tap I to start or stop the engine. R resets the car to the nearest road, N selects neutral and Esc opens this menu. WASD / arrows + Enter + Backspace work in every menu.",
	]
