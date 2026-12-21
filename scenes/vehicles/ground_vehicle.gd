extends "res://scenes/vehicles/aircraft.gd"
## Land vehicles: Buggy, Armoured car and Battle tank. They share boarding, damage, weapons,
## the chase camera and the pad logic with the aircraft (see aircraft.gd) but drive on the ground.
##
## Controls:  W accelerate   S brake, then reverse   F coast   A/D steer (needs speed)
##            Space fire (aim assist helps)   E when stopped near the base to get out.
## Vehicles stay on the ground, are pushed round the lighthouse, the hangar and the tower,
## and can drive all the way out to the colonies (press E near one to dock).

const TradeSim := preload("res://scripts/trade_sim.gd")
const WaterKit := preload("res://scripts/water_kit.gd")

const ACCEL_FACTOR := 0.4   ## of top speed per second
const BRAKE_RATE := 26.0
const COAST_DRAG := 5.0
const REVERSE_FACTOR := 0.35
const OBSTACLES := [
	# [centre x, centre z, radius]: the lighthouse and the control tower
	[0.0, 0.0, 6.3], [99.0, 30.0, 6.75],
]
const HANGAR_RECT := Rect2(1.5, 22.5, 82.5, 21.0)

var _wheels: Array[Node3D] = []
var _wheel_radius := 0.5
var _lean := 0.0
var _turret: Node3D
var _inside_fence := true
var _last_dry := Vector2.INF
var _route := {}


func _build_model() -> void:
	var hull_color: Color = spec["hull_color"]
	var accent: Color = spec["accent"]
	match item_id:
		"armoured_car":
			_build_armoured_car(hull_color, accent)
		"battle_tank":
			_build_tank(hull_color, accent)
		_:
			_build_buggy(hull_color, accent)


# --- Models (all boxes and low-sided cylinders; the ground is at local y = -GROUND_Y) ---

func _m(color: Color, glow: float = 0.0, metallic: float = 0.3) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.6
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


