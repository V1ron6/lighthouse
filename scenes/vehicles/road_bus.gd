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
const SEAT_ROWS := [-1.2, 0.2, 1.6, 3.0, 4.4]
var _display: Label3D = null
var _pax: Array[Node3D] = []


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
	if not troop:
		# Stage 117b: see-through glass, because the coach now has an interior.
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color.a = 0.32
	var glow := _mat(Color(1.0, 0.85, 0.5), 2.0)
	var red := _mat(Color(1.0, 0.1, 0.08), 2.0)
	var h := 3.4 if not troop else 3.0
	if troop:
		_box(body, Vector3(WIDTH, h, LENGTH), Vector3(0.0, 0.7 + h * 0.5, 0.0))
	else:
		_hollow_shell(body, h)
		_interior(dark, h)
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


## Stage 117b: the coach body as walls, roof and floor round the window bands, so it can be
## entered and seen into. Window openings match the glass boxes in `_build`.
func _hollow_shell(body: Material, h: float) -> void:
	var top := 0.7 + h
	var wx := WIDTH * 0.5 - 0.05
	var win_lo := 0.7 + h * 0.72 - 0.55
	var win_hi := 0.7 + h * 0.72 + 0.55
	for side in [-1.0, 1.0]:
		_box(body, Vector3(0.1, win_lo - 0.7, LENGTH), Vector3(side * wx, (0.7 + win_lo) * 0.5, 0.0))
		_box(body, Vector3(0.1, top - win_hi, LENGTH), Vector3(side * wx, (win_hi + top) * 0.5, 0.0))
		_box(body, Vector3(0.1, win_hi - win_lo, 2.4), Vector3(side * wx, (win_lo + win_hi) * 0.5, -4.8))
		_box(body, Vector3(0.1, win_hi - win_lo, 0.8), Vector3(side * wx, (win_lo + win_hi) * 0.5, 5.6))
		_box(body, Vector3(0.3, 0.9, 0.1), Vector3(side * 1.3, 0.7 + h * 0.7, LENGTH * 0.5 - 0.05))
	_box(body, Vector3(WIDTH - 0.1, 2.48 - 0.7, 0.1), Vector3(0.0, (0.7 + 2.48) * 0.5, -LENGTH * 0.5 + 0.05))
	_box(body, Vector3(WIDTH - 0.1, top - 3.68, 0.1), Vector3(0.0, (3.68 + top) * 0.5, -LENGTH * 0.5 + 0.05))
	_box(body, Vector3(WIDTH - 0.1, 2.63 - 0.7, 0.1), Vector3(0.0, (0.7 + 2.63) * 0.5, LENGTH * 0.5 - 0.05))
	_box(body, Vector3(WIDTH - 0.1, top - 3.53, 0.1), Vector3(0.0, (3.53 + top) * 0.5, LENGTH * 0.5 - 0.05))
	_box(body, Vector3(WIDTH, 0.2, LENGTH), Vector3(0.0, top - 0.1, 0.0))
	_box(_mat(Color(0.16, 0.17, 0.2), 0.0), Vector3(WIDTH - 0.2, 0.1, LENGTH - 0.2), Vector3(0.0, 1.05, 0.0))


