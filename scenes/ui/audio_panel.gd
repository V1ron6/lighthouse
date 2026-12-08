extends PanelContainer
## Settings: volume sliders for music, effects and radio voice, a subtitles switch, graphics
## quality (Low, Medium, High) and an FPS counter switch.
## Changes apply at once and are saved when the panel closes.

signal closed

const ControlsPanel := preload("res://scenes/ui/controls_panel.gd")


func _ready() -> void:
	custom_minimum_size = Vector2(420, 0)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 24)
	box.add_child(title)
	for bus in AudioMix.BUSES:
		box.add_child(_slider(bus, {"Music": "Music", "Sfx": "Effects", "Voice": "Radio voice"}[bus]))
	var subs := CheckButton.new()
	subs.text = "Subtitles"
	subs.button_pressed = AudioMix.subtitles
	subs.toggled.connect(func(on): AudioMix.set_subtitles(on))
	box.add_child(subs)
	var voice_row := HBoxContainer.new()
	voice_row.add_theme_constant_override("separation", 8)
	var voice_label := Label.new()
	voice_label.text = "Speech voice"
	voice_label.custom_minimum_size = Vector2(130, 0)
	voice_row.add_child(voice_label)
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(280, 0)
	picker.clip_text = true
	var voices := RadioVoice.voices()
	if voices.is_empty():
		picker.add_item("None found (subtitles only)")
		picker.disabled = true
	else:
		for i in voices.size():
			picker.add_item("%s (%s)" % [str(voices[i]["name"]), str(voices[i]["language"])])
			if str(voices[i]["id"]) == RadioVoice.voice_id():
				picker.select(i)
		picker.item_selected.connect(func(index: int): RadioVoice.set_voice(str(voices[index]["id"])))
	voice_row.add_child(picker)
	box.add_child(voice_row)
	var graphics := HBoxContainer.new()
	graphics.add_theme_constant_override("separation", 8)
	box.add_child(graphics)
	var gl := Label.new()
	gl.text = "Graphics"
	gl.custom_minimum_size = Vector2(130, 0)
	graphics.add_child(gl)
	var group := ButtonGroup.new()
	for level in Quality.ORDER:
		var b := Button.new()
		b.text = level
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = (level == Quality.preset)
		b.pressed.connect(func(): Quality.set_preset(level))
		graphics.add_child(b)
	box.add_child(_choice_row("Window", Quality.WINDOW_MODES, Quality.window_mode, func(v): Quality.set_window_mode(v)))
	var res_names: Array[String] = []
	for r in Quality.RESOLUTIONS:
		res_names.append("%dx%d" % [r.x, r.y])
	box.add_child(_choice_row("Resolution", res_names, "%dx%d" % [Quality.resolution.x, Quality.resolution.y], _pick_resolution))
	var vsync := CheckButton.new()
	vsync.text = "V-sync"
	vsync.button_pressed = Quality.vsync
	vsync.toggled.connect(func(on): Quality.set_vsync(on))
	box.add_child(vsync)
	var fog := CheckButton.new()
	fog.text = "Fog"
	fog.button_pressed = Quality.fog
	fog.toggled.connect(func(on): Quality.set_fog(on))
	box.add_child(fog)
	var shadows := CheckButton.new()
	shadows.text = "Shadows (slow)"
	shadows.button_pressed = Quality.shadows
	shadows.toggled.connect(func(on): Quality.set_shadows(on))
	box.add_child(shadows)
	var sens_row := HBoxContainer.new()
	var sens_label := Label.new()
	sens_label.text = "Mouse speed"
	sens_label.custom_minimum_size = Vector2(130, 0)
	sens_row.add_child(sens_label)
	var sens := HSlider.new()
	sens.min_value = 0.3
	sens.max_value = 3.0
	sens.step = 0.1
	sens.value = Quality.mouse_sens
	sens.custom_minimum_size = Vector2(240, 24)
	sens.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sens.value_changed.connect(func(v): Quality.set_mouse_sens(v))
	sens_row.add_child(sens)
	box.add_child(sens_row)
	var fps := CheckButton.new()
	fps.text = "Show FPS"
	fps.button_pressed = Quality.show_fps
	fps.toggled.connect(func(on): Quality.set_show_fps(on))
	box.add_child(fps)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var test := Button.new()
	test.text = "Test radio"
	test.pressed.connect(func(): RadioVoice.say("Command: radio check", "Command to lighthouse. Radio check. If you can hear this, the voice channel is open."))
	row.add_child(test)
	var shot := Button.new()
	shot.text = "Test shot"
	shot.pressed.connect(func(): Sfx.play("rifle"))
	row.add_child(shot)
	var controls := Button.new()
	controls.text = "Controls"
	controls.pressed.connect(func(): get_parent().add_child(ControlsPanel.new()))
	row.add_child(controls)
	var done := Button.new()
	done.text = "Done"
	done.pressed.connect(_close)
	row.add_child(done)


func _pick_resolution(text: Variant) -> void:
	var parts := str(text).split("x")
	if parts.size() == 2:
		Quality.set_resolution(Vector2i(int(parts[0]), int(parts[1])))


## A label and a row of toggle buttons; `on_pick` gets the chosen text.
func _choice_row(label_text: String, options: Array[String], current: String, on_pick: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(130, 0)
	row.add_child(label)
	var group := ButtonGroup.new()
	for option in options:
		var b := Button.new()
		b.text = option
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = (option == current)
		b.pressed.connect(func(): on_pick.call(option))
		row.add_child(b)
	return row


func _slider(bus: String, label_text: String) -> Control:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(130, 0)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = AudioMix.volumes[bus]
	slider.custom_minimum_size = Vector2(240, 24)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(v): AudioMix.set_volume(bus, v))
	row.add_child(slider)
	return row


func _close() -> void:
	AudioMix.save()
	closed.emit()
	queue_free()
