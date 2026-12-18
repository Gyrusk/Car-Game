extends RefCounted
## Small bevelled switch pods and horn boss. Local coordinates are millimetres
## on the imported steering column. Batch both spokes and badge into one mesh.
const DARK := Color("242933")
const KEY := Color("424854")
const EDGE := Color("828b94")
const INK := Color("e6eff5")
var _surface := SurfaceTool.new()


func build() -> MeshInstance3D:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1, 1]:
		var x: float = 114.0 * side
		_pad(x, 0, 87, 40, 24, 6, DARK)
		for offset in [-26, 0, 26]:
			_pad(x + offset, 0, 23, 29, 30, 3, KEY)
		# Rockers and white etched markings on both spokes.
		if side == 1:
			_pad(x - 26, 0, 12, 2, 32, 1, INK)
			_pad(x + 26, 0, 12, 2, 32, 1, INK)
			_pad(x + 26, 0, 2, 12, 32, 1, INK)
		else:
			for d in [-1, 1]:
				for i in 4:
					_pad(x + d * (28 - i), (i - 1.5) * 2, 3, 2, 32, 1, INK)
		for y in [-4, 0, 4]:
			_pad(x, y, 12, 1.6, 32, 1, EDGE)
	_pad(0, 0, 46, 46, 26, 22, EDGE)
	_pad(0, 0, 39, 39, 29, 19, DARK)
	for d in [-1, 1]:
		_bar(Vector2(0, -7), Vector2(d * 12, 6), 4, 32, INK)
		_bar(Vector2(d * 5, 2), Vector2(d * 11, 2), 2, 32, INK)
	var mi := MeshInstance3D.new()
	mi.name = "SpokeControls"
	mi.mesh = _surface.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.49
	mat.metallic = 0.18
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _vertex(p: Vector2, depth: float, col: Color) -> void:
	_surface.set_color(col)
	_surface.set_normal(Vector3.FORWARD)
	_surface.add_vertex(Vector3(p.x, p.y, -depth) * 0.001)


func _bar(a: Vector2, b: Vector2, width: float, z: float, col: Color) -> void:
	var delta := (a - b).normalized().orthogonal() * width * 0.5
	for p in [a - delta, a + delta, b + delta, a - delta, b + delta, b - delta]:
		_vertex(p, z, col)


func _pad(x: float, y: float, w: float, h: float, z: float, r: float, col: Color) -> void:
	var center := Vector2(x, y)
	var half_ext := Vector2(w, h) * 0.5
	var corners := 5 if r > 8 else 2
	var path := PackedVector2Array()
	for i in 4:
		var sign_v := Vector2.from_angle(PI * (0.25 + i * 0.5)).sign()
		for j in corners + 1:
			var dir := Vector2.from_angle((i + float(j) / corners) * PI * 0.5)
			path.append((half_ext - Vector2.ONE * r) * sign_v + dir * r)
	for i in path.size():
		var a := path[i - 1]
		var b := path[i]
		_vertex(center, z, col)
		_vertex(center + a, z, col)
		_vertex(center + b, z, col)
		if h < 14:
			continue
		var outer_a := a + a.normalized() * 1.25
		var outer_b := b + b.normalized() * 1.25
		var edge := col.lightened(0.2) if a.y > 0 else col.darkened(0.45)
		_vertex(center + a, z, edge)
		_vertex(center + outer_a, z - 5, DARK)
		_vertex(center + outer_b, z - 5, DARK)
		_vertex(center + a, z, edge)
		_vertex(center + outer_b, z - 5, DARK)
		_vertex(center + b, z, edge)
