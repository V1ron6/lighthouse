extends CanvasLayer
## Save slots (Stage 99b). Ten slots: slot 1 is the autosave (the game writes it by itself and you
## can only load it); slots 2 to 10 are yours to save into and load from.
## `can_save` is false on the title screen, where there is no running game to save.
## Emits `loaded` after a successful load; the caller then moves to the right scene.

signal loaded

const ACCENT := Color(0.3, 0.88, 1.0)

var can_save := true

var _rows: VBoxContainer
var _note: Label
var _confirm_slot := -1


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.06, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(centre)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780.0, minf(640.0, get_viewport().get_visible_rect().size.y * 0.9))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	scroll.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "SAVE SLOTS" if can_save else "LOAD GAME"
	title.add_theme_font_size_override("font_size", 28)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "Close  [Esc]"
	close.custom_minimum_size = Vector2(150, 44)
	close.pressed.connect(_close)
	head.add_child(close)
	_note = Label.new()
	_note.modulate = Color(0.55, 0.9, 1.0)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.text = "Slot 1 is the autosave. Slots 2 to 10 are yours." if can_save else "Pick a save to continue from. Slot 1 is the autosave."
	box.add_child(_note)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	box.add_child(_rows)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	queue_free()


func _refresh() -> void:
	for child in _rows.get_children():
		child.queue_free()
	for slot in range(1, GameManager.SLOT_COUNT + 1):
		_rows.add_child(_row(slot))


func _describe(info: Dictionary) -> String:
	if info.is_empty():
		return "Empty"
	var parts: Array[String] = []
	if str(info.get("rank", "")) != "":
		parts.append(str(info["rank"]))
	parts.append("%d pts" % int(info.get("points", 0)))
	parts.append("%d qubits" % int(info.get("qubits", 0)))
	if info.has("day"):
		parts.append("day %d" % (int(info["day"]) + 1))
	if info.has("missions"):
		parts.append("%d missions" % int(info["missions"]))
	if info.has("colonies"):
		parts.append("%d colonies" % int(info["colonies"]))
	var line := "  |  ".join(parts)
	if str(info.get("time", "")) != "":
		line += "\n" + str(info["time"])
	return line


func _row(slot: int) -> Control:
	var info := GameManager.slot_info(slot)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := Label.new()
	label.text = ("AUTO SAVE   " if slot == 1 else "SLOT %d   " % slot) + _describe(info)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(0, 58)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if info.is_empty():
		label.modulate = Color(1, 1, 1, 0.5)
	row.add_child(label)
	if can_save and slot > 1:
		var save := Button.new()
		save.custom_minimum_size = Vector2(110, 44)
		save.text = "Overwrite?" if _confirm_slot == slot else "Save"
		save.pressed.connect(_on_save.bind(slot, not info.is_empty()))
		row.add_child(save)
	var load_button := Button.new()
	load_button.text = "Load"
	load_button.custom_minimum_size = Vector2(110, 44)
	load_button.disabled = info.is_empty()
	load_button.pressed.connect(_on_load.bind(slot))
	row.add_child(load_button)
	return row


func _on_save(slot: int, occupied: bool) -> void:
	if occupied and _confirm_slot != slot:
		_confirm_slot = slot
		_note.text = "Slot %d already has a save. Press Overwrite? to replace it." % slot
		_refresh()
		return
	_confirm_slot = -1
	if GameManager.save_to_slot(slot):
		_note.text = "Saved to slot %d." % slot
	else:
		_note.text = "Could not save to slot %d." % slot
	_refresh()


func _on_load(slot: int) -> void:
	if GameManager.load_game(slot):
		loaded.emit()
		queue_free()
	else:
		_note.text = "That save could not be read."
