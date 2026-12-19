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
var routes: Array[PackedVector2Array] = []
var bounds: Array[Rect2] = []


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
	_console()


# Cache simplified routes once. Skip distant roads and batch local lines on the atlas.
func _console() -> void:
	var origin := Vector2(car.px, car.pz)
	if routes.is_empty() and car.world is GameWorld:
		for road in car.world.polylines:
			var pts: PackedVector2Array = road.pts
			var route := PackedVector2Array()
			var box := Rect2(pts[0], Vector2.ZERO)
			for point in pts:
				if route.is_empty() or point.distance_squared_to(route[-1]) > 144.0:
					route.append(point)
					box = box.expand(point)
			route.append(pts[0] if road.closed else pts[-1])
			routes.append(route)
			bounds.append(box.grow(190.0))
	var center := Vector2(784, 116)
	var lines := PackedVector2Array()
	var axes := Transform2D(car.yaw, Vector2.ZERO)
	draw_rect(Rect2(644, 2, 278, 220), Color("132534"))
	for i in routes.size():
		if not bounds[i].has_point(origin):
			continue
		var prev := Vector2.ZERO
		var inside := false
		for point in routes[i]:
			var rel: Vector2 = axes * (origin - point)
			var valid := absf(rel.x) < 135 and absf(rel.y) < 99
			if valid and inside:
				lines.append(center + prev)
				lines.append(center + rel)
			prev = rel
			inside = valid
	if lines.size():
		draw_multiline(lines, Color("081624"), 12)
		draw_multiline(lines, Color("66889b"), 7)
	draw_circle(center, 24, Color("0c1829"))
	draw_colored_polygon(PackedVector2Array([center + Vector2(0,-19), center + Vector2(15,14), center + Vector2(0,7), center + Vector2(-15,14)]), accent)
	draw_rect(Rect2(646, 4, 270, 37), Color("0a1826"))
	# Vega has only a centre display. Keep speed and engine state visible with HUD off.
	if car.spec.id == "vega_120":
		_label("%d km/h" % roundi(car.speed_kmh()), 780, 22, 32, WHITE)
		draw_rect(Rect2(646, 180, 270, 42), Color("0a1826"))
		var stalled := car.dt.state == "stalled"
		_label("STALL" if stalled else "%d RPM" % roundi(car.dt.rpm()), 780, 202, 25, RED if stalled else accent)
	else:
		_label(car.spec.name.to_upper(), 782, 22, 21, WHITE)
	_label(car.dt.gear_label(), 971, 52, 53, accent)
	_label("FUEL", 971, 119, 20, GREY)
	var pct := car.fuel / float(car.spec.get("tank", 40))
	_label("%d%%" % roundi(100 * pct), 971, 151, 28)
	for i in 8:
		draw_rect(Rect2(932 + 10 * i, 182, 7, 17), accent if i < roundi(pct * 8) else Color("253242"))
