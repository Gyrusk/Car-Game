class_name AmbienceAudio
extends Node
## Procedural Indian street / countryside ambience layer.
##
## Layers (all synthesized, no audio assets):
##  - distant traffic hum + city wash + market murmur (syllabic band noise)
##  - occasional horns: car dual-tone, truck air horn, auto/scooter beep
##  - countryside birdsong by day, cricket trills on dry nights
##  - wind / speed gust bed, rain loop with droplets, rolling thunder (thunder())
##
## Runs on a single 16 kHz AudioStreamGenerator (Godot resamples to device rate) with
## pre-generated noise/droplet/sine tables and block-rate control smoothing. Skips
## playback cleanly in headless / Dummy-driver mode.
##
## Usage:
##   var amb := AmbienceAudio.new(); add_child(amb); amb.build()
##   amb.update(delta, speed_mps, in_city_0_1, rain_0_1, night_0_1, weather_kind)
##   amb.thunder()

const SR := 16000.0
const SIN_N := 1024
const SIN_MASK := 1023
const NZ_N := 16384
const NZ_MASK := 16383
const LIM_T := 0.62
const LIM_SPAN := 0.36
const LIM_CEIL := 0.985
const INV_LIM_SPAN := 1.0 / (1.0 - LIM_T)

@export_group("Ambience mix levels")
@export_range(0.0, 2.0, 0.01) var ambience_level := 0.85
@export_range(0.0, 2.0, 0.01) var traffic_level := 0.34
@export_range(0.0, 2.0, 0.01) var market_level := 0.24
@export_range(0.0, 2.0, 0.01) var wind_level := 0.26
@export_range(0.0, 2.0, 0.01) var rain_level := 0.24
@export_range(0.0, 2.0, 0.01) var horn_level := 0.17
@export_range(0.0, 2.0, 0.01) var bird_level := 0.11
@export_range(0.0, 2.0, 0.01) var cricket_level := 0.055
@export_range(0.0, 2.0, 0.01) var thunder_level := 0.64
@export_range(0.05, 0.5, 0.01) var buffer_seconds := 0.24

var master := 1.0 ## Overall ambience volume (smoothed).
var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback

# Smoothed inputs
var _t_speed := 0.0
var _t_city := 0.0
var _t_rain := 0.0
var _t_night := 0.0
var _t_weather := 0
var _speed_s := 0.0
var _city_s := 0.0
var _rain_s := 0.0
var _night_s := 0.0
var _master_s := 1.0

# Tables
var _sin_tab := PackedFloat32Array()
var _nz := PackedFloat32Array()
var _drop_tab := PackedFloat32Array()

# Fixed filter coefficients
var _k_tr := 0.0
var _k_tr2 := 0.0
var _k_f := 0.0
var _k_m := 0.0
var _k_m2 := 0.0
var _k_w := 0.0
var _k_w2 := 0.0
var _k_r := 0.0
var _k_th := 0.0
var _m_th := 0.0
var _m_crack := 0.0

# Phases & state
var _ni := 0
var _ph_g := 0.0 # wind gust LFO
var _ph_c := 0.0 # traffic swell LFO
var _ph_syl := 0.0 # murmur syllables
var _ph_cr := 0.0 # cricket carrier
var _ph_cra := 0.0 # cricket trill AM
var _ph_crg := 0.0 # cricket group gate
var _lp_tr := 0.0
var _lp_tr2 := 0.0
var _lp_f := 0.0
var _lp_m := 0.0
var _lp_m2 := 0.0
var _lp_w := 0.0
var _lp_w2 := 0.0
var _lp_r := 0.0
var _lp_th := 0.0

# Horn one-shot voice
var _horn_wait := 1.5
var _horn_t := 1.0
var _horn_dur := 0.5
var _horn_kind := 0
var _horn_f := 1.0
var _horn_amp := 0.6
var _ph_h1 := 0.0
var _ph_h2 := 0.0

