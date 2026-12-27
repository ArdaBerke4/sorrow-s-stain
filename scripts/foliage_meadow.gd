extends Node2D
class_name FoliageMeadow

const TEX_GRASS_A  := preload("res://assets/sprites/gothic_grass_a.png")
const TEX_GRASS_B  := preload("res://assets/sprites/gothic_grass_b.png")
const TEX_BRAMBLE  := preload("res://assets/sprites/gothic_bramble.png")
const TEX_HODAN    := preload("res://assets/sprites/gothic_grass_hodan.png")
const TEX_LILY     := preload("res://assets/sprites/sacred_lily.png")
const TEX_ANEMONE  := preload("res://assets/sprites/sacred_anemone.png")
const TEX_HYSSOP   := preload("res://assets/sprites/sacred_hyssop.png")
const GRASS_SCRIPT := preload("res://scripts/interactive_grass.gd")

@export var meadow_seed: int = 4219
@export var ground_y: float = 390.0

var _rng := RandomNumberGenerator.new()
var _all_tufts: Array[Node] = []


func _ready() -> void:
	_rng.seed = meadow_seed
	_build_organic_meadow()


func set_wind_gust(strength: float) -> void:
	for tuft in _all_tufts:
		if is_instance_valid(tuft) and tuft.has_method(&"set_wind_gust"):
			tuft.call(&"set_wind_gust", strength)


