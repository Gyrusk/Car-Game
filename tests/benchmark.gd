extends SceneTree
## Fixed-path live-traffic benchmark.
## Usage (windowed or fullscreen, not headless):
##   godot --path . --fullscreen --resolution 1920x1080 -s tests/benchmark.gd -- <quality 0|1|2> <day|night|rain|monsoon> [chase|cockpit] [frames] [pacing index 0-5, default 5]
## Reports mean FPS, 1% low, median, p95/p99 frame time, draw calls, primitives, memory.
var main: Node
var frame := 0
var last_us := 0
var times: Array[float] = []
var warmup := 90
var measured := 540
var pacing := 5
var quality := 0
var scenario := "day"
var cockpit := false
var _physics_off := false

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		quality = int(args[0])
	if args.size() > 1:
		scenario = String(args[1])
	if args.size() > 2:
		cockpit = args[2] == "cockpit"
	if args.size() > 3:
		measured = clampi(int(args[3]), 120, 7200)
	if args.size() > 4:
		pacing = int(args[4])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _setup() -> void:
	main.menu_open = false
	main.menu.hide()
	main.hud.visible = main.settings.get("hud", 0) != 2
	main.settings["cam"] = 3 if cockpit else 0
	main.settings["gfx"] = quality
	main.settings["pacing"] = pacing
	main.settings["time"] = 1
	main.settings["weather"] = 0
	main.apply_settings()
	main.atmo.set_time_mode(0)
	main.atmo.tod = 10.0
	match scenario:
		"night":
			main.atmo.time_mode = 4
			main.atmo.tod = 22.5
			main.settings["weather"] = 0
		"rain":
			main.settings["weather"] = 2
			main.atmo.weather = 2
			main.atmo.wet = 1.0
			main.atmo.overcast = 0.9
		"monsoon":
			main.settings["weather"] = 3
			main.atmo.weather = 3
			main.atmo.wet = 1.0
			main.atmo.overcast = 1.0
		"fog":
			main.settings["weather"] = 4
			main.atmo.weather = 4
	main.atmo.apply_quality(quality)
	main.spawn_car(0, Vector2(-157.35, -140.0), 0.0)
	main.car.dt.state = "running"
	main.car.lights_on = scenario in ["night", "rain", "monsoon", "fog"]
	main.car.dt.engine_w = main.car.dt.idle_rpm / main.car.dt.TO_RPM
	_physics_off = true

func _process(_dt: float) -> bool:
	frame += 1
	if frame == 3:
		_setup()
		last_us = Time.get_ticks_usec()
		return false
	if frame >= 3:
		if _physics_off:
			# scripted camera/car path: drive down the main city street, then turn
			var t := (frame - 3) * 0.22
			var pz := -140.0 + t
			if t < 240.0:
				main.car.px = -157.35
				main.car.pz = pz
				main.car.yaw = 0.0
			else:
				# curve toward the next junction to vary the view
				var k := t - 240.0
				main.car.px = -157.35 + sin(k * 0.012) * 3.0
				main.car.pz = pz
				main.car.yaw = sin(k * 0.012) * 0.08
			main.car._apply_transform()
		var now := Time.get_ticks_usec()
		var ms := (now - last_us) / 1000.0
		last_us = now
		if frame >= warmup:
			times.append(ms)
	if times.size() >= measured:
		times.sort()
		var sum := 0.0
		for t in times:
			sum += t
		var avg_ms: float = sum / times.size()
		var mean_fps: float = 1000.0 / avg_ms
		var n1: int = maxi(1, int(times.size() * 0.01))
		var worst := 0.0
		for i in n1:
			worst += times[times.size() - 1 - i]
		var low1_fps: float = 1000.0 / (worst / n1)
		var med_ms: float = times[int(times.size() * 0.5)]
		var p95: float = times[int(times.size() * 0.95)]
		var p99: float = times[int(times.size() * 0.99)]
		var draws: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var prims: float = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var vmem: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		var tmem: float = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
		var smem: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		var proc_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var phys_ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		var out := "BENCH quality=%d scenario=%s frames=%d mean_fps=%.1f low1_fps=%.1f median_ms=%.2f p95_ms=%.2f p99_ms=%.2f draws=%d primitives=%d vram_mb=%.0f tex_mb=%.0f static_mb=%.0f process_ms=%.2f physics_ms=%.2f" % [quality, scenario, times.size(), mean_fps, low1_fps, med_ms, p95, p99, int(draws), int(prims), vmem, tmem, smem, proc_ms, phys_ms]
		print("DISPLAY hz=", main._refresh, " cap=", Engine.max_fps, " sync=", DisplayServer.window_get_vsync_mode())
		print(out)
		var fa := FileAccess.open("res://.work/bench_last.txt", FileAccess.WRITE)
		if fa:
			fa.store_line(out)
			fa.close()
		return true
	return false
