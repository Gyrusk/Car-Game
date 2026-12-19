class_name Hud
extends Control
## Modern driving-cluster HUD. All drawing is done in a 1600x900 reference
## space scaled to the viewport height so it looks crisp at any resolution.

const WARN_COL := Color("ff5935")
const AMBER := Color("ffb647")
const TEAL := Color("59f6d7")
const RED := Color("ff4b38")
const DIM := Color(0.86, 0.92, 1.0, 0.78)
const PANEL := Color("07121ee6")
const PANEL_LIGHT := Color("0d1d2ecc")
const OK := Color("5dff86")
const OFF_COL := Color(0.68, 0.78, 0.88, 0.72)

var main: Node
var msgs: Array = [] # [text, time_left, color]
var font: Font
var _mini: Array = []
var _frame_t := 0.0
var _redraw_acc := 0.0
var _style_cache := {}


func _ready() -> void:
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func message(t: String, c := Color.WHITE, dur := 2.8) -> void:
	for m in msgs:
		if m[0] == t:
			m[1] = dur
			m[2] = c
			return
	msgs.push_front([t, dur, c])
	if msgs.size() > 4:
		msgs.pop_back()
	queue_redraw()


func _process(delta: float) -> void:
	_frame_t += delta
	for m in msgs:
		m[1] -= delta
	msgs = msgs.filter(func(m): return m[1] > 0.0)
	# Redraw at 30 Hz: speed/needle motion stays smooth while cutting canvas CPU cost
	# to under half a millisecond on high-refresh frames.
	_redraw_acc += delta
	if _redraw_acc >= 0.033:
		_redraw_acc = fmod(_redraw_acc, 0.033)
		queue_redraw()


# ------------------------------------------------------------------ primitives

func _panel(rect: Rect2, col: Color = PANEL, accent: Color = Color(0, 0, 0, 0), radius: float = 8.0) -> void:
	var key: String = "%s|%s|%.0f" % [col.to_html(true), accent.to_html(true), radius]
	var sb: StyleBoxFlat = _style_cache.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = col
		sb.corner_radius_top_left = int(radius)
		sb.corner_radius_top_right = int(radius)
		sb.corner_radius_bottom_left = int(radius)
		sb.corner_radius_bottom_right = int(radius)
		if accent.a > 0.0:
			sb.border_width_left = 4
			sb.border_color = accent
		_style_cache[key] = sb
	draw_style_box(sb, rect)


## Rounded box with optional full border (cached; keep colors from a small set).
func _box(rect: Rect2, bg: Color, radius: float, border := Color(0, 0, 0, 0), bw := 0) -> void:
	var key: String = "box|%s|%s|%.0f|%d" % [bg.to_html(true), border.to_html(true), radius, bw]
	var sb: StyleBoxFlat = _style_cache.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = bg
		sb.corner_radius_top_left = int(radius)
		sb.corner_radius_top_right = int(radius)
		sb.corner_radius_bottom_left = int(radius)
		sb.corner_radius_bottom_right = int(radius)
		if bw > 0:
			sb.border_width_left = bw
			sb.border_width_right = bw
			sb.border_width_top = bw
			sb.border_width_bottom = bw
			sb.border_color = border
		_style_cache[key] = sb
	draw_style_box(sb, rect)


## True when a controller is actually connected. With no pad (inp.device < 0)
## the HUD shows keyboard key caps instead of controller glyphs.
func _pad() -> bool:
	return main != null and main.inp != null and int(main.inp.device) >= 0


## Input hint for an action: controller glyphs when a pad is connected (layout
## aware: B/X or RB/LB), keyboard keys when running on the no-pad fallback.
func _glyph(action: String) -> String:
	if not _pad():
		match action:
			"up": return "E"
			"down": return "Q"
			"ign": return "I"
			"clutch": return "Shift"
			"gas": return "W"
			"brake": return "S"
			"neutral": return "N"
			"handbrake": return "Space"
			"menu": return "Esc"
			"reset": return "R"
			"camera": return "C"
			"lights": return "L"
		return ""
	var l1: bool = int(main.inp.layout) == 1
	match action:
		"up": return "RB" if l1 else "B"
		"down": return "LB" if l1 else "X"
		"ign": return "X" if l1 else "Y"
		"clutch": return "LT"
		"gas": return "RT"
		"brake": return "A"
		"neutral": return "D-pad Down"
		"handbrake": return "B" if l1 else "RB"
		"menu": return "Start"
		"reset": return "Back"
		"camera": return "Y" if l1 else "LB"
		"lights": return "D-pad Up"
	return ""


func _bar(rect: Rect2, frac: float, col: Color, bg := Color(1, 1, 1, 0.13)) -> void:
	draw_rect(rect, bg)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(frac, 0.0, 1.0), rect.size.y)), col)


func _txt(t: String, pos: Vector2, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := 600.0, outline := 3) -> void:
	var x := pos.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= width * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= width
	if outline >= 3:
		draw_string_outline(font, Vector2(x, pos.y + sz * 0.35), t, align, width, sz, outline, Color(0, 0, 0, col.a * 0.65))
	draw_string(font, Vector2(x, pos.y + sz * 0.35), t, align, width, sz, col)


func _badge_center(t: String, c: Vector2, sz: int, col: Color) -> void:
	_txt(t, c, sz, col, HORIZONTAL_ALIGNMENT_CENTER, 300.0, 1)


# ------------------------------------------------------------------------ draw

