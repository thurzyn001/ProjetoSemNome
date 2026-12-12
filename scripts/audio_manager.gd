extends Node
## Autoload managing multi-variant SFX pool, 6 independent audio buses, ambient wind/birds, and 10 music tracks.

signal settings_changed
signal track_started(track_index: int, track_title: String)
signal music_pause_toggled(is_paused: bool)

enum MusicMode { ORDER, SHUFFLE, SELECT }

const SETTINGS_PATH := "user://audio_settings.cfg"
const SFX_POOL_SIZE := 16
const AMBIENT_WIND_PATH := "res://assets/audio/ambient/wind_grass.wav"

const CHANNEL_ORDER := ["music", "sfx", "birds", "wind", "grass", "leaves"]

const CHANNELS := {
	"music": {"bus": "Music", "send": "Master", "label": "Musica", "default_vol": 0.55},
	"sfx": {"bus": "SFX", "send": "Master", "label": "Efeitos (geral)", "default_vol": 0.80},
	"birds": {"bus": "Birds", "send": "SFX", "label": "Passaros", "default_vol": 0.75},
	"wind": {"bus": "Wind", "send": "SFX", "label": "Vento", "default_vol": 0.70},
	"grass": {"bus": "Grass", "send": "SFX", "label": "Grama", "default_vol": 0.75},
	"leaves": {"bus": "Leaves", "send": "SFX", "label": "Folhas", "default_vol": 0.75},
}

const SFX_DEFS := {
	"step": {"path": "res://assets/audio/sfx/step.wav", "bus": "SFX"},
	"step_1": {"path": "res://assets/audio/sfx/step_1.wav", "bus": "SFX"},
	"step_2": {"path": "res://assets/audio/sfx/step_2.wav", "bus": "SFX"},
	"step_3": {"path": "res://assets/audio/sfx/step_3.wav", "bus": "SFX"},
	"axe_wood": {"path": "res://assets/audio/sfx/axe_wood.wav", "bus": "SFX"},
	"axe_wood_1": {"path": "res://assets/audio/sfx/axe_wood_1.wav", "bus": "SFX"},
	"axe_wood_2": {"path": "res://assets/audio/sfx/axe_wood_2.wav", "bus": "SFX"},
	"axe_wood_3": {"path": "res://assets/audio/sfx/axe_wood_3.wav", "bus": "SFX"},
	"tree_break": {"path": "res://assets/audio/sfx/tree_break.wav", "bus": "SFX"},
	"pick_stone": {"path": "res://assets/audio/sfx/pick_stone.wav", "bus": "SFX"},
	"pick_stone_1": {"path": "res://assets/audio/sfx/pick_stone_1.wav", "bus": "SFX"},
	"pick_stone_2": {"path": "res://assets/audio/sfx/pick_stone_2.wav", "bus": "SFX"},
	"pick_stone_3": {"path": "res://assets/audio/sfx/pick_stone_3.wav", "bus": "SFX"},
	"rock_break": {"path": "res://assets/audio/sfx/rock_break.wav", "bus": "SFX"},
	"clink_immune": {"path": "res://assets/audio/sfx/clink_immune.wav", "bus": "SFX"},
	"pickup": {"path": "res://assets/audio/sfx/pickup.wav", "bus": "SFX"},
	"inv_move": {"path": "res://assets/audio/sfx/inv_move.wav", "bus": "SFX"},
	"inv_open": {"path": "res://assets/audio/sfx/inv_open.wav", "bus": "SFX"},
	"jump": {"path": "res://assets/audio/sfx/jump.wav", "bus": "SFX"},
	"land": {"path": "res://assets/audio/sfx/land.wav", "bus": "SFX"},
	"bonk": {"path": "res://assets/audio/sfx/bonk.wav", "bus": "SFX"},
	"bubble_pop": {"path": "res://assets/audio/sfx/bubble_pop.wav", "bus": "SFX"},
	"dust_off": {"path": "res://assets/audio/sfx/dust_off.wav", "bus": "SFX"},
	"speech_blip": {"path": "res://assets/audio/sfx/speech_blip.wav", "bus": "SFX"},
	"lantern_buzz": {"path": "res://assets/audio/ambient/lantern_buzz.wav", "bus": "SFX"},
	"bird_1": {"path": "res://assets/audio/ambient/bird_1.wav", "bus": "Birds"},
	"bird_2": {"path": "res://assets/audio/ambient/bird_2.wav", "bus": "Birds"},
	"bird_3": {"path": "res://assets/audio/ambient/bird_3.wav", "bus": "Birds"},
	"bird_4": {"path": "res://assets/audio/ambient/bird_4.wav", "bus": "Birds"},
	"bird_5": {"path": "res://assets/audio/ambient/bird_5.wav", "bus": "Birds"},
	"bird_6": {"path": "res://assets/audio/ambient/bird_6.wav", "bus": "Birds"},
	"wind_gust": {"path": "res://assets/audio/ambient/wind_gust.wav", "bus": "Wind"},
	"wind_gust_1": {"path": "res://assets/audio/ambient/wind_gust_1.wav", "bus": "Wind"},
	"wind_gust_2": {"path": "res://assets/audio/ambient/wind_gust_2.wav", "bus": "Wind"},
	"grass_swish": {"path": "res://assets/audio/ambient/grass_swish.wav", "bus": "Grass"},
	"grass_swish_1": {"path": "res://assets/audio/ambient/grass_swish_1.wav", "bus": "Grass"},
	"grass_swish_2": {"path": "res://assets/audio/ambient/grass_swish_2.wav", "bus": "Grass"},
	"grass_swish_3": {"path": "res://assets/audio/ambient/grass_swish_3.wav", "bus": "Grass"},
	"leaf_rustle": {"path": "res://assets/audio/ambient/leaf_rustle.wav", "bus": "Leaves"},
	"leaf_rustle_1": {"path": "res://assets/audio/ambient/leaf_rustle_1.wav", "bus": "Leaves"},
	"leaf_rustle_2": {"path": "res://assets/audio/ambient/leaf_rustle_2.wav", "bus": "Leaves"},
	"leaf_rustle_3": {"path": "res://assets/audio/ambient/leaf_rustle_3.wav", "bus": "Leaves"},
}

