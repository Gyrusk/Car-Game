extends SceneTree
var f := 0
func _process(_d: float) -> bool:
	f += 1
	if f == 60:
		for id in Input.get_connected_joypads():
			print("PAD ", id, ": ", Input.get_joy_name(id), " | guid ", Input.get_joy_guid(id), " | L2 ", Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT), " R2 ", Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT))
		if Input.get_connected_joypads().is_empty():
			print("NO PADS")
		return true
	return false
