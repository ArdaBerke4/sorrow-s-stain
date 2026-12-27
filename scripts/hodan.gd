extends CharacterBody2D
class_name HodanPlayer

@export var move_speed: float = 148.0
@export var stride_cycle_pixels: float = 144.0
@export var glide_speed: float = 215.0
@export var slide_speed: float = 385.0
@export var ground_accel: float = 640.0
@export var turn_accel: float = 1250.0
@export var ground_friction: float = 820.0
@export var air_accel: float = 820.0
@export var air_friction: float = 240.0
@export var jump_velocity: float = -505.0
@export var short_hop_velocity: float = -325.0
@export var gravity_rise: float = 980.0
@export var gravity_fall: float = 1140.0
@export var max_fall_speed: float = 470.0
@export var max_glide_fall_speed: float = 88.0
@export var glide_gravity: float = 340.0
@export var air_dive_speed: float = 690.0
@export var air_dive_forward_speed: float = 155.0

@export var run_start_duration: float = 0.095
@export var turn_duration: float = 0.135
@export var idle_turn_duration: float = 0.095
@export var slide_duration: float = 0.46
@export var slide_cooldown: float = 0.20
@export var jump_squat_duration: float = 0.072
@export var drop_through_duration: float = 0.22
@export var land_duration: float = 0.09
@export var coyote_time: float = 0.11
@export var jump_buffer_time: float = 0.12

@export var start_sitting: bool = true
@export var campfire_x: float = 422.0
@export var campfire_y: float = 388.0
@export var campfire_sit_range: float = 96.0
@export var camera_lookahead_x: float = 40.0

const TEX_IDLE      := preload("res://assets/sprites/hodan_idle_sheet.png")
const TEX_RUN_START := preload("res://assets/sprites/hodan_run_start_sheet.png")
const TEX_RUN       := preload("res://assets/sprites/hodan_run_sheet.png")
const TEX_TURN      := preload("res://assets/sprites/hodan_turn_sheet.png")
const TEX_SLIDE     := preload("res://assets/sprites/hodan_slide_sheet.png")
const TEX_SQUAT     := preload("res://assets/sprites/hodan_squat_sheet.png")
const TEX_RISE      := preload("res://assets/sprites/hodan_rise_sheet.png")
const TEX_FALL      := preload("res://assets/sprites/hodan_fall_sheet.png")
const TEX_GLIDE     := preload("res://assets/sprites/hodan_glide_sheet.png")
const TEX_DROP      := preload("res://assets/sprites/hodan_drop_sheet.png")
const TEX_LAND      := preload("res://assets/sprites/hodan_land_sheet.png")
const TEX_SIT       := preload("res://assets/sprites/hodan_sit_sheet.png")
const COMBAT_SCRIPT := preload("res://scripts/rope_sickle_combat.gd")

const PATH_BRANCH_UNTIE := "res://assets/sprites/hodan_branch_untie_sheet.png"
const PATH_PICKUP_BIND  := "res://assets/sprites/hodan_pickup_bind_sheet.png"
const PATH_WALK_WRAP    := "res://assets/sprites/hodan_walk_wrap_sheet.png"
const PATH_COMBAT_POSES := "res://assets/sprites/hodan_combat_poses_sheet.png"

# Pixel-exact hand/wrist anchor coordinates measured directly on the 8 hand-drawn 160x136 combat poses!
# 0:LowCoil  1:Thrust  2:TautWhipHold  3:YankRecoil  4:HighWindUp  5:ThrowRelease  6:AirPogo  7:LowSweep
const COMBAT_HAND_ANCHORS: Array[Vector2] = [
	Vector2(-18.0, -56.0),
	Vector2( 36.0, -68.0),
	Vector2( 36.0, -70.0),
	Vector2( 22.0, -64.0),
	Vector2(-20.0, -62.0),
	Vector2( 38.0, -67.0),
	Vector2( 20.0, -34.0),
	Vector2( 38.0, -40.0),
]

@onready var sprite: Sprite2D = $Sprite2D
@onready var col_shape: CollisionShape2D = $CollisionShape2D
@onready var camera: Camera2D = $Camera2D
@onready var wing_wind_left: CPUParticles2D = $WingWindLeft
@onready var wing_wind_right: CPUParticles2D = $WingWindRight

