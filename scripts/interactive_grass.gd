extends Sprite2D
class_name InteractiveGrass

const REACTIVE_SHADER := preload("res://shaders/reactive_grass.gdshader")

static var _shared_glow_tex: GradientTexture2D = null
static var _shared_halo_mat: CanvasItemMaterial = null

@export var interact_radius: float = 28.0
@export var bend_sensitivity: float = 1.0
@export var stiffness: float = 115.0
@export var damping: float = 8.5

@export_group("Subtle Luminescence")
@export var glow_enabled: bool = false
@export var glow_color: Color = Color(0.46, 0.80, 1.0, 1.0)
@export var glow_energy: float = 0.48
@export var glow_scale: float = 0.82
@export var glow_offset: Vector2 = Vector2(0, -24)
@export var halo_alpha: float = 0.26

var _mat: ShaderMaterial
var _player: CharacterBody2D
var _glow_light: PointLight2D
var _halo_sprite: Sprite2D
var _bend: float = 0.0
var _bend_vel: float = 0.0
var _squash: float = 0.0
var _base_wind: float = 3.2
var _wind_gust_boost: float = 0.0
var _was_overlapping: bool = false
var _rustle_cooldown: float = 0.0
var _glow_phase: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = REACTIVE_SHADER
	_base_wind = randf_range(2.4, 4.2)
	_glow_phase = randf_range(0.0, TAU)
	_mat.set_shader_parameter("wind_speed", randf_range(2.0, 3.0))
	_mat.set_shader_parameter("wind_strength", _base_wind)
	_mat.set_shader_parameter("wind_phase", _glow_phase)
	material = _mat

	if glow_enabled:
		_setup_luminescence()


func _setup_luminescence() -> void:
	if _shared_glow_tex == null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 0.96),
			Color(1.0, 1.0, 1.0, 0.44),
			Color(1.0, 1.0, 1.0, 0.12),
			Color(1.0, 1.0, 1.0, 0.0)
		])
		grad.offsets = PackedFloat32Array([0.0, 0.36, 0.70, 1.0])
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 128
		tex.height = 128
		_shared_glow_tex = tex

	if _shared_halo_mat == null:
		_shared_halo_mat = CanvasItemMaterial.new()
		_shared_halo_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_shared_halo_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	_glow_light = PointLight2D.new()
	_glow_light.texture = _shared_glow_tex
	_glow_light.color = glow_color
	_glow_light.energy = glow_energy
	_glow_light.texture_scale = glow_scale
	_glow_light.position = glow_offset
	add_child(_glow_light)

	# Whisper-soft pale ethereal air-bloom around the sacred petals!
	_halo_sprite = Sprite2D.new()
	_halo_sprite.texture = _shared_glow_tex
	_halo_sprite.material = _shared_halo_mat
	_halo_sprite.position = glow_offset
	var hs := clampf(glow_scale * 0.48, 0.18, 0.56)
	_halo_sprite.scale = Vector2(hs, hs)
	_halo_sprite.modulate = Color(glow_color.r, glow_color.g, glow_color.b, halo_alpha)
	add_child(_halo_sprite)


func set_wind_gust(strength: float) -> void:
	_wind_gust_boost = strength


func apply_external_sway(impulse_x: float) -> void:
	_bend_vel += impulse_x * 68.0 * bend_sensitivity
	_squash = maxf(_squash, 0.22)
	if _rustle_cooldown <= 0.0:
		_spawn_grass_rustle(signf(impulse_x) if absf(impulse_x) > 0.01 else 1.0, true)
		_rustle_cooldown = 0.28


