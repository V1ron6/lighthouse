extends CanvasLayer
## Shared in-game HUD: touch controls, rank and qubits, a status line,
## heat bar, damage flash, banner messages, Back button and a game-over panel.
## Keeps working while the game is paused.

signal back_pressed
## A button on the centre panel was pressed. Index follows the labels given to show_panel.
signal panel_choice(index: int)
## The context button (board the jet, land) was pressed.
signal action_pressed
## "assist", "land" or "launch": the player pressed a flight toggle.
signal flight_toggle(which: String)

const TouchScene := preload("res://scenes/ui/touch_controls.tscn")
const CrosshairScript := preload("res://scenes/ui/crosshair.gd")
const Icons := preload("res://scripts/icons.gd")

var _subtitle_panel: PanelContainer
var _subtitle_label: Label
## The touch controls node. Hand this to the player as `touch`.
var touch: Control

var _flash: ColorRect
var _heat_bar: ProgressBar
var _swap_button: Button
var _weapon_label: Label
var _rank_label: Label
var _qubit_label: Label
var _health_bar: ProgressBar
var _weapon_icon: TextureRect
var _crosshair: Control
var _player = null
var _status: Label
var _banner: Label
var _banner_tween: Tween
var _action_button: Button
var _flight_bar: HBoxContainer
var _hold_buttons: Array[Button] = []
var _toggle_buttons := {}
var _over_panel: ColorRect
var _over_label: Label
var _over_buttons: VBoxContainer
var _last_health := 100


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sfx.start_ambience()

	touch = TouchScene.instantiate()
	add_child(touch)

	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1.0, 0.1, 0.1, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	_crosshair = CrosshairScript.new()
	add_child(_crosshair)

	_heat_bar = ProgressBar.new()
	_heat_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_heat_bar.offset_left = -150.0
	_heat_bar.offset_right = 150.0
	_heat_bar.offset_top = 24.0
	_heat_bar.offset_bottom = 40.0
	_heat_bar.max_value = 100.0
	_heat_bar.show_percentage = false
	_heat_bar.modulate = Color(0.3, 0.88, 1.0)
	add_child(_heat_bar)

	var stats := PanelContainer.new()
	stats.position = Vector2(20.0, 16.0)
	add_child(stats)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	stats.add_child(column)
	_rank_label = _stat_row(column, "rank")
	_qubit_label = _stat_row(column, "qubit")
	var health_row := HBoxContainer.new()
	health_row.add_theme_constant_override("separation", 10)
	health_row.add_child(_icon_rect("health"))
	_health_bar = ProgressBar.new()
	_health_bar.custom_minimum_size = Vector2(180.0, 16.0)
	_health_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.show_percentage = false
	health_row.add_child(_health_bar)
	column.add_child(health_row)

	_status = Label.new()
	_status.position = Vector2(24.0, 150.0)
	_status.add_theme_font_size_override("font_size", 22)
	add_child(_status)

	_banner = Label.new()
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 110.0
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 40)
	_banner.modulate.a = 0.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)

	var back := _make_button("Pause", _open_pause)
	back.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -170.0
	back.offset_right = -20.0
	back.offset_top = 20.0
	back.offset_bottom = 76.0
	add_child(back)

	_swap_button = _make_button("Swap weapon", func(): pass)
	_swap_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_swap_button.offset_left = -170.0
	_swap_button.offset_right = -20.0
	_swap_button.offset_top = 84.0
	_swap_button.offset_bottom = 140.0
	_swap_button.icon = Icons.get_icon("swap")
	add_child(_swap_button)

	_weapon_label = Label.new()
	_weapon_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_weapon_label.offset_left = -150.0
	_weapon_label.offset_right = 150.0
	_weapon_label.offset_top = 44.0
	_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_weapon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_weapon_label)

	_weapon_icon = _icon_rect("energy_rifle")
	_weapon_icon.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_weapon_icon.offset_left = -190.0
	_weapon_icon.offset_right = -158.0
	_weapon_icon.offset_top = 46.0
	_weapon_icon.offset_bottom = 78.0
	add_child(_weapon_icon)

	_action_button = _make_button("", func(): action_pressed.emit())
	_action_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_action_button.offset_left = -160.0
	_action_button.offset_right = 160.0
	_action_button.offset_top = -170.0
	_action_button.offset_bottom = -106.0
	_action_button.visible = false
	add_child(_action_button)

	_build_flight_bar()
	_build_panel()

	EventBus.qubits_changed.connect(_refresh_info)
	EventBus.points_changed.connect(_refresh_info)
	EventBus.rank_changed.connect(_refresh_info)
	EventBus.rank_changed.connect(_on_rank_changed)
	EventBus.radio_message.connect(_on_radio_message)
	_build_subtitles()
	_refresh_info()


