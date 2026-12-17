extends Node3D
## Street crowd for every block frontage.
## Mixes rigged Vinish.Dev citizens (CC BY 4.0: skeletal Walk / Idle / Run clips sampled from
## scripts/citizens_anim.gd, procedural phone / talk / browse / vendor gestures, per-instance
## garment tints) with CC0 Mint GLB people animated by shaders/walk.gdshader (procedural gait,
## idle sway, talking gestures, hue-recoloured saris / shirts).
##
## Public contract (streets.gd, main.gd, traffic_test.gd):
##   populate(frame: Transform3D, park: bool)   frame origin at block edge, +X into block, +Z along traffic
##   advance(delta: float, focus: Vector3)
##   blocks: Array of [block: Node3D, entries: Array]; entries[0][0] is a walking Node3D.
##   nearby: visible subset of blocks (within 104 m of focus); empty for far focus.

const Lib = preload("res://scripts/citizens_lib.gd")
const Models = preload("res://scripts/models.gd")
const Props = preload("res://scripts/citizens_props.gd")

const WALK_Y := 0.205
const NEAR_R2 := 10816.0          # 104 m block culling radius^2 (contract)
const VIEW_END := 60.0            # character visibility_range_end
const UPDATE_R2 := 72.0 * 72.0    # skeletal / shader animation radius around focus
const RECALC_R2 := 36.0           # focus must move > 6 m before nearby is rebuilt

const K_RIG_WALK := 0
const K_MINT_WALK := 1
const K_RIG_IDLE := 2
const K_MINT_IDLE := 3

# ------------------------------------------------------------------- pools ---
const WALK_RIG_POOL := [["casual-man", 24], ["casual-woman", 21], ["business-man", 13], ["business-woman", 13], ["construction-worker", 9], ["doctor", 7], ["runner-woman", 10], ["soldier", 3]]
const SHOP_RIG_POOL := [["casual-woman", 25], ["business-woman", 16], ["casual-man", 19], ["business-man", 13], ["doctor", 12], ["runner-woman", 8], ["construction-worker", 5], ["soldier", 2]]
const TALK_RIG_POOL := [["casual-man", 24], ["casual-woman", 22], ["business-man", 14], ["business-woman", 14], ["doctor", 10], ["runner-woman", 8], ["construction-worker", 5], ["soldier", 3]]
const PHONE_RIG_POOL := [["casual-man", 22], ["casual-woman", 25], ["business-man", 17], ["business-woman", 18], ["runner-woman", 10], ["doctor", 8]]
const WAIT_RIG_POOL := [["casual-man", 22], ["casual-woman", 22], ["business-man", 16], ["business-woman", 16], ["construction-worker", 10], ["doctor", 8], ["runner-woman", 6]]
const PARK_RIG_POOL := [["casual-man", 20], ["casual-woman", 22], ["business-man", 10], ["business-woman", 12], ["doctor", 8], ["runner-woman", 22], ["construction-worker", 6]]

const WALK_MINT_POOL := [["woman-in-traditional-sari", 22], ["indian-old-woman-in-sari", 13], ["man-in-casual-clothes", 16], ["young-man-in-white-t-shirt", 13], ["woman-in-casual-clothes", 14], ["middle-aged-man", 12], ["woman-with-shopping-bags", 10]]
const SHOP_MINT_POOL := [["woman-in-traditional-sari", 20], ["indian-old-woman-in-sari", 12], ["woman-with-shopping-bags", 22], ["woman-in-casual-clothes", 14], ["middle-aged-man", 12], ["man-in-casual-clothes", 10], ["young-man-in-white-t-shirt", 10]]
const TALK_MINT_POOL := [["man-in-casual-clothes", 22], ["young-man-in-white-t-shirt", 18], ["woman-in-casual-clothes", 20], ["middle-aged-man", 18], ["woman-with-shopping-bags", 10], ["woman-in-traditional-sari", 12]]
const WAIT_MINT_POOL := [["man-in-casual-clothes", 20], ["middle-aged-man", 18], ["woman-in-traditional-sari", 18], ["indian-old-woman-in-sari", 12], ["woman-with-shopping-bags", 16], ["woman-in-casual-clothes", 16]]

