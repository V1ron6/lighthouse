extends CharacterBody3D
## Flyer: a fast bio-mechanical wing-beast that attacks from the air in strafing passes.
## Decision loop every 0.4s:
##   CIRCLE     orbit above the target at height, waiting for its moment
##   DIVE       swoop at the target and fire
##   BREAK_OFF  climb away after a pass
##   RETREAT    below 35% health: flee high and far, heal, come back (at most twice)
## It hunts the player's jet first when one is airborne, then the player, then the lighthouse.
## It has no weapon: it dives screeching and rakes its prey with its talons.

signal died

enum State { CIRCLE, DIVE, BREAK_OFF, RETREAT }

const Fx := preload("res://scripts/fx.gd")
const Kit := preload("res://scripts/character_kit.gd")
const PhysKit := preload("res://scripts/phys_kit.gd")

const MAX_HEALTH := 45
const CIRCLE_RADIUS := 21.0
const CIRCLE_ALTITUDE := 18.0
const START_ALTITUDE := 21.0
const CRUISE_SPEED := 14.0
const DIVE_SPEED := 24.0
const THINK_INTERVAL := 0.4
const FIRE_INTERVAL := 0.35
const STRIKE_RANGE := 3.4
const JET_STRIKE_RANGE := 5.5
const JET_DIVE_SPEED := 46.0
const CLAW_DAMAGE := 14
const MAX_RETREATS := 2
const MIN_ALTITUDE := 2.5
const MAX_ALTITUDE := 650.0
const REGEN_PER_SECOND := 4.0
const FALL_BACK_HEALTH := 0.35
const RECOVER_HEALTH := 0.7

const FLESH_COLOR := Color(0.55, 0.3, 0.5)
const METAL_COLOR := Color(0.4, 0.46, 0.56)
const EYE_COLOR := Color(0.6, 1.0, 0.4)

var health := MAX_HEALTH
var state: State = State.CIRCLE
var target: Node3D = null
## If set, the target when no jet or player is close (instead of the lighthouse): raids use it
## to attack a colony.
var fixed_target: Node3D = null
## Mission aliens always hunt the jet or the player, wherever the lighthouse is.
var hunt_only := false

var _angle := randf() * TAU
var _spin := 1.0 if randf() < 0.5 else -1.0
var _state_time := 0.0
var _circle_time := randf_range(3.0, 5.0)
var _think_timer := randf() * THINK_INTERVAL
var _fire_cooldown := 0.0
var _struck := false
var _retreats := 0
var _dead := false
var _shape: CollisionShape3D
var _body_material: StandardMaterial3D
var _rig: Node3D


func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	position.y = START_ALTITUDE

	_shape = CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.8
	_shape.shape = sphere
	add_child(_shape)

	_rig = Kit.flyer(FLESH_COLOR, METAL_COLOR, EYE_COLOR)
	add_child(_rig)
	_body_material = Kit.body_material(_rig)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	Kit.animate(_rig, delta, velocity.length())
	_state_time += delta
	_fire_cooldown -= delta
	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = THINK_INTERVAL
		_think()
	if target == null or not is_instance_valid(target):
		return

	var target_pos := target.global_position
	var desired := Vector3.ZERO
	var speed := CRUISE_SPEED
	match state:
		State.CIRCLE:
			_angle += _spin * delta * 0.9
			var spot := target_pos + Vector3(cos(_angle) * CIRCLE_RADIUS, CIRCLE_ALTITUDE, sin(_angle) * CIRCLE_RADIUS)
			desired = (spot - global_position).normalized()
		State.DIVE:
			var aim := target_pos + Vector3(0.0, 1.0, 0.0)
			desired = (aim - global_position).normalized()
			speed = JET_DIVE_SPEED if target.is_in_group("jet") else DIVE_SPEED
			_strike_at(aim)
		State.BREAK_OFF:
			desired = (_away_from(target_pos) + Vector3.UP * 0.6).normalized()
			speed = DIVE_SPEED
		State.RETREAT:
			desired = (_away_from(target_pos) + Vector3.UP * 0.3).normalized()
			speed = DIVE_SPEED
			health = mini(MAX_HEALTH, health + int(REGEN_PER_SECOND * delta + randf()))

	velocity = velocity.lerp(desired * speed, minf(1.0, 4.0 * delta))
	move_and_slide()
	global_position.y = clampf(global_position.y, MIN_ALTITUDE, MAX_ALTITUDE)

	if velocity.length() > 1.0:
		var heading := velocity.normalized()
		if absf(heading.dot(Vector3.UP)) < 0.97:
			look_at(global_position + heading, Vector3.UP)


