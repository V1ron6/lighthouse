extends "res://scenes/vehicles/aircraft.gd"
## Fixed-wing aircraft with a simple but honest flight model.
##   thrust     throttle times the engine's maximum, along the nose
##   lift       grows with the square of airspeed and with angle of attack, and collapses
##              past the stall angle: slow and nose high means you fall
##   drag       grows with the square of speed; the airbrake adds more
##   gravity    always
## Controls bite harder the faster you go. Launched by catapult (launch assist) at 40 m/s.
##
## Flight assist (on by default): wings level and flight path level when you let go,
## stall protection (limits nose-up and adds power when slow), and a pull-up near the ground.
## Turn it off (T) for raw control.

const AircraftKit := preload("res://scripts/aircraft_kit.gd")

const CATAPULT_ACCEL := 32.0
const CATAPULT_TIME := 1.25
## Low enough that the top speed is well past 500 km/h (thrust 24 gives about 720, 32 about 830).
const DRAG_K := 0.0006
const BRAKE_DRAG := 0.012
const INDUCED_K := 0.002
const LIFT_K := 0.026
const AOA_GAIN := 5.5
const CL_MAX := 1.25
const STALL_AOA := 0.36
const PITCH_RATE := 1.1
const ROLL_RATE := 2.4
const CONTROL_SPEED := 20.0
const THROTTLE_RATE := 0.6
## How fast the throttle falls back on its own when W is not held (per second).
const THROTTLE_DECAY := 0.3

## Runway landing (auto-land): intercept the extended centre line, fly the glide slope, flare,
## touch down on the markings, roll out on the brakes.
const APPROACH_SPEED := 100.0  # fast while lining up, slowed on final
const FINAL_SPEED := 52.0
const GLIDE := 0.0612  # tan(3.5 degrees)
const TOUCHDOWN_PAST := 70.0  # metres beyond the threshold
const TURN_RATE := 0.95
const FLARE_HEIGHT := 11.0
const CAPTURE_RANGE := 1100.0
const FAF_DIST := 360.0  # the point where the final approach begins

var _launch_time := 0.0
var _al := ""
var _al_yaw := 0.0
var _al_pitch := 0.0
var _al_roll := 0.0
var _al_speed := 60.0
var _al_vy := 0.0
var _al_clock := 0.0
var _afterburner: StandardMaterial3D


func _build_model() -> void:
	var rig := AircraftKit.jet(spec["hull_color"], spec["accent"], item_id == "interceptor")
	_model.add_child(rig)
	_afterburner = rig.get_meta("afterburner") as StandardMaterial3D


func _touchdown_limits() -> Dictionary:
	return {"rough_sink": 3.0, "crash_sink": 7.0, "rough_speed": 48.0, "crash_speed": 72.0}


func _begin_launch() -> void:
	var toward := launch_dir if launch_dir != Vector3.ZERO else Vector3(-home_pad.x, 0.0, -home_pad.z).normalized()
	rotation = Vector3(0.0, atan2(-toward.x, -toward.z), 0.0)
	global_position = home_pad + Vector3(0.0, GROUND_Y, 0.0)
	vel = Vector3.ZERO
	throttle = 0.0
	_launch_time = 0.0
	phase = "launching" if bool(settings["launch"]) else "flying"


## The catapult: fixed acceleration down the deck, then you are flying.
func _launch_step(delta: float) -> void:
	_launch_time += delta
	var forward := -global_transform.basis.z
	vel = forward * CATAPULT_ACCEL * _launch_time
	global_position += vel * delta
	throttle = 1.0
	if _launch_time >= CATAPULT_TIME:
		throttle = 0.8
		vel.y = 3.0
		rotate_object_local(Vector3.RIGHT, 0.12)
		phase = "flying"


func _ground_steer(delta: float, speed: float) -> void:
	var roll_input := float(_last_input.get("roll", 0.0))
	rotate_y(-roll_input * 0.9 * delta * clampf(speed / 8.0, 0.0, 1.0))


