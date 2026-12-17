class_name Hud
extends Control

var main: Node
var msgs: Array = [] # [text, time_left, color]
var font: Font
var _mini: Array = []


func _ready() -> void:
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func message(t: String, c := Color.WHITE, dur := 2.8) -> void:
	for m in msgs:
		if m[0] == t:
			m[1] = dur
			return
	msgs.push_front([t, dur, c])
	if msgs.size() > 4:
		msgs.pop_back()


func _process(delta: float) -> void:
	for m in msgs:
		m[1] -= delta
	msgs = msgs.filter(func(m): return m[1] > 0.0)
	queue_redraw()


func _text(t: String, pos: Vector2, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var x := pos.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= 300.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= 600.0
	draw_string_outline(font, Vector2(x, pos.y + sz * 0.35), t, align, 600.0, sz, 4, Color(0, 0, 0, col.a * 0.8))
	draw_string(font, Vector2(x, pos.y + sz * 0.35), t, align, 600.0, sz, col)


func _draw() -> void:
	var car: CarSim = main.car
	if car == null:
		return
	var d := car.dt
	var vs := size
	_tach(Vector2(vs.x - 175.0, vs.y - 205.0), 135.0, car, d)
	_pedals(Vector2(34.0, vs.y - 50.0), d)
	_info(car, d)
	_warnings(vs, car, d)
	_minimap(Vector2(vs.x - 125.0, 125.0), 105.0, car)


func _tach(c: Vector2, rad: float, car: CarSim, d: Drivetrain) -> void:
	var maxr := ceilf((d.redline + 1000.0) / 1000.0) * 1000.0
	draw_circle(c, rad + 14.0, Color(0, 0, 0, 0.55))
	var a0 := deg_to_rad(135.0)
	var span := deg_to_rad(270.0)
	draw_arc(c, rad, a0, a0 + span, 72, Color(1, 1, 1, 0.3), 3.0)
	var ar := a0 + span * d.redline / maxr
	draw_arc(c, rad - 5.0, ar, a0 + span, 32, Color(0.9, 0.12, 0.08), 9.0)
	var steps := int(maxr / 1000.0)
	for k in steps + 1:
		var ang := a0 + span * k * 1000.0 / maxr
		var dir := Vector2(cos(ang), sin(ang))
		draw_line(c + dir * (rad - 16.0), c + dir * rad, Color.WHITE, 3.0)
		_text(str(k), c + dir * (rad - 34.0), 18, Color(1, 1, 1, 0.9))
		if k < steps:
			var ah := a0 + span * (k + 0.5) * 1000.0 / maxr
			var dh := Vector2(cos(ah), sin(ah))
			draw_line(c + dh * (rad - 9.0), c + dh * rad, Color(1, 1, 1, 0.6), 2.0)
	var rpm := d.rpm()
	var an := a0 + span * clampf(rpm / maxr, 0.0, 1.03)
	draw_line(c, c + Vector2(cos(an), sin(an)) * (rad - 10.0), Color(1.0, 0.35, 0.08), 4.0)
	draw_circle(c, 9.0, Color(0.2, 0.2, 0.2))
	_text("x1000 rpm", c + Vector2(0, -42), 13, Color(1, 1, 1, 0.6))
	var gcol := Color(1, 0.3, 0.2) if d.gear == -1 else (Color(0.6, 0.8, 1.0) if d.gear == 0 else Color.WHITE)
	_text(d.gear_label(), c + Vector2(0, 46), 60, gcol)
	var mph: bool = main.settings["mph"]
	var spd := absf(car.u) * (2.23694 if mph else 3.6)
	_text("%d" % roundi(spd), c + Vector2(0, rad + 2.0), 40, Color.WHITE)
	_text("mph" if mph else "km/h", c + Vector2(0, rad + 30.0), 14, Color(1, 1, 1, 0.7))
	_text("%d rpm" % roundi(rpm), c + Vector2(0, 96), 15, Color(1, 1, 1, 0.75))
	# shift lights
	var start := d.redline - 1400.0
	for i in 7:
		var lit := rpm > start + i * 200.0
		var col := Color(0.2, 0.9, 0.3) if i < 3 else (Color(1.0, 0.8, 0.1) if i < 5 else Color(1.0, 0.15, 0.1))
		if d.fuel_cut and d.state == "running":
			col = Color(0.3, 0.5, 1.0) if fmod(Time.get_ticks_msec() / 80.0, 2.0) < 1.0 else Color(0.1, 0.1, 0.1)
			lit = true
		draw_circle(c + Vector2(-72.0 + i * 24.0, -rad - 34.0), 8.0, col if lit else Color(0.12, 0.12, 0.12, 0.85))


func _pedals(base: Vector2, d: Drivetrain) -> void:
	var hgt := 170.0
	var wdt := 34.0
	var inp: InputMgr = main.inp
	var vals := [inp.clutch, inp.brake, inp.throttle]
	var names := ["CLUTCH", "BRAKE", "GAS"]
	var keys := ["L2", "RS / A", "R2"]
	draw_rect(Rect2(base + Vector2(-14, -hgt - 46), Vector2(3 * 56 + 16, hgt + 94)), Color(0, 0, 0, 0.45))
	for i in 3:
		var x := base.x + i * 56.0
		var r := Rect2(x, base.y - hgt, wdt, hgt)
		draw_rect(r, Color(0.15, 0.15, 0.15, 0.9))
		var v: float = vals[i]
		var col := Color(0.25, 0.85, 0.35)
		if i == 1:
			col = Color(0.95, 0.25, 0.2)
		if i == 0:
			if d.gear == 0:
				col = Color(0.55, 0.55, 0.6)
			elif d.engagement >= 0.995:
				col = Color(0.3, 0.8, 0.4)
			elif d.engagement <= 0.0:
				col = Color(0.3, 0.55, 1.0)
			else:
				col = Color(1.0, 0.65, 0.1)
			if main.settings["bite_marker"]:
				var y_top := base.y - hgt * d.bite_start()
				var y_bot := base.y - hgt * clampf(d.bite - d.bite_width * 0.5, 0.0, 1.0)
				draw_rect(Rect2(x - 6, y_top, wdt + 12, y_bot - y_top), Color(1.0, 0.65, 0.1, 0.3))
				draw_line(Vector2(x - 8, y_top), Vector2(x + wdt + 8, y_top), Color(1.0, 0.7, 0.1), 2.0)
		draw_rect(Rect2(x, base.y - hgt * v, wdt, hgt * v), col)
		draw_rect(r, Color(1, 1, 1, 0.4), false, 1.5)
		_text(names[i], Vector2(x + wdt * 0.5, base.y + 14), 13, Color.WHITE)
		_text(keys[i], Vector2(x + wdt * 0.5, base.y + 30), 11, Color(1, 1, 1, 0.55))
		_text("%d%%" % roundi(v * 100.0), Vector2(x + wdt * 0.5, base.y - hgt - 12), 12, Color(1, 1, 1, 0.8))
	var et := "IN GEAR - ENGAGED"
	var ec := Color(0.4, 0.9, 0.5)
	if d.gear == 0:
		et = "NEUTRAL"
		ec = Color(0.7, 0.7, 0.75)
	elif d.engagement <= 0.0:
		et = "CLUTCH IN - FREE"
		ec = Color(0.45, 0.65, 1.0)
	elif d.engagement < 0.995:
		et = "BITING / SLIPPING %d%%" % roundi(d.engagement * 100.0)
		ec = Color(1.0, 0.7, 0.15)
	_text(et, Vector2(base.x + 74, base.y - hgt - 34), 14, ec)


func _info(car: CarSim, d: Drivetrain) -> void:
	var p := Vector2(24, 34)
	_text(car.spec["name"], p, 24, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	var st := "ENGINE OFF"
	var sc := Color(0.7, 0.7, 0.7)
	match d.state:
		"running":
			st = "ENGINE RUNNING"
			sc = Color(0.4, 0.95, 0.5)
		"cranking":
			st = "CRANKING..."
			sc = Color(1.0, 0.85, 0.3)
		"stalled":
			st = "STALLED"
			sc = Color(1.0, 0.3, 0.25)
	_text(st, p + Vector2(0, 28), 17, sc, HORIZONTAL_ALIGNMENT_LEFT)
	var inp: InputMgr = main.inp
	if inp.device < 0:
		if d.state == "off" or d.state == "stalled":
			_text("Hold Shift and press I to start",p+Vector2(0,56),16,Color("ffca6b"),HORIZONTAL_ALIGNMENT_LEFT)
		elif d.gear == 0 and absf(car.u)<0.5:
			_text("Shift + E for first gear, then ease onto W",p+Vector2(0,56),16,Color.WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	var rum := "Vibration %d%%" % roundi(main.settings["rumble"] * 100.0) if inp.device >= 0 else "Vibration: no controller"
	if inp.device >= 0:
		_text(inp.device_name + "   |   " + rum, p + Vector2(0, 52), 13, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_LEFT)
	var thumb := inp.layout == 0
	if inp.device >= 0 and d.state != "running" and d.state != "cranking":
		_text("Clutch in (L2) or neutral, then press %s to start the engine" % ("Y" if thumb else "X"), p + Vector2(0, 76), 14, Color(1, 0.9, 0.5), HORIZONTAL_ALIGNMENT_LEFT)
	elif inp.device >= 0 and d.gear == 0 and absf(car.u) < 0.5:
		_text("Clutch in (L2), %s for 1st gear, then ease the clutch out to the bite point" % ("B" if thumb else "R1"), p + Vector2(0, 76), 14, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_LEFT)
	if d.gear != 0:
		var factor := 0.621371 if main.settings.mph else 1.0
		var unit := "mph" if main.settings.mph else "km/h"
		var low := roundi(d.speed_at_rpm(d.gear,d.idle_rpm)*factor)
		var high := roundi(d.speed_at_rpm(d.gear,d.redline)*factor)
		_text("Idle to redline   %d - %d %s   /   %s" % [low,high,unit,"Coupled" if d.clutch_locked else "Clutch open" if d.engagement == 0 else "Slipping"],p+Vector2(0,103),15,Color("ffd485"),HORIZONTAL_ALIGNMENT_LEFT)
	var atmo: Atmosphere = main.atmo
	_text("%s   %s" % [atmo.clock_text(), Atmosphere.WEATHER_NAMES[atmo.weather]], Vector2(size.x - 125.0, 250.0), 16, Color(1, 1, 1, 0.8))


func _warnings(vs: Vector2, car: CarSim, d: Drivetrain) -> void:
	var cx := vs.x * 0.5
	var y := 70.0
	var blink := fmod(Time.get_ticks_msec() / 250.0, 2.0) < 1.0
	if d.state == "stalled":
		_text("STALLED", Vector2(cx, y), 44, Color(1.0, 0.25, 0.2))
		y += 40.0
		_text("Clutch in, then use the ignition or roll in gear and release the clutch", Vector2(cx, y), 16, Color(1, 1, 1, 0.85))
		y += 34.0
	if car.abs_timer > 0.0:
		_text("ABS", Vector2(cx, y), 24, Color("ffbd42"))
		y += 32.0
	if d.lug > 0.25:
		_text("LUGGING - DOWNSHIFT OR CLUTCH IN!", Vector2(cx, y), 28, Color(1.0, 0.6, 0.1, 1.0 if blink else 0.5))
		y += 36.0
	if d.over_rev:
		_text("OVER-REV!", Vector2(cx, y), 30, Color(1.0, 0.15, 0.1, 1.0 if blink else 0.4))
		y += 36.0
	for m in msgs:
		var col: Color = m[2]
		col.a = clampf(m[1] / 0.6, 0.0, 1.0)
		_text(m[0], Vector2(cx, y), 22, col)
		y += 30.0


func _minimap(c: Vector2, rad: float, car: CarSim) -> void:
	if _mini.is_empty():
		for pl in main.world.polylines:
			var pts: PackedVector2Array = pl["pts"]
			var simp := PackedVector2Array()
			for i in range(0, pts.size(), 5):
				simp.append(pts[i])
			if pl["closed"]:
				simp.append(pts[0])
			else:
				simp.append(pts[pts.size() - 1])
			_mini.append(simp)
	draw_circle(c, rad + 4.0, Color(0, 0, 0, 0.6))
	draw_circle(c, rad, Color("10202deb"))
	var sc := rad / 320.0
	var sy := sin(car.yaw)
	var cy := cos(car.yaw)
	var cp := Vector2(car.px, car.pz)
	for simp in _mini:
		var prev := Vector2.ZERO
		var prev_in := false
		for i in simp.size():
			var rel: Vector2 = simp[i] - cp
			var sp := c + Vector2(-(rel.x * cy - rel.y * sy), -(rel.x * sy + rel.y * cy)) * sc
			var inside := sp.distance_to(c) < rad - 2.0
			if i > 0 and inside and prev_in:
				draw_line(prev, sp, Color("627884"), 4.0)
			prev = sp
			prev_in = inside
	for npc in main.traffic.fleet:
		var rel: Vector2 = npc.pos - cp
		if rel.length() < 300:
			draw_circle(c-rel.rotated(car.yaw)*sc,1.85,Color("ffcb70"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 7), c + Vector2(-6, 7)]), Color(1.0, 0.35, 0.1))
	draw_arc(c, rad, 0, TAU, 64, Color(1, 1, 1, 0.5), 2.0)
