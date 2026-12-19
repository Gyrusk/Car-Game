extends RefCounted
## Foliage system: detailed GLB trees near the camera (per-cell MultiMesh) + procedural
## multi-card tree proxies (dense clustered canopy cards on the shared foliage atlas) for
## distant LOD and for species whose GLB did not hold up up close (palms, banyan, rain tree,
## jacaranda). Plus grass tufts, paddy crops, banana plants, hedges / flowering bushes and
## wild treeline / hillside forest scatter. All tinted foliage uses assets/world/foliage_atlas.png.

const Assets = preload("res://scripts/world_assets.gd")
const DETAIL_CELL := 96.0
const WILD_CELL := 340.0
const ATLAS_COLS := 4.0
const ATLAS_ROWS := 3.0

# Atlas cells: 0 broad leaves (light), 1 broad leaves (dark), 2 purple blossom,
# 3 orange blossom, 4 palm frond, 5 fan-palm frond, 6 cypress column, 7 banana leaf,
# 8 grass tuft, 9 paddy / reed stalks, 10 flower sprigs, 11 round bush leaves.

# kind -> [glb path or "proc:<key>", nominal height, detail range]
const DETAIL := {
	"neem": ["trees/oak_tree.glb", 7.8, 150.0],
	"gulmohar": ["trees/acacia_tree.glb", 8.6, 155.0],
	"jacaranda": ["proc:jacaranda", 11.4, 178.0],
	"palm": ["proc:palm", 9.8, 188.0],
	"rain": ["proc:rain", 10.6, 168.0],
	"banyan": ["proc:banyan", 11.6, 190.0],
	"acacia": ["trees/acacia_tree.glb", 6.6, 150.0],
	"coconut": ["proc:palm", 10.8, 188.0],
	"fanpalm": ["proc:fanpalm", 8.2, 172.0],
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
# nominal tint for far proxy instance colours (multiplied on top of the baked vertex tints)
const TINT := {
	"neem": Color(0.95, 1.0, 0.90), "gulmohar": Color(1.0, 0.96, 0.90), "jacaranda": Color(1.0, 0.96, 1.0),
	"palm": Color(0.95, 1.0, 0.88), "rain": Color(0.88, 0.98, 0.88), "banyan": Color(0.86, 0.96, 0.86),
	"acacia": Color(0.92, 0.98, 0.86), "coconut": Color(0.95, 1.0, 0.88), "fanpalm": Color(0.92, 1.0, 0.86),
	"mango": Color(0.96, 1.0, 0.88), "oak": Color(0.92, 0.98, 0.9), "ashoka": Color(0.86, 0.95, 0.88),
}

# leaf palette (linear tints used as vertex colours on foliage cards)
const GREENS := [
	[Color(0.026, 0.066, 0.020), Color(0.082, 0.175, 0.044)],   # 0 deep monsoon green
	[Color(0.034, 0.078, 0.022), Color(0.110, 0.205, 0.052)],   # 1 medium lush
	[Color(0.045, 0.085, 0.022), Color(0.130, 0.215, 0.048)],   # 2 warm yellow-green
	[Color(0.022, 0.060, 0.022), Color(0.062, 0.145, 0.042)],   # 3 dark banyan / rain tree
	[Color(0.040, 0.086, 0.026), Color(0.100, 0.190, 0.050)],   # 4 palm / banana fresh
]
const FLOWERS := [
	[Color(0.17, 0.09, 0.34), Color(0.46, 0.30, 0.78)],   # jacaranda purple
	[Color(0.36, 0.10, 0.035), Color(0.66, 0.27, 0.06)],   # gulmohar orange
]

var w: GameWorld
var rng := RandomNumberGenerator.new()
var leaf_mat: ShaderMaterial
var grass_mat: ShaderMaterial
var bark_mat: StandardMaterial3D
var proxies := {}
var tuft_mesh: ArrayMesh
var crop_mesh: ArrayMesh
var banana_mesh: ArrayMesh
var bush_proxy: ArrayMesh
var flower_bush: ArrayMesh
var hedge_mesh: ArrayMesh
var _proc_detail := {}
var _detail_cells := {}
var _far_cells := {}
var _fit_cache := {}


func build(world: GameWorld) -> void:
	w = world
	rng.seed = 37219
	leaf_mat = ShaderMaterial.new()
	leaf_mat.shader = preload("res://shaders/env_foliage.gdshader")
	leaf_mat.set_shader_parameter("leaf_tex", load("res://assets/world/foliage_atlas.png"))
	leaf_mat.set_shader_parameter("alpha_cut", 0.40)
	leaf_mat.set_shader_parameter("wind_strength", 0.26)
	leaf_mat.set_shader_parameter("tint_gain", 1.18)
	w._wet_mats.append(leaf_mat)
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = preload("res://shaders/env_foliage.gdshader")
	grass_mat.set_shader_parameter("leaf_tex", load("res://assets/world/foliage_atlas.png"))
	grass_mat.set_shader_parameter("alpha_cut", 0.32)
	grass_mat.set_shader_parameter("wind_strength", 0.50)
	grass_mat.set_shader_parameter("tint_gain", 1.30)
	w._wet_mats.append(grass_mat)
	bark_mat = StandardMaterial3D.new()
	bark_mat.vertex_color_use_as_albedo = true
	bark_mat.roughness = 0.93
	bark_mat.metallic_specular = 0.12

	_build_meshes()
	_place_trees()
	_place_wild()
	_place_grass()
	_place_paddy()
	_place_bushes()
	_place_bananas()


# ------------------------------------------------------------ card helpers ---

func _uv_rect(cell: int) -> Rect2:
	var c := cell % 4
	var r := cell / 4
	return Rect2(float(c) / ATLAS_COLS + 0.006, float(r) / ATLAS_ROWS + 0.006, 1.0 / ATLAS_COLS - 0.012, 1.0 / ATLAS_ROWS - 0.012)


func _vert(st: SurfaceTool, p: Vector3, n: Vector3, col: Color, uv: Vector2) -> void:
	st.set_normal(n)
	st.set_color(col)
	st.set_uv(uv)
	st.add_vertex(p)


## Alpha card. col.a carries sway weight (0 trunk .. 1 outer leaves); col.rgb = linear tint.
## nhint softly orients the shading normal outward so foliage volumes read as soft spheres.
func _card(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, ww: float, hh: float, cell: int, sway: float, tint: Color, nhint := Vector3.ZERO) -> void:
	var n := right.cross(up)
	if n.length_squared() < 0.00001:
		n = Vector3.UP
	n = n.normalized()
	if nhint != Vector3.ZERO:
		var h := nhint.normalized()
		if n.dot(h) < 0.0:
			n = -n
		n = (n * 0.58 + h * 0.26 + Vector3.UP * 0.26).normalized()
	else:
		n = (n * 0.55 + Vector3.UP * 0.55).normalized()
	var r := right.normalized() * ww * 0.5
	var u := up.normalized() * hh * 0.5
	var rect := _uv_rect(cell)
	var col := Color(tint.r, tint.g, tint.b, sway)
	var p0 := c - r - u
	var p1 := c + r - u
	var p2 := c + r + u
	var p3 := c - r + u
	_vert(st, p0, n, col, Vector2(rect.position.x, rect.end.y))
	_vert(st, p1, n, col, Vector2(rect.end.x, rect.end.y))
	_vert(st, p2, n, col, Vector2(rect.end.x, rect.position.y))
	_vert(st, p0, n, col, Vector2(rect.position.x, rect.end.y))
	_vert(st, p2, n, col, Vector2(rect.end.x, rect.position.y))
	_vert(st, p3, n, col, Vector2(rect.position.x, rect.position.y))


func _cyl(st: SurfaceTool, p0: Vector3, p1: Vector3, r0: float, r1: float, sides: int, col: Color) -> void:
	var axis := (p1 - p0).normalized()
	if axis.length_squared() < 0.01:
		return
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
		var ta := trunk.commit_to_arrays()
		if not ta.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ta)
			mesh.surface_set_material(mesh.get_surface_count() - 1, bark_mat)
	if leaves != null:
		var la := leaves.commit_to_arrays()
		if not la.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, la)
			mesh.surface_set_material(mesh.get_surface_count() - 1, leaf_mat)
	return mesh


