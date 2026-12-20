extends Node
## Gamepad support (replaces the old on-screen touch controls; the game is PC only).
##
## It has the same shape the touch controls had, so the player, aircraft and cars read it as their
## `touch`: left stick = move (and fly: roll and pitch, or drive), right stick = look (and the
## aircraft throttle), right trigger = fire, left trigger = zoom in. Every button is remappable on
## the controls screen (Keybinds): a press is turned into a press of whatever key that action is
## bound to, so all the existing key code just works.

const Keybinds := preload("res://scripts/keybinds.gd")

const DEADZONE := 0.22
## How fast a fully tilted right stick turns the view, in the same units as mouse pixels per second.
const LOOK_SPEED := 720.0

var move_vector := Vector2.ZERO   ## Left stick; x right, y positive is backward.
var fire_held := false
var aim_held := false
var throttle_axis := 0.0          ## Right stick up is +1 (aircraft throttle).
var brake_held := false
## True while a screen takes the buttons itself (the controls screen, to bind them).
var suspended := false

var _look := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _device() -> int:
	var pads := Input.get_connected_joypads()
	return int(pads[0]) if not pads.is_empty() else -1


func _stick(pad: int, axis_x: JoyAxis, axis_y: JoyAxis, curve: float) -> Vector2:
	var raw := Vector2(Input.get_joy_axis(pad, axis_x), Input.get_joy_axis(pad, axis_y))
	var length := raw.length()
	if length < DEADZONE:
		return Vector2.ZERO
	var scaled := minf((length - DEADZONE) / (1.0 - DEADZONE), 1.0)
	return raw / length * pow(scaled, curve)


func _process(_delta: float) -> void:
	var pad := _device()
	if pad < 0 or suspended:
		move_vector = Vector2.ZERO
		_look = Vector2.ZERO
		throttle_axis = 0.0
		fire_held = false
		aim_held = false
		return
	move_vector = _stick(pad, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, 1.0)
	_look = _stick(pad, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, 1.6)
	throttle_axis = -_look.y
	fire_held = Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) > 0.4
	aim_held = Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT) > 0.4


## Look movement for one physics frame, in mouse pixels (the same call the touch screen had).
func consume_look() -> Vector2:
	return _look * LOOK_SPEED * get_physics_process_delta_time()


func _input(event: InputEvent) -> void:
	var button := event as InputEventJoypadButton
	if button == null or suspended:
		return
	if button.pressed:
		_focus_menu()
	var action := Keybinds.pad_action(button.button_index)
	if action == "":
		return
	var code := Keybinds.key(action)
	if code <= 0:
		return
	var press := InputEventKey.new()
	press.keycode = code as Key
	press.physical_keycode = code as Key
	press.pressed = button.pressed
	Input.parse_input_event(press)


## In a menu (the game paused, or no player in the scene) nothing has focus until a button is
## pressed on the pad: give it to the first button of the topmost panel so the d-pad and A work.
func _focus_menu() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return
	if get_viewport().gui_get_focus_owner() != null:
		return
	if not get_tree().paused and not get_tree().get_nodes_in_group("player").is_empty():
		return
	var found: Array[Button] = []
	_collect(get_tree().root, found)
	if found.is_empty():
		return
	var last: Button = found[found.size() - 1]
	var panel: Node = last.get_parent()
	if panel != null and panel.get_parent() != null:
		panel = panel.get_parent()
	for candidate in found:
		if panel != null and panel.is_ancestor_of(candidate):
			candidate.grab_focus()
			return
	found[0].grab_focus()


func _collect(node: Node, out: Array[Button]) -> void:
	var control := node as Control
	if control != null and not control.is_visible_in_tree():
		return
	var button := node as Button
	if button != null and not button.disabled and button.focus_mode != Control.FOCUS_NONE:
		out.append(button)
	for child in node.get_children():
		_collect(child, out)
