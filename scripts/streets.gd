extends Node3D
## Each frontage uses local +X from road into block, +Z along traffic.
const SHOPS := ["Udupi Tiffins","Metro Medicals","NANDINI MILK","Sri Sai Tyres","Chai Corner","Kaveri Silks","Fresh Mandi","Ravi Mobiles","Bengaluru Bakery","India Post"]
const PAINT := ["b43324","007863","1764a1","253248","ce5023","932654","488328","293e83","a65329","cf2922"]
const Models = preload("res://scripts/models.gd")
var world: GameWorld
var bulbs := []
var transforms := []
var colors := []
var frame := Transform3D.IDENTITY
var rng := RandomNumberGenerator.new()

func box(x: float,y: float,z: float,w: float,h: float,d: float,color: String) -> void:
	transforms.append(frame * Transform3D(Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z)))
	colors.append(Color(color))

func obstacle(x: float,z: float,w: float,d: float) -> void:
	var p := frame*Vector3(x,0,z)
	var size := (frame.basis*Vector3(w,0,d)).abs()
	world.boxes.append(Rect2(p.x-size.x/2,p.z-size.z/2,size.x,size.z))

func signboard(title: String, pos: Vector3, angle: float, size: float) -> void:
	var label := Label3D.new()
	label.text = title
	label.font_size = 64
	label.pixel_size = size/64
	label.outline_size = 4
	label.visibility_range_end = 105
	label.transform = frame*Transform3D(Basis(Vector3.UP,angle),pos)
	add_child(label)

func build(w: GameWorld) -> void:
	world = w
	rng.seed = 8734
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = load("res://assets/grey_plaster_diff.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/grey_plaster_nor_gl.jpg")
	mat.roughness_texture = load("res://assets/grey_plaster_rough.jpg")
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE*0.3
	var cube := BoxMesh.new()
	for i in 6:
		for j in 6:
			var center := Vector3(-200+80*i,0,-200+80*j)
			for side in 4:
				var axes := Basis(Vector3.UP, side*PI/2)
				frame = Transform3D(axes,center-axes.x*40)
				frontage(Vector2i(i,j) in w.park_blocks)
				var batch := world._multimesh(cube,transforms,colors,mat)
				batch.visibility_range_end = 180
				transforms.clear()
				colors.clear()
	w.shop_glow.emission_enabled = true
	w.shop_glow.emission = Color("ffbc65")
	w._multimesh(cube,bulbs,[],w.shop_glow)

func frontage(park: bool) -> void:
	box(8.3,0.1,0,4.5,0.2,67.8,"b6a393")
	for k in 48:
		box(6.08,0.16,(k-23.5)*1.4,0.24,0.25,1.4,"252629" if k%2 else "ffc239")
	for k in 6:
		box(0.55+k*0.9,0.14,31,0.47,0.015,2.6,"e6e0cd")
	box(2.85,0.14,28.8,5,0.015,0.32,"efe6d1")
	if absf(frame.origin.x)<235 and absf(frame.origin.z)<235 and rng.randf()<0.46:
		var district := "MG Road" if frame.origin.z<0 else "City Market"
		box(6.5,3.15,23,0.14,6.3,0.14,"455461")
		obstacle(6.5,23,0.15,0.15)
		box(4.35,6.2,23,4.4,0.12,0.12,"455461")
		box(3.45,5.76,23,4.9,1.5,0.12,"e6ede3")
		box(3.45,5.76,22.91,4.76,1.36,0.08,"00614c")
		signboard(district+"   ↑",Vector3(3.45,5.86,22.84),PI,0.52)
		signboard("KEEP  LEFT",Vector3(3.45,5.3,22.84),PI,0.21)
	for z in [-29,-10,11,29]:
		var p := frame*Vector3(8.35,0,z)
		world._add_tree_at(p.x,p.z)
	for z in [-28,0,28]:
		box(6.7,3.7,z,0.15,7.4,0.15,"63594d")
		box(6.7,7,z,1.5,0.09,0.1,"302c29")
		obstacle(6.7,z,0.15,0.15)
	for x in [6.15,6.7,7.25]:
		box(x,7.09,0,0.032,0.032,56,"261e1e")
	if park:
		box(10,0.48,0,0.6,0.95,56,"416031")
		obstacle(10,0,0.6,56)
		return
	for z in [-21,-7,7,21]:
		var kind: String = ["indian-house","indian-kirana-grocery-shop","indian-market-shop-row","indian-market-shop-row"][rng.randi()%4]
		var h := rng.randf_range(7.5,11.0) if kind=="indian-house" else rng.randf_range(5.4,7.1)
		var pose := frame*Transform3D(Basis(Vector3.UP,-PI/2),Vector3(12.55,-0.16,z))
		Models.place(self,kind,Vector3(13.85,h,7.6),pose,195)
		obstacle(12.55,z,7.6,13.85)
		if kind == "indian-house":
			continue
		var idx := rng.randi_range(0,SHOPS.size()-1)
		box(8.82,h-0.76,z,0.28,1.13,10.4,PAINT[idx])
		signboard(SHOPS[idx],Vector3(8.65,h-0.76,z),-PI/2,0.73)
		bulbs.append(frame*Transform3D(Basis.from_scale(Vector3(0.12,0.065,10.4)),Vector3(8.66,h-1.32,z)))
