extends Node
## Centralized audio manager handling background music and pooled sound effects.
## Registered as an Autoload singleton (AudioManager).

const BUS_MASTER: StringName = &"Master"
const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"
const SFX_POOL_SIZE: int = 12

var music_player: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0

var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 0.9
var _stream_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_setup_players()
	apply_volumes()


func _ensure_audio_buses() -> void:
	if AudioServer.get_bus_index(BUS_MUSIC) == -1:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_MUSIC)
		AudioServer.set_bus_send(idx, BUS_MASTER)
	if AudioServer.get_bus_index(BUS_SFX) == -1:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_SFX)
		AudioServer.set_bus_send(idx, BUS_MASTER)


func _setup_players() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.bus = BUS_MUSIC
	add_child(music_player)

	for i in range(SFX_POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer_%d" % i
		player.bus = BUS_SFX
		add_child(player)
		sfx_pool.append(player)


func play_music(stream_or_path: Variant, restart_if_same: bool = false) -> void:
	var stream: AudioStream = _resolve_stream(stream_or_path)
	if stream == null or music_player == null:
		stop_music()
		return
	if not restart_if_same and music_player.playing and music_player.stream == stream:
		return
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED and wav.mix_rate > 0:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bytes_per_sample: int = 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var channels: int = 2 if wav.stereo else 1
			wav.loop_end = int(wav.data.size() / (bytes_per_sample * channels))
	music_player.stream = stream
	music_player.play()


func stop_music() -> void:
	if music_player and music_player.playing:
		music_player.stop()


func stop_all() -> void:
	stop_music()
	for player in sfx_pool:
		if player and player.playing:
			player.stop()
		if player:
			player.stream = null
	if music_player:
		music_player.stream = null


func _exit_tree() -> void:
	stop_all()
	_stream_cache.clear()


func play_sfx(stream_or_path: Variant, pitch_variance: float = 0.05, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _resolve_stream(stream_or_path)
	if stream == null or sfx_pool.is_empty():
		return

	var player: AudioStreamPlayer = sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % sfx_pool.size()
	player.stream = stream
	player.volume_db = volume_db
	if pitch_variance > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_variance, 1.0 + pitch_variance)
	else:
		player.pitch_scale = 1.0
	player.play()


func set_master_volume(linear: float) -> void:
	master_volume = clampf(linear, 0.0, 1.0)
	_apply_bus_volume(BUS_MASTER, master_volume)


func set_music_volume(linear: float) -> void:
	music_volume = clampf(linear, 0.0, 1.0)
	_apply_bus_volume(BUS_MUSIC, music_volume)


func set_sfx_volume(linear: float) -> void:
	sfx_volume = clampf(linear, 0.0, 1.0)
	_apply_bus_volume(BUS_SFX, sfx_volume)


func apply_volumes() -> void:
	_apply_bus_volume(BUS_MASTER, master_volume)
	_apply_bus_volume(BUS_MUSIC, music_volume)
	_apply_bus_volume(BUS_SFX, sfx_volume)


func play_ui_move() -> void:
	play_sfx("res://assets/audio/sfx/ui_move.wav", 0.02)


func play_ui_confirm() -> void:
	play_sfx("res://assets/audio/sfx/ui_confirm.wav", 0.0)


func play_ui_back() -> void:
	play_sfx("res://assets/audio/sfx/ui_back.wav", 0.0)


func _apply_bus_volume(bus_name: StringName, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	if linear <= 0.001:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(linear))


func _resolve_stream(stream_or_path: Variant) -> AudioStream:
	if stream_or_path is AudioStream:
		return stream_or_path
	if stream_or_path is String:
		var path: String = stream_or_path
		if path.is_empty() or not ResourceLoader.exists(path):
			return null
		if _stream_cache.has(path):
			return _stream_cache[path] as AudioStream
		var loaded := ResourceLoader.load(path) as AudioStream
		if loaded != null:
			_stream_cache[path] = loaded
		return loaded
	return null