const MINT_HEIGHT := {
	"indian-old-woman-in-sari": [1.46, 1.56], "woman-in-traditional-sari": [1.53, 1.64],
	"man-in-casual-clothes": [1.63, 1.79], "young-man-in-white-t-shirt": [1.62, 1.77],
	"woman-in-casual-clothes": [1.53, 1.65], "middle-aged-man": [1.64, 1.80],
	"woman-with-shopping-bags": [1.56, 1.66],
}
const MINT_WALK := {
	"indian-old-woman-in-sari": {"stride": 0.58, "vmin": 0.86, "vmax": 1.02},
	"woman-in-traditional-sari": {"stride": 0.63, "vmin": 0.95, "vmax": 1.14},
	"man-in-casual-clothes": {"stride": 0.92, "vmin": 1.10, "vmax": 1.36},
	"young-man-in-white-t-shirt": {"stride": 0.96, "vmin": 1.14, "vmax": 1.40},
	"woman-in-casual-clothes": {"stride": 0.82, "vmin": 1.04, "vmax": 1.28},
	"middle-aged-man": {"stride": 0.88, "vmin": 1.04, "vmax": 1.30},
	"woman-with-shopping-bags": {"stride": 0.68, "vmin": 0.96, "vmax": 1.14},
}
# Hue-window recolours for the static Mint models: [hue centre, half width, hue shift, amount]
const MINT_RECOLOR := {
	"woman-in-traditional-sari": [[0.985, 0.045, 0.50], [0.985, 0.045, 0.36], [0.985, 0.045, 0.14], [0.985, 0.045, 0.78], [0.985, 0.045, 0.43]],
	"man-in-casual-clothes": [[0.39, 0.075, 0.69], [0.39, 0.075, 0.59], [0.39, 0.075, 0.39], [0.39, 0.075, -0.35], [0.39, 0.075, 0.56]],
	"middle-aged-man": [[0.10, 0.042, 0.46], [0.10, 0.042, 0.23], [0.10, 0.042, 0.38]],
	"woman-with-shopping-bags": [[0.60, 0.04, -0.14], [0.60, 0.04, 0.18], [0.60, 0.04, 0.30], [0.60, 0.04, -0.26]],
}
# Saturation gates for the hue recolour (protect skin where garment hue is closer to skin tone)
const MINT_GATE := {
	"middle-aged-man": Vector2(0.24, 0.42),
}
const FEMALE_RIG := ["business-woman", "casual-woman", "doctor", "runner-woman"]

# ---------------------------------------------------------------- actor -----
class Actor:
	var kind := 0
	var frame := Transform3D.IDENTITY
	var sb := Basis.IDENTITY        # model scale basis (rigged) or fit basis (mint)
	var lo := Vector3.ZERO          # local origin offset (mint fit origin)
	var model := ""
	var clip := "walk"
	var mi: MeshInstance3D
	var mesh_node: Node3D
	# capsule loop path (walkers)
	var xa := 7.0
	var cx := 7.3
	var r := 0.3
	var za := -28.0
	var zb := 28.0
	var lseg := 56.0
	var t1 := 0.0
	var t2 := 0.0
	var loop := 112.0
	var speed := 1.2
	var offset := 0.0
	var stride := 1.6
	var phase_k := 5.0
	var base_phase := 0.0
	var y := 0.205
	# idle actors
	var rate := 0.25
	var overlay := 0
	var ov_t := 0.0
	var ov_arg := 0.0
	var wp := Vector3.ZERO
	var parity := 0               # stagger slot for distance-based update decimation

var blocks := []
var nearby := []
var elapsed := 0.0
var previous := Vector3.INF
var _mint := []                  # static CC0 models: {mesh, mat, aabb, id}
var _tick := 0
var _used := {}                  # per-frontage model usage counts (anti-clone)
var _taken := []                 # per-frontage [x, z, radius] footprints to avoid overlapping standers
# Mirror of streets.gd's _frontage_furniture RNG so the crowd knows where the street's own
# lamps / trees / bins / bus shelters / food carts / dumpsters sit on each frontage.
var _street_rng := RandomNumberGenerator.new()
var _street_next := 0
var _street_furn := {}


func _mirror_step(idx: int) -> Dictionary:
	if _street_next == 0 or idx < _street_next:
		_street_rng.seed = 8734
		_street_next = 0
		_street_furn.clear()
	while _street_next <= idx:
		var k := _street_next
		var bi := k / 24
		var bj := (k / 4) % 6
		var side := k % 4
		# park blocks (bi*6+bj): (2,3)=15, (3,2)=20, (0,5)=5, (5,0)=30
		_street_furn[k] = _mirror_furniture(bi, bj, side, (k / 4) in [15, 20, 5, 30])
		_street_next += 1
	return _street_furn[idx]


func _mirror_furniture(bi: int, bj: int, side: int, park: bool) -> Dictionary:
	var r := _street_rng
	var out := {"trees": [], "has_cart": false, "cart": 0.0, "has_bus": false, "bus": 0.0,
		"has_board": false, "board": 0.0, "has_bin": false, "bin": 0.0, "has_dumpster": false, "dumpster": 0.0,
		"has_bollards": false, "has_hydrant": (bi + bj + side) % 5 == 0}
	if not park:
		# five utility poles (pz = -28, -14, 0, 14, 28); each may roll for a transformer box
		for _p in 5:
			r.randf()
		for tz in [-22.5, -8.0, 6.5, 20.5]:
			if r.randf() < 0.72:
				out["trees"].append(tz)
				r.randf_range(0.82, 1.12)
		if r.randf() < 0.16:
			r.randi()
			out["has_board"] = true
			out["board"] = -17.5 + r.randf_range(-2.0, 2.0)
		if (bi * 7 + bj * 3 + side) % 11 == 0:
			out["has_bus"] = true
			out["bus"] = 17.0 if side % 2 == 0 else -17.0
		if r.randf() < 0.14:
			out["has_cart"] = true
			out["cart"] = r.randf_range(-20.0, -4.0)
			r.randf_range(-0.4, 0.4)
		if r.randf() < 0.22:
			r.randf_range(-26.0, 26.0)
			var cnt := r.randi_range(2, 4)
			for _k in cnt:
				r.randf_range(-0.15, 0.15)
		if r.randf() < 0.3:
			r.randf()
			out["has_bin"] = true
			out["bin"] = r.randf_range(-24.0, 24.0)
	if r.randf() < 0.18:
		out["has_bollards"] = true
	if r.randf() < 0.3:
		out["has_dumpster"] = true
		out["dumpster"] = r.randf_range(-26.0, 26.0)
	return out


