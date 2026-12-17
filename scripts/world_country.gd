extends RefCounted
## Countryside & highway dressing: medians, barriers, street lights, toll plaza,
## petrol pumps, dhaba/garage/dealership, roundabouts, river bridges, railway crossing,
## elevated metro viaduct + stations, ghat road viewpoint, lake ghats/boating, village,
## paddy fields, gated communities and roadside signboards/hoardings.

const Assets = preload("res://scripts/world_assets.gd")
const GhatY := 86.0

var w: GameWorld
var rng := RandomNumberGenerator.new()
var ch: RefCounted
var gch: RefCounted
var dch: RefCounted
var _props := {}
var _city_fn: RefCounted


func _c(h: String) -> Color:
	return Color(h).srgb_to_linear()


func _init() -> void:
	pass


func build(world: GameWorld) -> void:
	w = world
	rng.seed = 55123
	ch = w.chunk_structure
	gch = w.chunk_ground
	dch = w.chunk_detail
	_city_fn = w._city_fn
	_highways()
	_toll_plaza()
	_petrol_pump(Vector3(305.0, 0.0, -25.0), 0.0)
	_petrol_pump(Vector3(25.0, 0.0, 318.0), PI * 0.5)
	_roadside_businesses()
	_roundabouts()
	_bridges()
	_railway()
	_metro()
	_ghat_viewpoint()
	_lake()
	_village()
	_fields()
	_gated_communities()
	_flush_props()


# ------------------------------------------------------------------ helpers

func _box(key: String, c: Vector3, size: Vector3, yaw: float, col: Color, col_top = null, skip_bottom := true) -> void:
	ch.obox(key, c, size, yaw, col, col_top, skip_bottom)


func _q(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	ch.quad(key, a, b, c, d, col, n)


func _sign_quad(key: String, center: Vector3, normal: Vector3, wd: float, ht: float, uv: Rect2, shade := 1.0) -> void:
	var n := normal.normalized()
	var fwd := -n
	var r := fwd.cross(Vector3.UP).normalized()
	var u := Vector3.UP
	var tl := center - r * wd * 0.5 + u * ht * 0.5
	var tr := center + r * wd * 0.5 + u * ht * 0.5
	var br := center + r * wd * 0.5 - u * ht * 0.5
	var bl := center - r * wd * 0.5 - u * ht * 0.5
	var sc := Color(shade, shade, shade)
	ch.quad_uv(key, tl, tr, br, bl, n, sc, Vector2(uv.position.x, uv.position.y), Vector2(uv.end.x, uv.position.y), Vector2(uv.end.x, uv.end.y), Vector2(uv.position.x, uv.end.y))


func _board(center: Vector3, normal: Vector3, idx: int, wd := 4.4) -> void:
	_sign_quad("board", center, normal, wd, wd * 0.25, Assets.board_uv(idx))
	# thin backing frame
	var n := normal.normalized()
	var fwd := -n
	var r := fwd.cross(Vector3.UP).normalized()
	var yaw := atan2(r.z, r.x)
	ch.obox("tin", center - n * 0.06, Vector3(wd + 0.14, wd * 0.25 + 0.14, 0.08), -yaw, Color(0.25, 0.27, 0.29))
	for side: float in [-1.0, 1.0]:
		var p := center + r * side * wd * 0.34 - n * 0.12
		ch.cyl("tin", Vector3(p.x, center.y - wd * 0.125 - 3.0, p.z), 0.07, 0.06, wd * 0.25 + 3.1, 6, Color(0.3, 0.32, 0.34), true)


func _hoarding(pos: Vector3, normal: Vector3, idx: int, wd := 9.6) -> void:
	var ht := wd * 0.5
	var nrm := normal.normalized()
	var fwd := -nrm
	var r := fwd.cross(Vector3.UP).normalized()
	var yaw := atan2(r.z, r.x)
	var center := pos + Vector3(0, 6.0 + ht * 0.5, 0)
	_sign_quad("hoarding", center, nrm, wd, ht, Assets.hoard_uv(idx))
	# frame + back
	ch.obox("tin", center - nrm * 0.14, Vector3(wd + 0.5, ht + 0.4, 0.2), -yaw, Color(0.22, 0.24, 0.26))
	for side: float in [-1.0, 1.0]:
		var p := pos + r * side * wd * 0.3
		ch.cyl("concrete", p, 0.3, 0.22, 6.0 + ht * 0.5, 6, Color(0.42, 0.41, 0.39), true)
	# catwalk rail & spot lamps
	ch.obox("tin", center + Vector3(0, -ht * 0.5 - 0.2, 0) + nrm * 0.35, Vector3(wd + 0.3, 0.1, 0.6), -yaw, Color(0.28, 0.3, 0.32))
	for k in 3:
		var lp := center + r * (k - 1) * wd * 0.3 - nrm * 0.55 + Vector3(0, -ht * 0.5 - 0.15, 0)
		_glass_point(lp, 0.28, Color(1.0, 0.86, 0.62), 2.0)


func _glass_face(center: Vector3, normal: Vector3, wd: float, ht: float, col: Color, rnd: float, typ := 0.0) -> void:
	var n := normal.normalized()
	var fwd := -n
	var r := fwd.cross(Vector3.UP).normalized()
	var u := Vector3.UP
	var tl := center - r * wd * 0.5 + u * ht * 0.5
	var tr := center + r * wd * 0.5 + u * ht * 0.5
	var br := center + r * wd * 0.5 - u * ht * 0.5
	var bl := center - r * wd * 0.5 - u * ht * 0.5
	ch.quad_uv("glass", tl, tr, br, bl, n, col, Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(typ, rnd))


## Small glowing box (lamp globes, neon) built from 6 glass faces with type 2.
func _glass_point(center: Vector3, sz: float, col: Color, typ := 2.0) -> void:
	var hs := sz * 0.5
	for d in [[Vector3(1, 0, 0), Vector3(0, 0, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 0)], [Vector3(0, 0, 1), Vector3(0, 0, 1)], [Vector3(0, 0, -1), Vector3(0, 0, -1)]]:
		var n: Vector3 = d[0]
		_glass_face(center + n * hs, n, sz, sz, col, 0.5, typ)


func _prop(type: String, xf: Transform3D) -> void:
	if not _props.has(type):
		_props[type] = []
	_props[type].append(xf)


func _flush_props() -> void:
	for type in _props:
		var xfs: Array = _props[type]
		var mesh: Mesh = Assets.glb_mesh("props/%s.glb" % type)
		if mesh == null:
			continue
		var mmi := Assets.multimesh(w, mesh, xfs, null, 420.0 if type == "street_light" else 230.0, 25.0, type != "street_light", [], "cprop_" + type)
		if type == "street_light":
			mmi.lod_bias = 1.4
	_props.clear()


func _simple_lamp(pos: Vector3, col: Color, energy: float, radius: float, height := 4.2, pole := true) -> void:
	if pole:
		ch.cyl("tin", pos, 0.09, 0.06, height, 6, Color(0.16, 0.17, 0.18), true)
		ch.cyl("tin", pos + Vector3(0, height - 0.1, 0), 0.24, 0.1, 0.2, 6, Color(0.16, 0.17, 0.18), true)
	_glass_point(pos + Vector3(0, height + 0.14, 0), 0.34, Color(1.0, 0.82, 0.55), 1.0)
	w.lamp_sites.append([pos + Vector3(0, height - 0.1, 0), col, energy, radius])


# --------------------------------------------------------------- highways --

func _highways() -> void:
	var dirs := [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
	for dir in dirs:
		var dv: Vector2 = dir
		var ang := dv.angle()
		var perp := Vector2(-dv.y, dv.x)
		var ring_cross: float = w.ring_r(ang)
		var yaw_road := atan2(dv.x, dv.y)
		var r := 254.0
		var li := 0
		while r < 990.0:
			var r1 := minf(r + 8.0, 992.0)
			var mid := (r + r1) * 0.5
			var seg_len := r1 - r
			var p := dv * mid
			var ys: float = w.height(p.x, p.y) + 0.14
			var near_junction: bool = absf(mid - ring_cross) < 19.0 or (dv.x > 0.9 and mid > 848.0 and mid < 926.0)
			var near_city := mid < 264.0
			if not near_junction and not near_city:
				# median: concrete curb + lawn strip + clipped shrubs
				ch.obox("concrete", Vector3(p.x, ys + 0.1, p.y), Vector3(1.9, 0.28, seg_len + 0.04), yaw_road, Color(0.68, 0.66, 0.62), Color(0.74, 0.72, 0.68))
				ch.obox("lawn", Vector3(p.x, ys + 0.22, p.y), Vector3(1.35, 0.22, seg_len - 0.3), yaw_road, Color(0.55, 0.72, 0.42), Color(0.62, 0.8, 0.48))
				if li % 3 == 0:
					w.shrub_spots.append([Vector3(p.x, ys + 0.34, p.y), rng.randf_range(0.45, 0.68)])
				# crash barriers on outer edges
				for side: float in [-1.0, 1.0]:
					var bp := Vector3(p.x + perp.x * side * 9.25, ys + 0.68, p.y + perp.y * side * 9.25)
					ch.obox("tin", bp, Vector3(0.1, 0.34, seg_len + 0.04), yaw_road, Color(0.62, 0.65, 0.68))
					ch.obox("tin", bp + Vector3(0, -0.18, 0), Vector3(0.14, 0.1, seg_len + 0.04), yaw_road, Color(0.5, 0.52, 0.55))
					if li % 2 == 0:
						var post := Vector3(bp.x, ys + 0.32, bp.z)
						# find terrain y at post
						var gy: float = w.height(bp.x, bp.z)
						ch.obox("tin", Vector3(post.x, (gy + ys + 0.85) * 0.5, post.z), Vector3(0.14, maxf(0.6, ys + 0.86 - gy), 0.14), yaw_road, Color(0.42, 0.45, 0.48))
			if not near_junction and not near_city and li % 6 == 0:
				# highway street light (double-arm look via alternating sides), arm over carriageway
				var side2 := 1.0 if (li / 6) % 2 == 0 else -1.0
				var lp := dv * (mid + 2.0) + perp * side2 * 10.0
				var ly: float = w.height(lp.x, lp.y)
				var to_road := -perp * side2
				var lyaw := atan2(to_road.x, to_road.y)
				_prop("street_light", Transform3D(Basis(Vector3.UP, lyaw), Vector3(lp.x, ly, lp.y)))
				var site := Vector3(lp.x + to_road.x * 1.4, ly + 8.4, lp.y + to_road.y * 1.4)
				w.lamp_sites.append([site, Color("ffb066"), 3.3, 25.0])
			# highway direction boards & hoardings
			if not near_junction and not near_city and absf(mid - 330.0) < 4.5:
				var bp2 := p - perp * 11.2
				var by: float = w.height(bp2.x, bp2.y)
				var idx := 1 if dv.x > 0.9 else (0 if dv.x < -0.9 else (5 if dv.y > 0.5 else 0))
				_board(Vector3(bp2.x, by + 3.6, bp2.y), Vector3(-dv.x, 0.08, -dv.y), idx)
			if not near_junction and not near_city and (absf(mid - 420.0) < 4.5 or absf(mid - 610.0) < 4.5):
				var side3 := 1.0 if int(mid) % 2 == 0 else -1.0
				var hp := p + perp * side3 * 13.0
				var hy: float = w.height(hp.x, hp.y)
				_hoarding(Vector3(hp.x, hy, hp.y), Vector3(-perp.x * side3 - dv.x * 0.12, 0.0, -perp.y * side3 - dv.y * 0.12), rng.randi() % 4)
			r = r1
			li += 1
	# avenue signboards near city edge
	_board(Vector3(268.0, w.height(268.0, -11.0) + 3.4, -11.0), Vector3(-1, 0.06, 0), 8)
	_board(Vector3(268.0, w.height(268.0, 11.0) + 3.4, 11.0), Vector3(1, 0.06, 0), 26)


func _road_marking_strip(x0: float, z0: float, x1: float, z1: float, y: float, col: Color) -> void:
	gch.quad("paint", Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), col, Vector3.UP)


# -------------------------------------------------------------- toll plaza -

func _toll_plaza() -> void:
	var cx := 886.0
	w.paved_rects.append(Rect2(856.0, -12.5, 58.0, 25.0))
	# extra shoulders / lanes
	for side: float in [-1.0, 1.0]:
		ch.obox("wall", Vector3(cx, 0.1, side * 9.9), Vector3(30.0, 0.16, 2.8), 0.0, Color(0.06, 0.06, 0.065))
		ch.obox("concrete", Vector3(cx, 0.2, side * 11.5), Vector3(30.0, 0.28, 0.35), 0.0, Color(0.72, 0.7, 0.66))
	# canopy
	ch.obox("wall", Vector3(cx, 6.55, 0.0), Vector3(26.0, 0.7, 25.0), 0.0, Color(0.84, 0.84, 0.82), Color(0.9, 0.9, 0.88))
	ch.obox("wall", Vector3(cx, 6.15, 0.0), Vector3(26.3, 0.32, 25.3), 0.0, _c("e07a2c"))
	ch.obox("concrete", Vector3(cx, 6.93, 0.0), Vector3(26.2, 0.1, 25.2), 0.0, Color(0.7, 0.7, 0.68))
	# fascia signs facing approaching traffic (-X) and opposite (+X)
	_sign_quad("board", Vector3(cx - 13.1, 6.55, 0.0), Vector3(-1, 0, 0), 11.0, 2.75, Assets.board_uv(31))
	_sign_quad("board", Vector3(cx + 13.1, 6.55, 0.0), Vector3(1, 0, 0), 11.0, 2.75, Assets.board_uv(31))
	# under-canopy lights
	for lx in [-8.0, -2.5, 3.0, 8.5]:
		for lz in [-7.0, 0.0, 7.0]:
			_glass_point(Vector3(cx + lx, 6.02, lz), 0.38, Color(1.0, 0.9, 0.72), 1.0)
			if lx == -2.5 or lx == 3.0:
				w.lamp_sites.append([Vector3(cx + lx, 5.6, lz * 1.2), Color("fff0d0"), 2.0, 16.0])
	# islands & booths (median island extended + lane separators + shoulders)
	var islands := [0.0, -4.6, 4.6, -10.4, 10.4]
	for iz in islands:
		var zw: float = 1.25 if iz != 0.0 else 2.0
		ch.obox("concrete", Vector3(cx, 0.32, iz), Vector3(16.0, 0.5, zw + 0.6), 0.0, Color(0.74, 0.72, 0.68), Color(0.82, 0.8, 0.76))
		ch.obox("concrete", Vector3(cx, 0.62, iz), Vector3(15.4, 0.14, zw + 0.2), 0.0, Color(0.84, 0.82, 0.78))
		# cabin
		ch.obox("wall", Vector3(cx, 1.85, iz), Vector3(3.4, 2.3, 1.5 if iz != 0.0 else 2.2), 0.0, Color(0.9, 0.9, 0.88), Color(0.2, 0.45, 0.7))
		ch.obox("concrete", Vector3(cx, 3.08, iz), Vector3(3.8, 0.16, 2.0 if iz != 0.0 else 2.6), 0.0, _c("1f5f9a"))
		_glass_face(Vector3(cx - 1.72, 2.05, iz), Vector3(-1, 0, 0), 1.1, 1.2, Color(1.0, 0.86, 0.62), rng.randf(), 1.0)
		_glass_face(Vector3(cx + 1.72, 2.05, iz), Vector3(1, 0, 0), 1.1, 1.2, Color(1.0, 0.86, 0.62), rng.randf(), 1.0)
		# boom barrier across each lane
		for lane_z in ([iz - 2.3, iz + 2.3] if iz != 0.0 else [-2.3, 2.3]):
			var lz2: float = clampf(lane_z, -9.4, 9.4) if iz == 0.0 else lane_z
			if absf(lz2) > 9.6:
				continue
			ch.obox("tin", Vector3(cx - 6.0, 1.15, lz2), Vector3(0.14, 0.14, 2.1), 0.0, _c("c8281e"))
			ch.obox("tin", Vector3(cx - 6.0, 1.15, lz2 - 0.55), Vector3(0.15, 0.15, 0.5), 0.0, Color(0.92, 0.92, 0.9))
		# canopy columns
		for s: float in [-1.0, 1.0]:
			ch.cyl("concrete", Vector3(cx + s * 9.5, 0.4, iz), 0.34, 0.3, 5.8, 8, Color(0.8, 0.8, 0.78), true)
		w.boxes.append(Rect2(cx - 8.2, iz - zw * 0.5 - 0.3, 16.4, zw + 0.6))
	# speed breakers (physics + visual) before/after the plaza on both carriageways
	for bx in [870.0, 902.0]:
		for side: float in [-1.0, 1.0]:
			w.add_bump(bx, side * 4.75, Vector2(1, 0), 1.15, 3.9, 0.07)
			for k in 8:
				var z0 := side * 4.75 - 3.9 + k * 0.975
				var col := _c("f0bd1e") if k % 2 == 0 else _c("1c1d1f")
				gch.quad("paint", Vector3(bx - 0.75, 0.15, z0), Vector3(bx + 0.75, 0.15, z0), Vector3(bx + 0.75, 0.22, z0 + 0.975), Vector3(bx - 0.75, 0.22, z0 + 0.975), col, Vector3(-1, 0.3, 0).normalized())
	# lane paint guides
	var yellow: Color = _c("e8b81f")
	for lz in [-2.3, 6.8, 2.3, -6.8]:
		_road_marking_strip(cx - 13.0, lz - 0.08, cx + 13.0, lz + 0.08, 0.145, yellow)
	# sign & barrier props near plaza
	_board(Vector3(832.0, w.height(832.0, -10.5) + 3.5, -10.5), Vector3(-1, 0.05, 0), 8)
	_prop("road_barrier", Transform3D(Basis(Vector3.UP, 0.1), Vector3(864.0, 0.14, -10.6)))
	_prop("road_barrier", Transform3D(Basis(Vector3.UP, -0.1), Vector3(908.0, 0.14, 10.6)))
	_prop("speed_limit_sign", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(862.0, 0.14, -11.6)))


