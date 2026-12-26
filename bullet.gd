extends Area2D

var speed = 600.0

func _physics_process(delta):
	# Merminin baktığı yöne (X ekseni) doğru sürekli ilerlemesini sağlar
	position += transform.x * speed * delta


func _on_body_entered(body):
	# Eğer çarptığımız şey "enemy" grubundaysa
	if body.is_in_group("enemy"):
		body.queue_free()  # Düşmanı sahneden sil (öldür)
		queue_free()       # Merminin kendisini sahneden sil (yok ol)
