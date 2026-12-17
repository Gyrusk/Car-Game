extends RefCounted
## Special landmark blocks: temple, mosque, church, hospital, school, police station,
## bus stand, mall, hotel and a construction site with tower crane.

const Assets = preload("res://scripts/world_assets.gd")
const SPECIAL := [Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(1, 4), Vector2i(4, 1), Vector2i(4, 4), Vector2i(3, 4), Vector2i(4, 0)]

var w: GameWorld
var rng: RandomNumberGenerator
var ch: RefCounted
var gch: RefCounted
var dch: RefCounted


static func is_special(key: Vector2i) -> bool:
	return key in SPECIAL


static func build_block(world: GameWorld, key: Vector2i, center: Vector3, r: RandomNumberGenerator) -> void:
	var lm = new()
	lm.w = world
	lm.rng = r
	lm.ch = world.chunk_structure
	lm.gch = world.chunk_ground
	lm.dch = world.chunk_detail
	match key:
		Vector2i(2, 1): lm._construction(center)
		Vector2i(0, 2): lm._temple(center)
		Vector2i(1, 2): lm._mosque(center)
		Vector2i(4, 2): lm._church(center)
		Vector2i(5, 2): lm._busstand(center)
		Vector2i(1, 4): lm._school(center)
		Vector2i(4, 1): lm._hospital(center)
		Vector2i(4, 4): lm._police(center)
		Vector2i(3, 4): lm._mall(center)
		Vector2i(4, 0): lm._hotel(center)


# ------------------------------------------------------------------ helpers

func _c(h: String) -> Color:
	return Color(h).srgb_to_linear()


func _pick(arr: Array) -> Variant:
	return arr[rng.randi() % arr.size()]


func _frame(center: Vector3, side: int) -> Transform3D:
	var axes := Basis(Vector3.UP, side * PI * 0.5)
	# local x=0 lies on the building line, 9.2 m behind the road centreline
	return Transform3D(axes, center - axes.x * 30.8)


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


func _sign_front(frame: Transform3D, x: float, z0: float, z1: float, y0: float, y1: float, idx: int) -> void:
	var u := Assets.sign_uv(idx)
	_q_uv("sign", frame, Vector3(x, y1, z0), Vector3(x, y1, z1), Vector3(x, y0, z1), Vector3(x, y0, z0), Vector3(-1, 0, 0), Color(1, 1, 1),
		Vector2(u.position.x, u.position.y), Vector2(u.end.x, u.position.y), Vector2(u.end.x, u.end.y), Vector2(u.position.x, u.end.y))


func _sign_side(frame: Transform3D, side: int, z: float, x0: float, x1: float, y0: float, y1: float, idx: int) -> void:
	var u := Assets.sign_uv(idx)
	if side > 0:
		_q_uv("sign", frame, Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(x1, y0, z), Vector3(x0, y0, z), Vector3(0, 0, 1), Color(1, 1, 1),
			Vector2(u.position.x, u.position.y), Vector2(u.end.x, u.position.y), Vector2(u.end.x, u.end.y), Vector2(u.position.x, u.end.y))
	else:
		_q_uv("sign", frame, Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(0, 0, -1), Color(1, 1, 1),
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
	if (n.y >= 0.0) != up:
		ch.quad("wall", wa, wd, wc, wb, col)
	else:
		ch.quad("wall", wa, wb, wc, wd, col)


func _place_model(id: String, pos: Vector3, y: float, dims: Vector3) -> MeshInstance3D:
	var mesh: Mesh = Assets.glb_mesh(id)
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var fit := Assets.fit_dims(mesh, dims)
	mi.transform = Transform3D(Basis(Vector3.UP, y), pos) * fit
	mi.visibility_range_end = 640.0
	mi.visibility_range_end_margin = 40.0
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	w.city_root.add_child(mi)
	return mi


## thin-wall quad building helper copied from world_city's tower core (simplified shaft).
func _tower_shaft(frame: Transform3D, x0: float, x1: float, z0: float, z1: float, yb: float, yt: float, wall: Color, accent: Color, concrete: Color, glass_tint: Color) -> void:
	var wd := z1 - z0
	var dp := x1 - x0
	var zc := (z0 + z1) * 0.5
	var xc := (x0 + x1) * 0.5
	_box("wall", frame, 0.0, xc, (yb + yt) * 0.5, zc, dp - 0.1, yt - yb, wd - 0.1, wall, concrete * 0.82)
	var pw := 0.62
	_box("wall", frame, 0.0, x0 + pw * 0.35, (yb + yt) * 0.5, z0 + pw * 0.35, pw, yt - yb, pw, wall.lerp(accent, 0.3))
	_box("wall", frame, 0.0, x0 + pw * 0.35, (yb + yt) * 0.5, z1 - pw * 0.35, pw, yt - yb, pw, wall.lerp(accent, 0.3))
	_box("wall", frame, 0.0, x1 - pw * 0.35, (yb + yt) * 0.5, z0 + pw * 0.35, pw, yt - yb, pw, wall.lerp(accent, 0.3))
	_box("wall", frame, 0.0, x1 - pw * 0.35, (yb + yt) * 0.5, z1 - pw * 0.35, pw, yt - yb, pw, wall.lerp(accent, 0.3))
	var floors := maxi(1, int(floor((yt - yb) / 3.05)))
	var bays_x := maxi(2, int(dp / 3.9))
	var bays_z := maxi(1, int(wd / 3.9))
	var bx := (dp - 1.1) / bays_x
	var bz := (wd - 1.1) / bays_z
	var band_col := accent.lerp(concrete, 0.35)
	for f in floors:
		var y := yb + f * 3.05
		var gy0 := y + 0.92
		var gy1 := y + 2.84
		_box("concrete", frame, 0.0, x0 - 0.08, y + 0.24, zc, 0.22, 0.48, wd + 0.06, band_col)
		_box("concrete", frame, 0.0, x1 + 0.08, y + 0.24, zc, 0.22, 0.48, wd + 0.06, band_col * 0.92)
		_box("concrete", frame, 0.0, xc, y + 0.24, z0 - 0.08, dp + 0.06, 0.48, 0.22, band_col * 0.96)
		_box("concrete", frame, 0.0, xc, y + 0.24, z1 + 0.08, dp + 0.06, 0.48, 0.22, band_col * 0.96)
		for b in bays_x:
			var zl := z0 + 0.55 + b * bz + 0.14
			var zr := zl + bz - 0.28
			_glass_front(frame, x0 - 0.075, zl, zr, gy0, gy1, glass_tint * rng.randf_range(0.8, 1.25), rng.randf())
			_q_uv("glass", frame, Vector3(x1 + 0.075, gy1, zr), Vector3(x1 + 0.075, gy1, zl), Vector3(x1 + 0.075, gy0, zl), Vector3(x1 + 0.075, gy0, zr), Vector3(1, 0, 0), glass_tint * rng.randf_range(0.8, 1.2),
				Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, rng.randf()))
		for b in bays_z:
			var xl := x0 + 0.55 + b * bx + 0.14
			var xr := xl + bx - 0.28
			_glass_side(frame, -1, z0 - 0.075, xl, xr, gy0, gy1, glass_tint * rng.randf_range(0.8, 1.22), rng.randf())
			_glass_side(frame, 1, z1 + 0.075, xl, xr, gy0, gy1, glass_tint * rng.randf_range(0.8, 1.22), rng.randf())
	_box("wall", frame, 0.0, x0 + 0.05, yt + 0.55, zc, 0.3, 1.1, wd, accent)
	_box("wall", frame, 0.0, x1 - 0.05, yt + 0.55, zc, 0.3, 1.1, wd, accent)
	_box("wall", frame, 0.0, xc, yt + 0.55, z0 + 0.05, dp - 0.3, 1.1, 0.3, accent)
	_box("wall", frame, 0.0, xc, yt + 0.55, z1 - 0.05, dp - 0.3, 1.1, 0.3, accent)
	_box("wall", frame, 0.0, xc, yt + 2.1, zc, dp * 0.55, 3.0, wd * 0.55, wall.lerp(concrete, 0.3), concrete * 0.85)
	_box("concrete", frame, 0.0, xc, yt + 3.72, zc, dp * 0.6, 0.24, wd * 0.6, accent)
	var mast_h := rng.randf_range(5.0, 9.0)
	ch.cyl("tin", frame * Vector3(xc, yt + 3.8, zc), 0.1, 0.04, mast_h, 6, _c("7d8286"), true)
	_glass_front(frame, x0 + 0.01, zc - 0.2, zc + 0.2, yt + 3.9, yt + 4.22, Color(1.0, 0.1, 0.06), 0.5, 2.0)


