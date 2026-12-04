extends Node3D
## An ambient crew member. Strolls around the inner ring of the room, stops now and then,
## and will talk when the player walks up and presses E.

const Kit := preload("res://scripts/character_kit.gd")
const SPEED := 1.2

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
var _player_pos := Vector3.ZERO


func setup(npc_name: String, start_angle: float, radius: float, body_color: Color, variant: int) -> void:
	display_name = npc_name
	angle = start_angle
	ring_radius = radius
	_target_angle = angle
	_rig = Kit.comrade(body_color, body_color.lightened(0.4), variant, false)
	add_child(_rig)
	_wait = randf_range(0.5, 4.0)
	home_angle = start_angle
	_place()


## Kids are smaller; `wander` limits how far (radians) they roam from where they start.
func configure(id: String, size: float, wander: float) -> void:
	person_id = id
	_rig.scale = Vector3.ONE * size
	arc = wander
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


func _process(delta: float) -> void:
	if hold:
		_walking = false
		_wait = 1.0
		Kit.animate(_rig, delta, 0.0)
		face(_player_pos)
		return
	if _walking:
		var diff := wrapf(_target_angle - angle, -PI, PI)
		var step := SPEED / ring_radius * delta
		if absf(diff) <= step:
			angle = _target_angle
			_walking = false
			_wait = randf_range(2.5, 7.0)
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
		_wait -= delta
		if _wait <= 0.0:
			_target_angle = angle + randf_range(-1.6, 1.6)
			if arc < PI:
				_target_angle = home_angle + clampf(wrapf(_target_angle - home_angle, -PI, PI), -arc, arc)
			_walking = true


func _place() -> void:
	position = Vector3(cos(angle) * ring_radius, 0.0, sin(angle) * ring_radius)


## Turn to look at a point (used while talking).
func face(point: Vector3) -> void:
	var d := point - global_position
	d.y = 0.0
	if d.length() > 0.01:
		rotation.y = atan2(-d.x, -d.z)
