extends CharacterBody3D
## First-person player.
## Desktop: WASD to move, mouse to look (click to capture, Esc to release),
##          left click or Space to fire.
## Gamepad: the Gamepad autoload is assigned to `touch` (sticks, triggers); buttons act as keys.

const Keybinds := preload("res://scripts/keybinds.gd")

signal died
signal health_changed(current: int, maximum: int)
signal weapon_changed(weapon_name: String)
signal weapon_heat_changed(heat: float, overheated: bool)

const RifleScript := preload("res://scenes/weapons/energy_rifle.gd")
const MacheteScript := preload("res://scenes/weapons/machete.gd")
const WeaponData := preload("res://data/weapon_data.gd")
const GrenadeScript := preload("res://scripts/grenade.gd")
const WaterKit := preload("res://scripts/water_kit.gd")

const SPEED := 6.0
const EYE_HEIGHT := 1.6
const CROUCH_EYE := 1.0
const SPRINT_MULT := 1.55
const CROUCH_MULT := 0.5
const BASE_FOV := 75.0
const MAX_PITCH := PI * 85.0 / 180.0
const MAX_HEALTH := 100

# Realistic movement (Stage 93). Speeds in m/s, accelerations in m/s squared.
const ACCEL := 42.0        ## ground: reach full speed in about a seventh of a second
const FRICTION := 36.0     ## ground: stop in about a sixth of a second
const AIR_ACCEL := 5.0     ## in the air you keep your momentum and can only nudge it
const JUMP_SPEED := 4.4    ## about 1 m high
const COYOTE_TIME := 0.12  ## you can still jump this long after walking off an edge
const FALL_SAFE := 9.0     ## landing faster than this hurts (about a 4 m drop)
const FALL_DAMAGE := 7.0   ## health lost per m/s over the safe speed
const STRIDE := 2.2        ## metres between footsteps

@export var mouse_sensitivity: float = 0.0025
@export var touch_sensitivity: float = 0.004

## Set by the level. Anything with move_vector, fire_held and consume_look().
var touch = null
## The active weapon (Variant on purpose, so its script members resolve at runtime).
var rifle = null
var weapons: Array = []
var _weapon_index := 0

var health: int = MAX_HEALTH
var head: Node3D
var camera: Camera3D

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _has_touchscreen := false
var _shake := 0.0
var _bob := 0.0
var _eye := EYE_HEIGHT
var _zoom := 0.0  ## 0 hip .. 1 aiming down (right mouse)
var _wet := 0.0   ## 0 on land .. 1 swimming (eased)
var _swimming := false
## Set by levels whose ground is built in code: if you ever fall through, you are put back on top.
var rescue_floor := false
var _wading := 0.0  ## 0 dry .. 1 water up to your chest
var _water_tint: ColorRect = null
var _swim_clock := 0.0
var _was_floor := true
var _coyote := 0.0
var _jump_buffer := 0.0
var _jump_was_down := false
var _land_dip := 0.0
var _step_dist := 0.0
var _look_accum := Vector2.ZERO
var _sway := Vector2.ZERO
var _torch: SpotLight3D = null
var _compass_layer: CanvasLayer = null
var _compass: Label = null


func _ready() -> void:
	_has_touchscreen = DisplayServer.is_touchscreen_available()
	_ensure_actions()
	add_to_group("player")

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.4
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.9, 0.0)
	add_child(shape)
	# Walk down slopes without bouncing, and slide off ones too steep to stand on.
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	floor_stop_on_slope = false

	head = Node3D.new()
	head.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	add_child(head)

	camera = Camera3D.new()
	camera.fov = BASE_FOV
	camera.current = true
	head.add_child(camera)

	_torch = SpotLight3D.new()
	_torch.spot_range = 30.0
	_torch.spot_angle = 30.0
	_torch.light_energy = 2.4
	_torch.visible = false
	camera.add_child(_torch)

	_build_compass()
	_build_weapons()
	_select_weapon(0)


