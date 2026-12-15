extends Control
## Animated night scene behind every menu: starry sky, moon, sea, cliff and a lighthouse
## whose beam sweeps across. Drawn with a few polygons, so it costs almost nothing.
## Use: MenuBackdrop.add_to(self) as the first thing in a screen's _ready.

const STAR_COUNT := 70

var _t := 0.0
var _stars: Array = []  # [x 0..1, y 0..0.6, size, phase]
var _accum := 0.0


static func add_to(screen: Control) -> void:
	var backdrop: Control = load("res://scenes/ui/menu_backdrop.gd").new()
	screen.add_child(backdrop)
	screen.move_child(backdrop, 0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in STAR_COUNT:
		_stars.append([rng.randf(), rng.randf() * 0.62, rng.randf_range(1.0, 2.6), rng.randf() * TAU])


func _process(delta: float) -> void:
	_t += delta
	_accum += delta
	if _accum >= 1.0 / 30.0:  # redraw at 30 fps
		_accum = 0.0
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 2.0 or h < 2.0:
		return
	var horizon := h * 0.72

	# Sky: dark navy to a teal glow at the horizon.
	var top := Color(0.01, 0.03, 0.08)
	var mid := Color(0.03, 0.09, 0.18)
	var low := Color(0.08, 0.26, 0.34)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, horizon * 0.6), Vector2(0, horizon * 0.6)]),
		PackedColorArray([top, top, mid, mid]))
	draw_polygon(PackedVector2Array([Vector2(0, horizon * 0.6), Vector2(w, horizon * 0.6), Vector2(w, horizon), Vector2(0, horizon)]),
		PackedColorArray([mid, mid, low, low]))

	for star in _stars:
		var twinkle := 0.55 + 0.45 * sin(_t * 1.6 + float(star[3]))
		draw_circle(Vector2(float(star[0]) * w, float(star[1]) * h), float(star[2]), Color(0.85, 0.95, 1.0, 0.8 * twinkle))

	# Moon with a soft halo.
	var moon := Vector2(w * 0.16, h * 0.2)
	draw_circle(moon, 62.0, Color(0.6, 0.8, 1.0, 0.07))
	draw_circle(moon, 40.0, Color(0.7, 0.85, 1.0, 0.12))
	draw_circle(moon, 26.0, Color(0.9, 0.95, 1.0, 0.95))
	draw_circle(moon + Vector2(8, -4), 22.0, Color(0.03, 0.09, 0.18, 0.28))

	# Sea, with slow wave lines.
	draw_rect(Rect2(0, horizon, w, h - horizon), Color(0.02, 0.07, 0.13))
	for row in 7:
		var y := horizon + 12.0 + float(row) * (h - horizon) / 7.0
		var shift := sin(_t * 0.7 + float(row) * 1.3) * 18.0
		for k in 14:
			var x := float(k) * w / 12.0 + shift
			draw_line(Vector2(x, y), Vector2(x + 34.0 + row * 6.0, y), Color(0.3, 0.8, 0.95, 0.07 + 0.02 * row), 2.0)

	# Cliff and lighthouse on the right.
	var lx := w * 0.8
	var cliff := PackedVector2Array([
		Vector2(w * 0.58, h), Vector2(w * 0.64, horizon + 18), Vector2(w * 0.72, horizon - 10),
		Vector2(w * 0.8, horizon - 24), Vector2(w * 0.9, horizon - 12), Vector2(w, horizon - 4), Vector2(w, h)])
	draw_colored_polygon(cliff, Color(0.02, 0.04, 0.07))
	var base_y := horizon - 24.0
	var tower_h := h * 0.36
	var half_bottom := h * 0.035
	var half_top := h * 0.022
	draw_colored_polygon(PackedVector2Array([
		Vector2(lx - half_bottom, base_y), Vector2(lx + half_bottom, base_y),
		Vector2(lx + half_top, base_y - tower_h), Vector2(lx - half_top, base_y - tower_h)]), Color(0.05, 0.09, 0.15))
	for stripe in 3:
		var f0 := 0.12 + stripe * 0.28
		var f1 := f0 + 0.1
		var y0 := base_y - tower_h * f0
		var y1 := base_y - tower_h * f1
		var hw0 := lerpf(half_bottom, half_top, f0)
		var hw1 := lerpf(half_bottom, half_top, f1)
		draw_colored_polygon(PackedVector2Array([
			Vector2(lx - hw0, y0), Vector2(lx + hw0, y0), Vector2(lx + hw1, y1), Vector2(lx - hw1, y1)]), Color(0.12, 0.4, 0.5, 0.9))
	var lamp := Vector2(lx, base_y - tower_h - h * 0.02)
	draw_rect(Rect2(lamp.x - half_top - 4, lamp.y + h * 0.012, half_top * 2 + 8, 6), Color(0.04, 0.07, 0.12))
	draw_colored_polygon(PackedVector2Array([
		Vector2(lamp.x - half_top, lamp.y), Vector2(lamp.x + half_top, lamp.y), Vector2(lamp.x, lamp.y - h * 0.03)]), Color(0.04, 0.07, 0.12))

	# Beam: swings like a rotating lamp seen from the side (width follows cos of its angle).
	var angle := _t * 0.7
	var reach := cos(angle)
	var beam_len := w * 0.95 * absf(reach)
	var dir := signf(reach)
	var spread := 26.0 + 40.0 * absf(reach)
	var alpha := 0.28 * absf(reach) + 0.04
	var tip_a := lamp + Vector2(dir * beam_len, -spread)
	var tip_b := lamp + Vector2(dir * beam_len, spread)
	draw_polygon(PackedVector2Array([lamp, tip_a, tip_b]),
		PackedColorArray([Color(1.0, 0.85, 0.5, alpha), Color(1.0, 0.85, 0.5, 0.0), Color(1.0, 0.85, 0.5, 0.0)]))
	var pulse := 0.8 + 0.2 * sin(_t * 3.0)
	draw_circle(lamp, 26.0, Color(1.0, 0.85, 0.5, 0.12 * pulse))
	draw_circle(lamp, 9.0, Color(1.0, 0.92, 0.65, 0.95))
