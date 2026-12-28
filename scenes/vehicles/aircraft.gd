extends Node3D
## Base for everything the player can fly. Subclasses: fighter_jet.gd (plane physics) and
## helicopter.gd (rotor physics). Shared here: boarding and parking, the launch and landing
## flow, damage, weapons, the chase camera and the readout.
##
## Controls (touch has matching buttons):
##   W throttle up (hold; it falls back by itself when you let go), S brake,
##   A/D turn left/right, Up arrow nose down (helicopter: tilt forward), Down arrow nose up,
##   F cut throttle / descend (helicopter), Space fire.
##   T flight assist, L landing assist, G launch assist (catapult / vertical take-off).
##
## Landing: with landing assist on, the autopilot brings you onto the pad when you are
## close. With it off you touch down yourself. A rough landing costs hull, a crash costs a lot,
## and landing damage is paid for in qubits when you leave the aircraft (combat damage is free).

const Keybinds := preload("res://scripts/keybinds.gd")

signal shot_down
## Emitted on touch-down and when the autopilot finishes. Keys: quality, damage, auto_exit.
signal landed(info: Dictionary)

const Fx := preload("res://scripts/fx.gd")

const GROUND_Y := 0.6
const CockpitKit := preload("res://scripts/cockpit_kit.gd")
## Physics layer 8: scenery and buildings an aircraft can fly into (the lighthouse, towers,
## pillars, hills, mountains, floating islands, colony buildings). The runway deck is left out
## so aircraft can land on it.
const OBSTACLE_LAYER := 128
## Raised surfaces aircraft can land on or take off from (the runway deck): each entry is
## [Rect2 in world x/z, float height above the ground]. Set by base_defence.gd.
const WeatherKit := preload("res://scripts/weather_kit.gd")

static var decks: Array = []
## The landing runway in world units: x (centre line), y (deck top), z0 (threshold), z1 (far end), half_w.
static var runway: Dictionary = {}
const REPAIR_TIME := 20.0
const REPAIR_COST_PER_HULL := 6
const ARENA_RADIUS := 170.0
## How far from the lighthouse the aircraft may fly. The base scene widens this to reach the colonies.
var arena_radius := ARENA_RADIUS
const MAX_ALTITUDE := 600.0
const ASSIST_DOT := 0.985
const BOLT_COLOR := Color(1.0, 0.85, 0.35)
const AUTOLAND_TIME := 5.0
const EXIT_DISTANCE := 10.0
const LAND_ZONE := 70.0
const LAND_ZONE_ALT := 45.0
const PAD_RADIUS := 8.0
const WEAPON_RANGE := 160.0
## Models are drawn at this multiple of their old size (planes and helicopters only).
const MODEL_SCALE := {"jet": 1.8, "heli": 1.9, "ship": 1.6}
## Land vehicles scale by item (a tank is far bigger than a buggy).
const ITEM_SCALE := {"buggy": 1.35, "armoured_car": 1.6, "battle_tank": 1.8}

