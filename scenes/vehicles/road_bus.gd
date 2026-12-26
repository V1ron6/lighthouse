extends Node3D
## Stage 83: a bus that drives in a straight line between points (pure scenery, no boarding).
## "troop" is the olive armoured military bus; "coach" is the white-and-amber civilian coach.
## Forward is -Z, the origin is on the ground in the middle. Call goto(target) and wait for
## `arrived`. Wheels spin, and the bus hides itself when it is far from the camera.

signal arrived

const TradeSim := preload("res://scripts/trade_sim.gd")

const LENGTH := 12.0
const WIDTH := 3.0
const HIDE_DISTANCE := 2200.0

var kind := "coach"
var speed := 28.0
var moving := false
var _target := Vector3.ZERO
var _wheels: Array[Node3D] = []
var _tick := 0.0
var _engine: AudioStreamPlayer3D


func setup(bus_kind: String, bus_speed: float) -> void:
	kind = bus_kind
	speed = bus_speed
	_build()


func door_position() -> Vector3:
	# Right-hand door, just behind the cab, on the ground.
	return global_transform * Vector3(WIDTH * 0.5 + 0.4, 0.0, -LENGTH * 0.25)


func goto(target: Vector3) -> void:
	_target = target
	moving = true
	if _engine == null:
		_engine = Sfx.make_loop_player("engine", -10.0, 45.0)
		if _engine != null:
			add_child(_engine)
	if _engine != null and not _engine.playing:
		_engine.play()
	Sfx.play_at("horn", global_position, -6.0, 70.0)


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			visible = cam.global_position.distance_to(global_position) < HIDE_DISTANCE
	if not moving:
		return
	var flat := Vector3(_target.x - global_position.x, 0.0, _target.z - global_position.z)
	var dist := flat.length()
	if dist < 2.5:
		moving = false
		if _engine != null:
			_engine.stop()
		Sfx.play_at("horn", global_position, -9.0, 60.0)
		arrived.emit()
		return
	var dir := flat / dist
	var want_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, want_yaw, clampf(delta * 2.5, 0.0, 1.0))
	# Slow down for the stop.
	var v := minf(speed, maxf(4.0, dist * 0.5))
	var step := minf(v * delta, dist)
	var p := global_position + dir * step
	p.y = TradeSim.terrain_height(p.x, p.z)
	global_position = p
	for wheel in _wheels:
		wheel.rotation.x -= step / 0.55


func _build() -> void:
	var troop := kind == "troop"
	var body_col := Color(0.28, 0.34, 0.2) if troop else Color(0.93, 0.93, 0.9)
	var trim_col := Color(0.16, 0.2, 0.12) if troop else Color(0.95, 0.68, 0.12)
	var body := _mat(body_col, 0.0)
	var trim := _mat(trim_col, 0.0)
	var dark := _mat(Color(0.08, 0.09, 0.1), 0.0)
	var glass := _mat(Color(0.1, 0.22, 0.3) if not troop else Color(0.06, 0.12, 0.14), 0.2)
	var glow := _mat(Color(1.0, 0.85, 0.5), 2.0)
	var red := _mat(Color(1.0, 0.1, 0.08), 2.0)
	var h := 3.4 if not troop else 3.0
	_box(body, Vector3(WIDTH, h, LENGTH), Vector3(0.0, 0.7 + h * 0.5, 0.0))
	_box(trim, Vector3(WIDTH + 0.06, 0.5, LENGTH + 0.06), Vector3(0.0, 1.2, 0.0))
	_box(dark, Vector3(WIDTH - 0.2, 0.7, LENGTH - 0.4), Vector3(0.0, 0.55, 0.0))
	# Windscreen, rear window and side window bands.
	_box(glass, Vector3(WIDTH - 0.3, 1.2, 0.1), Vector3(0.0, 0.7 + h * 0.7, -LENGTH * 0.5 - 0.03))
	_box(glass, Vector3(WIDTH - 0.6, 0.9, 0.1), Vector3(0.0, 0.7 + h * 0.7, LENGTH * 0.5 + 0.03))
	var band := 0.55 if troop else 1.1
	for side in [-1.0, 1.0]:
		_box(glass, Vector3(0.08, band, LENGTH - 3.2), Vector3(side * (WIDTH * 0.5 + 0.02), 0.7 + h * 0.72, 0.8))
		# Door.
		_box(dark, Vector3(0.1, 2.3, 1.1), Vector3(side * (WIDTH * 0.5 + 0.03), 1.95, -LENGTH * 0.25))
		# Headlights, tail lights, mirrors.
		_box(glow, Vector3(0.45, 0.3, 0.1), Vector3(side * 1.0, 1.1, -LENGTH * 0.5 - 0.05))
		_box(red, Vector3(0.35, 0.25, 0.1), Vector3(side * 1.1, 1.2, LENGTH * 0.5 + 0.05))
		_box(dark, Vector3(0.1, 0.5, 0.15), Vector3(side * (WIDTH * 0.5 + 0.35), 2.4, -LENGTH * 0.5 + 0.6))
		# Wheels on three axles (cylinders, spun while driving).
		for z in [-LENGTH * 0.33, LENGTH * 0.2, LENGTH * 0.36]:
			var wheel := Node3D.new()
			wheel.position = Vector3(side * (WIDTH * 0.5 - 0.1), 0.55, z)
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.55
			cyl.bottom_radius = 0.55
			cyl.height = 0.45
			cyl.radial_segments = 10
			var mi := MeshInstance3D.new()
			mi.mesh = cyl
			mi.material_override = dark
			mi.rotation.z = PI * 0.5
			wheel.add_child(mi)
			# A hub bar so the spin is visible.
			_box_in(wheel, trim, Vector3(0.5, 0.15, 0.9), Vector3.ZERO)
			add_child(wheel)
			_wheels.append(wheel)
	if troop:
		# Armour plates, roof turret with barrel, antenna and a hazard stripe.
		_box(trim, Vector3(WIDTH + 0.2, 0.5, 2.5), Vector3(0.0, 1.9, -LENGTH * 0.5 + 1.4))
		_box(trim, Vector3(1.6, 0.6, 1.6), Vector3(0.0, 0.7 + h + 0.3, 1.0))
		_box(dark, Vector3(0.18, 0.18, 1.8), Vector3(0.0, 0.7 + h + 0.4, -0.4))
		_box(dark, Vector3(0.05, 1.6, 0.05), Vector3(1.0, 0.7 + h + 0.8, 3.5))
		_box(_mat(Color(0.95, 0.75, 0.1), 0.0), Vector3(WIDTH + 0.08, 0.2, 1.0), Vector3(0.0, 0.7 + h * 0.2, LENGTH * 0.5 - 1.2))
	else:
		# Roof air-con unit, destination board and a front amber strip.
		_box(dark, Vector3(1.6, 0.4, 3.0), Vector3(0.0, 0.7 + h + 0.2, 1.5))
		_box(glow, Vector3(2.0, 0.4, 0.1), Vector3(0.0, 0.7 + h - 0.25, -LENGTH * 0.5 - 0.06))
		_box(trim, Vector3(WIDTH + 0.08, 0.2, LENGTH + 0.08), Vector3(0.0, 0.7 + h * 0.5 - 0.5, 0.0))


func _mat(color: Color, glow_energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if glow_energy > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow_energy
	return m


func _box(material: Material, size: Vector3, pos: Vector3) -> void:
	_box_in(self, material, size, pos)


func _box_in(parent: Node3D, material: Material, size: Vector3, pos: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
