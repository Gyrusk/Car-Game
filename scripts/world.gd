class_name GameWorld
extends Node3D
## Procedural South-Indian open world:
##  - 6x6 drivable city grid (80 m lines) with dense procedural buildings and landmarks
##  - ring road, divided radial highways (toll plaza, railway crossing), ghat spiral hill road
##  - lake with ghats, river with bridges, paddy fields, village, hills and edge mountains
##  - chunked/batched geometry, MultiMesh props, pooled street-lamp lights

const HALF := 1000.0
const RC := 32.0
const OC := 24.0
const LINES := [-240.0, -160.0, -80.0, 0.0, 80.0, 160.0, 240.0]
const LAKE_C := Vector2(-430.0, 420.0)
const LAKE_R := 170.0
const ROAD_CITY := 0
const ROAD_HIGHWAY := 1
const ROAD_HILL := 2
const CITY_EDGE := 246.0
const VILLAGE_C := Vector2(-150.0, 548.0)
const VIEW_C := Vector2(400.0, -395.0)
const HILLS := [
	[400.0, -395.0, 210.0, 82.0],
	[385.0, 345.0, 200.0, 66.0],
	[-390.0, -410.0, 160.0, 48.0],
	[640.0, 195.0, 140.0, 40.0],
	[-360.0, -185.0, 105.0, 28.0],
	[150.0, 430.0, 95.0, 22.0],
]
const RIVER_PTS := [
	Vector2(-1005.0, -470.0), Vector2(-900.0, -392.0), Vector2(-822.0, -278.0),
	Vector2(-772.0, -152.0), Vector2(-752.0, -30.0), Vector2(-733.0, 104.0),
	Vector2(-698.0, 206.0), Vector2(-612.0, 288.0), Vector2(-520.0, 332.0), Vector2(-450.0, 372.0),
]
const BRIDGES := [Vector2(-733.0, 104.0), Vector2(-746.0, 0.0)]
const Models = preload("res://scripts/models.gd")
const Assets = preload("res://scripts/world_assets.gd")
const Chunks = preload("res://scripts/world_chunks.gd")

var seg_a := PackedVector2Array()
var seg_b := PackedVector2Array()
var seg_w := PackedFloat32Array()
var seg_cls := PackedInt32Array()
var road_grid := {}
var polylines: Array = []
var boxes: Array[Rect2] = []
var trees := PackedVector3Array()
var obs_grid := {}
var park_blocks := [Vector2i(2, 3), Vector2i(3, 2), Vector2i(0, 5), Vector2i(5, 0)]
var rng := RandomNumberGenerator.new()

var lake_y := 0.0
var river_y := 0.0
var grip := 1.0
var pedestrians := preload("res://scripts/pedestrians.gd").new()
var greenery := preload("res://scripts/greenery.gd").new()
var _city_fn := preload("res://scripts/world_city.gd").new()
var _country_fn := preload("res://scripts/world_country.gd").new()

# materials & batches (shared with helper builders)
var mats := {}
var chunk_structure: RefCounted
var chunk_ground: RefCounted
var chunk_detail: RefCounted
var chunk_roads: Node3D
var city_root: Node3D
var _box_cells := {}
var road_mat: ShaderMaterial
var terrain_mat: ShaderMaterial
var water_mat: ShaderMaterial
var lamp_mat: StandardMaterial3D
var shop_glow := StandardMaterial3D.new()
var lamp_lights: Array[OmniLight3D] = []
var lamp_sites: Array = []
var _lamps_dirty := true
var _lamp_timer := 0.0
var _lamp_pool_n := 18
var _night_set := -1.0
var _wet_set := -1.0
var _wet_mats: Array = []
var _night_mats: Array = []
var _sign_mats: Array = []
var _paint_mats: Array = []

# geometry/topology helpers
var _bgrid := {}            # country road segments for terrain corridor flattening
var _ba := PackedVector2Array()
var _bb := PackedVector2Array()
var _b_half := PackedFloat32Array()
var _b_sh := PackedFloat32Array()
var _b_beda := PackedFloat32Array()
var _b_bedb := PackedFloat32Array()
var _river_segs: Array = []
var _micro_grid := {}       # speed breakers & potholes
var paved_rects: Array[Rect2] = []
var paved_disks: Array = []
var tree_recs: Array = []   # {k: kind, x, z, y, s: scale, r: yaw}
var paddy_fields: Array = []  # {rect: Rect2, yaw: float, y: float, kind: int, h: float} filled by country builder
var banana_spots: Array = []  # [Vector3 pos, yaw, scale]
var shrub_spots: Array = []   # [Vector3 pos, scale]
var _lake_mi: MeshInstance3D
var _river_mi: MeshInstance3D
var _view_top := Vector2.ZERO
var _ghat_pts := PackedVector2Array()


func ring_r(t: float) -> float:
	return 720.0 + 90.0 * sin(3.0 * t + 0.5) + 40.0 * sin(5.0 * t)


# ============================================================ terrain ======

