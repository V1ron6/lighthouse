extends CharacterBody3D
## First-person walker for the lighthouse interior. WASD or arrows to move, mouse to look
## (click to capture, Esc to release). On a phone, `touch` (joystick and look area) is used.

const Keybinds := preload("res://scripts/keybinds.gd")

const SPEED := 4.2
const EYE_HEIGHT := 1.6

var touch = null
var enabled := true
## Stage 109: sitting in a chair or on a bench. You can look round but not walk.
var seated := false
var head: Node3D
var camera: Camera3D
var _has_touchscreen := false


func _ready() -> void:
	_has_touchscreen = DisplayServer.is_touchscreen_available()
	add_to_group("player")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.4
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.9, 0.0)
	add_child(shape)
	head = Node3D.new()
	head.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	add_child(head)
	camera = Camera3D.new()
	camera.fov = 75.0
	camera.current = true
	head.add_child(camera)


func _unhandled_input(event: InputEvent) -> void:
	if _has_touchscreen or not enabled:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look((event as InputEventMouseMotion).relative * 0.0025 * Quality.mouse_sens)


func _look(delta: Vector2) -> void:
	rotate_y(-delta.x)
	head.rotation.x = clampf(head.rotation.x - delta.y, -1.3, 1.3)


## Sit down (the camera drops) or stand up again.
func set_seated(on: bool) -> void:
	seated = on
	if head != null:
		head.position.y = 1.1 if on else EYE_HEIGHT
	velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if not enabled:
		velocity = Vector3.ZERO
		return
	if touch != null:
		_look(touch.consume_look() * 0.004)
	if seated:
		velocity = Vector3.ZERO
		return
	var input := Vector2.ZERO
	input.x = float(Keybinds.held("right") or Input.is_key_pressed(KEY_RIGHT)) - float(Keybinds.held("left") or Input.is_key_pressed(KEY_LEFT))
	input.y = float(Keybinds.held("back") or Input.is_key_pressed(KEY_DOWN)) - float(Keybinds.held("forward") or Input.is_key_pressed(KEY_UP))
	if touch != null:
		input += touch.move_vector
	input = input.limit_length(1.0)
	var direction := (transform.basis * Vector3(input.x, 0.0, input.y))
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	velocity.y = -2.0 if is_on_floor() else velocity.y - 20.0 * delta
	move_and_slide()
