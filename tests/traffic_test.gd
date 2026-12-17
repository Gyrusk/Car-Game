extends SceneTree
## Traffic, riders, world/vehicle collision and signal regression on the real map.
## Run: godot --headless --path . -s tests/traffic_test.gd --quit-after 1
const DT := 1.0 / 120.0
const WIDTHS := [2.55, 1.42, 0.82, 1.82, 1.78, 1.80, 1.84, 2.55]


func _sample_depth(world: GameWorld, c: CarSim) -> float:
	var rad: float = float(c.spec["width"]) * 0.5
	var half: float = float(c.spec["length"]) * 0.5 - rad
	var fwd := Vector2(sin(c.yaw), cos(c.yaw))
	var worst := 0.0
	for i in 5:
		var cc := Vector2(c.px, c.pz) + fwd * (-half + half * 0.5 * i)
		worst = maxf(worst, world.collide_circle(cc, rad).z)
	return worst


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
	var spawn := Vector2(-157.35, -140.0)
	car.place(spawn.x, spawn.y, 0.0)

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

	# ---------------- traffic fleet: riders, spawn clearance, spacing, signals, road keeping
	assert(traffic.fleet.size() >= 150, "traffic fleet populated (%d)" % traffic.fleet.size())
	var bike_count := 0
	var pillion_count := 0
	var near_riders := 0
	var near_pillion := 0
	var solo_bikes := 0
	for npc in traffic.fleet:
		var skels := 0
		for ch in npc.model.get_children():
			if ch is Skeleton3D:
				skels += 1
				assert(ch.get_node_or_null("Body") is MeshInstance3D, "traffic rider has posed body")
		if npc.kind == 2:
			bike_count += 1
			if skels == 0:
				solo_bikes += 1
			if skels >= 2:
				pillion_count += 1
			if npc.pos.distance_to(spawn) < 75.0 and npc.pos.y > spawn.y - 2.0 and absf(npc.pos.x - spawn.x) < 14.0:
				near_riders += 1
				if skels >= 2:
					near_pillion += 1
	assert(bike_count > 10, "traffic includes motorcycles (%d)" % bike_count)
	assert(solo_bikes == 0, "every traffic motorcycle carries a rider (%d solo)" % solo_bikes)
	assert(pillion_count > 0, "some traffic motorcycles carry a pillion")
	assert(near_riders >= 2, "rider-carrying motorcycles visible near spawn (%d)" % near_riders)
	assert(near_pillion >= 1, "a two-up motorcycle is visible near spawn")
	var nearest_spawn := 1e9
	var nearest_ahead := 1e9
	for npc in traffic.fleet:
		nearest_spawn = minf(nearest_spawn, npc.pos.distance_to(spawn))
		if absf(npc.pos.x - spawn.x) < 3.5 and npc.heading.y > 0.9 and npc.pos.y > spawn.y:
			nearest_ahead = minf(nearest_ahead, npc.pos.y - spawn.y)
	assert(nearest_spawn > 10.0, "no traffic spawned on top of the player (nearest %.1f m)" % nearest_spawn)
	assert(nearest_ahead > 16.0, "same-lane vehicle ahead of spawn is not too close (%.1f m)" % nearest_ahead)
	print("Riders OK: %d motorcycles, %d with pillion, near spawn %d (%d two-up), nearest spawn %.1f m, nearest same-lane ahead %.1f m" % [bike_count, pillion_count, near_riders, near_pillion, nearest_spawn, nearest_ahead])

	var min_gap_same_lane := 100.0
	var min_physical_gap := 100.0
	var physical_overlaps := 0
	var stopped_samples := 0
	var signal_violations := 0
	var min_signal_margin := 999.0
	var max_overtaking := 0
	var moved_min := 1e9
	var moved_max := 0.0
	var start_dist := []
	for npc in traffic.fleet:
		start_dist.append(npc.distance)
	for tick in 7200:
		traffic.tick(DT, car)
		if tick % 4 == 0:
			for i in traffic.fleet.size():
				var npc: Variant = traffic.fleet[i]
				var ahead: Variant = traffic.fleet[npc.ahead]
				if npc.lane_offset > -1.05 and ahead.lane_offset > -1.05:
					var gap: float = fposmod(ahead.distance - npc.distance, npc.length) - npc.half_length - ahead.half_length
					min_gap_same_lane = minf(min_gap_same_lane, gap)
				# physical overlap check against the next few vehicles in route order
				var j: int = npc.ahead
				for step in 4:
					if j == i:
						break
					var other: Variant = traffic.fleet[j]
					var l: float = npc.length
					var s: float = fposmod(other.distance - npc.distance + l * 0.5, l) - l * 0.5
					if s > 0.0:
						var lat: float = absf(npc.lane_offset - other.lane_offset)
						if lat < (WIDTHS[npc.kind] + WIDTHS[other.kind]) * 0.5 - 0.001:
							var pg: float = s - npc.half_length - other.half_length
							if pg < min_physical_gap:
								min_physical_gap = pg
							if pg <= 0.2:
								physical_overlaps += 1
					j = other.ahead
			if tick % 30 == 0 and tick >= 360:
				# stopped vehicles must keep their whole body outside the 6 m junction box
				for npc in traffic.fleet:
					if npc.speed > 0.35:
						continue
					var h: Vector2 = npc.heading
					if absf(h.x) < 0.98 and absf(h.y) < 0.98:
						continue
					var jx: float = roundf(npc.pos.x / 80.0) * 80.0
					var jz: float = roundf(npc.pos.y / 80.0) * 80.0
					var dx: float = jx - npc.pos.x
					var dz: float = jz - npc.pos.y
					# never stopped with the body centre inside a junction box
					assert(absf(dx) > 6.0 or absf(dz) > 6.0, "stopped vehicle centre is outside the junction box")
					# signal queues: red/amber holds must keep the whole body before 6 m + half length
					if traffic._signal_cap(npc) > 1.2:
						continue
					stopped_samples += 1
					var along: float = dx * h.x + dz * h.y
					if along <= 0.0:
						continue
					var lat: float = absf(-dx * h.y + dz * h.x)
					if lat > 5.5:
						continue
					var margin: float = along - (6.0 + npc.half_length)
					min_signal_margin = minf(min_signal_margin, margin)
					if margin <= 0.0:
						signal_violations += 1
			if tick % 240 == 0:
				var ot := 0
				for npc in traffic.fleet:
					assert(world.surface_at(npc.pos.x, npc.pos.y) > 0.5, "traffic stays on paved roads")
					assert(absf(npc.lane_offset) < 2.6, "traffic stays within the carriageway band")
					if npc.overtaking:
						ot += 1
				max_overtaking = maxi(max_overtaking, ot)
	for i in traffic.fleet.size():
		var npc = traffic.fleet[i]
		var adv: float = fposmod(npc.distance - start_dist[i], npc.route.get_baked_length())
		if adv > npc.route.get_baked_length() * 0.5:
			adv = npc.route.get_baked_length() - adv
		moved_min = minf(moved_min, adv)
		moved_max = maxf(moved_max, adv)
	print("Traffic OK: %d vehicles, min same-lane gap %.2f m, min physical gap %.2f m, 60 s travel %.0f-%.0f m, stopped samples %d, signal violations %d (min margin %.2f m), max overtaking %d" % [traffic.fleet.size(), min_gap_same_lane, min_physical_gap, moved_min, moved_max, stopped_samples, signal_violations, min_signal_margin, max_overtaking])
	assert(min_gap_same_lane > 0.2, "same-lane vehicles keep > 0.2 m bumper gap (%.2f)" % min_gap_same_lane)
	assert(min_physical_gap > 0.2, "no physical overlap between any vehicles (%.2f m)" % min_physical_gap)
	assert(physical_overlaps == 0, "no overlapping traffic pairs (%d samples)" % physical_overlaps)
	assert(signal_violations == 0, "signal queues stay outside the junction box (%d violations, min margin %.2f)" % [signal_violations, min_signal_margin])
	assert(moved_max > 100.0, "traffic actually drives around the city")
	assert(absf(car.pz + 140.0) < 0.05 and absf(car.px + 157.35) < 0.05, "parked player is not pushed by traffic")
	assert(car.impact < 0.001, "parked player at spawn is never hit (impact %.2f)" % car.impact)

	# ---------------- player-vs-traffic collision: bounded separation + mass impulse + NPC stop
	var target = traffic.fleet[0]
	var yaw_t := atan2(target.heading.x, target.heading.y)
	var side := Vector2(target.heading.y, -target.heading.x)
	car.place(target.pos.x + side.x * 0.30, target.pos.y + side.y * 0.30, yaw_t)
	car.u = 0.0; car.v = 0.0; car.r = 0.0; car.impact = 0.0
	var prev := Vector2(car.px, car.pz)
	var max_step := 0.0
	var total_sep := 0.0
	for k in 40:
		traffic.resolve(car, target)
		var cur := Vector2(car.px, car.pz)
		var stepd := cur.distance_to(prev)
		max_step = maxf(max_step, stepd)
		total_sep += stepd
		prev = cur
	var ct := traffic._deepest_contact(prev, car.yaw, float(car.spec["width"]), float(car.spec["length"]), target.pos, target.heading, target.half_length, target.radius)
	assert(max_step <= 0.085, "resolve separates smoothly without huge jumps (max %.4f m/call)" % max_step)
	assert(total_sep > 0.5, "overlap is actually resolved (%.2f m)" % total_sep)
	assert(ct.z <= 0.02, "player and vehicle end separated (depth %.3f)" % ct.z)

	var bus = null
	for npc in traffic.fleet:
		if npc.kind == 0:
			bus = npc
			break
	assert(bus != null, "fleet has a bus")
	bus.speed = 0.0; bus.stun = 0.0; bus.lane_offset = 0.0; bus.target_offset = 0.0
	var yaw_b := atan2(bus.heading.x, bus.heading.y)
	var car_half := float(car.spec["length"]) * 0.5
	car.place(bus.pos.x - bus.heading.x * (bus.half_length + car_half - 0.15), bus.pos.y - bus.heading.y * (bus.half_length + car_half - 0.15), yaw_b)
	car.u = 8.0; car.v = 0.0; car.r = 0.0; car.impact = 0.0
	prev = Vector2(car.px, car.pz)
	traffic.resolve(car, bus)
	var first_push := Vector2(car.px, car.pz).distance_to(prev)
	assert(first_push <= 0.085, "impact separation is bounded (%.3f m)" % first_push)
	assert(car.impact > 3.0, "moving impact is registered (%.2f)" % car.impact)
	assert(car.u < 4.0, "player loses normal velocity to the impulse (u %.2f)" % car.u)
	assert(car.u > -1.0, "no huge bounce (u %.2f)" % car.u)
	assert(bus.stun > 0.5 and bus.speed < 2.0, "hit NPC stops (stun %.2f, speed %.2f)" % [bus.stun, bus.speed])
	for k in 24:
		traffic.resolve(car, bus)
	ct = traffic._deepest_contact(Vector2(car.px, car.pz), car.yaw, float(car.spec["width"]), float(car.spec["length"]), bus.pos, bus.heading, bus.half_length, bus.radius)
	assert(ct.z <= 0.02, "impact overlap fully separated (depth %.3f)" % ct.z)
	print("Vehicle collision OK: static max step %.3f m, impact %.1f, car u %.2f m/s, bus stun %.1f, bus speed %.2f m/s" % [max_step, car.impact, car.u, bus.stun, bus.speed])

	# ---------------- world collision (P0): building, tree, boundary slide, no penetration
	var box: Rect2 = world.boxes[105]
	var z_clear := -138.0
	for cand in range(-148, -137):
		var zc := float(cand) + 0.5
		var clear := true
		for t in world.trees:
			if t.x > -157.5 and t.x < box.position.x + 0.2 and absf(t.y - zc) < 2.0:
				clear = false
				break
		if clear:
			z_clear = zc
			break
	car.place(-158.5, z_clear, PI * 0.5)
	car.dt.state = "running"; car.dt.gear = 2
	car.u = 15.0 / 3.6
	for i in 4: car.omega[i] = car.u / car.R
	car.dt.engine_w = car.dt.ratio() * car.u / car.R
	car.in_clutch = 0.0; car.impact = 0.0
	var max_depth := 0.0
	var max_imp := 0.0
	var entered_box := false
	for i in int(3.5 / DT):
		car.in_throttle = 0.7; car.in_brake = 0.0; car.in_steer = 0.0; car.in_clutch = 0.0
		car.physics_step(DT)
		max_depth = maxf(max_depth, _sample_depth(world, car))
		max_imp = maxf(max_imp, car.impact)
		if box.has_point(Vector2(car.px, car.pz)):
			entered_box = true
	assert(not entered_box, "player car never enters the building footprint")
	assert(max_depth < 0.12, "player car never penetrates collision geometry (max %.3f m)" % max_depth)
	assert(max_imp > 3.0 and max_imp < 25.0, "building impact recorded & bounded (%.1f m/s)" % max_imp)
	assert(absf(car.u) < 1.0, "car stops against the building (u %.2f)" % car.u)

	var tr: Vector3 = world.trees[463]
	car.place(tr.x, tr.y - 12.0, 0.0)
	car.dt.state = "running"; car.dt.gear = 2
	car.u = 20.0 / 3.6
	for i in 4: car.omega[i] = car.u / car.R
	car.dt.engine_w = car.dt.ratio() * car.u / car.R
	car.in_clutch = 0.0; car.impact = 0.0
	var min_tree := 1e9
	var tree_imp := 0.0
	for i in int(2.5 / DT):
		car.in_throttle = 0.7; car.in_brake = 0.0; car.in_steer = 0.0
		car.physics_step(DT)
		min_tree = minf(min_tree, Vector2(car.px, car.pz).distance_to(Vector2(tr.x, tr.y)))
		tree_imp = maxf(tree_imp, car.impact)
	assert(min_tree > tr.z + 0.4, "tree blocks the car (min center distance %.2f, r %.2f)" % [min_tree, tr.z])
	assert(tree_imp > 2.0, "tree impact recorded (%.1f)" % tree_imp)

	# slide along the map boundary: glancing hit must keep tangential speed
	car.place(988.0, -12.0, deg_to_rad(60.0))
	car.dt.state = "running"; car.dt.gear = 3
	car.u = 15.0
	for i in 4: car.omega[i] = car.u / car.R
	car.dt.engine_w = car.dt.ratio() * car.u / car.R
	car.in_clutch = 0.0; car.impact = 0.0
	var slide_depth := 0.0
	var max_x := -9999.0
	var max_speed := 0.0
	var slide_imp := 0.0
	for i in int(1.5 / DT):
		car.in_throttle = 0.5; car.in_brake = 0.0; car.in_steer = 0.0
		car.physics_step(DT)
		slide_depth = maxf(slide_depth, _sample_depth(world, car))
		max_x = maxf(max_x, car.px)
		max_speed = maxf(max_speed, Vector2(car.u * sin(car.yaw) + car.v * cos(car.yaw), car.u * cos(car.yaw) - car.v * sin(car.yaw)).length())
		slide_imp = maxf(slide_imp, car.impact)
	assert(slide_depth < 0.12, "no penetration while sliding along boundary (%.3f)" % slide_depth)
	assert(max_x < 999.0, "car stays inside the map boundary (max x %.2f)" % max_x)
	assert(car.pz > -12.0 + 5.0, "car slides along the wall instead of stopping dead (z travel %.1f m)" % (car.pz + 12.0))
	assert(max_speed < 20.0, "no huge bounce off wall (max speed %.1f m/s)" % max_speed)
	assert(slide_imp > 3.0, "glancing wall impact recorded (%.1f)" % slide_imp)
	print("World collision OK: building max depth %.3f m impact %.1f, tree dist %.2f m, boundary slide z %.1f m depth %.3f m impact %.1f" % [max_depth, max_imp, min_tree, car.pz + 12.0, slide_depth, slide_imp])

	# ---------------- corner yield regression: parked player on a bend is never hit
	var npc = null
	var npc_idx := -1
	for i in traffic.fleet.size():
		if traffic.fleet[i].kind == 6:
			npc = traffic.fleet[i]
			npc_idx = i
			break
	assert(npc != null, "found an SUV for corner yield test")
	var L: float = npc.length
	var best_c := 0.0
	var best_s := 0.0
	for k in 320:
		var s: float = L * k / 320.0
		var a: Vector2 = npc.route.sample_baked(s)
		var b: Vector2 = npc.route.sample_baked(fposmod(s + 2.0, L))
		var c: Vector2 = npc.route.sample_baked(fposmod(s + 4.0, L))
		var cr: float = absf((b - a).normalized().cross((c - b).normalized()))
		if cr > best_c:
			best_c = cr
			best_s = s
	var target_s: float = fposmod(best_s + 3.5, L)
	var lp: Vector2 = npc.route.sample_baked(target_s)
	var lnext: Vector2 = npc.route.sample_baked(fposmod(target_s + 0.6, L))
	var bend_yaw := atan2(lnext.x - lp.x, lnext.y - lp.y)
	car.place(lp.x, lp.y, bend_yaw)
	car.dt.state = "stalled"; car.dt.engine_w = 0.0
	car.u = 0.0; car.v = 0.0; car.r = 0.0; car.impact = 0.0
	var p0 := Vector2(car.px, car.pz)
	# clear the rest of this route off the test stretch and relink the circular order
	npc.distance = fposmod(target_s - 30.0, L)
	npc.speed = 9.0
	npc.lane_offset = 0.0; npc.target_offset = 0.0
	npc.overtaking = false; npc.merging = false; npc.pass_ahead_idx = -1
	npc.overtake_timer = 0.0; npc.blocker_time = 0.0; npc.blocked_recheck = 0.0; npc.stun = 0.0
	npc.update_pose(0.0)
	var members := []
	for j in traffic.fleet.size():
		if traffic.fleet[j].route == npc.route:
			members.append(j)
	var m_other := members.size() - 1
	var placed_k := 0
	for j in members:
		if j == npc_idx:
			continue
		var o = traffic.fleet[j]
		o.distance = fposmod(npc.distance + L * 0.5 + 20.0 + float(placed_k) * (L * 0.5 - 40.0) / maxf(1.0, float(m_other)), L)
		o.speed = 0.0; o.lane_offset = 0.0; o.target_offset = 0.0
		o.overtaking = false; o.merging = false; o.pass_ahead_idx = -1
		o.overtake_timer = 0.0; o.blocker_time = 0.0; o.stun = 0.0
		o.update_pose(0.0)
		placed_k += 1
	members.sort_custom(func(a, b): return traffic.fleet[a].distance < traffic.fleet[b].distance)
	var mn: int = members.size()
	for k in mn:
		traffic.fleet[members[k]].ahead = members[(k + 1) % mn]
		traffic.fleet[members[k]].behind = members[(k - 1 + mn) % mn]
	var min_center := 1e9
	var max_disp := 0.0
	var corner_impact := 0.0
	for i in int(9.0 / DT):
		car.in_throttle = 0.0; car.in_brake = 1.0; car.in_clutch = 1.0; car.in_steer = 0.0
		car.physics_step(DT)
		traffic.tick(DT, car)
		min_center = minf(min_center, Vector2(car.px, car.pz).distance_to(npc.pos))
		max_disp = maxf(max_disp, Vector2(car.px, car.pz).distance_to(p0))
		corner_impact = maxf(corner_impact, car.impact)
	assert(max_disp < 0.02, "corner-parked player is not displaced (%.3f m)" % max_disp)
	assert(corner_impact < 0.01, "no contact on corner yield (impact %.2f)" % corner_impact)
	assert(min_center > 4.0, "NPC stops behind corner-parked player (min center %.2f m)" % min_center)
	assert(npc.speed < 1.0, "NPC actually stops for player on bend (%.1f km/h)" % (npc.speed * 3.6))
	print("Corner yield OK: bend at %s, min center %.2f m, player displacement %.3f m, impact %.2f" % [str(lp), min_center, max_disp, corner_impact])

	# ---------------- spot-check left-hand traffic on a straight: lanes near city street centers
	var on_road := 0
	for npc2 in traffic.fleet:
		if absf(absf(npc2.pos.x) - 80.0) < 8.0 or absf(absf(npc2.pos.y) - 80.0) < 8.0 or absf(absf(npc2.pos.x) - 160.0) < 8.0 or absf(absf(npc2.pos.y) - 160.0) < 8.0:
			on_road += 1
	print("Vehicles near 80 m / 160 m grid streets: ", on_road)
	quit()
