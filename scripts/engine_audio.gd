class_name EngineAudio
extends Node
## Fully synthesized sound: engine (firing pulses per cylinder count), starter motor,
## tyre squeal, wind/road noise, gear grind, shift clack, stall clunk, crash, horn.

const SR := 24000.0

var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var rpm := 0.0
var eng_load := 0.0
var running := false
var cranking := false
var cyl := 4
var diesel := false
var speed := 0.0
var squeal := 0.0
var grass := 0.0
var horn := false
var lug := 0.0
var master := 1.0
var rain := 0.0
var boost := 0.0
var _boost_s := 0.0
var _pop := 0.0
var _ph_p := 0.0
var _bov := 0.0
var _ph_t := 0.0
var _lpr := 0.0

var _ph := 0.0
var _ph_c := 0.0
var _ph_sq := 0.0
var _ph_st := 0.0
var _ph_h1 := 0.0
var _ph_h2 := 0.0
var _ph_g := 0.0
var _ph_k := 0.0
var _lp := 0.0
var _lpn := 0.0
var _lpn2 := 0.0
var _amp := 0.0
var _rpm_s := 0.0
var _tt := 0.0
var _grind := 0.0
var _crash := 0.0
var _clunk := 0.0
var _clack := 0.0


func _ready() -> void:
	player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SR
	gen.buffer_length = 0.08
	player.stream = gen
	player.volume_db = -4.0
	add_child(player)
	player.play()
	playback = player.get_stream_playback()


func set_car(spec: Dictionary) -> void:
	cyl = spec["cyl"]
	diesel = spec["diesel"]


func grind() -> void:
	_grind = 0.45


func crash(level: float) -> void:
	_crash = maxf(_crash, clampf(level / 10.0, 0.2, 1.0))


func clunk() -> void:
	_clunk = 0.9


func clack() -> void:
	_clack = 0.5


func pop() -> void:
	_pop = randf_range(0.7, 1.0)
	_ph_p = 0.0


func _process(_delta: float) -> void:
	if playback == null:
		return
	var n := playback.get_frames_available()
	if n <= 0:
		return
	var inv := 1.0 / SR
	var target_amp := 0.0
	if running:
		target_amp = 0.28 + 0.5 * eng_load
	elif rpm > 50.0:
		target_amp = 0.05
	var lump := 0.35 if cyl >= 8 else (0.15 if diesel else 0.08)
	var fc := 350.0 + 2200.0 * eng_load + rpm * 0.25
	if diesel:
		fc += 600.0
	var k_lp := 1.0 - exp(-TAU * fc / SR)
	var noise_mix := 0.5 if diesel else 0.25
	var wind := clampf(speed / 60.0, 0.0, 1.0) * 0.22
	var buf := PackedVector2Array()
	buf.resize(n)
	for i in n:
		_tt += inv
		_amp += (target_amp - _amp) * 0.0015
		_rpm_s += (rpm - _rpm_s) * 0.01
		var fire_hz := _rpm_s / 60.0 * cyl * 0.5
		_ph += fire_hz * inv
		if _ph >= 1.0:
			_ph -= 1.0
		_ph_c += _rpm_s / 120.0 * inv
		if _ph_c >= 1.0:
			_ph_c -= 1.0
		var q := 1.0 - _ph
		var env := q * q * q * q
		var nz := randf() * 2.0 - 1.0
		var x := sin(TAU * _ph) * 0.45 + env * (0.6 + nz * noise_mix) + sin(TAU * _ph_c) * lump
		if lug > 0.05:
			x *= 1.0 - lug * 0.5 * (0.5 + 0.5 * sin(TAU * 7.0 * _tt))
		_lp += (x - _lp) * k_lp
		var s := _lp * _amp

		if cranking:
			_ph_st += 150.0 * inv
			if _ph_st >= 1.0:
				_ph_st -= 1.0
			var chug := 0.55 + 0.45 * sin(TAU * 9.0 * _tt)
			s += (sin(TAU * _ph_st) * 0.16 + nz * 0.08) * chug
		if squeal > 0.02:
			_ph_sq += (800.0 + 70.0 * sin(TAU * 5.0 * _tt)) * inv
			if _ph_sq >= 1.0:
				_ph_sq -= 1.0
			s += (sin(TAU * _ph_sq) * 0.16 + nz * 0.04) * squeal
		_lpn += (nz - _lpn) * 0.06
		s += _lpn * (wind + grass * 0.6)
		if _grind > 0.0:
			_grind -= inv
			_ph_g += (1900.0 + 500.0 * randf()) * inv
			if _ph_g >= 1.0:
				_ph_g -= 1.0
			s += (nz * 0.35 * (0.5 + 0.5 * sin(TAU * 41.0 * _tt)) + sin(TAU * _ph_g) * 0.14) * minf(_grind * 4.0, 1.0)
		if _crash > 0.001:
			_lpn2 += (nz - _lpn2) * 0.2
			s += _lpn2 * _crash * 1.4
			_crash *= 0.9996
		if _clunk > 0.001:
			_ph_k += 48.0 * inv
			s += sin(TAU * _ph_k) * _clunk * 0.7
			_clunk *= 0.99975
		if _clack > 0.001:
			s += nz * _clack * 0.5
			_clack *= 0.997
		if _pop > 0.002:
			_ph_p += 70.0 * inv
			s += (nz * 0.9 + sin(TAU * _ph_p) * 0.8) * _pop
			_pop *= 0.9985
		# turbo: spool whistle, blow-off valve when lifting at boost
		var b_prev := _boost_s
		_boost_s += (boost - _boost_s) * 0.00025
		if b_prev > 0.35 and boost < 0.05 and _bov <= 0.0:
			_bov = b_prev
		if _boost_s > 0.02:
			_ph_t += (2200.0 + 5200.0 * _boost_s) * inv
			_ph_t -= floorf(_ph_t)
			s += sin(TAU * _ph_t) * _boost_s * 0.05
		if _bov > 0.002:
			s += nz * _bov * 0.28
			_bov *= 0.99965
		if rain > 0.0:
			_lpr += (nz - _lpr) * 0.5
			s += (_lpr * 0.12 + (nz * 0.25 if randf() < 0.002 else 0.0)) * rain
		if horn:
			_ph_h1 += 415.0 * inv
			_ph_h2 += 523.0 * inv
			_ph_h1 -= floorf(_ph_h1)
			_ph_h2 -= floorf(_ph_h2)
			s += (0.09 if _ph_h1 < 0.5 else -0.09) + (0.09 if _ph_h2 < 0.5 else -0.09)
		s = clampf(s * master, -1.0, 1.0)
		buf[i] = Vector2(s, s)
	playback.push_buffer(buf)
