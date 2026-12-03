extends Node3D

var rain_particles: CPUParticles3D
var follow_target: Node3D

func _ready() -> void:
	_build_rain_particles()
	GameManager.weather_changed.connect(_on_weather_changed)
	GameManager.graphics_changed.connect(_on_graphics_changed)
	_on_weather_changed(GameManager.current_weather)

func _build_rain_particles() -> void:
	rain_particles = CPUParticles3D.new()
	rain_particles.amount = 90 if GameManager.graphics_quality == "LOW" else 180
	rain_particles.lifetime = 0.9
	rain_particles.emitting = false
	rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_particles.emission_box_extents = Vector3(14.0, 0.5, 14.0)
	rain_particles.direction = Vector3(0.0, -1.0, 0.0)
	rain_particles.spread = 4.0
	rain_particles.initial_velocity_min = 16.0
	rain_particles.initial_velocity_max = 22.0
	rain_particles.gravity = Vector3(0.0, -9.8, 0.0)

	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.03, 0.45, 0.03)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.68, 0.84, 1.0, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mesh.material = mat
	rain_particles.mesh = drop_mesh
	add_child(rain_particles)

func _process(_delta: float) -> void:
	if follow_target and is_instance_valid(follow_target):
		global_position = follow_target.global_position + Vector3(0.0, 12.0, 0.0)

func _on_weather_changed(w: String) -> void:
	if rain_particles:
		rain_particles.emitting = (w == "Rain")

func _on_graphics_changed(q: String) -> void:
	if rain_particles:
		rain_particles.amount = 90 if q == "LOW" else (150 if q == "MEDIUM" else 220)
