extends Node3D
## City street dressing: footpaths with black-yellow kerbs, road paint (zebra crossings,
## stop lines, yellow boxes), street lamps (pooled lights), concrete utility poles with
## overhead cables, street trees, bus stops, direction boards, hoardings, speed breakers,
## potholes, parked bicycles, food carts, bins, traffic signals and pedestrian frontages.
## Frontage frame: origin on road centreline, +X into block, +Z along frontage.

const Assets = preload("res://scripts/world_assets.gd")
const SHOPS := ["Udupi Tiffins", "Hotel Annapurna", "Sri Krishna Bakery", "Metro Medicals", "Nandini Milk Booth", "Chai Corner", "Kaveri Silks", "Fresh Mandi", "Ravi Mobiles", "Bengaluru Bakery", "India Post"]
const PAINT := ["b43324", "007863", "1764a1", "253248", "ce5023", "932654", "488328", "293e83", "a65329", "cf2922"]
const KERB_YELLOW := "f0bd1e"
const KERB_BLACK := "1a1b1d"
const PROP_RANGE := {"bus_stop": 340.0, "bicycle": 130.0, "litter_bin": 130.0, "food_cart": 240.0, "traffic_signal": 360.0, "dumpster": 150.0, "wheelie_bin": 140.0, "fire_hydrant": 120.0, "street_bollard": 130.0, "bike_rack": 150.0, "vending_machine": 150.0}

var world: GameWorld
var rng := RandomNumberGenerator.new()
var _gch: RefCounted
var _dch: RefCounted
var _sch: RefCounted
var _props := {}
var _lamp_steel: Array = []
var _lamp_heads: Array = []
var _lamp_mesh: ArrayMesh
var _head_mesh: ArrayMesh
var _tree_pit_count := 0


func _c(h: String) -> Color:
	return Color(h).srgb_to_linear()


func _make_lamp_meshes() -> void:
	# steel pole + arm (unit: metres, arm towards -X)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steel := Color(0.2, 0.22, 0.23)
	var sides := 8
	var h := 7.3
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var rb := 0.15
		var rt := 0.085
		var b0 := Vector3(cos(a0) * rb, 0, sin(a0) * rb)
		var b1 := Vector3(cos(a1) * rb, 0, sin(a1) * rb)
		var t0 := Vector3(cos(a0) * rt, h, sin(a0) * rt)
		var t1 := Vector3(cos(a1) * rt, h, sin(a1) * rt)
		var n0 := Vector3(cos(a0), 0.08, sin(a0)).normalized()
		var n1 := Vector3(cos(a1), 0.08, sin(a1)).normalized()
		_add_quad_n(st, t0, t1, b1, b0, n0, n1, steel)
	# base collar
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var b0 := Vector3(cos(a0) * 0.24, 0, sin(a0) * 0.24)
		var b1 := Vector3(cos(a1) * 0.24, 0, sin(a1) * 0.24)
		var t0 := Vector3(cos(a0) * 0.2, 0.55, sin(a0) * 0.2)
		var t1 := Vector3(cos(a1) * 0.2, 0.55, sin(a1) * 0.2)
		var n0 := Vector3(cos(a0), 0.1, sin(a0)).normalized()
		var n1 := Vector3(cos(a1), 0.1, sin(a1)).normalized()
		_add_quad_n(st, t0, t1, b1, b0, n0, n1, steel * 0.85)
	# arm: sloped box from (0, 7.1) to (-1.85, 7.42)
	var p0 := Vector3(-0.05, 7.1, 0.0)
	var p1 := Vector3(-1.85, 7.42, 0.0)
	var dir := (p1 - p0).normalized()
	var side := Vector3(0, 0, 0.05)
	var up := Vector3(-dir.y, dir.x, 0.0).normalized() * 0.05
	_add_box_line(st, p0, p1, side, up, steel)
	_lamp_mesh = st.commit()
	# lamp head mesh (lamp_mat)
	var hs := SurfaceTool.new()
	hs.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box_simple(hs, Vector3(-2.05, 7.36, 0.0), Vector3(0.72, 0.12, 0.3), Color.WHITE)
	hs.set_color(Color.WHITE)
	_head_mesh = hs.commit()


