extends Node
## Audio of the web build: one-shot SFX with volume/pitch, looping channels ("music",
## "amb") that cross-fade, and a persistent mute.

const AUDIO_DIR := "res://assets/audio/"
const VOICES := 16
const LOOP_FADE_IN := 0.25
const LOOP_FADE_OUT := 0.2
const MUTE_FADE := 0.09
const SILENT_DB := -80.0

var muted := false

var _streams := {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
## channel -> {"name": String, "player": AudioStreamPlayer, "tween": Tween}
var _loops := {}
var _master_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound_name in AssetIndex.SOUNDS:
		_streams[sound_name] = load(AUDIO_DIR + AssetIndex.SOUNDS[sound_name])
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	muted = SaveData.muted
	_set_master(0.0 if muted else 1.0)


func sfx(sound_name: String, volume: float = 1.0, rate: float = 1.0) -> void:
	var stream: AudioStream = _streams.get(sound_name)
	if stream == null:
		push_warning("Unknown sound '%s'" % sound_name)
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	voice.stream = stream
	voice.volume_db = linear_to_db(volume)
	voice.pitch_scale = rate
	voice.play()


## Starts `sound_name` looping on `channel` (fading out what played there), or stops the
## channel when `sound_name` is empty. Asking for the loop that already plays is a no-op.
func loop(channel: String, sound_name: String, volume: float = 0.5) -> void:
	var current: Dictionary = _loops.get(channel, {})
	if not sound_name.is_empty() and current.get("name", "") == sound_name:
		return
	_stop_loop(channel)
	if sound_name.is_empty():
		return
	var stream: AudioStream = _streams.get(sound_name)
	if stream == null:
		push_warning("Unknown loop '%s'" % sound_name)
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = SILENT_DB
	add_child(player)
	player.play()
	var tween := create_tween()
	tween.tween_method(_set_player_gain.bind(player), 0.0, volume, LOOP_FADE_IN)
	_loops[channel] = {"name": sound_name, "player": player, "tween": tween}


func set_muted(value: bool) -> void:
	muted = value
	SaveData.muted = value
	if _master_tween:
		_master_tween.kill()
	_master_tween = create_tween()
	_master_tween.tween_method(_set_master, db_to_linear(AudioServer.get_bus_volume_db(0)),
			0.0 if value else 1.0, MUTE_FADE)


func _exit_tree() -> void:
	# Stop playback before the audio server shuts down, or the playing loop leaks at exit.
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()


func _notification(what: int) -> void:
	# The web build suspends audio while the tab is hidden; do the same in the background.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		var paused := what == NOTIFICATION_APPLICATION_PAUSED
		for child in get_children():
			if child is AudioStreamPlayer:
				child.stream_paused = paused


func _stop_loop(channel: String) -> void:
	var current: Dictionary = _loops.get(channel, {})
	_loops.erase(channel)
	if current.is_empty():
		return
	var player: AudioStreamPlayer = current.player
	current.tween.kill()
	var fade := create_tween()
	fade.tween_method(_set_player_gain.bind(player), db_to_linear(player.volume_db), 0.0, LOOP_FADE_OUT)
	fade.tween_callback(player.queue_free)


func _set_player_gain(gain: float, player: AudioStreamPlayer) -> void:
	player.volume_db = linear_to_db(gain) if gain > 0.0001 else SILENT_DB


func _set_master(gain: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(gain) if gain > 0.0001 else SILENT_DB)
