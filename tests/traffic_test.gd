extends SceneTree
## Traffic + pedestrian system regression on the real map.
## Run: godot --headless --path . -s tests/traffic_test.gd --quit-after 1
func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var world := GameWorld.new()
	root.add_child(world)
	world.build()
	print("World built in %d ms, %d road polylines, %d building colliders" % [Time.get_ticks_msec() - t0, world.polylines.size(), world.boxes.size()])
	var traffic := preload("res://scripts/traffic.gd").new()
	root.add_child(traffic)
	traffic.build()
	var car := CarSim.new()
	root.add_child(car)
	car.setup(CarData.all()[0], world)
	car.place(-157.35, -140.0, 0.0)

	# ---------------- pedestrians: culling, movement, pause, anti-clone variety
	var people := world.pedestrians
	people.advance(0.0, car.position)
	assert(not people.nearby.is_empty(), "pedestrian blocks near spawn visible")
	assert(people.nearby.size() < people.blocks.size(), "distant pedestrian blocks culled")
	var walker: Node3D = null
	var total_entries := 0
	var kinds := {}
	for pair in people.nearby:
		for e in pair[1]:
			total_entries += 1
			var a = e[1]
			kinds[a.kind] = kinds.get(a.kind, 0) + 1
			if walker == null and int(a.kind) < 2 and e[0] is Node3D and e[0].is_visible_in_tree():
				var wp: Vector3 = pair[0].position + e[0].position
				if wp.distance_to(car.position) < 55.0:
					walker = e[0]
	assert(total_entries > 20, "city crowds populated near spawn")
	assert(walker != null, "found an animated walking pedestrian near spawn")
	var origin := walker.position
	people.advance(0.5, car.position)
	assert(origin.distance_to(walker.position) > 0.25, "pedestrian moves when advancing")
	var paused := walker.position
	people.advance(0.0, car.position)
	assert(paused.distance_to(walker.position) < 0.001, "pedestrians pause when delta is 0")
	people.advance(0.0, Vector3(900, 0, 900))
	assert(people.nearby.is_empty(), "pedestrians culled far from focus")
	print("Pedestrians OK: %d nearby actors, kinds %s, movement %.2f m/0.5 s" % [total_entries, kinds, origin.distance_to(walker.position)])

	# ---------------- traffic fleet: left-hand circuits, spacing, signals, placement
	assert(traffic.fleet.size() >= 150, "traffic fleet populated (%d)" % traffic.fleet.size())
	var min_gap_same_lane := 100.0
	var moved_min := 1e9
	var moved_max := 0.0
	var start_dist := []
	for npc in traffic.fleet:
		start_dist.append(npc.distance)
	var offroad := 0
	var stopped_at_red := 0
	for tick in 7200:
		traffic.tick(1.0 / 120.0, car)
		if tick % 4 == 0:
			for npc in traffic.fleet:
				var ahead = traffic.fleet[npc.ahead]
				# same-lane spacing (overtaking vehicles may pass using the adjacent lane)
				if npc.lane_offset > -1.05 and ahead.lane_offset > -1.05:
					var gap: float = fposmod(ahead.distance - npc.distance, npc.route.get_baked_length()) - npc.half_length - ahead.half_length
					min_gap_same_lane = minf(min_gap_same_lane, gap)
				if tick % 240 == 0:
					assert(world.surface_at(npc.pos.x, npc.pos.y) > 0.5, "traffic stays on paved roads")
					if npc.speed < 0.4:
						stopped_at_red += 1
		for i in traffic.fleet.size():
			pass
	for i in traffic.fleet.size():
		var npc = traffic.fleet[i]
		var adv: float = fposmod(npc.distance - start_dist[i], npc.route.get_baked_length())
		if adv > npc.route.get_baked_length() * 0.5:
			adv = npc.route.get_baked_length() - adv
		moved_min = minf(moved_min, adv)
		moved_max = maxf(moved_max, adv)
	print("Traffic OK: %d vehicles, min same-lane gap %.2f m, 60 s travel %.0f-%.0f m, stopped samples %d" % [traffic.fleet.size(), min_gap_same_lane, moved_min, moved_max, stopped_at_red])
	assert(min_gap_same_lane > 0.0, "same-lane vehicles never overlap")
	assert(moved_max > 100.0, "traffic actually drives around the city")
	assert(absf(car.pz + 140.0) < 0.05, "parked player is not pushed by traffic")

	# ---------------- collision response pushes player clear of a vehicle
	var first = traffic.fleet[0]
	car.place(first.pos.x + 0.2, first.pos.y, 0.0)
	traffic.resolve(car, first)
	assert(Vector2(car.px, car.pz).distance_to(first.pos) > 0.5, "collision resolution separates car and NPC")
	# ---------------- spot-check left-hand traffic on a straight: lanes near city street centers
	var on_road := 0
	for npc in traffic.fleet:
		if absf(absf(npc.pos.x) - 80.0) < 8.0 or absf(npc.pos.y + 80.0) < 8.0 or absf(absf(npc.pos.x) - 160.0) < 8.0 or absf(absf(npc.pos.y) - 160.0) < 8.0:
			on_road += 1
	print("Vehicles near 80 m / 160 m grid streets: ", on_road)
	quit()
