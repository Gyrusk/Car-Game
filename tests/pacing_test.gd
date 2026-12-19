extends SceneTree

const Game = preload("res://scripts/main.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	for hz in [60.0, 75.0, 120.0, 144.0, 199.998, 240.0]:
		for mode in 4:
			var cap := Game.pacing_limit(mode, hz)
			assert(cap > 0 and cap < hz)
	assert(Game.pacing_limit(0, 200.0) == 72)
	assert(Game.pacing_limit(3, 200.0) == 188)
	assert(Game.pacing_limit(4, 144.0) == 0)
	assert(Game.pacing_limit(5, 144.0) == 0)
	assert(Game.pacing_limit(1, -1.0) == 60)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.menu_open = false
	game.menu.hide()
	for preset in [1, 2, 0]:
		game.atmo.apply_quality(preset)
		await process_frame
		var asphalt: Texture2D = game.world.road_mat.get_shader_parameter("asphalt")
		assert(asphalt.resource_path.contains("/tex4k/" if preset == 0 else "/tex2k/"))
		assert(game.atmo.env.ssr_enabled == (preset == 0))
	for key in ["office017", "office018A"]:
		assert(game.world.mats[key].get_shader_parameter("facade") != null)
	game.settings["pacing"] = 0
	for i in 6:
		assert(game.menu._row_model("pacing", false).value == Game.PACING_NAMES[i])
		game.menu._adjust("pacing", 1)
	assert(game.settings.pacing == 0)
	for mode in 7:
		game.settings.cam = mode
		await physics_frame
		await process_frame
		game._update_camera(0.012)
		assert(game.cam.global_transform.is_finite())
		if mode < 2:
			# A stale camera position must not pull the car off target.
			var pos: Vector3 = game.cam.global_position
			game.cam_pos += Vector3(4, 0, 0)
			game._update_camera(0.005)
			assert(game.cam.global_position.distance_to(pos) < 0.05)
	print("PASS quality changes, facades, pacing limits, menu cycling and seven driving cameras")
	quit()
