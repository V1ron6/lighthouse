extends Control
## Minimap shown while flying or driving. Heading-up: the top of the map is where the craft
## points. Shows the lighthouse, the fence, the aircraft stand, motor pool and starport, and the
## colonies (cyan = standing, red = lost). Anything off the map is pinned to the rim as an arrow,
## so home and every colony can be found from anywhere. M changes the zoom.

const Keybinds := preload("res://scripts/keybinds.gd")

const SIZE := 210.0
const RANGES: Array[float] = [250.0, 800.0, 3000.0, 12000.0, 30000.0]
const CYAN := Color(0.3, 0.88, 1.0)
const RED := Color(1.0, 0.4, 0.35)

var craft: Node3D = null
var colonies: Array = []
var fence_centre := Vector3.ZERO
var fence_radius := 190.0
## Each: [Vector3 centre, Vector2 size (x, z)].
var blocks: Array = []
## Trade trucks (scenes/vehicles/convoy_truck.gd), drawn as small amber dots.
var traffic: Array = []
## World events: [{pos: Vector3, colour: Color, label: String}], filled by world_events.gd.
var markers: Array = []
var _zoom := 2


func _ready() -> void:
	dock("bottom")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## "top": small, top left, for walking (like a quest-map corner). "bottom": full size, bottom left.
func dock(where: String) -> void:
	anchor_left = 0.0
	anchor_right = 0.0
	if where == "top":
		scale = Vector2(0.72, 0.72)
		anchor_top = 0.0
		anchor_bottom = 0.0
		offset_left = 20.0
		offset_right = 20.0 + SIZE
		offset_top = 16.0
		offset_bottom = 16.0 + SIZE + 28.0
	else:
		scale = Vector2.ONE
		anchor_top = 1.0
		anchor_bottom = 1.0
		offset_left = 20.0
		offset_right = 20.0 + SIZE
		offset_top = -SIZE - 48.0
		offset_bottom = -20.0


func set_craft(node: Node3D) -> void:
	craft = node
	visible = node != null
	queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo:
		if Keybinds.matches(int((event as InputEventKey).keycode), "map"):
			cycle_zoom()


func cycle_zoom() -> void:
	_zoom = (_zoom + 1) % RANGES.size()


## World position -> map position (centre of the map is the craft; up is its heading).
func _to_map(world: Vector3, centre: Vector3, fwd: Vector2, right: Vector2, scale_px: float) -> Vector2:
	var d := Vector2(world.x - centre.x, world.z - centre.z)
	return Vector2(d.dot(right), -d.dot(fwd)) * scale_px