func _land_height(x: float, z: float, with_river := true) -> float:
	var d := sqrt(x * x + z * z)
	var m := maxf(absf(x), absf(z))
	var cm := smoothstep(300.0, 250.0, m)
	var h := 0.0
	if cm < 1.0:
		var f := smoothstep(300.0, 560.0, d)
		var rolling := 3.5 + 6.5 * sin(x * 0.0052 + 1.3) * cos(z * 0.0046 - 0.7) \
			+ 3.5 * sin(x * 0.0125 + z * 0.0086 + 0.4) + 2.5 * cos(z * 0.016 - x * 0.007)
		var hh := f * rolling
		for hl in HILLS:
			var dx: float = x - hl[0]
			var dz: float = z - hl[1]
			var dd := sqrt(dx * dx + dz * dz)
			var rr: float = hl[2]
			if dd < rr:
				var bump := smoothstep(rr, rr * 0.34, dd)
				# keep the hill top flat (modulation only on the flanks)
				var mod := 0.86 + 0.14 * sin(x * 0.045 + hl[0]) * cos(z * 0.04 + hl[1])
				mod = lerpf(1.0, mod, smoothstep(rr * 0.36, rr * 0.62, dd))
				hh += hl[3] * bump * mod
		h = hh * (1.0 - cm)
	# flat viewpoint plateau on the ghat hill
	var vx := x - VIEW_C.x
	var vz := z - VIEW_C.y
	var vv := sqrt(vx * vx + vz * vz)
	if vv < 62.0:
		h = lerpf(h, 86.0, smoothstep(62.0, 32.0, vv))
	# village plateau
	var vdx := x - VILLAGE_C.x
	var vdz := z - VILLAGE_C.y
	var vd := sqrt(vdx * vdx + vdz * vdz)
	if vd < 230.0:
		h = lerpf(h, 0.55, smoothstep(230.0, 125.0, vd))
	# edge mountains
	var edge := smoothstep(1000.0, 1470.0, d)
	if edge > 0.0:
		var ridge := 185.0 + 68.0 * sin(x * 0.0068 + z * 0.0059) + 36.0 * sin(z * 0.018 - x * 0.015 + 1.2) + 15.0 * sin(x * 0.047 + z * 0.041)
		h += edge * ridge
	# river channel
	if with_river and x < -430.0 and x > -1030.0 and z > -560.0 and z < 430.0:
		var rd := _river_dist(x, z)
		if rd < 30.0:
			h = lerpf(h, 0.35, smoothstep(30.0, 13.0, rd))
			h = lerpf(h, -2.6, smoothstep(12.5, 4.0, rd))
	# lake shore & basin
	var dl := Vector2(x, z).distance_to(LAKE_C)
	if dl < LAKE_R + 95.0:
		h = lerpf(h, 0.85, smoothstep(LAKE_R + 95.0, LAKE_R + 10.0, dl))
		h = lerpf(h, -0.55, smoothstep(LAKE_R + 8.0, LAKE_R - 8.0, dl))
		h = lerpf(h, lake_y - 6.5, smoothstep(LAKE_R - 6.0, LAKE_R - 75.0, dl))
	return h


func _river_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := INF
	for i in _river_segs.size():
		var s: Array = _river_segs[i]
		if absf(p.y - (s[0].y + s[1].y) * 0.5) > 60.0 + absf(s[1].y - s[0].y) * 0.5:
			continue
		var q := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		var d := p.distance_squared_to(q)
		if d < best:
			best = d
	return sqrt(best)


func _bridge_carve(x: float, z: float) -> float:
	var k := 0.0
	for b in BRIDGES:
		var d := Vector2(x, z).distance_to(b)
		if d < 26.0:
			k = maxf(k, 1.0 - smoothstep(11.0, 26.0, d))
	return k


func height(x: float, z: float) -> float:
	var h := _land_height(x, z, true)
	if not _bgrid.is_empty():
		var key := Vector2i(floori(x / RC), floori(z / RC))
		var lst = _bgrid.get(key)
		if lst != null:
			var p := Vector2(x, z)
			var tw := 0.0
			var tb := 0.0
			var mk := 0.0
			for i in lst:
				var a := _ba[i]
				var ab := _bb[i] - a
				var denom := ab.x * ab.x + ab.y * ab.y
				var t := 0.0
				if denom > 0.0001:
					t = clampf(((p.x - a.x) * ab.x + (p.y - a.y) * ab.y) / denom, 0.0, 1.0)
				var qx := a.x + ab.x * t
				var qy := a.y + ab.y * t
				var dd := sqrt((p.x - qx) * (p.x - qx) + (p.y - qy) * (p.y - qy))
				var hw := _b_half[i]
				var sh := _b_sh[i]
				if dd < hw + sh:
					var k := 1.0 - smoothstep(hw, hw + sh, dd)
					tw += k
					tb += k * lerpf(_b_beda[i], _b_bedb[i], t)
					if k > mk:
						mk = k
			if tw > 0.0:
				h = lerpf(h, tb / tw, minf(1.0, mk))
	return h


func _terrain_height(x: float, z: float) -> float:
	var h := height(x, z)
	var bc := _bridge_carve(x, z)
	if bc > 0.0:
		h = lerpf(h, _land_height(x, z, true), bc)
	return h


func normal_at(x: float, z: float) -> Vector3:
	var e := 1.0
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()


func water_depth(x: float, z: float) -> float:
	var depth := 0.0
	var dl := Vector2(x, z).distance_to(LAKE_C)
	if dl < LAKE_R:
		depth = maxf(depth, lake_y - height(x, z))
	if x < -430.0 and x > -1030.0 and z > -560.0 and z < 430.0:
		var rd := _river_dist(x, z)
		if rd < 9.0:
			depth = maxf(depth, river_y - height(x, z))
	return maxf(0.0, depth)


func is_water(x: float, z: float) -> bool:
	return water_depth(x, z) > 0.12


# ============================================================ materials ====

func _tex(id: String, short: String) -> Texture2D:
	return load("res://assets/world/tex/%s_%s.jpg" % [id, short])