func _init() -> void:
	Lib.ensure()
	for id in Lib.STATIC:
		var mesh: Mesh = Models.mesh(id)
		var bounds := mesh.get_aabb()
		var src: StandardMaterial3D = mesh.surface_get_material(0)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/walk.gdshader")
		mat.set_shader_parameter("clothes", src.albedo_texture)
		if src.normal_texture:
			mat.set_shader_parameter("normal_map", src.normal_texture)
			mat.set_shader_parameter("use_normal", 1.0)
		else:
			mat.set_shader_parameter("use_normal", 0.0)
		mat.set_shader_parameter("origin", bounds.get_center() - Vector3.UP * bounds.size.y * 0.5)
		mat.set_shader_parameter("height", bounds.size.y)
		_mint.append({"id": id, "mesh": mesh, "mat": mat, "aabb": bounds})


# ------------------------------------------------------------- populate -----
func populate(frame: Transform3D, park: bool) -> void:
	var block := Node3D.new()
	block.transform = frame
	block.visible = false
	add_child(block)
	var idx := blocks.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9176 + idx * 7919
	_used.clear()
	_taken.clear()
	# ---- where does streets.gd put its own street furniture on this frontage?
	var furn := _mirror_step(idx)
	# footprints that standers must keep clear of (mirrors streets.gd _frontage_furniture)
	for tz in furn["trees"]:
		_taken.append([8.42, tz, 1.05])
	for lz in [-25.0, 0.5, 25.0]:
		_taken.append([6.62, lz, 0.5])
	if furn["has_hydrant"]:
		_taken.append([6.5, 11.0, 0.45])
	if furn["has_board"]:
		_taken.append([6.45, furn["board"], 1.0])
	if furn["has_bin"]:
		_taken.append([6.75, furn["bin"], 0.55])
	if furn["has_dumpster"]:
		_taken.append([8.35, furn["dumpster"], 0.95])
	if furn["has_bollards"]:
		for bz in [-3.0, 0.0, 3.0]:
			_taken.append([6.45, bz, 0.45])
	if furn["has_bus"]:
		_taken.append([7.15, furn["bus"], 1.75])
	if furn["has_cart"]:
		_taken.append([7.65, furn["cart"], 1.85])
	if park:
		_taken.append([7.6, -4.2, 1.35])
		_taken.append([7.6, 4.2, 1.35])
	# ---- walker loop range: turn around before the block's furniture (bus shelter, food cart, park benches)
	var zlo := -29.3
	var zhi := 29.3
	if park:
		zlo = 6.0
	else:
		if furn["has_bus"]:
			if furn["bus"] > 0.0:
				zhi = 14.7
			else:
				zlo = -14.7
		if furn["has_cart"]:
			zlo = maxf(zlo, furn["cart"] + 2.0)
			if zhi - zlo < 14.0:
				zhi = minf(29.3, zlo + 14.0)
	var entries := []
	# ---- walkers first (traffic_test reads a moving walker from nearby[i][1][0][0])
	var n_walk := rng.randi_range(2, 3) if park else rng.randi_range(4, 6)
	var wdesc := []
	var jogger_done := false
	for i in n_walk:
		var roll := rng.randf()
		if park and not jogger_done and (i == 0 or roll < 0.6):
			wdesc.append(_desc_jogger(rng, zlo, zhi))
			jogger_done = true
		elif roll < (0.5 if park else 0.64):
			wdesc.append(_desc_rig_walker(rng, park, zlo, zhi))
		else:
			wdesc.append(_desc_mint_walker(rng, park, zlo, zhi))
	wdesc.sort_custom(func(a, b): return a["speed"] > b["speed"])
	var nw := wdesc.size()
	for i in nw:
		var d: Dictionary = wdesc[i]
		# fastest walker starts furthest ahead so same-lane gaps widen instead of overtaking
		var jitter := rng.randf_range(0.12, 0.88)
		d["offset"] = d["loop"] * (float(nw - 1 - i) + jitter) / nw
		if d["rig"]:
			_spawn_rig_walker(block, entries, frame, d)
		else:
			_spawn_mint_walker(block, entries, frame, rng, d)
	# ---- standing roles
	if not park:
		var spots := [-14.6, 0.3, 14.7]
		var group_z: float = spots[rng.randi() % 3] + rng.randf_range(-1.2, 1.2)
		_spawn_group(block, entries, frame, rng, group_z)
		# chai cart + vendor + customers (reserve the patch before other standers are placed)
		if furn["has_cart"]:
			# street already has a food cart here: run our vendor + customers around it
			_spawn_vendor(block, entries, frame, rng, furn["cart"], true)
		elif rng.randf() < 0.36:
			var cz := 14.5 if group_z < 5.0 else -14.4
			_taken.append([8.40, cz, 1.55])
			Props.chai_cart(block, Vector3(8.40, 0.2, cz))
			_spawn_vendor(block, entries, frame, rng, cz, false)
		# window shoppers in front of 2-3 shops
		var zs := [-21.0, -7.0, 7.0, 21.0]
		for i in range(3, 0, -1):
			var j := rng.randi() % (i + 1)
			var tmp = zs[i]
			zs[i] = zs[j]
			zs[j] = tmp
		var n_shop := 3 if rng.randf() < 0.45 else 2
		for k in n_shop:
			_spawn_shoppers(block, entries, frame, rng, zs[k] + rng.randf_range(-1.5, 1.5))
		# phone person on the pavement
		_spawn_phone(block, entries, frame, rng, true, 999.0)
		if rng.randf() < 0.35:
			_spawn_phone(block, entries, frame, rng, false, 999.0)
		# kerb / bus stop waiters
		if furn["has_bus"]:
			_spawn_waiters(block, entries, frame, rng, 2, furn["bus"])
		elif rng.randf() < 0.5:
			_spawn_waiters(block, entries, frame, rng, rng.randi_range(1, 2), 999.0)
	else:
		var pz: float
		var pr := rng.randf()
		if pr < 0.32:
			pz = rng.randf_range(-2.4, 2.4)
		elif pr < 0.66:
			pz = rng.randf_range(6.6, 23.0)
		else:
			pz = rng.randf_range(-23.0, -6.6)
		var roll2 := rng.randf()
		if roll2 < 0.42:
			_spawn_group(block, entries, frame, rng, pz, 2 if rng.randf() < 0.65 else 3)
		elif roll2 < 0.76:
			_spawn_phone(block, entries, frame, rng, true, pz)
			_spawn_phone(block, entries, frame, rng, true, pz + rng.randf_range(0.7, 1.2) * (1.0 if rng.randf() < 0.5 else -1.0))
		else:
			_spawn_stretcher(block, entries, frame, rng, pz)
		if rng.randf() < 0.55:
			_spawn_browser(block, entries, frame, rng, Vector3(rng.randf_range(8.22, 8.42), WALK_Y, pz + rng.randf_range(4.0, 9.0) * (1.0 if rng.randf() < 0.5 else -1.0)), PI * 0.5 + rng.randf_range(-0.5, 0.5), true)
	for e in entries:
		e[1].parity = rng.randi() % 6
	blocks.append([block, entries])
	# place every actor at the current clock (blocks stay hidden until advance() brings them near)
	_update_entries(entries, Vector3.ZERO, INF, -1)


