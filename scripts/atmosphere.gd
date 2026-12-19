class_name Atmosphere
extends Node
## Sky, sun/moon, live day-night cycle, six weather states with gradual transitions,
## wetness, fog, rain + splashes, lightning/thunder, post-processing & quality presets.
##
## Weather indices (WEATHER_NAMES): 0 Clear, 1 Cloudy, 2 Light rain, 3 Heavy monsoon,
## 4 Fog, 5 Thunderstorm. rain_intensity / wet / overcast / fog_amount are smoothed 0..1
## fields updated every frame. `thunder(strength, delay)` is emitted on each lightning flash.
##
## Quality presets (1920x1080 presentation):
##   0 Ultra       : native 1.0 scale, TAA, SSAO + volumetric fog,
##                   4-split PSSM sun shadows (4096), 5-octave sky clouds.
##   1 High        : native 1.0 scale, TAA, SSAO, 2-split shadows (2048),
##                   no SSIL / volumetric fog, 4-octave clouds.
##   2 Performance : FSR 2.2 Quality (0.67x internal, built-in temporal AA), no MSAA/SMAA,
##                   lightweight SSAO, orthogonal shadows (1024), 3-octave clouds; strongest post sharpening.
## SSR is off on every preset to keep frame times down.
## wet gloss comes from low-roughness specular + sky reflections instead.

signal thunder(strength: float, delay: float)

const DAY_MINUTES := 24.0 # real minutes for a full 24 h day
const TIME_PRESETS := [-1.0, 7.2, 13.0, 17.8, 23.0]
const TIME_NAMES := ["Live day/night cycle", "Morning", "Noon", "Sunset", "Night"]
const WEATHER_NAMES := ["Clear", "Cloudy", "Light rain", "Heavy monsoon", "Fog", "Thunderstorm"]
const QUALITY_NAMES := ["Ultra", "High", "Performance"]
# weather table: overcast, cloud cover, rain intensity, wet target, fog amount
const WEATHER := [
	{"ov": 0.0, "cover": 0.46, "rain": 0.0, "wet": 0.0, "fog": 0.04},
	{"ov": 0.52, "cover": 0.80, "rain": 0.0, "wet": 0.04, "fog": 0.10},
	{"ov": 0.74, "cover": 0.92, "rain": 0.42, "wet": 0.68, "fog": 0.22},
	{"ov": 0.95, "cover": 0.99, "rain": 1.0, "wet": 1.0, "fog": 0.40},
	{"ov": 0.34, "cover": 0.50, "rain": 0.0, "wet": 0.14, "fog": 0.92},
	{"ov": 0.98, "cover": 1.0, "rain": 0.88, "wet": 1.0, "fog": 0.50},
]

var env: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var rain: GPUParticles3D
var rain_splash: GPUParticles3D
var lightning_light: DirectionalLight3D
var tod := 9.5
var night := 0.0
var wet := 0.0
var overcast := 0.0
var weather := 0
var time_mode := 0
var quality := 0
var cloud_off := Vector2.ZERO
var rain_intensity := 0.0
var fog_amount := 0.0
var lightning := 0.0
var time_scale := 1.0
var _sky_t := 0.0
var _t := 0.0
var _flash_t := 99.0
var _bolt_timer := 5.0
var _rng := RandomNumberGenerator.new()
var _rain_alpha := 0.36
var _cur_cover := 0.36
var _last_overcast := -1.0
var _rain_alpha_set := -1.0


