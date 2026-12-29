extends ColorRect
## Settings, laid out like a console settings screen: a back arrow and title on top, a column of
## tabs on the left (Graphics, Audio, Controls, Gameplay, Interface) and the options for the
## chosen tab on the right, grouped under small headings. Changes apply at once and are saved
## when the screen closes (Esc or the back arrow).

signal closed

const ControlsPanel := preload("res://scenes/ui/controls_panel.gd")
const AircraftScript := preload("res://scenes/vehicles/aircraft.gd")

const TABS: Array[String] = ["Graphics", "Audio", "Controls", "Gameplay", "Interface"]
const LINE := Color(0.3, 0.88, 1.0, 0.45)

var _content: VBoxContainer
var _tab := "Graphics"
var _tab_buttons := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.01, 0.03, 0.06, 0.95)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var back := Button.new()
	back.text = "<   SETTINGS"
	back.flat = true
	back.position = Vector2(48, 34)
	back.add_theme_font_size_override("font_size", 28)
	back.pressed.connect(_close)
	add_child(back)
	var brand := Label.new()
	brand.text = "LIGHTHOUSE"
	brand.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	brand.offset_left = -120.0
	brand.offset_right = 120.0
	brand.offset_top = 38.0
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_font_size_override("font_size", 26)
	brand.modulate = Color(1, 1, 1, 0.7)
	add_child(brand)

	var tabs := VBoxContainer.new()
	tabs.position = Vector2(56, 150)
	tabs.custom_minimum_size = Vector2(250, 0)
	tabs.add_theme_constant_override("separation", 10)
	add_child(tabs)
	var group := ButtonGroup.new()
	for tab in TABS:
		var button := Button.new()
		button.text = tab
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(250, 54)
		button.add_theme_font_size_override("font_size", 22)
		button.add_theme_stylebox_override("normal", _box(Color(0.03, 0.09, 0.15, 0.7), Color(0.3, 0.88, 1.0, 0.3), 1))
		button.add_theme_stylebox_override("hover", _box(Color(0.06, 0.18, 0.28, 0.9), Color(0.3, 0.88, 1.0, 0.8), 1))
		button.add_theme_stylebox_override("pressed", _box(Color(0.1, 0.28, 0.4, 0.95), Color(0.3, 0.88, 1.0, 1.0), 2))
		button.add_theme_stylebox_override("hover_pressed", _box(Color(0.1, 0.28, 0.4, 0.95), Color(0.3, 0.88, 1.0, 1.0), 2))
		button.button_pressed = (tab == _tab)
		button.pressed.connect(_show_tab.bind(tab))
		tabs.add_child(button)
		_tab_buttons[tab] = button

	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 350.0
	frame.offset_top = 120.0
	frame.offset_right = -60.0
	frame.offset_bottom = -84.0
	frame.add_theme_stylebox_override("panel", _box(Color(0.02, 0.06, 0.1, 0.75), Color(0.3, 0.88, 1.0, 0.25), 1, 3))
	add_child(frame)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 8)
	scroll.add_child(_content)

	var hints := HBoxContainer.new()
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hints.offset_left = 56.0
	hints.offset_top = -62.0
	hints.offset_bottom = -20.0
	hints.add_theme_constant_override("separation", 36)
	add_child(hints)
	for hint in ["Click   SELECT", "Esc   BACK", "Scroll   MOVE"]:
		var label := Label.new()
		label.text = str(hint).to_upper()
		label.modulate = Color(1, 1, 1, 0.65)
		hints.add_child(label)
	_show_tab(_tab)


func _input(event: InputEvent) -> void:
	var pressed_key := event as InputEventKey
	if pressed_key != null and pressed_key.pressed and not pressed_key.echo and pressed_key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()