## Seat rows either side of an aisle, grab poles, a cab with dash and wheel, ceiling lights,
## and a "next stop" display. Passengers are hidden until `set_passengers`.
func _interior(dark: Material, h: float) -> void:
	var fabric := _mat(Color(0.15, 0.3, 0.55), 0.0)
	var frame := _mat(Color(0.12, 0.13, 0.15), 0.0)
	var pole := _mat(Color(0.95, 0.68, 0.12), 0.0)
	var strip := _mat(Color(1.0, 0.95, 0.8), 2.2)
	var runner := _mat(Color(0.3, 0.32, 0.36), 0.0)
	var top := 0.7 + h
	_box(runner, Vector3(0.8, 0.02, LENGTH - 2.6), Vector3(0.0, 1.11, 0.6))
	for row in SEAT_ROWS.size():
		var rz: float = SEAT_ROWS[row]
		for side in [-1.0, 1.0]:
			var cx: float = side * 0.85
			_box(fabric, Vector3(0.95, 0.12, 0.5), Vector3(cx, 1.55, rz))
			_box(fabric, Vector3(0.95, 0.7, 0.1), Vector3(cx, 1.95, rz + 0.25))
			_box(frame, Vector3(0.08, 0.45, 0.4), Vector3(cx + side * 0.4, 1.3, rz))
			_box(frame, Vector3(0.08, 0.45, 0.4), Vector3(cx - side * 0.4, 1.3, rz))
	# Grab poles, a rail along the ceiling and stop buttons.
	for z in [-1.0, 1.0, 3.0, 4.8]:
		_box(pole, Vector3(0.05, top - 1.15, 0.05), Vector3(0.0, (top + 1.15) * 0.5, z))
	_box(pole, Vector3(0.05, 0.05, LENGTH - 3.0), Vector3(0.0, top - 0.35, 0.8))
	for z in [-0.3, 2.1, 4.1]:
		_box(_mat(Color(1.0, 0.15, 0.1), 1.4), Vector3(0.08, 0.1, 0.06), Vector3(0.0, 2.7, z))
	# Ceiling light strips and a soft interior light.
	for side in [-1.0, 1.0]:
		_box(strip, Vector3(0.18, 0.04, LENGTH - 3.0), Vector3(side * 0.5, top - 0.22, 0.6))
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, top - 0.7, 0.4)
	light.light_energy = 0.9
	light.omni_range = 9.0
	light.shadow_enabled = false
	add_child(light)
	# Cab: dash, wheel and driver's seat.
	_box(dark, Vector3(WIDTH - 0.5, 0.75, 0.5), Vector3(0.0, 1.55, -LENGTH * 0.5 + 0.45))
	_box(_mat(Color(0.3, 1.0, 0.8), 1.6), Vector3(0.5, 0.12, 0.02), Vector3(-0.6, 1.98, -LENGTH * 0.5 + 0.72))
	var wheel := _box_in(self, dark, Vector3(0.62, 0.05, 0.62), Vector3(-0.6, 2.2, -LENGTH * 0.5 + 1.15))
	wheel.rotation.x = 0.9
	_box(frame, Vector3(0.05, 0.5, 0.05), Vector3(-0.6, 1.9, -LENGTH * 0.5 + 0.95), Vector3(0.9, 0.0, 0.0))
	_box(fabric, Vector3(0.6, 0.12, 0.55), Vector3(-0.6, 1.5, -LENGTH * 0.5 + 1.7))
	_box(fabric, Vector3(0.6, 0.7, 0.1), Vector3(-0.6, 1.9, -LENGTH * 0.5 + 1.98))
	# "Next stop" display above the windscreen, readable from the seats.
	_display = Label3D.new()
	_display.text = "COACH"
	_display.font_size = 56
	_display.pixel_size = 0.006
	_display.outline_size = 6
	_display.modulate = Color(1.0, 0.8, 0.3)
	_display.position = Vector3(0.0, top - 0.5, -LENGTH * 0.5 + 0.12)
	add_child(_display)
	_build_passengers()


func _build_passengers() -> void:
	var skin := _mat(Color(0.72, 0.52, 0.38), 0.0)
	var coats: Array[Color] = [Color(0.8, 0.3, 0.25), Color(0.25, 0.5, 0.8), Color(0.9, 0.75, 0.2), Color(0.3, 0.65, 0.4), Color(0.6, 0.4, 0.7), Color(0.9, 0.9, 0.85)]
	var n := 0
	for row in range(1, SEAT_ROWS.size()):  # row 0, left, is the player's window seat
		for side in [-1.0, 1.0]:
			for slot in [-0.24, 0.24]:
				var person := Node3D.new()
				person.position = Vector3(side * 0.85 + float(slot), 1.61, float(SEAT_ROWS[row]))
				person.visible = false
				add_child(person)
				_box_in(person, _mat(coats[n % coats.size()], 0.0), Vector3(0.4, 0.55, 0.28), Vector3(0.0, 0.4, 0.0))
				_box_in(person, _mat(Color(0.12, 0.13, 0.18), 0.0), Vector3(0.38, 0.14, 0.5), Vector3(0.0, 0.08, -0.25))
				var head := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = 0.16
				ball.height = 0.32
				ball.radial_segments = 6
				ball.rings = 3
				head.mesh = ball
				head.material_override = skin
				head.position = Vector3(0.0, 0.84, 0.0)
				person.add_child(head)
				_pax.append(person)
				n += 1


## How many seated passengers to show (the first seats fill first, front to back).
func set_passengers(count: int) -> void:
	for i in _pax.size():
		_pax[i].visible = i < count


func set_display(text: String) -> void:
	if _display != null and _display.text != text:
		_display.text = text


func _mat(color: Color, glow_energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if glow_energy > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow_energy
	return m


func _box(material: Material, size: Vector3, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _box_in(self, material, size, pos, rot)


func _box_in(parent: Node3D, material: Material, size: Vector3, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi
