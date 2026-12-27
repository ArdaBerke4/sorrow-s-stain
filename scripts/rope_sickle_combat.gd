extends Node2D

# Dead Cells (Valmont's Whip + Wrenching Whip) x Blasphemous Rope-Sickle Combat Engine
# - Slower, weighty, long-range (158px / 178px / 228px / 265px) readable strikes
# - True 18-segment traveling sinusoidal S-wave braided hemp rope originating from Hodan's
#   actual outstretched hand pixel anchor in his hand-drawn 160x136 full-body combat poses!
# - Valmont's Whip Tip Sweetspot: striking at the outer 28% of the whip deals bonus CRIT damage
#   with a crisp bone-ash crack flash and heavier Blasphemous hitstop!
# - Strictly dull corroded rusted iron & ash-wind visuals (ZERO holy/blue magic!).

const PATH_SICKLE := "res://assets/sprites/sickle_weapon.png"
const PATH_ROPE_TILE := "res://assets/sprites/rope_segment_tile.png"
const PATH_SLASH_1 := "res://assets/sprites/slash_combo1_sheet.png"
const PATH_SLASH_2 := "res://assets/sprites/slash_combo2_sheet.png"
const PATH_WHIP_SMEAR := "res://assets/sprites/whip_crack_smear_sheet.png"
const PATH_TIP_CRACK := "res://assets/sprites/whip_tip_sweetspot_sheet.png"
const PATH_SLASH_POGO := "res://assets/sprites/slash_pogo_sheet.png"

# Pose indices inside the 8-frame hand-drawn full-body sheet (hodan_combat_poses_sheet.png):
# 0: Low Coil Anticipation   | 1: Forward Lunge Thrust | 2: Taut Whip Hold (Both Hands!)
# 3: Heavy Yank-Back Recoil  | 4: High-Back Wind-Up    | 5: Open-Hand Cast Release
# 6: Mid-Air Flared Pogo     | 7: Low Forward Charging Sweep
enum Mode {
	NONE,
	WHIP_1,
	WHIP_2,
	WHIP_3_VALMONT,
	POGO,
	SLIDE_REAP,
	THROW_WINDUP,
	THROW_EXTEND,
	THROW_APEX,
	THROW_RETRACT,
	GRAPPLE_PULL,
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

var _lunge_fired: bool = false
var _smear_fired: bool = false
var _tip_crack_fired: bool = false
var _recoil_fired: bool = false
var _already_hit: Array[Object] = []

# Aimed Extended Throw / Wrenching Whip / Grapple state
var _throw_dir: Vector2 = Vector2.RIGHT
var _throw_tip_world: Vector2 = Vector2.ZERO
var _throw_max_dist: float = 265.0
var _throw_speed_out: float = 780.0
var _throw_speed_back: float = 880.0
var _grapple_target: Vector2 = Vector2.ZERO

var _tex_sickle: Texture2D
var _tex_rope_tile: Texture2D
var _tex_slash_1: Texture2D
var _tex_slash_2: Texture2D
var _tex_whip_smear: Texture2D
var _tex_tip_crack: Texture2D
var _tex_slash_pogo: Texture2D

var _rope_line: Line2D
var _sickle_sprite: Sprite2D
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
	z_index = 2
	_tex_sickle = _load_tex(PATH_SICKLE)
	_tex_rope_tile = _load_tex(PATH_ROPE_TILE)
	_tex_slash_1 = _load_tex(PATH_SLASH_1)
	_tex_slash_2 = _load_tex(PATH_SLASH_2)
	_tex_whip_smear = _load_tex(PATH_WHIP_SMEAR)
	_tex_tip_crack = _load_tex(PATH_TIP_CRACK)
	_tex_slash_pogo = _load_tex(PATH_SLASH_POGO)

	_unshaded_mat = CanvasItemMaterial.new()
	_unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	_rope_line = Line2D.new()
	_rope_line.name = "DeadCellsHempWhip"
	_rope_line.width = 6.0
	_rope_line.texture = _tex_rope_tile
	_rope_line.texture_mode = Line2D.LINE_TEXTURE_TILE
	_rope_line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_rope_line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rope_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_rope_line.visible = false
	add_child(_rope_line)