# ------------------------------------------------------------------ temple

func _temple(center: Vector3) -> void:
	var frame := _frame(center, 2)
	var yaw := PI
	var cream: Color = _c("f1e3c2")
	var saffron: Color = _c("e08a2c")
	var terra: Color = _c("b34a26")
	var teal: Color = _c("1f6f78")
	var gold: Color = _c("e3b23c")
	var concrete := Color(0.62, 0.6, 0.56)
	ch.box("brick", frame * Vector3(21.0, 0.1, 0.0), Vector3(34.0, 0.14, 34.0), Color(0.86, 0.78, 0.68))
	var wcol := cream * 0.95
	_box3("wall", frame, yaw, 4.0, 0.0, -17.0, 4.4, 1.9, -3.5, wcol, terra)
	_box3("wall", frame, yaw, 4.0, 0.0, 3.5, 4.4, 1.9, 17.0, wcol, terra)
	_box3("wall", frame, yaw, 37.6, 0.0, -17.0, 38.0, 1.9, 17.0, wcol, terra)
	_box3("wall", frame, yaw, 4.0, 0.0, -17.4, 38.0, 1.9, -17.0, wcol, terra)
	_box3("wall", frame, yaw, 4.0, 0.0, 17.0, 38.0, 1.9, 17.4, wcol, terra)
	_collide(frame, 4.0, -17.4, 4.4, -3.5)
	_collide(frame, 4.0, 3.5, 4.4, 17.4)
	_collide(frame, 37.5, -17.5, 38.0, 17.5)
	_collide(frame, 4.0, -17.5, 38.0, -17.0)
	_collide(frame, 4.0, 17.0, 38.0, 17.5)
	# gate tower over entrance
	for i in 3:
		var gw := 8.6 - i * 1.5
		_box3("wall", frame, yaw, 3.2 - i * 0.1, 2.0 + i * 2.1, -gw * 0.5, 5.2, 4.1 + i * 2.1, gw * 0.5, [terra, cream, saffron][i], concrete * 0.8)
	_box("concrete", frame, yaw, 4.2, 4.0, 0.0, 2.4, 0.3, 8.8, terra)
	ch.cyl("tin", frame * Vector3(4.2, 8.3, 0.0), 0.09, 0.05, 2.4, 6, gold, true)
	for k in 3:
		ch.cyl("tin", frame * Vector3(4.2, 8.3, -2.2 + k * 2.2), 0.13, 0.06, 1.4, 6, gold, true)
	# main gopuram (5 tiers)
	var gx := 22.0
	var gy := 0.0
	var sizes := [12.0, 10.6, 9.2, 7.8, 6.4]
	var cols: Array = [cream, saffron, terra, cream, saffron]
	for i in 5:
		var sw: float = sizes[i]
		var th := 2.75
		_box("wall", frame, yaw, gx, gy + th * 0.5, 0.0, sw, th, sw, cols[i], concrete * 0.8)
		_box("concrete", frame, yaw, gx, gy + 0.18, 0.0, sw + 0.3, 0.3, sw + 0.3, terra)
		_box("concrete", frame, yaw, gx, gy + th - 0.15, 0.0, sw + 0.45, 0.26, sw + 0.45, _c("f5ecd4"))
		var nb := int(sw / 1.5)
		for b in nb:
			var off := 0.0
			if nb > 1:
				off = -sw * 0.5 + 0.55 + b * ((sw - 1.1) / (nb - 1))
			_box("wall", frame, yaw, gx - sw * 0.5 - 0.16, gy + th * 0.5 + 0.2, off, 0.34, th * 0.42, 0.5, teal)
			_box("wall", frame, yaw, gx - sw * 0.1, gy + th * 0.5 + 0.2, -sw * 0.5 - 0.16, 0.5, th * 0.42, 0.34, teal)
		gy += th
	var crown_w := 5.2
	_box("wall", frame, yaw, gx, gy + 0.75, 0.0, crown_w, 1.5, 3.2, saffron, terra)
	_box("wall", frame, yaw, gx, gy + 1.55, 0.0, 2.4, 0.35, 1.4, _c("f5ecd4"))
	ch.cyl("tin", frame * Vector3(gx, gy + 1.7, 0.0), 0.24, 0.1, 2.2, 8, gold, true)
	for k in 4:
		var oz := -crown_w * 0.5 + 0.35 + k * ((crown_w - 0.7) / 3.0)
		ch.cyl("tin", frame * Vector3(gx, gy + 1.4, oz), 0.16, 0.05, 1.0, 6, gold, true)
	_collide(frame, gx - 6.2, -6.2, gx + 6.2, 6.2, 0.2)
	_q("wall", frame, Vector3(gx - 6.03, 3.4, -1.3), Vector3(gx - 6.03, 3.4, 1.3), Vector3(gx - 6.03, 0.15, 1.3), Vector3(gx - 6.03, 0.15, -1.3), Vector3(-1, 0, 0), Color(0.045, 0.035, 0.03))
	# pillared mandapa
	_box("concrete", frame, yaw, 13.0, 4.45, 0.0, 8.2, 0.4, 12.4, cream, terra)
	_box("concrete", frame, yaw, 13.0, 4.2, 0.0, 8.6, 0.2, 12.8, terra)
	for px in [9.8, 13.0, 16.2]:
		for pz in [-5.4, -1.8, 1.8, 5.4]:
			_box("wall", frame, yaw, px, 2.05, pz, 0.62, 4.1, 0.62, cream)
			_box("concrete", frame, yaw, px, 0.25, pz, 0.86, 0.5, 0.86, terra)
	_collide(frame, 9.4, -5.8, 16.6, -5.0, 0.0)
	_collide(frame, 9.4, 5.0, 16.6, 5.8, 0.0)
	for st in 3:
		_box("concrete", frame, yaw, 8.2 - st * 0.45, 0.25 - st * 0.07, 0.0, 0.5, 0.2, 5.2 - st * 0.2, concrete)
	# flag pole & lamp tower
	ch.cyl("concrete", frame * Vector3(7.2, 0.1, 0.0), 0.7, 0.6, 0.5, 8, concrete)
	ch.cyl("tin", frame * Vector3(7.2, 0.6, 0.0), 0.2, 0.12, 8.6, 8, gold, true)
	ch.cyl("tin", frame * Vector3(7.2, 3.2, 0.0), 0.3, 0.3, 0.16, 8, gold, true)
	_box("wall", frame, yaw, 7.38, 8.6, 0.55, 0.04, 0.9, 1.1, _c("e07a1c"))
	for i in 5:
		var lw := 1.0 - i * 0.13
		_box("concrete", frame, yaw, 7.5, 0.5 + i * 0.95, -9.0, lw, 0.7, lw, terra if i % 2 == 0 else cream)
		if i > 0:
			for k in 4:
				var zz := -9.0 + (k - 1.5) * lw * 0.42
				_glass_front(frame, 7.5 - lw * 0.5 - 0.05, zz - 0.09, zz + 0.09, 0.55 + i * 0.95, 0.78 + i * 0.95, Color(1.0, 0.55, 0.16), 0.5, 2.0)
			_glass_side(frame, 1, -9.0 + lw * 0.5 + 0.05, 7.2, 7.8, 0.55 + i * 0.95, 0.78 + i * 0.95, Color(1.0, 0.55, 0.16), 0.5, 2.0)
			_glass_side(frame, -1, -9.0 - lw * 0.5 - 0.05, 7.2, 7.8, 0.55 + i * 0.95, 0.78 + i * 0.95, Color(1.0, 0.55, 0.16), 0.5, 2.0)
	for tp in [Vector3(33.0, 0.0, -13.0), Vector3(33.0, 0.0, 13.0), Vector3(10.0, 0.0, 12.5), Vector3(27.0, 0.0, -13.5)]:
		var wp: Vector3 = frame * tp
		w._add_tree_at(wp.x, wp.z, "palm" if rng.randf() < 0.5 else "neem", 0.9)