## One node per owned weapon the current rank may use. The rifle is always available.
func _build_weapons() -> void:
	for id in GameManager.equipped_weapons():
		var wid := str(id)
		var weapon: Node3D
		if WeaponData.MELEE.has(wid):
			weapon = MacheteScript.new()
			weapon.configure(wid)
		else:
			weapon = RifleScript.new()
			weapon.configure(wid)
		weapon.exclude_rid = get_rid()
		weapon.heat_changed.connect(_on_weapon_heat.bind(weapon))
		weapon.fired.connect(_on_weapon_fired.bind(weapon))
		camera.add_child(weapon)
		weapon.visible = false
		weapon.set_physics_process(false)
		weapons.append(weapon)


func _select_weapon(index: int) -> void:
	if weapons.is_empty():
		return
	if rifle != null:
		rifle.trigger_held = false
		rifle.visible = false
		rifle.set_physics_process(false)
	_weapon_index = index % weapons.size()
	rifle = weapons[_weapon_index]
	rifle.visible = true
	rifle.set_physics_process(true)
	weapon_changed.emit(rifle.weapon_name)
	weapon_heat_changed.emit(rifle.heat, rifle.overheated)


func weapon_index() -> int:
	return _weapon_index


## A heading strip at the top of the screen. North is the way the hive lies (-Z on the map).
func _build_compass() -> void:
	_compass_layer = CanvasLayer.new()
	_compass_layer.layer = 3
	add_child(_compass_layer)
	_compass = Label.new()
	_compass.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_compass.offset_top = 6.0
	_compass.offset_left = -260.0
	_compass.offset_right = 260.0
	_compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compass.add_theme_font_size_override("font_size", 18)
	_compass.add_theme_color_override("font_color", Color(0.6, 0.95, 1.0, 0.85))
	_compass.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_compass.add_theme_constant_override("outline_size", 4)
	_compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_layer.add_child(_compass)


func _process(_delta: float) -> void:
	if _compass == null:
		return
	var shown: bool = camera != null and camera.current and is_physics_processing() and health > 0
	_compass_layer.visible = shown
	if not shown:
		return
	var forward := -global_transform.basis.z
	var heading := fposmod(rad_to_deg(atan2(forward.x, -forward.z)), 360.0)
	var letters := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
	var centre := int(round(heading / 15.0)) * 15
	var strip := ""
	for step in range(-4, 5):
		var angle := posmod(centre + step * 15, 360)
		strip += str(letters.get(angle, "·")).lpad(3).rpad(5)
	_compass.text = "%s\n▲ %03d°" % [strip, int(round(heading)) % 360]


func next_weapon() -> void:
	_select_weapon(_weapon_index + 1)


## Lobs a grenade or EMP charge forward and a little up.
func _throw(kind: String) -> void:
	if not GameManager.use_gadget(kind):
		Sfx.play("click", -6.0)
		return
	var charge: RigidBody3D = GrenadeScript.new()
	charge.kind = kind
	get_parent().add_child(charge)
	var forward := -camera.global_transform.basis.z
	charge.global_position = camera.global_position + forward * 0.8
	charge.linear_velocity = forward * 17.0 + Vector3.UP * 3.5 + Vector3(velocity.x, 0.0, velocity.z) * 0.5
	Sfx.play("click", -2.0)


func _on_weapon_heat(heat: float, overheated: bool, weapon: Node) -> void:
	if weapon == rifle:
		weapon_heat_changed.emit(heat, overheated)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("swap_weapon"):
		next_weapon()
	if Keybinds.hit(event, "grenade"):
		_throw("grenade")
	if Keybinds.hit(event, "emp"):
		_throw("emp")
	if Keybinds.hit(event, "flashlight") and _torch != null:
		_torch.visible = not _torch.visible
		Sfx.play("click", -8.0)
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k >= KEY_1 and k <= KEY_4 and k - KEY_1 < weapons.size():
			_select_weapon(k - KEY_1)
	if _has_touchscreen:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_rotate_view(motion.relative * mouse_sensitivity * Quality.mouse_sens)


