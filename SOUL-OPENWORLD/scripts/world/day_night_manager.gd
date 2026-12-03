extends Node

@export var sun_light_path: NodePath
@export var world_env_path: NodePath

var sun_light: DirectionalLight3D
var world_env: WorldEnvironment
var streetlamp_lights: Array[OmniLight3D] = []
var streetlamp_bulbs: Array[StandardMaterial3D] = []
var _last_night_state: bool = false

func _ready() -> void:
	if sun_light_path != NodePath():
		sun_light = get_node_or_null(sun_light_path) as DirectionalLight3D
	if world_env_path != NodePath():
		world_env = get_node_or_null(world_env_path) as WorldEnvironment
	GameManager.graphics_changed.connect(_on_graphics_changed)
	_on_graphics_changed(GameManager.graphics_quality)

func register_streetlamp(lamp_light: OmniLight3D, bulb_mat: StandardMaterial3D) -> void:
	if lamp_light:
		streetlamp_lights.append(lamp_light)
	if bulb_mat:
		streetlamp_bulbs.append(bulb_mat)
	_apply_streetlamps(_is_night())

func _process(delta: float) -> void:
	GameManager.advance_time(delta)
	_update_lighting()

func _is_night() -> bool:
	var h := GameManager.get_hour()
	return h >= 18 or h < 6

func _update_lighting() -> void:
	var minutes := GameManager.game_minutes
	var day_frac := minutes / 1440.0 # 0.0 midnight -> 0.5 noon
	var is_night := _is_night()

	if sun_light:
		var pitch := lerpf(-15.0, 195.0, clampf((day_frac - 0.25) * 2.0, 0.0, 1.0))
		if is_night:
			sun_light.rotation_degrees = Vector3(-45.0, 35.0, 0.0)
			sun_light.light_energy = 0.25
			sun_light.light_color = Color(0.45, 0.58, 0.85)
		else:
			sun_light.rotation_degrees = Vector3(-clampf(sin((day_frac - 0.25) * PI * 2.0) * 70.0 + 15.0, 12.0, 80.0), 40.0, 0.0)
			var warmth := clampf(absf(day_frac - 0.5) * 3.0, 0.0, 1.0)
			sun_light.light_color = Color(1.0, 0.96 - warmth * 0.22, 0.88 - warmth * 0.35)
			sun_light.light_energy = 1.05 - warmth * 0.35

	if world_env and world_env.environment:
		var env := world_env.environment
		var sky_col := Color(0.38, 0.65, 0.92)
		if is_night:
			sky_col = Color(0.05, 0.08, 0.16)
		elif GameManager.get_time_period() == "Evening":
			sky_col = Color(0.55, 0.36, 0.42)
		elif GameManager.get_time_period() == "Morning":
			sky_col = Color(0.48, 0.72, 0.94)

		if GameManager.current_weather == "Cloudy":
			sky_col = sky_col.lerp(Color(0.38, 0.42, 0.48), 0.55)
		elif GameManager.current_weather == "Rain":
			sky_col = sky_col.lerp(Color(0.20, 0.25, 0.32), 0.7)

		env.background_color = sky_col
		env.ambient_light_color = sky_col.lerp(Color.WHITE, 0.35)
		env.ambient_light_energy = 0.45 if is_night else 0.78

	if is_night != _last_night_state:
		_last_night_state = is_night
		_apply_streetlamps(is_night)

func _apply_streetlamps(night_on: bool) -> void:
	var allow_omni := night_on and (GameManager.graphics_quality != "LOW")
	for l in streetlamp_lights:
		if is_instance_valid(l):
			l.visible = allow_omni
	for m in streetlamp_bulbs:
		if m:
			m.emission_enabled = night_on
			m.emission = Color(1.0, 0.88, 0.55) if night_on else Color.BLACK
			m.emission_energy_multiplier = 2.2 if night_on else 0.0

func _on_graphics_changed(q: String) -> void:
	if sun_light:
		sun_light.shadow_enabled = (q != "LOW")
	_apply_streetlamps(_is_night())
