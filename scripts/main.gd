extends Node3D

const CFG := "user://settings.cfg"
const CAM_NAMES := ["Chase camera", "Far chase camera", "Hood camera", "Cockpit camera", "Bumper camera", "Rear camera", "Cinematic camera"]
const SEAT_NAMES := ["Low & far", "Low", "Standard", "High & close"]
const FOV_NAMES := ["62 deg", "68 deg", "74 deg", "80 deg", "86 deg"]
const FOV_VALUES := [62.0, 68.0, 74.0, 80.0, 86.0]
const HUD_NAMES := ["Full HUD", "Minimal HUD", "HUD hidden"]

var world: GameWorld
var traffic := preload("res://scripts/traffic.gd").new()
var car: CarSim
var inp: InputMgr
var audio: EngineAudio
var ambience: Node
var haptics: Haptics
# Keep the reflection volume in world space. Parenting it to the car would
# re-render six faces every frame. Only the car samples this low-detail probe.
var car_probe: ReflectionProbe
var _probe_night := -1.0
var _probe_weather := -1
var cam: Camera3D
var hud: Hud
var menu: GameMenu
var atmo: Atmosphere
var post_fx: CanvasLayer
var fx: Effects
var _was_night := false
var cars: Array = CarData.all()
var settings := {
	"best_test": 0, "car": 0, "need_clutch": true, "launch_assist": false, "bite_marker": false, "rumble": 1.0, "steer": 1.0,
	"mph": false, "cam": 0, "layout": 0, "time": 0, "weather": 0, "gfx": 0, "pacing": 3,
	"paint": {}, "load": 0.15, "ac": true, "seat": 2, "fov": 2, "hud": 0, "odo": 0.0,
}
var road_test := preload("res://scripts/city_test.gd").new()
var menu_open := true
var cam_yaw := 0.0
var chase_offset := Vector3.ZERO
var look_off := 0.0
var cam_pos := Vector3.ZERO
var cam_target_snap := true
var _time := 0.0
var _menu_orbit := 0.0
var _menu_user_orbit := 0.0
var _fov_cur := 62.0


func _ready() -> void:
	DisplayServer.window_set_title("Indian Driving Simulator")
	_load_settings()
	atmo = Atmosphere.new()
	add_child(atmo)
	atmo.build()
	world = GameWorld.new()
	add_child(world)
	world.build()
	# Screen-space sharpening / filmic grade / vignette (layer 0, below HUD & menu) and
	# runtime material polish (2K textures, balanced night emissives).
	post_fx = preload("res://scripts/post_fx.gd").new()
	add_child(post_fx)
	post_fx.setup(self)
	add_child(traffic)
	traffic.build()
	fx = Effects.new()
	add_child(fx)
	fx.build(world)
	inp = InputMgr.new()
	add_child(inp)
	audio = EngineAudio.new()
	add_child(audio)
	ambience = preload("res://scripts/ambience_audio.gd").new()
	add_child(ambience)
	if ambience.has_method("build"):
		ambience.build()
	if atmo.has_signal("thunder") and ambience.has_method("thunder"):
		atmo.thunder.connect(_on_thunder)
	haptics = Haptics.new()
	add_child(haptics)
	cam = Camera3D.new()
	cam.far = 5000.0
	cam.fov = 62.0
	cam.near = 0.08
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.main = self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu = GameMenu.new()
	menu.main = self
	layer.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apply_settings()
	spawn_car(int(settings["car"]), Vector2(-157.35, -140.0), 0.0)
	car.odometer_m = float(settings.get("odo", 0.0))
	open_menu()


func _on_thunder(_strength: float, _delay: float) -> void:
	if ambience != null and ambience.has_method("thunder"):
		ambience.thunder()


const PACING_NAMES := ["VRR 72", "VRR 60", "VRR 90", "VRR Auto", "V-Sync", "Uncapped"]
const PACING_LIMITS := [72, 60, 90, 0, 0, 0]
var _refresh := -1.0
var _refresh_check := 0.0


static func pacing_limit(mode: int, hz: float) -> int:
	if mode >= 4:
		return 0
	var limit: int = PACING_LIMITS[mode]
	if hz <= 0.0:
		return limit
	# Godot recommends r - r²/3600 to stay inside the VRR range.
	var ceiling := maxi(1, floori(hz - maxf(2.0, hz * hz / 3600.0)))
	return mini(limit, ceiling) if limit > 0 else ceiling