func _process(delta: float) -> void:
	if not _mat:
		return

	_time += delta
	_rustle_cooldown = maxf(0.0, _rustle_cooldown - delta)

	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is CharacterBody2D:
			_player = players[0] as CharacterBody2D

	var target_bend := 0.0
	var target_squash := 0.0

	if _player != null:
		var dx := _player.global_position.x - global_position.x
		var dy := _player.global_position.y - global_position.y
		var overlapping := absf(dx) < interact_radius and dy > -34.0 and dy < 20.0

		if overlapping:
			var prox := 1.0 - (absf(dx) / interact_radius)
			var vx := _player.velocity.x
			var vy := _player.velocity.y
			var speed := absf(vx)

			if speed > 220.0:
				var push_dir := signf(vx)
				target_bend = push_dir * 22.0 * prox * bend_sensitivity
				target_squash = 0.36 * prox
				if not _was_overlapping and _rustle_cooldown <= 0.0:
					_bend_vel += push_dir * 95.0
					_spawn_grass_rustle(push_dir, true)
					_rustle_cooldown = 0.35
			elif speed > 14.0:
				var push_dir := signf(vx)
				target_bend = push_dir * 13.5 * prox * bend_sensitivity
				target_squash = 0.14 * prox
				if not _was_overlapping:
					_bend_vel += push_dir * 46.0
					if _rustle_cooldown <= 0.0 and randf() < 0.45:
						_spawn_grass_rustle(push_dir, false)
						_rustle_cooldown = 0.45
			else:
				var away := -signf(dx) if absf(dx) > 2.0 else 1.0
				target_bend = away * 6.5 * prox * bend_sensitivity
				target_squash = 0.08 * prox

			if not _was_overlapping and vy > 180.0:
				var stomp_dir := -signf(dx) if absf(dx) > 1.5 else (1.0 if randf() > 0.5 else -1.0)
				_bend_vel += stomp_dir * 85.0
				target_squash = 0.32
				if _rustle_cooldown <= 0.0:
					_spawn_grass_rustle(stomp_dir, true)
					_rustle_cooldown = 0.35

		_was_overlapping = overlapping

	var force := (target_bend - _bend) * stiffness - _bend_vel * damping
	_bend_vel += force * delta
	_bend = clampf(_bend + _bend_vel * delta, -26.0, 26.0)
	_squash = lerpf(_squash, target_squash, clampf(delta * 12.0, 0.0, 1.0))

	_mat.set_shader_parameter("wind_strength", _base_wind + _wind_gust_boost * 6.5)
	_mat.set_shader_parameter("wind_speed", 2.4 + _wind_gust_boost * 2.2)
	_mat.set_shader_parameter("bend_amount", _bend)
	_mat.set_shader_parameter("squash_amount", _squash)

	# Ethereal breathing luminescence + pale air-halo following the swaying petals!
	if _glow_light:
		var breath := sin(_time * 1.65 + _glow_phase)
		_glow_light.energy = maxf(0.08, glow_energy + breath * (glow_energy * 0.22))
		var light_pos := glow_offset + Vector2(_bend * 0.45, _squash * 8.0)
		_glow_light.position = light_pos
		if _halo_sprite:
			_halo_sprite.position = light_pos
			var a := clampf(halo_alpha * (0.82 + 0.24 * breath), 0.04, 0.48)
			_halo_sprite.modulate = Color(glow_color.r, glow_color.g, glow_color.b, a)


func _spawn_grass_rustle(dir_x: float, strong: bool) -> void:
	var p := CPUParticles2D.new()
	p.global_position = global_position + Vector2(0, -10)
	p.one_shot = true
	p.explosiveness = 0.85
	p.emitting = true
	p.amount = 5 if strong else 2
	p.lifetime = 0.48
	p.direction = Vector2(dir_x * 0.85, -0.75)
	p.spread = 35.0
	p.initial_velocity_min = 24.0 if strong else 14.0
	p.initial_velocity_max = 64.0 if strong else 34.0
	p.gravity = Vector2(18, 95)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 2.5
	p.color = glow_color.lerp(Color(0.72, 0.76, 0.80, 0.85), 0.35) if glow_enabled else Color(0.45, 0.44, 0.42, 0.78)
	if glow_enabled and _shared_halo_mat:
		p.material = _shared_halo_mat
		p.gravity = Vector2(12, -16)
		p.lifetime = 0.82
	get_parent().add_child(p)
	p.finished.connect(p.queue_free)
