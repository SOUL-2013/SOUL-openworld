extends Node3D

signal interactable_entered(info: Dictionary)
signal interactable_exited(info: Dictionary)

@export var day_night_manager_path: NodePath

var _day_night: Node
var _job_beacon: MeshInstance3D
var _mat_road: StandardMaterial3D
var _mat_sidewalk: StandardMaterial3D
var _mat_grass: StandardMaterial3D
var _mat_facade: StandardMaterial3D
var _interact_markers: Array = []

func _ready() -> void:
	if day_night_manager_path != NodePath():
		_day_night = get_node_or_null(day_night_manager_path)
	_init_shared_materials()
	_build_ground_and_roads()
	_build_districts()
	_build_streetlights()
	_build_trees()
	_build_interactive_zones()
	_build_job_beacon()
	GameManager.active_job_changed.connect(_update_job_beacon)
	_update_job_beacon()

func _init_shared_materials() -> void:
	_mat_road = StandardMaterial3D.new()
	_mat_road.albedo_texture = load("res://assets/textures/road_asphalt.png")
	_mat_road.uv1_scale = Vector3(18, 18, 1)

	_mat_sidewalk = StandardMaterial3D.new()
	_mat_sidewalk.albedo_texture = load("res://assets/textures/sidewalk.png")
	_mat_sidewalk.uv1_scale = Vector3(24, 24, 1)

	_mat_grass = StandardMaterial3D.new()
	_mat_grass.albedo_texture = load("res://assets/textures/grass.png")
	_mat_grass.uv1_scale = Vector3(20, 20, 1)

	_mat_facade = StandardMaterial3D.new()
	_mat_facade.albedo_texture = load("res://assets/textures/building_facade.png")
	_mat_facade.uv1_triplanar = true
	_mat_facade.uv1_scale = Vector3(0.2, 0.2, 0.2)

func _build_ground_and_roads() -> void:
	# Base ground plane (180x130 meters)
	_make_static_box(Vector3(0, -0.5, 0), Vector3(180, 1.0, 130), _mat_grass)

	# Sidewalk city slabs
	_make_static_box(Vector3(-48, 0.02, 0), Vector3(48, 0.08, 96), _mat_sidewalk) # Residential
	_make_static_box(Vector3(0, 0.02, 0), Vector3(40, 0.08, 96), _mat_sidewalk)   # Shopping
	_make_static_box(Vector3(48, 0.02, 0), Vector3(48, 0.08, 96), _mat_sidewalk)  # Downtown

	# Main East-West Avenue (connects Residential -> Shopping -> Downtown)
	_make_static_box(Vector3(0, 0.05, 0), Vector3(165, 0.08, 12), _mat_road)
	# North & South Cross Roads
	_make_static_box(Vector3(-36, 0.05, 0), Vector3(10, 0.08, 98), _mat_road)
	_make_static_box(Vector3(0, 0.05, 0), Vector3(10, 0.08, 98), _mat_road)
	_make_static_box(Vector3(36, 0.05, 0), Vector3(10, 0.08, 98), _mat_road)

	# Outer boundary barriers so player/vehicles stay within Soul City
	_make_static_box(Vector3(0, 2, -62), Vector3(180, 4, 2), _mat_sidewalk)
	_make_static_box(Vector3(0, 2, 62), Vector3(180, 4, 2), _mat_sidewalk)
	_make_static_box(Vector3(-88, 2, 0), Vector3(2, 4, 126), _mat_sidewalk)
	_make_static_box(Vector3(88, 2, 0), Vector3(2, 4, 126), _mat_sidewalk)

