extends Node2D

const NEXT_SCENE_PATH := "res://scenes/opening_summit.tscn"

const FONT_TITLE := preload("res://assets/fonts/Cinzel.ttf")
const FONT_POEM := preload("res://assets/fonts/IMFellEnglish-Italic.ttf")
const TEX_STARRY_NIGHT := preload("res://assets/sprites/intro_starry_night.png")
const TEX_ROPE_SHEET := preload("res://assets/sprites/intro_rope_sheet.png")
const TEX_LEAF := preload("res://assets/sprites/intro_autumn_leaf.png")
const TEX_WIND := preload("res://assets/sprites/wind_gust_sheet.png")

const POEM_LINES: PackedStringArray = [
	"in the silence of the night, i found solace in the stars",
	"in the silence of the night, the stars found solace in my memory",
	"and there i was, swinging from the tree in the autumn breeze",
	"now finally i was free",
]

# Auto-advance dwell times after each step reveals (player can left-click anytime to advance immediately)
const STEP_AUTO_DELAYS: Array[float] = [2.6, 3.2, 3.4, 3.6, 4.2]

# 10-frame ping-pong Blasphemous pendulum cycle (frames 0..9 -> 8..1)
const ROPE_FRAME_COUNT: int = 10

enum Phase {
	POEM,
	POEM_FADEOUT,
	ROPE,
	TRANSITIONING,
}

var _phase: Phase = Phase.POEM
var _time: float = 0.0
var _rope_time: float = 0.0
var _last_click_time: float = -1.0

var _poem_root: Control
var _title_lbl: Label
var _lament_lbl: Label
var _divider: ColorRect
var _line_labels: Array[Label] = []
var _step_rest_y: Dictionary = {}
var _step_tweens: Dictionary = {}

# Poem step index: -1 = initial black beat, 0 = title, 1..4 = poem lines 1..4
var _poem_step: int = -1
var _auto_timer: float = 0.45

var _rope_root: Node2D
var _rope_camera: Camera2D
var _rope_sprite: Sprite2D
var _twinkle_layer: Node2D
var _wind_layer: Node2D
var _leaf_layer: Node2D
var _shooting_star_layer: Node2D
var _fade_rect: ColorRect

var _fade_tween: Tween
var _cam_tween: Tween

# True stepped Blasphemous pixel-art rope animation state (no rubbery shader distortion!)
var _rope_frame: int = 4
var _rope_dir: int = 1
var _rope_frame_accum: float = 0.0
var _breeze_boost: float = 0.0

var _twinkles: Array[Dictionary] = []
var _wind_gusts: Array[Dictionary] = []
var _leaves: Array[Dictionary] = []
var _shooting_stars: Array[Dictionary] = []

var _wind_timer: float = 1.1
var _leaf_timer: float = 0.6
var _shooting_star_timer: float = 2.4


func _ready() -> void:
	_build_scene_layers()
	_build_poem_elements()


