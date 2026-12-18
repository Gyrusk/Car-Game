extends Node2D
## Both physical displays share a 2D-only atlas. The left 640 pixels feed
## the binnacle, the right 384 the console. Nothing is rendered in chase view.
const WHITE := Color("edf5fc")
const GREY := Color("93aabe")
const RED := Color("ff5038")
const BG := Color("060b10")
const REFRESH := 1.0 / 24.0
var car: CarSim
var accent: Color
var timer := 0.0
var active := false


func bind(c: CarSim) -> void:
	car = c
	accent = Color("ffc266") if car.spec.diesel else Color("60dbf7")


func update_panel(visible_in_car: bool, delta: float) -> void:
	if not visible_in_car:
		active = false
		return
	timer -= delta
	if timer <= 0.0 or not active:
		timer = REFRESH
		active = true
		queue_redraw()
		(get_parent() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


func _label(s: String, x: float, y: float, pt: int, col: Color = WHITE) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x - 160, y + pt * 0.34),
		s, HORIZONTAL_ALIGNMENT_CENTER, 320, pt, col)


func _gauge(x: float, value: float, limit: int, intervals: int, unit: String, redline: float) -> void:
	var c := Vector2(x, 112)
	var a := PI * 0.77
	var sweep := PI * 1.46
	var needle := a + sweep * clampf(value / limit, 0.0, 1.0)
	draw_circle(c, 107.0, Color("19232e"))
	draw_circle(c, 102.0, BG)
	draw_arc(c, 101, a, a + sweep, 80, GREY, 2.0, true)
	draw_arc(c, 97, a, needle, 64, accent, 4.0, true)
	if redline < limit:
		draw_arc(c, 99, a + sweep * redline / limit, a + sweep, 24, RED, 7.0, true)
	for i in intervals * 4 + 1:
		var f := float(i) / (intervals * 4)
		var dir := Vector2.from_angle(a + sweep * f)
		var major := i % 4 == 0
		var col := RED if f * limit >= redline else WHITE
		draw_line(c + dir * 94, c + dir * (83 if major else 90), col, 2.5 if major else 1.5, true)
		if major:
			var p := c + dir * 68
			_label(str(roundi(f * limit)), p.x, p.y, 18, col)
	_label(unit, x, 174, 17, GREY)
	var d := Vector2.from_angle(needle)
	draw_line(c - d * 14, c + d * 90, RED, 4.0, true)
	draw_circle(c, 10, WHITE)
	draw_circle(c, 7, Color("394452"))


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1024, 224), BG)
	var engine := car.dt
	if engine.state == "off":
		return
	var speed := car.speed_kmh()
	var max_rev := ceili(engine.redline / 1000.0) + 1
	_gauge(112, engine.rpm() / 1000.0, max_rev, max_rev, "x1000", engine.redline / 1000.0)
	_gauge(528, speed, 200, 10, "km/h", 201.0)
	_label(str(roundi(speed)), 320, 63, 69)
	_label("km/h", 320, 110, 22, GREY)
	_label(engine.gear_label(), 320, 164, 46, accent)
	if engine.state == "stalled":
		_label("STALL", 320, 202, 21, RED)
	elif car.lights_on:
		_label("HIGH" if car.high_beam else "LOW", 320, 202, 18, accent)
	draw_rect(Rect2(650, 7, 364, 48), Color("152430"))
	_label(car.spec.name.to_upper(), 832, 30, 26, accent)
	_label(str(roundi(speed)), 748, 108, 67)
	_label("km/h", 748, 152, 21, GREY)
	draw_line(Vector2(827, 72), Vector2(827, 161), GREY, 1.0)
	_label("%d" % roundi(engine.rpm()), 919, 98, 42)
	_label("RPM", 919, 144, 21, GREY)
	var pct := car.fuel / float(car.spec.get("tank", 40))
	_label("E", 677, 194, 19)
	_label("F", 987, 194, 19)
	for i in 22:
		draw_rect(Rect2(701 + 12 * i, 187, 9, 14), accent if i < roundi(pct * 22) else Color("253242"))