func _part(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = rot
	parent.add_child(instance)
	return instance


func _tube(parent: Node3D, radius: float, length: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, sides: int = 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = rot
	parent.add_child(instance)
	return instance


## A wheel that spins about the x axis: tyre, hub and one spoke so the spin is visible.
func _wheel(pos: Vector3, radius: float, width: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	_model.add_child(holder)
	_tube(holder, radius, width, Vector3.ZERO, _m(Color(0.07, 0.07, 0.08), 0.0, 0.0), Vector3(0, 0, PI * 0.5), 10)
	_tube(holder, radius * 0.5, width * 1.05, Vector3.ZERO, _m(Color(0.6, 0.62, 0.68), 0.0, 0.7), Vector3(0, 0, PI * 0.5), 8)
	_part(holder, Vector3(width * 1.1, radius * 1.5, radius * 0.18), Vector3.ZERO, _m(Color(0.3, 0.3, 0.34)))
	_wheels.append(holder)
	_wheel_radius = radius


func _lights(front_z: float, y: float, half_width: float, accent: Color) -> void:
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.28, 0.2, 0.08), Vector3(side * half_width, y, front_z), _m(Color(1.0, 0.95, 0.8), 2.5))
		_part(_model, Vector3(0.28, 0.14, 0.08), Vector3(side * half_width, y, -front_z), _m(Color(1.0, 0.2, 0.15), 1.6))
	_part(_model, Vector3(half_width * 1.6, 0.05, 0.05), Vector3(0, y + 0.3, front_z), _m(accent, 1.8))


func _gun(parent: Node3D, pos: Vector3, length: float, radius: float, accent: Color) -> void:
	_tube(parent, radius, length, pos + Vector3(0, 0, -length * 0.5), _m(Color(0.15, 0.16, 0.2), 0.0, 0.7), Vector3(PI * 0.5, 0, 0), 8)
	_tube(parent, radius * 1.6, 0.14, pos + Vector3(0, 0, -length), _m(accent, 1.2), Vector3(PI * 0.5, 0, 0), 8)


func _build_buggy(hull_color: Color, accent: Color) -> void:
	var body := _m(hull_color)
	var dark := _m(Color(0.1, 0.11, 0.14), 0.0, 0.5)
	_part(_model, Vector3(1.7, 0.4, 3.6), Vector3(0, -0.1, 0.0), body)
	_part(_model, Vector3(1.5, 0.25, 1.2), Vector3(0, 0.15, -1.2), body, Vector3(0.18, 0, 0))
	_part(_model, Vector3(1.4, 0.18, 1.2), Vector3(0, 0.2, 1.2), dark)
	_part(_model, Vector3(1.2, 0.15, 0.9), Vector3(0, 0.05, 0.1), _m(Color(0.2, 0.2, 0.25)))
	# Roll cage.
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.08, 1.0, 0.08), Vector3(side * 0.7, 0.55, -0.3), dark, Vector3(0.15, 0, 0))
		_part(_model, Vector3(0.08, 1.0, 0.08), Vector3(side * 0.7, 0.55, 0.9), dark, Vector3(-0.15, 0, 0))
		_part(_model, Vector3(0.08, 0.08, 1.45), Vector3(side * 0.7, 1.05, 0.3), dark)
	_part(_model, Vector3(1.5, 0.08, 0.08), Vector3(0, 1.05, -0.2), dark)
	# Seat, spoiler and a roof gun.
	_part(_model, Vector3(0.9, 0.5, 0.2), Vector3(0, 0.55, 0.5), _m(Color(0.15, 0.15, 0.2), 0.0, 0.0))
	_part(_model, Vector3(1.6, 0.08, 0.4), Vector3(0, 0.95, 1.75), body)
	_part(_model, Vector3(0.08, 0.5, 0.3), Vector3(-0.6, 0.7, 1.7), dark)
	_part(_model, Vector3(0.08, 0.5, 0.3), Vector3(0.6, 0.7, 1.7), dark)
	_turret = Node3D.new()
	_turret.position = Vector3(0, 1.2, 0.2)
	_model.add_child(_turret)
	_part(_turret, Vector3(0.3, 0.25, 0.4), Vector3.ZERO, dark)
	_gun(_turret, Vector3(0, 0.05, -0.15), 1.1, 0.05, accent)
	for sx in [-0.95, 0.95]:
		_wheel(Vector3(sx, -0.25, -1.2), 0.45, 0.4)
		_wheel(Vector3(sx, -0.25, 1.2), 0.5, 0.45)
	_lights(-1.8, 0.2, 0.55, accent)


func _build_armoured_car(hull_color: Color, accent: Color) -> void:
	var body := _m(hull_color)
	var dark := _m(Color(0.1, 0.11, 0.14), 0.0, 0.5)
	_part(_model, Vector3(2.3, 0.9, 5.6), Vector3(0, 0.15, 0.0), body)
	_part(_model, Vector3(2.0, 0.5, 1.6), Vector3(0, 0.5, -1.9), body, Vector3(0.45, 0, 0))
	_part(_model, Vector3(2.1, 0.7, 2.6), Vector3(0, 0.95, 0.6), body)
	_part(_model, Vector3(1.8, 0.35, 0.06), Vector3(0, 1.05, -0.72), _m(accent.darkened(0.3), 1.0))
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.06, 0.9, 5.2), Vector3(side * 1.18, 0.15, 0.0), dark)
		_part(_model, Vector3(0.1, 0.2, 2.2), Vector3(side * 1.12, 1.0, 0.6), _m(accent, 0.8))
	# Turret ring and gun.
	_tube(_model, 0.8, 0.2, Vector3(0, 1.4, 0.6), dark, Vector3.ZERO, 10)
	_turret = Node3D.new()
	_turret.position = Vector3(0, 1.7, 0.6)
	_model.add_child(_turret)
	_part(_turret, Vector3(1.3, 0.5, 1.4), Vector3.ZERO, body)
	_part(_turret, Vector3(0.5, 0.3, 0.4), Vector3(0, 0.0, -0.8), dark)
	_gun(_turret, Vector3(0, 0.0, -0.9), 1.6, 0.09, accent)
	_part(_model, Vector3(0.05, 0.9, 0.05), Vector3(0.9, 1.4, 2.0), dark)
	for sx in [-1.2, 1.2]:
		_wheel(Vector3(sx, -0.1, -1.9), 0.55, 0.5)
		_wheel(Vector3(sx, -0.1, 0.0), 0.55, 0.5)
		_wheel(Vector3(sx, -0.1, 1.9), 0.55, 0.5)
	_lights(-2.8, 0.45, 0.8, accent)