enum State {
	SIT,
	IDLE,
	RUN_START,
	RUN,
	RUN_STOP,
	TURN,
	SLIDE,
	JUMP_SQUAT,
	JUMP_RISE,
	JUMP_FALL,
	GLIDE,
	AIR_DIVE,
	DROP_THROUGH,
	LAND
}

var _state: State = State.IDLE
var _facing: int = 1
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _run_start_timer: float = 0.0
var _run_stop_timer: float = 0.0
var _turn_timer: float = 0.0
var _turn_total_duration: float = 0.135
var _turn_target_facing: int = 1
var _slide_timer: float = 0.0
var _slide_cooldown_timer: float = 0.0
var _slide_dust_timer: float = 0.0
var _glide_streak_timer: float = 0.0
var _dive_streak_timer: float = 0.0
var _squat_timer: float = 0.0
var _squat_short_hop: bool = false
var _drop_timer: float = 0.0
var _land_timer: float = 0.0
var _air_time: float = 0.0
var _was_on_floor: bool = true
var _is_slide_hitbox: bool = false

var _current_anim: String = ""
var _anim_timer: float = 0.0
var _anim_fps: float = 6.0
var _anim_loop: bool = true
var _anim_ping_pong: bool = false
var _anim_dir: int = 1
var _walk_distance: float = 0.0
var _prev_x: float = 0.0
var _cutscene_active: bool = false
var _combat: Node2D
var _tex_branch_untie: Texture2D
var _tex_pickup_bind: Texture2D
var _tex_walk_wrap: Texture2D
var _tex_combat_poses: Texture2D


static func _load_tex_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := ResourceLoader.load(res_path)
		if res is Texture2D:
			return res as Texture2D
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return null


func _ready() -> void:
	_prev_x = global_position.x
	_set_wing_wind_active(false)

	_tex_branch_untie = _load_tex_safe(PATH_BRANCH_UNTIE)
	_tex_pickup_bind  = _load_tex_safe(PATH_PICKUP_BIND)
	_tex_walk_wrap    = _load_tex_safe(PATH_WALK_WRAP)
	_tex_combat_poses = _load_tex_safe(PATH_COMBAT_POSES)

	_combat = COMBAT_SCRIPT.new()
	_combat.name = "RopeSickleCombat"
	add_child(_combat)

	if start_sitting:
		_state = State.SIT
		_facing = 1
		sprite.flip_h = false
		_set_anim("sit")
	else:
		_state = State.IDLE
		_set_anim("idle")


func set_cutscene_mode(active: bool) -> void:
	_cutscene_active = active
	if active:
		velocity = Vector2.ZERO
		_set_wing_wind_active(false)
		_set_slide_hitbox(false)


func unlock_rope_sickle() -> void:
	if _combat:
		_combat.set("weapon_unlocked", true)


func get_combat_hand_local() -> Vector2:
	var f_idx: int = sprite.frame
	if _combat and bool(_combat.call(&"is_busy")):
		f_idx = int(_combat.call(&"get_desired_anim_frame"))
	var idx: int = clampi(f_idx, 0, COMBAT_HAND_ANCHORS.size() - 1)
	var pt: Vector2 = COMBAT_HAND_ANCHORS[idx]
	return Vector2(pt.x * float(_facing), pt.y)


func pulse_sprite_squash(target_scale: Vector2) -> void:
	if not sprite:
		return
	sprite.scale = target_scale
	sprite.position.y = -64.0 * target_scale.y
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position:y", -64.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func cutscene_set_pose(anim_name: String, facing: int = 1, frame_override: int = -1) -> void:
	velocity = Vector2.ZERO
	_facing = facing
	sprite.flip_h = _facing < 0
	_set_anim(anim_name)
	if frame_override >= 0:
		_anim_fps = 0.0
		sprite.frame = clampi(frame_override, 0, maxi(0, sprite.hframes - 1))


func cutscene_walk_step(move_dx: float, delta: float, anim_name: String = "run") -> void:
	if absf(move_dx) > 0.001:
		_facing = 1 if move_dx > 0.0 else -1
		sprite.flip_h = _facing < 0
	velocity = Vector2(move_dx / maxf(0.001, delta), 0.0)
	global_position.x += move_dx
	_set_anim(anim_name)
	_walk_distance += absf(move_dx)
	var px_per_frame := maxf(4.0, stride_cycle_pixels / float(maxi(1, sprite.hframes)))
	while _walk_distance >= px_per_frame:
		_walk_distance -= px_per_frame
		sprite.frame = (sprite.frame + 1) % maxi(1, sprite.hframes)