# Bird one-shot voice
var _bird_wait := 1.2
var _bird_dur := 0.0
var _bird_t := 0.0
var _bird_prog := 0.0
var _bird_sp := 0.0
var _bird_ph := 0.0
var _bird_f := 3000.0
var _bird_rate := 9.0
var _bird_amp := 0.5

# Thunder voice
var _thunder_wait := 9.0
var _thunder_t := 0.0
var _thunder_dur := 0.0
var _thunder_amp := 0.0
var _th_env := 0.0
var _th_atk := 0.0
var _th_crack := 0.0
var _th_lfo := 0.0
var _ph_th := 0.0

var _rng := 0x6C8E9CF5
var _buf := PackedVector2Array()
var _headless := false


func _init() -> void:
	_build_tables()


func _ready() -> void:
	# build() is normally called by the owner right after add_child(); if not, build lazily.
	if player == null:
		build()
	else:
		_start_playback()


## Creates the generator player. Call after add_child(). Safe to call more than once.
func build() -> void:
	if player != null:
		_start_playback()
		return
	player = AudioStreamPlayer.new()
	player.name = "AmbienceSynth"
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SR
	gen.buffer_length = buffer_seconds
	player.stream = gen
	player.volume_db = 0.0
	add_child(player)
	_start_playback()


func _start_playback() -> void:
	if playback != null or player == null or _headless:
		return
	_headless = AudioServer.get_driver_name() == "Dummy"
	if _headless or not is_inside_tree():
		return
	player.play()
	playback = player.get_stream_playback()


## Updates ambience targets. delta is the frame time in seconds.
## speed in m/s; in_city / rain / night in 0..1; weather_kind: 0 clear, 1 cloudy, 2 rain.
func update(delta: float, speed: float, in_city: float, rain: float, night: float, weather_kind: int) -> void:
	# delta is accepted for callers that step at variable rates; synthesis smooths at audio rate.
	if delta > 0.0:
		_t_speed = clampf(speed / 50.0, 0.0, 1.35)
		_t_city = clampf(in_city, 0.0, 1.0)
		_t_rain = clampf(rain, 0.0, 1.0)
		_t_night = clampf(night, 0.0, 1.0)
		_t_weather = weather_kind


## Triggers a rolling thunder clap (manual or automatic during heavy rain).
func thunder() -> void:
	_thunder_t = 0.0
	_thunder_dur = 2.8 + 1.6 * _randf()
	_thunder_amp = 0.72 + 0.28 * _randf()
	_th_env = 1.0
	_th_atk = 0.0
	_th_crack = 1.0
	_th_lfo = _randf() * 0.1
	_ph_th = 0.0


func is_thundering() -> bool:
	return _thunder_t < _thunder_dur


func _randf() -> float:
	_rng = (_rng * 1664525 + 1013904223) & 0x7FFFFFFF
	return float(_rng & 0xFFFF) * (1.0 / 65536.0)


func _build_tables() -> void:
	_sin_tab.resize(SIN_N)
	for i in SIN_N:
		_sin_tab[i] = sin(TAU * float(i) / float(SIN_N))
	_nz.resize(NZ_N)
	_drop_tab.resize(NZ_N)
	var st: int = 0x5EED1234
	var grain := 0.0
	for i in NZ_N:
		st ^= (st << 13) & 0x7FFFFFFF
		st ^= st >> 17
		st ^= (st << 5) & 0x7FFFFFFF
		st &= 0x7FFFFFFF
		_nz[i] = float(st & 0xFFFF) * (2.0 / 65536.0) - 1.0
		if (st & 0x1FF) < 2:
			grain = 0.5 + 0.5 * (float((st >> 10) & 255) / 255.0)
		grain *= 0.88
		_drop_tab[i] = grain * (float((st >> 20) & 1023) * (2.0 / 1024.0) - 1.0)
	var inv := 1.0 / SR
	_k_tr = 1.0 - exp(-TAU * 135.0 * inv)
	_k_tr2 = 1.0 - exp(-TAU * 65.0 * inv)
	_k_f = 1.0 - exp(-TAU * 480.0 * inv)
	_k_m = 1.0 - exp(-TAU * 1050.0 * inv)
	_k_m2 = 1.0 - exp(-TAU * 270.0 * inv)
	_k_w = 1.0 - exp(-TAU * 230.0 * inv)
	_k_w2 = 1.0 - exp(-TAU * 95.0 * inv)
	_k_r = 1.0 - exp(-TAU * 2600.0 * inv)
	_k_th = 1.0 - exp(-TAU * 105.0 * inv)
	_m_th = exp(-inv / 0.85)
	_m_crack = exp(-inv / 0.10)


