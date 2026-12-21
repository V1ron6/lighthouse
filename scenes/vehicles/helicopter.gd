extends "res://scenes/vehicles/aircraft.gd"
## Rotor aircraft. Thrust points along the rotor axis, so tilting forward flies forward and
## the rotor must also hold the aircraft up against gravity.
##   Up/Down arrows  tilt forward / back     A/D  turn (the helicopter banks into the turn)
##   W  climb (let go and it hovers)         F  descend        S  descend too   B  brake (bleeds off speed fast)
## Flight assist (on by default): the collective becomes a climb-rate command (let go and it
## hovers), and the aircraft levels itself when you let go. Off: the collective is raw power
## (hover is about half), and tilt stays where you put it.
## Vertical take-off with launch assist: spin up, then rise straight up to 9 m.

const AircraftKit := preload("res://scripts/aircraft_kit.gd")

const SPIN_UP_TIME := 1.4
const RISE_TIME := 2.6
const RISE_HEIGHT := 9.0
const MAX_TILT := 0.5
const YAW_RATE := 1.5
const CLIMB_RATE := 7.0
const DESCENT_RATE := 5.0
const HORIZONTAL_DRAG := 0.16
const VERTICAL_DRAG := 0.6
const THROTTLE_RATE := 0.5

var _pitch := 0.0
var _yaw := 0.0
var _roll := 0.0
var _launch_time := 0.0
var _rotor: Node3D
var _tail_rotor: Node3D
var _rotor_speed := 0.0
## Auto-land: fly over the helipad, hover, then settle straight down onto it.
const LAND_RANGE := 260.0
const TRANSIT_SPEED := 22.0
var _al := ""
var _al_clock := 0.0


func _build_model() -> void:
	var rig := AircraftKit.helicopter(spec["hull_color"], spec["accent"], item_id == "gunship")
	_model.add_child(rig)
	_rotor = rig.get_meta("rotor") as Node3D
	_tail_rotor = rig.get_meta("tail_rotor") as Node3D


func _touchdown_limits() -> Dictionary:
	return {"rough_sink": 2.5, "crash_sink": 5.5, "rough_speed": 9.0, "crash_speed": 18.0}


func _begin_launch() -> void:
	var toward := Vector3(-home_pad.x, 0.0, -home_pad.z).normalized()
	_yaw = atan2(-toward.x, -toward.z)
	_pitch = 0.0
	_roll = 0.0
	rotation = Vector3(0.0, _yaw, 0.0)
	global_position = home_pad + Vector3(0.0, GROUND_Y, 0.0)
	vel = Vector3.ZERO
	throttle = 0.0
	_launch_time = 0.0
	phase = "launching" if bool(settings["launch"]) else "flying"


## Spin up, then climb straight up to RISE_HEIGHT and hand over at a hover.
func _launch_step(delta: float) -> void:
	_launch_time += delta
	_rotor_speed = clampf(_launch_time / SPIN_UP_TIME, 0.0, 1.0)
	throttle = 0.5 * _rotor_speed
	if _launch_time > SPIN_UP_TIME:
		var t := clampf((_launch_time - SPIN_UP_TIME) / RISE_TIME, 0.0, 1.0)
		var old_y := global_position.y
		global_position.y = home_pad.y + GROUND_Y + RISE_HEIGHT * smoothstep(0.0, 1.0, t)
		vel = Vector3(0.0, (global_position.y - old_y) / maxf(delta, 0.0001), 0.0)
		if global_position.y > home_pad.y + GROUND_Y + 2.0:
			_airborne = true
			_has_flown = true
		if t >= 1.0:
			throttle = 0.5
			phase = "flying"


func _nudge_heading(angle: float) -> void:
	_yaw += angle


func _ground_steer(delta: float, _speed: float) -> void:
	_yaw -= float(_last_input.get("roll", 0.0)) * YAW_RATE * 0.6 * delta
	_pitch = lerpf(_pitch, 0.0, minf(1.0, 4.0 * delta))
	_roll = lerpf(_roll, 0.0, minf(1.0, 4.0 * delta))
	rotation = Vector3(_pitch, _yaw, _roll)


## Rotor aircraft: S brings you down (like F); B is the brake.
func _read_input() -> Dictionary:
	var input := super._read_input()
	if Keybinds.held("back"):
		input["throttle"] = -1.0
	var touch_brake: bool = touch != null and bool(touch.brake_held)
	input["brake"] = Keybinds.held("brake") or touch_brake
	return input


func _touch_pitch_sign() -> float:
	return -1.0


