class_name GameWorld
extends Node3D
## Procedural free-roam map: flat city grid in the middle, rolling hills around it,
## a ring road through the hills, straight connectors and two winding hill roads.

const HALF := 1000.0
const RC := 32.0
const OC := 24.0
const LINES := [-240.0, -160.0, -80.0, 0.0, 80.0, 160.0, 240.0]

var seg_a := PackedVector2Array()
var seg_b := PackedVector2Array()
var seg_w := PackedFloat32Array()
var road_grid := {}
var polylines: Array = []
var boxes: Array[Rect2] = []
var trees := PackedVector3Array()
var obs_grid := {}
var park_blocks := [Vector2i(2, 3), Vector2i(3, 2), Vector2i(0, 5), Vector2i(5, 0)]
var rng := RandomNumberGenerator.new()


func ring_r(t: float) -> float:
	return 720.0 + 90.0 * sin(3.0 * t + 0.5) + 40.0 * sin(5.0 * t)


const LAKE_C := Vector2(-430.0, 420.0)
const LAKE_R := 170.0
var lake_y := 0.0
var greenery := preload("res://scripts/greenery.gd").new()
var pedestrians := preload("res://scripts/pedestrians.gd").new()
var grip := 1.0
const Models = preload("res://scripts/models.gd")
var road_mat: ShaderMaterial

var lamp_mat: StandardMaterial3D
var lamp_lights: Array[OmniLight3D] = []
var water_mat: StandardMaterial3D
var _night_set := -1.0


func height(x: float, z: float) -> float:
	var hb := _base_height(x, z)
	var dl := Vector2(x, z).distance_to(LAKE_C)
	if dl < LAKE_R:
		return lerpf(hb, lake_y - 7.0, smoothstep(LAKE_R, 95.0, dl))
	return hb


func water_depth(x: float, z: float) -> float:
	if Vector2(x, z).distance_to(LAKE_C) >= LAKE_R:
		return 0.0
	return maxf(0.0, lake_y - height(x, z))


func set_wet(w: float) -> void:
	grip = 1.0 - 0.22 * w
	if road_mat:
		road_mat.set_shader_parameter("wet",w)


func set_night(n: float) -> void:
	if absf(n - _night_set) < 0.02:
		return
	_night_set = n

	shop_glow.emission_energy_multiplier = 0.12 + n*3.8
	lamp_mat.emission_energy_multiplier = 0.2 + n * 5.0
	var on := n > 0.35
	for l in lamp_lights:
		l.visible = on
		l.light_energy = 1.3 * n


func _base_height(x: float, z: float) -> float:
	var d := sqrt(x * x + z * z)
	var f := smoothstep(320.0, 560.0, d)
	var hgt := 0.0
	if f > 0.0:
		hgt = (sin(x * 0.0045 + 1.3) * cos(z * 0.0038 - 0.7) * 20.0
			+ sin(x * 0.011 + z * 0.007) * 6.0
			+ cos(z * 0.012 - x * 0.005) * 4.0
			+ sin((x - z) * 0.0021) * 14.0 + 8.0) * f
	var edge := smoothstep(1050.0, 1500.0, maxf(absf(x), absf(z)))
	var ridge := 212.0+72.0*sin(x*0.011+z*0.009)+35.0*sin(z*0.028-x*0.025)+15.0*sin(x*0.083+z*0.037)
	return hgt + edge*ridge


func normal_at(x: float, z: float) -> Vector3:
	var e := 1.0
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()


func build() -> void:
	rng.seed = 7331
	lake_y = _base_height(LAKE_C.x, LAKE_C.y) - 1.5
	_make_roads()
	_build_terrain()
	_build_road_mesh()
	add_child(pedestrians)
	_build_city()
	_build_lamps()
	_build_trees()
	greenery.build(self)
	_build_lake()


