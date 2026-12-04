extends "res://scenes/base/comrade.gd"
## A guard walking a beat along the inside of the perimeter fence. It is a comrade in every
## other way: it engages aliens that come close, falls back when hurt and comes back later.
## The beat is an arc of the fence ring; the base scene keeps arcs well clear of the gate, and
## guards are not "player" or "jet" nodes, so they never make the gate open.

const WALK_SPEED := 2.2
const LEAD := 3.0
const PAUSE_AT_ENDS := 3.0

var route_centre := Vector3.ZERO
var route_radius := 80.0
var arc_start := 0.0
var arc_end := 1.0

## Set for a sentry: stand at the start of the beat (arc_start == arc_end) and face this point.
var face_point := Vector3.ZERO
var has_face_point := false

var _angle := 0.0
var _dir := 1.0
var _pause := 0.0


func begin_route() -> void:
	_angle = arc_start
	_dir = 1.0
	post = _point(_angle)
	position = post + Vector3(0.0, 0.1, 0.0)


func _physics_process(delta: float) -> void:
	if state == State.GUARD:
		if _pause > 0.0:
			_pause -= delta
		else:
			_angle += _dir * WALK_SPEED / route_radius * delta
			if _angle >= arc_end:
				_angle = arc_end
				_dir = -1.0
				_pause = PAUSE_AT_ENDS
			elif _angle <= arc_start:
				_angle = arc_start
				_dir = 1.0
				_pause = PAUSE_AT_ENDS
		# The post stays a few metres ahead, so the walk looks continuous.
		post = _point(clampf(_angle + _dir * LEAD / route_radius, arc_start, arc_end))
	super._physics_process(delta)
	if has_face_point and state == State.GUARD and Vector2(velocity.x, velocity.z).length() < 0.5:
		var to_point := face_point - global_position
		rotation.y = lerp_angle(rotation.y, atan2(-to_point.x, -to_point.z), minf(1.0, 4.0 * delta))


func _point(angle: float) -> Vector3:
	return route_centre + Vector3(cos(angle), 0.0, sin(angle)) * route_radius
