extends CanvasLayer
class_name ParallaxBackdrop

@export var camera_path: NodePath
@export var cloud_drift_speed: float = 4.5

@onready var layer_sky: Sprite2D = $Layer1Sky
@onready var layer_far_mountains: Sprite2D = $Layer2FarMountains
@onready var layer_city: Sprite2D = $Layer3CityPan
@onready var layer_mountain_eclipse: Sprite2D = $Layer4MountainEclipse
@onready var layer_ridge: Sprite2D = $Layer5NearRidge

var _camera: Camera2D
var _cloud_offset: float = 0.0


func _ready() -> void:
	if not camera_path.is_empty():
		_camera = get_node_or_null(camera_path) as Camera2D


func _process(delta: float) -> void:
	if _camera == null:
		_camera = get_viewport().get_camera_2d()
	if _camera == null:
		return

	var vp_w: float = get_viewport().get_visible_rect().size.x
	var sky_w: float = float(layer_sky.texture.get_width()) if (layer_sky and layer_sky.texture) else 768.0
	var far_w: float = float(layer_far_mountains.texture.get_width()) if (layer_far_mountains and layer_far_mountains.texture) else 768.0
	var ridge_w: float = float(layer_ridge.texture.get_width()) if (layer_ridge and layer_ridge.texture) else 768.0

	_cloud_offset = fposmod(_cloud_offset + cloud_drift_speed * delta, sky_w)

	var cam_center := _camera.get_screen_center_position()
	var scroll_x := maxf(0.0, cam_center.x - vp_w * 0.5)

	# 1. Looping crimson-ash sky & slow drifting clouds (full 960x540!)
	if layer_sky:
		layer_sky.region_rect.position.x = fposmod(scroll_x * 0.06 + _cloud_offset, sky_w)

	# 2. Far hazy mountains
	if layer_far_mountains:
		layer_far_mountains.region_rect.position.x = fposmod(scroll_x * 0.14, far_w)

	# 3. Burning ruined city on the LEFT side (1280x540 seamless horizon!)
	if layer_city:
		layer_city.position.x = -scroll_x * 0.25

	# 4. Colossal towering mountain IN FRONT OF the ruined city (1920x540!)
	if layer_mountain_eclipse:
		layer_mountain_eclipse.position.x = -scroll_x * 0.56

	# 5. Near dark silhouette ridge
	if layer_ridge:
		layer_ridge.region_rect.position.x = fposmod(scroll_x * 0.74, ridge_w)