func _add_quad_n(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_normal(na)
	st.add_vertex(a)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_normal(nb)
	st.add_vertex(c)
	st.set_normal(na)
	st.add_vertex(a)
	st.set_normal(nb)
	st.add_vertex(c)
	st.set_normal(na)
	st.add_vertex(d)


func _add_box_line(st: SurfaceTool, p0: Vector3, p1: Vector3, side: Vector3, up: Vector3, col: Color) -> void:
	var c0 := [p0 - side - up, p0 + side - up, p0 + side + up, p0 - side + up]
	var c1 := [p1 - side - up, p1 + side - up, p1 + side + up, p1 - side + up]
	# 4 side quads
	var dirv := (p1 - p0).normalized()
	var n_side := side.normalized()
	var n_up := up.normalized()
	for k in 4:
		var j := (k + 1) % 4
		var n: Vector3 = [n_up, n_side, -n_up, -n_side][k]
		st.set_color(col)
		st.set_normal(n); st.add_vertex(c0[k])
		st.set_normal(n); st.add_vertex(c0[j])
		st.set_normal(n); st.add_vertex(c1[j])
		st.set_normal(n); st.add_vertex(c0[k])
		st.set_normal(n); st.add_vertex(c1[j])
		st.set_normal(n); st.add_vertex(c1[k])


func _add_box_simple(st: SurfaceTool, c: Vector3, sz: Vector3, col: Color) -> void:
	var h := sz * 0.5
	var x0 := c.x - h.x; var x1 := c.x + h.x
	var y0 := c.y - h.y; var y1 := c.y + h.y
	var z0 := c.z - h.z; var z1 := c.z + h.z
	_flat_quad(st, Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(1, 0, 0), col)
	_flat_quad(st, Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3(-1, 0, 0), col)
	_flat_quad(st, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3(0, 1, 0), col)
	_flat_quad(st, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(0, -1, 0), col)
	_flat_quad(st, Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3(0, 0, 1), col)
	_flat_quad(st, Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(0, 0, -1), col)


func _flat_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
	st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)


func build(w: GameWorld) -> void:
	world = w
	rng.seed = 8734
	_gch = w.chunk_ground
	_dch = w.chunk_detail
	_sch = w.chunk_structure
	_make_lamp_meshes()
	# blocks: footpaths, kerbs, street furniture
	for bi in 6:
		for bj in 6:
			var park: bool = Vector2i(bi, bj) in w.park_blocks
			var center := Vector3(-200.0 + 80.0 * bi, 0.0, -200.0 + 80.0 * bj)
			_block_sidewalks(bi, bj, Vector2i(bi, bj) in w.park_blocks)
			for side in 4:
				var yaw := side * PI * 0.5
				var axes := Basis(Vector3.UP, yaw)
				var frame := Transform3D(axes, center - axes.x * 40.0)
				world.pedestrians.populate(frame, park)
				_frontage_furniture(frame, yaw, park, bi, bj, side, center)
	_road_paint()
	_special_junctions()
	_lamp_instances()
	_flush_props()


# ------------------------------------------------------------- footpaths ---

func _top(x0: float, z0: float, x1: float, z1: float, y: float, col: Color, key := "street") -> void:
	_gch.quad(key, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), col, Vector3.UP)


