extends RefCounted
## First-person interiors for aircraft and ground vehicles (Stage 74). Everything is simple
## boxes in the craft's own model units; the aircraft scales the result like its exterior.
## The returned node carries metadata:
##   eye       Vector3  where the pilot's head is
##   readout   Label3D  speed / altitude / hull text, filled in by the aircraft
##   bar       Node3D   throttle bar (scale.x is set 0..1)
##   control   Node3D   stick or steering wheel that moves with the input
##   control_kind  "stick" or "wheel"


static func build(kind: String, id: String, accent: Color, hull: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Cockpit"
	match kind:
		"heli":
			_heli(root, accent, hull)
		"car":
			_car(root, id, accent, hull)
		_:
			_jet(root, accent, hull)
	return root


# --- Parts ---

static func _mat(colour: Color, glowing: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.85
	if glowing:
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = 1.6
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = pos
	part.rotation = rot
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


## Instrument panel: gauges, a throttle bar and the text readout. Faces the pilot (+Z).
static func _dash(root: Node3D, pos: Vector3, width: float, tilt: float, accent: Color, hull: Color) -> void:
	var dash := Node3D.new()
	dash.position = pos
	dash.rotation.x = tilt
	root.add_child(dash)
	_box(dash, Vector3(width, 0.24, 0.06), Vector3.ZERO, _mat(hull.darkened(0.65)))
	_box(dash, Vector3(width + 0.06, 0.03, 0.08), Vector3(0.0, 0.135, 0.0), _mat(Color(0.05, 0.05, 0.07)))
	var colours := [accent, Color(1.0, 0.7, 0.2), accent, Color(0.4, 1.0, 0.5), accent]
	for i in 5:
		var x := -width * 0.4 + float(i) * width * 0.2
		_box(dash, Vector3(0.075, 0.075, 0.012), Vector3(x, 0.05, 0.035), _mat(colours[i], true))
	var label := Label3D.new()
	label.text = ""
	label.font_size = 40
	label.pixel_size = 0.0017
	label.modulate = accent
	label.outline_size = 0
	label.position = Vector3(0.0, -0.035, 0.04)
	dash.add_child(label)
	root.set_meta("readout", label)
	var pivot := Node3D.new()
	pivot.position = Vector3(-width * 0.4, -0.1, 0.036)
	dash.add_child(pivot)
	_box(pivot, Vector3(1.0, 0.022, 0.012), Vector3(0.5, 0.0, 0.0), _mat(accent, true))
	root.set_meta("bar", pivot)


## Joystick that leans with the input.
static func _stick(root: Node3D, pos: Vector3, height: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	root.add_child(pivot)
	_box(pivot, Vector3(0.035, height, 0.035), Vector3(0.0, height * 0.5, 0.0), _mat(Color(0.06, 0.06, 0.08)))
	_box(pivot, Vector3(0.06, 0.09, 0.07), Vector3(0.0, height, 0.0), _mat(Color(0.12, 0.12, 0.15)))
	root.set_meta("control", pivot)
	root.set_meta("control_kind", "stick")


static func _wheel(root: Node3D, pos: Vector3, tilt: float, radius: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.rotation.x = tilt
	root.add_child(pivot)
	var ring := TorusMesh.new()
	ring.inner_radius = radius * 0.82
	ring.outer_radius = radius
	ring.rings = 16
	ring.ring_segments = 6
	var rim := MeshInstance3D.new()
	rim.mesh = ring
	rim.rotation.x = PI * 0.5
	rim.material_override = _mat(Color(0.07, 0.07, 0.09))
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(rim)
	_box(pivot, Vector3(radius * 1.8, 0.03, 0.03), Vector3.ZERO, _mat(Color(0.07, 0.07, 0.09)))
	root.set_meta("control", pivot)
	root.set_meta("control_kind", "wheel")


# --- Craft ---

static func _jet(root: Node3D, accent: Color, hull: Color) -> void:
	root.set_meta("eye", Vector3(0.0, 0.6, -0.5))
	var frame := _mat(Color(0.05, 0.06, 0.08))
	# Canopy: three bows and two side rails.
	for z in [-0.25, -1.0, -1.8]:
		_box(root, Vector3(0.9, 0.04, 0.05), Vector3(0.0, 0.8, z), frame)
		for side in [-1.0, 1.0]:
			_box(root, Vector3(0.04, 0.4, 0.05), Vector3(side * 0.45, 0.6, z), frame, Vector3(0.0, 0.0, side * 0.1))
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.05, 0.05, 2.0), Vector3(side * 0.43, 0.55, -1.0), frame)
		_box(root, Vector3(0.16, 0.14, 1.1), Vector3(side * 0.34, 0.14, -0.55), _mat(hull.darkened(0.7)))
	_box(root, Vector3(0.7, 0.05, 0.3), Vector3(0.0, 0.5, -1.35), frame, Vector3(-0.2, 0.0, 0.0))  # glare shield
	_box(root, Vector3(0.6, 0.12, 1.0), Vector3(0.0, 0.28, -1.9), _mat(hull.darkened(0.35)))  # nose
	_dash(root, Vector3(0.0, 0.38, -1.15), 0.66, -0.5, accent, hull)
	_stick(root, Vector3(0.0, 0.05, -0.75), 0.28)


static func _heli(root: Node3D, accent: Color, hull: Color) -> void:
	root.set_meta("eye", Vector3(0.0, 0.62, -0.55))
	var frame := _mat(Color(0.05, 0.06, 0.08))
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.05, 0.55, 0.05), Vector3(side * 0.44, 0.58, -1.05), frame, Vector3(0.0, 0.0, side * 0.25))
		_box(root, Vector3(0.05, 0.55, 0.05), Vector3(side * 0.47, 0.58, -0.1), frame, Vector3(0.0, 0.0, side * 0.1))
		_box(root, Vector3(0.05, 0.05, 1.0), Vector3(side * 0.45, 0.86, -0.6), frame)
	_box(root, Vector3(0.9, 0.05, 0.05), Vector3(0.0, 0.88, -1.1), frame)
	# Overhead panel with rotor switches.
	_box(root, Vector3(0.4, 0.05, 0.8), Vector3(0.0, 0.93, -0.5), _mat(hull.darkened(0.65)))
	for i in 4:
		_box(root, Vector3(0.05, 0.02, 0.05), Vector3(-0.12 + 0.08 * float(i), 0.9, -0.5), _mat(accent if i % 2 == 0 else Color(1.0, 0.7, 0.2), true))
	_box(root, Vector3(0.7, 0.14, 0.9), Vector3(0.0, 0.26, -1.55), _mat(hull.darkened(0.35)))  # nose
	_dash(root, Vector3(0.0, 0.4, -1.05), 0.7, -0.45, accent, hull)
	_box(root, Vector3(0.04, 0.04, 0.4), Vector3(-0.38, 0.14, -0.45), _mat(Color(0.08, 0.08, 0.1)))  # collective
	_stick(root, Vector3(0.0, 0.05, -0.7), 0.3)