func _tri_mat(id: String, scale: float, opts := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/env_building.gdshader")
	m.set_shader_parameter("tex_albedo", _tex(id, "diff"))
	m.set_shader_parameter("tex_normal", _tex(id, "nor"))
	m.set_shader_parameter("tex_arm", _tex(id, "arm"))
	m.set_shader_parameter("tex_scale", scale)
	for k in opts:
		m.set_shader_parameter(k, opts[k])
	_wet_mats.append(m)
	return m


func _make_materials() -> void:
	mats.clear()
	_wet_mats.clear()
	_night_mats.clear()
	_sign_mats.clear()
	mats["wall"] = _tri_mat("painted_plaster_wall", 0.33, {"normal_depth": 0.5, "sat": 0.55})
	mats["concrete"] = _tri_mat("concrete_wall_003", 0.28, {"normal_depth": 0.75, "sat": 0.35})
	mats["street"] = _tri_mat("pavement_02", 0.42, {"normal_depth": 0.8, "sat": 0.5, "grime": 0.85})
	mats["brick"] = _tri_mat("brick_pavement_02", 0.45, {"normal_depth": 0.85, "sat": 0.6})
	mats["roof"] = _tri_mat("clay_roof_tiles_02", 0.62, {"normal_depth": 0.95, "sat": 0.75})
	mats["tin"] = _tri_mat("corrugated_iron", 0.55, {"normal_depth": 0.9, "sat": 0.5, "metallic": 0.25, "rough_mul": 0.85})
	mats["lawn"] = _tri_mat("leafy_grass", 0.16, {"normal_depth": 0.45, "sat": 0.85, "tint": Color(0.74, 1.0, 0.62), "grime": 0.45})

	var win := ShaderMaterial.new()
	win.shader = preload("res://shaders/env_window.gdshader")
	mats["glass"] = win
	_night_mats.append(win)
	for id in ["017", "018A"]:
		var panels := ShaderMaterial.new()
		panels.shader = preload("res://shaders/curtain_wall.gdshader")
		var prefix := "res://assets/world/facades/Facade%s_" % id
		panels.set_shader_parameter("facade", load(prefix + "color.jpg"))
		panels.set_shader_parameter("gloss_data", load(prefix + "rough.jpg"))
		panels.set_shader_parameter("offices", load(prefix + "emit.jpg"))
		mats["office" + id] = panels
		_night_mats.append(panels)

	var sign_mat := StandardMaterial3D.new()
	sign_mat.albedo_texture = load("res://assets/world/signs_atlas.png")
	sign_mat.emission_enabled = true
	sign_mat.emission = Color.WHITE
	sign_mat.emission_texture = sign_mat.albedo_texture
	sign_mat.emission_energy_multiplier = 0.2
	sign_mat.roughness = 0.55
	sign_mat.metallic_specular = 0.35
	sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats["sign"] = sign_mat
	_sign_mats.append(sign_mat)

	var board_mat := StandardMaterial3D.new()
	board_mat.albedo_texture = load("res://assets/world/road_signs.png")
	board_mat.emission_enabled = true
	board_mat.emission = Color.WHITE
	board_mat.emission_texture = board_mat.albedo_texture
	board_mat.emission_energy_multiplier = 0.0
	board_mat.roughness = 0.45
	board_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats["board"] = board_mat
	_sign_mats.append(board_mat)

	var hoard := StandardMaterial3D.new()
	hoard.albedo_texture = load("res://assets/world/hoardings.png")
	hoard.roughness = 0.6
	hoard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats["hoarding"] = hoard

	# flat paint for road decals, zebra crossings, markings, lane paint, number plates etc.
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.75
	paint.metallic_specular = 0.3
	mats["paint"] = paint
	_paint_mats.append(paint)

	# unlit-ish bright material for lamp heads & bulbs
	lamp_mat = StandardMaterial3D.new()
	lamp_mat.albedo_color = Color("f2e6c8")
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color("ffd695")
	lamp_mat.emission_energy_multiplier = 0.2
	lamp_mat.roughness = 0.4

	shop_glow = StandardMaterial3D.new()
	shop_glow.vertex_color_use_as_albedo = true
	shop_glow.emission_enabled = true
	shop_glow.emission = Color("ffbc65")
	shop_glow.emission_energy_multiplier = 0.12
	shop_glow.roughness = 0.5

	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = preload("res://shaders/env_terrain.gdshader")
	for layer in ["grass", "soil", "rock", "mud"]:
		var tid: String = {"grass": "leafy_grass", "soil": "red_laterite_soil_stones", "rock": "rock_face_03", "mud": "brown_mud_dry"}[layer]
		terrain_mat.set_shader_parameter(layer + "_d", _tex(tid, "diff"))
		terrain_mat.set_shader_parameter(layer + "_n", _tex(tid, "nor"))
		terrain_mat.set_shader_parameter(layer + "_arm", _tex(tid, "arm"))
	_wet_mats.append(terrain_mat)

	road_mat = ShaderMaterial.new()
	road_mat.shader = preload("res://shaders/asphalt.gdshader")
	road_mat.set_shader_parameter("asphalt", load("res://assets/asphalt_02_diff.jpg"))
	road_mat.set_shader_parameter("normals", load("res://assets/asphalt_02_nor_gl.jpg"))
	road_mat.set_shader_parameter("rough_map", load("res://assets/asphalt_02_rough.jpg"))
	road_mat.set_shader_parameter("asphalt_b", _tex("asphalt_04", "diff"))
	road_mat.set_shader_parameter("normals_b", _tex("asphalt_04", "nor"))
	_wet_mats.append(road_mat)

	water_mat = ShaderMaterial.new()
	water_mat.shader = preload("res://shaders/env_water.gdshader")
	var wn := NoiseTexture2D.new()
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.035
	fn.fractal_octaves = 3
	wn.noise = fn
	wn.as_normal_map = true
	wn.seamless = true
	wn.generate_mipmaps = true
	wn.width = 256
	wn.height = 256
	water_mat.set_shader_parameter("wave_n", wn)
	var ffn := NoiseTexture2D.new()
	var ff := FastNoiseLite.new()
	ff.frequency = 0.12
	ffn.noise = ff
	ffn.seamless = true
	ffn.width = 128
	ffn.height = 128
	water_mat.set_shader_parameter("foam_n", ffn)
	_night_mats.append(water_mat)


# ============================================================ roads ========

func _make_roads() -> void:
	# city grid on the 80 m lines (kept compatible with traffic + tests)
	for c in LINES:
		_add_road([Vector2(c, -246.0), Vector2(c, 246.0)], 12.0, false, 0.12, ROAD_CITY, 24.0)
		_add_road([Vector2(-246.0, c), Vector2(246.0, c)], 12.0, false, 0.10, ROAD_CITY, 24.0)
	# ring road through the countryside
	var ring := []
	for i in 360:
		var angle := TAU * i / 360.0
		ring.append(Vector2.from_angle(angle) * ring_r(angle))
	_add_road(ring, 17.0, true, 0.105, ROAD_HIGHWAY, 6.0, 6.0, "Ring Road")
	# radial divided highways continuing past the ring road
	for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		_add_road([dir * 240.0, dir * 994.0], 17.0, false, 0.14, ROAD_HIGHWAY, 8.0, 6.0, "NH %s" % ("E" if dir.x > 0 else ("W" if dir.x < 0 else ("S" if dir.y > 0 else "N"))))
	# scenic western hill loop to the ring (side -1)
	var path := [Vector2(-240.0, -240.0)]
	for i in range(1, 81):
		var u := i / 80.0
		var angle: float = -PI / 2.0 - (PI / 4.0 + 0.21 * sin(u * TAU) * sin(u * PI))
		path.append(Vector2.from_angle(angle) * lerpf(339.41, ring_r(angle), u))
	_add_road(path, 9.0, false, 0.13, ROAD_HILL, 5.0, 8.0, "Hill Loop")
	# ghat spiral road climbing the viewpoint hill
	_ghat_pts = _make_ghat_pts()
	_add_road(Array(_ghat_pts), 9.0, false, 0.16, ROAD_HILL, 4.5, 10.0, "Ghat Road")
	# village road: spur from the +z highway to the village square
	_add_road([Vector2(0.0, 505.0), Vector2(-50.0, 511.0), Vector2(-95.0, 523.0), Vector2(-138.5, 545.2)], 8.0, false, 0.125, ROAD_HILL, 5.0, 5.0, "Village Road")


func _make_ghat_pts() -> PackedVector2Array:
	var raw: Array = []
	raw.append(Vector2(240.0, -240.0))
	var cx := VIEW_C.x
	var cz := VIEW_C.y
	var a0 := 2.36
	var r0 := 192.0
	raw.append(Vector2(cx + r0 * cos(a0), cz + r0 * sin(a0)))
	var turns := 1.42
	var steps := 120
	for i in range(1, steps + 1):
		var u := float(i) / steps
		var ang := a0 - turns * TAU * u
		var rad := lerpf(192.0, 16.0, smoothstep(0.0, 1.0, u))
		raw.append(Vector2(cx + rad * cos(ang), cz + rad * sin(ang)))
	# smooth with Catmull-Rom and resample every ~4 m
	var out := PackedVector2Array()
	for i in raw.size() - 1:
		var p0: Vector2 = raw[maxi(i - 1, 0)]
		var p1: Vector2 = raw[i]
		var p2: Vector2 = raw[i + 1]
		var p3: Vector2 = raw[mini(i + 2, raw.size() - 1)]
		var cnt := maxi(1, int(ceil(p1.distance_to(p2) / 4.0)))
		for j in cnt:
			var t := float(j) / cnt
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(raw[raw.size() - 1])
	_view_top = raw[raw.size() - 1]
	return out


func _add_road(points: Array, width: float, closed: bool, lift: float, cls := ROAD_CITY, res := 4.0, shoulder := 0.0, road_name := "") -> void:
	var pts := PackedVector2Array()
	var n := points.size()
	for i in n if closed else n - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % n]
		var count := maxi(1, ceili(a.distance_to(b) / res))
		for j in count:
			pts.append(a.lerp(b, float(j) / count))
	if not closed:
		pts.append(points[n - 1])
	var pl := {"pts": pts, "w": width, "closed": closed, "lift": lift, "cls": cls, "name": road_name}
	polylines.append(pl)
	var hw := width * 0.5
	var idx0 := seg_a.size()
	for i in pts.size() if closed else pts.size() - 1:
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var idx := seg_a.size()
		seg_a.append(a)
		seg_b.append(b)
		seg_w.append(hw)
		seg_cls.append(cls)
		var cell := Vector2i(floori(a.x / RC), floori(a.y / RC))
		var cell2 := Vector2i(floori(b.x / RC), floori(b.y / RC))
		for gx in range(mini(cell.x, cell2.x) - 1, maxi(cell.x, cell2.x) + 2):
			for gz in range(mini(cell.y, cell2.y) - 1, maxi(cell.y, cell2.y) + 2):
				var key := Vector2i(gx, gz)
				if not road_grid.has(key):
					road_grid[key] = []
				road_grid[key].append(idx)
	# terrain corridor flattening for non-city roads
	if cls != ROAD_CITY and shoulder > 0.0:
		var cnt := pts.size() if closed else pts.size() - 1
		for i in cnt:
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			var id := _ba.size()
			_ba.append(a)
			_bb.append(b)
			_b_half.append(hw)
			_b_sh.append(shoulder)
			_b_beda.append(_land_height(a.x, a.y, false))
			_b_bedb.append(_land_height(b.x, b.y, false))
			var key := Vector2i(floori(a.x / RC), floori(a.y / RC))
			var key2 := Vector2i(floori(b.x / RC), floori(b.y / RC))
			for gx in range(mini(key.x, key2.x) - 1, maxi(key.x, key2.x) + 2):
				for gz in range(mini(key.y, key2.y) - 1, maxi(key.y, key2.y) + 2):
					var k2 := Vector2i(gx, gz)
					if not _bgrid.has(k2):
						_bgrid[k2] = []
					_bgrid[k2].append(id)