func _build_tank(hull_color: Color, accent: Color) -> void:
	var body := _m(hull_color)
	var dark := _m(Color(0.1, 0.11, 0.14), 0.0, 0.5)
	# Tracks: a long dark slab each side with road wheels along it.
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.8, 0.8, 5.6), Vector3(side * 1.45, -0.05, 0.0), dark)
		_part(_model, Vector3(0.8, 0.6, 1.4), Vector3(side * 1.45, 0.0, -3.0), dark, Vector3(0.5, 0, 0))
		_part(_model, Vector3(0.9, 0.12, 5.4), Vector3(side * 1.45, 0.4, 0.0), body)
		for k in 5:
			_wheel(Vector3(side * 1.45, -0.2, -2.2 + 1.1 * float(k)), 0.38, 0.6)
	# Hull and turret.
	_part(_model, Vector3(2.2, 0.8, 5.8), Vector3(0, 0.15, 0.0), body)
	_part(_model, Vector3(2.0, 0.4, 1.8), Vector3(0, 0.45, -2.5), body, Vector3(0.4, 0, 0))
	_part(_model, Vector3(1.8, 0.1, 5.0), Vector3(0, 0.6, 0.3), _m(accent.darkened(0.4), 0.6))
	_turret = Node3D.new()
	_turret.position = Vector3(0, 1.0, 0.4)
	_model.add_child(_turret)
	_part(_turret, Vector3(2.0, 0.8, 2.4), Vector3.ZERO, body)
	_part(_turret, Vector3(1.6, 0.5, 1.0), Vector3(0, 0.1, -1.4), body, Vector3(0.3, 0, 0))
	_part(_turret, Vector3(0.6, 0.35, 0.8), Vector3(0.6, 0.6, 0.4), dark)
	_part(_turret, Vector3(0.06, 0.9, 0.06), Vector3(-0.7, 0.9, 1.0), dark)
	_gun(_turret, Vector3(0, 0.1, -1.7), 3.4, 0.13, accent)
	_part(_turret, Vector3(0.5, 0.06, 0.06), Vector3(0, 0.15, -1.5), _m(accent, 1.5))
	_lights(-3.0, 0.2, 0.7, accent)


# --- Driving ---

func _begin_launch() -> void:
	rotation = Vector3.ZERO
	global_position = home_pad + Vector3(0.0, GROUND_Y, 0.0)
	vel = Vector3.ZERO
	throttle = 0.0
	phase = "flying"
	var fence = get_tree().get_first_node_in_group("fence")
	if fence != null:
		_inside_fence = Vector2(global_position.x - fence.centre.x, global_position.z - fence.centre.z).length() < fence.radius


var _steer := 0.0


## On a gamepad the left stick drives: up is gas, down is brake and reverse, sideways steers.
func _read_input() -> Dictionary:
	var input := super._read_input()
	if touch != null:
		input["throttle"] = clampf(float(input["throttle"]) + maxf(0.0, -touch.move_vector.y), -1.0, 1.0)
		if touch.move_vector.y > 0.3:
			input["brake"] = true
		input["pitch"] = 0.0
	return input


