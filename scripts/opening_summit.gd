extends Node2D

const WIND_TEX := preload("res://assets/sprites/wind_gust_sheet.png")
const PATH_FALLEN_ROPE := "res://assets/sprites/fallen_rope.png"
const PATH_FALLEN_ROPE_DROP := "res://assets/sprites/fallen_rope_drop.png"

@onready var hanging_rope: Sprite2D = $HangingRope
@onready var campfire_light: PointLight2D = $CampfireLight
@onready var wind_layer: Node2D = $WindLayer
@onready var ember_particles: CPUParticles2D = $EmberParticles
@onready var ash_particles: CPUParticles2D = $AmbientAshParticles
@onready var spore_particles: CPUParticles2D = $EtherealSporeParticles
@onready var foliage_meadow: Node2D = $FoliageMeadow
@onready var fade_rect: ColorRect = $FadeLayer/FadeRect
@onready var hodan: HodanPlayer = $Hodan

enum CutsceneStep {
	NONE,
	BRANCH_IDLE,
	UNTIE_ROPE,
	ROPE_FALLING,
	JUMP_DOWN,
	LAND_PAUSE,
	WALK_TO_ROPE,
	PICKUP_AND_BIND,
	WALK_AND_WRAP,
	FIRE_SETTLE,
	DONE,
}

var _tex_fallen_rope: Texture2D
var _tex_fallen_rope_drop: Texture2D

var _time: float = 0.0
var _wind_cooldown: float = 1.8
var _gust_strength: float = 0.0
var _active_gusts: Array[Dictionary] = []

# Slow, heavy, melancholic Blasphemous opening cutscene state
var _cutscene_step: CutsceneStep = CutsceneStep.NONE
var _step_timer: float = 0.0
var _untie_stage: int = 0
var _bind_stage: int = 0
var _falling_rope_spr: Sprite2D
var _falling_rope_vy: float = 0.0
var _ground_rope_spr: Sprite2D
var _rope_landed_time: float = -1.0
var _jump_start_pos: Vector2 = Vector2.ZERO
var _jump_end_pos: Vector2 = Vector2(160.0, 388.0)
var _jump_duration: float = 1.05
var _cam_zoom_tween: Tween


static func _load_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := ResourceLoader.load(res_path)
		if res is Texture2D:
			return res as Texture2D
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return null


func _ready() -> void:
	_tex_fallen_rope = _load_tex(PATH_FALLEN_ROPE)
	_tex_fallen_rope_drop = _load_tex(PATH_FALLEN_ROPE_DROP)
	_setup_campfire_light_texture()
	_play_fade_in()
	_begin_opening_cutscene()


func _setup_campfire_light_texture() -> void:
	if not campfire_light:
		return
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.95, 0.62, 0.34, 0.88),
		Color(0.82, 0.38, 0.18, 0.40),
		Color(0.38, 0.14, 0.08, 0.0)
	])
	grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])

	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 256
	tex.height = 256
	campfire_light.texture = tex


func _play_fade_in() -> void:
	if not fade_rect:
		return
	fade_rect.color = Color(0.03, 0.02, 0.02, 1.0)
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 1.55).set_trans(Tween.TRANS_SINE)


# =========================================================
# SLOW EMOTIONAL OPENING CUTSCENE (~22s)
# Every single movement uses dedicated Keyposed sprite frames:
# - Branch sit -> torso leans & both hands untie knot (ZERO sliding!)
# - Rope drops to moss -> pause watching it -> slow winged leap down
# - Heavy steps to rope -> kneel -> pick up -> draw dull rusted sickle -> knot it
# - Slow solemn walk to fire while hands visibly coil rope around wrist
# - Pause before fire -> sit down -> gameplay begins seamlessly!
# =========================================================
func _begin_opening_cutscene() -> void:
	if not hodan:
		return

	_cutscene_step = CutsceneStep.BRANCH_IDLE
	_step_timer = 0.0
	_untie_stage = 0
	_bind_stage = 0
	_rope_landed_time = -1.0

	# Hodan stays firmly anchored on the gnarled branch right beside the knot (no sliding!)
	hodan.set_cutscene_mode(true)
	hodan.global_position = Vector2(194.0, 200.0)
	hodan.cutscene_set_pose("sit", 1)

	if hanging_rope:
		hanging_rope.visible = true

	if hodan.camera:
		hodan.camera.zoom = Vector2(1.18, 1.18)
		hodan.camera.position = Vector2(36.0, -52.0)
		hodan.camera.reset_smoothing()


