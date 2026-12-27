extends Node2D

# World-Space 2D Verlet Physics Rope-Sickle Combat Engine (Blasphemous x Dead Cells x Katana ZERO)
# - 100% FULL-BODY FRAME-BY-FRAME PIXEL ART ONLY (ZERO detached puppet limbs, ZERO cardboard sprite rotation!)
# - TRUE RIGHT-HANDED DEPTH:
#     * Facing RIGHT (+1): Right-side short-leash spin renders in foreground (z=+2 / -1 on back arc)
#     * Facing LEFT  (-1): True right hand sits on far side behind cloak (z=-1, subtly shaded) — NEVER jumps to left hand!
# - FULL MOBILITY:
#     * RMB spin works seamlessly while standing, walking, DASHING (S), SPRINTING (hold S), jumping, and GLIDING!
#     * Dashing while rope is in flight triggers BLAZING TURBO DASH-RETRACT (1850 px/s)!
#     * Full-body hand-drawn whip wind-up & cast ("whip3" / "air_whip" F0->F3) launches fast curved Verlet throw (820-1020 px/s)!
# - Real 24-segment World-Space VerletRope with unilateral tension, catenary sag, mountain wind & ground glide!

const VERLET_ROPE_SCRIPT := preload("res://scripts/verlet_rope.gd")

const PATH_SICKLE := "res://assets/sprites/sickle_weapon.png"
const PATH_ROPE_TILE := "res://assets/sprites/rope_segment_tile.png"
const PATH_SLASH_1 := "res://assets/sprites/slash_combo1_sheet.png"
const PATH_SLASH_2 := "res://assets/sprites/slash_combo2_sheet.png"
const PATH_WHIP_SMEAR := "res://assets/sprites/whip_crack_smear_sheet.png"
const PATH_TIP_CRACK := "res://assets/sprites/whip_tip_sweetspot_sheet.png"
const PATH_SLASH_POGO := "res://assets/sprites/slash_pogo_sheet.png"
const PATH_WHIRL_BLUR := "res://assets/sprites/whirl_blur_ring_sheet.png"

enum Mode {
	NONE,
	WHIP_1,
	WHIP_2,
	WHIP_3_VALMONT,
	AIR_WHIP,
	POGO,
	SLIDE_REAP,
	RMB_DRAW,           # Smooth pendulum wake-up from Hodan's right hip
	RMB_SPIN,           # Stoic short-leash wrist spin across idle, walk, dash, sprint & glide!
	THROW_WINDUP,       # Crisp full-body hand-drawn coil back ("whip3"/"air_whip" F0->F1) + Verlet back-loop
	THROW_WHIP_SNAP,    # Full-body hand-drawn explosive cast ("whip3"/"air_whip" F2->F3) -> fast curved flight!
	THROW_EXTEND,       # Fast curved Verlet flight (820-1020 px/s, Hodan stays fully mobile!)
	THROW_APEX,         # Crisp whip-crack tension snap at max range
	THROW_RETRACT,      # Fast weighted pull-back (1040-1240 px/s, or 1850 px/s TURBO on Dash!)
	RMB_SHEATHE,        # Smooth catch & settle back under cloak
	PULL_ENEMY,         # Snatching small enemy swiftly toward Hodan
	PULL_EXECUTION,     # Cold-blooded close-range Sickle Rip finisher
	ZIP_TO_LARGE,       # Zipping along taut rope toward Large Enemy / Boss
	ZIP_CLEAVE,         # Heavy lunging Sickle Cleave + safe back-hop
	VAULT_KICK,         # Angelic Springboard Vault-Kick launching off Large Enemy / Anchor
	GRAPPLE_PULL,       # Zipping toward a world grapple anchor
}

var weapon_unlocked: bool = false
var _mode: Mode = Mode.NONE
var _facing: int = 1
var _timer: float = 0.0
var _duration: float = 0.0
var _time: float = 0.0

var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _attack_buffer_timer: float = 0.0
var _throw_cooldown_timer: float = 0.0
var _last_is_airborne: bool = false
var _last_is_sliding: bool = false
var _last_is_sprinting: bool = false
var _owner_speed_x: float = 0.0
var _owner_move_input: bool = false
var _body_facing: int = 1

# Smooth mountain wind coupling (opening_summit -> hodan -> combat -> VerletRope)
var _target_wind: float = 0.0
var _smoothed_wind: float = 0.0
var _wind_dir_x: float = 1.0

var _smoothed_hand_local: Vector2 = Vector2(9.0, -35.0)
var _hand_anchor_ready: bool = false
var _rmb_queued_release: bool = false
var _snap_released_projectile: bool = false
var _dash_turbo_retract: bool = false

# Stoic Single-Hand RMB Wrist-Spin state
var _spin_timer: float = 0.0
var _spin_full_time: float = 0.72
var _spin_ratio: float = 0.0
var _spin_angle: float = PI * 0.55
var _spin_ang_vel: float = 0.0
var _spin_full_cued: bool = false
var _spin_spark_timer: float = 0.0
var _throw_charge_power: float = 0.0

var _lunge_fired: bool = false
var _smear_fired: bool = false
var _tip_crack_fired: bool = false
var _recoil_fired: bool = false
var _wingbeat_vfx_fired: bool = false
var _whip_seeded: bool = false
var _already_hit: Array[Object] = []

# Fast Curved Throw / Hook / Snatch / Zip state
var _attack_dir: Vector2 = Vector2.RIGHT
var _throw_dir: Vector2 = Vector2.RIGHT
var _throw_tip_world: Vector2 = Vector2.ZERO
var _throw_vel: Vector2 = Vector2.ZERO
var _throw_max_dist: float = 265.0
var _throw_speed_out: float = 840.0
var _throw_speed_back: float = 1080.0
var _sickle_visual_rot: float = 0.0
var _grapple_target: Vector2 = Vector2.ZERO
var _hooked_enemy: Node2D = null
var _hooked_enemy_start: Vector2 = Vector2.ZERO

# Real-time 24-segment World-Space Verlet Rope Simulation!
var _rope: RefCounted

var _tex_sickle: Texture2D
var _tex_rope_tile: Texture2D
var _tex_slash_1: Texture2D
var _tex_slash_2: Texture2D
var _tex_whip_smear: Texture2D
var _tex_tip_crack: Texture2D
var _tex_slash_pogo: Texture2D
var _tex_whirl_blur: Texture2D

var _rope_line: Line2D
var _sickle_sprite: Sprite2D
var _whirl_blur_sprite: Sprite2D
var _unshaded_mat: CanvasItemMaterial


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
	z_index = 0
	_rope = VERLET_ROPE_SCRIPT.new()

	_tex_sickle = _load_tex(PATH_SICKLE)
	_tex_rope_tile = _load_tex(PATH_ROPE_TILE)
	_tex_slash_1 = _load_tex(PATH_SLASH_1)
	_tex_slash_2 = _load_tex(PATH_SLASH_2)
	_tex_whip_smear = _load_tex(PATH_WHIP_SMEAR)
	_tex_tip_crack = _load_tex(PATH_TIP_CRACK)
	_tex_slash_pogo = _load_tex(PATH_SLASH_POGO)
	_tex_whirl_blur = _load_tex(PATH_WHIRL_BLUR)

	_unshaded_mat = CanvasItemMaterial.new()
	_unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	_rope_line = Line2D.new()
	_rope_line.name = "VerletHempRope"
	_rope_line.width = 2.5
	_rope_line.z_index = 1
	_rope_line.texture = _tex_rope_tile
	_rope_line.texture_mode = Line2D.LINE_TEXTURE_TILE
	_rope_line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_rope_line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rope_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_rope_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_rope_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_rope_line.visible = false
	add_child(_rope_line)

	_sickle_sprite = Sprite2D.new()
	_sickle_sprite.name = "RustedWhipSickle"
	_sickle_sprite.z_index = 2
	_sickle_sprite.texture = _tex_sickle
	_sickle_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sickle_sprite.scale = Vector2(0.78, 0.78)
	_sickle_sprite.visible = false
	add_child(_sickle_sprite)

	_whirl_blur_sprite = Sprite2D.new()
	_whirl_blur_sprite.name = "WristSpinBlur"
	_whirl_blur_sprite.texture = _tex_whirl_blur
	_whirl_blur_sprite.hframes = 4
	_whirl_blur_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_whirl_blur_sprite.material = _unshaded_mat
	_whirl_blur_sprite.z_index = 1
	_whirl_blur_sprite.visible = false
	add_child(_whirl_blur_sprite)


func set_wind_gust(strength: float, dir_x: float = 1.0) -> void:
	_target_wind = clampf(strength, 0.0, 1.5)
	_wind_dir_x = dir_x


func is_busy() -> bool:
	return _mode != Mode.NONE


func locks_facing() -> bool:
	match _mode:
		Mode.NONE, Mode.RMB_DRAW, Mode.RMB_SPIN, Mode.THROW_EXTEND, Mode.THROW_APEX, Mode.THROW_RETRACT, Mode.RMB_SHEATHE, Mode.VAULT_KICK, Mode.SLIDE_REAP:
			return false
		Mode.THROW_WINDUP, Mode.THROW_WHIP_SNAP:
			return not (_last_is_sliding or _last_is_sprinting)
		_:
			return true


func is_zipping() -> bool:
	return _mode in [Mode.GRAPPLE_PULL, Mode.ZIP_TO_LARGE]


func is_grappling() -> bool:
	return is_zipping()


func is_throwing() -> bool:
	return _mode in [
		Mode.RMB_DRAW, Mode.RMB_SPIN, Mode.THROW_WINDUP, Mode.THROW_WHIP_SNAP,
		Mode.THROW_EXTEND, Mode.THROW_APEX, Mode.THROW_RETRACT, Mode.RMB_SHEATHE,
		Mode.PULL_ENEMY, Mode.PULL_EXECUTION, Mode.ZIP_TO_LARGE, Mode.ZIP_CLEAVE,
		Mode.VAULT_KICK, Mode.GRAPPLE_PULL
	]


func is_spinning_mobile() -> bool:
	return _mode in [
		Mode.RMB_DRAW, Mode.RMB_SPIN, Mode.THROW_EXTEND, Mode.THROW_APEX,
		Mode.THROW_RETRACT, Mode.RMB_SHEATHE
	]