const SFX_GROUPS := {
	"step": ["step", "step_1", "step_2", "step_3"],
	"axe_wood": ["axe_wood", "axe_wood_1", "axe_wood_2", "axe_wood_3"],
	"pick_stone": ["pick_stone", "pick_stone_1", "pick_stone_2", "pick_stone_3"],
	"bird": ["bird_1", "bird_2", "bird_3", "bird_4", "bird_5", "bird_6"],
	"wind_gust": ["wind_gust", "wind_gust_1", "wind_gust_2"],
	"grass_swish": ["grass_swish", "grass_swish_1", "grass_swish_2", "grass_swish_3"],
	"leaf_rustle": ["leaf_rustle", "leaf_rustle_1", "leaf_rustle_2", "leaf_rustle_3"],
}

const TRACK_INFOS := [
	{"title": "1. Morning Meadow", "path": "res://assets/audio/music/track_01.wav"},
	{"title": "2. Sunny Clover", "path": "res://assets/audio/music/track_02.wav"},
	{"title": "3. Breeze & Blossoms", "path": "res://assets/audio/music/track_03.wav"},
	{"title": "4. Cozy Woods", "path": "res://assets/audio/music/track_04.wav"},
	{"title": "5. Golden Afternoon", "path": "res://assets/audio/music/track_05.wav"},
	{"title": "6. Gentle Brook", "path": "res://assets/audio/music/track_06.wav"},
	{"title": "7. Blossom Dance", "path": "res://assets/audio/music/track_07.wav"},
	{"title": "8. Starry Campfire", "path": "res://assets/audio/music/track_08.wav"},
	{"title": "9. Pebble Path", "path": "res://assets/audio/music/track_09.wav"},
	{"title": "10. Pastel Sunset", "path": "res://assets/audio/music/track_10.wav"},
]

var music_mode: MusicMode = MusicMode.ORDER
var _channel_state: Dictionary = {}

var _sfx_entries: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx: int = 0
var _last_group_choice: Dictionary = {}