func _flight_step(delta: float, input: Dictionary) -> void:
	var assist := bool(settings["assist"])
	var forward_cmd := -float(input["pitch"])
	var turn_cmd := float(input["roll"])
	var braking := bool(input["brake"])

	# Collective.
	var max_accel := float(spec["thrust"])
	var accel_up := 0.0
	if assist:
		var target := 0.0
		if float(input["throttle"]) > 0.0:
			target = CLIMB_RATE
		elif float(input["throttle"]) < 0.0:
			# Slow down near the ground so a held "down" still lands softly.
			target = -minf(DESCENT_RATE, 1.2 + (global_position.y - _floor_y()) * 0.3)
		accel_up = clampf(9.8 + (target - vel.y) * 3.0, 0.0, max_accel)
		throttle = accel_up / max_accel
	else:
		throttle = clampf(throttle + float(input["throttle"]) * THROTTLE_RATE * delta, 0.0, 1.0)
		accel_up = throttle * max_accel

	# Attitude. Nose down (negative pitch) flies forward.
	_yaw -= turn_cmd * YAW_RATE * delta
	if assist:
		_pitch = lerpf(_pitch, -forward_cmd * MAX_TILT, minf(1.0, 2.5 * delta))
	else:
		_pitch = clampf(_pitch - forward_cmd * 1.0 * delta, -1.0, 0.8)
		_pitch = lerpf(_pitch, 0.0, minf(1.0, 0.15 * delta))
	_roll = lerpf(_roll, -turn_cmd * 0.3, minf(1.0, 3.0 * delta))
	rotation = Vector3(_pitch, _yaw, _roll)

	# Forces.
	var up := global_transform.basis.y
	var accel := up * accel_up + Vector3.DOWN * 9.8
	accel.x -= vel.x * HORIZONTAL_DRAG * (4.0 if braking else 1.0)
	accel.z -= vel.z * HORIZONTAL_DRAG * (4.0 if braking else 1.0)
	accel.y -= vel.y * VERTICAL_DRAG
	vel += accel * delta
	_rotor_speed = lerpf(_rotor_speed, 1.0, minf(1.0, 2.0 * delta))

	if global_position.y <= _floor_y() + 0.05 and not _airborne:
		# Sitting on the ground: no thrust, no sliding.
		if accel_up < 9.8:
			vel.y = minf(vel.y, 0.0)


func _animate_parts(delta: float) -> void:
	var spin := _rotor_speed * (6.0 + throttle * 30.0)
	if _rotor != null:
		_rotor.rotation.y += spin * delta
	if _tail_rotor != null:
		_tail_rotor.rotation.x += spin * 1.4 * delta


# --- Vertical landing on the helipad ---

func can_autoland() -> bool:
	return active and bool(settings["land"]) and phase == "flying" and _airborne \
		and _flat_distance(global_position, home_pad) <= LAND_RANGE and altitude() <= 150.0


func start_autoland() -> void:
	super.start_autoland()
	_al = "transit"
	_al_clock = 0.0


func _autoland_step(delta: float) -> void:
	_al_clock += delta
	var pad_top := home_pad.y + GROUND_Y
	var to_pad := Vector2(home_pad.x - global_position.x, home_pad.z - global_position.z)
	var dist := to_pad.length()
	var hv := Vector2(vel.x, vel.z)
	var vy := 0.0
	var tilt := 0.0
	_rotor_speed = lerpf(_rotor_speed, 1.0, minf(1.0, 2.0 * delta))
	throttle = 0.5
	if _al == "transit":
		_warning = "AUTO-LAND: TO HELIPAD"
		var cruise := maxf(pad_top + 22.0, minf(global_position.y, pad_top + 60.0))
		vy = clampf((cruise - global_position.y) * 0.8, -5.0, 5.0)
		var goal := minf(TRANSIT_SPEED, dist * 0.4)
		hv = hv.move_toward(to_pad.normalized() * goal if dist > 0.01 else Vector2.ZERO, 7.0 * delta)
		tilt = clampf(hv.length() / TRANSIT_SPEED, 0.0, 1.0) * 0.18
		if dist > 25.0:
			_yaw += clampf(angle_difference(_yaw, atan2(-to_pad.x, -to_pad.y)), -0.8 * delta, 0.8 * delta)
		if dist < 2.5 and hv.length() < 3.0:
			_al = "descend"
			_al_clock = 0.0
	elif _al == "descend":
		_warning = "AUTO-LAND: DESCENDING"
		var height := global_position.y - pad_top
		var hold := (to_pad * 1.2).limit_length(3.0)
		hv = hv.move_toward(hold, 6.0 * delta)
		vy = -clampf(height * 0.35 + 0.7, 0.7, 4.5)
		var home_yaw := atan2(home_pad.x, home_pad.z)
		_yaw += clampf(angle_difference(_yaw, home_yaw), -0.6 * delta, 0.6 * delta)
		if height <= 0.05:
			global_position.y = pad_top
			_al = "spool"
			_al_clock = 0.0
			_airborne = false
			vel = Vector3.ZERO
			landed.emit({"quality": "smooth", "damage": 0, "auto_exit": false})
	elif _al == "spool":
		_warning = "AUTO-LAND: ROTORS STOPPING"
		hv = Vector2.ZERO
		throttle = 0.0
		_rotor_speed = lerpf(_rotor_speed, 0.0, minf(1.0, 2.5 * delta))
		global_position.y = pad_top
		if _al_clock > 1.6:
			_al = ""
			phase = "flying"
			vel = Vector3.ZERO
			_has_flown = true
			landed.emit({"quality": "assisted", "damage": 0, "auto_exit": true})
	_pitch = lerpf(_pitch, -tilt, minf(1.0, 3.0 * delta))
	_roll = lerpf(_roll, 0.0, minf(1.0, 3.0 * delta))
	rotation = Vector3(_pitch, _yaw, _roll)
	if _al != "spool":
		vel = Vector3(hv.x, vy, hv.y)
		global_position += vel * delta