func _build_organic_meadow() -> void:
	# ------------------------------------------------------------------
	# 1. ORGANIC FOREGROUND & WALK-LAYER CLUMPS (Patch + Mother/Child rule!)
	#    Dense overlapping patches around roots, rocks & hollows;
	#    natural bare earth breathing pockets (e.g. scorched campfire clearing 365..472).
	# ------------------------------------------------------------------
	# Each clump: { x, radius, density, species ("hodan"|"lily"|"anemone"|"hyssop"|"none"), flowers }
	var clumps: Array[Dictionary] = [
		# Left cliff / gnarled tree roots (lush dark sanctuary + Hodan blue blooms under the tree!)
		{"x": 112.0,  "rad": 38.0, "count": 7, "species": "anemone", "flowers": 2},
		{"x": 208.0,  "rad": 42.0, "count": 8, "species": "hodan",   "flowers": 3},
		{"x": 296.0,  "rad": 32.0, "count": 6, "species": "lily",    "flowers": 2},
		# Campfire scorched earth gap (x = 345..475 stays mostly bare burnt dirt!)
		{"x": 496.0,  "rad": 36.0, "count": 7, "species": "hodan",   "flowers": 2},
		{"x": 566.0,  "rad": 30.0, "count": 6, "species": "hyssop",  "flowers": 2},
		# Natural dense thicket spanning the x=640 terrain join!
		{"x": 636.0,  "rad": 52.0, "count": 11, "species": "none",   "flowers": 0},
		# Summit trail — alternating dense wild patches & bare rocky breathing pockets
		{"x": 744.0,  "rad": 40.0, "count": 8, "species": "anemone", "flowers": 2},
		{"x": 838.0,  "rad": 44.0, "count": 9, "species": "hodan",   "flowers": 3},
		# Bare stone breathing gap (~905..965)
		{"x": 1005.0, "rad": 48.0, "count": 10, "species": "lily",   "flowers": 3},
		{"x": 1110.0, "rad": 34.0, "count": 6, "species": "hyssop",  "flowers": 2},
		# Bare earth gap (~1160..1210)
		{"x": 1265.0, "rad": 52.0, "count": 11, "species": "hodan",  "flowers": 3},
		{"x": 1388.0, "rad": 42.0, "count": 8, "species": "anemone", "flowers": 2},
		# Bare rocky gap (~1450..1500)
		{"x": 1548.0, "rad": 48.0, "count": 10, "species": "lily",   "flowers": 3},
		{"x": 1656.0, "rad": 38.0, "count": 7, "species": "hyssop",  "flowers": 2},
		{"x": 1768.0, "rad": 50.0, "count": 10, "species": "hodan",  "flowers": 3},
		{"x": 1862.0, "rad": 32.0, "count": 6, "species": "none",    "flowers": 0},
	]

	for c in clumps:
		_spawn_ground_clump(c["x"], c["rad"], c["count"], c["species"], c["flowers"])

	# ------------------------------------------------------------------
	# 2. BACK HILLSIDE SILHOUETTE CLUMPS (Midground depth behind path!)
	#    Darker, faded, slightly smaller clusters nested along the rolling dark hill.
	# ------------------------------------------------------------------
	var back_clumps: Array[Dictionary] = [
		{"x": 152.0,  "y": 365.0, "rad": 34.0, "count": 5, "species": "hodan"},
		{"x": 266.0,  "y": 362.0, "rad": 30.0, "count": 4, "species": "lily"},
		{"x": 518.0,  "y": 360.0, "rad": 36.0, "count": 5, "species": "hodan"},
		{"x": 652.0,  "y": 364.0, "rad": 42.0, "count": 6, "species": "none"},
		{"x": 784.0,  "y": 364.0, "rad": 36.0, "count": 5, "species": "anemone"},
		{"x": 926.0,  "y": 362.0, "rad": 40.0, "count": 6, "species": "hodan"},
		{"x": 1082.0, "y": 365.0, "rad": 38.0, "count": 5, "species": "hyssop"},
		{"x": 1244.0, "y": 363.0, "rad": 42.0, "count": 6, "species": "lily"},
		{"x": 1422.0, "y": 365.0, "rad": 38.0, "count": 5, "species": "anemone"},
		{"x": 1592.0, "y": 362.0, "rad": 42.0, "count": 6, "species": "hodan"},
		{"x": 1754.0, "y": 364.0, "rad": 40.0, "count": 5, "species": "hyssop"},
	]
	for bc in back_clumps:
		_spawn_back_clump(bc["x"], bc["y"], bc["rad"], bc["count"], bc["species"])

	# ------------------------------------------------------------------
	# 3. ULTRA-FOREGROUND DARK SILHOUETTE TUFTS (Hollow Knight diorama trick!)
	#    Near-black oversized clusters right at screen bottom edge slicing across boots!
	# ------------------------------------------------------------------
	var fg_silhouettes := [168.0, 598.0, 912.0, 1320.0, 1690.0]
	for fx in fg_silhouettes:
		for i in range(3):
			var tex: Texture2D = TEX_GRASS_B if i == 1 else TEX_GRASS_A
			var pos := Vector2(fx + _rng.randf_range(-24.0, 24.0), ground_y + _rng.randf_range(8.0, 14.0))
			var sc := _rng.randf_range(1.22, 1.48)
			_add_tuft(
				tex,
				pos,
				Vector2(sc, sc),
				4,
				Color(0.14, 0.12, 0.13, 0.90),
				true,
				false,
				Color.WHITE,
				0.0,
				0.0
			)

	# ------------------------------------------------------------------
	# 4. OVERGROWN CRUMBLING STONE LEDGES (Environmental Storytelling!)
	#    Small withered grass & rare sacred flowers growing out of stone cracks!
	# ------------------------------------------------------------------
	var ledges: Array[Dictionary] = [
		{"x": 820.0,  "y": 297.0, "species": "lily"},
		{"x": 1030.0, "y": 223.0, "species": "hodan"},
		{"x": 1260.0, "y": 281.0, "species": "hyssop"},
		{"x": 1540.0, "y": 289.0, "species": "anemone"},
		{"x": 1735.0, "y": 215.0, "species": "hodan"},
	]
	for l in ledges:
		# 3–4 tight little tufts tucked near the edges/cracks of each stone platform
		for i in range(4):
			var lx: float = l["x"] + _rng.randf_range(-46.0, 46.0)
			var is_flower := (i == 1)
			var tex: Texture2D = _species_texture(l["species"]) if is_flower else (TEX_GRASS_A if _rng.randf() < 0.7 else TEX_BRAMBLE)
			var sc := _rng.randf_range(0.62, 0.84)
			var tint := Color(0.84, 0.86, 0.90, 1.0) if is_flower else Color(0.68, 0.68, 0.72, 1.0)
			var glow_col := _species_glow_color(l["species"])
			_add_tuft(
				tex,
				Vector2(lx, l["y"] + _rng.randf_range(0.0, 2.0)),
				Vector2(sc, sc),
				0 if i % 2 == 0 else 2,
				tint,
				true,
				is_flower,
				glow_col,
				_species_glow_energy(l["species"]) * 0.82 if is_flower else 0.0,
				0.74 if is_flower else 0.0,
				0.26 if is_flower else 0.0
			)


