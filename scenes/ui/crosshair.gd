extends Control
## Aim reticle in the middle of the screen, a different shape per weapon, plus hit and
## kill markers. Kicks outward when you fire. Hidden while a panel is up.

const STYLES := ["energy_rifle", "scatter_blaster", "pulse_carbine", "plasma_cannon", "arc_launcher", "machete", "aircraft"]

var _style := "energy_rifle"
var _color := Color(0.3, 0.88, 1.0)
var _spread := 0.0
var _kick := 0.0
var _hit := 0.0
var _kill := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.hit_landed.connect(func(): _hit = 1.0)
	EventBus.enemy_killed.connect(func(_type): _kill = 1.0)


## `weapon_id` is a weapon id, or "aircraft".
func set_weapon(weapon_id: String, color: Color = Color(0.3, 0.88, 1.0), spread: float = 0.0) -> void:
	_style = weapon_id if STYLES.has(weapon_id) else "energy_rifle"
	_color = color
	_spread = spread
	queue_redraw()


func kick() -> void:
	_kick = 1.0


func _process(delta: float) -> void:
	_kick = maxf(0.0, _kick - delta * 6.0)
	_hit = maxf(0.0, _hit - delta * 5.0)
	_kill = maxf(0.0, _kill - delta * 2.5)
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var line := Color(_color.r, _color.g, _color.b, 0.9)
	var gap := 6.0 + _kick * 7.0
	match _style:
		"scatter_blaster":
			var r := 26.0 + _spread * 160.0 + _kick * 10.0
			for i in 4:
				var a := i * TAU / 4.0 + PI * 0.25
				draw_arc(c, r, a - 0.5, a + 0.5, 12, line, 3.0)
			draw_circle(c, 2.0, line)
		"pulse_carbine":
			for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_line(c + dir * (gap + 2.0), c + dir * (gap + 12.0), line, 2.0)
		"plasma_cannon":
			var r := 20.0 + _kick * 8.0
			draw_arc(c, r, 0.0, TAU, 40, line, 2.5)
			for i in 4:
				var a := i * TAU / 4.0 + PI * 0.25
				var d := Vector2.from_angle(a)
				draw_line(c + d * (r + 4.0), c + d * (r + 14.0), line, 3.0)
			draw_circle(c, 3.0, line)
		"arc_launcher":
			for i in 3:
				var a := -PI * 0.5 + i * TAU / 3.0
				var d := Vector2.from_angle(a)
				draw_line(c + d * (gap + 4.0), c + d * (gap + 16.0), line, 3.0)
			draw_circle(c, 2.0, line)
		"machete":
			draw_circle(c, 3.0, line)
			draw_arc(c, 14.0, -PI * 0.8, -PI * 0.2, 10, line, 2.0)
			draw_arc(c, 14.0, PI * 0.2, PI * 0.8, 10, line, 2.0)
		"aircraft":
			draw_arc(c, 22.0, 0.0, TAU, 40, line, 2.0)
			draw_circle(c, 2.5, line)
			for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
				draw_line(c + dir * 22.0, c + dir * 34.0, line, 2.0)
		_:
			draw_arc(c, gap + 3.0, 0.0, TAU, 28, Color(line.r, line.g, line.b, 0.55), 2.0)
			draw_circle(c, 2.0, line)
			for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_line(c + dir * (gap + 6.0), c + dir * (gap + 12.0), line, 2.0)

	if _hit > 0.0:
		var hit_color := Color(1.0, 1.0, 1.0, _hit)
		for corner in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + corner * 10.0, c + corner * 18.0, hit_color, 3.0)
	if _kill > 0.0:
		var kill_color := Color(1.0, 0.25, 0.25, _kill)
		var reach := 14.0 + (1.0 - _kill) * 10.0
		for corner in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + corner * reach, c + corner * (reach + 12.0), kill_color, 4.0)
