extends RefCounted
## Procedural city blocks: multi-storey Indian buildings with balconies, sunshades,
## shopfronts, signboards, awnings, rooftop tanks / solar heaters, parks and interior towers.
## Frontage frame: origin on the road centreline, +X into the block, +Z along frontage.

const Landmarks = preload("res://scripts/world_landmarks.gd")
const Assets = preload("res://scripts/world_assets.gd")
const FLOOR_H := 3.05
const WALLS := ["e8d5b4", "f0e5cf", "dcb996", "e8c49f", "cf8c6f", "e1aa8b", "a9c7bd", "8fb0b5", "d7e0e4", "f0d488", "e9b34c", "f5ecda", "c9976c", "bf8f74", "dfe6d6", "ecdcc4", "f0c8a4", "dfa37c", "9bbcaa", "c4d1b8", "e4eaee", "d6b98c", "b8a48c", "efe0cf", "e7bfa4", "f2d9a0"]
const ACCENTS := ["7a2b22", "1f4e5a", "2e5d3a", "8a5a1c", "3a3f63", "6b1f2a", "165c55", "9c4a1a", "495057", "7a4a12", "254a3a", "5c2a52"]
const GLASS := ["1c3d4d", "23495c", "1a3542", "2a5568", "1f4048", "16303c", "2c5a66"]
const ROOFS := ["b2522b", "a54825", "bd5f38", "8f4428", "c26a3d", "9a4a2a"]
const AWNINGS := [["c0392b", "f3ecdc"], ["1e7a4f", "f3ecdc"], ["e0a020", "7a2b22"], ["2b5fa8", "f3ecdc"], ["7d3c98", "f3ecdc"], ["d35400", "fff2d2"]]
const SHOP_POOL := [[0, 1, 4, 5, 26, 77, 78, 115, 36, 37], [1, 25, 35, 33, 34, 104, 111, 112, 114, 102], [2, 9, 16, 28, 93, 106, 82], [3, 14, 101, 70, 71, 69], [6, 23, 29, 39, 40, 66, 67, 68, 92, 109], [7, 60, 59, 58, 61, 38, 76], [8, 54, 51, 52, 53, 48, 49, 50, 85], [12, 13, 15, 17, 80, 81, 18, 86, 87, 88], [65, 94, 100, 105, 108, 110, 96], [5, 21, 27, 90, 103, 113, 116]]

var w: GameWorld
var rng := RandomNumberGenerator.new()
var ch: RefCounted
var gch: RefCounted
var dch: RefCounted


func _c(h: String) -> Color:
	return Color(h).srgb_to_linear()


func _pick(arr: Array) -> Variant:
	return arr[rng.randi() % arr.size()]


func build(world: GameWorld) -> void:
	w = world
	rng.seed = 24601
	ch = w.chunk_structure
	gch = w.chunk_ground
	dch = w.chunk_detail
	for bi in 6:
		for bj in 6:
			var key := Vector2i(bi, bj)
			var center := Vector3(-200.0 + 80.0 * bi, 0.0, -200.0 + 80.0 * bj)
			if key in w.park_blocks:
				_build_park(center)
			elif Landmarks.is_special(key):
				Landmarks.build_block(w, key, center, rng)
			else:
				_build_block(center, bi, bj)


# ------------------------------------------------------------------ helpers

func _box(key: String, frame: Transform3D, yaw: float, cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, col: Color, col_top = null, skip_bottom := true) -> void:
	ch.obox(key, frame * Vector3(cx, cy, cz), Vector3(sx, sy, sz), yaw, col, col_top, skip_bottom)


func _box3(key: String, frame: Transform3D, yaw: float, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, col: Color, col_top = null, skip_bottom := true) -> void:
	ch.obox(key, frame * Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), yaw, col, col_top, skip_bottom)


func _q_uv(key: String, frame: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n_local: Vector3, col: Color, uva: Vector2, uvb: Vector2, uvc: Vector2, uvd: Vector2, uv2 := Vector2(-1, -1)) -> void:
	ch.quad_uv(key, frame * a, frame * b, frame * c, frame * d, (frame.basis * n_local).normalized(), col, uva, uvb, uvc, uvd, uv2)


func _q(key: String, frame: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n_local: Vector3, col: Color) -> void:
	ch.quad(key, frame * a, frame * b, frame * c, frame * d, col, (frame.basis * n_local).normalized())


func _glass_front(frame: Transform3D, x: float, z0: float, z1: float, y0: float, y1: float, col: Color, rnd: float, typ := 0.0) -> void:
	_q_uv("glass", frame, Vector3(x, y1, z0), Vector3(x, y1, z1), Vector3(x, y0, z1), Vector3(x, y0, z0), Vector3(-1, 0, 0), col,
		Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(typ, rnd))


func _glass_side(frame: Transform3D, side: int, z: float, x0: float, x1: float, y0: float, y1: float, col: Color, rnd: float, typ := 0.0) -> void:
	if side > 0:
		_q_uv("glass", frame, Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(x1, y0, z), Vector3(x0, y0, z), Vector3(0, 0, 1), col,
			Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(typ, rnd))
	else:
		_q_uv("glass", frame, Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(0, 0, -1), col,
			Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(typ, rnd))


func _sign_front(frame: Transform3D, x: float, z0: float, z1: float, y0: float, y1: float, idx: int, shade := 1.0) -> void:
	var u := Assets.sign_uv(idx)
	var sc := Color(shade, shade, shade)
	_q_uv("sign", frame, Vector3(x, y1, z0), Vector3(x, y1, z1), Vector3(x, y0, z1), Vector3(x, y0, z0), Vector3(-1, 0, 0), sc,
		Vector2(u.position.x, u.position.y), Vector2(u.end.x, u.position.y), Vector2(u.end.x, u.end.y), Vector2(u.position.x, u.end.y))


func _sign_side(frame: Transform3D, side: int, z: float, x0: float, x1: float, y0: float, y1: float, idx: int, shade := 1.0) -> void:
	var u := Assets.sign_uv(idx)
	var sc := Color(shade, shade, shade)
	if side > 0:
		_q_uv("sign", frame, Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(x1, y0, z), Vector3(x0, y0, z), Vector3(0, 0, 1), sc,
			Vector2(u.position.x, u.position.y), Vector2(u.end.x, u.position.y), Vector2(u.end.x, u.end.y), Vector2(u.position.x, u.end.y))
	else:
		_q_uv("sign", frame, Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(0, 0, -1), sc,
			Vector2(u.position.x, u.position.y), Vector2(u.end.x, u.position.y), Vector2(u.end.x, u.end.y), Vector2(u.position.x, u.end.y))


func _board_front(frame: Transform3D, x: float, z0: float, z1: float, y0: float, y1: float, idx: int) -> void:
	var u := Assets.board_uv(idx)
	_q_uv("board", frame, Vector3(x, y1, z0), Vector3(x, y1, z1), Vector3(x, y0, z1), Vector3(x, y0, z0), Vector3(-1, 0, 0), Color(1, 1, 1),
		Vector2(u.position.x, u.position.y), Vector2(u.end.x, u.position.y), Vector2(u.end.x, u.end.y), Vector2(u.position.x, u.end.y))


