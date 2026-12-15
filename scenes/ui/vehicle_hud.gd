extends Control
## Racing-style cockpit HUD for every craft the player drives or flies: a speed dial with a big
## number (bottom right), a segmented throttle / hull bar (bottom centre), altitude, heading and
## flight time (top right) and the current objectives under them. The minimap sits bottom left.
## Set `craft` (null to hide) and, from the level, `objectives` (a list of short lines).

const AircraftScript := preload("res://scenes/vehicles/aircraft.gd")
const Keybinds := preload("res://scripts/keybinds.gd")

const CYAN := Color(0.3, 0.88, 1.0)
const ORANGE := Color(1.0, 0.5, 0.25)
const RED := Color(1.0, 0.25, 0.2)
const PANEL := Color(0.03, 0.05, 0.09, 0.72)
const DIAL_START := 135.0
const DIAL_SWEEP := 270.0
const COMPASS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

var craft: Node3D = null
var objectives: Array = []
var _time := 0.0
var _max_kmh := 160.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func set_craft(node: Node3D) -> void:
	craft = node
	visible = node != null
	_time = 0.0
	objectives = []
	if node != null:
		_max_kmh = _dial_max(node)
	queue_redraw()


func _process(delta: float) -> void:
	if craft == null or not is_instance_valid(craft):
		return
	_time += delta
	queue_redraw()


## Top of the dial: a multiple of 40 a little above the craft's real top speed.
func _dial_max(node: Node3D) -> float:
	var spec: Dictionary = node.get("spec")
	var kind := str(spec.get("kind", "jet"))
	if kind == "car":
		return maxf(80.0, ceilf(float(spec.get("speed", 30.0)) * 3.6 * 1.2 / 40.0) * 40.0)
	if kind == "heli":
		return 400.0
	return 960.0


func _draw() -> void:
	if craft == null or not is_instance_valid(craft):
		return
	_draw_dial()
	_draw_bar()
	_draw_info()
	_draw_objectives()
	var warning := str(craft.get("_warning"))
	if warning != "":
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(0.0, size.y * 0.66), "!! " + warning.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, RED)


func _text(pos: Vector2, text: String, font_size: int, colour: Color, width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, align as HorizontalAlignment, width, font_size, colour)


