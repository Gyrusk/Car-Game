extends Node
## Minimal flat test surface implementing the GameWorld query API used by CarSim.
## Used by fast physics / vehicle-rig unit tests that do not need the full map.
var grip := 1.0
var bumps := 0.0 # optional sinusoidal micro height amplitude (m)


func height(_x: float, _z: float) -> float:
	return 0.0


func normal_at(x: float, z: float) -> Vector3:
	if bumps > 0.0:
		return Vector3(0.0, 1.0, -bumps * 2.0 * cos(z * 2.0)).normalized()
	return Vector3.UP


func surface_at(_x: float, _z: float) -> float:
	return 1.0


func water_depth(_x: float, _z: float) -> float:
	return 0.0


func set_wet(w: float) -> void:
	grip = 1.0 - 0.22 * w


func road_micro_height(_x: float, z: float) -> float:
	if bumps > 0.0:
		return bumps * sin(z * 2.0)
	return 0.0


func surface_grip_at(_x: float, _z: float) -> float:
	return 0.68


func collide_circle(_c: Vector2, _rad: float) -> Vector3:
	return Vector3.ZERO


func nearest_road(x: float, z: float) -> Dictionary:
	return {"pos": Vector2(x, 0.0), "dir": Vector2(0.0, 1.0)}