func get_spin_phase_frame(frame_count: int = 8) -> int:
	var n: int = maxi(1, frame_count)
	var norm_a: float = fposmod(_spin_angle, TAU) / TAU
	return int(floor(norm_a * float(n))) % n


func notify_dash_started() -> void:
	# 1) Dashing NEVER cancels RMB_DRAW or RMB_SPIN — Hodan keeps spinning right through Dash & Sprint!
	if _mode in [Mode.RMB_DRAW, Mode.RMB_SPIN]:
		return
	# 2) If rope is currently out in flight or retracting -> BLAZING TURBO DASH-RETRACT (1850 px/s)!
	if _mode in [Mode.THROW_EXTEND, Mode.THROW_APEX, Mode.THROW_RETRACT] or (_mode == Mode.THROW_WHIP_SNAP and _snap_released_projectile):
		_mode = Mode.THROW_RETRACT
		_dash_turbo_retract = true
		_timer = 0.0
		_duration = 0.36
		var parent := get_parent()
		if parent and parent is CharacterBody2D:
			var owner_b := parent as CharacterBody2D
			var hand_w: Vector2 = owner_b.global_position + _smoothed_hand_local
			var to_h: Vector2 = (hand_w - _throw_tip_world).normalized()
			_throw_vel = to_h * 1850.0
			_spawn_spark_burst(owner_b.get_parent(), _throw_tip_world, to_h, 6, Color(0.84, 0.78, 0.68, 0.88))


func get_air_gravity_scale() -> float:
	var p: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	match _mode:
		Mode.AIR_WHIP:
			return 0.28 if p < 0.68 else 0.78
		Mode.PULL_ENEMY, Mode.PULL_EXECUTION, Mode.ZIP_CLEAVE:
			return 0.34
		_:
			return 1.0


func get_movement_speed_scale() -> float:
	match _mode:
		Mode.NONE, Mode.SLIDE_REAP, Mode.VAULT_KICK, Mode.RMB_SHEATHE:
			return 1.0
		Mode.THROW_EXTEND, Mode.THROW_APEX, Mode.THROW_RETRACT:
			return 0.98
		Mode.RMB_DRAW, Mode.RMB_SPIN:
			# Full athletic speed while spinning across walk, dash, sprint & glide!
			return 0.96
		Mode.POGO, Mode.AIR_WHIP:
			return 0.96
		Mode.THROW_WINDUP, Mode.THROW_WHIP_SNAP:
			return 0.94 if (_last_is_sprinting or _last_is_sliding) else 0.80
		Mode.WHIP_1, Mode.WHIP_2:
			return 0.58
		Mode.WHIP_3_VALMONT:
			return 0.38
		Mode.PULL_ENEMY, Mode.PULL_EXECUTION, Mode.ZIP_CLEAVE:
			return 0.28
		_:
			return 0.56


func get_desired_anim_name() -> String:
	match _mode:
		Mode.WHIP_1:
			return "whip1"
		Mode.WHIP_2:
			return "whip2"
		Mode.WHIP_3_VALMONT:
			return "whip3"
		Mode.AIR_WHIP:
			return "air_whip"
		Mode.RMB_DRAW, Mode.RMB_SPIN:
			# Always keep natural full-body idle/run/slide/dash_to_sprint/sprint/glide animations!
			return ""
		Mode.THROW_WINDUP, Mode.THROW_WHIP_SNAP:
			# Full-body hand-drawn Blasphemous throw pose (unless mid-slide/sprint, where locomotion stays fluid!)
			if _last_is_sliding or _last_is_sprinting:
				return ""
			return "air_whip" if _last_is_airborne else "whip3"
		Mode.THROW_EXTEND, Mode.THROW_APEX, Mode.THROW_RETRACT, Mode.RMB_SHEATHE:
			# Hold Hodan's forward-leaning throw follow-through & catch while not actively walking/running;
			# the instant the player presses A/D, jumps, slides, or sprints -> seamlessly releases into full locomotion!
			if not _last_is_airborne and not _last_is_sliding and not _last_is_sprinting and not _owner_move_input:
				return "whip3"
			return ""
		Mode.PULL_ENEMY, Mode.PULL_EXECUTION, Mode.ZIP_CLEAVE:
			return "air_whip" if _last_is_airborne else "charge_whip"
		Mode.ZIP_TO_LARGE, Mode.GRAPPLE_PULL:
			return "air_whip"
		Mode.VAULT_KICK:
			return "charge_whip"
		Mode.POGO, Mode.SLIDE_REAP:
			return "combat_poses"
		_:
			return ""


func get_desired_anim_frame() -> int:
	var p: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	match _mode:
		Mode.WHIP_1:
			if p < 0.12: return 0
			elif p < 0.25: return 1
			elif p < 0.34: return 2
			elif p < 0.50: return 3
			elif p < 0.72: return 4
			elif p < 0.82: return 5
			elif p < 0.91: return 6
			return 7
		Mode.WHIP_2:
			if p < 0.10: return 0
			elif p < 0.21: return 1
			elif p < 0.30: return 2
			elif p < 0.46: return 3
			elif p < 0.70: return 4
			elif p < 0.81: return 5
			elif p < 0.90: return 6
			return 7
		Mode.WHIP_3_VALMONT:
			if p < 0.12: return 0
			elif p < 0.26: return 1
			elif p < 0.35: return 2
			elif p < 0.49: return 3
			elif p < 0.67: return 4
			elif p < 0.79: return 5
			elif p < 0.90: return 6
			return 7
		Mode.AIR_WHIP:
			if p < 0.13: return 0
			elif p < 0.26: return 1
			elif p < 0.35: return 2
			elif p < 0.51: return 3
			elif p < 0.66: return 4
			elif p < 0.78: return 5
			elif p < 0.90: return 6
			return 7
		Mode.THROW_WINDUP:
			# Full-body hand-drawn coil-back (F0 -> F1)
			return 0 if p < 0.45 else 1
		Mode.THROW_WHIP_SNAP:
			# Full-body hand-drawn whip release & extension (F2 -> F3)
			return 2 if p < 0.38 else 3
		Mode.THROW_EXTEND:
			return 4
		Mode.THROW_APEX:
			return 4
		Mode.THROW_RETRACT:
			return 5
		Mode.RMB_SHEATHE:
			return 6 if p < 0.55 else 7
		Mode.PULL_ENEMY:
			return 5
		Mode.PULL_EXECUTION:
			if _last_is_airborne:
				return 2 if p < 0.35 else (3 if p < 0.72 else 6)
			return 5 if p < 0.24 else (6 if p < 0.76 else 0)
		Mode.ZIP_TO_LARGE, Mode.GRAPPLE_PULL:
			return 3
		Mode.ZIP_CLEAVE:
			if _last_is_airborne:
				return 2 if p < 0.30 else (3 if p < 0.70 else 6)
			return 6
		Mode.VAULT_KICK:
			return 7
		Mode.POGO:
			return 6
		Mode.SLIDE_REAP:
			return 7
		_:
			return 0


# ---------------------------------------------------------
# ZIPPING & VAULT-KICK SPRINGBOARD MOVEMENT (Large Enemies & Anchors!)
# ---------------------------------------------------------
func get_zip_velocity(owner_body: CharacterBody2D, light_pressed: bool) -> Vector2:
	var target_world: Vector2 = _grapple_target
	if _mode == Mode.ZIP_TO_LARGE:
		if is_instance_valid(_hooked_enemy):
			target_world = _hooked_enemy.global_position + Vector2(0.0, -44.0)
			_grapple_target = target_world
		else:
			_finish_action()
			return Vector2.ZERO

	var body_center: Vector2 = owner_body.global_position + Vector2(0.0, -54.0)
	var to_target: Vector2 = target_world - body_center
	var dist: float = to_target.length()

	if _mode == Mode.ZIP_TO_LARGE:
		if dist <= 62.0 or light_pressed:
			_start_zip_cleave(owner_body, to_target.normalized())
			return Vector2(float(_facing) * 140.0, -90.0)
		return to_target.normalized() * 680.0

	if dist <= 34.0:
		_finish_action()
		return Vector2(signf(to_target.x) * 155.0, -395.0)
	return to_target.normalized() * 620.0


func trigger_vault_kick(owner_body: CharacterBody2D, steer_dir: float) -> Vector2:
	var kick_x: float = steer_dir * 235.0 if absf(steer_dir) > 0.1 else (-float(_facing) * 185.0)
	var hit_target_pos: Vector2 = _grapple_target
	if _mode == Mode.ZIP_TO_LARGE and is_instance_valid(_hooked_enemy):
		hit_target_pos = _hooked_enemy.global_position + Vector2(0.0, -44.0)
		if _hooked_enemy.has_method(&"take_damage"):
			_hooked_enemy.call(&"take_damage", 18, Vector2(float(_facing), 0.35).normalized())
		_spawn_spark_burst(owner_body.get_parent(), hit_target_pos, Vector2(0.0, -1.0), 8, Color(0.86, 0.80, 0.72, 0.94))

	if has_node("/root/GameFeel"):
		var gf := get_node("/root/GameFeel")
		gf.hitstop(0.040, 0.06)
		gf.shake_camera(2.4, 0.10)
		gf.spawn_wing_wind_streak(owner_body.get_parent(), owner_body.global_position + Vector2(-24.0 * float(_facing), -78.0), _facing)
		gf.spawn_wing_wind_streak(owner_body.get_parent(), owner_body.global_position + Vector2(20.0 * float(_facing), -72.0), -_facing)

	_hooked_enemy = null
	_rope_line.visible = false
	_sickle_sprite.visible = false
	_mode = Mode.VAULT_KICK
	_timer = 0.0
	_duration = 0.24
	_pulse_body_juice(owner_body, Vector2(0.92, 1.09))
	return Vector2(kick_x, -515.0)


# ---------------------------------------------------------
# PUBLIC COMBAT TRIGGERS
# ---------------------------------------------------------
func _compute_aim_dir(owner_body: CharacterBody2D, aim_world_pos: Vector2, is_airborne: bool, use_deadzone: bool = false) -> Vector2:
	var origin_world: Vector2 = owner_body.global_position + Vector2(0.0, -36.0)
	var delta_vec: Vector2 = aim_world_pos - origin_world
	if delta_vec.length_squared() < 16.0:
		delta_vec = Vector2(float(_facing), 0.0)
	var aim_dir: Vector2 = delta_vec.normalized()
	if not use_deadzone or absf(delta_vec.x) > 16.0:
		_facing = 1 if aim_dir.x >= 0.0 else -1
	if not is_airborne and aim_dir.y > 0.28:
		aim_dir = Vector2(float(_facing) * 0.96, 0.28).normalized()
	return aim_dir


