extends Node
## Autoload: UiTheme. One look for every menu and HUD: Baloo 2 type, rounded dark glass
## panels with a cyan edge, set on the root window so it reaches every scene.

const ACCENT := Color(0.3, 0.88, 1.0)
const INK := Color(0.9, 0.96, 1.0)


func _ready() -> void:
	var theme := Theme.new()
	var regular := _font("Baloo2-Regular")
	if regular != null:
		theme.default_font = regular
	theme.default_font_size = 22

	theme.set_stylebox("normal", "Button", _box(Color(0.05, 0.1, 0.18, 0.82), ACCENT.darkened(0.35), 2, 14))
	theme.set_stylebox("hover", "Button", _box(Color(0.08, 0.18, 0.3, 0.9), ACCENT, 2, 14))
	theme.set_stylebox("pressed", "Button", _box(ACCENT.darkened(0.55), ACCENT, 2, 14))
	theme.set_stylebox("disabled", "Button", _box(Color(0.05, 0.08, 0.12, 0.6), Color(0.3, 0.4, 0.45, 0.5), 2, 14))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color(0.55, 0.62, 0.68))
	theme.set_color("icon_normal_color", "Button", ACCENT)
	theme.set_color("icon_hover_color", "Button", Color.WHITE)
	theme.set_color("icon_pressed_color", "Button", Color.WHITE)
	theme.set_constant("icon_max_width", "Button", 26)
	theme.set_constant("h_separation", "Button", 8)

	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_outline_color", "Label", Color(0.0, 0.03, 0.08, 0.9))
	theme.set_constant("outline_size", "Label", 4)

	var panel := _box(Color(0.04, 0.08, 0.14, 0.78), ACCENT.darkened(0.45), 2, 18)
	panel.content_margin_left = 16
	panel.content_margin_right = 16
	panel.content_margin_top = 10
	panel.content_margin_bottom = 10
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("panel", "Panel", panel)

	theme.set_stylebox("background", "ProgressBar", _box(Color(0.03, 0.06, 0.1, 0.8), ACCENT.darkened(0.6), 1, 8))
	theme.set_stylebox("fill", "ProgressBar", _box(ACCENT, ACCENT, 0, 8))

	get_tree().root.theme = theme


func _font(file: String) -> Font:
	var path := "res://assets/fonts/%s.ttf" % file
	if ResourceLoader.exists(path):
		return load(path) as Font
	return null


func _box(fill: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box
