extends RefCounted
## World-space batching of procedural geometry into cells. Each cell becomes one
## MeshInstance3D with one surface per material key: low draw calls + distance culling.
## All quads take vertices in clockwise order as seen from the front.

class Cell:
	var st := {}
	var tris := 0

var cell_size := 120.0
var cells := {}
var mats := {}
var key_names := PackedStringArray()


func _init(materials: Dictionary, size := 120.0) -> void:
	mats = materials
	cell_size = size


func _st(p: Vector3, key: String) -> SurfaceTool:
	var ck := Vector2i(floori(p.x / cell_size), floori(p.z / cell_size))
	var cell: Cell = cells.get(ck)
	if cell == null:
		cell = Cell.new()
		cells[ck] = cell
	var st: SurfaceTool = cell.st.get(key)
	if st == null:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		cell.st[key] = st
	cell.tris += 1
	return st


func tri(key: String, a: Vector3, b: Vector3, c: Vector3, col: Color, n := Vector3.ZERO) -> void:
	if n == Vector3.ZERO:
		n = (c - a).cross(b - a).normalized()
	var st := _st((a + b + c) / 3.0, key)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## Clockwise quad a,b,c,d as seen from outside; winding is a-b-c, a-c-d.
func quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n := Vector3.ZERO) -> void:
	if n == Vector3.ZERO:
		n = (c - a).cross(b - a).normalized()
	var st := _st((a + b + c + d) * 0.25, key)
	st.set_normal(n)
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)


## Textured quad with explicit UVs (and optional UV2 / normals).
func quad_uv(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, uva: Vector2, uvb: Vector2, uvc: Vector2, uvd: Vector2, uv2 := Vector2(-1, -1)) -> void:
	var st := _st((a + b + c + d) * 0.25, key)
	st.set_normal(n)
	st.set_color(col)
	var pts := [a, b, c, a, c, d]
	var uvs := [uva, uvb, uvc, uva, uvc, uvd]
	for i in 6:
		st.set_uv(uvs[i])
		if uv2.x >= 0.0:
			st.set_uv2(uv2)
		st.add_vertex(pts[i])


## Axis aligned box. col_top can differ for roofs.
func box(key: String, center: Vector3, size: Vector3, col: Color, col_top = null, skip_bottom := true) -> void:
	var h := size * 0.5
	var x0 := center.x - h.x
	var x1 := center.x + h.x
	var y0 := center.y - h.y
	var y1 := center.y + h.y
	var z0 := center.z - h.z
	var z1 := center.z + h.z
	var ct: Color = col if col_top == null else col_top
	# +X
	quad(key, Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), col, Vector3(1, 0, 0))
	# -X
	quad(key, Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, y0, z1), Vector3(x0, y0, z0), col, Vector3(-1, 0, 0))
	# +Y
	quad(key, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), ct, Vector3(0, 1, 0))
	# -Y
	if not skip_bottom:
		quad(key, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x0, y0, z0), col, Vector3(0, -1, 0))
	# +Z
	quad(key, Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y0, z1), Vector3(x0, y0, z1), col, Vector3(0, 0, 1))
	# -Z
	quad(key, Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(x0, y0, z0), Vector3(x1, y0, z0), col, Vector3(0, 0, -1))


func box_minmax(key: String, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, col: Color, col_top = null, skip_bottom := true) -> void:
	box(key, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0), col, col_top, skip_bottom)


## Box rotated around Y at center.
func obox(key: String, center: Vector3, size: Vector3, yaw: float, col: Color, col_top = null, skip_bottom := true) -> void:
	var h := size * 0.5
	var b := Basis(Vector3.UP, yaw)
	var ct: Color = col if col_top == null else col_top
	var p := func(x: float, y: float, z: float) -> Vector3:
		return center + b * Vector3(x * h.x, y * h.y, z * h.z)
	quad(key, p.call(1, 1, 1), p.call(1, 1, -1), p.call(1, -1, -1), p.call(1, -1, 1), col, b * Vector3(1, 0, 0))
	quad(key, p.call(-1, 1, -1), p.call(-1, 1, 1), p.call(-1, -1, 1), p.call(-1, -1, -1), col, b * Vector3(-1, 0, 0))
	quad(key, p.call(-1, 1, -1), p.call(1, 1, -1), p.call(1, 1, 1), p.call(-1, 1, 1), ct, Vector3(0, 1, 0))
	if not skip_bottom:
		quad(key, p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, -1, -1), p.call(-1, -1, -1), col, Vector3(0, -1, 0))
	quad(key, p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, -1, 1), p.call(-1, -1, 1), col, b * Vector3(0, 0, 1))
	quad(key, p.call(1, 1, -1), p.call(-1, 1, -1), p.call(-1, -1, -1), p.call(1, -1, -1), col, b * Vector3(0, 0, -1))


