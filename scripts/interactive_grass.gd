extends Sprite2D
class_name InteractiveGrass

const REACTIVE_SHADER := preload("res://shaders/reactive_grass.gdshader")

@export var interact_radius: float = 28.0
@export var bend_sensitivity: float = 1.0
@export var stiffness: float = 115.0
@export var damping: float = 8.5

var _mat: ShaderMaterial
var _player: CharacterBody2D
var _bend: float = 0.0
var _bend_vel: float = 0.0
var _squash: float = 0.0
var _base_wind: float = 3.2
var _wind_gust_boost: float = 0.0
var _was_overlapping: bool = false
var _rustle_cooldown: float = 0.0


func _ready() -> void:
	# Unique ShaderMaterial per tuft so each grass bends independently!
	_mat = ShaderMaterial.new()
	_mat.shader = REACTIVE_SHADER
	_base_wind = randf_range(2.4, 4.2)
	_mat.set_shader_parameter("wind_speed", randf_range(2.0, 3.0))
	_mat.set_shader_parameter("wind_strength", _base_wind)
	_mat.set_shader_parameter("wind_phase", randf_range(0.0, TAU))
	material = _mat


func set_wind_gust(strength: float) -> void:
	_wind_gust_boost = strength


func _process(delta: float) -> void:
	if not _mat:
		return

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
		# Player feet near this grass tuft (grass anchor is at its bottom/roots)
		var overlapping := absf(dx) < interact_radius and dy > -34.0 and dy < 20.0

		if overlapping:
			var prox := 1.0 - (absf(dx) / interact_radius)
			var vx := _player.velocity.x
			var vy := _player.velocity.y
			var speed := absf(vx)

			if speed > 220.0:
				# Fast dash/slide right through the grass! Flatten & whip hard!
				var push_dir := signf(vx)
				target_bend = push_dir * 22.0 * prox * bend_sensitivity
				target_squash = 0.36 * prox
				if not _was_overlapping and _rustle_cooldown <= 0.0:
					_bend_vel += push_dir * 95.0
					_spawn_grass_rustle(push_dir, true)
					_rustle_cooldown = 0.35
			elif speed > 14.0:
				# Walking through grass: bend smoothly in movement direction
				var push_dir := signf(vx)
				target_bend = push_dir * 13.5 * prox * bend_sensitivity
				target_squash = 0.14 * prox
				if not _was_overlapping:
					_bend_vel += push_dir * 46.0
					if _rustle_cooldown <= 0.0 and randf() < 0.45:
						_spawn_grass_rustle(push_dir, false)
						_rustle_cooldown = 0.45
			else:
				# Standing right in the tuft: gently part blades away from boots
				var away := -signf(dx) if absf(dx) > 2.0 else 1.0
				target_bend = away * 6.5 * prox * bend_sensitivity
				target_squash = 0.08 * prox

			# Strong vertical landing stomp parts the tuft cleanly
			if not _was_overlapping and vy > 180.0:
				var stomp_dir := -signf(dx) if absf(dx) > 1.5 else (1.0 if randf() > 0.5 else -1.0)
				_bend_vel += stomp_dir * 85.0
				target_squash = 0.32
				if _rustle_cooldown <= 0.0:
					_spawn_grass_rustle(stomp_dir, true)
					_rustle_cooldown = 0.35

		_was_overlapping = overlapping

	# Damped harmonic spring physics for organic bend + elastic rebound!
	var force := (target_bend - _bend) * stiffness - _bend_vel * damping
	_bend_vel += force * delta
	_bend = clampf(_bend + _bend_vel * delta, -26.0, 26.0)
	_squash = lerpf(_squash, target_squash, clampf(delta * 12.0, 0.0, 1.0))

	# Update shader uniforms (wind gust + reactive player bend)
	_mat.set_shader_parameter("wind_strength", _base_wind + _wind_gust_boost * 6.5)
	_mat.set_shader_parameter("wind_speed", 2.4 + _wind_gust_boost * 2.2)
	_mat.set_shader_parameter("bend_amount", _bend)
	_mat.set_shader_parameter("squash_amount", _squash)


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
	p.color = Color(0.45, 0.42, 0.26, 0.82)
	get_parent().add_child(p)
	p.finished.connect(p.queue_free)