func _input(event: InputEvent) -> void:
	if _cutscene_step == CutsceneStep.NONE or _cutscene_step == CutsceneStep.DONE:
		return
	# Esc cleanly skips straight to sitting by the campfire with Rusted Rope-Sickle armed
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish_cutscene_immediately()


func _finish_cutscene_immediately() -> void:
	if _cam_zoom_tween and _cam_zoom_tween.is_valid():
		_cam_zoom_tween.kill()
	if hanging_rope:
		hanging_rope.visible = false
	if is_instance_valid(_falling_rope_spr):
		_falling_rope_spr.queue_free()
		_falling_rope_spr = null
	if is_instance_valid(_ground_rope_spr):
		_ground_rope_spr.queue_free()
		_ground_rope_spr = null

	_cutscene_step = CutsceneStep.DONE
	if hodan:
		hodan.global_position = Vector2(344.0, 388.0)
		hodan.unlock_rope_sickle()
		hodan.cutscene_sit_at_campfire()
		hodan.set_cutscene_mode(false)
		if hodan.camera:
			hodan.camera.zoom = Vector2.ONE
			hodan.camera.position = Vector2(46.0, -92.0)


func _process(delta: float) -> void:
	_time += delta
	_update_campfire_light()
	_update_wind_system(delta)
	_follow_ambient_ash()
	if _cutscene_step != CutsceneStep.NONE and _cutscene_step != CutsceneStep.DONE:
		_tick_opening_cutscene(delta)


