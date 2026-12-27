extends CharacterBody2D
class_name HodanPlayer

@export var move_speed: float = 158.0
@export var stride_cycle_pixels: float = 88.0
@export var sprint_speed: float = 278.0
@export var sprint_stride_pixels: float = 132.0
@export var glide_speed: float = 235.0
@export var max_momentum_speed: float = 540.0
@export var slide_speed: float = 475.0
@export var slide_jump_boost: float = 1.04
@export var slide_jump_min_speed: float = 365.0
@export var ground_accel: float = 680.0
@export var turn_accel: float = 1320.0
@export var ground_friction: float = 840.0
@export var air_accel: float = 860.0
@export var air_friction: float = 230.0
@export var air_momentum_drag: float = 72.0
@export var glide_momentum_drag: float = 26.0
@export var jump_velocity: float = -505.0
@export var short_hop_velocity: float = -325.0
@export var gravity_rise: float = 980.0
@export var gravity_fall: float = 1140.0
@export var max_fall_speed: float = 470.0
@export var max_glide_fall_speed: float = 88.0
@export var min_glide_fall_speed: float = 38.0
@export var glide_gravity: float = 340.0
@export var air_dive_speed: float = 690.0
@export var air_dive_forward_speed: float = 165.0

@export var run_start_duration: float = 0.11
@export var turn_duration: float = 0.145
@export var idle_turn_duration: float = 0.105
@export var slide_duration: float = 0.55
@export var slide_cooldown: float = 0.18
@export var slide_to_sprint_duration: float = 0.20
@export var sprint_stop_duration: float = 0.16
@export var jump_squat_duration: float = 0.072
@export var drop_through_duration: float = 0.22
@export var land_duration: float = 0.09
@export var coyote_time: float = 0.11
@export var jump_buffer_time: float = 0.12

@export var start_sitting: bool = true
@export var campfire_x: float = 422.0
@export var campfire_y: float = 388.0
@export var campfire_sit_range: float = 96.0
@export var camera_lookahead_x: float = 42.0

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

const PATH_SPRINT           := "res://assets/sprites/hodan_sprint_sheet.png"
const PATH_SPRINT_SPIN      := "res://assets/sprites/hodan_sprint_spin_sheet.png"
const PATH_SPRINT_SPIN_L    := "res://assets/sprites/hodan_sprint_spin_left_sheet.png"
const PATH_DASH_TO_SPRINT   := "res://assets/sprites/hodan_dash_to_sprint_sheet.png"
const PATH_IDLE_SPIN        := "res://assets/sprites/hodan_idle_spin_sheet.png"
const PATH_IDLE_SPIN_L      := "res://assets/sprites/hodan_idle_spin_left_sheet.png"
const PATH_WALK_SPIN        := "res://assets/sprites/hodan_walk_spin_sheet.png"
const PATH_WALK_SPIN_L      := "res://assets/sprites/hodan_walk_spin_left_sheet.png"
const PATH_GLIDE_SPIN       := "res://assets/sprites/hodan_glide_spin_sheet.png"
const PATH_GLIDE_SPIN_L     := "res://assets/sprites/hodan_glide_spin_left_sheet.png"
const PATH_FALL_SPIN        := "res://assets/sprites/hodan_fall_spin_sheet.png"
const PATH_FALL_SPIN_L      := "res://assets/sprites/hodan_fall_spin_left_sheet.png"
const PATH_SLIDE_SPIN       := "res://assets/sprites/hodan_slide_spin_sheet.png"
const PATH_SLIDE_SPIN_L     := "res://assets/sprites/hodan_slide_spin_left_sheet.png"
const PATH_BRANCH_UNTIE     := "res://assets/sprites/hodan_branch_untie_sheet.png"
const PATH_PICKUP_BIND      := "res://assets/sprites/hodan_pickup_bind_sheet.png"
const PATH_WALK_WRAP        := "res://assets/sprites/hodan_walk_wrap_sheet.png"
const PATH_COMBAT_POSES     := "res://assets/sprites/hodan_combat_poses_sheet.png"
const PATH_WHIP_1           := "res://assets/sprites/hodan_whip1_sheet.png"
const PATH_WHIP_1_L         := "res://assets/sprites/hodan_whip1_left_sheet.png"
const PATH_WHIP_2           := "res://assets/sprites/hodan_whip2_sheet.png"
const PATH_WHIP_2_L         := "res://assets/sprites/hodan_whip2_left_sheet.png"
const PATH_WHIP_3           := "res://assets/sprites/hodan_whip3_sheet.png"
const PATH_WHIP_3_L         := "res://assets/sprites/hodan_whip3_left_sheet.png"
const PATH_AIR_WHIP         := "res://assets/sprites/hodan_air_whip_sheet.png"
const PATH_AIR_WHIP_L       := "res://assets/sprites/hodan_air_whip_left_sheet.png"
const PATH_CHARGE_WHIP      := "res://assets/sprites/hodan_charge_whip_sheet.png"
const PATH_CHARGE_WHIP_L    := "res://assets/sprites/hodan_charge_whip_left_sheet.png"