var _music_streams: Array[AudioStream] = []
var _music_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _bird_timer: Timer
var _music_queue: Array[int] = []
var _history: Array[int] = []
var _current_track_idx: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_channels()
	_ensure_buses()
	_load_streams()
	_create_players()
	_load_settings()
	_apply_all_buses()
	_start_ambient()
	_play_next_track()


func _exit_tree() -> void:
	if _bird_timer:
		_bird_timer.stop()
	if _ambient_player:
		_ambient_player.stop()
		_ambient_player.stream = null
	if _music_player:
		if _music_player.finished.is_connected(_play_next_track):
			_music_player.finished.disconnect(_play_next_track)
		_music_player.stop()
		_music_player.stream = null
	for p in _sfx_pool:
		p.stop()
		p.stream = null
	_music_streams.clear()
	_sfx_entries.clear()


func _init_channels() -> void:
	for ch_id in CHANNELS:
		_channel_state[ch_id] = {
			"volume": float(CHANNELS[ch_id]["default_vol"]),
			"prev_volume": float(CHANNELS[ch_id]["default_vol"]),
			"muted": false,
		}


func _ensure_buses() -> void:
	for ch_id in CHANNEL_ORDER:
		var bus_name: String = CHANNELS[ch_id]["bus"]
		var send_name: String = CHANNELS[ch_id].get("send", "Master")
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
		# Nature buses (birds/wind/grass/leaves) feed into SFX, so the
		# "Efeitos (geral)" slider controls every effect at once while
		# each nature slider stays as a relative trim.
		AudioServer.set_bus_send(AudioServer.get_bus_index(bus_name), StringName(send_name))


func _load_streams() -> void:
	for key in SFX_DEFS:
		var def: Dictionary = SFX_DEFS[key]
		var stream := load(def["path"]) as AudioStream
		if stream:
			_sfx_entries[key] = {"stream": stream, "bus": StringName(def["bus"])}

	for info in TRACK_INFOS:
		var stream := load(info["path"]) as AudioStream
		if stream:
			_music_streams.append(stream)


func _create_players() -> void:
	for _i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_pool.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.finished.connect(_play_next_track)
	add_child(_music_player)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.bus = &"Wind"
	_ambient_player.volume_db = -10.0
	add_child(_ambient_player)

	_bird_timer = Timer.new()
	_bird_timer.one_shot = true
	_bird_timer.timeout.connect(_on_bird_timer_timeout)
	add_child(_bird_timer)


func _start_ambient() -> void:
	var wind := load(AMBIENT_WIND_PATH) as AudioStream
	if wind is AudioStreamWAV:
		var wav := wind.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
		_ambient_player.stream = wav
		_ambient_player.play()
	elif wind:
		_ambient_player.stream = wind
		_ambient_player.play()

	_schedule_next_bird()


func _schedule_next_bird() -> void:
	if _bird_timer:
		_bird_timer.start(randf_range(10.0, 18.0))


func _on_bird_timer_timeout() -> void:
	play_sfx("bird", 0.14, -10.0)
	_schedule_next_bird()


func play_sfx(sfx_id: String, pitch_jitter: float = 0.06, volume_db: float = 0.0) -> void:
	var resolved_id := sfx_id
	if SFX_GROUPS.has(sfx_id):
		var variants: Array = SFX_GROUPS[sfx_id]
		var prev_choice: String = _last_group_choice.get(sfx_id, "")
		var candidate: String = variants[randi() % variants.size()]
		if variants.size() > 1 and candidate == prev_choice:
			candidate = variants[(variants.find(candidate) + randi_range(1, variants.size() - 1)) % variants.size()]
		_last_group_choice[sfx_id] = candidate
		resolved_id = candidate

	var entry: Dictionary = _sfx_entries.get(resolved_id, {})
	if entry.is_empty() or _sfx_pool.is_empty():
		return

	var chosen: AudioStreamPlayer = null
	for p in _sfx_pool:
		if not p.playing:
			chosen = p
			break
	if chosen == null:
		chosen = _sfx_pool[_sfx_pool_idx]
		_sfx_pool_idx = (_sfx_pool_idx + 1) % _sfx_pool.size()

	chosen.bus = entry["bus"]
	chosen.stream = entry["stream"]
	chosen.volume_db = volume_db
	chosen.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	chosen.play()


