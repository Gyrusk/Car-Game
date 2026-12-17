extends RefCounted
## Foliage system: detailed GLB trees near the camera (per-cell MultiMesh) + lightweight
## alpha-card proxy trees for distance (LOD), plus grass tufts, paddy crops, banana plants,
## flowering bushes and shrubs. All tinted foliage uses assets/world/foliage_atlas.png.

const Assets = preload("res://scripts/world_assets.gd")
const DETAIL_CELL := 100.0
const FAR_CELL := 160.0
const ATLAS_COLS := 4.0
const ATLAS_ROWS := 3.0

# kind -> [glb path, nominal height, detail range]
const DETAIL := {
	"neem": ["trees/oak_tree.glb", 7.8, 145.0],
	"gulmohar": ["trees/acacia_tree.glb", 8.6, 155.0],
	"jacaranda": ["trees/jacaranda_tree.glb", 11.8, 165.0],
	"palm": ["res://assets/palm-tree.glb", 9.8, 150.0],
	"rain": ["res://assets/island_tree_02.glb", 10.6, 150.0],
	"banyan": ["res://assets/island_tree_02.glb", 11.4, 150.0],
	"acacia": ["trees/acacia_tree.glb", 6.6, 150.0],
	"coconut": ["res://assets/palm-tree.glb", 10.6, 150.0],
	"fanpalm": ["res://assets/palm-tree.glb", 8.2, 150.0],
	"mango": ["trees/oak_tree.glb", 7.2, 140.0],
	"oak": ["trees/oak_tree.glb", 9.2, 140.0],
	"ashoka": ["trees/italian_cypress.glb", 8.6, 150.0],
}
const PROXY := {
	"neem": "broad", "mango": "broad", "oak": "broad", "rain": "broad", "banyan": "broad",
	"gulmohar": "gulmohar", "acacia": "acacia", "jacaranda": "jacaranda",
	"palm": "palm", "coconut": "palm", "fanpalm": "fanpalm", "ashoka": "cypress",
}
const PROXY_H := {"broad": 9.0, "gulmohar": 8.6, "acacia": 8.0, "jacaranda": 11.0, "palm": 10.0, "fanpalm": 8.2, "cypress": 8.5}
const TINT := {
	"neem": Color(0.075, 0.17, 0.045), "gulmohar": Color(0.085, 0.17, 0.04), "jacaranda": Color(0.08, 0.16, 0.05),
	"palm": Color(0.07, 0.155, 0.035), "rain": Color(0.055, 0.15, 0.045), "banyan": Color(0.06, 0.16, 0.045),
	"acacia": Color(0.085, 0.165, 0.04), "coconut": Color(0.075, 0.165, 0.035), "fanpalm": Color(0.075, 0.17, 0.045),
	"mango": Color(0.09, 0.18, 0.04), "oak": Color(0.07, 0.15, 0.05), "ashoka": Color(0.035, 0.10, 0.035),
}

var w: GameWorld
var rng := RandomNumberGenerator.new()
var leaf_mat: ShaderMaterial
var bark_mat: StandardMaterial3D
var grass_mat: ShaderMaterial
var proxies := {}
var tuft_mesh: ArrayMesh
var crop_mesh: ArrayMesh
var banana_mesh: ArrayMesh
var bush_proxy: ArrayMesh
var _detail_cells := {}
var _far_cells := {}
var _fit_cache := {}


func build(world: GameWorld) -> void:
	w = world
	rng.seed = 37219
	leaf_mat = ShaderMaterial.new()
	leaf_mat.shader = preload("res://shaders/env_foliage.gdshader")
	leaf_mat.set_shader_parameter("leaf_tex", load("res://assets/world/foliage_atlas.png"))
	leaf_mat.set_shader_parameter("alpha_cut", 0.42)
	leaf_mat.set_shader_parameter("wind_strength", 0.30)
	w._wet_mats.append(leaf_mat)
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = preload("res://shaders/env_foliage.gdshader")
	grass_mat.set_shader_parameter("leaf_tex", load("res://assets/world/foliage_atlas.png"))
	grass_mat.set_shader_parameter("alpha_cut", 0.34)
	grass_mat.set_shader_parameter("wind_strength", 0.55)
	grass_mat.set_shader_parameter("tint_gain", 1.3)
	w._wet_mats.append(grass_mat)
	bark_mat = StandardMaterial3D.new()
	bark_mat.vertex_color_use_as_albedo = true
	bark_mat.roughness = 0.92
	bark_mat.metallic_specular = 0.15

	_build_proxies()
	_place_trees()
	_place_grass()
	_place_paddy()
	_place_bushes()
	_place_bananas()