func _block_sidewalks(bi: int, bj: int, park: bool) -> void:
	var bx0: float = GameWorld.LINES[bi]
	var bx1: float = GameWorld.LINES[bi + 1]
	var bz0: float = GameWorld.LINES[bj]
	var bz1: float = GameWorld.LINES[bj + 1]
	var top_y := 0.2
	var pave_col := Color(0.86, 0.84, 0.8) if not park else Color(0.8, 0.8, 0.76)
	var cy := _c(KERB_YELLOW)
	var cb := _c(KERB_BLACK)
	# 4 strips: [x0,z0,x1,z1, kerb side: 0 = kerb at x0 facing -X, 1 = kerb at x1 facing +X, 2 = kerb at z0 facing -Z, 3 = kerb at z1 facing +Z]
	var strips := [
		[bx0 + 6.0, bz0 + 6.0, bx0 + 9.0, bz1 - 6.0, 0, bz0 + 6.0, bz1 - 6.0, bx0 + 6.0],
		[bx1 - 9.0, bz0 + 6.0, bx1 - 6.0, bz1 - 6.0, 1, bz0 + 6.0, bz1 - 6.0, bx1 - 6.0],
		[bx0 + 9.0, bz0 + 6.0, bx1 - 9.0, bz0 + 9.0, 2, bx0 + 9.0, bx1 - 9.0, bz0 + 6.0],
		[bx0 + 9.0, bz1 - 9.0, bx1 - 9.0, bz1 - 6.0, 3, bx0 + 9.0, bx1 - 9.0, bz1 - 6.0],
	]
	for s in strips:
		var x0: float = s[0]; var z0: float = s[1]; var x1: float = s[2]; var z1: float = s[3]
		# strip top (paving)
		if park:
			_top(x0, z0, x1, z1, top_y, _c("b9a48c"), "brick")
		else:
			_top(x0, z0, x1, z1, top_y, pave_col, "street")
		var ks: int = s[4]
		var a: float = s[5]; var b: float = s[6]; var k: float = s[7]
		var seg_len := 1.6
		var n := int(ceil((b - a) / seg_len))
		var sl := (b - a) / n
		for i in n:
			var p0 := a + i * sl
			var p1 := p0 + sl
			var col := cy if i % 2 == 0 else cb
			if ks == 0:
				# kerb face at x = k facing -X, top strip k..k+0.24
				_gch.quad("concrete", Vector3(k, top_y, p0), Vector3(k, top_y, p1), Vector3(k, 0.0, p1), Vector3(k, 0.0, p0), col, Vector3(-1, 0, 0))
				_top(k, p0, k + 0.26, p1, top_y + 0.006, col, "concrete")
			elif ks == 1:
				_gch.quad("concrete", Vector3(k, top_y, p1), Vector3(k, top_y, p0), Vector3(k, 0.0, p0), Vector3(k, 0.0, p1), col, Vector3(1, 0, 0))
				_top(k - 0.26, p0, k, p1, top_y + 0.006, col, "concrete")
			elif ks == 2:
				# kerb at z = k facing -Z, top strip k..k+0.26; p0..p1 runs along X
				_gch.quad("concrete", Vector3(p0, top_y, k), Vector3(p0, 0.0, k), Vector3(p1, 0.0, k), Vector3(p1, top_y, k), col, Vector3(0, 0, -1))
				_top(p0, k, p1, k + 0.26, top_y + 0.006, col, "concrete")
			else:
				_gch.quad("concrete", Vector3(p1, top_y, k), Vector3(p1, 0.0, k), Vector3(p0, 0.0, k), Vector3(p0, top_y, k), col, Vector3(0, 0, 1))
				_top(p0, k - 0.26, p1, k, top_y + 0.006, col, "concrete")


# ------------------------------------------------------------- furniture ---

func _add_prop(type: String, xf: Transform3D) -> void:
	if not _props.has(type):
		_props[type] = []
	_props[type].append(xf)


