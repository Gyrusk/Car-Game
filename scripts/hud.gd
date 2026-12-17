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
	if int(main.settings.get("hud", 0)) == 2:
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
	_compass(Vector2(W * 0.5, 30.0), car)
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
		_txt("SHIFT UP", c + Vector2(0, -64), 15, accent, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 2)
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
	var inp: InputMgr = main.inp
	var caption := ""
	if d.state == "off" or d.state == "stalled":
		caption = "Shift + I to start" if inp.device < 0 else "LT + %s to start" % ("Y" if inp.layout == 0 else "X")
	elif d.state == "cranking":
		caption = "Starting engine..."
	elif d.gear == 0:
		caption = "Shift + E for first" if inp.device < 0 else "LT + %s for first" % ("B" if inp.layout == 0 else "RB")
	else:
		var factor: float = 0.621371 if main.settings.get("mph", false) else 1.0
		var unit: String = "mph" if main.settings.get("mph", false) else "km/h"
		var low: int = roundi(d.speed_at_rpm(d.gear, d.idle_rpm) * factor)
		var high: int = roundi(d.speed_at_rpm(d.gear, d.redline) * factor)
		var status := "Coupled" if d.clutch_locked else ("Clutch open" if d.engagement == 0.0 else "Slipping")
		caption = "%s  ·  %d - %d %s in gear %s" % [status, low, high, unit, d.gear_label()]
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
	_panel(Rect2(base - Vector2(14, 104), Vector2(256, 122)), PANEL, Color(0, 0, 0, 0), 8.0)
	for i in 3:
		var pos := base + Vector2(0, -76 + 27 * i)
		_txt(labels[i], pos, 12, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 100.0, 1)
		_bar(Rect2(pos + Vector2(66, -5), Vector2(116, 7)), levels[i], colors[i])
		_txt("%d%%" % roundi(levels[i] * 100.0), pos + Vector2(228, 0), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 80.0, 0)
		if i == 0 and main.settings.get("bite_marker", false):
			var zone := pos + Vector2(66 + 116 * (d.bite - d.bite_width * 0.5), -8)
			draw_rect(Rect2(zone, Vector2(116 * d.bite_width, 13)), Color("ffc045be"), false, 2.0)
	if d.clutch_heat > 0.5:
		var hot: float = clampf((d.clutch_heat - 0.5) / 0.6, 0.0, 1.0)
		_bar(Rect2(base + Vector2(66, 9), Vector2(116, 4)), hot, RED if hot > 0.35 else AMBER)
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
		_txt("Clutch in, then start the engine  —  or bump start by releasing the clutch while rolling", Vector2(c.x, y), 17, Color(1, 1, 1, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 1000.0, 2)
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
