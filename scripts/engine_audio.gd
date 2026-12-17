class_name EngineAudio
extends Node
## Fully procedural vehicle audio synthesizer.
##
## Each vehicle gets its own voice derived from its spec (cylinder count, petrol/diesel,
## turbo, displacement, mass, redline, style): firing-order tones, uneven firing pulse
## pattern, exhaust growl, intake roar, diesel clatter/injector knock, idle shake and
## cold idle hunt, lugging misfire/knock, rev-limiter cut crackle, overrun pops, turbo
## spool / blow-off valve, starter chug and crank-to-fire flare.
##
## Foley: tyre squeal, wind/road/gravel, rain, gear grind (ratcheting metal), shift clack,
## stall clunk + shudder, crash (thud + crunch + glass), dual-tone car / truck air horn,
## backfire pops.
##
## Performance: AudioStreamGenerator at 24 kHz (Godot resamples to the device rate).
## Synthesis uses pre-generated noise/drop/sine/pulse tables (no random calls in the
## per-sample loop), block-rate parameter smoothing and a fast table-driven inner loop.
## In headless / Dummy driver mode playback is skipped cleanly.

const SR := 24000.0
const SIN_N := 1024
const SIN_MASK := 1023
const NZ_N := 16384
const NZ_MASK := 16383
const PULSE_N := 1024
const LIM_T := 0.62
const LIM_SPAN := 0.36
const LIM_CEIL := 0.985
const INV_LIM_SPAN := 1.0 / (1.0 - LIM_T)

@export_group("Mix levels")
@export_range(0.0, 2.0, 0.01) var engine_level := 0.46
@export_range(0.0, 2.0, 0.01) var starter_level := 0.72
@export_range(0.0, 2.0, 0.01) var wind_level := 0.24
@export_range(0.0, 2.0, 0.01) var grass_level := 0.42
@export_range(0.0, 2.0, 0.01) var rain_level := 0.36
@export_range(0.0, 2.0, 0.01) var squeal_level := 0.30
@export_range(0.0, 2.0, 0.01) var foley_level := 0.85
@export_range(0.0, 2.0, 0.01) var horn_level := 0.155
@export_range(0.0, 2.0, 0.01) var turbo_level := 0.085
@export_range(0.0, 2.0, 0.01) var bov_level := 0.32
@export_range(0.0, 1.0, 0.01) var interior_mul := 0.30 ## Low-pass multiplier for cockpit view.
@export_range(0.0, 1.0, 0.01) var interior_gain := 0.22 ## Cabin resonance / darkening amount.
@export_range(0.04, 0.25, 0.01) var buffer_seconds := 0.10

# --- public inputs (kept compatible with main.gd) ---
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

# --- additions ---
var interior := false ## Cockpit camera: darker engine, cabin resonance, less hiss.
var turbo := false
var idle_rpm := 850.0
var redline := 6500.0
var limiter_rpm := 6650.0
var inertia := 0.15
var horn_kind := -1 ## -1 auto (4x4s/pickups get the truck horn), 0 = car dual tone, 1 = truck air horn.
var engine_name := ""

# --- voice (built from spec in _build_voice) ---
var _v_fire := 0.46
var _v_crank := 0.10
var _v_half := 0.04
var _v_two := 0.12
var _v_three := 0.04
var _v_buzz := 0.0
var _v_presence := 0.85
var _v_trim := 1.0
var _v_h4 := 0.09
var _v_h6 := 0.055
var _v_h8 := 0.035
var _v_pulse := 0.60
var _v_pat := PackedFloat32Array([1.0, 0.95, 1.0, 0.92])
var _v_pulse_att := 0.055
var _v_pulse_decay := 1.05
var _v_lump := 0.10
var _v_clatter := 0.0
var _v_knock := 0.0
var _v_knock_hz := 1900.0
var _v_bright := 1.0
var _v_intake := 0.24
var _v_rasp := 0.12
var _v_idle_shake := 0.03
var _v_overrun := 0.15
var _v_tone := 1.0
var _v_turbo := 1.0
var _v_horn_auto := 0
var _pulse_tab := PackedFloat32Array()

# --- lookup tables ---
var _sin_tab := PackedFloat32Array()
var _sharp_tab := PackedFloat32Array()
var _nz := PackedFloat32Array()
var _drop_tab := PackedFloat32Array()

# --- fixed filter coefficients / decay constants ---
var _k_dc := 0.0
var _k_sub := 0.0
var _k_mid := 0.0
var _k_cab := 0.0
var _k_in := 0.0
var _k_in2 := 0.0
var _k_w := 0.0
var _k_w2 := 0.0
var _k_wh := 0.0
var _k_rain := 0.0
var _k_gr1 := 0.0
var _k_gr2 := 0.0
var _k_cr := 0.0
var _k_ck := 0.0
var _k_bov := 0.0
var _k_sq := 0.0
var _m_crash := 0.0
var _m_glass := 0.0
var _m_clunk := 0.0
var _m_clack := 0.0
var _m_pop := 0.0
var _m_bov := 0.0
var _m_stall := 0.0
var _m_fire := 0.0

# --- block-rate smoothed state ---
var _rpm_s := 0.0
var _load_s := 0.0
var _amp := 0.0
var _boost_s := 0.0
var _master_s := 1.0
var _int_s := 0.0
var _horn_env := 0.0
var _horn_kind_s := 0.0
var _squeal_s := 0.0
var _wind_s := 0.0
var _grass_s := 0.0
var _rain_s := 0.0
var _lug_s := 0.0
var _cold := 0.0
var _warm := 0.0 ## 0 = stone cold (idle hunt), 1 = fully warmed up. Persists across restarts.
var _bov := 0.0
var _fire := 0.0
var _stall := 0.0
var _prev_running := false
var _prev_boost_in := 0.0
var _crackle_cd := 0.0
var _lim_active := false

# --- event envelopes ---
var _grind := 0.0
var _crash := 0.0
var _crash_g := 0.0
var _clunk := 0.0
var _clack := 0.0
var _pop := 0.0
var _pop_hz := 74.0

# --- oscillator phases / filter states (copied to locals in the hot loop) ---
var _ph_f := 0.0
var _ph_c := 0.0
var _ph_h := 0.0
var _ph_l := 0.0
var _ph_t := 0.0
var _ph_st := 0.0
var _ph_ch := 0.0
var _ph_sq := 0.0
var _ph_h1 := 0.0
var _ph_h2 := 0.0
var _ph_h3 := 0.0
var _ph_h4 := 0.0
var _ph_kn := 0.0
var _ph_g := 0.0
var _ph_gr := 0.0
var _ph_k := 0.0
var _ph_ck := 0.0
var _ph_cr := 0.0
var _ph_gl := 0.0
var _ph_p := 0.0
var _ph_lim := 0.0
var _ph_fl := 0.0
var _ph_sh := 0.0
var _pi := 0
var _ni := 0
var _rat_hz := 32.0
var _rat_seed := 0x13579BDF
var _lp_sub := 0.0
var _lp_mid := 0.0
var _lp_eng := 0.0
var _lp_eng2 := 0.0
var _lp_cab := 0.0
var _lp_ex := 0.0
var _lp_in := 0.0
var _lp_in2 := 0.0
var _lp_w := 0.0
var _lp_w2 := 0.0
var _lp_wh := 0.0
var _lp_r := 0.0
var _lp_sq := 0.0
var _lp_gr1 := 0.0
var _lp_gr2 := 0.0
var _lp_k := 0.0
var _lp_ck := 0.0
var _lp_cr := 0.0
var _lp_pop := 0.0
var _lp_bov := 0.0
var _lp_sp := 0.0
var _dc_l := 0.0
var _dc_r := 0.0

var _rng := 0x2545F491
var _buf := PackedVector2Array()
var _headless := false
var _built := false