	_sickle_sprite = Sprite2D.new()
	_sickle_sprite.name = "RustedWhipSickle"
	_sickle_sprite.texture = _tex_sickle
	_sickle_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sickle_sprite.scale = Vector2(1.18, 1.18)
	_sickle_sprite.visible = false
	add_child(_sickle_sprite)


func is_busy() -> bool:
	return _mode != Mode.NONE


func is_grappling() -> bool:
	return _mode == Mode.GRAPPLE_PULL


func is_throwing() -> bool:
	return _mode in [Mode.THROW_WINDUP, Mode.THROW_EXTEND, Mode.THROW_APEX, Mode.THROW_RETRACT, Mode.GRAPPLE_PULL]


func get_movement_speed_scale() -> float:
	# Weighty kusarigamajutsu footing: rooted during anticipation & peak crack!
	match _mode:
		Mode.NONE:
			return 1.0
		Mode.SLIDE_REAP:
			return 1.0
		Mode.POGO:
			return 0.85
		Mode.WHIP_3_VALMONT, Mode.THROW_WINDUP, Mode.THROW_EXTEND, Mode.THROW_APEX:
			return 0.18
		_:
			return 0.32


func get_desired_anim_name() -> String:
	return "combat_poses" if _mode != Mode.NONE else ""


func get_desired_anim_frame() -> int:
	# Non-linear Blasphemous / Isadora's Edge keypose schedule!
	var p: float = clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
	match _mode:
		Mode.WHIP_1:
			# 0 (Low Coil) -> 1 (Lunge Thrust) -> 2 (Taut Whip Hold) -> 3 (Yank-Back Recoil)
			if p < 0.30:
				return 0
			elif p < 0.42:
				return 1
			elif p < 0.74:
				return 2
			return 3
		Mode.WHIP_2:
			# 4 (High-Back Wind-Up) -> 1 (Lunge Drive) -> 2 (Taut Hold) -> 7 (Low Sweep) -> 3 (Yank)
			if p < 0.30:
				return 4
			elif p < 0.40:
				return 1
			elif p < 0.60:
				return 2
			elif p < 0.78:
				return 7
			return 3
		Mode.WHIP_3_VALMONT:
			# Deep Heavy Wind-up (0 -> 4) -> Explosive Crack (1 -> 2 hold!) -> Heavy Counter-Yank (3)
			if p < 0.17:
				return 0
			elif p < 0.33:
				return 4
			elif p < 0.43:
				return 1
			elif p < 0.73:
				return 2
			return 3
		Mode.POGO:
			return 6
		Mode.SLIDE_REAP:
			return 7
		Mode.THROW_WINDUP:
			return 4
		Mode.THROW_EXTEND:
			return 5 if _timer < 0.12 else 2
		Mode.THROW_APEX, Mode.GRAPPLE_PULL:
			return 2
		Mode.THROW_RETRACT:
			return 3
		_:
			return 0


func get_grapple_velocity(owner_pos: Vector2) -> Vector2:
	var to_target: Vector2 = _grapple_target - (owner_pos + Vector2(0.0, -56.0))
	if to_target.length() <= 34.0:
		_finish_action()
		return Vector2(signf(to_target.x) * 145.0, -370.0)
	return to_target.normalized() * 560.0


# ---------------------------------------------------------
# PUBLIC COMBAT TRIGGERS
# ---------------------------------------------------------
func request_light_attack(owner_body: CharacterBody2D, facing: int, is_airborne: bool, holding_down: bool, is_sliding: bool) -> bool:
	if not weapon_unlocked or is_throwing():
		return false

	# Generous input buffer during recovery so combo chains feel buttery smooth!
	if _mode != Mode.NONE:
		_attack_buffer_timer = 0.24
		return false

	_facing = facing
	_reset_strike_flags()

	if is_airborne and holding_down:
		_start_pogo()
		return true

	if is_sliding:
		_start_slide_reap(owner_body)
		return true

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
	return true


func request_rope_throw(owner_body: CharacterBody2D, aim_world_pos: Vector2) -> int:
	if not weapon_unlocked:
		return 0
	if _mode != Mode.NONE or _throw_cooldown_timer > 0.0:
		return 0