func _spawn_ground_clump(cx: float, radius: float, count: int, species: String, flower_count: int) -> void:
	# Mother plant (tallest grass/reed anchor near clump core)
	var mother_x := cx + _rng.randf_range(-radius * 0.2, radius * 0.2)
	var mother_sc := _rng.randf_range(1.02, 1.22)
	_add_tuft(
		TEX_GRASS_B,
		Vector2(mother_x, ground_y + _rng.randf_range(-2.0, 2.0)),
		Vector2(mother_sc, mother_sc),
		0,
		_muted_tint(0.68, 0.78),
		true,
		false,
		Color.WHITE,
		0.0,
		0.0
	)

	# Child overlapping grass & bramble tufts clustered tightly (triangular distribution -> denser at core!)
	for i in range(count):
		var spread := (_rng.randf() - _rng.randf()) * radius
		var gx := clampf(cx + spread, 72.0, 1892.0)
		var dist_frac := absf(spread) / maxf(1.0, radius)
		# Taller near core, shorter at outer edges (Mother & Child taper!)
		var sc := lerpf(_rng.randf_range(0.88, 1.12), _rng.randf_range(0.60, 0.84), dist_frac)
		var r := _rng.randf()
		var tex: Texture2D = TEX_GRASS_A if r < 0.52 else (TEX_GRASS_B if r < 0.80 else TEX_BRAMBLE)
		var in_front := _rng.randf() < 0.42
		var gy := ground_y + (_rng.randf_range(1.0, 5.0) if in_front else _rng.randf_range(-3.0, 1.0))
		_add_tuft(
			tex,
			Vector2(gx, gy),
			Vector2(sc, sc),
			2 if in_front else 0,
			_muted_tint(0.62, 0.76),
			true,
			false,
			Color.WHITE,
			0.0,
			0.0
		)

	# Nested Sacred Flower Colony (clustered closely inside the grass clump, NOT isolated in a row!)
	if species != "none" and flower_count > 0:
		var colony_center := cx + _rng.randf_range(-radius * 0.35, radius * 0.35)
		var f_tex := _species_texture(species)
		var g_col := _species_glow_color(species)
		var g_en := _species_glow_energy(species)
		var g_sc := _species_glow_scale(species)
		for fi in range(flower_count):
			var fx := clampf(colony_center + _rng.randf_range(-16.0, 16.0), 80.0, 1884.0)
			var sc := _rng.randf_range(0.78, 1.04)
			var in_front := (fi == 0 and _rng.randf() < 0.5)
			var fy := ground_y + (_rng.randf_range(1.0, 4.0) if in_front else _rng.randf_range(-2.0, 1.0))
			# Hero blossom emits full pale luminescence; secondary blossom adds a soft whisper halo!
			var has_light := (fi <= 1)
			var energy_mult := 1.0 if fi == 0 else 0.52
			var scale_mult := 1.0 if fi == 0 else 0.68
			var halo_a := (0.28 if species == "hodan" else 0.22) * (1.0 if fi == 0 else 0.65)
			_add_tuft(
				f_tex,
				Vector2(fx, fy),
				Vector2(sc, sc),
				2 if in_front else 0,
				_muted_tint(0.80, 0.92),
				true,
				has_light,
				g_col,
				g_en * energy_mult,
				g_sc * scale_mult,
				halo_a
			)