func _frontage_furniture(frame: Transform3D, yaw: float, park: bool, bi: int, bj: int, side: int, center: Vector3) -> void:
	var blockside := (bi + bj + side) % 2  # 0: lamps on left, 1: lamps on right (local +Z side vs -Z)
	# --- street lamps every ~26 m ---
	var lamp_side := 1.0 if blockside == 0 else -1.0
	for lz in [-25.0, 0.5, 25.0]:
		_place_lamp(frame, yaw, 6.62, lz, -lamp_side, park)
	# --- utility poles + wires along one side (opposite the lamps for a busy asymmetric look) ---
	var pole_side := -lamp_side
	if not park:
		var pz := -28.0
		var prev: Array = []
		while pz <= 28.1:
			var p := Vector3(6.38, 0.2, pz)
			_pole(frame, yaw, p)
			var anchors := [Vector3(6.38, 0.2 + 8.05, pz - 0.75), Vector3(6.38, 0.2 + 8.05, pz + 0.75), Vector3(6.38, 0.2 + 7.45, pz), Vector3(6.38, 0.2 + 6.9, pz)]
			if prev.size() > 0:
				for wconnect in 4:
					var a: Vector3 = frame * prev[wconnect]
					var b: Vector3 = frame * anchors[wconnect]
					_wire(a, b, 0.55 + wconnect * 0.08, _c("26272a"))
			prev = anchors
			pz += 14.0
	# --- trees in pits ---
	if not park:
		for tz in [-22.5, -8.0, 6.5, 20.5]:
			if absf(tz - (lamp_side * 0.5)) < 100.0 and rng.randf() < 0.72:
				var lp := frame * Vector3(8.42, 0.2, tz)
				_tree_pit(lp, yaw)
				var kind := "city"
				if absf(tz) < 1.5:
					kind = "palm"
				world._add_tree_at(lp.x, lp.z, kind, rng.randf_range(0.72, 0.96))
	else:
		# benches and bins near park gates
		for bz in [-4.2, 4.2]:
			_bench(frame, yaw, Vector3(7.6, 0.2, bz))
	# --- direction boards on a few frontages ---
	if not park and rng.randf() < 0.16 and absf(center.x) < 250 and absf(center.z) < 250:
		var idx: int = [6, 7, 5, 4, 2, 3, 29][rng.randi() % 7]
		_direction_board(frame, yaw, Vector3(6.45, 0.2, -17.5 + rng.randf_range(-2.0, 2.0)), idx)
	# --- bus stops ---
	if not park and (bi * 7 + bj * 3 + side) % 11 == 0:
		var bsz := 17.0 if side % 2 == 0 else -17.0
		_add_prop("bus_stop", frame * Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), Vector3(7.15, 0.2, bsz)))
		world.boxes.append(_rect_around(frame, Vector3(7.15, 0.0, bsz), 1.2, 2.2))
		# bus stop board
		_direction_board(frame, yaw, Vector3(6.4, 0.2, bsz + 2.9), 9)
	# --- food carts ---
	if not park and rng.randf() < 0.14:
		var cz := rng.randf_range(-20.0, -4.0)
		_add_prop("food_cart", frame * Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.4, 0.4) + PI * 0.5), Vector3(7.75, 0.2, cz)))
		_add_circle(frame, Vector3(7.75, 0.0, cz), 1.1)
	# --- parked bicycles ---
	if not park and rng.randf() < 0.22:
		var bz2 := rng.randf_range(-26.0, 26.0)
		var cnt := rng.randi_range(2, 4)
		for k in cnt:
			var p := Vector3(7.0, 0.2, bz2 + k * 0.75)
			_add_prop("bicycle", frame * Transform3D(Basis(Vector3.UP, yaw + 0.35 + rng.randf_range(-0.15, 0.15)), p))
		# keep the parked bicycles (and their collider) on the pavement, clear of the carriageway
		_add_rect(frame, Vector3(7.0, 0.0, bz2 + 0.8), 0.56, 1.5 + cnt * 0.4)
	# --- litter bins, hydrants, bollards ---
	if not park and rng.randf() < 0.3:
		_add_prop("litter_bin", frame * Transform3D(Basis(Vector3.UP, yaw + rng.randf() * TAU), Vector3(6.75, 0.2, rng.randf_range(-24.0, 24.0))))
	if (bi + bj + side) % 5 == 0:
		_add_prop("fire_hydrant", frame * Transform3D(Basis(Vector3.UP, yaw), Vector3(6.5, 0.2, 11.0)))
	if rng.randf() < 0.18:
		for k in 3:
			_add_prop("street_bollard", frame * Transform3D(Basis(Vector3.UP, yaw), Vector3(6.45, 0.2, -3.0 + k * 3.0)))
	if rng.randf() < 0.3:
		_add_prop("dumpster", frame * Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), Vector3(8.35, 0.2, rng.randf_range(-26.0, 26.0))))


func _rect_around(frame: Transform3D, local_c: Vector3, lx: float, lz: float) -> Rect2:
	var ps := [Vector3(-lx, 0, -lz), Vector3(lx, 0, -lz), Vector3(lx, 0, lz), Vector3(-lx, 0, lz)]
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for p in ps:
		var wpt: Vector3 = frame * (local_c + p)
		mn = Vector2(minf(mn.x, wpt.x), minf(mn.y, wpt.z))
		mx = Vector2(maxf(mx.x, wpt.x), maxf(mx.y, wpt.z))
	return Rect2(mn.x, mn.y, mx.x - mn.x, mx.y - mn.y)


func _add_rect(frame: Transform3D, local_c: Vector3, lx: float, lz: float) -> void:
	world.boxes.append(_rect_around(frame, local_c, lx, lz))


func _add_circle(frame: Transform3D, local_c: Vector3, r: float) -> void:
	var p: Vector3 = frame * local_c
	world._add_obstacle_circle(p.x, p.z, r)