func build() -> void:
	_rng.seed = 90210
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("day_photo", preload("res://assets/world/hdri/sky_day.hdr"))
	sky_mat.set_shader_parameter("evening_photo", preload("res://assets/world/hdri/sky_evening.hdr"))
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_BG
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.0
	# ACES filmic: punchy contrast & rich sunsets, natural highlight roll-off.
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_agx_white = 12.0
	env.tonemap_agx_contrast = 1.42
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 1.8
	env.ssao_intensity = 3.0
	env.ssao_power = 1.5
	env.ssao_detail = 0.5
	env.ssao_light_affect = 0.4
	env.ssao_horizon = 0.06
	env.ssil_enabled = false
	env.ssr_enabled = false
	env.ssr_max_steps = 56
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 2.4
	env.ssr_depth_tolerance = 0.22
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_normalized = true
	env.glow_intensity = 0.18
	env.glow_strength = 0.95
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.45
	env.glow_hdr_scale = 1.6
	env.glow_hdr_luminance_cap = 9.0
	env.fog_enabled = true
	env.fog_density = 0.0002
	env.fog_aerial_perspective = 0.3
	env.fog_sky_affect = 0.05
	env.fog_sun_scatter = 0.22
	env.fog_light_energy = 1.0
	env.volumetric_fog_enabled = false
	env.volumetric_fog_density = 0.0001
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_anisotropy = 0.62
	env.volumetric_fog_albedo = Color(0.9, 0.92, 0.95)
	env.volumetric_fog_ambient_inject = 0.18
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.04
	env.adjustment_contrast = 1.02
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = 0.07
	sun.directional_shadow_split_2 = 0.20
	sun.directional_shadow_split_3 = 0.48
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.85
	sun.directional_shadow_max_distance = 180.0
	sun.light_angular_distance = 0.6
	sun.light_volumetric_fog_energy = 1.2
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.5
	add_child(sun)

	moon = DirectionalLight3D.new()
	moon.shadow_enabled = true
	moon.light_color = Color(0.55, 0.66, 1.0)
	moon.light_energy = 0.42
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 110.0
	moon.light_angular_distance = 1.0
	moon.light_volumetric_fog_energy = 0.4
	moon.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(moon)

	lightning_light = DirectionalLight3D.new()
	lightning_light.light_color = Color(0.72, 0.8, 1.0)
	lightning_light.light_energy = 0.0
	lightning_light.shadow_enabled = false
	lightning_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	lightning_light.rotation_degrees = Vector3(-58.0, 35.0, 0.0)
	lightning_light.visible = false
	add_child(lightning_light)

	_build_rain()
	apply_quality(quality)
	update(0.0, Vector3.ZERO, Vector3(0, 2, 0))


func _rain_shader(is_streak: bool, tint: Color, alpha: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/env_rain.gdshader")
	m.set_shader_parameter("tint", Color(tint.r, tint.g, tint.b, alpha))
	m.set_shader_parameter("streak", 1.0 if is_streak else 0.0)
	return m


func _build_rain() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 7000
	rain.lifetime = 0.85
	rain.preprocess = 0.8
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-40, -50, -40), Vector3(80, 80, 80))
	rain.emitting = false
	rain.fixed_fps = 0
	rain.randomness = 0.6
	rain.amount_ratio = 0.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(34, 0.5, 34)
	pm.direction = Vector3(0.10, -1.0, 0.05)
	pm.spread = 1.6
	pm.initial_velocity_min = 26.0
	pm.initial_velocity_max = 34.0
	pm.gravity = Vector3(0.6, -11.0, 0.3)
	pm.scale_min = 0.7
	pm.scale_max = 1.35
	rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.022, 0.9)
	q.material = _rain_shader(true, Color(0.78, 0.84, 0.95), 0.36)
	rain.draw_pass_1 = q
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

	rain_splash = GPUParticles3D.new()
	rain_splash.amount = 420
	rain_splash.lifetime = 0.3
	rain_splash.preprocess = 0.3
	rain_splash.local_coords = false
	rain_splash.visibility_aabb = AABB(Vector3(-22, -3, -22), Vector3(44, 10, 44))
	rain_splash.emitting = false
	rain_splash.amount_ratio = 0.0
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spm.emission_box_extents = Vector3(17, 0.12, 17)
	spm.direction = Vector3(0, 1, 0)
	spm.spread = 60.0
	spm.initial_velocity_min = 0.3
	spm.initial_velocity_max = 0.9
	spm.gravity = Vector3(0, -1.5, 0)
	spm.scale_min = 0.35
	spm.scale_max = 0.95
	rain_splash.process_material = spm
	var sq := QuadMesh.new()
	sq.size = Vector2(0.13, 0.07)
	var smat := _rain_shader(false, Color(0.8, 0.86, 0.96), 0.3)
	sq.material = smat
	rain_splash.draw_pass_1 = sq
	rain_splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain_splash)