func _build_districts() -> void:
	# DISTRICT 2: RESIDENTIAL (West side: x = -75..-22)
	_make_building(Vector3(-42, 0, -40), Vector3(14, 11, 10), Color("#3b82f6"), "Maple Apartments")
	_make_building(Vector3(-62, 0, -24), Vector3(11, 6, 10), Color("#d97706"), "Oakview House")
	_make_building(Vector3(-64, 0, 32), Vector3(15, 8, 12), Color("#0ea5e9"), "Azure Crest Villa")
	_make_building(Vector3(-56, 0, -44), Vector3(9, 5, 8), Color("#64748b"), "Corner Mart")
	_make_building(Vector3(-30, 0, 30), Vector3(12, 5.5, 10), Color("#ef4444"), "Maple Garage")
	_make_building(Vector3(-52, 0, 14), Vector3(10, 7, 9), Color("#6366f1"), "Residential Block B")

	# DISTRICT 3: SHOPPING (Center: x = -20..20)
	_make_building(Vector3(0, 0, -34), Vector3(20, 12, 14), Color("#0284c7"), "SOUL MALL")
	_make_building(Vector3(-12, 0, 28), Vector3(11, 6, 10), Color("#10b981"), "Soul Bistro")
	_make_building(Vector3(16, 0, 28), Vector3(14, 6.5, 12), Color("#38bdf8"), "Vehicle Showroom")
	_make_building(Vector3(-14, 0, -14), Vector3(8, 6, 8), Color("#ec4899"), "Urban Clothing")
	_make_building(Vector3(14, 0, -14), Vector3(8, 6, 8), Color("#8b5cf6"), "Pulse Electronics")

	# DISTRICT 1: DOWNTOWN (East side: x = 22..75)
	_make_building(Vector3(48, 0, -34), Vector3(16, 26, 14), Color("#1e293b"), "Skyline Lofts")
	_make_building(Vector3(48, 0, 24), Vector3(16, 32, 16), Color("#0f172a"), "Soul Tower HQ")
	_make_building(Vector3(68, 0, -16), Vector3(14, 22, 14), Color("#334155"), "Soul City Bank")
	_make_building(Vector3(68, 0, 16), Vector3(14, 20, 14), Color("#475569"), "Grand Hotel")
	_make_building(Vector3(28, 0, -28), Vector3(10, 16, 10), Color("#1d4ed8"), "Metro Offices")

	# District Signposts + Expansion Gates (preparing Districts 4-8)
	_make_signpost(Vector3(-24, 0, -8), "RESIDENTIAL")
	_make_signpost(Vector3(0, 0, -8), "SHOPPING")
	_make_signpost(Vector3(24, 0, -8), "DOWNTOWN")
	_make_signpost(Vector3(0, 0, -56), "NORTH: NATURE & LUXURY (EXPANSION)")
	_make_signpost(Vector3(0, 0, 56), "SOUTH: ENTERTAINMENT & TRANSIT (EXPANSION)")

func _make_building(base_pos: Vector3, size: Vector3, accent_col: Color, label_text: String) -> void:
	var mat := _mat_facade.duplicate() as StandardMaterial3D
	mat.albedo_color = accent_col.lerp(Color.WHITE, 0.35)
	var center := Vector3(base_pos.x, size.y * 0.5, base_pos.z)
	_make_static_box(center, size, mat)

	# Roof trim
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = accent_col
	_make_static_box(Vector3(base_pos.x, size.y + 0.25, base_pos.z), Vector3(size.x + 0.4, 0.5, size.z + 0.4), roof_mat)

	# Floating 3D Sign Label
	var lbl := Label3D.new()
	lbl.text = label_text
	lbl.font_size = 42
	lbl.pixel_size = 0.025
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(0.9, 0.96, 1.0)
	lbl.outline_modulate = Color(0.05, 0.08, 0.15)
	lbl.outline_size = 6
	lbl.position = Vector3(base_pos.x, minf(size.y + 1.8, 12.0), base_pos.z)
	add_child(lbl)

func _make_signpost(pos: Vector3, text: String) -> void:
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color("#1e293b")
	_make_static_box(Vector3(pos.x, 1.5, pos.z), Vector3(0.25, 3.0, 0.25), post_mat)
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 34
	lbl.pixel_size = 0.02
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color("#38bdf8")
	lbl.position = Vector3(pos.x, 3.6, pos.z)
	add_child(lbl)

func _build_streetlights() -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#334155")
	var x_coords := [-56.0, -32.0, -12.0, 12.0, 32.0, 56.0]
	for x in x_coords:
		for z in [-7.5, 7.5]:
			var pole := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.1
			cyl.bottom_radius = 0.14
			cyl.height = 4.6
			pole.mesh = cyl
			pole.material_override = pole_mat
			pole.position = Vector3(x, 2.3, z)
			add_child(pole)

			var bulb_mat := StandardMaterial3D.new()
			bulb_mat.albedo_color = Color("#fef08a")
			var bulb := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.25
			sph.height = 0.5
			bulb.mesh = sph
			bulb.material_override = bulb_mat
			bulb.position = Vector3(x, 4.7, z)
			add_child(bulb)

			var omni := OmniLight3D.new()
			omni.light_color = Color(1.0, 0.88, 0.62)
			omni.light_energy = 1.6
			omni.omni_range = 12.0
			omni.position = Vector3(x, 4.4, z)
			omni.visible = false
			add_child(omni)

			if _day_night and _day_night.has_method("register_streetlamp"):
				_day_night.register_streetlamp(omni, bulb_mat)

