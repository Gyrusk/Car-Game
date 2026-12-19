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
	return _finish("SpokeControls")


# Screen surrounds and rotary controls in the source body mesh's coordinate system.
# The four model families share different glass widths and dash elevations.
func console(model: String) -> MeshInstance3D:
	var mount := Vector3(0, 0.880, 0.394)
	var width := 290.0
	match model:
		"aro_k10":
			mount = Vector3(0, 0.873, 0.327)
			width = 200.0
		"vega_120":
			mount = Vector3(0, 0.876, 0.520)
			width = 360.0
		"fortuner_280d", "terra_150d":
			mount = Vector3(0, 1.025, 0.464)
		"breeze_150", "dune_220d", "scorpio_220d":
			mount = Vector3(0, 1.080, 0.464)
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var panel := Color("121619")
	_pad(0, -41, width + 10, 73, 10, 8, EDGE)
	_pad(0, -41, width + 7, 69, 12, 7, panel)
	for side in [-1, 1]:
		var dx: float = side * (width / 2.0 - 28)
		_pad(dx, -41, 49, 49, 15, 24, DARK)
		_pad(dx, -41, 43, 43, 22, 21, EDGE)
		_pad(dx, -41, 36, 36, 24, 18, panel)
		for j in 15:
			var d := Vector2.from_angle(-0.72 + j * 0.326)
			var col := INK
			if side < 0:
				col = Color("e65c43") if j < 7 else Color("52baff")
			_bar(Vector2(dx,-41) + d * 25, Vector2(dx,-41) + d * 29, 2.0, 16, col)
		_pad(dx, -28, 2, 7, 25, 1, INK)
		var vent_width := width * 0.5 - 73
		var x := float(side) * (vent_width * 0.5 + 12)
		for j in 6:
			_pad(x, -18 - j * 8, vent_width, 3, 15, 1, KEY)
		_pad(x, -34, 16, 6, 18, 2, EDGE)
	var hazard := Color("ff4d41")
	_bar(Vector2(-8, -45), Vector2(8, -45), 2, 16, hazard)
	for side in [-1, 1]:
		_bar(Vector2(8 * side, -45), Vector2(0, -31), 2, 16, hazard)
	var result := _finish("CentreStack")
	result.position = mount
	result.rotation.x = 0.14
	return result


func _finish(label: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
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