func _place_lamp(frame: Transform3D, yaw: float, lx: float, lz: float, arm_dir: float, park: bool) -> void:
	# arm_dir: -1 arm points toward local -X (road), +1 arm points +X; for pole on the far side we rotate PI
	var rot := yaw + (0.0 if arm_dir < 0.0 else PI)
	var pos: Vector3 = frame * Vector3(lx, 0.2, lz)
	var xf := Transform3D(Basis(Vector3.UP, rot), pos)
	_lamp_steel.append(xf)
	_lamp_heads.append(xf)
	# light site: where the head ends up
	var hp: Vector3 = xf * Vector3(-2.05, 7.2, 0.0)
	# local z offset for arm when pole is on the other side: rotate handled; but for poles placed along z, the pole sits at lx and arm should reach the road along -X
	world.lamp_sites.append([hp - Vector3(0, 0.35, 0), Color("ffd28a"), 2.4 if park else 2.9, 19.0 if park else 21.0])
	# collision for pole
	world._add_obstacle_circle(pos.x, pos.z, 0.28)


func _pole(frame: Transform3D, yaw: float, p: Vector3) -> void:
	# tapered concrete pole
	_dch.obox("concrete", frame * (p + Vector3(0, 4.2, 0)), Vector3(0.26, 8.4, 0.26), yaw, Color(0.42, 0.42, 0.41))
	_dch.obox("concrete", frame * (p + Vector3(0, 0.35, 0)), Vector3(0.34, 0.7, 0.34), yaw, Color(0.36, 0.36, 0.35))
	# crossarms along local Z
	_dch.obox("tin", frame * (p + Vector3(0, 8.05, 0)), Vector3(0.09, 0.11, 2.1), yaw, Color(0.16, 0.17, 0.18))
	_dch.obox("tin", frame * (p + Vector3(0, 7.45, 0)), Vector3(0.08, 0.09, 1.4), yaw, Color(0.16, 0.17, 0.18))
	for k in 3:
		var iz := (k - 1) * 0.72
		_dch.obox("tin", frame * (p + Vector3(0, 8.18, iz)), Vector3(0.1, 0.16, 0.1), yaw, Color(0.7, 0.66, 0.55))
	# junction box / transformer drum on every 3rd pole
	if rng.randf() < 0.22:
		_dch.obox("tin", frame * (p + Vector3(0, 6.3, 0.32)), Vector3(0.62, 0.85, 0.5), yaw, Color(0.32, 0.35, 0.37))


func _wire(a: Vector3, b: Vector3, sag: float, col: Color) -> void:
	var segs := 3
	var prev := a
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var p := a.lerp(b, t)
		p.y -= sag * 4.0 * t * (1.0 - t)
		_wire_seg(prev, p, col)
		prev = p


func _wire_seg(a: Vector3, b: Vector3, col: Color) -> void:
	var dir := (b - a)
	var length := dir.length()
	if length < 0.01:
		return
	dir /= length
	var mid := (a + b) * 0.5
	# 9 cm ribbons: thin enough to read as cables, wide enough to stay resolved
	# (no sub-pixel dot aliasing) at 1080p without TAA.
	var w := 0.046
	var n := Vector3(-dir.z, 0.0, dir.x).normalized()
	# vertical ribbon, both faces
	_dch.quad("paint", a + Vector3(0, w, 0), b + Vector3(0, w, 0), b - Vector3(0, w, 0), a - Vector3(0, w, 0), col, n)
	_dch.quad("paint", a + Vector3(0, w, 0), b + Vector3(0, w, 0), b - Vector3(0, w, 0), a - Vector3(0, w, 0), col, -n)
	# horizontal ribbon, both faces (reads from above / along the street)
	_dch.quad("paint", a + n * w, b + n * w, b - n * w, a - n * w, col, Vector3.UP)
	_dch.quad("paint", a + n * w, b + n * w, b - n * w, a - n * w, col, Vector3.DOWN)


func _tree_pit(pos: Vector3, yaw: float) -> void:
	# dark soil square with concrete edging in the footpath
	_dch.obox("wall", pos + Vector3(0, 0.012, 0), Vector3(1.15, 0.03, 1.15), yaw, Color(0.1, 0.075, 0.05))
	for k in 4:
		var a := k * PI * 0.5
		var off := Vector3(cos(a), 0, sin(a)) * 0.66
		_dch.obox("concrete", pos + off + Vector3(0, 0.035, 0), Vector3(0.1 if k % 2 == 0 else 1.42, 0.09, 1.42 if k % 2 == 0 else 0.1), yaw, Color(0.55, 0.53, 0.5))