func apply_frame_pacing() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := clampi(int(settings["pacing"]), 0, PACING_NAMES.size() - 1)
	settings["pacing"] = mode
	_refresh = DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen())
	var sync := DisplayServer.VSYNC_DISABLED if mode == 5 else DisplayServer.VSYNC_ENABLED
	if DisplayServer.window_get_vsync_mode() != sync:
		DisplayServer.window_set_vsync_mode(sync)
	Engine.max_fps = pacing_limit(mode, _refresh)


func apply_settings() -> void:
	apply_frame_pacing()
	inp.layout = int(settings["layout"])
	atmo.set_time_mode(int(settings["time"]))
	atmo.weather = int(settings["weather"])
	atmo.apply_quality(int(settings["gfx"]))
	if car != null:
		car.steer_sens = float(settings["steer"])
		car.dt.launch_assist = settings["launch_assist"]
		car.ac_on = bool(settings.get("ac", true))
		car.set_load(float(settings.get("load", 0.15)))
		_apply_paint()


func _apply_paint() -> void:
	if car == null or car.visual == null:
		return
	var id: String = String(car.spec["id"])
	var paints: Array = car.spec.get("paints", [])
	if paints.is_empty():
		return
	var idx: int = clampi(int(settings.get("paint", {}).get(id, 0)), 0, paints.size() - 1)
	car.visual.set_paint(paints[idx][1])


func paint_name(idx: int = -1) -> String:
	if car == null:
		return ""
	var id: String = String(car.spec["id"])
	var paints: Array = car.spec.get("paints", [])
	if paints.is_empty():
		return ""
	if idx < 0:
		idx = clampi(int(settings.get("paint", {}).get(id, 0)), 0, paints.size() - 1)
	return String(paints[idx][0])


func cycle_paint(dir: int) -> void:
	if car == null:
		return
	var id: String = String(car.spec["id"])
	var paints: Array = car.spec.get("paints", [])
	if paints.is_empty():
		return
	var cur: int = int(settings.get("paint", {}).get(id, 0))
	var nxt: int = (cur + dir + paints.size()) % paints.size()
	if not settings.has("paint") or not (settings["paint"] is Dictionary):
		settings["paint"] = {}
	settings["paint"][id] = nxt
	car.visual.set_paint(paints[nxt][1])


func spawn_car(idx: int, pos: Vector2, heading: float) -> void:
	if car != null:
		settings["odo"] = car.odometer_m
		car.queue_free()
	idx = clampi(idx, 0, cars.size() - 1)
	settings["car"] = idx
	var spec: Dictionary = cars[idx]
	car = CarSim.new()
	car.setup(spec, world)
	car.dt.launch_assist = settings["launch_assist"]
	add_child(car)
	car.place(pos.x, pos.y, heading)
	car.steer_sens = float(settings["steer"])
	car.ac_on = bool(settings.get("ac", true))
	car.set_load(float(settings.get("load", 0.15)))
	car.odometer_m = float(settings.get("odo", 0.0))
	audio.set_car(spec)
	_apply_paint()
	cam_yaw = heading
	cam_target_snap = true
	cam_pos = Vector3(pos.x, 3.0, pos.y) - Vector3(sin(heading), 0, cos(heading)) * 7.0


func change_car(idx: int) -> void:
	var pos := Vector2(car.px, car.pz)
	var h := car.yaw
	spawn_car(idx, pos, h)
	hud.message(String(cars[idx]["name"]) + " - engine off", Color(0.8, 0.9, 1.0))
	save_settings()


func preview_car(idx: int) -> void:
	if idx != int(settings["car"]):
		road_test.finish("")
	if idx == int(settings["car"]):
		return
	var pos := Vector2(car.px, car.pz)
	var h := car.yaw
	spawn_car(idx, pos, h)


func start_road_test() -> void:
	spawn_car(int(settings["car"]), road_test.START, 0.0)
	car.dt.launch_assist = false
	road_test.begin(self)
	close_menu()
	hud.visible = true


