extends CanvasLayer
## Shared in-game HUD: touch controls, rank and qubits, a status line,
## heat bar, damage flash, banner messages, Back button and a game-over panel.
## Keeps working while the game is paused.

const Keybinds := preload("res://scripts/keybinds.gd")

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
const WheelScript := preload("res://scenes/ui/weapon_wheel.gd")
const HEALTH_COLOUR := Color(0.45, 0.95, 0.45)

var _subtitle_panel: PanelContainer
var _subtitle_label: Label
## The touch controls node. Hand this to the player as `touch`.
var touch: Control

var _flash: ColorRect
var _heat_bar: ProgressBar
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
var _prompt: Label
var _over_panel: ColorRect
var _over_label: Label
var _over_buttons: VBoxContainer
var _last_health := 100
var _over_title: Label
var _stats: Control
var _wheel: Control
var _feed: VBoxContainer
var _level_label: Label
var _name_label: Label
var _last_qubits := -1
var _last_weapon := ""
var _status_foot_y := 24.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sfx.start_ambience()

	# PC only: the touch controls node stays (players read it) but never shows.
	touch = TouchScene.instantiate()
	touch.visible = false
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

	# Bottom left: your level (rank number), name, health bar, rank and qubits.
	var stats := HBoxContainer.new()
	stats.anchor_top = 1.0
	stats.anchor_bottom = 1.0
	stats.offset_left = 24.0
	stats.offset_right = 420.0
	stats.offset_top = -104.0
	stats.offset_bottom = -18.0
	stats.add_theme_constant_override("separation", 14)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stats)
	_stats = stats
	_level_label = Label.new()
	_level_label.add_theme_font_size_override("font_size", 64)
	_level_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_level_label.add_theme_constant_override("outline_size", 8)
	_level_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats.add_child(_level_label)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats.add_child(column)
	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 22)
	_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_name_label.add_theme_constant_override("outline_size", 6)
	column.add_child(_name_label)
	var health_row := HBoxContainer.new()
	health_row.add_theme_constant_override("separation", 8)
	health_row.add_child(_icon_rect("health"))
	_health_bar = ProgressBar.new()
	_health_bar.custom_minimum_size = Vector2(250.0, 10.0)
	_health_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.show_percentage = false
	_health_bar.modulate = HEALTH_COLOUR
	health_row.add_child(_health_bar)
	column.add_child(health_row)
	_rank_label = _stat_row(column, "rank")
	_qubit_label = _stat_row(column, "qubit")
	_rank_label.add_theme_font_size_override("font_size", 16)
	_qubit_label.add_theme_font_size_override("font_size", 16)

	_status = Label.new()
	_status.position = Vector2(24.0, 150.0)
	_status.add_theme_font_size_override("font_size", 20)
	_status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_status.add_theme_constant_override("outline_size", 6)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	# The weapon wheel (bottom right) replaces the old top-centre weapon readout.
	_heat_bar.visible = false
	_weapon_label.visible = false
	_weapon_icon.visible = false
	_wheel = WheelScript.new()
	add_child(_wheel)
	_feed = VBoxContainer.new()
	_feed.anchor_top = 1.0
	_feed.anchor_bottom = 1.0
	_feed.offset_left = 24.0
	_feed.offset_right = 340.0
	_feed.offset_top = -330.0
	_feed.offset_bottom = -120.0
	_feed.alignment = BoxContainer.ALIGNMENT_END
	_feed.add_theme_constant_override("separation", 6)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feed)

	# The "press E" prompt: plain text, no button (keyboard and mouse only).
	_prompt = Label.new()
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_left = -300.0
	_prompt.offset_right = 300.0
	_prompt.offset_top = -150.0
	_prompt.offset_bottom = -100.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 28)
	_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_prompt.add_theme_constant_override("outline_size", 8)
	_prompt.modulate = Color(0.75, 0.95, 1.0)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	add_child(_prompt)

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
	_on_weapon_changed(player.rifle.weapon_name)
	_last_health = player.health
	_wheel.player = player


func set_status(text: String) -> void:
	_status.text = text


## Where the status text sits on foot (below the minimap, when there is one).
func set_status_top(y: float) -> void:
	_status_foot_y = y
	_status.position.y = y


## A line in the pickup feed at the bottom left; gold for gains. Fades by itself.
func feed(text: String, gold: bool = false) -> void:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.06, 0.65)
	style.border_color = Color(1.0, 0.8, 0.25) if gold else Color(0.3, 0.88, 1.0)
	style.border_width_left = 4
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 19)
	if gold:
		label.modulate = Color(1.0, 0.9, 0.5)
	panel.add_child(label)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feed.add_child(panel)
	while _feed.get_child_count() > 4:
		var oldest := _feed.get_child(0)
		_feed.remove_child(oldest)
		oldest.queue_free()
	var fade := panel.create_tween()
	fade.tween_interval(4.0)
	fade.tween_property(panel, "modulate:a", 0.0, 0.6)
	fade.tween_callback(panel.queue_free)


## A line at the bottom centre for the thing you can do right now ("Board the jet [E]").
func show_action(text: String) -> void:
	_prompt.text = text
	_prompt.visible = true


func hide_action() -> void:
	_prompt.visible = false


func show_banner(text: String, seconds: float = 2.0) -> void:
	_banner.text = text
	_banner.modulate.a = 1.0
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_interval(seconds)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)


