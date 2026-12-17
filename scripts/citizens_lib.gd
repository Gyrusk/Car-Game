extends RefCounted
## Crowd asset library for pedestrians.gd.
## Rigged citizens: Vinish.Dev "Free Rigged People" (CC BY 4.0), packed by .work/bake_citizens.gd
## into single-surface skinned scenes (assets/people/packed/*.scn) with a shared atlas,
## 17-bone skeletons, baked clips (Walk / Idle / Run) and per-instance garment tinting.
## Static citizens: CC0 Mint GLB people in assets/ rendered with shaders/walk.gdshader.

const Anim := preload("res://scripts/citizens_anim.gd")
const TINT_NORM := 0.9
const BONE_COUNT := 17

const RIGGED := ["business-man", "business-woman", "casual-man", "casual-woman", "construction-worker", "doctor", "runner-woman", "soldier"]
const STATIC := ["indian-old-woman-in-sari", "woman-in-traditional-sari", "man-in-casual-clothes", "young-man-in-white-t-shirt", "woman-in-casual-clothes", "middle-aged-man", "woman-with-shopping-bags"]

# Bone indices in the Vinish 17-bone rig.
const B_HIPS := 0
const B_SPINE := 1
const B_CHEST := 2
const B_NECK := 3
const B_HEAD := 4
const B_UARM_L := 5
const B_LARM_L := 6
const B_HAND_L := 7
const B_UARM_R := 8
const B_LARM_R := 9
const B_HAND_R := 10

# ------------------------------------------------------------------ palettes --
# Apparent sRGB garment colours; _t() folds in the shader's 0.9 detail normalisation.
static func _t(hex: String) -> Color:
	var c := Color(hex)
	return Color(c.r / TINT_NORM, c.g / TINT_NORM, c.b / TINT_NORM, 1.0)

static var _pal_ready := false
static var P := {}

static func _palettes() -> void:
	if _pal_ready:
		return
	_pal_ready = true
	P["tops_m"] = ["17233f", "0f6e73", "6e1f2c", "d39b26", "5d6b34", "b4532a", "e6e2d8", "6aa6d6", "1b1c20", "6d737a", "1f7a52", "b3262b", "d8691f", "8f7cc0", "e8d9b5", "d98aa0", "1d4a3a", "46617f", "0e8f9c", "f0a63a"].map(_t)
	P["tops_f"] = ["d39b26", "12807a", "c23a77", "7a2033", "1f8055", "9a86cc", "e9a58a", "e9e5dc", "78b3dd", "de7a26", "6a3f9e", "b82a30", "66753c", "a8c8e0", "e6c23c", "a82a6a", "1c4f3f", "b8522c", "2b9aa6", "e2cba6", "e05a7a", "3f6fb0"].map(_t)
	P["suit_m"] = ["3a3d44", "1c2742", "6a6e75", "5b4634", "202126", "40452f", "3c4d63", "9a8262", "2f3b52", "4c4038"].map(_t)
	P["suit_f"] = ["1c2742", "383a42", "6c2133", "1d4637", "4c3272", "c9b18f", "a54a2a", "14626a", "1e1f24", "5a2c4e", "c39228", "28447e", "7a3b28"].map(_t)
	P["shirt"] = ["ece9e2", "efe4c8", "b9d3ea", "f0c8cf", "c9ccd0", "cfc4e6", "f2e6b0", "ffffff"].map(_t)
	P["tie"] = ["6f1c2a", "1a2b52", "7d1f2c", "e08a1e", "126b70", "1e4d38", "15161a", "c79a2a", "4e2e78", "a82228"].map(_t)
	P["bot_m"] = ["3a5c82", "28374f", "1d1f24", "55595f", "b39a6a", "5d4632", "4d5636", "34373d", "3f5f8a"].map(_t)
	P["bot_f"] = ["3f6490", "2e3c52", "1c1d22", "5e2836", "5a5d63", "5a4331", "222e48", "dccba8", "4e5738", "4a2c45", "7a2638"].map(_t)
	P["tights"] = ["1a1a1e", "4a3427", "1e2740", "2b2d33", "4a2029", "3b3f4a"].map(_t)
	P["scrubs"] = ["1f8a80", "2c5f9e", "2c7a4f", "7a2a3a", "7a6fb0", "c75a86", "25355c", "5f6a72", "2b8f9a"].map(_t)
	P["cargo"] = ["b59b6a", "5a6238", "5e6266", "5b4632", "27344f", "34373c"].map(_t)
	P["hair"] = ["141110", "1b1512", "241a14", "2e2018", "3a271a", "120f0e", "211812"].map(_t)
	P["sneaker"] = ["e2e2de", "7a8088", "263450", "d7708c", "232428", "1d7f82", "b3342e", "e6c23c"].map(_t)
	P["boots"] = ["8a5b36", "5c3b24", "26211e", "c9b594", "5e2a2a", "7a6248"].map(_t)
	P["curtain"] = ["#d43d4f", "#e08a1e", "#f2c14e", "#2f8f5b", "#2b6ca3", "#7a3f8f", "#c0392b"].map(_t)