func road_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := INF
	var lst = road_grid.get(Vector2i(floori(p.x / RC), floori(p.y / RC)))
	if lst == null:
		return INF
	for i in lst:
		var q := Geometry2D.get_closest_point_to_segment(p, seg_a[i], seg_b[i])
		best = minf(best, p.distance_to(q) - seg_w[i])
	return best


## Closest road (centreline projection, direction, class, lateral offset). Used by tests/gameplay.
func nearest_road(x: float, z: float) -> Dictionary:
	var p := Vector2(x, z)
	var best := INF
	var result := {"pos": Vector2.ZERO, "dir": Vector2.RIGHT, "cls": 0, "lift": 0.12, "w": 12.0}
	for i in seg_a.size():
		var q := Geometry2D.get_closest_point_to_segment(p, seg_a[i], seg_b[i])
		var d := p.distance_squared_to(q)
		if d < best:
			best = d
			result = {"pos": q, "dir": (seg_b[i] - seg_a[i]).normalized(), "cls": seg_cls[i], "w": seg_w[i] * 2.0}
	return result


func _in_paved(x: float, z: float) -> bool:
	for r in paved_rects:
		if r.has_point(Vector2(x, z)):
			return true
	for d in paved_disks:
		var dx: float = x - d.x
		var dz: float = z - d.y
		if dx * dx + dz * dz < d.z * d.z:
			return true
	return false


func surface_at(x: float, z: float) -> float:
	if road_dist(x, z) < 0.4 or _in_paved(x, z):
		return 1.0
	return 0.0


## 1.0 on asphalt/pavers, lower on gravel, mud, grass, rock (for physics + audio).
func surface_grip_at(x: float, z: float) -> float:
	if surface_at(x, z) > 0.5:
		return 1.0
	var dl := Vector2(x, z).distance_to(LAKE_C)
	if dl < LAKE_R + 26.0:
		return 0.4
	if x < -430.0 and x > -1030.0 and z > -560.0 and z < 430.0:
		if _river_dist(x, z) < 16.0:
			return 0.42
	if maxf(absf(x), absf(z)) < 255.0:
		return 0.85
	var e := 2.0
	var sx := (height(x + e, z) - height(x - e, z)) / (2.0 * e)
	var sz := (height(x, z + e) - height(x, z - e)) / (2.0 * e)
	var slope := sqrt(sx * sx + sz * sz)
	if slope > 0.42:
		return 0.72
	if slope < 0.08 and Vector2(x - VILLAGE_C.x, z - VILLAGE_C.y).length() < 180.0:
		return 0.72
	return 0.58 + 0.06 * sin(x * 0.11) * cos(z * 0.09)


