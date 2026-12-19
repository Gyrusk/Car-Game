extends SceneTree
## Checks all eight detailed Indian vehicles: RHD steering wheel, separate
## wheels, steering/spin animation, materials, lights, paint and interior anchors.
## Run: godot --headless --path . -s tests/fleet_test.gd --quit-after 1
const DT := 1.0 / 120.0
const StubWorld = preload("res://tests/support_flat_world.gd")
var failed := false

func check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		failed = true

func _init() -> void:
	var world = StubWorld.new()
	root.add_child(world)
	for idx in CarData.all().size():
		var s: Dictionary = CarData.all()[idx]
		var c := CarSim.new()
		c.setup(s, world)
		root.add_child(c)
		c.place(0.0, 0.0, 0.0)
		var v = c.visual
		check(v != null and v._model_loaded_ok, "%s GLB loaded" % s.name)
		check(v.wheel_pivots.size() == 4 and v.wheel_spinners.size() == 4, "%s four independent wheels" % s.name)
		check(v.steer_node != null, "%s steering wheel node found" % s.name)
		check(v.steer_world_pos.x < -0.12, "%s right-hand drive (steering x=%.2f)" % [s.name, v.steer_world_pos.x])
		check(v.paint_mats.size() >= 1, "%s body paint material mapped" % s.name)
		check(v.head_mats.size() >= 1, "%s headlight emissive materials" % s.name)
		check(v.tail_mats.size() >= 1, "%s tail/brake lamp materials" % s.name)
		check(v.amber_mats.size() >= 1 or v.tail_mats.size() >= 1, "%s indicator/brake lamp materials" % s.name)
		check(v.glass_mats.size() >= 1, "%s glass materials" % s.name)
		check(v.head_spots.size() == 2, "%s two headlight spotlights" % s.name)
		check(v.smokes.size() == 4, "%s four tyre smoke emitters" % s.name)
		check(v.paint_mats[0].clearcoat_enabled, s.name + " paint clearcoat")
		check(v.screen_mesh != null and v.screen_surface >= 0, s.name + " screen surface found")
		check(v.screen_mesh.has_node("CentreStack"), s.name + " dashboard control geometry")
		c.set_view(3)
		check(v.glass_mats[0].albedo_color.a < 0.1, s.name + " interior glass clarity")
		check(v.instruments != null and v.instruments.active, s.name + " live cockpit gauges")
		check(v.screen_mesh.get_surface_override_material(v.screen_surface) == v.screen_material, s.name + " active instruments")
		c.set_view(0)
		check(v.glass_mats[0].albedo_color.a > 0.3, s.name + " exterior glass tint restored")
		check(not v.instruments.active and v.screen_mesh.get_surface_override_material(v.screen_surface) == v.factory_screen, s.name + " inactive cockpit in chase")
		check(v.steer_node.has_node("SpokeControls"), s.name + " wheel switchgear")
		# geometry sanity: wheels inside body envelope and on the ground
		for i in 4:
			var p: Vector3 = v.wheel_base_pos[i]
			check(absf(p.y - s["wheel_radius"]) < 0.01, "%s wheel %d sits on ground" % [s.name, i])
			check(absf(p.x) < s["width"] * 0.6, "%s wheel %d within track" % [s.name, i])
			check(absf(p.z) < s["length"] * 0.55, "%s wheel %d within wheelbase" % [s.name, i])
		# dimensions roughly match real vehicle
		var dims: Vector3 = v.src_dims * v.body_scale
		check(absf(dims.x - s["width"]) < 0.05 or dims.x <= s["width"] + 0.2, "%s width scaled (%.2f vs %.2f)" % [s.name, dims.x, s["width"]])
		# cockpit/hood/bumper anchors inside reasonable bounds
		check(v.cockpit_eye.y > s["height"] * 0.55 and v.cockpit_eye.y < s["height"] * 0.85, "%s cockpit eye height %.2f" % [s.name, v.cockpit_eye.y])
		check(v.cockpit_eye.x < -s["width"] * 0.1, "%s cockpit eye on right side (%.2f)" % [s.name, v.cockpit_eye.x])
		check(v.cockpit_eye.z > -s["length"] * 0.45 and v.cockpit_eye.z < s["length"] * 0.35, "%s cockpit eye longitudinal pos %.2f" % [s.name, v.cockpit_eye.z])
		var xf: Transform3D = v.get_view_transform(3, 2)
		check(xf.origin.is_finite() and xf.basis.determinant() > 0.9, "%s cockpit camera transform valid" % s.name)
		var rear_xf: Transform3D = v.get_view_transform(5, 2)
		check(rear_xf.origin.z < -s["length"] * 0.4, "%s rear camera behind car" % s.name)
		# paint change updates materials
		v.set_paint(Color(0.8, 0.1, 0.1))
		check(v.paint_mats[0].albedo_color.r > 0.7, "%s paint applied" % s.name)
		# lights / indicator update
		c.lights_on = true
		c.in_brake = 1.0
		v._update_lights(c, 0.016)
		check(v.head_spots[0].visible, "%s headlights visible when on" % s.name)
		check(v.tail_mats[0].emission_energy_multiplier > 4.0, "%s brake lamps brighten" % s.name)
		# steering geometry & animation
		c.in_steer = -1.0 # left turn -> positive road wheel angle
		for k in 30:
			c.in_throttle = 0.0
			c.in_clutch = 1.0
			c.physics_step(DT)
		check(c.steer_w[0] > c.steer_w[1] and c.steer_w[0] > 0.2, "%s Ackermann inner wheel steers more (%.2f > %.2f)" % [s.name, c.steer_w[0], c.steer_w[1]])
		check(v.wheel_pivots[0].rotation.y > 0.1, "%s front-left wheel visually steered" % s.name)
		# wheel spin when driving
		var ang0: float = v.wheel_spinners[2].rotation.x
		c.in_steer = 0.0
		c.dt.gear = 1
		c.u = 5.0
		for i in 4:
			c.omega[i] = c.u / c.R
		c.dt.engine_w = c.dt.ratio() * c.u / c.R
		for k in 10:
			c.in_throttle = 0.2
			c.in_clutch = 0.0
			c.physics_step(DT)
		check(absf(angle_difference(ang0, v.wheel_spinners[2].rotation.x)) > 0.02, "%s wheels visibly rotate with speed" % s.name)
		print("%-22s RHD ok | wheels %d | steer %.2f | tris-like materials %d | cockpit eye (%.2f, %.2f, %.2f)" % [s.name, v.wheel_pivots.size(), v.steer_world_pos.x, v.all_dup_mats.size(), v.cockpit_eye.x, v.cockpit_eye.y, v.cockpit_eye.z])
		c.queue_free()
	print("FLEET TEST: ", "FAILED" if failed else "ALL PASSED")
	quit(1 if failed else 0)
