extends Node3D

signal exited_interior

var active_property_id: String = ""
var _room_root: Node3D
var _furniture_root: Node3D
var _return_position: Vector3 = Vector3.ZERO
var _inside: bool = false

func _ready() -> void:
	_build_interior_shell()

func _build_interior_shell() -> void:
	_room_root = Node3D.new()
	_room_root.position = Vector3(0, -45.0, 0)
	add_child(_room_root)

	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#334155")
	_add_box(_room_root, Vector3(0, -0.25, 0), Vector3(14, 0.5, 12), floor_mat)

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color("#1e293b")
	_add_box(_room_root, Vector3(0, 2.2, -6), Vector3(14, 4.4, 0.4), wall_mat)
	_add_box(_room_root, Vector3(0, 2.2, 6), Vector3(14, 4.4, 0.4), wall_mat)
	_add_box(_room_root, Vector3(-7, 2.2, 0), Vector3(0.4, 4.4, 12), wall_mat)
	_add_box(_room_root, Vector3(7, 2.2, 0), Vector3(0.4, 4.4, 12), wall_mat)

	# Interior light
	var light := OmniLight3D.new()
	light.position = Vector3(0, 3.6, 0)
	light.light_energy = 1.8
	light.omni_range = 16.0
	_room_root.add_child(light)

	# Bed (Rest station)
	var bed_mat := StandardMaterial3D.new()
	bed_mat.albedo_color = Color("#38bdf8")
	_add_box(_room_root, Vector3(-4.5, 0.4, -3.8), Vector3(2.2, 0.8, 3.0), bed_mat)

	var bed_area := Area3D.new()
	bed_area.position = Vector3(-4.5, 0.5, -2.0)
	bed_area.collision_layer = 0
	bed_area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.5, 2.0, 2.5)
	cs.shape = bs
	bed_area.add_child(cs)
	bed_area.body_entered.connect(func(b: Node) -> void:
		if _inside and b.is_in_group("player"):
			GameManager.rest_at_home()
	)
	_room_root.add_child(bed_area)

	# Exit door
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color("#0ea5e9")
	_add_box(_room_root, Vector3(0, 1.2, 5.6), Vector3(1.8, 2.4, 0.3), door_mat)

	var exit_area := Area3D.new()
	exit_area.position = Vector3(0, 0.8, 4.6)
	exit_area.collision_layer = 0
	exit_area.collision_mask = 2
	var ecs := CollisionShape3D.new()
	var ebs := BoxShape3D.new()
	ebs.size = Vector3(2.2, 2.0, 1.6)
	ecs.shape = ebs
	exit_area.add_child(ecs)
	exit_area.body_entered.connect(func(b: Node) -> void:
		if _inside and b.is_in_group("player"):
			exit_property(b)
	)
	_room_root.add_child(exit_area)

	_furniture_root = Node3D.new()
	_room_root.add_child(_furniture_root)

func enter_property(prop_id: String, player_body: Node3D) -> void:
	active_property_id = prop_id
	_return_position = player_body.global_position + Vector3(0, 0, 2.2)
	_inside = true
	_refresh_furniture()
	player_body.global_position = _room_root.global_position + Vector3(0, 1.1, 2.6)
	GameManager.push_notification("Entered interior. Walk to blue bed to rest or door to exit.")

func exit_property(player_body: Node3D) -> void:
	if not _inside:
		return
	_inside = false
	player_body.global_position = _return_position
	exited_interior.emit()
	GameManager.push_notification("Returned to Soul City.")

func _refresh_furniture() -> void:
	for c in _furniture_root.get_children():
		c.queue_free()
	var list: Array = GameManager.property_furniture.get(active_property_id, [])
	for entry in list:
		var item := GameData.get_item_by_id(entry.get("item_id", ""))
		var pos_arr: Array = entry.get("pos", [0, 0, 0])
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(item.get("color", "#64748b"))
		var size := Vector3(1.8, 0.8, 0.9)
		if entry.get("item_id", "") == "furn_plant":
			size = Vector3(0.7, 1.6, 0.7)
		elif entry.get("item_id", "") == "furn_tv":
			size = Vector3(2.2, 1.3, 0.25)
		_add_box(_furniture_root, Vector3(float(pos_arr[0]), size.y * 0.5, float(pos_arr[2])), size, mat)

func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	sb.add_child(m)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	parent.add_child(sb)
