extends RefCounted
## Shared single-mesh glTF props. Fit the contact plane to local y=0.
static var cache := {}

static func mesh(id: String) -> Mesh:
	if not cache.has(id):
		var scene: PackedScene = load("res://assets/" + id + ".glb")
		var root := scene.instantiate()
		var source: MeshInstance3D = root.find_children("*","MeshInstance3D")[0]
		cache[id] = source.mesh
		root.free()
	return cache[id]

static func fit(m: Mesh, dimensions: Vector3) -> Transform3D:
	var bounds := m.get_aabb()
	var scale := dimensions / bounds.size
	var base := bounds.get_center()
	base.y = bounds.position.y
	return Transform3D(Basis.from_scale(scale),-base*scale)

static func place(parent: Node3D, id: String, dimensions: Vector3, pose: Transform3D, distance: float) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh(id)
	model.transform = pose * fit(model.mesh,dimensions)
	if distance>0:
		model.lod_bias = 0.42 if id in ["island_tree_02","palm-tree"] else 0.68
		model.visibility_range_end = distance
		model.visibility_range_end_margin = 6.0
	parent.add_child(model)
	return model