func _physics_process(delta: float) -> void:
	if touch != null:
		_rotate_view(touch.consume_look() * touch_sensitivity)

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if touch != null:
		input += touch.move_vector
	input = input.limit_length(1.0)

	var direction := transform.basis * Vector3(input.x, 0.0, input.y)
	if rescue_floor and global_position.y < -25.0:
		global_position.y = 3.0
		velocity = Vector3.ZERO
	var depth := WaterKit.water_depth(global_position.x, global_position.z, global_position.y)
	# Up to your chest you wade (slower the deeper it gets); deeper than that you swim.
	if _swimming:
		_swimming = depth > WaterKit.SWIM_DEPTH - 0.25
	else:
		_swimming = depth > WaterKit.SWIM_DEPTH
	_wet = move_toward(_wet, 1.0 if _swimming else 0.0, delta * 3.0)
	_wading = clampf(depth / WaterKit.SWIM_DEPTH, 0.0, 1.0)
	var speed := SPEED * _speed_multiplier() * lerpf(1.0 - 0.4 * _wading, 0.4, _wet)
	# Momentum: speed builds and bleeds off instead of snapping. In the air it barely changes.
	var flat := Vector2(velocity.x, velocity.z)
	var want := Vector2(direction.x, direction.z) * speed
	var grip := FRICTION if want.length() < 0.05 else ACCEL
	if not is_on_floor() and not _swimming:
		grip = AIR_ACCEL
	flat = flat.move_toward(want, grip * delta)
	velocity.x = flat.x
	velocity.z = flat.y
	if _swimming:
		# Float with your eyes just above the surface.
		var float_y := WaterKit.SURFACE - 1.45
		velocity.y = clampf((float_y - global_position.y) * 4.0, -3.0, 3.0)
	elif is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	var jump_down := Keybinds.held("jump")
	_jump_buffer = 0.12 if (jump_down and not _jump_was_down) else _jump_buffer - delta
	_jump_was_down = jump_down
	_coyote = COYOTE_TIME if is_on_floor() else _coyote - delta
	if _jump_buffer > 0.0 and _coyote > 0.0 and not _swimming and _wading < 0.6 and not Keybinds.held("crouch"):
		velocity.y = JUMP_SPEED
		_jump_buffer = 0.0
		_coyote = 0.0
		Sfx.play("step", -10.0)
	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not _was_floor and not _swimming:
		_land(fall_speed, depth)
	_was_floor = is_on_floor()
	_update_feel(delta, input)

	rifle.trigger_held = Input.is_action_pressed("fire") or (touch != null and touch.fire_held)


func take_damage(amount: int) -> void:
	if health <= 0 or amount <= 0 or GameManager.god_mode:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health, MAX_HEALTH)
	if health == 0:
		died.emit()


func needs_healing() -> bool:
	return health > 0 and health < MAX_HEALTH


## Heals up to full (health packs).
func heal(amount: int) -> void:
	if health <= 0 or amount <= 0:
		return
	health = mini(MAX_HEALTH, health + amount)
	health_changed.emit(health, MAX_HEALTH)


## Hitting the ground: a camera dip always, and damage when you came down faster than
## FALL_SAFE. Water softens the landing completely.
func _land(speed: float, water_depth: float) -> void:
	if speed < 2.5:
		return
	_land_dip = clampf(speed / 14.0, 0.06, 0.5)
	Sfx.play("step", -6.0 + minf(speed, 12.0) * 0.4)
	if speed > FALL_SAFE and water_depth < 0.4:
		_shake = minf(_shake + 0.6, 1.0)
		take_damage(int(round((speed - FALL_SAFE) * FALL_DAMAGE)))


## Full health again. The level moves the player back to the start.
func reset() -> void:
	health = MAX_HEALTH
	velocity = Vector3.ZERO
	health_changed.emit(health, MAX_HEALTH)


func _on_weapon_fired(weapon: Node) -> void:
	var dmg := float(weapon.get("damage"))
	_shake = minf(_shake + clampf(dmg / 100.0, 0.15, 1.3) * 0.5, 1.0)