# -------------------------------------------------------------- petrol pump

func _petrol_pump(center: Vector3, yaw: float) -> void:
	var frame := Transform3D(Basis(Vector3.UP, yaw), center)
	var concrete := Color(0.7, 0.68, 0.64)
	# work in world axes for axis aligned pumps (yaw 0 or PI/2)
	var along := Vector3(cos(yaw), 0, -sin(yaw))  # local X in world
	var away := Vector3(sin(yaw), 0, cos(yaw))    # local Z in world
	# apron (covers forecourt + driveway to road edge on the -away side)
	var apron_c := center - away * 3.0
	ch.obox("street", Vector3(apron_c.x, center.y + 0.03, apron_c.z), Vector3(30.0, 0.2, 29.0), yaw, Color(0.88, 0.86, 0.82), Color(0.92, 0.9, 0.86))
	var pc := Vector2(apron_c.x, apron_c.z)
	w.paved_rects.append(Rect2(pc.x - 15.0, pc.y - 15.0, 30.0, 30.0))
	if absf(away.x) < 0.5:
		# road along X: extend paved rect toward road
		var rz := center.z - 15.0 if away.z < 0.0 else center.z + 15.0
		var rmin := minf(apron_c.z - 15.0, rz) if away.z > 0.0 else minf(apron_c.z - 15.0, -12.0)
	# simpler: explicit paved rect from apron to road
	if absf(away.z) > 0.5:
		var z_near: float = center.z + away.z * 12.5
		var z_road: float = 0.0 if center.z < 0.0 else center.z - absf(center.z - 318.0) * 0.0
		w.paved_rects.append(Rect2(center.x - 15.0, minf(center.z - 12.5, center.z + away.z * 12.5), 30.0, absf(center.z + away.z * 12.5 - center.z) + 0.0))
	var base_pos := Vector3(center.x, center.y, center.z)
	# canopy: 4 pillars + deck
	for px in [-7.5, 7.5]:
		for pz in [-5.0, 5.0]:
			var wp := frame * Vector3(px, 0.0, pz)
			ch.cyl("wall", Vector3(wp.x, center.y, wp.z), 0.34, 0.3, 5.3, 8, Color(0.88, 0.88, 0.86), true)
			w._add_obstacle_circle(wp.x, wp.z, 0.5)
	var deck_c := frame * Vector3(0, 5.55, 0)
	ch.obox("wall", Vector3(deck_c.x, deck_c.y, deck_c.z), Vector3(21.5, 0.72, 11.6), yaw, Color(0.9, 0.9, 0.88), Color(0.94, 0.94, 0.92))
	ch.obox("wall", Vector3(deck_c.x, deck_c.y - 0.42, deck_c.z), Vector3(21.8, 0.34, 11.9), yaw, _c("d84315"))
	# under-canopy lights & shop sign on fascia
	for lx in [-6.0, 0.0, 6.0]:
		var lp := frame * Vector3(lx, 5.1, 0.0)
		_glass_point(Vector3(lp.x, lp.y, lp.z), 0.42, Color(1.0, 0.92, 0.75), 1.0)
		w.lamp_sites.append([Vector3(lp.x, lp.y - 0.4, lp.z), Color("fff2d8"), 2.2, 17.0])
	var fascia_p := frame * Vector3(0.0, 5.55, -5.95)
	_sign_quad("sign", Vector3(fascia_p.x, fascia_p.y, fascia_p.z), -away, 10.5, 0.95, Assets.sign_uv(73))
	# pump islands + dispensers
	for ix in [-4.0, 4.0]:
		var ic := frame * Vector3(ix, 0.2, 0.0)
		ch.obox("concrete", Vector3(ic.x, center.y + 0.22, ic.z), Vector3(1.35, 0.3, 6.4), yaw, concrete, Color(0.82, 0.8, 0.76))
		for k in 2:
			var dz := -1.7 + k * 3.4
			var dc := frame * Vector3(ix, 1.15, dz)
			ch.obox("wall", Vector3(dc.x, dc.y, dc.z), Vector3(0.62, 1.65, 0.9), yaw, _c("c8281e"), Color(0.92, 0.92, 0.9))
			ch.obox("wall", Vector3(dc.x, dc.y + 0.55, dc.z), Vector3(0.68, 0.42, 0.96), yaw, Color(0.92, 0.92, 0.9))
		var p0 := frame * Vector3(ix - 0.75, 0.0, -3.3)
		var p1 := frame * Vector3(ix + 0.75, 0.0, 3.3)
		w.boxes.append(Rect2(minf(p0.x, p1.x), minf(p0.z, p1.z), absf(p1.x - p0.x), absf(p1.z - p0.z)))
	# convenience store at the back (+Z side = away)
	var st_c := frame * Vector3(0.0, 2.2, 8.6)
	ch.obox("wall", Vector3(st_c.x, center.y + 2.2, st_c.z), Vector3(15.0, 4.4, 6.2), yaw, _c("efe6d0"), concrete * 0.85)
	ch.obox("concrete", Vector3(st_c.x, center.y + 4.55, st_c.z), Vector3(15.4, 0.3, 6.6), yaw, _c("d84315"))
	# store front faces -away (toward canopy)
	var sf := frame * Vector3(0.0, 1.7, 5.46)
	_glass_face(Vector3(sf.x, center.y + 1.75, sf.z), -away, 12.6, 2.7, Color(0.85, 0.92, 1.0), rng.randf(), 1.0)
	var sg := frame * Vector3(0.0, 4.1, 5.4)
	_sign_quad("sign", Vector3(sg.x, center.y + 4.05, sg.z), -away, 11.5, 1.0, Assets.sign_uv(73))
	var c0 := frame * Vector3(-7.5, 0.0, 5.5)
	var c1 := frame * Vector3(7.5, 0.0, 11.7)
	w.boxes.append(Rect2(minf(c0.x, c1.x), minf(c0.z, c1.z), absf(c1.x - c0.x), absf(c1.z - c0.z)))
	# roadside price board on a pole near the road
	var bp := frame * Vector3(-11.5, 0.0, -10.0)
	_board(Vector3(bp.x, center.y + 3.4, bp.z), (-away + Vector3(-0.35, 0, 0)).normalized(), 15, 5.0)
	# air/water stand + bins
	var aw := frame * Vector3(10.5, 0.0, 6.5)
	ch.obox("wall", Vector3(aw.x, center.y + 0.8, aw.z), Vector3(0.9, 1.6, 0.7), yaw, _c("1f5f9a"))
	w._add_obstacle_circle(aw.x, aw.z, 0.6)


# ------------------------------------------------------- roadside business -