func _bench(frame: Transform3D, yaw: float, p: Vector3) -> void:
	_dch.obox("brick", frame * (p + Vector3(0, 0.55, 0)), Vector3(0.55, 0.1, 1.9), yaw, _c("8a5a32"))
	_dch.obox("brick", frame * (p + Vector3(-0.22, 0.9, 0)), Vector3(0.1, 0.6, 1.9), yaw, _c("8a5a32"))
	for lz in [-0.75, 0.75]:
		_dch.obox("concrete", frame * (p + Vector3(0.0, 0.32, lz)), Vector3(0.5, 0.64, 0.12), yaw, Color(0.4, 0.4, 0.4))


func _direction_board(frame: Transform3D, yaw: float, p: Vector3, idx: int) -> void:
	# two steel posts + board facing the approaching traffic (local -Z direction)
	_dch.obox("tin", frame * (p + Vector3(0, 1.5, -0.75)), Vector3(0.09, 3.0, 0.09), yaw, Color(0.32, 0.34, 0.36))
	_dch.obox("tin", frame * (p + Vector3(0, 1.5, 0.75)), Vector3(0.09, 3.0, 0.09), yaw, Color(0.32, 0.34, 0.36))
	var u := Assets.board_uv(idx)
	var a := frame * (p + Vector3(-1.55, 3.05, 1.7))
	var b := frame * (p + Vector3(1.55, 3.05, 1.7))
	var c := frame * (p + Vector3(1.55, 2.15, 1.7))
	var d := frame * (p + Vector3(-1.55, 2.15, 1.7))
	# face normal = local +Z? board should be readable when driving along +Z from behind (approaching from local -Z)
	# viewer approaching from -Z looks toward +Z: screen right = +X (for yaw=0), so quad left->right = local -X..+X on the -Z side
	a = frame * (p + Vector3(-1.55, 3.05, 0.0))
	b = frame * (p + Vector3(1.55, 3.05, 0.0))
	c = frame * (p + Vector3(1.55, 2.15, 0.0))
	d = frame * (p + Vector3(-1.55, 2.15, 0.0))
	# back of board too
	_dch.obox("wall", frame * (p + Vector3(0, 2.6, 0.04)), Vector3(3.2, 1.0, 0.08), yaw, Color(0.35, 0.38, 0.4))
	_dch.quad_uv("board", a, b, c, d, (frame.basis * Vector3(0, 0, -1)).normalized(), Color(1, 1, 1),
		Vector2(u.position.x, u.position.y), Vector2(u.end.x, u.position.y), Vector2(u.end.x, u.end.y), Vector2(u.position.x, u.end.y))
	# reverse face board for opposite direction traffic
	var a2 := frame * (p + Vector3(-1.55, 3.05, 0.09))
	var b2 := frame * (p + Vector3(1.55, 3.05, 0.09))
	var c2 := frame * (p + Vector3(1.55, 2.15, 0.09))
	var d2 := frame * (p + Vector3(-1.55, 2.15, 0.09))
	_dch.quad_uv("board", b2, a2, d2, c2, (frame.basis * Vector3(0, 0, 1)).normalized(), Color(0.85, 0.85, 0.85),
		Vector2(u.position.x, u.position.y), Vector2(u.end.x, u.position.y), Vector2(u.end.x, u.end.y), Vector2(u.position.x, u.end.y))


# ------------------------------------------------------------ road paint ---

func _paint_quad(ch: RefCounted, x0: float, z0: float, x1: float, z1: float, y: float, col: Color) -> void:
	ch.quad("paint", Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), col, Vector3.UP)


