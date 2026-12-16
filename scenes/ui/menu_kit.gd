extends RefCounted
## Shared frame for the shop-style screens (Missions, Market, Armoury): the animated backdrop,
## a tab strip at the top centre to hop between the three, your qubits top right, "Esc Back"
## bottom left, and a content area in the middle. Static helpers, nothing to instantiate.

const MenuBackdrop := preload("res://scenes/ui/menu_backdrop.gd")
const Icons := preload("res://scripts/icons.gd")

const CYAN := Color(0.3, 0.88, 1.0)
const GOLD := Color(1.0, 0.8, 0.3)
const TABS := [
	["Missions", "res://scenes/missions/mission_select.tscn"],
	["Market", "res://scenes/ui/market.tscn"],
	["Armoury", "res://scenes/ui/armoury.tscn"],
	["Loans", "res://scenes/ui/loans.tscn"],
]


static func style(fill: Color, border: Color, width: int = 1, radius: int = 3) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	return box


## Builds the frame on `screen` and returns the content area. `current` is the tab to highlight.
static func chrome(screen: Control, current: String, back: Callable) -> MarginContainer:
	MenuBackdrop.add_to(screen)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.02, 0.05, 0.82)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(shade)

	var tabs := HBoxContainer.new()
	tabs.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tabs.offset_left = -330.0
	tabs.offset_right = 330.0
	tabs.offset_top = 22.0
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	screen.add_child(tabs)
	for tab in TABS:
		var here: bool = str(tab[0]) == current
		var button := Button.new()
		button.text = str(tab[0])
		button.custom_minimum_size = Vector2(140, 40)
		button.add_theme_font_size_override("font_size", 20)
		button.add_theme_stylebox_override("normal", style(Color(1, 1, 1, 0.1) if here else Color(0, 0, 0, 0.3), Color(1, 1, 1, 0.95) if here else Color(1, 1, 1, 0.25), 2 if here else 1))
		button.add_theme_stylebox_override("hover", style(Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.7), 1))
		button.add_theme_stylebox_override("pressed", style(Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.95), 2))
		button.add_theme_stylebox_override("focus", style(Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.5), 1))
		if not here:
			var target := str(tab[1])
			button.pressed.connect(func(): SceneLoader.go(target))
		tabs.add_child(button)

	var chip := HBoxContainer.new()
	chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	chip.offset_left = -300.0
	chip.offset_right = -56.0
	chip.offset_top = 26.0
	chip.alignment = BoxContainer.ALIGNMENT_END
	chip.add_theme_constant_override("separation", 8)
	screen.add_child(chip)
	var icon := TextureRect.new()
	icon.texture = Icons.get_icon("qubit")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(26, 26)
	icon.modulate = CYAN
	chip.add_child(icon)
	var amount := Label.new()
	amount.add_theme_font_size_override("font_size", 22)
	chip.add_child(amount)
	screen.set_meta("qubit_label", amount)
	refresh_chip(screen)

	var hint := HBoxContainer.new()
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_left = 56.0
	hint.offset_top = -52.0
	hint.offset_bottom = -16.0
	hint.add_theme_constant_override("separation", 10)
	screen.add_child(hint)
	var back_button := Button.new()
	back_button.text = "Esc   Back"
	back_button.flat = true
	back_button.pressed.connect(back)
	hint.add_child(back_button)

	var content := MarginContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 56.0
	content.offset_right = -56.0
	content.offset_top = 84.0
	content.offset_bottom = -60.0
	screen.add_child(content)
	return content


static func refresh_chip(screen: Control) -> void:
	var label := screen.get_meta("qubit_label", null) as Label
	if label != null:
		label.text = "%d" % GameManager.qubits


static func is_back(event: InputEvent) -> bool:
	var pressed_key := event as InputEventKey
	return pressed_key != null and pressed_key.pressed and not pressed_key.echo and pressed_key.keycode == KEY_ESCAPE


static func heading(text: String, size: int = 20, colour: Color = Color(1, 1, 1, 0.8)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.modulate = colour
	return label


## A thin bar, 0..1.
static func bar(fraction: float, colour: Color, width: float = 160.0) -> ProgressBar:
	var progress := ProgressBar.new()
	progress.custom_minimum_size = Vector2(width, 8)
	progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress.max_value = 1.0
	progress.value = clampf(fraction, 0.0, 1.0)
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background", style(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 0))
	progress.add_theme_stylebox_override("fill", style(colour, Color(0, 0, 0, 0), 0, 0))
	return progress