# ------------------------------------------------------------------ mosque

func _mosque(center: Vector3) -> void:
	var frame := _frame(center, 3)
	var yaw := 1.5 * PI
	var white: Color = _c("f1eee4")
	var mint: Color = _c("7fb3a4")
	var gold: Color = _c("e0b040")
	var concrete := Color(0.7, 0.69, 0.66)
	ch.box("concrete", frame * Vector3(20.0, 0.15, 0.0), Vector3(34.0, 0.3, 46.0), _c("e6dcc8"))
	ch.box("brick", frame * Vector3(19.0, 0.32, 0.0), Vector3(22.0, 0.06, 38.0), _c("d9cbb4"))
	_box("wall", frame, yaw, 28.0, 3.65, 0.0, 12.0, 6.7, 28.0, white, concrete * 0.85)
	_box("wall", frame, yaw, 28.0, 0.45, 0.0, 12.3, 0.5, 28.3, mint)
	_box("concrete", frame, yaw, 22.15, 6.4, 0.0, 0.35, 0.5, 28.4, mint)
	# central dome
	var dome_c := Vector3(28.0, 7.0, 0.0)
	var drs := [4.4, 4.35, 4.0, 3.3, 2.4, 1.5, 0.7]
	var dhs := [1.2, 0.9, 1.0, 1.0, 0.95, 0.85, 0.7]
	var dy := 0.0
	for i in drs.size():
		var rb: float = drs[i]
		var rt: float = drs[i] * 0.92
		if i == 0:
			rt = drs[i]
		elif i == drs.size() - 1:
			rt = 0.12
		ch.cyl("wall", frame * (dome_c + Vector3(0, dy, 0)), rb, rt, dhs[i], 20, white.lerp(mint, 0.07 * i), true, white * 0.95)
		dy += dhs[i] * (1.0 if i == 0 else 0.72)
	ch.cyl("tin", frame * (dome_c + Vector3(0, dy, 0)), 0.16, 0.05, 2.2, 8, gold, true)
	for dz in [-9.5, 9.5]:
		for i in 4:
			ch.cyl("wall", frame * Vector3(28.0, 7.0 + i * 0.48, dz), 1.5 - i * 0.32, 1.4 - i * 0.36, 0.62, 12, white, true, white * 0.95)
		ch.cyl("tin", frame * Vector3(28.0, 8.95, dz), 0.09, 0.03, 1.0, 6, gold, true)
	# front arches & windows
	for az in [-8.0, 0.0, 8.0]:
		_box("wall", frame, yaw, 21.93, 3.0, az, 0.16, 4.6, 3.2, mint.lerp(white, 0.45))
		_shade_quad(frame, Vector3(21.84, 4.6, az - 1.05), Vector3(21.84, 4.6, az + 1.05), Vector3(21.84, 0.5, az + 1.05), Vector3(21.84, 0.5, az - 1.05), Color(0.05, 0.06, 0.05), true)
	for k in 3:
		var wx := 24.0 + k * 4.0
		_glass_side(frame, -1, 21.94, wx - 0.7, wx + 0.7, 3.2, 5.4, Color(0.4, 0.58, 0.45), rng.randf())
		_glass_side(frame, 1, 34.06, wx - 0.7, wx + 0.7, 3.2, 5.4, Color(0.4, 0.58, 0.45), rng.randf())
	# minarets
	for mz in [-19.0, 19.0]:
		var mx := 12.0
		var base := frame * Vector3(mx, 0.3, mz)
		ch.cyl("wall", base, 1.0, 0.86, 2.2, 10, white, true, concrete)
		ch.cyl("wall", base + Vector3(0, 2.2, 0), 0.62, 0.56, 9.4, 10, white, true)
		ch.cyl("wall", base + Vector3(0, 9.2, 0), 0.95, 0.95, 0.28, 12, mint, true, mint)
		ch.cyl("wall", base + Vector3(0, 11.6, 0), 0.62, 0.55, 2.4, 10, white, true)
		ch.cyl("wall", base + Vector3(0, 14.0, 0), 0.74, 0.3, 1.0, 10, white, true, white * 0.95)
		ch.cyl("wall", base + Vector3(0, 15.0, 0), 0.3, 0.06, 1.3, 8, white, true)
		ch.cyl("tin", base + Vector3(0, 16.3, 0), 0.1, 0.03, 1.1, 6, gold, true)
		w._add_obstacle_circle(base.x, base.z, 1.1)
	# wudu fountain & boundary wall
	ch.cyl("concrete", frame * Vector3(11.0, 0.32, 0.0), 2.6, 2.7, 0.7, 12, _c("e6dcc8"), true, _c("f0e8d8"))
	ch.cyl("glass", frame * Vector3(11.0, 1.0, 0.0), 2.2, 2.2, 0.02, 12, Color(0.12, 0.3, 0.4), true)
	ch.cyl("concrete", frame * Vector3(11.0, 1.0, 0.0), 0.35, 0.25, 1.3, 8, _c("e6dcc8"), true)
	_collide(frame, 21.8, -14.2, 34.2, 14.2, 0.1)
	_box3("wall", frame, yaw, 3.0, 0.0, -23.0, 3.35, 1.2, 23.0, white, mint)
	_collide(frame, 3.0, -23.0, 3.4, 23.0, 0.0)
	for tp in [Vector3(8.0, 0.3, -17.0), Vector3(8.0, 0.3, 17.0), Vector3(35.5, 0.3, -16.0), Vector3(35.5, 0.3, 16.0)]:
		var wp2: Vector3 = frame * tp
		w._add_tree_at(wp2.x, wp2.z, "palm", 0.95)