func _roadside_businesses() -> void:
	# ---- Highway Dhaba (north side of +x highway) ----
	var dc := Vector3(432.0, 0.0, -24.0)
	var dy: float = w.height(dc.x, dc.z)
	w.paved_rects.append(Rect2(dc.x - 14.0, dc.z - 9.0, 28.0, 20.0))
	ch.obox("wall", Vector3(dc.x, dy + 0.06, dc.z), Vector3(26.0, 0.16, 19.0), 0.0, Color(0.34, 0.28, 0.2), Color(0.3, 0.25, 0.18))
	# hut body: back wall + side walls, open front (south side toward road)
	ch.obox("wall", Vector3(dc.x, dy + 1.9, dc.z + 5.6), Vector3(13.0, 3.8, 0.4), 0.0, _c("d9b98c"), _c("b5532a"))
	ch.obox("wall", Vector3(dc.x - 6.3, dy + 1.9, dc.z), Vector3(0.4, 3.8, 11.0), 0.0, _c("cfa878"))
	ch.obox("wall", Vector3(dc.x + 6.3, dy + 1.9, dc.z), Vector3(0.4, 3.8, 11.0), 0.0, _c("cfa878"))
	# thatched roof (sloped thin boxes, two tiers)
	ch.obox("wall", Vector3(dc.x, dy + 4.15, dc.z + 0.4), Vector3(14.6, 0.28, 9.6), 0.0, _c("8a6a34"), _c("9c7a3e"))
	ch.obox("wall", Vector3(dc.x, dy + 4.55, dc.z + 3.4), Vector3(13.6, 0.3, 6.4), 0.0, _c("80602e"), _c("947238"))
	for px in [-5.8, -1.9, 1.9, 5.8]:
		ch.cyl("wall", Vector3(dc.x + px, dy + 0.1, dc.z - 4.6), 0.16, 0.14, 3.9, 6, _c("5a4028"), true)
		w._add_obstacle_circle(dc.x + px, dc.z - 4.6, 0.28)
	# charpai cots & tables under the roof
	for cx in [-3.8, 0.0, 3.8]:
		ch.obox("brick", Vector3(dc.x + cx, dy + 0.52, dc.z - 0.8), Vector3(1.9, 0.14, 2.9), 0.0, _c("8a6a44"))
		for lx in [-0.75, 0.75]:
			for lz in [-1.25, 1.25]:
				ch.obox("brick", Vector3(dc.x + cx + lx, dy + 0.25, dc.z - 0.8 + lz), Vector3(0.12, 0.5, 0.12), 0.0, _c("6a4e30"))
	# sign on roof front
	_sign_quad("sign", Vector3(dc.x, dy + 4.75, dc.z - 5.05), Vector3(0, 0.08, -1), 10.5, 1.15, Assets.sign_uv(57))
	ch.obox("wall", Vector3(dc.x, dy + 4.75, dc.z - 4.95), Vector3(10.7, 1.3, 0.12), 0.0, _c("7a1a12"))
	w.boxes.append(Rect2(dc.x - 6.6, dc.z - 1.3, 13.2, 7.2))
	_hoarding(Vector3(dc.x + 17.0, dy, dc.z + 2.0), Vector3(0.15, 0, -1), 1, 9.2)
	_prop("tractor", Transform3D(Basis(Vector3.UP, 0.5), Vector3(dc.x - 12.0, dy + 0.1, dc.z + 1.0)) * Assets.fit_dims(Assets.glb_mesh("props/tractor.glb"), Vector3(2.4, 3.1, 4.7)))
	_prop("trailer", Transform3D(Basis(Vector3.UP, 0.5), Vector3(dc.x - 15.0, dy + 0.1, dc.z - 2.0)) * Assets.fit_dims(Assets.glb_mesh("props/trailer.glb"), Vector3(2.3, 2.2, 5.8)))
	# ---- Garage & tyre shop ----
	var gc := Vector3(366.0, 0.0, -22.0)
	var gy: float = w.height(gc.x, gc.z)
	w.paved_rects.append(Rect2(gc.x - 12.0, gc.z - 10.0, 24.0, 19.0))
	ch.obox("street", Vector3(gc.x, gy + 0.05, gc.z - 0.5), Vector3(22.0, 0.16, 17.0), 0.0, Color(0.6, 0.6, 0.58))
	ch.obox("wall", Vector3(gc.x, gy + 2.5, gc.z + 5.4), Vector3(15.0, 5.0, 0.4), 0.0, _c("9fb5bd"), _c("7f979f"))
	ch.obox("wall", Vector3(gc.x - 7.3, gy + 2.5, gc.z), Vector3(0.4, 5.0, 11.0), 0.0, _c("8ea6ae"))
	ch.obox("wall", Vector3(gc.x + 7.3, gy + 2.5, gc.z), Vector3(0.4, 5.0, 11.0), 0.0, _c("8ea6ae"))
	ch.obox("tin", Vector3(gc.x, gy + 5.2, gc.z - 0.3), Vector3(16.4, 0.18, 12.6), 0.0, Color(0.62, 0.65, 0.68), Color(0.5, 0.53, 0.56))
	ch.obox("wall", Vector3(gc.x, gy + 5.35, gc.z - 6.5), Vector3(16.6, 0.5, 0.2), 0.0, _c("1f5f9a"))
	_sign_quad("sign", Vector3(gc.x, gy + 5.35, gc.z - 6.62), Vector3(0, 0, -1), 11.0, 1.1, Assets.sign_uv(87))
	for px in [-6.8, 6.8]:
		ch.obox("tin", Vector3(gc.x + px, gy + 2.6, gc.z - 5.2), Vector3(0.22, 5.2, 0.22), 0.0, Color(0.35, 0.38, 0.4))
		w._add_obstacle_circle(gc.x + px, gc.z - 5.2, 0.32)
	w.boxes.append(Rect2(gc.x - 7.6, gc.z - 0.2, 15.2, 7.2))
	# tyre stacks & drums in front
	for tx in [-4.5, -3.2, 3.6, 4.8, 5.5]:
		for k in rng.randi_range(2, 4):
			ch.cyl("tin", Vector3(gc.x + tx, gy + 0.14 + k * 0.28, gc.z - 7.2 + rng.randf_range(-0.3, 0.3)), 0.42, 0.42, 0.26, 10, Color(0.03, 0.03, 0.035), true, Color(0.05, 0.05, 0.055))
	for dx in [-8.5, -9.3]:
		ch.cyl("tin", Vector3(gc.x + dx, gy + 0.16, gc.z - 5.5), 0.3, 0.3, 0.92, 9, _c("1f5f9a"), true, _c("2a6ba8"))
	_board(Vector3(gc.x - 10.6, gy + 3.2, gc.z - 8.0), Vector3(-0.6, 0, -0.8).normalized(), 27, 4.4)
	# ---- Car dealership (south side of highway) ----
	var sc := Vector3(388.0, 0.0, 22.5)
	var sy: float = w.height(sc.x, sc.z)
	w.paved_rects.append(Rect2(sc.x - 16.0, sc.z - 11.5, 32.0, 17.0))
	ch.obox("street", Vector3(sc.x, sy + 0.05, sc.z - 3.5), Vector3(32.0, 0.16, 15.0), 0.0, Color(0.86, 0.84, 0.8))
	# showroom: glass box with dark fascia
	ch.obox("wall", Vector3(sc.x, sy + 3.4, sc.z + 2.2), Vector3(23.0, 6.8, 11.0), 0.0, _c("243444"), Color(0.2, 0.22, 0.25))
	_glass_face(Vector3(sc.x, sy + 2.5, sc.z - 3.32), Vector3(0, 0, -1), 21.4, 4.6, Color(0.62, 0.8, 0.92), rng.randf(), 1.0)
	for k in 6:
		ch.obox("wall", Vector3(sc.x - 10.7 + k * 4.28, sy + 2.6, sc.z - 3.4), Vector3(0.34, 5.2, 0.3), 0.0, _c("d7dde2"))
	ch.obox("wall", Vector3(sc.x, sy + 6.2, sc.z - 3.5), Vector3(23.4, 0.5, 0.4), 0.0, _c("e07a2c"))
	_sign_quad("sign", Vector3(sc.x, sy + 6.25, sc.z - 3.74), Vector3(0, 0, -1), 14.5, 1.6, Assets.sign_uv(74))
	# roof lettering / flags
	_sign_quad("sign", Vector3(sc.x, sy + 7.5, sc.z - 3.4), Vector3(0, 0, -1), 12.0, 1.25, Assets.sign_uv(95))
	for fx in [-11.5, -8.8, 8.8, 11.5]:
		ch.cyl("tin", Vector3(sc.x + fx, sy + 0.1, sc.z - 8.6), 0.05, 0.04, 6.2, 6, Color(0.7, 0.7, 0.68), true)
		ch.obox("paint", Vector3(sc.x + fx + 0.5, sy + 5.7, sc.z - 8.6), Vector3(0.9, 0.55, 0.04), 0.0, _c(["e07a2c", "1f5f9a", "3a8a4a", "e07a2c"][rng.randi() % 4]))
	w.boxes.append(Rect2(sc.x - 11.6, sc.z - 3.4, 23.2, 11.2))
	_hoarding(Vector3(sc.x - 13.5, sy, sc.z + 4.5), Vector3(0.2, 0, -1), 3, 9.0)


# ------------------------------------------------------------ roundabouts --

func _roundabouts() -> void:
	for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var dv: Vector2 = dir
		var namep := dv * w.ring_r(dv.angle())
		var cx := namep.x
		var cz := namep.y
		var gy: float = w.height(cx, cz)
		# apron ring
		ch.cyl("street", Vector3(cx, gy + 0.12, cz), 9.2, 9.0, 0.16, 20, Color(0.84, 0.82, 0.78), true, Color(0.88, 0.86, 0.82))
		# raised lawn island + concrete kerb ring
		ch.cyl("concrete", Vector3(cx, gy + 0.26, cz), 6.9, 6.8, 0.34, 20, Color(0.74, 0.72, 0.68), true, Color(0.8, 0.78, 0.74))
		ch.cyl("lawn", Vector3(cx, gy + 0.58, cz), 6.2, 6.0, 0.22, 20, Color(0.6, 0.78, 0.46), true, Color(0.68, 0.86, 0.52))
		# centre monument: stone plinth + pillar + golden finial
		ch.cyl("concrete", Vector3(cx, gy + 0.78, cz), 1.9, 1.7, 0.6, 12, Color(0.7, 0.68, 0.64), true, Color(0.8, 0.78, 0.74))
		ch.cyl("wall", Vector3(cx, gy + 1.36, cz), 0.75, 0.5, 3.8, 8, _c("e6d9bd"), true, _c("f0e6cc"))
		ch.cyl("concrete", Vector3(cx, gy + 5.1, cz), 0.9, 0.8, 0.25, 8, Color(0.8, 0.78, 0.74), true)
		ch.cyl("tin", Vector3(cx, gy + 5.35, cz), 0.42, 0.08, 1.1, 8, _c("e3b23c"), true)
		# ring of flower shrubs and two trees
		for k in 8:
			var aa := TAU * k / 8.0 + 0.3
			w.shrub_spots.append([Vector3(cx + cos(aa) * 4.6, gy + 0.78, cz + sin(aa) * 4.6), rng.randf_range(0.55, 0.78)])
		w._add_tree_at(cx + 3.4, cz - 2.6, "gulmohar", 0.82)
		w._add_tree_at(cx - 3.6, cz + 2.8, "neem", 0.85)
		w._add_obstacle_circle(cx, cz, 7.2)
		# direction board before the roundabout
		var tangent := Vector2(-dv.y, dv.x)
		var bp := dv * (w.ring_r(dv.angle()) - 24.0)
		var by: float = w.height(bp.x, bp.y)
		var idx := 4
		if dv.x > 0.9:
			idx = 1
		elif dv.x < -0.9:
			idx = 0
		elif dv.y > 0.5:
			idx = 5
		else:
			idx = 2
		_board(Vector3(bp.x + tangent.x * 9.6, by + 3.3, bp.y + tangent.y * 9.6), Vector3(-dv.x, 0.05, -dv.y), idx)


# --------------------------------------------------------------- bridges ---

func _bridges() -> void:
	for bc in GameWorld.BRIDGES:
		var bcv: Vector2 = bc
		var nr: Dictionary = w.nearest_road(bcv.x, bcv.y)
		var t: Vector2 = nr.dir
		var perp := Vector2(-t.y, t.x)
		var halfw: float = float(nr.w) * 0.5
		# span along road: -26..26
		for k in 9:
			var s := -24.0 + k * 6.0
			var p := bcv + t * s
			var dz := Vector3(p.x, 0, p.y)
			var ys: float = w.height(p.x, p.y) + 0.12
			var yaw_t := atan2(t.x, t.y)
			for side: float in [-1.0, 1.0]:
				var off := Vector3(perp.x, 0, perp.y) * side * (halfw + 0.2)
				# parapet railing
				ch.obox("concrete", dz + off + Vector3(0, ys + 0.62, 0), Vector3(0.34, 1.05, 6.06), yaw_t, Color(0.8, 0.78, 0.74), Color(0.86, 0.84, 0.8))
				ch.obox("wall", dz + off + Vector3(0, ys + 1.22, 0), Vector3(0.42, 0.16, 6.1), yaw_t, _c("c9642e"))
				# deck fascia
				ch.obox("concrete", dz + off + Vector3(0, ys - 0.55, 0), Vector3(0.42, 1.0, 6.06), yaw_t, Color(0.68, 0.66, 0.62))
				if k % 2 == 0:
					ch.obox("concrete", dz + off + Vector3(0, ys + 1.62, 0), Vector3(0.6, 0.85, 0.6), yaw_t, Color(0.84, 0.82, 0.78), _c("f0bd1e"))
		# piers at s = -8 and +8 (both sides under deck edges)
		for s2: float in [-8.0, 8.0]:
			for side: float in [-1.0, 1.0]:
				var pp := bcv + t * s2 + perp * side * (halfw - 1.4)
				var py: float = w.height(bcv.x + t.x * s2, bcv.y + t.y * s2)
				ch.cyl("concrete", Vector3(pp.x, -3.6, pp.y), 0.95, 0.8, py + 3.3, 10, Color(0.62, 0.6, 0.57), true)
				ch.cyl("concrete", Vector3(pp.x, py - 0.35, pp.y), 1.3, 1.15, 0.5, 10, Color(0.68, 0.66, 0.62), true)
		# abutments
		for s3: float in [-24.0, 24.0]:
			for side: float in [-1.0, 1.0]:
				var ap := bcv + t * s3 + perp * side * (halfw - 1.6)
				var ay: float = w.height(ap.x, ap.y)
				ch.obox("concrete", Vector3(ap.x, ay - 2.2, ap.y), Vector3(3.4, 5.4, 2.2), atan2(t.x, t.y), Color(0.6, 0.58, 0.55))


# --------------------------------------------------------------- railway ---