func _away_from(point: Vector3) -> Vector3:
	var away := global_position - point
	away.y = 0.0
	if away.length() < 0.1:
		return Vector3.FORWARD
	return away.normalized()


# --- Thinking ---

func _think() -> void:
	_pick_target()
	if target == null:
		return
	var hp := float(health) / MAX_HEALTH
	var distance := global_position.distance_to(target.global_position)
	match state:
		State.CIRCLE:
			if hp < FALL_BACK_HEALTH and _retreats < MAX_RETREATS:
				_enter(State.RETREAT)
			elif _state_time >= _circle_time:
				_enter(State.DIVE)
		State.DIVE:
			if hp < FALL_BACK_HEALTH and _retreats < MAX_RETREATS:
				_enter(State.RETREAT)
			elif _struck or distance < 1.5 or _state_time > 3.5:
				_enter(State.BREAK_OFF)
		State.BREAK_OFF:
			if _state_time >= 1.6:
				_circle_time = randf_range(3.0, 5.0)
				_enter(State.CIRCLE)
		State.RETREAT:
			if _state_time >= 4.0 and (hp >= RECOVER_HEALTH or _state_time >= 8.0):
				_circle_time = 1.0
				_enter(State.CIRCLE)


func _enter(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	_struck = false
	if new_state == State.DIVE:
		Sfx.play("screech", -12.0)
	if new_state == State.RETREAT:
		_retreats += 1


## The jet if one is up, otherwise the player if near, otherwise the lighthouse.
func _pick_target() -> void:
	var jet := get_tree().get_first_node_in_group("jet") as Node3D
	if hunt_only:
		target = jet if jet != null else get_tree().get_first_node_in_group("player") as Node3D
		return
	if jet != null and jet.global_position.distance_to(global_position) <= 90.0:
		target = jet
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null and player.global_position.distance_to(global_position) <= 45.0:
		target = player
		return
	if fixed_target != null and is_instance_valid(fixed_target):
		target = fixed_target
		return
	var base := get_tree().get_first_node_in_group("base") as Node3D
	target = base if base != null else player


## Rakes the target with its talons when the dive brings it close enough.
func _strike_at(aim: Vector3) -> void:
	if _fire_cooldown > 0.0 or not target.has_method("take_damage"):
		return
	var reach := JET_STRIKE_RANGE if target.is_in_group("jet") else STRIKE_RANGE
	if global_position.distance_to(aim) > reach:
		return
	_fire_cooldown = 0.7
	_struck = true
	target.take_damage(CLAW_DAMAGE)
	Kit.attack(_rig)
	Sfx.play("hit", -8.0)


# --- Damage ---

func take_hit(damage: int) -> void:
	if _dead:
		return
	Sfx.play("hit", -12.0)
	health -= damage
	_body_material.albedo_color = Color.WHITE
	get_tree().create_timer(0.08).timeout.connect(_restore_color)
	if health <= 0:
		_die()


func _restore_color() -> void:
	if not _dead:
		_body_material.albedo_color = FLESH_COLOR


func _die() -> void:
	_dead = true
	preload("res://scripts/fx.gd").burst(self, global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.6, 0.3), 12, 3.5)
	remove_from_group("enemies")
	_shape.set_deferred("disabled", true)
	PhysKit.death(get_tree(), global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.6, 0.3), 7, 0.15, 15)
	died.emit()
	EventBus.enemy_killed.emit("flyer")
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, 0.25)
	tween.tween_callback(queue_free)