func _tick_opening_cutscene(delta: float) -> void:
	_step_timer += delta

	match _cutscene_step:
		CutsceneStep.BRANCH_IDLE:
			# 2.8s stillness breathing on the gnarled oak branch looking at the swaying rope
			if _step_timer >= 2.8:
				_cutscene_step = CutsceneStep.UNTIE_ROPE
				_step_timer = 0.0
				_untie_stage = 0
				hodan.cutscene_set_pose("branch_untie", 1, 0)

		CutsceneStep.UNTIE_ROPE:
			# 100% hand-drawn 5-frame sequence anchored solidly on the branch (ZERO body sliding!)
			# 0:sit stillness -> 1:hands part cloak -> 2:both hands grip knot -> 3:pulling knot open -> 4:bowed watching fall
			if _untie_stage == 0 and _step_timer >= 0.50:
				_untie_stage = 1
				hodan.cutscene_set_pose("branch_untie", 1, 1) # parting dark cloak softly
			elif _untie_stage == 1 and _step_timer >= 1.25:
				_untie_stage = 2
				hodan.cutscene_set_pose("branch_untie", 1, 2) # both hands grip & loosen knot
			elif _untie_stage == 2 and _step_timer >= 1.95:
				_untie_stage = 3
				hodan.cutscene_set_pose("branch_untie", 1, 3) # Tug 1 pulling knot open
				_pulse_hanging_rope_tug()
			elif _untie_stage == 3 and _step_timer >= 2.60:
				_untie_stage = 4
				hodan.cutscene_set_pose("branch_untie", 1, 2) # re-grip knot
			elif _untie_stage == 4 and _step_timer >= 3.20:
				_untie_stage = 5
				hodan.cutscene_set_pose("branch_untie", 1, 3) # Tug 2 (final pull!)
				_pulse_hanging_rope_tug()
			elif _untie_stage == 5 and _step_timer >= 3.80:
				_untie_stage = 6
				if hanging_rope:
					hanging_rope.visible = false
				_spawn_hemp_dust(Vector2(220.0, 196.0), 10)
				_spawn_falling_rope()
				_rope_landed_time = -1.0
				_cutscene_step = CutsceneStep.ROPE_FALLING
				_step_timer = 0.0

		CutsceneStep.ROPE_FALLING:
			if _step_timer >= 0.25:
				hodan.cutscene_set_pose("branch_untie", 1, 4) # hands resting on knees, head bowed watching rope fall

			if is_instance_valid(_falling_rope_spr):
				_falling_rope_vy = minf(_falling_rope_vy + 700.0 * delta, 440.0)
				_falling_rope_spr.position.y += _falling_rope_vy * delta
				_falling_rope_spr.position.x += 9.0 * delta
				_falling_rope_spr.rotation += 1.65 * delta
				if _falling_rope_spr.position.y >= 372.0:
					_falling_rope_spr.queue_free()
					_falling_rope_spr = null
					_rope_landed_time = _step_timer
					_spawn_ground_rope(Vector2(226.0, 380.0))
					if has_node("/root/GameFeel"):
						get_node("/root/GameFeel").spawn_dust_puff(self, Vector2(226.0, 388.0), "turn", 1)
			elif _rope_landed_time >= 0.0 and (_step_timer - _rope_landed_time) >= 1.25:
				# Quiet breath watching the fallen rope before crouching to descend
				hodan.cutscene_set_pose("squat", 1, 0)
				_jump_start_pos = hodan.global_position
				_jump_end_pos = Vector2(160.0, 388.0)
				_cutscene_step = CutsceneStep.JUMP_DOWN
				_step_timer = 0.0
				if hodan.camera:
					var cam_tw := create_tween()
					cam_tw.tween_property(hodan.camera, "position", Vector2(46.0, -92.0), 1.35).set_trans(Tween.TRANS_SINE)

		CutsceneStep.JUMP_DOWN:
			# Deliberate squat anticipation (0.48s), then slow graceful winged glide descent (1.05s)
			if _step_timer < 0.28:
				hodan.cutscene_set_pose("squat", 1, 0)
				return
			elif _step_timer < 0.48:
				hodan.cutscene_set_pose("squat", 1, 1)
				return

			var air_t: float = clampf((_step_timer - 0.48) / _jump_duration, 0.0, 1.0)
			if air_t < 0.22:
				hodan.cutscene_set_pose("rise", 1, 1)
			elif air_t < 0.78:
				hodan.cutscene_set_pose("glide", 1)
			else:
				hodan.cutscene_set_pose("fall", 1)

			var eased_x: float = 1.0 - pow(1.0 - air_t, 1.5)
			var pos := Vector2(
				lerpf(_jump_start_pos.x, _jump_end_pos.x, eased_x),
				lerpf(_jump_start_pos.y, _jump_end_pos.y, air_t * air_t)
			)
			pos.y -= sin(air_t * PI) * 34.0
			hodan.global_position = pos

			if air_t >= 1.0:
				hodan.global_position = _jump_end_pos
				hodan.cutscene_set_pose("land", 1)
				if has_node("/root/GameFeel"):
					get_node("/root/GameFeel").spawn_dust_puff(self, _jump_end_pos, "land", 1)
					get_node("/root/GameFeel").shake_camera(1.4, 0.10)
				_cutscene_step = CutsceneStep.LAND_PAUSE
				_step_timer = 0.0

		CutsceneStep.LAND_PAUSE:
			if _step_timer >= 0.35 and _step_timer < 0.42:
				hodan.cutscene_set_pose("idle", 1)
			elif _step_timer >= 1.05:
				_cutscene_step = CutsceneStep.WALK_TO_ROPE
				_step_timer = 0.0

		CutsceneStep.WALK_TO_ROPE:
			# Slow, heavy, measured footsteps across the moss toward the fallen rope (160 -> 204)
			var target_x: float = 204.0
			var step_dx: float = minf(44.0 * delta, target_x - hodan.global_position.x)
			hodan.cutscene_walk_step(step_dx, delta, "run")
			if hodan.global_position.x >= target_x - 0.5:
				hodan.global_position.x = target_x
				hodan.cutscene_set_pose("pickup_bind", 1, 0) # kneels onto one knee
				_cutscene_step = CutsceneStep.PICKUP_AND_BIND
				_step_timer = 0.0
				_bind_stage = 0

		CutsceneStep.PICKUP_AND_BIND:
			# 100% hand-drawn 5-frame sequence:
			# 0:kneel -> 1:reach down to moss -> 2:hold coiled rope in both hands -> 3:tie onto dull rusted sickle -> 4:cinch tight & half-rise!
			if _bind_stage == 0 and _step_timer >= 0.70:
				_bind_stage = 1
				hodan.cutscene_set_pose("pickup_bind", 1, 1) # reaches delicate hand down onto coiled rope
			elif _bind_stage == 1 and _step_timer >= 1.50:
				_bind_stage = 2
				if is_instance_valid(_ground_rope_spr):
					_ground_rope_spr.queue_free()
					_ground_rope_spr = null
				_spawn_hemp_dust(Vector2(224.0, 378.0), 6)
				hodan.cutscene_set_pose("pickup_bind", 1, 2) # lifts coiled brown hemp rope into both hands
			elif _bind_stage == 2 and _step_timer >= 2.55:
				_bind_stage = 3
				hodan.cutscene_set_pose("pickup_bind", 1, 3) # draws dull rusted sickle & ties hemp rope onto pommel ring
				_spawn_hemp_dust(hodan.global_position + Vector2(22.0, -32.0), 5)
			elif _bind_stage == 3 and _step_timer >= 4.05:
				_bind_stage = 4
				hodan.cutscene_set_pose("pickup_bind", 1, 4) # pulls knot taut & begins rising to stand!
				_spawn_hemp_dust(hodan.global_position + Vector2(24.0, -36.0), 4)
			elif _step_timer >= 5.15:
				# Steps smoothly from half-rise into the 8-frame hand-drawn walk_wrap sequence!
				_cutscene_step = CutsceneStep.WALK_AND_WRAP
				_step_timer = 0.0
				if hodan.camera:
					_cam_zoom_tween = create_tween()
					_cam_zoom_tween.tween_property(hodan.camera, "zoom", Vector2.ONE, 4.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

		CutsceneStep.WALK_AND_WRAP:
			# Slow solemn walk (36 px/s, ~4s) using dedicated walk_wrap sheet where hands coil the rope!
			var fire_sit_x: float = 344.0
			var step_dx: float = minf(36.0 * delta, fire_sit_x - hodan.global_position.x)
			hodan.cutscene_walk_step(step_dx, delta, "walk_wrap")
			if hodan.global_position.x >= fire_sit_x - 0.5:
				hodan.global_position.x = fire_sit_x
				hodan.cutscene_set_pose("idle", 1)
				_cutscene_step = CutsceneStep.FIRE_SETTLE
				_step_timer = 0.0

		CutsceneStep.FIRE_SETTLE:
			# Brief quiet moment gazing into the fire, kneel smoothly, then sit & hand control to player!
			if _step_timer >= 0.65 and _step_timer < 1.05:
				hodan.cutscene_set_pose("squat", 1, 0)
			elif _step_timer >= 1.05:
				_complete_opening_cutscene()


func _complete_opening_cutscene() -> void:
	_cutscene_step = CutsceneStep.DONE
	if hodan:
		hodan.unlock_rope_sickle()
		hodan.cutscene_sit_at_campfire()
		hodan.set_cutscene_mode(false)
		if hodan.camera:
			hodan.camera.zoom = Vector2.ONE


func _pulse_hanging_rope_tug() -> void:
	if not hanging_rope:
		return
	var base_pos := hanging_rope.position
	var tw := create_tween()
	tw.tween_property(hanging_rope, "position", base_pos + Vector2(-3.0, -2.0), 0.11)
	tw.tween_property(hanging_rope, "position", base_pos + Vector2(2.0, 1.0), 0.14)
	tw.tween_property(hanging_rope, "position", base_pos, 0.12)
	_spawn_hemp_dust(Vector2(220.0, 196.0), 6)


func _spawn_falling_rope() -> void:
	_falling_rope_spr = Sprite2D.new()
	_falling_rope_spr.texture = _tex_fallen_rope_drop
	_falling_rope_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_falling_rope_spr.position = Vector2(220.0, 224.0)
	_falling_rope_spr.z_index = 2
	add_child(_falling_rope_spr)
	_falling_rope_vy = 25.0


func _spawn_ground_rope(pos: Vector2) -> void:
	_ground_rope_spr = Sprite2D.new()
	_ground_rope_spr.texture = _tex_fallen_rope
	_ground_rope_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground_rope_spr.position = pos
	_ground_rope_spr.z_index = 0
	add_child(_ground_rope_spr)


func _spawn_hemp_dust(world_pos: Vector2, count: int) -> void:
	var p := CPUParticles2D.new()
	p.global_position = world_pos
	p.z_index = 4
	p.one_shot = true
	p.explosiveness = 0.88
	p.emitting = true
	p.amount = count
	p.lifetime = 0.48
	p.direction = Vector2(0.2, -0.3)
	p.spread = 80.0
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 46.0
	p.gravity = Vector2(8.0, 115.0)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 2.5
	p.color = Color(0.68, 0.50, 0.34, 0.78)
	add_child(p)
	p.finished.connect(p.queue_free)


# =========================================================
# AMBIENT WORLD SYSTEMS (Campfire, Ash, Sweeping Wind Gusts)
# =========================================================
func _follow_ambient_ash() -> void:
	if not hodan:
		return
	var half_w: float = get_viewport().get_visible_rect().size.x * 0.5
	var follow_x := clampf(hodan.global_position.x, half_w, 1920.0 - half_w)
	if ash_particles:
		ash_particles.position.x = follow_x
	if spore_particles:
		spore_particles.position.x = follow_x


func _update_campfire_light() -> void:
	if not campfire_light:
		return
	var flicker := (
		sin(_time * 9.5) * 0.045
		+ sin(_time * 19.0 + 1.3) * 0.025
		+ sin(_time * 3.8) * 0.035
	)
	campfire_light.energy = 0.66 + flicker
	campfire_light.texture_scale = 1.14 + flicker * 0.22


func _update_wind_system(delta: float) -> void:
	_wind_cooldown -= delta
	if _wind_cooldown <= 0.0:
		_spawn_wind_gust()
		_wind_cooldown = randf_range(3.0, 6.2)

	_gust_strength = move_toward(_gust_strength, 0.0, delta * 0.55)

	if foliage_meadow and foliage_meadow.has_method(&"set_wind_gust"):
		foliage_meadow.call(&"set_wind_gust", _gust_strength)

	if hodan and hodan.has_method(&"set_wind_gust"):
		hodan.call(&"set_wind_gust", _gust_strength, 1.0)

	if ember_particles:
		ember_particles.gravity = Vector2(20.0 + _gust_strength * 44.0, -42.0)

	for i in range(_active_gusts.size() - 1, -1, -1):
		var g := _active_gusts[i]
		var raw_node: Variant = g["node"]
		if not is_instance_valid(raw_node):
			_active_gusts.remove_at(i)
			continue
		var spr := raw_node as Sprite2D
		spr.position.x += float(g["speed"]) * delta
		spr.position.y += sin(_time * 2.5 + float(g["phase"])) * 8.0 * delta


func _spawn_wind_gust() -> void:
	var spr := SpriteSheetAnimator.new()
	spr.texture = WIND_TEX
	spr.hframes = 8
	spr.fps = randf_range(7.5, 10.5)
	spr.loop = false
	spr.destroy_on_finish = true
	spr.modulate = Color(0.86, 0.88, 0.94, randf_range(0.36, 0.62))

	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	spr.material = mat

	var cam := get_viewport().get_camera_2d()
	var half_w: float = get_viewport().get_visible_rect().size.x * 0.5
	var center_x := cam.get_screen_center_position().x if cam else half_w
	var x_start := center_x + randf_range(-half_w + 20.0, 160.0)
	var y_pos := randf_range(-30.0, 315.0)
	spr.position = Vector2(x_start, y_pos)

	var s := randf_range(0.85, 1.2)
	spr.scale = Vector2(s, s)

	wind_layer.add_child(spr)
	_gust_strength = 1.0
	_active_gusts.append({
		"node": spr,
		"speed": randf_range(75.0, 125.0),
		"phase": randf_range(0.0, TAU)
	})