func _railway() -> void:
	var zl := 478.0
	var x := -250.0
	while x < 474.0:
		var xm := x + 4.0
		var h := w.height(xm, zl)
		var cross := absf(xm) < 8.0
		var y := h + 0.12
		if cross:
			# level crossing deck flush with the highway
			ch.obox("concrete", Vector3(xm, y + 0.02, zl), Vector3(8.4, 0.16, 3.6), 0.0, Color(0.42, 0.4, 0.38))
		else:
			ch.obox("wall", Vector3(xm, y + 0.02, zl), Vector3(8.05, 0.42, 3.6), 0.0, Color(0.33, 0.3, 0.27), Color(0.38, 0.35, 0.3))
		# sleepers & rails (follow terrain in 8 m steps)
		for sx in 7:
			var px := x + 0.6 + sx * 1.12
			ch.obox("tin", Vector3(px, y + 0.28, zl), Vector3(0.26, 0.09, 2.5), 0.0, Color(0.17, 0.13, 0.1))
		for rz in [-0.72, 0.72]:
			ch.obox("tin", Vector3(xm, y + 0.4, zl + rz), Vector3(8.06, 0.15, 0.1), 0.0, Color(0.55, 0.57, 0.6))
		x += 8.0
	# level crossing: posts, raised booms, signs, barriers
	for px in [-10.8, 10.8]:
		for pz in [zl - 6.2, zl + 6.2]:
			ch.cyl("concrete", Vector3(px, w.height(px, pz), pz), 0.28, 0.24, 4.3, 8, Color(0.8, 0.78, 0.74), true)
			w._add_obstacle_circle(px, pz, 0.4)
			# signal lamp
			_glass_point(Vector3(px, w.height(px, pz) + 3.6, pz), 0.34, Color(1.0, 0.15, 0.1), 2.0)
		# raised boom (vertical)
		ch.obox("tin", Vector3(px, w.height(px, zl) + 4.6, zl - 6.2), Vector3(0.16, 7.2, 0.16), 0.0, _c("d43a2a"))
		ch.obox("tin", Vector3(px, w.height(px, zl) + 6.4, zl - 6.2), Vector3(0.2, 0.9, 0.2), 0.0, Color(0.94, 0.94, 0.92))
		ch.obox("tin", Vector3(px, w.height(px, zl) + 2.8, zl - 6.2), Vector3(0.2, 0.9, 0.2), 0.0, Color(0.94, 0.94, 0.92))
	# signs before crossing on the highway
	_board(Vector3(10.2, w.height(10.2, zl - 34.0) + 3.2, zl - 34.0), Vector3(0, 0.05, -1), 24)
	_board(Vector3(-10.2, w.height(-10.2, zl + 34.0) + 3.2, zl + 34.0), Vector3(0, 0.05, 1), 24)
	# small railway station platform at x = 34..70, z = zl + 4.2
	var sy: float = w.height(52.0, zl) + 0.12
	ch.obox("concrete", Vector3(52.0, sy + 0.3, zl + 4.4), Vector3(36.0, 0.9, 5.0), 0.0, Color(0.72, 0.7, 0.66), Color(0.82, 0.8, 0.76))
	ch.obox("concrete", Vector3(52.0, sy + 0.78, zl + 2.05), Vector3(36.0, 0.1, 0.3), 0.0, _c("f0bd1e"))
	ch.obox("tin", Vector3(52.0, sy + 4.2, zl + 5.0), Vector3(30.0, 0.16, 4.4), 0.0, _c("b34a32"), _c("c05a3c"))
	for px2 in [38.0, 45.0, 52.0, 59.0, 66.0]:
		ch.cyl("tin", Vector3(px2, sy + 0.75, zl + 6.6), 0.1, 0.1, 3.4, 6, Color(0.3, 0.32, 0.34), true)
	ch.obox("wall", Vector3(66.0, sy + 2.1, zl + 7.6), Vector3(9.0, 3.0, 4.6), 0.0, _c("e8d9b8"), _c("8a4a30"))
	_glass_face(Vector3(66.0, sy + 2.0, zl + 5.28), Vector3(0, 0, -1), 2.0, 1.6, _c("5a3a22"), 0.5, 0.0)
	_sign_quad("sign", Vector3(66.0, sy + 3.75, zl + 5.26), Vector3(0, 0, -1), 7.6, 0.8, Assets.sign_uv(43))
	w.boxes.append(Rect2(61.5, zl + 5.3, 9.0, 4.6))
	# fences along the track through the countryside
	for x2 in range(-240, 460, 10):
		if absf(x2) < 16:
			continue
		for side: float in [-1.0, 1.0]:
			ch.cyl("tin", Vector3(float(x2), w.height(x2, zl) + 0.12, zl + side * 3.2), 0.07, 0.06, 1.4, 5, Color(0.32, 0.26, 0.2), true)


# ------------------------------------------------------------------ metro --

func _metro() -> void:
	var concrete := Color(0.76, 0.75, 0.72)
	var accent: Color = _c("5e35b1")
	# viaduct deck from z=-244 to z=632
	var z := -244.0
	while z < 632.0:
		var zc := z + 6.0
		var gy: float = w.height(0.0, zc)
		var dy := 8.2
		if zc > 246.0:
			dy = w.height(0.0, zc) + 8.2
		ch.obox("concrete", Vector3(0, dy, zc), Vector3(3.8, 0.85, 12.02), 0.0, concrete, Color(0.82, 0.81, 0.78))
		ch.obox("wall", Vector3(0, dy + 0.3, zc), Vector3(3.86, 0.22, 12.04), 0.0, accent.lerp(concrete, 0.45))
		# track bed & rails
		ch.obox("concrete", Vector3(0, dy + 0.47, zc), Vector3(2.3, 0.12, 12.02), 0.0, Color(0.35, 0.34, 0.33))
		for rx in [-0.72, 0.72]:
			ch.obox("tin", Vector3(rx, dy + 0.57, zc), Vector3(0.1, 0.14, 12.03), 0.0, Color(0.62, 0.64, 0.67))
		# side sound barriers
		for sx in [-1.85, 1.85]:
			ch.obox("wall", Vector3(sx, dy + 0.95, zc), Vector3(0.12, 0.62, 12.02), 0.0, Color(0.86, 0.85, 0.82))
		z += 12.0
	# pylons
	var pz := -234.0
	while pz <= 632.0:
		var skip := false
		for l in GameWorld.LINES:
			if absf(pz - float(l)) < 8.0:
				skip = true
		if pz > -142.0 and pz < -56.0:
			skip = true
		if absf(pz - (-82.0)) < 24.0 or absf(pz - 84.0) < 24.0:
			skip = true
		if pz > 246.0 and absf(pz - 478.0) < 12.0:
			skip = true
		if not skip:
			var gy: float = w.height(0.0, pz)
			if pz > 246.0:
				ch.obox("concrete", Vector3(0, gy + 3.8, pz), Vector3(1.1, 7.6, 1.5), 0.0, concrete)
				ch.obox("concrete", Vector3(0, gy + 7.72, pz), Vector3(3.3, 0.52, 1.3), 0.0, concrete)
			else:
				ch.obox("concrete", Vector3(0, 3.8, pz), Vector3(0.95, 7.6, 1.4), 0.0, concrete)
				ch.obox("concrete", Vector3(0, 7.72, pz), Vector3(3.3, 0.5, 1.25), 0.0, concrete)
			w.boxes.append(Rect2(-0.62, pz - 0.82, 1.24, 1.64))
		pz += 26.0
	# stations
	for stz in [-82.0, 84.0]:
		_station(stz, accent, concrete)


func _station(zc: float, accent: Color, concrete: Color) -> void:
	var half_len := 19.0
	for side: float in [-1.0, 1.0]:
		# platform slab: top at y 8.06, spans x 2.35..6.35
		ch.obox("concrete", Vector3(side * 4.35, 7.72, zc), Vector3(4.0, 0.68, half_len * 2.0), 0.0, concrete, Color(0.86, 0.85, 0.82))
		ch.obox("wall", Vector3(side * 2.55, 8.085, zc), Vector3(0.36, 0.06, half_len * 2.0 - 0.4), 0.0, _c("f0bd1e"))
		# purple neon edge strip under the platform lip
		_glass_face(Vector3(side * 2.33, 8.0, zc), Vector3(-side, 0, 0), half_len * 2.0 - 1.0, 0.14, Color(0.55, 0.3, 1.0), 0.5, 2.0)
		# canopy roof
		ch.obox("tin", Vector3(side * 4.5, 12.25, zc), Vector3(4.7, 0.2, half_len * 2.0 + 2.0), 0.0, Color(0.9, 0.9, 0.88), Color(0.95, 0.95, 0.93))
		ch.obox("wall", Vector3(side * 6.86, 12.1, zc), Vector3(0.22, 0.7, half_len * 2.0 + 2.0), 0.0, accent)
		# canopy columns
		for cz in [-15.0, -5.0, 5.0, 15.0]:
			ch.cyl("wall", Vector3(side * 4.6, 8.06, zc + cz), 0.26, 0.24, 4.05, 8, Color(0.88, 0.87, 0.84), true)
			# platform support column to ground
			ch.cyl("concrete", Vector3(side * 4.6, 0.0, zc + cz), 0.42, 0.38, 7.4, 8, concrete, true)
			ch.cyl("concrete", Vector3(side * 6.1, 0.0, zc), 0.5, 0.46, 7.4, 8, concrete, true)
			w._add_obstacle_circle(side * 6.1, zc, 0.65)
		# outer parapet wall
		ch.obox("wall", Vector3(side * 6.3, 8.7, zc), Vector3(0.18, 1.1, half_len * 2.0), 0.0, Color(0.88, 0.87, 0.84))
		# supporting cross beam under platforms
		ch.obox("concrete", Vector3(side * 3.2, 7.28, zc), Vector3(7.4, 0.3, 1.2), 0.0, concrete)
		# station name boards on the platform
		for bz in [-12.0, 12.0]:
			_sign_quad("board", Vector3(side * 4.3, 10.6, zc + bz), Vector3(0, 0, -1 if bz < 0.0 else 1), 5.2, 1.3, Assets.board_uv(10))
	# stairs down on the +X side at the north end of the platform
	for k in 14:
		var sy2 := 8.06 - (k + 1) * 0.5
		if sy2 < 0.3:
			break
		ch.obox("concrete", Vector3(6.8, sy2 + 0.3, zc - half_len - 0.6 - k * 0.62), Vector3(2.2, 0.3, 0.68), 0.0, concrete, Color(0.82, 0.81, 0.78))
	ch.obox("concrete", Vector3(6.8, 4.3, zc - half_len - 4.6), Vector3(2.4, 0.3, 1.2), 0.0, concrete)
	ch.cyl("concrete", Vector3(6.8, 0.0, zc - half_len - 5.0), 0.4, 0.36, 4.2, 8, concrete, true)
	w.boxes.append(Rect2(5.6, zc - half_len - 9.6, 2.4, 9.4))
	# big station board on the roof edge facing both directions
	for fz: float in [-1.0, 1.0]:
		_sign_quad("board", Vector3(0.0, 12.75, zc + fz * (half_len + 1.1)), Vector3(0, 0, fz), 9.0, 2.25, Assets.board_uv(11))
		ch.obox("wall", Vector3(0.0, 12.75, zc + fz * (half_len + 1.0)), Vector3(9.3, 2.5, 0.16), 0.0, accent.darkened(0.2))
	_sign_quad("sign", Vector3(-4.45, 11.95, zc), Vector3(0, 0, -1), 8.5, 1.05, Assets.sign_uv(42))
	_sign_quad("sign", Vector3(4.45, 11.95, zc + 0.0), Vector3(1, 0, 0), 8.5, 1.05, Assets.sign_uv(42))


# --------------------------------------------------------- ghat viewpoint --