func _collide(frame: Transform3D, x0: float, z0: float, x1: float, z1: float, inset := 0.0) -> void:
	var a: Vector3 = frame * Vector3(x0, 0.0, z0)
	var b: Vector3 = frame * Vector3(x1, 0.0, z1)
	var rx0 := minf(a.x, b.x) + inset
	var rx1 := maxf(a.x, b.x) - inset
	var rz0 := minf(a.z, b.z) + inset
	var rz1 := maxf(a.z, b.z) - inset
	w.boxes.append(Rect2(rx0, rz0, rx1 - rx0, rz1 - rz0))


func _roof_quad(frame: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var wa := frame * a
	var wb := frame * b
	var wc := frame * c
	var wd := frame * d
	var n := (wc - wa).cross(wb - wa)
	if n.y < 0.0:
		ch.quad("roof", wa, wd, wc, wb, col)
	else:
		ch.quad("roof", wa, wb, wc, wd, col)


func _roof_tri(frame: Transform3D, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var wa := frame * a
	var wb := frame * b
	var wc := frame * c
	var n := (wc - wa).cross(wb - wa)
	if n.y < 0.0:
		ch.tri("roof", wa, wc, wb, col)
	else:
		ch.tri("roof", wa, wb, wc, col)


func _shade_quad(frame: Transform3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, up := true) -> void:
	var wa := frame * a
	var wb := frame * b
	var wc := frame * c
	var wd := frame * d
	var n := (wc - wa).cross(wb - wa)
	var want_up := n.y >= 0.0
	if want_up != up:
		ch.quad("wall", wa, wd, wc, wb, col)
	else:
		ch.quad("wall", wa, wb, wc, wd, col)


# --------------------------------------------------------------- city blocks

func _build_block(center: Vector3, bi: int, bj: int) -> void:
	var density := clampf(1.0 - Vector2(center.x, center.z).length() / 335.0, 0.0, 1.0)
	for side in 4:
		var yaw := side * PI * 0.5
		var axes := Basis(Vector3.UP, yaw)
		# origin on the building line: 9.2 m behind the road centreline (6 m road half + 3.2 m footpath)
		var frame := Transform3D(axes, center - axes.x * 30.8)
		_frontage(frame, yaw, density, side)
	# interior towers (dense blocks only)
	if density > 0.30 and rng.randf() < 0.85:
		var count := 1 if density < 0.55 else (2 if rng.randf() < 0.55 else 1)
		if count == 1:
			var sx := rng.randf_range(15.0, 21.0)
			var sz := rng.randf_range(15.0, 21.0)
			var h := rng.randf_range(26.0, 48.0) * (0.72 + 0.5 * density)
			var off := Vector3(rng.randf_range(-3.0, 3.0), 0.0, rng.randf_range(-3.0, 3.0))
			_tower_core(Transform3D(Basis.IDENTITY, center + off), -sx * 0.5, sx * 0.5, -sz * 0.5, sz * 0.5, 0.0, h, _pick(WALLS), _pick(ACCENTS), Color(0.62, 0.61, 0.59), true)
		else:
			for k in 2:
				var sx2 := rng.randf_range(11.0, 14.0)
				var sz2 := rng.randf_range(13.0, 18.0)
				var h2 := rng.randf_range(30.0, 56.0) * (0.72 + 0.45 * density)
				var cx := (-9.5 if k == 0 else 9.5)
				var off2 := Vector3(cx, 0.0, rng.randf_range(-2.0, 2.0))
				_tower_core(Transform3D(Basis.IDENTITY, center + off2), -sx2 * 0.5, sx2 * 0.5, -sz2 * 0.5, sz2 * 0.5, 0.0, h2, _pick(WALLS), _pick(ACCENTS), Color(0.62, 0.61, 0.59), true)


func _frontage(frame: Transform3D, yaw: float, density: float, side: int) -> void:
	var z := -28.6
	while z < 28.3:
		var rem := 28.6 - z
		var width := rng.randf_range(11.5, 17.0)
		if rem - width < 9.5:
			width = rem
		if width > 18.5:
			width = rem * 0.5
		var z0 := z
		var z1 := z + width - rng.randf_range(0.45, 0.9)
		var corner := 0
		if z0 <= -28.0:
			corner = -1
		elif z1 >= 27.6:
			corner = 1
		_building(frame, yaw, z0, z1, density, corner)
		z += width


func _building(frame: Transform3D, yaw: float, z0: float, z1: float, density: float, corner: int) -> void:
	var r := rng.randf()
	if density > 0.55:
		if r < 0.46:
			_tower_shopfront(frame, yaw, z0, z1, density, corner)
		else:
			_apartment(frame, yaw, z0, z1, rng.randi_range(5, 9), corner, true)
	elif density > 0.28:
		if r < 0.34:
			_apartment(frame, yaw, z0, z1, rng.randi_range(4, 7), corner, rng.randf() < 0.5)
		elif r < 0.46:
			_tower_shopfront(frame, yaw, z0, z1, density, corner)
		else:
			_shop_house(frame, yaw, z0, z1, rng.randi_range(2, 4), corner)
	else:
		if r < 0.48:
			_shop_house(frame, yaw, z0, z1, rng.randi_range(1, 3), corner)
		elif r < 0.86:
			_house(frame, yaw, z0, z1)
		else:
			_apartment(frame, yaw, z0, z1, rng.randi_range(3, 5), corner, false)


# ---------------------------------------------------------- building pieces

func _shopfronts(frame: Transform3D, yaw: float, z0: float, z1: float, ground_h: float, n_shops: int, pool: Array, accent: Color, with_awning := true) -> void:
	var wd := z1 - z0
	var step := wd / n_shops
	for s in n_shops:
		var za := z0 + s * step
		var zb := za + step
		# pillars at shop boundaries
		if s == 0:
			_box("wall", frame, yaw, -0.12, ground_h * 0.5, za + 0.2, 0.48, ground_h, 0.42, accent.darkened(0.15))
		if s == n_shops - 1:
			_box("wall", frame, yaw, -0.12, ground_h * 0.5, zb - 0.2, 0.48, ground_h, 0.42, accent.darkened(0.15))
		if s > 0:
			_box("wall", frame, yaw, -0.16, ground_h * 0.5, za, 0.54, ground_h, 0.5, accent.darkened(0.1))
		var sz0 := za + 0.48
		var sz1 := zb - 0.48
		var sw := sz1 - sz0
		var closed := rng.randf() < 0.18
		if closed:
			# rolling shutter
			var sc := _c("8e9496") * rng.randf_range(0.82, 1.08)
			_q("tin", frame, Vector3(-0.03, 2.86, sz0), Vector3(-0.03, 2.86, sz1), Vector3(-0.03, 0.42, sz1), Vector3(-0.03, 0.42, sz0), Vector3(-1, 0, 0), sc)
		else:
			var warm := rng.randf()
			var icol := Color(1.0, 0.86, 0.62).lerp(Color(0.82, 0.92, 1.0), 0.35 if warm > 0.72 else 0.0) * rng.randf_range(0.75, 1.0)
			_glass_front(frame, -0.025, sz0, sz1, 0.42, 2.86, icol, rng.randf(), 1.0)
			# goods / shelf strips inside the shop glow
			var gcol: Color = _pick([Color(1.0, 0.45, 0.2), Color(1.0, 0.78, 0.25), Color(0.55, 0.85, 0.45), Color(0.9, 0.3, 0.3), Color(0.45, 0.7, 1.0)])
			_glass_front(frame, -0.035, sz0 + 0.2, sz1 - sw * 0.35, 0.42, 1.05, gcol * 0.7, rng.randf(), 1.0)
		# sign band
		var sign_idx: int = pool[rng.randi() % pool.size()]
		var band_y0 := 2.96
		var sh := clampf(sw / 4.3, 0.78, 1.06)
		var band_y1 := band_y0 + sh + 0.14
		var bcol: Color = _c(_pick(["b71c1c", "f9a825", "1b5e20", "0d47a1", "4a148c", "e65100", "f5f5ee", "212121", "6a1b1a"]))
		_box3("wall", frame, yaw, -0.2, band_y0, za + 0.12, 0.06, band_y1, zb - 0.12, bcol * 0.75)
		_sign_front(frame, -0.215, za + 0.32, zb - 0.32, band_y0 + 0.07, band_y1 - 0.07, sign_idx, rng.randf_range(0.92, 1.0))
		# bulbs
		for b in 3:
			var bz := lerpf(za + 0.8, zb - 0.8, b / 2.0)
			_glass_front(frame, -0.12, bz - 0.12, bz + 0.12, band_y1 + 0.02, band_y1 + 0.2, Color(1.0, 0.78, 0.42), rng.randf(), 2.0)
		# awning
		if with_awning and rng.randf() < 0.8:
			var pair: Array = _pick(AWNINGS)
			var ca: Color = _c(pair[0])
			var cb: Color = _c(pair[1])
			var az0 := za + 0.35
			var az1 := zb - 0.35
			var ay_top := 2.92
			var ay_front := 2.62
			var ax_front := -1.08
			var strips := maxi(4, int((az1 - az0) / 0.55))
			for k in strips:
				var s0 := lerpf(az0, az1, float(k) / strips)
				var s1 := lerpf(az0, az1, float(k + 1) / strips)
				var acol := ca if k % 2 == 0 else cb
				# top surface (sloped), then underside
				_shade_quad(frame, Vector3(-0.1, ay_top, s0), Vector3(-0.1, ay_top, s1), Vector3(ax_front, ay_front, s1), Vector3(ax_front, ay_front, s0), acol, true)
				_shade_quad(frame, Vector3(-0.1, ay_top, s0), Vector3(-0.1, ay_top, s1), Vector3(ax_front, ay_front, s1), Vector3(ax_front, ay_front, s0), acol * 0.72, false)
			# valance
			_q("wall", frame, Vector3(ax_front, ay_front, az0), Vector3(ax_front, ay_front, az1), Vector3(ax_front, ay_front - 0.22, az1), Vector3(ax_front, ay_front - 0.22, az0), Vector3(-1, 0, 0), ca)


func _shop_house(frame: Transform3D, yaw: float, z0: float, z1: float, floors: int, corner: int) -> void:
	var wd := z1 - z0
	var ground_h := 3.75
	var hbody := ground_h + floors * FLOOR_H
	var depth := rng.randf_range(11.8, 14.5)
	var wall: Color = _c(_pick(WALLS))
	var accent: Color = _c(_pick(ACCENTS))
	var concrete := Color(0.6, 0.59, 0.57)
	var roofc := concrete * 0.85
	var zc := (z0 + z1) * 0.5
	# body
	_box("wall", frame, yaw, depth * 0.5, hbody * 0.5, zc, depth, hbody, wd, wall, roofc)
	_box("concrete", frame, yaw, 0.02, 0.26, zc, 0.16, 0.52, wd - 0.04, Color(0.36, 0.34, 0.31))
	# shops
	var n_shops := 2 if wd > 13.2 else 1
	var theme: Array = _pick(SHOP_POOL)
	_shopfronts(frame, yaw, z0, z1, ground_h, n_shops, theme, accent, true)
	# fascia floor band
	_box("concrete", frame, yaw, -0.07, ground_h + 0.06, zc, 0.18, 0.16, wd + 0.04, accent)
	# upper floors
	var bays := maxi(2, int(round(wd / 3.1)))
	var bw := wd / bays
	var glass_tint: Color = _c(_pick(GLASS))
	for f in floors:
		var yb := ground_h + f * FLOOR_H
		if f > 0 and rng.randf() < 0.5:
			_box("wall", frame, yaw, -0.04, yb + 0.02, zc, 0.12, 0.12, wd + 0.02, accent.lerp(wall, 0.4))
		for b in bays:
			var bc := z0 + (b + 0.5) * bw
			var use_balcony := (b % 2 == 1) and rng.randf() < 0.62
			if use_balcony:
				_balcony(frame, yaw, bc, bw, yb, accent, concrete, glass_tint, rng.randf())
			else:
				_window(frame, yaw, bc, bw, yb, wall, concrete, accent, glass_tint, rng.randf())
	# side windows for corner buildings
	if corner != 0:
		_side_windows(frame, yaw, corner, (z0 if corner < 0 else z1), 0.2, depth, hbody, ground_h, FLOOR_H, floors + 1, wall, accent, concrete, glass_tint)
	# AC units on the front
	for k in rng.randi_range(0, 2):
		var fy := ground_h + rng.randi_range(0, floors - 1) * FLOOR_H + rng.randf_range(0.3, 0.9)
		var fz := rng.randf_range(z0 + 1.0, z1 - 1.0)
		_box3("tin", frame, yaw, -0.42, fy, fz - 0.42, 0.02, fy + 0.55, fz + 0.42, _c("b9bcbd") * rng.randf_range(0.85, 1.0))
	# roof
	_roof_kit(frame, yaw, 0.0, depth, z0, z1, hbody, accent, concrete, wall, floors)
	_collide(frame, 0.0, z0, depth, z1, 0.05)


func _apartment(frame: Transform3D, yaw: float, z0: float, z1: float, floors: int, corner: int, mixed_use: bool) -> void:
	var wd := z1 - z0
	var ground_h := 3.6 if mixed_use else 3.15
	var hbody := ground_h + floors * FLOOR_H
	var depth := rng.randf_range(12.0, 14.8)
	var wall: Color = _c(_pick(WALLS))
	var accent: Color = _c(_pick(ACCENTS))
	var concrete := Color(0.6, 0.59, 0.57)
	var zc := (z0 + z1) * 0.5
	_box("wall", frame, yaw, depth * 0.5, hbody * 0.5, zc, depth, hbody, wd, wall, concrete * 0.82)
	if mixed_use:
		var theme: Array = _pick(SHOP_POOL)
		_shopfronts(frame, yaw, z0, z1, ground_h, 2 if wd > 13.2 else 1, theme, accent, true)
	else:
		# stilt parking: dark recess with pillars & slab band
		_box("concrete", frame, yaw, 0.02, 0.25, zc, 0.16, 0.5, wd - 0.1, Color(0.36, 0.34, 0.31))
		var np := maxi(2, int(wd / 4.2))
		for k in np + 1:
			var pz := lerpf(z0 + 0.35, z1 - 0.35, float(k) / np)
			_box("wall", frame, yaw, -0.14, ground_h * 0.5, pz, 0.5, ground_h, 0.5, accent)
		_box("wall", frame, yaw, -0.28, 0.1, zc, 0.5, 0.62, wd - 0.9, accent.darkened(0.1))
		# dark parking void + a couple of doors
		_shade_quad(frame, Vector3(-0.015, ground_h - 0.25, z0 + 0.6), Vector3(-0.015, ground_h - 0.25, z1 - 0.6), Vector3(-0.015, 0.42, z1 - 0.6), Vector3(-0.015, 0.42, z0 + 0.6), Color(0.045, 0.05, 0.058), true)
		# doors (dark wood) in the void
		for k in 2:
			var dz := z0 + wd * (0.3 + 0.4 * k)
			_box("tin", frame, yaw, -0.06, 1.45, dz, 0.08, 2.1, 1.1, _c("3b2a1c") * rng.randf_range(0.8, 1.1))
		# steps
		_box("concrete", frame, yaw, -0.45, 0.14, z0 + wd * 0.5, 0.9, 0.28, 3.2, concrete)
	_box("concrete", frame, yaw, -0.08, ground_h + 0.08, zc, 0.2, 0.2, wd + 0.06, accent)
	var bays := maxi(2, int(round(wd / 3.15)))
	var bw := wd / bays
	var glass_tint: Color = _c(_pick(GLASS))
	var balcony_style := rng.randi() % 3
	for f in floors:
		var yb := ground_h + f * FLOOR_H
		for b in bays:
			var bc := z0 + (b + 0.5) * bw
			var balcony := false
			if balcony_style == 0:
				balcony = b % 2 == 1
			elif balcony_style == 1:
				balcony = true
			else:
				balcony = (b == 0 or b == bays - 1) and bays > 2
			if balcony:
				_balcony(frame, yaw, bc, bw, yb, accent, concrete, glass_tint, rng.randf())
			else:
				_window(frame, yaw, bc, bw, yb, wall, concrete, accent, glass_tint, rng.randf())
	if corner != 0:
		_side_windows(frame, yaw, corner, (z0 if corner < 0 else z1), 0.2, depth, hbody, ground_h, FLOOR_H, floors + 1, wall, accent, concrete, glass_tint)
	_roof_kit(frame, yaw, 0.0, depth, z0, z1, hbody, accent, concrete, wall, floors, true)
	_collide(frame, 0.0, z0, depth, z1, 0.05)


func _window(frame: Transform3D, yaw: float, bc: float, bw: float, yb: float, wall: Color, concrete: Color, accent: Color, glass_tint: Color, rnd: float) -> void:
	var ww := minf(1.9, bw - 0.9)
	# glass
	_glass_front(frame, -0.035, bc - ww * 0.5, bc + ww * 0.5, yb + 0.95, yb + 2.22, glass_tint * rng.randf_range(0.8, 1.15), rnd)
	# frame (top/bottom/side bars)
	_box("wall", frame, yaw, -0.06, yb + 0.9, bc, 0.12, 0.09, ww + 0.22, concrete * 0.95)
	# sunshade chajja
	_box("concrete", frame, yaw, -0.42, yb + 2.34, bc, 0.92, 0.1, ww + 0.7, concrete * rng.randf_range(0.85, 1.05))
	# side fins on some windows
	if rng.randf() < 0.35:
		_box("wall", frame, yaw, -0.06, yb + 1.6, bc - ww * 0.5 - 0.14, 0.14, 1.45, 0.1, accent.lerp(wall, 0.3))
		_box("wall", frame, yaw, -0.06, yb + 1.6, bc + ww * 0.5 + 0.14, 0.14, 1.45, 0.1, accent.lerp(wall, 0.3))


func _balcony(frame: Transform3D, yaw: float, bc: float, bw: float, yb: float, accent: Color, concrete: Color, glass_tint: Color, rnd: float) -> void:
	var bwd := minf(bw - 0.35, 3.0)
	var bd := 1.05
	var z0 := bc - bwd * 0.5
	var z1 := bc + bwd * 0.5
	# slab
	_box("concrete", frame, yaw, -bd * 0.5 + 0.02, yb + 0.09, bc, bd, 0.17, bwd, concrete * rng.randf_range(0.9, 1.05))
	# railing walls
	var rcol := accent if rng.randf() < 0.75 else concrete
	_box("wall", frame, yaw, -bd + 0.07, yb + 0.56, bc, 0.1, 0.82, bwd, rcol)
	_box("wall", frame, yaw, -bd * 0.5, yb + 0.56, z0 + 0.05, 0.1, 0.82, bd, rcol)
	_box("wall", frame, yaw, -bd * 0.5, yb + 0.56, z1 - 0.05, 0.1, 0.82, bd, rcol)
	# top rail highlight
	_box("wall", frame, yaw, -bd + 0.07, yb + 0.99, bc, 0.14, 0.06, bwd + 0.04, rcol.lerp(Color.WHITE, 0.35))
	# door + window behind
	_glass_front(frame, -0.03, bc - 0.75, bc + 0.15, yb + 0.2, yb + 2.3, glass_tint * rng.randf_range(0.75, 1.1), rnd)
	_glass_front(frame, -0.03, bc + 0.35, bc + 1.1, yb + 0.95, yb + 2.2, glass_tint * rng.randf_range(0.75, 1.1), fposmod(rnd * 1.37, 1.0))
	# sunshade above balcony
	_box("concrete", frame, yaw, -0.5, yb + 2.52, bc, 1.1, 0.1, bwd + 0.25, concrete * 0.95)


func _side_windows(frame: Transform3D, yaw: float, side: int, z_plane: float, x0: float, x1: float, hbody: float, ground_h: float, fh: float, nfloors: int, wall: Color, accent: Color, concrete: Color, glass_tint: Color) -> void:
	# visible side wall at local z = z_plane facing `side` (-1 => -Z face, +1 => +Z face)
	var bays := maxi(1, int((x1 - x0) / 3.5))
	var bw := (x1 - x0) / bays
	for f in range(1, nfloors):
		var yb := ground_h + (f - 1) * fh
		for b in bays:
			var xc := x0 + (b + 0.5) * bw
			var ww := minf(1.75, bw - 0.9)
			if rng.randf() < 0.85:
				_glass_side(frame, side, z_plane + side * 0.035, xc - ww * 0.5, xc + ww * 0.5, yb + 0.95, yb + 2.2, glass_tint * rng.randf_range(0.8, 1.12), rng.randf())
			_box("concrete", frame, yaw, xc, yb + 2.34, z_plane + side * 0.3, ww + 0.5, 0.09, 0.72, concrete * 0.95)
		# floor band
		if f > 0 and f % 2 == 0:
			_box("wall", frame, yaw, (x0 + x1) * 0.5, yb + 0.02, z_plane + side * 0.04, (x1 - x0) - 0.1, 0.12, 0.12, accent.lerp(wall, 0.4))


func _roof_kit(frame: Transform3D, yaw: float, x0: float, depth: float, z0: float, z1: float, hbody: float, accent: Color, concrete: Color, wall: Color, floors: int, big := false) -> void:
	var wd := z1 - z0
	var zc := (z0 + z1) * 0.5
	var xc := (x0 + depth) * 0.5
	# parapet
	var ph := 0.88
	var pcol := accent if rng.randf() < 0.45 else concrete
	_box("wall", frame, yaw, x0 + 0.1, hbody + ph * 0.5, zc, 0.24, ph, wd, pcol)
	_box("wall", frame, yaw, depth - 0.1, hbody + ph * 0.5, zc, 0.24, ph, wd, pcol)
	_box("wall", frame, yaw, xc, hbody + ph * 0.5, z0 + 0.1, (depth - x0) - 0.24, ph, 0.24, pcol)
	_box("wall", frame, yaw, xc, hbody + ph * 0.5, z1 - 0.1, (depth - x0) - 0.24, ph, 0.24, pcol)
	# staircase head
	var sx := x0 + rng.randf_range(depth - x0 - 5.0, depth - x0 - 2.2)
	var sz := z0 + rng.randf_range(1.6, maxf(1.7, wd - 1.6))
	_box("wall", frame, yaw, sx, hbody + 1.15, sz, 2.3, 2.3, 2.5, wall.lerp(concrete, 0.45), concrete * 0.9)
	_q("tin", frame, Vector3(sx - 1.151, hbody + 1.9, sz - 0.45), Vector3(sx - 1.151, hbody + 1.9, sz + 0.45), Vector3(sx - 1.151, hbody + 0.2, sz + 0.45), Vector3(sx - 1.151, hbody + 0.2, sz - 0.45), Vector3(-1, 0, 0), _c("3b2a1c"))
	# water tanks
	var nt := rng.randi_range(1, 3 if big else 2)
	for k in nt:
		var tx := x0 + rng.randf_range(1.2, depth - x0 - 1.2)
		var tz := z0 + rng.randf_range(1.2, wd - 1.2)
		if absf(tx - sx) < 1.6 and absf(tz - sz) < 1.7:
			continue
		var r := rng.randf_range(0.5, 0.68)
		var th := rng.randf_range(1.15, 1.45)
		var tcol: Color = _pick([Color("17191b"), Color("1d4d86"), Color("d9d4c8"), Color("17191b"), Color("8a4b1a")]).srgb_to_linear()
		ch.cyl("tin", frame * Vector3(tx, hbody, tz), r, r * 0.94, th, 8, tcol, true, tcol * 0.7)
	# solar water heater
	if rng.randf() < (0.75 if big else 0.4):
		var px := x0 + rng.randf_range(1.6, depth - x0 - 2.6)
		var pz := z0 + rng.randf_range(2.2, wd - 2.6)
		if absf(px - sx) > 2.0 or absf(pz - sz) > 2.2:
			_box("concrete", frame, yaw, px, hbody + 0.45, pz, 1.9, 0.12, 1.2, _c("1a2c40"))
			_box("tin", frame, yaw, px, hbody + 0.78, pz - 0.35, 1.9, 0.34, 0.42, _c("d5d7d8"))
			_box("tin", frame, yaw, px, hbody + 0.22, pz + 0.35, 0.08, 0.44, 0.08, _c("888c8e"))
			_box("tin", frame, yaw, px, hbody + 0.22, pz - 0.35, 0.08, 0.44, 0.08, _c("888c8e"))
	# antenna on tall buildings
	if floors >= 6 and rng.randf() < 0.5:
		ch.cyl("tin", frame * Vector3(xc + 0.5, hbody, zc + 0.8), 0.07, 0.035, rng.randf_range(4.0, 7.5), 6, _c("6a6f73"), true)


func _tower_shopfront(frame: Transform3D, yaw: float, z0: float, z1: float, density: float, corner: int) -> void:
	var wd := z1 - z0
	var depth := rng.randf_range(13.0, 15.5)
	var h := rng.randf_range(26.0, 48.0) * (0.75 + 0.55 * density)
	h = snappedf(h, FLOOR_H)
	h = maxf(h, 24.0)
	var wall: Color = _c(_pick(WALLS))
	var accent: Color = _c(_pick(ACCENTS))
	var concrete := Color(0.6, 0.59, 0.57)
	var zc := (z0 + z1) * 0.5
	# podium (2 floors)
	var pod_h := 6.9
	_box("wall", frame, yaw, depth * 0.5, pod_h * 0.5, zc, depth, pod_h, wd, wall.lerp(accent, 0.25), concrete * 0.85)
	var theme: Array = _pick(SHOP_POOL)
	_shopfronts(frame, yaw, z0, z1, 3.7, 2 if wd > 13.2 else 1, theme, accent, true)
	# upper podium floor windows band
	var glass_tint: Color = _c(_pick(GLASS))
	var bays := maxi(2, int(wd / 3.4))
	var bw := wd / bays
	for b in bays:
		var bc := z0 + (b + 0.5) * bw
		_glass_front(frame, -0.03, bc - bw * 0.36, bc + bw * 0.36, 4.75, 6.1, glass_tint, rng.randf())
	_box("concrete", frame, yaw, -0.08, pod_h + 0.1, zc, 0.28, 0.26, wd + 0.1, accent)
	# tower shaft inset from the podium
	var tx0 := 1.15
	var tx1 := depth - 0.35
	var tz0 := z0 + 0.55
	var tz1 := z1 - 0.55
	_tower_core(frame, tx0, tx1, tz0, tz1, pod_h, h, wall, accent, concrete, false, corner)
	# podium side windows on corners
	if corner != 0:
		var g2: Color = _c(_pick(GLASS))
		for b in 3:
			var xc := lerpf(1.6, depth - 2.0, b / 2.0)
			_glass_side(frame, corner, (z0 if corner < 0 else z1) + corner * 0.03, xc - 0.9, xc + 0.9, 4.4, 6.2, g2, rng.randf())
		_glass_side(frame, corner, (z0 if corner < 0 else z1) + corner * 0.03, 2.0, depth - 2.0, 0.45, 2.8, Color(0.55, 0.7, 0.85), rng.randf(), 1.0)
	_collide(frame, 0.0, z0, depth, z1, 0.05)


## Glass-and-concrete tower shaft, also used for interior towers & landmarks.
func _tower_core(frame: Transform3D, x0: float, x1: float, z0: float, z1: float, yb: float, yt: float, wall: Color, accent: Color, concrete: Color, podium: bool, corner := 0) -> void:
	var wd := z1 - z0
	var dp := x1 - x0
	var zc := (z0 + z1) * 0.5
	var xc := (x0 + x1) * 0.5
	var glass_tint: Color = _c(_pick(GLASS))
	if podium:
		# simple solid podium with entrance + glass
		_box("wall", frame, 0.0, xc, yb + 3.3, zc, dp, 6.6, wd, wall.lerp(accent, 0.2), concrete * 0.85)
		_glass_front(frame, x0 - 0.05, z0 + 1.4, z1 - 1.4, yb + 0.3, yb + 3.3, Color(0.55, 0.72, 0.85), rng.randf(), 1.0)
		_box("concrete", frame, 0.0, x0 - 0.5, yb + 3.7, zc, 1.2, 0.24, wd - 1.0, accent)
		_box("concrete", frame, 0.0, x0 - 0.85, yb + 3.55, zc, 0.3, 0.34, wd - 0.2, concrete * 1.1)
	# shaft body (solid core, faces get glass & bands)
	var body: String = _pick(WALLS)
	var body_wall: Color = wall.lerp(_c(body), 0.4)
	_box("wall", frame, 0.0, xc, (yb + yt) * 0.5, zc, dp - 0.1, yt - yb, wd - 0.1, body_wall, concrete * 0.82)
	# vertical pilasters at 4 corners + intermediate
	var pw := 0.62
	_box("wall", frame, 0.0, x0 + pw * 0.35, (yb + yt) * 0.5, z0 + pw * 0.35, pw, yt - yb, pw, wall)
	_box("wall", frame, 0.0, x0 + pw * 0.35, (yb + yt) * 0.5, z1 - pw * 0.35, pw, yt - yb, pw, wall)
	_box("wall", frame, 0.0, x1 - pw * 0.35, (yb + yt) * 0.5, z0 + pw * 0.35, pw, yt - yb, pw, wall)
	_box("wall", frame, 0.0, x1 - pw * 0.35, (yb + yt) * 0.5, z1 - pw * 0.35, pw, yt - yb, pw, wall)
	var floors := maxi(1, int(floor((yt - yb) / FLOOR_H)))
	var bays_x := maxi(2, int(dp / 3.9))
	var bays_z := maxi(1, int(wd / 3.9))
	var bx := (dp - 1.1) / bays_x
	var bz := (wd - 1.1) / bays_z
	var band_col := accent.lerp(concrete, 0.35)
	# Replace hundreds of coplanar panes with four tiled panels inside the pilasters.
	if floors >= 7:
		var masonry := int(absf(zc + frame.origin.x + frame.origin.z)) % 2 == 0
		var key := "office018A" if masonry else "office017"
		var vertical := float(floors) / (6.0 if masonry else 12.0)
		var corners := [Vector3(x0, yt, z0), Vector3(x0, yt, z1), Vector3(x1, yt, z1), Vector3(x1, yt, z0)]
		for edge in 4:
			var a: Vector3 = corners[edge]
			var b: Vector3 = corners[(edge + 1) % 4]
			var down := Vector3.DOWN * (yt - yb)
			var horizontal := maxf(1.0, roundf(a.distance_to(b) / (18.0 if masonry else 30.0)))
			_q_uv(key, frame, a, b, b + down, a + down, down.cross(b - a).normalized(), Color.WHITE,
				Vector2.ZERO, Vector2(horizontal, 0), Vector2(horizontal, vertical), Vector2(0, vertical))
		for level in range(4, floors, 5):
			var fy := yb + level * (yt - yb) / floors
			_box("concrete", frame, 0.0, xc, fy, zc, dp + 0.36, 0.16, wd + 0.36, band_col)
	else:
		for f in floors:
			var y := yb + f * FLOOR_H
			var gy0 := y + 0.92
			var gy1 := y + 2.84
			# spandrel bands
			_box("concrete", frame, 0.0, x0 - 0.08, y + 0.24, zc, 0.22, 0.48, wd + 0.06, band_col)
			_box("concrete", frame, 0.0, x1 + 0.08, y + 0.24, zc, 0.22, 0.48, wd + 0.06, band_col * 0.92)
			_box("concrete", frame, 0.0, xc, y + 0.24, z0 - 0.08, dp + 0.06, 0.48, 0.22, band_col * 0.96)
			_box("concrete", frame, 0.0, xc, y + 0.24, z1 + 0.08, dp + 0.06, 0.48, 0.22, band_col * 0.96)
			# glazing bays: front (-X)
			for b in bays_z:
				var zl := z0 + 0.55 + b * bz + 0.14
				var zr := zl + bz - 0.28
				if rng.randf() < 0.86:
					_glass_front(frame, x0 - 0.075, zl, zr, gy0, gy1, glass_tint * rng.randf_range(0.8, 1.25), rng.randf())
			# back (+X)
			for b in bays_z:
				var zl2 := z0 + 0.55 + b * bz + 0.14
				var zr2 := zl2 + bz - 0.28
				_q_uv("glass", frame, Vector3(x1 + 0.075, gy1, zr2), Vector3(x1 + 0.075, gy1, zl2), Vector3(x1 + 0.075, gy0, zl2), Vector3(x1 + 0.075, gy0, zr2), Vector3(1, 0, 0), glass_tint * rng.randf_range(0.8, 1.2),
					Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, rng.randf()))
			# sides (-Z, +Z)
			for b in bays_x:
				var xl := x0 + 0.55 + b * bx + 0.14
				var xr := xl + bx - 0.28
				if rng.randf() < 0.86:
					_glass_side(frame, -1, z0 - 0.075, xl, xr, gy0, gy1, glass_tint * rng.randf_range(0.8, 1.22), rng.randf())
					_glass_side(frame, 1, z1 + 0.075, xl, xr, gy0, gy1, glass_tint * rng.randf_range(0.8, 1.22), rng.randf())
		# vertical accent fins on taller towers
		if floors >= 9:
			var fin_col := accent
			for b in range(1, bays_z, 2):
				var fz := z0 + 0.55 + b * bz
				_box("wall", frame, 0.0, x0 - 0.12, (yb + yt) * 0.5, fz, 0.28, yt - yb, 0.42, fin_col)
	# top: parapet + crown + antenna
	_box("wall", frame, 0.0, x0 + 0.05, yt + 0.55, zc, 0.3, 1.1, wd, accent)
	_box("wall", frame, 0.0, x1 - 0.05, yt + 0.55, zc, 0.3, 1.1, wd, accent)
	_box("wall", frame, 0.0, xc, yt + 0.55, z0 + 0.05, dp - 0.3, 1.1, 0.3, accent)
	_box("wall", frame, 0.0, xc, yt + 0.55, z1 - 0.05, dp - 0.3, 1.1, 0.3, accent)
	var crown_h := rng.randf_range(2.2, 3.8)
	_box("wall", frame, 0.0, xc, yt + crown_h * 0.5, zc, dp * 0.55, crown_h, wd * 0.55, wall.lerp(concrete, 0.3), concrete * 0.85)
	_box("concrete", frame, 0.0, xc, yt + crown_h + 0.12, zc, dp * 0.6, 0.24, wd * 0.6, accent)
	if floors >= 8:
		var mast_h := rng.randf_range(4.5, 9.0)
		ch.cyl("tin", frame * Vector3(xc, yt + crown_h + 0.2, zc), 0.1, 0.04, mast_h, 6, _c("7d8286"), true)
		# red aviation beacon
		_glass_front(frame, x0 + 0.01, zc - 0.2, zc + 0.2, yt + crown_h + 0.3, yt + crown_h + 0.62, Color(1.0, 0.1, 0.06), 0.5, 2.0)


func _house(frame_in: Transform3D, yaw: float, z0: float, z1: float) -> void:
	# house coordinates are written from the road centreline (compound wall at x~9.0, house front at 11.2)
	var frame := frame_in * Transform3D(Basis.IDENTITY, Vector3(-9.2, 0.0, 0.0))
	var wd := z1 - z0
	var wall: Color = _c(_pick(WALLS))
	var accent: Color = _c(_pick(ACCENTS))
	var concrete := Color(0.6, 0.59, 0.57)
	var zc := (z0 + z1) * 0.5
	var fx := 11.2
	var d := rng.randf_range(8.2, 9.8)
	var bw := wd - 2.2
	var bz0 := zc - bw * 0.5
	var bz1 := zc + bw * 0.5
	# compound wall with gate
	var wall_h := rng.randf_range(1.15, 1.45)
	var wcol := wall.lerp(Color.WHITE, 0.15)
	var gate_w := 2.7
	var gz0 := zc - gate_w * 0.5
	var gz1 := zc + gate_w * 0.5
	_box3("wall", frame, yaw, 8.92, 0.0, z0, 9.16, wall_h, gz0, wcol, concrete * 0.85)
	_box3("wall", frame, yaw, 8.92, 0.0, gz1, 9.16, wall_h, z1, wcol, concrete * 0.85)
	_box3("wall", frame, yaw, 8.84, 0.0, gz0 - 0.32, 9.24, wall_h + 0.42, gz0, accent)
	_box3("wall", frame, yaw, 8.84, 0.0, gz1, 9.24, wall_h + 0.42, gz1 + 0.32, accent)
	_box("tin", frame, yaw, 9.04, 0.78, zc, 0.07, 1.25, gate_w - 0.1, _c("24282c"))
	_box("tin", frame, yaw, 9.04, 1.45, zc, 0.11, 0.07, gate_w, _c("24282c"))
	_box("tin", frame, yaw, 9.04, 0.35, zc, 0.1, 0.07, gate_w, _c("2c3136"))
	_collide(frame, 8.9, z0, 9.2, gz0, 0.02)
	_collide(frame, 8.9, gz1, 9.2, z1, 0.02)
	# lawn patch + stepping stones
	_shade_quad(frame, Vector3(9.2, 0.07, z0 + 0.15), Vector3(9.2, 0.07, z1 - 0.15), Vector3(fx - 0.2, 0.07, z1 - 0.15), Vector3(fx - 0.2, 0.07, z0 + 0.15), _c("4a7a34"), true)
	for k in 4:
		_box("concrete", frame, yaw, lerpf(9.5, fx - 0.6, k / 3.0), 0.09, zc, 0.55, 0.06, 0.55, concrete)
	# house body (G+1)
	var hbody := 6.45
	_box("wall", frame, yaw, fx + d * 0.5, hbody * 0.5, zc, d, hbody, bw, wall, concrete * 0.82)
	# plinth, porch, pillars
	_box("concrete", frame, yaw, fx - 0.4, 0.22, zc, 1.0, 0.44, bw + 0.1, concrete * 0.9)
	_box("concrete", frame, yaw, fx - 0.72, 3.15, zc, 1.6, 0.16, 3.8, concrete * 1.02)
	_box("wall", frame, yaw, fx - 1.25, 1.65, zc - 1.6, 0.32, 2.6, 0.32, wall)
	_box("wall", frame, yaw, fx - 1.25, 1.65, zc + 1.6, 0.32, 2.6, 0.32, wall)
	# door + windows
	_box("tin", frame, yaw, fx - 0.04, 1.5, zc, 0.08, 2.1, 1.2, _c("5a3a22"))
	_glass_front(frame, fx - 0.045, zc - 2.6, zc - 1.3, 1.15, 2.25, _c(_pick(GLASS)), rng.randf())
	_glass_front(frame, fx - 0.045, zc + 1.3, zc + 2.6, 1.15, 2.25, _c(_pick(GLASS)), rng.randf())
	_box("concrete", frame, yaw, fx - 0.3, 2.38, zc - 1.95, 0.7, 0.09, 1.8, concrete)
	_box("concrete", frame, yaw, fx - 0.3, 2.38, zc + 1.95, 0.7, 0.09, 1.8, concrete)
	# upper floor: windows + balcony
	for zc2 in [zc - 2.0, zc + 2.0]:
		_glass_front(frame, fx - 0.04, zc2 - 0.65, zc2 + 0.65, 4.25, 5.35, _c(_pick(GLASS)), rng.randf())
		_box("concrete", frame, yaw, fx - 0.3, 5.48, zc2, 0.7, 0.09, 1.7, concrete)
	# balcony over porch
	_box("concrete", frame, yaw, fx - 0.55, 3.33, zc, 1.1, 0.14, 3.8, concrete)
	_box("wall", frame, yaw, fx - 1.05, 3.75, zc, 0.1, 0.74, 3.8, accent)
	_glass_front(frame, fx - 0.04, zc - 0.9, zc + 0.9, 3.42, 5.3, _c(_pick(GLASS)), rng.randf())
	# pitched clay tile roof (ridge along z)
	var o := 0.65
	var x0 := fx - o
	var x1 := fx + d + o
	var rz0 := bz0 - o
	var rz1 := bz1 + o
	var rise := rng.randf_range(2.0, 2.7)
	var xm := (x0 + x1) * 0.5
	var ins := minf(d, bw) * 0.32
	var rcol: Color = _c(_pick(ROOFS))
	var eave_y := hbody + 0.05
	var ra := Vector3(xm, hbody + rise, rz0 + ins)
	var rb := Vector3(xm, hbody + rise, rz1 - ins)
	# under-roof fascia slab edge
	_box("concrete", frame, yaw, xm, hbody - 0.03, zc, d + 0.25, 0.16, bw + 0.25, concrete * 0.85)
	_roof_quad(frame, ra, rb, Vector3(x0, eave_y, rz1), Vector3(x0, eave_y, rz0), rcol)
	_roof_quad(frame, rb, ra, Vector3(x1, eave_y, rz0), Vector3(x1, eave_y, rz1), rcol * 0.94)
	_roof_tri(frame, Vector3(x1, eave_y, rz0), Vector3(x0, eave_y, rz0), ra, rcol * 0.97)
	_roof_tri(frame, Vector3(x0, eave_y, rz1), Vector3(x1, eave_y, rz1), rb, rcol * 0.9)
	# ridge cap
	ch.box("roof", frame * Vector3(xm, hbody + rise + 0.02, (rz0 + rz1) * 0.5), Vector3(0.28, 0.14, (rz1 - rz0) - ins * 2.0), rcol * 0.8)
	# garden tree + shrubs
	if rng.randf() < 0.8:
		var tp: Vector3 = frame * Vector3(rng.randf_range(9.8, fx - 1.0), 0.0, z0 + rng.randf_range(1.0, 2.6))
		w._add_tree_at(tp.x, tp.z, _pick(["mango", "neem", "coconut", "palm"]), rng.randf_range(0.62, 0.82))
	for k in 3:
		var sz := lerpf(z0 + 0.9, z1 - 0.9, (k + 0.5) / 3.0)
		if absf(sz - zc) < 1.7:
			continue
		_box("lawn", frame, yaw, 9.55, 0.42, sz, 0.6, 0.55, 0.9, _c(_pick(["b5457a", "d9a520", "c94a2e", "4f8a3a"])))
	_collide(frame, fx, bz0, fx + d, bz1, 0.06)


# ------------------------------------------------------------------ parks --

func _build_park(center: Vector3) -> void:
	var frame := Transform3D(Basis.IDENTITY, center)
	# lawn
	_shade_quad(frame, Vector3(-31, 0.08, -31), Vector3(31, 0.08, -31), Vector3(31, 0.08, 31), Vector3(-31, 0.08, 31), Color(1, 1, 1), true)
	ch.box("lawn", center + Vector3(0, 0.07, 0), Vector3(62, 0.14, 62), Color(1, 1, 1))
	# brick paths (cross + ring)
	var pc: Color = _c("b98a6a")
	ch.box("brick", center + Vector3(0, 0.13, 0), Vector3(62, 0.1, 3.6), Color(1, 1, 1))
	ch.box("brick", center + Vector3(0, 0.131, 0), Vector3(3.6, 0.1, 62), Color(1, 1, 1))
	ch.box("brick", center + Vector3(0, 0.135, 0), Vector3(11.5, 0.1, 11.5), Color(1, 1, 1))
	# boundary wall/hedge with gates at side centres
	for side in 4:
		var axes := Basis(Vector3.UP, side * PI * 0.5)
		var f := Transform3D(axes, center - axes.x * 40.0)
		# hedge segments along local z at x=9.0 (outside sidewalk), gate at z in [-3.4, 3.4]
		ch.obox("lawn", f * Vector3(9.15, 0.45, -19.0), Vector3(0.7, 0.9, 27.0), side * PI * 0.5, _c("3f6b33"), _c("4c7c3a"))
		ch.obox("lawn", f * Vector3(9.15, 0.45, 19.0), Vector3(0.7, 0.9, 27.0), side * PI * 0.5, _c("3f6b33"), _c("4c7c3a"))
		# gate pillars
		for gs in [-1.0, 1.0]:
			ch.obox("concrete", f * Vector3(9.15, 1.15, gs * 3.6), Vector3(0.75, 2.3, 0.75), side * PI * 0.5, Color(0.78, 0.74, 0.66), Color(0.86, 0.83, 0.76))
		ch.obox("concrete", f * Vector3(9.15, 2.72, 0.0), Vector3(0.5, 0.4, 8.4), side * PI * 0.5, Color(0.72, 0.68, 0.6))
		_collide(f, 8.85, -32.6, 9.45, -3.5, 0.0)
		_collide(f, 8.85, 3.5, 9.45, 32.6, 0.0)
	# central fountain
	var fpos := center + Vector3(0, 0.14, 0)
	ch.cyl("concrete", fpos, 3.4, 3.55, 0.75, 16, Color(0.7, 0.67, 0.6), true, Color(0.82, 0.8, 0.74))
	# water disc
	var st: SurfaceTool = ch._st(fpos, "glass")
	var ring_n := 16
	var cy := 0.78
	for i in ring_n:
		var a0 := TAU * i / ring_n
		var a1 := TAU * (i + 1) / ring_n
		var p0 := fpos + Vector3(cos(a0), cy, sin(a0)) * 2.85
		var p1 := fpos + Vector3(cos(a1), cy, sin(a1)) * 2.85
		for v in [fpos + Vector3(0, cy, 0), p0, p1]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(0.12, 0.3, 0.38))
			st.set_uv(Vector2(0.5, 0.5))
			st.set_uv2(Vector2(0.0, 0.5))
			st.add_vertex(v)
	ch.cyl("concrete", fpos + Vector3(0, 0.75, 0), 0.42, 0.32, 1.5, 10, Color(0.8, 0.77, 0.7), true)
	ch.cyl("concrete", fpos + Vector3(0, 2.25, 0), 0.95, 1.15, 0.22, 12, Color(0.8, 0.77, 0.7), true)
	ch.cyl("concrete", fpos + Vector3(0, 2.47, 0), 0.4, 0.2, 0.6, 8, Color(0.82, 0.8, 0.72), true)
	# trees in park (avoid paths and centre)
	var spots := 0
	var tries := 0
	while spots < 30 and tries < 160:
		tries += 1
		var lx := rng.randf_range(-29.0, 29.0)
		var lz := rng.randf_range(-29.0, 29.0)
		if absf(lx) < 4.5 or absf(lz) < 4.5 or Vector2(lx, lz).length() < 11.0:
			continue
		var wp := center + Vector3(lx, 0, lz)
		var k: String = _pick(["neem", "gulmohar", "jacaranda", "palm", "rain", "neem", "gulmohar"])
		w._add_tree_at(wp.x, wp.z, k, rng.randf_range(0.95, 1.35))
		spots += 1
	# flower beds + benches
	for k in 10:
		var ang := TAU * k / 10.0 + 0.2
		var fp := center + Vector3(cos(ang), 0.0, sin(ang)) * 8.2
		ch.cyl("lawn", fp + Vector3(0, 0.12, 0), 1.1, 1.0, 0.32, 8, _c(_pick(["b5457a", "d9a520", "c43a2e", "e07b2a"])))
		if k % 2 == 0:
			var bp := center + Vector3(cos(ang + 0.3), 0.0, sin(ang + 0.3)) * 5.4
			ch.obox("brick", bp + Vector3(0, 0.45, 0), Vector3(1.6, 0.12, 0.5), -ang, _c("7a4f2c"))
			ch.obox("concrete", bp + Vector3(0, 0.25, 0), Vector3(1.3, 0.42, 0.4), -ang, Color(0.5, 0.5, 0.5))


# public helper used by landmarks
func tower_core_pub(frame: Transform3D, x0: float, x1: float, z0: float, z1: float, yb: float, yt: float, wall: Color, accent: Color, concrete: Color, podium := false) -> void:
	_tower_core(frame, x0, x1, z0, z1, yb, yt, wall, accent, concrete, podium)