## What each owned vehicle item flies as.
const SPECS := {
	"fighter_jet": {"kind": "jet", "name": "Fighter jet", "hull": 200, "thrust": 24.0, "cannon": 20,
		"interval": 0.1, "hull_color": Color(0.55, 0.62, 0.72), "accent": Color(0.3, 0.88, 1.0)},
	"interceptor": {"kind": "jet", "name": "Interceptor", "hull": 160, "thrust": 32.0, "cannon": 24,
		"interval": 0.09, "hull_color": Color(0.4, 0.45, 0.62), "accent": Color(1.0, 0.55, 0.3)},
	"helicopter": {"kind": "heli", "name": "Helicopter", "hull": 240, "thrust": 20.0, "cannon": 14,
		"interval": 0.14, "hull_color": Color(0.5, 0.58, 0.5), "accent": Color(0.3, 0.88, 1.0)},
	"starship": {"kind": "ship", "name": "Starship", "hull": 320, "thrust": 24.0, "cannon": 18,
		"interval": 0.1, "hull_color": Color(0.6, 0.65, 0.75), "accent": Color(0.3, 0.88, 1.0)},
	"buggy": {"kind": "car", "name": "Buggy", "hull": 120, "speed": 60.0, "turn": 1.5, "cannon": 8,
		"interval": 0.12, "hull_color": Color(0.8, 0.5, 0.2), "accent": Color(0.3, 0.88, 1.0)},
	"armoured_car": {"kind": "car", "name": "Armoured car", "hull": 320, "speed": 46.0, "turn": 1.2, "cannon": 16,
		"interval": 0.1, "hull_color": Color(0.35, 0.45, 0.38), "accent": Color(1.0, 0.7, 0.3)},
	"battle_tank": {"kind": "car", "name": "Battle tank", "hull": 650, "speed": 30.0, "turn": 0.95, "cannon": 40,
		"interval": 0.5, "hull_color": Color(0.3, 0.34, 0.3), "accent": Color(1.0, 0.4, 0.3)},
	"gunship": {"kind": "heli", "name": "Gunship", "hull": 420, "thrust": 23.0, "cannon": 26,
		"interval": 0.12, "hull_color": Color(0.32, 0.36, 0.42), "accent": Color(1.0, 0.45, 0.3)},
}

## Shared by every aircraft for this session. Assists start on.
static var settings := {"assist": true, "land": false, "launch": true}
## True while the player looks out from the cockpit instead of the chase camera (key V).
static var first_person := false

var item_id := "fighter_jet"
var spec: Dictionary = SPECS["fighter_jet"]
var display_name := "Fighter jet"
var max_hull := 200

## False while parked or under repair.
var active := false
## Anything with move_vector, fire_held, throttle_axis, brake_held and consume_look().
var touch = null
var camera: Camera3D
var hull := 200
## Seconds until a shot-down aircraft can fly again.
var repair_left := 0.0
var throttle := 0.0
var vel := Vector3.ZERO
var home_pad := Vector3.ZERO
## "parked", "launching", "flying" or "autoland".
var phase := "parked"

var _model: Node3D
var _cooldown := 0.0
var _side := 1.0
var _airborne := false
var _has_flown := false
var _crash_damage := 0
var _hit_cooldown := 0.0
var _warning := ""
var _last_input := {}
var _auto_time := 0.0
var _auto_from := Vector3.ZERO
var _auto_from_rot := Vector3.ZERO
var _cam_pos := Vector3.ZERO
var _cam_basis := Basis.IDENTITY
var _cockpit: Node3D
var _eye := Vector3.ZERO
var _k := 1.0
## Where the last shot landed (the tank's shell bursts there).
var _last_end := Vector3.ZERO


## Call before adding to the tree.
func setup(id: String) -> void:
	item_id = id
	spec = SPECS[id]
	display_name = String(spec["name"])
	max_hull = int(spec["hull"])
	hull = max_hull


static func toggle(which: String) -> void:
	settings[which] = not bool(settings[which])


func _ready() -> void:
	_model = Node3D.new()
	add_child(_model)
	_build_model()
	_k = float(ITEM_SCALE.get(item_id, MODEL_SCALE.get(str(spec["kind"]), 1.0)))
	if _k != 1.0:
		_model.scale = Vector3.ONE * _k
		_model.position.y = GROUND_Y * (_k - 1.0)
	camera = Camera3D.new()
	camera.fov = 80.0
	camera.near = 0.8
	camera.far = 34000.0
	camera.top_level = true
	add_child(camera)
	_cockpit = CockpitKit.build(String(spec["kind"]), item_id, spec["accent"], spec["hull_color"])
	_eye = _cockpit.get_meta("eye")
	_cockpit.scale = Vector3.ONE * _k
	_cockpit.position.y = GROUND_Y * (_k - 1.0)
	_cockpit.visible = false
	add_child(_cockpit)


# --- Hooks for subclasses ---

func _build_model() -> void:
	pass


## Position the aircraft for take-off and set `phase`.
func _begin_launch() -> void:
	phase = "flying"


func _launch_step(_delta: float) -> void:
	phase = "flying"


