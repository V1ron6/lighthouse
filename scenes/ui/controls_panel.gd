extends ColorRect
## The controls screen: every remappable action with two key slots (Key A and Key B), grouped by
## what you are doing, plus the fixed controls. Click a key cap, then press the new key
## (Esc cancels, Backspace clears Key B). Opens from the title, the pause menu and settings.

signal closed

const Keybinds := preload("res://scripts/keybinds.gd")
const GOLD := Color(1.0, 0.8, 0.3)
const CAP := Color(0.17, 0.18, 0.2)

const GROUPS := [
	["MOVEMENT", ["forward", "back", "left", "right", "sprint", "crouch", "use"]],
	["COMBAT", ["fire", "swap_weapon"]],
	["VEHICLES", ["throttle_up", "throttle_down", "brake", "assist", "land", "launch"]],
	["INTERFACE", ["map", "view", "dispatch", "pause"]],
]
## Controls that can't be changed: [action, key text].
const FIXED := [
	["Look", "Mouse  /  gamepad right stick"],
	["Fire (also)", "Left click  /  gamepad right trigger"],
	["Zoom in", "Right mouse  /  gamepad left trigger"],
	["Move, drive, fly (gamepad)", "Left stick"],
	["Aircraft throttle (gamepad)", "Right stick up / down"],
	["Pick weapon slot", "1 - 4"],
	["Nose down / up (aircraft)", "Up / Down arrows"],
	["Release the mouse", "Esc"],
	["Fullscreen", "F11"],
	["Screenshot", "F12"],
	["Photo mode (free camera, no interface)", "F10"],
	["Error log (screenshot it to report a bug)", "F9"],
]

var _waiting_action := ""
var _waiting_slot := 0
var _caps := {}  # "action:slot" -> Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# While this screen is open the pad's buttons are for binding, not for playing.
	Gamepad.suspended = true
	tree_exiting.connect(func(): Gamepad.suspended = false)
	color = Color(0.0, 0.01, 0.02, 0.72)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(840, 560)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.06, 0.97)
	style.border_color = Color(1, 1, 1, 0.25)
	style.set_border_width_all(2)
	style.set_content_margin_all(18)
	frame.add_theme_stylebox_override("panel", style)
	centre.add_child(frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	frame.add_child(box)

	# Header: title on the left, the two column names on the right.
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := Label.new()
	title.text = "CONTROLS"
	title.add_theme_font_size_override("font_size", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	for name_text in ["KEY A", "KEY B", "GAMEPAD"]:
		var column := Label.new()
		column.text = name_text
		column.custom_minimum_size = Vector2(110, 0)
		column.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_theme_font_size_override("font_size", 16)
		column.modulate = Color(1, 1, 1, 0.8)
		head.add_child(column)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.3)
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for group in GROUPS:
		_heading(list, str(group[0]))
		for id in group[1]:
			_row(list, str(id))
	_heading(list, "FIXED")
	for entry in FIXED:
		var row := HBoxContainer.new()
		var what := Label.new()
		what.text = str(entry[0])
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(what)
		var fixed_key := Label.new()
		fixed_key.text = str(entry[1])
		fixed_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		fixed_key.modulate = Color(1, 1, 1, 0.65)
		row.add_child(fixed_key)
		list.add_child(row)

	# Footer.
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	box.add_child(foot)
	var reset := Button.new()
	reset.text = "Reset to defaults"
	reset.pressed.connect(func():
		Keybinds.reset()
		_waiting_action = ""
		_refresh())
	foot.add_child(reset)
	var hint := Label.new()
	hint.text = "Click a key, press the new one (a pad button for GAMEPAD).  Esc cancels."
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.modulate = Color(1, 1, 1, 0.55)
	hint.add_theme_font_size_override("font_size", 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(hint)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(110, 0)
	back.pressed.connect(_close)
	foot.add_child(back)
	_refresh()


func _heading(list: VBoxContainer, text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	list.add_child(gap)
	var head := Label.new()
	head.text = text
	head.add_theme_font_size_override("font_size", 18)
	list.add_child(head)


func _row(list: VBoxContainer, id: String) -> void:
	var row := HBoxContainer.new()
	var what := Label.new()
	what.text = Keybinds.describe(id)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(what)
	for slot in 3:
		if slot == 2 and not Keybinds.has_pad(id):
			var stick := Label.new()
			stick.text = "Left stick"
			stick.custom_minimum_size = Vector2(110, 0)
			stick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stick.modulate = Color(1, 1, 1, 0.5)
			row.add_child(stick)
			continue
		var cap := Button.new()
		cap.custom_minimum_size = Vector2(110, 30)
		cap.add_theme_font_size_override("font_size", 15)
		cap.pressed.connect(_start_wait.bind(id, slot))
		row.add_child(cap)
		_caps["%s:%d" % [id, slot]] = cap
	list.add_child(row)


func _cap_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style


func _refresh() -> void:
	for key_name in _caps:
		var parts: PackedStringArray = str(key_name).split(":")
		var id := parts[0]
		var slot := int(parts[1])
		var cap: Button = _caps[key_name]
		var waiting := _waiting_action == id and _waiting_slot == slot
		if waiting:
			cap.text = "press a button..." if slot == 2 else "press a key..."
		elif slot == 2:
			cap.text = Keybinds.pad_label(id)
		else:
			cap.text = Keybinds.label(id) if slot == 0 else Keybinds.label_alt(id)
		var fill := GOLD if waiting else CAP
		var text_colour := Color(0.1, 0.07, 0.0) if waiting else Color(0.95, 0.95, 0.95)
		cap.add_theme_stylebox_override("normal", _cap_style(fill, Color(1, 1, 1, 0.18)))
		cap.add_theme_stylebox_override("hover", _cap_style(fill.lightened(0.15), GOLD))
		cap.add_theme_stylebox_override("pressed", _cap_style(GOLD, GOLD))
		cap.add_theme_stylebox_override("focus", _cap_style(fill, Color(1, 1, 1, 0.18)))
		for colour_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			cap.add_theme_color_override(colour_name, text_colour)


func _start_wait(id: String, slot: int) -> void:
	_waiting_action = id
	_waiting_slot = slot
	_refresh()


func _input(event: InputEvent) -> void:
	var pad_press := event as InputEventJoypadButton
	if pad_press != null and pad_press.pressed and _waiting_action != "" and _waiting_slot == 2:
		get_viewport().set_input_as_handled()
		Keybinds.set_pad(_waiting_action, pad_press.button_index)
		_waiting_action = ""
		_refresh()
		return
	var pressed_key := event as InputEventKey
	if pressed_key == null or not pressed_key.pressed or pressed_key.echo:
		return
	if _waiting_action != "":
		get_viewport().set_input_as_handled()
		if pressed_key.keycode == KEY_ESCAPE:
			pass
		elif _waiting_slot == 2:
			return
		elif pressed_key.keycode == KEY_BACKSPACE and _waiting_slot == 1:
			Keybinds.set_key(_waiting_action, 0, 1)
		else:
			Keybinds.set_key(_waiting_action, int(pressed_key.keycode), _waiting_slot)
		_waiting_action = ""
		_refresh()
	elif pressed_key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()
	queue_free()
