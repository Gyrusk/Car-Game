class_name CarSim
extends Node3D
## Car body physics (tyre model with load transfer, grade, drag, wet grip, water)
## plus a procedurally lofted 3D model, tyre smoke, exhaust backfire flames.

const G := 9.81

# Body / cabin profile keyframes: [z (-0.5 rear .. 0.5 front), y bottom, y top, half-width bottom, half-width top]
# y is a fraction of the car height, widths a fraction of half the car width.
const BODY := {
	"hatch": [[-0.5, 0.22, 0.60, 0.86, 0.80], [-0.47, 0.14, 0.68, 0.97, 0.90], [-0.3, 0.13, 0.70, 1.0, 0.93], [0.15, 0.13, 0.68, 1.0, 0.93], [0.36, 0.14, 0.62, 0.98, 0.90], [0.47, 0.17, 0.56, 0.94, 0.84], [0.5, 0.22, 0.50, 0.86, 0.76]],
	"coupe": [[-0.5, 0.24, 0.60, 0.84, 0.76], [-0.47, 0.15, 0.66, 0.97, 0.88], [-0.3, 0.13, 0.67, 1.0, 0.92], [0.1, 0.13, 0.63, 1.0, 0.92], [0.34, 0.13, 0.57, 0.98, 0.90], [0.47, 0.16, 0.48, 0.93, 0.82], [0.5, 0.20, 0.42, 0.84, 0.72]],
	"muscle": [[-0.5, 0.20, 0.64, 0.95, 0.90], [-0.48, 0.14, 0.68, 0.99, 0.95], [0.0, 0.14, 0.68, 1.0, 0.95], [0.44, 0.14, 0.67, 1.0, 0.95], [0.49, 0.16, 0.64, 0.97, 0.92], [0.5, 0.20, 0.60, 0.93, 0.88]],
	"pickup": [[-0.5, 0.16, 0.55, 0.98, 0.96], [-0.48, 0.13, 0.56, 1.0, 0.97], [0.44, 0.13, 0.57, 1.0, 0.97], [0.49, 0.15, 0.55, 0.98, 0.94], [0.5, 0.20, 0.52, 0.95, 0.90]],
	"hyper": [[-0.5, 0.20, 0.60, 0.90, 0.78], [-0.45, 0.12, 0.66, 1.0, 0.86], [-0.2, 0.12, 0.62, 1.0, 0.90], [0.15, 0.12, 0.50, 1.0, 0.88], [0.38, 0.12, 0.40, 0.97, 0.84], [0.5, 0.16, 0.28, 0.86, 0.70]],
}
const CABIN := {
	"hatch": [[-0.47, 0.58, 0.86, 0.86, 0.70], [-0.43, 0.58, 0.98, 0.88, 0.74], [-0.05, 0.58, 1.0, 0.88, 0.75], [0.07, 0.58, 0.96, 0.88, 0.75], [0.27, 0.58, 0.64, 0.88, 0.80]],
	"coupe": [[-0.36, 0.56, 0.64, 0.84, 0.70], [-0.2, 0.56, 0.94, 0.86, 0.70], [0.0, 0.56, 1.0, 0.86, 0.72], [0.08, 0.56, 0.98, 0.86, 0.72], [0.28, 0.56, 0.58, 0.86, 0.78]],
	"muscle": [[-0.3, 0.60, 0.68, 0.86, 0.74], [-0.17, 0.60, 0.97, 0.86, 0.72], [0.03, 0.60, 1.0, 0.86, 0.72], [0.1, 0.60, 0.98, 0.86, 0.72], [0.27, 0.60, 0.66, 0.86, 0.80]],
	"pickup": [[-0.07, 0.50, 0.98, 0.90, 0.80], [-0.05, 0.50, 1.0, 0.90, 0.80], [0.15, 0.50, 1.0, 0.90, 0.80], [0.2, 0.50, 0.97, 0.90, 0.80], [0.33, 0.50, 0.57, 0.90, 0.85]],
	"hyper": [[-0.32, 0.52, 0.60, 0.80, 0.60], [-0.15, 0.52, 0.94, 0.82, 0.60], [0.0, 0.52, 1.0, 0.82, 0.62], [0.08, 0.52, 0.96, 0.82, 0.62], [0.3, 0.52, 0.45, 0.84, 0.74]],
}

var exterior: MeshInstance3D
var trim := Node3D.new()
var spec: Dictionary
var dt: Drivetrain
var world: GameWorld
var drive := "FWD"
var mass := 1000.0
var wf := 0.6
var wb := 2.5
var a := 1.0
var b := 1.5
var cgh := 0.5
var iz := 1500.0
var R := 0.3
var mu := 1.0
var cda := 0.7
var max_steer := 0.6

var px := 0.0
var pz := 0.0
var yaw := 0.0
var u := 0.0 # forward speed m/s
var v := 0.0 # lateral speed m/s (positive = left)
var r := 0.0 # yaw rate
var steer_angle := 0.0

var in_throttle := 0.0
var abs_timer := 0.0
var pressure := [1.0, 1.0]
var free_w := 0.0 # non-driven axle, rad/s
var in_brake := 0.0
var in_clutch := 0.0
var in_steer := 0.0
var in_handbrake := 0.0
var steer_sens := 1.0