func reset_car() -> void:
	if road_test.active or road_test.result != "":
		start_road_test()
		return
	var nr: Dictionary = world.nearest_road(car.px, car.pz)
	var dir: Vector2 = nr["dir"]
	var fwd := Vector2(sin(car.yaw), cos(car.yaw))
	if dir.dot(fwd) < 0.0:
		dir = -dir
	var pos: Vector2 = nr["pos"]
	car.place(pos.x, pos.y, atan2(dir.x, dir.y))
	car.dt.gear = 0
	car.indicator_left = false
	car.indicator_right = false
	car.hazards = false
	fx.clear_marks()
	cam_yaw = car.yaw
	cam_target_snap = true
	hud.message("Car reset - in neutral", Color(0.8, 0.9, 1.0))


func open_menu() -> void:
	menu_open = true
	hud.visible = false
	menu.open()
	haptics.stop()
	cam_target_snap = true


func close_menu() -> void:
	if road_test.active:
		car.dt.launch_assist = false
	menu_open = false
	menu.visible = false
	hud.visible = road_test.active or int(settings.get("hud", 0)) != 2
	menu.first = false
	cam_target_snap = true
	save_settings()


func _refresh_car_reflections() -> void:
	if car == null or DisplayServer.get_name() == "headless":
		return
	if atmo.quality == 2:
		if car_probe != null:
			car_probe.visible = false
		return
	if car_probe == null:
		car_probe = ReflectionProbe.new()
		car_probe.name = "RoadReflections"
		car_probe.update_mode = ReflectionProbe.UPDATE_ONCE
		car_probe.cull_mask = 1
		car_probe.reflection_mask = VehicleVisual.CAR_LAYER
		car_probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		car_probe.enable_shadows = false
		car_probe.mesh_lod_threshold = 4.0
		car_probe.size = Vector3(860.0, 200.0, 860.0)
		car_probe.max_distance = 82.0
		car_probe.blend_distance = 65.0
		car_probe.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(car_probe)
	# Moving an UPDATE_ONCE probe queues six draws and pipeline creation.
	# Capture initially and in the garage only. Blend to the sky outside
	# the district, and drop the old capture when daylight has changed.
	var pos := car.global_position + Vector3.UP * 1.55
	var changed := absf(_probe_night - atmo.night) > 0.32 or _probe_weather != atmo.weather
	if _probe_night >= 0.0 and not menu_open:
		if changed:
			car_probe.visible = false
		return
	if changed or not car_probe.visible or car_probe.global_position.distance_squared_to(pos) > 90.0 * 90.0:
		# A new time or weather at the same location also needs a new capture.
		car_probe.visible = true
		car_probe.global_position = pos + Vector3.UP * (0.01 if car_probe.global_position.is_equal_approx(pos) else 0.0)
		_probe_night = atmo.night
		_probe_weather = atmo.weather


func _process(delta: float) -> void:
	_time += delta
	_refresh_check -= delta
	if _refresh_check <= 0.0 and DisplayServer.get_name() != "headless":
		_refresh_check = 1.0
		if DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen()) != _refresh:
			apply_frame_pacing()
	inp.poll(delta)
	if inp.just("fullscreen"):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if menu_open:
		menu.handle(inp)
	else:
		_gameplay_buttons()
	world.pedestrians.advance(0.0 if menu_open else delta, car.position)
	_update_camera(delta)
	atmo.update(delta, car.global_position, cam.global_position)
	_refresh_car_reflections()
	world.set_wet(atmo.wet)
	world.set_night(atmo.night)
	if traffic.has_method("set_atmosphere"):
		traffic.set_atmosphere(atmo.night, atmo.wet)
	else:
		traffic.lamps.set_shader_parameter("brightness", 0.45 + 3.0 * atmo.night)
	car.night = atmo.night
	var is_night := atmo.night > 0.5
	if is_night != _was_night:
		_was_night = is_night
		car.lights_on = is_night
		if is_night and not menu_open:
			hud.message("Night falls - headlights on", Color(0.7, 0.8, 1.0))
	_update_audio(delta)
	haptics.device = inp.device
	haptics.strength = float(settings["rumble"])
	haptics.update(delta, car, not menu_open)