# ------------------------------------------------------- procedural trees ---

## Clustered leaf canopy: nc cluster centres on an ellipsoid, cpr overlapping alpha cards each.
func _blob(leaves: SurfaceTool, r: RandomNumberGenerator, center: Vector3, rx: float, ry: float, nc: int, cpr: int, cs: float, pal: Array, cell_a: int, cell_b: int, flower_cell := -1, flower_prob := 0.0, fpal: Array = []) -> void:
	var pad: Color = pal[0]
	var plit: Color = pal[1]
	for i in nc:
		var th := r.randf() * TAU
		var yv := r.randf_range(-0.62, 1.0)
		var xz := sqrt(maxf(0.0, 1.0 - yv * yv))
		var dir := Vector3(cos(th) * xz, yv, sin(th) * xz)
		var cc := center + Vector3(dir.x * rx, dir.y * ry, dir.z * rx) * r.randf_range(0.40, 0.80)
		var cr := sqrt(rx * ry) * 0.36 * cs * r.randf_range(0.86, 1.14)
		var bloom := flower_cell >= 0 and r.randf() < flower_prob
		# inner / lower clusters stay in shade, upper outer clusters catch the sun
		var sh := clampf(0.50 + 0.42 * dir.y + 0.10 * r.randf_range(-1.0, 1.0), 0.10, 1.0)
		for j in cpr:
			var a := r.randf() * TAU
			var uy := r.randf_range(-0.78, 1.0)
			var uxz := sqrt(maxf(0.0, 1.0 - uy * uy))
			var u := Vector3(cos(a) * uxz, uy, sin(a) * uxz)
			var pos := cc + u * cr * r.randf_range(0.15, 0.72)
			var nb := (u * 0.72 + Vector3.UP * 0.42).normalized()
			var ref := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1))
			if absf(nb.dot(ref)) > 0.9:
				ref = Vector3.RIGHT
			var right := nb.cross(ref).normalized()
			var up := right.cross(nb).normalized()
			var sz := cr * r.randf_range(1.22, 1.72)
			var celli: int
			var col_t: Color
			if bloom:
				celli = flower_cell
				col_t = (fpal[0] as Color).lerp(fpal[1], clampf(sh + r.randf_range(-0.18, 0.20), 0.0, 1.0))
			else:
				celli = cell_a if (sh > 0.46 and r.randf() < 0.60) else cell_b
				col_t = pad.lerp(plit, clampf(sh + r.randf_range(-0.16, 0.16), 0.0, 1.0))
			var br := r.randf_range(0.90, 1.10)
			col_t = Color(col_t.r * br, col_t.g * br, col_t.b * br)
			var sway := clampf(0.40 + 0.42 * (pos.y - center.y + ry) / maxf(2.0 * ry, 0.1) + 0.10 * r.randf(), 0.28, 0.96)
			_card(leaves, pos, right, up, sz * 1.62, sz * 1.50, celli, sway, col_t, (u + Vector3(0, 0.25, 0)).normalized())


func _trunk_branches(st: SurfaceTool, r: RandomNumberGenerator, center: Vector3, rx: float, ry: float, th: float, tr: float, nc: int, bark: Color, fork := 0.55) -> void:
	var top := Vector3(r.randf_range(-0.22, 0.22), th, r.randf_range(-0.22, 0.22))
	var mid := Vector3(top.x * 0.30, th * 0.5, top.z * 0.30)
	_cyl(st, Vector3.ZERO, Vector3(0, 0.4, 0), tr * 1.42, tr * 1.05, 6, bark * 0.9)
	_cyl(st, Vector3(0, 0.4, 0), mid, tr * 1.05, tr * 0.82, 6, bark * 0.96)
	_cyl(st, mid, top, tr * 0.82, tr * 0.58, 6, bark)
	var nb := mini(nc, 6)
	for i in nb:
		var th2 := TAU * i / nb + r.randf_range(-0.35, 0.35)
		var yv := r.randf_range(-0.1, 0.55)
		var dir := Vector3(cos(th2), yv, sin(th2)).normalized()
		var tip := Vector3(dir.x * rx * 0.72, center.y + dir.y * ry * 0.74, dir.z * rx * 0.72)
		var start := mid.lerp(top, fork + r.randf_range(-0.08, 0.3))
		var s1 := start.lerp(tip, r.randf_range(0.36, 0.52)) + Vector3(r.randf_range(-0.3, 0.3), r.randf_range(0.15, 0.55), r.randf_range(-0.3, 0.3))
		_cyl(st, start, s1, tr * 0.44, tr * 0.26, 5, bark * 0.97)
		_cyl(st, s1, tip, tr * 0.26, tr * 0.07, 4, bark * 0.93)