var surface := 1.0 # 1 road, 0 grass
var water := 0.0 # water depth at the car
var slope_f := 0.0
var slope_l := 0.0
var ax := 0.0
var ay := 0.0
var impact := 0.0
var hit_pos := Vector3.ZERO
var slide := 0.0
var alpha_f := 0.0
var alpha_r := 0.0
var lights_on := false
var night := 0.0

var body: Node3D
var wheel_pivots: Array[Node3D] = []
var wheel_spinners: Array[Node3D] = []
var smokes: Array[GPUParticles3D] = []
var smoke_pm: ParticleProcessMaterial
var spin_f := 0.0
var spin_r := 0.0
var brake_mat: StandardMaterial3D
var rev_mat: StandardMaterial3D
var head_mat: StandardMaterial3D
var spots: Array[SpotLight3D] = []
var flames: Array[MeshInstance3D] = []
var flame_light: OmniLight3D
var steering_wheel: Node3D
var cockpit_pos := Vector3.ZERO
var hood_pos := Vector3.ZERO
var _prev_thr := 0.0
var _pops_left := 0
var _pop_t := 0.0
var _flame_t := 0.0
var wheel_slip: Array[float] = [0.0, 0.0, 0.0, 0.0]


func setup(s: Dictionary, w: GameWorld) -> void:
	spec = s
	world = w
	dt = Drivetrain.new(s)
	drive = s["drive"]
	mass = s["mass"]
	wf = s["weight_front"]
	wb = s["wheelbase"]
	a = wb * (1.0 - wf)
	b = wb * wf
	cgh = s["cg_height"]
	R = s["wheel_radius"]
	mu = s["mu"]
	cda = s["cda"]
	max_steer = s["max_steer"]
	var ln: float = s["length"]
	var wd: float = s["width"]
	iz = mass * (ln * ln + wd * wd) / 12.0 * 1.1
	_build_visual()
	exterior = preload("res://scripts/models.gd").place(self,s.model,Vector3(wd,s.height,ln),Transform3D(Basis.IDENTITY,Vector3(0,0,(a-b)*0.5)),0)
	var finish := exterior.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	finish.clearcoat_enabled = true
	finish.clearcoat = 0.38
	finish.clearcoat_roughness = 0.17
	exterior.material_override = finish
	_fit_rear_trim(wd,ln,s.height)
	set_view(0)


func set_view(mode: int) -> void:
	var internal := mode >= 2
	body.visible = internal
	exterior.visible = not internal
	trim.visible = not internal
	for wheel in wheel_pivots:
		wheel.visible = internal
	for light in spots:
		if light.get_parent() == body:
			light.reparent(self,false)


func place(x: float, z: float, heading: float) -> void:
	px = x
	pz = z
	surface = world.surface_at(x,z)
	yaw = heading
	u = 0.0
	v = 0.0
	r = 0.0
	ax = 0.0
	ay = 0.0
	steer_angle = 0.0
	dt.wheel_w = 0.0
	free_w = 0.0
	abs_timer = 0.0
	pressure.fill(1.0)
	_update_slopes()
	_apply_transform()
	reset_physics_interpolation()
	for s in smokes:
		s.restart()
		s.emitting = false


func speed_kmh() -> float:
	return absf(u) * 3.6


func physics_step(delta: float) -> void:
	dt.throttle = in_throttle
	dt.set_clutch(in_clutch)
	dt.rough = randf()
	var sk := 1.0 / (1.0 + absf(u) / 20.0)
	var target := clampf(-in_steer * max_steer * sk * steer_sens, -max_steer, max_steer)
	steer_angle = move_toward(steer_angle, target, 4.0 * delta)
	surface = world.surface_at(px, pz)
	water = world.water_depth(px, pz)
	_update_slopes()
	var u0 := u
	var n := 4
	var h := delta / n
	for i in n:
		_substep(h)
	ax = lerpf(ax, (u - u0) / delta, 0.2)
	ay = lerpf(ay, u * r, 0.2)
	slide = clampf((maxf(absf(alpha_f), absf(alpha_r)) - 0.12) * 5.0, 0.0, 1.0) * clampf(absf(u) / 5.0, 0.0, 1.0)
	var long_slip := absf(dt.wheel_w * R - u)
	if dt.tire_slipping and long_slip > 2.0:
		slide = maxf(slide, 0.7)
	# per-wheel slip for smoke and skid marks (fl, fr, rl, rr)
	var lat_f := clampf((absf(alpha_f) - 0.1) * 4.0, 0.0, 1.0) * clampf(absf(u) / 6.0, 0.0, 1.0)
	var lat_r := clampf((absf(alpha_r) - 0.1) * 4.0, 0.0, 1.0) * clampf(absf(u) / 6.0, 0.0, 1.0)
	var lon := clampf((long_slip - 1.5) / 6.0, 0.0, 1.0) if dt.tire_slipping else 0.0
	var front_lon := lon if drive != "RWD" else 0.0
	var rear_lon := lon if drive != "FWD" else 0.0
	if in_handbrake > 0.3 and absf(u) > 3.0:
		rear_lon = maxf(rear_lon, 0.8)
	wheel_slip[0] = maxf(lat_f, front_lon)
	wheel_slip[1] = wheel_slip[0]
	wheel_slip[2] = maxf(lat_r, rear_lon)
	wheel_slip[3] = wheel_slip[2]
	if water > 0.7 and dt.state == "running":
		dt.state = "stalled"
		dt.events.append("flood")
	_backfire(delta)
	_collide()
	_apply_transform()
	_update_visual(delta)