# Exact pixel-measured right-fist coordinates on every 128x128 compact 70px Isadora's Edge V4 sheet (both R and native L)!
const ANIM_HAND_ANCHORS := {
	"whip1": [
		Vector2(-17.0, -35.0), Vector2(-17.0, -41.0), Vector2(23.0, -35.0), Vector2(31.0, -39.0),
		Vector2(33.0, -39.0), Vector2(17.0, -37.0), Vector2(-3.0, -37.0), Vector2(-9.0, -35.0),
	],
	"whip1_left": [
		Vector2(19.0, -35.0), Vector2(19.0, -41.0), Vector2(-23.0, -35.0), Vector2(-29.0, -39.0),
		Vector2(-31.0, -39.0), Vector2(-17.0, -37.0), Vector2(5.0, -37.0), Vector2(11.0, -35.0),
	],
	"whip2": [
		Vector2(-11.0, -19.0), Vector2(9.0, -17.0), Vector2(25.0, -39.0), Vector2(29.0, -51.0),
		Vector2(27.0, -57.0), Vector2(15.0, -41.0), Vector2(-1.0, -37.0), Vector2(-9.0, -35.0),
	],
	"whip2_left": [
		Vector2(11.0, -19.0), Vector2(-5.0, -17.0), Vector2(-21.0, -39.0), Vector2(-27.0, -51.0),
		Vector2(-23.0, -57.0), Vector2(-15.0, -41.0), Vector2(3.0, -37.0), Vector2(11.0, -35.0),
	],
	"whip3": [
		Vector2(-21.0, -39.0), Vector2(-19.0, -41.0), Vector2(27.0, -35.0), Vector2(37.0, -39.0),
		Vector2(33.0, -39.0), Vector2(13.0, -37.0), Vector2(-5.0, -37.0), Vector2(-9.0, -35.0),
	],
	"whip3_left": [
		Vector2(23.0, -39.0), Vector2(21.0, -41.0), Vector2(-27.0, -35.0), Vector2(-35.0, -39.0),
		Vector2(-31.0, -39.0), Vector2(-9.0, -37.0), Vector2(7.0, -37.0), Vector2(11.0, -35.0),
	],
	"air_whip": [
		Vector2(-17.0, -49.0), Vector2(-19.0, -51.0), Vector2(23.0, -47.0), Vector2(33.0, -47.0),
		Vector2(31.0, -47.0), Vector2(11.0, -45.0), Vector2(-1.0, -39.0), Vector2(-7.0, -33.0),
	],
	"air_whip_left": [
		Vector2(17.0, -49.0), Vector2(19.0, -51.0), Vector2(-23.0, -47.0), Vector2(-29.0, -47.0),
		Vector2(-27.0, -47.0), Vector2(-11.0, -45.0), Vector2(3.0, -39.0), Vector2(9.0, -33.0),
	],
	"charge_whip": [
		Vector2(-19.0, -41.0), Vector2(-19.0, -41.0), Vector2(27.0, -35.0), Vector2(27.0, -35.0),
		Vector2(37.0, -39.0), Vector2(13.0, -37.0), Vector2(29.0, -51.0), Vector2(11.0, -43.0),
	],
	"charge_whip_left": [
		Vector2(21.0, -41.0), Vector2(21.0, -41.0), Vector2(-27.0, -35.0), Vector2(-27.0, -35.0),
		Vector2(-35.0, -39.0), Vector2(-9.0, -37.0), Vector2(-27.0, -51.0), Vector2(-7.0, -43.0),
	],
	"combat_poses": [
		Vector2(-19.0, -41.0), Vector2(27.0, -35.0), Vector2(37.0, -39.0), Vector2(13.0, -37.0),
		Vector2(-17.0, -49.0), Vector2(33.0, -47.0), Vector2(9.0, -31.0), Vector2(17.0, -23.0),
	],
	"idle_spin": [
		Vector2(9.0, -35.0), Vector2(7.0, -33.0), Vector2(5.0, -31.0), Vector2(3.0, -33.0),
		Vector2(1.0, -35.0), Vector2(3.0, -37.0), Vector2(5.0, -39.0), Vector2(7.0, -37.0),
	],
	"idle_spin_left": [
		Vector2(-21.0, -37.0), Vector2(-19.0, -35.0), Vector2(-17.0, -33.0), Vector2(-15.0, -35.0),
		Vector2(-13.0, -37.0), Vector2(-15.0, -39.0), Vector2(-17.0, -41.0), Vector2(-19.0, -39.0),
	],
	"walk_spin": [
		Vector2(11.0, -33.0), Vector2(11.0, -29.0), Vector2(11.0, -29.0), Vector2(11.0, -33.0),
		Vector2(11.0, -37.0), Vector2(11.0, -35.0), Vector2(11.0, -33.0), Vector2(11.0, -29.0),
		Vector2(11.0, -29.0), Vector2(11.0, -33.0), Vector2(11.0, -37.0), Vector2(11.0, -35.0),
	],
	"walk_spin_left": [
		Vector2(-21.0, -33.0), Vector2(-23.0, -29.0), Vector2(-19.0, -29.0), Vector2(-23.0, -33.0),
		Vector2(-21.0, -37.0), Vector2(-21.0, -35.0), Vector2(-21.0, -33.0), Vector2(-23.0, -29.0),
		Vector2(-19.0, -29.0), Vector2(-23.0, -33.0), Vector2(-21.0, -37.0), Vector2(-21.0, -35.0),
	],
	"sprint_spin": [
		Vector2(13.0, -29.0), Vector2(13.0, -25.0), Vector2(13.0, -25.0), Vector2(13.0, -29.0),
		Vector2(13.0, -33.0), Vector2(13.0, -33.0), Vector2(13.0, -29.0), Vector2(13.0, -25.0),
		Vector2(13.0, -25.0), Vector2(13.0, -29.0), Vector2(13.0, -33.0), Vector2(13.0, -33.0),
	],
	"sprint_spin_left": [
		Vector2(-23.0, -29.0), Vector2(-23.0, -25.0), Vector2(-23.0, -25.0), Vector2(-23.0, -29.0),
		Vector2(-23.0, -33.0), Vector2(-23.0, -33.0), Vector2(-23.0, -29.0), Vector2(-23.0, -25.0),
		Vector2(-23.0, -25.0), Vector2(-23.0, -29.0), Vector2(-23.0, -33.0), Vector2(-23.0, -33.0),
	],
	"glide_spin": [
		Vector2(15.0, -43.0), Vector2(15.0, -39.0), Vector2(11.0, -39.0), Vector2(7.0, -39.0),
		Vector2(7.0, -43.0), Vector2(7.0, -47.0), Vector2(11.0, -47.0), Vector2(15.0, -47.0),
	],
	"glide_spin_left": [
		Vector2(-23.0, -43.0), Vector2(-23.0, -39.0), Vector2(-19.0, -39.0), Vector2(-15.0, -39.0),
		Vector2(-15.0, -43.0), Vector2(-15.0, -47.0), Vector2(-19.0, -47.0), Vector2(-23.0, -47.0),
	],
	"fall_spin": [
		Vector2(11.0, -33.0), Vector2(9.0, -31.0), Vector2(7.0, -29.0), Vector2(5.0, -31.0),
		Vector2(3.0, -33.0), Vector2(5.0, -35.0), Vector2(7.0, -37.0), Vector2(9.0, -35.0),
	],
	"fall_spin_left": [
		Vector2(-23.0, -35.0), Vector2(-21.0, -33.0), Vector2(-19.0, -31.0), Vector2(-17.0, -33.0),
		Vector2(-15.0, -35.0), Vector2(-17.0, -37.0), Vector2(-19.0, -39.0), Vector2(-21.0, -37.0),
	],
	"slide_spin": [
		Vector2(11.0, -17.0), Vector2(11.0, -13.0), Vector2(11.0, -13.0), Vector2(11.0, -15.0),
	],
	"slide_spin_left": [
		Vector2(-21.0, -17.0), Vector2(-21.0, -13.0), Vector2(-19.0, -13.0), Vector2(-19.0, -15.0),
	],
}

