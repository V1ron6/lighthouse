extends Node3D
## A person living in the lighthouse. Strolls near home, stops now and then, and does little
## things: waves, stretches, thinks, works, sweeps, jumps (kids). Walk up and they stop, turn
## to you and wait; press E to talk.
## Actions are poses blended on top of the walk cycle (CharacterKit rigs expose their arms,
## head and torso as meta). Which actions someone does is the `acts` list in
## data/dialogue_data.gd.

const Kit := preload("res://scripts/character_kit.gd")
const SPEED := 1.2
const DEFAULT_ACTS := ["wave", "stretch", "look", "think", "work"]
const ARM_REST := Vector3(0.1, 0.0, 0.0)

var display_name := "Crew"
var ring_radius := 5.6
var angle := 0.0
var _target_angle := 0.0
var _wait := 0.0
var _rig: Node3D
var _walking := false
## Person id in data/dialogue_data.gd, and how far from the home angle they may wander.
var person_id := ""
var home_angle := 0.0
var arc := TAU
## Set by the room while the player is close: stand still and look at them.
var hold := false
var sleeping := false
## Seated people (operators at a desk) stay put and keep typing; the rig sinks into the chair.
var seated := false
var seat_drop := 0.4
var _home_parent: Node
var _player_pos := Vector3.ZERO

var acts: Array = DEFAULT_ACTS
var _action := ""
var _pose_action := ""
var _action_left := 0.0
var _blend := 0.0
var _t := 0.0
var _phase_offset := 0.0
var _arm_l: Node3D
var _arm_r: Node3D
var _head: Node3D
var _upper: Node3D


func setup(npc_name: String, start_angle: float, radius: float, body_color: Color, variant: int, look: Dictionary = {}) -> void:
	display_name = npc_name
	angle = start_angle
	ring_radius = radius
	_target_angle = angle
	_rig = Kit.comrade(body_color, body_color.lightened(0.4), variant, false, look)
	add_child(_rig)
	_arm_l = _rig.get_meta("arm_l", null)
	_arm_r = _rig.get_meta("arm_r", null)
	_head = _rig.get_meta("head_node", null)
	_upper = _rig.get_meta("upper_node", null)
	_wait = randf_range(0.5, 4.0)
	_phase_offset = randf() * 10.0
	home_angle = start_angle
	_place()


## Kids are smaller; `wander` limits how far (radians) they roam from where they start.
func configure(id: String, size: float, wander: float, action_list: Array = [], show_tag: bool = true) -> void:
	person_id = id
	_rig.scale = Vector3.ONE * size
	arc = wander
	if not action_list.is_empty():
		acts = action_list
	if not show_tag:
		return
	var tag := Label3D.new()
	tag.text = display_name
	tag.font_size = 36
	tag.pixel_size = 0.006
	tag.outline_size = 8
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0.0, 2.25 * size, 0.0)
	tag.modulate = Color(0.85, 1.0, 1.0)
	add_child(tag)


## Called every frame by the room: true while the player is within talking distance.
func set_hold(on: bool, player_pos: Vector3) -> void:
	hold = on
	_player_pos = player_pos


## Sit at a desk facing `yaw` and type until told otherwise.
func sit(yaw: float) -> void:
	seated = true
	rotation.y = yaw
	_action = "work"
	_pose_action = "work"


## Lie down on a cot (the cot node's local +Z is toward the pillow).
func sleep_at(cot: Node3D) -> void:
	if sleeping:
		return
	sleeping = true
	hold = false
	_stop_action()
	_walking = false
	_home_parent = get_parent()
	reparent(cot, false)
	position = Vector3(0.0, 0.3, -0.85)
	rotation = Vector3.ZERO
	Kit.animate(_rig, 0.0, 0.0)
	_rig.rotation.x = PI * 0.5
	_rig.position.y = 0.0


## Get up and go back to the ring on the home floor.
func wake() -> void:
	if not sleeping:
		return
	sleeping = false
	_rig.rotation.x = 0.0
	if _home_parent != null and is_instance_valid(_home_parent):
		reparent(_home_parent, false)
	_wait = randf_range(0.5, 3.0)
	_place()
	rotation = Vector3(0.0, randf() * TAU, 0.0)


