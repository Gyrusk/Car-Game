extends SceneTree
## Render documentation directly in Godot. No changes to saved settings.
var main: Node
var frame := 0

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs"))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func shot(id: String) -> void:
	root.get_texture().get_image().save_png("res://docs/"+id+".png")

func _process(_d: float) -> bool:
	frame += 1
	if frame == 3:
		main.menu_open = false
		main.menu.hide()
		main.settings.cam = 0
		main.atmo.set_time_mode(0)
		main.atmo.weather = 0
		main.atmo.tod = 10.0
		main.spawn_car(1,Vector2(-157.35,-140),0.0)
	if frame == 38:
		shot("city")
		main.spawn_car(5,Vector2(-157.35,-131),0.0)
		main.car.dt.ignition()
		main.hud.show()
	if frame == 72:
		shot("aro")
		main.hud.hide()
		main.spawn_car(6,Vector2(-157.35,-113),0.0)
		main.atmo.set_time_mode(4)
	if frame == 106:
		shot("night")
		main.atmo.set_time_mode(2)
		var t := 0.3
		var p: Vector2 = Vector2.from_angle(t)*main.world.ring_r(t)
		var v: Vector2 = Vector2.from_angle(t+0.005)*main.world.ring_r(t+0.005)-p
		main.spawn_car(7,p,atan2(v.x,v.y))
	if frame == 146:
		shot("dune")
	return frame > 146
