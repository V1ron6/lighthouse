extends Node
## Radio voice and subtitles (autoload: RadioVoice). Speaks each radio message with the
## system text-to-speech voice (where one exists) and always sends a subtitle to the HUD.
## Messages queue so none talk over each other.

signal subtitle(text: String, seconds: float)
signal subtitle_cleared

var _queue: Array = []
var _busy := false
var _voice_id := ""

const VOICE_PATH := "user://voice.cfg"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	var saved := ""
	if config.load(VOICE_PATH) == OK:
		saved = str(config.get_value("voice", "id", ""))
	var all_voices: Array = DisplayServer.tts_get_voices()
	for voice in all_voices:
		if str(voice["id"]) == saved:
			_voice_id = saved
	if _voice_id == "":
		var english := DisplayServer.tts_get_voices_for_language("en")
		if not english.is_empty():
			_voice_id = str(english[0])
		elif not all_voices.is_empty():
			_voice_id = str(all_voices[0]["id"])
	EventBus.radio_spoken.connect(_on_radio_spoken)


## Every speech voice the system offers (dictionaries with name, id, language).
func voices() -> Array:
	return DisplayServer.tts_get_voices()


func voice_id() -> String:
	return _voice_id


func set_voice(id: String) -> void:
	_voice_id = id
	var config := ConfigFile.new()
	config.set_value("voice", "id", id)
	config.save(VOICE_PATH)


## Reads story text aloud right away, cutting off whatever was being said. No subtitle: the
## story screen already shows the text.
func narrate(text: String) -> void:
	_queue.clear()
	_busy = false
	var volume := int(AudioMix.volumes["Voice"] * 100.0)
	if has_voice() and volume > 0:
		DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, _voice_id, volume, 0.9, 1.0)


func has_voice() -> bool:
	return _voice_id != ""


func stop() -> void:
	_queue.clear()
	if has_voice():
		DisplayServer.tts_stop()
	_busy = false
	subtitle_cleared.emit()


func say(title: String, text: String) -> void:
	_queue.append([title, text])
	if not _busy:
		_next()


func _on_radio_spoken(title: String, text: String) -> void:
	say(title, text)


func _next() -> void:
	if _queue.is_empty():
		_busy = false
		subtitle_cleared.emit()
		return
	_busy = true
	var entry: Array = _queue.pop_front()
	var text: String = entry[1]
	# Reading time: about 15 characters a second, plus a pause.
	var seconds := clampf(float(text.length()) / 15.0 + 1.2, 3.0, 20.0)
	if AudioMix.subtitles:
		subtitle.emit("%s\n%s" % [entry[0], text], seconds)
	var volume := int(AudioMix.volumes["Voice"] * 100.0)
	if has_voice() and volume > 0:
		DisplayServer.tts_speak(text, _voice_id, volume, 0.85, 0.95)
	else:
		# No speech voice on this PC: at least make the radio crackle so a message is noticed.
		Sfx.play("radio", -2.0)
	await get_tree().create_timer(seconds).timeout
	_next()