func cutscene_sit_at_campfire() -> void:
	_state = State.SIT
	velocity = Vector2.ZERO
	_facing = 1
	sprite.flip_h = false
	_set_anim("sit")


func apply_pogo_bounce() -> void:
	velocity.y = -420.0
	_state = State.JUMP_RISE
	_coyote_timer = 0.0
	_air_time = 0.0
	_set_anim("rise")
	_spawn_dust("jump")


func _physics_process(delta: float) -> void:
	if _cutscene_active:
		_tick_anim(delta)
		if _combat:
			_combat.call(&"tick_combat", delta, self, _facing, false, false, false)
		return

	var dir := Input.get_axis("move_left", "move_right")
	var jump_pressed := Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("move_up")
	var jump_held := Input.is_action_pressed("jump") or Input.is_action_pressed("move_up")
	var jump_released := Input.is_action_just_released("jump") or Input.is_action_just_released("move_up")
	var down_pressed := Input.is_action_just_pressed("move_down")
	var down_held := Input.is_action_pressed("move_down")
	var interact_pressed := Input.is_action_just_pressed("interact")
	var light_attack_pressed := Input.is_action_just_pressed("attack_light")
	var throw_attack_pressed := Input.is_action_just_pressed("attack_throw")

	# Grapple pull overrides standard movement while zipping along the taut rope!
	if _combat and bool(_combat.call(&"is_grappling")):
		_set_wing_wind_active(false)
		velocity = _combat.call(&"get_grapple_velocity", global_position)
		move_and_slide()
		_set_anim("rise")
		_combat.call(&"tick_combat", delta, self, _facing, true, false, false)
		_update_camera_lookahead(delta)
		return

	# Process Rope-Sickle Combat Inputs (LMB: 3-hit combo, RMB: aimed extended throw)
	if _combat:
		if throw_attack_pressed:
			if _state == State.SIT:
				_state = State.IDLE
				_set_anim("idle")
			var new_f: int = int(_combat.call(&"request_rope_throw", self, get_global_mouse_position()))
			if new_f != 0:
				_facing = new_f
				sprite.flip_h = _facing < 0
				if not is_on_floor():
					velocity.y = minf(velocity.y, 40.0)
		elif light_attack_pressed:
			if _state == State.SIT:
				_state = State.IDLE
				_set_anim("idle")
			if absf(dir) > 0.15 and _state != State.SLIDE:
				_facing = 1 if dir > 0.0 else -1
				sprite.flip_h = _facing < 0
			_combat.call(&"request_light_attack", self, _facing, not is_on_floor(), down_held, _state == State.SLIDE)
		_combat.call(&"tick_combat", delta, self, _facing, not is_on_floor(), down_held, _state == State.SLIDE)

	_slide_cooldown_timer = maxf(0.0, _slide_cooldown_timer - delta)
	if jump_pressed:
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	# ---------------------------------------------------------
	# 1. SITTING BY CAMPFIRE
	# ---------------------------------------------------------
	if _state == State.SIT:
		_set_wing_wind_active(false)
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
		if not is_on_floor():
			velocity.y = minf(velocity.y + gravity_fall * delta, max_fall_speed)
		elif velocity.y > 0.0:
			velocity.y = 0.0
		move_and_slide()

		if absf(dir) > 0.1:
			_facing = 1 if dir > 0.0 else -1
			sprite.flip_h = _facing < 0
			_begin_run_start()
		elif _jump_buffer_timer > 0.0 and is_on_floor():
			_begin_jump_squat()
		else:
			_set_anim("sit")
			_tick_anim(delta)
			_update_camera_lookahead(delta)
			return

	# ---------------------------------------------------------
	# 2. SLIDE STATE (running + S -> Blasphemous low ground slide!)
	# ---------------------------------------------------------
	if _state == State.SLIDE:
		_set_wing_wind_active(false)
		_slide_timer -= delta
		_slide_dust_timer -= delta

		# Smooth speed decay through the slide (fast entry -> smooth recovery)
		var slide_progress := 1.0 - clampf(_slide_timer / slide_duration, 0.0, 1.0)
		var target_vx := float(_facing) * lerpf(slide_speed, move_speed * 0.55, slide_progress)
		velocity.x = move_toward(velocity.x, target_vx, 1600.0 * delta)

		if not is_on_floor():
			velocity.y = minf(velocity.y + gravity_fall * delta, max_fall_speed)
		elif velocity.y > 0.0:
			velocity.y = 0.0
		move_and_slide()

		# Drive 3-frame slide animation cleanly (frames 0-1 sliding low, frame 2 rising recovery!)
		_set_anim("slide")
		if slide_progress < 0.36:
			sprite.frame = 0
		elif slide_progress < 0.76:
			sprite.frame = 1
		else:
			sprite.frame = 2

		# Emit ground dirt/ash trail while sliding low
		if is_on_floor() and slide_progress < 0.78 and _slide_dust_timer <= 0.0:
			_slide_dust_timer = 0.065
			_spawn_dust("slide")

		# Allow responsive jump-cancel out of slide!
		if _jump_buffer_timer > 0.0 and is_on_floor():
			_set_slide_hitbox(false)
			_begin_jump_squat()
			_update_camera_lookahead(delta)
			return

		# Exit slide cleanly
		if _slide_timer <= 0.0 or not is_on_floor():
			_set_slide_hitbox(false)
			_slide_cooldown_timer = slide_cooldown
			if not is_on_floor():
				_state = State.JUMP_FALL
			elif absf(dir) > 0.1:
				_state = State.RUN
			else:
				_state = State.IDLE
		_update_camera_lookahead(delta)
		return

	# ---------------------------------------------------------
	# 2B. AIR DIVE STATE (mid-air / glide + S -> rapid dive into automatic ground slide!)
	# ---------------------------------------------------------
	if _state == State.AIR_DIVE:
		_set_wing_wind_active(false)
		if absf(dir) > 0.1:
			_facing = 1 if dir > 0.0 else -1
			sprite.flip_h = _facing < 0
		velocity.x = move_toward(velocity.x, float(_facing) * air_dive_forward_speed, 900.0 * delta)
		velocity.y = move_toward(velocity.y, air_dive_speed, 3200.0 * delta)
		move_and_slide()

		_set_anim("drop")
		_tick_anim(delta)

		_dive_streak_timer -= delta
		if _dive_streak_timer <= 0.0:
			_dive_streak_timer = 0.055
			if has_node("/root/GameFeel"):
				var off := Vector2(randf_range(-12.0, 12.0), randf_range(-90.0, -50.0))
				get_node("/root/GameFeel").spawn_wing_wind_streak(get_parent(), global_position + off, _facing)

		# Impact! Immediately chain into a high-momentum ground slide!
		if is_on_floor():
			_air_time = 0.0
			_spawn_dust("land")
			if has_node("/root/GameFeel"):
				get_node("/root/GameFeel").shake_camera(2.6, 0.12)
			_begin_slide(1.16)
		_update_camera_lookahead(delta)
		return

	# Trigger AIR DIVE when pressing S while airborne or gliding!
	if down_pressed and not is_on_floor() and _state in [State.JUMP_RISE, State.JUMP_FALL, State.GLIDE]:
		if absf(dir) > 0.1:
			_facing = 1 if dir > 0.0 else -1
			sprite.flip_h = _facing < 0
		_begin_air_dive()
		_update_camera_lookahead(delta)
		return

	# ---------------------------------------------------------
	# 3. GROUNDED S / E TRIGGERS
	#    - S while standing still on an elevated stone ledge -> sleek DROP_THROUGH dive
	#    - S from Idle, Run, Turn, Land -> immediate SLIDE/DASH in facing direction!
	#    - E near campfire -> sit down by the fire
	# ---------------------------------------------------------
	if down_pressed and is_on_floor() and _state in [State.IDLE, State.RUN_START, State.RUN, State.RUN_STOP, State.TURN, State.LAND]:
		# Standing still on an elevated stone ledge -> sleek DROP_THROUGH dive!
		if global_position.y < campfire_y - 24.0 and absf(velocity.x) < 40.0 and absf(dir) < 0.2:
			_begin_drop_through()
			_update_camera_lookahead(delta)
			return
		# Otherwise (including directly from IDLE!) -> dash-slide in facing direction!
		elif _slide_cooldown_timer <= 0.0:
			if absf(dir) > 0.1:
				_facing = 1 if dir > 0.0 else -1
				sprite.flip_h = _facing < 0
			_begin_slide()
			_update_camera_lookahead(delta)
			return

	if interact_pressed and is_on_floor() and _state in [State.IDLE, State.RUN_START, State.RUN, State.LAND]:
		if absf(global_position.x - campfire_x) <= campfire_sit_range and global_position.y >= campfire_y - 24.0:
			_sit_by_fire()
			return

	# Coyote time
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	# ---------------------------------------------------------
	# 4. JUMP ANTICIPATION (Crouch -> Launch!)
	# ---------------------------------------------------------
	if _state == State.JUMP_SQUAT:
		_set_wing_wind_active(false)
		_squat_timer -= delta
		if not jump_held:
			_squat_short_hop = true

		if absf(dir) > 0.05:
			_facing = 1 if dir > 0.0 else -1
			sprite.flip_h = _facing < 0
			velocity.x = move_toward(velocity.x, dir * move_speed * 0.78, ground_accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * 0.8 * delta)

		if not is_on_floor():
			velocity.y = minf(velocity.y + gravity_fall * delta, max_fall_speed)
		elif velocity.y > 0.0:
			velocity.y = 0.0
		move_and_slide()

		_set_anim("squat")
		_tick_anim(delta)

		if _squat_timer <= 0.0:
			velocity.y = short_hop_velocity if _squat_short_hop else jump_velocity
			_state = State.JUMP_RISE
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			_air_time = 0.0
			_was_on_floor = true
			_set_anim("rise")
			_spawn_dust("jump")
			move_and_slide()
		_update_camera_lookahead(delta)
		return

	# Trigger jump anticipation
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and _state != State.DROP_THROUGH:
		_begin_jump_squat()
		_update_camera_lookahead(delta)
		return

	# ---------------------------------------------------------
	# 5. AIRBORNE GLIDE CHECK & GRAVITY
	#    Holding Jump (W / Space) while descending activates Angel-Wing Glide!
	# ---------------------------------------------------------
	var is_gliding := false
	if not is_on_floor():
		_air_time += delta
		if _state != State.DROP_THROUGH and jump_held and velocity.y > 10.0:
			is_gliding = true
			velocity.y = move_toward(velocity.y, max_glide_fall_speed, glide_gravity * 2.4 * delta)
		else:
			var g := gravity_rise if velocity.y < 0.0 else gravity_fall
			velocity.y = minf(velocity.y + g * delta, max_fall_speed)
	elif velocity.y > 0.0:
		velocity.y = 0.0

	# Variable jump height on early release
	if jump_released and velocity.y < -140.0:
		velocity.y *= 0.54

	# ---------------------------------------------------------
	# 6. HORIZONTAL MOVEMENT + SMOOTH LEFT <-> RIGHT TURNAROUND
	# ---------------------------------------------------------
	var combat_locked: bool = (_combat != null and bool(_combat.call(&"is_busy")))
	if absf(dir) > 0.05:
		var combat_speed_mult: float = 1.0
		if combat_locked and is_on_floor():
			combat_speed_mult = float(_combat.call(&"get_movement_speed_scale"))
		var top_speed := (glide_speed if is_gliding else move_speed) * combat_speed_mult
		var target_vx := dir * top_speed
		var new_facing := 1 if dir > 0.0 else -1
		var is_reversing_facing := (new_facing != _facing)
		var is_turning := (absf(velocity.x) > 15.0) and (signf(dir) != signf(velocity.x))

		# Trigger smooth turnaround pivot on ANY left <-> right reversal on the ground
		# (locked cleanly while committed to a heavy whip swing!)
		if not combat_locked and is_on_floor() and is_reversing_facing and _state in [State.IDLE, State.RUN_START, State.RUN, State.RUN_STOP, State.LAND]:
			_state = State.TURN
			_turn_target_facing = new_facing
			var fast_turn := absf(velocity.x) > 65.0
			_turn_total_duration = turn_duration if fast_turn else idle_turn_duration
			_turn_timer = _turn_total_duration
			_set_anim("turn")
			if fast_turn:
				_spawn_dust("turn")
		elif not combat_locked and _state == State.TURN and new_facing != _turn_target_facing:
			# Allow re-reversing cleanly mid-turn
			_turn_target_facing = new_facing
			_turn_timer = _turn_total_duration

		var accel: float
		if is_on_floor():
			accel = turn_accel if is_turning else ground_accel
		else:
			accel = air_accel * (1.25 if is_turning else 1.0)
		velocity.x = move_toward(velocity.x, target_vx, accel * delta)

		if not combat_locked:
			if _state == State.TURN:
				# Flip sprite right at the midpoint of the 3-frame cloak-whip pivot!
				if _turn_timer <= _turn_total_duration * 0.5:
					_facing = _turn_target_facing
					sprite.flip_h = _facing < 0
			else:
				_facing = new_facing
				sprite.flip_h = _facing < 0
	else:
		var decel := ground_friction if is_on_floor() else air_friction
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)

	_was_on_floor = is_on_floor()
	var before_move_x := global_position.x
	move_and_slide()
	var moved_x := absf(global_position.x - before_move_x)

	# Landing detection
	if is_on_floor() and not _was_on_floor and _air_time > 0.14:
		_land_timer = land_duration
		_air_time = 0.0
		_state = State.LAND
		_spawn_dust("land")
	elif is_on_floor():
		_air_time = 0.0

	# ---------------------------------------------------------
	# 7. STATE & ANIMATION SELECTION + WING WIND VFX
	# ---------------------------------------------------------
	var combat_anim: String = ""
	if _combat and bool(_combat.call(&"is_busy")) and _state != State.SLIDE:
		combat_anim = str(_combat.call(&"get_desired_anim_name"))

	if combat_anim != "":
		_set_wing_wind_active(false)
		_set_anim(combat_anim)
		sprite.frame = clampi(int(_combat.call(&"get_desired_anim_frame")), 0, maxi(0, sprite.hframes - 1))
	elif not is_on_floor():
		if _state == State.DROP_THROUGH:
			_set_wing_wind_active(false)
			_drop_timer -= delta
			_set_anim("drop")
			_tick_anim(delta)
			if _drop_timer <= 0.0:
				_state = State.JUMP_FALL
		elif is_gliding:
			_state = State.GLIDE
			_set_anim("glide")
			_tick_anim(delta)
			_set_wing_wind_active(true)
			_tick_glide_wind_streaks(delta)
		elif velocity.y < -45.0:
			_set_wing_wind_active(false)
			_state = State.JUMP_RISE
			_set_anim("rise")
			var t := clampf(1.0 - (absf(velocity.y) / absf(jump_velocity)), 0.0, 0.99)
			sprite.frame = mini(2, int(t * 3.0))
		else:
			_set_wing_wind_active(false)
			_state = State.JUMP_FALL
			# Gentle forward tilt glide pose if moving briskly horizontally, else wide vertical fall!
			if absf(velocity.x) > 135.0:
				_set_anim("glide")
			else:
				_set_anim("fall")
			_tick_anim(delta)
	else:
		_set_wing_wind_active(false)
		if _state == State.TURN:
			_turn_timer -= delta
			_set_anim("turn")
			var turn_prog := 1.0 - clampf(_turn_timer / maxf(0.01, _turn_total_duration), 0.0, 1.0)
			if turn_prog < 0.34:
				sprite.frame = 0
			elif turn_prog < 0.68:
				sprite.frame = 1
			else:
				sprite.frame = 2
			if _turn_timer <= _turn_total_duration * 0.5:
				_facing = _turn_target_facing
				sprite.flip_h = _facing < 0
			if _turn_timer <= 0.0:
				_facing = _turn_target_facing
				sprite.flip_h = _facing < 0
				_state = State.RUN if absf(velocity.x) > 14.0 else State.IDLE
		elif _state == State.LAND:
			_land_timer -= delta
			_set_anim("land")
			_tick_anim(delta)
			if _land_timer <= 0.0 or absf(dir) > 0.3:
				if absf(velocity.x) > 18.0:
					_begin_run_start()
				else:
					_state = State.IDLE
		elif _state == State.RUN_START:
			_run_start_timer -= delta
			_set_anim("run_start")
			_tick_anim(delta)
			if absf(velocity.x) < 10.0 and absf(dir) < 0.05:
				_begin_run_stop()
			elif _run_start_timer <= 0.0:
				_state = State.RUN
		elif _state == State.RUN_STOP:
			_run_stop_timer -= delta
			_set_anim("run_stop")
			_tick_anim(delta)
			if absf(dir) > 0.15:
				_begin_run_start()
			elif _run_stop_timer <= 0.0:
				_state = State.IDLE
		elif absf(velocity.x) > 10.0:
			if _state == State.IDLE:
				_begin_run_start()
			else:
				_state = State.RUN
				_set_anim("run")
				# Lock walk frames 1:1 to REAL horizontal pixels moved on the floor!
				_walk_distance += moved_x
				var px_per_frame := maxf(4.0, stride_cycle_pixels / float(sprite.hframes))
				while _walk_distance >= px_per_frame:
					_walk_distance -= px_per_frame
					sprite.frame = (sprite.frame + 1) % sprite.hframes
		else:
			if _state == State.RUN:
				_begin_run_stop()
			else:
				_state = State.IDLE
				_set_anim("idle")
				_tick_anim(delta)

	_update_camera_lookahead(delta)


