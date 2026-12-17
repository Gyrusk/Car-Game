extends Node3D
## Each pavement has a pair of walking lanes and stationary shoppers.
const Models = preload("res://scripts/models.gd")
const PEOPLE := ["indian-old-woman-in-sari","woman-in-traditional-sari","man-in-casual-clothes","young-man-in-white-t-shirt","woman-in-casual-clothes","middle-aged-man","woman-with-shopping-bags"]
var materials := []
var blocks := []
var nearby := []
var elapsed := 0.0
var previous := Vector3.INF

func _init() -> void:
	for id in PEOPLE:
		var mesh := Models.mesh(id)
		var bounds := mesh.get_aabb()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/walk.gdshader")
		mat.set_shader_parameter("clothes",mesh.surface_get_material(0).albedo_texture)
		mat.set_shader_parameter("origin",bounds.get_center()-Vector3.UP*bounds.size.y/2)
		mat.set_shader_parameter("height",bounds.size.y)
		materials.append(mat)

func populate(frame: Transform3D, park: bool) -> void:
	var block := Node3D.new()
	block.transform = frame
	block.visible = false
	add_child(block)
	var walkers := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1437+blocks.size()
	var speed := rng.randf_range(1.03,1.42)
	var offset := rng.randf_range(0,14)
	for i in (5 if park else 11):
		var kind := rng.randi_range(0,PEOPLE.size()-1)
		var mesh := Models.mesh(PEOPLE[kind])
		var height := rng.randf_range(1.57,1.84)
		var fit := Models.fit(mesh,mesh.get_aabb().size*(height/mesh.get_aabb().size.y))
		var model := MeshInstance3D.new()
		model.mesh = mesh
		model.material_override = materials[kind]
		model.lod_bias = 0.34
		model.visibility_range_end = 69.0
		block.add_child(model)
		if i<7:
			model.set_instance_shader_parameter("stride",0.65 if kind<2 else 1.0)
			walkers.append([model,fit,speed,offset+i*16.0])
		else:
			var pos := Vector3(8.03,0.205,[-19,-6,6,18][i-7]+rng.randf_range(-1.2,1.2))
			model.transform = Transform3D(Basis(Vector3.UP,rng.randf_range(1.0,2.1)),pos)*fit
	blocks.append([block,walkers])

func advance(delta: float, focus: Vector3) -> void:
	elapsed += delta
	if previous.distance_squared_to(focus)>36:
		previous = focus
		nearby.clear()
		for pair in blocks:
			var block: Node3D = pair[0]
			block.visible = block.position.distance_squared_to(focus)<10816
			if block.visible:
				nearby.append(pair)
	for pair in nearby:
		for walker in pair[1]:
			var model: MeshInstance3D = walker[0]
			var dist: float = elapsed*walker[2]+walker[3]
			var path := fposmod(dist,112.0)
			var z := 28.0-absf(path-56)
			var turn := smoothstep(55.35,56.65,path)-smoothstep(111.35,112.65,path)+1.0-smoothstep(-0.65,0.65,path)
			var x := lerpf(7.04,7.81,turn)
			model.transform = Transform3D(Basis(Vector3.UP,PI*turn),Vector3(x,0.21,z))*walker[1]
			model.set_instance_shader_parameter("phase",dist*TAU/1.22)