func _build_lake() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(LAKE_R * 2.1, LAKE_R * 2.1)
	pm.subdivide_width = 4
	pm.subdivide_depth = 4
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	water_mat = StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.04, 0.14, 0.18, 0.88)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.03
	water_mat.metallic = 0.15
	water_mat.metallic_specular = 1.0
	var waves := NoiseTexture2D.new()
	waves.noise = FastNoiseLite.new()
	waves.as_normal_map = true
	waves.seamless = true
	water_mat.normal_enabled = true
	water_mat.normal_texture = waves
	water_mat.uv1_scale = Vector3.ONE*14
	water_mat.normal_scale = 0.18
	mi.material_override = water_mat
	mi.position = Vector3(LAKE_C.x,lake_y,LAKE_C.y)
	add_child(mi)

func _process(delta: float) -> void:
	if water_mat:
		water_mat.uv1_offset += Vector3(0.017,0.009,0)*delta

func _build_lamps() -> void:
	var poles := []
	var arms := []
	var heads := []
	var side := 1.0
	for c in LINES:
		for vertical in [true,false]:
			for t in range(-232,233,24):
				if absf(wrapf(t,-40,40))<14:
					continue
				side *= -1
				var offset := 7.4*side
				var p := Vector3(c+offset,0,t) if vertical else Vector3(t,0,c+offset)
				var axis := Vector3.RIGHT if vertical else Vector3.BACK
				var top := p+Vector3.UP*7.0
				var hp := top-axis*side*1.6
				poles.append(Transform3D(Basis.IDENTITY,p+Vector3.UP*3.5))
				arms.append(Transform3D(Basis.from_scale(Vector3.ONE*0.09+axis*1.6),top-axis*side*0.8))
				heads.append(Transform3D(Basis.from_scale(Vector3(0.35,0.14,0.35)+axis*0.52),hp))
				trees.append(Vector3(p.x,p.z,0.18))
				_obs_add(Vector2i(floori(p.x/OC),floori(p.z/OC)),-trees.size())
				var light := OmniLight3D.new()
				light.position = hp-Vector3.UP*0.35
				light.omni_range = 15
				light.light_color = Color("ffdda0")
				light.distance_fade_enabled = true
				light.distance_fade_begin = 75
				light.distance_fade_length = 25
				lamp_lights.append(light)
				add_child(light)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.065
	pole.bottom_radius = 0.12
	pole.height = 7
	pole.radial_segments = 8
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("4b5152")
	_multimesh(pole,poles,[],steel)
	_multimesh(BoxMesh.new(),arms,[],steel)
	lamp_mat = StandardMaterial3D.new()
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color("ffdda0")
	_multimesh(BoxMesh.new(),heads,[],lamp_mat)

func _make_roads() -> void:
	for c in LINES:
		_add_road([Vector2(c,-246),Vector2(c,246)],12,false,0.12)
		_add_road([Vector2(-246,c),Vector2(246,c)],12,false,0.10)
	var ring := []
	for i in 320:
		var angle := TAU*i/320
		ring.append(Vector2.from_angle(angle)*ring_r(angle))
	_add_road(ring,10,true,0.105)
	for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		_add_road([dir*240,dir*ring_r(dir.angle())],10,false,0.11)
	for side in [-1.0,1.0]:
		var path := [Vector2(side*240,-240)]
		for i in range(1,81):
			var u := i/80.0
			var angle: float = -PI/2 + side*(PI/4+0.21*sin(u*TAU)*sin(u*PI))
			path.append(Vector2.from_angle(angle)*lerpf(339.41,ring_r(angle),u))
		_add_road(path,9,false,0.115)