func _build_scene_layers() -> void:
	# ---------------------------------------------------------
	# ACT 2 WORLD: 384x216 Blasphemous Cutscene Art @ 2x Nearest (768x432)
	# ---------------------------------------------------------
	_rope_root = Node2D.new()
	_rope_root.name = "StarryRopeAct"
	_rope_root.visible = false
	add_child(_rope_root)

	_rope_camera = Camera2D.new()
	_rope_camera.position = Vector2(384.0, 216.0)
	_rope_camera.zoom = Vector2(1.25, 1.25)
	_rope_camera.enabled = true
	_rope_root.add_child(_rope_camera)

	# 384x216 hand-pixelled Blasphemous sky + real gnarled tree scaled 2x crisp integer
	var bg := Sprite2D.new()
	bg.name = "StarrySky"
	bg.texture = TEX_STARRY_NIGHT
	bg.centered = false
	bg.scale = Vector2(2.0, 2.0)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rope_root.add_child(bg)

	_twinkle_layer = Node2D.new()
	_twinkle_layer.name = "TwinkleStars"
	_rope_root.add_child(_twinkle_layer)
	_populate_twinkling_stars()

	_shooting_star_layer = Node2D.new()
	_shooting_star_layer.name = "ShootingStars"
	_rope_root.add_child(_shooting_star_layer)

	_wind_layer = Node2D.new()
	_wind_layer.name = "AutumnBreezeStreaks"
	_rope_root.add_child(_wind_layer)

	# 10-frame stepped Blasphemous rope sheet anchored flush on the real overhanging limb (150,41 @ 2x = 300,82)
	_rope_sprite = Sprite2D.new()
	_rope_sprite.name = "HangingRope"
	_rope_sprite.texture = TEX_ROPE_SHEET
	_rope_sprite.centered = false
	_rope_sprite.position = Vector2(300.0, 82.0)
	_rope_sprite.scale = Vector2(2.0, 2.0)
	_rope_sprite.hframes = ROPE_FRAME_COUNT
	_rope_sprite.frame = _rope_frame
	_rope_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rope_root.add_child(_rope_sprite)

	_leaf_layer = Node2D.new()
	_leaf_layer.name = "DriftingLeaves"
	_rope_root.add_child(_leaf_layer)

	# ---------------------------------------------------------
	# ACT 1 CANVAS: Pitch-Black Screen + Click-Per-Line Poem
	# ---------------------------------------------------------
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	_poem_root = Control.new()
	_poem_root.name = "PoemAct"
	_poem_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_poem_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(_poem_root)

	var pitch_black := ColorRect.new()
	pitch_black.color = Color(0.015, 0.014, 0.022, 1.0)
	pitch_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pitch_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_poem_root.add_child(pitch_black)

	# Subtle nocturnal dust motes drifting slowly behind the poem (960x540 fullscreen)
	var dust := CPUParticles2D.new()
	dust.position = Vector2(480.0, 270.0)
	dust.amount = 34
	dust.lifetime = 8.0
	dust.preprocess = 4.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(470.0, 260.0)
	dust.direction = Vector2(1.0, -0.35)
	dust.spread = 28.0
	dust.gravity = Vector2(1.8, -1.5)
	dust.initial_velocity_min = 3.0
	dust.initial_velocity_max = 8.5
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 1.6
	dust.color = Color(0.76, 0.80, 0.90, 0.22)
	var dust_grad := Gradient.new()
	dust_grad.colors = PackedColorArray([
		Color(0.75, 0.82, 0.95, 0.0),
		Color(0.78, 0.84, 0.96, 0.24),
		Color(0.75, 0.82, 0.95, 0.0),
	])
	dust_grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	dust.color_ramp = dust_grad
	_poem_root.add_child(dust)

	# Global Fade Layer (layer 20) for seamless transitions
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 20
	add_child(fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.03, 0.02, 0.02, 0.0)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade_rect)


func _build_poem_elements() -> void:
	var title_font := FontVariation.new()
	title_font.base_font = FONT_TITLE
	title_font.spacing_glyph = 5

	var sub_font := FontVariation.new()
	sub_font.base_font = FONT_POEM
	sub_font.spacing_glyph = 2

	var body_font := FontVariation.new()
	body_font.base_font = FONT_POEM
	body_font.spacing_glyph = 1

	_title_lbl = _make_centered_label(
		"AUTUMN BREEZE",
		title_font,
		28,
		Color(0.89, 0.84, 0.76, 1.0),
		104.0
	)
	_poem_root.add_child(_title_lbl)

	_lament_lbl = _make_centered_label(
		"— Lament —",
		sub_font,
		16,
		Color(0.64, 0.61, 0.58, 1.0),
		144.0
	)
	_poem_root.add_child(_lament_lbl)

	_divider = ColorRect.new()
	_divider.color = Color(0.62, 0.56, 0.49, 0.42)
	_divider.size = Vector2(184.0, 1.0)
	_divider.position = Vector2(480.0 - 92.0, 182.0)
	_divider.modulate.a = 0.0
	_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_poem_root.add_child(_divider)

	var line_y_positions: Array[float] = [228.0, 272.0, 316.0, 378.0]
	for i in range(POEM_LINES.size()):
		var is_last: bool = (i == POEM_LINES.size() - 1)
		var col: Color = Color(0.92, 0.90, 0.93, 1.0) if is_last else Color(0.83, 0.80, 0.75, 1.0)
		var sz: int = 22 if is_last else 20
		var lbl := _make_centered_label(POEM_LINES[i], body_font, sz, col, line_y_positions[i])
		_poem_root.add_child(lbl)
		_line_labels.append(lbl)

	_poem_step = -1
	_auto_timer = 0.45


