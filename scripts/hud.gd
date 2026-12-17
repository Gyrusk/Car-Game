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
	_tach(Vector2(vs.x - 162.0, vs.y - 157.0), 115.0, car, d)
	_pedals(Vector2(34.0, vs.y - 50.0), d)
	_info(car, d)
	_warnings(vs, car, d)
	_minimap(Vector2(vs.x - 120.0, 118.0), 88.0, car)


func _tach(c: Vector2, rad: float, car: CarSim, d: Drivetrain) -> void:
	var maxr := ceilf((d.redline + 1000.0) / 1000.0) * 1000.0
	var begin := deg_to_rad(137)
	var sweep := deg_to_rad(266)
	var rpm := d.rpm()
	var filled := clampf(rpm/maxr,0,1)
	var accent := Color("ff5935") if rpm>d.redline-500 or d.lug>0.45 else Color("59f6d7")
	draw_circle(c,rad+9,Color("061424bb"),true,-1,true)
	draw_arc(c,rad,begin,begin+sweep,96,Color("eef4ff44"),6,true)
	draw_arc(c,rad,begin+sweep*d.redline/maxr,begin+sweep,24,Color("f64b38"),7,true)
	if filled>0:
		draw_arc(c,rad,begin,begin+sweep*filled,72,accent,7,true)
	for i in int(maxr/500.0)+1:
		var axis := Vector2.from_angle(begin+sweep*i*500/maxr)
		draw_line(c+axis*(rad-(13 if i%2==0 else 8)),c+axis*(rad-5),Color("ecf4ffbc"),2,true)
		if i%2==0:
			_text(str(i/2),c+axis*(rad-26),12,Color.WHITE)
	var mph: bool = main.settings.mph
	_text(str(roundi(absf(car.u)*(2.23694 if mph else 3.6))),c+Vector2(0,-16),64,Color.WHITE)
	_text("MPH" if mph else "KM/H",c+Vector2(0,26),13,Color("d8e8f3"))
	_text("%d RPM"%roundi(rpm),c+Vector2(0,48),14,Color.WHITE)
	draw_circle(c+Vector2(0,88),25,accent,true,-1,true)
	draw_string(font,c+Vector2(-25,98),d.gear_label(),HORIZONTAL_ALIGNMENT_CENTER,50,29,Color("081627"))
	if d.fuel_cut:
		_text("SHIFT",c+Vector2(0,-59),17,accent)


func _pedals(base: Vector2,d: Drivetrain) -> void:
	var inp: InputMgr = main.inp
	var levels := [inp.clutch,inp.brake,inp.throttle]
	var colors := [Color("69b9ff"),Color("ff704e"),Color("59f6d7")]
	var labels := ["CLUTCH","BRAKE","GAS"]
	draw_rect(Rect2(base-Vector2(12,81),Vector2(249,105)),Color("081625ca"))
	for i in 3:
		var pos := base+Vector2(0,-60+29*i)
		_text(labels[i],pos,12,Color.WHITE,HORIZONTAL_ALIGNMENT_LEFT)
		draw_rect(Rect2(pos+Vector2(64,-3),Vector2(114,6)),Color("ffffff42"))
		draw_rect(Rect2(pos+Vector2(64,-3),Vector2(114*levels[i],6)),colors[i])
		_text("%d%%"%roundi(levels[i]*100),pos+Vector2(225,0),13,Color.WHITE,HORIZONTAL_ALIGNMENT_RIGHT)
		if i==0 and main.settings.bite_marker:
			var zone := pos+Vector2(64+114*(d.bite-d.bite_width/2),-6)
			draw_rect(Rect2(zone,Vector2(114*d.bite_width,12)),Color("ffc045be"),false,2)


func _info(car: CarSim, d: Drivetrain) -> void:
	var p := Vector2(40,44)
	var inp: InputMgr = main.inp
	var caption := ""
	if d.state=="off" or d.state=="stalled":
		caption = "Shift + I to start" if inp.device<0 else "LT + %s to start"%("Y" if inp.layout==0 else "X")
	elif d.state=="cranking":
		caption = "Starting engine"
	elif d.gear==0:
		caption = "Shift + E for first" if inp.device<0 else "LT + %s for first"%("B" if inp.layout==0 else "RB")
	else:
		var factor := 0.621371 if main.settings.mph else 1.0
		var unit := "mph" if main.settings.mph else "km/h"
		var low := roundi(d.speed_at_rpm(d.gear,d.idle_rpm)*factor)
		var high := roundi(d.speed_at_rpm(d.gear,d.redline)*factor)
		var status := "Coupled" if d.clutch_locked else "Clutch open" if d.engagement==0 else "Slipping"
		caption = "%s    /    Idle to redline  %d - %d %s"%[status,low,high,unit]
	draw_rect(Rect2(p-Vector2(18,20),Vector2(350,69)),Color("071527bd"))
	draw_rect(Rect2(p-Vector2(18,20),Vector2(4,69)),Color("59f6d7"))
	_text(car.spec.name,p,22,Color.WHITE,HORIZONTAL_ALIGNMENT_LEFT)
	_text(caption,p+Vector2(0,27),15,Color("d9ecff"),HORIZONTAL_ALIGNMENT_LEFT)
	var atmo: Atmosphere = main.atmo
	_text("%s    %s"%[atmo.clock_text(),Atmosphere.WEATHER_NAMES[atmo.weather]],Vector2(size.x-120,228),15,Color.WHITE)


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
			draw_circle(c-rel.rotated(car.yaw)*sc,1.85,Color("ffc775"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6, 7), c + Vector2(-6, 7)]), Color("59f6d7"))
	draw_arc(c, rad, 0, TAU, 64, Color(1, 1, 1, 0.5), 2.0)
