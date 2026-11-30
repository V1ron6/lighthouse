extends Node
## Audio buses and volume settings (autoload: AudioMix). Creates the Music, Sfx and Voice
## buses at start-up, applies saved volumes and saves changes to user://audio.cfg.

const PATH := "user://audio.cfg"
const BUSES := ["Music", "Sfx", "Voice"]

var volumes := {"Music": 0.7, "Sfx": 0.9, "Voice": 0.9}
var subtitles := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var index := AudioServer.get_bus_count() - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, "Master")
	_load()
	for bus in BUSES:
		_apply(bus)


func set_volume(bus: String, value: float) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	_apply(bus)


func set_subtitles(on: bool) -> void:
	subtitles = on


func save() -> void:
	var config := ConfigFile.new()
	for bus in BUSES:
		config.set_value("volume", bus, volumes[bus])
	config.set_value("voice", "subtitles", subtitles)
	config.save(PATH)


func _apply(bus: String) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		return
	var v: float = volumes[bus]
	AudioServer.set_bus_mute(index, v <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(v, 0.001)))


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	for bus in BUSES:
		volumes[bus] = clampf(float(config.get_value("volume", bus, volumes[bus])), 0.0, 1.0)
	subtitles = bool(config.get_value("voice", "subtitles", true))