func _ghat_viewpoint() -> void:
	var top := w._view_top
	var tx := top.x
	var tz := top.y
	var ty := GhatY
	# paved summit plaza (top at ty+0.12)
	w.paved_rects.append(Rect2(tx - 15.0, tz - 15.0, 30.0, 30.0))
	ch.obox("street", Vector3(tx, ty + 0.02, tz), Vector3(25.0, 0.3, 25.0), 0.3, Color(0.86, 0.84, 0.8), Color(0.9, 0.88, 0.84))
	# retaining / parapet walls around the plaza with an opening on the road side (south-east)
	var yawp := 0.3
	var f := Transform3D(Basis(Vector3.UP, yawp), Vector3(tx, ty, tz))
	for side in 4:
		for seg in 2:
			var lz := (-8.0 if seg == 0 else 8.0)
			if side == 0 and seg == 1:
				continue
			var b := Basis(Vector3.UP, yawp + side * PI * 0.5)
			var p: Vector3 = f * Vector3(12.6 - 4.5, 0.55, 0.0)
			var local_off := b * Vector3(0, 0, lz)
			var pos: Vector3 = f * Vector3(12.6, 0.55, 0.0) if side == 0 else (f * Vector3(0, 0.55, 12.6)) if side == 1 else (f * Vector3(-12.6, 0.55, 0.0)) if side == 2 else (f * Vector3(0, 0.55, -12.6))
			# we place wall along local z for side 0/2 and along local x for side 1/3
			if side % 2 == 0:
				var c := Transform3D(Basis(Vector3.UP, yawp), Vector3(tx, ty, tz)) * Vector3(12.6 if side == 0 else -12.6, 0.55, lz)
				ch.obox("concrete", c, Vector3(0.42, 1.1, 8.1), yawp, Color(0.72, 0.68, 0.6), Color(0.82, 0.78, 0.7))
				w.boxes.append(Rect2(c.x - 4.2, c.z - 0.55, 8.4, 1.1) if side == 0 else Rect2(c.x - 4.2, c.z - 0.55, 8.4, 1.1))
			else:
				var c2 := Transform3D(Basis(Vector3.UP, yawp), Vector3(tx, ty, tz)) * Vector3(0, 0.55, 12.6 if side == 1 else -12.6)
				var b2 := Basis(Vector3.UP, yawp)
				var ctr := Vector3(tx, ty, tz) + b2 * Vector3(lz, 0.55, 12.6 if side == 1 else -12.6)
				ch.obox("concrete", ctr, Vector3(8.1, 1.1, 0.42), yawp, Color(0.72, 0.68, 0.6), Color(0.82, 0.78, 0.7))
				w.boxes.append(Rect2(ctr.x - 4.2, ctr.z - 0.55, 8.4, 1.1))
	# hill temple (small gopuram) on the plaza
	var tf := f * Transform3D(Basis.IDENTITY, Vector3(-5.0, 0.17, -3.0))
	var cream: Color = _c("f1e3c2")
	var saffron: Color = _c("e08a2c")
	var terra: Color = _c("b34a26")
	ch.obox("concrete", tf * Vector3(0, 0.35, 0), Vector3(6.6, 0.7, 6.6), yawp, Color(0.7, 0.66, 0.6), Color(0.82, 0.78, 0.7))
	ch.obox("wall", tf * Vector3(0, 2.2, 0), Vector3(4.4, 3.0, 4.4), yawp, cream, Color(0.78, 0.74, 0.66))
	var gy := 3.7
	var szs := [4.6, 3.6, 2.6, 1.6]
	for i in 4:
		var s: float = szs[i]
		ch.obox("wall", tf * Vector3(0, gy + 0.85, 0), Vector3(s, 1.7, s), yawp, [saffron, cream, terra, saffron][i], Color(0.7, 0.66, 0.6))
		gy += 1.7
	ch.cyl("tin", tf * Vector3(0, gy, 0), 0.3, 0.1, 2.0, 8, _c("e3b23c"), true)
	ch.cyl("tin", tf * Vector3(0.0, gy + 3.6, 0.0), 0.06, 0.04, 2.2, 5, Color(0.3, 0.3, 0.3), true)
	ch.obox("paint", tf * Vector3(0.55, gy + 5.2, 0), Vector3(1.1, 0.7, 0.04), yawp, _c("e07a1c"))
	var tcol := tf * Vector3(0, 0, 0)
	w.boxes.append(Rect2(tcol.x - 3.5, tcol.z - 3.5, 7.0, 7.0))
	# viewpoint signs, benches, lamps, telescope pillar
	var bpos := Vector3(tx, ty, tz) + Basis(Vector3.UP, yawp) * Vector3(11.2, 0, 8.6)
	_board(bpos + Vector3(0, 3.4, 0), Vector3(-0.55, 0.06, 0.83).normalized(), 2, 4.6)
	_board(bpos + Vector3(-2.4, 3.4, 1.2), Vector3(-0.6, 0.06, 0.8).normalized(), 5, 4.4)
	for bp in [[-2.0, 9.0], [2.5, 9.4], [-8.0, 6.0]]:
		var bq: Vector3 = f * Vector3(bp[0], 0.55, bp[1])
		ch.obox("brick", bq, Vector3(0.55, 0.1, 1.9), yawp, _c("8a5a32"))
		ch.obox("brick", bq + Basis(Vector3.UP, yawp) * Vector3(-0.22, 0.35, 0), Vector3(0.1, 0.6, 1.9), yawp, _c("8a5a32"))
	# telescope pillar
	var tpp: Vector3 = f * Vector3(3.0, 0.17, 8.0)
	ch.cyl("concrete", tpp, 0.32, 0.28, 1.1, 8, Color(0.42, 0.44, 0.46), true)
	ch.cyl("tin", tpp + Vector3(0, 1.1, 0), 0.1, 0.16, 0.9, 8, Color(0.3, 0.32, 0.34), true)
	for lp in [[-10.5, 10.5], [10.5, -9.0], [10.5, 3.0], [-10.5, -10.0]]:
		var lwp: Vector3 = f * Vector3(lp[0], 0.17, lp[1])
		_simple_lamp(lwp, Color("ffd9a0"), 2.4, 16.0, 4.0)
	# summit trees & lamps along the ghat road
	w._add_tree_at(tx - 8.5, tz + 8.2, "neem", 0.8)
	w._add_tree_at(tx + 9.2, tz - 7.6, "gulmohar", 0.78)
	# white-red kerb stones + hairpin warning boards along the spiral
	var gp: PackedVector2Array = w._ghat_pts
	var n := gp.size()
	for i in range(8, n - 6, 7):
		var p := gp[i]
		var nxt := gp[mini(i + 1, n - 1)]
		var prv := gp[i - 1]
		var t := (nxt - prv).normalized()
		var nrm := Vector2(-t.y, t.x)
		for side: float in [-1.0, 1.0]:
			var q := p + nrm * side * 4.85
			var qy: float = w.height(q.x, q.y)
			var col := _c("e8e4dc") if (i / 7) % 2 == 0 else _c("c8281e")
			ch.obox("concrete", Vector3(q.x, qy + 0.3, q.y), Vector3(0.24, 0.6, 0.24), atan2(t.x, t.y), col)
	for frac in [0.16, 0.34, 0.52, 0.7, 0.86]:
		var gi := int(n * frac)
		var p2 := gp[gi]
		var t2 := (gp[mini(gi + 2, n - 1)] - gp[gi - 1]).normalized()
		var nrm2 := Vector2(-t2.y, t2.x)
		var q2 := p2 + nrm2 * 6.0
		var q2y: float = w.height(q2.x, q2.y)
		var face := Vector3(-t2.x, 0.06, -t2.y).normalized()
		_board(Vector3(q2.x, q2y + 3.2, q2.y), face, [16, 24, 16, 23, 24][int(frac * 100.0) % 5], 4.2)
	# hill boulders
	for k in 14:
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(80.0, 180.0)
		var bp2 := Vector2(GameWorld.VIEW_C.x + cos(ang) * rad, GameWorld.VIEW_C.y + sin(ang) * rad)
		if w.road_dist(bp2.x, bp2.y) < 8.0:
			continue
		var by: float = w.height(bp2.x, bp2.y)
		var bs := rng.randf_range(1.4, 3.2)
		ch.cyl("wall", Vector3(bp2.x, by - 0.4, bp2.y), bs, bs * rng.randf_range(0.3, 0.55), bs * rng.randf_range(0.9, 1.6), 7, Color(0.36, 0.33, 0.29).lerp(Color(0.45, 0.42, 0.36), rng.randf()))


# ------------------------------------------------------------------- lake --

func _lake() -> void:
	var lc := GameWorld.LAKE_C
	var R := GameWorld.LAKE_R
	# ---- ghats: stepped stone arc facing the city (angles -1.10 .. -0.28) ----
	var a0 := -1.12
	var a1 := -0.26
	var segs := 26
	var sandstone: Color = _c("cdb48e")
	var steps := 6
	for k in steps:
		var r_out := (R + 2.0) - k * 2.35
		var r_in := r_out - 2.35
		var y_out := lerpf(0.86, 0.08, float(k) / steps) + 0.02
		var y_in := lerpf(0.86, 0.08, float(k + 1) / steps)
		var col := sandstone if k % 2 == 0 else sandstone * 0.9
		for i in segs:
			var b0 := lerpf(a0, a1, float(i) / segs)
			var b1 := lerpf(a0, a1, float(i + 1) / segs)
			var d0 := Vector2(cos(b0), sin(b0))
			var d1 := Vector2(cos(b1), sin(b1))
			var p00 := lc + d0 * r_out
			var p01 := lc + d1 * r_out
			var p10 := lc + d0 * r_in
			var p11 := lc + d1 * r_in
			# tread (up-facing, slightly sloped)
			var a := Vector3(p00.x, y_out + 0.02, p00.y)
			var b := Vector3(p01.x, y_out + 0.02, p01.y)
			var cc := Vector3(p11.x, y_in + 0.02, p11.y)
			var dd := Vector3(p10.x, y_in + 0.02, p10.y)
			_quad_up("concrete", a, b, cc, dd, col * 1.05)
			# riser facing outward (toward the water / viewer on the lake side)
			var n_out := Vector3(-(d0.x + d1.x) * 0.5, 0.15, -(d0.y + d1.y) * 0.5).normalized()
			ch.quad("concrete", dd, cc, Vector3(cc.x, y_in - 0.14, cc.z), Vector3(dd.x, y_in - 0.14, dd.z), col * 0.72, n_out)
	# ghat side walls
	for aa in [a0, a1]:
		var dir := Vector2(cos(aa), sin(aa))
		var tang := Vector2(-dir.y, dir.x)
		for k in 5:
			var rc := (R + 2.0) - (k + 0.5) * 2.35
			var pc := lc + dir * rc
			ch.obox("concrete", Vector3(pc.x, lerpf(0.9, 0.1, (k + 0.5) / 5.0), pc.y), Vector3(3.0, 1.1, 0.55), atan2(tang.x, tang.y), sandstone * 0.82, sandstone * 0.9)
	# top plaza & viewing deck at ghat centre (angle ac)
	var ac := -0.69
	var dc := Vector2(cos(ac), sin(ac))
	var pc2 := lc + dc * (R + 9.0)
	var dy: float = w.height(pc2.x, pc2.y)
	w.paved_disks.append(Vector3(pc2.x, pc2.y, 10.0))
	ch.obox("brick", Vector3(pc2.x, dy + 0.04, pc2.y), Vector3(17.0, 0.24, 11.0), atan2(dc.x, dc.y), Color(0.95, 0.9, 0.82), Color(0.98, 0.94, 0.86))
	# railing along the water side of the deck
	var perp := Vector2(-dc.y, dc.x)
	for k in 6:
		var s := (k - 2.5) * 2.6
		var rp := pc2 - dc * 5.3 + perp * s
		ch.obox("concrete", Vector3(rp.x, dy + 0.55, rp.y), Vector3(0.24, 0.9, 2.2), atan2(dc.x, dc.y), Color(0.82, 0.78, 0.7))
	for k in 3:
		var lp := pc2 - dc * 0.5 + perp * ((k - 1) * 6.4)
		_simple_lamp(Vector3(lp.x, dy + 0.1, lp.y), Color("ffd9a0"), 2.4, 17.0, 4.0)
	# jetty & boats
	var jd := Vector2(cos(-0.62), sin(-0.62))
	var jt := Vector2(-jd.y, jd.x)
	for k in 14:
		var rc2 := (R - 1.0) - k * 1.9
		var pc3 := lc + jd * rc2
		ch.obox("brick", Vector3(pc3.x, 0.42, pc3.y), Vector3(2.3, 0.1, 1.86), atan2(jd.x, jd.y), _c("8a6a48"))
		if k % 2 == 0:
			for side: float in [-1.0, 1.0]:
				var pp := pc3 + jt * side * 1.2
				ch.cyl("tin", Vector3(pp.x, -0.8, pp.y), 0.12, 0.1, 2.2, 6, _c("4a3a2a"), true)
	for bp in [[-3.4, 18.0, 0.5], [3.2, 21.0, -0.4], [0.6, 27.0, 0.2], [-4.6, 30.0, 0.8]]:
		_boat(lc + jd * ((R - 1.0) - float(bp[1])) + jt * float(bp[0]), float(bp[2]))
	# shore palms, shrubs & rocks around the lake (avoiding ghats and roads)
	var placed := 0
	var tries := 0
	while placed < 64 and tries < 500:
		tries += 1
		var ang := rng.randf() * TAU
		if ang > a0 - 0.25 or ang < a1 + 0.25:
			# normalize check for ghat arc range [-1.12, -0.26] i.e. [5.16..6.02]
			pass
		var adeg := fposmod(ang, TAU)
		if adeg > 4.98 and adeg < 6.2:
			continue
		var rr := R + rng.randf_range(7.0, 36.0)
		var p := lc + Vector2(cos(ang), sin(ang)) * rr
		if w.road_dist(p.x, p.y) < 5.0 or w.water_depth(p.x, p.y) > 0.0:
			continue
		var kind := "coconut" if rng.randf() < 0.45 else ("palm" if rng.randf() < 0.6 else ("neem" if rng.randf() < 0.7 else "gulmohar"))
		w._add_tree_at(p.x, p.y, kind, rng.randf_range(0.85, 1.2))
		placed += 1
	for k in 26:
		var ang2 := rng.randf() * TAU
		var adeg2 := fposmod(ang2, TAU)
		if adeg2 > 4.98 and adeg2 < 6.2:
			continue
		var p2 := lc + Vector2(cos(ang2), sin(ang2)) * (R + rng.randf_range(-4.0, 10.0))
		if w.road_dist(p2.x, p2.y) < 4.0:
			continue
		w.shrub_spots.append([Vector3(p2.x, maxf(0.1, w.height(p2.x, p2.y)), p2.y), rng.randf_range(0.8, 1.5)])
	# boating sign on the deck
	_board(Vector3(pc2.x + perp.x * 7.6, dy + 3.3, pc2.y + perp.y * 7.6), Vector3(dc.x, 0.05, dc.y), 5, 4.4)
	# promenade walk from city corner (-238, 236) to the ghat deck
	_promenade(Vector2(-239.0, 234.0), pc2, dc)