static func rand_of(arr: Array, rng: RandomNumberGenerator) -> Color:
	return arr[rng.randi() % arr.size()]

# Average garment tint for a person: blends two palette picks so crowds never look cloned.
static func _pick(arr: Array, rng: RandomNumberGenerator) -> Color:
	var a: Color = arr[rng.randi() % arr.size()]
	if rng.randf() < 0.35:
		var b: Color = arr[rng.randi() % arr.size()]
		return a.lerp(b, rng.randf_range(0.15, 0.4))
	return a

static func random_hair(rng: RandomNumberGenerator) -> Color:
	var h: Array = P["hair"]
	return h[rng.randi() % h.size()]

# Returns {"top","bottom","a","b","hair"} instance tints + "style" index for static models.
static func random_look(model: String, rng: RandomNumberGenerator, parent_model: String = "") -> Dictionary:
	_palettes()
	var d: Dictionary = Anim.MODELS[model]["defaults"]
	var look := {"top": d["top"], "bottom": d["bottom"], "a": d["a"], "b": d["b"], "hair": d["hair"]}
	match model:
		"business-man":
			look["top"] = _pick(P["suit_m"], rng)
			look["a"] = _pick(P["shirt"], rng)
			look["b"] = _pick(P["tie"], rng)
			look["hair"] = random_hair(rng)
		"business-woman":
			look["top"] = _pick(P["suit_f"], rng)
			look["bottom"] = _pick(P["tights"], rng)
			look["a"] = _pick(P["shirt"], rng)
			look["hair"] = random_hair(rng)
		"casual-man":
			look["top"] = _pick(P["tops_m"], rng)
			look["bottom"] = _pick(P["bot_m"], rng)
			look["hair"] = random_hair(rng)
		"casual-woman":
			look["top"] = _pick(P["tops_f"], rng)
			look["bottom"] = _pick(P["bot_f"], rng)
			look["b"] = _pick(P["boots"], rng)
			look["hair"] = random_hair(rng)
		"construction-worker":
			look["top"] = _pick(P["shirt"], rng)
			look["bottom"] = _pick(P["cargo"], rng)
			look["hair"] = random_hair(rng)
		"doctor":
			look["top"] = _pick(P["scrubs"], rng)
			look["hair"] = random_hair(rng)
		"runner-woman":
			look["top"] = _pick(P["tops_f"], rng)
			look["bottom"] = _pick(P["tights"], rng)
			look["b"] = _pick(P["sneaker"], rng)
			look["hair"] = random_hair(rng)
		"soldier":
			look["hair"] = random_hair(rng)
	return look

# ------------------------------------------------------------------ assets ---
static var _loaded := false
static var _scenes := {}
static var _frames := {}
static var _lens := {}
static var _rot := {}
static var _hips := {}
static var _models := {}

static func ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_frames = Anim.FRAMES
	_lens = Anim.LENGTH
	_rot = Anim.ROT
	_hips = Anim.HIPS
	_models = Anim.MODELS