func apply_quality(q: int) -> void:
	quality = clampi(q, 0, 2)
	var vp := get_viewport()
	if vp != null:
		# A single temporal resolve stabilises grille edges, chrome, shadows
		# and specular road detail. Performance uses FSR2's own resolve.
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.use_taa = quality != 2
		if quality == 2:
			# Performance: FSR 2.2 Quality upscaling (0.67x internal) + post sharpening
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
			vp.scaling_3d_scale = 0.67
			vp.fsr_sharpness = 0.40
		else:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			vp.fsr_sharpness = 0.2
		vp.mesh_lod_threshold = [0.9, 1.15, 1.45][quality]
		vp.use_debanding = true
		vp.positional_shadow_atlas_size = [2048, 2048, 1024][quality]
	if env != null:
		env.ssao_enabled = true
		env.ssao_radius = [1.8, 1.6, 1.5][quality]
		env.ssao_intensity = [2.15, 1.85, 1.6][quality]
		env.ssil_enabled = false
		env.ssr_enabled = false
		env.ssr_max_steps = 56
		env.volumetric_fog_enabled = quality == 0 and weather != 0
		env.glow_enabled = true
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
		env.glow_normalized = true
	if sun != null:
		sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_ORTHOGONAL][quality]
		sun.directional_shadow_max_distance = [142.0, 112.0, 88.0][quality]
		sun.shadow_blur = [1.35, 1.4, 1.6][quality]
		moon.directional_shadow_max_distance = [110.0, 80.0, 60.0][quality]
		moon.shadow_enabled = quality != 2
		RenderingServer.directional_shadow_atlas_set_size([4096, 2048, 1024][quality], true)
		RenderingServer.directional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_SOFT_HIGH if quality == 0 else (RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if quality == 1 else RenderingServer.SHADOW_QUALITY_SOFT_LOW))
	if sky_mat != null:
		sky_mat.set_shader_parameter("cloud_quality", [5.0, 4.0, 3.0][quality])
	if rain != null:
		rain.amount = [7000, 5000, 3200][quality]
		rain_splash.amount = [420, 300, 180][quality]
	# keep the final-screen post pass (sharpen/clarity/vignette) in sync with the preset
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("post_fx"):
			if n.has_method("apply_quality"):
				n.apply_quality(quality)


func set_time_mode(m: int) -> void:
	time_mode = clampi(m, 0, TIME_PRESETS.size() - 1)
	if TIME_PRESETS[time_mode] >= 0.0:
		tod = TIME_PRESETS[time_mode]


func clock_text() -> String:
	var hh := int(tod) % 24
	var mm := int(fmod(tod, 1.0) * 60.0)
	return "%02d:%02d" % [hh, mm]


## Trigger a lightning flash + thunder signal immediately (also called automatically in storms).
func thunder_flash(strength := 1.0) -> void:
	_flash_t = 0.0
	lightning = maxf(lightning, strength)
	_bolt_timer = _rng.randf_range(5.0, 12.0)
	thunder.emit(strength, _rng.randf_range(0.7, 2.6))


func _sun_dir(t: float) -> Vector3:
	# sunrise 06:05, sunset 18:40; arc tilted toward the south (+Z)
	var u := (t - 6.08) / (18.67 - 6.08)
	var ang := u * PI
	var s := Vector3(cos(ang) * 0.92, sin(ang) * 0.88, 0.40 - 0.08 * sin(ang))
	return s.normalized()