func _begin_run_start() -> void:
	_state = State.RUN_START
	_run_start_timer = run_start_duration
	_set_anim("run_start")


func _begin_run_stop() -> void:
	_state = State.RUN_STOP
	_run_stop_timer = 0.085
	_set_anim("run_stop")


func _begin_slide(speed_mult: float = 1.0) -> void:
	_state = State.SLIDE
	_slide_timer = slide_duration
	_slide_dust_timer = 0.0
	velocity.x = float(_facing) * slide_speed * speed_mult
	_set_slide_hitbox(true)
	_set_anim("slide")
	_spawn_dust("slide")


func _begin_air_dive() -> void:
	_state = State.AIR_DIVE
	_dive_streak_timer = 0.0
	_coyote_timer = 0.0
	velocity.y = maxf(velocity.y, air_dive_speed * 0.72)
	velocity.x = float(_facing) * air_dive_forward_speed
	_set_anim("drop")
	_spawn_dust("drop")


func _set_slide_hitbox(sliding: bool) -> void:
	if _is_slide_hitbox == sliding or not col_shape:
		return
	_is_slide_hitbox = sliding
	var rect := col_shape.shape as RectangleShape2D
	if not rect:
		return
	if sliding:
		rect.size = Vector2(32, 42)
		col_shape.position = Vector2(0, -21)
	else:
		rect.size = Vector2(24, 78)
		col_shape.position = Vector2(0, -39)