func get_channel_label(channel_id: String) -> String:
	return String(CHANNELS.get(channel_id, {}).get("label", channel_id))


func get_channel_volume(channel_id: String) -> float:
	return float(_channel_state.get(channel_id, {}).get("volume", 1.0))


## Volume as shown in the UI: 0 while muted, even though the stored
## volume is kept so unmuting restores the previous level.
func get_channel_display_volume(channel_id: String) -> float:
	return 0.0 if is_channel_muted(channel_id) else get_channel_volume(channel_id)


func is_channel_muted(channel_id: String) -> bool:
	return bool(_channel_state.get(channel_id, {}).get("muted", false))


func set_channel_volume(channel_id: String, vol: float) -> void:
	if not _channel_state.has(channel_id):
		return
	_channel_state[channel_id]["volume"] = clampf(vol, 0.0, 1.0)
	if vol > 0.001:
		_channel_state[channel_id]["prev_volume"] = clampf(vol, 0.0, 1.0)
		# Dragging the slider up from the muted 0% position unmutes.
		_channel_state[channel_id]["muted"] = false
	_apply_channel_bus(channel_id)
	_save_settings()
	settings_changed.emit()


func set_channel_muted(channel_id: String, muted: bool) -> void:
	if not _channel_state.has(channel_id):
		return
	if muted:
		var current := get_channel_volume(channel_id)
		if current > 0.001:
			_channel_state[channel_id]["prev_volume"] = current
	elif get_channel_volume(channel_id) <= 0.001:
		# Unmuting from a slider left at 0 restores the last audible level.
		var prev := float(_channel_state[channel_id].get("prev_volume", 0.0))
		_channel_state[channel_id]["volume"] = prev if prev > 0.001 else float(CHANNELS[channel_id]["default_vol"])
	_channel_state[channel_id]["muted"] = muted
	_apply_channel_bus(channel_id)
	_save_settings()
	settings_changed.emit()


func toggle_channel_muted(channel_id: String) -> void:
	set_channel_muted(channel_id, not is_channel_muted(channel_id))


func cycle_music_mode() -> void:
	var next_mode := (int(music_mode) + 1) % 3
	set_music_mode(next_mode as MusicMode)


func set_music_mode(mode: MusicMode) -> void:
	music_mode = mode
	_music_queue.clear()
	_save_settings()
	settings_changed.emit()


func get_music_mode_label() -> String:
	match music_mode:
		MusicMode.ORDER:
			return "Ordem Padrao"
		MusicMode.SHUFFLE:
			return "Aleatorio"
		MusicMode.SELECT:
			return "Selecione"
	return "Ordem Padrao"


func get_track_count() -> int:
	return _music_streams.size()


func get_current_track_index() -> int:
	return _current_track_idx


func get_track_title(index: int) -> String:
	if index < 0 or index >= TRACK_INFOS.size():
		return "-"
	return String(TRACK_INFOS[index]["title"])


func get_current_track_name() -> String:
	return get_track_title(_current_track_idx)


func is_music_paused() -> bool:
	return _music_player != null and _music_player.stream_paused


func toggle_music_pause() -> void:
	if _music_player == null:
		return
	_music_player.stream_paused = not _music_player.stream_paused
	settings_changed.emit()
	music_pause_toggled.emit(_music_player.stream_paused)


func get_music_position() -> float:
	if _music_player == null or _music_player.stream == null:
		return 0.0
	return _music_player.get_playback_position()


func get_music_length() -> float:
	if _music_player == null or _music_player.stream == null:
		return 0.0
	return _music_player.stream.get_length()


func seek_music(delta_seconds: float) -> void:
	if _music_player == null or _music_player.stream == null:
		return
	var length := _music_player.stream.get_length()
	var target := _music_player.get_playback_position() + delta_seconds
	if target >= length - 0.15:
		skip_music_track()
		return
	target = maxf(0.0, target)
	var was_paused := _music_player.stream_paused
	_music_player.seek(target)
	_music_player.stream_paused = was_paused
	settings_changed.emit()