func _make_blob_tree(seed_v: int, rx: float, ry: float, cy: float, nc: int, cpr: int, cs: float, pal_i: int, detail: bool, trunk_h: float, trunk_r: float, flower_cell := -1, flower_prob := 0.0, fpal_i := 0, cell_a := 0, cell_b := 1) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.105, 0.078, 0.055) * r.randf_range(0.86, 1.08)
	var center := Vector3(0, cy, 0)
	if detail:
		_trunk_branches(trunk, r, center, rx, ry, trunk_h, trunk_r, nc, bark)
	else:
		var top := Vector3(r.randf_range(-0.2, 0.2), trunk_h, r.randf_range(-0.2, 0.2))
		_cyl(trunk, Vector3.ZERO, Vector3(0, 0.3, 0), trunk_r * 1.3, trunk_r, 4, bark * 0.92)
		_cyl(trunk, Vector3(0, 0.3, 0), top, trunk_r, trunk_r * 0.62, 4, bark)
		for i in 2:
			var th2 := TAU * i / 2.0 + r.randf_range(-0.5, 0.5)
			var dir := Vector3(cos(th2) * rx * 0.55, cy + r.randf_range(-0.2, 0.4), sin(th2) * rx * 0.55)
			_cyl(trunk, top, dir, trunk_r * 0.5, trunk_r * 0.16, 3, bark * 0.95)
	_blob(leaves, r, center, rx, ry, nc, cpr, cs, GREENS[pal_i], cell_a, cell_b, flower_cell, flower_prob, FLOWERS[fpal_i] if fpal_i < FLOWERS.size() else [])
	return {"mesh": _finish(trunk, leaves), "h": cy + ry * 0.86 + cs * 1.5}


func _make_banyan(seed_v: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rx := 6.2
	var ry := 2.9
	var cy := 8.4
	var bark := Color(0.105, 0.082, 0.062) * r.randf_range(0.9, 1.05)
	var center := Vector3(0, cy, 0)
	_trunk_branches(trunk, r, center, rx, ry, 5.4, 0.66, 8, bark, 0.42)
	# prop roots / hanging pillar roots
	for i in 5:
		var a := TAU * i / 5.0 + r.randf_range(-0.3, 0.3)
		var rr := r.randf_range(2.2, 4.4)
		var p := Vector3(cos(a) * rr, 0.0, sin(a) * rr)
		_cyl(trunk, p, p + Vector3(cos(a) * 0.35 + r.randf_range(-0.2, 0.2), cy - 0.8 + r.randf_range(-0.5, 0.5), sin(a) * 0.35), 0.15, 0.09, 5, bark * 0.94)
	_blob(leaves, r, center, rx, ry, 10, 5, 0.96, GREENS[3], 0, 1)
	return {"mesh": _finish(trunk, leaves), "h": cy + ry * 0.86 + 1.45}


func _make_palm(seed_v: int, n_fronds: int, height: float, lean: float, dead: int, trunk_r: float) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.175, 0.135, 0.095)
	var nseg := 9 if n_fronds > 14 else 5
	var pts: Array[Vector3] = []
	for i in nseg + 1:
		var t := float(i) / nseg
		pts.append(Vector3(lean * t * t + 0.42 * sin(t * PI) * lean, height * t, 0.20 * t * t))
	for i in nseg:
		var t0 := float(i) / nseg
		var r0 := trunk_r * (1.0 - 0.34 * t0) * (1.04 if i % 2 == 0 else 0.94)
		var r1 := trunk_r * (1.0 - 0.34 * (t0 + 1.0 / nseg)) * (0.94 if i % 2 == 0 else 1.04)
		_cyl(trunk, pts[i], pts[i + 1], r0, r1, 6, bark * r.randf_range(0.84, 1.10))
	var top: Vector3 = pts[nseg]
	_cyl(trunk, top - Vector3(0, 0.3, 0), top + Vector3(0, 0.28, 0), trunk_r * 0.92, trunk_r * 0.52, 6, bark * 0.78)
	for i in n_fronds:
		var ang := TAU * i / n_fronds + r.randf_range(-0.24, 0.24)
		var radial := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-sin(ang), 0, cos(ang))
		var L := r.randf_range(3.3, 4.4) * (height / 8.4)
		var droop := r.randf_range(0.30, 0.85)
		var col := Color(0.042, 0.105, 0.030).lerp(Color(0.105, 0.195, 0.050), r.randf_range(0.15, 0.85))
		var nrm := (radial + Vector3.UP * 0.6).normalized()
		# inner arching frond half
		var c1 := top + radial * (L * 0.30) + Vector3(0, L * 0.20, 0)
		var up1 := (radial * r.randf_range(0.30, 0.62) + Vector3.UP * 0.92).normalized()
		_card(leaves, c1, perp, up1, L * 0.54, L * 0.80, 4, 0.52, col * 0.88, nrm)
		# outer drooping frond half
		var c2 := top + radial * (L * 0.80) + Vector3(0, L * (0.12 - droop * 0.26), 0)
		var up2 := radial * r.randf_range(0.35, 0.80) + Vector3.UP * (0.62 - droop * 0.62)
		if up2.length_squared() < 0.02:
			up2 = Vector3.UP
		_card(leaves, c2, perp, up2, L * 0.48, L * 0.86, 4, 0.92, col, nrm)
	# shrivelled hanging fronds under the crown
	for i in dead:
		var ang2 := TAU * i / maxf(float(dead), 1.0) + 0.7 + r.randf_range(-0.3, 0.3)
		var radial2 := Vector3(cos(ang2), 0, sin(ang2))
		var perp2 := Vector3(-sin(ang2), 0, cos(ang2))
		var c3 := top + radial2 * 0.55 + Vector3(0, -0.9, 0)
		var up3 := (radial2 * 0.30 + Vector3.DOWN * 0.95).normalized()
		_card(leaves, c3, perp2, up3, 0.78, 2.2, 4, 0.30, Color(0.18, 0.125, 0.045), radial2)
	return {"mesh": _finish(trunk, leaves), "h": height + 1.3}