# ---------------------------------------------------------------- advance ---
func advance(delta: float, focus: Vector3) -> void:
	elapsed += delta
	if previous.distance_squared_to(focus) > RECALC_R2:
		previous = focus
		nearby.clear()
		for pair in blocks:
			var block: Node3D = pair[0]
			block.visible = block.position.distance_squared_to(focus) < NEAR_R2
			if block.visible:
				nearby.append(pair)
	if delta <= 0.0:
		return
	_tick += 1
	for pair in nearby:
		_update_entries(pair[1], focus, UPDATE_R2, _tick)


func _update_entries(entries: Array, focus: Vector3, max_r2: float = UPDATE_R2, tick: int = 0) -> void:
	var fx := focus.x
	var fz := focus.z
	var el := elapsed
	for e in entries:
		var a: Actor = e[1]
		var kind := a.kind
		if kind < 2:
			var sd := fposmod(el * a.speed + a.offset, a.loop)
			var x: float
			var z: float
			var yaw: float
			var lseg := a.lseg
			if sd < lseg:
				x = a.xa
				z = a.za + sd
				yaw = 0.0
			elif sd < a.t1:
				var th := (sd - lseg) / a.r
				x = a.cx - a.r * cos(th)
				z = a.zb + a.r * sin(th)
				yaw = th
			elif sd < a.t2:
				x = a.xa + 2.0 * a.r
				z = a.zb - (sd - a.t1)
				yaw = PI
			else:
				var th2 := (sd - a.t2) / a.r
				x = a.cx + a.r * cos(th2)
				z = a.za - a.r * sin(th2)
				yaw = PI + th2
			# Walkers always advance along their loop (cheap, keeps the public contract that any
			# nearby walking node moves); skeletal / shader animation is only evaluated near focus.
			var rb := Basis(Vector3.UP, yaw)
			var node: Node3D = e[0]
			if kind == K_RIG_WALK:
				node.transform = Transform3D(rb * a.sb, Vector3(x, a.y, z))
			else:
				node.transform = Transform3D(rb * a.sb, Vector3(x, a.y, z) + rb * a.lo)
			if tick < 0:  # initial placement: pose everyone, no decimation
				if kind == K_RIG_WALK:
					Lib.apply_clip(node, a.model, a.clip, sd / a.stride)
				else:
					a.mi.set_instance_shader_parameter("phase", sd * a.phase_k + a.base_phase)
				continue
			var wp: Vector3 = a.frame * Vector3(x, 0.0, z)
			var dx := wp.x - fx
			var dz := wp.z - fz
			var d2 := dx * dx + dz * dz
			if d2 > max_r2:
				continue
			# near actors animate every frame; distant ones are decimated (30 / 20 Hz) and staggered
			if kind == K_RIG_WALK:
				if d2 > 900.0 and (tick + a.parity) % (2 if d2 < 2500.0 else 3) != 0:
					continue
				Lib.apply_clip(node, a.model, a.clip, sd / a.stride)
			else:
				if d2 > 1600.0 and ((tick + a.parity) & 1) != 0:
					continue
				a.mi.set_instance_shader_parameter("phase", sd * a.phase_k + a.base_phase)
		else:
			var dx2 := a.wp.x - fx
			var dz2 := a.wp.z - fz
			var d2i := dx2 * dx2 + dz2 * dz2
			if d2i > max_r2:
				continue
			if kind == K_RIG_IDLE:
				if tick >= 0 and (tick + a.parity) % 3 != 0:
					continue
				Lib.apply_clip(e[0], a.model, "idle", el * a.rate + a.base_phase, a.overlay, el + a.ov_t, a.ov_arg)
			else:
				if tick >= 0 and ((tick + a.parity) & 1) != 0:
					continue
				a.mi.set_instance_shader_parameter("phase", el * a.rate + a.base_phase)