func play_track(index: int, record_history: bool = true) -> void:
	if _music_streams.is_empty():
		return
	var clamped := clampi(index, 0, _music_streams.size() - 1)
	if record_history and _current_track_idx >= 0 and _current_track_idx != clamped:
		_history.append(_current_track_idx)
		if _history.size() > 20:
			_history.pop_front()
	_current_track_idx = clamped
	_music_queue.erase(clamped)
	_music_player.stream = _music_streams[_current_track_idx]
	_music_player.stream_paused = false
	_music_player.play()
	settings_changed.emit()
	track_started.emit(_current_track_idx, get_current_track_name())


func skip_music_track() -> void:
	if music_mode == MusicMode.SELECT and not _music_streams.is_empty():
		play_track((_current_track_idx + 1) % _music_streams.size())
	else:
		_play_next_track()


func prev_music_track() -> void:
	if _music_streams.is_empty():
		return
	if get_music_position() > 3.0:
		seek_music(-get_music_position())
		return
	if music_mode == MusicMode.SHUFFLE and not _history.is_empty():
		var prev_idx: int = _history.pop_back()
		play_track(prev_idx, false)
	else:
		var count := _music_streams.size()
		var prev_idx := 0 if _current_track_idx < 0 else posmod(_current_track_idx - 1, count)
		play_track(prev_idx, false)


func _play_next_track() -> void:
	if _music_streams.is_empty():
		return

	var next_idx := 0
	match music_mode:
		MusicMode.SHUFFLE:
			if _music_queue.is_empty():
				for i in range(_music_streams.size()):
					_music_queue.append(i)
				_music_queue.shuffle()
				if _music_queue.size() > 1 and _music_queue[0] == _current_track_idx:
					var swap_i := randi_range(1, _music_queue.size() - 1)
					var tmp := _music_queue[0]
					_music_queue[0] = _music_queue[swap_i]
					_music_queue[swap_i] = tmp
			next_idx = _music_queue.pop_front()
		MusicMode.SELECT:
			next_idx = 0 if _current_track_idx < 0 else _current_track_idx
		_:
			next_idx = 0 if _current_track_idx < 0 else (_current_track_idx + 1) % _music_streams.size()

	play_track(next_idx)


func _apply_all_buses() -> void:
	for ch_id in CHANNEL_ORDER:
		_apply_channel_bus(ch_id)


func _apply_channel_bus(channel_id: String) -> void:
	var bus_name: String = CHANNELS[channel_id]["bus"]
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var vol := get_channel_volume(channel_id)
	var muted := is_channel_muted(channel_id)
	var db := linear_to_db(maxf(vol, 0.0001))
	AudioServer.set_bus_volume_db(idx, db)
	AudioServer.set_bus_mute(idx, muted or vol <= 0.001)


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	for ch_id in CHANNEL_ORDER:
		cfg.set_value("audio", ch_id + "_volume", get_channel_volume(ch_id))
		cfg.set_value("audio", ch_id + "_muted", is_channel_muted(ch_id))
		cfg.set_value("audio", ch_id + "_prev_volume", float(_channel_state[ch_id].get("prev_volume", get_channel_volume(ch_id))))
	cfg.set_value("audio", "music_mode", int(music_mode))
	cfg.save(SETTINGS_PATH)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for ch_id in CHANNEL_ORDER:
		var def_vol := float(CHANNELS[ch_id]["default_vol"])
		_channel_state[ch_id]["volume"] = clampf(float(cfg.get_value("audio", ch_id + "_volume", def_vol)), 0.0, 1.0)
		_channel_state[ch_id]["muted"] = bool(cfg.get_value("audio", ch_id + "_muted", false))
		_channel_state[ch_id]["prev_volume"] = clampf(float(cfg.get_value("audio", ch_id + "_prev_volume", _channel_state[ch_id]["volume"])), 0.0, 1.0)
	var saved_mode := int(cfg.get_value("audio", "music_mode", int(MusicMode.ORDER)))
	music_mode = clampi(saved_mode, 0, 2) as MusicMode
