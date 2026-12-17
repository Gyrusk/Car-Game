extends Node3D
## Paired left-hand circuits. Each vehicle follows its predecessor in arc length.
class Vehicle:
	var route: Curve2D
	var ahead: int
	var model: Node3D
	var distance := 0.0
	var speed := 0.0
	var cruise := 0.0
	var half_length := 0.0
	var radius := 0.0
	var pos := Vector2.ZERO
	var heading := Vector2.ZERO

	func update_pose() -> void:
		var length := route.get_baked_length()
		distance = fposmod(distance,length)
		pos = route.sample_baked(distance)
		heading = (route.sample_baked(fposmod(distance+0.6,length)) - route.sample_baked(fposmod(distance-0.6,length))).normalized()
		model.position = Vector3(pos.x,0.12,pos.y)
		model.rotation.y = atan2(heading.x,heading.y)

var fleet: Array[Vehicle] = []
const Models = preload("res://scripts/models.gd")
const FLEET_MODELS := ["indian-state-transport-bus","indian-auto-rickshaw","black-cruiser-motorcycle","realistic-modern-car","blue-hatchback-car","classic-indian-sedan-car","compact-suv","indian-decorated-truck"]
const HEIGHTS := [3.2,1.78,1.13,1.46,1.51,1.59,1.69,3.15]

var lamps := ShaderMaterial.new()
var accumulated := 0.0

func build() -> void:
	lamps.shader = Shader.new()
	lamps.shader.code = """
shader_type spatial;
uniform float brightness;
instance uniform vec4 tint : source_color;
void fragment() {
	ALBEDO = tint.rgb;
	EMISSION = tint.rgb * brightness;
}
"""
	for extent in [80,160,240]:
		for dir in [-1,1]:
			var path := Curve2D.new()
			var radius: float = extent - dir*2.65
			var bend: float = 8.0 - dir*2.65
			for corner in 4:
				var rot: float = -dir * corner * PI/2
				var center := Vector2(-radius+bend,dir*(radius-bend)).rotated(rot)
				for k in 13:
					path.add_point(center + Vector2(-bend,0).rotated(rot-dir*k*PI/24))
			path.add_point(path.get_point_position(0))
			var first := fleet.size()
			var count: int = extent / 5
			for k in count:
				var car := Vehicle.new()
				var kind := (k*3+first)%7
				if k%17 == 0:
					kind = 7
				car.route = path
				car.distance = (k+0.9)*path.get_baked_length()/count
				car.cruise = [8.2,9.4,10.6,11.2,9.8,10.0,10.4,7.7][kind]
				car.half_length = [3.85,1.35,1.0,2.05,2.05,2.05,2.05,3.7][kind]
				car.radius = [1.12,0.72,0.36,0.87,0.87,0.87,0.87,1.13][kind]
				car.model = Node3D.new()
				add_child(car.model)
				var dims := Vector3(car.radius*2,HEIGHTS[kind],car.half_length*2)
				Models.place(car.model,FLEET_MODELS[kind],dims,Transform3D.IDENTITY,195)
				add_lights(car.model,dims)
				car.update_pose()
				fleet.append(car)
			for k in count:
				fleet[first+k].ahead = first+(k+1)%count

func tick(dt: float, player: CarSim) -> void:
	# Update the route solver at 60 Hz. Contacts still use every 120 Hz
	# vehicle step so a collision cannot pass through on a skipped AI tick.
	accumulated += dt
	if accumulated < 1.0/60.0:
		var focus := Vector2(player.px,player.pz)
		for vehicle in fleet:
			if vehicle.pos.distance_squared_to(focus)<64:
				resolve(player,vehicle)
		return
	dt = accumulated
	accumulated = 0.0
	var p := Vector2(player.px,player.pz)
	var offsets := {}
	for car in fleet:
		var length := car.route.get_baked_length()
		var gap := fposmod(fleet[car.ahead].distance-car.distance,length)-car.half_length-fleet[car.ahead].half_length
		var target := minf(car.cruise, fleet[car.ahead].speed + (gap-2.0-car.speed*0.95)*0.7)
		var future := car.route.sample_baked(fposmod(car.distance+10,length))
		if (future-car.pos).normalized().dot(car.heading) < 0.96:
			target = minf(target,4.4)
		if car.pos.distance_squared_to(p) < 900:
			if not offsets.has(car.route):
				offsets[car.route] = car.route.get_closest_offset(p)
			var along := fposmod(offsets[car.route]-car.distance+length/2,length)-length/2
			var lane := car.route.sample_baked(fposmod(car.distance+along,length))
			if along > 0 and lane.distance_to(p) < car.radius+1.25:
				gap = minf(gap,along-car.half_length-2.5)
				target = minf(target,sqrt(maxf(0,10*(gap-4.6))))
		car.speed = move_toward(car.speed,maxf(0,target),dt*(6.0 if target < car.speed else 2.2))
		car.distance += minf(car.speed*dt,maxf(0,gap-0.3))
		car.update_pose()
		if car.pos.distance_squared_to(p) < 64:
			resolve(player,car)

func resolve(c: CarSim, other: Vehicle) -> void:
	var forward := Vector2(sin(c.yaw),cos(c.yaw))
	var left := Vector2(forward.y,-forward.x)
	var radius := float(c.spec.width)*0.5
	var half := float(c.spec.length)*0.5-radius
	var span := other.half_length-other.radius
	for offset in [-half,0.0,half]:
		var diff: Vector2 = Vector2(c.px,c.pz)+forward*offset-other.pos
		diff -= other.heading*clampf(diff.dot(other.heading),-span,span)
		var depth := radius + other.radius - diff.length()
		if depth <= 0:
			continue
		var n := diff.normalized()
		c.px += n.x*depth
		c.pz += n.y*depth
		var closing := n.dot(other.heading*other.speed-forward*c.u-left*c.v)
		if closing > 0:
			c.u += n.dot(forward)*closing
			c.v += n.dot(left)*closing
			c.impact = maxf(c.impact,closing)
			c.hit_pos = Vector3(c.px-n.x*radius,0.65,c.pz-n.y*radius)
			other.speed = 0.0

func add_lights(parent: Node3D, dims: Vector3) -> void:
	for side in [-1,1]:
		for end in [-1,1]:
			var lamp := MeshInstance3D.new()
			var lens := BoxMesh.new()
			lens.size = Vector3(dims.x*0.13,0.061,0.04)
			lamp.mesh = lens
			lamp.material_override = lamps
			lamp.set_instance_shader_parameter("tint",Color("ff361b") if end<0 else Color("fff4cf"))
			lamp.position = Vector3(dims.x*side*0.33,minf(dims.y*0.48,0.9),end*(dims.z/2-0.035))
			lamp.visibility_range_end = 80
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(lamp)