func request_light_attack(owner_body: CharacterBody2D, aim_world_pos: Vector2, is_airborne: bool, holding_down: bool, is_sliding: bool) -> int:
	if not weapon_unlocked:
		return 0
	if is_throwing():
		if _mode == Mode.RMB_SHEATHE:
			_finish_action()
		else:
			return 0

	if _mode != Mode.NONE:
		_attack_buffer_timer = 0.28
		return 0

	_last_is_airborne = is_airborne
	_attack_dir = _compute_aim_dir(owner_body, aim_world_pos, is_airborne)
	_reset_strike_flags()

	if is_airborne and (holding_down or _attack_dir.y > 0.72):
		_start_pogo()
		return _facing

	if is_airborne:
		_start_air_whip(owner_body)
		return _facing

	if is_sliding:
		_start_slide_reap(owner_body)
		return _facing

	if _combo_reset_timer > 0.0:
		_combo_step = (_combo_step % 3) + 1
	else:
		_combo_step = 1

	match _combo_step:
		1:
			_start_whip_1(owner_body)
		2:
			_start_whip_2(owner_body)
		_:
			_start_whip_3_valmont(owner_body)
	return _facing


func request_rmb_press(owner_body: CharacterBody2D, aim_world_pos: Vector2, is_airborne: bool, is_sliding: bool) -> int:
	if not weapon_unlocked:
		return 0
	if _mode == Mode.RMB_SHEATHE:
		_mode = Mode.RMB_DRAW
		_timer = 0.06
		_duration = 0.16
		_rmb_queued_release = false
		return 0
	if _mode != Mode.NONE or _throw_cooldown_timer > 0.0:
		return 0

	_last_is_airborne = is_airborne
	_last_is_sliding = is_sliding
	_reset_strike_flags()
	_combo_step = 0
	_combo_reset_timer = 0.0
	_mode = Mode.RMB_DRAW
	_timer = 0.0
	_duration = 0.16
	_rmb_queued_release = false
	_spin_timer = 0.0
	_spin_ratio = 0.0
	_spin_ang_vel = 0.0
	_spin_full_cued = false
	_spin_spark_timer = 0.0
	_throw_dir = _compute_aim_dir(owner_body, aim_world_pos, true)
	_attack_dir = _throw_dir
	_spin_angle = PI * 0.55

	var start_dir: int = _body_facing if (_owner_speed_x > 18.0 or is_sliding) else _facing
	var start_hand: Vector2 = _get_locomotion_hand_anchor(owner_body, start_dir)
	_smoothed_hand_local = start_hand
	_hand_anchor_ready = true
	_rope.reset_at_point(owner_body.global_position + start_hand, 4.5)
	_sickle_visual_rot = PI * 0.5
	return _facing if (_owner_speed_x <= 18.0 and not is_sliding) else 0


func _reset_strike_flags() -> void:
	_lunge_fired = false
	_smear_fired = false
	_tip_crack_fired = false
	_recoil_fired = false
	_wingbeat_vfx_fired = false
	_whip_seeded = false
	_snap_released_projectile = false
	_dash_turbo_retract = false
	_already_hit.clear()


func _process(_delta: float) -> void:
	# Render-frame root weld: even at 120/144Hz or mid-squash tween, pin rope point[0] 100.0% to the rendered fist!
	if _mode == Mode.NONE or not _rope_line or not _rope_line.visible or not _rope or not _rope.is_initialized():
		return
	var owner_b := get_parent() as CharacterBody2D
	if owner_b:
		reweld_rope_root_now(owner_b)


func reweld_rope_root_now(owner_body: CharacterBody2D) -> void:
	if not _rope_line or not _rope_line.visible or not _rope or not _rope.is_initialized():
		return
	var active_dir: int = _facing if locks_facing() else _body_facing
	var cur_hand: Vector2 = _get_hand_anchor(owner_body) if get_desired_anim_name() != "" else _get_locomotion_hand_anchor(owner_body, active_dir)
	_smoothed_hand_local = cur_hand
	var hand_w: Vector2 = owner_body.global_position + cur_hand
	_rope.pos[0] = hand_w
	_rope.old_pos[0] = hand_w
	var pts: PackedVector2Array = _rope_line.points
	if pts.size() >= 1:
		pts[0] = to_local(hand_w)
		_rope_line.points = pts


func tick_combat(
	delta: float,
	owner_body: CharacterBody2D,
	facing: int,
	is_airborne: bool,
	holding_down: bool,
	is_sliding: bool,
	aim_world_pos: Vector2 = Vector2.ZERO,
	rmb_held: bool = false,
	is_moving_input: bool = false
) -> int:
	_time += delta
	_last_is_airborne = is_airborne
	_last_is_sliding = is_sliding
	_last_is_sprinting = (owner_body.has_method(&"is_sprinting") and bool(owner_body.call(&"is_sprinting")))
	_owner_speed_x = absf(owner_body.velocity.x)
	_owner_move_input = is_moving_input
	_body_facing = facing
	_throw_cooldown_timer = maxf(0.0, _throw_cooldown_timer - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _attack_buffer_timer > 0.0:
		_attack_buffer_timer = maxf(0.0, _attack_buffer_timer - delta)

	_smoothed_wind = lerpf(_smoothed_wind, _target_wind, clampf(delta * 7.5, 0.0, 1.0))
	_rope.wind_strength = _smoothed_wind
	_rope.wind_dir_x = _wind_dir_x

	var target_aim: Vector2 = aim_world_pos if aim_world_pos != Vector2.ZERO else (owner_body.global_position + Vector2(float(facing) * 140.0, -56.0))

	if _mode == Mode.NONE:
		if _attack_buffer_timer > 0.0:
			_attack_buffer_timer = 0.0
			return request_light_attack(owner_body, target_aim, is_airborne, holding_down, is_sliding)
		return 0

	_timer += delta
	var prog: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)

	# Early LMB combo cancel
	if _attack_buffer_timer > 0.0:
		var can_cancel: bool = (
			(_mode == Mode.WHIP_1 and prog >= 0.72)
			or (_mode == Mode.WHIP_2 and prog >= 0.74)
			or (_mode == Mode.AIR_WHIP and prog >= 0.78)
		)
		if can_cancel:
			_attack_buffer_timer = 0.0
			_finish_action()
			return request_light_attack(owner_body, target_aim, is_airborne, holding_down, is_sliding)

	# Sync rendered sprite pose FIRST so the fist pixel & Verlet rope root match 100.0% on the EXACT same frame!
	if owner_body.has_method(&"sync_combat_visual_pose"):
		owner_body.call(&"sync_combat_visual_pose")

	var active_dir: int = _facing if locks_facing() else _body_facing
	var raw_hand: Vector2 = _get_hand_anchor(owner_body) if get_desired_anim_name() != "" else _get_locomotion_hand_anchor(owner_body, active_dir)
	# ALWAYS instant-weld rope root to exact rendered fist (ZERO lerping lag, ZERO floating rope-to-hand gap!)
	_smoothed_hand_local = raw_hand
	_hand_anchor_ready = true
	var hand_local: Vector2 = _smoothed_hand_local
	var mode_before: Mode = _mode
	var ret_facing: int = 0

	match _mode:
		Mode.WHIP_1:
			_tick_whip_attack(delta, owner_body, hand_local, 168.0, 22, 34, 0.34, 0.50, 0.61, 0.72, -14.0, 290.0, false)
		Mode.WHIP_2:
			_tick_whip_attack(delta, owner_body, hand_local, 188.0, 26, 40, 0.30, 0.46, 0.58, 0.70, 16.0, -320.0, false)
		Mode.WHIP_3_VALMONT:
			_tick_whip_attack(delta, owner_body, hand_local, 232.0, 34, 58, 0.35, 0.49, 0.67, 0.79, 0.0, 380.0, true)
		Mode.AIR_WHIP:
			if not _wingbeat_vfx_fired and prog >= 0.26:
				_wingbeat_vfx_fired = true
				if owner_body.has_method(&"trigger_aerial_wing_stall"):
					owner_body.call(&"trigger_aerial_wing_stall", true)
			_tick_whip_attack(delta, owner_body, hand_local, 192.0, 25, 42, 0.35, 0.51, 0.66, 0.78, -6.0, 280.0, false)
		Mode.POGO:
			_tick_pogo(delta, owner_body, hand_local)
		Mode.SLIDE_REAP:
			_tick_slide_reap(delta, owner_body, hand_local)
		Mode.RMB_DRAW:
			ret_facing = _tick_rmb_draw(delta, owner_body, target_aim, hand_local, rmb_held)
		Mode.RMB_SPIN:
			ret_facing = _tick_rmb_spin(delta, owner_body, target_aim, hand_local, rmb_held)
		Mode.THROW_WINDUP:
			ret_facing = _tick_throw_windup(delta, owner_body, target_aim, hand_local)
		Mode.THROW_WHIP_SNAP:
			ret_facing = _tick_throw_whip_snap(delta, owner_body, hand_local)
		Mode.THROW_EXTEND:
			_tick_throw_extend(delta, owner_body, hand_local)
		Mode.THROW_APEX:
			_tick_throw_apex(delta, owner_body, hand_local)
		Mode.THROW_RETRACT:
			_tick_throw_retract(delta, owner_body, hand_local)
		Mode.RMB_SHEATHE:
			_tick_rmb_sheathe(delta, owner_body, hand_local)
		Mode.PULL_ENEMY:
			_tick_pull_enemy(delta, owner_body, hand_local)
		Mode.PULL_EXECUTION:
			_tick_pull_execution(owner_body, hand_local)
		Mode.ZIP_TO_LARGE, Mode.GRAPPLE_PULL:
			_tick_zip_visuals(delta, owner_body, hand_local)
		Mode.ZIP_CLEAVE:
			_tick_zip_cleave(owner_body, hand_local)
		Mode.VAULT_KICK:
			_rope_line.visible = false
			_sickle_sprite.visible = false
			if prog >= 1.0:
				_finish_action()

	# If _mode switched mid-tick (e.g., THROW_APEX -> THROW_RETRACT or THROW_WINDUP -> THROW_WHIP_SNAP),
	# re-sync sprite frame AND weld rope point[0] to the newly displayed fist so ZERO gap ever appears!
	if _mode != mode_before and _mode != Mode.NONE:
		if owner_body.has_method(&"sync_combat_visual_pose"):
			owner_body.call(&"sync_combat_visual_pose")
		if _rope_line.visible and _rope.is_initialized():
			var post_dir: int = _facing if locks_facing() else _body_facing
			var post_hand: Vector2 = _get_hand_anchor(owner_body) if get_desired_anim_name() != "" else _get_locomotion_hand_anchor(owner_body, post_dir)
			_smoothed_hand_local = post_hand
			var post_world: Vector2 = owner_body.global_position + post_hand
			_rope.pos[0] = post_world
			_rope.old_pos[0] = post_world
			_rope_line.points = _rope.build_local_points(self)

	return ret_facing


