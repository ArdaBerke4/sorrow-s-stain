extends Node

const PATH_DASH_JUMP_BURST := "res://assets/sprites/dash_jump_burst_sheet.png"

var _hitstop_active: bool = false
var _tex_dash_jump_burst: Texture2D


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
	_tex_dash_jump_burst = _load_tex_safe(PATH_DASH_JUMP_BURST)


func hitstop(duration: float = 0.05, time_scale: float = 0.05) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false


func shake_camera(intensity: float = 4.0, duration: float = 0.16) -> void:
	var cam := get_viewport().get_camera_2d()
	if not cam:
		return
	var tw := create_tween()
	var steps := 6
	var step_t := duration / float(steps)
	for i in range(steps):
		var decay := 1.0 - (float(i) / float(steps))
		var off := Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)) * decay
		tw.tween_property(cam, "offset", off, step_t)
	tw.tween_property(cam, "offset", Vector2.ZERO, step_t)


func spawn_dust_puff(parent: Node, world_pos: Vector2, kind: String = "land", facing: int = 1) -> void:
	if not parent:
		return
	var p := CPUParticles2D.new()
	p.global_position = world_pos
	p.one_shot = true
	p.explosiveness = 0.90
	p.emitting = true

	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	p.material = mat

	match kind:
		"jump":
			p.amount = 10
			p.lifetime = 0.34
			p.direction = Vector2(0, -0.35)
			p.spread = 85.0
			p.initial_velocity_min = 26.0
			p.initial_velocity_max = 64.0
			p.gravity = Vector2(18, 45)
			p.scale_amount_min = 2.0
			p.scale_amount_max = 3.5
			p.color = Color(0.76, 0.72, 0.66, 0.65)
		"drop":
			p.amount = 10
			p.lifetime = 0.34
			p.direction = Vector2(0, -1.0)
			p.spread = 38.0
			p.initial_velocity_min = 28.0
			p.initial_velocity_max = 65.0
			p.gravity = Vector2(12, -18)
			p.scale_amount_min = 2.0
			p.scale_amount_max = 3.0
			p.color = Color(0.84, 0.80, 0.74, 0.60)
		"turn":
			p.amount = 7
			p.lifetime = 0.28
			p.direction = Vector2(float(facing), -0.35)
			p.spread = 28.0
			p.initial_velocity_min = 32.0
			p.initial_velocity_max = 72.0
			p.gravity = Vector2(0, 80)
			p.scale_amount_min = 2.0
			p.scale_amount_max = 3.0
			p.color = Color(0.72, 0.68, 0.62, 0.62)
		"slide":
			p.amount = 6
			p.lifetime = 0.30
			p.direction = Vector2(-float(facing), -0.42)
			p.spread = 26.0
			p.initial_velocity_min = 26.0
			p.initial_velocity_max = 68.0
			p.gravity = Vector2(0, 75)
			p.scale_amount_min = 2.0
			p.scale_amount_max = 3.5
			p.color = Color(0.68, 0.64, 0.58, 0.58)
		_:
			p.amount = 12
			p.lifetime = 0.32
			p.direction = Vector2(0, -0.2)
			p.spread = 90.0
			p.initial_velocity_min = 30.0
			p.initial_velocity_max = 72.0
			p.gravity = Vector2(14, 65)
			p.scale_amount_min = 2.0
			p.scale_amount_max = 3.5
			p.color = Color(0.72, 0.68, 0.62, 0.68)

	parent.add_child(p)
	p.finished.connect(p.queue_free)


func spawn_wing_wind_streak(parent: Node, world_pos: Vector2, facing: int) -> void:
	if not parent:
		return
	var line := Line2D.new()
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	line.material = mat
	line.width = randf_range(1.2, 2.2)
	line.default_color = Color(0.88, 0.90, 0.94, randf_range(0.32, 0.52))
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND

	var dir_x := -float(facing)
	var length := randf_range(16.0, 30.0)
	var curve := randf_range(-4.0, 4.0)
	line.position = world_pos
	line.points = PackedVector2Array([
		Vector2.ZERO,
		Vector2(dir_x * length * 0.45, curve - 2.0),
		Vector2(dir_x * length, curve * 1.4 - 5.0)
	])
	parent.add_child(line)

	var tw := line.create_tween()
	tw.set_parallel(true)
	tw.tween_property(line, "position", world_pos + Vector2(dir_x * randf_range(26.0, 48.0), randf_range(-10.0, -2.0)), 0.32).set_trans(Tween.TRANS_SINE)
	tw.tween_property(line, "modulate:a", 0.0, 0.32).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(line.queue_free)


func spawn_dash_jump_burst(parent: Node, world_pos: Vector2, facing: int, launch_vel: Vector2) -> void:
	if not parent:
		return
	if _tex_dash_jump_burst == null:
		_tex_dash_jump_burst = _load_tex_safe(PATH_DASH_JUMP_BURST)

	var launch_dir: Vector2 = launch_vel.normalized() if launch_vel.length_squared() > 1.0 else Vector2(float(facing) * 0.72, -0.69)

	# 1. Crisp 5-frame chunky 2x2 sonic shockwave ring tilted along exact launch diagonal (ZERO blue magic!)
	if _tex_dash_jump_burst != null:
		var ring := Sprite2D.new()
		ring.texture = _tex_dash_jump_burst
		ring.hframes = 5
		ring.frame = 0
		ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ring.z_index = 4
		ring.global_position = world_pos + Vector2(-float(facing) * 6.0, -24.0)
		ring.rotation = launch_dir.angle()
		ring.scale = Vector2(0.92, 0.92)
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		ring.material = mat
		parent.add_child(ring)

		var frame_dt: float = 0.044
		var rtw := ring.create_tween()
		rtw.tween_property(ring, "scale", Vector2(1.16, 1.16), frame_dt * 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var ftw := ring.create_tween()
		for fi in range(1, 5):
			ftw.tween_interval(frame_dt)
			ftw.tween_callback(func() -> void:
				if is_instance_valid(ring):
					ring.frame = fi
			)
		ftw.tween_interval(frame_dt)
		ftw.tween_callback(ring.queue_free)

	# 2. High-energy ash & wind launch debris shooting backward from Hodan's boots
	var burst := CPUParticles2D.new()
	burst.global_position = world_pos + Vector2(0.0, -4.0)
	burst.z_index = 4
	burst.one_shot = true
	burst.explosiveness = 0.96
	burst.emitting = true
	burst.amount = 16
	burst.lifetime = 0.34
	burst.direction = Vector2(-launch_dir.x, -launch_dir.y * 0.35 - 0.18).normalized()
	burst.spread = 42.0
	burst.initial_velocity_min = 75.0
	burst.initial_velocity_max = 185.0
	burst.gravity = Vector2(0.0, 140.0)
	burst.scale_amount_min = 2.0
	burst.scale_amount_max = 3.5
	burst.color = Color(0.86, 0.84, 0.80, 0.82)
	var bmat := CanvasItemMaterial.new()
	bmat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	burst.material = bmat
	parent.add_child(burst)
	burst.finished.connect(burst.queue_free)

	# 3. Triple fanning aerodynamic wing-wind streaks
	spawn_wing_wind_streak(parent, world_pos + Vector2(-18.0 * float(facing), -48.0), facing)
	spawn_wing_wind_streak(parent, world_pos + Vector2(-10.0 * float(facing), -30.0), facing)
	spawn_wing_wind_streak(parent, world_pos + Vector2(-22.0 * float(facing), -18.0), facing)