func _box(fill: Color, border: Color, width: int, radius: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style


func _show_tab(tab: String) -> void:
	_tab = tab
	for child in _content.get_children():
		child.queue_free()
	match tab:
		"Graphics":
			_heading("DISPLAY")
			_option("Display mode", Quality.WINDOW_MODES, Quality.window_mode, func(v): Quality.set_window_mode(v))
			var res_names: Array[String] = []
			for r in Quality.RESOLUTIONS:
				res_names.append("%dx%d" % [r.x, r.y])
			_option("Resolution", res_names, "%dx%d" % [Quality.resolution.x, Quality.resolution.y], _pick_resolution)
			_toggle("V-Sync", Quality.vsync, func(on): Quality.set_vsync(on))
			_heading("QUALITY PRESETS")
			_stepper("Overall quality", Quality.ORDER, Quality.preset, func(v): Quality.set_preset(v))
			_toggle("Fog", Quality.fog, func(on): Quality.set_fog(on))
			_toggle("Glow (bloom on lights)", Quality.glow, func(on): Quality.set_glow(on))
			_toggle("Shadows (slow)", Quality.shadows, func(on): Quality.set_shadows(on))
			_toggle("Ground cover (grass, pebbles)", Quality.ground_cover, func(on): Quality.set_ground_cover(on))
			_toggle("Auto quality (lower graphics if the game lags)", Quality.auto_quality, func(on): Quality.set_auto_quality(on))
		"Audio":
			_heading("VOLUME")
			for bus in AudioMix.BUSES:
				var names := {"Music": "Music", "Sfx": "Effects", "Voice": "Radio voice"}
				_slider(str(names[bus]), 0.0, 1.0, 0.05, float(AudioMix.volumes[bus]), func(v): AudioMix.set_volume(bus, v), true)
			_heading("RADIO")
			var voices := RadioVoice.voices()
			var voice_names: Array[String] = []
			var current := ""
			for voice in voices:
				var shown := "%s (%s)" % [str(voice["name"]), str(voice["language"])]
				voice_names.append(shown)
				if str(voice["id"]) == RadioVoice.voice_id():
					current = shown
			if voice_names.is_empty():
				voice_names.append("None found (subtitles only)")
				current = voice_names[0]
			_option("Speech voice", voice_names, current, func(v):
				for voice in voices:
					if "%s (%s)" % [str(voice["name"]), str(voice["language"])] == str(v):
						RadioVoice.set_voice(str(voice["id"])))
			_action("Test radio", "Play", func(): RadioVoice.say("Command: radio check", "Command to lighthouse. Radio check. If you can hear this, the voice channel is open."))
			_action("Test shot", "Play", func(): Sfx.play("rifle"))
		"Controls":
			_heading("MOUSE")
			_slider("Mouse speed", 0.3, 3.0, 0.1, Quality.mouse_sens, func(v): Quality.set_mouse_sens(v), false)
			_heading("KEYS")
			_action("Key bindings", "Open", func(): add_child(ControlsPanel.new()))
		"Gameplay":
			_heading("FLYING AND DRIVING")
			_toggle("Flight assist", bool(AircraftScript.settings["assist"]), func(on): AircraftScript.settings["assist"] = on)
			_toggle("Auto-land", bool(AircraftScript.settings["land"]), func(on): AircraftScript.settings["land"] = on)
			_toggle("Launch assist", bool(AircraftScript.settings["launch"]), func(on): AircraftScript.settings["launch"] = on)
			_heading("SOLDIERS")
			_toggle("Leader sends soldiers to raided colonies on his own", GameManager.auto_dispatch, func(on): GameManager.auto_dispatch = on)
		"Interface":
			_heading("HUD")
			_toggle("Subtitles", AudioMix.subtitles, func(on): AudioMix.set_subtitles(on))
			_toggle("Show FPS counter", Quality.show_fps, func(on): Quality.set_show_fps(on))
			_slider("Interface size", 0.8, 1.5, 0.05, Quality.ui_scale, func(v): Quality.set_ui_scale(v), false)


func _heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.modulate = Color(1, 1, 1, 0.75)
	_content.add_child(label)
	var rule := ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size = Vector2(0, 1)
	_content.add_child(rule)


## One option line: the name on the left, its control on the right.
func _line(label_text: String, control: Control) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color(0.03, 0.09, 0.15, 0.6), Color(0.3, 0.88, 1.0, 0.3), 1))
	var row := HBoxContainer.new()
	panel.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 20)
	row.add_child(label)
	row.add_child(control)
	_content.add_child(panel)


func _option(label_text: String, options: Array[String], current: String, on_pick: Callable) -> void:
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(260, 36)
	picker.clip_text = true
	for i in options.size():
		picker.add_item(options[i])
		if options[i] == current:
			picker.select(i)
	picker.item_selected.connect(func(index: int): on_pick.call(options[index]))
	_line(label_text, picker)


## "<  value  >" that steps through a short list.
func _stepper(label_text: String, options: Array[String], current: String, on_pick: Callable) -> void:
	var state := [maxi(options.find(current), 0)]  # an array so the buttons' lambdas can change it
	var box := HBoxContainer.new()
	var left := Button.new()
	left.text = "<"
	left.flat = true
	var value := Label.new()
	value.text = options[int(state[0])]
	value.custom_minimum_size = Vector2(120, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var right := Button.new()
	right.text = ">"
	right.flat = true
	var step := func(delta: int):
		state[0] = posmod(int(state[0]) + delta, options.size())
		value.text = options[int(state[0])]
		on_pick.call(options[int(state[0])])
	left.pressed.connect(func(): step.call(-1))
	right.pressed.connect(func(): step.call(1))
	box.add_child(left)
	box.add_child(value)
	box.add_child(right)
	_line(label_text, box)


func _toggle(label_text: String, current: bool, on_change: Callable) -> void:
	var options: Array[String] = ["Off", "On"]
	_stepper(label_text, options, "On" if current else "Off", func(v): on_change.call(v == "On"))


func _slider(label_text: String, low: float, high: float, step_size: float, current: float, on_change: Callable, as_percent: bool) -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var shown := Label.new()
	shown.custom_minimum_size = Vector2(70, 0)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step_size
	slider.value = current
	slider.custom_minimum_size = Vector2(220, 24)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var update := func(v: float):
		shown.text = ("%d%%" % int(round(v / high * 100.0))) if as_percent else ("%.1fx" % v)
	update.call(current)
	slider.value_changed.connect(func(v: float):
		update.call(v)
		on_change.call(v))
	box.add_child(shown)
	box.add_child(slider)
	_line(label_text, box)


func _action(label_text: String, button_text: String, on_press: Callable) -> void:
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(160, 36)
	button.pressed.connect(func(): on_press.call())
	_line(label_text, button)


func _pick_resolution(text: Variant) -> void:
	var parts := str(text).split("x")
	if parts.size() == 2:
		Quality.set_resolution(Vector2i(int(parts[0]), int(parts[1])))


func _close() -> void:
	AudioMix.save()
	closed.emit()
	queue_free()