	var origin_world: Vector2 = owner_body.global_position + Vector2(float(_facing) * 32.0, -68.0)
	var delta_vec: Vector2 = aim_world_pos - origin_world
	if delta_vec.length_squared() < 16.0:
		delta_vec = Vector2(float(_facing), 0.0)

	_facing = 1 if delta_vec.x >= 0.0 else -1
	_throw_dir = delta_vec.normalized()
	_reset_strike_flags()
	_combo_step = 0
	_combo_reset_timer = 0.0

	# Deliberate coiled wind-up (0.14s) before hurling the rusted sickle!
	_mode = Mode.THROW_WINDUP
	_timer = 0.0
	_duration = 0.14
	if owner_body.is_on_floor():
		owner_body.velocity.x = -float(_facing) * 35.0
	return _facing


func _reset_strike_flags() -> void:
	_lunge_fired = false
	_smear_fired = false
	_tip_crack_fired = false
	_recoil_fired = false
	_already_hit.clear()


func tick_combat(delta: float, owner_body: CharacterBody2D, facing: int, is_airborne: bool, holding_down: bool, is_sliding: bool) -> void:
	_time += delta
	_throw_cooldown_timer = maxf(0.0, _throw_cooldown_timer - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _attack_buffer_timer > 0.0:
		_attack_buffer_timer = maxf(0.0, _attack_buffer_timer - delta)

	if _mode == Mode.NONE:
		if _attack_buffer_timer > 0.0:
			_attack_buffer_timer = 0.0
			request_light_attack(owner_body, facing, is_airborne, holding_down, is_sliding)
		return

	_timer += delta
	var hand_local: Vector2 = _get_hand_anchor(owner_body)

	match _mode:
		Mode.WHIP_1:
			_tick_whip_attack(owner_body, hand_local, 158.0, 22, 34, 0.30, 0.56, 0.74, -14.0, 12.0, false)
		Mode.WHIP_2:
			_tick_whip_attack(owner_body, hand_local, 178.0, 26, 40, 0.30, 0.58, 0.76, 18.0, -18.0, false)
		Mode.WHIP_3_VALMONT:
			_tick_whip_attack(owner_body, hand_local, 228.0, 34, 56, 0.33, 0.54, 0.73, 0.0, 18.0, true)
		Mode.POGO:
			_tick_pogo(owner_body, hand_local)
		Mode.SLIDE_REAP:
			_tick_slide_reap(owner_body, hand_local)
		Mode.THROW_WINDUP:
			_tick_throw_windup(owner_body, hand_local)
		Mode.THROW_EXTEND:
			_tick_throw_extend(delta, owner_body, hand_local)
		Mode.THROW_APEX:
			_tick_throw_apex(owner_body, hand_local)
		Mode.THROW_RETRACT:
			_tick_throw_retract(delta, owner_body, hand_local)
		Mode.GRAPPLE_PULL:
			_tick_grapple_visuals(owner_body, hand_local)


# ---------------------------------------------------------
# DEAD CELLS WHIP COMBO STARTERS (Weighty & Readable!)
# ---------------------------------------------------------
func _start_whip_1(owner_body: CharacterBody2D) -> void:
	_mode = Mode.WHIP_1
	_timer = 0.0
	_duration = 0.54
	_combo_reset_timer = 0.85
	# Subtle kusarigama rear-heel coil weight shift!
	if owner_body.is_on_floor():
		owner_body.velocity.x = -float(_facing) * 28.0
	_pulse_body_juice(owner_body, Vector2(0.95, 1.04))


func _start_whip_2(owner_body: CharacterBody2D) -> void:
	_mode = Mode.WHIP_2
	_timer = 0.0
	_duration = 0.56
	_combo_reset_timer = 0.88
	if owner_body.is_on_floor():
		owner_body.velocity.x = -float(_facing) * 32.0
	_pulse_body_juice(owner_body, Vector2(0.94, 1.05))


func _start_whip_3_valmont(owner_body: CharacterBody2D) -> void:
	# Signature Dead Cells Valmont's Whip Full-Extension Heavy Crack (228px!)
	_mode = Mode.WHIP_3_VALMONT
	_timer = 0.0
	_duration = 0.74
	_combo_reset_timer = 0.0
	if owner_body.is_on_floor():
		owner_body.velocity.x = -float(_facing) * 44.0
	_pulse_body_juice(owner_body, Vector2(0.92, 1.06))


func _start_pogo() -> void:
	_mode = Mode.POGO
	_timer = 0.0
	_duration = 0.34


func _start_slide_reap(owner_body: CharacterBody2D) -> void:
	_mode = Mode.SLIDE_REAP
	_timer = 0.0
	_duration = 0.36
	_disturb_nearby_foliage(owner_body, owner_body.global_position + Vector2(float(_facing) * 75.0, -14.0), float(_facing) * 1.8)


# ---------------------------------------------------------
# TRAVELING-WAVE DEAD CELLS WHIP TICKER (Hits 1, 2, 3)
# ---------------------------------------------------------
func _tick_whip_attack(
	owner_body: CharacterBody2D,
	hand_local: Vector2,
	max_reach: float,
	base_dmg: int,
	crit_dmg: int,
	t_launch: float,
	t_peak: float,
	t_recoil: float,
	y_tilt: float,
	wave_amp: float,
	is_heavy_finisher: bool
) -> void:
	var prog: float = clampf(_timer / _duration, 0.0, 1.0)
	var f: float = float(_facing)

	# 1) ANTICIPATION COIL PHASE: Hodan's own sprite holds the coiled sickle & rope organically!
	if prog < t_launch:
		_rope_line.visible = false
		_sickle_sprite.visible = false
		return

	# Fire explosive forward step & boot dust right at whip launch!
	if not _lunge_fired:
		_lunge_fired = true
		var lunge_v: float = 170.0 if is_heavy_finisher else 120.0
		if owner_body.is_on_floor():
			owner_body.velocity.x = f * lunge_v
			if has_node("/root/GameFeel"):
				get_node("/root/GameFeel").spawn_dust_puff(owner_body.get_parent(), owner_body.global_position, "turn", -_facing)
		_pulse_body_juice(owner_body, Vector2(1.07, 0.94))

	# 2) EXPLOSIVE TRAVELING-WAVE EXTENSION (t_launch .. t_peak)
	if prog < t_peak:
		var u: float = clampf((prog - t_launch) / maxf(0.01, t_peak - t_launch), 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - u, 2.6)
		var cur_reach: float = lerpf(16.0, max_reach, eased)
		var arc_y: float = y_tilt * eased + sin(u * PI) * (-16.0 if y_tilt < 0.0 else 10.0)
		var tip_local := hand_local + Vector2(f * cur_reach, arc_y)

		# Spawn sweeping Dead Cells whip-crack smear partway into extension!
		if not _smear_fired and u >= 0.36:
			_smear_fired = true
			var smear_tex: Texture2D = _tex_whip_smear if is_heavy_finisher else (_tex_slash_1 if y_tilt < 0.0 else _tex_slash_2)
			var frames_cnt: int = 5 if is_heavy_finisher else 4
			var smear_off_x: float = hand_local.x + f * (max_reach * 0.56)
			var smear_off_y: float = hand_local.y + y_tilt * 0.6
			_spawn_vfx_sheet(owner_body, smear_tex, frames_cnt, 16.0 if is_heavy_finisher else 18.0, Vector2(smear_off_x, smear_off_y), false, Vector2(1.05, 1.05) if is_heavy_finisher else Vector2(1.35, 1.15))
			_disturb_nearby_foliage(owner_body, owner_body.global_position + Vector2(f * (max_reach * 0.55), -14.0), f * 1.9)
			_disturb_nearby_foliage(owner_body, owner_body.global_position + Vector2(f * (max_reach * 0.92), -14.0), f * 2.4)
			if has_node("/root/GameFeel"):
				get_node("/root/GameFeel").shake_camera(2.8 if is_heavy_finisher else 1.5, 0.12 if is_heavy_finisher else 0.09)

		# Traveling wave packet racing from Hodan's wrist -> rusted sickle tip!
		_render_traveling_whip(hand_local, tip_local, wave_amp * (1.0 - u * 0.45), u, true)
		_sickle_sprite.rotation = (u * TAU * 1.85 + (0.4 if y_tilt > 0.0 else -0.4)) * f

		_check_whip_line_hit(owner_body, owner_body.global_position + hand_local, owner_body.global_position + tip_local, max_reach, base_dmg, crit_dmg, Vector2(f, -0.18), false)

	# 3) TAUT PEAK EXTENSION HOLD & VALMONT TIP SWEETSPOT CRACK (t_peak .. t_recoil)
	elif prog < t_recoil:
		var hold_u: float = clampf((prog - t_peak) / maxf(0.01, t_recoil - t_peak), 0.0, 1.0)
		var tip_local := hand_local + Vector2(f * max_reach, y_tilt)

		if not _tip_crack_fired:
			_tip_crack_fired = true
			# Iconic Valmont's Whip crisp bone-ash crack flash at the exact rusted sickle tip!
			_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 20.0, tip_local, false, Vector2(1.25, 1.25) if is_heavy_finisher else Vector2(0.92, 0.92))
			_spawn_spark_burst(owner_body.get_parent(), owner_body.global_position + tip_local, Vector2(f, -0.25), 9 if is_heavy_finisher else 5, Color(0.84, 0.78, 0.68, 0.92))
			if is_heavy_finisher and has_node("/root/GameFeel"):
				get_node("/root/GameFeel").shake_camera(3.2, 0.13)

