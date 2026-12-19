extends RefCounted
## A repeatable manual driving exercise on the northbound market road.
const START := Vector2(-157.35, -140.0)
const FINISH := 122.0
const ZONE := 14.0
const LIMIT := 45.0
var active := false
var result := ""
var score := 100
var stage := 0
var stopped := 0.0
var penalty_time := 0.0
var crash_lock := 0.0
var distance_left := 0.0
var advice := ""
var marker: MeshInstance3D


func begin(parent: Node) -> void:
	active = true
	result = ""
	score = 100
	stage = 0
	stopped = 0.0
	penalty_time = 0.0
	crash_lock = 0.0
	distance_left = FINISH - START.y
	advice = "Start the engine and select first"
	if marker == null:
		marker = MeshInstance3D.new()
		marker.name = "StopBox"
		var mesh := ImmediateMesh.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("34dfbb")
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
		for side in [-1, 1]:
			_strip(mesh, 2.1 * side, 0, 0.12, ZONE)
			_strip(mesh, 0, ZONE * 0.5 * side, 4.3, 0.23)
		mesh.surface_end()
		marker.mesh = mesh
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(marker)
	marker.position = Vector3(START.x, 0.16, FINISH + ZONE * 0.5)
	marker.visible = true


func _strip(m: ImmediateMesh, x: float, z: float, w: float, h: float) -> void:
	for p in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		m.surface_add_vertex(Vector3(x + p.x * w * 0.5, 0, z + p.y * h * 0.5))


func finish(reason: String) -> void:
	active = false
	result = reason
	if marker:
		marker.hide()


func tick(c: CarSim, dt: float) -> void:
	if not active:
		return
	distance_left = FINISH - c.pz
	var kmh := c.speed_kmh()
	var lateral := absf(c.px - START.x)
	var d := c.dt
	if d.events.has("stall"):
		score -= 15
	if d.events.has("grind") or d.events.has("grind_rev"):
		score -= 5
	crash_lock = maxf(0.0, crash_lock - dt)
	if c.impact > 2.0 and crash_lock <= 0.0:
		score -= 20
		crash_lock = 2.0
	if kmh > LIMIT or lateral > 3.0:
		penalty_time += dt
		if penalty_time >= 1.0:
			score -= 5
			penalty_time -= 1.0
	score = maxi(0, score)
	if distance_left < -ZONE or lateral > 13.0 or c.pz < START.y - 15.0:
		finish("Off course")
		return
	if d.state != "running":
		stopped = 0.0
		advice = "Clutch in and restart" if d.state == "stalled" else "Start engine"
		return
	if d.gear == stage + 1 and stage < 3 and d.clutch_locked and c.u > 0.0:
		if kmh >= [4.0, 20.0, 30.0][stage]:
			stage += 1
	advice = ["Pull away in first", "Select second at 20 km/h", "Select third at 30 km/h", "Drive straight to the stop box"][stage]
	if distance_left <= 45.0:
		advice = "Brake and stop inside the teal box"
	if lateral > 2.1:
		advice = "Return to the left lane"
	if kmh > LIMIT:
		advice = "Slow down to 45 km/h"
	if distance_left <= 0.0 and lateral <= 2.1 and kmh < 0.7:
		advice = "Hold the car still"
		stopped += dt
		if stopped >= 1.5:
			if stage < 3:
				finish("Missed a gear")
			else:
				finish("Passed" if score >= 70 else "Try again")
	else:
		stopped = 0.0