func _gameplay_buttons() -> void:
	if inp.just("menu"):
		open_menu()
		return
	var d := car.dt
	var nc: bool = road_test.active or settings["need_clutch"]
	if inp.just("ignition"):
		d.ignition()
	if inp.just("up"):
		d.shift_to(d.gear + 1, nc, car.u)
	if inp.just("down"):
		d.shift_to(d.gear - 1, nc, car.u)
	if inp.just("neutral"):
		d.shift_to(0, nc, car.u)
	if inp.just("camera"):
		settings["cam"] = (int(settings["cam"]) + 1) % CAM_NAMES.size()
		hud.message(CAM_NAMES[int(settings["cam"])], Color(1, 1, 1, 0.8), 1.2)
	if inp.just("reset"):
		reset_car()
	if inp.just("lights"):
		car.lights_on = not car.lights_on
		if not car.lights_on:
			car.high_beam = false
	if inp.just("high_beam"):
		car.high_beam = not car.high_beam
		if car.high_beam:
			car.lights_on = true
		hud.message("High beam" if car.high_beam else "Low beam", Color(0.9, 0.95, 1.0), 1.2)
	if inp.just("fourwd"):
		if car.has_fourwd():
			var mode := car.cycle_fourwd()
			hud.message("4WD: " + mode + (" (low range)" if car.is_4lo() else ""), Color(0.9, 0.85, 0.6), 2.0)
		else:
			hud.message("This vehicle is " + String(car.drive), Color(0.8, 0.85, 0.9), 1.4)
	if inp.just("ind_l"):
		car.indicator_left = not car.indicator_left
		if car.indicator_left:
			car.indicator_right = false
		car.hazards = false
	if inp.just("ind_r"):
		car.indicator_right = not car.indicator_right
		if car.indicator_right:
			car.indicator_left = false
		car.hazards = false
	if inp.just("hazards"):
		car.hazards = not car.hazards


func _physics_process(delta: float) -> void:
	if car == null or menu_open:
		return
	car.in_throttle = inp.throttle
	car.in_brake = inp.brake
	car.in_clutch = inp.clutch
	car.in_steer = inp.steer
	car.in_handbrake = inp.handbrake
	car.horn_on = inp.horn
	car.physics_step(delta)
	traffic.tick(delta, car)
	car._apply_transform()
	fx.update(car)
	if car.impact > 3.0:
		fx.spark(car.hit_pos, car.impact)
	if road_test.active:
		road_test.tick(car, delta)
		if not road_test.active:
			if road_test.result == "Passed":
				settings["best_test"] = maxi(road_test.score, int(settings["best_test"]))
				save_settings()
			car.dt.launch_assist = settings["launch_assist"]
	for e in car.dt.events:
		_on_event(e)
	car.dt.events.clear()


func _on_event(e: String) -> void:
	match e:
		"stall":
			haptics.add_pulse(0.5, 1.0, 0.45)
			audio.clunk()
			hud.message("Stalled! Too few revs for that gear / LT released too fast", Color(1.0, 0.45, 0.35), 3.5)
		"grind":
			haptics.add_pulse(1.0, 0.85, 0.45, 22.0)
			audio.grind()
			hud.message("GRRRIND! Pull LT all the way in before shifting", Color(1.0, 0.6, 0.2))
		"grind_rev":
			haptics.add_pulse(1.0, 0.85, 0.45, 22.0)
			audio.grind()
			hud.message("GRRRIND! Stop the car before changing direction", Color(1.0, 0.6, 0.2))
		"shift":
			haptics.add_pulse(0.15, 0.35, 0.07)
			audio.clack()
		"clutchless":
			hud.message("Clutchless shift - nicely rev matched", Color(0.75, 1.0, 0.8), 1.6)
		"start":
			haptics.add_pulse(0.3, 0.7, 0.3)
			hud.message("Engine started", Color(0.5, 1.0, 0.6), 1.6)
		"bump":
			haptics.add_pulse(0.4, 0.8, 0.3)
			hud.message("BUMP START!", Color(0.5, 1.0, 0.6))
		"need_clutch":
			hud.message("Hold LT or select neutral (D-pad Down) to start the engine", Color(1.0, 0.85, 0.4))
		"off":
			hud.message("Engine off", Color(0.8, 0.8, 0.8), 1.5)
		"pop":
			haptics.add_pulse(0.2, 0.45, 0.06)
			audio.pop()
		"flood":
			haptics.add_pulse(0.6, 1.0, 0.6)
			audio.clunk()
			hud.message("HYDROLOCK! You drowned the engine in the lake. Tap Back / View to reset.", Color(0.4, 0.7, 1.0), 4.5)
		"crank_fail":
			hud.message("Engine didn't catch - clutch in and try again", Color(1.0, 0.6, 0.3))