# ---------------------------------------------------------
# MELEE & AERIAL STARTERS
# ---------------------------------------------------------
func _start_whip_1(owner_body: CharacterBody2D) -> void:
	_mode = Mode.WHIP_1
	_timer = 0.0
	_duration = 0.46
	_combo_reset_timer = 0.85
	_hand_anchor_ready = false
	if owner_body.is_on_floor() and absf(owner_body.velocity.x) < 40.0:
		owner_body.velocity.x = lerpf(owner_body.velocity.x, -float(_facing) * 18.0, 0.5)
	_pulse_body_juice(owner_body, Vector2(0.96, 1.04))


func _start_whip_2(owner_body: CharacterBody2D) -> void:
	_mode = Mode.WHIP_2
	_timer = 0.0
	_duration = 0.48
	_combo_reset_timer = 0.88
	_hand_anchor_ready = false
	if owner_body.is_on_floor() and absf(owner_body.velocity.x) < 40.0:
		owner_body.velocity.x = lerpf(owner_body.velocity.x, -float(_facing) * 20.0, 0.5)
	_pulse_body_juice(owner_body, Vector2(0.95, 1.05))


func _start_whip_3_valmont(owner_body: CharacterBody2D) -> void:
	_mode = Mode.WHIP_3_VALMONT
	_timer = 0.0
	_duration = 0.74
	_combo_reset_timer = 0.0
	_hand_anchor_ready = false
	if owner_body.is_on_floor() and absf(owner_body.velocity.x) < 55.0:
		owner_body.velocity.x = lerpf(owner_body.velocity.x, -float(_facing) * 32.0, 0.6)
	_pulse_body_juice(owner_body, Vector2(0.93, 1.06))


func _start_air_whip(owner_body: CharacterBody2D) -> void:
	_mode = Mode.AIR_WHIP
	_timer = 0.0
	_duration = 0.48
	_combo_step = 0
	_combo_reset_timer = 0.0
	_hand_anchor_ready = false
	if owner_body.has_method(&"trigger_aerial_wing_stall"):
		owner_body.call(&"trigger_aerial_wing_stall", false)
	_pulse_body_juice(owner_body, Vector2(0.96, 1.04))


func _start_pogo() -> void:
	_mode = Mode.POGO
	_timer = 0.0
	_duration = 0.34
	_hand_anchor_ready = false


func _start_slide_reap(owner_body: CharacterBody2D) -> void:
	_mode = Mode.SLIDE_REAP
	_timer = 0.0
	_duration = 0.36
	_hand_anchor_ready = false
	_disturb_nearby_foliage(owner_body, owner_body.global_position + Vector2(float(_facing) * 75.0, -14.0), float(_facing) * 1.8)


func _render_verlet_visuals(tip_rot_rad: float, sickle_scale: float, sickle_alpha: float = 1.0, rope_alpha: float = 1.0, tint: Color = Color.WHITE) -> void:
	_rope_line.visible = rope_alpha > 0.02
	_rope_line.points = _rope.build_local_points(self)
	_rope_line.modulate = Color(tint.r, tint.g, tint.b, clampf(rope_alpha, 0.0, 1.0))

	_sickle_sprite.visible = sickle_alpha > 0.02
	_sickle_sprite.position = to_local(_rope.get_tip_world())
	_sickle_sprite.rotation = tip_rot_rad
	_sickle_sprite.scale = Vector2(sickle_scale, sickle_scale)
	_sickle_sprite.modulate = Color(tint.r, tint.g, tint.b, clampf(sickle_alpha, 0.0, 1.0))


# ---------------------------------------------------------
# 1. RMB_DRAW: SMOOTH SHORT-LEASH PENDULUM ENTRY WELDED 1:1 TO CIRCLING FIST!
# ---------------------------------------------------------
func _tick_rmb_draw(delta: float, owner_body: CharacterBody2D, aim_world_pos: Vector2, hand_local: Vector2, rmb_held: bool) -> int:
	_throw_dir = _compute_aim_dir(owner_body, aim_world_pos, true, true)
	_attack_dir = _throw_dir
	var active_dir: int = _body_facing
	var df: float = float(active_dir)

	if not rmb_held:
		_rmb_queued_release = true

	var t: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - t, 2.4)
	var hand_world: Vector2 = owner_body.global_position + hand_local

	# True Right-Handed Depth: Facing RIGHT -> near foreground (+2); Facing LEFT -> far right hand BEHIND cloak (-1)!
	var far_left_hand: bool = active_dir < 0
	_sickle_sprite.z_index = -1 if far_left_hand else 2
	_rope_line.z_index = -1 if far_left_hand else 1
	_rope_line.width = 2.8
	var draw_tint: Color = Color(0.84, 0.86, 0.92, 1.0) if far_left_hand else Color.WHITE

	_spin_ang_vel = lerpf(2.8, 7.6, eased)
	_spin_angle = fposmod(_spin_angle + _spin_ang_vel * delta, TAU)
	var rx: float = lerpf(5.0, 13.5, eased)
	var ry: float = lerpf(6.0, 14.5, eased)
	var radial := Vector2(cos(_spin_angle) * df * rx, sin(_spin_angle) * ry)
	var orb_tangent := Vector2(-sin(_spin_angle) * df * rx, cos(_spin_angle) * ry)
	var target_tip_world: Vector2 = hand_world + radial

	var drag_n: Vector2 = -orb_tangent.normalized() if orb_tangent.length_squared() > 0.01 else Vector2.UP
	var rad_n: Vector2 = radial.normalized() if radial.length_squared() > 0.01 else Vector2.RIGHT
	var spin_curve: Vector2 = (drag_n * 950.0 + rad_n * 280.0) * eased
	_rope.step(delta, hand_world, true, target_tip_world, maxf(8.0, radial.length() * 1.18), 1.20, 0.56, spin_curve)

	var tang: Vector2 = _rope.get_tip_tangent()
	var desired_rot: float = tang.angle() + (0.35 if df > 0.0 else PI - 0.35)
	_sickle_visual_rot = lerp_angle(_sickle_visual_rot, desired_rot, clampf(delta * 20.0, 0.0, 1.0))
	_sickle_sprite.flip_h = active_dir < 0
	_render_verlet_visuals(_sickle_visual_rot, lerpf(0.56, 0.78, eased), eased, eased, draw_tint)

	if t >= 1.0:
		if _rmb_queued_release:
			return _begin_throw_windup(owner_body, aim_world_pos)
		_mode = Mode.RMB_SPIN
		_timer = 0.0
		_duration = 1.0
	return 0 if (_owner_speed_x > 18.0 or _last_is_sliding or _last_is_sprinting) else _facing


# ---------------------------------------------------------
# 2. RMB_SPIN: PHASE-LOCKED CIRCLING WRIST + LIVING CURVED HEMP ROPE!
# ---------------------------------------------------------
func _tick_rmb_spin(delta: float, owner_body: CharacterBody2D, aim_world_pos: Vector2, hand_local: Vector2, rmb_held: bool) -> int:
	_throw_dir = _compute_aim_dir(owner_body, aim_world_pos, true, true)
	_attack_dir = _throw_dir
	var active_dir: int = _body_facing
	var df: float = float(active_dir)

	if not rmb_held:
		return _begin_throw_windup(owner_body, aim_world_pos)

	_spin_timer += delta
	_spin_ratio = clampf(_spin_timer / _spin_full_time, 0.0, 1.0)
	var target_vel: float = lerpf(7.6, 13.8, _spin_ratio)
	_spin_ang_vel = lerpf(_spin_ang_vel, target_vel, clampf(delta * 8.5, 0.0, 1.0))
	_spin_angle = fposmod(_spin_angle + _spin_ang_vel * delta, TAU)

	var hand_world: Vector2 = owner_body.global_position + hand_local
	var rx: float = lerpf(13.5, 19.0, _spin_ratio)
	var ry: float = lerpf(14.5, 20.5, _spin_ratio)
	# Exact mirrored orbit welded to TRUE RIGHT FIST (in front when facing right, behind cloak when facing left!)
	var radial := Vector2(cos(_spin_angle) * df * rx, sin(_spin_angle) * ry)
	var orb_tangent := Vector2(-sin(_spin_angle) * df * rx, cos(_spin_angle) * ry)
	var target_tip_world: Vector2 = hand_world + radial

	# True Right-Handed 3D depth sorting:
	# - Facing RIGHT (+1): Right hand is NEAR -> spins in front of cloak (z=+2 / -1 on back arc)
	# - Facing LEFT  (-1): Right hand is FAR  -> ALWAYS spins cleanly BEHIND torso/cloak (z=-1) while near left arm stays bare!
	var depth_01: float = clampf((cos(_spin_angle) + 1.0) * 0.5, 0.0, 1.0)
	var in_front: bool = (active_dir > 0) and (depth_01 >= 0.30)
	_sickle_sprite.z_index = 2 if in_front else -1
	_rope_line.z_index = 1 if in_front else -1
	var depth_tint: Color = Color.WHITE if in_front else Color(0.84, 0.86, 0.92, 1.0)
	_rope_line.width = 2.8

	# Real physical trailing air-drag + centrifugal bow so the hemp cord curves organically like a real whip!
	var drag_n: Vector2 = -orb_tangent.normalized() if orb_tangent.length_squared() > 0.01 else Vector2.UP
	var rad_n: Vector2 = radial.normalized() if radial.length_squared() > 0.01 else Vector2.RIGHT
	var bow_strength: float = lerpf(1150.0, 1850.0, _spin_ratio)
	var spin_curve: Vector2 = drag_n * bow_strength + rad_n * lerpf(320.0, 560.0, _spin_ratio)
	var leash_len: float = radial.length()
	_rope.step(delta, hand_world, true, target_tip_world, maxf(10.0, leash_len * 1.16), 1.24, 0.72, spin_curve)

	var desired_rot: float = orb_tangent.angle() + (0.35 if df > 0.0 else PI - 0.35)
	_sickle_visual_rot = lerp_angle(_sickle_visual_rot, desired_rot, clampf(delta * 24.0, 0.0, 1.0))
	_sickle_sprite.flip_h = active_dir < 0
	_render_verlet_visuals(_sickle_visual_rot, lerpf(0.72, 0.82, depth_01), 1.0, 1.0, depth_tint)

	if _spin_ratio >= 0.45:
		_whirl_blur_sprite.visible = true
		_whirl_blur_sprite.position = to_local(hand_world)
		_whirl_blur_sprite.flip_h = active_dir < 0
		_whirl_blur_sprite.z_index = 1
		_whirl_blur_sprite.scale = Vector2(rx / 38.0, ry / 18.0)
		_whirl_blur_sprite.frame = int(floor(fposmod(_spin_angle, TAU) / (PI * 0.5))) % 4
		var a: float = clampf((_spin_ratio - 0.45) / 0.55, 0.0, 1.0) * 0.22
		_whirl_blur_sprite.modulate = Color(0.92, 0.90, 0.86, a)
	else:
		_whirl_blur_sprite.visible = false

	if not _spin_full_cued and _spin_ratio >= 1.0:
		_spin_full_cued = true
		_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 24.0, to_local(_rope.get_tip_world()), false, Vector2(0.62, 0.62), 0.0)
		_spawn_spark_burst(owner_body.get_parent(), _rope.get_tip_world(), orb_tangent.normalized(), 4, Color(0.84, 0.78, 0.68, 0.85))
		if has_node("/root/GameFeel"):
			get_node("/root/GameFeel").shake_camera(0.8, 0.06)

	_spin_spark_timer -= delta
	if _spin_ratio >= 0.85 and _spin_spark_timer <= 0.0:
		_spin_spark_timer = 0.34
		_spawn_spark_burst(owner_body.get_parent(), _rope.get_tip_world(), orb_tangent.normalized(), 2, Color(0.78, 0.72, 0.62, 0.66))

	return 0 if (_owner_speed_x > 18.0 or _last_is_sliding or _last_is_sprinting) else _facing