func _make_centered_label(text_str: String, font_res: Font, font_sz: int, col: Color, y_pos: float) -> Label:
	var lbl := Label.new()
	lbl.text = text_str
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.position = Vector2(24.0, y_pos)
	lbl.size = Vector2(912.0, 38.0)
	lbl.add_theme_font_override("font", font_res)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.modulate.a = 0.0
	_step_rest_y[lbl] = y_pos
	return lbl


func _snap_current_step_visible() -> void:
	if _poem_step == 0:
		_finish_reveal_node(_title_lbl)
		_finish_reveal_node(_lament_lbl)
		_finish_reveal_node(_divider)
	elif _poem_step >= 1 and _poem_step <= _line_labels.size():
		_finish_reveal_node(_line_labels[_poem_step - 1])


func _finish_reveal_node(node: Control) -> void:
	if _step_tweens.has(node):
		var tw_raw: Variant = _step_tweens[node]
		if tw_raw is Tween:
			var tw := tw_raw as Tween
			if tw.is_valid():
				tw.kill()
		_step_tweens.erase(node)
	node.modulate.a = 1.0
	if _step_rest_y.has(node):
		node.position.y = float(_step_rest_y[node])


func _reveal_node(node: Control, duration: float, rise_px: float, delay_sec: float = 0.0) -> void:
	var target_y: float = float(_step_rest_y.get(node, node.position.y))
	node.position.y = target_y + rise_px
	node.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(node, "modulate:a", 1.0, duration).set_delay(delay_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(node, "position:y", target_y, duration).set_delay(delay_sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_step_tweens[node] = tw


func _advance_poem_step(manual_click: bool) -> void:
	if _phase != Phase.POEM:
		return

	# If player clicks while previous line is still mid-fade, cleanly complete it before showing next
	if manual_click and _poem_step >= 0:
		_snap_current_step_visible()

	_poem_step += 1

	if _poem_step == 0:
		_reveal_node(_title_lbl, 1.35, 6.0, 0.0)
		_reveal_node(_lament_lbl, 1.45, 5.0, 0.25)
		var div_tw := create_tween()
		div_tw.tween_property(_divider, "modulate:a", 1.0, 1.2).set_delay(0.4).set_trans(Tween.TRANS_SINE)
		_step_tweens[_divider] = div_tw
		_auto_timer = STEP_AUTO_DELAYS[0]
	elif _poem_step <= _line_labels.size():
		var idx: int = _poem_step - 1
		var dur: float = 1.5 if idx == _line_labels.size() - 1 else 1.25
		_reveal_node(_line_labels[idx], dur, 6.0, 0.0)
		_auto_timer = STEP_AUTO_DELAYS[_poem_step]
	else:
		# All lines revealed -> fade out poem cleanly into Act 2 (Blasphemous Starry Rope)
		_fade_out_poem_to_rope(0.6 if manual_click else 1.35)


func _fade_out_poem_to_rope(duration: float) -> void:
	if _phase != Phase.POEM:
		return
	_phase = Phase.POEM_FADEOUT

	for key in _step_tweens.keys():
		var tw_raw: Variant = _step_tweens[key]
		if tw_raw is Tween:
			var tw := tw_raw as Tween
			if tw.is_valid():
				tw.kill()
	_step_tweens.clear()

	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_title_lbl, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE)
	_fade_tween.parallel().tween_property(_lament_lbl, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE)
	_fade_tween.parallel().tween_property(_divider, "modulate:a", 0.0, duration * 0.85).set_trans(Tween.TRANS_SINE)
	for lbl in _line_labels:
		_fade_tween.parallel().tween_property(lbl, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE)
	_fade_tween.tween_interval(0.35)
	_fade_tween.tween_callback(_begin_rope_act)


func _begin_rope_act() -> void:
	if _phase == Phase.ROPE or _phase == Phase.TRANSITIONING:
		return
	_phase = Phase.ROPE
	_rope_time = 0.0
	_rope_frame = 3
	_rope_dir = 1
	_rope_frame_accum = 0.0
	_rope_sprite.frame = _rope_frame

	_fade_rect.color = Color(0.015, 0.014, 0.022, 1.0)
	_poem_root.visible = false
	_rope_root.visible = true
	_rope_camera.zoom = Vector2(1.25, 1.25)
	_rope_camera.position = Vector2(384.0, 216.0)

	# Seed two withered autumn leaves already drifting across the starry night
	_spawn_autumn_leaf(randf_range(120.0, 300.0))
	_spawn_autumn_leaf(randf_range(440.0, 620.0))

	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()
	_cam_tween = create_tween()
	_cam_tween.tween_property(_rope_camera, "zoom", Vector2(1.294, 1.294), 9.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.parallel().tween_property(_rope_camera, "position", Vector2(384.0, 212.0), 9.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 0.0, 1.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade_tween.tween_interval(6.4)
	_fade_tween.tween_callback(_transition_to_summit)


func _transition_to_summit(fade_dur: float = 1.65) -> void:
	if _phase == Phase.TRANSITIONING:
		return
	_phase = Phase.TRANSITIONING

	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()

	_fade_rect.color = Color(0.03, 0.02, 0.02, _fade_rect.color.a)
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 1.0, fade_dur).set_trans(Tween.TRANS_SINE)
	_fade_tween.tween_interval(0.2)
	_fade_tween.tween_callback(func() -> void:
		get_tree().change_scene_to_file(NEXT_SCENE_PATH)
	)


func _input(event: InputEvent) -> void:
	if _phase == Phase.TRANSITIONING:
		return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_transition_to_summit(0.45)
		return

	var clicked: bool = false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		clicked = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT

	var key_advance: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("jump")
	if not (clicked or key_advance):
		return

	# Tiny debounce prevents hardware double-click skipping two lines at once
	if _time - _last_click_time < 0.16:
		return
	_last_click_time = _time
	get_viewport().set_input_as_handled()

	if _phase == Phase.POEM:
		_advance_poem_step(true)
	elif _phase == Phase.POEM_FADEOUT:
		_begin_rope_act()
	elif _phase == Phase.ROPE:
		if _rope_time > 0.45:
			_transition_to_summit(0.8)


func _process(delta: float) -> void:
	_time += delta

	if _phase == Phase.POEM:
		_auto_timer -= delta
		if _auto_timer <= 0.0:
			_advance_poem_step(false)
		return

	if _phase != Phase.ROPE:
		return

	_rope_time += delta
	_update_stepped_rope_animation(delta)
	_update_twinkling_stars()
	_update_autumn_breeze(delta)
	_update_leaves(delta)
	_update_shooting_stars(delta)


func _update_stepped_rope_animation(delta: float) -> void:
	# Authentic Blasphemous stepped frame-by-frame pendulum timing (~6 FPS, lingering softly at swing peaks!)
	_breeze_boost = move_toward(_breeze_boost, 0.0, delta * 0.85)
	var is_peak: bool = (_rope_frame == 0 or _rope_frame == ROPE_FRAME_COUNT - 1)
	var is_near_peak: bool = (_rope_frame == 1 or _rope_frame == ROPE_FRAME_COUNT - 2)
	var base_fps: float = 4.2 if is_peak else (5.4 if is_near_peak else 6.8)
	var fps: float = base_fps + _breeze_boost * 1.4

	_rope_frame_accum += delta * fps
	if _rope_frame_accum >= 1.0:
		_rope_frame_accum -= 1.0
		_rope_frame += _rope_dir
		if _rope_frame >= ROPE_FRAME_COUNT - 1:
			_rope_frame = ROPE_FRAME_COUNT - 1
			_rope_dir = -1
		elif _rope_frame <= 0:
			_rope_frame = 0
			_rope_dir = 1
		_rope_sprite.frame = _rope_frame


func _populate_twinkling_stars() -> void:
	# Crisp 2x2 screen-pixel (= 1 art pixel on 384x216 grid!) stars in open night-sky clearings
	var star_coords: Array[Vector2] = [
		Vector2(158, 36), Vector2(174, 48), Vector2(212, 24), Vector2(246, 30),
		Vector2(228, 72), Vector2(262, 66), Vector2(292, 78), Vector2(318, 68),
		Vector2(342, 76), Vector2(236, 94), Vector2(266, 98), Vector2(214, 114),
		Vector2(172, 92), Vector2(184, 110), Vector2(162, 126), Vector2(230, 128),
		Vector2(256, 134), Vector2(280, 140), Vector2(142, 72), Vector2(124, 58),
		Vector2(186, 62), Vector2(276, 86), Vector2(304, 92), Vector2(356, 84),
		Vector2(220, 144), Vector2(196, 132), Vector2(168, 142), Vector2(244, 52),
	]
	var palette: Array[Color] = [
		Color(0.95, 0.96, 1.0, 1.0),
		Color(0.56, 0.80, 0.98, 1.0), # subtle Hodan-blue celestial star
		Color(0.90, 0.82, 0.66, 1.0),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 90317

	for pt in star_coords:
		var star := ColorRect.new()
		star.size = Vector2(2.0, 2.0) # exact 1 art-pixel on our 2x integer canvas
		star.position = Vector2(pt.x * 2.0, pt.y * 2.0)
		star.color = palette[rng.randi_range(0, palette.size() - 1)]
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_twinkle_layer.add_child(star)
		_twinkles.append({
			"node": star,
			"speed": rng.randf_range(0.85, 2.3),
			"phase": rng.randf_range(0.0, TAU),
			"min_a": rng.randf_range(0.08, 0.25),
			"max_a": rng.randf_range(0.70, 1.0),
		})


func _update_twinkling_stars() -> void:
	for s in _twinkles:
		var raw: Variant = s["node"]
		if not is_instance_valid(raw):
			continue
		var rect := raw as ColorRect
		var wave: float = 0.5 + 0.5 * sin(_rope_time * float(s["speed"]) + float(s["phase"]))
		rect.modulate.a = lerpf(float(s["min_a"]), float(s["max_a"]), wave * wave)


func _update_autumn_breeze(delta: float) -> void:
	_wind_timer -= delta
	if _wind_timer <= 0.0:
		_spawn_breeze_streak()
		_wind_timer = randf_range(2.2, 3.8)

	for i in range(_wind_gusts.size() - 1, -1, -1):
		var g := _wind_gusts[i]
		var raw: Variant = g["node"]
		if not is_instance_valid(raw):
			_wind_gusts.remove_at(i)
			continue
		var spr := raw as Sprite2D
		var t: float = float(g["elapsed"]) + delta
		g["elapsed"] = t
		var frame_idx: int = int(floorf(t * float(g["fps"])))
		if frame_idx >= 8:
			spr.queue_free()
			_wind_gusts.remove_at(i)
			continue
		spr.frame = frame_idx
		spr.position.x += float(g["speed"]) * delta
		spr.position.y += sin(_rope_time * 2.0 + float(g["phase"])) * 6.0 * delta


func _spawn_breeze_streak() -> void:
	var spr := Sprite2D.new()
	spr.texture = TEX_WIND
	spr.hframes = 8
	spr.frame = 0
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.modulate = Color(0.68, 0.78, 0.94, randf_range(0.22, 0.36))
	spr.position = Vector2(randf_range(120.0, 440.0), randf_range(120.0, 310.0))
	spr.scale = Vector2(1.0, 1.0)
	_wind_layer.add_child(spr)

	_breeze_boost = 1.0
	_wind_gusts.append({
		"node": spr,
		"elapsed": 0.0,
		"fps": randf_range(6.8, 9.0),
		"speed": randf_range(62.0, 96.0),
		"phase": randf_range(0.0, TAU),
	})


func _update_leaves(delta: float) -> void:
	_leaf_timer -= delta
	if _leaf_timer <= 0.0 and _leaves.size() < 4:
		_spawn_autumn_leaf(-16.0)
		_leaf_timer = randf_range(1.8, 3.4)

	for i in range(_leaves.size() - 1, -1, -1):
		var lf := _leaves[i]
		var raw: Variant = lf["node"]
		if not is_instance_valid(raw):
			_leaves.remove_at(i)
			continue
		var spr := raw as Sprite2D
		var boost: float = _breeze_boost * 24.0
		spr.position.x += (float(lf["vx"]) + boost) * delta
		spr.position.y += (float(lf["vy"]) + sin(_rope_time * float(lf["freq"]) + float(lf["phase"])) * 14.0) * delta
		# Subtle stepped pixel leaf tilt
		spr.rotation = snappedf(sin(_rope_time * float(lf["freq"]) * 1.1 + float(lf["phase"])) * 0.4, 0.12)
		if spr.position.x > 796.0 or spr.position.y > 445.0:
			spr.queue_free()
			_leaves.remove_at(i)


func _spawn_autumn_leaf(start_x: float) -> void:
	var spr := Sprite2D.new()
	spr.texture = TEX_LEAF
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = Vector2(start_x, randf_range(44.0, 260.0))
	spr.scale = Vector2(2.0, 2.0) # exact 2x integer pixel scale matching 384x216 world!
	spr.modulate = Color(0.84, 0.76, 0.78, randf_range(0.65, 0.88))
	_leaf_layer.add_child(spr)
	_leaves.append({
		"node": spr,
		"vx": randf_range(34.0, 56.0),
		"vy": randf_range(8.0, 16.0),
		"freq": randf_range(1.5, 2.6),
		"phase": randf_range(0.0, TAU),
	})


func _update_shooting_stars(delta: float) -> void:
	_shooting_star_timer -= delta
	if _shooting_star_timer <= 0.0:
		_spawn_shooting_star()
		_shooting_star_timer = randf_range(4.2, 6.8)

	for i in range(_shooting_stars.size() - 1, -1, -1):
		var st := _shooting_stars[i]
		var raw: Variant = st["node"]
		if not is_instance_valid(raw):
			_shooting_stars.remove_at(i)
			continue
		var line := raw as Line2D
		var life: float = float(st["life"]) + delta
		var max_life: float = float(st["max_life"])
		st["life"] = life
		if life >= max_life:
			line.queue_free()
			_shooting_stars.remove_at(i)
			continue
		var vel: Vector2 = st["vel"]
		line.position += vel * delta
		var progress: float = life / max_life
		line.modulate.a = sin(progress * PI) * 0.72


func _spawn_shooting_star() -> void:
	var line := Line2D.new()
	line.width = 1.6
	line.default_color = Color(0.84, 0.92, 1.0, 1.0)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.72, 0.84, 1.0, 0.0),
		Color(0.95, 0.98, 1.0, 1.0),
	])
	line.gradient = grad
	line.points = PackedVector2Array([Vector2(-26.0, -9.0), Vector2(0.0, 0.0)])
	line.position = Vector2(randf_range(440.0, 660.0), randf_range(34.0, 140.0))
	line.modulate.a = 0.0
	_shooting_star_layer.add_child(line)
	_shooting_stars.append({
		"node": line,
		"vel": Vector2(170.0, 58.0),
		"life": 0.0,
		"max_life": randf_range(0.5, 0.8),
	})