func _flight_step(delta: float, input: Dictionary) -> void:
	var top := float(spec["speed"])
	var forward := -global_transform.basis.z
	var speed := vel.dot(forward)
	# In a ford the car is bogged down: the deeper the water, the slower it can go.
	var wet := WaterKit.car_factor(global_position.x, global_position.z, global_position.y)
	if wet < 1.0:
		var crawl := top * wet
		speed = move_toward(speed, clampf(speed, -crawl, crawl), 40.0 * delta)
		top = crawl
	var gas := float(input["throttle"])
	if bool(input["brake"]):
		if speed > 0.5:
			speed = maxf(0.0, speed - BRAKE_RATE * delta)
		else:
			speed = maxf(-top * REVERSE_FACTOR, speed - top * ACCEL_FACTOR * 0.6 * delta)
	elif gas > 0.0:
		speed = minf(top, speed + top * ACCEL_FACTOR * gas * delta)
	else:
		speed = move_toward(speed, 0.0, COAST_DRAG * delta)
	throttle = clampf(absf(speed) / top, 0.0, 1.0)
	# Steering needs speed; reversing flips it like a real car.
	# The wheel eases toward the key (and back to centre), and turns less at speed.
	var wanted := float(input["roll"])
	var rate := 2.2 if absf(wanted) > 0.01 else 4.0
	_steer = move_toward(_steer, wanted, rate * delta)
	var steer := _steer
	var grip := clampf(absf(speed) / (top * 0.25), 0.0, 1.0)
	var at_speed := lerpf(1.0, 0.45, clampf(absf(speed) / top, 0.0, 1.0))
	rotate_y(-steer * float(spec.get("turn", 1.7)) * grip * at_speed * signf(speed) * delta)
	_lean = lerpf(_lean, -steer * grip * 0.06, minf(1.0, 6.0 * delta))
	forward = -global_transform.basis.z
	vel = forward * speed