func _draw() -> void:
	if main == null or main.car == null:
		return
	if int(main.settings.get("hud", 0)) == 2 and not main.road_test.active and main.road_test.result == "":
		return
	var s: float = size.y / 900.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	var W: float = size.x / s
	var H: float = size.y / s
	var car: CarSim = main.car
	var d: Drivetrain = car.dt
	var minimal: bool = int(main.settings.get("hud", 0)) == 1
	# core cluster
	_cluster(Vector2(W - 172.0, 728.0), 114.0, car, d)
	_warnings(Vector2(W * 0.5, 108.0), car, d)
	var test = main.road_test
	if test.active or test.result != "":
		var mid := W * 0.5
		_panel(Rect2(mid - 228, 12, 456, 72), PANEL, TEAL)
		var line := "CITY TEST    /    %d m    /    %d pts" % [maxi(0, ceili(test.distance_left)), test.score]
		if not test.active:
			line = "%s    /    %d pts" % [test.result, test.score]
		_badge_center(line, Vector2(mid, 32), 16, TEAL)
		var tip := String(test.advice) if test.active else "Reset to retry    /    Menu for free roam"
		_txt(tip, Vector2(mid, 59), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 440)
	else:
		_compass(Vector2(W * 0.5, 30.0), car)
	# gear band coach sits bottom-centre between the pedals and the gauges; it is
	# kept in minimal HUD too because it is part of the gear/clutch feedback.
	_coach(Vector2(W * 0.5 - 226.0, 794.0), 452.0, car, d)
	if not minimal:
		_info(car, d)
		_pedals(Vector2(34.0, 858.0), d)
		_minimap(Vector2(W - 122.0, 120.0), 86.0, car)
		_gauges(Vector2(W - 478.0, 752.0), car, d)
		_time_weather(Vector2(W - 122.0, 240.0))