# ---------------------------------------------------------------- builders --
## Weighted pick that prefers models not yet used on this frontage (avoids clone clusters).
func _pick(pool: Array, rng: RandomNumberGenerator, spread: bool = true) -> String:
	var chosen := ""
	if spread and pool.size() > 1 and rng.randf() < 0.8:
		var min_use := 999
		for p in pool:
			min_use = mini(min_use, _used.get(p[0], 0))
		var cand := []
		for p in pool:
			if _used.get(p[0], 0) <= min_use:
				cand.append(p)
		chosen = _pick_weighted(cand, rng)
	else:
		chosen = _pick_weighted(pool, rng)
	_used[chosen] = _used.get(chosen, 0) + 1
	return chosen

func _pick_weighted(pool: Array, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for p in pool:
		total += p[1]
	var r := rng.randf() * total
	for p in pool:
		r -= p[1]
		if r <= 0.0:
			return p[0]
	return pool[pool.size() - 1][0]

func _lane(rng: RandomNumberGenerator, wide: bool, zlo: float = -29.3, zhi: float = 29.3) -> Dictionary:
	var xa := rng.randf_range(7.03, 7.13)
	var r := rng.randf_range(0.28, 0.335) if wide else rng.randf_range(0.31, 0.365)
	var zmin := zlo + rng.randf_range(0.0, 1.2)
	var zmax := zhi - rng.randf_range(0.0, 1.2)
	var za := zmin + r
	var zb := zmax - r
	return {"xa": xa, "r": r, "za": za, "zb": zb, "loop": 2.0 * (zb - za) + TAU * r}

func _rig_scale(model: String, rng: RandomNumberGenerator) -> float:
	var mh: float = Lib.model_info(model)["height"]
	var target := rng.randf_range(1.54, 1.71) if model in FEMALE_RIG else rng.randf_range(1.63, 1.85)
	return clampf(target / mh, 0.9, 1.06)

func _desc_rig_walker(rng: RandomNumberGenerator, park: bool, zlo: float, zhi: float) -> Dictionary:
	var model := _pick(PARK_RIG_POOL if park and rng.randf() < 0.3 else WALK_RIG_POOL, rng)
	var s := _rig_scale(model, rng)
	var info: Dictionary = Lib.model_info(model)
	var vmin := 1.16
	var vmax := 1.48
	if model in ["business-woman", "casual-woman"]:
		vmin = 1.10
		vmax = 1.38
	elif model == "construction-worker":
		vmin = 1.08
		vmax = 1.32
	var d := _lane(rng, false, zlo, zhi)
	d["rig"] = true
	d["model"] = model
	d["s"] = s
	d["speed"] = rng.randf_range(vmin, vmax)
	d["clip"] = "walk"
	d["look"] = Lib.random_look(model, rng)
	d["stride"] = info["stride_walk"] * s * 0.9
	return d

func _desc_jogger(rng: RandomNumberGenerator, zlo: float, zhi: float) -> Dictionary:
	var model := "runner-woman"
	var s := _rig_scale(model, rng)
	var info: Dictionary = Lib.model_info(model)
	var d := _lane(rng, false, zlo, zhi)
	d["rig"] = true
	d["model"] = model
	d["s"] = s
	d["speed"] = rng.randf_range(2.65, 3.15)
	d["clip"] = "run"
	d["look"] = Lib.random_look(model, rng)
	d["stride"] = info["stride_run"] * s * 0.92
	return d

func _desc_mint_walker(rng: RandomNumberGenerator, park: bool, zlo: float, zhi: float) -> Dictionary:
	var id := _pick(WALK_MINT_POOL, rng)
	var cfg: Dictionary = MINT_WALK[id]
	var stride: float = cfg["stride"] * rng.randf_range(0.94, 1.03)
	var d := _lane(rng, true, zlo, zhi)
	d["rig"] = false
	d["idx"] = Lib.STATIC.find(id)
	d["model"] = id
	d["speed"] = rng.randf_range(cfg["vmin"], cfg["vmax"])
	d["stride"] = stride
	d["phase_k"] = TAU / (1.28 * stride + 0.28)
	d["base_phase"] = rng.randf_range(0.0, TAU)
	var rc := _mint_recolor(id, rng)
	d["rc1"] = rc[0]
	d["rc2"] = rc[1]
	return d

func _mint_recolor(id: String, rng: RandomNumberGenerator) -> Array:
	var rc1 := Vector4.ZERO
	if MINT_RECOLOR.has(id):
		var opts: Array = MINT_RECOLOR[id]
		if rng.randf() < 0.62:
			var o: Array = opts[rng.randi() % opts.size()]
			rc1 = Vector4(o[0], o[1], o[2] + rng.randf_range(-0.025, 0.025), 1.0)
	return [rc1, Vector4.ZERO]

func _loop_fields(a: Actor, d: Dictionary) -> void:
	a.xa = d["xa"]
	a.r = d["r"]
	a.cx = a.xa + a.r
	a.za = d["za"]
	a.zb = d["zb"]
	a.lseg = a.zb - a.za
	a.t1 = a.lseg + PI * a.r
	a.t2 = 2.0 * a.lseg + PI * a.r
	a.loop = d["loop"]
	a.speed = d["speed"]
	a.offset = d["offset"]

func _spawn_rig_walker(block: Node3D, entries: Array, frame: Transform3D, d: Dictionary) -> void:
	var model: String = d["model"]
	var skel: Skeleton3D = Lib.spawn(model)
	var mi: MeshInstance3D = skel.get_node("Body")
	mi.visibility_range_end = VIEW_END
	Lib.set_look(mi, d["look"])
	var a := Actor.new()
	a.kind = K_RIG_WALK
	a.frame = frame
	a.model = model
	a.clip = d["clip"]
	var s: float = d["s"]
	a.sb = Basis.from_scale(Vector3(s, s, s))
	a.stride = d["stride"]
	a.y = WALK_Y
	_loop_fields(a, d)
	block.add_child(skel)
	entries.append([skel, a])

func _spawn_mint_walker(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, d: Dictionary) -> void:
	var info: Dictionary = _mint[d["idx"]]
	var node := MeshInstance3D.new()
	node.mesh = info["mesh"]
	node.material_override = info["mat"]
	node.visibility_range_end = VIEW_END
	var hr: Array = MINT_HEIGHT[info["id"]]
	var target := rng.randf_range(hr[0], hr[1])
	var fit: Transform3D = Models.fit(info["mesh"], info["aabb"].size * (target / info["aabb"].size.y))
	node.set_instance_shader_parameter("stride", d["stride"])
	node.set_instance_shader_parameter("mode", 0.0)
	node.set_instance_shader_parameter("recolor", d["rc1"])
	node.set_instance_shader_parameter("recolor2", d["rc2"])
	node.set_instance_shader_parameter("recolor_gate", MINT_GATE.get(info["id"], Vector2(0.14, 0.30)))
	var a := Actor.new()
	a.kind = K_MINT_WALK
	a.frame = frame
	a.mi = node
	a.sb = fit.basis
	a.lo = fit.origin
	a.phase_k = d["phase_k"]
	a.base_phase = d["base_phase"]
	a.y = WALK_Y
	_loop_fields(a, d)
	block.add_child(node)
	entries.append([node, a])

## Claim a footprint for a standing actor, nudging along Z if it would overlap an earlier one.
func _claim_pos(pos: Vector3, radius: float = 0.46) -> Vector3:
	var x := pos.x
	var z := _avoid_tree(pos.z, x)
	for attempt in 5:
		var free := true
		for t in _taken:
			if Vector2(t[0] - x, t[1] - z).length() < maxf(radius, t[2]):
				free = false
				break
		if free:
			break
		var dir := 1.0 if attempt % 2 == 0 else -1.0
		z = _avoid_tree(z + dir * 0.62 * (1 + attempt / 2), x)
	_taken.append([x, z, radius])
	return Vector3(x, pos.y, z)

func _avoid_tree(z: float, _x: float = 8.3) -> float:
	return clampf(z, -26.0, 26.0)

func _spawn_rig_idle(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, model: String, pos: Vector3, yaw: float, overlay: int, ov_arg: float, look_override: Dictionary = {}, claim: bool = true) -> void:
	if claim:
		pos = _claim_pos(pos)
	var skel: Skeleton3D = Lib.spawn(model)
	var mi: MeshInstance3D = skel.get_node("Body")
	mi.visibility_range_end = VIEW_END
	var look: Dictionary = look_override if not look_override.is_empty() else Lib.random_look(model, rng)
	Lib.set_look(mi, look)
	var s := _rig_scale(model, rng)
	skel.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(s, s, s)), pos)
	var a := Actor.new()
	a.kind = K_RIG_IDLE
	a.frame = frame
	a.model = model
	a.wp = frame * pos
	a.rate = rng.randf_range(0.21, 0.275)
	a.base_phase = rng.randf_range(0.0, 1.0)
	a.overlay = overlay
	a.ov_t = rng.randf_range(0.0, 24.0)
	a.ov_arg = ov_arg
	block.add_child(skel)
	entries.append([skel, a])

