extends CanvasLayer
## Final-screen post-processing layer (sharpening + clarity + filmic grade + vignette) and
## runtime "2K material polish" for the world (texture upgrade, night emissive balance).
##
## Usage in main.gd (after `world.build()`; any time before/after HUD layer creation):
##     post_fx = preload("res://scripts/post_fx.gd").new()
##     add_child(post_fx)
##     post_fx.setup(self)          # CanvasLayer at layer 0 -> composited BELOW the HUD/menu layer (default 1)
##     post_fx.apply_quality(int(settings["gfx"]))   # optional: apply_settings()->atmo.apply_quality() already forwards it
## Atmosphere.apply_quality() automatically forwards the preset to the "post_fx" group, and the world material
## polish (2K textures, gfx_window.gdshader, shop glow) runs lazily as soon as `self.world` exists.
## Public API: setup(parent), apply_quality(q), set_enabled(bool), set_sharpen(float|0..1, <0 = auto).

const SHADER_PATH := "res://shaders/post_fx.gdshader"
const TEX2K_DIR := "res://assets/world/tex2k/"

# Per-preset grade (Ultra, High, Performance). Performance gets extra sharpening because it renders 3D at 0.67x + FSR 2.2.
const SHARPEN_BY_QUALITY := [0.28, 0.28, 0.40]
const CLARITY_BY_QUALITY := [0.06, 0.06, 0.05]
const VIGNETTE_BY_QUALITY := [0.15, 0.13, 0.10]

# Filmic grade defaults (tuned for the ACES atmosphere output).
var grade_contrast := 1.01
var grade_s_curve := 0.06
var grade_saturation := 1.0
var grade_warmth := 0.03
var grain := 0.0

# Material polish (world materials are tuned at runtime so world*.gd stays untouched).
const GFX_WINDOW_SHADER := "res://shaders/gfx_window.gdshader"
var window_glass_rough := 0.16      # architectural glass: soft sky reflections, no pinpoint sun-glint blowouts
var window_glass_metallic := 0.30
var window_glass_specular := 0.46
var window_day_glow := 0.10
var shop_glow_emission := Color(0.46, 0.28, 0.14)  # warm shop interior glow instead of clipped white
var use_tex2k := true

var quality := 0
var enabled := true
var sharpen_override := -1.0
var sharpen := 0.42

var _host: Node
var _rect: ColorRect
var _mat: ShaderMaterial
var _built := false
var _polished := false


## Adds this layer under `parent` (if not already added) and builds the pass.
func setup(parent: Node) -> void:
	_host = parent
	if not is_in_group("post_fx"):
		add_to_group("post_fx")
	if parent != null and get_parent() == null:
		parent.add_child(self)
	if is_inside_tree():
		_build()
		_try_polish()
	else:
		if not ready.is_connected(_on_ready):
			ready.connect(_on_ready, CONNECT_ONE_SHOT)


func _on_ready() -> void:
	_build()
	_try_polish()


func _ready() -> void:
	_build()
	_try_polish()


func _build() -> void:
	if _built:
		return
	_built = true
	name = "PostFX"
	layer = 0  # HUD/menu CanvasLayer uses the default layer 1, so UI is composited after this pass
	follow_viewport_enabled = false
	_mat = ShaderMaterial.new()
	_mat.shader = load(SHADER_PATH)
	_rect = ColorRect.new()
	_rect.name = "PostFXPass"
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color.WHITE
	_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rect.material = _mat
	add_child(_rect)
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.visible = enabled
	_push()


func _process(_delta: float) -> void:
	# World may be constructed after setup(); polish once it exists, then stop processing.
	if not _polished:
		_try_polish()
	elif _built:
		set_process(false)


func _road_detail(world: Object) -> void:
	var folder := "res://assets/world/tex4k/" if quality == 0 else TEX2K_DIR
	var maps := {"asphalt": "diff", "normals": "nor", "rough_map": "rough"}
	for key in maps:
		world.road_mat.set_shader_parameter(key, load(folder + "asphalt_02_" + maps[key] + ".jpg"))


func _try_polish() -> void:
	if _polished:
		return
	var host := _host
	if host == null:
		host = get_parent()
	if host == null:
		return
	var world: Object = null
	var w = host.get("world")
	if w is Object and w != null:
		world = w
	if world == null:
		return
	_polish_world(world)
	_road_detail(world)
	_polished = true
	if _built:
		set_process(false)


## Quality preset 0 = Ultra, 1 = High, 2 = Performance. Called automatically by Atmosphere.
func apply_quality(q: int) -> void:
	quality = clampi(q, 0, 2)
	if _polished:
		_road_detail(_host.world)
	sharpen = SHARPEN_BY_QUALITY[quality] if sharpen_override < 0.0 else sharpen_override
	_push()


## Enable/disable the whole post pass (HUD/menu are never affected either way).
func set_enabled(on: bool) -> void:
	enabled = on
	if _rect != null:
		_rect.visible = on
	visible = on


## Manually override sharpening strength 0..1. Pass a negative value to return to the preset.
func set_sharpen(v: float) -> void:
	sharpen_override = v
	if v < 0.0:
		sharpen = SHARPEN_BY_QUALITY[quality]
	else:
		sharpen = clampf(v, 0.0, 1.0)
	_push()


func get_sharpen() -> float:
	return sharpen


func is_active() -> bool:
	return enabled and _built