func _make_fanpalm(seed_v: int, n_fronds: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.16, 0.125, 0.09)
	var h1 := 2.9 if n_fronds > 9 else 2.2
	var h2 := 1.15 if n_fronds > 9 else 0.9
	_cyl(trunk, Vector3.ZERO, Vector3(0, 0.4, 0), 0.40, 0.33, 7, bark * 0.9)
	_cyl(trunk, Vector3(0, 0.4, 0), Vector3(0.04, h1, 0.02), 0.33, 0.27, 7, bark)
	_cyl(trunk, Vector3(0.04, h1, 0.02), Vector3(0.08, h1 + h2, 0.03), 0.27, 0.22, 7, bark * 0.88)
	var top := Vector3(0.08, h1 + h2, 0.03)
	for i in n_fronds:
		var ang := TAU * i / n_fronds * 2.399 + r.randf_range(-0.2, 0.2) + i * 0.7
		var radial := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-sin(ang), 0, cos(ang))
		var tilt := r.randf_range(0.30, 0.92)
		var up := (radial * sin(tilt) + Vector3.UP * cos(tilt)).normalized()
		var sz := r.randf_range(1.9, 2.5) * (1.0 if n_fronds > 9 else 1.15)
		var c := top + radial * (0.35 + 0.5 * sin(tilt)) + up * (sz * 0.36)
		var col := Color(0.040, 0.105, 0.032).lerp(Color(0.105, 0.195, 0.052), r.randf_range(0.2, 0.85))
		_card(leaves, c, perp, up, sz * 1.08, sz, 5, 0.72, col, (radial + Vector3.UP * 0.5).normalized())
	for i in 3:
		var ang2 := TAU * i / 3.0 + 0.5
		var radial2 := Vector3(cos(ang2), 0, sin(ang2))
		var perp2 := Vector3(-sin(ang2), 0, cos(ang2))
		_card(leaves, top + radial2 * 0.5 + Vector3(0, -0.55, 0), perp2, (radial2 * 0.3 + Vector3.DOWN).normalized(), 1.5, 1.7, 5, 0.4, Color(0.19, 0.135, 0.05), radial2)
	return {"mesh": _finish(trunk, leaves), "h": h1 + h2 + 1.7}


func _make_cypress(seed_v: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(0.09, 0.07, 0.055)
	_cyl(trunk, Vector3.ZERO, Vector3(0, 8.0, 0), 0.20, 0.05, 5, bark)
	for i in 9:
		var t := float(i) / 8.0
		var y := 2.1 + t * 5.6
		var rad := lerpf(1.25, 0.42, t)
		var ang := i * 1.9
		var radial := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-sin(ang), 0, cos(ang))
		var col := Color(0.022, 0.066, 0.026).lerp(Color(0.062, 0.135, 0.040), clampf(t + r.randf_range(-0.15, 0.15), 0.0, 1.0))
		_card(leaves, radial * rad * 0.5 + Vector3(0, y, 0), perp, Vector3.UP, 1.75 * (1.0 - 0.35 * t), 2.25, 6, 0.25 + 0.5 * t, col, radial)
		_card(leaves, -radial * rad * 0.35 + Vector3(0, y - 0.3, 0), perp.cross(Vector3.UP).normalized(), Vector3.UP, 1.5 * (1.0 - 0.35 * t), 2.1, 6, 0.25 + 0.5 * t, col * 0.92, -radial)
	return {"mesh": _finish(trunk, leaves), "h": 8.4}


func _make_banana(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var trunk := SurfaceTool.new(); trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new(); leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem := Color(0.19, 0.24, 0.085)
	var bark := Color(0.085, 0.06, 0.04)
	# main pseudostem + two suckers
	_cyl(trunk, Vector3.ZERO, Vector3(0.02, 1.85, 0.0), 0.15, 0.10, 6, stem)
	_cyl(trunk, Vector3.ZERO, Vector3(0.02, 0.35, 0.0), 0.19, 0.15, 6, bark.lerp(stem, 0.5))
	for i in 9:
		var ang := TAU * i / 9.0 + r.randf_range(-0.25, 0.25)
		var radial := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-sin(ang), 0, cos(ang))
		var tilt := r.randf_range(0.28, 0.85)
		var up := (radial * tilt + Vector3.UP * (1.05 - tilt * 0.30)).normalized()
		var col := Color(0.050, 0.130, 0.038).lerp(Color(0.115, 0.215, 0.055), r.randf_range(0.1, 0.9))
		var c := Vector3(0.02, 1.85, 0.0) + radial * 0.55 + up * 0.85
		_card(leaves, c, perp, up, 1.35, 2.7, 7, 0.82, col, (radial + Vector3.UP * 0.4).normalized())
	# a couple of wide low leaves + sucker
	_card(leaves, Vector3(0.02, 2.25, 0.0) + Vector3(0.4, 0.3, 0.2), Vector3(0.9, 0.2, 0.4).normalized(), Vector3(0.1, 1, 0).normalized(), 1.3, 2.1, 7, 0.55, Color(0.085, 0.18, 0.048), Vector3.UP)
	for k in 2:
		var sa := 1.1 + k * 2.6
		var sp := Vector3(cos(sa) * 0.55, 0.0, sin(sa) * 0.55)
		_cyl(trunk, sp, sp + Vector3(0, 0.95 + k * 0.25, 0), 0.10, 0.075, 5, stem * 0.95)
		for j in 4:
			var ang2 := TAU * j / 4.0 + sa
			var radial2 := Vector3(cos(ang2), 0, sin(ang2))
			var perp2 := Vector3(-sin(ang2), 0, cos(ang2))
			var up2 := (radial2 * 0.6 + Vector3.UP).normalized()
			var c2 := sp + Vector3(0, 0.95 + k * 0.25, 0) + radial2 * 0.25 + up2 * 0.45
			_card(leaves, c2, perp2, up2, 0.72, 1.45, 7, 0.8, Color(0.075, 0.175, 0.048), radial2)
	return _finish(trunk, leaves)