## Sprint, crouch, head bob, camera shake and zoom (hold right mouse).
func _update_feel(delta: float, input: Vector2) -> void:
	var sprinting := Keybinds.held("sprint") and input.y < 0.0 and not Keybinds.held("crouch")
	var crouching := Keybinds.held("crouch")
	_eye = move_toward(_eye, CROUCH_EYE if crouching else EYE_HEIGHT, delta * 5.0)
	var moving := is_on_floor() and input.length() > 0.1
	var rate := 12.0 if sprinting else (6.0 if crouching else 9.0)
	if moving:
		_bob += delta * rate
	var bob_y := sin(_bob) * (0.045 if sprinting else 0.025) if moving else 0.0
	var bob_x := cos(_bob * 0.5) * 0.02 if moving else 0.0
	# In the water the eyes sink to the surface, the view drifts with the waves, and the screen turns blue.
	_swim_clock += delta
	if _wet > 0.0:
		bob_y += sin(_swim_clock * 1.7) * 0.045 * _wet
		bob_x += cos(_swim_clock * 1.1) * 0.03 * _wet
	_land_dip = move_toward(_land_dip, 0.0, delta * 1.8)
	head.position = Vector3(bob_x, _eye + bob_y - _land_dip, 0.0)
	# Footsteps by distance walked, so sprinting is quicker and standing still is silent.
	if moving:
		_step_dist += Vector2(velocity.x, velocity.z).length() * delta
		if _step_dist >= STRIDE:
			_step_dist = 0.0
			Sfx.play("step", (-9.0 if sprinting else (-19.0 if crouching else -14.0)))
	# Weapon sway: the gun lags behind the view and settles back.
	var sway_goal := Vector2(_look_accum.x, _look_accum.y) * 6.0
	sway_goal = Vector2(clampf(sway_goal.x, -0.06, 0.06), clampf(sway_goal.y, -0.05, 0.05)) * (1.0 - 0.8 * _zoom)
	_look_accum = Vector2.ZERO
	_sway = _sway.lerp(sway_goal, minf(1.0, 12.0 * delta))
	for gun in weapons:
		(gun as Node3D).rotation = Vector3(_sway.y, _sway.x, 0.0)
	_update_water_tint()
	_shake = move_toward(_shake, 0.0, delta * 3.5)
	camera.h_offset = randf_range(-1.0, 1.0) * _shake * 0.03
	camera.v_offset = randf_range(-1.0, 1.0) * _shake * 0.03
	var aiming := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if touch != null and touch.aim_held:
		aiming = true
	_zoom = move_toward(_zoom, 1.0 if aiming else 0.0, delta * 6.0)
	var zoom_fov := 28.0 if weapon_id_now() == "rail_sniper" else 52.0
	camera.fov = lerpf(BASE_FOV + (6.0 if sprinting else 0.0), zoom_fov, _zoom)


func _update_water_tint() -> void:
	if _water_tint == null:
		if _wet <= 0.0:
			return
		var layer := CanvasLayer.new()
		layer.layer = 2
		add_child(layer)
		_water_tint = ColorRect.new()
		_water_tint.color = Color(0.08, 0.32, 0.48, 0.28)
		_water_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_water_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_water_tint)
	_water_tint.modulate.a = _wet


func weapon_id_now() -> String:
	if rifle == null:
		return ""
	return str(rifle.get("weapon_id"))


func _speed_multiplier() -> float:
	if Keybinds.held("crouch"):
		return CROUCH_MULT
	if Keybinds.held("sprint") and Input.is_action_pressed("move_forward") and _wading < 0.2:
		return SPRINT_MULT
	return 1.0


func _rotate_view(amount: Vector2) -> void:
	amount *= lerpf(1.0, 0.45, _zoom)
	_look_accum += amount
	rotate_y(-amount.x)
	head.rotation.x = clampf(head.rotation.x - amount.y, -MAX_PITCH, MAX_PITCH)


func _ensure_actions() -> void:
	var first_time := not InputMap.has_action("fire")
	Keybinds.sync_input_map()
	_add_key_action("fire", KEY_SPACE)
	# Touch devices turn taps into mouse clicks, so only bind the mouse without a touchscreen.
	if first_time and not _has_touchscreen:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire", click)


func _add_key_action(action: String, keycode: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	InputMap.action_add_event(action, key)