func _push() -> void:
	if _mat == null:
		return
	sharpen = SHARPEN_BY_QUALITY[quality] if sharpen_override < 0.0 else clampf(sharpen_override, 0.0, 1.0)
	_mat.set_shader_parameter("sharpen", sharpen)
	_mat.set_shader_parameter("clarity", CLARITY_BY_QUALITY[quality])
	_mat.set_shader_parameter("vignette", VIGNETTE_BY_QUALITY[quality])
	_mat.set_shader_parameter("contrast", grade_contrast)
	_mat.set_shader_parameter("s_curve", grade_s_curve)
	_mat.set_shader_parameter("saturation", grade_saturation)
	_mat.set_shader_parameter("warmth", grade_warmth)
	_mat.set_shader_parameter("grain", grain)


# ============================================================ material polish ===

func _tex2k_for(path: String) -> String:
	if path == "" or not use_tex2k:
		return ""
	var base := path.get_file()
	if base == "asphalt_02_nor_gl.jpg":
		base = "asphalt_02_nor.jpg"
	var cand := TEX2K_DIR + base
	if ResourceLoader.exists(cand):
		return cand
	return ""


func _upgrade_sampler(mat: ShaderMaterial, uniform_name: String) -> bool:
	var cur = mat.get_shader_parameter(uniform_name)
	if not (cur is Texture2D):
		return false
	var path: String = (cur as Texture2D).resource_path
	if path.contains("/tex2k/"):
		return false
	var npath := _tex2k_for(path)
	if npath == "":
		return false
	var tex = load(npath)
	if tex == null:
		return false
	mat.set_shader_parameter(uniform_name, tex)
	return true


func _upgrade_shader_material(mat, boost_normals := true) -> void:
	if mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		if sm.shader == null:
			return
		var spath := sm.shader.resource_path
		var upgraded := 0
		for info in sm.shader.get_shader_uniform_list():
			if int(info.get("type", 0)) == TYPE_OBJECT and String(info.get("class_name", "")) == "Texture2D":
				if _upgrade_sampler(sm, String(info["name"])):
					upgraded += 1
			elif String(info.get("name", "")) == "tex_albedo" or String(info.get("name", "")) == "asphalt":
				# sampler uniforms may be reported with different type metadata; try the known names below
				pass
		if upgraded == 0:
			for uname in ["tex_albedo", "tex_normal", "tex_arm", "asphalt", "normals", "rough_map", "asphalt_b", "normals_b",
					"grass_d", "grass_n", "grass_arm", "soil_d", "soil_n", "soil_arm",
					"rock_d", "rock_n", "rock_arm", "mud_d", "mud_n", "mud_arm", "wave_n"]:
				if _upgrade_sampler(sm, uname):
					upgraded += 1
		if upgraded > 0 and boost_normals and spath.ends_with("env_building.gdshader"):
			var nd = sm.get_shader_parameter("normal_depth")
			if nd != null:
				sm.set_shader_parameter("normal_depth", clampf(float(nd) * 1.22, 0.0, 1.25))
		# Windows / shop glass / neon: hot-swap env_window.gdshader for the improved gfx_window shader
		# (same uniforms & conventions, so world.set_night()/set_wet() keep driving it).
		if spath.ends_with("env_window.gdshader") or spath.ends_with("gfx_window.gdshader"):
			if not spath.ends_with("gfx_window.gdshader") and ResourceLoader.exists(GFX_WINDOW_SHADER):
				sm.shader = load(GFX_WINDOW_SHADER)
			sm.set_shader_parameter("emission_scale", 1.0)
			sm.set_shader_parameter("day_glow", window_day_glow)
			sm.set_shader_parameter("glass_rough", window_glass_rough)
			sm.set_shader_parameter("glass_metallic", window_glass_metallic)
			sm.set_shader_parameter("glass_specular", window_glass_specular)
	elif mat is BaseMaterial3D:
		# e.g. hoardings / sign atlases: swap albedo texture if a 2K version exists
		var bm := mat as BaseMaterial3D
		if bm.albedo_texture != null:
			var p: String = bm.albedo_texture.resource_path
			var np := _tex2k_for(p)
			if np != "":
				bm.albedo_texture = load(np)


func _polish_world(world: Object) -> void:
	# env_window shader might be reachable without scanning (mats["glass"])
	var mats = world.get("mats")
	if mats is Dictionary:
		for k in mats:
			_upgrade_shader_material(mats[k])
	# roads / terrain / water
	_upgrade_shader_material(world.get("road_mat"))
	_upgrade_shader_material(world.get("terrain_mat"))
	_upgrade_shader_material(world.get("water_mat"))
	# warm shop interiors instead of clipped white at night
	var sg = world.get("shop_glow")
	if sg is BaseMaterial3D:
		(sg as BaseMaterial3D).emission = shop_glow_emission
	# fallback / completeness: dedupe every material used in the subtree (covers landmark-specific duplicates)
	var seen := {}
	if mats is Dictionary:
		for k in mats:
			seen[mats[k]] = true
	for o in [world.get("road_mat"), world.get("terrain_mat"), world.get("water_mat")]:
		seen[o] = true
	_scan_materials(world, seen)


func _scan_materials(node: Node, seen: Dictionary) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		var mo = gi.material_override
		if mo != null and not seen.has(mo):
			seen[mo] = true
			_upgrade_shader_material(mo)
		if gi is MeshInstance3D:
			var mi := gi as MeshInstance3D
			if mi.mesh != null:
				for si in mi.mesh.get_surface_count():
					var sm = mi.get_surface_override_material(si)
					if sm == null:
						sm = mi.mesh.surface_get_material(si)
					if sm != null and not seen.has(sm):
						seen[sm] = true
						_upgrade_shader_material(sm)
	for c in node.get_children():
		_scan_materials(c, seen)