func _pac(x: float) -> float:
	return sin(1.35 * atan(14.0 * x))


func _fric(val: float, dv: float) -> float:
	if absf(val) <= dv:
		return 0.0
	return val - signf(val) * dv


# Release quickly on incipient lock, hold in the target band and
# restore pressure slowly. The parking brake bypasses the valves.
func _abs_force(i: int, demand: float, limit: float, spin: float, h: float) -> float:
	if absf(u) < 1.6 or demand <= 0.0:
		pressure[i] = 1.0
		return demand
	var slip := 1.0 - spin * R / u
	if slip > 0.12:
		pressure[i] = maxf(0.0, minf(pressure[i], limit / demand) - h * 18.0)
		abs_timer = 0.14
	elif slip < 0.065:
		pressure[i] = minf(1.0, pressure[i] + h * 3.8)
	return demand * pressure[i]


func _substep(h: float) -> void:
	var on_road := surface > 0.5
	var smu := mu * (1.0 if on_road else 0.68) * world.grip
	if water > 0.1:
		smu *= 0.6
	var crr := 0.013 if on_road else 0.06
	var fz_f := maxf(mass * G * wf - mass * ax * cgh / wb, mass * G * 0.12)
	var fz_r := maxf(mass * G * (1.0 - wf) + mass * ax * cgh / wb, mass * G * 0.12)

	# --- lateral tyre forces ---
	var cs := cos(steer_angle)
	var sn := sin(steer_angle)
	var vf := v + a * r
	var uw := u * cs + vf * sn
	var vw := -u * sn + vf * cs
	alpha_f = atan2(vw, maxf(absf(uw), 1.5))
	var vr := v - b * r
	alpha_r = atan2(vr, maxf(absf(u), 1.5))
	var f_scale := 1.0
	var r_scale := 1.0
	if dt.tire_slipping and abs_timer <= 0.0:
		if drive == "FWD":
			f_scale = 0.6
		elif drive == "RWD":
			r_scale = 0.55
		else:
			f_scale = 0.75
			r_scale = 0.75
	if in_handbrake > 0.3 and absf(u) > 1.0:
		r_scale *= 0.35
	var fyw := -smu * fz_f * _pac(alpha_f) * f_scale
	var fyr := -smu * fz_r * _pac(alpha_r) * r_scale
	var fx_lat := -fyw * sn
	var fy := fyw * cs + fyr
	var mz := a * fyw * cs - b * fyr

	var sin_f := slope_f / sqrt(1.0 + slope_f * slope_f)
	var sin_l := slope_l / sqrt(1.0 + slope_l * slope_l)
	var drag := -0.5 * 1.2 * cda * u * absf(u)
	if water > 0.05:
		drag -= u * absf(u) * 120.0 * minf(water, 1.0) + u * 400.0 * minf(water, 1.0)
	u += h * ((fx_lat + drag) / mass - G * sin_f + v * r)
	v += h * (fy / mass - G * sin_l - u * r)
	r += h * mz / iz
	if absf(u) < 2.0:
		var damp := minf((1.0 - absf(u) / 2.0) * h * 6.0, 1.0)
		v -= v * damp
		r -= r * damp

	# --- brakes, rolling resistance ---
	var fb := in_brake * float(spec["brake_g"]) * mass * G
	var hb := in_handbrake * mass * G * 0.55
	abs_timer = maxf(0.0, abs_timer - h) if in_brake > 0.0 else 0.0
	var front := sqrt(maxf(0.0, pow(smu * fz_f, 2) - fyw * fyw))
	var rear := sqrt(maxf(0.0, pow(smu * fz_r, 2) - fyr * fyr))
	var bf := _abs_force(0, fb * 0.65, front, free_w if drive == "RWD" else dt.wheel_w, h)
	var br := _abs_force(1, fb * 0.35, rear, free_w if drive == "FWD" else dt.wheel_w, h) + hb
	var traction := front + rear
	var service := bf + br
	u = _fric(u, crr * G * h)
	if drive != "AWD":
		var fwd := drive == "FWD"
		traction = front if fwd else rear
		service = bf if fwd else br
		var other := br if fwd else bf
		var grip := rear if fwd else front
		var iw := 2.2
		free_w = _fric(free_w, other * R * h / iw)
		var impulse := clampf((free_w * R - u) / (R * R / iw + 1.0 / mass), -grip * h, grip * h)
		free_w -= impulse * R / iw
		u += impulse / mass
	u = dt.step(h, u, mass, R, traction, service * R)

	var sy := sin(yaw)
	var cy := cos(yaw)
	px += (u * sy + v * cy) * h
	pz += (u * cy - v * sy) * h
	yaw += r * h


func _update_slopes() -> void:
	var sy := sin(yaw)
	var cy := cos(yaw)
	var d := 1.4
	slope_f = (world.height(px + sy * d, pz + cy * d) - world.height(px - sy * d, pz - cy * d)) / (2.0 * d)
	slope_l = (world.height(px + cy * d, pz - sy * d) - world.height(px - cy * d, pz + sy * d)) / (2.0 * d)