func _update_audio(delta: float) -> void:
	var d := car.dt
	audio.rpm = d.rpm()
	audio.eng_load = d.eff_throttle
	audio.running = d.state == "running"
	audio.cranking = d.state == "cranking"
	audio.speed = absf(car.u)
	audio.squeal = car.slide
	audio.grass = (1.0 - car.surface) * clampf(absf(car.u) / 15.0, 0.0, 1.0)
	audio.horn = inp.horn and not menu_open
	audio.lug = d.lug
	audio.master = 0.3 if menu_open else 1.0
	if audio.get("interior") != null:
		audio.interior = int(settings["cam"]) == 3 and not menu_open
	var rain_amt: float = clampf(atmo.wet, 0.0, 1.0)
	if atmo.get("rain_intensity") != null:
		rain_amt = maxf(rain_amt, float(atmo.get("rain_intensity")))
	audio.rain = rain_amt
	audio.boost = d.eff_throttle * clampf(d.rpm() / d.redline, 0.0, 1.0) if d.has_turbo and d.state == "running" else 0.0
	if car.impact > 1.5:
		audio.crash(car.impact)
	if ambience != null and ambience.has_method("update"):
		var p := Vector2(car.px, car.pz)
		var in_city := 1.0 if (absf(p.x) < 270.0 and absf(p.y) < 270.0) else clampf(1.0 - maxf(absf(p.x), absf(p.y) - 270.0) / 500.0, 0.0, 0.35)
		in_city = clampf(1.0 - p.length() / 520.0, 0.0, 1.0) if maxf(absf(p.x), absf(p.y)) < 520.0 else 0.0
		ambience.update(delta, absf(car.u), in_city, rain_amt, atmo.night, int(atmo.weather))
		ambience.master = 0.4 if menu_open else 1.0


