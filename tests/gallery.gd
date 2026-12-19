extends SceneTree
## Renders the documentation screenshot gallery into docs/gallery/*.jpg.
## Usage (needs a render window, not headless):
##   godot --path . --resolution 1600x900 -s tests/gallery.gd
## Optional user args: a filter substring, e.g. `-- car_ cockpit`
var main: Node
var out_dir := "res://docs/gallery/"
var filter := ""

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		filter = args[0]
	call_deferred("_run")

func _wait(n: int = 2) -> void:
	for i in n:
		await process_frame

func _wanted(name: String) -> bool:
	return filter == "" or name.find(filter) >= 0

func _save(name: String) -> void:
	if not _wanted(name):
		return
	await _wait(20) # allow the temporal history to settle after camera cuts
	var img := root.get_texture().get_image()
	var path := out_dir + name + ".jpg"
	img.save_jpg(path, 0.9)
	print("GALLERY ", name, " ", img.get_size())

func _place(idx: int, x: float, z: float, yaw: float) -> void:
	if main.car != null and int(main.settings["car"]) == idx and Vector2(main.car.px, main.car.pz).distance_to(Vector2(x, z)) < 1.0:
		main.car.place(x, z, yaw)
	else:
		main.spawn_car(idx, Vector2(x, z), yaw)
	main.menu_open = false
	main.menu.visible = false
	main.hud.visible = false
	main.car.set_view(0)
	main.car.dt.state = "running"
	main.car.dt.gear = 0
	main.car.dt.engine_w = main.car.dt.idle_rpm / main.car.dt.TO_RPM
	main.car._apply_transform()
	main.car.visual.sync(main.car, 0.016)

func _look_from(pos: Vector3, target: Vector3, fov: float) -> void:
	main.cam.global_position = pos
	main.cam.look_at(target, Vector3.UP)
	main.cam.fov = fov

func _env(time_idx: int, weather_idx: int, tod := -1.0) -> void:
	main.settings["time"] = time_idx
	main.settings["weather"] = weather_idx
	main.atmo.set_time_mode(time_idx)
	if tod >= 0.0:
		main.atmo.tod = tod
	main.atmo.weather = weather_idx
	main.atmo.overcast = 0.95 if weather_idx in [2, 3, 5] else (0.5 if weather_idx == 1 else 0.0)
	main.atmo.wet = 1.0 if weather_idx in [2, 3, 5] else 0.0
	for i in 2:
		main.atmo.update(0.25 if i == 0 else 0.02, main.car.global_position, main.cam.global_position)
	main.world.set_wet(main.atmo.wet)
	main.world.set_night(main.atmo.night)
	main.car.night = main.atmo.night
	main.traffic.set_atmosphere(main.atmo.night, main.atmo.wet)
	main.car.lights_on = main.atmo.night > 0.5 or weather_idx in [2, 3, 5]
	main.car.visual.sync(main.car, 0.016)

func _road_pose(x: float, z: float, lane_left := 2.4) -> Dictionary:
	var nr: Dictionary = main.world.nearest_road(x, z)
	var dir: Vector2 = nr["dir"]
	var pos: Vector2 = nr["pos"]
	var left := Vector2(dir.y, -dir.x)
	var p2: Vector2 = pos + left * lane_left
	return {"pos": p2, "yaw": atan2(dir.x, dir.y)}

