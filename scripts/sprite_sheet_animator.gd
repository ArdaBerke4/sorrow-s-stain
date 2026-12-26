extends Sprite2D
class_name SpriteSheetAnimator

signal animation_finished

@export var fps: float = 6.0
@export var loop: bool = true
@export var ping_pong: bool = false
@export var auto_play: bool = true
@export var random_start: bool = false
@export var destroy_on_finish: bool = false

var _timer: float = 0.0
var _direction: int = 1
var _playing: bool = false


func _ready() -> void:
	if random_start and hframes > 1:
		frame = randi() % hframes
	_playing = auto_play


func play() -> void:
	_playing = true


func stop() -> void:
	_playing = false


func _process(delta: float) -> void:
	if not _playing or hframes <= 1 or fps <= 0.0:
		return

	_timer += delta
	var frame_time := 1.0 / fps
	while _timer >= frame_time:
		_timer -= frame_time
		_advance_frame()


func _advance_frame() -> void:
	if ping_pong:
		var next_f := frame + _direction
		if next_f >= hframes:
			_direction = -1
			next_f = maxi(0, hframes - 2)
		elif next_f < 0:
			_direction = 1
			next_f = mini(hframes - 1, 1)
		frame = next_f
		return

	if frame + 1 < hframes:
		frame += 1
	elif loop:
		frame = 0
	else:
		_playing = false
		animation_finished.emit()
		if destroy_on_finish:
			queue_free()
