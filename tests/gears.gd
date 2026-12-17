extends SceneTree
const STEP := 1.0/480

func driving(s: Dictionary, gear: int, kmh: float, throttle: float, grade: float, launch := false) -> float:
	var d := Drivetrain.new(s)
	d.state = "running"
	d.gear = gear
	d.throttle = throttle
	var speed := kmh/3.6
	d.wheel_w = speed/s.wheel_radius
	d.engine_w = d.idle_rpm/d.TO_RPM if launch else d.ratio()*d.wheel_w
	for i in 2400:
		d.rough = 0.5
		if launch:
			d.set_clutch(lerpf(d.bite_start()+0.01,d.bite-d.bite_width*0.5-0.01,minf(i*STEP/2,1)))
		speed = move_toward(speed,0,STEP*9.81*0.013)-STEP*9.81*grade
		speed = d.step(STEP,speed,s.mass,s.wheel_radius,s.mass*5.4,0)
		if d.state == "stalled":
			return 0.0
		if not launch and i == 0:
			assert(absf(d.speed_at_rpm(gear,d.rpm())-speed*3.6)<0.01)
	return speed*3.6

func _init():
	for s in CarData.all():
		var d := Drivetrain.new(s)
		var launch := driving(s,1,0,0.35,0,true)
		var level := driving(s,3,21,0,0)
		var hill := driving(s,3,21,0,0.09)
		var crawl := driving(s,1,d.speed_at_rpm(1,d.idle_rpm),0,0.045)
		print(s.name," launch ",snappedf(launch,0.1)," third 21 flat ",snappedf(level,0.1)," uphill ",snappedf(hill,0.1)," first crawl ",snappedf(crawl,0.1))
		assert(launch>0 and hill<level)
		if s.model=="red-sports-car":
			assert(absf(d.speed_at_rpm(3,900)-20.88)<0.05 and hill==0)
		if s.model=="green-off-road-4x4":
			assert(crawl>4)
		assert(driving(s,3,0,0.30,0,true)==0)
		for g in range(2,d.n_gears+1):
			assert(d.speed_at_rpm(g,d.idle_rpm)>d.speed_at_rpm(g-1,d.idle_rpm))
	quit()