func add_bump(x: float, z: float, dir: Vector2, half_len: float, half_w: float, amp: float) -> void:
	var b := {"k": 0, "c": Vector2(x, z), "d": dir.normalized(), "hl": half_len, "hw": half_w, "amp": amp}
	var key := Vector2i(floori(x / 16.0), floori(z / 16.0))
	if not _micro_grid.has(key):
		_micro_grid[key] = []
	_micro_grid[key].append(b)


func add_pothole(x: float, z: float, radius: float, depth: float) -> void:
	var b := {"k": 1, "c": Vector2(x, z), "r": radius, "amp": depth}
	var key := Vector2i(floori(x / 16.0), floori(z / 16.0))
	if not _micro_grid.has(key):
		_micro_grid[key] = []
	_micro_grid[key].append(b)


## Local bump / pothole / speed-breaker offset in metres (added to road height by vehicle physics).
func road_micro_height(x: float, z: float) -> float:
	if _micro_grid.is_empty():
		return 0.0
	var p := Vector2(x, z)
	var off := 0.0
	var cx := floori(x / 16.0)
	var cz := floori(z / 16.0)
	for gx in range(cx - 1, cx + 2):
		for gz in range(cz - 1, cz + 2):
			var lst = _micro_grid.get(Vector2i(gx, gz))
			if lst == null:
				continue
			for b in lst:
				var rel: Vector2 = p - b.c
				if b.k == 0:
					var along: float = rel.dot(b.d)
					var lat: float = rel.dot(Vector2(-b.d.y, b.d.x))
					if absf(along) < b.hl and absf(lat) < b.hw:
						var prof: float = 0.5 + 0.5 * cos(PI * along / b.hl)
						# flat-topped speed breaker profile
						prof = minf(1.0, prof * 1.7)
						off += b.amp * prof
				else:
					var d: float = rel.length()
					if d < float(b.r):
						var tt: float = d / float(b.r)
						off -= float(b.amp) * (0.5 + 0.5 * cos(PI * tt))
	return off


# ============================================================ terrain mesh =

func _build_terrain() -> void:
	var holder := Node3D.new()
	holder.name = "Terrain"
	add_child(holder)
	const N := 40
	const STEP := 6.0
	# 13x13 chunks of 240 m covering -1560..1560
	for tz in 13:
		for tx in 13:
			var x_base := (tx * N - 260) * STEP
			var z_base := (tz * N - 260) * STEP
			var dim := N + 3
			var hs := PackedFloat32Array()
			hs.resize(dim * dim)
			for j in dim:
				for i in dim:
					var x := x_base + (i - 1) * STEP
					var z := z_base + (j - 1) * STEP
					hs[j * dim + i] = _terrain_height(x, z)
			var verts := PackedVector3Array()
			var norms := PackedVector3Array()
			var cols := PackedColorArray()
			verts.resize((N + 1) * (N + 1))
			norms.resize((N + 1) * (N + 1))
			cols.resize((N + 1) * (N + 1))
			for j in N + 1:
				for i in N + 1:
					var x := x_base + i * STEP
					var z := z_base + j * STEP
					var h := hs[(j + 1) * dim + (i + 1)]
					var hl := hs[(j + 1) * dim + i]
					var hr := hs[(j + 1) * dim + (i + 2)]
					var hd := hs[j * dim + (i + 1)]
					var hu := hs[(j + 2) * dim + (i + 1)]
					var nrm := Vector3(hl - hr, 2.0 * STEP, hd - hu).normalized()
					var vi := j * (N + 1) + i
					verts[vi] = Vector3(x, h, z)
					norms[vi] = nrm
					cols[vi] = _terrain_weights(x, z, h, nrm)
			var idx := PackedInt32Array()
			idx.resize(N * N * 6)
			var k := 0
			for j in N:
				for i in N:
					var a := j * (N + 1) + i
					var b := a + 1
					var c := a + N + 1
					var d := c + 1
					# up-facing clockwise: TL(a) -> TR(b) -> BR(d) -> BL(c)
					idx[k] = a; idx[k + 1] = b; idx[k + 2] = d
					idx[k + 3] = a; idx[k + 4] = d; idx[k + 5] = c
					k += 6
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = norms
			arrays[Mesh.ARRAY_COLOR] = cols
			arrays[Mesh.ARRAY_INDEX] = idx
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(0, terrain_mat)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.name = "terrain_%d_%d" % [tx, tz]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			holder.add_child(mi)


func _terrain_weights(x: float, z: float, h: float, nrm: Vector3) -> Color:
	var m := maxf(absf(x), absf(z))
	var slope := 1.0 - nrm.y
	var n1 := 0.5 + 0.5 * sin(x * 0.011 + 1.7) * cos(z * 0.0093 - 0.4)
	var n2 := 0.5 + 0.5 * sin(x * 0.031 + z * 0.027 + 0.8)
	if m < 262.0:
		# city ground: packed earth / gravel between buildings
		return Color(0.55, 0.05, 0.03, 0.55)
	# rock on steep slopes and high hills
	var rock := smoothstep(0.055, 0.26, slope) * 0.95 + smoothstep(52.0, 96.0, h) * 0.3 * (0.5 + 0.5 * n2)
	rock += smoothstep(115.0, 205.0, h) * 0.5
	# dry laterite soil shows on dry ridges
	var soil := smoothstep(0.56, 0.86, n1) * 0.42 + smoothstep(28.0, 70.0, h) * 0.22
	var dl := Vector2(x, z).distance_to(LAKE_C)
	var mud := 0.0
	if dl < LAKE_R + 55.0:
		mud = smoothstep(LAKE_R + 55.0, LAKE_R + 4.0, dl) * 0.9
	if x < -420.0 and z > -560.0 and z < 430.0:
		var rd := _river_dist(x, z)
		if rd < 42.0:
			mud = maxf(mud, smoothstep(42.0, 15.0, rd) * 0.95)
	var grass := clampf(1.0 - rock - soil * 0.75 - mud, 0.08, 1.0)
	return Color(soil, grass, rock, mud)