# ------------------------------------------------------------------ church

func _church(center: Vector3) -> void:
	var frame := _frame(center, 0)
	var yaw := 0.0
	var white: Color = _c("f3f0e8")
	var cream: Color = _c("e8dfcc")
	var slate: Color = _c("8a4630")
	var wood: Color = _c("4a2f1c")
	var concrete := Color(0.62, 0.6, 0.57)
	ch.box("brick", frame * Vector3(28.0, 0.1, 0.0), Vector3(30.0, 0.14, 30.0), _c("d8cbb6"))
	_box("wall", frame, yaw, 20.0, 4.3, 0.0, 20.0, 8.2, 14.0, white, concrete * 0.85)
	_box("wall", frame, yaw, 20.0, 0.55, 0.0, 20.3, 0.55, 14.3, cream)
	_roof_quad(frame, Vector3(9.4, 11.4, 0.0), Vector3(30.6, 11.4, 0.0), Vector3(30.6, 8.25, -7.6), Vector3(9.4, 8.25, -7.6), slate)
	_roof_quad(frame, Vector3(9.4, 11.4, 0.0), Vector3(30.6, 11.4, 0.0), Vector3(30.6, 8.25, 7.6), Vector3(9.4, 8.25, 7.6), slate * 0.92)
	# front gable triangle (facing -X): clockwise seen from the road = apex, +Z base corner, -Z base corner
	ch.tri("wall", frame * Vector3(9.98, 11.35, 0.0), frame * Vector3(9.98, 8.25, 7.05), frame * Vector3(9.98, 8.25, -7.05), cream, (frame.basis * Vector3(-1, 0, 0)).normalized())
	_box("concrete", frame, yaw, 9.9, 4.15, 0.0, 0.25, 8.3, 14.4, cream)
	_box("tin", frame, yaw, 9.72, 1.7, 0.0, 0.16, 3.0, 2.4, wood)
	_box("concrete", frame, yaw, 9.68, 3.3, 0.0, 0.22, 0.24, 3.0, concrete)
	_glass_side(frame, -1, 9.66, -0.85, 0.85, 4.6, 6.3, Color(0.85, 0.35, 0.25), rng.randf(), 2.0)
	for wx in [14.0, 20.0, 26.0]:
		for side in [-1, 1]:
			_glass_side(frame, side, side * 7.03, wx - 0.65, wx + 0.65, 3.0, 5.8, Color(0.3, 0.5, 0.95) if wx != 20.0 else Color(0.95, 0.65, 0.25), rng.randf(), 2.0)
	# steeple
	var tx := 11.6
	var tz := -10.6
	_box("wall", frame, yaw, tx, 8.0, tz, 3.4, 16.0, 3.4, white, concrete * 0.85)
	_box("wall", frame, yaw, tx, 5.2, tz, 3.7, 0.3, 3.7, cream)
	_box("wall", frame, yaw, tx, 11.4, tz, 3.7, 0.3, 3.7, cream)
	_box("wall", frame, yaw, tx, 15.9, tz, 3.9, 0.35, 3.9, cream)
	_shade_quad(frame, Vector3(tx - 0.7, 14.9, tz - 1.73), Vector3(tx + 0.7, 14.9, tz - 1.73), Vector3(tx + 0.7, 12.6, tz - 1.73), Vector3(tx - 0.7, 12.6, tz - 1.73), Color(0.06, 0.06, 0.07), false)
	_shade_quad(frame, Vector3(tx - 0.7, 14.9, tz + 1.73), Vector3(tx + 0.7, 14.9, tz + 1.73), Vector3(tx + 0.7, 12.6, tz + 1.73), Vector3(tx - 0.7, 12.6, tz + 1.73), Color(0.06, 0.06, 0.07), true)
	_glass_side(frame, -1, tz - 1.72, tx - 0.6, tx + 0.6, 13.0, 14.6, Color(1.0, 0.8, 0.45), 0.4, 1.0)
	_box("tin", frame, yaw, tx, 13.4, tz, 0.5, 0.8, 0.5, _c("b08a3a"))
	var top_y := 16.05
	var apex := Vector3(tx, 21.8, tz)
	var hw := 2.25
	var c0 := Vector3(tx - hw, top_y, tz - hw)
	var c1 := Vector3(tx + hw, top_y, tz - hw)
	var c2 := Vector3(tx + hw, top_y, tz + hw)
	var c3 := Vector3(tx - hw, top_y, tz + hw)
	_roof_tri(frame, c0, c1, apex, slate * 0.85)
	_roof_tri(frame, c1, c2, apex, slate * 0.8)
	_roof_tri(frame, c2, c3, apex, slate * 0.9)
	_roof_tri(frame, c3, c0, apex, slate * 0.78)
	_box("tin", frame, yaw, tx, 22.75, tz, 0.14, 1.9, 0.14, _c("e6c45a"))
	_box("tin", frame, yaw, tx, 23.2, tz, 0.14, 0.14, 0.95, _c("e6c45a"))
	_collide(frame, 10.0, -7.2, 30.0, 7.2, 0.1)
	_collide(frame, tx - 1.8, tz - 1.8, tx + 1.8, tz + 1.8, 0.0)
	for tp in [Vector3(8.2, 0.0, 10.5), Vector3(34.0, 0.0, -11.0), Vector3(34.0, 0.0, 11.5)]:
		var wp: Vector3 = frame * tp
		w._add_tree_at(wp.x, wp.z, "neem" if rng.randf() < 0.5 else "gulmohar", 1.0)


# ---------------------------------------------------------------- hospital