func _collide() -> void:
	var sy := sin(yaw)
	var cy := cos(yaw)
	var f2 := Vector2(sy, cy)
	var wd: float = spec["width"]
	var ln: float = spec["length"]
	var half := ln * 0.5 - wd * 0.5
	var rad := wd * 0.5
	var pos := Vector2(px, pz)
	var vw := Vector2(u * sy + v * cy, u * cy - v * sy)
	var hit := 0.0
	for k in [-1.0, 0.0, 1.0]:
		var c: Vector2 = pos + f2 * half * k
		var res := world.collide_circle(c, rad)
		if res.z <= 0.0:
			continue
		var nrm := Vector2(res.x, res.y)
		pos += nrm * res.z
		var o: Vector2 = c - pos
		var vp := vw + Vector2(r * o.y, -r * o.x)
		var vn := vp.dot(nrm)
		if vn < 0.0:
			var jm := -1.15 * vn
			vw += nrm * jm
			r += (o.y * nrm.x - o.x * nrm.y) * jm * mass / iz * 0.5
			var t := Vector2(-nrm.y, nrm.x)
			vw -= t * vw.dot(t) * 0.15
			if -vn > hit:
				hit = -vn
				var cp: Vector2 = c - nrm * rad
				hit_pos = Vector3(cp.x, world.height(cp.x, cp.y) + 0.5, cp.y)
	if pos != Vector2(px, pz):
		px = pos.x
		pz = pos.y
		u = vw.x * sy + vw.y * cy
		v = vw.x * cy - vw.y * sy
		impact = maxf(impact, hit)


func _apply_transform() -> void:
	var y := world.height(px, pz) + surface * 0.105
	var f3 := Vector3(sin(yaw), slope_f, cos(yaw)).normalized()
	var l3 := Vector3(cos(yaw), slope_l, -sin(yaw)).normalized()
	var up := f3.cross(l3).normalized()
	l3 = up.cross(f3).normalized()
	transform = Transform3D(Basis(l3, up, f3), Vector3(px, y, pz))


func _backfire(delta: float) -> void:
	var rpm := dt.rpm()
	if not spec["diesel"] and dt.state == "running":
		if _prev_thr > 0.55 and in_throttle < 0.15 and rpm > dt.redline * 0.55:
			_pops_left = randi_range(2, 5)
			_pop_t = randf_range(0.03, 0.1)
		if dt.fuel_cut and randf() < 0.05:
			_pops_left = maxi(_pops_left, 1)
	_prev_thr = in_throttle
	_pop_t -= delta
	if _pops_left > 0 and _pop_t <= 0.0:
		_pops_left -= 1
		_pop_t = randf_range(0.05, 0.17)
		_flame_t = 0.07
		dt.events.append("pop")
		for f in flames:
			f.scale = Vector3.ONE * randf_range(0.7, 1.4)
	_flame_t -= delta
	var on := _flame_t > 0.0
	for f in flames:
		f.visible = on
	flame_light.visible = on
	flame_light.light_energy = randf_range(3.0, 6.0) if on else 0.0


## World-space contact points + slip amount for each wheel.
func wheel_contacts() -> Array:
	var out := []
	for i in 4:
		var p := to_global(Vector3(wheel_pivots[i].position.x, 0.0, wheel_pivots[i].position.z))
		out.append([p, wheel_slip[i]])
	return out


func _update_visual(delta: float) -> void:
	body.rotation = Vector3(clampf(-ax * 0.007, -0.07, 0.07), 0.0, clampf(ay * 0.009, -0.08, 0.08))
	var w_free := u / R
	var w_front := w_free if drive == "RWD" else dt.wheel_w
	var w_rear := w_free if drive == "FWD" else dt.wheel_w
	spin_f = fmod(spin_f + w_front * delta, TAU)
	spin_r = fmod(spin_r + w_rear * delta, TAU)
	for i in 4:
		wheel_pivots[i].rotation.y = steer_angle if i < 2 else 0.0
		wheel_spinners[i].rotation.x = spin_f if i < 2 else spin_r
	var braking := in_brake > 0.05 or in_handbrake > 0.3
	brake_mat.emission_energy_multiplier = 6.0 if braking else (1.5 if lights_on else 0.3)
	rev_mat.emission_energy_multiplier = 5.0 if dt.gear == -1 else 0.0
	head_mat.emission_energy_multiplier = 6.0 if lights_on else 0.6
	steering_wheel.rotation.z = -steer_angle * 7.0
	for s in spots:
		s.visible = lights_on
	# tyre smoke / dust
	var dusty := surface < 0.5 and water < 0.05
	var spd := absf(u)
	var bright := lerpf(0.85, 0.12, night)
	smoke_pm.color = Color(0.55 * bright + 0.1, 0.45 * bright + 0.08, 0.32 * bright + 0.06, 0.55) if dusty else Color(bright, bright, bright, 0.6)
	for i in 4:
		var amt := wheel_slip[i]
		if dusty:
			amt = maxf(amt * 0.8, clampf((spd - 6.0) / 25.0, 0.0, 0.6))
		smokes[i].emitting = amt > 0.12
		smokes[i].amount_ratio = clampf(amt, 0.15, 1.0)


# ---------------------------------------------------------------- model ----