const NATIVE_LEFT_ANIMS := [
	"idle_spin", "walk_spin", "sprint_spin", "glide_spin", "fall_spin", "slide_spin",
	"whip1", "whip2", "whip3", "air_whip", "charge_whip",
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
	SLIDE_TO_SPRINT,
	SPRINT,
	SPRINT_STOP,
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
var _turn_return_to_sprint: bool = false
var _slide_timer: float = 0.0
var _slide_cooldown_timer: float = 0.0
var _slide_dust_timer: float = 0.0
var _slide_to_sprint_timer: float = 0.0
var _sprint_stop_timer: float = 0.0
var _sprint_dust_timer: float = 0.0
var _sprint_ghost_timer: float = 0.0
var _air_sprint_momentum: bool = false
var _carried_air_speed: float = 0.0
var _air_momentum_ghost_timer: float = 0.0
var _glide_streak_timer: float = 0.0
var _dive_streak_timer: float = 0.0
var _squat_timer: float = 0.0
var _squat_short_hop: bool = false
var _drop_timer: float = 0.0
var _land_timer: float = 0.0
var _air_time: float = 0.0
var _was_on_floor: bool = true
var _is_slide_hitbox: bool = false
var _air_stall_used: bool = false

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
var _squash_tween: Tween
var _wind_gust: float = 0.0
var _wind_dir_x: float = 1.0

var _tex_sprint: Texture2D
var _tex_sprint_spin: Texture2D
var _tex_sprint_spin_l: Texture2D
var _tex_dash_to_sprint: Texture2D
var _tex_idle_spin: Texture2D
var _tex_idle_spin_l: Texture2D
var _tex_walk_spin: Texture2D
var _tex_walk_spin_l: Texture2D
var _tex_glide_spin: Texture2D
var _tex_glide_spin_l: Texture2D
var _tex_fall_spin: Texture2D
var _tex_fall_spin_l: Texture2D
var _tex_slide_spin: Texture2D
var _tex_slide_spin_l: Texture2D
var _tex_branch_untie: Texture2D
var _tex_pickup_bind: Texture2D
var _tex_walk_wrap: Texture2D
var _tex_combat_poses: Texture2D
var _tex_whip_1: Texture2D
var _tex_whip_1_l: Texture2D
var _tex_whip_2: Texture2D
var _tex_whip_2_l: Texture2D
var _tex_whip_3: Texture2D
var _tex_whip_3_l: Texture2D
var _tex_air_whip: Texture2D
var _tex_air_whip_l: Texture2D
var _tex_charge_whip: Texture2D
var _tex_charge_whip_l: Texture2D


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

	_tex_sprint         = _load_tex_safe(PATH_SPRINT)
	_tex_sprint_spin    = _load_tex_safe(PATH_SPRINT_SPIN)
	_tex_sprint_spin_l  = _load_tex_safe(PATH_SPRINT_SPIN_L)
	_tex_dash_to_sprint = _load_tex_safe(PATH_DASH_TO_SPRINT)
	_tex_idle_spin      = _load_tex_safe(PATH_IDLE_SPIN)
	_tex_idle_spin_l    = _load_tex_safe(PATH_IDLE_SPIN_L)
	_tex_walk_spin      = _load_tex_safe(PATH_WALK_SPIN)
	_tex_walk_spin_l    = _load_tex_safe(PATH_WALK_SPIN_L)
	_tex_glide_spin     = _load_tex_safe(PATH_GLIDE_SPIN)
	_tex_glide_spin_l   = _load_tex_safe(PATH_GLIDE_SPIN_L)
	_tex_fall_spin      = _load_tex_safe(PATH_FALL_SPIN)
	_tex_fall_spin_l    = _load_tex_safe(PATH_FALL_SPIN_L)
	_tex_slide_spin     = _load_tex_safe(PATH_SLIDE_SPIN)
	_tex_slide_spin_l   = _load_tex_safe(PATH_SLIDE_SPIN_L)
	_tex_branch_untie   = _load_tex_safe(PATH_BRANCH_UNTIE)
	_tex_pickup_bind    = _load_tex_safe(PATH_PICKUP_BIND)
	_tex_walk_wrap      = _load_tex_safe(PATH_WALK_WRAP)
	_tex_combat_poses   = _load_tex_safe(PATH_COMBAT_POSES)
	_tex_whip_1         = _load_tex_safe(PATH_WHIP_1)
	_tex_whip_1_l       = _load_tex_safe(PATH_WHIP_1_L)
	_tex_whip_2         = _load_tex_safe(PATH_WHIP_2)
	_tex_whip_2_l       = _load_tex_safe(PATH_WHIP_2_L)
	_tex_whip_3         = _load_tex_safe(PATH_WHIP_3)
	_tex_whip_3_l       = _load_tex_safe(PATH_WHIP_3_L)
	_tex_air_whip       = _load_tex_safe(PATH_AIR_WHIP)
	_tex_air_whip_l     = _load_tex_safe(PATH_AIR_WHIP_L)
	_tex_charge_whip    = _load_tex_safe(PATH_CHARGE_WHIP)
	_tex_charge_whip_l  = _load_tex_safe(PATH_CHARGE_WHIP_L)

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


func set_wind_gust(strength: float, dir_x: float = 1.0) -> void:
	_wind_gust = strength
	_wind_dir_x = dir_x
	if _combat and _combat.has_method(&"set_wind_gust"):
		_combat.call(&"set_wind_gust", strength, dir_x)


func is_sprinting() -> bool:
	return _state in [State.SPRINT, State.SLIDE_TO_SPRINT]


func _apply_sprite_transform_to_anchor(pt: Vector2) -> Vector2:
	if not sprite:
		return pt
	var rel: Vector2 = pt - Vector2(0.0, -59.0)
	return sprite.position + Vector2(rel.x * sprite.scale.x, rel.y * sprite.scale.y)


func get_locomotion_hand_local(_facing_dir: int = 0) -> Vector2:
	# ALWAYS match the exact Sprite2D currently rendered on screen -> 0.0px rope-to-fist gap!
	var f: float = -1.0 if sprite.flip_h else 1.0
	if ANIM_HAND_ANCHORS.has(_current_anim):
		var arr: Array = ANIM_HAND_ANCHORS[_current_anim]
		var idx: int = clampi(sprite.frame, 0, arr.size() - 1)
		var pt: Vector2 = arr[idx]
		if _current_anim.ends_with("_left"):
			return _apply_sprite_transform_to_anchor(pt)
		return _apply_sprite_transform_to_anchor(Vector2(pt.x * f, pt.y))
	match _current_anim:
		"dash_to_sprint":
			if sprite.frame == 0:
				return _apply_sprite_transform_to_anchor(Vector2(11.0 * f, -21.0))
			elif sprite.frame == 1:
				return _apply_sprite_transform_to_anchor(Vector2(12.0 * f, -25.0))
			return _apply_sprite_transform_to_anchor(Vector2(13.0 * f, -27.0))
		"slide":
			var sy: float = -17.0 if sprite.frame < 3 else -21.0
			return _apply_sprite_transform_to_anchor(Vector2(11.0 * f, sy))
		"sprint":
			return _apply_sprite_transform_to_anchor(Vector2(13.0 * f, -29.0))
		"glide":
			return _apply_sprite_transform_to_anchor(Vector2(11.0 * f, -41.0))
		"rise", "fall", "drop":
			return _apply_sprite_transform_to_anchor(Vector2(9.0 * f, -35.0))
		"turn":
			return _apply_sprite_transform_to_anchor(Vector2(7.0 * f, -33.0))
		_:
			return _apply_sprite_transform_to_anchor(Vector2(9.0 * f, -35.0))


func sync_combat_visual_pose() -> void:
	if not _combat or not bool(_combat.call(&"is_busy")) or _state == State.SLIDE:
		return
	var desired: String = str(_combat.call(&"get_desired_anim_name"))
	if desired == "":
		return
	var cf: int = int(_combat.get("_facing"))
	if cf != 0 and (bool(_combat.call(&"locks_facing")) or absf(velocity.x) <= 24.0):
		_facing = cf
	_set_anim(desired)
	sprite.frame = clampi(int(_combat.call(&"get_desired_anim_frame")), 0, maxi(0, sprite.hframes - 1))
	sprite.flip_h = false if _current_anim.ends_with("_left") else (_facing < 0)


func get_combat_hand_local() -> Vector2:
	# Strictly read directly from the exact rendered Sprite2D (_current_anim, sprite.frame, sprite.flip_h)!
	return get_locomotion_hand_local(_facing)


func pulse_sprite_squash(target_scale: Vector2) -> void:
	if not sprite:
		return
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()
	sprite.rotation = 0.0
	var next_sc: Vector2 = sprite.scale.lerp(target_scale, 0.65)
	sprite.scale = next_sc
	sprite.position = Vector2(0.0, -59.0 * next_sc.y)
	_squash_tween = create_tween()
	_squash_tween.tween_property(sprite, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_squash_tween.parallel().tween_property(sprite, "position", Vector2(0.0, -59.0), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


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
	_air_stall_used = false
	_set_anim("rise")
	_spawn_dust("jump")


func trigger_aerial_wing_stall(emit_downstroke: bool = false) -> void:
	if is_on_floor():
		return
	if not _air_stall_used:
		_air_stall_used = true
		if velocity.y > -48.0:
			velocity.y = lerpf(velocity.y, -58.0, 0.65)
	else:
		velocity.y = minf(velocity.y, 125.0)
	if emit_downstroke and has_node("/root/GameFeel"):
		var gf := get_node("/root/GameFeel")
		gf.spawn_wing_wind_streak(get_parent(), global_position + Vector2(-28.0 * float(_facing), -84.0), _facing)
		gf.spawn_wing_wind_streak(get_parent(), global_position + Vector2(18.0 * float(_facing), -78.0), -_facing)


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
	var throw_attack_held := Input.is_action_pressed("attack_throw")
	var mouse_world := get_global_mouse_position()

	# Rope-Zip (Grapple Anchor OR Large Enemy Zip) overrides standard movement!
	if _combat and bool(_combat.call(&"is_zipping")):
		_set_wing_wind_active(false)
		if jump_pressed:
			var vault_vel: Vector2 = _combat.call(&"trigger_vault_kick", self, dir)
			velocity = vault_vel
			_carried_air_speed = clampf(maxf(absf(vault_vel.x) * 1.15, glide_speed * 1.25), glide_speed, max_momentum_speed)
			if absf(vault_vel.x) > 10.0:
				velocity.x = signf(vault_vel.x) * _carried_air_speed
			_air_sprint_momentum = true
			_state = State.JUMP_RISE
			_coyote_timer = 0.0
			_air_time = 0.0
			_air_stall_used = false
			move_and_slide()
			_update_camera_lookahead(delta)
			return
		velocity = _combat.call(&"get_zip_velocity", self, light_attack_pressed)
		move_and_slide()
		var zip_anim: String = str(_combat.call(&"get_desired_anim_name"))
		if zip_anim != "":
			_set_anim(zip_anim)
			sprite.frame = clampi(int(_combat.call(&"get_desired_anim_frame")), 0, maxi(0, sprite.hframes - 1))
		else:
			_set_anim("rise")
		_combat.call(&"tick_combat", delta, self, _facing, true, false, false, mouse_world, throw_attack_held)
		_update_camera_lookahead(delta)
		return

	# Process Rope-Sickle Combat Press Triggers immediately (0ms latency);
	# tick_combat runs AFTER movement & sprite.frame selection so the Verlet rope welds
	# 100.0% pixel-exact to the rendered fist on the exact same frame (ZERO 1-frame lag!).
	if _combat:
		if throw_attack_pressed:
			if _state == State.SIT:
				_state = State.IDLE
				_set_anim("idle")
			var new_f: int = int(_combat.call(&"request_rmb_press", self, mouse_world, not is_on_floor(), _state == State.SLIDE))
			if new_f != 0 and absf(dir) < 0.05 and _state not in [State.SLIDE, State.SLIDE_TO_SPRINT, State.SPRINT]:
				_facing = new_f
				sprite.flip_h = _facing < 0
		elif light_attack_pressed:
			if _state == State.SIT:
				_state = State.IDLE
				_set_anim("idle")
			var new_lf: int = int(_combat.call(&"request_light_attack", self, mouse_world, not is_on_floor(), down_held, _state == State.SLIDE))
			if new_lf != 0 and _state != State.SLIDE:
				_facing = new_lf
				sprite.flip_h = _facing < 0

	var spin_arm: bool = (_combat != null and bool(_combat.call(&"is_busy")) and _combat.has_method(&"is_spinning_mobile") and bool(_combat.call(&"is_spinning_mobile")))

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
			_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
			_update_camera_lookahead(delta)
			return

	# ---------------------------------------------------------
	# 2. SLIDE / DASH STATE (Dash -> AUTO-SPRINT without holding S!)
	# ---------------------------------------------------------
	if _state == State.SLIDE:
		_set_wing_wind_active(false)
		_slide_timer -= delta
		_slide_dust_timer -= delta
		_sprint_ghost_timer -= delta

		# Automatically keep sprint momentum if player is moving (A/D) or holding S — NO need to hold S!
		var slide_progress := 1.0 - clampf(_slide_timer / slide_duration, 0.0, 1.0)
		var wants_sprint: bool = (absf(dir) > 0.05) or down_held
		var end_speed: float = sprint_speed if wants_sprint else (move_speed * 0.62)
		var target_vx := float(_facing) * lerpf(slide_speed, end_speed, slide_progress)
		velocity.x = move_toward(velocity.x, target_vx, 1750.0 * delta)

		if not is_on_floor():
			velocity.y = minf(velocity.y + gravity_fall * delta, max_fall_speed)
		elif velocity.y > 0.0:
			velocity.y = 0.0
		move_and_slide()

		# Drive 4-frame hand-drawn Isadora slide (or slide_spin when spinning RMB!)
		_set_anim("slide_spin" if spin_arm else "slide", true)
		if slide_progress < 0.18:
			sprite.frame = 0
		elif slide_progress < 0.56:
			sprite.frame = 1
		elif slide_progress < 0.84:
			sprite.frame = 2
		else:
			sprite.frame = mini(3, sprite.hframes - 1)

		# Ground ash trail + subtle Katana ZERO speed ghost during peak slide!
		if is_on_floor() and slide_progress < 0.80 and _slide_dust_timer <= 0.0:
			_slide_dust_timer = 0.06
			_spawn_dust("slide")
		if slide_progress < 0.65 and _sprint_ghost_timer <= 0.0:
			_sprint_ghost_timer = 0.065
			_spawn_sprint_afterimage(0.28)

		# Responsive SLIDE-JUMP / WAVEDASH: skips braking squat & launches INSTANTLY with sonic shockwave impact!
		if _jump_buffer_timer > 0.0 and is_on_floor():
			_set_slide_hitbox(false)
			var launch_speed: float = clampf(maxf(absf(velocity.x) * slide_jump_boost, slide_jump_min_speed), sprint_speed, max_momentum_speed)
			velocity.x = float(_facing) * launch_speed
			velocity.y = jump_velocity * 0.97
			_carried_air_speed = launch_speed
			_air_sprint_momentum = true
			_air_momentum_ghost_timer = 0.05
			_state = State.JUMP_RISE
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			_air_time = 0.0
			_was_on_floor = true
			_set_anim("fall_spin" if spin_arm else "rise")
			pulse_sprite_squash(Vector2(0.84, 1.18))
			_spawn_dust("jump")
			_spawn_sprint_afterimage(0.36)
			if has_node("/root/GameFeel"):
				var gf := get_node("/root/GameFeel")
				gf.spawn_dash_jump_burst(get_parent(), global_position, _facing, velocity)
				gf.hitstop(0.026, 0.08)
				gf.shake_camera(2.2, 0.09)
			move_and_slide()
			_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
			_update_camera_lookahead(delta)
			return

		# Exit slide cleanly: AUTO-SPRINT if moving (A/D) OR holding S — or carry full slide speed off ledges!
		if _slide_timer <= 0.0 or not is_on_floor():
			_set_slide_hitbox(false)
			_slide_cooldown_timer = slide_cooldown
			if not is_on_floor():
				_carried_air_speed = absf(velocity.x)
				_air_sprint_momentum = true
				_state = State.JUMP_FALL
			elif wants_sprint:
				if absf(dir) > 0.1:
					_facing = 1 if dir > 0.0 else -1
					sprite.flip_h = _facing < 0
				_begin_slide_to_sprint()
			else:
				_state = State.IDLE
		_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
		_update_camera_lookahead(delta)
		return

	# ---------------------------------------------------------
	# 2A. SLIDE_TO_SPRINT BRIDGE (Auto-rises smoothly into full Sprint!)
	# ---------------------------------------------------------
	if _state == State.SLIDE_TO_SPRINT:
		_set_wing_wind_active(false)
		_slide_to_sprint_timer -= delta

		var bridge_prog := 1.0 - clampf(_slide_to_sprint_timer / maxf(0.01, slide_to_sprint_duration), 0.0, 1.0)
		if absf(dir) > 0.1 and not (_combat and bool(_combat.call(&"locks_facing"))):
			_facing = 1 if dir > 0.0 else -1
			sprite.flip_h = _facing < 0

		var combat_mult: float = float(_combat.call(&"get_movement_speed_scale")) if (_combat and bool(_combat.call(&"is_busy"))) else 1.0
		velocity.x = move_toward(velocity.x, float(_facing) * sprint_speed * combat_mult, 1200.0 * delta)

		if not is_on_floor():
			velocity.y = minf(velocity.y + gravity_fall * delta, max_fall_speed)
		elif velocity.y > 0.0:
			velocity.y = 0.0
		move_and_slide()

		var bridge_combat_anim: String = ""
		if _combat and bool(_combat.call(&"is_busy")):
			bridge_combat_anim = str(_combat.call(&"get_desired_anim_name"))
		if bridge_combat_anim != "":
			_set_anim(bridge_combat_anim)
			sprite.frame = clampi(int(_combat.call(&"get_desired_anim_frame")), 0, maxi(0, sprite.hframes - 1))
		elif spin_arm:
			_set_anim("sprint_spin", true)
			sprite.frame = mini(sprite.hframes - 1, int(bridge_prog * float(sprite.hframes)))
		else:
			_set_anim("dash_to_sprint")
			sprite.frame = mini(sprite.hframes - 1, int(bridge_prog * float(sprite.hframes)))

		if _jump_buffer_timer > 0.0 and is_on_floor():
			_air_sprint_momentum = true
			_begin_jump_squat()
			_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
			_update_camera_lookahead(delta)
			return

		if not is_on_floor():
			_air_sprint_momentum = true
			_state = State.JUMP_FALL
		elif absf(dir) <= 0.05 and not down_held:
			if spin_arm:
				_state = State.IDLE
			else:
				_begin_sprint_stop()
		elif _slide_to_sprint_timer <= 0.0:
			_begin_sprint()
		_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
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

		if is_on_floor():
			_air_time = 0.0
			_spawn_dust("land")
			if has_node("/root/GameFeel"):
				get_node("/root/GameFeel").shake_camera(2.6, 0.12)
			_begin_slide(1.14)
		_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
		_update_camera_lookahead(delta)
		return

	# Trigger AIR DIVE when pressing S while airborne or gliding!
	if down_pressed and not is_on_floor() and _state in [State.JUMP_RISE, State.JUMP_FALL, State.GLIDE]:
		if absf(dir) > 0.1:
			_facing = 1 if dir > 0.0 else -1
			sprite.flip_h = _facing < 0
		_begin_air_dive()
		_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
		_update_camera_lookahead(delta)
		return

	# ---------------------------------------------------------
	# 3. GROUNDED S / E TRIGGERS (Can also chain a new Dash straight out of Sprint!)
	# ---------------------------------------------------------
	if down_pressed and is_on_floor() and _state in [State.IDLE, State.RUN_START, State.RUN, State.RUN_STOP, State.TURN, State.LAND, State.SPRINT, State.SPRINT_STOP]:
		if global_position.y < campfire_y - 24.0 and absf(velocity.x) < 40.0 and absf(dir) < 0.2:
			_begin_drop_through()
			_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
			_update_camera_lookahead(delta)
			return
		elif _slide_cooldown_timer <= 0.0:
			if absf(dir) > 0.1:
				_facing = 1 if dir > 0.0 else -1
				sprite.flip_h = _facing < 0
			_begin_slide()
			_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
			_update_camera_lookahead(delta)
			return

	if interact_pressed and is_on_floor() and _state in [State.IDLE, State.RUN_START, State.RUN, State.LAND]:
		if absf(global_position.x - campfire_x) <= campfire_sit_range and global_position.y >= campfire_y - 24.0:
			_sit_by_fire()
			return

	# Coyote time + aerial wing-stall refresh
	if is_on_floor():
		_coyote_timer = coyote_time
		_air_stall_used = false
		if _state not in [State.SLIDE, State.SLIDE_TO_SPRINT, State.SPRINT, State.JUMP_SQUAT]:
			_air_sprint_momentum = false
			_carried_air_speed = 0.0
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

		var squat_speed: float = maxf(sprint_speed * 0.96, _carried_air_speed) if _air_sprint_momentum else move_speed * 0.82
		if absf(dir) > 0.05:
			_facing = 1 if dir > 0.0 else -1
			sprite.flip_h = _facing < 0
			# Preserve excess momentum during sprint-jump squat!
			if signf(dir) == signf(velocity.x) and absf(velocity.x) > squat_speed:
				velocity.x = move_toward(velocity.x, dir * squat_speed, ground_friction * 0.25 * delta)
			else:
				velocity.x = move_toward(velocity.x, dir * squat_speed, ground_accel * delta)
		elif _air_sprint_momentum:
			velocity.x = move_toward(velocity.x, float(_facing) * squat_speed, ground_accel * 0.5 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * 0.8 * delta)

		if not is_on_floor():
			velocity.y = minf(velocity.y + gravity_fall * delta, max_fall_speed)
		elif velocity.y > 0.0:
			velocity.y = 0.0
		move_and_slide()

		if spin_arm:
			if absf(velocity.x) > 18.0:
				_set_anim("walk_spin", true)
			else:
				_set_anim("idle_spin", true)
				if _combat.has_method(&"get_spin_phase_frame"):
					sprite.frame = int(_combat.call(&"get_spin_phase_frame", 8)) % maxi(1, sprite.hframes)
		else:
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
		_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
		_update_camera_lookahead(delta)
		return

	# Trigger jump anticipation (preserves full Sprint / Slide-to-Sprint momentum into the air!)
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and _state != State.DROP_THROUGH:
		if _state == State.SPRINT or _state == State.SLIDE_TO_SPRINT:
			_air_sprint_momentum = true
			_carried_air_speed = maxf(absf(velocity.x), sprint_speed)
		else:
			_carried_air_speed = absf(velocity.x)
		_begin_jump_squat()
		_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
		_update_camera_lookahead(delta)
		return

	# ---------------------------------------------------------
	# 5. AIRBORNE GLIDE CHECK (MOMENTUM-SCALED AERODYNAMIC LIFT!) & GRAVITY
	# ---------------------------------------------------------
	var is_gliding := false
	var combat_air_grav: float = 1.0
	if _combat and bool(_combat.call(&"is_busy")):
		combat_air_grav = float(_combat.call(&"get_air_gravity_scale"))
	if not is_on_floor():
		_air_time += delta
		if _state != State.DROP_THROUGH and jump_held and velocity.y > 10.0:
			is_gliding = true
			# Higher horizontal momentum generates extra wing lift -> lower sink rate & longer soaring glides!
			var glide_mom_ratio: float = clampf((absf(velocity.x) - glide_speed) / maxf(1.0, max_momentum_speed - glide_speed), 0.0, 1.0)
			var dyn_glide_fall: float = lerpf(max_glide_fall_speed, min_glide_fall_speed, glide_mom_ratio)
			velocity.y = move_toward(velocity.y, dyn_glide_fall, glide_gravity * 2.5 * delta)
		else:
			var is_descending_or_apex := velocity.y > -40.0
			var g := gravity_rise if velocity.y < 0.0 else gravity_fall
			if is_descending_or_apex:
				g *= combat_air_grav
			var max_vy := max_glide_fall_speed * 1.45 if (is_descending_or_apex and combat_air_grav < 0.6) else max_fall_speed
			velocity.y = minf(velocity.y + g * delta, max_vy)
	elif velocity.y > 0.0:
		velocity.y = 0.0

	# Variable jump height on early release
	if jump_released and velocity.y < -140.0:
		velocity.y *= 0.54

	# ---------------------------------------------------------
	# 6. HORIZONTAL MOVEMENT + SPRINT + SMOOTH LEFT <-> RIGHT TURNAROUND
	# ---------------------------------------------------------
	var combat_busy: bool = (_combat != null and bool(_combat.call(&"is_busy")))
	var combat_locked: bool = (combat_busy and bool(_combat.call(&"locks_facing")))
	var combat_speed_mult: float = 1.0
	if combat_busy:
		combat_speed_mult = float(_combat.call(&"get_movement_speed_scale"))
		if not is_on_floor():
			combat_speed_mult = maxf(combat_speed_mult, 0.90)

	if _state == State.SPRINT and is_on_floor():
		# AUTO-SPRINT: stays in sprint automatically as long as player holds A/D (or S) — NO need to hold S!
		if absf(dir) <= 0.05 and not down_held:
			if spin_arm:
				_state = State.IDLE
			else:
				_begin_sprint_stop()
		else:
			var sprint_dir: float = dir if absf(dir) > 0.05 else float(_facing)
			var new_facing: int = 1 if sprint_dir > 0.0 else -1
			var is_reversing: bool = (new_facing != _facing)
			if not combat_locked and is_reversing:
				if spin_arm:
					_facing = new_facing
					sprite.flip_h = false if _current_anim.ends_with("_left") else (_facing < 0)
					velocity.x = move_toward(velocity.x, float(_facing) * sprint_speed * combat_speed_mult, turn_accel * 1.6 * delta)
				else:
					_state = State.TURN
					_turn_target_facing = new_facing
					_turn_return_to_sprint = true
					_turn_total_duration = turn_duration
					_turn_timer = _turn_total_duration
					_set_anim("turn")
					_spawn_dust("turn")
			else:
				var target_svx: float = float(_facing) * sprint_speed * combat_speed_mult
				velocity.x = move_toward(velocity.x, target_svx, ground_accel * 1.65 * delta)
	elif _state == State.SPRINT_STOP and is_on_floor():
		if absf(dir) > 0.15:
			var nd: int = 1 if dir > 0.0 else -1
			if not combat_locked:
				_facing = nd
				sprite.flip_h = _facing < 0
			velocity.x = move_toward(velocity.x, dir * move_speed * combat_speed_mult, ground_accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * 1.35 * delta)
	elif absf(dir) > 0.05:
		var base_speed: float = move_speed
		if not is_on_floor():
			base_speed = maxf(glide_speed, sprint_speed * 0.94) if _air_sprint_momentum else (glide_speed if is_gliding else move_speed)
		var top_speed := base_speed * combat_speed_mult
		var target_vx := dir * top_speed
		var new_facing := 1 if dir > 0.0 else -1
		var is_reversing_facing := (new_facing != _facing)
		var is_turning := (absf(velocity.x) > 15.0) and (signf(dir) != signf(velocity.x))

		if not combat_locked and not spin_arm and is_on_floor() and is_reversing_facing and _state in [State.IDLE, State.RUN_START, State.RUN, State.RUN_STOP, State.LAND]:
			_state = State.TURN
			_turn_target_facing = new_facing
			_turn_return_to_sprint = false
			var fast_turn := absf(velocity.x) > 65.0
			_turn_total_duration = turn_duration if fast_turn else idle_turn_duration
			_turn_timer = _turn_total_duration
			_set_anim("turn")
			if fast_turn:
				_spawn_dust("turn")
		elif not combat_locked and not spin_arm and _state == State.TURN and new_facing != _turn_target_facing:
			_turn_target_facing = new_facing
			_turn_timer = _turn_total_duration

		var accel: float
		if is_on_floor():
			accel = turn_accel if is_turning else ground_accel
			velocity.x = move_toward(velocity.x, target_vx, accel * delta)
		else:
			# TRUE AIR MOMENTUM PRESERVATION: holding the SAME direction above top_speed NEVER brakes you!
			# Only gentle aerodynamic drag bleeds speed (ultra-low while gliding so slide-jumps soar epic distances!)
			var same_dir_fast: bool = (not is_turning) and (signf(dir) == signf(velocity.x)) and (absf(velocity.x) > top_speed)
			if same_dir_fast:
				var mom_drag: float = glide_momentum_drag if is_gliding else air_momentum_drag
				velocity.x = move_toward(velocity.x, target_vx, mom_drag * delta)
				_carried_air_speed = absf(velocity.x)
			else:
				accel = air_accel * (1.25 if is_turning else 1.0)
				velocity.x = move_toward(velocity.x, target_vx, accel * delta)
				if is_turning:
					_carried_air_speed = maxf(0.0, absf(velocity.x))

		if not combat_locked:
			if _state == State.TURN:
				if _turn_timer <= _turn_total_duration * 0.5:
					_facing = _turn_target_facing
					sprite.flip_h = _facing < 0
			else:
				_facing = new_facing
				sprite.flip_h = _facing < 0
	else:
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
		else:
			# Neutral coast mid-air preserves high momentum smoothly (especially while gliding!)
			var coast_drag: float = (glide_momentum_drag * 1.65) if is_gliding else (air_momentum_drag * 1.45 if absf(velocity.x) > move_speed else air_friction)
			velocity.x = move_toward(velocity.x, 0.0, coast_drag * delta)
			_carried_air_speed = absf(velocity.x)

	_was_on_floor = is_on_floor()
	var before_move_x := global_position.x
	move_and_slide()
	var moved_x := absf(global_position.x - before_move_x)

	# Landing detection (landing with sprint momentum while holding A/D automatically continues Sprint!)
	if is_on_floor() and not _was_on_floor and _air_time > 0.14:
		_air_time = 0.0
		_spawn_dust("land")
		if (absf(dir) > 0.05 or down_held) and (_air_sprint_momentum or absf(velocity.x) > move_speed * 1.15):
			_begin_sprint()
		elif spin_arm:
			_state = State.RUN if absf(velocity.x) > 16.0 else State.IDLE
		else:
			_land_timer = land_duration
			_state = State.LAND
	elif is_on_floor():
		_air_time = 0.0

	# ZERO SPIN GLITCHING: If RMB spin is active, immediately exit any non-spin bridge state (TURN/LAND/RUN_START/RUN_STOP/SPRINT_STOP)!
	if spin_arm and is_on_floor() and _state in [State.TURN, State.LAND, State.RUN_START, State.RUN_STOP, State.SPRINT_STOP]:
		if _state == State.TURN:
			_facing = _turn_target_facing
		_state = State.RUN if (absf(velocity.x) > 14.0 and absf(dir) > 0.05) else State.IDLE

	# ---------------------------------------------------------
	# 7. STATE & ANIMATION SELECTION + PHASE-LOCKED WRIST CRANK!
	# ---------------------------------------------------------
	var combat_anim: String = ""
	if _combat and bool(_combat.call(&"is_busy")) and _state != State.SLIDE:
		combat_anim = str(_combat.call(&"get_desired_anim_name"))
		spin_arm = (combat_anim == "" and _combat.has_method(&"is_spinning_mobile") and bool(_combat.call(&"is_spinning_mobile")))

	var spin_phase_f: int = 0
	if spin_arm and _combat.has_method(&"get_spin_phase_frame"):
		spin_phase_f = int(_combat.call(&"get_spin_phase_frame", 8))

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
			if spin_arm:
				_set_anim("glide_spin", true)
				sprite.frame = spin_phase_f % maxi(1, sprite.hframes)
			else:
				_set_anim("glide", true)
				_tick_anim(delta)
			_set_wing_wind_active(true)
			_tick_glide_wind_streaks(delta)
			# High-momentum angelic glide speed-tech afterimages (> 310 px/s)!
			if absf(velocity.x) > 310.0:
				_air_momentum_ghost_timer -= delta
				if _air_momentum_ghost_timer <= 0.0:
					_air_momentum_ghost_timer = lerpf(0.11, 0.055, clampf((absf(velocity.x) - 310.0) / 220.0, 0.0, 1.0))
					_spawn_sprint_afterimage(0.22)
		elif velocity.y < -45.0:
			_set_wing_wind_active(false)
			_state = State.JUMP_RISE
			if absf(velocity.x) > 330.0:
				_air_momentum_ghost_timer -= delta
				if _air_momentum_ghost_timer <= 0.0:
					_air_momentum_ghost_timer = 0.075
					_spawn_sprint_afterimage(0.24)
			if spin_arm:
				_set_anim("fall_spin", true)
				sprite.frame = spin_phase_f % maxi(1, sprite.hframes)
			else:
				_set_anim("rise")
				var t := clampf(1.0 - (absf(velocity.y) / absf(jump_velocity)), 0.0, 0.99)
				sprite.frame = mini(2, int(t * 3.0))
		else:
			_set_wing_wind_active(false)
			_state = State.JUMP_FALL
			var in_glide_pose := _current_anim.begins_with("glide")
			if absf(velocity.x) > 148.0 or (in_glide_pose and absf(velocity.x) > 112.0):
				if spin_arm:
					_set_anim("glide_spin", true)
					sprite.frame = spin_phase_f % maxi(1, sprite.hframes)
				else:
					_set_anim("glide", true)
					_tick_anim(delta)
			else:
				if spin_arm:
					_set_anim("fall_spin", true)
					sprite.frame = spin_phase_f % maxi(1, sprite.hframes)
				else:
					_set_anim("fall")
					_tick_anim(delta)
	else:
		_set_wing_wind_active(false)
		if _state == State.SPRINT:
			if is_on_wall() and moved_x < 0.25:
				_begin_sprint_stop()
			else:
				_set_anim("sprint_spin" if spin_arm else "sprint", true)
				_walk_distance += moved_x
				var px_per_sframe := maxf(4.0, sprint_stride_pixels / float(maxi(1, sprite.hframes)))
				while _walk_distance >= px_per_sframe:
					_walk_distance -= px_per_sframe
					sprite.frame = (sprite.frame + 1) % maxi(1, sprite.hframes)

				_sprint_dust_timer -= delta
				if _sprint_dust_timer <= 0.0 and moved_x > 1.5:
					_sprint_dust_timer = 0.13
					_spawn_dust("slide")
				_sprint_ghost_timer -= delta
				if _sprint_ghost_timer <= 0.0 and moved_x > 2.2:
					_sprint_ghost_timer = 0.075
					_spawn_sprint_afterimage(0.24)
		elif _state == State.SPRINT_STOP:
			_sprint_stop_timer -= delta
			_set_anim("turn")
			var stop_prog := 1.0 - clampf(_sprint_stop_timer / maxf(0.01, sprint_stop_duration), 0.0, 1.0)
			sprite.frame = mini(2, int(stop_prog * 3.0))
			if _sprint_stop_timer <= 0.0:
				if absf(dir) > 0.1:
					_state = State.RUN
					_set_anim("run")
				else:
					_state = State.IDLE
					_set_anim("idle")
		elif _state == State.TURN:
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
				if _turn_return_to_sprint and (absf(dir) > 0.05 or down_held):
					_begin_sprint()
				elif absf(dir) > 0.08 and absf(velocity.x) > 14.0:
					_state = State.RUN
					_set_anim("walk_spin" if spin_arm else "run")
				else:
					_state = State.IDLE
					_set_anim("idle_spin" if spin_arm else "idle")
		elif _state == State.LAND:
			_land_timer -= delta
			_set_anim("land")
			_tick_anim(delta)
			if _land_timer <= 0.0 or absf(dir) > 0.3:
				if absf(dir) > 0.08 and absf(velocity.x) > 18.0:
					_begin_run_start()
				else:
					_state = State.IDLE
					_set_anim("idle")
		elif _state == State.RUN_START:
			_run_start_timer -= delta
			_set_anim("run_start")
			_tick_anim(delta)
			if absf(velocity.x) < 10.0 and absf(dir) < 0.05:
				_begin_run_stop()
			elif _run_start_timer <= 0.0:
				_state = State.RUN
				_set_anim("run")
		elif _state == State.RUN_STOP:
			_run_stop_timer -= delta
			_set_anim("run_stop")
			_tick_anim(delta)
			if absf(dir) > 0.15:
				_begin_run_start()
			elif _run_stop_timer <= 0.0:
				_state = State.IDLE
				_set_anim("idle")
		elif absf(velocity.x) > 12.0 and (absf(dir) > 0.05 or signf(velocity.x) == float(_facing)):
			if _state == State.IDLE and not spin_arm:
				_begin_run_start()
			else:
				_state = State.RUN
				_set_anim("walk_spin" if spin_arm else "run", true)
				_walk_distance += moved_x
				var px_per_frame := maxf(4.0, stride_cycle_pixels / float(maxi(1, sprite.hframes)))
				while _walk_distance >= px_per_frame:
					_walk_distance -= px_per_frame
					sprite.frame = (sprite.frame + 1) % maxi(1, sprite.hframes)
		else:
			if _state == State.RUN and not spin_arm:
				_begin_run_stop()
			else:
				_state = State.IDLE
				if spin_arm:
					if absf(dir) < 0.05 and absf(mouse_world.x - global_position.x) > 16.0:
						_facing = 1 if mouse_world.x >= global_position.x else -1
						sprite.flip_h = _facing < 0
					_set_anim("idle_spin", true)
					sprite.frame = spin_phase_f % maxi(1, sprite.hframes)
				else:
					_set_anim("idle", true)
					_tick_anim(delta)

	sprite.flip_h = false if _current_anim.ends_with("_left") else (_facing < 0)
	_post_tick_combat(delta, down_held, mouse_world, throw_attack_held, absf(dir) > 0.05)
	_update_camera_lookahead(delta)


func _post_tick_combat(delta: float, down_held: bool, mouse_world: Vector2, throw_attack_held: bool, is_moving_input: bool = false) -> void:
	if not _combat:
		return
	var buf_f: int = int(_combat.call(&"tick_combat", delta, self, _facing, not is_on_floor(), down_held, _state == State.SLIDE, mouse_world, throw_attack_held, is_moving_input))
	if buf_f != 0 and _state not in [State.SLIDE, State.SLIDE_TO_SPRINT, State.SPRINT]:
		if _state == State.SIT:
			_state = State.IDLE
		if _facing != buf_f:
			_facing = buf_f
			# Immediately re-resolve native-left sheet if facing flipped so rope root stays 0.0px welded!
			var desired_after: String = str(_combat.call(&"get_desired_anim_name"))
			if desired_after != "":
				sync_combat_visual_pose()
			else:
				sprite.flip_h = false if _current_anim.ends_with("_left") else (_facing < 0)
			if _combat.has_method(&"reweld_rope_root_now"):
				_combat.call(&"reweld_rope_root_now", self)


func _begin_run_start() -> void:
	_state = State.RUN_START
	_run_start_timer = run_start_duration
	_set_anim("run_start")


func _begin_run_stop() -> void:
	_state = State.RUN_STOP
	_run_stop_timer = 0.085
	_set_anim("run_stop")


func _begin_slide(speed_mult: float = 1.0) -> void:
	# Dashing NEVER cancels RMB rope spin — and if rope is out, triggers TURBO Dash Retract!
	if _combat and _combat.has_method(&"notify_dash_started"):
		_combat.call(&"notify_dash_started")
	_state = State.SLIDE
	_slide_timer = slide_duration
	_slide_dust_timer = 0.0
	_sprint_ghost_timer = 0.02
	velocity.x = float(_facing) * slide_speed * speed_mult
	_set_slide_hitbox(true)
	_set_anim("slide")
	_spawn_dust("slide")


func _begin_slide_to_sprint() -> void:
	_state = State.SLIDE_TO_SPRINT
	_slide_to_sprint_timer = slide_to_sprint_duration
	_set_anim("dash_to_sprint")
	_spawn_dust("turn")


func _begin_sprint() -> void:
	_state = State.SPRINT
	_sprint_dust_timer = 0.04
	_sprint_ghost_timer = 0.04
	_turn_return_to_sprint = false
	_set_anim("sprint")


func _begin_sprint_stop() -> void:
	_state = State.SPRINT_STOP
	_sprint_stop_timer = sprint_stop_duration
	_set_anim("turn")
	_spawn_dust("turn")


func _begin_air_dive() -> void:
	# Air-diving also keeps RMB spin alive & triggers TURBO Dash Retract!
	if _combat and _combat.has_method(&"notify_dash_started"):
		_combat.call(&"notify_dash_started")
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
		rect.size = Vector2(26, 32)
		col_shape.position = Vector2(0, -16)
	else:
		rect.size = Vector2(18, 56)
		col_shape.position = Vector2(0, -28)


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


func _spawn_sprint_afterimage(start_alpha: float = 0.24) -> void:
	var parent := get_parent()
	if not parent or not sprite or not sprite.texture:
		return
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.frame = sprite.frame
	ghost.flip_h = sprite.flip_h
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.global_position = sprite.global_position
	ghost.z_index = z_index - 1
	ghost.modulate = Color(0.28, 0.32, 0.44, start_alpha)
	parent.add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ghost.queue_free)


func _set_wing_wind_active(active: bool) -> void:
	if wing_wind_left:
		wing_wind_left.position = Vector2(-22.0 * float(_facing), -52.0)
		wing_wind_left.direction = Vector2(-float(_facing), -0.22)
		wing_wind_left.emitting = active
	if wing_wind_right:
		wing_wind_right.position = Vector2(18.0 * float(_facing), -50.0)
		wing_wind_right.direction = Vector2(-float(_facing), -0.18)
		wing_wind_right.emitting = active


func _tick_glide_wind_streaks(delta: float) -> void:
	_glide_streak_timer -= delta
	if _glide_streak_timer <= 0.0:
		var mom_t: float = clampf((absf(velocity.x) - glide_speed) / maxf(1.0, max_momentum_speed - glide_speed), 0.0, 1.0)
		_glide_streak_timer = randf_range(lerpf(0.09, 0.04, mom_t), lerpf(0.16, 0.08, mom_t))
		if has_node("/root/GameFeel"):
			var gf := get_node("/root/GameFeel")
			var tip_off := Vector2(randf_range(-32.0, -16.0) * float(_facing), randf_range(-74.0, -52.0))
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
	elif _state == State.SPRINT or _state == State.SLIDE_TO_SPRINT:
		target_x = float(_facing) * (camera_lookahead_x + 30.0)
	elif _state == State.SLIDE or _state == State.GLIDE:
		target_x = float(_facing) * (camera_lookahead_x + 20.0)
	camera.position.x = lerpf(camera.position.x, target_x, 4.2 * delta)


func _set_anim(anim_name: String, preserve_frame: bool = false) -> void:
	# Automatically select dedicated native-LEFT right-handed sheet when facing LEFT!
	var resolved_name: String = anim_name
	if _facing < 0 and NATIVE_LEFT_ANIMS.has(anim_name):
		resolved_name = anim_name + "_left"
	var use_native_left: bool = resolved_name.ends_with("_left")
	sprite.flip_h = false if use_native_left else (_facing < 0)

	if _current_anim == resolved_name:
		return
	var prev_frame: int = sprite.frame
	var prev_walk_dist: float = _walk_distance
	_current_anim = resolved_name
	_anim_timer = 0.0
	sprite.frame = 0
	sprite.rotation = 0.0
	_anim_loop = true
	_anim_ping_pong = false
	_anim_dir = 1

	match resolved_name:
		"idle":
			sprite.texture = TEX_IDLE
			sprite.hframes = 8
			_anim_fps = 7.4
			_anim_loop = true
			_anim_ping_pong = false
		"idle_spin":
			sprite.texture = _tex_idle_spin if _tex_idle_spin else TEX_IDLE
			sprite.hframes = 8
			_anim_fps = 0.0
		"idle_spin_left":
			sprite.texture = _tex_idle_spin_l if _tex_idle_spin_l else (_tex_idle_spin if _tex_idle_spin else TEX_IDLE)
			sprite.hframes = 8
			_anim_fps = 0.0
		"run_start":
			sprite.texture = TEX_RUN_START
			sprite.hframes = 3
			_anim_fps = 22.0
			_anim_loop = false
		"run_stop":
			sprite.texture = TEX_RUN_START
			sprite.hframes = 3
			sprite.frame = 2
			_anim_dir = -1
			_anim_fps = 24.0
			_anim_loop = false
		"run":
			sprite.texture = TEX_RUN
			sprite.hframes = 12
			_anim_fps = 0.0
			_walk_distance = prev_walk_dist if preserve_frame else 0.0
		"walk_spin":
			sprite.texture = _tex_walk_spin if _tex_walk_spin else TEX_RUN
			sprite.hframes = 12
			_anim_fps = 0.0
			_walk_distance = prev_walk_dist if preserve_frame else 0.0
		"walk_spin_left":
			sprite.texture = _tex_walk_spin_l if _tex_walk_spin_l else (_tex_walk_spin if _tex_walk_spin else TEX_RUN)
			sprite.hframes = 12
			_anim_fps = 0.0
			_walk_distance = prev_walk_dist if preserve_frame else 0.0
		"dash_to_sprint":
			if _tex_dash_to_sprint:
				sprite.texture = _tex_dash_to_sprint
				sprite.hframes = 4
			else:
				sprite.texture = TEX_RUN_START
				sprite.hframes = 3
			_anim_fps = 0.0
			_anim_loop = false
		"sprint":
			if _tex_sprint:
				sprite.texture = _tex_sprint
				sprite.hframes = 12
			else:
				sprite.texture = TEX_RUN
				sprite.hframes = 12
			_anim_fps = 0.0
			_walk_distance = prev_walk_dist if preserve_frame else 0.0
		"sprint_spin":
			if _tex_sprint_spin:
				sprite.texture = _tex_sprint_spin
				sprite.hframes = 12
			elif _tex_sprint:
				sprite.texture = _tex_sprint
				sprite.hframes = 12
			else:
				sprite.texture = TEX_RUN
				sprite.hframes = 12
			_anim_fps = 0.0
			_walk_distance = prev_walk_dist if preserve_frame else 0.0
		"sprint_spin_left":
			sprite.texture = _tex_sprint_spin_l if _tex_sprint_spin_l else (_tex_sprint_spin if _tex_sprint_spin else TEX_RUN)
			sprite.hframes = 12
			_anim_fps = 0.0
			_walk_distance = prev_walk_dist if preserve_frame else 0.0
		"turn":
			sprite.texture = TEX_TURN
			sprite.hframes = 3
			_anim_fps = 0.0
			_anim_loop = false
		"slide":
			sprite.texture = TEX_SLIDE
			sprite.hframes = 4
			_anim_fps = 0.0
			_anim_loop = false
		"slide_spin":
			sprite.texture = _tex_slide_spin if _tex_slide_spin else TEX_SLIDE
			sprite.hframes = 4
			_anim_fps = 0.0
			_anim_loop = false
		"slide_spin_left":
			sprite.texture = _tex_slide_spin_l if _tex_slide_spin_l else (_tex_slide_spin if _tex_slide_spin else TEX_SLIDE)
			sprite.hframes = 4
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
			_anim_fps = 8.5
			_anim_ping_pong = true
		"fall_spin":
			sprite.texture = _tex_fall_spin if _tex_fall_spin else TEX_FALL
			sprite.hframes = 8 if _tex_fall_spin else 3
			_anim_fps = 0.0
		"fall_spin_left":
			sprite.texture = _tex_fall_spin_l if _tex_fall_spin_l else (_tex_fall_spin if _tex_fall_spin else TEX_FALL)
			sprite.hframes = 8
			_anim_fps = 0.0
		"glide":
			sprite.texture = TEX_GLIDE
			sprite.hframes = 4
			_anim_fps = 8.5
			_anim_loop = true
			_anim_ping_pong = false
		"glide_spin":
			sprite.texture = _tex_glide_spin if _tex_glide_spin else TEX_GLIDE
			sprite.hframes = 8 if _tex_glide_spin else 4
			_anim_fps = 0.0
		"glide_spin_left":
			sprite.texture = _tex_glide_spin_l if _tex_glide_spin_l else (_tex_glide_spin if _tex_glide_spin else TEX_GLIDE)
			sprite.hframes = 8
			_anim_fps = 0.0
		"drop":
			sprite.texture = TEX_DROP
			sprite.hframes = 3
			_anim_fps = 14.0
			_anim_loop = false
		"land":
			sprite.texture = TEX_LAND
			sprite.hframes = 2
			_anim_fps = 18.0
			_anim_loop = false
		"sit":
			sprite.texture = TEX_SIT
			sprite.hframes = 4
			_anim_fps = 4.8
			_anim_ping_pong = true
		"branch_untie":
			sprite.texture = _tex_branch_untie
			sprite.hframes = 12
			_anim_fps = 0.0
			_anim_loop = false
		"pickup_bind":
			sprite.texture = _tex_pickup_bind
			sprite.hframes = 12
			_anim_fps = 0.0
			_anim_loop = false
		"walk_wrap":
			sprite.texture = _tex_walk_wrap
			sprite.hframes = 12
			_anim_fps = 0.0
			_walk_distance = 0.0
		"whip1":
			sprite.texture = _tex_whip_1
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false
		"whip1_left":
			sprite.texture = _tex_whip_1_l if _tex_whip_1_l else _tex_whip_1
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false
		"whip2":
			sprite.texture = _tex_whip_2
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false
		"whip2_left":
			sprite.texture = _tex_whip_2_l if _tex_whip_2_l else _tex_whip_2
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false
		"whip3":
			sprite.texture = _tex_whip_3
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false
		"whip3_left":
			sprite.texture = _tex_whip_3_l if _tex_whip_3_l else _tex_whip_3
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false
		"air_whip":
			sprite.texture = _tex_air_whip
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false
		"air_whip_left":
			sprite.texture = _tex_air_whip_l if _tex_air_whip_l else _tex_air_whip
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false
		"charge_whip":
			sprite.texture = _tex_charge_whip
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false
		"charge_whip_left":
			sprite.texture = _tex_charge_whip_l if _tex_charge_whip_l else _tex_charge_whip
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false
		"combat_poses":
			sprite.texture = _tex_combat_poses
			sprite.hframes = 8
			_anim_fps = 0.0
			_anim_loop = false

	if preserve_frame and sprite.hframes > 0:
		sprite.frame = prev_frame % sprite.hframes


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