# ------------------------------------------------------------- proxies -----

func _uv_rect(cell: int) -> Rect2:
	var c := cell % 4
	var r := cell / 4
	return Rect2(float(c) / ATLAS_COLS, float(r) / ATLAS_ROWS, 1.0 / ATLAS_COLS, 1.0 / ATLAS_ROWS)


func _vert(st: SurfaceTool, p: Vector3, n: Vector3, col: Color, uv: Vector2) -> void:
	st.set_normal(n)
	st.set_color(col)
	st.set_uv(uv)
	st.add_vertex(p)


func _card(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, ww: float, hh: float, cell: int, sway: float, tint: Color) -> void:
	var n := right.cross(up)
	if n.length_squared() < 0.00001:
		n = Vector3.UP
	n = n.normalized()
	# bias card normals upward so foliage receives sky light from every angle
	n = Vector3(n.x, absf(n.y) * 0.6 + 0.4, n.z).normalized()
	var r := right.normalized() * ww * 0.5
	var u := up.normalized() * hh * 0.5
	var rect := _uv_rect(cell)
	var col := Color(tint.r, tint.g, tint.b, sway)
	var p0 := c - r - u
	var p1 := c + r - u
	var p2 := c + r + u
	var p3 := c - r + u
	var uv0 := Vector2(rect.position.x, rect.end.y)
	var uv1 := Vector2(rect.end.x, rect.end.y)
	var uv2 := Vector2(rect.end.x, rect.position.y)
	var uv3 := Vector2(rect.position.x, rect.position.y)
	_vert(st, p0, n, col, uv0)
	_vert(st, p1, n, col, uv1)
	_vert(st, p2, n, col, uv2)
	_vert(st, p0, n, col, uv0)
	_vert(st, p2, n, col, uv2)
	_vert(st, p3, n, col, uv3)


func _cyl(st: SurfaceTool, p0: Vector3, p1: Vector3, r0: float, r1: float, sides: int, col: Color) -> void:
	var axis := (p1 - p0).normalized()
	var ref := Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT
	var bx := axis.cross(ref).normalized()
	var bz := axis.cross(bx).normalized()
	var a := Color(col.r, col.g, col.b, 0.0)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := bx * cos(a0) + bz * sin(a0)
		var d1 := bx * cos(a1) + bz * sin(a1)
		var q0 := p0 + d0 * r0
		var q1 := p0 + d1 * r0
		var q2 := p1 + d1 * r1
		var q3 := p1 + d0 * r1
		_vert(st, q0, d0, a, Vector2(0, 1)); _vert(st, q1, d1, a, Vector2(1, 1)); _vert(st, q2, d1, a, Vector2(1, 0))
		_vert(st, q0, d0, a, Vector2(0, 1)); _vert(st, q2, d1, a, Vector2(1, 0)); _vert(st, q3, d0, a, Vector2(0, 0))


func _finish(trunk: SurfaceTool, leaves: SurfaceTool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if trunk != null:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, trunk.commit_to_arrays())
		mesh.surface_set_material(mesh.get_surface_count() - 1, bark_mat)
	if leaves != null:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, leaves.commit_to_arrays())
		mesh.surface_set_material(mesh.get_surface_count() - 1, leaf_mat)
	return mesh


func _rand_dir(r: RandomNumberGenerator) -> Vector3:
	return Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized()


