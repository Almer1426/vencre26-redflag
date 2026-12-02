extends Node
## Persists the best score and the mute preference (web: localStorage redflag_best/_muted).

const PATH := "user://redflag.cfg"
const SECTION := "game"

var best: int:
	get:
		return _config.get_value(SECTION, "best", 0)
	set(value):
		_config.set_value(SECTION, "best", value)
		_save()

var muted: bool:
	get:
		return _config.get_value(SECTION, "muted", false)
	set(value):
		_config.set_value(SECTION, "muted", value)
		_save()

var _config := ConfigFile.new()


func _init() -> void:
	var err := _config.load(PATH)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		# Like the web build, a broken save must never block play: start fresh.
		push_warning("Could not read %s (error %d); starting with defaults." % [PATH, err])
		_config = ConfigFile.new()


func _save() -> void:
	var err := _config.save(PATH)
	if err != OK:
		push_warning("Could not write %s (error %d)." % [PATH, err])
