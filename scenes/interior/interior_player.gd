extends CharacterBody3D
## First-person walker for the lighthouse interior. WASD or arrows to move, mouse to look
## (click to capture, Esc to release). On a phone, `touch` (joystick and look area) is used.

const Keybinds := preload("res://scripts/keybinds.gd")

const SPEED := 4.2
const SPRINT_SPEED := 6.6
const CROUCH_SPEED := 2.2
const EYE_HEIGHT := 1.6
const CROUCH_EYE := 1.05
const STAMINA_DRAIN := 0.22
const STAMINA_REGEN := 0.16
const STEP_LENGTH := 2.1

var touch = null
var enabled := true
## Stage 109: sitting in a chair or on a bench. You can look round but not walk.
var seated := false
## Stage 110: stamina (0 to 1) drains while sprinting; crouching makes you slow and low.
var stamina := 1.0
var sprinting := false
var crouching := false
var head: Node3D
var camera: Camera3D
var _has_touchscreen := false
var _eye := EYE_HEIGHT
var _bob := 0.0
var _step_dist := 0.0
var _shake := 0.0
var _winded := false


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
		head.position.y = 1.1 if on else _eye
	velocity = Vector3.ZERO


## A short camera shake (a hit on the base, a blast).
func shake(strength: float) -> void:
	_shake = maxf(_shake, clampf(strength, 0.0, 1.0))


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
	var moving := input.length() > 0.1
	crouching = Keybinds.held("crouch")
	if stamina <= 0.02:
		_winded = true
	elif stamina > 0.3:
		_winded = false
	sprinting = Keybinds.held("sprint") and moving and not crouching and not _winded and input.y <= 0.1
	var speed := SPEED
	if sprinting:
		speed = SPRINT_SPEED
		stamina = maxf(0.0, stamina - STAMINA_DRAIN * delta)
	else:
		stamina = minf(1.0, stamina + STAMINA_REGEN * (0.5 if moving else 1.0) * delta)
		if crouching:
			speed = CROUCH_SPEED
	var direction := (transform.basis * Vector3(input.x, 0.0, input.y))
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = -2.0 if is_on_floor() else velocity.y - 20.0 * delta
	move_and_slide()
	_feel(delta, moving, speed)


## Head bob, footsteps, the crouch dip, the sprint FOV kick and camera shake.
func _feel(delta: float, moving: bool, speed: float) -> void:
	var target_eye := CROUCH_EYE if crouching else EYE_HEIGHT
	_eye = lerpf(_eye, target_eye, minf(1.0, delta * 10.0))
	var flat := Vector2(velocity.x, velocity.z).length()
	var bob_y := 0.0
	var sway := 0.0
	if moving and is_on_floor() and flat > 0.5:
		_bob += flat * delta * 2.6
		bob_y = sin(_bob * 2.0) * (0.035 if sprinting else 0.02)
		sway = sin(_bob) * (0.02 if sprinting else 0.01)
		_step_dist += flat * delta
		var stride := STEP_LENGTH * (0.8 if sprinting else (1.4 if crouching else 1.0))
		if _step_dist >= stride:
			_step_dist = 0.0
			Sfx.play("step", -14.0 if crouching else (-6.0 if sprinting else -10.0))
	else:
		_step_dist = 0.0
	var jitter := Vector3.ZERO
	if _shake > 0.01:
		jitter = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake * 0.05
		_shake = maxf(0.0, _shake - delta * 1.6)
	head.position = Vector3(sway, _eye + bob_y, 0.0) + jitter
	camera.fov = lerpf(camera.fov, 84.0 if sprinting else 75.0, minf(1.0, delta * 8.0))
	camera.rotation.z = lerpf(camera.rotation.z, -sway * 1.5, minf(1.0, delta * 8.0))