func _process(_delta: float) -> void:
	if playback == null:
		# Recover if build() was called before the node entered the tree.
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
	var inv := 1.0 / SR
	var dt := float(n) * inv

	# ---------------- block-rate smoothing & event scheduling ----------------
	_speed_s += (_t_speed - _speed_s) * (1.0 - exp(-dt / 0.25))
	_city_s += (_t_city - _city_s) * (1.0 - exp(-dt / 0.45))
	_rain_s += (_t_rain - _rain_s) * (1.0 - exp(-dt / 0.35))
	_night_s += (_t_night - _night_s) * (1.0 - exp(-dt / 0.80))
	_master_s += (clampf(master, 0.0, 2.0) - _master_s) * (1.0 - exp(-dt / 0.04))

	var city_s := _city_s
	var rain_s := _rain_s
	var night_s := _night_s
	var speed_s := _speed_s
	var city_eff := city_s * (1.0 - 0.55 * night_s) * (1.0 - 0.5 * rain_s)

	# Horn one-shots: frequent in daytime traffic, rare at night or in heavy rain.
	if _horn_t >= _horn_dur:
		_horn_wait -= dt
		if _horn_wait <= 0.0:
			_horn_wait = 2.5 + 6.0 * _randf()
			if _randf() < clampf(city_eff * 1.15, 0.0, 1.0):
				var r := _randf()
				if r < 0.42:
					_horn_kind = 0 # car dual tone
					_horn_dur = 0.32 + 0.45 * _randf()
					_horn_amp = 0.35 + 0.6 * _randf()
				elif r < 0.78:
					_horn_kind = 2 # auto / scooter beep
					_horn_dur = 0.12 + 0.20 * _randf()
					_horn_amp = 0.35 + 0.55 * _randf()
				else:
					_horn_kind = 1 # truck air horn
					_horn_dur = 0.65 + 0.65 * _randf()
					_horn_amp = 0.45 + 0.55 * _randf()
				_horn_f = 0.93 + 0.14 * _randf()
				_horn_t = 0.0

	# Bird phrases: daytime countryside (some in quieter city parks), silent at night/rain.
	if _bird_t >= _bird_dur:
		_bird_wait -= dt
		if _bird_wait <= 0.0:
			var day_dry := (1.0 - 0.72 * city_s) * (1.0 - night_s) * (1.0 - 0.9 * rain_s)
			_bird_wait = 0.9 + 3.6 * _randf()
			if _randf() < day_dry:
				_bird_dur = 0.28 + 0.5 * _randf()
				_bird_t = 0.0
				_bird_prog = 0.0
				_bird_sp = _randf() * 0.25
				_bird_ph = 0.0
				_bird_f = 2500.0 + 1800.0 * _randf()
				_bird_rate = 7.0 + 6.0 * _randf()
				_bird_amp = (0.35 + 0.65 * _randf()) * clampf(day_dry + 0.15, 0.0, 1.0)

	# Automatic distant thunder in heavy rain (weather_kind 2) / high rain.
	if _thunder_t >= _thunder_dur and (rain_s > 0.55 or (_t_weather == 2 and rain_s > 0.30)):
		_thunder_wait -= dt
		if _thunder_wait <= 0.0:
			_thunder_wait = 16.0 + 26.0 * _randf()
			thunder()

	# ---------------- block constants ----------------
	var sin_tab := _sin_tab
	var nz := _nz
	var drop_tab := _drop_tab
	var K_TR := _k_tr
	var K_TR2 := _k_tr2
	var K_F := _k_f
	var K_M := _k_m
	var K_M2 := _k_m2
	var K_W := _k_w
	var K_W2 := _k_w2
	var K_R := _k_r
	var K_TH := _k_th
	var M_TH := _m_th
	var M_CRACK := _m_crack

	var city_on := city_s > 0.01
	var rain_on := rain_s > 0.004
	var thunder_on := _thunder_t < _thunder_dur

	# Traffic bed: always present (distant highway in the countryside, full in city).
	var traffic_amt := traffic_level * (0.20 + 0.80 * city_s) * (1.0 - 0.18 * night_s)
	var flow_amt := city_s * traffic_level * (1.0 - 0.2 * night_s)
	var murmur_amt := city_s * market_level * (1.0 - 0.5 * night_s) * (1.0 - 0.55 * rain_s)
	var wind_amt := wind_level * (0.12 + 0.58 * speed_s + 0.20 * rain_s) * (1.0 - 0.22 * city_s)
	var rain_amt := rain_s * rain_level
	var cricket_amt := cricket_level * night_s * (1.0 - 0.88 * rain_s) * (1.0 - 0.65 * city_s)
	var cricket_on := cricket_amt > 0.002
	var bird_on := _bird_t < _bird_dur
	var horn_on := _horn_t < _horn_dur
	var master_s := _master_s * ambience_level

	var K_SYL := 4.3 * inv
	var K_CR := 4250.0 * inv
	var K_CRA := 29.0 * inv
	var K_CRG := 1.13 * inv
	var K_G := 0.19 * inv
	var K_CS := 0.33 * inv
	var K_THL := 0.57 * inv

	# Locals
	var ni := _ni
	var ph_g := _ph_g
	var ph_c := _ph_c
	var ph_syl := _ph_syl
	var ph_cr := _ph_cr
	var ph_cra := _ph_cra
	var ph_crg := _ph_crg
	var lp_tr := _lp_tr
	var lp_tr2 := _lp_tr2
	var lp_f := _lp_f
	var lp_m := _lp_m
	var lp_m2 := _lp_m2
	var lp_w := _lp_w
	var lp_w2 := _lp_w2
	var lp_r := _lp_r
	var lp_th := _lp_th
	var horn_t := _horn_t
	var horn_dur := _horn_dur
	var horn_kind := _horn_kind
	var horn_f := _horn_f
	var horn_amp := _horn_amp
	var ph_h1 := _ph_h1
	var ph_h2 := _ph_h2
	var bird_t := _bird_t
	var bird_dur := _bird_dur
	var bird_prog := _bird_prog
	var bird_sp := _bird_sp
	var bird_ph := _bird_ph
	var bird_f := _bird_f
	var bird_rate := _bird_rate
	var bird_amp := _bird_amp
	var th_t := _thunder_t
	var th_dur := _thunder_dur
	var th_env := _th_env
	var th_atk := _th_atk
	var th_crack := _th_crack
	var th_lfo := _th_lfo
	var ph_th := _ph_th
	var th_amp := _thunder_amp * thunder_level

	# ---------------- per-sample loop ----------------
	for i in n:
		ni = (ni + 1) & NZ_MASK
		var n0: float = nz[ni]
		var n1: float = nz[(ni + 4321) & NZ_MASK]
		var n2: float = nz[(ni + 9157) & NZ_MASK]

		ph_g += K_G
		if ph_g >= 1.0:
			ph_g -= 1.0
		ph_c += K_CS
		if ph_c >= 1.0:
			ph_c -= 1.0
		var gust: float = 0.62 + 0.38 * sin_tab[int(ph_g * 1024.0) & SIN_MASK]
		var swell: float = 0.90 + 0.10 * sin_tab[int(ph_c * 1024.0) & SIN_MASK]

		# Distant traffic hum
		lp_tr += (n0 - lp_tr) * K_TR
		lp_tr2 += (lp_tr - lp_tr2) * K_TR2
		var s: float = (lp_tr * 2.2 + lp_tr2 * 2.6) * traffic_amt * swell
		var side := 0.0

		# Wind bed
		lp_w += (n1 - lp_w) * K_W
		lp_w2 += (lp_w - lp_w2) * K_W2
		var w_cur: float = wind_amt * gust
		s += (lp_w * 2.3 + lp_w2 * 1.6) * w_cur
		side += (n2 - n0) * w_cur * 0.35

		# City wash + market murmur
		if city_on:
			lp_f += (n1 - lp_f) * K_F
			s += lp_f * flow_amt * 0.75 * swell
			side += (n2 - n1) * lp_f * flow_amt * 0.30
			if murmur_amt > 0.002:
				ph_syl += K_SYL
				if ph_syl >= 1.0:
					ph_syl -= 1.0
				lp_m += (n2 - lp_m) * K_M
				lp_m2 += (lp_m - lp_m2) * K_M2
				var syl: float = 0.5 + 0.5 * (0.6 * sin_tab[int(ph_syl * 1024.0) & SIN_MASK] + 0.4 * sin_tab[int(ph_syl * 1774.0) & SIN_MASK])
				s += (lp_m - lp_m2) * (0.3 + 0.7 * syl) * murmur_amt * 1.35

		# Rain loop + droplets
		if rain_on:
			lp_r += (n2 - lp_r) * K_R
			s += ((n2 - lp_r) * 0.80 + lp_r * 0.60 + drop_tab[(ni + 7001) & NZ_MASK] * 0.85) * rain_amt
			side += (n1 - lp_r) * rain_amt * 0.32

		# Crickets: dry nights outside the city
		if cricket_on:
			ph_cr += K_CR
			if ph_cr >= 1.0:
				ph_cr -= 1.0
			ph_cra += K_CRA
			if ph_cra >= 1.0:
				ph_cra -= 1.0
			ph_crg += K_CRG
			if ph_crg >= 1.0:
				ph_crg -= 1.0
			var am: float = sin_tab[int(ph_cra * 1024.0) & SIN_MASK]
			if am > 0.1:
				am = (am - 0.1) * 1.15
			else:
				am = 0.0
			var grp: float = sin_tab[int(ph_crg * 1024.0) & SIN_MASK]
			if grp > 0.0:
				s += sin_tab[int(ph_cr * 1024.0) & SIN_MASK] * am * grp * grp * cricket_amt

		# Bird phrase voice
		if bird_on:
			bird_t += inv
			if bird_t >= bird_dur:
				bird_on = false
			else:
				bird_prog += inv / bird_dur
				bird_sp += bird_rate * inv
				if bird_sp >= 1.0:
					bird_sp -= 1.0
				bird_ph += bird_f * (0.82 + 0.42 * bird_sp) * inv
				if bird_ph >= 1.0:
					bird_ph -= 1.0
				var syl_b: float = sin_tab[int(bird_sp * 1024.0) & SIN_MASK]
				var overall: float = sin_tab[int(bird_prog * 512.0) & SIN_MASK]
				s += sin_tab[int(bird_ph * 1024.0) & SIN_MASK] * syl_b * syl_b * overall * bird_amp * bird_level

		# Horn one-shot voice (car / truck / scooter)
		if horn_on:
			horn_t += inv
			if horn_t >= horn_dur:
				horn_on = false
			else:
				var env := 1.0
				var atk: float = horn_t * 70.0
				if atk < 1.0:
					env = atk
				var rel: float = (horn_dur - horn_t) * 30.0
				if rel < 1.0:
					env *= rel
				var hsig := 0.0
				if horn_kind == 0:
					ph_h1 += 411.0 * horn_f * inv
					if ph_h1 >= 1.0:
						ph_h1 -= 1.0
					ph_h2 += 519.0 * horn_f * inv
					if ph_h2 >= 1.0:
						ph_h2 -= 1.0
					var i1: int = int(ph_h1 * 1024.0) & SIN_MASK
					var i2: int = int(ph_h2 * 1024.0) & SIN_MASK
					hsig = sin_tab[i1] + 0.40 * sin_tab[(i1 * 2) & SIN_MASK] + 0.28 * sin_tab[(i1 * 3) & SIN_MASK]
					hsig += sin_tab[i2] + 0.40 * sin_tab[(i2 * 2) & SIN_MASK] + 0.28 * sin_tab[(i2 * 3) & SIN_MASK]
					hsig *= 0.34
				elif horn_kind == 1:
					ph_h1 += 228.0 * horn_f * inv
					if ph_h1 >= 1.0:
						ph_h1 -= 1.0
					ph_h2 += 184.0 * horn_f * inv
					if ph_h2 >= 1.0:
						ph_h2 -= 1.0
					var j1: int = int(ph_h1 * 1024.0) & SIN_MASK
					var j2: int = int(ph_h2 * 1024.0) & SIN_MASK
					hsig = sin_tab[j1] + 0.55 * sin_tab[(j1 * 2) & SIN_MASK] + 0.36 * sin_tab[(j1 * 3) & SIN_MASK]
					hsig += 0.8 * (sin_tab[j2] + 0.55 * sin_tab[(j2 * 2) & SIN_MASK] + 0.36 * sin_tab[(j2 * 3) & SIN_MASK])
					hsig *= 0.30
				else:
					ph_h1 += 640.0 * horn_f * inv
					if ph_h1 >= 1.0:
						ph_h1 -= 1.0
					ph_h2 += 1280.0 * horn_f * inv
					if ph_h2 >= 1.0:
						ph_h2 -= 1.0
					var k1: int = int(ph_h1 * 1024.0) & SIN_MASK
					var k2: int = int(ph_h2 * 1024.0) & SIN_MASK
					hsig = (sin_tab[k1] + 0.55 * sin_tab[k2] + 0.2 * sin_tab[(k1 * 3) & SIN_MASK]) * 0.55
				s += hsig * env * horn_amp * horn_level

		# Thunder voice
		if thunder_on:
			th_t += inv
			if th_t >= th_dur:
				thunder_on = false
			else:
				lp_th += (n0 - lp_th) * K_TH
				th_env *= M_TH
				th_crack *= M_CRACK
				th_atk += inv / 0.11
				if th_atk > 1.0:
					th_atk = 1.0
				th_lfo += K_THL
				if th_lfo >= 1.0:
					th_lfo -= 1.0
				ph_th += (36.0 + 12.0 * th_lfo) * inv
				if ph_th >= 1.0:
					ph_th -= 1.0
				var tswell: float = 0.58 + 0.42 * sin_tab[int(th_lfo * 1024.0) & SIN_MASK]
				var tenv: float = th_env * th_atk * tswell
				var trem: float = (th_dur - th_t) * 2.5
				if trem < 1.0:
					tenv *= trem
				s += (lp_th * 4.6 + sin_tab[int(ph_th * 1024.0) & SIN_MASK] * 0.24 + (n1 - lp_th) * th_crack * 0.16) * tenv * th_amp

		# Master + stereo width + soft limiter
		var l: float = (s + side) * master_s
		var r: float = (s - side) * master_s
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

	# ---------------- store state ----------------
	_ni = ni
	_ph_g = ph_g
	_ph_c = ph_c
	_ph_syl = ph_syl
	_ph_cr = ph_cr
	_ph_cra = ph_cra
	_ph_crg = ph_crg
	_lp_tr = lp_tr
	_lp_tr2 = lp_tr2
	_lp_f = lp_f
	_lp_m = lp_m
	_lp_m2 = lp_m2
	_lp_w = lp_w
	_lp_w2 = lp_w2
	_lp_r = lp_r
	_lp_th = lp_th
	_horn_t = horn_t
	_horn_dur = horn_dur
	_ph_h1 = ph_h1
	_ph_h2 = ph_h2
	_bird_t = bird_t
	_bird_dur = bird_dur
	_bird_prog = bird_prog
	_bird_sp = bird_sp
	_bird_ph = bird_ph
	_thunder_t = th_t
	_thunder_dur = th_dur
	_th_env = th_env
	_th_atk = th_atk
	_th_crack = th_crack
	_th_lfo = th_lfo
	_ph_th = ph_th