func _build_road_mesh() -> void:
	chunk_roads = Node3D.new()
	chunk_roads.name = "Roads"
	add_child(chunk_roads)
	var cells := {}
	var cell_size := 160.0
	for pl in polylines:
		var pts: PackedVector2Array = pl.pts
		var n := pts.size()
		var hw: float = pl.w * 0.5
		var lift: float = pl.lift
		var style := 0.0 if pl.cls == ROAD_CITY else (1.0 if pl.cls == ROAD_HIGHWAY else 2.0)
		var closed: bool = pl.closed
		var count := n + (1 if closed else 0)
		var dist := 0.0
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		var prev_d := 0.0
		var has_prev := false
		var pl_first := true
		for k in count:
			var i := k % n
			var p := pts[i]
			var prevp := pts[(i + n - 1) % n] if (closed or i > 0) else pts[i]
			var nextp := pts[(i + 1) % n] if (closed or i < n - 1) else pts[i]
			var tangent := (nextp - prevp).normalized()
			var lft := Vector2(-tangent.y, tangent.x)
			var ql := p + lft * hw
			var qr := p - lft * hw
			if not pl_first:
				dist += p.distance_to(prevp)
			pl_first = false
			var yl := height(ql.x, ql.y) + lift
			var yr := height(qr.x, qr.y) + lift
			var vl := Vector3(ql.x, yl, ql.y)
			var vr := Vector3(qr.x, yr, qr.y)
			if has_prev:
				var key := Vector2i(floori(p.x / cell_size), floori(p.y / cell_size))
				var st: SurfaceTool = cells.get(key)
				if st == null:
					st = SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					cells[key] = st
				var nc := normal_at(p.x, p.y)
				var tanp := Plane(tangent.x, 0.0, tangent.y, 1.0)
				var uv2 := Vector2(hw, style)
				# clockwise from above: prevR, curR, curL / prevR, curL, prevL
				var quad_pts := [prev_r, vr, vl, prev_r, vl, prev_l]
				var quad_uv := [Vector2(0.0, prev_d), Vector2(0.0, dist), Vector2(1.0, dist), Vector2(0.0, prev_d), Vector2(1.0, dist), Vector2(1.0, prev_d)]
				for q in 6:
					st.set_normal(nc)
					st.set_tangent(tanp)
					st.set_color(Color(1, 1, 1))
					st.set_uv(quad_uv[q])
					st.set_uv2(uv2)
					st.add_vertex(quad_pts[q])
			prev_l = vl
			prev_r = vr
			prev_d = dist
			has_prev = true
	for key in cells:
		var st: SurfaceTool = cells[key]
		var mesh: ArrayMesh = st.commit()
		if mesh == null:
			continue
		mesh.surface_set_material(0, road_mat)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.name = "road_%d_%d" % [key.x, key.y]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		chunk_roads.add_child(mi)


# ============================================================ water ========

func _build_water() -> void:
	# lake plane
	var pm := PlaneMesh.new()
	pm.size = Vector2(LAKE_R * 2.25, LAKE_R * 2.25)
	pm.subdivide_width = 6
	pm.subdivide_depth = 6
	_lake_mi = MeshInstance3D.new()
	_lake_mi.name = "Lake"
	_lake_mi.mesh = pm
	_lake_mi.material_override = water_mat
	_lake_mi.position = Vector3(LAKE_C.x, lake_y, LAKE_C.y)
	_lake_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lake_mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_lake_mi)
	# river ribbon (follows RIVER_PTS, slightly wider in the lake mouth)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector2Array()
	for i in RIVER_PTS.size() - 1:
		var a: Vector2 = RIVER_PTS[i]
		var b: Vector2 = RIVER_PTS[i + 1]
		var cnt := maxi(1, ceili(a.distance_to(b) / 8.0))
		for j in cnt:
			pts.append(a.lerp(b, float(j) / cnt))
	pts.append(RIVER_PTS[RIVER_PTS.size() - 1])
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var have := false
	for i in pts.size():
		var p := pts[i]
		var prevp := pts[maxi(i - 1, 0)]
		var nextp := pts[mini(i + 1, pts.size() - 1)]
		var tangent := (nextp - prevp).normalized()
		var lft := Vector2(-tangent.y, tangent.x)
		var hwid := 7.5 + 2.0 * sin(i * 0.35)
		if i > pts.size() - 8:
			hwid = lerpf(hwid, 30.0, float(i - (pts.size() - 8)) / 7.0)
		var ql := p + lft * hwid
		var qr := p - lft * hwid
		# keep the ribbon slightly higher as it enters the lake to avoid z-fighting
		var y := river_y + 0.02 + (0.04 if i > pts.size() - 8 else 0.0)
		var vl := Vector3(ql.x, y, ql.y)
		var vr := Vector3(qr.x, y, qr.y)
		if have:
			for v in [prev_r, vr, vl, prev_r, vl, prev_l]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
		prev_l = vl
		prev_r = vr
		have = true
	var rm: ArrayMesh = st.commit()
	if rm != null:
		var rmat := water_mat.duplicate() as ShaderMaterial
		rmat.set_shader_parameter("flow", 1.0)
		rmat.set_shader_parameter("wave_strength", 0.75)
		rmat.set_shader_parameter("deep_color", Color(0.06, 0.10, 0.07))
		rmat.set_shader_parameter("shallow_color", Color(0.10, 0.19, 0.11))
		rm.surface_set_material(0, rmat)
		_river_mi = MeshInstance3D.new()
		_river_mi.name = "River"
		_river_mi.mesh = rm
		_river_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_river_mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(_river_mi)


# ============================================================ lamps ========

func _make_lamp_pool() -> void:
	for i in _lamp_pool_n:
		var l := OmniLight3D.new()
		l.omni_range = 21.0
		l.omni_attenuation = 0.9
		l.light_color = Color("ffd9a0")
		l.light_energy = 0.0
		l.visible = false
		l.shadow_enabled = false
		l.light_specular = 0.5
		l.distance_fade_enabled = false
		l.name = "LampLight%d" % i
		add_child(l)
		lamp_lights.append(l)