func _process(delta: float) -> void:
	_t += delta
	if sleeping:
		return
	if seated:
		if hold:
			face(_player_pos)
		_apply_pose(delta)
		_rig.position.y = -seat_drop
		return
	if hold:
		_walking = false
		_wait = 1.0
		_stop_action()
		Kit.animate(_rig, delta, 0.0)
		face(_player_pos)
		_apply_pose(delta)
		return
	if _walking:
		var diff := wrapf(_target_angle - angle, -PI, PI)
		var step := SPEED / ring_radius * delta
		if absf(diff) <= step:
			angle = _target_angle
			_walking = false
			_wait = randf_range(1.5, 5.0)
		else:
			angle += signf(diff) * step
		_place()
		Kit.animate(_rig, delta, SPEED * 3.0 if _walking else 0.0)
		if _walking:
			var facing := signf(diff)
			# Tangent direction of travel around the ring.
			var tangent := Vector3(-sin(angle), 0.0, cos(angle)) * facing
			rotation.y = atan2(-tangent.x, -tangent.z)
	else:
		Kit.animate(_rig, delta, 0.0)
		if _action != "":
			_action_left -= delta
			if _action_left <= 0.0:
				_stop_action()
				_wait = randf_range(1.0, 3.5)
		else:
			_wait -= delta
			if _wait <= 0.0:
				if randf() < 0.6:
					_start_action()
				else:
					_start_walk()
	_apply_pose(delta)


func _start_walk() -> void:
	_target_angle = angle + randf_range(-1.6, 1.6)
	if arc < PI:
		_target_angle = home_angle + clampf(wrapf(_target_angle - home_angle, -PI, PI), -arc, arc)
	_walking = true


func _start_action() -> void:
	_action = str(acts[randi() % acts.size()])
	_pose_action = _action
	_action_left = randf_range(3.0, 7.0)
	if _action == "wave":
		_action_left = randf_range(2.0, 3.5)
	# Workers turn to the wall (a desk or console); others keep their facing.
	if _action == "work" or _action == "sweep":
		rotation.y = atan2(-cos(angle), -sin(angle))


func _stop_action() -> void:
	_action = ""


## Blend the current action's pose over the walk cycle (and back out afterwards).
func _apply_pose(delta: float) -> void:
	_blend = move_toward(_blend, 1.0 if _action != "" else 0.0, delta * 3.0)
	if _blend <= 0.0 or _arm_l == null:
		if _arm_l != null:
			_arm_l.rotation = Vector3(_arm_l.rotation.x, 0.0, 0.0)
			_arm_r.rotation = Vector3(_arm_r.rotation.x, 0.0, 0.0)
			_head.rotation = Vector3.ZERO
			_upper.rotation = Vector3.ZERO
			_rig.position.y = 0.0
		return
	var t := _t + _phase_offset
	var left := ARM_REST
	var right := ARM_REST
	var head := Vector3.ZERO
	var upper := Vector3.ZERO
	var hop := 0.0
	match _pose_action:
		"wave":
			right = Vector3(2.5, 0.0, 0.45 + 0.4 * sin(t * 9.0))
			head = Vector3(-0.1, 0.35, 0.0)
		"stretch":
			left = Vector3(3.0, 0.0, -0.35)
			right = Vector3(3.0, 0.0, 0.35)
			upper = Vector3(-0.18 - 0.05 * sin(t * 2.0), 0.0, 0.0)
			head = Vector3(-0.3, 0.0, 0.0)
		"look":
			head = Vector3(0.0, sin(t * 1.1) * 0.9, 0.0)
		"think":
			right = Vector3(2.1, 0.0, -0.3)
			left = Vector3(1.2, 0.0, -0.25)
			head = Vector3(0.25, sin(t * 0.6) * 0.3, 0.0)
		"work":
			left = Vector3(1.0 + 0.12 * sin(t * 10.0), 0.0, 0.12)
			right = Vector3(1.0 + 0.12 * sin(t * 10.0 + 2.0), 0.0, -0.12)
			upper = Vector3(0.15, 0.0, 0.0)
			head = Vector3(0.3, 0.0, 0.0)
		"sweep":
			left = Vector3(0.9, 0.0, 0.1)
			right = Vector3(0.9, 0.0, -0.1)
			upper = Vector3(0.12, sin(t * 2.6) * 0.45, 0.0)
			head = Vector3(0.35, 0.0, 0.0)
		"jump":
			var hopping := absf(sin(t * 6.0))
			hop = hopping * 0.35
			left = Vector3(2.6, 0.0, -0.5)
			right = Vector3(2.6, 0.0, 0.5)
		"spin":
			left = Vector3(0.1, 0.0, -1.4)
			right = Vector3(0.1, 0.0, 1.4)
			rotation.y += 5.0 * delta * _blend
	_arm_l.rotation = Vector3(_arm_l.rotation.x, 0.0, 0.0).lerp(left, _blend)
	_arm_r.rotation = Vector3(_arm_r.rotation.x, 0.0, 0.0).lerp(right, _blend)
	_head.rotation = head * _blend
	_upper.rotation = upper * _blend
	_rig.position.y = hop * _blend


func _place() -> void:
	position = Vector3(cos(angle) * ring_radius, 0.0, sin(angle) * ring_radius)


## Turn to look at a point (used while talking).
func face(point: Vector3) -> void:
	var d := point - global_position
	d.y = 0.0
	if d.length() > 0.01:
		rotation.y = atan2(-d.x, -d.z)
