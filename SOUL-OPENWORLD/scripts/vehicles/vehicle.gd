extends CharacterBody3D

signal driver_entered(vehicle_node: Node3D)
signal driver_exited(vehicle_node: Node3D)

var vehicle_id: String = "hatch_civic"
var vehicle_data: Dictionary = {}
var paint_color: Color = Color("#38bdf8")

var is_occupied: bool = false
var input_steer: float = 0.0 # -1 left, +1 right
var input_throttle: float = 0.0 # +1 gas, -1 brake/reverse
var input_handbrake: bool = false

var _forward_speed: float = 0.0
var _body_mesh: MeshInstance3D
var _headlights: Array[MeshInstance3D] = []
var _last_pos: Vector3 = Vector3.ZERO
var _enter_area: Area3D

func setup(v_data: Dictionary, custom_color: String = "") -> void:
	vehicle_data = v_data
	vehicle_id = v_data.get("id", "hatch_civic")
	paint_color = Color(custom_color if custom_color != "" else v_data.get("default_color", "#38bdf8"))
	if is_inside_tree():
		_rebuild_visuals()

func _ready() -> void:
	add_to_group("vehicle")
	collision_layer = 4
	collision_mask = 1 | 4
	_last_pos = global_position
	_rebuild_visuals()

func _rebuild_visuals() -> void:
	for c in get_children():
		c.queue_free()
	_headlights.clear()

	var l := float(vehicle_data.get("length", 3.8))
	var w := float(vehicle_data.get("width", 1.8))
	var h := float(vehicle_data.get("height", 1.4))

	# Collision shape
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, l)
	cs.shape = bs
	cs.position = Vector3(0, h * 0.5 + 0.15, 0)
	add_child(cs)

	# Lower chassis
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = paint_color
	body_mat.metallic = 0.45
	body_mat.roughness = 0.35

	_body_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h * 0.55, l)
	_body_mesh.mesh = bm
	_body_mesh.material_override = body_mat
	_body_mesh.position = Vector3(0, h * 0.35 + 0.15, 0)
	add_child(_body_mesh)

	# Cabin (for cars/SUVs/hatchbacks)
	var v_type: String = vehicle_data.get("type", "Hatchback")
	if v_type in ["Hatchback", "Sedan", "SUV", "Sports Car"]:
		var cabin := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(w * 0.86, h * 0.42, l * 0.52)
		cabin.mesh = cm
		var glass_mat := StandardMaterial3D.new()
		glass_mat.albedo_color = Color("#0f172a")
		cabin.material_override = glass_mat
		cabin.position = Vector3(0, h * 0.78 + 0.1, l * 0.05)
		add_child(cabin)

	# Wheels
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color("#111827")
	var wheel_offsets: Array = []
	if v_type in ["Scooter", "Motorcycle"]:
		wheel_offsets = [Vector3(0, 0.28, -l * 0.34), Vector3(0, 0.28, l * 0.34)]
	else:
		wheel_offsets = [
			Vector3(-w * 0.48, 0.32, -l * 0.32),
			Vector3(w * 0.48, 0.32, -l * 0.32),
			Vector3(-w * 0.48, 0.32, l * 0.32),
			Vector3(w * 0.48, 0.32, l * 0.32)
		]
	for wo in wheel_offsets:
		var wm := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.32
		cyl.bottom_radius = 0.32
		cyl.height = 0.22
		wm.mesh = cyl
		wm.material_override = wheel_mat
		wm.rotation_degrees = Vector3(0, 0, 90)
		wm.position = wo
		add_child(wm)

	# Headlights
	var hl_mat := StandardMaterial3D.new()
	hl_mat.albedo_color = Color("#fef9c3")
	hl_mat.emission_enabled = true
	hl_mat.emission = Color("#fef08a")
	for x_off in [-w * 0.3, w * 0.3]:
		var hl := MeshInstance3D.new()
		var hbox := BoxMesh.new()
		hbox.size = Vector3(0.22, 0.14, 0.08)
		hl.mesh = hbox
		hl.material_override = hl_mat
		hl.position = Vector3(x_off, h * 0.38 + 0.15, -l * 0.5)
		add_child(hl)
		_headlights.append(hl)

	# Interact trigger area around vehicle
	_enter_area = Area3D.new()
	_enter_area.collision_layer = 0
	_enter_area.collision_mask = 2
	var e_cs := CollisionShape3D.new()
	var e_bs := BoxShape3D.new()
	e_bs.size = Vector3(w + 2.2, 2.5, l + 1.8)
	e_cs.shape = e_bs
	e_cs.position = Vector3(0, 1.0, 0)
	_enter_area.add_child(e_cs)
	add_child(_enter_area)

func set_occupied(occupied: bool) -> void:
	is_occupied = occupied
	if not occupied:
		input_steer = 0.0
		input_throttle = 0.0
		input_handbrake = false
		AudioManager.set_engine_active(false)

func set_paint(hex_color: String) -> void:
	paint_color = Color(hex_color)
	if _body_mesh and _body_mesh.material_override:
		(_body_mesh.material_override as StandardMaterial3D).albedo_color = paint_color

func is_player_near(player_node: Node3D) -> bool:
	if not _enter_area:
		return false
	return player_node in _enter_area.get_overlapping_bodies()

func _physics_process(delta: float) -> void:
	var top_speed := float(vehicle_data.get("top_speed", 22.0))
	var accel := float(vehicle_data.get("acceleration", 12.0))
	var turn_spd := float(vehicle_data.get("turn_speed", 2.2))

	if not is_on_floor():
		velocity.y -= 18.0 * delta

	if is_occupied:
		if input_handbrake:
			_forward_speed = move_toward(_forward_speed, 0.0, accel * 2.2 * delta)
		elif absf(input_throttle) > 0.05:
			_forward_speed = clampf(_forward_speed + input_throttle * accel * delta, -top_speed * 0.45, top_speed)
		else:
			_forward_speed = move_toward(_forward_speed, 0.0, accel * 0.55 * delta)

		if absf(_forward_speed) > 0.5:
			var steer_dir := 1.0 if _forward_speed >= 0.0 else -1.0
			var speed_factor := clampf(absf(_forward_speed) / 8.0, 0.35, 1.0)
			rotation.y -= input_steer * turn_spd * speed_factor * steer_dir * delta

		AudioManager.set_engine_active(true, _forward_speed / maxf(top_speed, 1.0))
	else:
		_forward_speed = move_toward(_forward_speed, 0.0, accel * 1.4 * delta)

	var forward_vec := -global_transform.basis.z
	velocity.x = forward_vec.x * _forward_speed
	velocity.z = forward_vec.z * _forward_speed
	move_and_slide()

	if is_occupied:
		var moved := Vector2(global_position.x - _last_pos.x, global_position.z - _last_pos.z).length()
		if moved > 0.02 and moved < 10.0:
			GameManager.record_movement_distance(moved, true)
		GameManager.player_position = global_position
		GameManager.update_district_from_position(global_position)
	_last_pos = global_position

func get_speed_kmh() -> int:
	return int(absf(_forward_speed) * 3.6)
