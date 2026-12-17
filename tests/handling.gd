extends SceneTree

func _init() -> void:
	var w := GameWorld.new()
	root.add_child(w)
	w.build()
	for spec in CarData.all():
		var c := CarSim.new()
		root.add_child(c)
		c.setup(spec,w)
		for gear in range(4,c.dt.n_gears+1):
			c.place(2.65,-130,0)
			c.dt.state = "running"
			c.dt.gear = gear
			c.u = 16.0
			c.free_w = c.u/c.R
			c.dt.wheel_w = c.free_w
			c.dt.engine_w = c.free_w*c.dt.ratio()
			c.in_brake = 0.3
			c.in_clutch = 0
			for i in 1200:
				c.physics_step(1.0/120)
				if c.dt.state == "stalled":
					break
			print(spec.name," gear ",gear," stall km/h ",snappedf(c.speed_kmh(),0.1))
			assert(c.dt.state == "stalled" and c.speed_kmh()>10)
		for wet in [0.0,1.0]:
			w.set_wet(wet)
			c.place(2.65,-130,0)
			c.dt.state = "running"
			c.dt.engine_w = c.dt.idle_rpm/Drivetrain.TO_RPM
			c.in_clutch = 1
			c.u = 25
			c.free_w = c.u/c.R
			c.dt.wheel_w = c.free_w
			c.in_brake = 1
			var active := false
			var slip := 0.0
			for i in 900:
				c.physics_step(1.0/120)
				active = active or c.abs_timer>0
				if c.u>3:
					slip = maxf(slip,1-c.dt.wheel_w*c.R/c.u)
					if c.drive!="AWD":
						slip = maxf(slip,1-c.free_w*c.R/c.u)
				if c.u<0.05:
					break
			print("wet ",wet," ABS ",active," slip ",snappedf(slip,0.01)," stop m ",snappedf(c.pz+130,0.1))
			assert(c.dt.state=="running" and c.u<0.05 and slip<0.45)
			assert(active or wet==0)
		w.set_wet(0)
		c.free()
	quit()