func _spawn_mint_idle(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, id: String, pos: Vector3, yaw: float, mode: int, claim: bool = true) -> void:
	if claim:
		pos = _claim_pos(pos)
	var idx := Lib.STATIC.find(id)
	var info: Dictionary = _mint[idx]
	var hr: Array = MINT_HEIGHT[id]
	var target := rng.randf_range(hr[0], hr[1])
	var fit: Transform3D = Models.fit(info["mesh"], info["aabb"].size * (target / info["aabb"].size.y))
	var node := MeshInstance3D.new()
	node.mesh = info["mesh"]
	node.material_override = info["mat"]
	node.visibility_range_end = VIEW_END
	var rb := Basis(Vector3.UP, yaw)
	node.transform = Transform3D(rb * fit.basis, pos + rb * fit.origin)
	var rc := _mint_recolor(id, rng)
	node.set_instance_shader_parameter("stride", 1.0)
	node.set_instance_shader_parameter("mode", float(mode))
	node.set_instance_shader_parameter("recolor", rc[0])
	node.set_instance_shader_parameter("recolor2", rc[1])
	node.set_instance_shader_parameter("recolor_gate", MINT_GATE.get(id, Vector2(0.14, 0.30)))
	node.set_instance_shader_parameter("phase", rng.randf_range(0.0, TAU))
	var a := Actor.new()
	a.kind = K_MINT_IDLE
	a.frame = frame
	a.mi = node
	a.wp = frame * pos
	a.rate = rng.randf_range(0.82, 1.14)
	a.base_phase = rng.randf_range(0.0, TAU)
	block.add_child(node)
	entries.append([node, a])

