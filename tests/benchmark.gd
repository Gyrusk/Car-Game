extends SceneTree
## Fixed camera path with live traffic. Ignore startup and shader warmup.
var main: Node
var frame := 0
var last := 0
var times := []
var quality := 0
func _init():
	if OS.get_cmdline_user_args().size():
		quality = int(OS.get_cmdline_user_args()[0])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_dt):
	frame += 1
	if frame == 2:
		main.menu_open = false
		main.menu.hide()
		main.hud.show()
		main.settings.cam = 0
		main.atmo.apply_quality(quality)
		main.atmo.set_time_mode(0)
		main.atmo.tod = 10.0
		main.atmo.weather = 0
		main.spawn_car(1,Vector2(-157.35,-140),0.0)
	if frame>=40:
		main.car.pz = -140.0+(frame-40)*0.22
		main.atmo.tod = 10.0
	var now := Time.get_ticks_usec()
	if frame>40:
		times.append((now-last)/1000.0)
	last = now
	if frame==160:
		times.sort()
		print("Preset ",quality," ",root.size," mean FPS %.1f  median %.2f ms  p95 %.2f ms" % [120000.0/times.reduce(func(a,b): return a+b),times[60],times[113]]," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	return frame >=160
