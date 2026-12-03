extends PanelContainer
## Settings: volume sliders for music, effects and radio voice, a subtitles switch, graphics
## quality (Low, Medium, High) and an FPS counter switch.
## Changes apply at once and are saved when the panel closes.

signal closed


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
	var done := Button.new()
	done.text = "Done"
	done.pressed.connect(_close)
	row.add_child(done)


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
