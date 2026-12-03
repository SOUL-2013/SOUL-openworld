extends CharacterBody3D

const WALK_SPEED := 5.5
const RUN_SPEED := 9.2
const JUMP_VELOCITY := 6.2
const GRAVITY := 18.0

var move_input: Vector2 = Vector2.ZERO
var is_running: bool = false
var is_driving: bool = false
var current_vehicle: Node3D = null
var camera_yaw_basis: Basis = Basis.IDENTITY

var _rig: Node3D
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _hair: MeshInstance3D
var _glasses: MeshInstance3D
var _headphones: MeshInstance3D
var _arm_l: MeshInstance3D
var _arm_r: MeshInstance3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D

var _anim_time: float = 0.0
var _step_timer: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
var _interact_pulse: float = 0.0

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	_setup_collider()
	_build_character_rig()
	refresh_appearance()
	GameManager.stats_changed.connect(refresh_appearance)
	global_position = GameManager.player_position
	_last_pos = global_position

func _setup_collider() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.75
	cs.shape = cap
	cs.position = Vector3(0, 0.88, 0)
	add_child(cs)

func _build_character_rig() -> void:
	_rig = Node3D.new()
	add_child(_rig)

	_torso = _make_limb(Vector3(0.48, 0.62, 0.28), Vector3(0, 1.08, 0))
	_head = _make_limb(Vector3(0.36, 0.36, 0.36), Vector3(0, 1.60, 0))
	_hair = _make_limb(Vector3(0.40, 0.18, 0.40), Vector3(0, 1.76, 0))
	_glasses = _make_limb(Vector3(0.34, 0.08, 0.08), Vector3(0, 1.62, -0.17))
	_headphones = _make_limb(Vector3(0.46, 0.12, 0.14), Vector3(0, 1.64, 0))
	_arm_l = _make_limb(Vector3(0.16, 0.54, 0.16), Vector3(-0.34, 1.08, 0))
	_arm_r = _make_limb(Vector3(0.16, 0.54, 0.16), Vector3(0.34, 1.08, 0))
	_leg_l = _make_limb(Vector3(0.18, 0.66, 0.18), Vector3(-0.13, 0.40, 0))
	_leg_r = _make_limb(Vector3(0.18, 0.66, 0.18), Vector3(0.13, 0.40, 0))

func _make_limb(size: Vector3, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.position = pos
	m.material_override = StandardMaterial3D.new()
	_rig.add_child(m)
	return m

func refresh_appearance() -> void:
	if not _torso:
		return
	(_torso.material_override as StandardMaterial3D).albedo_color = GameManager.outfit_color
	(_head.material_override as StandardMaterial3D).albedo_color = GameManager.skin_color
	(_hair.material_override as StandardMaterial3D).albedo_color = GameManager.hair_color
	(_arm_l.material_override as StandardMaterial3D).albedo_color = GameManager.outfit_color.darkened(0.1)
	(_arm_r.material_override as StandardMaterial3D).albedo_color = GameManager.outfit_color.darkened(0.1)
	(_leg_l.material_override as StandardMaterial3D).albedo_color = Color("#1e293b")
	(_leg_r.material_override as StandardMaterial3D).albedo_color = Color("#1e293b")
	(_glasses.material_override as StandardMaterial3D).albedo_color = Color("#0f172a")
	(_headphones.material_override as StandardMaterial3D).albedo_color = Color("#38bdf8")

	_glasses.visible = GameManager.has_glasses
	_headphones.visible = GameManager.has_headphones
	match GameManager.hair_style % 3:
		0:
			_hair.scale = Vector3(1.0, 1.0, 1.0)
			_hair.position = Vector3(0, 1.76, 0)
		1:
			_hair.scale = Vector3(1.1, 1.5, 1.1)
			_hair.position = Vector3(0, 1.80, 0.02)
		2:
			_hair.scale = Vector3(0.95, 0.45, 0.95)
			_hair.position = Vector3(0, 1.75, 0)

func set_touch_move(vec: Vector2) -> void:
	move_input = vec

func trigger_jump() -> void:
	if not is_driving and is_on_floor():
		velocity.y = JUMP_VELOCITY

func trigger_interact_anim() -> void:
	_interact_pulse = 0.35

func set_driving_state(driving: bool, vehicle_node: Node3D = null) -> void:
	is_driving = driving
	current_vehicle = vehicle_node
	visible = not driving
	set_physics_process(not driving)
	if not driving and vehicle_node:
		global_position = vehicle_node.global_position + vehicle_node.global_transform.basis.x * 2.1 + Vector3(0, 0.4, 0)
		velocity = Vector3.ZERO

func _physics_process(delta: float) -> void:
	if is_driving:
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var forward := -camera_yaw_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := camera_yaw_basis.x
	right.y = 0.0
	right = right.normalized()

	var wish_dir := (right * move_input.x - forward * move_input.y)
	if wish_dir.length() > 1.0:
		wish_dir = wish_dir.normalized()

	var speed := RUN_SPEED if (is_running and GameManager.energy > 5.0) else WALK_SPEED
	if wish_dir.length() > 0.05:
		velocity.x = lerpf(velocity.x, wish_dir.x * speed, 10.0 * delta)
		velocity.z = lerpf(velocity.z, wish_dir.z * speed, 10.0 * delta)
		var target_yaw := atan2(-wish_dir.x, -wish_dir.z)
		_rig.rotation.y = lerp_angle(_rig.rotation.y, target_yaw, 12.0 * delta)
		if is_running:
			GameManager.modify_vitals(0.0, -delta * 0.45)
	else:
		velocity.x = lerpf(velocity.x, 0.0, 12.0 * delta)
		velocity.z = lerpf(velocity.z, 0.0, 12.0 * delta)

	move_and_slide()

	# Save world state & track distance
	GameManager.player_position = global_position
	if global_position.y > -10.0:
		GameManager.update_district_from_position(global_position)
	var moved := Vector2(global_position.x - _last_pos.x, global_position.z - _last_pos.z).length()
	if moved > 0.01 and moved < 5.0:
		GameManager.record_movement_distance(moved, false)
	_last_pos = global_position

	_animate_rig(delta, Vector2(velocity.x, velocity.z).length())

func _animate_rig(delta: float, horiz_speed: float) -> void:
	if _interact_pulse > 0.0:
		_interact_pulse -= delta
		_arm_r.rotation.x = -1.2
	elif not is_on_floor():
		_arm_l.rotation.x = -0.6
		_arm_r.rotation.x = -0.6
		_leg_l.rotation.x = 0.35
		_leg_r.rotation.x = -0.25
	elif horiz_speed > 0.4:
		var freq := 13.0 if is_running else 8.5
		_anim_time += delta * freq
		var swing := sin(_anim_time) * (0.75 if is_running else 0.5)
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing
		_arm_l.rotation.x = -swing * 0.85
		_arm_r.rotation.x = swing * 0.85

		_step_timer += delta * (1.7 if is_running else 1.0)
		if _step_timer >= 0.42:
			_step_timer = 0.0
			AudioManager.play_footstep()
	else:
		_anim_time += delta * 2.0
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 10.0 * delta)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 10.0 * delta)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, sin(_anim_time) * 0.04, 10.0 * delta)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -sin(_anim_time) * 0.04, 10.0 * delta)