func _build_proxies() -> void:
	proxies["broad"] = _proxy_broad(101, 4.2, 2.8, 18, Color(1, 1, 1))
	proxies["gulmohar"] = _proxy_gulmohar(202)
	proxies["acacia"] = _proxy_acacia(303)
	proxies["jacaranda"] = _proxy_jacaranda(404)
	proxies["palm"] = _proxy_palm(505)
	proxies["fanpalm"] = _proxy_fanpalm(606)
	proxies["cypress"] = _proxy_cypress(707)
	bush_proxy = _proxy_bush(808)
	tuft_mesh = _make_simple_cards(8, 0.95, 0.9, 3)
	crop_mesh = _make_simple_cards(9, 0.62, 0.82, 2)
	banana_mesh = _proxy_banana(909)


func _proxy_broad(seed_v: int, rx: float, ry: float, ncards: int, tint: Color) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.13, 0.09, 0.06)
	_cyl(trunk, Vector3.ZERO, Vector3(0.12, 4.8, 0.08), 0.30, 0.19, 6, bark)
	# main branches
	for k in 3:
		var ang := k * TAU / 3.0 + r.randf()
		var tip := Vector3(cos(ang) * rx * 0.55, 5.4 + r.randf_range(0.2, 1.0), sin(ang) * rx * 0.55)
		_cyl(trunk, Vector3(0.12, 4.2, 0.08), tip, 0.15, 0.06, 5, bark)
	var cy := 6.5
	for i in ncards:
		var dir := _rand_dir(r)
		dir.y = dir.y * 0.85 + 0.1
		dir = dir.normalized()
		var c := Vector3(0.0, cy, 0.0) + Vector3(dir.x * rx, dir.y * ry, dir.z * rx) * r.randf_range(0.35, 0.88)
		var right := dir.cross(Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)))
		if right.length_squared() < 0.01:
			right = Vector3.RIGHT
		right = right.normalized()
		var up := dir.cross(right).normalized()
		var sz := r.randf_range(2.9, 4.2)
		var cell := 0 if r.randf() < 0.5 else 3
		if i % 4 == 0:
			cell = 0
		var shade := r.randf_range(0.82, 1.05)
		_card(leaves, c, right, up, sz, sz * 0.95, cell, 0.55 + 0.4 * clampf(dir.y * 0.5 + 0.5, 0.0, 1.0), Color(tint.r * shade, tint.g * shade, tint.b * shade))
	return _finish(trunk, leaves)


func _proxy_gulmohar(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.14, 0.10, 0.07)
	_cyl(trunk, Vector3.ZERO, Vector3(0.1, 3.6, 0.05), 0.30, 0.2, 6, bark)
	for k in 3:
		var ang := k * TAU / 3.0 + 0.4
		_cyl(trunk, Vector3(0.1, 3.2, 0.05), Vector3(cos(ang) * 3.2, 5.6, sin(ang) * 3.2), 0.15, 0.065, 5, bark)
	var green := Color(0.085, 0.17, 0.04)
	var orange := Color(0.40, 0.13, 0.04)
	for i in 17:
		var ang := TAU * i / 17.0 + r.randf_range(-0.25, 0.25)
		var rad := r.randf_range(0.6, 4.2)
		var dir := Vector3(cos(ang), 0.72 + r.randf_range(-0.2, 0.25), sin(ang)).normalized()
		var c := Vector3(dir.x * rad, 6.4 + dir.y * 1.15 * rad * 0.6, dir.z * rad)
		var right := Vector3(-sin(ang), r.randf_range(-0.25, 0.25), cos(ang)).normalized()
		var up := dir.cross(right).normalized()
		var sz := r.randf_range(3.1, 4.3)
		var is_flower := i % 3 == 0
		var sh := r.randf_range(0.85, 1.05)
		var base: Color = orange if is_flower else green
		_card(leaves, c, right, up, sz, sz * 0.9, 3, 0.65, Color(base.r * sh, base.g * sh, base.b * sh))
	return _finish(trunk, leaves)