func _flight_step(_delta: float, _input: Dictionary) -> void:
	pass


func _animate_parts(_delta: float) -> void:
	pass


## Keys: rough_sink, crash_sink, rough_speed, crash_speed.
func _touchdown_limits() -> Dictionary:
	return {"rough_sink": 3.0, "crash_sink": 7.0, "rough_speed": 48.0, "crash_speed": 70.0}


func _ground_steer(_delta: float, _speed: float) -> void:
	pass


## Turn the nose by `angle` radians about the vertical (positive = left).
func _nudge_heading(angle: float) -> void:
	rotate_y(angle)


# --- Boarding and parking ---

## Sit on the pad, engines off. Returns {"cost": int, "paid": bool} for landing damage.
## `in_place`: a car left wherever it stopped; it keeps its position and heading (and `pad` stays its home).
func park(pad: Vector3, in_place := false) -> Dictionary:
	var result := {"cost": 0, "paid": true}
	active = false
	phase = "parked"
	remove_from_group("jet")
	if repair_left <= 0.0:
		if _crash_damage > 0:
			var cost := _crash_damage * REPAIR_COST_PER_HULL
			result["cost"] = cost
			if GameManager.spend_qubits(cost):
				hull = max_hull
			else:
				result["paid"] = false
				repair_left = REPAIR_TIME * 2.0
		else:
			hull = max_hull
	_crash_damage = 0
	if not in_place:
		home_pad = pad
		global_position = pad + Vector3(0.0, GROUND_Y, 0.0)
		rotation = Vector3.ZERO
		_model.rotation = Vector3.ZERO
	vel = Vector3.ZERO
	throttle = 0.0
	_airborne = false
	_has_flown = false
	return result


func take_off(pad: Vector3) -> void:
	active = true
	add_to_group("jet")
	home_pad = pad
	_airborne = false
	_has_flown = false
	_last_input = {}
	_begin_launch()
	_cam_pos = _camera_target()
	_cam_basis = global_transform.basis.orthonormalized()
	camera.global_position = _cam_pos
	camera.make_current()
	_aim_camera()


func can_board() -> bool:
	return repair_left <= 0.0 and not patrolling