func _init() -> void:
	_build_tables()
	_build_voice({})


func _ready() -> void:
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = "EngineSynth"
		var gen := AudioStreamGenerator.new()
		gen.mix_rate = SR
		gen.buffer_length = buffer_seconds
		player.stream = gen
		player.volume_db = 0.0
		add_child(player)
	_start_playback()


func _start_playback() -> void:
	if playback != null or player == null or _headless or not is_inside_tree():
		return
	_headless = AudioServer.get_driver_name() == "Dummy"
	if _headless:
		# Headless/server/Dummy audio driver: no playback, synthesis stays idle.
		playback = null
		return
	if not player.playing:
		player.play()
	playback = player.get_stream_playback()


func _build_tables() -> void:
	_sin_tab.resize(SIN_N)
	for i in SIN_N:
		_sin_tab[i] = sin(TAU * float(i) / float(SIN_N))
	_nz.resize(NZ_N)
	_drop_tab.resize(NZ_N)
	_sharp_tab.resize(PULSE_N)
	_pulse_tab.resize(PULSE_N)
	var st: int = 0x1234ABCD
	var grain := 0.0
	for i in NZ_N:
		st ^= (st << 13) & 0x7FFFFFFF
		st ^= st >> 17
		st ^= (st << 5) & 0x7FFFFFFF
		st &= 0x7FFFFFFF
		_nz[i] = float(st & 0xFFFF) * (2.0 / 65536.0) - 1.0
		if (st & 0x3FF) < 2:
			grain = 0.55 + 0.45 * (float((st >> 10) & 255) / 255.0)
		grain *= 0.86
		_drop_tab[i] = grain * (float((st >> 20) & 1023) * (2.0 / 1024.0) - 1.0)
	for i in PULSE_N:
		var t := float(i) / float(PULSE_N)
		_sharp_tab[i] = (t / 0.02) if t < 0.02 else pow((1.0 - t) / 0.98, 4.2)
	var inv := 1.0 / SR
	_k_dc = 1.0 - exp(-TAU * 16.0 * inv)
	_k_sub = 1.0 - exp(-TAU * 42.0 * inv)
	_k_mid = 1.0 - exp(-TAU * 190.0 * inv)
	_k_cab = 1.0 - exp(-TAU * 150.0 * inv)
	_k_in = 1.0 - exp(-TAU * 1300.0 * inv)
	_k_in2 = 1.0 - exp(-TAU * 420.0 * inv)
	_k_w = 1.0 - exp(-TAU * 240.0 * inv)
	_k_w2 = 1.0 - exp(-TAU * 850.0 * inv)
	_k_wh = 1.0 - exp(-TAU * 2200.0 * inv)
	_k_rain = 1.0 - exp(-TAU * 1100.0 * inv)
	_k_gr1 = 1.0 - exp(-TAU * 2600.0 * inv)
	_k_gr2 = 1.0 - exp(-TAU * 1400.0 * inv)
	_k_cr = 1.0 - exp(-TAU * 350.0 * inv)
	_k_ck = 1.0 - exp(-TAU * 1200.0 * inv)
	_k_bov = 1.0 - exp(-TAU * 1800.0 * inv)
	_k_sq = 1.0 - exp(-TAU * 900.0 * inv)
	_m_crash = exp(-inv / 0.11)
	_m_glass = exp(-inv / 0.05)
	_m_clunk = exp(-inv / 0.15)
	_m_clack = exp(-inv / 0.013)
	_m_pop = exp(-inv / 0.034)
	_m_bov = exp(-inv / 0.20)
	_m_stall = exp(-inv / 0.55)
	_m_fire = exp(-inv / 0.20)


func _randf() -> float:
	_rng = (_rng * 1664525 + 1013904223) & 0x7FFFFFFF
	return float(_rng & 0xFFFF) * (1.0 / 65536.0)


## Accepts bool, numeric or a turbo config Dictionary (the catalog uses both forms).
func _flag(v: Variant) -> bool:
	if v is bool:
		return v
	if v is Dictionary:
		return not (v as Dictionary).is_empty()
	if v is int or v is float:
		return float(v) != 0.0
	return false


func _pulse_value(t: float) -> float:
	var a := clampf(_v_pulse_att, 0.01, 0.45)
	if t < a:
		return t / a
	return pow((1.0 - t) / (1.0 - a), _v_pulse_decay)


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

func set_car(spec: Dictionary) -> void:
	_build_voice(spec)
	# Start the new voice cleanly.
	_rpm_s = 0.0
	_load_s = 0.0
	_amp = 0.0
	_boost_s = 0.0
	_lug_s = 0.0
	_fire = 0.0
	_stall = 0.0
	_bov = 0.0
	_cold = 0.0
	_warm = 0.0
	_prev_running = false
	_prev_boost_in = 0.0
	_lim_active = false
	_pi = 0
	_ph_lim = 0.0


func grind() -> void:
	_grind = maxf(_grind, 0.45)


func crash(level: float) -> void:
	var s := clampf(level / 10.0, 0.2, 1.0)
	_crash = maxf(_crash, s)
	_crash_g = maxf(_crash_g, s)


func clunk() -> void:
	_clunk = 0.9
	_stall = maxf(_stall, 0.7)


func clack() -> void:
	_clack = 0.42 + 0.16 * _randf()


func pop() -> void:
	_pop = 0.7 + 0.3 * _randf()
	_pop_hz = 52.0 + 52.0 * _randf()
	_ph_p = 0.0


## Heavier gear-engagement thunk + selector click (optional, for the lead agent's main.gd).
func shift_clunk() -> void:
	_clack = maxf(_clack, 0.75)
	_clunk = maxf(_clunk, 0.3)


## Manual blow-off valve trigger (also triggers automatically on lift-off at boost).
func bov() -> void:
	_bov = maxf(_bov, clampf(maxf(_boost_s, 0.65), 0.3, 1.0))


## Cockpit (true) / exterior (false) listener. `interior` property can also be set directly.
func set_listener(inside: bool) -> void:
	interior = inside


## Set cold-start factor (1 = stone cold idle hunt, 0 = warm). Normally warms up automatically.
func set_cold(amount: float) -> void:
	_warm = 1.0 - clampf(amount, 0.0, 1.0)
	_cold = clampf(amount, 0.0, 1.0)


# ---------------------------------------------------------------------------
# Voice construction
# ---------------------------------------------------------------------------