func _proxy_acacia(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.16, 0.12, 0.085)
	_cyl(trunk, Vector3.ZERO, Vector3(0.25, 3.4, 0.1), 0.26, 0.15, 6, bark)
	for k in 3:
		var ang := k * TAU / 3.0 + 0.7
		_cyl(trunk, Vector3(0.2, 2.9, 0.08), Vector3(0.25 + cos(ang) * 2.9, 5.7, 0.1 + sin(ang) * 2.9), 0.12, 0.055, 5, bark)
	var green := Color(0.085, 0.165, 0.04)
	for i in 15:
		var ang := TAU * i / 15.0 + r.randf_range(-0.3, 0.3)
		var rad := r.randf_range(0.4, 4.3)
		var dir := Vector3(cos(ang), 0.8 + r.randf_range(-0.3, 0.25), sin(ang)).normalized()
		var c := Vector3(0.25 + dir.x * rad, 6.1 + dir.y * rad * 0.42, 0.1 + dir.z * rad)
		var right := Vector3(-sin(ang), r.randf_range(-0.3, 0.3), cos(ang)).normalized()
		var up := dir.cross(right).normalized()
		var sz := r.randf_range(3.0, 4.1)
		var sh := r.randf_range(0.82, 1.06)
		_card(leaves, c, right, up, sz, sz * 0.8, 3, 0.65, Color(green.r * sh, green.g * sh, green.b * sh))
	return _finish(trunk, leaves)


func _proxy_jacaranda(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.14, 0.11, 0.085)
	_cyl(trunk, Vector3.ZERO, Vector3(0.1, 5.6, 0.1), 0.34, 0.22, 6, bark)
	for k in 4:
		var ang := k * TAU / 4.0 + 0.3
		_cyl(trunk, Vector3(0.1, 4.8, 0.1), Vector3(0.1 + cos(ang) * 3.4, 7.6 + r.randf_range(-0.3, 0.5), 0.1 + sin(ang) * 3.4), 0.16, 0.06, 5, bark)
	var purple := Color(0.25, 0.165, 0.48)
	var leaf := Color(0.075, 0.15, 0.08)
	for i in 20:
		var dir := _rand_dir(r)
		dir.y = dir.y * 0.8 + 0.05
		dir = dir.normalized()
		var c := Vector3(0.1, 7.8, 0.1) + Vector3(dir.x * 4.4, dir.y * 3.0, dir.z * 4.4) * r.randf_range(0.32, 0.88)
		var right := dir.cross(Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)))
		if right.length_squared() < 0.01:
			right = Vector3.RIGHT
		right = right.normalized()
		var up := dir.cross(right).normalized()
		var sz := r.randf_range(3.2, 4.5)
		var blossom := i % 3 != 0
		var sh := r.randf_range(0.85, 1.08)
		var base := purple if blossom else leaf
		_card(leaves, c, right, up, sz, sz * 0.95, 2 if blossom else 3, 0.6, Color(base.r * sh, base.g * sh, base.b * sh))
	return _finish(trunk, leaves)


func _proxy_palm(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.20, 0.15, 0.10)
	# curved trunk: 6 segments leaning (0.2, 4.9) -> (1.1, 10.0)
	var prev := Vector3.ZERO
	var pts: Array[Vector3] = []
	for i in 7:
		var t := i / 6.0
		pts.append(Vector3(0.25 * t * t + 0.5 * t, 10.0 * t, 0.15 * t * t))
	for i in 6:
		var t0 := i / 6.0
		_cyl(trunk, pts[i], pts[i + 1], lerpf(0.27, 0.14, t0), lerpf(0.27, 0.14, (i + 1) / 6.0), 6, bark)
	var top: Vector3 = pts[6]
	var green := Color(0.07, 0.155, 0.035)
	# 10 fronds: 2 quads each (inner rising, outer drooping)
	for i in 10:
		var ang := TAU * i / 10.0 + r.randf_range(-0.2, 0.2)
		var radial := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-sin(ang), 0, cos(ang))
		var L := r.randf_range(3.6, 4.6)
		var sh := r.randf_range(0.82, 1.05)
		var col := Color(green.r * sh, green.g * sh, green.b * sh)
		var p_in := top + radial * (L * 0.30) + Vector3(0, 0.35, 0)
		var up_in := (radial * 0.55 + Vector3.UP * 0.85).normalized()
		_card(leaves, p_in, perp, up_in, 1.5, L * 0.62, 4, 0.8, col)
		var p_out := top + radial * (L * 0.76) + Vector3(0, -0.45, 0)
		var up_out := (radial * 0.9 + Vector3.UP * -0.42).normalized()
		_card(leaves, p_out, perp, up_out, 0.9, L * 0.55, 4, 0.95, col * 0.92)
	return _finish(trunk, leaves)