func _quad_up(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.y < 0.0:
		ch.quad(key, a, d, c, b, col, Vector3.UP if n.length_squared() > 0.0 else Vector3.UP)
	else:
		ch.quad(key, a, b, c, d, col, Vector3.UP)


func _boat(pos: Vector2, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var f := Transform3D(b, Vector3(pos.x, 0.06, pos.y))
	var hull: Color = _c(["8a5a32", "2f6f9f", "b34a26", "3a7a54"][rng.randi() % 4])
	ch.obox("tin", f * Vector3(0, 0.16, 0), Vector3(1.5, 0.34, 4.4), yaw, hull)
	ch.obox("tin", f * Vector3(0, 0.38, 1.7), Vector3(1.1, 0.3, 1.2), yaw, hull * 0.9)
	ch.obox("tin", f * Vector3(0, 0.38, -1.7), Vector3(1.1, 0.3, 1.2), yaw, hull * 0.9)
	ch.obox("tin", f * Vector3(0, 0.34, 0), Vector3(1.3, 0.06, 3.6), yaw, _c("b08a5a"))
	for pz: float in [-1.0, 1.0]:
		for px in [-0.62, 0.62]:
			ch.cyl("tin", f * Vector3(px, 0.34, pz), 0.035, 0.035, 1.35, 5, _c("4a3a28"), true)
	ch.obox("paint", f * Vector3(0, 1.72, 0), Vector3(1.7, 0.08, 2.6), yaw, _c(["e07a2c", "2f6f9f", "c0392b", "f0bd1e"][rng.randi() % 4]))


func _promenade(from: Vector2, to: Vector2, to_dir: Vector2) -> void:
	var delta := to - from
	delta = to - from + Vector2.ZERO
	var dir := delta.normalized()
	var dist := delta.length()
	var perp := Vector2(-dir.y, dir.x)
	var n := int(dist / 4.0)
	var pts: Array[Vector2] = []
	for i in n + 1:
		pts.append(from + dir * (dist * i / n))
	# pathway strip
	for i in n:
		var a := pts[i]
		var b := pts[i + 1]
		var al := a + perp * 3.0
		var ar := a - perp * 3.0
		var bl := b + perp * 3.0
		var br := b - perp * 3.0
		var ya: float = w.height(a.x, a.y) + 0.07
		var yb: float = w.height(b.x, b.y) + 0.07
		# avoid the water edge
		var ok_a: bool = w.water_depth(al.x, al.y) <= 0.0 and w.water_depth(ar.x, ar.y) <= 0.0
		var ok_b: bool = w.water_depth(bl.x, bl.y) <= 0.0 and w.water_depth(br.x, br.y) <= 0.0
		if ok_a and ok_b:
			gch.quad("brick", Vector3(al.x, ya, al.y), Vector3(bl.x, yb, bl.y), Vector3(br.x, yb, br.y), Vector3(ar.x, ya, ar.y), Color(0.95, 0.9, 0.82), Vector3.UP)
		# edge hedges / lamps
		if i % 3 == 1:
			var lp := a + perp * 3.6
			if w.water_depth(lp.x, lp.y) <= 0.0:
				_simple_lamp(Vector3(lp.x, w.height(lp.x, lp.y), lp.y), Color("ffd9a0"), 2.2, 15.0, 3.8)
		if i % 3 == 2:
			var tp := a - perp * 5.0 + dir * rng.randf_range(-2.0, 2.0)
			if w.water_depth(tp.x, tp.y) <= 0.0 and w.road_dist(tp.x, tp.y) > 3.0:
				w._add_tree_at(tp.x, tp.y, "palm" if (i / 3) % 2 == 0 else "gulmohar", rng.randf_range(0.8, 1.0))
	# entrance gate arch at the city corner
	var gp := from + dir * 4.0
	var gy: float = w.height(gp.x, gp.y)
	for side: float in [-1.0, 1.0]:
		var pp := gp + perp * side * 3.8
		ch.cyl("concrete", Vector3(pp.x, gy, pp.y), 0.34, 0.3, 5.2, 8, Color(0.86, 0.84, 0.8), true)
	ch.obox("concrete", Vector3(gp.x, gy + 5.2, gp.y), Vector3(8.6, 0.5, 0.5), atan2(perp.x, perp.y), Color(0.86, 0.84, 0.8))
	_sign_quad("sign", Vector3(gp.x, gy + 4.3, gp.y) - Vector3(dir.x, 0, dir.y) * 0.3, Vector3(-dir.x, 0.04, -dir.y).normalized(), 5.6, 0.75, Assets.sign_uv(91))


# ---------------------------------------------------------------- village --

func _village() -> void:
	var C := GameWorld.VILLAGE_C
	var base_y := 0.55
	var cv := Vector3(C.x, base_y, C.y)
	# ---- mud lanes: 4 radial lanes + ring lane + central square ----
	var lane_col: Color = _c("7a6446")
	var lane_angles := [0.25, 1.75, 3.25, -0.28]
	for la in lane_angles:
		var dir := Vector2(cos(float(la)), sin(float(la)))
		var perp := Vector2(-dir.y, dir.x)
		var rr := 11.0
		while rr < 112.0:
			var p := C + dir * rr
			# Leave the asphalt village spur clear: mud lanes only on unpaved ground.
			if w.road_dist(p.x, p.y) > 2.0:
				ch.obox("wall", Vector3(p.x, w.height(p.x, p.y) + 0.06, p.y), Vector3(4.3, 0.14, 7.2), atan2(dir.x, dir.y), lane_col, lane_col * 1.1)
			rr += 6.0
	var ra := 0.0
	while ra < TAU:
		var p2 := C + Vector2(cos(ra), sin(ra)) * 56.0
		if w.height(p2.x, p2.y) < 1.2 and w.road_dist(p2.x, p2.y) > 6.0 and not w.is_water(p2.x, p2.y):
			ch.obox("wall", Vector3(p2.x, w.height(p2.x, p2.y) + 0.045, p2.y), Vector3(4.2, 0.1, 9.6), -ra + PI * 0.5, lane_col * 0.94, lane_col)
		ra += TAU / 38.0
	# central square paving (circular)
	ch.cyl("brick", Vector3(cv.x, base_y + 0.02, cv.z), 11.5, 11.5, 0.12, 20, Color(0.9, 0.84, 0.72), true, Color(0.94, 0.88, 0.78))
	# banyan tree + platform in the centre
	w._add_tree_at(C.x, C.y, "banyan", 1.25)
	ch.cyl("concrete", Vector3(cv.x, base_y + 0.1, cv.z), 4.2, 4.0, 0.42, 14, Color(0.68, 0.64, 0.56), true, Color(0.78, 0.74, 0.66))
	for k in 6:
		var ba := TAU * k / 6.0 + 0.3
		var bp := Vector3(cv.x + cos(ba) * 8.6, base_y + 0.5, cv.z + sin(ba) * 8.6)
		ch.obox("brick", bp, Vector3(0.5, 0.1, 1.8), -ba, _c("8a5a32"))
		ch.obox("brick", bp + Vector3(-sin(ba), 0.33, cos(ba)) * 0.0 + Vector3(-sin(ba), 0.0, cos(ba)) * 0.22, Vector3(0.1, 0.6, 1.8), -ba, _c("8a5a32"))
	# small shrine + overhead water tank + lamps
	_village_shrine(Vector3(cv.x + 14.5, base_y, cv.z - 4.5), 0.2)
	# overhead tank
	var tk := Vector3(cv.x - 13.0, base_y, cv.z + 4.0)
	for lx in [-1.1, 1.1]:
		for lz in [-1.1, 1.1]:
			ch.cyl("concrete", tk + Vector3(lx, 0, lz), 0.16, 0.14, 5.4, 6, Color(0.6, 0.58, 0.54), true)
	ch.obox("tin", tk + Vector3(0, 6.4, 0), Vector3(3.0, 2.0, 3.0), 0.0, _c("1f5f9a"), _c("e6e1d4"))
	ch.obox("concrete", tk + Vector3(0, 5.4, 0), Vector3(2.9, 0.2, 2.9), 0.0, Color(0.6, 0.58, 0.54))
	w.boxes.append(Rect2(tk.x - 1.5, tk.z - 0.5, 3.0, 1.0))
	for lp in [[0.0, 0.0], [9.0, 8.0], [-9.0, -8.0], [7.0, -10.0]]:
		var lwp := Vector3(cv.x + float(lp[0]), base_y + 0.08, cv.z + float(lp[1]))
		_simple_lamp(lwp, Color("ffd28a"), 2.6, 19.0, 4.4)
	# two tea stalls near the square
	_village_shop(Vector3(cv.x + 9.0, base_y, cv.z + 10.5), 0.9, 116)
	_village_shop(Vector3(cv.x - 8.5, base_y, cv.z + 11.0), 2.1, 77)
	# ---- houses on two rings ----
	var houses := 0
	var tries := 0
	var occupied: Array[Vector3] = []  # x, z, radius
	while houses < 30 and tries < 200:
		tries += 1
		var ring := 0 if houses < 12 else 1
		var ang := rng.randf() * TAU
		var rr2 := rng.randf_range(25.0, 40.0) if ring == 0 else rng.randf_range(64.0, 98.0)
		# keep clear of lanes
		var ok := true
		for la2 in lane_angles:
			var da := absf(wrapf(ang - float(la2), -PI, PI))
			if da < 0.24 + 3.0 / rr2:
				ok = false
		if not ok:
			continue
		var pos := C + Vector2(cos(ang), sin(ang)) * rr2
		if w.road_dist(pos.x, pos.y) < 9.5:
			continue
		# align houses along the lane/ring: face the nearest lane for ring 1, face the centre for ring 0
		var to_c := (C - pos).normalized()
		var face_dir := to_c
		if ring == 1:
			# face the closest radial lane
			var best := INF
			for la3 in lane_angles:
				var ld := Vector2(cos(float(la3)), sin(float(la3)))
				var proj := pos + Vector2.ZERO
				var rel := (pos - C)
				var along := rel.dot(ld)
				var off := (rel - ld * along).length()
				if off < best:
					best = off
					face_dir = (-ld if ld.dot(rel - ld * along) > 0.0 else ld) * (1.0 if off > 0.0 else 1.0)
					# point from house toward the lane line
					face_dir = (-Vector2(rel.y * ld.x - rel.x * ld.y, 0.0)) if false else face_dir
			# simpler: face toward village centre but rotated slightly outward
			face_dir = (to_c + Vector2(-to_c.y, to_c.x) * (0.6 if rng.randf() < 0.5 else -0.6)).normalized()
		var yaw_h := atan2(-face_dir.y, -face_dir.x) if false else atan2(face_dir.y, -face_dir.x)
		# check: Basis(UP,yaw).x = (cos yaw, 0, -sin yaw) should equal -face_dir → cos yaw = -face_dir.x, sin yaw = face_dir.y
		yaw_h = atan2(face_dir.y, -face_dir.x)
		# collision with existing buildings
		var coll := false
		for oc in occupied:
			if Vector2(oc.x, oc.y).distance_to(pos) < oc.z + 7.5:
				coll = true
		if coll:
			continue
		var hp := Vector3(pos.x, base_y, pos.y)
		var kind_r := rng.randf()
		var rad := 8.5
		if kind_r < 0.36:
			_village_hut(hp, yaw_h)
		elif kind_r < 0.82:
			_village_farmhouse(hp, yaw_h)
			rad = 10.0
		else:
			_village_shop(hp, yaw_h, [12, 12, 60, 4, 5, 59, 76, 7][rng.randi() % 8])
			rad = 8.0
		occupied.append(Vector3(pos.x, pos.y, 9.0))
		houses += 1
		# vegetation around the house
		var fb := Basis(Vector3.UP, yaw_h)
		for b in rng.randi_range(2, 4):
			var bo := fb * Vector3(rng.randf_range(-8.0, 6.0), 0.0, rng.randf_range(6.0, 10.0) * (1.0 if b % 2 == 0 else -0.7))
			var bp3 := pos + Vector2(bo.x, bo.z)
			if w.road_dist(bp3.x, bp3.y) > 4.0:
				w.banana_spots.append([Vector3(bp3.x, base_y + 0.02, bp3.y), rng.randf() * TAU, rng.randf_range(0.85, 1.2)])
		if rng.randf() < 0.85:
			var to := fb * Vector3(rng.randf_range(2.0, 7.0), 0.0, rng.randf_range(6.5, 10.0))
			var tp := pos + Vector2(to.x, to.z)
			if w.road_dist(tp.x, tp.y) > 4.5:
				w._add_tree_at(tp.x, tp.y, ["coconut", "mango", "neem", "coconut", "palm"][rng.randi() % 5], rng.randf_range(0.85, 1.15))
		for sb in rng.randi_range(2, 4):
			var so := fb * Vector3(rng.randf_range(-9.0, 8.0), 0.0, rng.randf_range(5.0, 9.0) * (1.0 if sb % 2 == 0 else -1.0))
			var sp := pos + Vector2(so.x, so.z)
			w.shrub_spots.append([Vector3(sp.x, base_y + 0.02, sp.y), rng.randf_range(0.7, 1.2)])
	# extra props: tractor, trailer, windpump, milk churns, scarecrows
	var tr_p := Vector3(C.x + 76.0, w.height(C.x + 76.0, C.y - 42.0) + 0.05, C.y - 42.0)
	_prop("tractor", Transform3D(Basis(Vector3.UP, 0.7), tr_p) * Assets.fit_dims(Assets.glb_mesh("props/tractor.glb"), Vector3(2.3, 3.0, 4.5)))
	_prop("trailer", Transform3D(Basis(Vector3.UP, 0.75), tr_p + Vector3(3.6, 0.0, 3.0)) * Assets.fit_dims(Assets.glb_mesh("props/trailer.glb"), Vector3(2.2, 2.1, 5.5)))
	var wp_pos := Vector3(C.x + 34.0, 0.0, C.y + 96.0)
	var wp_mesh: Mesh = Assets.glb_mesh("props/windpump.glb")
	if wp_mesh != null:
		_prop("windpump", Transform3D(Basis(Vector3.UP, 0.6), Vector3(wp_pos.x, w.height(wp_pos.x, wp_pos.z) + 0.1, wp_pos.z)) * Assets.fit_dims(wp_mesh, Vector3(3.2, 11.0, 4.4)))
	for k in 5:
		_prop("milk_churn", Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(cv.x + 7.2 + k * 0.5, base_y + 0.1, cv.z + 8.4 + rng.randf_range(-0.3, 0.3))))
	_prop("food_cart", Transform3D(Basis(Vector3.UP, 1.9), Vector3(cv.x + 6.0, base_y + 0.12, cv.z + 13.5)))
	# fences along a couple of field edges
	for k in 7:
		_prop("fence", Transform3D(Basis(Vector3.UP, 0.3), Vector3(C.x + 96.0 + k * 2.4, w.height(C.x + 96.0, C.y - 56.0) + 0.1, C.y - 56.0 + k * 0.75)))


func _village_hut(pos: Vector3, yaw: float) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), pos)
	var walls: Array = ["e8d2a8", "d9b98c", "f0e2c4", "c9a37a", "9ec7bd", "e0a98a", "e6c66a"]
	var wall: Color = _c(walls[rng.randi() % walls.size()])
	var concrete := Color(0.58, 0.55, 0.5)
	var wd := rng.randf_range(5.2, 6.2)
	var dp := rng.randf_range(4.8, 5.6)
	var h := rng.randf_range(2.7, 3.1)
	# main box
	ch.obox("wall", f * Vector3(dp * 0.5, h * 0.5, 0), Vector3(dp, h, wd), yaw, wall, concrete * 0.85)
	# hip roof (clay tiles)
	var o := 0.7
	var x0 := -o
	var x1 := dp + o
	var hz := wd * 0.5 + o
	var rise := rng.randf_range(1.7, 2.2)
	var xm := (x0 + x1) * 0.5
	var ins := minf(dp, wd) * 0.3
	var rc: Color = _c(["b2522b", "a54825", "bd5f38", "8f4428"][rng.randi() % 4])
	var ra := f * Vector3(xm, h + rise, -hz + ins)
	var rb := f * Vector3(xm, h + rise, hz - ins)
	var e00 := f * Vector3(x0, h, -hz)
	var e01 := f * Vector3(x0, h, hz)
	var e10 := f * Vector3(x1, h, -hz)
	var e11 := f * Vector3(x1, h, hz)
	_roof_q(ra, rb, e01, e00, rc)
	_roof_q(rb, ra, e10, e11, rc * 0.94)
	_roof_t(e10, e00, ra, rc * 0.97)
	_roof_t(e01, e11, rb, rc * 0.9)
	# verandah slab + posts + door + window
	var vd := 1.5
	ch.obox("concrete", f * Vector3(-vd * 0.5, h - 0.35, 0), Vector3(vd + 0.3, 0.14, wd * 0.86), yaw, concrete * 0.95)
	for pz in [-wd * 0.36, 0.0, wd * 0.36]:
		ch.cyl("brick", f * Vector3(-vd + 0.15, 0, pz), 0.11, 0.1, h - 0.42, 6, _c("6a4a2c"), true)
	_glass_face(f * Vector3(-0.04, 1.15, 0.0), (f.basis * Vector3(-1, 0, 0)).normalized(), 1.0, 1.9, _c("3b2a1c"), 0.5, 0.0)
	ch.obox("wall", f * Vector3(-0.02, 1.05, wd * 0.32), Vector3(0.1, 0.75, 0.75), yaw, _c("4a3a2a"))
	# small mud plinth
	ch.obox("concrete", f * Vector3(dp * 0.5, 0.16, 0), Vector3(dp + 0.5, 0.34, wd + 0.5), yaw, concrete * 0.8)
	var c0 := f * Vector3(-vd, 0, -wd * 0.55)
	var c1 := f * Vector3(dp, 0, wd * 0.55)
	w.boxes.append(Rect2(minf(c0.x, c1.x), minf(c0.z, c1.z), absf(c1.x - c0.x), absf(c1.z - c0.z)))