func _exit_tree() -> void:
	Sfx.stop_ambience()
	if RadioVoice.subtitle.is_connected(_on_subtitle):
		RadioVoice.subtitle.disconnect(_on_subtitle)


## Connect the player's health and rifle heat to the HUD.
func bind_player(player) -> void:
	_player = player
	_health_bar.max_value = player.MAX_HEALTH
	_health_bar.value = player.health
	for weapon in player.weapons:
		weapon.fired.connect(_crosshair.kick)
	player.health_changed.connect(_on_player_health_changed)
	player.weapon_heat_changed.connect(_on_heat_changed)
	player.weapon_changed.connect(_on_weapon_changed)
	_swap_button.pressed.connect(player.next_weapon)
	_on_weapon_changed(player.rifle.weapon_name)
	_last_health = player.health


func set_status(text: String) -> void:
	_status.text = text


## A button at the bottom centre for the thing you can do right now.
func show_action(text: String) -> void:
	_action_button.text = text
	_action_button.visible = true


func hide_action() -> void:
	_action_button.visible = false


func show_banner(text: String, seconds: float = 2.0) -> void:
	_banner.text = text
	_banner.modulate.a = 1.0
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_interval(seconds)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)


func show_game_over(text: String) -> void:
	show_panel(text, ["Try again", "Back to menu"])


## Centre panel with a message and one button per label. Releases the mouse.
func show_panel(text: String, labels: Array) -> void:
	_over_label.text = text
	for child in _over_buttons.get_children():
		child.queue_free()
	for i in labels.size():
		var index := i
		_over_buttons.add_child(_make_button(labels[i], func(): _on_panel_button(index)))
	_over_panel.visible = true
	_crosshair.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_panel_button(index: int) -> void:
	_over_panel.visible = false
	_crosshair.visible = true
	panel_choice.emit(index)


func _build_panel() -> void:
	_over_panel = ColorRect.new()
	_over_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over_panel.color = Color(0.0, 0.0, 0.0, 0.7)
	_over_panel.visible = false
	add_child(_over_panel)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 20)
	_over_panel.add_child(box)

	_over_label = Label.new()
	_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over_label.add_theme_font_size_override("font_size", 30)
	box.add_child(_over_label)

	_over_buttons = VBoxContainer.new()
	_over_buttons.add_theme_constant_override("separation", 14)
	box.add_child(_over_buttons)


func _build_flight_bar() -> void:
	_flight_bar = HBoxContainer.new()
	_flight_bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_flight_bar.offset_left = -690.0
	_flight_bar.offset_right = -16.0
	_flight_bar.offset_top = 84.0
	_flight_bar.alignment = BoxContainer.ALIGNMENT_END
	_flight_bar.add_theme_constant_override("separation", 6)
	_flight_bar.visible = false
	add_child(_flight_bar)
	for which in ["assist", "land", "launch"]:
		var button := Button.new()
		button.custom_minimum_size = Vector2(124, 46)
		button.icon = Icons.get_icon(which)
		button.pressed.connect(func(): flight_toggle.emit(which))
		_flight_bar.add_child(button)
		_toggle_buttons[which] = button
	_hold_button("THR", "plus", func(down): touch.throttle_axis = 1.0 if down else 0.0)
	_hold_button("THR", "minus", func(down): touch.throttle_axis = -1.0 if down else 0.0)
	_hold_button("BRAKE", "brake", func(down): touch.brake_held = down)
	set_flight_states({"assist": true, "land": false, "launch": true})


