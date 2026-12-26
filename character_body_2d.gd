extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
# Mermi sahnesini geri yüklüyoruz
var bullet_scene = preload("res://bullet.tscn")

func _physics_process(delta):
	# 1. Yerçekimi
	if not is_on_floor():
		velocity.y += gravity * delta

	# 2. Zıplama
	if Input.is_action_just_pressed("move_up") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# 3. Sağa ve Sola Hareket
	var direction = Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()

	# 4. Ateş Etme Mekaniği
	if Input.is_action_just_pressed("shoot"):
		var b = bullet_scene.instantiate()
		get_parent().add_child(b)
		# Mermi karakterin merkezinde doğar
		b.global_position = global_position
		# Mermi doğrudan farenin olduğu noktaya doğru yönelir
		b.look_at(get_global_mouse_position())