func _update_lamp_pool(origin: Vector3) -> void:
	if _night_set <= 0.3 or lamp_sites.is_empty():
		return
	# partial selection of the nearest sites (no sort allocation)
	var best_d: Array[float] = []
	var best_i: Array[int] = []
	var want := mini(lamp_lights.size(), lamp_sites.size())
	for i in lamp_sites.size():
		var s: Array = lamp_sites[i]
		var p: Vector3 = s[0]
		var dx := p.x - origin.x
		var dz := p.z - origin.z
		var d2 := dx * dx + dz * dz
		if best_d.size() < want or d2 < best_d[want - 1]:
			var pos := best_d.size()
			if pos >= want:
				pos = want - 1
			else:
				best_d.append(0.0)
				best_i.append(0)
			var k := pos
			while k > 0 and best_d[k - 1] > d2:
				best_d[k] = best_d[k - 1]
				best_i[k] = best_i[k - 1]
				k -= 1
			best_d[k] = d2
			best_i[k] = i
	for j in want:
		var s: Array = lamp_sites[best_i[j]]
		var l := lamp_lights[j]
		l.global_position = s[0] - Vector3(0, 0.3, 0)
		l.light_color = s[1]
		l.light_energy = float(s[2]) * 1.7 * _night_set
		l.omni_range = float(s[3]) * 1.15 if s.size() > 3 else 21.0
		l.visible = true
	for j in range(want, lamp_lights.size()):
		lamp_lights[j].visible = false


func set_night(n: float) -> void:
	if absf(n - _night_set) < 0.02:
		return
	_night_set = n
	shop_glow.emission_energy_multiplier = 0.12 + n * 3.8
	lamp_mat.emission_energy_multiplier = 0.2 + n * 5.0
	for m in _night_mats:
		m.set_shader_parameter("night", n)
	for m in _sign_mats:
		m.emission_energy_multiplier = 0.12 + n * 1.9
	var on := n > 0.3
	for l in lamp_lights:
		l.visible = on
		if not on:
			l.light_energy = 0.0
	_lamps_dirty = true


func set_wet(w: float) -> void:
	grip = 1.0 - 0.22 * w
	if road_mat == null:
		return
	road_mat.set_shader_parameter("wet", w)
	road_mat.set_shader_parameter("rain", clampf((w - 0.35) / 0.65, 0.0, 1.0))
	for m in _wet_mats:
		if m != road_mat:
			m.set_shader_parameter("wet", w)
	for m in _paint_mats:
		m.roughness = lerpf(0.78, 0.22, w)
	if water_mat:
		water_mat.set_shader_parameter("rain", clampf((w - 0.25) / 0.75, 0.0, 1.0))
		water_mat.set_shader_parameter("wet", w)


func _process(delta: float) -> void:
	# dynamic lamp light pool follows the active camera
	if _night_set > 0.3:
		_lamp_timer -= delta
		if _lamps_dirty or _lamp_timer <= 0.0:
			_lamp_timer = 0.25
			var vp := get_viewport()
			if vp != null:
				var cam := vp.get_camera_3d()
				if cam != null:
					_update_lamp_pool(cam.global_position)
					_lamps_dirty = false
	if water_mat:
		water_mat.set_shader_parameter("night", _night_set if _night_set > 0.0 else 0.0)


# ============================================================ trees / obs ==

const TREE_KINDS := {
	"neem": {"h": 7.5, "r": 0.42, "urban": true},
	"gulmohar": {"h": 8.0, "r": 0.45, "urban": true},
	"jacaranda": {"h": 11.5, "r": 0.55, "urban": true},
	"palm": {"h": 9.5, "r": 0.32, "urban": true},
	"rain": {"h": 10.0, "r": 0.55, "urban": true},
	"banyan": {"h": 10.5, "r": 0.7, "urban": true},
	"acacia": {"h": 7.0, "r": 0.4, "urban": false},
	"coconut": {"h": 11.0, "r": 0.3, "urban": false},
	"mango": {"h": 8.0, "r": 0.45, "urban": false},
	"oak": {"h": 9.5, "r": 0.48, "urban": false},
	"fanpalm": {"h": 8.5, "r": 0.3, "urban": false},
	"ashoka": {"h": 8.5, "r": 0.35, "urban": true},
}


## Adds a rendered + collidable tree. kind "" picks one by zone (city / country).
func _add_tree_at(x: float, z: float, kind := "", scale := 0.0) -> void:
	if kind == "":
		var urban := maxf(absf(x), absf(z)) < 262.0
		if urban:
			var r := rng.randf()
			kind = "neem" if r < 0.30 else ("gulmohar" if r < 0.52 else ("palm" if r < 0.70 else ("jacaranda" if r < 0.80 else ("rain" if r < 0.92 else "ashoka"))))
		else:
			var r2 := rng.randf()
			if z > 300.0 and x < 40.0:
				kind = "coconut" if r2 < 0.48 else ("palm" if r2 < 0.62 else ("mango" if r2 < 0.84 else "neem"))
			else:
				kind = "acacia" if r2 < 0.34 else ("neem" if r2 < 0.5 else ("mango" if r2 < 0.64 else ("oak" if r2 < 0.80 else ("coconut" if r2 < 0.9 else "fanpalm"))))
	elif kind == "city":
		var r3 := rng.randf()
		kind = "neem" if r3 < 0.34 else ("gulmohar" if r3 < 0.62 else ("palm" if r3 < 0.8 else "jacaranda"))
	var info: Dictionary = TREE_KINDS.get(kind, TREE_KINDS["neem"])
	var s: float = scale if scale > 0.0 else rng.randf_range(0.85, 1.2)
	var h := height(x, z)
	trees.append(Vector3(x, z, info.r * s))
	tree_recs.append({"k": kind, "x": x, "z": z, "y": h, "s": s, "r": rng.randf() * TAU})


func _add_obstacle_circle(x: float, z: float, r: float) -> void:
	trees.append(Vector3(x, z, r))
	_obs_add(Vector2i(floori(x / OC), floori(z / OC)), -trees.size())


func _obs_add(key: Vector2i, id: int) -> void:
	if not obs_grid.has(key):
		obs_grid[key] = []
	obs_grid[key].append(id)


func _rebuild_obs() -> void:
	obs_grid.clear()
	for i in boxes.size():
		var rc: Rect2 = boxes[i]
		for gx in range(floori(rc.position.x / OC), floori(rc.end.x / OC) + 1):
			for gz in range(floori(rc.position.y / OC), floori(rc.end.y / OC) + 1):
				_obs_add(Vector2i(gx, gz), i)
	for i in trees.size():
		var t := trees[i]
		_obs_add(Vector2i(floori(t.x / OC), floori(t.y / OC)), -i - 1)