func _hospital(center: Vector3) -> void:
	var frame := _frame(center, 0)
	var yaw := 0.0
	var white: Color = _c("eef1f3")
	var blue: Color = _c("1f6fa8")
	var red: Color = _c("d32f2f")
	var concrete := Color(0.64, 0.63, 0.61)
	ch.box("concrete", frame * Vector3(20.0, 0.09, 4.0), Vector3(36.0, 0.16, 46.0), _c("b9b6ae"))
	var bx0 := 2.2
	var bx1 := 16.5
	var bz0 := -22.0
	var bz1 := 10.0
	var pod := 4.2
	var floors := 4
	var h := pod + floors * 3.05
	_box("wall", frame, yaw, (bx0 + bx1) * 0.5, h * 0.5, (bz0 + bz1) * 0.5, bx1 - bx0, h, bz1 - bz0, white, concrete * 0.85)
	_box("concrete", frame, yaw, bx0 - 0.05, pod + 0.1, (bz0 + bz1) * 0.5, 0.3, 0.28, (bz1 - bz0) + 0.1, blue)
	var bays := 9
	var bw := (bz1 - bz0) / bays
	for f in range(1, floors + 1):
		var yb := pod + (f - 1) * 3.05
		for b in bays:
			var zc := bz0 + (b + 0.5) * bw
			_glass_front(frame, bx0 - 0.035, zc - bw * 0.36, zc + bw * 0.36, yb + 0.9, yb + 2.25, _c("27506a"), rng.randf())
			_box("concrete", frame, yaw, bx0 - 0.28, yb + 2.36, zc, 0.68, 0.09, bw * 0.8, concrete)
		_box("concrete", frame, yaw, bx0 - 0.04, yb + 2.86, (bz0 + bz1) * 0.5, 0.16, 0.2, (bz1 - bz0) + 0.06, blue.lerp(white, 0.25))
	_glass_front(frame, bx0 - 0.03, -6.0, 1.0, 0.35, 3.3, Color(0.6, 0.78, 0.9), rng.randf(), 1.0)
	_glass_front(frame, bx0 - 0.03, -17.0, -9.5, 0.35, 3.3, Color(0.6, 0.78, 0.9), rng.randf(), 1.0)
	_box("concrete", frame, yaw, bx0 - 2.2, 3.9, -2.5, 4.6, 0.28, 10.5, blue.lerp(white, 0.2))
	_box("wall", frame, yaw, bx0 - 4.2, 1.95, -7.0, 0.42, 3.9, 0.42, white)
	_box("wall", frame, yaw, bx0 - 4.2, 1.95, 2.0, 0.42, 3.9, 0.42, white)
	_box("concrete", frame, yaw, bx0 - 1.2, 0.16, -2.5, 2.6, 0.32, 12.0, concrete)
	_box("wall", frame, yaw, bx0 + 0.15, h + 1.6, -6.0, 0.14, 3.0, 0.9, red)
	_box("wall", frame, yaw, bx0 + 0.15, h + 1.6, -6.0, 0.14, 0.9, 3.0, red)
	_box("wall", frame, yaw, bx0 - 0.06, 5.55, -6.0, 0.16, 1.5, 8.8, _c("f5f5f0"))
	_board_front(frame, bx0 - 0.15, -10.2, -1.8, 4.9, 6.2, 12)
	_box("wall", frame, yaw, (bx0 + bx1) * 0.5, h + 0.5, bz0 + 0.12, bx1 - bx0, 1.0, 0.24, white)
	_box("wall", frame, yaw, (bx0 + bx1) * 0.5, h + 0.5, bz1 - 0.12, bx1 - bx0, 1.0, 0.24, white)
	for k in 3:
		ch.cyl("tin", frame * Vector3(6.0 + k * 3.0, h, 2.0), 0.6, 0.56, 1.4, 8, Color(0.02, 0.025, 0.03), true)
	_box("wall", frame, yaw, 11.0, h + 1.3, 5.0, 3.0, 2.6, 4.0, white, concrete)
	_collide(frame, bx0, bz0, bx1, bz1, 0.05)
	_collide(frame, bx0 - 4.4, -7.2, bx0 - 4.0, -6.8)
	_collide(frame, bx0 - 4.4, 1.8, bx0 - 4.0, 2.2)
	for tp in [Vector3(4.0, 0.0, 16.0), Vector3(7.0, 0.0, -27.0), Vector3(30.0, 0.0, -24.0), Vector3(30.0, 0.0, 20.0)]:
		var wp: Vector3 = frame * tp
		w._add_tree_at(wp.x, wp.z, "neem" if rng.randf() < 0.5 else "palm", 1.0)
	# paved ambulance court at the front
	var p0: Vector3 = frame * Vector3(bx0 - 4.5, 0.0, bz0)
	var p1: Vector3 = frame * Vector3(bx0, 0.0, bz1)
	w.paved_rects.append(Rect2(minf(p0.x, p1.x), minf(p0.z, p1.z), absf(p1.x - p0.x), absf(p1.z - p0.z)))


# ------------------------------------------------------------------ school

func _school(center: Vector3) -> void:
	var frame := _frame(center, 2)
	var yaw := PI
	var yellow: Color = _c("f0cf6a")
	var cream: Color = _c("f6ecd4")
	var blue: Color = _c("2f6f9f")
	var concrete := Color(0.62, 0.6, 0.57)
	var floors := 3
	var h := 1.2 + floors * 3.05
	_box("lawn", frame, yaw, 23.0, 0.05, 0.0, 25.0, 0.1, 30.0, Color(0.75, 0.85, 0.62))
	_box("wall", frame, yaw, 6.25, h * 0.5, 0.0, 6.5, h, 44.0, yellow, concrete * 0.85)
	_box("wall", frame, yaw, 16.0, h * 0.5, -18.5, 13.0, h, 7.0, yellow, concrete * 0.85)
	_box("wall", frame, yaw, 16.0, h * 0.5, 18.5, 13.0, h, 7.0, yellow, concrete * 0.85)
	_box("concrete", frame, yaw, 3.2, 1.2, 0.0, 0.5, 2.4, 44.4, cream)
	for f in floors:
		var yb := 1.2 + f * 3.05
		_box("concrete", frame, yaw, 2.2, yb + 0.1, 0.0, 1.8, 0.16, 43.0, cream)
		if f > 0:
			_box("wall", frame, yaw, 1.35, yb + 0.55, 0.0, 0.12, 0.78, 43.0, blue.lerp(cream, 0.35))
			_box("concrete", frame, yaw, 1.9, yb + 2.62, 0.0, 0.3, 0.14, 43.4, concrete)
		for b in 11:
			var zc := -20.0 + b * 4.0
			_glass_front(frame, 2.97, zc - 1.1, zc + 1.1, yb + 0.85, yb + 2.25, _c("284e62"), rng.randf())
			if f == 0:
				_box("tin", frame, yaw, 2.93, yb + 1.0, zc + (2.0 if b % 2 == 0 else -2.0), 0.08, 2.0, 0.95, _c("5a3a22"))
		for zc2 in [-20.0, -16.8, 16.8, 20.0]:
			_glass_front(frame, 9.47, zc2 - 0.9, zc2 + 0.9, yb + 0.9, yb + 2.2, _c("284e62"), rng.randf())
	_box("concrete", frame, yaw, 1.6, 3.6, 0.0, 3.2, 0.26, 9.0, cream)
	_box("wall", frame, yaw, 0.4, 1.8, -4.0, 0.4, 3.6, 0.4, cream)
	_box("wall", frame, yaw, 0.4, 1.8, 4.0, 0.4, 3.6, 0.4, cream)
	_box("wall", frame, yaw, 2.9, 4.65, 0.0, 0.2, 1.25, 9.4, _c("f5f5f0"))
	_board_front(frame, 2.78, -4.4, 4.4, 4.1, 5.2, 13)
	_box("wall", frame, yaw, 6.25, h + 0.45, -21.85, 6.5, 0.9, 0.24, cream)
	_box("wall", frame, yaw, 6.25, h + 0.45, 21.85, 6.5, 0.9, 0.24, cream)
	_box("wall", frame, yaw, 3.1, h + 0.45, 0.0, 0.24, 0.9, 43.7, cream)
	# flag pole with tricolour
	var fp: Vector3 = frame * Vector3(20.0, 0.1, 0.0)
	ch.cyl("tin", fp, 0.09, 0.05, 9.0, 8, _c("e9e9e6"), true)
	_box("paint", frame, yaw, 20.0, 8.4, 0.9, 0.06, 1.2, 1.6, Color(1.0, 0.42, 0.12))
	_box("paint", frame, yaw, 20.0, 8.0, 0.9, 0.07, 0.4, 1.55, Color(0.92, 0.92, 0.88))
	_box("paint", frame, yaw, 20.0, 7.6, 0.9, 0.08, 0.4, 1.5, Color(0.12, 0.5, 0.2))
	_collide(frame, 3.0, -22.0, 9.5, 22.0, 0.05)
	_collide(frame, 9.5, -22.0, 22.5, -15.0, 0.05)
	_collide(frame, 9.5, 15.0, 22.5, 22.0, 0.05)
	for tp in [Vector3(27.0, 0.0, -11.0), Vector3(27.0, 0.0, 11.0), Vector3(31.0, 0.0, -9.0), Vector3(31.0, 0.0, 9.5)]:
		var wp: Vector3 = frame * tp
		w._add_tree_at(wp.x, wp.z, "neem", 1.05)


