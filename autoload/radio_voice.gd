extends Node
## Radio voice and subtitles (autoload: RadioVoice).
## Radio lines: spoken with the best system voice available, a different voice/pitch per
## speaker, radio clicks either side, and the queue waits for the speech to really finish.
## Story narration: read sentence by sentence with natural pauses and reports its progress
## so the story screen can reveal the text in time with the voice.

signal subtitle(text: String, seconds: float)
signal subtitle_cleared
## Narration has started a sentence that ends at character `end` and should take ~`seconds`.
signal narration_progress(end: int, seconds: float)
signal narration_finished

const VOICE_PATH := "user://voice.cfg"
## Words that mark a better-sounding voice in the system list (higher score wins).
const GOOD_WORDS := ["natural", "neural", "online", "premium", "enhanced", "aria", "jenny", "guy", "ryan", "sonia",
	"libby", "davis", "samantha", "daniel", "serena", "oliver", "google uk", "google us", "mark", "zira", "david"]
const BAD_WORDS := ["espeak", "compact", "festival", "robot", "novelty", "whisper", "bad news", "bells", "cellos"]

var _queue: Array = []
var _busy := false
var _voice_id := ""
var _voices_en: Array = []  # ranked system voice ids
var _gen := 0  # bumped to cancel whatever is being read
var _utt_done := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var config := ConfigFile.new()
	var saved := ""
	if config.load(VOICE_PATH) == OK:
		saved = str(config.get_value("voice", "id", ""))
	var all_voices: Array = DisplayServer.tts_get_voices()
	_rank_voices(all_voices)
	for voice in all_voices:
		if str(voice["id"]) == saved:
			_voice_id = saved
	if _voice_id == "":
		if not _voices_en.is_empty():
			_voice_id = str(_voices_en[0])
		elif not all_voices.is_empty():
			_voice_id = str(all_voices[0]["id"])
	if not all_voices.is_empty():
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _on_utterance_end)
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, _on_utterance_end)
	EventBus.radio_spoken.connect(_on_radio_spoken)


func _on_utterance_end(_id: int) -> void:
	_utt_done = true


func _rank_voices(all_voices: Array) -> void:
	var scored: Array = []
	for voice in all_voices:
		var lang := str(voice.get("language", "")).to_lower()
		if not lang.begins_with("en"):
			continue
		var label := str(voice.get("name", "")).to_lower()
		var score := 0
		for word in GOOD_WORDS:
			if label.contains(word):
				score += 2
		for word in BAD_WORDS:
			if label.contains(word):
				score -= 6
		scored.append([score, str(voice["id"])])
	scored.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	_voices_en = []
	for entry in scored:
		_voices_en.append(entry[1])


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


func has_voice() -> bool:
	return _voice_id != ""


func _volume() -> int:
	return int(AudioMix.volumes["Voice"] * 100.0)


func _can_speak() -> bool:
	return has_voice() and _volume() > 0


## Makes text sound right to a speech engine: spelled-out units, no shouting caps, pauses at dashes.
func _prep(text: String) -> String:
	var out := text.replace("—", ", ").replace(" - ", ", ").replace("&", " and ").replace("%", " percent")
	out = out.replace("...", ", ").replace("…", ", ").replace("(", ", ").replace(")", ", ")
	out = out.replace(" km", " kilometres").replace(" m ", " metres ").replace(" s ", " seconds ")
	var caps := RegEx.new()
	caps.compile("\\b([A-Z])([A-Z]{3,})\\b")  # RAID -> Raid (short acronyms stay spelled out)
	var result := ""
	var last := 0
	for m in caps.search_all(out):
		result += out.substr(last, m.get_start() - last) + m.get_string(1) + m.get_string(2).to_lower()
		last = m.get_end()
	return result + out.substr(last)


## Seconds a line of text should take at a given speech rate.
func _estimate(text: String, rate: float) -> float:
	return text.length() / (13.0 * maxf(rate, 0.4)) + 0.5