func _make_grass(cell: int, n_vert: int, n_lean: int, ww: float, hh: float, lean: float, sway_v: float, sway_l: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Color(1, 1, 1)
	for i in n_vert:
		var ang := PI * i / maxf(float(n_vert), 1.0) + 0.25
		var right := Vector3(cos(ang), 0, sin(ang))
		_card(st, Vector3(0, hh * 0.46, 0), right, Vector3.UP, ww, hh, cell, sway_v, Color(0.72, 0.74, 0.68), Vector3.ZERO)
	for i in n_lean:
		var ang2 := TAU * i / maxf(float(n_lean), 1.0) + 0.9
		var radial := Vector3(cos(ang2), 0, sin(ang2))
		var perp := Vector3(-sin(ang2), 0, cos(ang2))
		var up := (radial * lean + Vector3.UP).normalized()
		var c := radial * (hh * 0.34 * lean) + Vector3(0, hh * 0.42, 0)
		_card(st, c, perp, up, ww * 0.92, hh * 0.94, cell, sway_l, base, radial)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	m.surface_set_material(0, leaf_mat)
	return m


func _make_bush(seed_v: int, flower := false) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := 1.25
	var radius := 0.78
	var n := 7 if flower else 6
	for i in n:
		var ang := TAU * i / float(n) * 1.0 + r.randf_range(-0.25, 0.25) + 0.3
		var radial := Vector3(cos(ang), 0, sin(ang))
		var perp := Vector3(-sin(ang), 0, cos(ang))
		var tilt := r.randf_range(0.15, 0.75)
		var up := (radial * tilt + Vector3.UP).normalized()
		var c := radial * radius * r.randf_range(0.10, 0.42) + Vector3(0, h * r.randf_range(0.40, 0.62), 0)
		var sz := h * r.randf_range(0.95, 1.22)
		var celli := 11
		var col := Color(0.040, 0.100, 0.032).lerp(Color(0.098, 0.185, 0.048), r.randf_range(0.1, 0.9))
		if flower and i < 3:
			celli = 10
			col = Color(0.42, 0.16, 0.05).lerp(Color(0.72, 0.42, 0.10), r.randf_range(0.2, 0.9))
		_card(st, c, perp, up, sz * 1.18, sz, celli, 0.36, col, (radial + Vector3.UP * 0.65).normalized())
		# small crown card facing up so top-down views stay leafy
		if i < 3:
			_card(st, Vector3(r.randf_range(-0.25, 0.25), h * 0.66, r.randf_range(-0.25, 0.25)), Vector3(cos(ang + 1.2), 0.15, sin(ang + 1.2)).normalized(), Vector3(-sin(ang + 1.2) * 0.5, 1, cos(ang + 1.2) * 0.5).normalized(), sz * 0.95, sz * 0.85, 11, 0.5, col * 1.02, Vector3.UP)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	m.surface_set_material(0, leaf_mat)
	return m


func _make_hedge(seed_v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = seed_v
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var x := -1.9 + i * 1.9 + r.randf_range(-0.2, 0.2)
		var c := Vector3(x, 0.62, 0)
		var col := Color(0.036, 0.088, 0.028).lerp(Color(0.085, 0.165, 0.042), r.randf_range(0.2, 0.9))
		for k in 2:
			var ang := r.randf_range(-0.5, 0.5) + PI * k
			_card(st, c + Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.25, 0.25)), Vector3(cos(ang), 0, sin(ang)), Vector3(r.randf_range(-0.25, 0.25), 1, r.randf_range(-0.25, 0.25)).normalized(), 2.5, 1.45, 11, 0.22, col, Vector3.UP)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	m.surface_set_material(0, leaf_mat)
	return m


func _build_meshes() -> void:
	_proc_detail["jacaranda"] = _make_blob_tree(1201, 4.8, 2.55, 7.5, 8, 4, 1.0, 1, true, 5.2, 0.36, 2, 0.46, 0)
	_proc_detail["rain"] = _make_blob_tree(1302, 5.3, 2.75, 7.9, 9, 4, 1.0, 3, true, 5.0, 0.44)
	_proc_detail["banyan"] = _make_banyan(1403)
	_proc_detail["palm"] = _make_palm(1504, 21, 8.5, 1.05, 4, 0.25)
	_proc_detail["fanpalm"] = _make_fanpalm(1605, 15)
	# far LOD proxies (baked at PROXY_H heights)
	proxies["broad"] = _make_blob_tree(2101, 4.2, 2.55, 6.25, 4, 3, 1.30, 1, false, 4.5, 0.32)["mesh"]
	proxies["gulmohar"] = _make_blob_tree(2202, 4.2, 2.25, 6.0, 4, 3, 1.30, 1, false, 4.3, 0.30, 3, 0.42, 1)["mesh"]
	proxies["acacia"] = _make_blob_tree(2303, 4.5, 1.35, 6.35, 5, 2, 1.32, 0, false, 4.6, 0.30, -1, 0.0, 0, 0, 1)["mesh"]
	proxies["jacaranda"] = _make_blob_tree(2404, 4.7, 2.5, 7.7, 4, 3, 1.30, 1, false, 5.1, 0.34, 2, 0.52, 0)["mesh"]
	proxies["palm"] = _make_palm(2505, 12, 8.3, 1.0, 2, 0.27)["mesh"]
	proxies["fanpalm"] = _make_fanpalm(2606, 9)["mesh"]
	proxies["cypress"] = _make_cypress(2707)["mesh"]
	bush_proxy = _make_bush(2808, false)
	flower_bush = _make_bush(2809, true)
	hedge_mesh = _make_hedge(2810)
	tuft_mesh = _make_grass(8, 2, 3, 0.60, 0.74, 0.42, 0.58, 0.78)
	crop_mesh = _make_grass(9, 2, 2, 0.52, 0.92, 0.20, 0.62, 0.82)
	banana_mesh = _make_banana(2909)


# --------------------------------------------------------------- trees -----

func _place_trees() -> void:
	for rec in w.tree_recs:
		var kind: String = rec.k
		var info: Array = DETAIL.get(kind, DETAIL["neem"])
		if not _fit_cache.has(kind):
			var src: String = info[0]
			if src.begins_with("proc:"):
				var pkey := src.substr(5)
				var pd: Dictionary = _proc_detail.get(pkey, {})
				if pd.is_empty():
					push_warning("greenery: missing proc mesh for " + kind)
					_fit_cache[kind] = null
				else:
					var k: float = float(info[1]) / maxf(float(pd["h"]), 0.1)
					_fit_cache[kind] = {"mesh": pd["mesh"], "fit": Transform3D(Basis.from_scale(Vector3(k, k, k)), Vector3.ZERO), "range": float(info[2]), "proc": true}
			else:
				var mesh: Mesh = Assets.glb_mesh(src)
				if mesh == null:
					push_warning("greenery: missing mesh for " + kind)
					_fit_cache[kind] = null
				else:
					_fit_cache[kind] = {"mesh": mesh, "fit": Assets.fit_height(mesh, float(info[1])), "range": float(info[2]), "proc": false}
		var cached = _fit_cache[kind]
		if cached == null:
			continue
		var x: float = rec.x
		var z: float = rec.z
		var y: float = rec.y
		var s: float = rec.s
		var rot: float = rec.r
		# Match silhouettes across detail levels, varying crown width independently of height.
		var spread := 1.0 + 0.14 * sin(x * 0.37 + z)
		var basis := Basis(Vector3.UP, rot).scaled(Vector3(s * spread, s, s * spread))
		var dcell := Vector2i(floori(x / DETAIL_CELL), floori(z / DETAIL_CELL))
		if not _detail_cells.has(dcell):
			_detail_cells[dcell] = {}
		var dcell_d: Dictionary = _detail_cells[dcell]
		if not dcell_d.has(kind):
			dcell_d[kind] = [[], []]
		var is_proc: bool = cached["proc"]
		dcell_d[kind][0].append(Transform3D(basis, Vector3(x, y - 0.05, z)) * cached.fit)
		if is_proc:
			var dv := rng.randf_range(0.86, 1.10)
			dcell_d[kind][1].append(Color(dv * rng.randf_range(0.96, 1.02), dv, dv * rng.randf_range(0.92, 1.0)))
		# far proxy instance (shown only beyond the detail mesh's visible range)
		var pk: String = PROXY.get(kind, "broad")
		var fcell := dcell
		if not _far_cells.has(fcell):
			_far_cells[fcell] = {}
		var fcell_d: Dictionary = _far_cells[fcell]
		if not fcell_d.has(kind):
			fcell_d[kind] = [[], []]
		var fs: float = float(w.TREE_KINDS[kind].h) / float(PROXY_H[pk]) * s
		var fx := x
		var fz := z
		fcell_d[kind][0].append(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(fs * spread, fs, fs * spread)), Vector3(fx, y - 0.05, fz)))
		var v := rng.randf_range(0.84, 1.12)
		var tint: Color = TINT.get(kind, Color(1, 1, 1))
		fcell_d[kind][1].append(Color(tint.r * v, tint.g * v, tint.b * v))
	# commit detail multimeshes
	for ck in _detail_cells:
		var d: Dictionary = _detail_cells[ck]
		for kind in d:
			var cached2: Dictionary = _fit_cache[kind]
			var cols: Array = d[kind][1]
			# Both meshes use the same bounds, range and hysteresis. Previously a
			# broadleaf could vanish at 140 m and stay missing until 183 m.
			var limit: float = cached2["range"]
			var near_tree := Assets.multimesh(w, cached2["mesh"], d[kind][0], null, limit, 6.0, true, cols, "tree_%s_%d_%d" % [kind, ck.x, ck.y], 0.0, false, 0.58)
			var proxy: Array = _far_cells[ck][kind]
			var mesh2: Mesh = proxies[PROXY.get(kind, "broad")]
			var far_tree := Assets.multimesh(w, mesh2, proxy[0], null, 510.0, 40.0, false, proxy[1], "treefar_%s_%d_%d" % [kind, ck.x, ck.y], limit, false, 0.8)
			far_tree.visibility_range_begin_margin = 6.0
			var bounds := near_tree.get_aabb().merge(far_tree.get_aabb())
			near_tree.custom_aabb = bounds
			far_tree.custom_aabb = bounds
	_detail_cells.clear()
	_far_cells.clear()