# ------------------------------------------------------------------ police

func _police(center: Vector3) -> void:
	var frame := _frame(center, 0)
	var yaw := 0.0
	var white: Color = _c("eef0f2")
	var navy: Color = _c("1d3f6e")
	var concrete := Color(0.63, 0.62, 0.6)
	ch.box("concrete", frame * Vector3(19.0, 0.09, 0.0), Vector3(34.0, 0.16, 52.0), _c("b3b0a8"))
	var bx0 := 3.0
	var bx1 := 15.0
	var bz0 := -20.0
	var bz1 := 10.0
	var h := 3.4 + 2 * 3.05
	_box("wall", frame, yaw, (bx0 + bx1) * 0.5, h * 0.5, (bz0 + bz1) * 0.5, bx1 - bx0, h, bz1 - bz0, white, concrete * 0.85)
	_box("concrete", frame, yaw, bx0 - 0.06, 3.5, (bz0 + bz1) * 0.5, 0.24, 0.34, (bz1 - bz0) + 0.1, navy)
	_box("concrete", frame, yaw, bx0 - 0.06, h - 0.15, (bz0 + bz1) * 0.5, 0.32, 0.34, (bz1 - bz0) + 0.24, navy)
	for f in 3:
		var yb := 0.0 if f == 0 else 3.4 + (f - 1) * 3.05
		var bays := 8
		var bw := (bz1 - bz0) / bays
		for b in bays:
			var zc := bz0 + (b + 0.5) * bw
			if f == 0 and b >= 3 and b <= 5:
				continue
			_glass_front(frame, bx0 - 0.035, zc - bw * 0.33, zc + bw * 0.33, yb + 0.95, yb + 2.35, _c("27506a"), rng.randf())
			_box("concrete", frame, yaw, bx0 - 0.26, yb + 2.5, zc, 0.6, 0.09, bw * 0.78, concrete)
		_box("concrete", frame, yaw, bx0 - 0.04, yb + 2.86, (bz0 + bz1) * 0.5, 0.14, 0.16, (bz1 - bz0) + 0.04, navy.lerp(white, 0.4))
	_glass_front(frame, bx0 - 0.03, -7.0, -0.5, 0.35, 3.0, Color(0.62, 0.78, 0.9), rng.randf(), 1.0)
	_box("concrete", frame, yaw, bx0 - 1.8, 3.55, -3.8, 4.0, 0.3, 8.4, white)
	_box("wall", frame, yaw, bx0 - 3.4, 1.7, -7.2, 0.5, 3.4, 0.5, white)
	_box("wall", frame, yaw, bx0 - 3.4, 1.7, -0.4, 0.5, 3.4, 0.5, white)
	_box("concrete", frame, yaw, bx0 - 1.2, 0.2, -3.8, 3.0, 0.4, 8.2, concrete)
	_box("wall", frame, yaw, bx0 - 0.08, 4.3, -3.8, 0.2, 1.2, 7.8, _c("f5f5f0"))
	_board_front(frame, bx0 - 0.2, -7.6, 0.0, 3.8, 4.8, 14)
	_box("wall", frame, yaw, bx0 + 2.2, h + 1.4, -10.0, 0.3, 2.8, 8.0, navy)
	_board_front(frame, bx0 + 2.0, -13.6, -6.4, h + 0.6, h + 2.2, 14)
	_box("wall", frame, yaw, (bx0 + bx1) * 0.5, h + 0.45, bz1 - 0.12, bx1 - bx0, 0.9, 0.24, navy)
	_box("wall", frame, yaw, (bx0 + bx1) * 0.5, h + 0.45, bz0 + 0.12, bx1 - bx0, 0.9, 0.24, navy)
	_collide(frame, bx0, bz0, bx1, bz1, 0.05)
	for k in 2:
		var jz := 14.0 + k * 4.4
		_box("wall", frame, yaw, 7.5, 0.85, jz, 1.9, 1.1, 3.9, _c("3f5f3a" if k == 0 else "e8e8e4"), _c("2a3b2a"))
		_box("tin", frame, yaw, 7.5, 1.65, jz + 0.3, 1.7, 0.65, 2.2, _c("2f4230"))
		_collide(frame, 6.5, jz - 2.0, 8.5, jz + 2.0, 0.0)


# --------------------------------------------------------------- bus stand

func _busstand(center: Vector3) -> void:
	var frame := _frame(center, 0)
	var yaw := 0.0
	var concrete := Color(0.62, 0.6, 0.57)
	var red: Color = _c("c0392b")
	var cream: Color = _c("efe6cf")
	var steel: Color = _c("4c5a63")
	w.paved_rects.append(Rect2(center.x + 9.0, center.z - 29.0, 60.0, 60.0))
	ch.box("street", frame * Vector3(40.0, 0.1, 0.0), Vector3(62.0, 0.16, 60.0), Color(0.92, 0.9, 0.86))
	for shed in 3:
		var sz := -20.0 + shed * 13.0
		var sx := 18.0
		_box("tin", frame, yaw, sx + 1.0, 4.35, sz, 12.0, 0.12, 7.4, _c("c9ccd0"), _c("aeb4ba"))
		_box("wall", frame, yaw, sx + 1.0, 4.62, sz, 12.2, 0.34, 0.5, red)
		for px in [sx - 4.5, sx + 0.5, sx + 6.5]:
			_box("concrete", frame, yaw, px, 2.2, sz - 3.2, 0.34, 4.4, 0.34, steel)
			_box("concrete", frame, yaw, px, 2.2, sz + 3.2, 0.34, 4.4, 0.34, steel)
		_box("concrete", frame, yaw, sx + 1.0, 0.34, sz + 2.6, 11.4, 0.48, 1.6, concrete)
		_box("wall", frame, yaw, sx + 1.0, 0.75, sz + 2.6, 6.0, 0.12, 0.45, _c("7a5a3a"))
		_box("wall", frame, yaw, sx + 1.0, 1.45, sz + 3.3, 11.0, 0.9, 0.14, cream)
		_collide(frame, sx - 5.0, sz - 3.6, sx + 7.0, sz - 2.8, 0.0)
		_collide(frame, sx - 5.0, sz + 2.8, sx + 7.0, sz + 3.6, 0.0)
	_box("wall", frame, yaw, 52.0, 3.6, 0.0, 10.0, 7.2, 20.0, cream, concrete * 0.85)
	_box("concrete", frame, yaw, 52.0, 3.5, 0.0, 10.2, 0.4, 20.2, red)
	for b in 5:
		_glass_front(frame, 46.97, -8.0 + b * 3.6, -5.2 + b * 3.6, 1.1, 2.8, _c("27506a"), rng.randf())
	_box("wall", frame, yaw, 46.9, 5.9, 0.0, 0.2, 1.6, 12.0, _c("f5f5f0"))
	_sign_front(frame, 46.78, -5.8, 5.8, 5.3, 6.5, 43)
	_sign_front(frame, 46.78, -9.4, -6.2, 1.0, 2.9, 44)
	_collide(frame, 47.0, -10.0, 57.0, 10.0, 0.05)
	_box("concrete", frame, yaw, 9.4, 1.4, -12.0, 0.3, 2.8, 0.3, steel)
	_box("concrete", frame, yaw, 9.4, 1.4, 12.0, 0.3, 2.8, 0.3, steel)
	_box("wall", frame, yaw, 9.4, 2.6, 0.0, 0.14, 1.1, 6.4, _c("f5f5f0"))
	_board_front(frame, 9.3, -3.0, 3.0, 2.15, 3.05, 9)
	for bp in [[22.0, -12.0, 0.03], [22.5, 1.0, -0.02], [23.0, 14.5, 0.04]]:
		var wp: Vector3 = frame * Vector3(bp[0], 0.16, bp[1])
		_place_model("assets/indian-state-transport-bus.glb", Vector3(wp.x, 0.0, wp.z), yaw + PI * 0.5 + bp[2], Vector3(2.55, 3.1, 11.8))
		_collide(frame, bp[0] - 1.4, bp[1] - 6.0, bp[0] + 1.4, bp[1] + 6.0, 0.0)


