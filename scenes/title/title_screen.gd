extends Control
## Title screen: the first page when the app launches. Matches the wireframe: three stacked
## buttons (New game, Load game, Settings) on the left, a framed picture on the right.
## The picture is `assets/title/title.png` if it exists, otherwise the animated lighthouse
## night scene. New game starts fresh (and the intro story); Load game continues the save.

const MenuBackdrop := preload("res://scenes/ui/menu_backdrop.gd")
const AudioPanel := preload("res://scenes/ui/audio_panel.gd")
const ControlsPanel := preload("res://scenes/ui/controls_panel.gd")
const LoginPanel := preload("res://scenes/title/login_panel.gd")
const AccountPanel := preload("res://scenes/title/account_panel.gd")
const SlotsPanel := preload("res://scenes/ui/save_slots_panel.gd")
const ColonyData := preload("res://data/colony_data.gd")
const INTERIOR := "res://scenes/interior/lighthouse_interior.tscn"
const PICTURE := "res://assets/title/title.png"
const ACCENT := Color(0.3, 0.88, 1.0)

var _new_button: Button
var _description: Label
var _confirming := false


func _ready() -> void:
	Music.set_floor(0.1)
	# The picture (or the animated night scene) fills the whole screen behind the menu.
	if ResourceLoader.exists(PICTURE):
		var shade := ColorRect.new()
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		shade.color = Color(0.02, 0.04, 0.09)
		add_child(shade)
		var image := TextureRect.new()
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.texture = load(PICTURE)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(image)
	else:
		MenuBackdrop.add_to(self)
	add_child(_build_column())
	if GameManager.player_name != "":
		add_child(_build_news())  # rank and resources only once someone is logged in
	add_child(_build_bar())
	# First launch (nobody logged in yet): the login comes before anything else.
	if GameManager.player_name == "":
		_open_login(false)


## The dark column down the left: logo, title and the menu as a plain text list.
func _build_column() -> Control:
	var column := PanelContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	column.offset_right = 400.0
	column.offset_bottom = -56.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.04, 0.08, 0.86)
	style.border_color = ACCENT
	style.border_width_right = 3
	style.content_margin_left = 40.0
	style.content_margin_right = 24.0
	style.content_margin_top = 34.0
	style.content_margin_bottom = 24.0
	column.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	column.add_child(box)

	if ResourceLoader.exists("res://assets/logo/logo.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://assets/logo/logo.png")
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(0, 96)
		box.add_child(logo)
	var title := Label.new()
	title.text = "LIGHTHOUSE"
	title.add_theme_font_size_override("font_size", 54)
	box.add_child(title)
	var tag := Label.new()
	tag.text = "Keep the light on."
	tag.add_theme_font_size_override("font_size", 20)
	tag.modulate = Color(ACCENT, 0.9)
	box.add_child(tag)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 28)
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	_new_button = _menu_item(box, "New game", "Start again from the beginning.", _on_new_game)
	var load_button := _menu_item(box, "Load game", "Pick the autosave or one of your saved slots.", _on_load_game)
	load_button.disabled = not GameManager.has_save()
	_menu_item(box, "Switch user", "Log in as someone else. Every user has their own save.", func(): _open_login(true))
	_menu_item(box, "Account", "Password for this user, and optional cloud backup.", _open_account)
	_menu_item(box, "Settings", "Sound, graphics and the rest.", func(): add_child(AudioPanel.new()))
	_menu_item(box, "Controls", "See and rebind every key.", func(): add_child(ControlsPanel.new()))
	_menu_item(box, "Quit", "Close the game.", func(): get_tree().quit())

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	box.add_child(gap)
	_description = Label.new()
	_description.add_theme_font_size_override("font_size", 17)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.custom_minimum_size = Vector2(0, 48)
	_description.modulate = Color(1, 1, 1, 0.6)
	box.add_child(_description)
	return column