## Vertical cylinder / frustum from base centre upward.
func cyl(key: String, base: Vector3, r_bottom: float, r_top: float, height: float, sides: int, col: Color, cap := true, cap_col = null) -> void:
	if sides < 3:
		return
	var ring_b := PackedVector3Array()
	var ring_t := PackedVector3Array()
	for i in sides:
		var a := TAU * float(i) / sides
		var dir := Vector3(cos(a), 0, sin(a))
		ring_b.append(base + dir * r_bottom)
		ring_t.append(base + Vector3(0, height, 0) + dir * r_top)
	var slope := atan2(r_bottom - r_top, height)
	for i in sides:
		var j := (i + 1) % sides
		var a0 := TAU * float(i) / sides
		var a1 := TAU * float(j) / sides
		var n0 := Vector3(cos(a0) * cos(slope), sin(slope), sin(a0) * cos(slope))
		var n1 := Vector3(cos(a1) * cos(slope), sin(slope), sin(a1) * cos(slope))
		# side quad clockwise seen from outside: bottom_i, bottom_j, top_j, top_i? verify: outside viewer sees bottom-left.. Use (b_i, b_j, t_j, t_i) with normal outward
		side_quad(key, ring_b[i], ring_b[j], ring_t[j], ring_t[i], n0, n1, col)
	if cap:
		var cc: Color = col if cap_col == null else cap_col
		var top_center := base + Vector3(0, height, 0)
		for i in sides:
			var j := (i + 1) % sides
			# clockwise from above: top_j, top_i, center? viewer above looks down: order center, t_i, t_j is clockwise (i -> j is ccw when viewed from above in xz with +z..) verify empirically: ring goes +x -> +z (ccw from above in math coords with y up? x right, z down on screen: angle 0=(1,0) right, angle 90°=(0,1) down -> clockwise on screen)
			tri(key, top_center, ring_t[i], ring_t[j], cc, Vector3.UP)


func side_quad(key: String, b0: Vector3, b1: Vector3, t1: Vector3, t0: Vector3, n0: Vector3, n1: Vector3, col: Color) -> void:
	var st := _st((b0 + b1 + t1 + t0) * 0.25, key)
	st.set_color(col)
	st.set_normal(n0)
	st.add_vertex(t0)
	st.set_normal(n1)
	st.add_vertex(t1)
	st.set_normal(n1)
	st.add_vertex(b1)
	st.set_normal(n0)
	st.add_vertex(t0)
	st.set_normal(n1)
	st.add_vertex(b1)
	st.set_normal(n0)
	st.add_vertex(b0)


## Vertical quad facing a horizontal direction (from p0 to p1 along the wall, height y0..y1).
## front normal = (p1-p0) rotated: right-hand side. Clockwise from the front.
func wall(key: String, p0: Vector3, p1: Vector3, y0: float, y1: float, col: Color, n := Vector3.ZERO) -> void:
	var dir := p1 - p0
	dir.y = 0.0
	if n == Vector3.ZERO:
		n = Vector3(dir.z, 0.0, -dir.x).normalized()
	var a := Vector3(p0.x, y1, p0.z)
	var b := Vector3(p1.x, y1, p1.z)
	var c := Vector3(p1.x, y0, p1.z)
	var d := Vector3(p0.x, y0, p0.z)
	quad(key, a, b, c, d, col, n)


func commit(parent: Node3D, range_end := 420.0, margin := 25.0, lod_bias := 1.0, shadows := true, range_begin := 0.0, fade := false) -> Array:
	var out := []
	for ck in cells:
		var cell: Cell = cells[ck]
		var mesh := ArrayMesh.new()
		var si := 0
		for key in cell.st:
			var mat: Material = mats.get(key)
			if mat == null:
				continue
			var st: SurfaceTool = cell.st[key]
			var arrays := st.commit_to_arrays()
			if arrays.is_empty():
				continue
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(si, mat)
			si += 1
		if si == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.name = "chunk_%d_%d" % [ck.x, ck.y]
		if range_end > 0.0:
			mi.visibility_range_end = range_end
			mi.visibility_range_end_margin = margin
			mi.visibility_range_begin = range_begin
			mi.visibility_range_begin_margin = margin * 0.5
			if fade:
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if not shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.lod_bias = lod_bias
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		parent.add_child(mi)
		out.append(mi)
	cells.clear()
	return out