# -------------------------------------------------------------------- mall

func _mall(center: Vector3) -> void:
	var frame := _frame(center, 3)
	var yaw := 1.5 * PI
	var concrete := Color(0.6, 0.59, 0.57)
	var accent: Color = _c("e07a2c")
	var blue: Color = _c("1c5c8c")
	var fascia: Color = _c("20303f")
	ch.box("brick", frame * Vector3(6.5, 0.1, 0.0), Vector3(11.0, 0.16, 52.0), _c("cdbfae"))
	var x0 := 10.0
	var x1 := 36.0
	var z0 := -26.0
	var z1 := 26.0
	var h := 21.5
	_box("wall", frame, yaw, (x0 + x1) * 0.5, h * 0.5, 0.0, x1 - x0, h, z1 - z0, fascia, concrete * 0.8)
	var bays := 10
	var bw := (z1 - z0) / bays
	for f in 4:
		var yb := 4.2 + f * 4.2
		for b in bays:
			var zc := z0 + (b + 0.5) * bw
			_glass_front(frame, x0 - 0.04, zc - bw * 0.44, zc + bw * 0.44, yb + 0.5, yb + 3.5, _c(_pick(["1c3d4d", "23495c", "2a5568", "1a3542"])), rng.randf())
		_box("concrete", frame, yaw, x0 - 0.07, yb, 0.0, 0.22, 0.5, z1 - z0 + 0.1, accent.lerp(blue, 0.4))
		_box("concrete", frame, yaw, x0 - 0.07, yb + 3.85, 0.0, 0.22, 0.3, z1 - z0 + 0.1, concrete * 0.7)
	for b in bays + 1:
		var pz := z0 + b * bw
		_box("wall", frame, yaw, x0 - 0.1, h * 0.5, pz, 0.36, h, 0.42, accent if b % 2 == 0 else blue)
	_glass_front(frame, x0 - 0.05, -9.0, 9.0, 0.4, 3.3, Color(0.62, 0.8, 0.92), rng.randf(), 1.0)
	_box("concrete", frame, yaw, x0 - 2.4, 4.3, 0.0, 5.0, 0.32, 22.0, accent)
	for pz2 in [-9.5, -3.2, 3.2, 9.5]:
		_box("wall", frame, yaw, x0 - 4.4, 2.15, pz2, 0.42, 4.3, 0.42, _c("d7d9dc"))
	_box("wall", frame, yaw, x0, h + 1.9, 0.0, 0.4, 3.8, 34.0, fascia)
	_sign_front(frame, x0 - 0.22, -16.5, -0.5, h + 0.9, h + 2.95, 94)
	_sign_front(frame, x0 - 0.22, 0.5, 16.5, h + 0.9, h + 2.95, 94)
	_box("wall", frame, yaw, x0 - 0.4, 12.0, z0 + 0.5, 0.5, 9.0, 1.4, _c("111820"))
	for k in 5:
		_glass_front(frame, x0 - 0.67, z0 + 0.05, z0 + 0.95, 8.0 + k * 1.7, 9.4 + k * 1.7, _pick([Color(1.0, 0.35, 0.25), Color(1.0, 0.8, 0.3), Color(0.3, 0.85, 1.0)]), rng.randf(), 2.0)
	_box("concrete", frame, yaw, x0 + 4.0, h + 0.5, 0.0, 2.0, 1.0, 40.0, concrete * 0.8)
	_collide(frame, x0, z0, x1, z1, 0.1)
	for tp in [Vector3(6.0, 0.0, -22.0), Vector3(6.0, 0.0, 22.0), Vector3(42.0, 0.0, -24.0), Vector3(42.0, 0.0, 24.0)]:
		var wp: Vector3 = frame * tp
		w._add_tree_at(wp.x, wp.z, "palm", 1.0)


# ------------------------------------------------------------------- hotel

func _hotel(center: Vector3) -> void:
	var frame := _frame(center, 0)
	var yaw := 0.0
	var wall: Color = _c("ecd9b8")
	var accent: Color = _c("7a2b22")
	var concrete := Color(0.62, 0.6, 0.57)
	var bx0 := 2.0
	var bx1 := 16.0
	var z0 := -20.0
	var z1 := 16.0
	var pod := 7.0
	_box("wall", frame, yaw, (bx0 + bx1) * 0.5, pod * 0.5, (z0 + z1) * 0.5, bx1 - bx0, pod, z1 - z0, wall.lerp(accent, 0.18), concrete * 0.85)
	# podium shopfronts
	var step := (z1 - z0) / 3.0
	for s in 3:
		var za := z0 + s * step
		var zb := za + step
		var closed := s == 2
		if not closed:
			_glass_front(frame, bx0 - 0.025, za + 0.5, zb - 0.5, 0.42, 2.86, Color(1.0, 0.86, 0.64), rng.randf(), 1.0)
		else:
			_q("tin", frame, Vector3(bx0 - 0.03, 2.86, za + 0.5), Vector3(bx0 - 0.03, 2.86, zb - 0.5), Vector3(bx0 - 0.03, 0.42, zb - 0.5), Vector3(bx0 - 0.03, 0.42, za + 0.5), Vector3(-1, 0, 0), _c("8e9496"))
		_box("wall", frame, yaw, bx0 - 0.16, 3.3, za, 0.5, 3.6, 0.5, accent)
		_box3("wall", frame, yaw, bx0 - 0.2, 2.96, za + 0.15, 0.06, 3.98, zb - 0.15, _c("6a1b1a"))
		_sign_front(frame, bx0 - 0.215, za + 0.35, zb - 0.35, 3.04, 3.9, [1, 25, 35][s])
	_box("wall", frame, yaw, bx0 - 0.16, 3.3, z1, 0.5, 3.6, 0.5, accent)
	_box("concrete", frame, yaw, bx0 - 0.08, pod + 0.12, (z0 + z1) * 0.5, 0.3, 0.3, (z1 - z0) + 0.12, accent)
	for b in 6:
		var zc := lerpf(z0 + 2.5, z1 - 2.5, b / 5.0)
		_glass_front(frame, bx0 - 0.04, zc - 1.2, zc + 1.2, 4.8, 6.2, _c("27506a"), rng.randf())
	_tower_shaft(frame, bx0 + 1.2, bx1 - 0.5, z0 + 1.0, z1 - 1.0, pod, 40.0, wall, accent, concrete, _c("23495c"))
	_box("wall", frame, yaw, bx0 + 0.9, 15.0, z0 + 0.35, 0.6, 12.0, 1.6, _c("161a20"))
	for k in 7:
		_glass_front(frame, bx0 + 0.57, z0 - 0.25, z0 + 0.95, 9.6 + k * 1.65, 11.0 + k * 1.65, _pick([Color(1.0, 0.45, 0.2), Color(1.0, 0.82, 0.35), Color(0.35, 0.9, 0.8)]), rng.randf(), 2.0)
	_sign_front(frame, bx0 - 0.21, -14.0, -4.0, 6.1, 6.9, 1)
	_collide(frame, bx0, z0, bx1, z1, 0.08)
	for tp in [Vector3(5.0, 0.0, 20.0), Vector3(34.0, 0.0, 22.0), Vector3(34.0, 0.0, -24.0)]:
		var wp: Vector3 = frame * tp
		w._add_tree_at(wp.x, wp.z, "palm", 1.05)