## Flying into something solid: the craft is stopped at the surface, bounces off it and takes
## damage by speed (at most once every 0.8 s, so scraping along a wall is not instant death).
func _obstacle_sweep(from: Vector3, delta: float) -> void:
	_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
	var travel := global_position - from
	if travel.length() < 0.001:
		return
	var query := PhysicsRayQueryParameters3D.create(from, global_position + travel.normalized() * 3.0, OBSTACLE_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var normal: Vector3 = hit["normal"]
	var point: Vector3 = hit["position"]
	var speed := vel.length()
	global_position = point + normal * 3.0
	vel = vel.bounce(normal) * 0.25
	if _hit_cooldown > 0.0:
		return
	_hit_cooldown = 0.8
	var damage := int(clampf(speed * 0.9, 20.0, 160.0))
	hull = maxi(0, hull - damage)
	_crash_damage += damage
	landed.emit({"quality": "crash", "damage": damage, "auto_exit": false})
	if hull == 0:
		repair_left = REPAIR_TIME
		shot_down.emit()


## Height of the surface under the aircraft: the ground, or a deck if it is over one and at
## or above deck level (flying beneath a deck does not snap you onto it).
func _floor_y() -> float:
	var here := Vector2(global_position.x, global_position.z)
	for entry in decks:
		var deck_rect: Rect2 = entry[0]
		var deck_top := GROUND_Y + float(entry[1])
		if deck_rect.has_point(here) and global_position.y >= deck_top - 2.5:
			return deck_top
	return GROUND_Y


## Stopped on the ground: a car, anywhere; a jet or helicopter, near its own pad.
func can_exit() -> bool:
	if String(spec["kind"]) == "car":
		return active and phase == "flying" and not _airborne and Vector2(vel.x, vel.z).length() < 3.0
	return active and phase == "flying" and not _airborne \
		and Vector2(vel.x, vel.z).length() < 3.0 \
		and global_position.y <= _floor_y() + 0.3 \
		and _flat_distance(global_position, home_pad) <= EXIT_DISTANCE


func runway_info() -> Dictionary:
	return runway


func can_autoland() -> bool:
	return active and bool(settings["land"]) and phase == "flying" and _airborne \
		and _flat_distance(global_position, home_pad) <= LAND_ZONE \
		and altitude() <= LAND_ZONE_ALT


func start_autoland() -> void:
	phase = "autoland"
	_auto_time = 0.0
	_auto_from = global_position
	_auto_from_rot = rotation


func take_damage(amount: int) -> void:
	if not active or amount <= 0 or GameManager.god_mode:
		return
	hull = maxi(0, hull - amount)
	if hull == 0:
		repair_left = REPAIR_TIME
		Sfx.play("explosion", -2.0)
		shot_down.emit()


# --- Patrol (autopilot round the fence; the base scene hands this to spare aircraft) ---

## True while flying a patrol. Patrolling aircraft cannot be boarded and cannot be shot at.
var patrolling := false
## Jets take off along this direction when set (the runway) instead of towards the lighthouse.
var launch_dir := Vector3.ZERO
## When set, `home_pad` switches to this as soon as the launch is over.
var return_pad := Vector3.INF
var _patrol := {}


func start_patrol(centre: Vector3, radius: float, angle: float, altitude: float, clockwise: bool) -> void:
	patrolling = true
	active = false
	_patrol = {"centre": centre, "radius": radius, "angle": angle, "alt": altitude,
		"dir": 1.0 if clockwise else -1.0, "speed": 38.0, "t": randf() * 10.0}


func stop_patrol() -> void:
	patrolling = false


func _patrol_step(delta: float) -> void:
	var centre: Vector3 = _patrol["centre"]
	var radius: float = _patrol["radius"]
	var dir: float = _patrol["dir"]
	var angle: float = _patrol["angle"] + dir * float(_patrol["speed"]) / radius * delta
	_patrol["angle"] = angle
	_patrol["t"] = float(_patrol["t"]) + delta
	var pos := centre + Vector3(cos(angle), 0.0, sin(angle)) * radius
	pos.y = float(_patrol["alt"]) + sin(float(_patrol["t"]) * 0.7) * 1.5
	var heading := Vector3(-sin(angle) * dir, 0.0, cos(angle) * dir)
	global_position = pos
	rotation = Vector3(0.0, atan2(-heading.x, -heading.z), 0.0)
	rotate_object_local(Vector3.FORWARD, dir * 0.3)
	throttle = 0.7
	_animate_parts(delta)
	# Shoot at the closest alien in range.
	if _cooldown <= 0.0:
		var best := 80.0
		var target: Node3D = null
		for enemy in get_tree().get_nodes_in_group("enemies"):
			var node := enemy as Node3D
			if node == null:
				continue
			var d := node.global_position.distance_to(global_position)
			if d < best:
				best = d
				target = node
		if target != null:
			_cooldown = float(spec["interval"]) * 2.5
			_fire((target.global_position + Vector3(0.0, 0.6, 0.0) - global_position).normalized())


# --- Per-frame ---

func _unhandled_input(event: InputEvent) -> void:
	if active and Keybinds.hit(event, "view"):
		first_person = not first_person


## Exterior model in chase view, interior in cockpit view.
func _apply_view() -> void:
	var inside := first_person and active and not patrolling
	if _model.visible == inside:
		_model.visible = not inside
	if _cockpit.visible != inside:
		_cockpit.visible = inside
		camera.near = 0.3 if inside else 0.8


func _physics_process(delta: float) -> void:
	_apply_view()
	if patrolling:
		_cooldown -= delta
		_patrol_step(delta)
		return
	if not active:
		if repair_left > 0.0:
			repair_left -= delta
			if repair_left <= 0.0:
				hull = max_hull
				_crash_damage = 0
		return
	_cooldown -= delta
	_warning = ""
	match phase:
		"launching":
			_launch_step(delta)
		"autoland":
			_autoland_step(delta)
		_:
			if return_pad != Vector3.INF:
				# Launched from somewhere other than home (a colony pad): home is the lighthouse again.
				home_pad = return_pad
				return_pad = Vector3.INF
			_fly(delta)
	transform = transform.orthonormalized()
	_animate_parts(delta)
	_update_camera(delta)


## Wind pushes airborne aircraft sideways and gusts and storms shake them. Cars are not affected.
func _weather_push(delta: float) -> void:
	if not _airborne or String(spec["kind"]) == "car" or altitude() < 4.0:
		return
	var push := WeatherKit.wind_dir * (0.25 + 1.4 * WeatherKit.gust) * (1.0 + 2.0 * WeatherKit.storm)
	vel += Vector3(push.x, 0.0, push.y) * delta
	var shake := (0.2 * WeatherKit.gust + 0.9 * WeatherKit.storm) * 0.02
	if shake > 0.001:
		rotate_object_local(Vector3.RIGHT, randf_range(-shake, shake))
		rotate_object_local(Vector3.FORWARD, randf_range(-shake, shake) * 1.5)
		vel.y += randf_range(-shake, shake) * 40.0 * delta * 8.0


func _fly(delta: float) -> void:
	var input := _read_input()
	_last_input = input
	_flight_step(delta, input)
	_weather_push(delta)
	var before := global_position
	global_position += vel * delta
	_obstacle_sweep(before, delta)
	_after_move(delta)
	if bool(input["fire"]) and _cooldown <= 0.0 and active:
		_cooldown = float(spec["interval"])
		_fire(_fire_dir())


## Which way the guns point. Cars with a manned turret override this.
func _fire_dir() -> Vector3:
	return -global_transform.basis.z


func _read_input() -> Dictionary:
	var turn := float(Keybinds.held("right")) - float(Keybinds.held("left"))
	# Pitch is positive for nose up. Up arrow pushes the nose down, Down arrow pulls it up.
	var pitch := float(Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_UP))
	var firing := Input.is_action_pressed("fire")
	var thr := 0.0
	if Keybinds.held("forward") or Keybinds.held("throttle_up"):
		thr += 1.0
	if Keybinds.held("throttle_down"):
		thr -= 1.0
	var brake := Keybinds.held("back") or Keybinds.held("brake")
	if touch != null:
		turn += touch.move_vector.x
		pitch += -touch.move_vector.y * _touch_pitch_sign()
		firing = firing or touch.fire_held
		thr += touch.throttle_axis
		brake = brake or touch.brake_held
		touch.consume_look()
	return {"roll": clampf(turn, -1.0, 1.0), "pitch": clampf(pitch, -1.0, 1.0), "throttle": clampf(thr, -1.0, 1.0), "brake": brake, "fire": firing}


