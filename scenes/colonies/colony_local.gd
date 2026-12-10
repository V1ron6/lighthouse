extends "res://scenes/interior/interior_npc.gd"
## A person living in a colony town. They use the same body, poses and talk behaviour as the
## lighthouse crew, but walk between points on the ground (streets, plaza, depot yard) instead
## of around a ring. With no route they stand where they are (stall traders, the mayor).
## The town scene calls `set_hold()` when the player is close, so they turn and wait.

const WALK_SPEED := 1.1

var route: Array = []  ## Vector3 points, in the parent's space
var _goal := Vector3.ZERO
var _has_goal := false


func set_route(points: Array) -> void:
	route = points


func _process(delta: float) -> void:
	_t += delta
	if hold:
		_walking = false
		_has_goal = false
		_stop_action()
		_wait = 1.0
		Kit.animate(_rig, delta, 0.0)
		face(_player_pos)
		_apply_pose(delta)
		return
	if _has_goal:
		var to_goal := _goal - position
		to_goal.y = 0.0
		var step := WALK_SPEED * delta
		if to_goal.length() <= step:
			position.x = _goal.x
			position.z = _goal.z
			_has_goal = false
			_walking = false
			_wait = randf_range(2.0, 6.0)
		else:
			var dir := to_goal.normalized()
			position += dir * step
			var want := atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, want, minf(1.0, delta * 6.0))
		Kit.animate(_rig, delta, WALK_SPEED * 3.0 if _walking else 0.0)
		_apply_pose(delta)
		return
	Kit.animate(_rig, delta, 0.0)
	if _action != "":
		_action_left -= delta
		if _action_left <= 0.0:
			_stop_action()
			_wait = randf_range(1.0, 4.0)
	else:
		_wait -= delta
		if _wait <= 0.0:
			if not route.is_empty() and randf() < 0.65:
				_goal = route[randi() % route.size()]
				_has_goal = true
				_walking = true
			else:
				_start_action()
	_apply_pose(delta)


## Overrides the ring-based version: turn to a random side instead of facing a wall.
func _start_action() -> void:
	_action = str(acts[randi() % acts.size()])
	_pose_action = _action
	_action_left = randf_range(3.0, 7.0)
	if _action == "wave":
		_action_left = randf_range(2.0, 3.5)
