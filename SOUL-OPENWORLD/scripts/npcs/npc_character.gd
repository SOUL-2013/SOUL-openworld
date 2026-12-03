extends CharacterBody3D

signal npc_interacted(npc_data: Dictionary)

var npc_data: Dictionary = {}
var home_position: Vector3 = Vector3.ZERO
var patrol_target: Vector3 = Vector3.ZERO
var _wait_timer: float = 0.0
var _anim_t: float = 0.0

var _torso: MeshInstance3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D
var _dialogue_index: int = 0

func setup(data: Dictionary) -> void:
	npc_data = data
	var hp: Array = data.get("home_pos", [0, 0, 0])
	home_position = Vector3(float(hp[0]), 0.1, float(hp[2]))
	position = home_position
	_pick_new_target()

func _ready() -> void:
	add_to_group("npc")
	collision_layer = 8
	collision_mask = 1

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.7
	cs.shape = cap
	cs.position = Vector3(0, 0.85, 0)
	add_child(cs)

	var shirt_col := Color(npc_data.get("shirt_color", "#64748b"))
	_torso = _make_part(Vector3(0.45, 0.6, 0.26), Vector3(0, 1.05, 0), shirt_col)
	_make_part(Vector3(0.34, 0.34, 0.34), Vector3(0, 1.55, 0), Color("#d9a17c"))
	_leg_l = _make_part(Vector3(0.16, 0.62, 0.16), Vector3(-0.12, 0.38, 0), Color("#1e293b"))
	_leg_r = _make_part(Vector3(0.16, 0.62, 0.16), Vector3(0.12, 0.38, 0), Color("#1e293b"))

	var lbl := Label3D.new()
	lbl.text = npc_data.get("name", "Citizen")
	lbl.font_size = 26
	lbl.pixel_size = 0.015
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color("#e2e8f0")
	lbl.position = Vector3(0, 2.1, 0)
	add_child(lbl)

func _make_part(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	m.material_override = mat
	m.position = pos
	add_child(m)
	return m

func _pick_new_target() -> void:
	var offset := Vector3(randf_range(-8.0, 8.0), 0.0, randf_range(-8.0, 8.0))
	patrol_target = home_position + offset

func talk() -> String:
	var lines: Array = npc_data.get("dialogues", ["Hello! Nice day in Soul City."])
	if lines.is_empty():
		return "Hello!"
	var line: String = str(lines[_dialogue_index % lines.size()])
	_dialogue_index += 1
	GameManager.record_npc_talk(npc_data.get("id", "npc"))
	return line

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 16.0 * delta

	if _wait_timer > 0.0:
		_wait_timer -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 8.0 * delta)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 8.0 * delta)
	else:
		var dir := patrol_target - global_position
		dir.y = 0.0
		if dir.length() < 0.8:
			_wait_timer = randf_range(2.0, 4.5)
			_pick_new_target()
		else:
			dir = dir.normalized()
			velocity.x = dir.x * 1.9
			velocity.z = dir.z * 1.9
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 6.0 * delta)
			_anim_t += delta * 6.5
			var s := sin(_anim_t) * 0.45
			_leg_l.rotation.x = s
			_leg_r.rotation.x = -s

	move_and_slide()
