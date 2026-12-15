extends Control
## On-foot weapon wheel, bottom right: one big round button for the weapon in hand (with a ring
## that fills as the weapon heats up) and a small round button for each carried weapon on an arc
## beside it, numbered with the key that picks it. Reads the player; draws only.

const Icons := preload("res://scripts/icons.gd")
const Keybinds := preload("res://scripts/keybinds.gd")

const CYAN := Color(0.3, 0.88, 1.0)
const BIG := 50.0
const SMALL := 24.0

var player = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if visible and player != null:
		queue_redraw()


func _draw() -> void:
	if player == null or player.rifle == null:
		return
	var centre := Vector2(size.x - 96.0, size.y - 96.0)
	var weapon = player.rifle
	var font := ThemeDB.fallback_font
	draw_circle(centre, BIG, Color(0.02, 0.04, 0.08, 0.7))
	draw_arc(centre, BIG, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 2.0)
	var heat := clampf(float(weapon.heat) / 100.0, 0.0, 1.0)
	if heat > 0.01:
		draw_arc(centre, BIG + 6.0, -PI * 0.5, -PI * 0.5 + TAU * heat, 48, Color(1.0, 0.3, 0.3) if bool(weapon.overheated) else CYAN, 4.0)
	_icon(str(weapon.weapon_id), centre, 28.0, CYAN)
	draw_string(font, Vector2(centre.x - 100.0, centre.y + BIG + 24.0), str(weapon.weapon_name), HORIZONTAL_ALIGNMENT_CENTER, 200.0, 16, Color(1, 1, 1, 0.9))
	draw_string(font, centre + Vector2(BIG - 8.0, -BIG + 8.0), Keybinds.label("swap_weapon"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.7))
	var count: int = player.weapons.size()
	var current: int = player.weapon_index()
	for i in count:
		var angle := PI + (PI * 0.5) * float(i) / float(maxi(count - 1, 1))
		var spot := centre + Vector2(cos(angle), sin(angle)) * (BIG + 44.0)
		var chosen := i == current
		draw_circle(spot, SMALL, Color(0.02, 0.04, 0.08, 0.7))
		draw_arc(spot, SMALL, 0.0, TAU, 32, Color(1, 1, 1, 0.95 if chosen else 0.35), 3.0 if chosen else 1.5)
		var other = player.weapons[i]
		_icon(str(other.weapon_id), spot, 13.0, Color(1, 1, 1, 0.95 if chosen else 0.55))
		draw_string(font, spot + Vector2(SMALL - 6.0, SMALL + 2.0), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.8))


func _icon(icon_name: String, centre: Vector2, half: float, tint: Color) -> void:
	var texture := Icons.get_icon(icon_name)
	if texture != null:
		draw_texture_rect(texture, Rect2(centre - Vector2(half, half), Vector2(half, half) * 2.0), false, tint)
