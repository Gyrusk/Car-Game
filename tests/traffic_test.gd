extends SceneTree
func _init() -> void:
	var world := GameWorld.new()
	root.add_child(world)
	world.build()
	var traffic := preload("res://scripts/traffic.gd").new()
	root.add_child(traffic)
	traffic.build()
	var car := CarSim.new()
	root.add_child(car)
	car.setup(CarData.all()[0],world)
	car.place(-157.35,-140,0)
	var people := world.pedestrians
	people.advance(0,car.position)
	assert(not people.nearby.is_empty() and people.nearby.size()<people.blocks.size())
	var walker: MeshInstance3D = people.nearby[0][1][0][0]
	var origin := walker.position
	people.advance(0.5,car.position)
	assert(origin.distance_to(walker.position)>0.3)
	var paused := walker.position
	people.advance(0,car.position)
	assert(paused==walker.position)
	people.advance(0,Vector3(900,0,900))
	assert(people.nearby.is_empty())
	print("Pedestrian movement, pause and distance culling passed")
	var min_gap := 100.0
	for tick in 7200:
		traffic.tick(1.0/120,car)
		for npc in traffic.fleet:
			var ahead = traffic.fleet[npc.ahead]
			var gap: float = fposmod(ahead.distance-npc.distance,npc.route.get_baked_length())-npc.half_length-ahead.half_length
			min_gap = minf(min_gap,gap)
			if tick%240==0:
				assert(world.surface_at(npc.pos.x,npc.pos.y)>0.5)
	print(traffic.fleet.size()," vehicles, minimum gap ",min_gap," player ",car.px,", ",car.pz)
	assert(min_gap>0 and absf(car.pz+140)<0.05)
	var first = traffic.fleet[0]
	car.place(first.pos.x+0.2,first.pos.y,0)
	traffic.resolve(car,first)
	assert(Vector2(car.px,car.pz).distance_to(first.pos)>0.5)
	quit()