func _run() -> void:
	await _wait(2)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	# let _ready finish
	await _wait(3)
	main.set_process(false)
	main.set_physics_process(false)
	main.atmo.apply_quality(0)
	main.hud.visible = false
	# ------------------------------------------------------------------ garage menu
	if _wanted("garage_menu"):
		main.spawn_car(6, Vector2(-157.35, -140.0), 0.0)
		main.car.set_view(0)
		main.car.dt.state = "running"
		main.car.dt.engine_w = main.car.dt.idle_rpm / main.car.dt.TO_RPM
		main.settings["car"] = 6
		main.menu.visible = true
		main.menu.open()
		main.menu.car_sel = 6
		main.menu.first = true
		main.menu_open = true
		main.hud.visible = false
		main._menu_user_orbit = 0.0
		var car = main.car
		var center := Vector3(car.px, main.world.height(car.px, car.pz) + float(car.spec["height"]) * 0.48, car.pz)
		var dist: float = float(car.spec["length"]) * 0.95 + 2.05
		var ang: float = car.yaw - 0.62
		var desired := center + Vector3(sin(ang) * dist, float(car.spec["height"]) * 0.34 + 1.05, cos(ang) * dist)
		desired.y = maxf(desired.y, main.world.height(desired.x, desired.z) + 1.1)
		main.cam.global_position = desired
		main.cam.look_at(center, Vector3.UP)
		main.cam.fov = 46.0
		main.atmo.tod = 10.0
		main.atmo.weather = 0
		main.atmo.overcast = 0.0
		main.atmo.wet = 0.0
		main.atmo.update(0.02, car.global_position, main.cam.global_position)
		main.world.set_night(main.atmo.night)
		await _save("garage_menu")
		main.menu.visible = false
		main.menu_open = false

	if _wanted("city_exam"):
		main.menu_open = false
		main.hud.visible = true
		main.spawn_car(1, main.road_test.START, 0.0)
		main.road_test.begin(main)
		_env(1, 0, 9.4)
		main.settings["cam"] = 0
		main._refresh_car_reflections()
		main.road_test.tick(main.car, 0.01)
		for _i in 100:
			main._update_camera(0.016)
		await _save("city_exam")
		main.road_test.finish("")
		main.hud.visible = false
	if filter in ["city_exam", "garage_menu"]:
		quit()
		return
	# ---------------------------------------------------------- vehicle gallery loop
	# Park the vehicle in a shaded street. Hide passing traffic for this
	# sequence so it cannot intersect the camera or the stationary car.
	var studio := {"pos": Vector2(-157.35, -140.0), "yaw": 0.0}
	main.traffic.visible = false
	for idx in main.cars.size():
		var s: Dictionary = main.cars[idx]
		var id: String = String(s["id"])
		# studio three-quarter exterior
		if _wanted("car_%s_front34" % id) or _wanted("car_%s_cockpit" % id) or _wanted("cockpit") or _wanted("wheel") or _wanted("rear") or _wanted("side") or _wanted("dashboard"):
			var p: Vector2 = studio["pos"]
			var yaw: float = float(studio["yaw"])
			_place(idx, p.x, p.y, yaw)
			main.car.lights_on = false
			_env(1, 0, 9.5)
			main._refresh_car_reflections()
			main.car._apply_transform()
			main.car.visual.sync(main.car, 0.016)
			# front 3/4 studio
			var cp: Vector3 = main.car.global_position
			var b := Basis(Vector3.UP, yaw)
			_look_from(cp + b * Vector3(2.85, 1.24, 5.05), cp + Vector3.UP * 0.74, 35.0)
			main.world.pedestrians.advance(0.0, Vector3(cp.x, 0.0, cp.z))
			await _save("car_%s_front34" % id)
			# cockpit view (HUD hidden for the interior showcase)
			main.car._apply_transform()
			main.car.set_view(3)
			main.cam.global_transform = main.car.global_transform * main.car.visual.get_view_transform(3, 2)
			main.cam.fov = 74.0
			_env(1, 0, 9.5)
			main._refresh_car_reflections()
			await _save("car_%s_cockpit" % id)
		# extra detail shots for a few representative cars
		if id in ["saffron_120", "dune_220d"]:
			_place(idx, studio["pos"].x, studio["pos"].y, studio["yaw"])
			_env(1, 0, 8.8)
			main.car._apply_transform()
			main.car.visual.sync(main.car, 0.016)
			var cp2: Vector3 = main.car.global_position
			var b2 := Basis(Vector3.UP, float(studio["yaw"]))
			# rear 3/4
			_look_from(cp2 + b2 * Vector3(-2.6, 1.45, -4.8), cp2 + Vector3.UP * 0.75, 38.0)
			await _save("car_%s_rear34" % id)
			# side
			_look_from(cp2 + b2 * Vector3(4.8, 1.15, 0.15), cp2 + Vector3.UP * 0.72, 36.0)
			await _save("car_%s_side" % id)
			# wheel close-up
			_look_from(cp2 + b2 * Vector3(1.9, 0.52, 2.15), cp2 + b2 * Vector3(0.8, 0.34, 1.28), 34.0)
			await _save("car_%s_wheel" % id)
			# dashboard view with HUD visible
			main.car.set_view(3)
			main.cam.global_transform = main.car.global_transform * main.car.visual.get_view_transform(3, 2)
			main.cam.fov = 74.0
			main.hud.visible = true
			main.hud.queue_redraw()
			await _save("car_%s_dashboard" % id)
			main.hud.visible = false

	main.traffic.visible = true
	if filter.begins_with("car_"):
		quit()
		return
	# ------------------------------------------------------------------ city & crowds
	_place(1, -157.35, -140.0, 0.0)
	_env(1, 0, 9.2)
	main.car._apply_transform()
	main.car.visual.sync(main.car, 0.016)
	main.world.pedestrians.advance(0.0, main.car.position)
	main.world.pedestrians.advance(0.2, main.car.position)
	var cp3: Vector3 = main.car.global_position
	_look_from(Vector3(-157.35, 2.75, -146.4), Vector3(-157.35, 1.15, -133.0), 62.0)
	main.hud.visible = true
	main.hud.queue_redraw()
	await _save("city_traffic")
	main.hud.visible = false
	# dense pedestrian area: camera near the pavement looking along the shops
	var people_pos := Vector3(-154.2, 1.62, -146.0)
	_look_from(people_pos, Vector3(-154.6, 1.25, -126.0), 52.0)
	await _save("pedestrians")

	# ------------------------------------------------------------------ highway
	var hp := _road_pose(560.0, 0.0, 4.2)
	_place(5, hp["pos"].x, hp["pos"].y, hp["yaw"])
	_env(2, 0, 13.4)
	main.car._apply_transform()
	main.car.visual.sync(main.car, 0.016)
	var cp4: Vector3 = main.car.global_position
	var bh := Basis(Vector3.UP, float(hp["yaw"]))
	_look_from(cp4 - bh.z * 9.0 + Vector3.UP * 3.6, cp4 + bh.z * 8.0 + Vector3.UP * 1.1, 66.0)
	await _save("highway")

	# ------------------------------------------------------------------ village & fields
	var vr: Dictionary = main.world.nearest_road(GameWorld.VILLAGE_C.x + 22.0, GameWorld.VILLAGE_C.y - 20.0)
	var vpos: Vector2 = vr["pos"] + Vector2(vr["dir"].y, -vr["dir"].x) * 2.2
	_place(4, vpos.x, vpos.y, atan2(vr["dir"].x, vr["dir"].y))
	_env(1, 0, 8.2)
	main.car._apply_transform()
	main.car.visual.sync(main.car, 0.016)
	var cp5: Vector3 = main.car.global_position
	var bv := Basis(Vector3.UP, main.car.yaw)
	_look_from(cp5 - bv.z * 8.0 + Vector3.UP * 3.1, cp5 + bv.z * 10.0 + Vector3.UP * 0.8, 64.0)
	await _save("village")

	# ------------------------------------------------------------------ ghat mountain road
	var ghat: PackedVector2Array = main.world._ghat_pts
	var gi: int = int(ghat.size() * 0.55)
	var gp: Vector2 = ghat[gi]
	var gnext: Vector2 = ghat[mini(gi + 3, ghat.size() - 1)]
	var gdir := (gnext - gp).normalized()
	var gpos: Vector2 = gp + Vector2(gdir.y, -gdir.x) * 2.0
	_place(7, gpos.x, gpos.y, atan2(gdir.x, gdir.y))
	_env(3, 0, 17.4)
	main.car._apply_transform()
	main.car.visual.sync(main.car, 0.016)
	var cp6: Vector3 = main.car.global_position
	var bg := Basis(Vector3.UP, main.car.yaw)
	_look_from(cp6 - bg.z * 8.2 + Vector3.UP * 3.0, cp6 + bg.z * 9.0 + Vector3.UP * 1.4, 64.0)
	await _save("mountain_road")

	# ------------------------------------------------------------------ night & rain
	_place(2, -157.35, -140.0, 0.0)
	_env(4, 0, 21.0)
	main.car._apply_transform()
	main.car.visual.sync(main.car, 0.016)
	var cp7: Vector3 = main.car.global_position
	_look_from(cp7 + Vector3(0.0, 2.7, -6.5), cp7 + Vector3(0.0, 1.1, 7.0), 62.0)
	main.hud.visible = true
	main.hud.queue_redraw()
	await _save("night_city")
	main.hud.visible = false
	# monsoon rain on the ring road
	var rp := _road_pose(720.0, 0.0, 3.2)
	var ringp: Vector2 = Vector2.from_angle(0.3) * main.world.ring_r(0.3)
	var ring2: Vector2 = Vector2.from_angle(0.315) * main.world.ring_r(0.315)
	var rdir := (ring2 - ringp).normalized()
	var rpos: Vector2 = ringp + Vector2(rdir.y, -rdir.x) * 3.5
	_place(6, rpos.x, rpos.y, atan2(rdir.x, rdir.y))
	_env(1, 3, 15.8)
	main.car._apply_transform()
	main.car.visual.sync(main.car, 0.016)
	var cp8: Vector3 = main.car.global_position
	var br := Basis(Vector3.UP, main.car.yaw)
	_look_from(cp8 - br.z * 8.6 + Vector3.UP * 3.0, cp8 + br.z * 10.0 + Vector3.UP * 1.0, 64.0)
	await _save("monsoon_ring")
	print("GALLERY DONE")
	quit()
