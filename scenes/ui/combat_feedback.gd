extends CanvasLayer
## Combat feedback (Stage 97): a hit marker on the crosshair when a shot lands, and a kill-streak
## call-out ("Double kill", "Triple kill", ...) when aliens fall in quick succession.

const STREAK_WINDOW := 4.0
const CALLS := {2: "DOUBLE KILL", 3: "TRIPLE KILL", 4: "MULTI KILL", 5: "RAMPAGE", 7: "UNSTOPPABLE", 10: "LEGENDARY"}

const Keybinds := preload("res://scripts/keybinds.gd")

var _marker: Label
var _gadgets: Label
var _call: Label
var _marker_t := 0.0
var _call_t := 0.0
var _streak := 0
var _window := 0.0


func _ready() -> void:
	layer = 5
	_marker = Label.new()
	_marker.text = "x"
	_marker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_marker.offset_left = -30.0
	_marker.offset_right = 30.0
	_marker.offset_top = -30.0
	_marker.offset_bottom = 30.0
	_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_marker.add_theme_font_size_override("font_size", 40)
	_marker.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.modulate.a = 0.0
	add_child(_marker)
	_call = Label.new()
	_call.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_call.offset_left = -300.0
	_call.offset_right = 300.0
	_call.offset_top = 150.0
	_call.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_call.add_theme_font_size_override("font_size", 40)
	_call.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
	_call.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_call.add_theme_constant_override("outline_size", 8)
	_call.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call.modulate.a = 0.0
	add_child(_call)
	_gadgets = Label.new()
	_gadgets.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_gadgets.offset_left = -300.0
	_gadgets.offset_right = -18.0
	_gadgets.offset_top = -92.0
	_gadgets.offset_bottom = -52.0
	_gadgets.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gadgets.add_theme_font_size_override("font_size", 18)
	_gadgets.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_gadgets.add_theme_constant_override("outline_size", 5)
	_gadgets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gadgets)
	EventBus.hit_landed.connect(_on_hit)
	EventBus.enemy_killed.connect(_on_kill)


func _on_hit() -> void:
	_marker_t = 0.18
	_marker.modulate = Color(1, 1, 1, 1)


func _on_kill(_enemy_type: String) -> void:
	_marker_t = 0.3
	_marker.modulate = Color(1.0, 0.4, 0.3, 1.0)
	_streak = _streak + 1 if _window > 0.0 else 1
	_window = STREAK_WINDOW
	if CALLS.has(_streak):
		_call.text = str(CALLS[_streak])
		_call_t = 1.8
		Music.bump(0.1)


func _process(delta: float) -> void:
	_gadgets.text = "[%s] Grenade x%d    [%s] EMP x%d" % [Keybinds.label("grenade"), GameManager.gadget_count("grenade"), Keybinds.label("emp"), GameManager.gadget_count("emp")]
	_window = maxf(0.0, _window - delta)
	if _marker_t > 0.0:
		_marker_t -= delta
		_marker.modulate.a = clampf(_marker_t / 0.18, 0.0, 1.0)
	if _call_t > 0.0:
		_call_t -= delta
		_call.modulate.a = clampf(_call_t / 0.6, 0.0, 1.0)
