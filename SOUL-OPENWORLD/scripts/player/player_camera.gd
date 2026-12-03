extends Node3D

@export var player_path: NodePath

var target_node: Node3D
var yaw: float = 0.0
var pitch: float = -0.35
var zoom_mode: int = 1 # 0: Close, 1: Medium, 2: Far
var _spring_arm: SpringArm3D
var _camera: Camera3D

const DISTANCES := [4.5, 7.2, 11.0]

func _ready() -> void:
	if player_path != NodePath():
		target_node = get_node_or_null(player_path) as Node3D

	_spring_arm = SpringArm3D.new()
	_spring_arm.spring_length = DISTANCES[zoom_mode]
	_spring_arm.collision_mask = 1
	_spring_arm.margin = 0.35
	add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.current = true
	_spring_arm.add_child(_camera)

	GameManager.graphics_changed.connect(_apply_graphics)
	_apply_graphics(GameManager.graphics_quality)

func set_follow_target(node: Node3D) -> void:
	target_node = node

func cycle_camera_distance() -> void:
	zoom_mode = (zoom_mode + 1) % DISTANCES.size()
	AudioManager.play_click()

func rotate_by_touch(delta_xy: Vector2) -> void:
	var sens := 0.0055 * GameManager.camera_sensitivity
	yaw -= delta_xy.x * sens
	pitch = clampf(pitch - delta_xy.y * sens, -1.05, 0.15)

func _process(delta: float) -> void:
	if not target_node or not is_instance_valid(target_node):
		return

	var offset := Vector3(0, 1.65, 0)
	var desired_len := DISTANCES[zoom_mode]
	if target_node.is_in_group("vehicle"):
		offset = Vector3(0, 1.9, 0)
		desired_len = DISTANCES[zoom_mode] + 2.4

	global_position = global_position.lerp(target_node.global_position + offset, 12.0 * delta)
	rotation = Vector3(pitch, yaw, 0.0)
	_spring_arm.spring_length = lerpf(_spring_arm.spring_length, desired_len, 8.0 * delta)

	if target_node.has_method("set_touch_move"):
		target_node.set("camera_yaw_basis", Basis(Vector3.UP, yaw))

func _apply_graphics(q: String) -> void:
	if not _camera:
		return
	match q:
		"LOW":
			_camera.far = 95.0
		"MEDIUM":
			_camera.far = 145.0
		"HIGH":
			_camera.far = 210.0