func _cluster(c: Vector2, rad: float, car: CarSim, d: Drivetrain) -> void:
	var maxr: float = ceilf((d.redline + 1000.0) / 1000.0) * 1000.0
	var begin := deg_to_rad(136.0)
	var sweep := deg_to_rad(268.0)
	var rpm := d.rpm()
	var filled: float = clampf(rpm / maxr, 0.0, 1.0)
	var accent: Color = WARN_COL if rpm > d.redline - 450.0 or d.lug > 0.45 else TEAL
	# gauge background
	draw_circle(c, rad + 14.0, Color(0.02, 0.045, 0.075, 0.80))
	draw_arc(c, rad + 14.0, 0.0, TAU, 64, Color(1, 1, 1, 0.10), 1.5, true)
	draw_arc(c, rad, begin, begin + sweep, 96, Color(0.92, 0.96, 1.0, 0.20), 7.0, true)
	# redline zone
	draw_arc(c, rad, begin + sweep * d.redline / maxr, begin + sweep, 28, Color(0.95, 0.27, 0.2, 0.9), 7.0, true)
	# progress arc (glow + core)
	if filled > 0.0:
		draw_arc(c, rad, begin, begin + sweep * filled, 80, Color(accent.r, accent.g, accent.b, 0.20), 15.0, true)
		draw_arc(c, rad, begin, begin + sweep * filled, 80, accent, 7.0, true)
	# ticks + numbers
	for i in int(maxr / 500.0) + 1:
		var ang := begin + sweep * (i * 500.0) / maxr
		var axis := Vector2.from_angle(ang)
		var major := i % 2 == 0
		draw_line(c + axis * (rad - (15.0 if major else 9.0)), c + axis * (rad - 5.0), Color(0.92, 0.96, 1.0, 0.85 if major else 0.45), 2.4 if major else 1.4, true)
		if major:
			_txt(str(i / 2), c + axis * (rad - 29.0), 12, Color(0.85, 0.92, 1.0, 0.78), HORIZONTAL_ALIGNMENT_CENTER, 60.0, 0)
	# needle
	if filled > 0.002:
		var n_ang: float = begin + sweep * filled
		var n_axis: Vector2 = Vector2.from_angle(n_ang)
		draw_line(c + n_axis * 14.0, c + n_axis * (rad - 20.0), Color(accent.r, accent.g, accent.b, 0.9), 2.2, true)
		draw_circle(c, 4.5, accent, true, -1.0, true)
	# speed
	var mph: bool = main.settings.get("mph", false)
	var spd: float = absf(car.u) * (2.23694 if mph else 3.6)
	_txt(str(roundi(spd)), c + Vector2(0, -18), 62, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 5)
	_txt("MPH" if mph else "KM/H", c + Vector2(0, 24), 13, Color("cfe2f0"), HORIZONTAL_ALIGNMENT_CENTER, 160.0, 2)
	# rpm text line
	_txt("%d rpm" % roundi(rpm), c + Vector2(0, 40), 13, Color(0.82, 0.9, 1.0, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 160.0, 0)
	# gear pill
	var gear_col := accent
	draw_style_box(_pill_style(gear_col, 18.0), Rect2(c + Vector2(-23, 58), Vector2(46, 38)))
	_txt(d.gear_label(), c + Vector2(0, 77), 26, Color("07131f"), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 0)
	if d.fuel_cut and d.state == "running":
		_txt("SHIFT UP (%s)" % _glyph("up"), c + Vector2(0, -64), 15, accent, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 2)
	if d.turbo_boost > 0.05 and d.state == "running":
		# small boost bar on the left rim of the cluster
		draw_arc(c, rad + 6.0, deg_to_rad(150.0), deg_to_rad(150.0 + 80.0 * clampf(d.turbo_boost, 0.0, 1.0)), 20, Color("ffb647"), 4.0, true)
	# indicator arrows (blink) flanking the top of the cluster
	var blinking: bool = fmod(_frame_t, 0.72) < 0.36
	if car.hazards or (car.indicator_left and blinking):
		_draw_arrow(c + Vector2(-rad - 4.0, -rad * 0.60), -1.0, Color("5dff86") if (car.hazards or blinking) else Color(0.3, 0.4, 0.35, 0.5))
	if car.hazards or (car.indicator_right and blinking):
		_draw_arrow(c + Vector2(rad + 4.0, -rad * 0.60), 1.0, Color("5dff86") if (car.hazards or blinking) else Color(0.3, 0.4, 0.35, 0.5))


func _pill_style(col: Color, radius: float) -> StyleBoxFlat:
	var key: String = "pill|%s|%.0f" % [col.to_html(true), radius]
	var sb: StyleBoxFlat = _style_cache.get(key)
	if sb == null:
		sb = StyleBoxFlat.new()
		sb.bg_color = col
		sb.corner_radius_top_left = int(radius)
		sb.corner_radius_top_right = int(radius)
		sb.corner_radius_bottom_left = int(radius)
		sb.corner_radius_bottom_right = int(radius)
		_style_cache[key] = sb
	return sb


func _draw_arrow(p: Vector2, dir: float, col: Color) -> void:
	var pts := PackedVector2Array([p + Vector2(-12.0 * dir, 0), p + Vector2(6.0 * dir, -11.0), p + Vector2(6.0 * dir, -4.0), p + Vector2(17.0 * dir, -4.0), p + Vector2(17.0 * dir, 4.0), p + Vector2(6.0 * dir, 4.0), p + Vector2(6.0 * dir, 11.0)])
	draw_colored_polygon(pts, col)


# ------------------------------------------------------------ gear band coach

## Built-in shift-band table (km/h, normal range). Only used when the drivetrain
## does not expose gear_band_kmh()/stall_speed_kmh().
func _fallback_band(g: int) -> Vector2:
	match g:
		-1: return Vector2(0.0, 15.0)
		1: return Vector2(0.0, 20.0)
		2: return Vector2(20.0, 30.0)
		3: return Vector2(30.0, 50.0)
		4: return Vector2(50.0, 70.0)
		5: return Vector2(70.0, 90.0)
		6: return Vector2(90.0, 110.0)
	return Vector2.ZERO


func _fallback_floor(g: int) -> float:
	match g:
		-1, 1: return 5.0
		2: return 11.5
		3: return 19.0
		4: return 28.0
		5: return 38.0
		6: return 47.0
	return 0.0


## Recommended band (low, high) in road km/h for gear g, already scaled by the
## active low-range multiplier. Defensive: falls back to the built-in table and
## never errors on missing helpers or out-of-range gears.
func _gear_band(d: Drivetrain, g: int, low_mult: float) -> Vector2:
	var lm: float = maxf(low_mult, 0.05)
	if g == 0:
		return Vector2.ZERO
	if d != null:
		var ng: Variant = d.get("n_gears")
		if (ng is int or ng is float) and (g < -1 or g > int(ng)):
			return Vector2.ZERO
	var b := Vector2.ZERO
	if d != null and d.has_method("gear_band_kmh"):
		var r: Variant = d.call("gear_band_kmh", g)
		if r is Vector2:
			b = r
	if b.y > b.x:
		return b / lm
	var fb := _fallback_band(g)
	if fb.y > fb.x:
		return fb / lm
	if b.x > 0.0:
		# API gave an open-ended top band: give the bar a sensible upper edge.
		return Vector2(b.x, b.x + maxf(10.0, b.x * 0.22)) / lm
	return Vector2.ZERO


## Approximate stall floor (road km/h) for gear g, scaled for low range.
func _stall_floor(d: Drivetrain, g: int, low_mult: float) -> float:
	var lm: float = maxf(low_mult, 0.05)
	if d != null:
		if g == 0:
			return 0.0
		var ng: Variant = d.get("n_gears")
		if (ng is int or ng is float) and (g < -1 or g > int(ng)):
			return 0.0
		if d.has_method("stall_speed_kmh"):
			var r: Variant = d.call("stall_speed_kmh", g)
			if (r is float or r is int) and float(r) > 0.0:
				return float(r) / lm
	return _fallback_floor(g) / lm


## Clutch pedal span (released -> pressed) where the clutch bites. Prefers the
## live bite_start()/bite_width mapping, else the wide progressive window.
func _bite_zone(d: Drivetrain) -> Vector2:
	var hi := 0.70
	var lo := 0.30
	if d != null and d.has_method("bite_start"):
		var r: Variant = d.call("bite_start")
		if (r is float or r is int) and float(r) > 0.02 and float(r) <= 1.0:
			hi = float(r)
			var bv: Variant = d.get("bite_width")
			var bw: float = float(bv) if (bv is float or bv is int) else 0.4
			if bw <= 0.01:
				bw = 0.4
			lo = hi - bw
	lo = clampf(lo, 0.0, 0.96)
	hi = clampf(maxf(hi, lo + 0.04), 0.04, 1.0)
	return Vector2(lo, hi)


func _low_mult(car: CarSim) -> float:
	var lm: Variant = car.get("final_drive_mode")
	if (lm is float or lm is int) and float(lm) > 0.05:
		return float(lm)
	return 1.0


func _map_x(v: float, lo: float, hi: float, r: Rect2) -> float:
	return r.position.x + r.size.x * clampf((v - lo) / maxf(hi - lo, 0.001), 0.0, 1.0)


func _ordinal(g: int) -> String:
	match g:
		1: return "1st"
		2: return "2nd"
		3: return "3rd"
		4: return "4th"
		5: return "5th"
		6: return "6th"
	return str(g)


func _scaled_num(v: float, disp: float) -> String:
	var x: float = v * disp
	if disp == 1.0 and absf(x - roundf(x)) > 0.05:
		return "%.1f" % x
	return str(roundi(x))


## Right-aligned rounded status pill, optionally with a controller glyph chip.
func _pill(t: String, glyph: String, right_x: float, cy: float, col: Color, pulse := 1.0) -> void:
	var tw: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var chip_w: float = (maxf(18.0, font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 10.0) if glyph != "" else 0.0)
	var w: float = 11.0 + tw + ((6.0 + chip_w + 5.0) if glyph != "" else 10.0)
	var x0: float = right_x - w
	_box(Rect2(x0, cy - 12.0, w, 24.0), Color(col.r, col.g, col.b, 0.16), 12.0, Color(col.r, col.g, col.b, 0.55), 1)
	_txt(t, Vector2(x0 + 11.0, cy), 12, Color(col.r, col.g, col.b, clampf(pulse, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_LEFT, tw + 4.0, 0)
	if glyph != "":
		var cx0: float = right_x - 5.0 - chip_w
		_box(Rect2(cx0, cy - 8.0, chip_w, 16.0), Color(col.r, col.g, col.b, 0.95), 5.0)
		_txt(glyph, Vector2(cx0 + chip_w * 0.5, cy), 10, Color(0.03, 0.07, 0.10), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 0)


## Controller-first gear band coach: current gear + recommended band, a live
## speed marker on an auto-framed band bar, and the action hint (B/X or LT).
func _coach(p: Vector2, w: float, car: CarSim, d: Drivetrain) -> void:
	if main == null or main.inp == null or d == null:
		return
	var inp: InputMgr = main.inp
	var gear: int = int(d.gear)
	var st: String = String(d.state)
	var spd: float = absf(car.u) * 3.6
	var mph: bool = bool(main.settings.get("mph", false))
	var disp: float = 0.621371 if mph else 1.0
	var unit: String = "mph" if mph else "km/h"
	var low_mult: float = _low_mult(car)
	var ng: Variant = d.get("n_gears")
	var n_gears: int = int(ng) if (ng is int or ng is float) and int(ng) > 0 else 6
	var neutral: bool = gear == 0
	var valid_gear: bool = gear == -1 or (gear >= 1 and gear <= n_gears)
	# Neutral (or an unexpected gear id) previews 1st gear so the bar stays useful.
	var guide_gear: int = gear if valid_gear else 1
	var band: Vector2 = _gear_band(d, guide_gear, low_mult)
	var floor_kmh: float = _stall_floor(d, guide_gear, low_mult)
	var preview: bool = not valid_gear
	if preview and (band.y <= band.x or floor_kmh <= 0.0):
		band = Vector2(0.0, 20.0) / low_mult
		floor_kmh = 5.0 / low_mult
	var bite: Vector2 = _bite_zone(d)
	var pedal: float = float(d.clutch_pedal)
	var eng: float = float(d.engagement)
	var in_bite: bool = pedal > bite.x and pedal < bite.y
	var locked: bool = d.clutch_locked
	var launch_input: bool = inp.throttle > 0.05 or (eng > 0.02 and eng < 0.98) or in_bite
	var launching: bool = launch_input and spd < 4.0
	var lug_risk: bool = float(d.lug) > 0.15
	# ---- status
	var col := OK
	var status := "IN BAND"
	var glyph := ""
	var pulse := 1.0
	if st == "stalled":
		status = "STALLED"
		col = RED
	elif st == "off":
		status = "ENGINE OFF"
		col = OFF_COL
	elif st == "cranking":
		status = "STARTING"
		col = AMBER
	elif preview:
		status = "SELECT GEAR"
		col = Color("9fd2ff")
		glyph = _glyph("up")
	elif eng <= 0.01:
		status = "CLUTCH OPEN"
		col = Color("9fd2ff")
	elif not locked and absf(d.clutch_torque) > 1.0:
		if d.rpm() < d.idle_rpm * 0.82:
			status = "PRESS " + _glyph("clutch")
			col = RED
		elif spd < floor_kmh and absi(gear) == 1:
			status = "HOLD BITE"
			col = AMBER
		else:
			status = "SLIPPING"
			col = AMBER
	elif gear < 0:
		if spd < floor_kmh:
			if locked or lug_risk:
				status = "STALL RISK"
				col = RED
			else:
				status = "LAUNCH" if launching else "IN BAND"
		elif spd > band.y:
			status = "EASE OFF"
			col = AMBER
	else:
		if spd < floor_kmh and (gear >= 2 or locked or lug_risk):
			status = "STALL RISK"
			col = RED
		elif spd < band.x:
			status = "SHIFT DOWN"
			col = AMBER
			glyph = _glyph("down")
		elif spd > band.y:
			if gear < n_gears:
				status = "SHIFT UP"
				col = AMBER
				glyph = _glyph("up")
			else:
				status = "TOP GEAR"
		elif spd < floor_kmh:
			status = "LAUNCH" if launching else "IN BAND"
	if status == "STALL RISK":
		# Quantised pulse keeps the style cache bounded.
		pulse = 0.76 + 0.08 * clampi(int((0.5 + 0.5 * sin(_frame_t * 8.0)) * 4.0), 0, 3)
	# ---- card
	var h := 92.0
	_panel(Rect2(p, Vector2(w, h)), PANEL, Color(col.r, col.g, col.b, 0.85), 8.0)
	_box(Rect2(p + Vector2(14, 10), Vector2(38, 26)), Color(col.r, col.g, col.b, 0.95), 8.0)
	_txt(d.gear_label(), Vector2(p.x + 33.0, p.y + 23.0), 18, Color("07131f"), HORIZONTAL_ALIGNMENT_CENTER, 38.0, 0)
	var title := ""
	if neutral:
		title = "N · Neutral"
	elif preview:
		title = "%s · gear ?" % d.gear_label()
	elif gear < 0:
		title = "R · %s–%s %s" % [_scaled_num(band.x, disp), _scaled_num(band.y, disp), unit]
	else:
		title = "%s · %s–%s %s" % [_ordinal(gear), _scaled_num(band.x, disp), _scaled_num(band.y, disp), unit]
	_txt(title, Vector2(p.x + 60.0, p.y + 29.0), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 260.0, 2)
	_pill(status, glyph, p.x + w - 12.0, p.y + 23.0, col, pulse)
	# ---- band bar (auto-framed around this gear's band + stall floor)
	var tr := Rect2(p.x + 14.0, p.y + 46.0, w - 28.0, 12.0)
	var span: float = maxf(band.y - band.x, 8.0)
	var dom_lo: float = band.x - span * 0.55
	if floor_kmh > 0.0:
		dom_lo = minf(dom_lo, floor_kmh - span * 0.15)
	dom_lo = maxf(dom_lo, 0.0)
	var dom_hi: float = band.y + span * 0.55
	if dom_hi <= dom_lo + 1.0:
		dom_hi = dom_lo + 20.0
	_box(tr, Color(1, 1, 1, 0.10), 6.0)
	var dim_f: float = 1.0 if st == "running" or preview else 0.55
	var bx0: float = _map_x(band.x, dom_lo, dom_hi, tr)
	var bx1: float = _map_x(band.y, dom_lo, dom_hi, tr)
	var zc: Color = TEAL if preview else OK
	_box(Rect2(bx0, tr.position.y + 2.0, maxf(bx1 - bx0, 4.0), tr.size.y - 4.0), Color(zc.r, zc.g, zc.b, (0.16 if preview else 0.26) * dim_f), 4.0, Color(zc.r, zc.g, zc.b, 0.72 * dim_f), 1)
	if floor_kmh > 0.0 and floor_kmh > dom_lo:
		var fx: float = _map_x(minf(floor_kmh, dom_hi), dom_lo, dom_hi, tr)
		if fx - tr.position.x > 6.0:
			_box(Rect2(tr.position.x + 2.0, tr.position.y + 2.0, maxf(fx - tr.position.x - 4.0, 2.0), tr.size.y - 4.0), Color(RED.r, RED.g, RED.b, 0.34 * dim_f), 4.0)
	var mcol := Color(col.r, col.g, col.b, pulse * dim_f)
	var mx: float = clampf(_map_x(spd, dom_lo, dom_hi, tr), tr.position.x + 4.0, tr.position.x + tr.size.x - 4.0)
	var my: float = tr.position.y + tr.size.y * 0.5
	draw_line(Vector2(mx, tr.position.y - 5.0), Vector2(mx, tr.position.y + tr.size.y + 5.0), Color(0.02, 0.04, 0.07, 0.80), 4.0, true)
	draw_line(Vector2(mx, tr.position.y - 5.0), Vector2(mx, tr.position.y + tr.size.y + 5.0), mcol, 2.0, true)
	draw_circle(Vector2(mx, my), 6.0, Color(0.02, 0.04, 0.07, 0.92), true, -1.0, true)
	draw_circle(Vector2(mx, my), 4.2, mcol, true, -1.0, true)
	# ---- captions under the bar
	var base_y: float = p.y + 80.0
	var hint := ""
	if st == "running" and valid_gear and (gear == 1 or gear == -1) and spd < 4.0 and launch_input:
		# Pad: feather the analog LT through the bite. Keyboard: release Shift
		# (auto-ramped through the bite) while adding light throttle.
		hint = ("FEATHER %s THROUGH BITE + %s" % [_glyph("clutch"), _glyph("gas")]) if _pad() else ("EASE OFF SHIFT AT BITE + %s" % _glyph("gas"))
	if hint != "":
		_txt(hint, Vector2(tr.position.x, base_y), 10, TEAL, HORIZONTAL_ALIGNMENT_LEFT, 240.0, 1)
	elif preview:
		_txt("1st %s–%s %s" % [_scaled_num(band.x, disp), _scaled_num(band.y, disp), unit], Vector2(tr.position.x, base_y), 10, Color(0.80, 0.90, 1.0, 0.70), HORIZONTAL_ALIGNMENT_LEFT, 220.0, 1)
	elif floor_kmh > 0.0:
		var scol: Color = Color(RED.r, RED.g, RED.b, 0.95) if status == "STALL RISK" else Color(1.0, 0.50, 0.42, 0.75)
		_txt("STALL < %s %s" % [_scaled_num(floor_kmh, disp), unit], Vector2(tr.position.x, base_y), 10, scol, HORIZONTAL_ALIGNMENT_LEFT, 140.0, 1)
	var tcol := Color(0.90, 0.96, 1.0, 0.82)
	if band.x > dom_lo + (dom_hi - dom_lo) * 0.08:
		_txt(_scaled_num(band.x, disp), Vector2(bx0, base_y), 10, tcol, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 1)
	_txt(_scaled_num(band.y, disp), Vector2(bx1, base_y), 10, tcol, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 1)


func _compass(c: Vector2, car: CarSim) -> void:
	var heading: float = fposmod(-rad_to_deg(car.yaw), 360.0) # bearing with +Z = north
	_panel(Rect2(c + Vector2(-130, -18), Vector2(260, 32)), Color(0.03, 0.06, 0.10, 0.55), Color(0, 0, 0, 0), 16.0)
	draw_line(c + Vector2(0, -8), c + Vector2(0, 9), TEAL, 2.0, true)
	for i in range(-3, 4):
		var deg := int(round((heading + i * 30.0) / 15.0)) * 15
		var delta := wrapf(deg - heading, -90.0, 90.0)
		if absf(delta) > 72.0:
			continue
		var x := c.x + delta / 72.0 * 118.0
		var cardinal := ""
		var dn := int(posmod(deg, 360)) % 360
		if dn == 0: cardinal = "N"
		elif dn == 90: cardinal = "E"
		elif dn == 180: cardinal = "S"
		elif dn == 270: cardinal = "W"
		var alpha := clampf(1.0 - absf(delta) / 80.0, 0.15, 1.0)
		if cardinal != "":
			_txt(cardinal, Vector2(x, c.y - 1.0), 15, Color(1.0, 0.52, 0.25, alpha) if cardinal == "N" else Color(0.92, 0.96, 1.0, alpha), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 1)
		else:
			_txt(str(dn), Vector2(x, c.y), 11, Color(0.85, 0.92, 1.0, alpha * 0.7), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 0)


func _info(car: CarSim, d: Drivetrain) -> void:
	var p := Vector2(40, 50)
	var caption := ""
	# Controller/keyboard-first copy: glyphs follow the connected device
	# (LT/Y or Shift/I) and the active shift layout (B/X or RB/LB).
	if d.state == "off" or d.state == "stalled":
		caption = "Hold %s + %s to start" % [_glyph("clutch"), _glyph("ign")]
	elif d.state == "cranking":
		caption = "Starting engine..."
	elif d.gear == 0:
		caption = "%s + %s for first  ·  %s for reverse" % [_glyph("clutch"), _glyph("up"), _glyph("down")]
	else:
		var target := roundi(d.rpm_at_speed(d.gear, car.u) * car.final_drive_mode)
		if d.clutch_locked:
			caption = "Locked  |  %d Nm  |  %d rpm" % [roundi(d.clutch_torque), roundi(d.rpm())]
		else:
			var status := "Clutch open" if d.engagement == 0.0 else "Slip %d rpm  |  %d Nm" % [roundi(absf(d.slip_rpm)), roundi(d.clutch_torque)]
			caption = "%s  |  Match %d rpm" % [status, target] if target > d.idle_rpm else status
	_panel(Rect2(p - Vector2(18, 22), Vector2(414, 96)), PANEL, TEAL, 8.0)
	_txt(String(car.spec["name"]), p, 23, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 400.0, 2)
	var mode_txt := String(car.drive)
	if car.has_fourwd():
		mode_txt = car.drive_mode_label() + (" low range" if car.is_4lo() else "")
	var load_txt := ""
	var lf: float = float(main.settings.get("load", 0.15))
	if lf < 0.08: load_txt = "Driver only"
	elif lf < 0.35: load_txt = "Light load"
	elif lf < 0.7: load_txt = "Half loaded"
	else: load_txt = "Full load"
	_txt("%s  ·  %s  ·  %s" % [mode_txt, "A/C on" if car.ac_on else "A/C off", load_txt], p + Vector2(0, 28), 14, Color("d9ecff"), HORIZONTAL_ALIGNMENT_LEFT, 420.0, 0)
	_txt(caption, p + Vector2(0, 52), 15, Color("b9d3e8"), HORIZONTAL_ALIGNMENT_LEFT, 420.0, 0)


func _pedals(base: Vector2, d: Drivetrain) -> void:
	var inp: InputMgr = main.inp
	var levels := [inp.clutch, inp.brake, inp.throttle]
	var colors := [Color("69b9ff"), Color("ff704e"), Color("59f6d7")]
	var labels := ["CLUTCH", "BRAKE", "GAS"]
	# Glyph chips adapt to the device: LT / A / RT with a pad, Shift / S / W on keyboard.
	var glyphs := [_glyph("clutch"), _glyph("brake"), _glyph("gas")]
	_panel(Rect2(base - Vector2(14, 104), Vector2(272, 122)), PANEL, Color(0, 0, 0, 0), 8.0)
	# Clutch bite coach: pedal 0 = released (grip), 1 = fully pressed (open).
	var bite: Vector2 = _bite_zone(d)
	var pedal: float = clampf(float(d.clutch_pedal) if d != null else float(inp.clutch), 0.0, 1.0)
	var eng: float = clampf(float(d.engagement) if d != null else 0.0, 0.0, 1.0)
	for i in 3:
		var pos := base + Vector2(0, -76 + 27 * i)
		_txt(labels[i], pos, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 100.0, 1)
		# compact input chip between the label and the bar (right-aligned at +88)
		var gw: float = maxf(16.0, font.get_string_size(glyphs[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 8.0)
		var gx: float = pos.x + 88.0 - gw
		_box(Rect2(gx, pos.y - 9.0, gw, 15.0), Color(colors[i].r, colors[i].g, colors[i].b, 0.20), 4.0)
		_txt(glyphs[i], Vector2(gx + gw * 0.5, pos.y - 2.0), 10, Color(colors[i].r, colors[i].g, colors[i].b, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 0)
		if i == 0:
			# --- clutch track: softly shaded bite zone + live pedal/engagement marker
			var tr := Rect2(pos + Vector2(92, -10), Vector2(112, 14))
			_box(tr, Color(1, 1, 1, 0.11), 4.0)
			if pedal > 0.005:
				var fw: float = maxf(3.0, tr.size.x * pedal - 2.0)
				_box(Rect2(tr.position.x + 1.5, tr.position.y + 1.5, fw, tr.size.y - 3.0), Color(0.41, 0.73, 1.0, 0.62), 3.0)
			var zx: float = tr.position.x + tr.size.x * bite.x
			var zw: float = maxf(tr.size.x * (bite.y - bite.x), 4.0)
			_box(Rect2(zx, tr.position.y + 2.0, zw, tr.size.y - 4.0), Color(AMBER.r, AMBER.g, AMBER.b, 0.26), 3.0, Color(AMBER.r, AMBER.g, AMBER.b, 0.62), 1)
			draw_line(Vector2(zx, tr.position.y - 2.0), Vector2(zx, tr.position.y + tr.size.y + 2.0), Color(AMBER.r, AMBER.g, AMBER.b, 0.75), 1.5, true)
			draw_line(Vector2(zx + zw, tr.position.y - 2.0), Vector2(zx + zw, tr.position.y + tr.size.y + 2.0), Color(AMBER.r, AMBER.g, AMBER.b, 0.75), 1.5, true)
			if bool(main.settings.get("bite_marker", false)):
				# optional stronger outline around the bite zone (existing setting)
				draw_rect(Rect2(Vector2(zx, tr.position.y - 3.0), Vector2(zw, tr.size.y + 6.0)), Color("ffc045be"), false, 2.0)
			var mcol: Color = Color("9fd2ff")
			if pedal > bite.x and pedal < bite.y:
				mcol = Color("ffd27a")
			elif pedal <= bite.x:
				mcol = Color("7dffb0")
			var mx: float = clampf(tr.position.x + tr.size.x * pedal, tr.position.x + 2.0, tr.position.x + tr.size.x - 2.0)
			draw_line(Vector2(mx, tr.position.y - 4.0), Vector2(mx, tr.position.y + tr.size.y + 4.0), Color(0.02, 0.04, 0.07, 0.85), 4.0, true)
			draw_line(Vector2(mx, tr.position.y - 4.0), Vector2(mx, tr.position.y + tr.size.y + 4.0), mcol, 2.0, true)
			# grip micro-bar: green = locked, amber = slipping, empty = clutch open
			var gr := Rect2(tr.position.x, tr.position.y + tr.size.y + 3.0, tr.size.x, 3.0)
			_box(gr, Color(1, 1, 1, 0.12), 1.5)
			if eng > 0.01:
				var gcol: Color = OK if eng > 0.97 else AMBER
				_box(Rect2(gr.position.x, gr.position.y, maxf(2.0, gr.size.x * eng), gr.size.y), Color(gcol.r, gcol.g, gcol.b, 0.90), 1.5)
		else:
			_bar(Rect2(pos + Vector2(92, -5), Vector2(112, 7)), levels[i], colors[i])
		_txt("%d%%" % roundi(levels[i] * 100.0), pos + Vector2(248, 0), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 80.0, 0)
	if d.clutch_heat > 0.5:
		var hot: float = clampf((d.clutch_heat - 0.5) / 0.6, 0.0, 1.0)
		_bar(Rect2(base + Vector2(92, 9), Vector2(112, 4)), hot, RED if hot > 0.35 else AMBER)
		if hot > 0.35:
			_txt("CLUTCH HOT", base + Vector2(0, 4), 11, RED, HORIZONTAL_ALIGNMENT_LEFT, 100.0, 1)


func _minimap(c: Vector2, rad: float, car: CarSim) -> void:
	if _mini.is_empty():
		for pl in main.world.polylines:
			var pts: PackedVector2Array = pl["pts"]
			var simp := PackedVector2Array()
			# ~12 m sampling keeps the street grid legible while remaining cheap to draw
			var step_i: int = maxi(1, int(pts.size() / 48))
			for i in range(0, pts.size(), step_i):
				simp.append(pts[i])
			if pl["closed"]:
				simp.append(pts[0])
			else:
				simp.append(pts[pts.size() - 1])
			_mini.append(simp)
	draw_circle(c, rad + 6.0, Color(0.02, 0.045, 0.07, 0.85))
	draw_circle(c, rad, Color("0d1d2be6"))
	var sc: float = rad / 300.0
	var cp := Vector2(car.px, car.pz)
	var sy := sin(car.yaw)
	var cy := cos(car.yaw)
	var segs := PackedVector2Array()
	var lim2: float = (rad - 2.0) * (rad - 2.0)
	for simp in _mini:
		var prev := Vector2.ZERO
		var prev_in := false
		for i in simp.size():
			var rel: Vector2 = simp[i] - cp
			var sp: Vector2 = c + Vector2(-(rel.x * cy - rel.y * sy), -(rel.x * sy + rel.y * cy)) * sc
			var inside: bool = (sp - c).length_squared() < lim2
			if i > 0 and inside and prev_in:
				segs.append(prev)
				segs.append(sp)
			prev = sp
			prev_in = inside
	if segs.size() >= 2:
		draw_multiline(segs, Color("5d7b8c"), 3.5, true)
	var dot_lim: float = (rad - 3.0) * (rad - 3.0)
	for npc in main.traffic.fleet:
		var rel: Vector2 = npc.pos - cp
		if rel.length_squared() < 36000.0:
			var lx := rel.x * cy - rel.y * sy
			var ly := rel.x * sy + rel.y * cy
			if lx * lx + ly * ly < dot_lim:
				draw_circle(c + Vector2(-lx, -ly) * sc, 1.9, Color("ffc775"))
	# player triangle
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 7), c + Vector2(-6, 7)]), TEAL)
	# north marker on rim
	var north_dir := Vector2(sin(car.yaw), -cos(car.yaw))
	var np := c + north_dir * (rad - 1.0)
	draw_circle(np, 9.0, Color(0.05, 0.09, 0.14, 0.95))
	_txt("N", np, 12, Color(1.0, 0.55, 0.25), HORIZONTAL_ALIGNMENT_CENTER, 30.0, 0)
	draw_arc(c, rad, 0, TAU, 64, Color(1, 1, 1, 0.45), 2.0, true)


func _gauges(pos: Vector2, car: CarSim, d: Drivetrain) -> void:
	_panel(Rect2(pos, Vector2(178, 120)), PANEL, Color(0, 0, 0, 0), 8.0)
	var tank: float = maxf(float(car.spec.get("tank", 40.0)), 1.0)
	var fuel_f: float = clampf(car.fuel / tank, 0.0, 1.0)
	_txt("FUEL", pos + Vector2(14, 24), 12, Color(0.85, 0.92, 1.0, 0.8), HORIZONTAL_ALIGNMENT_LEFT, 80.0, 0)
	_bar(Rect2(pos + Vector2(14, 32), Vector2(118, 7)), fuel_f, RED if fuel_f < 0.15 else TEAL)
	_txt("%d%%" % roundi(fuel_f * 100.0), pos + Vector2(164, 24), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 60.0, 0)
	# coolant temperature (simulated warm-up / load)
	var temp_f: float = clampf(0.45 + 0.35 * d.eff_throttle + 0.25 * (d.rpm() / d.redline) if d.state == "running" else 0.1, 0.0, 1.0)
	_txt("TEMP", pos + Vector2(14, 54), 12, Color(0.85, 0.92, 1.0, 0.8), HORIZONTAL_ALIGNMENT_LEFT, 80.0, 0)
	_bar(Rect2(pos + Vector2(14, 62), Vector2(118, 6)), temp_f, Color("69b9ff") if temp_f < 0.8 else RED)
	_txt("%d C" % roundi(40.0 + temp_f * 60.0), pos + Vector2(164, 54), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 60.0, 0)
	var odo_km: float = car.odometer_m / 1000.0
	_txt("ODO  %s km" % _thousands(int(odo_km)), pos + Vector2(14, 88), 14, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 170.0, 0)
	_txt("TRIP %.1f km" % (car.trip_m / 1000.0), pos + Vector2(14, 108), 12, Color(0.8, 0.88, 1.0, 0.75), HORIZONTAL_ALIGNMENT_LEFT, 170.0, 0)


func _thousands(n: int) -> String:
	var s := str(maxi(n, 0))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func _time_weather(pos: Vector2) -> void:
	var atmo: Atmosphere = main.atmo
	var wname := ""
	if atmo.WEATHER_NAMES.size() > int(atmo.weather):
		wname = str(atmo.WEATHER_NAMES[int(atmo.weather)])
	else:
		wname = ["Clear", "Cloudy", "Rain"][clampi(int(atmo.weather), 0, 2)]
	_panel(Rect2(pos + Vector2(-108, -18), Vector2(216, 34)), Color(0.03, 0.06, 0.10, 0.62), Color(0, 0, 0, 0), 16.0)
	_txt("%s   ·   %s" % [atmo.clock_text(), wname], pos, 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 210.0, 1)


func _warnings(cx: Vector2, car: CarSim, d: Drivetrain) -> void:
	var y: float = cx.y
	var c := cx
	var blink: bool = fmod(_frame_t / 0.35, 2.0) < 1.0
	var inp: InputMgr = main.inp
	# dashboard tell-tales row
	var tell_y: float = 88.0
	var idx := 0
	var items: Array = []
	if d.state == "off" or d.state == "stalled":
		items.append(["BATT", RED, true])
		items.append(["OIL", RED, true])
	if d.state == "stalled":
		items.append(["CHK", AMBER, true])
	if car.abs_timer > 0.0:
		items.append(["ABS", AMBER, true])
	if car.in_handbrake > 0.1:
		items.append(["(P)", RED, true])
	if d.lug > 0.25:
		items.append(["LUG", AMBER, blink])
	if d.over_rev:
		items.append(["OVER-REV", RED, blink])
	if car.lights_on:
		items.append(["HIGH" if car.high_beam else "LOW", Color("69b9ff") if car.high_beam else Color("5dff86"), true])
	if d.clutch_heat > 0.7:
		items.append(["CLUTCH HOT", RED, blink])
	if absf(car.in_brake) > 0.1 and inp.device < 0:
		pass
	var total_w: float = items.size() * 62.0
	var start_x: float = c.x - total_w * 0.5
	for i in items.size():
		var it: Array = items[i]
		var x := start_x + i * 62.0 + 29.0
		var col: Color = it[1]
		if not it[2]:
			col.a = 0.35
		draw_rect(Rect2(x - 27.0, tell_y - 29.0, 54.0, 21.0), Color(col.r, col.g, col.b, 0.14))
		_txt(it[0], Vector2(x, tell_y - 17.0), 11, col, HORIZONTAL_ALIGNMENT_CENTER, 60.0, 0)
	if d.state == "stalled" and (inp.device < 0 or fmod(_frame_t, 1.0) < 0.7):
		_txt("STALLED", Vector2(c.x, y), 52, RED, HORIZONTAL_ALIGNMENT_CENTER, 600.0, 5)
		y += 44.0
		_txt("Hold %s + %s to restart  —  or bump start by releasing the clutch while rolling" % [_glyph("clutch"), _glyph("ign")], Vector2(c.x, y), 17, Color(1, 1, 1, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 1000.0, 2)
		y += 34.0
	if car.water > 0.25 and car.dt.state == "running":
		_txt("WATER", Vector2(c.x, y), 22, Color("69b9ff"), HORIZONTAL_ALIGNMENT_CENTER, 300.0, 2)
		y += 30.0
	# floating messages
	for m in msgs:
		var col: Color = m[2]
		col.a = clampf(m[1] / 0.6, 0.0, 1.0)
		_txt(m[0], Vector2(c.x, y + 14.0), 22, col, HORIZONTAL_ALIGNMENT_CENTER, 1100.0, 4)
		y += 31.0