func _build_voice(spec: Dictionary) -> void:
	engine_name = String(spec.get("name", engine_name if spec.is_empty() else ""))
	if spec.is_empty():
		# Default 4-cylinder petrol voice (used before set_car is called).
		cyl = 4
		diesel = false
		turbo = false
		idle_rpm = 850.0
		redline = 6500.0
		inertia = 0.15
	var c := clampi(int(spec.get("cyl", cyl)), 1, 16)
	var is_d := _flag(spec.get("diesel", diesel))
	cyl = c
	diesel = is_d
	turbo = _flag(spec.get("turbo", false))
	idle_rpm = clampf(float(spec.get("idle", idle_rpm)), 300.0, 3000.0)
	redline = clampf(float(spec.get("redline", redline)), 1500.0, 14000.0)
	limiter_rpm = clampf(float(spec.get("limiter", redline + 150.0)), 1000.0, 15000.0)
	inertia = clampf(float(spec.get("inertia", 0.15)), 0.03, 1.0)
	var style := String(spec.get("style", "hatch"))
	var mass := float(spec.get("mass", 1100.0))
	var pt := 0.0
	var trq = spec.get("torque", [])
	if trq is Array:
		for p in trq:
			if p is Array and p.size() >= 2:
				pt = maxf(pt, float(p[1]))
	if pt <= 0.0:
		pt = 110.0 + 45.0 * float(c)

	# Displacement / size: small buzzy 3-cyl -> deep heavy diesel/petrol.
	# Uses engine displacement (cc) when available, else peak torque, plus vehicle mass.
	var disp_cc := float(spec.get("displacement_cc", 0.0))
	var size_cc := 0.0
	if disp_cc > 0.0:
		size_cc = clampf(0.62 + 0.36 * log(clampf(disp_cc, 500.0, 4500.0) / 1000.0) / 1.013, 0.55, 1.45)
		size_cc = 0.6 * size_cc + 0.4 * clampf(0.62 + 0.36 * log(maxf(pt, 30.0) / 90.0) / 1.828, 0.55, 1.45)
	else:
		size_cc = clampf(0.62 + 0.36 * log(maxf(pt, 30.0) / 90.0) / 1.828, 0.55, 1.45)
	var size_m := clampf(0.62 + 0.36 * log(clampf(mass, 500.0, 4000.0) / 820.0) / 1.009, 0.55, 1.45)
	var eng_size := 0.60 * size_cc + 0.40 * size_m

	var fire_g := 0.46
	var crank_g := 0.10
	var half_g := 0.04
	var two_g := 0.12
	var three_g := 0.04
	var buzz_g := 0.0
	var pulse_g := 0.60
	var pat: Array = [1.0, 0.95, 1.0, 0.92]
	var pulse_att := 0.055
	var pulse_decay := 1.05
	var lump := 0.10
	var clatter := 0.0
	var knock := 0.0
	var knock_hz := 1900.0
	var bright := 1.0
	var intake := 0.24
	var rasp := 0.12
	var idle_shake := 0.03
	var overrun := 0.15
	var turbo_scale := 1.0

	if is_d:
		clatter = 0.92
		knock = 0.80
		knock_hz = 1750.0
		rasp = 0.20
		intake = 0.36
		bright = 0.88
		turbo_scale = 0.86
		if c <= 4:
			# 4-cyl diesel: lumpy tractor idle, heavy injector knock.
			fire_g = 0.40
			crank_g = 0.30
			half_g = 0.11
			two_g = 0.17
			three_g = 0.05
			pulse_g = 0.64
			pat = [1.0, 0.79, 0.95, 0.76]
			pulse_att = 0.028
			pulse_decay = 1.6
			lump = 0.34
			idle_shake = 0.42
			overrun = 0.12
			knock_hz = 1650.0
			intake = 0.38
		else:
			# 6-cyl diesel: heavier, lower clatter with a loping idle shake.
			fire_g = 0.42
			crank_g = 0.17
			half_g = 0.06
			two_g = 0.15
			three_g = 0.04
			pulse_g = 0.60
			pat = [1.0, 0.86, 0.96, 0.88, 1.0, 0.84]
			pulse_att = 0.028
			pulse_decay = 1.55
			lump = 0.18
			idle_shake = 0.30
			overrun = 0.10
			knock_hz = 1550.0
			intake = 0.40
			bright = 0.84
	elif c <= 3:
		# 3-cyl petrol: buzzy, offbeat 720-degree pulse pattern.
		fire_g = 0.42
		crank_g = 0.25
		half_g = 0.13
		two_g = 0.21
		three_g = 0.12
		buzz_g = 0.24
		pulse_g = 0.74
		pat = [1.0, 0.86, 0.66]
		pulse_att = 0.035
		pulse_decay = 0.85
		lump = 0.12
		bright = 1.38
		intake = 0.26
		rasp = 0.11
		idle_shake = 0.10
		overrun = 0.36
	elif c == 4:
		# 4-cyl petrol: smooth with a slight throb.
		fire_g = 0.48
		crank_g = 0.11
		half_g = 0.035
		two_g = 0.12
		three_g = 0.03
		pulse_g = 0.58
		pat = [1.0, 0.95, 1.0, 0.91]
		pulse_att = 0.045
		pulse_decay = 0.85
		lump = 0.09
		bright = 1.0
		intake = 0.24
		rasp = 0.11
		idle_shake = 0.03
		overrun = 0.18
	elif c == 5:
		fire_g = 0.45
		crank_g = 0.22
		half_g = 0.08
		two_g = 0.14
		three_g = 0.05
		buzz_g = 0.06
		pulse_g = 0.62
		pat = [1.0, 0.88, 0.97, 0.85, 0.93]
		lump = 0.20
		bright = 1.05
		intake = 0.27
		rasp = 0.15
		overrun = 0.32
	elif c == 6:
		# Inline-6 petrol: smooth hum, sporty top end.
		fire_g = 0.44
		crank_g = 0.045
		half_g = 0.02
		two_g = 0.14
		three_g = 0.06
		buzz_g = 0.04
		pulse_g = 0.50
		pat = [1.0, 0.97, 0.99, 0.96, 0.98, 0.94]
		pulse_att = 0.05
		pulse_decay = 1.15
		lump = 0.05
		bright = 1.12
		intake = 0.32
		rasp = 0.16
		overrun = 0.55
	elif c == 8:
		# Cross-plane V8: deep burble from uneven banks.
		fire_g = 0.32
		crank_g = 0.38
		half_g = 0.11
		two_g = 0.16
		three_g = 0.04
		pulse_g = 0.82
		pat = [1.0, 0.80, 0.95, 0.76]
		pulse_att = 0.06
		pulse_decay = 1.4
		lump = 0.30
		bright = 0.74
		intake = 0.32
		rasp = 0.25
		idle_shake = 0.18
		overrun = 0.68
	elif c >= 10:
		# V10 / V12: smooth high-rev scream, strong upper harmonics.
		fire_g = 0.43
		crank_g = 0.05
		half_g = 0.02
		two_g = 0.19
		three_g = 0.11
		buzz_g = 0.12
		pulse_g = 0.52
		pat = [1.0, 0.96, 0.99, 0.95, 0.98, 0.94]
		pulse_att = 0.045
		pulse_decay = 1.0
		lump = 0.04
		bright = 1.28
		intake = 0.40
		rasp = 0.20
		overrun = 0.72
	else:
		fire_g = 0.44
		crank_g = 0.10
		half_g = 0.05
		two_g = 0.13
		three_g = 0.05
		pulse_g = 0.58
		pat = [1.0, 0.93, 0.98, 0.90, 0.96, 0.92]
		lump = 0.12
		bright = 1.02
		overrun = 0.30

	match style:
		"hyper":
			bright += 0.12
			intake += 0.08
			overrun += 0.15
			fire_g += 0.02
		"muscle":
			crank_g += 0.04
			pulse_g += 0.06
			bright -= 0.06
			rasp += 0.03
		"coupe":
			intake += 0.05
			if turbo:
				overrun += 0.08
		"pickup":
			bright -= 0.03
		"suv":
			crank_g += 0.02
			bright -= 0.03
	if turbo:
		intake += 0.06
		overrun += 0.08

	# Per-vehicle character overrides for the shipped roster (generic rules above still
	# cover any other spec dictionary).
	var key := (engine_name + " " + String(spec.get("model", "")) + " " + String(spec.get("id", ""))).to_lower()
	if key.contains("aro") or key.contains("k10"):
		# Aro K10: tiny buzzy offbeat 3-cyl, thin top end, eager to rev.
		fire_g = 0.40
		crank_g = 0.26
		half_g = 0.13
		two_g = 0.21
		three_g = 0.12
		buzz_g = 0.30
		pulse_g = 0.70
		pat = [1.0, 0.84, 0.62]
		pulse_att = 0.032
		pulse_decay = 0.82
		bright = 1.40
		intake = 0.27
		rasp = 0.09
		idle_shake = 0.12
		overrun = 0.40
	elif key.contains("tarus"):
		# Tarus 1.2: sportier 3-cyl, deeper growl, snappier pulses, crackle on overrun.
		fire_g = 0.43
		crank_g = 0.24
		half_g = 0.12
		two_g = 0.22
		three_g = 0.13
		buzz_g = 0.22
		pulse_g = 0.82
		pat = [1.0, 0.80, 0.60]
		pulse_att = 0.032
		pulse_decay = 0.88
		bright = 1.24
		intake = 0.32
		rasp = 0.17
		idle_shake = 0.09
		overrun = 0.52
	elif key.contains("vega"):
		# Vega 1.2: refined smooth 4-cyl, quiet exhaust, gentle hum.
		fire_g = 0.50
		crank_g = 0.07
		half_g = 0.02
		two_g = 0.10
		three_g = 0.02
		pulse_g = 0.46
		pat = [1.0, 0.975, 0.99, 0.965]
		pulse_att = 0.048
		pulse_decay = 0.74
		bright = 0.94
		intake = 0.20
		rasp = 0.07
		idle_shake = 0.015
		overrun = 0.10
	elif key.contains("breeze"):
		# Breeze 1.5: bigger 4-cyl SUV, more midrange growl and intake.
		fire_g = 0.46
		crank_g = 0.17
		half_g = 0.05
		two_g = 0.13
		three_g = 0.04
		pulse_g = 0.68
		pat = [1.0, 0.92, 1.0, 0.88]
		pulse_att = 0.048
		pulse_decay = 0.92
		bright = 0.80
		intake = 0.32
		crank_g = 0.19
		rasp = 0.11
		idle_shake = 0.06
		overrun = 0.24
	elif key.contains("terra"):
		# Terra 1.5D: compact 4-cyl CRDi, crisp clatter, modest lump, early spool.
		clatter = 0.86
		knock = 0.72
		knock_hz = 1800.0
		fire_g = 0.44
		crank_g = 0.24
		half_g = 0.08
		two_g = 0.16
		three_g = 0.04
		pulse_g = 0.56
		pat = [1.0, 0.82, 0.95, 0.80]
		pulse_att = 0.026
		pulse_decay = 1.3
		bright = 0.88
		intake = 0.38
		rasp = 0.17
		idle_shake = 0.32
		overrun = 0.10
		turbo_scale = 0.92
		lump = 0.26
	elif key.contains("dune"):
		# Dune 2.2D: raw off-roader, very lumpy tractor idle, heavy injector knock, strong shake.
		clatter = 1.0
		knock = 0.92
		knock_hz = 1580.0
		fire_g = 0.36
		crank_g = 0.34
		half_g = 0.13
		two_g = 0.17
		three_g = 0.05
		pulse_g = 0.74
		pat = [1.0, 0.70, 0.94, 0.68]
		pulse_att = 0.026
		pulse_decay = 1.25
		bright = 0.80
		intake = 0.44
		rasp = 0.22
		idle_shake = 0.54
		overrun = 0.14
		turbo_scale = 0.88
		lump = 0.38
	elif key.contains("kalinga"):
		# Kalinga 2.2D: heavy ladder-frame SUV, deep thrum, big mid-range turbo surge.
		clatter = 0.85
		knock = 0.76
		knock_hz = 1520.0
		fire_g = 0.42
		crank_g = 0.26
		half_g = 0.09
		two_g = 0.16
		three_g = 0.04
		pulse_g = 0.68
		pat = [1.0, 0.80, 0.95, 0.84, 1.0, 0.78]
		pulse_att = 0.026
		pulse_decay = 1.3
		bright = 0.78
		intake = 0.46
		rasp = 0.20
		idle_shake = 0.40
		overrun = 0.12
		turbo_scale = 0.84
		lump = 0.28
	elif key.contains("sahyadri"):
		# Sahyadri 2.8D: biggest, most refined heavy diesel, deepest muffled thrum.
		clatter = 0.72
		knock = 0.60
		knock_hz = 1400.0
		fire_g = 0.46
		crank_g = 0.20
		half_g = 0.06
		two_g = 0.15
		three_g = 0.04
		pulse_g = 0.62
		pat = [1.0, 0.88, 0.96, 0.90, 1.0, 0.86]
		pulse_att = 0.03
		pulse_decay = 1.2
		bright = 0.74
		intake = 0.48
		rasp = 0.19
		idle_shake = 0.28
		overrun = 0.10
		turbo_scale = 0.82
		lump = 0.22

	# Deterministic per-name micro-variation so even similar specs sound like different cars.
	var h := absi(hash(engine_name))
	var j1 := float(h & 255) * (2.0 / 255.0) - 1.0
	var j2 := float((h >> 8) & 255) * (2.0 / 255.0) - 1.0
	bright *= 1.0 + 0.03 * j1
	rasp = clampf(rasp * (1.0 + 0.10 * j2) + 0.015 * j1, 0.0, 0.42)
	overrun = clampf(overrun + 0.05 * j2, 0.0, 1.0)
	eng_size *= 1.0 + 0.025 * j2

	var tone := (1.17 - 0.26 * (eng_size - 0.70)) * bright
	_v_fire = fire_g
	_v_crank = crank_g
	_v_half = half_g
	_v_two = two_g
	_v_three = three_g
	_v_buzz = buzz_g
	_v_pulse = pulse_g
	_v_pat = PackedFloat32Array(pat)
	_v_pulse_att = pulse_att
	_v_pulse_decay = pulse_decay
	_v_lump = lump
	_v_clatter = clatter
	_v_knock = knock
	_v_knock_hz = knock_hz
	_v_bright = bright
	_v_intake = intake
	_v_rasp = rasp
	_v_idle_shake = idle_shake
	_v_overrun = overrun
	_v_tone = clampf(tone, 0.5, 1.85)
	var hscale := 0.70 if is_d else 1.0
	_v_h4 = clampf((0.055 + 0.085 * bright) * hscale, 0.02, 0.24)
	_v_h6 = clampf((0.032 + 0.060 * bright) * hscale, 0.012, 0.17)
	_v_h8 = clampf((0.018 + 0.040 * bright) * hscale, 0.006, 0.12)
	_v_presence = clampf(0.95 * bright - 0.12 + (0.30 if is_d else 0.0), 0.30, 1.55)
	_v_trim = clampf(1.0 / sqrt(_v_presence * 1.2 + 0.25), 0.70, 1.05)
	_v_turbo = turbo_scale
	# Ladder-frame / 4x4 vehicles and pickups get the deep truck air horn (horn_kind = -1).
	_v_horn_auto = 1 if (style == "pickup" or key.contains("truck") or key.contains("pickup") or spec.has("fourwd")) else 0

	for i in PULSE_N:
		_pulse_tab[i] = _pulse_value(float(i) / float(PULSE_N))
	_built = true


