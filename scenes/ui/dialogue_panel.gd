extends Control
## Conversation overlay: the speaker's line on top, your choices as buttons underneath.
## Number keys 1-9 pick an option. Emits `closed` when the talk ends.

signal closed
## Emitted for an option effect such as "action:trade" (the scene decides what it means).
signal action(action_name: String)

const DialogueData := preload("res://data/dialogue_data.gd")
const Engine_ := preload("res://scripts/dialogue_engine.gd")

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
	# Dim the scene and frame the talk with two thin lines, top and bottom.
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.01, 0.02, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var bars := ColorRect.new()
	bars.color = Color(0, 0, 0, 0.55)
	bars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bars)
	_line(60.0, true)
	_line(60.0, false)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 64.0
	column.offset_right = -64.0
	column.offset_top = 84.0
	column.offset_bottom = -84.0
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 40)
	_name_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	column.add_child(_name_label)
	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_font_size_override("font_size", 21)
	_text_label.custom_minimum_size = Vector2(760, 0)
	_text_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_text_label.add_theme_color_override("font_color", Color(0.92, 0.95, 0.97))
	column.add_child(_text_label)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 6)
	_options_box.custom_minimum_size = Vector2(560, 0)
	_options_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_options_box)

	var back := Label.new()
	back.text = "[Esc]  LEAVE"
	back.add_theme_font_size_override("font_size", 15)
	back.modulate = Color(1, 1, 1, 0.75)
	back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	back.offset_left = 64.0
	back.offset_top = -44.0
	back.offset_bottom = -14.0
	add_child(back)
	var me := Label.new()
	me.text = GameManager.display_name()
	me.add_theme_font_size_override("font_size", 17)
	me.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	me.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	me.offset_left = -340.0
	me.offset_right = -64.0
	me.offset_top = -44.0
	me.offset_bottom = -14.0
	add_child(me)

	var role := str(_data.get("role", ""))
	_name_label.text = str(_data.get("name", "?")).to_upper() + (("   " + role) if role != "" else "")
	_show(Engine_.start_node(person_id))


func _line(from_edge: float, top: bool) -> void:
	var line := ColorRect.new()
	line.color = Color(0.3, 0.88, 1.0, 0.55)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if top:
		line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		line.offset_top = from_edge
		line.offset_bottom = from_edge + 1.0
	else:
		line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		line.offset_top = -from_edge - 1.0
		line.offset_bottom = -from_edge
	add_child(line)


func _bar_style(fill: Color, stripe: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stripe
	style.border_width_left = 8
	style.content_margin_left = 22.0
	style.content_margin_right = 44.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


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
		button.custom_minimum_size = Vector2(0, 44)
		button.add_theme_font_size_override("font_size", 19)
		var lime := Color(0.3, 0.88, 1.0)
		button.add_theme_stylebox_override("normal", _bar_style(Color(0.03, 0.09, 0.15, 0.9), lime))
		button.add_theme_stylebox_override("hover", _bar_style(lime, lime))
		button.add_theme_stylebox_override("pressed", _bar_style(Color(0.55, 0.95, 1.0), lime))
		button.add_theme_stylebox_override("focus", _bar_style(Color(0.03, 0.09, 0.15, 0.9), lime))
		button.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
		button.add_theme_color_override("font_hover_color", Color(0.02, 0.06, 0.1))
		button.add_theme_color_override("font_pressed_color", Color(0.02, 0.06, 0.1))
		button.add_theme_color_override("font_focus_color", Color(0.9, 0.96, 1.0))
		var plus := Label.new()
		plus.text = "+"
		plus.add_theme_font_size_override("font_size", 22)
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plus.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		plus.offset_left = -34.0
		plus.offset_right = -10.0
		plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button.add_child(plus)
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