# ---------------------------------------------------------
# 3. THROW_WINDUP (0.13s): CRISP FULL-BODY HAND-DRAWN COIL-BACK!
# ---------------------------------------------------------
func _begin_throw_windup(owner_body: CharacterBody2D, aim_world_pos: Vector2) -> int:
	_whirl_blur_sprite.visible = false
	_reset_strike_flags()
	_throw_charge_power = _spin_ratio
	_throw_dir = _compute_aim_dir(owner_body, aim_world_pos, true, false)
	_attack_dir = _throw_dir
	_throw_max_dist = lerpf(268.0, 360.0, _throw_charge_power)
	# MUCH FASTER outbound & return speeds while keeping crisp readable curved Verlet wave!
	_throw_speed_out = lerpf(820.0, 1020.0, _throw_charge_power)
	_throw_speed_back = lerpf(1040.0, 1240.0, _throw_charge_power)

	_mode = Mode.THROW_WINDUP
	_timer = 0.0
	_duration = lerpf(0.11, 0.14, _throw_charge_power)
	_pulse_body_juice(owner_body, Vector2(0.95, 1.05))
	return _facing if not (_last_is_sliding or _last_is_sprinting) else 0


func _tick_throw_windup(delta: float, owner_body: CharacterBody2D, aim_world_pos: Vector2, hand_local: Vector2) -> int:
	_throw_dir = _compute_aim_dir(owner_body, aim_world_pos, true, false)
	_attack_dir = _throw_dir
	var f: float = float(_facing)

	var t: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	var coil: float = 1.0 - pow(1.0 - t, 2.2)
	var hand_world: Vector2 = owner_body.global_position + hand_local

	# Live Verlet rope & sickle swing behind Hodan into a taut back-loop!
	var back_loop_tip: Vector2 = hand_world + Vector2(-f * lerpf(12.0, 22.0, coil), lerpf(6.0, -10.0, coil))
	_sickle_sprite.z_index = 2 if _facing > 0 else -1
	_rope_line.z_index = 1 if _facing > 0 else -1
	_rope_line.width = 3.0
	_rope.step(delta, hand_world, true, back_loop_tip, maxf(14.0, hand_world.distance_to(back_loop_tip) * 1.14), 1.16, 0.64)

	var tang: Vector2 = _rope.get_tip_tangent()
	_sickle_visual_rot = lerp_angle(_sickle_visual_rot, tang.angle() + (0.35 if f > 0.0 else PI - 0.35), clampf(delta * 18.0, 0.0, 1.0))
	_sickle_sprite.flip_h = _facing < 0
	_render_verlet_visuals(_sickle_visual_rot, lerpf(0.86, 0.96, coil), 1.0, 1.0)

	if t >= 1.0:
		_mode = Mode.THROW_WHIP_SNAP
		_timer = 0.0
		_duration = 0.11
		_snap_released_projectile = false
	return _facing if not (_last_is_sliding or _last_is_sprinting) else 0