## Wild far-only scatter: forest groves on the plains, wooded hill flanks and treelines
## along the rural roads. Instanced far-proxy meshes only (no colliders, low cost).
func _place_wild() -> void:
	var cells := {}   # Vector3i(cellx, cellz, species_idx) -> [[xf], [col]]
	var species := ["broad", "acacia", "palm"]
	var far_range := 980.0
	var added := 0
	var r2 := RandomNumberGenerator.new()
	r2.seed = 66123
	# 1) groves / scattered dry woodland across the plains
	for gz in range(-46, 47):
		for gx in range(-46, 47):
			var x := gx * 21.0 + r2.randf_range(-8.0, 8.0)
			var z := gz * 21.0 + r2.randf_range(-8.0, 8.0)
			var m := maxf(absf(x), absf(z))
			if m < 288.0 or m > 975.0:
				continue
			var grove := sin(x * 0.0105 + 1.3) * cos(z * 0.0092 - 0.4) + 0.55 * sin(x * 0.024 + z * 0.019 + 0.6)
			var edge_boost := smoothstep(288.0, 340.0, m) * 0.5
			if grove + edge_boost < 0.34:
				continue
			if w.road_dist(x, z) < 9.5 or w._in_paved(x, z) or w.water_depth(x, z) > 0.0:
				continue
			if _in_paddy(x, z, 3.0) or _in_boxes(x, z, 5.0):
				continue
			var kind_i := 0
			var rk := r2.randf()
			if rk < 0.36:
				kind_i = 1
			elif rk < 0.50 and z > 240.0 and x < 120.0:
				kind_i = 2
			var y: float = w.height(x, z)
			_add_wild(cells, species[kind_i], x, y - 0.15, z, r2.randf() * TAU, r2.randf_range(0.78, 1.32))
			added += 1
	# 2) wooded hillsides (the six HILLS, skipping the viewpoint top and road corridors)
	for hl in GameWorld.HILLS:
		var hx: float = hl[0]
		var hz: float = hl[1]
		var hr: float = hl[2]
		var cnt := int(hr * 0.62)
		for i in cnt:
			var a := r2.randf() * TAU
			var rr := hr * sqrt(r2.randf()) * 0.92
			var x2 := hx + cos(a) * rr
			var z2 := hz + sin(a) * rr
			if Vector2(x2 - GameWorld.VIEW_C.x, z2 - GameWorld.VIEW_C.y).length() < 74.0:
				continue
			if w.road_dist(x2, z2) < 8.5 or w.water_depth(x2, z2) > 0.0:
				continue
			var nrm: Vector3 = w.normal_at(x2, z2)
			if nrm.y < 0.52 and r2.randf() < 0.6:
				continue
			var kind_j := 0
			var rj := r2.randf()
			if rj < 0.42:
				kind_j = 1
			elif rj < 0.55:
				kind_j = 2
			_add_wild(cells, species[kind_j], x2, w.height(x2, z2) - 0.2, z2, r2.randf() * TAU, r2.randf_range(0.72, 1.18))
			added += 1
	# 3) far treelines / copses flanking the rural roads (beyond the avenue trees)
	for pl in w.polylines:
		if int(pl.cls) == GameWorld.ROAD_CITY:
			continue
		var pts: PackedVector2Array = pl.pts
		var n := pts.size()
		var hw: float = float(pl.w) * 0.5
		for i in range(0, n - 1, 2):
			var p := pts[i]
			if maxf(absf(p.x), absf(p.y)) < 290.0:
				continue
			var tangent := (pts[i + 1] - p).normalized()
			var nrm := Vector2(-tangent.y, tangent.x)
			if r2.randf() > 0.45:
				continue
			var side := -1.0 if r2.randf() < 0.5 else 1.0
			var off := hw + r2.randf_range(11.0, 22.0)
			var q := p + nrm * side * off + tangent * r2.randf_range(-4.0, 4.0)
			if w.road_dist(q.x, q.y) < 9.0 or w.water_depth(q.x, q.y) > 0.0 or w._in_paved(q.x, q.y) or _in_paddy(q.x, q.y, 2.0) or _in_boxes(q.x, q.y, 4.0):
				continue
			var kind_k := 0
			var rkk := r2.randf()
			if rkk < 0.30:
				kind_k = 1
			elif rkk < 0.42:
				kind_k = 2
			_add_wild(cells, species[kind_k], q.x, w.height(q.x, q.y) - 0.15, q.y, r2.randf() * TAU, r2.randf_range(0.85, 1.3))
			added += 1
	# 4) scrub bushes on hill flanks and open plains (cheap far cards, no trunk surface)
	var bush_cells := {}
	for i in 1500:
		var x3 := r2.randf_range(-900.0, 900.0)
		var z3 := r2.randf_range(-900.0, 900.0)
		if maxf(absf(x3), absf(z3)) < 272.0:
			continue
		if w.road_dist(x3, z3) < 7.0 or w.water_depth(x3, z3) > 0.0 or w._in_paved(x3, z3) or _in_paddy(x3, z3, 2.0):
			continue
		var hh: float = w.height(x3, z3)
		var nv := 1.0 - w.normal_at(x3, z3).y
		if r2.randf() > 0.25 + nv * 2.2:
			continue
		var bk := Vector2i(floori(x3 / WILD_CELL), floori(z3 / WILD_CELL))
		if not bush_cells.has(bk):
			bush_cells[bk] = [[], []]
		var bs := r2.randf_range(1.3, 2.6)
		bush_cells[bk][0].append(Transform3D(Basis(Vector3.UP, r2.randf() * TAU).scaled(Vector3(bs, bs * 0.8, bs)), Vector3(x3, hh - 0.1, z3)))
		var bv := r2.randf_range(0.82, 1.12)
		bush_cells[bk][1].append(Color(0.42 * bv, 0.62 * bv, 0.30 * bv))
	for ck in cells:
		var c3: Vector3i = ck
		var mmi := Assets.multimesh(w, proxies[species[c3.z]], cells[ck][0], null, far_range, 60.0, false, cells[ck][1], "wild_%s_%d_%d" % [species[c3.z], c3.x, c3.y], 0.0, false, 0.8)
	for bk in bush_cells:
		Assets.multimesh(w, bush_proxy, bush_cells[bk][0], null, 520.0, 40.0, false, bush_cells[bk][1], "wild_scrub_%d_%d" % [bk.x, bk.y], 0.0, true, 1.5)
	cells.clear()
	bush_cells.clear()