func _draw() -> void:
	if craft == null:
		return
	var radius := SIZE * 0.5
	var mid := Vector2(radius, radius)
	var span := RANGES[_zoom]
	var scale_px := radius / span
	var basis := craft.global_transform.basis
	var fwd := Vector2(-basis.z.x, -basis.z.z)
	if fwd.length() < 0.05:
		fwd = Vector2(-basis.y.x, -basis.y.z)
	fwd = fwd.normalized() if fwd.length() > 0.001 else Vector2(0.0, -1.0)
	var right := Vector2(-fwd.y, fwd.x)
	var centre := craft.global_position

	draw_circle(mid, radius, Color(0.02, 0.05, 0.09, 0.78))
	draw_arc(mid, radius * 0.5, 0.0, TAU, 40, Color(0.3, 0.88, 1.0, 0.18), 1.0)
	draw_arc(mid, radius - 1.0, 0.0, TAU, 64, Color(0.3, 0.88, 1.0, 0.7), 2.0)
	draw_line(mid + Vector2(0.0, -radius * 0.5), mid + Vector2(0.0, radius * 0.5), Color(0.3, 0.88, 1.0, 0.1), 1.0)
	draw_line(mid + Vector2(-radius * 0.5, 0.0), mid + Vector2(radius * 0.5, 0.0), Color(0.3, 0.88, 1.0, 0.1), 1.0)
	_draw_extras(mid, radius)

	# Fence ring (only the parts inside the map).
	var ring_pts := PackedVector2Array()
	for i in 73:
		var a := TAU * float(i) / 72.0
		var wp := fence_centre + Vector3(cos(a), 0.0, sin(a)) * fence_radius
		ring_pts.append(_to_map(wp, centre, fwd, right, scale_px))
	for i in 72:
		var p0 := ring_pts[i]
		var p1 := ring_pts[i + 1]
		if p0.length() < radius - 2.0 and p1.length() < radius - 2.0:
			draw_line(mid + p0, mid + p1, Color(0.3, 0.88, 1.0, 0.45), 1.5)

	# Buildings.
	for block in blocks:
		var b_centre: Vector3 = block[0]
		var b_size: Vector2 = block[1]
		var p := _to_map(b_centre, centre, fwd, right, scale_px)
		if p.length() < radius - 4.0:
			var half := maxf(2.0, maxf(b_size.x, b_size.y) * scale_px * 0.5)
			draw_rect(Rect2(mid + p - Vector2(half, half), Vector2(half, half) * 2.0), Color(0.55, 0.62, 0.72, 0.8))

	# Trade traffic.
	for truck in traffic:
		var tp := _to_map((truck as Node3D).global_position, centre, fwd, right, scale_px)
		if tp.length() < radius - 4.0:
			draw_rect(Rect2(mid + tp - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(1.0, 0.75, 0.25))

	# Colonies.
	var font := ThemeDB.fallback_font
	for entry in colonies:
		var colony_pos: Vector3 = entry["pos"]
		var fallen: bool = bool(entry["fallen"])
		var colour := RED if fallen else CYAN
		var p := _to_map(colony_pos, centre, fwd, right, scale_px)
		if p.length() < radius - 6.0:
			var pts := PackedVector2Array([mid + p + Vector2(0, -6), mid + p + Vector2(6, 0), mid + p + Vector2(0, 6), mid + p + Vector2(-6, 0)])
			draw_colored_polygon(pts, colour)
			draw_string(font, mid + p + Vector2(8.0, 4.0), String(entry["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, colour)
		else:
			_edge_arrow(mid, radius, p, colour, 6.0)

	# World-event markers: a pulsing ring, or an arrow on the rim when off the map.
	var blink := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * 5.0)
	for marker in markers:
		var mc: Color = marker["colour"]
		var mp := _to_map(marker["pos"], centre, fwd, right, scale_px)
		if mp.length() < radius - 8.0:
			draw_arc(mid + mp, 5.0 + 3.0 * blink, 0.0, TAU, 16, mc, 2.0)
			draw_circle(mid + mp, 2.5, mc)
			draw_string(font, mid + mp + Vector2(9.0, 4.0), String(marker["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, mc)
		else:
			_edge_arrow(mid, radius, mp, mc, 7.0)

	# Home (the lighthouse) is always shown: a ring on the map, or an arrow on the rim.
	var home := _to_map(Vector3.ZERO, centre, fwd, right, scale_px)
	if home.length() < radius - 8.0:
		draw_circle(mid + home, 6.0, Color(1.0, 0.85, 0.4))
		draw_arc(mid + home, 10.0, 0.0, TAU, 20, Color(1.0, 0.85, 0.4, 0.8), 2.0)
	else:
		_edge_arrow(mid, radius, home, Color(1.0, 0.85, 0.4), 9.0)

	# Pulsing glow around the craft marker.
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * 3.0)
	draw_arc(mid, 11.0 + 5.0 * pulse, 0.0, TAU, 28, Color(0.3, 0.88, 1.0, 0.55 - 0.4 * pulse), 2.0)
	draw_arc(mid, 11.0, 0.0, TAU, 28, Color(0.3, 0.88, 1.0, 0.25), 1.0)
	# The craft, pointing up, and north on the rim.
	draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -8), mid + Vector2(6, 7), mid + Vector2(0, 4), mid + Vector2(-6, 7)]), Color(1, 1, 1))
	var north := Vector2(0.0, -1.0)
	var north_screen := Vector2(north.dot(right), -north.dot(fwd))
	draw_string(font, mid + north_screen * (radius - 12.0) + Vector2(-4.0, 5.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.8))

	var dist := Vector2(centre.x, centre.z).length()
	var dist_text := "%d m" % int(dist) if dist < 1000.0 else "%.1f km" % (dist / 1000.0)
	var range_text := "%d m" % int(span) if span < 1000.0 else "%d km" % int(span / 1000.0)
	draw_string(font, Vector2(0.0, SIZE + 18.0), "HOME %s   range %s  [M]" % [dist_text, range_text], HORIZONTAL_ALIGNMENT_CENTER, SIZE, 13, Color(1.0, 0.9, 0.6))


## Blue grid inside the disc, faint broken rings outside it, compass ticks and zoom dots.
func _draw_extras(mid: Vector2, radius: float) -> void:
	var grid := Color(0.3, 0.88, 1.0, 0.07)
	for k in [-0.75, -0.5, -0.25, 0.25, 0.75]:
		var off: float = float(k) * radius
		var half := sqrt(maxf(0.0, radius * radius - off * off))
		draw_line(mid + Vector2(off, -half), mid + Vector2(off, half), grid, 1.0)
		draw_line(mid + Vector2(-half, off), mid + Vector2(half, off), grid, 1.0)
	# Faint outer rings, each broken into arcs with gaps.
	var ring_col := Color(0.3, 0.88, 1.0, 0.16)
	for ring in 2:
		var r := radius + 7.0 + 7.0 * float(ring)
		var start := 0.6 * float(ring)
		for seg in 4:
			var a0 := start + TAU * float(seg) / 4.0
			draw_arc(mid, r, a0, a0 + TAU / 4.0 * 0.6, 14, ring_col, 1.0)
	# Compass ticks on the rim.
	for i in 12:
		var a := TAU * float(i) / 12.0
		var dir := Vector2(sin(a), -cos(a))
		var tick := 7.0 if i % 3 == 0 else 3.0
		draw_line(mid + dir * (radius - 1.0), mid + dir * (radius - 1.0 - tick), Color(0.3, 0.88, 1.0, 0.6), 1.0)
	# Zoom dots (one per range, the current one lit), bottom right of the disc.
	for i in RANGES.size():
		var c := Vector2(SIZE - 4.0 - 10.0 * float(RANGES.size() - 1 - i), SIZE + 8.0)
		if i == _zoom:
			draw_circle(c, 3.5, Color(1.0, 0.85, 0.4))
		else:
			draw_arc(c, 3.0, 0.0, TAU, 12, Color(0.3, 0.88, 1.0, 0.6), 1.0)


## A small arrow on the rim pointing toward something off the map.
func _edge_arrow(mid: Vector2, radius: float, p: Vector2, colour: Color, size_px: float) -> void:
	var dir := p.normalized()
	var tip := mid + dir * (radius - 3.0)
	var side := Vector2(-dir.y, dir.x)
	var base := tip - dir * size_px * 1.6
	draw_colored_polygon(PackedVector2Array([tip, base + side * size_px * 0.7, base - side * size_px * 0.7]), colour)