		# Razor-taut trembling hemp rope at full extension so player clearly sees the weapon!
		var tremor: float = sin(hold_u * PI * 4.0) * (2.5 * (1.0 - hold_u))
		_render_traveling_whip(hand_local, tip_local, tremor, 1.0, false)
		_sickle_sprite.rotation = (0.35 if y_tilt >= 0.0 else -0.45) * f

		_check_whip_line_hit(owner_body, owner_body.global_position + hand_local, owner_body.global_position + tip_local, max_reach, base_dmg, crit_dmg, Vector2(f, -0.20), false)

	# 4) HEAVY KUSARIGAMA COUNTER-LEVERAGE YANK-BACK & RECOVERY (t_recoil .. 1.0)
	else:
		var rec_u: float = clampf((prog - t_recoil) / maxf(0.01, 1.0 - t_recoil), 0.0, 1.0)
		if not _recoil_fired:
			_recoil_fired = true
			if owner_body.is_on_floor():
				owner_body.velocity.x = -f * (52.0 if is_heavy_finisher else 34.0)
				if is_heavy_finisher and has_node("/root/GameFeel"):
					get_node("/root/GameFeel").spawn_dust_puff(owner_body.get_parent(), owner_body.global_position, "slide", _facing)

		# First 55% of recovery visibly reels the trailing slack whip rapidly back into Pose 3's yank!
		if rec_u < 0.55:
			var pull_u: float = rec_u / 0.55
			var cur_reach: float = lerpf(max_reach, 12.0, pull_u * pull_u)
			var tip_local := hand_local + Vector2(f * cur_reach, lerpf(y_tilt, 10.0, pull_u))
			_render_traveling_whip(hand_local, tip_local, -sin(pull_u * PI) * 10.0, 1.0 - pull_u, true)
			_sickle_sprite.rotation = -pull_u * TAU * 1.4 * f
		else:
			# Pose 3's own hand-drawn diagonal taut rope + sickle finishes the yank cleanly!
			_rope_line.visible = false
			_sickle_sprite.visible = false