func _mat(c: Color, metal := 0.0, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m


func _emit(c: Color, energy: float) -> StandardMaterial3D:
	var m := _mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, rad: float, length_: float, pos: Vector3, rot: Vector3, m: Material, seg := 20) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = length_
	cm.radial_segments = seg
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _key(keys: Array, zn: float) -> Array:
	if zn <= float(keys[0][0]):
		return keys[0].slice(1)
	for i in range(1, keys.size()):
		var k1: Array = keys[i]
		if zn <= float(k1[0]):
			var k0: Array = keys[i - 1]
			var t := (zn - float(k0[0])) / (float(k1[0]) - float(k0[0]))
			return [lerpf(k0[1], k1[1], t), lerpf(k0[2], k1[2], t), lerpf(k0[3], k1[3], t), lerpf(k0[4], k1[4], t)]
	return keys[keys.size() - 1].slice(1)


func _spow(x: float, p: float) -> float:
	return signf(x) * pow(absf(x), p)


## Lofts a smooth body shell along Z. color_fn(zn, sin_theta, j) -> Color
func _loft(keys: Array, z0n: float, z1n: float, ln: float, wd: float, ht: float, zc: float, ex: float, arches: bool, color_fn: Callable) -> ArrayMesh:
	var n_ring := 28
	var n_sec := int(ceil((z1n - z0n) * ln / 0.07))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	var p2 := 2.0 / ex
	var pn := 2.0 - 2.0 / ex
	for i in n_sec + 1:
		var zn := lerpf(z0n, z1n, float(i) / n_sec)
		var k := _key(keys, zn)
		var yb: float = k[0]
		var yt: float = k[1]
		if arches:
			var zm := zc + zn * ln
			for axle in [a, -b]:
				var dz: float = zm - axle
				var rr := R + 0.07
				if absf(dz) < rr:
					yb = maxf(yb, (R + sqrt(rr * rr - dz * dz)) / ht)
			yb = minf(yb, yt - 0.06)
		var yc := (yb + yt) * 0.5
		var hh := (yt - yb) * 0.5
		var ring := []
		for j in n_ring:
			var th := TAU * j / n_ring
			var c := cos(th)
			var s := sin(th)
			var ey := _spow(s, p2)
			var y := yc + ey * hh
			var tt := (y - yb) / maxf(yt - yb, 0.001)
			var hw := lerpf(k[2], k[3], tt) * wd * 0.5
			var x := _spow(c, p2) * hw
			var nrm := Vector3(_spow(c, pn) / maxf(hw, 0.01), _spow(s, pn) / maxf(hh * ht, 0.01), 0.0).normalized()
			ring.append([Vector3(x, y * ht, zc + zn * ln), nrm, color_fn.call(zn, s, j)])
		rings.append(ring)
	var idx := 0
	for section in rings.size():
		var ring: Array = rings[section]
		for j in n_ring:
			var v: Array = ring[j]
			var tangent: Vector3 = rings[mini(section+1,n_sec)][j][0] - rings[maxi(section-1,0)][j][0]
			var n: Vector3 = v[1]
			n.z = -n.dot(tangent) / maxf(0.0001, tangent.z)
			v[1] = n.normalized()
			st.set_color(v[2])
			st.set_normal(v[1])
			st.add_vertex(v[0])
	for i in n_sec:
		for j in n_ring:
			var j2 := (j + 1) % n_ring
			var A := i * n_ring + j
			var B := i * n_ring + j2
			var C := (i + 1) * n_ring + j
			var D := (i + 1) * n_ring + j2
			for q in [A, C, B, B, C, D]:
				st.add_index(q)
	idx = rings.size() * n_ring
	# end caps
	for e in 2:
		var ring: Array = rings[0] if e == 0 else rings[rings.size() - 1]
		var nz := Vector3(0, 0, -1.0 if e == 0 else 1.0)
		var center := Vector3.ZERO
		for v in ring:
			center += v[0]
		center /= ring.size()
		st.set_color(ring[0][2])
		st.set_normal(nz)
		st.add_vertex(center)
		var ci := idx
		idx += 1
		for v in ring:
			st.set_color(v[2])
			st.set_normal(nz)
			st.add_vertex(v[0])
		for j in n_ring:
			var j2 := (j + 1) % n_ring
			if e == 0:
				st.add_index(ci)
				st.add_index(ci + 1 + j)
				st.add_index(ci + 1 + j2)
			else:
				st.add_index(ci)
				st.add_index(ci + 1 + j2)
				st.add_index(ci + 1 + j)
		idx += n_ring
	return st.commit()