static func _car(root: Node3D, id: String, accent: Color, hull: Color) -> void:
	var frame := _mat(Color(0.06, 0.07, 0.09))
	match id:
		"battle_tank":
			# Gunner's sight: a slit window in a heavy frame.
			root.set_meta("eye", Vector3(0.0, 1.45, 0.2))
			_box(root, Vector3(3.2, 0.55, 0.06), Vector3(0.0, 1.92, -0.45), frame)
			_box(root, Vector3(3.2, 0.55, 0.06), Vector3(0.0, 1.0, -0.45), frame)
			for side in [-1.0, 1.0]:
				_box(root, Vector3(1.2, 2.0, 0.06), Vector3(side * 1.2, 1.45, -0.45), frame)
			_dash(root, Vector3(0.0, 1.05, -0.3), 1.0, -0.6, accent, hull)
			_wheel(root, Vector3(0.0, 0.9, -0.05), -0.9, 0.14)
		"armoured_car":
			root.set_meta("eye", Vector3(0.0, 1.25, -0.05))
			_box(root, Vector3(2.0, 0.1, 0.08), Vector3(0.0, 1.55, -0.75), frame)
			for side in [-1.0, 1.0]:
				_box(root, Vector3(0.1, 0.7, 0.1), Vector3(side * 0.95, 1.2, -0.7), frame, Vector3(-0.3, 0.0, 0.0))
				_box(root, Vector3(0.08, 0.5, 1.4), Vector3(side * 1.0, 1.1, 0.4), frame)
			_box(root, Vector3(2.0, 0.08, 1.8), Vector3(0.0, 1.62, 0.3), frame)
			_box(root, Vector3(1.9, 0.3, 0.6), Vector3(0.0, 0.85, -0.85), _mat(hull.darkened(0.5)))
			_dash(root, Vector3(0.0, 1.0, -0.55), 1.1, -0.55, accent, hull)
			_wheel(root, Vector3(0.0, 0.9, -0.2), -0.9, 0.2)
		_:
			root.set_meta("eye", Vector3(0.0, 1.0, 0.45))
			for side in [-1.0, 1.0]:
				_box(root, Vector3(0.08, 0.95, 0.08), Vector3(side * 0.7, 0.8, -0.3), frame, Vector3(0.15, 0.0, 0.0))
				_box(root, Vector3(0.08, 0.08, 1.4), Vector3(side * 0.7, 1.28, 0.3), frame)
			_box(root, Vector3(1.5, 0.08, 0.08), Vector3(0.0, 1.28, -0.4), frame)
			_box(root, Vector3(1.5, 0.2, 1.2), Vector3(0.0, 0.3, -1.25), _mat(hull), Vector3(0.18, 0.0, 0.0))
			_dash(root, Vector3(0.0, 0.6, -0.5), 0.9, -0.7, accent, hull)
			_wheel(root, Vector3(0.0, 0.7, -0.05), -0.9, 0.17)