	if prog >= 1.0:
		_finish_action()


func _tick_pogo(owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var prog: float = clampf(_timer / _duration, 0.0, 1.0)
	if prog >= 0.16 and prog <= 0.82:
		if not _smear_fired:
			_smear_fired = true
			_spawn_vfx_sheet(owner_body, _tex_slash_pogo, 4, 18.0, Vector2(0.0, 16.0), true, Vector2(1.25, 1.25))

		var sw_t: float = clampf((prog - 0.16) / 0.66, 0.0, 1.0)
		var ang: float = deg_to_rad(lerpf(155.0, 25.0, sw_t))
		var tip_local := Vector2(cos(ang) * 44.0 * float(_facing), -14.0 + sin(ang) * 58.0)
		_render_traveling_whip(hand_local, tip_local, 3.0, sw_t, false)
		_sickle_sprite.rotation = ang + PI * 0.4
		_check_whip_line_hit(owner_body, owner_body.global_position + hand_local, owner_body.global_position + tip_local, 78.0, 22, 28, Vector2(0.0, 1.0), true)
	else:
		_rope_line.visible = false
		_sickle_sprite.visible = false

	if prog >= 1.0:
		_finish_action()


func _tick_slide_reap(owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var prog: float = clampf(_timer / _duration, 0.0, 1.0)
	var f: float = float(_facing)
	if prog >= 0.15 and prog <= 0.82:
		var sw_t: float = clampf((prog - 0.15) / 0.67, 0.0, 1.0)
		var ext: float = sin(sw_t * PI) * 136.0
		var tip_local := hand_local + Vector2(f * ext, 8.0)
		if not _smear_fired and sw_t >= 0.25:
			_smear_fired = true
			_spawn_vfx_sheet(owner_body, _tex_slash_2, 4, 18.0, Vector2(hand_local.x + f * 64.0, hand_local.y + 4.0), false, Vector2(1.3, 0.85))
		_render_traveling_whip(hand_local, tip_local, sin(sw_t * PI) * 8.0, sw_t, true)
		_sickle_sprite.rotation = sw_t * TAU * 1.6 * f
		_check_whip_line_hit(owner_body, owner_body.global_position + hand_local, owner_body.global_position + tip_local, 136.0, 22, 30, Vector2(f, -0.1), false)
	else:
		_rope_line.visible = false
		_sickle_sprite.visible = false

	if prog >= 1.0:
		_finish_action()


# ---------------------------------------------------------
# RIGHT CLICK: AIMED WRENCHING WHIP / GRAPPLE CAST (265px!)
# ---------------------------------------------------------
func _tick_throw_windup(owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	_rope_line.visible = false
	_sickle_sprite.visible = false
	if _timer >= _duration:
		_mode = Mode.THROW_EXTEND
		_timer = 0.0
		_duration = 0.36
		_throw_tip_world = owner_body.global_position + hand_local + _throw_dir * 12.0
		if owner_body.is_on_floor():
			owner_body.velocity.x = float(_facing) * 95.0
			if has_node("/root/GameFeel"):
				get_node("/root/GameFeel").spawn_dust_puff(owner_body.get_parent(), owner_body.global_position, "turn", -_facing)
		_pulse_body_juice(owner_body, Vector2(1.06, 0.95))
		_spawn_spark_burst(owner_body.get_parent(), _throw_tip_world, _throw_dir, 5, Color(0.78, 0.70, 0.60, 0.80))


func _tick_throw_extend(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var prev_tip: Vector2 = _throw_tip_world
	var next_tip: Vector2 = _throw_tip_world + _throw_dir * _throw_speed_out * delta
	var hand_world: Vector2 = owner_body.global_position + hand_local

	# 1) Grapple Point Hook!
	var grapple_hit: Variant = _find_grapple_point(owner_body, next_tip, 28.0)
	if grapple_hit is Vector2:
		_grapple_target = grapple_hit as Vector2
		_throw_tip_world = _grapple_target
		_mode = Mode.GRAPPLE_PULL
		_timer = 0.0
		_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 22.0, _grapple_target - owner_body.global_position, false, Vector2(1.1, 1.1))
		_spawn_spark_burst(owner_body.get_parent(), _grapple_target, -_throw_dir, 9, Color(0.86, 0.80, 0.72, 0.95))
		if has_node("/root/GameFeel"):
			get_node("/root/GameFeel").hitstop(0.042, 0.05)
			get_node("/root/GameFeel").shake_camera(2.6, 0.11)
		_update_world_rope_visuals(owner_body, hand_local, 0.0, 1.0)
		return

	# 2) Enemy Hit (Wrenching Whip — pulls standard enemies toward Hodan!)
	if _check_whip_line_hit(owner_body, prev_tip, next_tip, _throw_max_dist, 28, 42, -_throw_dir, false, true):
		_throw_tip_world = next_tip
		_mode = Mode.THROW_RETRACT
		_timer = 0.0
		_duration = 0.24
		_update_world_rope_visuals(owner_body, hand_local, 6.0, 0.5)
		return

	# 3) Solid Terrain Raycast -> metallic dust sparks & immediate taut yank-back!
	var space := owner_body.get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(prev_tip, next_tip, 1)
	query.exclude = [owner_body.get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector2 = hit["position"]
		var hit_norm: Vector2 = hit["normal"]
		_throw_tip_world = hit_pos
		_mode = Mode.THROW_RETRACT
		_timer = 0.0
		_duration = 0.24
		_spawn_spark_burst(owner_body.get_parent(), hit_pos, hit_norm, 9, Color(0.88, 0.78, 0.62, 0.92))
		if has_node("/root/GameFeel"):
			get_node("/root/GameFeel").shake_camera(2.0, 0.09)
		_update_world_rope_visuals(owner_body, hand_local, 0.0, 1.0)
		return

	_throw_tip_world = next_tip
	_disturb_nearby_foliage(owner_body, _throw_tip_world, _throw_dir.x * 1.6)

	var dist: float = hand_world.distance_to(_throw_tip_world)
	var frac: float = clampf(dist / _throw_max_dist, 0.0, 1.0)
	_update_world_rope_visuals(owner_body, hand_local, 10.0 * (1.0 - frac * 0.65), frac)

	if dist >= _throw_max_dist or _timer >= _duration:
		_mode = Mode.THROW_APEX
		_timer = 0.0
		_duration = 0.11
		_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 20.0, _throw_tip_world - owner_body.global_position, false, Vector2(1.05, 1.05))
		_spawn_spark_burst(owner_body.get_parent(), _throw_tip_world, _throw_dir, 6, Color(0.80, 0.72, 0.62, 0.88))


func _tick_throw_apex(owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	_update_world_rope_visuals(owner_body, hand_local, sin(_timer * 42.0) * 2.0, 1.0)
	if _timer >= _duration:
		_mode = Mode.THROW_RETRACT
		_timer = 0.0
		_duration = 0.24
		if owner_body.is_on_floor():
			owner_body.velocity.x = -float(_facing) * 48.0


func _tick_throw_retract(delta: float, owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	var hand_world: Vector2 = owner_body.global_position + hand_local
	var to_hand: Vector2 = hand_world - _throw_tip_world
	var dist: float = to_hand.length()
	var step: float = _throw_speed_back * delta

	if dist <= step + 14.0:
		_throw_cooldown_timer = 0.24
		_finish_action()
		return

	_throw_tip_world += to_hand.normalized() * step
	_check_whip_line_hit(owner_body, _throw_tip_world, _throw_tip_world + to_hand.normalized() * 14.0, _throw_max_dist, 16, 22, to_hand.normalized(), false, true)
	_update_world_rope_visuals(owner_body, hand_local, sin(_timer * 28.0) * 6.5, 0.4)


func _tick_grapple_visuals(owner_body: CharacterBody2D, hand_local: Vector2) -> void:
	_throw_tip_world = _grapple_target
	_update_world_rope_visuals(owner_body, hand_local, 0.0, 1.0)
	if _timer > 0.65:
		_finish_action()


func _update_world_rope_visuals(owner_body: CharacterBody2D, hand_local: Vector2, wave_amp: float, wave_prog: float) -> void:
	var tip_local: Vector2 = _throw_tip_world - owner_body.global_position
	_render_traveling_whip(hand_local, tip_local, wave_amp, wave_prog, _mode != Mode.GRAPPLE_PULL)
	if _mode == Mode.GRAPPLE_PULL:
		_sickle_sprite.rotation = _throw_dir.angle()
	else:
		_sickle_sprite.rotation += 0.42 * float(_facing)


func _finish_action() -> void:
	_mode = Mode.NONE
	_timer = 0.0
	_already_hit.clear()
	_sickle_sprite.visible = false
	_rope_line.visible = false


# ---------------------------------------------------------
# TRAVELING-WAVE 18-SEGMENT BRAIDED HEMP WHIP RENDERER
# ---------------------------------------------------------
func _render_traveling_whip(hand_local: Vector2, tip_local: Vector2, wave_amp: float, wave_prog: float, spin_wave: bool) -> void:
	_rope_line.visible = true
	_sickle_sprite.visible = true
	_sickle_sprite.position = tip_local
	_sickle_sprite.flip_h = _facing < 0

	var pts := PackedVector2Array()
	var segs: int = 18
	var delta_v: Vector2 = tip_local - hand_local
	var perp: Vector2 = Vector2(-delta_v.y, delta_v.x).normalized() if delta_v.length_squared() > 1.0 else Vector2.UP

	for i in range(segs + 1):
		var t: float = float(i) / float(segs)
		var base_p: Vector2 = hand_local.lerp(tip_local, t)
		# Traveling whip-crack pulse packet that rides from wrist (0) -> tip (1)!
		var dist_to_pulse: float = absf(t - wave_prog)
		var envelope: float = exp(-pow(dist_to_pulse * 3.2, 2.0)) * sin(t * PI)
		var sag_y: float = sin(t * PI) * (4.5 * (1.0 - wave_prog * 0.7))
		var s_wave: float = sin((t - wave_prog) * PI * 3.0) if spin_wave else sin(t * PI * 2.0)
		var offset: Vector2 = perp * (s_wave * wave_amp * envelope) + Vector2(0.0, sag_y)
		pts.append(base_p + offset)
	_rope_line.points = pts


func _get_hand_anchor(owner_body: CharacterBody2D) -> Vector2:
	if owner_body.has_method(&"get_combat_hand_local"):
		var raw: Variant = owner_body.call(&"get_combat_hand_local")
		if raw is Vector2:
			return raw as Vector2
	return Vector2(float(_facing) * 36.0, -70.0)


func _pulse_body_juice(owner_body: CharacterBody2D, squash_scale: Vector2) -> void:
	if owner_body.has_method(&"pulse_sprite_squash"):
		owner_body.call(&"pulse_sprite_squash", squash_scale)


func _spawn_vfx_sheet(owner_body: CharacterBody2D, tex: Texture2D, hframes_cnt: int, fps_val: float, local_offset: Vector2, is_pogo: bool, vfx_scale: Vector2) -> void:
	if tex == null:
		return
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.hframes = hframes_cnt
	spr.frame = 0
	spr.scale = vfx_scale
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
	p.scale_amount_max = 2.8
	p.color = col
	parent.add_child(p)
	p.finished.connect(p.queue_free)


func _check_whip_line_hit(
	owner_body: CharacterBody2D,
	seg_start: Vector2,
	seg_end: Vector2,
	max_reach: float,
	base_dmg: int,
	crit_dmg: int,
	hit_dir: Vector2,
	is_pogo: bool,
	wrench_pull: bool = false
) -> bool:
	var did_hit: bool = false
	var tree := owner_body.get_tree()
	if not tree:
		return false

	var seg_vec: Vector2 = seg_end - seg_start
	var seg_len_sq: float = maxf(1.0, seg_vec.length_squared())

	for group_name in [&"enemy", &"damageable", &"pogoable"]:
		for raw_node in tree.get_nodes_in_group(group_name):
			if not (raw_node is Node2D):
				continue
			if raw_node in _already_hit:
				continue
			var target := raw_node as Node2D
			var t_proj: float = clampf((target.global_position - seg_start).dot(seg_vec) / seg_len_sq, 0.0, 1.0)
			var closest: Vector2 = seg_start + seg_vec * t_proj
			if target.global_position.distance_to(closest) <= 32.0:
				_already_hit.append(target)
				did_hit = true
				# Valmont's Whip Tip Sweetspot! Outer 28% of the rope deals CRIT damage!
				var dist_from_hand: float = seg_start.distance_to(closest)
				var is_sweetspot: bool = (dist_from_hand >= max_reach * 0.72)
				var dmg: int = crit_dmg if is_sweetspot else base_dmg
				if target.has_method(&"take_damage"):
					target.call(&"take_damage", dmg, hit_dir)
				if wrench_pull and target.has_method(&"pull_toward"):
					target.call(&"pull_toward", owner_body.global_position)
				if is_sweetspot:
					_spawn_vfx_sheet(owner_body, _tex_tip_crack, 4, 22.0, closest - owner_body.global_position, false, Vector2(1.3, 1.3))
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