## Touch stick up means "pull up" in a jet and "fly forward" in a helicopter; the helicopter
## overrides this so both feel the same on the stick.
func _touch_pitch_sign() -> float:
	return 1.0


func _after_move(delta: float) -> void:
	if global_position.y > MAX_ALTITUDE:
		global_position.y = MAX_ALTITUDE
		vel.y = minf(vel.y, 0.0)

	var floor_y := _floor_y()
	if global_position.y <= floor_y:
		_ground_contact(delta)
	elif global_position.y > floor_y + 2.0:
		_airborne = true
		_has_flown = true

	# Past the edge of the map: the assist turns you back, otherwise you get a warning.
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > arena_radius:
		_warning = "LEAVING AREA"
		if bool(settings["assist"]) or flat.length() > arena_radius * 1.2:
			var forward := -global_transform.basis.z
			var angle := Vector2(forward.x, forward.z).angle_to(-flat)
			var step := -clampf(angle, -delta, delta)
			_nudge_heading(step)
			vel = vel.rotated(Vector3.UP, step)


func _ground_contact(delta: float) -> void:
	global_position.y = _floor_y()
	if _airborne:
		_airborne = false
		_evaluate_touchdown()
		if not active:
			return
	vel.y = maxf(vel.y, 0.0)
	var flat := Vector3(vel.x, 0.0, vel.z)
	var speed := flat.length()
	var braking := bool(_last_input.get("brake", false))
	var decel := 3.0 + (14.0 if braking else 0.0)
	speed = maxf(0.0, speed - decel * delta)
	if flat.length() > 0.001:
		flat = flat.normalized() * speed
	vel.x = flat.x
	vel.z = flat.z
	_ground_steer(delta, speed)
	rotation.z = lerpf(rotation.z, 0.0, minf(1.0, 8.0 * delta))
	if rotation.x < 0.0:
		rotation.x = lerpf(rotation.x, 0.0, minf(1.0, 8.0 * delta))