func _sit_by_fire() -> void:
	_state = State.SIT
	velocity = Vector2.ZERO
	_facing = -1 if global_position.x > campfire_x else 1
	sprite.flip_h = _facing < 0
	_set_anim("sit")


func _begin_jump_squat() -> void:
	_state = State.JUMP_SQUAT
	_squat_timer = jump_squat_duration
	_squat_short_hop = false
	_jump_buffer_timer = 0.0
	_set_anim("squat")


func _begin_drop_through() -> void:
	_state = State.DROP_THROUGH
	_drop_timer = drop_through_duration
	_coyote_timer = 0.0
	_air_time = 0.16
	_was_on_floor = false
	position.y += 4.0
	velocity.y = 125.0
	_set_anim("drop")
	_spawn_dust("drop")
	move_and_slide()


func _set_wing_wind_active(active: bool) -> void:
	if wing_wind_left:
		wing_wind_left.position = Vector2(-34.0 * float(_facing), -92.0)
		wing_wind_left.direction = Vector2(-float(_facing), -0.22)
		wing_wind_left.emitting = active
	if wing_wind_right:
		wing_wind_right.position = Vector2(26.0 * float(_facing), -86.0)
		wing_wind_right.direction = Vector2(-float(_facing), -0.18)
		wing_wind_right.emitting = active


