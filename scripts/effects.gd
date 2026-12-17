class_name Effects
extends Node3D
## Skid marks (ring buffer of ground quads) and collision sparks.

const MAX_MARKS := 6000

var world: GameWorld
var mm: MultiMesh
var idx := 0
var count := 0
var last: Array = [null, null, null, null]
var sparks: GPUParticles3D


func build(w: GameWorld) -> void:
	world = w
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	mm.mesh = pm
	mm.instance_count = MAX_MARKS
	mm.visible_instance_count = 0
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1, 1, 1, 1)
	mat.roughness = 0.95
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

	sparks = GPUParticles3D.new()
	sparks.amount = 90
	sparks.lifetime = 0.9
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.emitting = false
	sparks.local_coords = false
	var sp := ParticleProcessMaterial.new()
	sp.direction = Vector3(0, 1, 0)
	sp.spread = 80.0
	sp.initial_velocity_min = 3.0
	sp.initial_velocity_max = 11.0
	sp.gravity = Vector3(0, -12, 0)
	sp.scale_min = 0.5
	sp.scale_max = 1.2
	sparks.process_material = sp
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.18)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(1.0, 0.75, 0.3)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.6, 0.15)
	smat.emission_energy_multiplier = 10.0
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = smat
	sparks.draw_pass_1 = q
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)


func spark(pos: Vector3, power: float) -> void:
	sparks.global_position = pos
	sparks.amount_ratio = clampf(power / 10.0, 0.25, 1.0)
	sparks.restart()
	sparks.emitting = true


func clear_marks() -> void:
	last = [null, null, null, null]


func update(car: CarSim) -> void:
	var contacts := car.wheel_contacts()
	for i in 4:
		var p: Vector3 = contacts[i][0]
		var slip: float = contacts[i][1]
		if slip < 0.3 or car.water > 0.05:
			last[i] = null
			continue
		if last[i] == null:
			last[i] = p
			continue
		var a2: Vector3 = last[i]
		var seg := p - a2
		var l := Vector2(seg.x, seg.z).length()
		if l < 0.3:
			continue
		if l < 4.0:
			var mid := (a2 + p) * 0.5
			var on_road := world.surface_at(mid.x, mid.z) > 0.5
			var y := world.height(mid.x, mid.z) + (0.145 if on_road else 0.05)
			var bas := Basis(Vector3.UP, atan2(seg.x, seg.z)) * Basis.from_scale(Vector3(0.21, 1.0, l + 0.04))
			mm.set_instance_transform(idx, Transform3D(bas, Vector3(mid.x, y, mid.z)))
			var col := Color(0.015, 0.015, 0.015, 0.6 * minf(slip, 1.0)) if on_road else Color(0.16, 0.11, 0.06, 0.7)
			mm.set_instance_color(idx, col)
			idx = (idx + 1) % MAX_MARKS
			count = mini(count + 1, MAX_MARKS)
			mm.visible_instance_count = count
		last[i] = p
