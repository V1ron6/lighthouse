extends Control
## Conversation overlay: the speaker's line on top, your choices as buttons underneath.
## Number keys 1-9 pick an option. Emits `closed` when the talk ends.

signal closed
## Emitted for an option effect such as "action:trade" (the scene decides what it means).
signal action(action_name: String)

const DialogueData := preload("res://data/dialogue_data.gd")
const Engine_ := preload("res://scripts/dialogue_engine.gd")
const ACCENT := Color(0.3, 0.88, 1.0)

var person_id := ""
var _data: Dictionary = {}
var _name_label: Label
var _text_label: Label
var _options_box: VBoxContainer
var _current := ""
var _buttons: Array[Button] = []
var _option_defs: Array = []


static func create(id: String) -> Control:
	var panel = (load("res://scenes/ui/dialogue_panel.gd") as GDScript).new()
	panel.person_id = id
	return panel


func _ready() -> void:
	_data = DialogueData.get_person(person_id)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 60
	panel.offset_right = -60
	panel.offset_bottom = -24
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 26)
	_name_label.modulate = ACCENT
	box.add_child(_name_label)
	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_font_size_override("font_size", 24)
	_text_label.custom_minimum_size = Vector2(0, 90)
	box.add_child(_text_label)
	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 6)
	box.add_child(_options_box)
	_name_label.text = "%s   %s" % [_data.get("name", "?"), _data.get("role", "")]
	_show(Engine_.start_node(person_id))


func _show(node_id: String) -> void:
	var node: Dictionary = _data["nodes"].get(node_id, {})
	if node.is_empty():
		_end()
		return
	_current = node_id
	_text_label.text = Engine_.fill(str(node["text"]))
	_text_label.visible_ratio = 0.0
	create_tween().tween_property(_text_label, "visible_ratio", 1.0, minf(1.2, 0.012 * _text_label.text.length()))
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	_option_defs.clear()
	var number := 1
	for option in node["options"]:
		if not Engine_.check(str(option["if"]), person_id):
			continue
		var button := Button.new()
		button.text = "%d.  %s" % [number, option["t"]]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0, 52)
		button.add_theme_font_size_override("font_size", 22)
		var chosen: Dictionary = option
		button.pressed.connect(func(): _choose(chosen))
		_options_box.add_child(button)
		_buttons.append(button)
		_option_defs.append(option)
		number += 1


func _choose(option: Dictionary) -> void:
	Sfx.play("click")
	Engine_.apply(str(option["do"]), person_id)
	for part in str(option["do"]).split(",", false):
		if part.begins_with("action:"):
			action.emit(part.substr(7))
	var go := str(option["go"])
	if go == "":
		_end()
	else:
		_show(go)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var index := key.keycode - KEY_1
	if index >= 0 and index < _option_defs.size():
		_choose(_option_defs[index])
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_ESCAPE:
		_end()


func _end() -> void:
	GameManager.npc_flags["met_" + person_id] = true
	GameManager.save_game()
	closed.emit()
	queue_free()