func _village_farmhouse(pos: Vector3, yaw: float) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), pos)
	var walls: Array = ["f0e5cf", "e8d5b4", "a9d0c4", "f2d0a8", "e6b7a0", "dfe6d6", "f5ecda", "e9c46a"]
	var wall: Color = _c(walls[rng.randi() % walls.size()])
	var accent: Color = _c(["1f4e5a", "2e5d3a", "7a2b22", "3a3f63", "165c55"][rng.randi() % 5])
	var concrete := Color(0.6, 0.58, 0.54)
	var wd := rng.randf_range(6.2, 7.0)
	var dp := rng.randf_range(6.0, 6.8)
	var h := 6.1
	ch.obox("wall", f * Vector3(dp * 0.5, h * 0.5, 0), Vector3(dp, h, wd), yaw, wall, concrete * 0.82)
	ch.obox("concrete", f * Vector3(dp * 0.5 + 0.02, 0.3, 0), Vector3(dp + 0.2, 0.6, wd + 0.2), yaw, concrete * 0.85)
	# pitched clay roof (ridge along Z), gable roof
	var o := 0.75
	var x0 := -o
	var x1 := dp + o
	var hz := wd * 0.5 + o
	var rise := rng.randf_range(2.0, 2.5)
	var xm := dp * 0.5
	var rc: Color = _c(["b2522b", "a54825", "bd5f38", "8f4428", "c26a3d"][rng.randi() % 5])
	var ra := f * Vector3(xm, h + rise, -hz)
	var rb := f * Vector3(xm, h + rise, hz)
	_roof_q(ra, rb, f * Vector3(x0, h, hz), f * Vector3(x0, h, -hz), rc)
	_roof_q(rb, ra, f * Vector3(x1, h, -hz), f * Vector3(x1, h, hz), rc * 0.94)
	# gable triangles (wall colour)
	ch.obox("concrete", f * Vector3(xm, h - 0.02, 0), Vector3(dp + 0.3, 0.18, wd + 0.3), yaw, concrete * 0.9)
	# windows on front (local -X) & side
	var tint: Color = _c("23495c")
	for fz in [-wd * 0.28, wd * 0.28]:
		for fy in [1.75, 4.45]:
			_glass_face(f * Vector3(-0.045, fy, fz), (f.basis * Vector3(-1, 0, 0)).normalized(), 1.25, 1.35, tint, rng.randf())
			ch.obox("concrete", f * Vector3(-0.28, fy + 0.85, fz), Vector3(0.7, 0.1, 1.6), yaw, concrete)
	# door + porch + balcony
	ch.obox("tin", f * Vector3(-0.04, 1.5, 0.0), Vector3(0.1, 2.1, 1.15), yaw, _c("5a3a22"))
	ch.obox("concrete", f * Vector3(-0.9, 3.25, 0.0), Vector3(1.8, 0.16, 4.2), yaw, concrete * 1.02)
	for pz in [-1.8, 1.8]:
		ch.cyl("brick", f * Vector3(-1.6, 0.15, pz), 0.15, 0.13, 3.05, 6, _c("7a5a3a"), true)
	ch.obox("wall", f * Vector3(-1.76, 3.68, 0.0), Vector3(0.1, 0.72, 4.2), yaw, accent)
	ch.obox("concrete", f * Vector3(-0.85, 0.25, 0.0), Vector3(1.9, 0.4, 5.0), yaw, concrete * 0.85)
	_glass_face(f * Vector3(-0.045, 4.3, 0.0), (f.basis * Vector3(-1, 0, 0)).normalized(), 1.8, 1.9, tint, rng.randf())
	# side windows
	for sx in [dp * 0.3, dp * 0.7]:
		for fy2 in [1.8, 4.4]:
			_glass_face(f * Vector3(sx, fy2, -wd * 0.5 - 0.045), (f.basis * Vector3(0, 0, -1)).normalized(), 1.1, 1.25, tint, rng.randf())
			_glass_face(f * Vector3(sx, fy2, wd * 0.5 + 0.045), (f.basis * Vector3(0, 0, 1)).normalized(), 1.1, 1.25, tint, rng.randf())
	# compound wall along the front with a gate gap
	var z_gate := wd * 0.5 + 0.0
	ch.obox("wall", f * Vector3(-4.6, 0.55, -z_gate * 0.62), Vector3(0.22, 1.1, wd * 0.62 - 1.4), yaw, wall * 0.9, concrete)
	ch.obox("wall", f * Vector3(-4.6, 0.55, z_gate * 0.66), Vector3(0.22, 1.1, wd * 0.58 - 1.4), yaw, wall * 0.9, concrete)
	ch.obox("tin", f * Vector3(-4.6, 0.85, 0.0), Vector3(0.08, 1.2, 1.9), yaw, _c("2a2e33"))
	# water tank on roof
	ch.cyl("tin", f * Vector3(dp * 0.6, h, wd * 0.25), 0.55, 0.52, 1.25, 8, Color(0.03, 0.035, 0.04), true)
	var c0 := f * Vector3(-2.2, 0, -wd * 0.55)
	var c1 := f * Vector3(dp, 0, wd * 0.55)
	w.boxes.append(Rect2(minf(c0.x, c1.x), minf(c0.z, c1.z), absf(c1.x - c0.x), absf(c1.z - c0.z)))


func _village_shop(pos: Vector3, yaw: float, sign_idx: int) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), pos)
	var walls: Array = ["e8d5b4", "a9d0c4", "e6b7a0", "f0d488", "f5ecda"]
	var wall: Color = _c(walls[rng.randi() % walls.size()])
	var accent: Color = _c(["b71c1c", "1b5e20", "0d47a1", "e65100", "4a148c"][rng.randi() % 5])
	var concrete := Color(0.6, 0.58, 0.54)
	var wd := rng.randf_range(4.6, 5.6)
	var dp := 4.6
	var h := 3.3
	ch.obox("wall", f * Vector3(dp * 0.5, h * 0.5, 0), Vector3(dp, h, wd), yaw, wall, concrete * 0.85)
	# open shop front with glowing interior + counter
	_glass_face(f * Vector3(-0.03, 1.45, 0.0), (f.basis * Vector3(-1, 0, 0)).normalized(), wd - 0.9, 2.2, Color(1.0, 0.84, 0.58), rng.randf(), 1.0)
	ch.obox("wall", f * Vector3(-0.3, 0.55, 0.0), Vector3(0.5, 0.9, wd - 0.7), yaw, accent * 0.8, concrete)
	ch.obox("wall", f * Vector3(-0.14, 2.95, 0.0), Vector3(0.3, 0.95, wd - 0.1), yaw, accent)
	_sign_quad("sign", f * Vector3(-0.3, 2.98, 0.0), (f.basis * Vector3(-1, 0, 0)).normalized(), wd - 0.35, (wd - 0.35) * 0.25, Assets.sign_uv(sign_idx))
	# tin awning
	ch.obox("tin", f * Vector3(-0.85, 2.62, 0.0), Vector3(1.5, 0.08, wd + 0.1), yaw, accent.lerp(Color.WHITE, 0.25), accent * 0.8)
	for pz in [-wd * 0.44, wd * 0.44]:
		ch.cyl("tin", f * Vector3(-1.45, 0.0, pz), 0.05, 0.05, 2.55, 5, _c("3a3d40"), true)
	# sloped tin roof
	ch.obox("tin", f * Vector3(dp * 0.5, h + 0.25, 0), Vector3(dp + 1.0, 0.14, wd + 0.7), yaw, _c(["8e9aa2", "a35a3a", "7f8b93"][rng.randi() % 3]), _c("6f7a80"))
	var c0 := f * Vector3(-1.6, 0, -wd * 0.55)
	var c1 := f * Vector3(dp, 0, wd * 0.55)
	w.boxes.append(Rect2(minf(c0.x, c1.x), minf(c0.z, c1.z), absf(c1.x - c0.x), absf(c1.z - c0.z)))