func _evaluate_touchdown() -> void:
	var limits := _touchdown_limits()
	var sink := maxf(0.0, -vel.y)
	var ground_speed := Vector2(vel.x, vel.z).length()
	var tilt_roll := absf(rotation.z)
	var tilt_pitch := absf(rotation.x)
	var severity := 0
	if sink > float(limits["crash_sink"]) or ground_speed > float(limits["crash_speed"]) or tilt_roll > 0.5 or tilt_pitch > 0.5:
		severity = 2
	elif sink > float(limits["rough_sink"]) or ground_speed > float(limits["rough_speed"]) or tilt_roll > 0.25:
		severity = 1

	var damage := 0
	var quality := "smooth"
	if severity == 1:
		quality = "rough"
		damage = int(clampf((sink - float(limits["rough_sink"])) * 10.0 + (ground_speed - float(limits["rough_speed"])) * 1.2, 12.0, 45.0))
		vel *= 0.7
	elif severity == 2:
		quality = "crash"
		damage = int(clampf(60.0 + (sink - float(limits["crash_sink"])) * 12.0, 60.0, 140.0))
		vel *= 0.4
	if damage > 0:
		hull = maxi(0, hull - damage)
		_crash_damage += damage
	landed.emit({"quality": quality, "damage": damage, "auto_exit": false})
	if hull == 0:
		repair_left = REPAIR_TIME
		shot_down.emit()


func _autoland_step(delta: float) -> void:
	_auto_time += delta
	var t := clampf(_auto_time / AUTOLAND_TIME, 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, t)
	var target := home_pad + Vector3(0.0, GROUND_Y, 0.0)
	var old := global_position
	var flat_from := Vector3(_auto_from.x, 0.0, _auto_from.z)
	var flat_to := Vector3(target.x, 0.0, target.z)
	var flat_now := flat_from.lerp(flat_to, e)
	global_position = Vector3(flat_now.x, lerpf(_auto_from.y, target.y, pow(e, 1.4)), flat_now.z)
	var heading := _auto_from_rot.y
	if _is_plane():
		var to_pad := flat_to - flat_from
		if to_pad.length() > 1.0:
			heading = lerp_angle(_auto_from_rot.y, atan2(-to_pad.x, -to_pad.z), minf(1.0, e * 2.0))
	rotation = Vector3(lerpf(_auto_from_rot.x, 0.0, e), heading, lerpf(_auto_from_rot.z, 0.0, e))
	vel = (global_position - old) / maxf(delta, 0.0001)
	if t >= 1.0:
		phase = "flying"
		vel = Vector3.ZERO
		_airborne = false
		_has_flown = true
		landed.emit({"quality": "assisted", "damage": 0, "auto_exit": true})


func _is_plane() -> bool:
	return String(spec["kind"]) == "jet"


# --- Weapons ---

