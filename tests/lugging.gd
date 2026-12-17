extends SceneTree
const H := 1.0/480.0

func run(s: Dictionary, g: int, kmh: float, grade: float, pedal: float, clutch: float) -> Dictionary:
	var d := Drivetrain.new(s)
	d.state = "running"
	d.gear = g
	d.throttle = pedal
	d.set_clutch(clutch)
	var speed := kmh/3.6
	d.wheel_w = speed/s.wheel_radius
	d.engine_w = d.idle_rpm/d.TO_RPM if clutch>0 else d.wheel_w*d.ratio()
	var peak := 0.0
	var shake := 0.0
	for i in 9600:
		var drag: float = 0.6*s.cda*speed*speed/s.mass
		speed = move_toward(speed,0,H*(9.81*0.013+drag))-H*9.81*grade
		speed = d.step(H,speed,s.mass,s.wheel_radius,s.mass*5.4,0)
		peak = maxf(peak,d.lug)
		shake = maxf(shake,absf(d.shudder))
		if d.state=="stalled":
			return {"stall":true,"seconds":i*H,"peak":peak,"shake":shake,"kmh":speed*3.6}
	return {"stall":false,"peak":peak,"shake":shake,"kmh":speed*3.6}

func _init():
	var failed := false
	for s in CarData.all():
		var level := run(s,3,18,0,0,0)
		var hill := run(s,3,18,0.06,0.08,0)
		var open := run(s,3,18,0,0,1)
		var first := run(s,1,Drivetrain.new(s).speed_at_rpm(1,s.idle),0,0,0)
		print(s.name," 18 km/h in third, closed throttle ",level," 6% grade ",hill," idle first ",first.kmh)
		if open.stall or open.peak>0 or first.stall or not hill.stall or hill.peak<0.55 or hill.shake<0.25:
			push_error("Unexpected low speed response: "+s.name)
			failed = true
		if s.model=="blue-hatchback-car" and not level.stall:
			failed = true
	quit(1 if failed else 0)
