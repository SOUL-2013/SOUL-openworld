extends Node3D

const VehicleScript = preload("res://scripts/vehicles/vehicle.gd")

var spawned_vehicles: Array[Node3D] = []

func _ready() -> void:
	_spawn_starter_city_vehicles()

func _spawn_starter_city_vehicles() -> void:
	# Starter vehicles parked across Soul City so player can drive right away or buy their own
	_spawn_vehicle("scooter_zip", Vector3(-36.0, 0.2, -26.0), 0.0)
	_spawn_vehicle("hatch_civic", Vector3(14.0, 0.2, 16.0), 90.0)
	_spawn_vehicle("sedan_aura", Vector3(32.0, 0.2, 12.0), -90.0)

func _spawn_vehicle(vehicle_id: String, pos: Vector3, rot_deg_y: float, custom_color: String = "") -> Node3D:
	var v_data := GameData.get_vehicle_by_id(vehicle_id)
	if v_data.is_empty():
		return null
	var v := CharacterBody3D.new()
	v.set_script(VehicleScript)
	v.position = pos
	v.rotation_degrees.y = rot_deg_y
	add_child(v)
	v.setup(v_data, custom_color)
	spawned_vehicles.append(v)
	return v

func summon_owned_vehicle(vehicle_id: String, near_pos: Vector3) -> Node3D:
	var custom_col := ""
	for owned in GameManager.owned_vehicles:
		if owned.get("id", "") == vehicle_id:
			custom_col = owned.get("color", "")
			break
	# Reuse existing owned vehicle if spawned, else spawn near player
	for v in spawned_vehicles:
		if is_instance_valid(v) and v.get("vehicle_id") == vehicle_id and not v.get("is_occupied"):
			v.global_position = near_pos + Vector3(3.5, 0.25, 0.0)
			if custom_col != "":
				v.call("set_paint", custom_col)
			GameManager.push_notification("Summoned vehicle nearby!")
			return v
	var new_v := _spawn_vehicle(vehicle_id, near_pos + Vector3(3.5, 0.25, 0.0), 0.0, custom_col)
	GameManager.push_notification("Vehicle delivered from Garage!")
	return new_v

func find_nearest_vehicle(player_node: Node3D) -> Node3D:
	var best: Node3D = null
	var best_dist := 6.0
	for v in spawned_vehicles:
		if not is_instance_valid(v):
			continue
		var d := player_node.global_position.distance_to(v.global_position)
		if d < best_dist:
			best_dist = d
			best = v
	return best