func show_game_over(text: String) -> void:
	show_panel("GAME OVER\n" + text, ["Try again", "Back to menu"])


## Centre panel with a message and one button per label. Releases the mouse.
func show_panel(text: String, labels: Array) -> void:
	var lines := text.split("\n")
	_over_title.text = lines[0]
	_over_label.text = "\n".join(lines.slice(1))
	_over_label.visible = lines.size() > 1
	for child in _over_buttons.get_children():
		child.queue_free()
	for i in labels.size():
		var index := i
		var button := _over_button(str(labels[i]), i == 0, func(): _on_panel_button(index))
		_over_buttons.add_child(button)
		if i == 0:
			button.grab_focus.call_deferred()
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
	_over_panel.color = Color(0.0, 0.01, 0.02, 0.8)
	_over_panel.visible = false
	add_child(_over_panel)

	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over_panel.add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(760, 0)
	centre.add_child(box)

	# The first line of the text is the big title; any other lines sit under it.
	_over_title = Label.new()
	_over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over_title.add_theme_font_size_override("font_size", 56)
	_over_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_over_title)
	_over_label = Label.new()
	_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over_label.add_theme_font_size_override("font_size", 22)
	_over_label.modulate = Color(1, 1, 1, 0.75)
	_over_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_over_label)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	box.add_child(gap)
	_over_buttons = VBoxContainer.new()
	_over_buttons.add_theme_constant_override("separation", 8)
	box.add_child(_over_buttons)


## One choice on the end-of-run panel: the first is a filled bar, the rest plain text.
func _over_button(text: String, primary: bool, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300, 46)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 24)
	var none := StyleBoxEmpty.new()
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.62, 0.64, 0.68, 0.55)
	fill.content_margin_top = 6.0
	fill.content_margin_bottom = 6.0
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(1, 1, 1, 0.2)
	hover.content_margin_top = 6.0
	hover.content_margin_bottom = 6.0
	button.add_theme_stylebox_override("normal", fill if primary else none)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.pressed.connect(action)
	return button


## Kept so the base scene can call it; the flight keys are listed in the aircraft readout.
func show_flight_bar(_mode: int) -> void:
	pass


func set_flight_states(_states: Dictionary) -> void:
	pass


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
	_stats.visible = not on
	_wheel.visible = not on
	_status.position.y = 24.0 if on else _status_foot_y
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
	_level_label.text = str(GameManager.rank_index + 1)
	_name_label.text = GameManager.display_name()
	if _last_qubits >= 0 and GameManager.qubits != _last_qubits:
		var change := GameManager.qubits - _last_qubits
		feed("%s%d qubits" % ["+" if change > 0 else "", change], change > 0)
	_last_qubits = GameManager.qubits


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
	_health_bar.modulate = Color(1.0, 0.35, 0.35) if current * 3 < maximum else HEALTH_COLOUR
	if current < _last_health:
		_flash.color.a = 0.35
		create_tween().tween_property(_flash, "color:a", 0.0, 0.3)
	_last_health = current


func _on_weapon_changed(weapon_name: String) -> void:
	if _player == null or _player.rifle == null:
		return
	var weapon = _player.rifle
	if _last_weapon != "" and _last_weapon != String(weapon.weapon_name):
		feed("Equipped: %s" % String(weapon.weapon_name))
	_last_weapon = String(weapon.weapon_name)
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
	if key != null and key.pressed and not key.echo and int(key.keycode) == Keybinds.key("pause"):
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
	dim.color = Color(0.0, 0.02, 0.03, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel = dim
	add_child(dim)
	# Dark edges, like a vignette.
	var edge := ColorRect.new()
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 p = UV - vec2(0.5);\n\tfloat a = smoothstep(0.25, 0.75, length(p * vec2(1.0, 1.25)));\n\tCOLOR = vec4(0.0, 0.0, 0.0, a * 0.85);\n}\n"
	var edge_mat := ShaderMaterial.new()
	edge_mat.shader = shader
	edge.material = edge_mat
	dim.add_child(edge)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	centre.add_child(box)
	var title := Label.new()
	title.text = "PAUSE MENU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 76)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("outline_size", 10)
	box.add_child(title)
	var sub := Label.new()
	sub.text = "Paused"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 36)
	box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	box.add_child(gap)
	for entry in [["Resume", _close_pause], ["Settings", _pause_settings], ["Controls", _pause_controls], ["Leave", _pause_leave]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(250, 48)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.add_theme_font_size_override("font_size", 24)
		button.add_theme_stylebox_override("normal", _pill(Color(0.1, 0.11, 0.12, 0.9), Color(1, 1, 1, 0.06)))
		button.add_theme_stylebox_override("hover", _pill(Color(0.2, 0.24, 0.27, 0.95), Color(0.3, 0.88, 1.0, 0.9)))
		button.add_theme_stylebox_override("pressed", _pill(Color(0.16, 0.2, 0.22, 1.0), Color(0.3, 0.88, 1.0, 1.0)))
		button.add_theme_stylebox_override("focus", _pill(Color(0.2, 0.24, 0.27, 0.95), Color(0.3, 0.88, 1.0, 0.9)))
		button.pressed.connect(entry[1])
		box.add_child(button)


func _pill(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	return style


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