# ----------------------------------------------------------- construction

func _construction(center: Vector3) -> void:
	var frame := _frame(center, 0)
	var yaw := 0.0
	var concrete := Color(0.55, 0.54, 0.52)
	var tin_col: Color = _c("dfe3e6")
	var z := -29.0
	var idx := 0
	while z < 28.5:
		var gz0 := z
		var gz1 := minf(z + 4.0, 29.0)
		if not (gz0 < 2.5 and gz1 > -2.5):
			var c: Color = _c(["1e6fb8", "f0f0ec", "e07a2c", "1e8a5a"][idx % 4])
			_box3("tin", frame, yaw, 9.05, 0.0, gz0, 9.16, 2.5, gz1, tin_col * (0.62 + 0.3 * c.r))
			_box3("wall", frame, yaw, 9.0, 0.0, gz0, 9.2, 2.7, gz0 + 0.22, c)
			_collide(frame, 9.0, gz0, 9.2, gz1, 0.0)
		z += 4.0
		idx += 1
	_box3("wall", frame, yaw, 9.0, 0.0, 2.5, 9.2, 2.7, 2.72, _c("e07a2c"))
	_box3("wall", frame, yaw, 9.0, 0.0, -2.72, 9.2, 2.7, -2.5, _c("e07a2c"))
	_board_front(frame, 9.0, -9.0, -1.0, 0.9, 2.1, 17)
	_board_front(frame, 9.0, 6.0, 14.0, 0.9, 2.1, 24)
	_board_front(frame, 9.0, -20.0, -14.0, 0.9, 2.1, 8)
	# unfinished RCC frame
	var fx0 := 13.0
	var fx1 := 31.0
	var fz0 := -13.0
	var fz1 := 13.0
	var storeys := 4
	var sh := 3.25
	for fl in storeys + 1:
		var y := fl * sh
		if fl > 0:
			ch.box("concrete", frame * Vector3((fx0 + fx1) * 0.5, y, 0.0), Vector3(fx1 - fx0 + 0.5, 0.26, fz1 - fz0 + 0.5), concrete * 1.05, concrete * 0.95)
		if fl < storeys:
			for ix in 5:
				for iz in 4:
					var px := lerpf(fx0 + 0.3, fx1 - 0.3, ix / 4.0)
					var pz := lerpf(fz0 + 0.3, fz1 - 0.3, iz / 3.0)
					_box("concrete", frame, yaw, px, y + sh * 0.5, pz, 0.5, sh, 0.5, concrete)
			if fl == 0:
				_box3("wall", frame, yaw, fx0, 0.0, fz0, fx0 + 0.24, sh, fz0 + 9.0, _c("a34a32"), concrete)
				_box3("wall", frame, yaw, fx0, 0.0, fz1 - 7.0, fx0 + 0.24, sh, fz1, _c("a34a32"), concrete)
			if fl == 1:
				_box3("wall", frame, yaw, fx1 - 0.24, sh, fz0, fx1, sh * 2.0, fz1, _c("a34a32"), concrete)
	for ix in 5:
		for iz in 4:
			var px2 := lerpf(fx0 + 0.3, fx1 - 0.3, ix / 4.0)
			var pz2 := lerpf(fz0 + 0.3, fz1 - 0.3, iz / 3.0)
			ch.cyl("tin", frame * Vector3(px2, storeys * sh + 0.13, pz2), 0.05, 0.03, 1.4, 5, _c("5a4a3c"), true)
	_collide(frame, fx0 - 0.3, fz0 - 0.3, fx1 + 0.3, fz1 + 0.3, 0.0)
	# scaffolding along front face
	for s in 5:
		var sz2 := -11.0 + s * 5.5
		for lvl in 3:
			var sy := 1.8 + lvl * 3.2
			_box("tin", frame, yaw, fx0 - 0.7, sy, sz2, 0.9, 0.08, 5.0, _c("9aa0a4"))
			_box("tin", frame, yaw, fx0 - 1.1, sy + 0.95, sz2 - 2.4, 0.07, 2.0, 0.07, _c("6f767c"))
			_box("tin", frame, yaw, fx0 - 1.1, sy + 0.95, sz2 + 2.4, 0.07, 2.0, 0.07, _c("6f767c"))
			_box("tin", frame, yaw, fx0 - 1.1, sy + 1.9, sz2, 0.06, 0.06, 5.0, _c("6f767c"))
	# material piles
	ch.cyl("wall", frame * Vector3(11.5, 0.12, 16.0), 2.2, 0.3, 1.1, 10, _c("b6925c"))
	ch.cyl("wall", frame * Vector3(12.0, 0.12, 20.0), 1.8, 0.3, 0.9, 10, _c("b6925c"))
	ch.cyl("wall", frame * Vector3(11.0, 0.12, -18.0), 1.8, 0.3, 1.0, 10, _c("8f8a84"))
	for b in 3:
		_box("wall", frame, yaw, 15.0 + b * 0.5, 0.4, 20.0 + b * 2.0, 1.4, 0.55, 1.6, _c("a34a32"))
	# tower crane + machinery
	var crane_p: Vector3 = frame * Vector3(34.0, 0.0, 8.0)
	_place_model("props/tower_crane.glb", crane_p, yaw + 0.65, Vector3(4.4, 34.0, 47.0))
	_collide(frame, 33.0, 7.0, 35.0, 9.0, 0.0)
	_place_model("props/cement_mixer.glb", frame * Vector3(12.0, 0.16, 8.5), yaw + 0.4, Vector3(1.1, 1.7, 1.9))
	_place_model("props/skip.glb", frame * Vector3(12.5, 0.14, -6.0), yaw + 0.2, Vector3(2.0, 1.4, 3.8))
	_place_model("props/road_roller.glb", frame * Vector3(14.0, 0.14, 25.5), yaw + 1.2, Vector3(1.8, 3.2, 3.9))
	_box("tin", frame, yaw, 40.0, 1.4, -16.0, 5.0, 2.8, 8.0, _c("2f6f9f"), _c("d8dde0"))
	_box("wall", frame, yaw, 37.48, 1.6, -16.0, 0.1, 1.0, 1.6, _c("263a4a"))
	_collide(frame, 37.5, -20.0, 42.5, -12.0, 0.05)
	for k in 4:
		var bp: Vector3 = frame * Vector3(8.4, 0.12, -4.5 + k * 3.0)
		_place_model("props/road_barrier.glb", bp, yaw + (PI * 0.5 if k < 2 else 0.0), Vector3(1.6, 1.3, 0.8))