func _flight_step(delta: float, input: Dictionary) -> void:
	var assist := bool(settings["assist"])
	var basis := global_transform.basis
	var forward := -basis.z
	var up := basis.y
	var right := basis.x
	var speed := vel.length()
	var local := basis.inverse() * vel
	var airspeed := maxf(-local.z, 0.0)
	var aoa := atan2(-local.y, maxf(airspeed, 0.1))
	var on_ground := global_position.y <= _floor_y() + 0.05 and not _airborne
	var stalled := absf(aoa) > STALL_AOA and airspeed > 4.0 and not on_ground

	var pitch_cmd := float(input["pitch"])
	var roll_cmd := float(input["roll"])
	throttle = clampf(throttle + float(input["throttle"]) * THROTTLE_RATE * delta, 0.0, 1.0)
	if float(input["throttle"]) == 0.0:
		throttle = maxf(0.0, throttle - THROTTLE_DECAY * delta)
	var braking := bool(input["brake"])

	if assist:
		if absf(roll_cmd) < 0.05:
			var bank_right := -asin(clampf(right.y, -1.0, 1.0))
			roll_cmd = clampf(-bank_right * 1.6, -1.0, 1.0)
		if absf(pitch_cmd) < 0.05 and not on_ground and speed > 5.0:
			var path := asin(clampf(vel.y / speed, -1.0, 1.0))
			pitch_cmd = clampf(-path * 1.5, -0.5, 0.5)
		# Stall protection.
		if aoa > STALL_AOA * 0.8:
			pitch_cmd = minf(pitch_cmd, -(aoa - STALL_AOA * 0.8) * 8.0)
		if airspeed < 26.0 and _airborne:
			throttle = maxf(throttle, 0.6)
		# Near the ground and diving away from the pad: pull up.
		var away := _flat_distance(global_position, home_pad) > 25.0
		if _airborne and away and global_position.y < 14.0 and vel.y < -5.0:
			pitch_cmd = 1.0
			_warning = "PULL UP"

	if stalled:
		_warning = "STALL"

	# Forces.
	var effectiveness := clampf(airspeed / CONTROL_SPEED, 0.15, 1.0)
	var cl := clampf(aoa * AOA_GAIN, -CL_MAX, CL_MAX)
	if stalled:
		cl *= 0.4
	var drag_k := DRAG_K + (BRAKE_DRAG if braking else 0.0) + INDUCED_K * cl * cl
	var thrust := forward * throttle * float(spec["thrust"])
	var lift := up * (cl * airspeed * airspeed * LIFT_K)
	var drag := Vector3.ZERO
	if speed > 0.01:
		drag = -vel / speed * drag_k * speed * speed
	var accel := thrust + lift + drag + Vector3.DOWN * 9.8
	vel += accel * delta
	# Air does not let a wing slide sideways.
	local = global_transform.basis.inverse() * vel
	vel -= right * local.x * minf(1.0, 1.5 * delta)

	# Rotation: control surfaces plus the aircraft's own tendency to follow the airflow.
	var pitch_rate := pitch_cmd * PITCH_RATE * effectiveness
	if not on_ground:
		pitch_rate -= aoa * (0.8 if assist else 0.35) * effectiveness
	if stalled:
		pitch_rate -= 0.8
	# Nose pointing high and almost no airflow (a tail slide): the controls do nothing, so the
	# nose falls through by itself. This is what used to leave you stuck looking at the sky.
	if _airborne and airspeed < 35.0 and forward.y > 0.5:
		pitch_rate -= 2.4 * (forward.y - 0.4) * (1.0 - airspeed / 35.0)
		if forward.y > 0.8:
			_warning = "STALL"
	var roll_rate := roll_cmd * ROLL_RATE * effectiveness
	var yaw_rate := -roll_cmd * 0.7 * effectiveness
	rotate_object_local(Vector3.RIGHT, pitch_rate * delta)
	rotate_object_local(Vector3.FORWARD, roll_rate * delta)
	rotate_object_local(Vector3.UP, yaw_rate * delta)

	if on_ground:
		rotation.x = clampf(rotation.x, 0.0, 0.26)


func _animate_parts(_delta: float) -> void:
	if _afterburner != null:
		var glow := 0.6 + throttle * 2.4
		_afterburner.emission_energy_multiplier = glow


# --- Runway landing ---

func can_autoland() -> bool:
	var rw := runway_info()
	if rw.is_empty():
		return super.can_autoland()
	if not (active and bool(settings["land"]) and phase == "flying" and _airborne):
		return false
	var to_threshold := Vector2(global_position.x - float(rw["x"]), global_position.z - float(rw["z0"]))
	return to_threshold.length() <= CAPTURE_RANGE and altitude() <= 450.0


func start_autoland() -> void:
	super.start_autoland()
	_al = "intercept"
	_al_yaw = rotation.y
	_al_pitch = rotation.x
	_al_roll = rotation.z
	_al_speed = clampf(vel.length(), 60.0, 140.0)
	_al_vy = vel.y
	_al_clock = 0.0