func _proxy_fanpalm(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.19, 0.15, 0.11)
	_cyl(trunk, Vector3.ZERO, Vector3(0.12, 5.2, 0.08), 0.34, 0.27, 7, bark)
	_cyl(trunk, Vector3(0.12, 5.2, 0.08), Vector3(0.16, 8.0, 0.1), 0.27, 0.2, 7, bark * 0.9)
	var top := Vector3(0.16, 8.0, 0.1)
	var green := Color(0.075, 0.17, 0.045)
	for i in 13:
		var ang := TAU * i / 13.0 + r.randf_range(-0.2, 0.2)
		var radial := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-sin(ang), 0, cos(ang))
		var tilt := r.randf_range(0.25, 0.75)
		var up := (radial * tilt + Vector3.UP * (1.0 - tilt * 0.5)).normalized()
		var c := top + radial * 0.55 + Vector3(0, 0.5, 0) + up * 1.1
		var sh := r.randf_range(0.8, 1.05)
		_card(leaves, c, perp, up, 3.2, 3.0, 5, 0.8, Color(green.r * sh, green.g * sh, green.b * sh))
	# dried hanging fronds
	for i in 4:
		var ang := TAU * i / 4.0 + 0.6
		var radial := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-sin(ang), 0, cos(ang))
		_card(leaves, top + radial * 0.45 + Vector3(0, -0.7, 0), perp, radial * 0.9 + Vector3.DOWN * 0.25, 2.4, 2.3, 5, 0.6, Color(0.20, 0.16, 0.06))
	return _finish(trunk, leaves)


func _proxy_cypress(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.12, 0.09, 0.07)
	_cyl(trunk, Vector3.ZERO, Vector3(0, 6.6, 0), 0.2, 0.06, 6, bark)
	var green := Color(0.035, 0.10, 0.035)
	for i in 12:
		var ang := TAU * i / 12.0 + r.randf_range(-0.15, 0.15)
		var radial := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-sin(ang), 0, cos(ang))
		var y := 2.4 + (i % 4) * 1.45 + r.randf_range(-0.2, 0.2)
		var wid := lerpf(1.9, 1.1, (y - 2.4) / 5.0)
		var c := radial * (0.45 if y < 6.0 else 0.25) + Vector3(0, y, 0)
		var sh := r.randf_range(0.82, 1.06)
		_card(leaves, c, perp, Vector3.UP, wid, 3.1, 6, 0.35 + (y / 8.5) * 0.4, Color(green.r * sh, green.g * sh, green.b * sh))
	return _finish(trunk, leaves)