func _update_camera(delta: float) -> void:
	if car == null or cam == null:
		return
	var gt: Transform3D = car.get_global_transform_interpolated()
	var mode := int(settings["cam"])
	car.set_view(mode)
	if menu_open:
		# Live garage / menu orbit around the selected vehicle
		_menu_orbit += delta
		var center: Vector3 = Vector3(car.px, world.height(car.px, car.pz) + float(car.spec["height"]) * 0.48, car.pz)
		var dist: float = float(car.spec["length"]) * 0.95 + 2.05
		# default front-right three-quarter view; dragging adds a free orbit around the car
		var ang: float = car.yaw - 0.62 + _menu_user_orbit
		var desired: Vector3 = center + Vector3(sin(ang) * dist, float(car.spec["height"]) * 0.34 + 1.05 + 0.15 * sin(_menu_orbit * 0.5), cos(ang) * dist)
		desired.y = maxf(desired.y, world.height(desired.x, desired.z) + 1.1)
		var chit = world.collide_circle(Vector2(desired.x, desired.z), 0.35)
		if chit.z > 0.0:
			desired.x += chit.x * chit.z
			desired.z += chit.y * chit.z
		if cam_target_snap:
			cam_pos = desired
			cam_target_snap = false
		cam_pos = cam_pos.lerp(desired, 1.0 - exp(-delta * 3.5))
		cam.global_position = cam_pos
		cam.look_at(center, Vector3.UP)
		_fov_cur = lerpf(_fov_cur, 46.0, 1.0 - exp(-delta * 3.0))
		cam.fov = _fov_cur
		return
	var target_look := -inp.look_x * 1.6 + (PI if inp.look_back else 0.0)
	look_off = lerp_angle(look_off, target_look, 1.0 - exp(-delta * 10.0))
	# Continuous, time-based road motion. Keep the stronger engine feedback on the pad.
	var exterior := mode <= 1 or mode == 6
	var roughness := maxf(0.0, 1.0 - car.surface) * minf(absf(car.u) * 0.0006, 0.012)
	var vibration := Vector3(sin(_time * 31.0) * 0.45, sin(_time * 47.0), sin(_time * 24.0) * 0.3)
	var shake: Vector3 = gt.basis * (vibration * (roughness + haptics.impact_level * 0.035)
			+ Vector3(0.004, 0.008, 0.003) * car.dt.shudder) * (1.0 if exterior else 0.5)
	var desired_fov := 62.0
	if mode == 0 or mode == 1:
		var far := mode == 1
		var dist := 11.8 if far else 6.3
		var hgt := 3.9 if far else 1.55
		if car.spec["drive"] != "FWD" and float(car.spec["height"]) > 1.75:
			dist += 1.25
			hgt += 0.45
		cam_yaw = lerp_angle(cam_yaw, atan2(gt.basis.z.x, gt.basis.z.z) + look_off, 1.0 - exp(-delta * 5.0))
		var dirv := Vector3(sin(cam_yaw), 0.0, cos(cam_yaw))
		var tgt := gt.origin + Vector3.UP * 1.15
		var suspension := Vector3(clampf(car.ay * 0.027, -0.27, 0.27), clampf(-car.ax * 0.015, -0.1, 0.15), clampf(car.ax * 0.032, -0.26, 0.25))
		chase_offset = chase_offset.lerp(suspension, 1.0 - exp(-delta * 6.0))
		var desired := tgt - dirv * dist + Vector3.UP * hgt + gt.basis * chase_offset
		desired.y = maxf(desired.y, world.height(desired.x, desired.z) + 0.8)
		# keep camera out of buildings/obstacles
		var hit = world.collide_circle(Vector2(desired.x, desired.z), 0.55)
		if hit.z > 0.0:
			desired.x += hit.x * hit.z
			desired.z += hit.y * hit.z
		# Follow interpolated translation exactly. Yaw and suspension already have damping.
		cam_target_snap = false
		cam_pos = desired
		cam.global_position = cam_pos + shake
		cam.look_at(tgt + dirv * 2.5, Vector3.UP)
		desired_fov = 62.0 + clampf(absf(car.u) * 0.22, 0.0, 16.0)
	elif mode == 6:
		# Cinematic tracking camera: low side-rear orbit, longer lens
		var ang := atan2(gt.basis.z.x, gt.basis.z.z) + _time * 0.16 + 0.9
		var dist := 8.2 + 1.0 * sin(_time * 0.11)
		var desired := gt.origin + Vector3(sin(ang) * dist, 1.35 + 0.35 * sin(_time * 0.23), cos(ang) * dist)
		desired.y = maxf(desired.y, world.height(desired.x, desired.z) + 0.6)
		cam_pos = desired
		cam.global_position = cam_pos + shake
		cam.look_at(gt.origin + Vector3.UP * 0.85, Vector3.UP)
		desired_fov = 48.0 + clampf(absf(car.u) * 0.12, 0.0, 8.0)
	else:
		# Rigid cockpit / hood / bumper / rear views anchored inside the detailed model
		var seat := int(settings.get("seat", 2))
		# apply free look and rear-view flip
		var look_basis := Basis(Vector3.UP, look_off)
		var xf: Transform3D = car.visual.mounted_transform(mode, seat)
		xf.basis = xf.basis * look_basis
		xf.origin += shake
		cam.global_transform = xf
		cam_pos = cam.global_position
		cam_yaw = car.yaw
		if mode == 3:
			desired_fov = FOV_VALUES[clampi(int(settings.get("fov", 2)), 0, FOV_VALUES.size() - 1)] + clampf(absf(car.u) * 0.10, 0.0, 8.0)
		elif mode == 2:
			desired_fov = 68.0 + clampf(absf(car.u) * 0.16, 0.0, 12.0)
		else:
			desired_fov = 66.0 + clampf(absf(car.u) * 0.14, 0.0, 12.0)
	_fov_cur = lerpf(_fov_cur, desired_fov, 1.0 - exp(-delta * 3.0))
	cam.fov = _fov_cur


func save_settings() -> void:
	if car != null and not menu_open:
		settings["odo"] = car.odometer_m
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("game", k, settings[k])
	cf.save(CFG)


func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(CFG) != OK:
		return
	for k in settings:
		settings[k] = cf.get_value("game", k, settings[k])
	settings["car"] = clampi(int(settings["car"]), 0, cars.size() - 1)
	settings["cam"] = clampi(int(settings["cam"]), 0, CAM_NAMES.size() - 1)
	settings["seat"] = clampi(int(settings["seat"]), 0, 3)
	settings["fov"] = clampi(int(settings["fov"]), 0, FOV_VALUES.size() - 1)
	settings["pacing"] = clampi(int(settings["pacing"]), 0, PACING_NAMES.size() - 1)
	settings["hud"] = clampi(int(settings["hud"]), 0, 2)
	if not (settings.get("paint") is Dictionary):
		settings["paint"] = {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if haptics:
			haptics.stop()
		save_settings()