func _spawn_any_idle(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, pos: Vector3, yaw: float, rig_chance: float, rig_pool: Array, mint_pool: Array, overlay: int, ov_arg: float, mint_mode: int = 1, claim: bool = true) -> void:
	if rng.randf() < rig_chance or mint_pool.is_empty():
		var model := _pick(rig_pool, rng)
		_spawn_rig_idle(block, entries, frame, rng, model, pos, yaw, overlay, ov_arg, {}, claim)
	else:
		var id := _pick(mint_pool, rng)
		_spawn_mint_idle(block, entries, frame, rng, id, pos, yaw, mint_mode, claim)

func _spawn_browser(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, pos: Vector3, yaw: float, park: bool = false) -> void:
	if rng.randf() < 0.56:
		var id := _pick(SHOP_MINT_POOL, rng)
		_spawn_mint_idle(block, entries, frame, rng, id, pos, yaw, 1)
	else:
		var model := _pick(SHOP_RIG_POOL, rng)
		var pitch := -0.12 if not park else -0.05
		_spawn_rig_idle(block, entries, frame, rng, model, pos, yaw, 3, pitch + rng.randf_range(-0.05, 0.05))

func _spawn_shoppers(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, z: float) -> void:
	if rng.randf() < 0.42:
		var z1 := _avoid_tree(z - rng.randf_range(0.28, 0.42))
		var z2 := _avoid_tree(z + rng.randf_range(0.28, 0.42))
		var p1 := Vector3(rng.randf_range(8.20, 8.31), WALK_Y, z1)
		var p2 := Vector3(rng.randf_range(8.30, 8.42), WALK_Y, z2)
		_spawn_browser(block, entries, frame, rng, p1, PI * 0.5 + rng.randf_range(-0.4, 0.4))
		_spawn_browser(block, entries, frame, rng, p2, atan2(p1.x - p2.x, p1.z - p2.z) + rng.randf_range(-0.25, 0.25))
	else:
		var p := Vector3(rng.randf_range(8.20, 8.42), WALK_Y, _avoid_tree(z))
		_spawn_browser(block, entries, frame, rng, p, PI * 0.5 + rng.randf_range(-0.55, 0.55))

func _spawn_group(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, zc: float, count: int = 0) -> void:
	var n := count if count > 0 else rng.randi_range(2, 3)
	var cx := rng.randf_range(8.26, 8.35)
	var base_ang := rng.randf_range(0.0, TAU)
	for i in n:
		var ang := base_ang + TAU * i / n + rng.randf_range(-0.3, 0.3)
		var rad := 0.36 + rng.randf_range(0.0, 0.08)
		var px := clampf(cx + cos(ang) * rad, 8.14, 8.46)
		var pz := _avoid_tree(zc + sin(ang) * rad, px)
		var yaw := atan2(cx - px, zc - pz) + rng.randf_range(-0.12, 0.12)
		if rng.randf() < 0.72:
			var model := _pick(TALK_RIG_POOL, rng)
			_spawn_rig_idle(block, entries, frame, rng, model, Vector3(px, WALK_Y, pz), yaw, 2, rng.randf_range(-0.25, 0.25))
		else:
			var id := _pick(TALK_MINT_POOL, rng)
			_spawn_mint_idle(block, entries, frame, rng, id, Vector3(px, WALK_Y, pz), yaw, 2)