func _proxy_bush(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := Color(1, 1, 1)
	for i in 3:
		var ang := i * PI / 3.0 + 0.2
		var right := Vector3(cos(ang), 0, sin(ang))
		var up := Vector3(-sin(ang) * 0.25, 1.0, cos(ang) * 0.25).normalized()
		_card(leaves, Vector3(0, 0.72, 0), right, up, 1.7, 1.45, 11, 0.4, Color(green.r * 0.95, green.g * 0.95, green.b * 0.95))
	return _finish(null, leaves)


func _proxy_banana(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cyl(trunk, Vector3.ZERO, Vector3(0.05, 1.9, 0.0), 0.17, 0.11, 6, Color(0.22, 0.26, 0.10))
	var green := Color(0.075, 0.18, 0.045)
	for i in 8:
		var ang := TAU * i / 8.0 + r.randf_range(-0.25, 0.25)
		var radial := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-sin(ang), 0, cos(ang))
		var tilt := r.randf_range(0.25, 0.8)
		var up := (radial * tilt + Vector3.UP * (1.0 - tilt * 0.35)).normalized()
		var c := Vector3(0.05, 1.85, 0.0) + radial * 0.75 + up * 0.75
		var sh := r.randf_range(0.8, 1.05)
		_card(leaves, c, perp, up, 1.15, 2.5, 7, 0.7, Color(green.r * sh, green.g * sh, green.b * sh))
	return _finish(trunk, leaves)


func _make_simple_cards(cell: int, ww: float, hh: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var ang := i * PI / n
		var right := Vector3(cos(ang), 0, sin(ang))
		var up := Vector3(0, 1, 0)
		_card(st, Vector3(0, hh * 0.48, 0), right, up, ww, hh, cell, 0.65, Color(1, 1, 1))
	# bend card: add a second leaning card for volume
	_card(st, Vector3(0.12, hh * 0.44, -0.05), Vector3(cos(0.7), 0, sin(0.7)), Vector3(0.25, 1, 0).normalized(), ww * 0.9, hh * 0.95, cell, 0.75, Color(0.92, 0.92, 0.92))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	m.surface_set_material(0, leaf_mat)
	return m


# --------------------------------------------------------------- trees -----

func _place_trees() -> void:
	for rec in w.tree_recs:
		var kind: String = rec.k
		var info: Array = DETAIL.get(kind, DETAIL["neem"])
		if not _fit_cache.has(kind):
			var mesh: Mesh = Assets.glb_mesh(info[0])
			if mesh == null:
				push_warning("greenery: missing mesh for " + kind)
				_fit_cache[kind] = null
			else:
				_fit_cache[kind] = {"mesh": mesh, "fit": Assets.fit_height(mesh, float(info[1])), "range": float(info[2])}
		var cached = _fit_cache[kind]
		if cached == null:
			continue
		var x: float = rec.x
		var z: float = rec.z
		var y: float = rec.y
		var s: float = rec.s
		var rot: float = rec.r
		var basis := Basis(Vector3.UP, rot).scaled(Vector3(s, s, s))
		var dcell := Vector2i(floori(x / DETAIL_CELL), floori(z / DETAIL_CELL))
		if not _detail_cells.has(dcell):
			_detail_cells[dcell] = {}
		var dcell_d: Dictionary = _detail_cells[dcell]
		if not dcell_d.has(kind):
			dcell_d[kind] = []
		dcell_d[kind].append(Transform3D(basis, Vector3(x, y - 0.05, z)) * cached.fit)
		# far proxy
		var pk: String = PROXY.get(kind, "broad")
		var fcell := Vector2i(floori(x / FAR_CELL), floori(z / FAR_CELL))
		if not _far_cells.has(fcell):
			_far_cells[fcell] = {}
		var fcell_d: Dictionary = _far_cells[fcell]
		if not fcell_d.has(pk):
			fcell_d[pk] = [[], []]
		var fs: float = float(w.TREE_KINDS[kind].h) / float(PROXY_H[pk]) * s
		var fx := x + rng.randf_range(-0.6, 0.6)
		var fz := z + rng.randf_range(-0.6, 0.6)
		fcell_d[pk][0].append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(fs, fs, fs)), Vector3(fx, y - 0.1, fz)))
		var v := rng.randf_range(0.82, 1.14)
		if pk == "gulmohar" or pk == "jacaranda":
			# vertex colours already carry leaf / blossom tints; instance colour only varies brightness
			fcell_d[pk][1].append(Color(v, v, v))
		else:
			var base: Color = TINT.get(kind, TINT["neem"])
			var hue := rng.randf_range(-0.012, 0.014)
			fcell_d[pk][1].append(Color(clampf(base.r * v + hue, 0.0, 2.0), clampf(base.g * v, 0.0, 2.0), clampf(base.b * v - hue * 0.5, 0.0, 2.0)))
	# commit detail multimeshes
	for ck in _detail_cells:
		var d: Dictionary = _detail_cells[ck]
		for kind in d:
			var cached: Dictionary = _fit_cache[kind]
			var xfs: Array = d[kind]
			var mmi := Assets.multimesh(w, cached.mesh, xfs, null, float(cached.range), 22.0, true, [], "tree_%s_%d_%d" % [kind, ck.x, ck.y])
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			mmi.lod_bias = 0.9
	for ck in _far_cells:
		var d2: Dictionary = _far_cells[ck]
		for pk in d2:
			var mesh2: Mesh = proxies.get(pk)
			if mesh2 == null:
				continue
			var fcol: Array = d2[pk][1]
			if pk == "broad" or pk == "palm" or pk == "fanpalm" or pk == "cypress" or pk == "acacia":
				pass
			var mmi2 := Assets.multimesh(w, mesh2, d2[pk][0], null, 620.0, 45.0, false, fcol, "treefar_%s_%d_%d" % [pk, ck.x, ck.y])
			mmi2.lod_bias = 1.6
	_detail_cells.clear()
	_far_cells.clear()


