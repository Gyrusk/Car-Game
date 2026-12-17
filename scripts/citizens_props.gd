extends RefCounted
## Shared meshes/materials for small pavement props that dress the crowd (chai tapri carts).

static var _ready := false
static var _box: BoxMesh
static var _cyl: CylinderMesh
static var _mats := {}

static func _init_assets() -> void:
	if _ready:
		return
	_ready = true
	_box = BoxMesh.new()
	_box.size = Vector3.ONE
	_cyl = CylinderMesh.new()
	_cyl.top_radius = 0.5
	_cyl.bottom_radius = 0.5
	_cyl.height = 1.0
	_cyl.radial_segments = 10
	_cyl.rings = 1
	_mats = {
		"wood": _mat("6e4526", 0.88, 0.0),
		"wood2": _mat("8a5a32", 0.85, 0.0),
		"steel": _mat("c3c9cd", 0.32, 0.75),
		"glass": _mat("cfe4ea", 0.12, 0.15),
		"tea": _mat("a8642a", 0.3, 0.0),
		"cloth": _mat("b82f2b", 0.8, 0.0),
		"dark": _mat("26221f", 0.7, 0.0),
		"brass": _mat("cf9b3a", 0.35, 0.65),
		"cream": _mat("efe3c8", 0.85, 0.0),
	}

static func _mat(hex: String, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	return m

static func _part(parent: Node3D, mesh: Mesh, mat: String, pos: Vector3, scale: Vector3, rot_z: float = 0.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mats[mat]
	mi.position = pos
	mi.rotation.z = rot_z
	mi.scale = scale
	parent.add_child(mi)

## Adds a small tea stall cart to `parent` at local position `pos` (pavement height already in pos.y).
static func chai_cart(parent: Node3D, pos: Vector3) -> void:
	_init_assets()
	var cart := Node3D.new()
	cart.name = "ChaiCart"
	cart.position = pos
	parent.add_child(cart)
	# cart body, counter, cloth trim
	_part(cart, _box, "wood", Vector3(0, 0.47, 0), Vector3(0.42, 0.56, 0.84))
	_part(cart, _box, "wood2", Vector3(0, 0.78, 0), Vector3(0.52, 0.05, 0.96))
	_part(cart, _box, "cloth", Vector3(-0.215, 0.56, 0), Vector3(0.02, 0.2, 0.84))
	_part(cart, _box, "wood", Vector3(0.0, 0.16, 0.42), Vector3(0.36, 0.32, 0.05))
	# two cart wheels on an axle across the width (axis along X) + hubs
	for wx in [-0.225, 0.225]:
		_part(cart, _cyl, "dark", Vector3(wx, 0.19, -0.06), Vector3(0.40, 0.055, 0.40), PI * 0.5)
		_part(cart, _cyl, "steel", Vector3(wx + signf(wx) * 0.03, 0.19, -0.06), Vector3(0.13, 0.02, 0.13), PI * 0.5)
	_part(cart, _cyl, "wood2", Vector3(0.0, 0.19, -0.06), Vector3(0.07, 0.48, 0.07), PI * 0.5)
	# legs at the push-handle end
	_part(cart, _box, "wood", Vector3(-0.0, 0.16, -0.40), Vector3(0.05, 0.32, 0.05))
	_part(cart, _box, "wood", Vector3(-0.0, 0.60, -0.44), Vector3(0.34, 0.04, 0.04))
	# kettle + tray + glasses
	_part(cart, _box, "steel", Vector3(0.04, 0.82, -0.2), Vector3(0.3, 0.03, 0.34))
	_part(cart, _cyl, "steel", Vector3(0.02, 0.92, -0.24), Vector3(0.17, 0.16, 0.17))
	_part(cart, _cyl, "steel", Vector3(0.02, 1.005, -0.24), Vector3(0.12, 0.025, 0.12))
	_part(cart, _box, "steel", Vector3(-0.07, 0.95, -0.24), Vector3(0.1, 0.03, 0.035))
	_part(cart, _cyl, "dark", Vector3(0.02, 1.03, -0.24), Vector3(0.03, 0.03, 0.03))
	# kettle on second burner
	_part(cart, _cyl, "steel", Vector3(0.03, 0.895, 0.03), Vector3(0.13, 0.11, 0.13))
	_part(cart, _cyl, "dark", Vector3(0.03, 0.955, 0.03), Vector3(0.025, 0.025, 0.025))
	# row of cutting-chai glasses
	for i in 4:
		var gz := 0.15 + i * 0.072
		_part(cart, _cyl, "glass", Vector3(-0.09, 0.85, gz), Vector3(0.05, 0.08, 0.05))
		_part(cart, _cyl, "tea", Vector3(-0.09, 0.845 + i * 0.001, gz), Vector3(0.04, 0.04, 0.04))
	# steel snack jar / biscuit tin
	_part(cart, _cyl, "brass", Vector3(0.09, 0.89, 0.33), Vector3(0.13, 0.17, 0.13))
	_part(cart, _cyl, "brass", Vector3(0.09, 0.98, 0.33), Vector3(0.14, 0.02, 0.14))
	# sign board facing the walkway (-X)
	var label := Label3D.new()
	label.text = "CHAI"
	label.font_size = 64
	label.pixel_size = 0.0022
	label.outline_size = 6
	label.modulate = Color("f7e8c4")
	label.outline_modulate = Color("3a1f12")
	label.position = Vector3(-0.222, 0.57, 0.02)
	label.rotation = Vector3(0, -PI * 0.5, 0)
	cart.add_child(label)