func _road_paint() -> void:
	var white: Color = _c("e8e4d6") * 0.95
	var yellow: Color = _c("d9a514")
	var y := 0.136
	for xi in GameWorld.LINES:
		for zi in GameWorld.LINES:
			var x: float = xi
			var z: float = zi
			# crossings across the vertical road (x = const) north/south of junction
			for s in [-1.0, 1.0]:
				var zc: float = z + s * 9.8
				if absf(zc) > 239.0:
					continue
				for k in 7:
					var sx := x - 4.8 + k * 1.6
					_paint_quad(_dch, sx - 0.36, zc - 1.5, sx + 0.36, zc + 1.5, y, white)
				# stop line on the left half of the approaching lane
				var slz: float = z + s * 13.6
				_paint_quad(_dch, x - 5.35, slz - 0.2, x - 0.2, slz + 0.2, y, white)
			# crossings across the horizontal road (z = const) east/west of junction
			for s in [-1.0, 1.0]:
				var xc: float = x + s * 9.8
				if absf(xc) > 239.0:
					continue
				for k in 7:
					var sz := z - 4.8 + k * 1.6
					_paint_quad(_dch, xc - 1.5, sz - 0.36, xc + 1.5, sz + 0.36, y, white)
				var slx: float = x + s * 13.6
				_paint_quad(_dch, slx - 0.2, z - 5.35, slx + 0.2, z - 0.2, y, white)
			# yellow box junction on central busy junctions
			if absf(x) <= 80.0 and absf(z) <= 80.0:
				var hb := 5.2
				# border
				_paint_quad(_dch, x - hb, z - hb, x + hb, z - hb + 0.16, y + 0.002, yellow)
				_paint_quad(_dch, x - hb, z + hb - 0.16, x + hb, z + hb, y + 0.002, yellow)
				_paint_quad(_dch, x - hb, z - hb, x - hb + 0.16, z + hb, y + 0.002, yellow)
				_paint_quad(_dch, x + hb - 0.16, z - hb, x + hb, z + hb, y + 0.002, yellow)
				# diagonals as thin stepped quads
				for d in [-1.0, 1.0]:
					for k in 12:
						var t0 := -hb + (k / 12.0) * hb * 2.0
						var t1 := -hb + ((k + 1) / 12.0) * hb * 2.0
						var p0 := Vector2(x + t0, z + d * t0)
						var p1 := Vector2(x + t1, z + d * t1)
						var dir2 := (p1 - p0).normalized()
						var perp := Vector2(-dir2.y, dir2.x) * 0.07
						var qa := p0 - perp
						var qb := p1 - perp
						var qc := p1 + perp
						var qd := p0 + perp
						_dch.quad("paint", Vector3(qa.x, y + 0.002, qa.y), Vector3(qb.x, y + 0.002, qb.y), Vector3(qc.x, y + 0.002, qc.y), Vector3(qd.x, y + 0.002, qd.y), yellow, Vector3.UP)
	# speed breakers on selected streets (kept clear of test spawn corridors) + matching physics bumps
	var bumps := [
		[-80.0, 120.0, Vector2(0, 1)], [80.0, 120.0, Vector2(0, 1)], [-160.0, 100.0, Vector2(0, 1)],
		[160.0, -100.0, Vector2(0, 1)], [0.0, 152.0, Vector2(0, 1)], [-80.0, -42.0, Vector2(0, 1)],
		[80.0, -42.0, Vector2(0, 1)], [160.0, 164.0, Vector2(1, 0)], [-160.0, 62.0, Vector2(0, 1)],
		[-40.0, 80.0, Vector2(1, 0)], [120.0, 160.0, Vector2(1, 0)], [-200.0, -80.0, Vector2(1, 0)],
	]
	for b in bumps:
		var bx: float = b[0]
		var bz: float = b[1]
		var along_z: bool = (b[2] as Vector2).y > 0.5
		world.add_bump(bx, bz, b[2], 1.15, 6.0, 0.085)
		# visual hump: alternating yellow/black strips + concrete ramp edge
		var sy := 0.13
		world.chunk_ground.quad("paint", Vector3(bx - 5.6, 0.148, bz - 0.8), Vector3(bx + 5.6, 0.148, bz - 0.8), Vector3(bx + 5.6, 0.196, bz - 0.4), Vector3(bx - 5.6, 0.196, bz - 0.4), Color(0.45, 0.44, 0.42), Vector3(0, 1, -0.5).normalized())
		world.chunk_ground.quad("paint", Vector3(bx - 5.6, 0.196, bz - 0.4), Vector3(bx + 5.6, 0.196, bz - 0.4), Vector3(bx + 5.6, 0.196, bz + 0.4), Vector3(bx - 5.6, 0.196, bz + 0.4), Color(0.45, 0.44, 0.42), Vector3.UP)
		world.chunk_ground.quad("paint", Vector3(bx - 5.6, 0.196, bz + 0.4), Vector3(bx + 5.6, 0.196, bz + 0.4), Vector3(bx + 5.6, 0.148, bz + 0.8), Vector3(bx - 5.6, 0.148, bz + 0.8), Color(0.45, 0.44, 0.42), Vector3(0, 1, 0.5).normalized())
		var nseg := 12
		for k in nseg:
			var sx0 := bx - 5.6 + k * (11.2 / nseg)
			var sx1 := sx0 + 11.2 / nseg
			var scol := _c("f0bd1e") if k % 2 == 0 else _c("1c1d1f")
			_paint_quad(world.chunk_ground, sx0, bz - 0.4, sx1, bz + 0.4, 0.2, scol)
		if not along_z:
			pass
	# potholes & repair patches (physics + visuals), deterministic, kept away from spawn/test corridors
	var placed := 0
	var tries := 0
	while placed < 46 and tries < 300:
		tries += 1
		var line: float = GameWorld.LINES[rng.randi() % GameWorld.LINES.size()]
		var t := rng.randf_range(-230.0, 230.0)
		var vertical := rng.randf() < 0.5
		var lat := rng.randf_range(-4.4, 4.4)
		var px := line + lat if vertical else t
		var pz := t if vertical else line + lat
		# keep the player spawn lane & handling corridor clean
		if absf(px + 157.35) < 4.5 and pz > -155.0 and pz < -125.0:
			continue
		if absf(px - 2.65) < 4.5 and pz > -140.0 and pz < -70.0:
			continue
		var rad := rng.randf_range(0.45, 0.8)
		world.add_pothole(px, pz, rad, rng.randf_range(0.05, 0.09))
		var pc := _c("131417")
		_paint_quad(world.chunk_ground, px - rad, pz - rad * 0.75, px + rad, pz + rad * 0.75, 0.134, pc)
		placed += 1
	# a few asphalt repair patches
	for k in 22:
		var line2: float = GameWorld.LINES[rng.randi() % GameWorld.LINES.size()]
		var vert := rng.randf() < 0.5
		var t2 := rng.randf_range(-225.0, 225.0)
		var side2 := rng.randf_range(-4.2, 2.2)
		var cx := line2 + side2 if vert else t2
		var cz := t2 if vert else line2 + side2
		var wlen := rng.randf_range(2.2, 3.4)
		var llen := rng.randf_range(3.0, 6.0)
		var pc2 := Color(0.13, 0.135, 0.14).lerp(Color(0.24, 0.24, 0.24), rng.randf())
		if vert:
			_paint_quad(world.chunk_ground, cx, cz, cx + wlen, cz + llen, 0.128, pc2)
		else:
			_paint_quad(world.chunk_ground, cx, cz, cx + llen, cz + wlen, 0.128, pc2)