func _build_visual() -> void:
	body = Node3D.new()
	add_child(body)
	var wd: float = spec["width"]
	var ln: float = spec["length"]
	var ht: float = spec["height"]
	var style: String = spec["style"]
	var paint_c: Color = spec["color"]
	var glass_c := Color(0.025, 0.035, 0.05)
	var trim_c := Color(0.03, 0.03, 0.035)
	var stripe_c := Color(0.92, 0.92, 0.9)
	var shell := StandardMaterial3D.new()
	shell.vertex_color_use_as_albedo = true
	shell.metallic = 0.55
	shell.roughness = 0.16
	shell.clearcoat_enabled = true
	shell.clearcoat = 1.0
	shell.clearcoat_roughness = 0.05
	var black := _mat(Color(0.035, 0.035, 0.035), 0.1, 0.6)
	var chrome := _mat(Color(0.85, 0.85, 0.88), 1.0, 0.12)
	var rim_m := _mat(Color(0.12, 0.12, 0.13), 0.9, 0.3)
	var tire := _mat(Color(0.025, 0.025, 0.025), 0.0, 0.88)
	var disc_m := _mat(Color(0.35, 0.35, 0.36), 0.9, 0.45)
	var caliper_m := _mat(Color(0.8, 0.08, 0.05) if style != "pickup" else Color(0.2, 0.2, 0.22), 0.3, 0.4)
	brake_mat = _emit(Color(0.95, 0.03, 0.02), 0.3)
	rev_mat = _emit(Color(1, 1, 1), 0.0)
	head_mat = _emit(Color(1.0, 0.97, 0.9), 0.6)
	var zc := (a - b) * 0.5
	var bk: Array = BODY[style]
	var ck: Array = CABIN[style]

	var body_col := func(zn: float, s: float, j: int) -> Color:
		if s < -0.55:
			return trim_c
		if style == "pickup" and s > 0.85 and zn < -0.08:
			return Color(0.06, 0.06, 0.065)
		if style == "muscle" and (j == 6 or j == 8) and zn > -0.48:
			return stripe_c
		return paint_c
	var cab_col := func(_zn: float, s: float, _j: int) -> Color:
		var roof := _zn > float(ck[1][0]) and _zn < float(ck[-2][0])
		return paint_c if s > 0.82 and roof else glass_c
	var bm := MeshInstance3D.new()
	bm.mesh = _loft(bk, -0.5, 0.5, ln, wd, ht, zc, 5.0, true, body_col)
	bm.material_override = shell
	body.add_child(bm)
	var cm := MeshInstance3D.new()
	cm.mesh = _loft(ck, float(ck[0][0]), float(ck[ck.size() - 1][0]), ln, wd, ht, zc, 3.6, false, cab_col)
	cm.material_override = shell
	body.add_child(cm)

	# lights, grille, exhausts
	var fk := _key(bk, 0.47)
	var rk := _key(bk, -0.47)
	var fy := lerpf(fk[0], fk[1], 0.62) * ht
	var ry := lerpf(rk[0], rk[1], 0.7) * ht
	var fz := zc + ln * 0.5
	var rz := zc - ln * 0.5
	var plate_y := ry - 0.17
	_box(body,Vector3(0.56,0.15,0.055),Vector3(0,plate_y,rz-0.018),black)
	_box(body,Vector3(0.52,0.118,0.01),Vector3(0,plate_y,rz-0.05),_mat(Color.WHITE))
	var plate := Label3D.new()
	plate.text = "KA 03 MG  2417"
	plate.font_size = 48
	plate.modulate = Color.BLACK
	plate.outline_size = 0
	plate.pixel_size = 0.00128
	plate.rotation.y = PI
	plate.position = Vector3(0,plate_y,rz-0.06)
	body.add_child(plate)
	_box(body,Vector3(wd*0.78,0.085,0.12),Vector3(0,ry,rz+0.018),black)
	_box(body,Vector3(wd*0.76,0.019,0.025),Vector3(0,ry+0.01,rz-0.05),brake_mat)
	_box(body,Vector3(wd*0.73,0.085,0.13),Vector3(0,plate_y-0.16,rz+0.021),black)
	for rib in range(-3,4):
		_box(body,Vector3(0.021,0.105,0.14),Vector3(rib*wd*0.078,plate_y-0.18,rz+0.005),black)
	for sx in [-1.0, 1.0]:
		var hx: float = sx * float(fk[3]) * wd * 0.5 * 0.62
		_box(body, Vector3(wd * 0.2, 0.09, 0.16), Vector3(hx, fy, fz - 0.06), head_mat)
		var tx: float = sx * float(rk[3]) * wd * 0.5 * 0.66
		_box(body, Vector3(wd * 0.24, 0.09, 0.14), Vector3(tx, ry, rz + 0.05), brake_mat)
		_box(body, Vector3(0.09, 0.06, 0.12), Vector3(sx * wd * 0.14, ry, rz + 0.04), rev_mat)
		var sp := SpotLight3D.new()
		sp.position = Vector3(hx, fy, fz + 0.1)
		sp.rotation_degrees = Vector3(-5, 180, 0)
		sp.spot_range = 90.0
		sp.spot_angle = 30.0
		sp.spot_angle_attenuation = 0.6
		sp.light_energy = 8.0
		sp.light_volumetric_fog_energy = 2.0
		sp.light_color = Color(1.0, 0.95, 0.85)
		sp.shadow_enabled = sx > 0.0
		sp.visible = false
		body.add_child(sp)
		spots.append(sp)
		# mirrors
		var mz := zc + ln * float(ck[ck.size() - 1][0]) - 0.15
		_box(body, Vector3(0.1, 0.09, 0.18), Vector3(sx * (wd * 0.5 + 0.04), ht * float(ck[0][1]) + 0.08, mz), shell)
	_box(body, Vector3(wd * 0.34, ht * 0.1, 0.1), Vector3(0, lerpf(fk[0], fk[1], 0.3) * ht, fz - 0.04), black)

	var exh := []
	match style:
		"hatch":
			exh = [-0.3]
		"pickup":
			exh = [0.32]
		_:
			exh = [-0.3, 0.3]
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1.0, 0.55, 0.15)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.5, 0.12)
	fm.emission_energy_multiplier = 12.0
	var exy := ht * 0.235
	for ex in exh:
		var exx: float = ex * wd
		_cyl(body, 0.041, 0.02, Vector3(exx, exy, rz - 0.101), Vector3(PI * 0.5, 0, 0), black, 16)
		_cyl(body, 0.051, 0.29, Vector3(exx, exy, rz + 0.05), Vector3(PI * 0.5, 0, 0), chrome, 12)
		var fl := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.55
		sm.radial_segments = 8
		sm.rings = 4
		fl.mesh = sm
		fl.material_override = fm
		fl.rotation = Vector3(PI * 0.5, 0, 0)
		fl.position = Vector3(exx, exy, rz - 0.33)
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fl.visible = false
		body.add_child(fl)
		flames.append(fl)
	flame_light = OmniLight3D.new()
	flame_light.light_color = Color(1.0, 0.55, 0.2)
	flame_light.omni_range = 5.0
	flame_light.position = Vector3(0, exy, rz - 0.5)
	flame_light.visible = false
	body.add_child(flame_light)

	# wings / extras
	if style == "hyper":
		var wy := ht * 0.82
		var wz := rz + 0.3
		_box(body, Vector3(wd * 0.95, 0.035, 0.38), Vector3(0, wy, wz), black)
		for sx in [-1.0, 1.0]:
			_box(body, Vector3(0.04, 0.26, 0.14), Vector3(sx * wd * 0.28, wy - 0.13, wz), black)
			_box(body, Vector3(0.03, 0.18, 0.42), Vector3(sx * wd * 0.475, wy, wz), black)
		_box(body, Vector3(wd * 0.9, 0.03, 0.25), Vector3(0, ht * 0.11, fz - 0.15), black) # splitter
	elif style == "coupe":
		_box(body, Vector3(wd * 0.7, 0.03, 0.14), Vector3(0, ht * 0.62, rz + 0.12), shell)
	elif style == "muscle":
		_box(body, Vector3(wd * 0.28, 0.08, ln * 0.18), Vector3(0, ht * 0.69, zc + ln * 0.28), black)

	# wheels (not children of body so they don't roll with it)
	var tw := 0.22 if style == "hatch" else (0.3 if style == "hyper" else 0.27)
	for i in 4:
		var front := i < 2
		var sx := 1.0 if i % 2 == 0 else -1.0
		var pivot := Node3D.new()
		pivot.position = Vector3(sx * (wd * 0.5 * 0.97 - tw * 0.5), R, a if front else -b)
		add_child(pivot)
		var spinner := Node3D.new()
		pivot.add_child(spinner)
		_cyl(spinner, R, tw, Vector3.ZERO, Vector3(0, 0, PI * 0.5), tire, 28)
		_cyl(spinner, R * 0.7, tw + 0.01, Vector3.ZERO, Vector3(0, 0, PI * 0.5), rim_m, 24)
		var face := sx * (tw * 0.5 + 0.006)
		for k in 5:
			var arm := Node3D.new()
			arm.rotation.x = TAU * k / 5.0
			spinner.add_child(arm)
			_box(arm, Vector3(0.02, R * 0.62, 0.06), Vector3(face, R * 0.33, 0), chrome)
		_cyl(spinner, R * 0.14, 0.03, Vector3(face, 0, 0), Vector3(0, 0, PI * 0.5), chrome, 12)
		_cyl(spinner, R * 0.56, 0.03, Vector3(sx * -0.02, 0, 0), Vector3(0, 0, PI * 0.5), disc_m, 20)
		_box(pivot, Vector3(0.07, R * 0.36, R * 0.24), Vector3(sx * 0.02, R * 0.3, -R * 0.32), caliper_m)
		wheel_pivots.append(pivot)
		wheel_spinners.append(spinner)

	# interior: seats, dash, steering wheel (right-hand drive)
	var cab_b: float = ck[0][1]
	var roof_front: float = ck[3][0]
	var roof_back: float = ck[1][0]
	var cab_mid := zc + ln * (roof_front + roof_back) * 0.5
	var floor_y := ht * cab_b
	var seat_x := -wd * 0.22
	var seat_m := _mat(Color(0.08, 0.07, 0.07), 0.0, 0.85)
	for sx in [seat_x, -seat_x]:
		_box(body, Vector3(0.5, 0.12, 0.5), Vector3(sx, floor_y - 0.05, cab_mid - 0.05), seat_m)
		_box(body, Vector3(0.5, 0.6, 0.12), Vector3(sx, floor_y + 0.22, cab_mid - 0.3), seat_m)
	var dash_z := zc + ln * float(ck[ck.size() - 1][0]) - 0.35
	_box(body, Vector3(wd * 0.84, 0.2, 0.45), Vector3(0, floor_y + 0.05, dash_z), black)
	_box(body, Vector3(float(ck[2][4]) * wd * 0.8, 0.02, (roof_front - roof_back) * ln * 0.8), Vector3(0, ht - 0.07, cab_mid), _mat(Color(0.2, 0.2, 0.21), 0.0, 0.9))
	var gauge := _emit(Color(0.3, 0.6, 1.0), 1.5)
	_box(body, Vector3(0.28, 0.08, 0.02), Vector3(seat_x, floor_y + 0.2, dash_z - 0.2), gauge)
	var sw_base := Node3D.new()
	sw_base.position = Vector3(seat_x, floor_y + 0.2, dash_z - 0.42)
	sw_base.rotation.x = deg_to_rad(-22)
	body.add_child(sw_base)
	steering_wheel = Node3D.new()
	sw_base.add_child(steering_wheel)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.15
	torus.outer_radius = 0.185
	var tmi := MeshInstance3D.new()
	tmi.mesh = torus
	tmi.material_override = black
	tmi.rotation.x = PI * 0.5
	steering_wheel.add_child(tmi)
	_box(steering_wheel, Vector3(0.3, 0.035, 0.03), Vector3.ZERO, black)
	_box(steering_wheel, Vector3(0.035, 0.16, 0.03), Vector3(0, -0.08, 0), black)
	cockpit_pos = Vector3(seat_x, floor_y + (ht - floor_y) * 0.55, cab_mid - 0.15)
	hood_pos = Vector3(0, ht * float(fk[1]) + 0.45, zc + ln * float(ck[ck.size() - 1][0]) + 0.1)

	# tyre smoke emitters (world-space particles)
	smoke_pm = ParticleProcessMaterial.new()
	smoke_pm.direction = Vector3(0, 1, 0)
	smoke_pm.spread = 60.0
	smoke_pm.initial_velocity_min = 0.6
	smoke_pm.initial_velocity_max = 2.0
	smoke_pm.gravity = Vector3(0, 0.5, 0)
	smoke_pm.damping_min = 1.0
	smoke_pm.damping_max = 2.0
	smoke_pm.scale_min = 0.8
	smoke_pm.scale_max = 1.6
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.35))
	sc.add_point(Vector2(1, 3.2))
	var sct := CurveTexture.new()
	sct.curve = sc
	smoke_pm.scale_curve = sct
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.7))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	var fade_t := GradientTexture1D.new()
	fade_t.gradient = fade
	smoke_pm.color_ramp = fade_t
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var pg := Gradient.new()
	pg.set_color(0, Color(1, 1, 1, 1))
	pg.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = pg
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.albedo_texture = puff
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1.2, 1.2)
	quad.material = smat
	for i in 4:
		var gp := GPUParticles3D.new()
		gp.amount = 60
		gp.lifetime = 2.2
		gp.local_coords = false
		gp.process_material = smoke_pm
		gp.draw_pass_1 = quad
		gp.emitting = false
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gp.visibility_aabb = AABB(Vector3(-15, -3, -15), Vector3(30, 15, 30))
		gp.position = Vector3(wheel_pivots[i].position.x, 0.15, wheel_pivots[i].position.z)
		add_child(gp)
		smokes.append(gp)


