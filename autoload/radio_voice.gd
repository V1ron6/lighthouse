extends Node
## Radio voice and subtitles (autoload: RadioVoice). Speaks each radio message with the
## system text-to-speech voice (where one exists) and always sends a subtitle to the HUD.
## Messages queue so none talk over each other.

signal subtitle(text: String, seconds: float)
signal subtitle_cleared

var _queue: Array = []
var _busy := false
var _voice_id := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var voices := DisplayServer.tts_get_voices_for_language("en")
	if voices.is_empty():
		voices = DisplayServer.tts_get_voices()
	if not voices.is_empty():
		_voice_id = voices[0]
	EventBus.radio_spoken.connect(_on_radio_spoken)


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
	await get_tree().create_timer(seconds).timeout
	_next()
