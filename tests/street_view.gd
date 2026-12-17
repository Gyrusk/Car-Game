extends SceneTree
var main: Node
var frame := 0
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/shots"))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_dt: float) -> bool:
	frame += 1
	if frame == 18:
		root.get_texture().get_image().save_png("res://tests/shots/street_menu.png")
	if frame == 20:
		main.menu_open = false
		main.menu.hide()
		main.settings.cam = 0
		main.atmo.set_time_mode(0)
		main.car.dt.ignition()
	if frame == 80:
		root.get_texture().get_image().save_png("res://tests/shots/street.png")
	if frame == 81:
		main.hud.show()
		main.atmo.set_time_mode(4)
	if frame == 115:
		root.get_texture().get_image().save_png("res://tests/shots/street_night.png")
	return frame > 115