# --------------------------------------------------------------- grass -----

func _add_tuft(cells: Dictionary, x: float, y: float, z: float, s: float, col: Color) -> void:
	var ck := Vector2i(floori(x / 80.0), floori(z / 80.0))
	if not cells.has(ck):
		cells[ck] = [[], []]
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
	cells[ck][0].append(Transform3D(b, Vector3(x, y, z)))
	cells[ck][1].append(col)


func _green_var(base: Color) -> Color:
	var v := rng.randf_range(0.78, 1.22)
	var dry := rng.randf()
	var r := base.r * v + dry * 0.05
	var g := base.g * v + dry * 0.015
	var b := base.b * v * (1.0 - dry * 0.35)
	return Color(r, g, b)


func _place_grass() -> void:
	var cells := {}
	var base := Color(0.085, 0.17, 0.045)
	# roadside grass along country roads
	for pl in w.polylines:
		if int(pl.cls) == GameWorld.ROAD_CITY:
			continue
		var pts: PackedVector2Array = pl.pts
		var hw: float = float(pl.w) * 0.5
		var n := pts.size()
		for i in range(0, n, 3):
			var p := pts[i]
			if maxf(absf(p.x), absf(p.y)) < 268.0:
				continue
			var prev := pts[(i + n - 1) % n]
			var nxt := pts[(i + 1) % n]
			var tangent := (nxt - prev).normalized()
			var nrm := Vector2(-tangent.y, tangent.x)
			for side in [-1.0, 1.0]:
				for k in 2:
					var off := hw + rng.randf_range(0.7, 4.2)
					var q: Vector2 = p + nrm * float(side) * off - tangent * rng.randf_range(0.0, 3.2)
					if w.water_depth(q.x, q.y) > 0.0 or w.surface_at(q.x, q.y) > 0.5:
						continue
					var h := w.height(q.x, q.y)
					var sc := rng.randf_range(0.75, 1.4)
					_add_tuft(cells, q.x, h - 0.03, q.y, sc, _green_var(base) * (0.85 + 0.4 * rng.randf()))
	# scattered tufts in parks, village, lake shore & fields edges
	var spots := 0
	var tries := 0
	while spots < 2600 and tries < 12000:
		tries += 1
		var x := rng.randf_range(-700.0, 700.0)
		var z := rng.randf_range(-700.0, 700.0)
		if maxf(absf(x), absf(z)) < 252.0:
			# park lawns only
			if not _in_park(x, z):
				continue
		if w.road_dist(x, z) < 1.2 or w.water_depth(x, z) > 0.0 or w._in_paved(x, z):
			continue
		if w.normal_at(x, z).y < 0.86:
			continue
		_add_tuft(cells, x, w.height(x, z) - 0.04, z, rng.randf_range(0.7, 1.35), _green_var(base) * (0.85 + 0.4 * rng.randf()))
		spots += 1
	for ck in cells:
		var mmi := Assets.multimesh(w, tuft_mesh, cells[ck][0], grass_mat, 125.0, 14.0, false, cells[ck][1], "grass_%d_%d" % [ck.x, ck.y])
		mmi.lod_bias = 1.5


