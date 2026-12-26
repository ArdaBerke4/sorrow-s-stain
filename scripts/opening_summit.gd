extends Node2D

const WIND_TEX := preload("res://assets/sprites/wind_gust_sheet.png")

@onready var campfire_light: PointLight2D = $CampfireLight
@onready var wind_layer: Node2D = $WindLayer
@onready var ember_particles: CPUParticles2D = $EmberParticles
@onready var ash_particles: CPUParticles2D = $AmbientAshParticles
@onready var grass_group: Node2D = $GrassGroup
@onready var fade_rect: ColorRect = $FadeLayer/FadeRect
@onready var hodan: HodanPlayer = $Hodan

var _time: float = 0.0
var _wind_cooldown: float = 1.8
var _gust_strength: float = 0.0
var _active_gusts: Array[Dictionary] = []


func _ready() -> void:
	_setup_campfire_light_texture()
	_play_fade_in()


func _setup_campfire_light_texture() -> void:
	if not campfire_light:
		return
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1.0, 0.72, 0.34, 1.0),
		Color(0.95, 0.42, 0.16, 0.55),
		Color(0.5, 0.14, 0.06, 0.0)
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
	tw.tween_property(fade_rect, "color:a", 0.0, 1.1).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_time += delta
	_update_campfire_light()
	_update_wind_system(delta)
	_follow_ambient_ash()


func _follow_ambient_ash() -> void:
	if ash_particles and hodan:
		ash_particles.position.x = clampf(hodan.global_position.x, 384.0, 1536.0)


func _update_campfire_light() -> void:
	if not campfire_light:
		return
	var flicker := (
		sin(_time * 11.5) * 0.07
		+ sin(_time * 23.0 + 1.3) * 0.04
		+ sin(_time * 4.2) * 0.05
	)
	campfire_light.energy = 1.35 + flicker
	campfire_light.texture_scale = 1.45 + flicker * 0.3


func _update_wind_system(delta: float) -> void:
	_wind_cooldown -= delta
	if _wind_cooldown <= 0.0:
		_spawn_wind_gust()
		_wind_cooldown = randf_range(3.0, 6.2)

	_gust_strength = move_toward(_gust_strength, 0.0, delta * 0.55)

	if grass_group:
		var target_fps := 4.0 + _gust_strength * 4.2
		for child in grass_group.get_children():
			if child.has_method(&"set_wind_gust"):
				child.call(&"set_wind_gust", _gust_strength)
			elif child is SpriteSheetAnimator:
				child.fps = target_fps

	if ember_particles:
		ember_particles.gravity = Vector2(20.0 + _gust_strength * 44.0, -42.0)

	for i in range(_active_gusts.size() - 1, -1, -1):
		var g := _active_gusts[i]
		var raw_node: Variant = g["node"]
		if not is_instance_valid(raw_node):
			_active_gusts.remove_at(i)
			continue
		var spr := raw_node as Sprite2D
		spr.position.x += g["speed"] * delta
		spr.position.y += sin(_time * 2.5 + g["phase"]) * 8.0 * delta


func _spawn_wind_gust() -> void:
	var spr := SpriteSheetAnimator.new()
	spr.texture = WIND_TEX
	spr.hframes = 8
	spr.fps = randf_range(7.5, 10.5)
	spr.loop = false
	spr.destroy_on_finish = true
	spr.modulate = Color(1.0, 0.94, 0.88, randf_range(0.45, 0.78))

	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	spr.material = mat

	var cam := get_viewport().get_camera_2d()
	var center_x := cam.get_screen_center_position().x if cam else 384.0
	var x_start := center_x + randf_range(-340.0, 120.0)
	var y_pos := randf_range(96.0, 315.0)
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