# ---------------------------------------------------------------------------
# Synthesis
# ---------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if playback == null:
		if player != null and not _headless and is_inside_tree():
			_start_playback()
		if playback == null:
			return
	var n := playback.get_frames_available()
	if n <= 0:
		return
	if n > 8192:
		n = 8192
	if _buf.size() != n:
		_buf.resize(n)
	_render_into(_buf, n)
	playback.push_buffer(_buf)


func _render_into(buf: PackedVector2Array, n: int) -> void:
	if not _built:
		_build_voice({})
	var inv := 1.0 / SR
	var dt := float(n) * inv

	# ---------------- control rate: smooth inputs & detect transitions ----------------
	var r_in := clampf(rpm, 0.0, 14000.0)
	var l_in := clampf(eng_load, 0.0, 1.0)
	var b_in := clampf(boost, 0.0, 1.0)

	if running and not _prev_running:
		_fire = 1.0
	elif not running and _prev_running:
		_stall = maxf(_stall, 0.15 if cranking else 0.45)
	_prev_running = running
	# The engine warms up over ~25-30 s of running; a quick stall/restart stays warm.
	if running:
		_warm = minf(1.0, _warm + dt * (0.030 + 0.05 * _load_s))
	_cold = 1.0 - _warm

	var k_rpm := 1.0 - exp(-dt / (0.020 + 0.075 * inertia))
	_rpm_s += (r_in - _rpm_s) * k_rpm
	var k_load := 1.0 - exp(-dt / (0.035 if l_in > _load_s else 0.07))
	_load_s += (l_in - _load_s) * k_load

	var target_amp := 0.0
	if running:
		target_amp = 0.56 + 0.24 * _load_s
	elif not cranking and _rpm_s > 40.0:
		target_amp = 0.05
	_amp += (target_amp - _amp) * (1.0 - exp(-dt / 0.045))

	# Turbo spool & lift-off blow-off.
	var use_turbo := turbo or b_in > 0.01
	var bs_t := b_in if use_turbo else 0.0
	if running and use_turbo and _prev_boost_in > 0.32 and bs_t < 0.10 and _bov <= 0.02:
		_bov = clampf(_prev_boost_in, 0.3, 1.0)
	if use_turbo:
		_boost_s += (bs_t - _boost_s) * (1.0 - exp(-dt / (0.11 if bs_t > _boost_s else 0.055)))
	else:
		_boost_s = 0.0
	_prev_boost_in = bs_t if running else 0.0

	_master_s += (clampf(master, 0.0, 2.0) - _master_s) * (1.0 - exp(-dt / 0.03))
	_int_s += ((1.0 if interior else 0.0) - _int_s) * (1.0 - exp(-dt / 0.09))

	var hk := float(_v_horn_auto if horn_kind < 0 else (1 if horn_kind == 1 else 0))
	_horn_kind_s += (hk - _horn_kind_s) * (1.0 - exp(-dt / 0.08))
	var h_tgt := 1.0 if horn else 0.0
	_horn_env += (h_tgt - _horn_env) * (1.0 - exp(-dt / (0.012 if h_tgt > _horn_env else 0.045)))

	_squeal_s += (clampf(squeal, 0.0, 1.5) - _squeal_s) * (1.0 - exp(-dt / 0.05))
	var spd := absf(speed)
	var w_t := clampf(spd / 50.0, 0.0, 1.2)
	w_t = pow(w_t, 1.35)
	_wind_s += (w_t - _wind_s) * (1.0 - exp(-dt / 0.18))
	_grass_s += (clampf(grass, 0.0, 1.5) - _grass_s) * (1.0 - exp(-dt / 0.12))
	_rain_s += (clampf(rain, 0.0, 1.0) - _rain_s) * (1.0 - exp(-dt / 0.25))
	_lug_s += ((clampf(lug, 0.0, 1.5) if running else 0.0) - _lug_s) * (1.0 - exp(-dt / 0.03))

	# Idle speed hunt while cold.
	var idle_prox := clampf(1.0 - absf(_rpm_s - idle_rpm) / maxf(idle_rpm * 0.5, 120.0), 0.0, 1.0)
	idle_prox *= idle_prox
	var hunt_amt := _cold * idle_prox * (0.028 if diesel else 0.052) * (1.0 - 0.65 * _load_s)

	# Rev limiter cut.
	var lim_now := running and _rpm_s > limiter_rpm * 0.985
	if lim_now and not _lim_active:
		_ph_lim = 0.40
	_lim_active = lim_now

	# Overrun / limiter crackle pops (block rate, deterministic LCG).
	if lim_now:
		if _pop <= 0.04 and _randf() < 0.35:
			_pop = 0.32 + 0.3 * _randf()
			_pop_hz = 52.0 + 46.0 * _randf()
	elif running and _rpm_s > redline * 0.42 and _load_s < 0.08 and _v_overrun > 0.25:
		_crackle_cd -= dt
		if _crackle_cd <= 0.0:
			_crackle_cd = 0.10 + 0.45 * _randf()
			if _randf() < 0.32 * _v_overrun:
				_pop = maxf(_pop, 0.26 + 0.32 * _randf())
				_pop_hz = 58.0 + 50.0 * _randf()

	# ---------------- derive block constants ----------------
	var rpm_frac := clampf(_rpm_s / maxf(redline, 800.0), 0.0, 1.25)
	var load_s := _load_s
	var amp := _amp
	var fire_g := _v_fire
	var crank_g := _v_crank
	var half_g := _v_half
	var two_g := _v_two
	var three_g := _v_three
	var buzz_g := _v_buzz
	var pulse_g := _v_pulse
	var pats := _v_pat
	var pat_len := pats.size()
	var pulse_tab := _pulse_tab
	var sharp_tab := _sharp_tab
	var sin_tab := _sin_tab
	var nz := _nz
	var drop_tab := _drop_tab
	var tone := _v_tone
	var rasp := _v_rasp
	var rasp_n := _v_rasp * (0.38 if diesel else 0.95)
	var clatter_g := _v_clatter * 0.74
	var knock_g := _v_knock * 0.58
	var knock_inc := _v_knock_hz * inv
	var intake_g := _v_intake * 2.3
	var ex_gain := 0.90 + 0.30 * load_s
	var eng_on := running or amp > 0.0006
	var turbo_on := use_turbo and (_boost_s > 0.012 or _bov > 0.002)
	var int_s := _int_s
	var int_on := int_s > 0.001
	var cab_gain := interior_gain * 1.6
	var eng_level := engine_level

	var cut_ext := (380.0 + 900.0 * load_s + (1700.0 + 900.0 * rpm_frac) * rpm_frac * (0.45 + 0.55 * load_s) + 600.0 * _boost_s) * tone
	cut_ext = clampf(cut_ext, 140.0, 8500.0)
	var cut := cut_ext + (cut_ext * interior_mul + 230.0 - cut_ext) * int_s
	var k_eng := 1.0 - exp(-TAU * cut * inv)
	var k_eng2 := 1.0 - exp(-TAU * cut * 0.8 * inv)
	var k_ex := 1.0 - exp(-TAU * clampf((280.0 + 420.0 * load_s + 380.0 * rpm_frac) * tone, 180.0, 2400.0) * inv)

	var shake_amt := _v_idle_shake * idle_prox * (1.0 - 0.6 * load_s) * (1.0 + 0.6 * _cold)
	var lump_g := _v_lump * 0.42
	var lug_s := _lug_s
	var hunt_enabled := hunt_amt > 0.0005
	var inc_f := _rpm_s * float(cyl) / (120.0 * SR)
	var inc_c := _rpm_s / (60.0 * SR)
	var inc_l := 5.4 * inv
	var inc_h := 0.41 * inv
	var lim_on := lim_now
	var lim_inc := (13.0 + 5.0 * _v_overrun) * inv
	var fire_env := _fire
	var cold_f := _cold
	var starter_g := starter_level
	var foley_g := foley_level
	var noise_on := _wind_s > 0.01 or _grass_s > 0.01 or _rain_s > 0.005 or _squeal_s > 0.015
	var events_on := _grind > 0.0 or _crash > 0.001 or _crash_g > 0.001 or _clunk > 0.001 or _clack > 0.001 or _pop > 0.002 or _stall > 0.002
	var lfo_on := _squeal_s > 0.015 or _crash_g > 0.001
	var h_on := hunt_amt > 0.0005 or _grass_s > 0.01
	var wind_s := _wind_s
	var grass_s := _grass_s
	var rain_s := _rain_s
	var squeal_s := _squeal_s
	var horn_env := _horn_env
	var horn_ks := _horn_kind_s
	var horn_g := horn_level
	var boost_s := _boost_s
	var bscale := _v_turbo
	var turbo_g := turbo_level
	var bov_g := bov_level
	var master_s := _master_s

	var K_DC := _k_dc
	var K_SUB := _k_sub
	var K_MID := _k_mid
	var presence := _v_presence
	var trim_v := _v_trim
	var h4_g := _v_h4
	var h6_g := _v_h6
	var h8_g := _v_h8
	var K_CAB := _k_cab
	var K_IN := _k_in
	var K_IN2 := _k_in2
	var K_W := _k_w
	var K_W2 := _k_w2
	var K_WH := _k_wh
	var K_RAIN := _k_rain
	var K_GR1 := _k_gr1
	var K_GR2 := _k_gr2
	var K_CR := _k_cr
	var K_CK := _k_ck
	var K_BOV := _k_bov
	var K_SQ := _k_sq
	var M_CRASH := _m_crash
	var M_GLASS := _m_glass
	var M_CLUNK := _m_clunk
	var M_CLACK := _m_clack
	var M_POP := _m_pop
	var M_BOV := _m_bov
	var M_STALL := _m_stall
	var M_FIRE := _m_fire

	# Load per-sample state into locals.
	var ph_f := _ph_f
	var ph_c := _ph_c
	var ph_h := _ph_h
	var ph_l := _ph_l
	var ph_t := _ph_t
	var ph_st := _ph_st
	var ph_ch := _ph_ch
	var ph_sq := _ph_sq
	var ph_h1 := _ph_h1
	var ph_h2 := _ph_h2
	var ph_h3 := _ph_h3
	var ph_h4 := _ph_h4
	var ph_kn := _ph_kn
	var ph_g := _ph_g
	var ph_gr := _ph_gr
	var ph_k := _ph_k
	var ph_ck := _ph_ck
	var ph_cr := _ph_cr
	var ph_gl := _ph_gl
	var ph_p := _ph_p
	var ph_lim := _ph_lim
	var ph_fl := _ph_fl
	var ph_sh := _ph_sh
	var pi := _pi
	if pi >= pat_len:
		pi = 0
	var ni := _ni
	var rat_hz := _rat_hz
	var rat_seed := _rat_seed
	var grind := _grind
	var crash := _crash
	var crash_g := _crash_g
	var clunk := _clunk
	var clack := _clack
	var pop := _pop
	var pop_hz := _pop_hz
	var bov_e := _bov
	var stall_e := _stall
	var fire_e := fire_env
	var lp_sub := _lp_sub
	var lp_mid := _lp_mid
	var lp_eng := _lp_eng
	var lp_eng2 := _lp_eng2
	var lp_cab := _lp_cab
	var lp_ex := _lp_ex
	var lp_in := _lp_in
	var lp_in2 := _lp_in2
	var lp_w := _lp_w
	var lp_w2 := _lp_w2
	var lp_wh := _lp_wh
	var lp_r := _lp_r
	var lp_sq := _lp_sq
	var lp_gr1 := _lp_gr1
	var lp_gr2 := _lp_gr2
	var lp_k := _lp_k
	var lp_ck := _lp_ck
	var lp_cr := _lp_cr
	var lp_pop := _lp_pop
	var lp_bov := _lp_bov
	var lp_sp := _lp_sp
	var dc_l := _dc_l
	var dc_r := _dc_r

	# ---------------- per-sample loop ----------------
	for i in n:
		ni = (ni + 1) & NZ_MASK
		var n0: float = nz[ni]
		var n1: float = nz[(ni + 2731) & NZ_MASK]
		var n2: float = nz[(ni + 7919) & NZ_MASK]

		var lfo := 0.0
		if lfo_on:
			ph_l += inc_l
			if ph_l >= 1.0:
				ph_l -= 1.0
			lfo = sin_tab[int(ph_l * 1024.0) & SIN_MASK]
		if h_on:
			ph_h += inc_h
			if ph_h >= 1.0:
				ph_h -= 1.0

		lp_w += (n0 - lp_w) * K_W
		lp_wh += (n1 - lp_wh) * K_WH
		var hp1 := n1 - lp_wh

		# rotation phases
		ph_c += inc_c
		if ph_c >= 1.0:
			ph_c -= 1.0
		var hunt := 0.0
		if hunt_enabled:
			hunt = (sin_tab[int(ph_h * 1024.0) & SIN_MASK] * 0.62 + sin_tab[int(ph_h * 2740.0) & SIN_MASK] * 0.38) * hunt_amt
		ph_f += inc_f * (1.0 + hunt)
		if ph_f >= 1.0:
			ph_f -= 1.0
			pi += 1
			if pi >= pat_len:
				pi = 0
		var fi: int = int(ph_f * 1024.0) & SIN_MASK
		var ci: int = int(ph_c * 1024.0) & SIN_MASK
		var pat: float = pats[pi]

		var s := 0.0
		var side := 0.0

		if lim_on:
			ph_lim += lim_inc
			if ph_lim >= 1.0:
				ph_lim -= 1.0

		# ---- engine core ----
		if eng_on:
			var pat_e := pat
			var stut := 1.0
			if lug_s > 0.02:
				if (pi & 1) == 1:
					pat_e *= 1.0 - lug_s * 0.72
				stut = 1.0 - lug_s * 0.42 * (0.5 + 0.5 * sin_tab[(ci * 3) & SIN_MASK])

			var s_cr: float = sin_tab[ci]
			var s_hf: float = sin_tab[int(ph_c * 512.0) & SIN_MASK]
			var eng: float = sin_tab[fi] * fire_g + s_cr * crank_g + s_hf * half_g + sin_tab[(fi * 2) & SIN_MASK] * two_g + sin_tab[(fi * 3) & SIN_MASK] * three_g
			if buzz_g > 0.0:
				eng += (sin_tab[(fi * 4) & SIN_MASK] + 0.55 * sin_tab[(fi * 5) & SIN_MASK]) * buzz_g
			eng += sin_tab[(fi * 4) & SIN_MASK] * h4_g + sin_tab[(fi * 6) & SIN_MASK] * h6_g + sin_tab[(fi * 8) & SIN_MASK] * h8_g
			# Idle shake + half-order lump/burble amplitude modulation.
			var mod_am: float = shake_amt * (s_cr * 0.6 + s_hf * 0.4) + lump_g * s_hf
			if mod_am != 0.0:
				eng *= 1.0 + mod_am

			var pulse: float = pulse_tab[fi] * pat_e
			lp_ex += (n0 - lp_ex) * k_ex
			eng += pulse * pulse_g * (0.62 + 0.38 * load_s) + lp_ex * (0.25 + 0.75 * pulse) * ex_gain * (0.35 + 0.50 * load_s)
			# Exhaust rasp: high-passed noise gated by each exhaust pulse (bark/bite under load).
			eng += hp1 * pulse * rasp_n * (0.45 + 0.55 * load_s)

			if clatter_g > 0.0001 or lug_s > 0.05:
				var sharp: float = sharp_tab[fi] * pat_e
				if clatter_g > 0.0001:
					eng += hp1 * sharp * clatter_g * (0.55 + 0.38 * load_s + 0.26 * cold_f) + n1 * sharp * sharp * clatter_g * 0.36
				ph_kn += knock_inc
				if ph_kn >= 1.0:
					ph_kn -= 1.0
				var k_amp := (knock_g * clatter_g * (0.7 + 0.5 * cold_f) + lug_s * 0.38) * sharp
				if k_amp > 0.0:
					eng += sin_tab[int(ph_kn * 1024.0) & SIN_MASK] * k_amp
				if lug_s > 0.05:
					# Lugging: laboured crank-order throb + pre-ignition knock ticks.
					eng += (hp1 * sharp * 0.50 + s_cr * 0.55 + s_hf * 0.28) * lug_s

			lp_in += (n1 - lp_in) * K_IN
			lp_in2 += (lp_in - lp_in2) * K_IN2
			eng += (lp_in - lp_in2) * intake_g * (0.25 + 0.75 * load_s) * (0.35 + 0.65 * rpm_frac) * (1.0 + 1.25 * boost_s)

			lp_sub += (eng - lp_sub) * K_SUB
			eng -= lp_sub
			# Exhaust saturation: smooth, monotonic soft-clip that adds growl under load.
			if rasp > 0.01:
				eng = eng / (1.0 + absf(eng) * (rasp * 2.2))
			# Presence lift: make the 200 Hz+ harmonics / clatter cut through (small speakers).
			lp_mid += (eng - lp_mid) * K_MID
			eng += (eng - lp_mid) * presence
			eng *= stut
			if lim_on and ph_lim > 0.64:
				eng *= 0.05

			lp_eng += (eng - lp_eng) * k_eng
			var ebus: float = lp_eng
			if int_on:
				# Cockpit listener: darker 2-pole slope plus low cabin resonance.
				lp_eng2 += (lp_eng - lp_eng2) * k_eng2
				lp_cab += (lp_eng - lp_cab) * K_CAB
				ebus += int_s * (-0.50 * lp_eng + 0.42 * lp_eng2 + cab_gain * lp_cab)
			if fire_e > 0.002:
				ebus *= 1.0 + fire_e * 0.85
				s += (n0 * 0.25 + lp_ex * 1.2) * fire_e * 0.34
				fire_e *= M_FIRE
			s += ebus * amp * eng_level * trim_v
			if lim_on and ph_lim > 0.64:
				s += ((n2 - lp_wh) * 0.14 + lp_w * 0.45) * eng_level

		# ---- wind / road / gravel / rain noise bed ----
		if noise_on:
			if wind_s > 0.01:
				lp_w2 += (lp_w - lp_w2) * K_W2
				var w_amt: float = wind_s * wind_level * (1.0 - 0.22 * int_s)
				s += (lp_w * 1.9 + lp_w2 * 1.1) * w_amt
				s += hp1 * wind_s * 0.045 * (0.35 + 0.65 * wind_s)
				side += (n2 - n0) * w_amt * 0.42
			if grass_s > 0.01:
				var g_amt: float = grass_s * grass_level * (0.8 + 0.2 * sin_tab[int(ph_h * 2048.0) & SIN_MASK])
				var grains: float = drop_tab[(ni + 4096) & NZ_MASK]
				s += (hp1 * 0.75 + grains * 1.35) * g_amt
				side += (hp1 * 0.3 + grains * 0.5) * g_amt
			if rain_s > 0.005:
				lp_r += (n2 - lp_r) * K_RAIN
				var r_amt: float = rain_s * rain_level * (1.0 - 0.18 * int_s)
				s += ((n2 - lp_r) * 0.85 + lp_r * 0.75 + drop_tab[(ni + 9001) & NZ_MASK] * 0.85) * r_amt
				side += (n1 - lp_r) * r_amt * 0.35

		# ---- tyre squeal ----
		if squeal_s > 0.015:
			ph_sq += (820.0 + 190.0 * squeal_s + 46.0 * lfo) * inv
			if ph_sq >= 1.0:
				ph_sq -= 1.0
			var si: int = int(ph_sq * 1024.0) & SIN_MASK
			lp_sq += (n2 - lp_sq) * K_SQ
			var sq_sig: float = sin_tab[si] * 0.5 + sin_tab[(si * 2) & SIN_MASK] * 0.2 + sin_tab[(si * 3) & SIN_MASK] * 0.08 + (n2 - lp_sq) * 0.55 + lp_sq * 0.12
			s += sq_sig * squeal_s * squeal_level * (0.75 + 0.25 * sin_tab[int(ph_l * 3174.0) & SIN_MASK])

		# ---- horn (car dual-tone / truck air horn) ----
		if horn_env > 0.002:
			ph_h1 += 411.0 * inv
			if ph_h1 >= 1.0:
				ph_h1 -= 1.0
			ph_h2 += 519.0 * inv
			if ph_h2 >= 1.0:
				ph_h2 -= 1.0
			ph_h3 += 232.0 * inv
			if ph_h3 >= 1.0:
				ph_h3 -= 1.0
			ph_h4 += 186.0 * inv
			if ph_h4 >= 1.0:
				ph_h4 -= 1.0
			var i1: int = int(ph_h1 * 1024.0) & SIN_MASK
			var i2: int = int(ph_h2 * 1024.0) & SIN_MASK
			var car_sig: float = sin_tab[i1] + 0.42 * sin_tab[(i1 * 2) & SIN_MASK] + 0.30 * sin_tab[(i1 * 3) & SIN_MASK] + 0.14 * sin_tab[(i1 * 4) & SIN_MASK]
			car_sig += sin_tab[i2] + 0.42 * sin_tab[(i2 * 2) & SIN_MASK] + 0.30 * sin_tab[(i2 * 3) & SIN_MASK] + 0.14 * sin_tab[(i2 * 4) & SIN_MASK]
			car_sig *= 0.34
			var i3: int = int(ph_h3 * 1024.0) & SIN_MASK
			var i4: int = int(ph_h4 * 1024.0) & SIN_MASK
			var trk_sig: float = sin_tab[i3] + 0.55 * sin_tab[(i3 * 2) & SIN_MASK] + 0.38 * sin_tab[(i3 * 3) & SIN_MASK] + 0.22 * sin_tab[(i3 * 4) & SIN_MASK]
			trk_sig += 0.8 * (sin_tab[i4] + 0.55 * sin_tab[(i4 * 2) & SIN_MASK] + 0.38 * sin_tab[(i4 * 3) & SIN_MASK] + 0.22 * sin_tab[(i4 * 4) & SIN_MASK])
			trk_sig = trk_sig * 0.30 + (n1 - lp_wh) * 0.10
			s += (car_sig + (trk_sig - car_sig) * horn_ks) * horn_env * horn_g

		# ---- turbo whistle / spool hiss / blow-off valve ----
		if turbo_on:
			if boost_s > 0.012:
				ph_t += (1500.0 + 5600.0 * boost_s * bscale) * inv
				if ph_t >= 1.0:
					ph_t -= 1.0
				var ti: int = int(ph_t * 1024.0) & SIN_MASK
				lp_sp += (n2 - lp_sp) * 0.35
				s += (sin_tab[ti] + 0.22 * sin_tab[(ti * 2) & SIN_MASK]) * boost_s * boost_s * turbo_g
				s += (n2 - lp_sp) * boost_s * 0.09 * (0.4 + 0.6 * load_s) * (turbo_g / 0.085)
			if bov_e > 0.002:
				ph_fl += (24.0 + 24.0 * bov_e) * inv
				if ph_fl >= 1.0:
					ph_fl -= 1.0
				var flut: float = 0.58 + 0.42 * sin_tab[int(ph_fl * 1024.0) & SIN_MASK]
				lp_bov += (n1 - lp_bov) * K_BOV
				var bp_bov: float = n1 - lp_bov
				s += (bp_bov * 0.85 + lp_bov * 0.35) * flut * bov_e * bov_g
				bov_e *= M_BOV

		# ---- starter motor: chug-chug-chug until she catches ----
		if cranking:
			ph_st += (95.0 + minf(_rpm_s, 450.0) * 0.42 + 28.0 * cold_f) * inv
			if ph_st >= 1.0:
				ph_st -= 1.0
			ph_ch += 9.0 * inv
			if ph_ch >= 1.0:
				ph_ch -= 1.0
			var chug: float = 0.62 + 0.38 * sin_tab[int(ph_ch * 1024.0) & SIN_MASK]
			var sti: int = int(ph_st * 1024.0) & SIN_MASK
			var whine: float = sin_tab[sti] * 0.55 + sin_tab[(sti * 2) & SIN_MASK] * 0.28 + sin_tab[(sti * 3) & SIN_MASK] * 0.14 + sin_tab[(sti * 4) & SIN_MASK] * 0.06
			var comp: float = sharp_tab[fi] * pat + 0.15
			var st_sig: float = whine * 0.15 + comp * (sin_tab[ci] * 0.5 + 0.38) + n1 * 0.045
			s += st_sig * chug * starter_g * (0.85 + 0.3 * cold_f)

		# ---- foley events (one gate when idle) ----
		if events_on:
			if grind > 0.0:
				grind -= 2.55 * inv
				ph_gr += rat_hz * inv
				if ph_gr >= 1.0:
					ph_gr -= 1.0
					rat_seed = (rat_seed * 1103515245 + 12345) & 0x7FFFFFFF
					rat_hz = 26.0 + float((rat_seed >> 16) & 31) * 0.75
				var gate: float = pulse_tab[int(ph_gr * 1024.0) & SIN_MASK]
				ph_g += (2380.0 + 650.0 * gate) * inv
				if ph_g >= 1.0:
					ph_g -= 1.0
				var gi: int = int(ph_g * 1024.0) & SIN_MASK
				lp_gr1 += (n0 - lp_gr1) * K_GR1
				lp_gr2 += (lp_gr1 - lp_gr2) * K_GR2
				var g_env := minf(grind * 4.0, 1.0)
				var gr_sig: float = (n2 - lp_gr1) * 0.40 + (lp_gr1 - lp_gr2) * 2.9 + (sin_tab[gi] + 0.45 * sin_tab[((gi * 3) >> 1) & SIN_MASK]) * 0.20
				s += gr_sig * (0.22 + 0.78 * gate) * g_env * foley_g * 0.9

			# ---- crash: thud + crunch + glass tinkle ----
			if crash > 0.001:
				ph_cr += (34.0 + 88.0 * crash) * inv
				if ph_cr >= 1.0:
					ph_cr -= 1.0
				lp_cr += (n0 - lp_cr) * K_CR
				var c_sig: float = sin_tab[int(ph_cr * 1024.0) & SIN_MASK] * 1.05 + (lp_cr * 2.0 + (n0 - lp_cr) * 0.55) * 0.65
				s += c_sig * crash * foley_g
				crash *= M_CRASH
			if crash_g > 0.001:
				ph_gl += 3260.0 * inv
				if ph_gl >= 1.0:
					ph_gl -= 1.0
				var gli: int = int(ph_gl * 1024.0) & SIN_MASK
				var gl_sig: float = ((n1 - lp_wh) * 0.55 + (n2 - lp_wh) * 0.35) * (0.65 + 0.35 * sin_tab[int(ph_l * 3072.0) & SIN_MASK])
				gl_sig += (sin_tab[gli] + 0.5 * sin_tab[((gli * 3) >> 1) & SIN_MASK]) * 0.16
				s += gl_sig * crash_g * foley_g * 0.8
				crash_g *= M_GLASS

			# ---- stall clunk / shift clack / backfire pop / stall wobble ----
			if clunk > 0.001:
				ph_k += (32.0 + 72.0 * clunk) * inv
				if ph_k >= 1.0:
					ph_k -= 1.0
				lp_k += (n0 - lp_k) * K_CR
				var ki: int = int(ph_k * 1024.0) & SIN_MASK
				s += (sin_tab[ki] + sin_tab[(ki * 2) & SIN_MASK] * 0.25 + lp_k * 0.9) * clunk * foley_g * 1.1
				clunk *= M_CLUNK
			if clack > 0.001:
				ph_ck += 185.0 * inv
				if ph_ck >= 1.0:
					ph_ck -= 1.0
				lp_ck += (n1 - lp_ck) * K_CK
				s += (hp1 * 0.7 + sin_tab[int(ph_ck * 1024.0) & SIN_MASK] * 0.45 + lp_ck * 0.35) * clack * foley_g * 0.9
				clack *= M_CLACK
			if pop > 0.002:
				ph_p += pop_hz * inv
				if ph_p >= 1.0:
					ph_p -= 1.0
				lp_pop += (n1 - lp_pop) * K_CR
				var p_i: int = int(ph_p * 1024.0) & SIN_MASK
				s += (sin_tab[p_i] + sin_tab[(p_i * 2) & SIN_MASK] * 0.3 + (lp_pop * 2.4 + (n1 - lp_pop) * 0.8) * 0.8) * pop * foley_g * 0.72
				pop *= M_POP
			if stall_e > 0.002:
				ph_sh += (17.0 + 15.0 * stall_e) * inv
				if ph_sh >= 1.0:
					ph_sh -= 1.0
				var shi2: int = int(ph_sh * 1024.0) & SIN_MASK
				var wob: float = sin_tab[shi2] * (0.55 + 0.45 * sin_tab[(shi2 * 3) & SIN_MASK])
				s += wob * stall_e * stall_e * 0.35 * foley_g
				stall_e *= M_STALL

		# ---- master, stereo width, DC blocker, soft limiter ----
		var l: float = (s + side) * master_s
		var r: float = (s - side) * master_s
		dc_l += (l - dc_l) * K_DC
		dc_r += (r - dc_r) * K_DC
		l -= dc_l
		r -= dc_r
		if l > LIM_T or l < -LIM_T:
			var la := l
			var lsg := 1.0
			if la < 0.0:
				la = -la
				lsg = -1.0
			if la >= 1.0:
				la = LIM_CEIL
			else:
				var lt := (la - LIM_T) * INV_LIM_SPAN
				la = LIM_T + LIM_SPAN * (lt * lt * lt - lt * lt + lt)
			l = lsg * la
		if r > LIM_T or r < -LIM_T:
			var ra := r
			var rsg := 1.0
			if ra < 0.0:
				ra = -ra
				rsg = -1.0
			if ra >= 1.0:
				ra = LIM_CEIL
			else:
				var rt := (ra - LIM_T) * INV_LIM_SPAN
				ra = LIM_T + LIM_SPAN * (rt * rt * rt - rt * rt + rt)
			r = rsg * ra
		buf[i] = Vector2(l, r)

	# ---------------- store state back ----------------
	_ph_f = ph_f
	_ph_c = ph_c
	_ph_h = ph_h
	_ph_l = ph_l
	_ph_t = ph_t
	_ph_st = ph_st
	_ph_ch = ph_ch
	_ph_sq = ph_sq
	_ph_h1 = ph_h1
	_ph_h2 = ph_h2
	_ph_h3 = ph_h3
	_ph_h4 = ph_h4
	_ph_kn = ph_kn
	_ph_g = ph_g
	_ph_gr = ph_gr
	_ph_k = ph_k
	_ph_ck = ph_ck
	_ph_cr = ph_cr
	_ph_gl = ph_gl
	_ph_p = ph_p
	_ph_lim = ph_lim
	_ph_fl = ph_fl
	_ph_sh = ph_sh
	_pi = pi
	_ni = ni
	_rat_hz = rat_hz
	_rat_seed = rat_seed
	_grind = grind
	_crash = crash
	_crash_g = crash_g
	_clunk = clunk
	_clack = clack
	_pop = pop
	_pop_hz = pop_hz
	_bov = bov_e
	_stall = stall_e
	_fire = fire_e
	_lp_sub = lp_sub
	_lp_mid = lp_mid
	_lp_eng = lp_eng
	_lp_eng2 = lp_eng2
	_lp_cab = lp_cab
	_lp_ex = lp_ex
	_lp_in = lp_in
	_lp_in2 = lp_in2
	_lp_w = lp_w
	_lp_w2 = lp_w2
	_lp_wh = lp_wh
	_lp_r = lp_r
	_lp_sq = lp_sq
	_lp_gr1 = lp_gr1
	_lp_gr2 = lp_gr2
	_lp_k = lp_k
	_lp_ck = lp_ck
	_lp_cr = lp_cr
	_lp_pop = lp_pop
	_lp_bov = lp_bov
	_lp_sp = lp_sp
	_dc_l = dc_l
	_dc_r = dc_r