# Fit trim against the actual rear surface, even on cars with tapered corners.
func _fit_rear_trim(width: float, length_m: float, height_m: float) -> void:
	add_child(trim)
	var triangles := TriangleMesh.new()
	triangles.create_from_faces(exterior.transform * exterior.mesh.get_faces())
	var depth := func(x: float,y: float) -> float:
		var result := triangles.intersect_ray(Vector3(x,y,-length_m),Vector3.BACK)
		return result.position.z if not result.is_empty() else (a-b-length_m)*0.5
	var py := height_m * (0.32 if spec.style != "pickup" else 0.38)
	var pz: float = depth.call(0,py)
	var black := _mat(Color("111318"))
	_box(trim,Vector3(0.545,0.143,0.063),Vector3(0,py,pz-0.01),black)
	_box(trim,Vector3(0.518,0.116,0.012),Vector3(0,py,pz-0.047),_mat(Color("fefbed")))
	_box(trim,Vector3(0.037,0.116,0.014),Vector3(0.24,py,pz-0.049),_mat(Color("1454a1")))
	var plate := Label3D.new()
	plate.text = "KA 03 MG 2417"
	plate.font_size = 52
	plate.modulate = Color.BLACK
	plate.outline_size = 0
	plate.pixel_size = 0.00114
	plate.rotation.y = PI
	plate.position = Vector3(-0.015,py,pz-0.06)
	trim.add_child(plate)
	for side in [-1,1]:
		var y := height_m * (0.51 if spec.style != "pickup" else 0.48)
		for i in 7:
			var x: float = side*width*(0.246+i*0.029)
			var z: float = depth.call(x,y)
			var slope: float = (depth.call(x+0.02,y)-depth.call(x-0.02,y))/0.04
			var w := width*0.03*sqrt(1+minf(1,slope*slope))
			var yaw_lamp := -atan(clampf(slope,-1.0,1.0))
			var bezel := _box(trim,Vector3(w,0.091,0.062),Vector3(x,y,z-0.006),black)
			bezel.rotation.y = yaw_lamp
			var lens := _box(trim,Vector3(w,0.037,0.035),Vector3(x,y+0.01,z-0.04),brake_mat)
			lens.rotation.y = yaw_lamp
			if i<2:
				_box(trim,Vector3(w,0.017,0.025),Vector3(x,y-0.023,z-0.038),rev_mat)