func _fire(forward: Vector3) -> void:
	_side = -_side
	var nose := global_position + forward * 3.0 * _k + global_transform.basis.x * _side * 1.2 * _k
	var end := nose + forward * WEAPON_RANGE
	var victim: Node = null

	# Aim assist: the enemy closest to straight ahead.
	var best_dot := ASSIST_DOT
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var node := enemy as Node3D
		if node == null:
			continue
		var aim := node.global_position + Vector3(0.0, 0.6, 0.0) - global_position
		var distance := aim.length()
		if distance > WEAPON_RANGE or distance < 1.0:
			continue
		var dot := forward.dot(aim / distance)
		if dot > best_dot:
			best_dot = dot
			victim = node
			end = node.global_position + Vector3(0.0, 0.6, 0.0)

	if victim == null:
		var query := PhysicsRayQueryParameters3D.create(nose, nose + forward * WEAPON_RANGE)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			end = hit["position"]
			victim = hit["collider"] as Node

	if victim != null and victim.has_method("take_hit"):
		victim.take_hit(int(spec["cannon"]))
		EventBus.hit_landed.emit()
	_last_end = end
	Fx.tracer(self, nose, end, BOLT_COLOR, 0.08)
	Sfx.play("cannon", -6.0)


# --- Camera ---

func _camera_target() -> Vector3:
	var forward := -global_transform.basis.z
	var flat := Vector3(forward.x, 0.0, forward.z)
	if flat.length() < 0.01:
		flat = Vector3(0.0, 0.0, -1.0)
	flat = flat.normalized()
	return global_position - flat * 10.0 * _k + Vector3(0.0, (3.2 - forward.y * 5.0) * _k, 0.0)


func _aim_camera() -> void:
	var forward := -global_transform.basis.z
	camera.look_at(global_position + forward * 12.0 * _k, Vector3.UP)


func _update_camera(delta: float) -> void:
	if _cockpit.visible:
		_cockpit_camera(delta)
		return
	_cam_pos = _cam_pos.lerp(_camera_target(), 1.0 - exp(-7.0 * delta))
	camera.global_position = _cam_pos
	_aim_camera()


## Head sits at the pilot's eye with a little lag, so the cabin sways against the view.
func _cockpit_camera(delta: float) -> void:
	var eye := global_transform * (_cockpit.position + _eye * _k)
	_cam_basis = _cam_basis.slerp(global_transform.basis.orthonormalized(), 1.0 - exp(-16.0 * delta))
	camera.global_transform = Transform3D(_cam_basis, eye)
	_cam_pos = eye
	var readout := _cockpit.get_meta("readout") as Label3D
	var is_car := String(spec["kind"]) == "car"
	var hull_pct := int(100.0 * float(hull) / float(max_hull))
	if is_car:
		readout.text = "SPD %d   HULL %d%%" % [int(speed_kmh()), hull_pct]
	else:
		readout.text = "SPD %d   ALT %d   HULL %d%%" % [int(speed_kmh()), int(altitude()), hull_pct]
	var bar := _cockpit.get_meta("bar") as Node3D
	bar.scale.x = maxf(0.001, clampf(throttle, 0.0, 1.0) * 0.5)
	var control := _cockpit.get_meta("control") as Node3D
	var roll := float(Keybinds.held("right")) - float(Keybinds.held("left"))
	var pitch := float(Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_UP))
	if String(_cockpit.get_meta("control_kind")) == "wheel":
		control.rotation.z = lerpf(control.rotation.z, -roll * 0.9, 1.0 - exp(-10.0 * delta))
	else:
		control.rotation.z = lerpf(control.rotation.z, -roll * 0.35, 1.0 - exp(-10.0 * delta))
		control.rotation.x = lerpf(control.rotation.x, pitch * 0.3, 1.0 - exp(-10.0 * delta))


# --- Readout ---

func altitude() -> float:
	return global_position.y


func speed_kmh() -> float:
	return vel.length() * 3.6


func status_text() -> String:
	var text := "%s   speed %d km/h   altitude %d m   throttle %d%%   hull %d/%d" % [
		display_name.to_upper(), int(speed_kmh()), int(altitude()), int(throttle * 100.0), hull, max_hull]
	var keys_hint := "W throttle, S brake" if _is_plane() else "W climb, S descend, B brake"
	text += "\nASSIST %s   AUTO-LAND %s   (T / L)   %s" % [
		"ON" if bool(settings["assist"]) else "OFF", "ON" if bool(settings["land"]) else "OFF", keys_hint]
	if _warning != "":
		text += "\n!! " + _warning
	return text


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