## One menu line: a small arrow appears beside the line under the mouse (or keyboard focus).
func _menu_item(parent: Node, text: String, description: String, action: Callable) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var arrow := Label.new()
	arrow.text = ">"
	arrow.custom_minimum_size = Vector2(22, 0)
	arrow.add_theme_font_size_override("font_size", 30)
	arrow.modulate = ACCENT
	arrow.visible = false
	row.add_child(arrow)
	var button := Button.new()
	button.text = text
	button.flat = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 52)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_color_override("font_hover_color", ACCENT)
	button.add_theme_color_override("font_focus_color", ACCENT)
	button.add_theme_color_override("font_pressed_color", ACCENT)
	var on_enter := func():
		arrow.visible = true
		_description.text = description
	var on_exit := func(): arrow.visible = false
	button.mouse_entered.connect(on_enter)
	button.focus_entered.connect(on_enter)
	button.mouse_exited.connect(on_exit)
	button.focus_exited.connect(on_exit)
	button.pressed.connect(func():
		Sfx.play("click")
		action.call())
	row.add_child(button)
	return button


## Framed panel top right (like a news box): where the lighthouse stands.
func _build_news() -> Control:
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	frame.offset_left = -400.0
	frame.offset_right = -36.0
	frame.offset_top = 36.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.06, 0.12, 0.72)
	style.border_color = Color(1, 1, 1, 0.85)
	style.set_border_width_all(2)
	style.set_content_margin_all(18.0)
	frame.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	frame.add_child(box)
	var head := Label.new()
	head.text = "THE LIGHTHOUSE"
	head.add_theme_font_size_override("font_size", 16)
	head.modulate = Color(1, 1, 1, 0.6)
	box.add_child(head)
	var total: int = ColonyData.ids().size()
	var standing: int = total - GameManager.fallen_colonies.size()
	for line in [
		"Rank:  %s" % GameManager.get_rank_name(),
		"Colonies standing:  %d of %d" % [standing, total],
		"Qubits:  %d" % GameManager.qubits,
	]:
		var label := Label.new()
		label.text = line
		label.add_theme_font_size_override("font_size", 22)
		box.add_child(label)
	return frame


## Dark strip along the bottom: who is logged in, and the build.
func _build_bar() -> Control:
	var bar := ColorRect.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -56.0
	bar.color = Color(0.01, 0.02, 0.05, 0.92)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 40.0
	row.offset_right = -36.0
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 28)
	bar.add_child(row)
	var who := Label.new()
	who.text = "Logged in as  %s" % GameManager.display_name() if GameManager.player_name != "" else ""
	who.add_theme_font_size_override("font_size", 20)
	who.modulate = Color(ACCENT, 0.95)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(who)
	var version := Label.new()
	version.text = "PC build"
	version.modulate = Color(1, 1, 1, 0.45)
	version.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(version)
	return bar


func _open_account() -> void:
	var panel := AccountPanel.new()
	panel.changed.connect(func(): get_tree().reload_current_scene())
	add_child(panel)


func _open_login(can_cancel: bool) -> void:
	var panel := LoginPanel.new()
	panel.setup(can_cancel)
	panel.done.connect(func(): get_tree().reload_current_scene())
	add_child(panel)


func _on_new_game() -> void:
	# A second tap is needed to erase an existing save.
	if GameManager.has_save() and not _confirming:
		_confirming = true
		_new_button.text = "Erase save? Tap again"
		get_tree().create_timer(3.0).timeout.connect(func():
			_confirming = false
			if is_instance_valid(_new_button):
				_new_button.text = "New game")
		return
	GameManager.new_game()
	GameManager.save_game()
	SceneLoader.go(INTERIOR)


func _on_load_game() -> void:
	var panel := SlotsPanel.new()
	panel.can_save = false
	panel.loaded.connect(func(): SceneLoader.go(INTERIOR))
	get_tree().root.add_child(panel)
