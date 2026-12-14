extends Control
## Title screen: the first page when the app launches. Matches the wireframe: three stacked
## buttons (New game, Load game, Settings) on the left, a framed picture on the right.
## The picture is `assets/title/title.png` if it exists, otherwise the animated lighthouse
## night scene. New game starts fresh (and the intro story); Load game continues the save.

const MenuBackdrop := preload("res://scenes/ui/menu_backdrop.gd")
const AudioPanel := preload("res://scenes/ui/audio_panel.gd")
const ControlsPanel := preload("res://scenes/ui/controls_panel.gd")
const LoginPanel := preload("res://scenes/title/login_panel.gd")
const Icons := preload("res://scripts/icons.gd")
const INTERIOR := "res://scenes/interior/lighthouse_interior.tscn"
const PICTURE := "res://assets/title/title.png"
const ACCENT := Color(0.3, 0.88, 1.0)

var _new_button: Button
var _confirming := false


func _ready() -> void:
	Music.set_floor(0.1)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.04, 0.09)
	add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	add_child(margin)

	var frame := PanelContainer.new()
	margin.add_child(frame)
	var inner := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 28)
	frame.add_child(inner)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 32)
	inner.add_child(columns)
	columns.add_child(_build_left())
	columns.add_child(_build_picture())
	# First launch (nobody logged in yet): the login comes before anything else.
	if GameManager.player_name == "":
		_open_login(false)


func _build_left() -> Control:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 0.8
	column.add_theme_constant_override("separation", 0)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	column.add_child(head)
	if ResourceLoader.exists("res://assets/logo/logo.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://assets/logo/logo.png")
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(88, 88)
		head.add_child(logo)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", -6)
	head.add_child(titles)
	var title := Label.new()
	title.text = "LIGHTHOUSE"
	title.add_theme_font_size_override("font_size", 50)
	titles.add_child(title)
	var tag := Label.new()
	tag.text = "Keep the light on."
	tag.add_theme_font_size_override("font_size", 22)
	tag.modulate = Color(ACCENT, 0.9)
	titles.add_child(tag)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	var who := Label.new()
	who.text = "Logged in as  %s" % GameManager.display_name() if GameManager.player_name != "" else ""
	who.add_theme_font_size_override("font_size", 22)
	who.modulate = Color(ACCENT, 0.95)
	column.add_child(who)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	column.add_child(stack)
	_new_button = _big_button(stack, "New game", "plus", _on_new_game)
	var load_button := _big_button(stack, "Load game", "swap", _on_load_game)
	load_button.disabled = not GameManager.has_save()
	_big_button(stack, "Switch user", "swap", func(): _open_login(true))
	_big_button(stack, "Settings", "assist", func(): add_child(AudioPanel.new()))
	_big_button(stack, "Controls", "assist", func(): add_child(ControlsPanel.new()))

	var version := Label.new()
	version.text = "PC build"
	version.modulate = Color(1, 1, 1, 0.4)
	version.add_theme_font_size_override("font_size", 16)
	column.add_child(version)
	return column


func _build_picture() -> Control:
	var picture := PanelContainer.new()
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picture.size_flags_stretch_ratio = 1.4
	picture.clip_contents = true
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(0.02, 0.04, 0.09)
	edge.border_color = ACCENT
	edge.set_border_width_all(3)
	edge.set_corner_radius_all(16)
	picture.add_theme_stylebox_override("panel", edge)
	if ResourceLoader.exists(PICTURE):
		var image := TextureRect.new()
		image.texture = load(PICTURE)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.add_child(image)
	else:
		MenuBackdrop.add_to(picture)
	return picture


func _big_button(parent: Node, text: String, icon_name: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.icon = Icons.get_icon(icon_name)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 66)
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_constant_override("icon_max_width", 36)
	button.add_theme_constant_override("h_separation", 16)
	button.pressed.connect(func():
		Sfx.play("click")
		action.call())
	parent.add_child(button)
	return button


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
	get_tree().change_scene_to_file(INTERIOR)


func _on_load_game() -> void:
	if GameManager.load_game():
		get_tree().change_scene_to_file(INTERIOR)