func _autoland_step(delta: float) -> void:
	var rw := runway_info()
	if rw.is_empty():
		super._autoland_step(delta)
		return
	_al_clock += delta
	var p := global_position
	var deck_top := float(rw["y"]) + GROUND_Y
	var td_z := float(rw["z0"]) - TOUCHDOWN_PAST
	var line_x := float(rw["x"])
	var height := p.y - deck_top
	var yaw_goal := _al_yaw
	var speed_goal := APPROACH_SPEED
	var vy_goal := 0.0
	var alpha := 0.05

	if _al == "intercept":
		_warning = "AUTO-LAND: LINING UP"
		throttle = 0.4
		var faf := Vector3(line_x, deck_top + FAF_DIST * GLIDE, td_z + FAF_DIST)
		var dx := faf.x - p.x
		var dz := faf.z - p.z
		var dist := Vector2(dx, dz).length()
		yaw_goal = atan2(-dx, -dz)
		var alt_goal := faf.y + clampf((dist - 150.0) * 0.12, 0.0, 220.0)
		vy_goal = clampf((alt_goal - p.y) * 0.6, -16.0, 8.0)
		var lined_up := p.z > td_z + 150.0 and absf(p.x - line_x) < 220.0 \
			and absf(angle_difference(_al_yaw, 0.0)) < 0.9
		if lined_up:
			_al = "final"
	elif _al == "final":
		_warning = "AUTO-LAND: FINAL"
		throttle = 0.3
		var run := maxf(p.z - td_z, 0.0)
		yaw_goal = -clampf((line_x - p.x) * 0.02, -0.7, 0.7) * clampf(run / 120.0, 0.0, 1.0)
		speed_goal = lerpf(FINAL_SPEED, APPROACH_SPEED, clampf((run - 150.0) / 750.0, 0.0, 1.0))
		var glide_h := run * GLIDE
		vy_goal = clampf(-_al_speed * GLIDE + (glide_h - height) * 0.5, -14.0, 6.0)
		if height < FLARE_HEIGHT:
			var k := clampf(height / FLARE_HEIGHT, 0.0, 1.0)
			vy_goal = -lerpf(0.6, 3.0, k)
			alpha = 0.05 + 0.1 * (1.0 - k)
			_warning = "AUTO-LAND: FLARE"
			throttle = 0.12
		if p.z < td_z - 200.0 or _al_clock > 240.0:
			_al = "intercept"  # overshot: go around
			_al_clock = 0.0
	elif _al == "rollout":
		_warning = "AUTO-LAND: ROLLOUT"
		throttle = 0.0
		var steer_x := -clampf((line_x - p.x) * 0.05, -0.1, 0.1)
		yaw_goal = steer_x
		var decel := 4.0 if _al_clock < 1.5 else 9.0
		_al_speed = maxf(0.0, _al_speed - decel * delta)

	# Heading, bank and speed follow their goals at believable rates.
	var turn := clampf(angle_difference(_al_yaw, yaw_goal), -TURN_RATE * delta, TURN_RATE * delta)
	_al_yaw += turn
	if _al != "rollout":
		_al_speed = move_toward(_al_speed, speed_goal, 12.0 * delta)
		_al_vy = move_toward(_al_vy, vy_goal, 10.0 * delta)
	var path := asin(clampf(_al_vy / maxf(_al_speed, 1.0), -0.5, 0.5))
	var pitch_goal := path + alpha
	var roll_goal := clampf(turn / maxf(delta, 0.0001) * 1.1, -0.6, 0.6)
	if _al == "rollout":
		pitch_goal = lerpf(0.12, 0.0, clampf(_al_clock / 1.5, 0.0, 1.0))
		roll_goal = 0.0
		path = 0.0
		_al_vy = 0.0
	_al_pitch = lerpf(_al_pitch, pitch_goal, minf(1.0, 3.0 * delta))
	_al_roll = lerpf(_al_roll, roll_goal, minf(1.0, 3.0 * delta))
	rotation = Vector3(_al_pitch, _al_yaw, _al_roll)

	var flat := Vector3(-sin(_al_yaw), 0.0, -cos(_al_yaw))
	vel = flat * _al_speed * cos(path) + Vector3.UP * _al_vy
	global_position += vel * delta

	if _al == "final" and global_position.y <= deck_top and _on_runway(rw):
		global_position.y = deck_top
		_al = "rollout"
		_al_clock = 0.0
		_al_vy = 0.0
		_airborne = false
		landed.emit({"quality": "smooth", "damage": 0, "auto_exit": false})
	elif _al == "rollout":
		global_position.y = deck_top
		if _al_speed < 2.5 or global_position.z < float(rw["z1"]) + 25.0:
			_al = ""
			phase = "flying"
			vel = Vector3.ZERO
			_has_flown = true
			rotation = Vector3(0.0, _al_yaw, 0.0)
			landed.emit({"quality": "assisted", "damage": 0, "auto_exit": true})


func _on_runway(rw: Dictionary) -> bool:
	return absf(global_position.x - float(rw["x"])) <= float(rw["half_w"]) + 1.0 \
		and global_position.z <= float(rw["z0"]) and global_position.z >= float(rw["z1"])