func _in_park(x: float, z: float) -> bool:
	for bi in 6:
		for bj in 6:
			if Vector2i(bi, bj) in w.park_blocks:
				var cx := -200.0 + 80.0 * bi
				var cz := -200.0 + 80.0 * bj
				if absf(x - cx) < 30.0 and absf(z - cz) < 30.0:
					return true
	return false


# --------------------------------------------------------------- paddy -----

func _place_paddy() -> void:
	if w.paddy_fields.is_empty():
		return
	var cells := {}
	var tints := [Color(0.085, 0.18, 0.04), Color(0.13, 0.185, 0.04), Color(0.07, 0.16, 0.05), Color(0.11, 0.17, 0.045)]
	for f in w.paddy_fields:
		var x0: float = f.x0
		var z0: float = f.z0
		var x1: float = f.x1
		var z1: float = f.z1
		var fy: float = f.y
		var kind: int = f.kind
		var base: Color = tints[posmod(kind, tints.size())]
		var step := 1.35
		var nz := int((z1 - z0) / step)
		var nx := int((x1 - x0) / step)
		for iz in nz:
			var z := z0 + (iz + 0.5) * step
			for ix in nx:
				var x := x0 + (ix + 0.5) * step + (0.35 if iz % 2 == 0 else 0.0)
				if x > x1 - 0.3 or z > z1 - 0.3:
					continue
				# leave the walkway gaps of each plot
				var ck := Vector2i(floori(x / 100.0), floori(z / 100.0))
				if not cells.has(ck):
					cells[ck] = [[], []]
				var s := rng.randf_range(0.85, 1.22)
				var hgt := float(f.get("h", 1.0))
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * hgt, s))
				cells[ck][0].append(Transform3D(b, Vector3(x, fy, z)))
				var v := rng.randf_range(0.85, 1.15)
				cells[ck][1].append(Color(base.r * v, base.g * v, base.b * v))
	for ck in cells:
		var mmi := Assets.multimesh(w, crop_mesh, cells[ck][0], grass_mat, 300.0, 25.0, false, cells[ck][1], "paddy_%d_%d" % [ck.x, ck.y])


func _place_bushes() -> void:
	if w.shrub_spots.is_empty():
		return
	var cells := {}
	for sp in w.shrub_spots:
		var p: Vector3 = sp[0]
		var s: float = sp[1]
		var ck := Vector2i(floori(p.x / 100.0), floori(p.z / 100.0))
		if not cells.has(ck):
			cells[ck] = [[], []]
		cells[ck][0].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p))
		var flowering := rng.randf() < 0.3
		var col: Color
		if flowering:
			col = [Color(0.42, 0.10, 0.28), Color(0.5, 0.34, 0.04), Color(0.48, 0.12, 0.08)][rng.randi() % 3]
		else:
			col = Color(0.06, 0.14, 0.04) * rng.randf_range(0.85, 1.2)
		cells[ck][1].append(col)
	for ck in cells:
		var mmi := Assets.multimesh(w, bush_proxy, cells[ck][0], leaf_mat, 190.0, 20.0, false, cells[ck][1], "bush_%d_%d" % [ck.x, ck.y])
	w.shrub_spots.clear()


func _place_bananas() -> void:
	if w.banana_spots.is_empty():
		return
	var cells := {}
	for sp in w.banana_spots:
		var p: Vector3 = sp[0]
		var yaw: float = sp[1]
		var s: float = sp[2]
		var ck := Vector2i(floori(p.x / 100.0), floori(p.z / 100.0))
		if not cells.has(ck):
			cells[ck] = [[], []]
		cells[ck][0].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(s, s, s)), p))
		cells[ck][1].append(Color(rng.randf_range(0.85, 1.05), 1.0, rng.randf_range(0.8, 1.0)))
	for ck in cells:
		Assets.multimesh(w, banana_mesh, cells[ck][0], leaf_mat, 230.0, 22.0, true, cells[ck][1], "banana_%d_%d" % [ck.x, ck.y])
	w.banana_spots.clear()
