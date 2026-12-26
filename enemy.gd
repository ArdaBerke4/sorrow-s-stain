extends CharacterBody2D

var speed = 150.0 # Oyuncudan daha yavaş olsun ki kaçabilelim
var player = null

func _ready():
	# Oyun başladığında "player" grubundaki ilk nesneyi (yani seni) bulur
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta):
	if player != null:
		# Oyuncunun olduğu yöne doğru bir vektör (ok) çizer ve o yönde ilerler
		var direction = global_position.direction_to(player.global_position)
		velocity = direction * speed
		move_and_slide()