func _tick_glide_wind_streaks(delta: float) -> void:
	_glide_streak_timer -= delta
	if _glide_streak_timer <= 0.0:
		_glide_streak_timer = randf_range(0.09, 0.16)
		if has_node("/root/GameFeel"):
			var gf := get_node("/root/GameFeel")
			var tip_off := Vector2(randf_range(-38.0, -20.0) * float(_facing), randf_range(-100.0, -76.0))
			gf.spawn_wing_wind_streak(get_parent(), global_position + tip_off, _facing)


func _spawn_dust(kind: String) -> void:
	if has_node("/root/GameFeel"):
		get_node("/root/GameFeel").spawn_dust_puff(get_parent(), global_position, kind, _facing)


func _update_camera_lookahead(delta: float) -> void:
	if not camera:
		return
	var target_x := float(_facing) * camera_lookahead_x
	if _state == State.SIT:
		target_x = 46.0
	elif _state == State.SLIDE or _state == State.GLIDE:
		target_x = float(_facing) * (camera_lookahead_x + 18.0)
	camera.position.x = lerpf(camera.position.x, target_x, 3.8 * delta)


func _set_anim(anim_name: String) -> void:
	if _current_anim == anim_name:
		return
	_current_anim = anim_name
	_anim_timer = 0.0
	sprite.frame = 0
	_anim_loop = true
	_anim_ping_pong = false
	_anim_dir = 1

	match anim_name:
		"idle":
			sprite.texture = TEX_IDLE
			sprite.hframes = 4
			_anim_fps = 4.6
			_anim_ping_pong = true
		"run_start":
			sprite.texture = TEX_RUN_START
			sprite.hframes = 2
			_anim_fps = 16.0
			_anim_loop = false
		"run_stop":
			# Plays run_start in reverse (frame 1 -> 0) for a silky stop into Idle!
			sprite.texture = TEX_RUN_START
			sprite.hframes = 2
			sprite.frame = 1
			_anim_dir = -1
			_anim_fps = 18.0
			_anim_loop = false
		"run":
			sprite.texture = TEX_RUN
			sprite.hframes = 8
			_anim_fps = 0.0
			_walk_distance = 0.0
		"turn":
			sprite.texture = TEX_TURN
			sprite.hframes = 3
			_anim_fps = 0.0
			_anim_loop = false
		"slide":
			sprite.texture = TEX_SLIDE
			sprite.hframes = 3
			_anim_fps = 0.0
			_anim_loop = false
		"squat":
			sprite.texture = TEX_SQUAT
			sprite.hframes = 2
			_anim_fps = 24.0
			_anim_loop = false
		"rise":
			sprite.texture = TEX_RISE
			sprite.hframes = 3
			_anim_fps = 0.0
			_anim_loop = false
		"fall":
			sprite.texture = TEX_FALL
			sprite.hframes = 3
			_anim_fps = 7.5
			_anim_ping_pong = true
		"glide":
			sprite.texture = TEX_GLIDE
			sprite.hframes = 4
			_anim_fps = 8.5
			_anim_ping_pong = true
		"drop":
			sprite.texture = TEX_DROP
			sprite.hframes = 3
			_anim_fps = 12.0
			_anim_loop = false
		"land":
			sprite.texture = TEX_LAND
			sprite.hframes = 2
			_anim_fps = 20.0
			_anim_loop = false
		"sit":
			sprite.texture = TEX_SIT
			sprite.hframes = 4
			_anim_fps = 3.8
			_anim_ping_pong = true
		"branch_untie":
			sprite.texture = _tex_branch_untie
			sprite.hframes = 6
			_anim_fps = 0.0
			_anim_loop = false
		"pickup_bind":
			sprite.texture = _tex_pickup_bind
			sprite.hframes = 6
			_anim_fps = 0.0
			_anim_loop = false
		"walk_wrap":
			sprite.texture = _tex_walk_wrap
			sprite.hframes = 8
			_anim_fps = 0.0
			_walk_distance = 0.0
		"combat_poses":
			sprite.texture = _tex_combat_poses
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false


func _tick_anim(delta: float) -> void:
	if _anim_fps <= 0.0 or sprite.hframes <= 1:
		return
	_anim_timer += delta
	var step := 1.0 / _anim_fps
	while _anim_timer >= step:
		_anim_timer -= step
		if _anim_ping_pong:
			var next_f := sprite.frame + _anim_dir
			if next_f >= sprite.hframes:
				_anim_dir = -1
				next_f = maxi(0, sprite.hframes - 2)
			elif next_f < 0:
				_anim_dir = 1
				next_f = mini(sprite.hframes - 1, 1)
			sprite.frame = next_f
		elif _anim_dir < 0:
			if sprite.frame > 0:
				sprite.frame -= 1
			elif _anim_loop:
				sprite.frame = sprite.hframes - 1
		else:
			if sprite.frame + 1 < sprite.hframes:
				sprite.frame += 1
			elif _anim_loop:
				sprite.frame = 0
