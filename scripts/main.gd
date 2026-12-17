extends Node3D

const CFG := "user://settings.cfg"
const CAM_NAMES := ["Chase camera", "Far chase camera", "Hood camera", "Cockpit camera"]

var world: GameWorld
var traffic := preload("res://scripts/traffic.gd").new()
var car: CarSim
var inp: InputMgr
var audio: EngineAudio
var haptics: Haptics
var cam: Camera3D
var hud: Hud
var menu: GameMenu
var atmo: Atmosphere
var fx: Effects
var _was_night := false
var cars: Array = CarData.all()
var settings := {"car": 0, "need_clutch": true, "bite_marker": false, "rumble": 1.0, "steer": 1.0, "mph": false, "cam": 0, "layout": 0, "time": 0, "weather": 0, "gfx": 0}
var menu_open := true
var cam_yaw := 0.0
var chase_offset := Vector3.ZERO
var look_off := 0.0
var cam_pos := Vector3.ZERO


func _ready() -> void:
	get_window().title = "Indian Driving Simulator"
	_load_settings()
	atmo = Atmosphere.new()
	add_child(atmo)
	atmo.build()
	world = GameWorld.new()
	add_child(world)
	world.build()
	add_child(traffic)
	traffic.build()
	fx = Effects.new()
	add_child(fx)
	fx.build(world)
	inp = InputMgr.new()
	add_child(inp)
	audio = EngineAudio.new()
	add_child(audio)
	haptics = Haptics.new()
	add_child(haptics)
	cam = Camera3D.new()
	cam.far = 5000.0
	cam.fov = 70.0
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
	open_menu()


func apply_settings() -> void:
	inp.layout = int(settings["layout"])
	atmo.set_time_mode(int(settings["time"]))
	atmo.weather = int(settings["weather"])
	atmo.apply_quality(int(settings["gfx"]))


func spawn_car(idx: int, pos: Vector2, heading: float) -> void:
	if car != null:
		car.queue_free()
	settings["car"] = idx
	var spec: Dictionary = cars[idx]
	car = CarSim.new()
	car.setup(spec, world)
	add_child(car)
	car.place(pos.x, pos.y, heading)
	car.steer_sens = settings["steer"]
	audio.set_car(spec)
	cam_yaw = heading
	cam_pos = Vector3(pos.x, 3.0, pos.y) - Vector3(sin(heading), 0, cos(heading)) * 7.0


func change_car(idx: int) -> void:
	var pos := Vector2(car.px, car.pz)
	var h := car.yaw
	spawn_car(idx, pos, h)
	hud.message(String(cars[idx]["name"]) + " - engine off", Color(0.8, 0.9, 1.0))
	save_settings()


func reset_car() -> void:
	var nr := world.nearest_road(car.px, car.pz)
	var dir: Vector2 = nr["dir"]
	var fwd := Vector2(sin(car.yaw), cos(car.yaw))
	if dir.dot(fwd) < 0.0:
		dir = -dir
	var pos: Vector2 = nr["pos"]
	car.place(pos.x, pos.y, atan2(dir.x, dir.y))
	car.dt.gear = 0
	fx.clear_marks()
	cam_yaw = car.yaw
	hud.message("Car reset - in neutral", Color(0.8, 0.9, 1.0))


func open_menu() -> void:
	menu_open = true
	hud.visible = false
	menu.open()
	haptics.stop()


func close_menu() -> void:
	menu_open = false
	menu.visible = false
	hud.visible = true
	menu.first = false
	save_settings()


func _process(delta: float) -> void:
	inp.poll(delta)
	if inp.just("fullscreen"):
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if menu_open:
		menu.handle(inp)
	else:
		_gameplay_buttons()
	world.pedestrians.advance(0.0 if menu_open else delta,car.position)
	_update_camera(delta)
	atmo.update(delta, car.global_position, cam.global_position)
	world.set_wet(atmo.wet)
	world.set_night(atmo.night)
	traffic.lamps.set_shader_parameter("brightness",0.45 + 3.0*atmo.night)
	car.night = atmo.night
	var is_night := atmo.night > 0.5
	if is_night != _was_night:
		_was_night = is_night
		car.lights_on = is_night
		if is_night and not menu_open:
			hud.message("Night falls - headlights on (D-pad up to toggle)", Color(0.7, 0.8, 1.0))
	_update_audio()
	haptics.device = inp.device
	haptics.strength = settings["rumble"]
	haptics.update(delta, car, not menu_open)


func _gameplay_buttons() -> void:
	if inp.just("menu"):
		open_menu()
		return
	var d := car.dt
	var nc: bool = settings["need_clutch"]
	if inp.just("ignition"):
		d.ignition()
	if inp.just("up"):
		d.shift_to(d.gear + 1, nc, car.u)
	if inp.just("down"):
		d.shift_to(d.gear - 1, nc, car.u)
	if inp.just("neutral"):
		d.shift_to(0, nc, car.u)
	if inp.just("camera"):
		settings["cam"] = (int(settings["cam"]) + 1) % 4
		hud.message(CAM_NAMES[int(settings["cam"])], Color(1, 1, 1, 0.8), 1.2)
	if inp.just("reset"):
		reset_car()
	if inp.just("lights"):
		car.lights_on = not car.lights_on


func _physics_process(delta: float) -> void:
	if car == null or menu_open:
		return
	car.in_throttle = inp.throttle
	car.in_brake = inp.brake
	car.in_clutch = inp.clutch
	car.in_steer = inp.steer
	car.in_handbrake = inp.handbrake
	car.physics_step(delta)
	traffic.tick(delta,car)
	car._apply_transform()
	fx.update(car)
	if car.impact > 3.0:
		fx.spark(car.hit_pos, car.impact)
	for e in car.dt.events:
		_on_event(e)
	car.dt.events.clear()