func _add_road(points: Array,width: float,closed: bool,lift: float) -> void:
	var pts := PackedVector2Array()
	for i in points.size() if closed else points.size()-1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i+1)%points.size()]
		var count := maxi(1,ceili(a.distance_to(b)/4.0))
		for j in count:
			pts.append(a.lerp(b,float(j)/count))
	if not closed:
		pts.append(points.back())
	polylines.append({"pts":pts,"w":width,"closed":closed,"lift":lift})
	for i in pts.size() if closed else pts.size()-1:
		var a := pts[i]
		var b := pts[(i+1)%pts.size()]
		var idx := seg_a.size()
		seg_a.append(a)
		seg_b.append(b)
		seg_w.append(width*0.5)
		var cell := Vector2i((a/RC).floor())
		for x in range(cell.x-1,cell.x+2):
			for z in range(cell.y-1,cell.y+2):
				var key := Vector2i(x,z)
				if not road_grid.has(key):
					road_grid[key] = []
				road_grid[key].append(idx)

func road_dist(x: float,z: float) -> float:
	var p := Vector2(x,z)
	var best := INF
	for i in road_grid.get(Vector2i((p/RC).floor()),[]):
		var q := Geometry2D.get_closest_point_to_segment(p,seg_a[i],seg_b[i])
		best = minf(best,p.distance_to(q)-seg_w[i])
	return best

func surface_at(x: float,z: float) -> float:
	return 1.0 if road_dist(x,z)<0.4 else 0.0

func nearest_road(x: float,z: float) -> Dictionary:
	var p := Vector2(x,z)
	var best := INF
	var result := {}
	for i in seg_a.size():
		var q := Geometry2D.get_closest_point_to_segment(p,seg_a[i],seg_b[i])
		if p.distance_squared_to(q)<best:
			best = p.distance_squared_to(q)
			result = {"pos":q,"dir":(seg_b[i]-seg_a[i]).normalized()}
	return result

func _build_road_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for pl in polylines:
		var pts: PackedVector2Array = pl.pts
		var n := pts.size()
		var dist := 0.0
		var count := n+(1 if pl.closed else 0)
		for k in count:
			var i := k%n
			var prev := pts[(i+n-1)%n] if pl.closed or i>0 else pts[i]
			var nxt := pts[(i+1)%n] if pl.closed or i<n-1 else pts[i]
			if k>0:
				dist += pts[i].distance_to(prev)
			for side in 2:
				var q: Vector2 = pts[i]+(nxt-prev).normalized().orthogonal()*pl.w*(side-0.5)
				st.set_uv(Vector2(side,dist/12))
				st.set_normal(normal_at(q.x,q.y))
				st.add_vertex(Vector3(q.x,height(q.x,q.y)+pl.lift,q.y))
			if k>0:
				for v in [0,1,2,1,3,2]:
					st.add_index(base-2+v)
			base += 2
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	road_mat = ShaderMaterial.new()
	road_mat.shader = preload("res://shaders/asphalt.gdshader")
	road_mat.set_shader_parameter("asphalt",load("res://assets/asphalt_02_diff.jpg"))
	road_mat.set_shader_parameter("normals",load("res://assets/asphalt_02_nor_gl.jpg"))
	road_mat.set_shader_parameter("rough_map",load("res://assets/asphalt_02_rough.jpg"))
	mi.material_override = road_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_terrain() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.82,1.05,0.84)
	mat.albedo_texture = load("res://assets/grass_ground_diff.jpg")
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.13
	mat.roughness_texture = load("res://assets/grass_ground_rough.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/grass_ground_nor_gl.jpg")
	mat.normal_scale = 0.68
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Chunk the grid so terrain behind the camera can be culled.
	const N := 40
	for tz in 13:
		for tx in 13:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in N+1:
				for i in N+1:
					var x := (tx*N+i-260)*6.0
					var z := (tz*N+j-260)*6.0
					var h := height(x,z)
					var col := Color("3b6c40").lerp(Color("bcb552"),0.5+0.32*sin(x*0.024+cos(z*0.032))+0.17*cos(z*0.058+x*0.037))
					if maxf(absf(x),absf(z))<260:
						col = Color("c6b89e")
					col = col.lerp(Color("817e75"),smoothstep(70,240,h))
					st.set_color(col)
					st.set_normal(normal_at(x,z))
					st.add_vertex(Vector3(x,h,z))
					if i<N and j<N:
						var idx := j*(N+1)+i
						for v in [0,1,N+1,1,N+2,N+1]:
							st.add_index(idx+v)
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)