# ---------------------------------------------------------
# 4. THROW_WHIP_SNAP (0.11s): FULL-BODY HAND-DRAWN EXPLOSIVE CAST!
# ---------------------------------------------------------
func _tick_throw_whip_snap(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> int:
	var f: float = float(_facing)
	var t: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	var hand_world: Vector2 = owner_body.global_position + hand_local

	_sickle_sprite.z_index = 2
	_rope_line.z_index = 1
	_sickle_sprite.flip_h = _facing < 0

	# Release projectile right as Hodan hits peak full-arm extension ("whip3"/"air_whip" F3)!
	if not _snap_released_projectile:
		if t < 0.42:
			var arc_u: float = t / 0.42
			var whip_tip: Vector2 = hand_world + _throw_dir * lerpf(-12.0, 26.0, arc_u) + Vector2(0.0, -sin(arc_u * PI) * 14.0)
			_rope.step(delta, hand_world, true, whip_tip, maxf(18.0, hand_world.distance_to(whip_tip) * 1.12), 1.14, 0.80)
			_sickle_visual_rot += delta * 22.0 * f
			_render_verlet_visuals(_sickle_visual_rot, 0.98, 1.0, 1.0)
		else:
			_snap_released_projectile = true
			_throw_tip_world = _rope.get_tip_world()
			var loft_y: float = -44.0 * (1.0 - absf(_throw_dir.y) * 0.65)
			_throw_vel = _throw_dir * _throw_speed_out + Vector2(0.0, loft_y)

			# Inject physical transverse whip-crack wave down all 24 Verlet hemp segments!
			var perp_up: Vector2 = Vector2(-_throw_dir.y, _throw_dir.x) * f
			_rope.inject_whip_wave(-perp_up, lerpf(280.0, 400.0, _throw_charge_power), delta)

			# Forward momentum pull as Hodan leans into the cast (reinforced by baked +4px forward lean on whip3 F3-F4!)
			if not _last_is_sliding and not _last_is_sprinting:
				var throw_pull_x: float = (76.0 if owner_body.is_on_floor() else 42.0) * lerpf(0.85, 1.15, _throw_charge_power)
				owner_body.velocity.x = lerpf(owner_body.velocity.x, f * throw_pull_x, 0.72)

			_pulse_body_juice(owner_body, Vector2(1.06, 0.94))
			_spawn_spark_burst(owner_body.get_parent(), hand_world + _throw_dir * 16.0, _throw_dir, 6, Color(0.82, 0.76, 0.66, 0.86))
			if _throw_charge_power >= 0.40:
				var vfx_rot: float = _throw_dir.angle() if _facing > 0 else (-_throw_dir).angle()
				_spawn_vfx_sheet(owner_body, _tex_whip_smear, 5, 18.0, hand_local + _throw_dir * (_throw_max_dist * 0.34), false, Vector2(1.12, 0.84), vfx_rot)
				if has_node("/root/GameFeel"):
					get_node("/root/GameFeel").shake_camera(2.0, 0.08)
	else:
		var prev_tip: Vector2 = _throw_tip_world
		_throw_vel.y += 145.0 * delta
		_throw_tip_world += _throw_vel * delta
		var dist: float = hand_world.distance_to(_throw_tip_world)
		_rope.step(delta, hand_world, true, _throw_tip_world, maxf(20.0, dist), 1.14, 0.96)
		_sickle_visual_rot += delta * lerpf(18.0, 26.0, _throw_charge_power) * f
		_render_verlet_visuals(_sickle_visual_rot, 1.0, 1.0, 1.0)
		if _check_throw_contacts(owner_body, prev_tip, _throw_tip_world, hand_world):
			return _facing if not (_last_is_sliding or _last_is_sprinting) else 0

	if t >= 1.0:
		_mode = Mode.THROW_EXTEND
		_timer = 0.0
		_duration = 0.45
	return _facing if not (_last_is_sliding or _last_is_sprinting) else 0


# ---------------------------------------------------------
# 5. THROW_EXTEND: FAST CURVED VERLET FLIGHT (HODAN STAYS FULLY MOBILE!)
# ---------------------------------------------------------
func _tick_throw_extend(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var hand_world: Vector2 = owner_body.global_position + hand_local

	var prev_tip: Vector2 = _throw_tip_world
	_throw_vel.y += 145.0 * delta
	_throw_tip_world += _throw_vel * delta

	var dist: float = hand_world.distance_to(_throw_tip_world)
	var frac: float = clampf(dist / _throw_max_dist, 0.0, 1.0)
	var dyn_slack: float = lerpf(1.15, 1.02, frac * frac)
	_rope_line.z_index = 1
	_sickle_sprite.z_index = 2
	_rope.step(delta, hand_world, true, _throw_tip_world, maxf(18.0, dist), dyn_slack, 0.97)

	_sickle_visual_rot += delta * lerpf(18.0, 26.0, _throw_charge_power) * float(_facing)
	_sickle_sprite.flip_h = _facing < 0
	_render_verlet_visuals(_sickle_visual_rot, 1.0, 1.0, 1.0)
	_disturb_nearby_foliage(owner_body, _throw_tip_world, _throw_dir.x * 1.8)

	if _check_throw_contacts(owner_body, prev_tip, _throw_tip_world, hand_world):
		return

	if dist >= _throw_max_dist or _timer >= _duration:
		_mode = Mode.THROW_APEX
		_timer = 0.0
		_duration = 0.065
		var crack_sc: float = lerpf(0.88, 1.38, _throw_charge_power)
		_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 24.0, to_local(_throw_tip_world), false, Vector2(crack_sc, crack_sc))
		_spawn_spark_burst(owner_body.get_parent(), _throw_tip_world, _throw_dir, 9 if _throw_charge_power >= 0.70 else 5, Color(0.84, 0.78, 0.68, 0.90))
		if _throw_charge_power >= 0.70 and has_node("/root/GameFeel"):
			get_node("/root/GameFeel").shake_camera(2.6, 0.10)


func _check_throw_contacts(owner_body: CharacterBody2D, prev_tip: Vector2, next_tip: Vector2, hand_world: Vector2) -> bool:
	var grapple_hit: Variant = _find_grapple_point(owner_body, next_tip, 28.0)
	if grapple_hit is Vector2:
		_grapple_target = grapple_hit as Vector2
		_throw_tip_world = _grapple_target
		_mode = Mode.GRAPPLE_PULL
		_timer = 0.0
		_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 22.0, to_local(_grapple_target), false, Vector2(1.05, 1.05))
		_spawn_spark_burst(owner_body.get_parent(), _grapple_target, -_throw_dir, 9, Color(0.86, 0.80, 0.72, 0.95))
		if has_node("/root/GameFeel"):
			get_node("/root/GameFeel").hitstop(0.040, 0.05)
			get_node("/root/GameFeel").shake_camera(2.4, 0.10)
		return true

	var hooked: Node2D = _find_hookable_enemy(owner_body, prev_tip, next_tip)
	if hooked != null:
		_hooked_enemy = hooked
		_throw_tip_world = hooked.global_position + Vector2(0.0, -36.0)
		var is_large: bool = hooked.is_in_group(&"enemy_large") or hooked.is_in_group(&"boss")
		var impact_dmg: int = int(lerpf(14.0, 26.0, _throw_charge_power))
		if hooked.has_method(&"take_damage"):
			hooked.call(&"take_damage", impact_dmg, _throw_dir)
		_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 22.0, to_local(_throw_tip_world), false, Vector2(1.15, 1.15))
		_spawn_spark_burst(owner_body.get_parent(), _throw_tip_world, -_throw_dir, 10, Color(0.88, 0.80, 0.70, 0.96))
		if has_node("/root/GameFeel"):
			get_node("/root/GameFeel").hitstop(0.048, 0.04)
			get_node("/root/GameFeel").shake_camera(2.8, 0.12)

		if is_large:
			_grapple_target = hooked.global_position + Vector2(0.0, -44.0)
			_mode = Mode.ZIP_TO_LARGE
			_timer = 0.0
			_duration = 0.65
		else:
			_hooked_enemy_start = hooked.global_position
			_mode = Mode.PULL_ENEMY
			_timer = 0.0
			_duration = 0.25
			if hooked.has_method(&"on_rope_snatched"):
				hooked.call(&"on_rope_snatched", owner_body)
		return true

	var space := owner_body.get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(prev_tip, next_tip, 1)
	query.exclude = [owner_body.get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector2 = hit["position"]
		var hit_norm: Vector2 = hit["normal"]
		_throw_tip_world = hit_pos
		_throw_vel = (hand_world - hit_pos).normalized() * 260.0 + hit_norm * 130.0
		_mode = Mode.THROW_RETRACT
		_timer = 0.0
		_duration = 0.45
		_spawn_spark_burst(owner_body.get_parent(), hit_pos, hit_norm, 8, Color(0.86, 0.78, 0.64, 0.92))
		if has_node("/root/GameFeel"):
			get_node("/root/GameFeel").shake_camera(1.8, 0.08)
		return true
	return false


# ---------------------------------------------------------
# 6. THROW_APEX -> FAST THROW_RETRACT (TURBO ON DASH!) -> RMB_SHEATHE
# ---------------------------------------------------------
func _tick_throw_apex(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var p: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	var hand_world: Vector2 = owner_body.global_position + hand_local

	_throw_vel = _throw_vel.lerp(Vector2(0.0, 48.0), clampf(delta * 18.0, 0.0, 1.0))
	_throw_tip_world += _throw_vel * delta
	var dist: float = hand_world.distance_to(_throw_tip_world)
	if dist > _throw_max_dist:
		_throw_tip_world = hand_world + (_throw_tip_world - hand_world).normalized() * _throw_max_dist
		dist = _throw_max_dist

	_rope.step(delta, hand_world, true, _throw_tip_world, maxf(16.0, dist), lerpf(1.03, 1.01, p), 1.0)
	_sickle_visual_rot = lerp_angle(_sickle_visual_rot, _rope.get_tip_tangent().angle(), clampf(delta * 16.0, 0.0, 1.0))
	_render_verlet_visuals(_sickle_visual_rot, 1.0, 1.0, 1.0)

	if p >= 1.0:
		_mode = Mode.THROW_RETRACT
		_timer = 0.0
		_duration = 0.48
		var to_hand: Vector2 = (hand_world - _throw_tip_world).normalized()
		var perp: Vector2 = Vector2(-to_hand.y, to_hand.x)
		_rope.inject_whip_wave(perp, 210.0 * float(_facing), delta)


func _tick_throw_retract(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var hand_world: Vector2 = owner_body.global_position + hand_local
	var to_hand: Vector2 = hand_world - _throw_tip_world
	var dist: float = to_hand.length()

	var catch_dist: float = 28.0 if _dash_turbo_retract else 22.0
	if dist <= catch_dist or _timer >= _duration:
		_begin_rmb_sheathe()
		return

	var ret_speed: float = 1850.0 if _dash_turbo_retract else _throw_speed_back
	var steer_rate: float = 28.0 if _dash_turbo_retract else 18.0
	var sag_bias: float = 6.0 if _dash_turbo_retract else 22.0
	var rope_slack: float = 1.04 if _dash_turbo_retract else 1.12

	var desired_v: Vector2 = to_hand.normalized() * ret_speed + Vector2(0.0, sag_bias)
	_throw_vel = _throw_vel.lerp(desired_v, clampf(delta * steer_rate, 0.0, 1.0))
	_throw_tip_world += _throw_vel * delta
	dist = hand_world.distance_to(_throw_tip_world)

	_rope.step(delta, hand_world, true, _throw_tip_world, maxf(14.0, dist), rope_slack, 0.96)
	_sickle_visual_rot -= delta * (28.0 if _dash_turbo_retract else 17.0) * float(_facing)
	_render_verlet_visuals(_sickle_visual_rot, 0.96, 1.0, 1.0)


func _begin_rmb_sheathe() -> void:
	_whirl_blur_sprite.visible = false
	_mode = Mode.RMB_SHEATHE
	_timer = 0.0
	_duration = 0.08 if _dash_turbo_retract else 0.11
	_throw_cooldown_timer = 0.10


func _tick_rmb_sheathe(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var t: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	var rem: float = 1.0 - t * t
	var hand_world: Vector2 = owner_body.global_position + hand_local

	var settle_tip: Vector2 = hand_world + Vector2(float(_body_facing) * 3.0 * rem, 6.0 * rem)
	_rope.step(delta, hand_world, true, settle_tip, maxf(4.0, 10.0 * rem), 1.06, 0.76)
	_sickle_visual_rot = lerp_angle(_sickle_visual_rot, PI * 0.5, clampf(delta * 20.0, 0.0, 1.0))
	_render_verlet_visuals(_sickle_visual_rot, lerpf(0.55, 0.88, rem), rem, rem)

	if t >= 1.0:
		_finish_action()


# ---------------------------------------------------------
# SMALL ENEMY SNATCH -> COLD-BLOODED EXECUTION SICKLE RIP!
# ---------------------------------------------------------
func _tick_pull_enemy(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	if not is_instance_valid(_hooked_enemy):
		_finish_action()
		return

	var hand_world: Vector2 = owner_body.global_position + hand_local
	var pull_dest: Vector2 = owner_body.global_position + Vector2(float(_facing) * 44.0, 0.0)
	var p: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - p, 2.2)

	if _hooked_enemy.has_method(&"pull_toward"):
		_hooked_enemy.call(&"pull_toward", pull_dest)
	else:
		_hooked_enemy.global_position = _hooked_enemy_start.lerp(pull_dest, eased)

	_throw_tip_world = _hooked_enemy.global_position + Vector2(0.0, -34.0)
	var dist: float = hand_world.distance_to(_throw_tip_world)
	_rope.step(delta, hand_world, true, _throw_tip_world, maxf(10.0, dist), 1.02, 1.0)
	_render_verlet_visuals(_rope.get_tip_tangent().angle(), 1.0, 1.0, 1.0)

	if p >= 1.0 or _hooked_enemy.global_position.distance_to(pull_dest) <= 22.0:
		_mode = Mode.PULL_EXECUTION
		_timer = 0.0
		_duration = 0.34
		_smear_fired = false
		_rope_line.visible = false
		_sickle_sprite.visible = false
		_pulse_body_juice(owner_body, Vector2(1.07, 0.94))


func _tick_pull_execution(owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var prog: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	_rope_line.visible = false
	_sickle_sprite.visible = false

	if not _smear_fired and prog >= 0.26:
		_smear_fired = true
		var rip_off: Vector2 = hand_local + Vector2(float(_facing) * 34.0, -4.0)
		_spawn_vfx_sheet(owner_body, _tex_slash_2, 4, 20.0, rip_off, false, Vector2(1.38, 1.22), 0.0)
		if is_instance_valid(_hooked_enemy):
			var exec_dmg: int = int(lerpf(44.0, 68.0, _throw_charge_power))
			if _hooked_enemy.has_method(&"take_damage"):
				_hooked_enemy.call(&"take_damage", exec_dmg, Vector2(float(_facing), -0.25).normalized())
			var impact_world: Vector2 = _hooked_enemy.global_position + Vector2(0.0, -34.0)
			_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 22.0, to_local(impact_world), false, Vector2(1.35, 1.35))
			_spawn_spark_burst(owner_body.get_parent(), impact_world, Vector2(float(_facing), -0.3), 12, Color(0.88, 0.80, 0.70, 0.96))
		if has_node("/root/GameFeel"):
			get_node("/root/GameFeel").hitstop(0.068, 0.04)
			get_node("/root/GameFeel").shake_camera(3.8, 0.14)

	if prog >= 1.0:
		_throw_cooldown_timer = 0.20
		_finish_action()


# ---------------------------------------------------------
# LARGE ENEMY ROPE-ZIP -> HEAVY CLEAVE + SAFE BACK-HOP!
# ---------------------------------------------------------
func _start_zip_cleave(owner_body: CharacterBody2D, cleave_dir: Vector2) -> void:
	_mode = Mode.ZIP_CLEAVE
	_timer = 0.0
	_duration = 0.34
	_smear_fired = false
	_recoil_fired = false
	_attack_dir = cleave_dir
	_rope_line.visible = false
	_sickle_sprite.visible = false
	_pulse_body_juice(owner_body, Vector2(1.08, 0.93))


func _tick_zip_cleave(owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var prog: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	_rope_line.visible = false
	_sickle_sprite.visible = false

	if not _smear_fired and prog >= 0.24:
		_smear_fired = true
		var cleave_off: Vector2 = hand_local + Vector2(float(_facing) * 38.0, 0.0)
		_spawn_vfx_sheet(owner_body, _tex_slash_1, 4, 20.0, cleave_off, false, Vector2(1.48, 1.30), 0.0)
		if is_instance_valid(_hooked_enemy):
			var cleave_dmg: int = int(lerpf(50.0, 78.0, _throw_charge_power))
			if _hooked_enemy.has_method(&"take_damage"):
				_hooked_enemy.call(&"take_damage", cleave_dmg, Vector2(float(_facing), -0.15).normalized())
			var impact_pos: Vector2 = _hooked_enemy.global_position + Vector2(0.0, -44.0)
			_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 22.0, to_local(impact_pos), false, Vector2(1.45, 1.45))
			_spawn_spark_burst(owner_body.get_parent(), impact_pos, Vector2(-float(_facing), -0.4), 14, Color(0.88, 0.80, 0.70, 0.96))
		if has_node("/root/GameFeel"):
			get_node("/root/GameFeel").hitstop(0.072, 0.04)
			get_node("/root/GameFeel").shake_camera(4.2, 0.15)
		owner_body.velocity = Vector2(-float(_facing) * 180.0, -245.0)

	if prog >= 1.0:
		_throw_cooldown_timer = 0.20
		_finish_action()


func _tick_zip_visuals(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var hand_world: Vector2 = owner_body.global_position + hand_local
	_throw_tip_world = _grapple_target
	var dist: float = hand_world.distance_to(_throw_tip_world)
	_rope.step(delta, hand_world, true, _throw_tip_world, maxf(10.0, dist), 1.01, 1.0)
	_render_verlet_visuals(_rope.get_tip_tangent().angle(), 1.0, 1.0, 1.0)
	if _timer > 0.65:
		_finish_action()


# ---------------------------------------------------------
# LMB MELEE & AERIAL WHIPS (Powered by Real VerletRope Wave Propagation!)
# ---------------------------------------------------------
func _tick_whip_attack(
	delta: float,
	owner_body: CharacterBody2D,
	hand_local: Vector2,
	max_reach: float,
	base_dmg: int,
	crit_dmg: int,
	t_launch: float,
	t_peak: float,
	t_recoil: float,
	t_catch: float,
	y_tilt: float,
	wave_impulse: float,
	is_heavy_finisher: bool
) -> void:
	var prog: float = clampf(_timer / _duration, 0.0, 1.0)
	var f: float = float(_facing)
	var aim: Vector2 = _attack_dir
	var perp_down: Vector2 = Vector2(-aim.y, aim.x) * f
	var vfx_rot: float = aim.angle() if _facing > 0 else (-aim).angle()
	var hand_world: Vector2 = owner_body.global_position + hand_local

	if prog < t_launch:
		_rope_line.visible = false
		_sickle_sprite.visible = false
		return

	if not _lunge_fired:
		_lunge_fired = true
		var lunge_add: float = (115.0 if is_heavy_finisher else 78.0) * maxf(0.35, absf(aim.x))
		if owner_body.is_on_floor():
			owner_body.velocity.x = lerpf(owner_body.velocity.x, f * lunge_add, 0.65)
			if has_node("/root/GameFeel"):
				get_node("/root/GameFeel").spawn_dust_puff(owner_body.get_parent(), owner_body.global_position, "turn", -_facing)
		_pulse_body_juice(owner_body, Vector2(1.06, 0.95))

	_rope_line.width = 2.6 if is_heavy_finisher else 2.4
	_rope_line.z_index = 1
	_sickle_sprite.z_index = 2
	_sickle_sprite.flip_h = _facing < 0

	if not _whip_seeded:
		_whip_seeded = true
		_rope.seed_arc(hand_world, hand_world + aim * 18.0, -perp_down * 14.0, 22.0)
		_rope.inject_whip_wave(perp_down, wave_impulse, delta)
		_sickle_visual_rot = vfx_rot

	if prog < t_peak:
		var u: float = clampf((prog - t_launch) / maxf(0.01, t_peak - t_launch), 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - u, 2.5)
		var cur_reach: float = lerpf(18.0, max_reach, eased)
		var arc_perp: float = y_tilt * eased + sin(u * PI) * (-18.0 if y_tilt < 0.0 else 12.0)
		var tip_world: Vector2 = hand_world + aim * cur_reach + perp_down * arc_perp

		if not _smear_fired and u >= 0.36:
			_smear_fired = true
			var smear_tex: Texture2D = _tex_whip_smear if is_heavy_finisher else (_tex_slash_1 if y_tilt < 0.0 else _tex_slash_2)
			var frames_cnt: int = 5 if is_heavy_finisher else 4
			var smear_off: Vector2 = hand_local + aim * (max_reach * 0.56) + perp_down * (y_tilt * 0.6)
			_spawn_vfx_sheet(owner_body, smear_tex, frames_cnt, 16.0 if is_heavy_finisher else 18.0, smear_off, false, Vector2(1.05, 1.05) if is_heavy_finisher else Vector2(1.28, 1.10), vfx_rot)
			_disturb_nearby_foliage(owner_body, hand_world + aim * (max_reach * 0.55), f * 1.9)
			_disturb_nearby_foliage(owner_body, hand_world + aim * (max_reach * 0.92), f * 2.4)
			if has_node("/root/GameFeel"):
				get_node("/root/GameFeel").shake_camera(2.8 if is_heavy_finisher else 1.5, 0.12 if is_heavy_finisher else 0.09)

		_rope.step(delta, hand_world, true, tip_world, maxf(18.0, cur_reach), lerpf(1.18, 1.04, u), 0.95)
		_sickle_visual_rot += delta * 22.0 * f
		_render_verlet_visuals(_sickle_visual_rot, 1.04, 1.0, 1.0)
		_check_whip_line_hit(owner_body, hand_world, _rope.get_tip_world(), max_reach, base_dmg, crit_dmg, aim, false)

	elif prog < t_recoil:
		var hold_u: float = clampf((prog - t_peak) / maxf(0.01, t_recoil - t_peak), 0.0, 1.0)
		var tip_world: Vector2 = hand_world + aim * max_reach + perp_down * y_tilt

		if not _tip_crack_fired:
			_tip_crack_fired = true
			_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 20.0, to_local(tip_world), false, Vector2(1.20, 1.20) if is_heavy_finisher else Vector2(0.90, 0.90), 0.0)
			_spawn_spark_burst(owner_body.get_parent(), tip_world, aim, 9 if is_heavy_finisher else 5, Color(0.84, 0.78, 0.68, 0.92))
			if is_heavy_finisher and has_node("/root/GameFeel"):
				get_node("/root/GameFeel").shake_camera(3.2, 0.13)

		_rope.step(delta, hand_world, true, tip_world, max_reach, lerpf(1.04, 1.01, hold_u), 1.0)
		var taut_rot: float = _rope.get_tip_tangent().angle() + (0.28 if y_tilt >= 0.0 else -0.35) * f
		_sickle_visual_rot = lerp_angle(_sickle_visual_rot, taut_rot, clampf(delta * 20.0, 0.0, 1.0))
		_render_verlet_visuals(_sickle_visual_rot, 1.04, 1.0, 1.0)
		_check_whip_line_hit(owner_body, hand_world, _rope.get_tip_world(), max_reach, base_dmg, crit_dmg, aim, false)

	else:
		if not _recoil_fired:
			_recoil_fired = true
			_rope.inject_whip_wave(-perp_down, wave_impulse * 0.55, delta)
			if owner_body.is_on_floor() and absf(owner_body.velocity.x) < 45.0:
				owner_body.velocity.x = lerpf(owner_body.velocity.x, -f * (38.0 if is_heavy_finisher else 22.0) * maxf(0.35, absf(aim.x)), 0.55)
				if is_heavy_finisher and has_node("/root/GameFeel"):
					get_node("/root/GameFeel").spawn_dust_puff(owner_body.get_parent(), owner_body.global_position, "slide", _facing)

		if prog < t_catch:
			var pull_u: float = clampf((prog - t_recoil) / maxf(0.01, t_catch - t_recoil), 0.0, 1.0)
			var cur_reach: float = lerpf(max_reach, 12.0, pull_u * pull_u)
			var tip_world: Vector2 = hand_world + aim * cur_reach + perp_down * lerpf(y_tilt, 14.0, pull_u)
			_rope.step(delta, hand_world, true, tip_world, maxf(12.0, cur_reach), 1.16, 0.92)
			_sickle_visual_rot -= delta * 18.0 * f
			var fade_out: float = clampf(1.0 - maxf(0.0, (pull_u - 0.72) / 0.28), 0.0, 1.0)
			_render_verlet_visuals(_sickle_visual_rot, lerpf(1.02, 0.80, pull_u), fade_out, fade_out)
		else:
			_rope_line.visible = false
			_sickle_sprite.visible = false

	if prog >= 1.0:
		_finish_action()


func _tick_pogo(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var prog: float = clampf(_timer / _duration, 0.0, 1.0)
	var hand_world: Vector2 = owner_body.global_position + hand_local
	_rope_line.width = 2.4
	if prog >= 0.16 and prog <= 0.82:
		if not _smear_fired:
			_smear_fired = true
			_rope.seed_arc(hand_world, hand_world + Vector2(-24.0 * float(_facing), 28.0), Vector2(0.0, 12.0), 42.0)
			_spawn_vfx_sheet(owner_body, _tex_slash_pogo, 4, 18.0, Vector2(0.0, 16.0), true, Vector2(1.25, 1.25))

		var sw_t: float = clampf((prog - 0.16) / 0.66, 0.0, 1.0)
		var ang: float = deg_to_rad(lerpf(155.0, 25.0, sw_t))
		var tip_world: Vector2 = owner_body.global_position + Vector2(cos(ang) * 44.0 * float(_facing), -14.0 + sin(ang) * 58.0)
		_rope.step(delta, hand_world, true, tip_world, maxf(16.0, hand_world.distance_to(tip_world)), 1.08, 0.96)
		_render_verlet_visuals(ang + PI * 0.4, 1.0, 1.0, 1.0)
		_check_whip_line_hit(owner_body, hand_world, _rope.get_tip_world(), 78.0, 22, 28, Vector2(0.0, 1.0), true)
	else:
		_rope_line.visible = false
		_sickle_sprite.visible = false

	if prog >= 1.0:
		_finish_action()


func _tick_slide_reap(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var prog: float = clampf(_timer / _duration, 0.0, 1.0)
	var f: float = float(_facing)
	var aim: Vector2 = _attack_dir
	var vfx_rot: float = aim.angle() if _facing > 0 else (-aim).angle()
	var hand_world: Vector2 = owner_body.global_position + hand_local
	_rope_line.width = 2.4
	if prog >= 0.15 and prog <= 0.82:
		var sw_t: float = clampf((prog - 0.15) / 0.67, 0.0, 1.0)
		var ext: float = sin(sw_t * PI) * 136.0
		var tip_world: Vector2 = hand_world + aim * ext
		if not _smear_fired and sw_t >= 0.12:
			_smear_fired = true
			_rope.seed_arc(hand_world, tip_world, Vector2(0.0, 10.0), maxf(18.0, ext))
			_spawn_vfx_sheet(owner_body, _tex_slash_2, 4, 18.0, hand_local + aim * 64.0, false, Vector2(1.3, 0.85), vfx_rot)
		_rope.step(delta, hand_world, true, tip_world, maxf(14.0, ext), 1.12, 0.95)
		_sickle_visual_rot += delta * 20.0 * f
		_render_verlet_visuals(_sickle_visual_rot, 1.0, 1.0, 1.0)
		_check_whip_line_hit(owner_body, hand_world, _rope.get_tip_world(), 136.0, 22, 30, aim, false)
	else:
		_rope_line.visible = false
		_sickle_sprite.visible = false

	if prog >= 1.0:
		_finish_action()


func _finish_action() -> void:
	_mode = Mode.NONE
	_timer = 0.0
	_hooked_enemy = null
	_hand_anchor_ready = false
	_rmb_queued_release = false
	_dash_turbo_retract = false
	_already_hit.clear()
	_sickle_sprite.visible = false
	_sickle_sprite.z_index = 2
	_sickle_sprite.scale = Vector2(0.98, 0.98)
	_sickle_sprite.modulate = Color.WHITE
	_rope_line.visible = false
	_rope_line.z_index = 1
	_rope_line.width = 2.4
	_rope_line.modulate = Color.WHITE
	_whirl_blur_sprite.visible = false


func _get_hand_anchor(owner_body: CharacterBody2D) -> Vector2:
	if owner_body.has_method(&"get_combat_hand_local"):
		var raw: Variant = owner_body.call(&"get_combat_hand_local")
		if raw is Vector2:
			return raw as Vector2
	return Vector2(float(_facing) * 32.0, -64.0)


func _get_locomotion_hand_anchor(owner_body: CharacterBody2D, active_dir: int) -> Vector2:
	if owner_body.has_method(&"get_locomotion_hand_local"):
		var raw: Variant = owner_body.call(&"get_locomotion_hand_local", active_dir)
		if raw is Vector2:
			return raw as Vector2
	return Vector2(float(active_dir) * 10.0, -48.0)


func _pulse_body_juice(owner_body: CharacterBody2D, squash_scale: Vector2) -> void:
	if owner_body.has_method(&"pulse_sprite_squash"):
		owner_body.call(&"pulse_sprite_squash", squash_scale)


func _spawn_vfx_sheet(owner_body: CharacterBody2D, tex: Texture2D, hframes_cnt: int, fps_val: float, local_offset: Vector2, is_pogo: bool, vfx_scale: Vector2, rot_rad: float = 0.0) -> void:
	if tex == null:
		return
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.hframes = hframes_cnt
	spr.frame = 0
	spr.scale = vfx_scale
	spr.rotation = rot_rad
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.material = _unshaded_mat
	spr.flip_h = (not is_pogo) and (_facing < 0)
	spr.z_index = 4
	spr.position = local_offset
	owner_body.add_child(spr)

	var frame_dur: float = 1.0 / fps_val
	var tw := spr.create_tween()
	for f_idx in range(1, hframes_cnt):
		tw.tween_interval(frame_dur)
		tw.tween_callback(func() -> void:
			if is_instance_valid(spr):
				spr.frame = f_idx
		)
	tw.tween_interval(frame_dur)
	tw.tween_callback(spr.queue_free)


func _spawn_spark_burst(parent: Node, world_pos: Vector2, normal_dir: Vector2, amount: int, col: Color) -> void:
	if not parent:
		return
	var p := CPUParticles2D.new()
	p.global_position = world_pos
	p.z_index = 5
	p.one_shot = true
	p.explosiveness = 0.94
	p.emitting = true
	p.amount = amount
	p.lifetime = 0.28
	p.material = _unshaded_mat
	p.direction = normal_dir.normalized() if normal_dir.length_squared() > 0.01 else Vector2.UP
	p.spread = 62.0
	p.initial_velocity_min = 58.0
	p.initial_velocity_max = 152.0
	p.gravity = Vector2(0.0, 240.0)
	p.scale_amount_min = 1.6
	p.scale_amount_max = 2.6
	p.color = col
	parent.add_child(p)
	p.finished.connect(p.queue_free)


func _find_hookable_enemy(owner_body: CharacterBody2D, seg_start: Vector2, seg_end: Vector2) -> Node2D:
	var tree := owner_body.get_tree()
	if not tree:
		return null
	var seg_vec: Vector2 = seg_end - seg_start
	var seg_len_sq: float = maxf(1.0, seg_vec.length_squared())
	for group_name in [&"enemy_large", &"boss", &"enemy_small", &"enemy"]:
		for raw_node in tree.get_nodes_in_group(group_name):
			if not (raw_node is Node2D):
				continue
			var target := raw_node as Node2D
			var target_center: Vector2 = target.global_position + Vector2(0.0, -34.0)
			var t_proj: float = clampf((target_center - seg_start).dot(seg_vec) / seg_len_sq, 0.0, 1.0)
			var closest: Vector2 = seg_start + seg_vec * t_proj
			if target_center.distance_to(closest) <= 36.0:
				return target
	return null


func _check_whip_line_hit(
	owner_body: CharacterBody2D,
	seg_start: Vector2,
	seg_end: Vector2,
	max_reach: float,
	base_dmg: int,
	crit_dmg: int,
	hit_dir: Vector2,
	is_pogo: bool
) -> bool:
	var did_hit: bool = false
	var tree := owner_body.get_tree()
	if not tree:
		return false

	var seg_vec: Vector2 = seg_end - seg_start
	var seg_len_sq: float = maxf(1.0, seg_vec.length_squared())

	for group_name in [&"enemy", &"enemy_small", &"enemy_large", &"boss", &"damageable", &"pogoable"]:
		for raw_node in tree.get_nodes_in_group(group_name):
			if not (raw_node is Node2D):
				continue
			if raw_node in _already_hit:
				continue
			var target := raw_node as Node2D
			var t_proj: float = clampf((target.global_position - seg_start).dot(seg_vec) / seg_len_sq, 0.0, 1.0)
			var closest: Vector2 = seg_start + seg_vec * t_proj
			if target.global_position.distance_to(closest) <= 34.0:
				_already_hit.append(target)
				did_hit = true
				var dist_from_hand: float = seg_start.distance_to(closest)
				var is_sweetspot: bool = (dist_from_hand >= max_reach * 0.72)
				var dmg: int = crit_dmg if is_sweetspot else base_dmg
				if target.has_method(&"take_damage"):
					target.call(&"take_damage", dmg, hit_dir)
				if is_sweetspot:
					_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 22.0, to_local(closest), false, Vector2(1.3, 1.3))
				_spawn_spark_burst(owner_body.get_parent(), closest, -hit_dir, 11 if is_sweetspot else 7, Color(0.88, 0.80, 0.70, 0.96))
				if is_pogo and owner_body.has_method(&"apply_pogo_bounce"):
					owner_body.call(&"apply_pogo_bounce")
				if has_node("/root/GameFeel"):
					get_node("/root/GameFeel").hitstop(0.065 if is_sweetspot else 0.042, 0.04)
					get_node("/root/GameFeel").shake_camera(4.2 if is_sweetspot else 2.6, 0.14)
	return did_hit


func _find_grapple_point(owner_body: CharacterBody2D, tip_world: Vector2, snap_radius: float) -> Variant:
	var tree := owner_body.get_tree()
	if not tree:
		return null
	for raw_node in tree.get_nodes_in_group(&"grapple_point"):
		if raw_node is Node2D:
			var pt := raw_node as Node2D
			if pt.global_position.distance_to(tip_world) <= snap_radius:
				return pt.global_position
	return null


func _disturb_nearby_foliage(owner_body: CharacterBody2D, world_pos: Vector2, impulse_x: float) -> void:
	var parent := owner_body.get_parent()
	if not parent:
		return
	var meadow := parent.get_node_or_null("FoliageMeadow")
	if not meadow:
		return
	for child in meadow.get_children():
		if child is Node2D and child.has_method(&"apply_external_sway"):
			var c2 := child as Node2D
			if absf(c2.global_position.x - world_pos.x) < 64.0 and absf(c2.global_position.y - world_pos.y) < 46.0:
				child.call(&"apply_external_sway", impulse_x)
