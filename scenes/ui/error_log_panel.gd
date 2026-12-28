extends CanvasLayer
## In-game error log (Stage 105, F9). Shows the errors and warnings from the engine's log file
## so you can screenshot them without opening the Godot editor. "Open folder" shows the log
## file itself. Godot 4.3 has no script hook for errors, so this reads the log file.

const LOG_PATH := "user://logs/godot.log"
const MAX_LINES := 60
const MAX_BYTES := 400000


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	dim.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "ERROR LOG   (newest last)"
	title.add_theme_font_size_override("font_size", 26)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var folder := Button.new()
	folder.text = "Open folder"
	folder.pressed.connect(func(): OS.shell_open(ProjectSettings.globalize_path("user://logs")))
	head.add_child(folder)
	var copy := Button.new()
	copy.text = "Copy"
	head.add_child(copy)
	var close := Button.new()
	close.text = "Close  [F9 / Esc]"
	close.pressed.connect(queue_free)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var text := RichTextLabel.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.fit_content = true
	text.bbcode_enabled = false
	text.add_theme_font_size_override("normal_font_size", 16)
	scroll.add_child(text)
	var lines := _read_errors()
	var body := "\n".join(lines) if not lines.is_empty() else "No errors or warnings in this session's log."
	text.text = body
	copy.pressed.connect(func(): DisplayServer.clipboard_set(body))
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


## The last MAX_LINES lines that look like errors or warnings, with the line after each
## "ERROR"/"SCRIPT ERROR" (Godot puts the location on the next line).
func _read_errors() -> Array[String]:
	var out: Array[String] = []
	if not FileAccess.file_exists(LOG_PATH):
		out.append("Log file not found: " + ProjectSettings.globalize_path(LOG_PATH))
		out.append("Turn on Project Settings > Debug > File Logging, or run the game from a build that writes logs.")
		return out
	var file := FileAccess.open(LOG_PATH, FileAccess.READ)
	if file == null:
		out.append("Could not open the log file (error %d)." % FileAccess.get_open_error())
		return out
	var length := file.get_length()
	if length > MAX_BYTES:
		file.seek(length - MAX_BYTES)
	var text := file.get_as_text()
	var all := text.split("\n")
	for i in range(all.size()):
		var line := all[i]
		if line.begins_with("ERROR") or line.begins_with("SCRIPT ERROR") or line.begins_with("WARNING") or line.begins_with("USER ERROR") or line.begins_with("USER WARNING"):
			out.append(line)
			if i + 1 < all.size() and all[i + 1].begins_with("   at:"):
				out.append(all[i + 1])
	while out.size() > MAX_LINES:
		out.remove_at(0)
	return out


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