func _on_event(e: String) -> void:
	match e:
		"bite":
			if car.dt.gear != 0:
				haptics.add_pulse(0.45, 0.55, 0.09)
		"stall":
			haptics.add_pulse(0.5, 1.0, 0.45)
			audio.clunk()
			hud.message("Stalled! Not enough revs for that gear / clutch released too fast", Color(1.0, 0.45, 0.35), 3.5)
		"grind":
			haptics.add_pulse(1.0, 0.85, 0.45, 22.0)
			audio.grind()
			hud.message("GRRRIND! Press the clutch (L2) all the way before shifting", Color(1.0, 0.6, 0.2))
		"grind_rev":
			haptics.add_pulse(1.0, 0.85, 0.45, 22.0)
			audio.grind()
			hud.message("GRRRIND! Stop the car before changing direction", Color(1.0, 0.6, 0.2))
		"shift":
			haptics.add_pulse(0.15, 0.35, 0.07)
			audio.clack()
		"start":
			haptics.add_pulse(0.3, 0.7, 0.3)
			hud.message("Engine started", Color(0.5, 1.0, 0.6), 1.6)
		"bump":
			haptics.add_pulse(0.4, 0.8, 0.3)
			hud.message("BUMP START!", Color(0.5, 1.0, 0.6))
		"need_clutch":
			hud.message("Press the clutch (L2) or select neutral to start the engine", Color(1.0, 0.85, 0.4))
		"off":
			hud.message("Engine off", Color(0.8, 0.8, 0.8), 1.5)
		"pop":
			haptics.add_pulse(0.2, 0.45, 0.06)
			audio.pop()
		"flood":
			haptics.add_pulse(0.6, 1.0, 0.6)
			audio.clunk()
			hud.message("HYDROLOCK! You drowned the engine in the lake. Press View / R to reset.", Color(0.4, 0.7, 1.0), 4.5)
		"crank_fail":
			hud.message("Engine didn't catch - clutch in and try again", Color(1.0, 0.6, 0.3))


func _update_audio() -> void:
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
	audio.rain = 1.0 if atmo.weather == 2 else 0.0
	audio.boost = d.eff_throttle * clampf(d.rpm() / d.redline, 0.0, 1.0) if car.spec.get("turbo", false) and d.state == "running" else 0.0
	if car.impact > 1.5:
		audio.crash(car.impact)


func _update_camera(delta: float) -> void:
	var gt := car.get_global_transform_interpolated()
	var target_look := -inp.look_x * 1.6 + (PI if inp.look_back else 0.0)
	look_off = lerp_angle(look_off, target_look, 1.0 - exp(-delta * 10.0))
	var mode := int(settings["cam"])
	if car.body.visible != (mode >= 2):
		car.set_view(mode)
	var shake := Vector3.ZERO
	var sh := (1.0 - car.surface) * minf(absf(car.u) * 0.0015, 0.03) + haptics.impact_level * 0.08
	if sh > 0.0 and not menu_open:
		shake = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * sh
	if not menu_open:
		shake += gt.basis*Vector3(0.022,0.036,0.015)*car.dt.shudder
	if mode <= 1:
		var dist := 6.12 if mode == 0 else 11.5
		var hgt := 1.16 if mode == 0 else 3.8
		if car.spec["style"] == "pickup":
			dist += 1.2
			hgt += 0.5
		cam_yaw = lerp_angle(cam_yaw, car.yaw + look_off, 1.0 - exp(-delta * 5.0))
		var dirv := Vector3(sin(cam_yaw), 0.0, cos(cam_yaw))
		var tgt := gt.origin + Vector3.UP * 1.2
		var suspension := Vector3(clampf(car.ay*0.027,-0.27,0.27),clampf(-car.ax*0.015,-0.1,0.15),clampf(car.ax*0.032,-0.26,0.25))
		chase_offset = chase_offset.lerp(suspension,1.0-exp(-delta*6.0))
		var desired := tgt - dirv * dist + Vector3.UP * hgt + gt.basis*chase_offset
		desired.y = maxf(desired.y, world.height(desired.x, desired.z) + 0.8)
		# Hide vehicles that come between the chase camera and our roof.
		for npc in traffic.fleet:
			var rel := npc.model.position - desired
			npc.model.visible = rel.length_squared() > 144 or absf(rel.dot(Vector3(dirv.z,0,-dirv.x))) > npc.radius + 0.42 or rel.dot(dirv) > dist - 1.6
		cam_pos = cam_pos.lerp(desired, 1.0 - exp(-delta * 14.0))
		cam.global_position = cam_pos + shake
		cam.look_at(tgt + dirv * 2.5, Vector3.UP)
	else:
		for npc in traffic.fleet:
			npc.model.visible = true
		var local := car.hood_pos if mode == 2 else car.cockpit_pos
		var cb := Basis(Vector3.UP, PI + look_off)
		cam.global_transform = gt * Transform3D(cb, local + shake)
		cam_pos = cam.global_position
		cam_yaw = car.yaw
	cam.fov = lerpf(cam.fov, (62.0 if mode <= 1 else 78.0) + clampf(absf(car.u) * 0.22, 0.0, 16.0), 1.0 - exp(-delta * 3.0))


func save_settings() -> void:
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


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if haptics:
			haptics.stop()
		save_settings()