func _box(rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	draw_rect(rect, Color(1, 1, 1, 0.22), false, 1.5)
	draw_rect(Rect2(rect.position, Vector2(4.0, rect.size.y)), CYAN)


func _speed_kmh() -> float:
	return float(craft.call("speed_kmh"))


func _draw_dial() -> void:
	var radius := 124.0
	var centre := Vector2(size.x - 160.0, size.y - 160.0)
	draw_circle(centre, radius, Color(0.02, 0.04, 0.08, 0.62))
	draw_arc(centre, radius, 0.0, TAU, 72, Color(1, 1, 1, 0.35), 2.0)
	var start := deg_to_rad(DIAL_START)
	var sweep := deg_to_rad(DIAL_SWEEP)
	for i in 33:
		var a := start + sweep * float(i) / 32.0
		var dir := Vector2(cos(a), sin(a))
		var major := i % 4 == 0
		var hot := float(i) / 32.0 >= 0.8
		var col := RED if hot else Color(1, 1, 1, 0.9 if major else 0.45)
		draw_line(centre + dir * (radius - 8.0), centre + dir * (radius - (22.0 if major else 15.0)), col, 3.0 if major else 1.5)
		if major:
			var label := str(int(_max_kmh * float(i) / 32.0))
			_text(centre + dir * (radius - 40.0) + Vector2(-24.0, 6.0), label, 15, col, 48.0, HORIZONTAL_ALIGNMENT_CENTER)
	var fraction := clampf(_speed_kmh() / _max_kmh, 0.0, 1.0)
	if fraction > 0.01:
		draw_arc(centre, radius - 14.0, start, start + sweep * fraction, 48, RED if fraction > 0.85 else Color(1, 1, 1, 0.95), 5.0)
	_text(centre + Vector2(-60.0, 18.0), str(int(_speed_kmh())), 60, Color(1, 1, 1), 120.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text(centre + Vector2(-60.0, 42.0), "km/h", 17, Color(1, 1, 1, 0.75), 120.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text(centre + Vector2(-60.0, 84.0), _gear_text(), 34, CYAN, 120.0, HORIZONTAL_ALIGNMENT_CENTER)
	# Assist flags on the left of the dial (like ABS / TCS / STM).
	var flags := [
		["ASSIST", bool(AircraftScript.settings["assist"])],
		["AUTO-LAND", bool(AircraftScript.settings["land"])],
		["BRAKE", Keybinds.held("brake") or Keybinds.held("back")],
	]
	for i in flags.size():
		var flag: Array = flags[i]
		_text(Vector2(centre.x - radius - 100.0, centre.y + 20.0 + 22.0 * float(i)), str(flag[0]), 15, Color(1, 1, 1, 0.95 if bool(flag[1]) else 0.3), 90.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _gear_text() -> String:
	var spec: Dictionary = craft.get("spec")
	if str(spec.get("kind", "")) == "car":
		var velocity: Vector3 = craft.get("vel")
		var forward: Vector3 = -craft.global_transform.basis.z
		if velocity.length() < 0.8:
			return "N"
		return "R" if velocity.dot(forward) < -0.5 else "D"
	return "%d%%" % int(clampf(float(craft.get("throttle")), 0.0, 1.0) * 100.0)


func _draw_bar() -> void:
	var seg := Vector2(28.0, 14.0)
	var gap := 5.0
	var per_side := 6
	var side_w := float(per_side) * (seg.x + gap)
	var y := size.y - 58.0
	var left_x := size.x * 0.5 - 22.0 - side_w
	var right_x := size.x * 0.5 + 22.0
	var throttle_n := roundi(clampf(absf(float(craft.get("throttle"))), 0.0, 1.0) * float(per_side))
	var hull_f := clampf(float(craft.get("hull")) / maxf(float(craft.get("max_hull")), 1.0), 0.0, 1.0)
	var hull_n := ceili(hull_f * float(per_side))
	var hull_col := RED if hull_f < 0.3 else ORANGE
	for i in per_side:
		var lit_t := i < throttle_n
		draw_rect(Rect2(Vector2(left_x + float(i) * (seg.x + gap), y), seg), Color(0.2, 0.45, 1.0, 1.0) if lit_t else Color(1, 1, 1, 0.12))
		var lit_h := i >= per_side - hull_n
		draw_rect(Rect2(Vector2(right_x + float(i) * (seg.x + gap), y), seg), hull_col if lit_h else Color(1, 1, 1, 0.12))
	draw_rect(Rect2(Vector2(size.x * 0.5 - 7.0, y), Vector2(14.0, 14.0)), Color(1, 1, 1, 0.8))
	_text(Vector2(left_x, y + 36.0), "THROTTLE", 15, Color(1, 1, 1, 0.8), side_w, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(right_x, y + 36.0), "HULL  %d" % int(craft.get("hull")), 15, Color(1, 1, 1, 0.8), side_w, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(size.x * 0.5 - 60.0, y + 36.0), str(craft.get("display_name")).to_upper(), 14, CYAN, 120.0, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_info() -> void:
	var rect := Rect2(Vector2(size.x - 292.0, 90.0), Vector2(272.0, 88.0))
	_box(rect)
	var forward: Vector3 = -craft.global_transform.basis.z
	var bearing := fposmod(rad_to_deg(atan2(forward.x, -forward.z)), 360.0)
	var minutes := floori(_time / 60.0)
	_text(rect.position + Vector2(16.0, 24.0), "TIME", 14, Color(1, 1, 1, 0.6))
	_text(rect.position + Vector2(100.0, 24.0), "%02d:%06.3f" % [minutes, fposmod(_time, 60.0)], 20, Color(1, 1, 1))
	_text(rect.position + Vector2(16.0, 50.0), "ALT", 14, Color(1, 1, 1, 0.6))
	_text(rect.position + Vector2(100.0, 50.0), "%d m" % int(craft.global_position.y), 20, CYAN)
	_text(rect.position + Vector2(16.0, 76.0), "HEADING", 14, Color(1, 1, 1, 0.6))
	_text(rect.position + Vector2(100.0, 76.0), "%03d  %s" % [int(bearing), COMPASS[int(round(bearing / 45.0)) % 8]], 20, Color(1, 1, 1))


func _draw_objectives() -> void:
	if objectives.is_empty():
		return
	var rect := Rect2(Vector2(size.x - 420.0, 192.0), Vector2(400.0, 38.0 + 24.0 * float(objectives.size())))
	_box(rect)
	_text(rect.position + Vector2(16.0, 24.0), "OBJECTIVES", 14, Color(1, 1, 1, 0.6))
	for i in objectives.size():
		var y := rect.position.y + 50.0 + 24.0 * float(i)
		var x := rect.position.x + 22.0
		if i == 0:
			draw_colored_polygon(PackedVector2Array([Vector2(x, y - 14.0), Vector2(x + 4.0, y - 8.0), Vector2(x + 10.0, y - 7.0), Vector2(x + 5.0, y - 3.0), Vector2(x + 6.0, y + 3.0), Vector2(x, y - 1.0), Vector2(x - 6.0, y + 3.0), Vector2(x - 5.0, y - 3.0), Vector2(x - 10.0, y - 7.0), Vector2(x - 4.0, y - 8.0)]), Color(0.7, 0.45, 1.0))
		else:
			draw_arc(Vector2(x, y - 6.0), 6.0, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.5)
		_text(Vector2(x + 18.0, y), str(objectives[i]), 15, Color(1, 1, 1, 0.92))