func update(delta: float, focus: Vector3, cam_pos: Vector3) -> void:
	_t += delta
	if time_mode == 0:
		tod = fposmod(tod + delta * 24.0 / (DAY_MINUTES * 60.0) * time_scale, 24.0)
	var wt: Dictionary = WEATHER[clampi(weather, 0, WEATHER.size() - 1)]
	overcast = move_toward(overcast, float(wt.ov), delta * 0.12)
	rain_intensity = move_toward(rain_intensity, float(wt.rain), delta * 0.28)
	fog_amount = move_toward(fog_amount, float(wt.fog), delta * 0.15)
	var wet_target: float = float(wt.wet)
	if wet < wet_target:
		wet = move_toward(wet, wet_target, delta * 0.085)
	else:
		wet = move_toward(wet, wet_target, delta * 0.02)
	_cur_cover = move_toward(_cur_cover, float(wt.cover), delta * 0.15)

	# --- sun & moon geometry ---
	var s := _sun_dir(tod)
	var elev := s.y
	night = clampf((0.05 - elev) / 0.17, 0.0, 1.0)
	var low := 1.0 - smoothstep(0.02, 0.46, elev)          # 1 at horizon .. 0 high sun
	var golden := low * smoothstep(-0.11, 0.015, elev)     # warm golden-hour / sunset weight
	var ov := overcast
	var fog_w := clampf(fog_amount, 0.0, 1.0)
	var rain_w := clampf(rain_intensity, 0.0, 1.0)
	var m := Vector3(-s.x * 0.7 + 0.25, maxf(0.35, 0.55 + (-elev) * 0.5), -s.z * 0.5 + 0.45).normalized()

	sun.visible = elev > -0.035
	if sun.visible:
		var up := Vector3.UP if absf(elev) < 0.975 else Vector3.FORWARD
		sun.basis = Basis.looking_at(-s, up)
	# strong key light on clear days, soft overcast; slight lift at golden hour so low sun still reads
	var sun_clear := smoothstep(-0.02, 0.16, elev) * (1.0 - 0.80 * ov) * (1.0 - 0.45 * fog_w)
	sun.light_energy = 3.15 * sun_clear * (1.0 + 0.10 * golden)
	var sun_col_day := Color(1.0, 0.955, 0.885)
	var sun_col_low := Color(1.0, 0.50, 0.22)
	sun.light_color = sun_col_low.lerp(sun_col_day, smoothstep(0.02, 0.42, elev)).lerp(Color(0.86, 0.88, 0.94), ov * 0.52)
	sun.light_angular_distance = 0.0
	sun.shadow_enabled = elev > 0.02 and ov < 0.93
	sun.global_position = focus

	moon.visible = night > 0.03
	if moon.visible:
		moon.basis = Basis.looking_at(-m, Vector3.UP if absf(m.y) < 0.97 else Vector3.FORWARD)
	moon.light_energy = 0.42 * night * (1.0 - 0.62 * ov)
	moon.light_color = Color(0.55, 0.66, 1.0)
	moon.global_position = focus

	# --- lightning ---
	if weather == 5:
		_bolt_timer -= delta
		if _bolt_timer <= 0.0 and lightning < 0.05:
			thunder_flash(_rng.randf_range(0.75, 1.0))
	_flash_t += delta
	var flash := 0.0
	if _flash_t < 1.2:
		flash = maxf(flash, exp(-_flash_t * 16.0))
		flash = maxf(flash, 0.72 * exp(-pow((_flash_t - 0.17) * 26.0, 2.0)))
		flash = maxf(flash, 0.45 * exp(-pow((_flash_t - 0.36) * 30.0, 2.0)))
		flash = maxf(flash, 0.30 * exp(-pow((_flash_t - 0.62) * 28.0, 2.0)))
	lightning = flash
	lightning_light.visible = flash > 0.02
	lightning_light.light_energy = flash * 3.2
	lightning_light.global_position = focus

	# --- ambient fill: cool blue sky by day, warm bounce at golden hour, deep blue night ---
	var day_fac := 1.0 - night
	var sky_contrib := lerpf(1.0, 0.32, night)
	sky_contrib = lerpf(sky_contrib, 0.58, golden * day_fac)       # warm ambient bounce during golden hour
	env.ambient_light_sky_contribution = sky_contrib
	var amb_day := Color(0.36, 0.46, 0.62)
	var amb_gold := Color(0.66, 0.44, 0.32)
	var amb_night := Color(0.105, 0.145, 0.26)
	var amb_col := amb_day.lerp(amb_gold, golden * day_fac)
	amb_col = amb_col.lerp(Color(0.40, 0.45, 0.53), ov * 0.65 * day_fac)
	amb_col = amb_col.lerp(amb_night, night)
	env.ambient_light_color = amb_col
	var amb_energy := lerpf(0.69, 0.62, night)
	amb_energy *= lerpf(1.0, 0.86, ov * day_fac)
	amb_energy *= lerpf(1.0, 1.14, golden * day_fac)
	amb_energy *= lerpf(1.0, 1.28, night * (1.0 - ov) * (1.0 - wet))  # clearer nights read a touch brighter
	env.ambient_light_energy = amb_energy * (1.0 + flash * 1.4)

	# --- exposure ---
	env.tonemap_exposure = lerpf(0.90, 0.98, night) * lerpf(1.0, 1.05, ov * day_fac) * lerpf(1.0, 1.07, golden * day_fac) * (1.0 - 0.10 * rain_w * day_fac) + flash * 0.12
	env.tonemap_white = 6.0

	# --- fog / haze colours (kept light on clear days: crisp long views) ---
	var haze_day := Color(0.58, 0.74, 0.94)
	var haze_sunset := Color(1.0, 0.60, 0.36)
	var haze_grey := Color(0.52, 0.56, 0.63)
	var haze := haze_day.lerp(haze_sunset, clampf(golden * 0.85, 0.0, 1.0))
	haze = haze.lerp(haze_grey, ov * 0.82)
	haze = haze.lerp(Color(0.60, 0.64, 0.69), fog_w * 0.55)
	haze = haze.lerp(Color(0.035, 0.050, 0.095), night * 0.94)
	env.fog_light_color = haze
	env.fog_light_energy = lerpf(1.0, 0.72, night)
	env.fog_density = 0.00016 + ov * 0.00092 + rain_w * 0.00030 + fog_w * 0.0048 + night * 0.00010
	env.fog_aerial_perspective = 0.30
	env.fog_sky_affect = clampf(0.05 + ov * 0.12 + fog_w * 0.30 + rain_w * 0.08, 0.0, 0.86)
	env.fog_sun_scatter = 0.22 + golden * 0.25
	env.fog_height = 0.0

	# --- volumetric fog (Ultra only; subtle light shafts, never a veil) ---
	# Omit the 3D froxel pass in clear daylight. Hysteresis keeps the
	# effect from toggling repeatedly during weather transitions.
	var density := maxf(maxf(ov, fog_w), maxf(rain_w, night))
	var shafts := quality == 0 and density > (0.04 if env.volumetric_fog_enabled else 0.09)
	if shafts != env.volumetric_fog_enabled:
		env.volumetric_fog_enabled = shafts
	env.volumetric_fog_density = 0.00008 + ov * 0.00115 + rain_w * 0.00120 + fog_w * 0.0085 + night * 0.00018
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_albedo = haze.lerp(Color(0.9, 0.92, 0.95), 0.5)
	env.volumetric_fog_anisotropy = 0.62
	env.volumetric_fog_ambient_inject = 0.18
	env.volumetric_fog_sky_affect = 0.0

	# --- glow: Godot's glow luminance is in tonemapper-white units; luminance_cap clamps the input so
	# extreme specular glints / sunlit terrain cannot explode into white blobs. Bloom floor off for crispness. ---
	env.glow_intensity = lerpf(0.11, 0.22, night) * lerpf(1.0, 0.85, ov)
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = lerpf(0.95, 0.25, night) * lerpf(1.0, 0.85, ov)
	env.glow_hdr_scale = lerpf(0.45, 0.36, night)
	env.glow_hdr_luminance_cap = lerpf(1.55, 0.95, night)
	env.glow_strength = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN

	# --- quality-gated effects ---
	# SSR is intentionally off: ray marching is expensive and loses offscreen reflections.
	# wet gloss comes from low roughness + sky/environment reflections instead.
	env.ssr_enabled = false
	env.ssil_enabled = false
	env.ssao_enabled = true

	# --- colour grade (final polish happens in post_fx.gd) ---
	env.adjustment_enabled = true
	env.adjustment_saturation = lerpf(1.05, 0.98, ov * 0.65) + golden * 0.06
	env.adjustment_contrast = 1.02 + golden * 0.03
	env.adjustment_brightness = 1.0

	# --- rain particles ---
	var emitting := rain_intensity > 0.02
	if rain.emitting != emitting:
		rain.emitting = emitting
	if rain_splash.emitting != emitting:
		rain_splash.emitting = emitting
	if emitting:
		rain.amount_ratio = clampf(rain_intensity, 0.08, 1.0)
		rain.global_position = cam_pos + Vector3(0.0, 17.0, 0.0)
		rain_splash.amount_ratio = clampf(rain_intensity * 0.8, 0.05, 1.0)
		# splashes sit just above the road under the camera / focus
		rain_splash.global_position = Vector3(cam_pos.x, minf(focus.y, cam_pos.y) + 0.06, cam_pos.z)
		var target_alpha := 0.14 + rain_intensity * 0.26
		if absf(target_alpha - _rain_alpha_set) > 0.02:
			_rain_alpha_set = target_alpha
			(rain.draw_pass_1.material as ShaderMaterial).set_shader_parameter("tint", Color(0.78, 0.84, 0.95, target_alpha))

	# --- sky uniforms ---
	cloud_off += Vector2(0.0045, 0.0018) * delta * (1.0 + ov * 1.8 + rain_intensity * 0.8)
	_sky_t -= delta
	if _sky_t <= 0.0:
		_sky_t = 0.50 if ov < 0.1 else 0.25
		sky_mat.set_shader_parameter("sun_dir", s)
		sky_mat.set_shader_parameter("moon_dir", m)
		sky_mat.set_shader_parameter("night", night)
		sky_mat.set_shader_parameter("cloud_cover", _cur_cover)
		sky_mat.set_shader_parameter("overcast", ov)
		sky_mat.set_shader_parameter("cloud_offset", cloud_off)
		sky_mat.set_shader_parameter("haze", clampf(0.025 + ov * 0.16 + fog_w * 0.48 + rain_w * 0.10, 0.0, 0.92))
		sky_mat.set_shader_parameter("haze_color", haze)
		sky_mat.set_shader_parameter("rain", rain_intensity)
		sky_mat.set_shader_parameter("time_s", _t)
	sky_mat.set_shader_parameter("flash", lightning)
