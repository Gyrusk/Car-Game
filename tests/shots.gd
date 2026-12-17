extends SceneTree
## Renders the game and saves screenshots to tests/shots/. Not headless.

var main: Node
var frame := 0
var plan := {
	100: "start", 170: "shot:noon_chase", 175: "cam:3", 230: "shot:cockpit",
	235: "car:4", 300: "shot:hyper",
	305: "car:2|ring|time:3", 400: "shot:sunset",
	405: "time:4|city|lights", 520: "shot:night_city",
	525: "car:1|time:2|weather:2|ring", 640: "shot:rain",
	645: "weather:0|time:1|lake|car:3", 760: "shot:lake",
	765: "cam:1", 830: "shot:pickup_far",
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/shots"))
	var scene: PackedScene = load("res://main.tscn")
	main = scene.instantiate()
	root.add_child(main)


func _place_ring(t: float) -> void:
	var w: GameWorld = main.world
	var p := Vector2(cos(t), sin(t)) * w.ring_r(t)
	var p2 := Vector2(cos(t + 0.01), sin(t + 0.01)) * w.ring_r(t + 0.01)
	var d := (p2 - p).normalized()
	main.car.place(p.x, p.y, atan2(d.x, d.y))
	main.cam_yaw = main.car.yaw


func _do(cmd: String) -> void:
	for c in cmd.split("|"):
		var kv := c.split(":")
		match kv[0]:
			"start":
				main.settings["time"] = 2
				main.apply_settings()
				main.close_menu()
				main.car.dt.ignition()
			"shot":
				root.get_viewport().get_texture().get_image().save_png("res://tests/shots/%s.png" % kv[1])
			"cam":
				main.settings["cam"] = int(kv[1])
			"car":
				main.settings["cam"] = 0
				main.change_car(int(kv[1]))
			"time":
				main.settings["time"] = int(kv[1])
				main.apply_settings()
			"weather":
				main.settings["weather"] = int(kv[1])
				main.apply_settings()
				main.atmo.overcast = 0.9 if int(kv[1]) == 2 else 0.0
				main.atmo.wet = 1.0 if int(kv[1]) == 2 else 0.0
			"ring":
				_place_ring(0.3)
			"city":
				main.car.place(-84.0, -120.0, 0.0)
				main.cam_yaw = 0.0
			"lights":
				main.car.lights_on = true
			"lake":
				var c2: Vector2 = GameWorld.LAKE_C + Vector2(150, -150)
				var dir := (GameWorld.LAKE_C - c2).normalized()
				main.car.place(c2.x, c2.y, atan2(dir.x, dir.y))
				main.cam_yaw = main.car.yaw


func _process(_d: float) -> bool:
	frame += 1
	if plan.has(frame):
		_do(plan[frame])
	return frame > 840