func _after_move(delta: float) -> void:
	# Ride the road: raised asphalt, the depot apron, colony ramps and platforms.
	# Bridges: the deck (and its ramps) is the ground; the river underneath does not matter.
	var deck := WaterKit.deck_height(global_position.x, global_position.z)
	var ground := deck if deck > -100.0 else TradeSim.surface_height(global_position.x, global_position.z) - WaterKit.depth_at(global_position.x, global_position.z)
	global_position.y = lerpf(global_position.y, GROUND_Y + ground, minf(1.0, 12.0 * delta))
	vel.y = 0.0
	# Walk round the lighthouse, the tower and the hangar.
	var p := Vector2(global_position.x, global_position.z)
	for o in OBSTACLES:
		var centre := Vector2(float(o[0]), float(o[1]))
		var radius := float(o[2])
		var away := p - centre
		if away.length() < radius:
			p = centre + (away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * radius
			vel *= 0.6
	if HANGAR_RECT.has_point(p):
		var left := p.x - HANGAR_RECT.position.x
		var right := HANGAR_RECT.end.x - p.x
		var top := p.y - HANGAR_RECT.position.y
		var bottom := HANGAR_RECT.end.y - p.y
		var least := minf(minf(left, right), minf(top, bottom))
		if least == left:
			p.x = HANGAR_RECT.position.x
		elif least == right:
			p.x = HANGAR_RECT.end.x
		elif least == top:
			p.y = HANGAR_RECT.position.y
		else:
			p.y = HANGAR_RECT.end.y
		vel *= 0.6
	# The perimeter fence is solid unless a segment is broken or the gate is open.
	var fence = get_tree().get_first_node_in_group("fence")
	if fence != null:
		var centre := Vector2(fence.centre.x, fence.centre.z)
		var rel := p - centre
		var r := rel.length()
		if absf(r - fence.radius) < 1.8 and fence.solid_at(Vector3(p.x, 0.0, p.y)):
			var keep: float = float(fence.radius) - 2.0 if _inside_fence else float(fence.radius) + 2.0
			p = centre + rel.normalized() * keep
			vel *= 0.4
		elif absf(r - fence.radius) >= 1.8:
			_inside_fence = r < fence.radius
	global_position.x = p.x
	global_position.z = p.y
	# Deep water stops a car at the bank.
	if WaterKit.water_depth(p.x, p.y, global_position.y) > WaterKit.MAX_FORD:
		if _last_dry != Vector2.INF:
			global_position.x = _last_dry.x
			global_position.z = _last_dry.y
			vel = Vector3.ZERO
			_warning = "DEEP WATER - CAN'T CROSS"
	else:
		_last_dry = p
	if p.length() > arena_radius:
		_warning = "LEAVING AREA"
		var back := -p.normalized()
		var back3 := Vector3(back.x, 0.0, back.y)
		vel = vel.lerp(back3 * vel.length(), minf(1.0, 3.0 * delta))
		global_position += back3 * 40.0 * delta


func _animate_parts(delta: float) -> void:
	var spin := vel.dot(-global_transform.basis.z) / _wheel_radius * delta
	for wheel in _wheels:
		wheel.rotation.x -= spin
	_model.rotation.z = _lean
	if _turret != null and active and phase == "flying" and not patrolling:
		# The turret swings towards the nearest alien in range, otherwise straight ahead.
		var target_yaw := 0.0
		var best := 60.0
		for enemy in get_tree().get_nodes_in_group("enemies"):
			var node := enemy as Node3D
			if node == null:
				continue
			var d := node.global_position.distance_to(global_position)
			if d < best:
				best = d
				var local := to_local(node.global_position)
				target_yaw = atan2(-local.x, -local.z)
		_turret.rotation.y = lerp_angle(_turret.rotation.y, clampf(target_yaw, -2.5, 2.5), minf(1.0, 6.0 * delta))
	elif _turret != null:
		_turret.rotation.y = lerp_angle(_turret.rotation.y, 0.0, minf(1.0, 4.0 * delta))


## Guard duty: drive back and forth along an arc of the fence ring (a0 to a1, radians) and shoot
## aliens in range. A guard vehicle is not a "jet" node, so it never opens the gate.
func start_guard_route(centre: Vector3, radius: float, a0: float, a1: float) -> void:
	patrolling = true
	active = false
	_route = {"c": centre, "r": radius, "a0": a0, "a1": a1, "a": a0, "dir": 1.0, "pause": 0.0}
	_patrol_step(0.0)


func _patrol_step(delta: float) -> void:
	if _route.is_empty():
		return
	var radius: float = _route["r"]
	var dir: float = _route["dir"]
	var angle: float = _route["a"]
	var speed := float(spec["speed"]) * 0.3
	var pause: float = _route["pause"]
	if pause > 0.0:
		_route["pause"] = pause - delta
		speed = 0.0
	else:
		angle += dir * speed / radius * delta
		if angle >= float(_route["a1"]):
			angle = float(_route["a1"])
			_route["dir"] = -1.0
			_route["pause"] = 2.5
		elif angle <= float(_route["a0"]):
			angle = float(_route["a0"])
			_route["dir"] = 1.0
			_route["pause"] = 2.5
		_route["a"] = angle
	var centre: Vector3 = _route["c"]
	global_position = centre + Vector3(cos(angle), 0.0, sin(angle)) * radius + Vector3(0.0, GROUND_Y, 0.0)
	var heading := Vector3(-sin(angle) * dir, 0.0, cos(angle) * dir)
	rotation.y = lerp_angle(rotation.y, atan2(-heading.x, -heading.z), minf(1.0, 3.0 * delta) if delta > 0.0 else 1.0)
	vel = heading * speed
	_animate_parts(delta)
	if _cooldown <= 0.0:
		var best := 70.0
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
			_cooldown = float(spec["interval"]) * 3.0
			_fire((target.global_position + Vector3(0.0, 0.6, 0.0) - global_position).normalized())


## Stopped: you can get out anywhere.
func can_exit() -> bool:
	return active and phase == "flying" and Vector2(vel.x, vel.z).length() < 2.5


func can_autoland() -> bool:
	return false


func _camera_target() -> Vector3:
	var forward := -global_transform.basis.z
	var flat := Vector3(forward.x, 0.0, forward.z)
	if flat.length() < 0.01:
		flat = Vector3(0.0, 0.0, -1.0)
	return global_position - flat.normalized() * 9.0 + Vector3(0.0, 3.6, 0.0)


func _aim_camera() -> void:
	var forward := -global_transform.basis.z
	camera.look_at(global_position + forward * 10.0 + Vector3(0.0, 1.0, 0.0), Vector3.UP)


func status_text() -> String:
	var text := "%s   speed %d km/h   hull %d/%d" % [display_name.to_upper(), int(speed_kmh()), hull, max_hull]
	text += "\n%s accelerate, %s brake / reverse, %s/%s steer, Space fire" % [Keybinds.label("forward"), Keybinds.label("back"), Keybinds.label("left"), Keybinds.label("right")]
	if can_exit():
		text += "   (stop near the base and press %s to get out)" % Keybinds.label("use")
	if _warning != "":
		text += "\n!! " + _warning
	return text