# ----------------------------------------------------------------- city ----

var shop_glow := StandardMaterial3D.new()


func _build_city() -> void:
	for i in 6:
		for j in 6:
			var x0: float = LINES[i] + 10.0
			var x1: float = LINES[i + 1] - 10.0
			var z0: float = LINES[j] + 10.0
			var z1: float = LINES[j + 1] - 10.0
			if Vector2i(i, j) in park_blocks:
				for k in 22:
					_add_tree_at(rng.randf_range(x0 + 3, x1 - 3), rng.randf_range(z0 + 3, z1 - 3))
				continue
			var lot := (x1 - x0) * 0.5
			for li in 2:
				for lj in 2:
					var cx := x0 + lot * (li + 0.5)
					var cz := z0 + lot * (lj + 0.5)
					var w := rng.randf_range(16.0, lot - 3.0)
					var d := rng.randf_range(16.0, lot - 3.0)
					var dc := Vector2(cx, cz).length()
					var hgt := rng.randf_range(7.0, 16.0) + maxf(0.0, 1.0 - dc / 240.0) * rng.randf_range(6.0, 55.0)
					boxes.append(Rect2(cx - w * 0.5, cz - d * 0.5, w, d))
					var tower := "mid-rise-office-building" if hgt > 20 else "indian-apartment-building"
					var angle := PI if lj == 0 else 0.0
					Models.place(self,tower,Vector3(w,maxf(14,hgt),d),Transform3D(Basis(Vector3.UP,angle),Vector3(cx,0,cz)),460)
	var streets := preload("res://scripts/streets.gd").new()
	add_child(streets)
	streets.build(self)
	for i in boxes.size():
		var rc: Rect2 = boxes[i]
		for gx in range(floori(rc.position.x / OC), floori(rc.end.x / OC) + 1):
			for gz in range(floori(rc.position.y / OC), floori(rc.end.y / OC) + 1):
				_obs_add(Vector2i(gx, gz), i)


func _obs_add(key: Vector2i, id: int) -> void:
	if not obs_grid.has(key):
		obs_grid[key] = []
	obs_grid[key].append(id)


func _multimesh(mesh: Mesh, xf: Array, cols: Array, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = cols.size() > 0
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if cols.size() > 0:
			mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	return mmi


# ---------------------------------------------------------------- trees ----

func _add_tree_at(x: float, z: float) -> void:
	var s := rng.randf_range(0.8, 1.5)
	if absf(x)<260 and absf(z)<260:
		s = 1.48
	var h := height(x, z)
	trees.append(Vector3(x, z, 0.45 * s))
	_obs_add(Vector2i(floori(x / OC), floori(z / OC)), -trees.size())
	var urban := absf(x)<260 and absf(z)<260
	var palm := rng.randf() < (0.32 if urban else 0.12)
	var tree_id := "palm-tree" if palm else "island_tree_02"
	var dim := Vector3(4.4,8.3,4.4) if palm else Vector3(6.4,7.7,6.4)
	var scale := rng.randf_range(0.78,1.09) if urban else s
	var pose := Transform3D(Basis(Vector3.UP,rng.randf()*TAU),Vector3(x,h-0.25,z))
	if not palm:
		greenery.crown(pose,scale)
	Models.place(self,tree_id,dim*scale,pose,260 if urban else 390)


func _build_trees() -> void:
	var placed := 0
	var tries := 0
	while placed < 3000 and tries < 20000:
		tries += 1
		var x := rng.randf_range(-990.0, 990.0)
		var z := rng.randf_range(-990.0, 990.0)
		if absf(x) < 266.0 and absf(z) < 266.0:
			continue
		if road_dist(x, z) < 7.0 or Vector2(x, z).distance_to(LAKE_C) < LAKE_R - 25.0:
			continue
		_add_tree_at(x, z)
		placed += 1


# ------------------------------------------------------------ collision ----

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
