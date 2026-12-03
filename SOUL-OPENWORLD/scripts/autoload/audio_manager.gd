extends Node

var music_volume: float = 0.7
var sfx_volume: float = 0.85

var _music_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _engine_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0

var _streams: Dictionary = {}

func _ready() -> void:
	_load_streams()
	_music_player = _make_player(true)
	_ambience_player = _make_player(true)
	_rain_player = _make_player(true)
	_engine_player = _make_player(true)
	for i in range(4):
		_sfx_players.append(_make_player(false))
	apply_volumes()

func _make_player(is_loop_stream: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Master"
	add_child(p)
	return p

func _load_streams() -> void:
	var files := {
		"music": "res://assets/audio/music_city.wav",
		"ambience": "res://assets/audio/ambience_city.wav",
		"rain": "res://assets/audio/rain_loop.wav",
		"footstep": "res://assets/audio/footstep.wav",
		"engine": "res://assets/audio/engine_loop.wav",
		"click": "res://assets/audio/ui_click.wav",
		"chime": "res://assets/audio/interact_chime.wav"
	}
	for k in files.keys():
		var path: String = files[k]
		if ResourceLoader.exists(path):
			var stream := load(path)
			if stream is AudioStreamWAV:
				if k in ["music", "ambience", "rain", "engine"]:
					stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
					stream.loop_end = int(stream.get_length() * stream.mix_rate)
			_streams[k] = stream

func set_volumes(music_vol: float, sfx_vol: float) -> void:
	music_volume = clampf(music_vol, 0.0, 1.0)
	sfx_volume = clampf(sfx_vol, 0.0, 1.0)
	apply_volumes()

func apply_volumes() -> void:
	if _music_player:
		_music_player.volume_db = linear_to_db(maxf(music_volume * 0.45, 0.0001))
	if _ambience_player:
		_ambience_player.volume_db = linear_to_db(maxf(sfx_volume * 0.25, 0.0001))
	if _rain_player:
		_rain_player.volume_db = linear_to_db(maxf(sfx_volume * 0.35, 0.0001))
	if _engine_player:
		_engine_player.volume_db = linear_to_db(maxf(sfx_volume * 0.40, 0.0001))
	for p in _sfx_players:
		p.volume_db = linear_to_db(maxf(sfx_volume * 0.75, 0.0001))

func start_world_audio() -> void:
	if _streams.has("music") and not _music_player.playing:
		_music_player.stream = _streams["music"]
		_music_player.play()
	if _streams.has("ambience") and not _ambience_player.playing:
		_ambience_player.stream = _streams["ambience"]
		_ambience_player.play()

func stop_world_audio() -> void:
	_music_player.stop()
	_ambience_player.stop()
	_rain_player.stop()
	_engine_player.stop()

func set_rain_active(active: bool) -> void:
	if active:
		if _streams.has("rain") and not _rain_player.playing:
			_rain_player.stream = _streams["rain"]
			_rain_player.play()
	else:
		_rain_player.stop()

func set_engine_active(active: bool, speed_ratio: float = 0.0) -> void:
	if active:
		if _streams.has("engine") and not _engine_player.playing:
			_engine_player.stream = _streams["engine"]
			_engine_player.play()
		_engine_player.pitch_scale = clampf(0.75 + absf(speed_ratio) * 0.9, 0.75, 1.8)
	else:
		_engine_player.stop()

func play_sfx(sfx_name: String) -> void:
	if sfx_volume <= 0.01:
		return
	if not _streams.has(sfx_name):
		return
	var p := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = _streams[sfx_name]
	p.play()

func play_click() -> void:
	play_sfx("click")

func play_chime() -> void:
	play_sfx("chime")

func play_footstep() -> void:
	play_sfx("footstep")
