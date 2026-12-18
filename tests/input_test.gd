extends SceneTree
## End-to-end keyboard flow through the real main scene:
## menu -> DRIVE -> Shift+I start -> Shift+E first gear -> W throttle -> release clutch -> car moves.
## Run: godot --headless --fixed-fps 60 --path . -s tests/input_test.gd
var main: Node
var frame := 0
var failed := false
var pressed_now := {}

func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func tap(code: Key, at: int) -> void:
	if frame == at:
		key(code, true)
	if frame == at + 2:
		key(code, false)

func _init() -> void:
	# Holding hazards must never also select neutral.
	for duration in [8, 90]:
		var combo := {}
		var taps := 0
		var holds := 0
		for i in duration + 2:
			var mask := InputMgr.hold_combo_step(combo, i < duration, 1.0 / 120.0, InputMgr.DPAD_HOLD_TIME, true)
			if mask & InputMgr.COMBO_PRIMARY:
				taps += 1
			if mask & InputMgr.COMBO_HOLD:
				holds += 1
		if taps + holds != 1 or (duration == 90) != (holds == 1):
			push_error("FAIL: tap and hold actions must be exclusive")
			failed = true
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_dt: float) -> bool:
	frame += 1
	tap(KEY_ENTER, 3)            # DRIVE! (menu default selection)
	tap(KEY_SHIFT, 30)           # hold clutch -> not a tap; release later
	if frame == 31: key(KEY_I, true)
	if frame == 33: key(KEY_I, false)
	if frame == 34: key(KEY_SHIFT, false)
	if frame == 12 and main.menu_open:
		push_error("FAIL: menu did not close on Enter")
		failed = true
	# wait for crank (~0.7 s = 42 frames after I), then hold clutch fully in
	if frame == 84:
		key(KEY_SHIFT, true)     # clutch in
	if frame == 96:
		key(KEY_E, true)         # first gear once the clutch is fully disengaged
	if frame == 98:
		key(KEY_E, false)
	if frame == 100:
		key(KEY_W, true)         # throttle
	if frame == 118:
		key(KEY_SHIFT, false)    # release clutch slowly (keyboard ramps down)
	if frame == 118 + 200:
		var c = main.car
		print("INPUT FLOW: menu_open=%s state=%s gear=%s speed=%.1f km/h rpm=%.0f events_ok" % [str(main.menu_open), c.dt.state, c.dt.gear_label(), c.speed_kmh(), c.dt.rpm()])
		if main.menu_open or c.dt.state != "running" or c.dt.gear != 1 or c.speed_kmh() < 2.0:
			push_error("FAIL: keyboard flow did not result in a moving car in first gear")
			failed = true
		print("INPUT TEST: ", "FAILED" if failed else "ALL PASSED")
		quit(1 if failed else 0)
	return false