## Returns Vector3(normal.x, normal.z, depth); depth 0 = no hit.
func collide_circle(c: Vector2, rad: float) -> Vector3:
	var best := Vector3.ZERO
	var kx := floori(c.x / OC)
	var kz := floori(c.y / OC)
	for gx in range(kx - 1, kx + 2):
		for gz in range(kz - 1, kz + 2):
			var key := Vector2i(gx, gz)
			if not obs_grid.has(key):
				continue
			for id in obs_grid[key]:
				if id >= 0:
					var rc: Rect2 = boxes[id]
					var q := Vector2(clampf(c.x, rc.position.x, rc.end.x), clampf(c.y, rc.position.y, rc.end.y))
					var d := c - q
					var l := d.length()
					if l >= rad:
						continue
					var nrm := Vector2.ZERO
					var depth := 0.0
					if l > 0.001:
						nrm = d / l
						depth = rad - l
					else:
						var dl := c.x - rc.position.x
						var dr := rc.end.x - c.x
						var dtp := c.y - rc.position.y
						var dbt := rc.end.y - c.y
						var mn := minf(minf(dl, dr), minf(dtp, dbt))
						if mn == dl:
							nrm = Vector2(-1, 0)
						elif mn == dr:
							nrm = Vector2(1, 0)
						elif mn == dtp:
							nrm = Vector2(0, -1)
						else:
							nrm = Vector2(0, 1)
						depth = mn + rad
					if depth > best.z:
						best = Vector3(nrm.x, nrm.y, depth)
				else:
					var t := trees[-id - 1]
					var d := c - Vector2(t.x, t.y)
					var l := d.length()
					var rr := rad + t.z
					if l < rr and l > 0.001 and rr - l > best.z:
						best = Vector3(d.x / l, d.y / l, rr - l)
	var lim := HALF - rad
	if c.x > lim and c.x - lim > best.z:
		best = Vector3(-1, 0, c.x - lim)
	if c.x < -lim and -lim - c.x > best.z:
		best = Vector3(1, 0, -lim - c.x)
	if c.y > lim and c.y - lim > best.z:
		best = Vector3(0, -1, c.y - lim)
	if c.y < -lim and -lim - c.y > best.z:
		best = Vector3(0, 1, -lim - c.y)
	return best


func _multimesh(mesh: Mesh, xf: Array, cols: Array, mat: Material) -> MultiMeshInstance3D:
	return Assets.multimesh(self, mesh, xf, mat, 0.0, 20.0, true, cols)


# ============================================================ build ========

func build() -> void:
	rng.seed = 7331
	river_y = 0.0
	lake_y = 0.0
	for i in RIVER_PTS.size() - 1:
		_river_segs.append([RIVER_PTS[i], RIVER_PTS[i + 1]])
	_make_materials()
	_make_roads()
	_build_terrain()
	_build_road_mesh()
	add_child(pedestrians)
	_make_lamp_pool()
	chunk_structure = Chunks.new(mats, 120.0)
	chunk_ground = Chunks.new(mats, 80.0)
	chunk_detail = Chunks.new(mats, 60.0)
	city_root = Node3D.new()
	city_root.name = "City"
	add_child(city_root)
	_city_fn.build(self)
	_country_fn.build(self)
	var streets_node: Node3D = preload("res://scripts/streets.gd").new()
	streets_node.name = "Streets"
	add_child(streets_node)
	streets_node.build(self)
	chunk_structure.commit(city_root, 560.0, 40.0, 0.8, true, 0.0, true)
	chunk_ground.commit(city_root, 420.0, 30.0, 1.0, false, 0.0, true)
	chunk_detail.commit(city_root, 200.0, 16.0, 1.0, false, 0.0, true)
	_index_boxes()
	_build_trees()
	greenery.build(self)
	_build_water()
	_rebuild_obs()
	# push initial wet/night state
	var w := _wet_set if _wet_set > 0.0 else 0.0
	_night_set = -1.0
	set_wet(0.0)


func _build_trees() -> void:
	# scattered countryside trees + groves, avoiding roads, buildings, water
	var placed := 0
	var tries := 0
	while placed < 2300 and tries < 9000:
		tries += 1
		var x := rng.randf_range(-960.0, 960.0)
		var z := rng.randf_range(-960.0, 960.0)
		if maxf(absf(x), absf(z)) < 258.0:
			continue
		if road_dist(x, z) < 6.5 or water_depth(x, z) > 0.0 or _in_paved(x, z):
			continue
		if _near_building(x, z, 5.0):
			continue
		# keep sparse on steep rocky hill faces
		if normal_at(x, z).y < 0.80 and rng.randf() < 0.72:
			continue
		_add_tree_at(x, z)
		placed += 1
	# coconut / palm groves in the village & lake surroundings
	for g in [[-250.0, 600.0], [-80.0, 620.0], [-330.0, 250.0], [-540.0, 270.0], [-150.0, 430.0], [40.0, 500.0], [-170.0, 720.0]]:
		for i in 16:
			var x: float = g[0] + rng.randf_range(-30.0, 30.0)
			var z: float = g[1] + rng.randf_range(-20.0, 20.0)
			if road_dist(x, z) < 5.0 or water_depth(x, z) > 0.0 or _near_building(x, z, 3.0):
				continue
			_add_tree_at(x, z, "coconut" if rng.randf() < 0.7 else "palm")
	# avenue trees along the +x highway
	for side in [-1.0, 1.0]:
		for i in range(0, 78):
			var x := 268.0 + i * 9.5
			var z: float = side * 12.2
			if absf(x - 880.0) < 22.0:
				continue
			_add_tree_at(x, z, "gulmohar" if i % 3 == 0 else ("neem" if i % 3 == 1 else "acacia"), 0.92)


func _index_boxes() -> void:
	_box_cells.clear()
	for rc in boxes:
		for gx in range(floori((rc.position.x - 9.0) / 12.0), floori((rc.end.x + 9.0) / 12.0) + 1):
			for gz in range(floori((rc.position.y - 9.0) / 12.0), floori((rc.end.y + 9.0) / 12.0) + 1):
				_box_cells[Vector2i(gx, gz)] = true


func _near_building(x: float, z: float, pad := 6.0) -> bool:
	return _box_cells.has(Vector2i(floori(x / 12.0), floori(z / 12.0)))