func _add_wild(cells: Dictionary, sp: String, x: float, y: float, z: float, yaw: float, sc: float) -> void:
	var si := 0 if sp == "broad" else (1 if sp == "acacia" else 2)
	var ck := Vector3i(floori(x / WILD_CELL), floori(z / WILD_CELL), si)
	if not cells.has(ck):
		cells[ck] = [[], []]
	var hs := float(PROXY_H[sp])
	var base_h := 8.2 if sp != "palm" else 9.4
	var s := sc * base_h / float(PROXY_H[sp])
	cells[ck][0].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(s, s, s)), Vector3(x, y, z)))
	var v := rng.randf_range(0.80, 1.10)
	var tint: Color
	match sp:
		"acacia":
			tint = Color(0.86, 0.94, 0.80)
		"palm":
			tint = Color(0.94, 1.0, 0.86)
		_:
			tint = Color(0.90, 0.98, 0.86) if rng.randf() < 0.6 else Color(1.0, 0.98, 0.84)
	cells[ck][1].append(Color(tint.r * v, tint.g * v, tint.b * v))


func _in_paddy(x: float, z: float, pad := 0.0) -> bool:
	for f in w.paddy_fields:
		if f.is_empty():
			continue
		if x > float(f.x0) - pad and x < float(f.x1) + pad and z > float(f.z0) - pad and z < float(f.z1) + pad:
			return true
	return false


func _in_boxes(x: float, z: float, pad := 0.0) -> bool:
	for rc in w.boxes:
		if x > rc.position.x - pad and x < rc.end.x + pad and z > rc.position.y - pad and z < rc.end.y + pad:
			return true
	return false


# --------------------------------------------------------------- grass -----

func _add_inst(cells: Dictionary, cs: float, x: float, y: float, z: float, s: float, col: Color, sy := 1.0) -> void:
	var ck := Vector2i(floori(x / cs), floori(z / cs))
	if not cells.has(ck):
		cells[ck] = [[], []]
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * sy, s))
	cells[ck][0].append(Transform3D(b, Vector3(x, y, z)))
	cells[ck][1].append(col)


func _green_var(base: Color, dry_amt := 0.25) -> Color:
	var v := rng.randf_range(0.78, 1.2)
	var dry := rng.randf() * dry_amt
	var r := base.r * v * (1.0 + dry * 0.9)
	var g := base.g * v * (1.0 - dry * 0.25)
	var b := base.b * v * (1.0 - dry * 0.55)
	return Color(r, g, b)