func _spawn_back_clump(cx: float, cy: float, radius: float, count: int, species: String) -> void:
	for i in range(count):
		var spread := (_rng.randf() - _rng.randf()) * radius
		var bx := clampf(cx + spread, 85.0, 1880.0)
		var by := cy + _rng.randf_range(-3.0, 4.0)
		var sc := _rng.randf_range(0.56, 0.78)
		var is_flower := (species != "none" and i == 0)
		var tex: Texture2D = _species_texture(species) if is_flower else (TEX_GRASS_B if _rng.randf() < 0.55 else TEX_GRASS_A)
		var fade := _rng.randf_range(0.38, 0.50)
		var tint := Color(fade * 1.15, fade * 1.16, fade * 1.24, 0.90) if is_flower else Color(fade * 0.94, fade * 0.96, fade * 1.02, 0.86)
		var has_light := is_flower
		_add_tuft(
			tex,
			Vector2(bx, by),
			Vector2(sc, sc),
			-1,
			tint,
			false,
			has_light,
			_species_glow_color(species),
			_species_glow_energy(species) * 0.52 if is_flower else 0.0,
			0.58 if is_flower else 0.0,
			0.16 if is_flower else 0.0
		)


func _add_tuft(
	tex: Texture2D,
	pos: Vector2,
	sc: Vector2,
	z: int,
	tint: Color,
	interactive: bool,
	glow: bool,
	glow_col: Color,
	glow_en: float,
	glow_sc: float,
	halo_a: float = 0.22
) -> void:
	var spr: Sprite2D = GRASS_SCRIPT.new()
	spr.texture = tex
	spr.centered = false
	var sz := tex.get_size()
	spr.offset = Vector2(-sz.x * 0.5, -sz.y)
	spr.position = pos
	spr.scale = sc
	spr.flip_h = _rng.randf() < 0.45
	spr.z_index = z
	spr.modulate = tint

	spr.set("interact_radius", 28.0 if interactive else 0.0)
	spr.set("bend_sensitivity", _rng.randf_range(0.85, 1.2))
	if glow:
		spr.set("glow_enabled", true)
		spr.set("glow_color", glow_col)
		spr.set("glow_energy", glow_en)
		spr.set("glow_scale", glow_sc)
		spr.set("halo_alpha", halo_a)
		spr.set("glow_offset", Vector2(0.0, -sz.y * 0.68))

	add_child(spr)
	_all_tufts.append(spr)


func _muted_tint(min_v: float, max_v: float) -> Color:
	var v := _rng.randf_range(min_v, max_v)
	return Color(v * _rng.randf_range(0.92, 0.97), v * _rng.randf_range(0.95, 0.99), v, 1.0)


func _species_texture(species: String) -> Texture2D:
	match species:
		"hodan": return TEX_HODAN
		"lily": return TEX_LILY
		"anemone": return TEX_ANEMONE
		"hyssop": return TEX_HYSSOP
		_: return TEX_GRASS_A


func _species_glow_color(species: String) -> Color:
	match species:
		"hodan": return Color(0.46, 0.80, 1.0, 1.0)
		"lily": return Color(0.88, 0.91, 0.98, 1.0)
		"anemone": return Color(0.90, 0.42, 0.46, 1.0)
		"hyssop": return Color(0.90, 0.80, 0.54, 1.0)
		_: return Color.WHITE


func _species_glow_energy(species: String) -> float:
	match species:
		"hodan": return 0.54
		"lily": return 0.42
		"anemone": return 0.38
		"hyssop": return 0.40
		_: return 0.0


func _species_glow_scale(species: String) -> float:
	match species:
		"hodan": return 0.88
		"lily": return 0.78
		"anemone": return 0.72
		"hyssop": return 0.74
		_: return 0.60