func _hold_button(text: String, icon_name: String, handler: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.icon = Icons.get_icon(icon_name)
	button.custom_minimum_size = Vector2(88, 46)
	button.button_down.connect(func(): handler.call(true))
	button.button_up.connect(func(): handler.call(false))
	_flight_bar.add_child(button)
	_hold_buttons.append(button)


## 0 hidden, 1 toggles only (near the hangar), 2 toggles and throttle/brake (flying).
func show_flight_bar(mode: int) -> void:
	_flight_bar.visible = mode > 0
	for button in _hold_buttons:
		button.visible = mode >= 2


func set_flight_states(states: Dictionary) -> void:
	var names := {"assist": "ASSIST", "land": "AUTO-LAND", "launch": "LAUNCH"}
	for which in _toggle_buttons:
		(_toggle_buttons[which] as Button).text = "%s %s" % [names[which], "ON" if bool(states[which]) else "OFF"]


func _icon_rect(icon_name: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = Icons.get_icon(icon_name)
	rect.custom_minimum_size = Vector2(28.0, 28.0)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.modulate = Color(0.3, 0.88, 1.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _stat_row(parent: Control, icon_name: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_icon_rect(icon_name))
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 22)
	row.add_child(label)
	parent.add_child(row)
	return label


## True while the player is in an aircraft: swaps the reticle.
func set_aircraft_mode(on: bool) -> void:
	if on:
		_crosshair.set_weapon("aircraft")
	else:
		_on_weapon_changed("")


func _make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 64)
	button.pressed.connect(action)
	return button


func _refresh_info(_a: Variant = null, _b: Variant = null) -> void:
	var to_next := GameManager.points_to_next_rank()
	var progress := "MAX" if to_next == 0 else "%d to next" % to_next
	_rank_label.text = "%s  (%s)" % [GameManager.get_rank_name(), progress]
	_qubit_label.text = "%d" % GameManager.qubits


func _on_radio_message(title: String) -> void:
	if not AudioMix.subtitles:
		show_banner("RADIO: " + title, 4.0)


## Subtitle bar for radio messages, bottom centre.
func _build_subtitles() -> void:
	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_subtitle_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_subtitle_panel.offset_bottom = -90
	_subtitle_panel.custom_minimum_size = Vector2(760, 0)
	_subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_panel.visible = false
	_subtitle_label = Label.new()
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 20)
	_subtitle_panel.add_child(_subtitle_label)
	add_child(_subtitle_panel)
	RadioVoice.subtitle.connect(_on_subtitle)
	RadioVoice.subtitle_cleared.connect(func(): _subtitle_panel.visible = false)


func _on_subtitle(text: String, _seconds: float) -> void:
	_subtitle_label.text = text
	_subtitle_panel.visible = true


func _on_rank_changed(new_index: int, old_index: int) -> void:
	var word := "PROMOTED" if new_index > old_index else "DEMOTED"
	show_banner("%s: %s" % [word, GameManager.RANK_NAMES[new_index]], 3.0)


func _on_player_health_changed(current: int, maximum: int) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
	_health_bar.modulate = Color(1.0, 0.35, 0.35) if current * 3 < maximum else Color.WHITE
	if current < _last_health:
		_flash.color.a = 0.35
		create_tween().tween_property(_flash, "color:a", 0.0, 0.3)
	_last_health = current


func _on_weapon_changed(weapon_name: String) -> void:
	if _player == null or _player.rifle == null:
		return
	var weapon = _player.rifle
	_weapon_label.text = String(weapon.weapon_name) + "  (Q to swap)"
	_weapon_icon.texture = Icons.get_icon(String(weapon.weapon_id))
	var color = weapon.get("bolt_color")
	var spread = weapon.get("spread")
	_crosshair.set_weapon(String(weapon.weapon_id), color if color != null else Color(0.3, 0.88, 1.0), float(spread) if spread != null else 0.0)


func _on_heat_changed(heat: float, overheated: bool) -> void:
	_heat_bar.value = heat
	_heat_bar.modulate = Color(1.0, 0.3, 0.3) if overheated else Color(0.3, 0.88, 1.0)


# --- Pause menu ---

var _pause_panel: Control = null


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_P:
		if _pause_panel == null:
			_open_pause()
		else:
			_close_pause()


## Pause, with Resume, Settings and Leave. Leaving emits back_pressed (the level handles it).
func _open_pause() -> void:
	if _pause_panel != null or get_tree().paused:
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel = dim
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(420, 0)
	dim.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "PAUSED"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	for entry in [["Resume", _close_pause], ["Settings", _pause_settings], ["Controls", _pause_controls], ["Leave", _pause_leave]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(0, 58)
		button.pressed.connect(entry[1])
		box.add_child(button)


func _close_pause() -> void:
	if _pause_panel != null:
		_pause_panel.queue_free()
		_pause_panel = null
	get_tree().paused = false


func _pause_settings() -> void:
	var panel = (load("res://scenes/ui/audio_panel.gd") as GDScript).new()
	_pause_panel.add_child(panel)


func _pause_controls() -> void:
	var panel = (load("res://scenes/ui/controls_panel.gd") as GDScript).new()
	_pause_panel.add_child(panel)


func _pause_leave() -> void:
	if _pause_panel != null:
		_pause_panel.queue_free()
		_pause_panel = null
	back_pressed.emit()