func _special_junctions() -> void:
	# traffic signals at 4 central junctions (poles at the corners, arms over the road)
	for j in [[0.0, 0.0], [-80.0, -80.0], [80.0, 80.0], [-80.0, 80.0]]:
		var jx: float = j[0]
		var jz: float = j[1]
		for corner in [[1.0, 1.0], [-1.0, -1.0]]:
			var px: float = jx + corner[0] * 7.35
			var pz: float = jz + corner[1] * 7.35
			# model 7.26 wide x 6.7 tall: arm along local X; orient so the arm reaches over the road
			var ang := 0.0
			if corner[0] > 0 and corner[1] > 0:
				ang = PI
			elif corner[0] < 0 and corner[1] < 0:
				ang = 0.0
			_add_prop("traffic_signal", Transform3D(Basis(Vector3.UP, ang), Vector3(px, 0.2, pz)))
			world._add_obstacle_circle(px, pz, 0.35)


func _lamp_instances() -> void:
	if _lamp_mesh == null:
		_make_lamp_meshes()
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("4c5356")
	steel.roughness = 0.55
	steel.metallic = 0.35
	var mmi := Assets.multimesh(self, _lamp_mesh, _lamp_steel, steel, 420.0, 30.0, true, [], "StreetLamps")
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	var head_mmi := Assets.multimesh(self, _head_mesh, _lamp_heads, world.lamp_mat, 420.0, 30.0, false, [], "StreetLampHeads")
	head_mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


func _flush_props() -> void:
	for type in _props:
		var xfs: Array = _props[type]
		var mesh: Mesh = Assets.glb_mesh("props/%s.glb" % type)
		if mesh == null:
			continue
		var rng_m: float = PROP_RANGE.get(type, 200.0)
		var mmi := Assets.multimesh(self, mesh, xfs, null, rng_m, 18.0, true, [], "prop_" + type)
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_props.clear()