## Speaks one piece and returns when it is really over (or a safe timeout passes).
func _speak_wait(text: String, voice: String, pitch: float, rate: float, gen: int) -> void:
	var est := _estimate(text, rate)
	if not _can_speak():
		await get_tree().create_timer(est).timeout
		return
	_utt_done = false
	DisplayServer.tts_speak(text, voice, _volume(), pitch, rate, 1, false)
	var waited := 0.0
	while not _utt_done and waited < est * 2.5 + 3.0 and gen == _gen:
		await get_tree().process_frame
		waited += get_process_delta_time()


func _pause(seconds: float, gen: int) -> void:
	if gen == _gen:
		await get_tree().create_timer(seconds).timeout


## Story text: read aloud sentence by sentence (slow, warm, with pauses), cutting off anything
## being said. Emits narration_progress so the screen can reveal the text with the voice.
func narrate(text: String) -> void:
	stop()
	_gen += 1
	_run_narration(text, _gen)


func _run_narration(text: String, gen: int) -> void:
	var rx := RegEx.new()
	rx.compile("[^.!?\\n]+[.!?]*[\"”')]*")
	var voice := _voice_id
	for m in rx.search_all(text):
		if gen != _gen:
			return
		var piece := m.get_string().strip_edges()
		if piece.length() < 2:
			continue
		var spoken := _prep(piece)
		var rate := 0.94
		var est := _estimate(spoken, rate)
		narration_progress.emit(m.get_end(), est)
		await _speak_wait(spoken, voice, 0.92, rate, gen)
		if gen != _gen:
			return
		var next_char := text.substr(m.get_end(), 2)
		var gap := 0.9 if next_char.contains("\n") else 0.35
		if piece.ends_with(",") or piece.ends_with(":"):
			gap = 0.2
		await _pause(gap, gen)
	if gen == _gen:
		narration_progress.emit(text.length(), 0.0)
		narration_finished.emit()


func stop() -> void:
	_gen += 1
	_queue.clear()
	if has_voice():
		DisplayServer.tts_stop()
	_utt_done = true
	_busy = false
	subtitle_cleared.emit()


func say(title: String, text: String) -> void:
	_queue.append([title, text])
	if not _busy:
		_next()


func _on_radio_spoken(title: String, text: String) -> void:
	say(title, text)


## A stable voice and pitch for each speaker, so the tower sounds like several people.
func _profile(title: String) -> Dictionary:
	var h := absi(title.hash())
	var voice := _voice_id
	if _voices_en.size() > 1:
		var pool := mini(_voices_en.size(), 3)
		voice = str(_voices_en[h % pool])
	var pitch := 0.88 + float(h % 7) * 0.05
	if title.to_lower().begins_with("command"):
		pitch = 0.78
	return {"voice": voice, "pitch": pitch}


func _next() -> void:
	if _queue.is_empty():
		_busy = false
		subtitle_cleared.emit()
		return
	_busy = true
	var gen := _gen
	var entry: Array = _queue.pop_front()
	var title := str(entry[0])
	var text := str(entry[1])
	var rate := 1.08  # brisk, like a controller
	var spoken := _prep(text)
	var seconds := clampf(_estimate(spoken, rate) + 0.8, 3.0, 24.0)
	if AudioMix.subtitles:
		subtitle.emit("%s\n%s" % [title, text], seconds)
	Sfx.play("radio", -9.0)  # squelch open
	await get_tree().create_timer(0.35).timeout
	if gen != _gen:
		return
	var profile := _profile(title)
	await _speak_wait(spoken, str(profile["voice"]), float(profile["pitch"]), rate, gen)
	if gen != _gen:
		return
	Sfx.play("click", -10.0)  # squelch close
	await get_tree().create_timer(0.5).timeout
	if gen != _gen:
		return
	_next()