func _village_shrine(pos: Vector3, yaw: float) -> void:
	var f := Transform3D(Basis(Vector3.UP, yaw), pos)
	var cream: Color = _c("f1e3c2")
	var saffron: Color = _c("e08a2c")
	var terra: Color = _c("b34a26")
	ch.obox("concrete", f * Vector3(0, 0.3, 0), Vector3(4.6, 0.6, 4.6), yaw, Color(0.7, 0.66, 0.6), Color(0.82, 0.78, 0.7))
	ch.obox("wall", f * Vector3(0, 1.75, 0), Vector3(2.6, 2.0, 2.6), yaw, cream, Color(0.78, 0.74, 0.66))
	ch.obox("wall", f * Vector3(0, 2.95, 0), Vector3(2.9, 0.5, 2.9), yaw, saffron, terra)
	ch.obox("wall", f * Vector3(0, 3.45, 0), Vector3(2.2, 0.55, 2.2), yaw, terra, saffron)
	ch.cyl("tin", f * Vector3(0, 3.72, 0), 0.18, 0.06, 1.3, 6, _c("e3b23c"), true)
	ch.cyl("tin", f * Vector3(0.5, 4.9, 0.4), 0.05, 0.035, 2.6, 5, Color(0.3, 0.3, 0.3), true)
	ch.obox("paint", f * Vector3(0.95, 7.0, 0.45), Vector3(0.8, 0.55, 0.04), yaw, _c("e07a1c"))
	var c := f * Vector3(0, 0, 0)
	w.boxes.append(Rect2(c.x - 2.3, c.z - 2.3, 4.6, 4.6))
	_simple_lamp(f * Vector3(-2.6, 0.0, 0.0), Color("ffd28a"), 2.2, 14.0, 3.4)


func _roof_q(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.y < 0.0:
		ch.quad("roof", a, d, c, b, col)
	else:
		ch.quad("roof", a, b, c, d, col)


func _roof_t(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.y < 0.0:
		ch.tri("roof", a, c, b, col)
	else:
		ch.tri("roof", a, b, c, col)


# ----------------------------------------------------------------- fields --

func _fields() -> void:
	var C := GameWorld.VILLAGE_C
	var count := 0
	# grid of plot centres around the village
	for gx in range(-7, 8):
		for gz in range(-6, 7):
			var cx := C.x + gx * 28.0
			var cz := C.y + gz * 21.0
			var x0 := cx - 12.2
			var x1 := cx + 12.2
			var z0 := cz - 8.4
			var z1 := cz + 8.4
			if x1 > -18.0:
				continue
			var cc := Vector2(cx, cz)
			if cc.distance_to(C) < 102.0 or cc.distance_to(C) > 180.0:
				continue
			# keep clear of lake, river, riverbed & roads
			if cc.distance_to(GameWorld.LAKE_C) < GameWorld.LAKE_R + 46.0:
				continue
			if cc.x < -400.0:
				continue
			var road_ok := true
			for k in 9:
				var px := lerpf(x0, x1, (k % 3) / 2.0)
				var pz := lerpf(z0, z1, (k / 3) / 2.0)
				if w.road_dist(px, pz) < 9.0 or w.water_depth(px, pz) > 0.0 or w._in_paved(px, pz):
					road_ok = false
			if not road_ok:
				continue
			# terrain must be reasonably flat
			var hmin := INF
			var hmax := -INF
			for k in 4:
				var px2 := x0 if k % 2 == 0 else x1
				var pz2 := z0 if k < 2 else z1
				var hh: float = w.height(px2, pz2)
				hmin = minf(hmin, hh)
				hmax = maxf(hmax, hh)
			if hmax - hmin > 0.9:
				continue
			var fy := hmax + 0.08
			var kind := (gx + gz + 64) % 4
			# split into two sub plots with a middle bund
			var xm := cx
			var mud: Color = _c("3f3a26")
			ch.quad("wall", Vector3(x0, fy - 0.03, z0), Vector3(x1, fy - 0.03, z0), Vector3(x1, fy - 0.03, z1), Vector3(x0, fy - 0.03, z1), mud, Vector3.UP)
			# bunds (raised earth)
			var bc: Color = _c("6a5a3a")
			ch.obox("wall", Vector3(cx, fy + 0.05, z0), Vector3(24.9, 0.34, 0.45), 0.0, bc, _c("5a6a34"))
			ch.obox("wall", Vector3(cx, fy + 0.05, z1), Vector3(24.9, 0.34, 0.45), 0.0, bc, _c("5a6a34"))
			ch.obox("wall", Vector3(x0, fy + 0.05, cz), Vector3(0.45, 0.34, 17.2), 0.0, bc, _c("5a6a34"))
			ch.obox("wall", Vector3(x1, fy + 0.05, cz), Vector3(0.45, 0.34, 17.2), 0.0, bc, _c("5a6a34"))
			ch.obox("wall", Vector3(cx, fy + 0.05, cz), Vector3(0.42, 0.32, 16.8), 0.0, bc, _c("5a6a34"))
			w.paddy_fields.append({"x0": x0 + 0.4, "z0": z0 + 0.4, "x1": xm - 0.35, "z1": z1 - 0.4, "y": fy, "kind": kind, "h": rng.randf_range(0.88, 1.08)})
			w.paddy_fields.append({"x0": xm + 0.35, "z0": z0 + 0.4, "x1": x1 - 0.4, "z1": z1 - 0.4, "y": fy, "kind": (kind + 1) % 4, "h": rng.randf_range(0.82, 1.05)})
			count += 1
			if count % 4 == 2:
				# scarecrow
				var sp := Vector3(cx + rng.randf_range(-6.0, 6.0), fy + 0.1, cz + rng.randf_range(-3.0, 3.0))
				ch.cyl("tin", sp, 0.04, 0.035, 1.9, 5, _c("6a5234"), true)
				ch.obox("tin", sp + Vector3(0, 1.35, 0), Vector3(1.5, 0.07, 0.07), rng.randf() * 3.0, _c("6a5234"))
				ch.obox("paint", sp + Vector3(0, 1.2, 0), Vector3(0.62, 0.62, 0.28), rng.randf() * 3.0, _c(["c0392b", "2f6f9f", "e0a020"][count % 3]))
				ch.cyl("wall", sp + Vector3(0, 1.92, 0), 0.2, 0.16, 0.32, 7, _c("d9c69a"), true, _c("e6d6ae"))
			if count % 5 == 1:
				var wp2 := Vector3(x0 - 2.5, hmax, cz + rng.randf_range(-5.0, 5.0))
				_prop("fence", Transform3D(Basis(Vector3.UP, 0.0), wp2 + Vector3(0, 0.1, 0)))
				_prop("fence", Transform3D(Basis(Vector3.UP, 0.0), wp2 + Vector3(0, 0.1, 2.5)))
	w.paddy_fields.append({}) # keep array non-empty marker removed below
	w.paddy_fields.pop_back()


# ------------------------------------------------------ gated communities --

func _gated_communities() -> void:
	var clusters := [
		[Vector3(358.0, 0.0, 86.0), 0.03, 3, "Dream Homes"],
		[Vector3(472.0, 0.0, 96.0), -0.04, 3, "Garden City Enclave"],
		[Vector3(356.0, 0.0, -156.0), 0.05, 2, "Lake View Residency"],
		[Vector3(478.0, 0.0, -148.0), 0.0, 3, "Nandi Heights"],
		[Vector3(66.0, 0.0, 386.0), 0.02, 3, "Mysuru Road Enclave"],
		[Vector3(74.0, 0.0, 478.0), -0.03, 2, "Silk Garden Apartments"],
		[Vector3(-368.0, 0.0, 118.0), 0.06, 3, "Kaveri Nagar"],
		[Vector3(-372.0, 0.0, -96.0), -0.05, 2, "Sai Enclave"],
	]
	var wall_cols: Array = ["e8d5b4", "f0e5cf", "dcb996", "e8c49f", "cf8c6f", "e1aa8b", "a9c7bd", "f0d488", "f2d9a0", "dfe6d6"]
	var accent_cols: Array = ["7a2b22", "1f4e5a", "2e5d3a", "8a5a1c", "3a3f63", "165c55"]
	var concrete := Color(0.6, 0.59, 0.57)
	for cl in clusters:
		var center: Vector3 = cl[0]
		var yaw: float = cl[1]
		var nt: int = cl[2]
		var name_idx: int = 75
		if cl[3] == "Mysuru Road Enclave":
			name_idx = 105
		elif cl[3] == "Nandi Heights":
			name_idx = 100
		elif cl[3] == "Kaveri Nagar":
			name_idx = 108
		var by: float = w.height(center.x, center.z)
		var origin := Vector3(center.x, by - 0.25, center.z)
		var b := Basis(Vector3.UP, yaw)
		# compound wall: 46 x 34 m courtyard
		var hw := 23.0
		var hd := 17.0
		for side in 4:
			var mid := 0.0 if side % 2 == 0 else 0.0
			if side == 0:
				ch.obox("wall", origin + b * Vector3(0, 0.95, -hd), Vector3(hw * 2.0, 1.9, 0.3), yaw, Color(0.9, 0.87, 0.8), _c("c9642e"))
			elif side == 2:
				ch.obox("wall", origin + b * Vector3(-11.5, 0.95, hd), Vector3(hw - 11.5, 1.9, 0.3), yaw, Color(0.9, 0.87, 0.8), _c("c9642e"))
				ch.obox("wall", origin + b * Vector3(11.5, 0.95, hd), Vector3(hw - 11.5, 1.9, 0.3), yaw, Color(0.9, 0.87, 0.8), _c("c9642e"))
			elif side == 1:
				ch.obox("wall", origin + b * Vector3(hw, 0.95, 0), Vector3(0.3, 1.9, hd * 2.0), yaw, Color(0.9, 0.87, 0.8), _c("c9642e"))
			else:
				ch.obox("wall", origin + b * Vector3(-hw, 0.95, 0), Vector3(0.3, 1.9, hd * 2.0), yaw, Color(0.9, 0.87, 0.8), _c("c9642e"))
		# gate posts & sign (front side = local +Z, facing the highway side)
		for gs: float in [-1.0, 1.0]:
			ch.obox("wall", origin + b * Vector3(gs * 4.6, 1.8, hd), Vector3(0.9, 3.6, 0.9), yaw, Color(0.92, 0.9, 0.85), _c("c9642e"))
		ch.obox("wall", origin + b * Vector3(0, 3.5, hd), Vector3(10.4, 0.6, 0.5), yaw, _c("3a4048"))
		_sign_quad("sign", origin + b * Vector3(0, 3.5, hd + 0.28), (b * Vector3(0, 0, 1)).normalized(), 6.4, 0.85, Assets.sign_uv(name_idx))
		# gate bars (open)
		for gs: float in [-1.0, 1.0]:
			ch.obox("tin", origin + b * Vector3(gs * 5.2, 0.95, hd - 0.8), Vector3(1.0, 1.7, 0.1), yaw + gs * 0.5, _c("202428"))
		# lawn
		ch.obox("lawn", origin + b * Vector3(0, 0.12, 0), Vector3(hw * 2.0 - 1.6, 0.24, hd * 2.0 - 1.6), yaw, Color(0.58, 0.76, 0.44), Color(0.66, 0.84, 0.5))
		# apartment towers
		var slots := [Vector3(-12.5, 0, -6.5), Vector3(0.5, 0, -7.0), Vector3(13.0, 0, -6.0), Vector3(-6.0, 0, 6.5), Vector3(7.5, 0, 6.8)]
		for t in nt:
			var sp: Vector3 = slots[t]
			var sx := 10.0
			var sz := 11.5
			var floors := 4 + ((t * 3 + int(center.x)) % 4)
			var h := 3.05 * floors + 3.4
			var tw := Color(_c(wall_cols[(t * 5 + int(absf(center.z))) % wall_cols.size()]))
			var ta := Color(_c(accent_cols[(t * 2 + int(absf(center.x))) % accent_cols.size()]))
			var f := Transform3D(b, origin + b * Vector3(sp.x, 0.12, sp.z))
			_city_fn._tower_core(f, -sx * 0.5, sx * 0.5, -sz * 0.5, sz * 0.5, 0.0, h, tw, ta, concrete, true)
			w.boxes.append(_rect_from(b, origin, Vector3(sp.x, 0, sp.z), sx + 0.6, sz + 0.6))
			# trees around tower
			var tp := origin + b * Vector3(sp.x + rng.randf_range(-7.5, 7.5), 0.0, sp.z + rng.randf_range(-8.0, 8.0))
			if not _close_to_boxes(tp.x, tp.z, 5.0):
				w._add_tree_at(tp.x, tp.z, ["palm", "neem", "gulmohar", "coconut"][rng.randi() % 4], rng.randf_range(0.8, 1.05))
		# paved driveway from gate
		ch.obox("street", origin + b * Vector3(0, 0.16, 2.0), Vector3(6.0, 2.0, 1.0) + Vector3(0, 0, 30.0), yaw, Color(0.86, 0.84, 0.8))


func _rect_from(b: Basis, origin: Vector3, local_c: Vector3, lx: float, lz: float) -> Rect2:
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for px in [-lx * 0.5, lx * 0.5]:
		for pz in [-lz * 0.5, lz * 0.5]:
			var wp: Vector3 = origin + b * (local_c + Vector3(px, 0, pz))
			mn = Vector2(minf(mn.x, wp.x), minf(mn.y, wp.z))
			mx = Vector2(maxf(mx.x, wp.x), maxf(mx.y, wp.z))
	return Rect2(mn.x, mn.y, mx.x - mn.x, mx.y - mn.y)


func _close_to_boxes(x: float, z: float, pad: float) -> bool:
	for rc in w.boxes:
		if x > rc.position.x - pad and x < rc.end.x + pad and z > rc.position.y - pad and z < rc.end.y + pad:
			return true
	return false