func _spawn_phone(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, shop_side: bool, z_override: float) -> void:
	var pos: Vector3
	var yaw: float
	if shop_side and (z_override < 500.0 or rng.randf() < 0.62):
		var zz := _avoid_tree(z_override if z_override < 500.0 else rng.randf_range(-24.0, 24.0))
		pos = Vector3(rng.randf_range(8.18, 8.42), WALK_Y, zz)
		yaw = rng.randf_range(-1.2, 1.2) + (PI if rng.randf() < 0.5 else 0.0)
	else:
		var zk := rng.randf_range(-22.0, 22.0)
		if absf(zk) < 1.1:
			zk += 1.8
		if absf(zk - 23.0) < 1.5:
			zk -= 2.6
		pos = Vector3(rng.randf_range(6.58, 6.74), WALK_Y, zk)
		yaw = rng.randf_range(-0.8, 0.8) + (PI if rng.randf() < 0.5 else 0.0)
	var model := _pick(PHONE_RIG_POOL, rng)
	_spawn_rig_idle(block, entries, frame, rng, model, pos, yaw, 1, 0.0)

func _spawn_waiters(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, n: int, bus_z: float = 999.0) -> void:
	var used := []
	for i in n:
		var band: float
		if bus_z < 500.0:
			# waiting beside the bus shelter (shelter spans bus_z +/- 1.1)
			band = bus_z + (-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(1.7, 2.3)
		else:
			band = rng.randf_range(-26.0, -6.0) if rng.randf() < 0.5 else rng.randf_range(6.0, 26.0)
			for u in used:
				if absf(u - band) < 0.6:
					band += 0.7
		used.append(band)
		var pos := Vector3(rng.randf_range(6.56, 6.74), WALK_Y, band)
		var yaw := PI + rng.randf_range(-0.35, 0.35)
		if rng.randf() < 0.35:
			yaw = -PI * 0.5 + rng.randf_range(-0.3, 0.3)
		_spawn_any_idle(block, entries, frame, rng, pos, yaw, 0.45, WAIT_RIG_POOL, WAIT_MINT_POOL, 3, 0.0, 1)

func _spawn_vendor(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, cz: float, street_cart: bool) -> void:
	var look := Lib.random_look("casual-man", rng)
	look["top"] = Lib._t("ece3cf")
	look["bottom"] = Lib._t("e0d0aa" if rng.randf() < 0.5 else "d6c296")
	# reserved patch from populate(); these stand inside it without claiming
	if street_cart:
		# streets.gd food cart sits at local (7.75, cz), facing sideways
		_spawn_rig_idle(block, entries, frame, rng, "casual-man", Vector3(7.24, WALK_Y, cz + 1.14), 2.72, 4, 0.0, look, false)
		_spawn_any_idle(block, entries, frame, rng, Vector3(7.16, WALK_Y, cz - 1.14), 0.46 + rng.randf_range(-0.15, 0.15), 0.55, TALK_RIG_POOL, TALK_MINT_POOL, 3, 0.02, 1, false)
		if rng.randf() < 0.5:
			_spawn_any_idle(block, entries, frame, rng, Vector3(7.96, WALK_Y, cz - 1.36), -0.16, 0.5, TALK_RIG_POOL, TALK_MINT_POOL, 3, 0.03, 1, false)
	else:
		_spawn_rig_idle(block, entries, frame, rng, "casual-man", Vector3(8.22, WALK_Y, cz + 0.84), PI + 0.38, 4, 0.0, look, false)
		_spawn_any_idle(block, entries, frame, rng, Vector3(8.14, WALK_Y, cz - 0.72 - rng.randf_range(0.0, 0.08)), 0.42 + rng.randf_range(-0.18, 0.18), 0.55, TALK_RIG_POOL, TALK_MINT_POOL, 3, 0.02, 1, false)
		if rng.randf() < 0.45:
			_spawn_any_idle(block, entries, frame, rng, Vector3(8.15, WALK_Y, cz + 1.46), PI + 0.28, 0.5, TALK_RIG_POOL, TALK_MINT_POOL, 3, 0.03, 1, false)

func _spawn_stretcher(block: Node3D, entries: Array, frame: Transform3D, rng: RandomNumberGenerator, z: float) -> void:
	var look := Lib.random_look("runner-woman", rng)
	_spawn_rig_idle(block, entries, frame, rng, "runner-woman", Vector3(rng.randf_range(8.20, 8.38), WALK_Y, z), rng.randf_range(-0.6, 0.6) + (PI * 0.5 if rng.randf() < 0.5 else 0.0), 5, 0.0, look)