func _build_trees() -> void:
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color("#78350f")
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color("#15803d")

	var tree_spots := [
		Vector3(-24, 0, -24), Vector3(-24, 0, 22), Vector3(-50, 0, -20),
		Vector3(-72, 0, 8), Vector3(-16, 0, 42), Vector3(16, 0, -42),
		Vector3(24, 0, 20), Vector3(44, 0, 42)
	]
	for p in tree_spots:
		var trunk := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 0.22
		tc.bottom_radius = 0.3
		tc.height = 2.2
		trunk.mesh = tc
		trunk.material_override = trunk_mat
		trunk.position = p + Vector3(0, 1.1, 0)
		add_child(trunk)

		var crown := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 1.4
		sp.height = 2.4
		crown.mesh = sp
		crown.material_override = leaf_mat
		crown.position = p + Vector3(0, 3.0, 0)
		add_child(crown)

func _build_interactive_zones() -> void:
	# Property doors
	for prop in GameData.properties:
		var dp: Array = prop.get("door_position", [0, 0, 0])
		_create_zone(
			Vector3(float(dp[0]), 0.1, float(dp[2])),
			"property",
			prop.get("id", ""),
			prop.get("name", "Property"),
			Color("#38bdf8")
		)

	# Shops
	_create_zone(Vector3(0, 0.1, -24), "shop", "all", "Soul Mall (All Shops)", Color("#f59e0b"))
	_create_zone(Vector3(-12, 0.1, 20), "shop", "Cafe & Restaurant", "Soul Bistro Cafe", Color("#10b981"))
	_create_zone(Vector3(16, 0.1, 20), "showroom", "vehicles", "Vehicle Showroom", Color("#0ea5e9"))
	_create_zone(Vector3(-14, 0.1, -8), "shop", "Clothing Store", "Urban Clothing", Color("#ec4899"))
	_create_zone(Vector3(14, 0.1, -8), "shop", "Electronics Shop", "Pulse Electronics", Color("#8b5cf6"))

	# Job Hubs
	for job in GameData.jobs:
		var jp: Array = job.get("position", [0, 0, 0])
		_create_zone(
			Vector3(float(jp[0]), 0.1, float(jp[2])),
			"job",
			job.get("id", ""),
			"Job: " + job.get("title", ""),
			Color("#60a5fa")
		)

func _create_zone(pos: Vector3, zone_type: String, target_id: String, label: String, col: Color) -> void:
	var area := Area3D.new()
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 2 # Player layer

	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 2.8
	cyl.height = 3.0
	shape.shape = cyl
	shape.position = Vector3(0, 1.2, 0)
	area.add_child(shape)

	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.6
	cm.bottom_radius = 1.6
	cm.height = 0.08
	ring.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(col.r, col.g, col.b, 0.65)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position = Vector3(0, 0.08, 0)
	area.add_child(ring)

	var info := {"type": zone_type, "id": target_id, "label": label, "pos": pos}
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			interactable_entered.emit(info)
	)
	area.body_exited.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			interactable_exited.emit(info)
	)
	add_child(area)
	_interact_markers.append(info)

func _build_job_beacon() -> void:
	_job_beacon = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.8
	cyl.bottom_radius = 1.8
	cyl.height = 14.0
	_job_beacon.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.22, 0.74, 0.97, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_job_beacon.material_override = mat
	_job_beacon.visible = false

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2 | 4 # Player or Vehicle
	var cs := CollisionShape3D.new()
	var sc := CylinderShape3D.new()
	sc.radius = 3.5
	sc.height = 4.0
	cs.shape = sc
	area.add_child(cs)
	area.body_entered.connect(func(body: Node) -> void:
		if GameManager.active_shift_job_id != "" and (body.is_in_group("player") or body.is_in_group("vehicle")):
			GameManager.complete_active_shift()
	)
	_job_beacon.add_child(area)
	add_child(_job_beacon)

func _update_job_beacon() -> void:
	if GameManager.active_shift_job_id == "":
		_job_beacon.visible = false
	else:
		_job_beacon.visible = true
		_job_beacon.global_position = GameManager.shift_target_pos + Vector3(0, 7.0, 0)

func _make_static_box(center: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = center
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)