func _place_grass() -> void:
	var cells := {}
	var base := Color(0.075, 0.155, 0.042)
	# roadside grass bands along every rural road (denser, lower, lusher)
	for pl in w.polylines:
		if int(pl.cls) == GameWorld.ROAD_CITY:
			continue
		var pts: PackedVector2Array = pl.pts
		var hw: float = float(pl.w) * 0.5
		var n := pts.size()
		for i in range(0, n, 2):
			var p := pts[i]
			if maxf(absf(p.x), absf(p.y)) < 266.0:
				continue
			var prev := pts[(i + n - 1) % n]
			var nxt := pts[(i + 1) % n]
			var tangent := (nxt - prev).normalized()
			if tangent.length_squared() < 0.01:
				continue
			var nrm := Vector2(-tangent.y, tangent.x)
			for side in [-1.0, 1.0]:
				for k in 3:
					var off := hw + rng.randf_range(0.55, 6.0)
					var q: Vector2 = p + nrm * float(side) * off - tangent * rng.randf_range(0.0, 4.0)
					if w.water_depth(q.x, q.y) > 0.0 or w.surface_at(q.x, q.y) > 0.5:
						continue
					var h := w.height(q.x, q.y)
					_add_inst(cells, 80.0, q.x, h - 0.04, q.y, rng.randf_range(0.62, 1.25), _green_var(base, 0.35) * rng.randf_range(0.85, 1.15), rng.randf_range(0.85, 1.3))
	# village green belt: lots of tufts around huts, lanes and fallow edges
	var C := GameWorld.VILLAGE_C
	for i in 2600:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(16.0, 122.0)
		var x := C.x + cos(a) * rr
		var z := C.y + sin(a) * rr
		if w.road_dist(x, z) < 1.6 or w.water_depth(x, z) > 0.0 or w._in_paved(x, z) or _in_paddy(x, z, 0.4) or _in_boxes(x, z, 0.3):
			continue
		var h2: float = w.height(x, z)
		_add_inst(cells, 80.0, x, h2 - 0.04, z, rng.randf_range(0.6, 1.15), _green_var(base, 0.3) * rng.randf_range(0.85, 1.15), rng.randf_range(0.85, 1.3))
	# lake shore reeds / grass ring
	for i in 1400:
		var a2 := rng.randf() * TAU
		var rr2 := GameWorld.LAKE_R + rng.randf_range(3.0, 34.0)
		var x2 := GameWorld.LAKE_C.x + cos(a2) * rr2
		var z2 := GameWorld.LAKE_C.y + sin(a2) * rr2
		var wd := w.water_depth(x2, z2)
		if wd > 0.35 or w.road_dist(x2, z2) < 1.5 or w._in_paved(x2, z2) or _in_boxes(x2, z2, 0.5):
			continue
		if fposmod(a2, TAU) > 4.95 and fposmod(a2, TAU) < 6.25 and rr2 < GameWorld.LAKE_R + 22.0:
			continue
		var h3: float = maxf(0.02, w.height(x2, z2))
		_add_inst(cells, 80.0, x2, h3 - 0.03, z2, rng.randf_range(0.7, 1.4), _green_var(Color(0.07, 0.15, 0.045), 0.4), rng.randf_range(1.0, 1.5))
	# city parks
	for key in w.park_blocks:
		var cx := -200.0 + 80.0 * int(key.x)
		var cz := -200.0 + 80.0 * int(key.y)
		for i in 420:
			var lx := rng.randf_range(-28.5, 28.5)
			var lz := rng.randf_range(-28.5, 28.5)
			if absf(lx) < 2.2 or absf(lz) < 2.2 or Vector2(lx, lz).length() < 11.6:
				continue
			_add_inst(cells, 80.0, cx + lx, 0.2, cz + lz, rng.randf_range(0.5, 0.95), _green_var(Color(0.07, 0.15, 0.04), 0.2), rng.randf_range(0.8, 1.1))
	# countryside scatter
	var spots := 0
	var tries := 0
	while spots < 2200 and tries < 9000:
		tries += 1
		var x4 := rng.randf_range(-860.0, 860.0)
		var z4 := rng.randf_range(-860.0, 860.0)
		var m4 := maxf(absf(x4), absf(z4))
		if m4 < 252.0:
			if not _in_park(x4, z4):
				continue
		if w.road_dist(x4, z4) < 1.4 or w.water_depth(x4, z4) > 0.0 or w._in_paved(x4, z4) or _in_paddy(x4, z4, 0.5) or _in_boxes(x4, z4, 0.4):
			continue
		if w.normal_at(x4, z4).y < 0.86:
			continue
		_add_inst(cells, 80.0, x4, w.height(x4, z4) - 0.04, z4, rng.randf_range(0.6, 1.15), _green_var(base, 0.35) * rng.randf_range(0.85, 1.15), rng.randf_range(0.85, 1.3))
		spots += 1
	for ck in cells:
		var mmi := Assets.multimesh(w, tuft_mesh, cells[ck][0], grass_mat, 128.0, 16.0, false, cells[ck][1], "grass_%d_%d" % [ck.x, ck.y], 0.0, false, 0.8)
		mmi.lod_bias = 1.6


func _in_park(x: float, z: float) -> bool:
	for key in w.park_blocks:
		var cx := -200.0 + 80.0 * int(key.x)
		var cz := -200.0 + 80.0 * int(key.y)
		if absf(x - cx) < 29.0 and absf(z - cz) < 29.0:
			return true
	return false


# --------------------------------------------------------------- paddy -----

func _place_paddy() -> void:
	if w.paddy_fields.is_empty():
		return
	var cells := {}
	var tints := [Color(0.075, 0.165, 0.038), Color(0.115, 0.175, 0.040), Color(0.060, 0.145, 0.042), Color(0.155, 0.165, 0.045)]
	for f in w.paddy_fields:
		if f.is_empty():
			continue
		var x0: float = f.x0
		var z0: float = f.z0
		var x1: float = f.x1
		var z1: float = f.z1
		var fy: float = f.y
		var kind: int = f.kind
		var base: Color = tints[posmod(kind, tints.size())]
		var step := (0.86 if kind % 2 == 0 else 0.96)
		var nz := int((z1 - z0) / step)
		var nx := int((x1 - x0) / step)
		for iz in nz:
			var z := z0 + (iz + 0.5) * step
			for ix in nx:
				var x := x0 + (ix + 0.5) * step + (step * 0.5 if iz % 2 == 0 else 0.0)
				if x > x1 - 0.25 or z > z1 - 0.25:
					continue
				var s := rng.randf_range(0.85, 1.2)
				var hgt := float(f.get("h", 1.0))
				var v := rng.randf_range(0.82, 1.16)
				_add_inst(cells, 100.0, x, fy, z, s, Color(base.r * v, base.g * v, base.b * v), hgt)
	for ck in cells:
		Assets.multimesh(w, crop_mesh, cells[ck][0], grass_mat, 320.0, 26.0, false, cells[ck][1], "paddy_%d_%d" % [ck.x, ck.y], 0.0, true, 1.2)


func _place_bushes() -> void:
	if w.shrub_spots.is_empty():
		return
	var cells := {}
	var fcells := {}
	for sp in w.shrub_spots:
		var p: Vector3 = sp[0]
		var s: float = sp[1]
		var ck := Vector2i(floori(p.x / 100.0), floori(p.z / 100.0))
		var flowering := rng.randf() < 0.30
		if flowering:
			if not fcells.has(ck):
				fcells[ck] = [[], []]
			fcells[ck][0].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.2), s)), p))
			var fv := rng.randf_range(0.85, 1.12)
			var fc: Color = [Color(1.0, 0.95, 0.9), Color(1.0, 0.85, 0.55), Color(0.95, 0.55, 0.75)][rng.randi() % 3]
			fcells[ck][1].append(Color(fc.r * fv, fc.g * fv, fc.b * fv))
		else:
			if not cells.has(ck):
				cells[ck] = [[], []]
			cells[ck][0].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.12, s * rng.randf_range(0.82, 1.1), s * 1.12)), p))
			var v := rng.randf_range(0.82, 1.12)
			cells[ck][1].append(Color(0.88 * v, 1.0 * v, 0.82 * v))
	for ck in cells:
		var mmi := Assets.multimesh(w, bush_proxy, cells[ck][0], null, 200.0, 20.0, false, cells[ck][1], "bush_%d_%d" % [ck.x, ck.y], 0.0, true, 1.3)
	for ck in fcells:
		var mmi2 := Assets.multimesh(w, flower_bush, fcells[ck][0], null, 200.0, 20.0, false, fcells[ck][1], "bushf_%d_%d" % [ck.x, ck.y], 0.0, true, 1.3)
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
		var bv := rng.randf_range(0.84, 1.08)
		cells[ck][1].append(Color(bv * rng.randf_range(0.95, 1.03), bv, bv * rng.randf_range(0.88, 0.98)))
	for ck in cells:
		Assets.multimesh(w, banana_mesh, cells[ck][0], null, 235.0, 22.0, true, cells[ck][1], "banana_%d_%d" % [ck.x, ck.y], 0.0, true, 1.1)
	w.banana_spots.clear()
