extends Node3D

const NPCScript = preload("res://scripts/npcs/npc_character.gd")

var active_npcs: Array[Node3D] = []

func _ready() -> void:
	GameManager.graphics_changed.connect(_on_graphics_changed)
	_spawn_npcs()

func _get_max_pedestrians() -> int:
	match GameManager.graphics_quality:
		"LOW":
			return 2
		"MEDIUM":
			return 5
		_:
			return 8

func _spawn_npcs() -> void:
	for n in active_npcs:
		if is_instance_valid(n):
			n.queue_free()
	active_npcs.clear()

	# Named NPCs (always present for jobs/shops/story)
	for n_data in GameData.npcs:
		_create_npc(n_data)

	# Lightweight ambient pedestrians capped by graphics quality
	var ped_spots := [
		[-34.0, 0.0, -14.0], [-48.0, 0.0, 4.0], [-8.0, 0.0, -4.0], [10.0, 0.0, 4.0],
		[34.0, 0.0, -14.0], [42.0, 0.0, 10.0], [26.0, 0.0, 6.0], [-16.0, 0.0, 12.0]
	]
	var max_p := _get_max_pedestrians()
	for i in range(mini(max_p, ped_spots.size())):
		var p_data := {
			"id": "ped_%d" % i,
			"name": "Citizen",
			"role": "Pedestrian",
			"home_pos": ped_spots[i],
			"shirt_color": ["#38bdf8", "#a855f7", "#22c55e", "#eab308"][i % 4],
			"dialogues": [
				"Soul City is booming! Have you checked out the Shopping District?",
				"Walking keeps your fitness up, though a scooter saves time.",
				"Downtown offices pay great once you gain experience!"
			]
		}
		_create_npc(p_data)

func _create_npc(data: Dictionary) -> void:
	var npc := CharacterBody3D.new()
	npc.set_script(NPCScript)
	npc.setup(data)
	add_child(npc)
	active_npcs.append(npc)

func _on_graphics_changed(_q: String) -> void:
	_spawn_npcs()

func find_nearest_npc(pos: Vector3, max_dist: float = 3.5) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for n in active_npcs:
		if not is_instance_valid(n):
			continue
		var d := pos.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best