static func model_info(model: String) -> Dictionary:
	ensure()
	return _models[model]

static func spawn(model: String) -> Skeleton3D:
	ensure()
	if not _scenes.has(model):
		_scenes[model] = load(_models[model]["scene"])
	return _scenes[model].instantiate()

static func set_look(node: MeshInstance3D, look: Dictionary) -> void:
	node.set_instance_shader_parameter("tint_top", look["top"])
	node.set_instance_shader_parameter("tint_bottom", look["bottom"])
	node.set_instance_shader_parameter("tint_a", look["a"])
	node.set_instance_shader_parameter("tint_b", look["b"])
	node.set_instance_shader_parameter("tint_hair", look["hair"])

# ---------------------------------------------------------------- sampling ---
static func _rot_for(model: String, clip: String) -> PackedVector4Array:
	var k := clip + ":" + model
	if _rot.has(k):
		return _rot[k]
	return _rot[clip]

## Evaluate a baked loop clip at `phase` (cycles) and write all 17 bone poses.
## Everything is posed in one pass; returns the head and limb base quaternions via `out_base`
## (optional) so callers can layer additive gestures without a second skeleton read.
static func apply_clip(skel: Skeleton3D, model: String, clip: String, phase: float, overlay: int = 0, t: float = 0.0, arg: float = 0.0) -> void:
	var n: int = _frames[clip]
	var rot: PackedVector4Array = _rot_for(model, clip)
	var x := fposmod(phase, 1.0) * n
	var i0 := int(x)
	if i0 >= n:
		i0 = 0
	var i1 := i0 + 1
	if i1 >= n:
		i1 = 0
	var f := x - float(i0)
	var a := i0
	var b := i1
	if overlay == 0:
		for k in BONE_COUNT:
			var va := rot[a]
			var vb := rot[b]
			skel.set_bone_pose_rotation(k, Quaternion(va.x, va.y, va.z, va.w).slerp(Quaternion(vb.x, vb.y, vb.z, vb.w), f))
			a += n
			b += n
		var hp: PackedVector3Array = _hips[model][clip]
		skel.set_bone_pose_position(B_HIPS, hp[i0].lerp(hp[i1], f))
		return
	# With overlay: decode base quaternions into locals reused by the gesture layers.
	var q := []
	q.resize(BONE_COUNT)
	for k in BONE_COUNT:
		var va := rot[a]
		var vb := rot[b]
		q[k] = Quaternion(va.x, va.y, va.z, va.w).slerp(Quaternion(vb.x, vb.y, vb.z, vb.w), f)
		a += n
		b += n
	# overlay 1: phone held to right ear, head tilted slightly toward it (t = sway time)
	# overlay 2: talking with hands; arg = head aim yaw in radians (toward partner)
	# overlay 3: looking around (bus stop / window shopping); arg = head pitch bias
	# overlay 4: chai vendor serving / waving with right arm
	# overlay 5: jogger cool-down stretch (hands behind head, slow side bend)
	match overlay:
		1:
			var psway := 0.025 * sin(t * 0.9)
			q[B_UARM_R] = q[B_UARM_R] * Quaternion(Vector3.RIGHT, -0.27 + psway) * Quaternion(Vector3.BACK, 0.57)
			q[B_LARM_R] = q[B_LARM_R] * Quaternion(-0.5366, 0.4505, 0.7139, 0.1403).normalized()
			q[B_HEAD] = q[B_HEAD] * Quaternion(Vector3.RIGHT, 0.10) * Quaternion(Vector3.BACK, 0.10) * Quaternion(Vector3.UP, -0.10)
		2:
			var g := 0.5 + 0.5 * sin(t * 0.55)
			var w := sin(t * 2.6)
			var w2 := sin(t * 2.1 + 1.3)
			# right hand lifts in front of the chest and beats time; left hand answers occasionally
			q[B_UARM_R] = q[B_UARM_R] * Quaternion(Vector3.RIGHT, -0.74 * g - 0.08) * Quaternion(Vector3.BACK, 0.34 * g + 0.10)
			q[B_LARM_R] = q[B_LARM_R] * Quaternion(Vector3.RIGHT, -(1.22 + 0.30 * w) * g) * Quaternion(Vector3.UP, 0.38 * g)
			q[B_UARM_L] = q[B_UARM_L] * Quaternion(Vector3.RIGHT, -0.40 * (1.0 - g * 0.6)) * Quaternion(Vector3.BACK, -0.26 * (1.0 - g * 0.5))
			q[B_LARM_L] = q[B_LARM_L] * Quaternion(Vector3.RIGHT, -(0.85 + 0.22 * w2) * (1.0 - g * 0.45)) * Quaternion(Vector3.UP, -0.32 * (1.0 - g * 0.5))
			q[B_HEAD] = q[B_HEAD] * Quaternion(Vector3.RIGHT, 0.04 + 0.06 * sin(t * 1.3)) * Quaternion(Vector3.UP, clampf(arg, -0.7, 0.7))
			q[B_NECK] = q[B_NECK] * Quaternion(Vector3.UP, clampf(arg, -0.7, 0.7) * 0.3)
		3:
			var yaw := 0.52 * sin(t * 0.33) + 0.16 * sin(t * 0.87 + 1.1)
			var pitch := arg + 0.035 * sin(t * 0.5 + 0.7)
			q[B_HEAD] = q[B_HEAD] * Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, pitch)
			q[B_NECK] = q[B_NECK] * Quaternion(Vector3.UP, yaw * 0.35)
		4:
			# vendor: right arm reaches over the counter, serving / gesturing; left hand rests at the hip
			var gat := 0.5 + 0.5 * sin(t * 0.62)
			q[B_UARM_R] = q[B_UARM_R] * Quaternion(Vector3.RIGHT, -0.62 - 0.12 * gat) * Quaternion(Vector3.BACK, 0.30)
			q[B_LARM_R] = q[B_LARM_R] * Quaternion(Vector3.RIGHT, -(0.62 + 0.22 * gat + 0.28 * sin(t * 1.9))) * Quaternion(Vector3.UP, 0.30)
			q[B_UARM_L] = q[B_UARM_L] * Quaternion(Vector3.RIGHT, -0.10) * Quaternion(Vector3.BACK, -0.34)
			q[B_LARM_L] = q[B_LARM_L] * Quaternion(Vector3.RIGHT, -0.85) * Quaternion(Vector3.BACK, -0.30)
			q[B_HEAD] = q[B_HEAD] * Quaternion(Vector3.UP, 0.32 * sin(t * 0.45)) * Quaternion(Vector3.RIGHT, 0.06)
		5:
			# jogger cool-down: arms raised overhead (triceps stretch), gentle side bend
			var sb := 0.12 * sin(t * 0.5)
			q[B_UARM_R] = q[B_UARM_R] * Quaternion(Vector3.BACK, -2.28) * Quaternion(Vector3.RIGHT, -0.12)
			q[B_LARM_R] = q[B_LARM_R] * Quaternion(Vector3.BACK, -1.38)
			q[B_UARM_L] = q[B_UARM_L] * Quaternion(Vector3.BACK, 2.28) * Quaternion(Vector3.RIGHT, -0.12)
			q[B_LARM_L] = q[B_LARM_L] * Quaternion(Vector3.BACK, 1.38)
			q[B_SPINE] = q[B_SPINE] * Quaternion(Vector3.BACK, sb)
			q[B_CHEST] = q[B_CHEST] * Quaternion(Vector3.BACK, sb * 0.6)
			q[B_HEAD] = q[B_HEAD] * Quaternion(Vector3.RIGHT, 0.08) * Quaternion(Vector3.BACK, sb * 0.5)
	for k in BONE_COUNT:
		skel.set_bone_pose_rotation(k, q[k])
	var hp2: PackedVector3Array = _hips[model][clip]
	skel.set_bone_pose_position(B_HIPS, hp2[i0].lerp(hp2[i1], f))
