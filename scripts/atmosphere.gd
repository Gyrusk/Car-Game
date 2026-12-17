class_name Atmosphere
extends Node
## Sky, sun/moon, day-night cycle, weather (clear / cloudy / rain), fog, post-processing
## and graphics quality presets.

const DAY_MINUTES := 24.0 # real minutes for a full 24 h day
const TIME_PRESETS := [-1.0, 7.5, 13.0, 18.3, 23.0]
const TIME_NAMES := ["Live day/night cycle", "Morning", "Noon", "Sunset", "Night"]
const WEATHER_NAMES := ["Clear", "Cloudy", "Rain"]
const QUALITY_NAMES := ["Ultra", "High", "Performance"]

var env: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var rain: GPUParticles3D
var tod := 9.5
var night := 0.0
var wet := 0.0
var overcast := 0.0
var weather := 0
var time_mode := 0
var quality := 0
var cloud_off := Vector2.ZERO
var _sky_t := 0.0


func build() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_BG
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_color = Color(0.12, 0.15, 0.24)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 8.0
	env.ssao_enabled = true
	env.ssao_radius = 1.5
	env.ssao_intensity = 4.0
	env.ssao_light_affect = 0.6
	env.ssil_enabled = true
	env.ssr_enabled = true
	env.ssr_max_steps = 96
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 2.5
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.3
	env.fog_enabled = true
	env.fog_density = 0.0006
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.25
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.004
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_anisotropy = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.13
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.light_angular_distance = 0.6
	sun.light_volumetric_fog_energy = 1.0
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.shadow_enabled = true
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.directional_shadow_max_distance = 150.0
	add_child(moon)

	rain = GPUParticles3D.new()
	rain.amount = 9000
	rain.lifetime = 0.9
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-45, -45, -45), Vector3(90, 70, 90))
	rain.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(38, 0.5, 38)
	pm.direction = Vector3(0.05, -1, 0)
	pm.spread = 2.0
	pm.initial_velocity_min = 26.0
	pm.initial_velocity_max = 32.0
	pm.gravity = Vector3(0, -9.8, 0)
	rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.75)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(0.75, 0.8, 0.9, 0.32)
	rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	rm.billboard_keep_scale = true
	q.material = rm
	rain.draw_pass_1 = q
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)


func apply_quality(q: int) -> void:
	quality = q
	var vp := get_viewport()
	match q:
		0:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			env.ssr_enabled = true
			env.ssil_enabled = true
			env.ssao_enabled = true
			env.volumetric_fog_enabled = true
			sun.directional_shadow_max_distance = 320.0
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		1:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			env.ssr_enabled = true
			env.ssil_enabled = false
			env.ssao_enabled = true
			env.volumetric_fog_enabled = true
			sun.directional_shadow_max_distance = 220.0
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
		_:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			env.ssr_enabled = false
			env.ssil_enabled = false
			env.ssao_enabled = false
			env.volumetric_fog_enabled = false
			sun.directional_shadow_max_distance = 140.0
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)


func set_time_mode(m: int) -> void:
	time_mode = m
	if TIME_PRESETS[m] >= 0.0:
		tod = TIME_PRESETS[m]


func clock_text() -> String:
	var hh := int(tod) % 24
	var mm := int(fmod(tod, 1.0) * 60.0)
	return "%02d:%02d" % [hh, mm]


func update(delta: float, focus: Vector3, cam_pos: Vector3) -> void:
	if time_mode == 0:
		tod = fmod(tod + delta * 24.0 / (DAY_MINUTES * 60.0), 24.0)
	var target_over := 0.0
	var cover := 0.35
	if weather == 1:
		target_over = 0.55
		cover = 0.75
	elif weather == 2:
		target_over = 0.9
		cover = 0.9
	overcast = move_toward(overcast, target_over, delta * 0.25)
	wet = move_toward(wet, 1.0 if weather == 2 else 0.0, delta * (0.12 if weather == 2 else 0.04))

	var ang := (tod - 6.0) / 12.0 * PI
	var s := Vector3(cos(ang)*0.48, sin(ang) * 0.92, 0.85).normalized()
	night = clampf(1.0 - (s.y + 0.06) / 0.22, 0.0, 1.0)
	var day := 1.0 - night
	var low := clampf(1.0 - s.y * 3.0, 0.0, 1.0)
	sun.visible = s.y > -0.04
	if sun.visible:
		sun.basis = Basis.looking_at(-s, Vector3.UP if absf(s.y) < 0.98 else Vector3.FORWARD)
	sun.light_energy = 3.6 * clampf(s.y * 5.0, 0.0, 1.0) * (1.0 - 0.7 * overcast)
	sun.light_color = Color(1.0, 0.88, 0.72).lerp(Color(1.0, 0.6, 0.35), low)
	moon.visible = night > 0.05
	if moon.visible:
		var m := Vector3(-s.x, maxf(-s.y, 0.25), -s.z).normalized()
		moon.basis = Basis.looking_at(-m, Vector3.UP)
	moon.light_energy = 0.48 * night * (1.0 - 0.6 * overcast)
	sun.global_position = focus
	moon.global_position = focus

	env.ambient_light_sky_contribution = lerpf(1.0, 0.09, night)
	env.ambient_light_energy = lerpf(0.49, 1.15, night)
	env.tonemap_exposure = lerpf(1.0, 1.48, night) * lerpf(1.0, 1.15, overcast)
	var haze_day := Color(0.68, 0.76, 0.86).lerp(Color(0.95, 0.65, 0.45), low * day * 0.6).lerp(Color(0.55, 0.58, 0.62), overcast)
	env.fog_light_color = haze_day.lerp(Color(0.03, 0.04, 0.07), night)
	env.fog_density = lerpf(0.0022, 0.0042, overcast * overcast) + night * 0.0003
	env.volumetric_fog_density = lerpf(0.003, 0.016, overcast * overcast) + night * 0.0008
	env.volumetric_fog_albedo = Color(0.9, 0.92, 0.95)

	rain.emitting = weather == 2
	rain.global_position = cam_pos + Vector3(0, 16, 0)

	cloud_off += Vector2(0.004, 0.0015) * delta * (1.0 + overcast * 2.0)
	_sky_t -= delta
	if _sky_t <= 0.0:
		_sky_t = 0.25
		sky_mat.set_shader_parameter("sun_dir", s)
		sky_mat.set_shader_parameter("moon_dir", Vector3(-s.x, maxf(-s.y, 0.25), -s.z).normalized())
		sky_mat.set_shader_parameter("night", night)
		sky_mat.set_shader_parameter("cloud_cover", cover)
		sky_mat.set_shader_parameter("overcast", overcast)
		sky_mat.set_shader_parameter("cloud_offset", cloud_off)
