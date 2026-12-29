extends RefCounted
## Code-built low-poly aircraft (same flat-shaded style as the character kit).
## Both face -Z, with the origin where the aircraft sits 0.6 m above the ground.
## The jet's rig carries meta "afterburner" (a material); the helicopter's carries
## "rotor" and "tail_rotor" (nodes the aircraft script spins).

const Kit := preload("res://scripts/character_kit.gd")
const Fx := preload("res://scripts/fx.gd")


static func jet(hull_color: Color, accent: Color, interceptor: bool = false) -> Node3D:
	var rig := Node3D.new()
	var hull := Kit._mat(hull_color, 0.4)
	var dark := Kit._mat(hull_color.darkened(0.45), 0.3)
	var glow := Fx.glow_material(accent)
	var canopy := Fx.glow_material(accent.darkened(0.4))
	var burner := Fx.glow_material(accent.lightened(0.2))
	burner.emission_energy_multiplier = 1.0
	rig.set_meta("afterburner", burner)

	# Fuselage, nose and canopy.
	Kit._part(rig, Kit._blob(0.5), hull, Vector3(0.0, 0.0, 0.2), Vector3.ZERO, Vector3(1.0, 0.85, 5.5))
	var nose_length := 2.0 if interceptor else 1.5
	Kit._part(rig, Kit._prism(Vector3(0.75, nose_length, 0.65)), hull, Vector3(0.0, 0.0, -2.6 - nose_length * 0.3), Vector3(-PI * 0.5, 0.0, 0.0))
	Kit._part(rig, Kit._blob(0.4), canopy, Vector3(0.0, 0.38, -0.9), Vector3.ZERO, Vector3(0.8, 0.7, 2.1))

	for side in [-1.0, 1.0]:
		# Swept wings with glowing tips.
		Kit._part(rig, Kit._box(Vector3(2.8, 0.07, 1.9)), hull, Vector3(side * 1.8, -0.05, 0.7), Vector3(0.0, -side * 0.5, 0.0))
		Kit._part(rig, Kit._box(Vector3(0.15, 0.09, 1.1)), glow, Vector3(side * 3.0, -0.05, 1.2), Vector3(0.0, -side * 0.5, 0.0))
		# Twin fins, leaning outward, and tail planes.
		Kit._part(rig, Kit._box(Vector3(0.06, 1.2, 1.1)), dark, Vector3(side * 0.55, 0.65, 2.2), Vector3(0.0, 0.0, -side * 0.3))
		Kit._part(rig, Kit._box(Vector3(1.6, 0.06, 0.9)), hull, Vector3(side * 0.95, 0.0, 2.45), Vector3(0.0, -side * 0.4, 0.0))
		# Engines and intakes.
		Kit._part(rig, Kit._blob(0.28), dark, Vector3(side * 0.3, -0.05, 2.2), Vector3.ZERO, Vector3(1.0, 1.0, 2.2))
		Kit._part(rig, Kit._blob(0.2), burner, Vector3(side * 0.3, -0.05, 3.0))
		Kit._part(rig, Kit._box(Vector3(0.3, 0.3, 0.9)), dark, Vector3(side * 0.55, -0.12, -0.5))
		# Landing gear.
		Kit._part(rig, Kit._box(Vector3(0.08, 0.35, 0.08)), dark, Vector3(side * 0.6, -0.5, 0.9))
		if interceptor:
			Kit._part(rig, Kit._box(Vector3(1.2, 0.05, 0.5)), hull, Vector3(side * 0.8, 0.12, -1.6), Vector3(0.0, -side * 0.3, 0.0))
	Kit._part(rig, Kit._box(Vector3(0.08, 0.35, 0.08)), dark, Vector3(0.0, -0.5, -1.2))
	# --- Detail (Stage 83) ---
	var strobe := Fx.glow_material(Color(1.0, 1.0, 1.0))
	var red := Fx.glow_material(Color(1.0, 0.1, 0.1))
	var green := Fx.glow_material(Color(0.1, 1.0, 0.2))
	var missile := Kit._mat(Color(0.82, 0.84, 0.88), 0.2)
	var warning := Fx.glow_material(Color(1.0, 0.7, 0.2))
	# Panel lines along the spine and flanks.
	for x in [-0.2, 0.2]:
		Kit._part(rig, Kit._box(Vector3(0.015, 0.012, 3.2)), dark, Vector3(x, 0.335, 0.4))
	for z in [-1.8, -0.2, 1.2, 1.9]:
		Kit._part(rig, Kit._box(Vector3(0.9, 0.012, 0.015)), dark, Vector3(0.0, 0.31, z))
	# Pitot tube, antenna blade, air brake and cannon.
	Kit._part(rig, Kit._box(Vector3(0.025, 0.025, 0.7)), dark, Vector3(0.0, 0.0, -4.15))
	Kit._part(rig, Kit._box(Vector3(0.025, 0.22, 0.12)), dark, Vector3(0.0, 0.52, 0.9))
	Kit._part(rig, Kit._box(Vector3(0.5, 0.03, 0.6)), dark, Vector3(0.0, 0.42, 1.6))
	Kit._part(rig, Kit._box(Vector3(0.06, 0.06, 0.9)), dark, Vector3(0.28, -0.2, -2.3))
	Kit._part(rig, Kit._box(Vector3(0.09, 0.09, 0.12)), warning, Vector3(0.28, -0.2, -2.78))
	# Tail strobe and fin stripes.
	Kit._part(rig, Kit._blob(0.05), strobe, Vector3(0.0, 0.95, 2.7))
	for side in [-1.0, 1.0]:
		Kit._part(rig, Kit._box(Vector3(0.07, 0.45, 0.28)), glow, Vector3(side * 0.58, 0.8, 2.35), Vector3(0.0, 0.0, -side * 0.3))
		# Accent stripe along the top of each wing.
		Kit._part(rig, Kit._box(Vector3(1.1, 0.02, 0.22)), glow, Vector3(side * 1.75, -0.008, 0.75), Vector3(0.0, -side * 0.5, 0.0))
		# Navigation lights: red on the left wing tip, green on the right.
		Kit._part(rig, Kit._blob(0.06), red if side < 0.0 else green, Vector3(side * 3.1, -0.04, 1.3))
		# Intake lips and nozzle rims.
		Kit._part(rig, Kit._box(Vector3(0.34, 0.34, 0.06)), dark, Vector3(side * 0.55, -0.12, -0.98))
		Kit._part(rig, Kit._box(Vector3(0.44, 0.44, 0.1)), dark, Vector3(side * 0.3, -0.05, 2.9))
		# Under-wing pylons and missiles.
		for x in [1.35, 2.1]:
			Kit._part(rig, Kit._box(Vector3(0.05, 0.14, 0.4)), dark, Vector3(side * x, -0.14, 0.75), Vector3(0.0, -side * 0.5, 0.0))
			Kit._part(rig, Kit._blob(0.07), missile, Vector3(side * x, -0.26, 0.75), Vector3(0.0, -side * 0.5, 0.0), Vector3(1.0, 1.0, 5.0))
			Kit._part(rig, Kit._blob(0.035), warning, Vector3(side * x - side * 0.14, -0.26, 0.38))
		# Wheels.
		Kit._part(rig, Kit._blob(0.11), dark, Vector3(side * 0.6, -0.68, 0.9), Vector3.ZERO, Vector3(0.5, 1.0, 1.0))
	Kit._part(rig, Kit._blob(0.09), dark, Vector3(0.0, -0.68, -1.2), Vector3.ZERO, Vector3(0.5, 1.0, 1.0))
	_jet_extra(rig, dark, interceptor)
	return rig


static func helicopter(hull_color: Color, accent: Color, gunship: bool = false) -> Node3D:
	var rig := Node3D.new()
	var hull := Kit._mat(hull_color, 0.3)
	var dark := Kit._mat(hull_color.darkened(0.45), 0.3)
	var glow := Fx.glow_material(accent)
	var canopy := Fx.glow_material(accent.darkened(0.4))

	# Body, canopy, belly.
	Kit._part(rig, Kit._blob(0.7), hull, Vector3(0.0, 0.2, 0.0), Vector3.ZERO, Vector3(0.95, 0.85, 1.7))
	Kit._part(rig, Kit._blob(0.5), canopy, Vector3(0.0, 0.35, -0.85), Vector3.ZERO, Vector3(0.9, 0.7, 1.0))
	Kit._part(rig, Kit._box(Vector3(0.9, 0.12, 1.6)), dark, Vector3(0.0, -0.3, 0.1))
	Kit._part(rig, Kit._box(Vector3(0.12, 0.05, 1.2)), glow, Vector3(0.0, 0.62, 0.3))

	# Tail boom, fin, tail plane and tail rotor.
	Kit._part(rig, Kit._box(Vector3(0.28, 0.3, 3.0)), hull, Vector3(0.0, 0.35, 2.6))
	Kit._part(rig, Kit._box(Vector3(0.08, 0.95, 0.7)), dark, Vector3(0.0, 0.8, 3.9), Vector3(-0.3, 0.0, 0.0))
	Kit._part(rig, Kit._box(Vector3(1.0, 0.06, 0.4)), hull, Vector3(0.0, 0.5, 3.5))
	var tail_rotor := Kit._node(rig, Vector3(0.2, 0.95, 4.0))
	Kit._part(tail_rotor, Kit._box(Vector3(0.04, 1.1, 0.1)), dark)
	Kit._part(tail_rotor, Kit._box(Vector3(0.04, 0.1, 1.1)), dark)
	rig.set_meta("tail_rotor", tail_rotor)

	# Mast and main rotor: two crossed blades make four.
	Kit._part(rig, Kit._box(Vector3(0.18, 0.45, 0.18)), dark, Vector3(0.0, 0.85, 0.0))
	var rotor := Kit._node(rig, Vector3(0.0, 1.1, 0.0))
	Kit._part(rotor, Kit._blob(0.16), dark)
	Kit._part(rotor, Kit._box(Vector3(5.6, 0.04, 0.28)), dark, Vector3(0.0, 0.06, 0.0))
	Kit._part(rotor, Kit._box(Vector3(0.28, 0.04, 5.6)), dark, Vector3(0.0, 0.06, 0.0))
	rig.set_meta("rotor", rotor)

	for side in [-1.0, 1.0]:
		# Skids and struts.
		Kit._part(rig, Kit._box(Vector3(0.1, 0.08, 2.4)), dark, Vector3(side * 0.75, -0.55, 0.0))
		for z in [-0.6, 0.6]:
			Kit._part(rig, Kit._box(Vector3(0.07, 0.5, 0.07)), dark, Vector3(side * 0.7, -0.3, z), Vector3(0.0, 0.0, side * 0.2))
		# Stub wings with weapon pods.
		Kit._part(rig, Kit._box(Vector3(1.0, 0.07, 0.5)), hull, Vector3(side * 1.1, 0.0, 0.2))
		var pod := 0.26 if gunship else 0.18
		Kit._part(rig, Kit._blob(pod), dark, Vector3(side * 1.55, -0.1, 0.2), Vector3.ZERO, Vector3(1.0, 1.0, 2.5))
		Kit._part(rig, Kit._blob(0.07), glow, Vector3(side * 1.55, -0.1, -0.3))
		if gunship:
			Kit._part(rig, Kit._box(Vector3(0.9, 0.07, 0.45)), hull, Vector3(side * 2.1, -0.05, 0.3))
			Kit._part(rig, Kit._blob(0.2), dark, Vector3(side * 2.4, -0.15, 0.3), Vector3.ZERO, Vector3(1.0, 1.0, 2.5))

	# --- Detail (Stage 83) ---
	var strobe := Fx.glow_material(Color(1.0, 1.0, 1.0))
	var red := Fx.glow_material(Color(1.0, 0.1, 0.1))
	var green := Fx.glow_material(Color(0.1, 1.0, 0.2))
	var lamp := Fx.glow_material(Color(1.0, 0.96, 0.8))
	var missile := Kit._mat(Color(0.82, 0.84, 0.88), 0.2)
	var pane := Fx.glow_material(accent.darkened(0.55))
	# Tail boom ribs, strobe, antenna and exhaust stacks.
	for i in 7:
		Kit._part(rig, Kit._box(Vector3(0.3, 0.32, 0.035)), dark, Vector3(0.0, 0.35, 1.3 + 0.42 * float(i)))
	Kit._part(rig, Kit._blob(0.05), strobe, Vector3(0.0, 1.3, 3.95))
	Kit._part(rig, Kit._box(Vector3(0.02, 0.5, 0.02)), dark, Vector3(0.2, 0.95, 0.9))
	for side in [-1.0, 1.0]:
		Kit._part(rig, Kit._box(Vector3(0.14, 0.1, 0.34)), dark, Vector3(side * 0.22, 0.78, 0.55), Vector3(0.2, 0.0, 0.0))
	# Nose sensor ball and searchlight.
	Kit._part(rig, Kit._blob(0.17), dark, Vector3(0.0, -0.12, -1.3))
	Kit._part(rig, Kit._blob(0.07), glow, Vector3(0.0, -0.12, -1.45))
	Kit._part(rig, Kit._blob(0.1), lamp, Vector3(0.0, -0.38, -0.7))
	# Main rotor: hub plate, blade roots and glowing tips.
	Kit._part(rotor, Kit._box(Vector3(0.5, 0.06, 0.5)), dark, Vector3(0.0, 0.0, 0.0))
	for tip in [Vector3(2.6, 0.06, 0.0), Vector3(-2.6, 0.06, 0.0), Vector3(0.0, 0.06, 2.6), Vector3(0.0, 0.06, -2.6)]:
		Kit._part(rotor, Kit._box(Vector3(0.45, 0.048, 0.3) if absf(tip.x) > 0.1 else Vector3(0.3, 0.048, 0.45)), glow, tip)
	Kit._part(tail_rotor, Kit._blob(0.08), dark)
	for side in [-1.0, 1.0]:
		# Cabin windows and door seams.
		Kit._part(rig, Kit._box(Vector3(0.02, 0.24, 0.5)), pane, Vector3(side * 0.64, 0.32, 0.05))
		Kit._part(rig, Kit._box(Vector3(0.02, 0.5, 0.03)), dark, Vector3(side * 0.66, 0.2, 0.45))
		Kit._part(rig, Kit._box(Vector3(0.02, 0.5, 0.03)), dark, Vector3(side * 0.66, 0.2, -0.35))
		Kit._part(rig, Kit._box(Vector3(0.04, 0.04, 0.12)), dark, Vector3(side * 0.67, 0.15, 0.05))
		# Skid toes and a stub-wing navigation light.
		Kit._part(rig, Kit._box(Vector3(0.1, 0.08, 0.35)), dark, Vector3(side * 0.75, -0.46, -1.35), Vector3(-0.5, 0.0, 0.0))
		Kit._part(rig, Kit._blob(0.05), red if side < 0.0 else green, Vector3(side * (2.55 if gunship else 1.6), 0.0, 0.2))
		# Under-wing missiles on small pylons.
		for x in ([1.25, 1.8] if gunship else [1.3]):
			Kit._part(rig, Kit._box(Vector3(0.05, 0.14, 0.3)), dark, Vector3(side * x, -0.08, 0.3))
			Kit._part(rig, Kit._blob(0.06), missile, Vector3(side * x, -0.2, 0.3), Vector3.ZERO, Vector3(1.0, 1.0, 5.0))
	_heli_extra(rig, hull, dark, glow, gunship)
	return rig


static func _tube(rig: Node3D, material: Material, pos: Vector3, radius: float, length: float, rot: Vector3 = Vector3.ZERO, sides: int = 8) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = sides
	mesh.rings = 1
	Kit._part(rig, mesh, material, pos, rot)


## Stage 112: canopy frame and pilot, intake rings, nozzle petals, real gear legs with wheels and
## doors, control surface lines, a tailhook and refuelling probe.
static func _jet_extra(rig: Node3D, dark: Material, interceptor: bool) -> void:
	var rubber := Kit._mat(Color(0.05, 0.05, 0.06))
	var steel := Kit._mat(Color(0.55, 0.58, 0.64), 0.7)
	# Canopy frame, a pilot's helmet and a headrest.
	for side in [-1.0, 1.0]:
		Kit._part(rig, Kit._box(Vector3(0.04, 0.04, 1.9)), dark, Vector3(side * 0.3, 0.5, -0.9), Vector3(0.0, 0.0, -side * 0.5))
	for z in [-1.7, -0.9, -0.1]:
		Kit._part(rig, Kit._box(Vector3(0.5, 0.04, 0.04)), dark, Vector3(0.0, 0.64, z))
	Kit._part(rig, Kit._blob(0.11), steel, Vector3(0.0, 0.42, -0.85))
	Kit._part(rig, Kit._box(Vector3(0.2, 0.3, 0.06)), dark, Vector3(0.0, 0.42, -0.55))
	# Intake rings and engine nozzle petals.
	for side in [-1.0, 1.0]:
		_tube(rig, dark, Vector3(side * 0.55, -0.12, -1.0), 0.2, 0.12, Vector3(PI * 0.5, 0.0, 0.0), 10)
		_tube(rig, steel, Vector3(side * 0.55, -0.12, -1.07), 0.15, 0.05, Vector3(PI * 0.5, 0.0, 0.0), 10)
		for k in 8:
			var a := TAU * float(k) / 8.0
			Kit._part(rig, Kit._box(Vector3(0.05, 0.12, 0.3)), dark, Vector3(side * 0.3 + cos(a) * 0.24, -0.05 + sin(a) * 0.24, 3.0), Vector3(0.0, 0.0, a - PI * 0.5))
		# Main gear: a leg, a hub, a tyre and a door.
		Kit._part(rig, Kit._box(Vector3(0.05, 0.3, 0.05)), steel, Vector3(side * 0.6, -0.45, 0.9))
		_tube(rig, rubber, Vector3(side * 0.6, -0.68, 0.9), 0.13, 0.1, Vector3(0.0, 0.0, PI * 0.5), 10)
		_tube(rig, steel, Vector3(side * 0.6, -0.68, 0.9), 0.06, 0.12, Vector3(0.0, 0.0, PI * 0.5), 8)
		Kit._part(rig, Kit._box(Vector3(0.03, 0.3, 0.5)), dark, Vector3(side * 0.42, -0.3, 0.9))
		# Flaps and ailerons on the trailing edge, and a leading-edge slat line.
		Kit._part(rig, Kit._box(Vector3(1.1, 0.014, 0.05)), dark, Vector3(side * 1.85, 0.0, 1.3), Vector3(0.0, -side * 0.5, 0.0))
		Kit._part(rig, Kit._box(Vector3(2.4, 0.014, 0.04)), dark, Vector3(side * 1.8, 0.0, 0.1), Vector3(0.0, -side * 0.5, 0.0))
		Kit._part(rig, Kit._box(Vector3(0.05, 0.5, 0.04)), dark, Vector3(side * 0.56, 0.7, 2.55), Vector3(0.0, 0.0, -side * 0.3))
	_tube(rig, rubber, Vector3(0.0, -0.68, -1.2), 0.1, 0.08, Vector3(0.0, 0.0, PI * 0.5), 8)
	Kit._part(rig, Kit._box(Vector3(0.04, 0.04, 0.7)), steel, Vector3(0.0, -0.25, 2.8), Vector3(-0.2, 0.0, 0.0))
	_tube(rig, steel, Vector3(0.0, 0.1, -3.55), 0.025, 0.6, Vector3(PI * 0.5, 0.0, 0.0), 5)
	if interceptor:
		Kit._part(rig, Kit._box(Vector3(0.9, 0.012, 0.04)), dark, Vector3(0.0, 0.2, -1.6))


## Stage 112: engine cowlings and exhausts, canopy frame, a chin cannon on the gunship, skid
## crossbars, fuel pods and a tail gearbox.
static func _heli_extra(rig: Node3D, hull: Material, dark: Material, glow: Material, gunship: bool) -> void:
	var steel := Kit._mat(Color(0.55, 0.58, 0.64), 0.7)
	for side in [-1.0, 1.0]:
		Kit._part(rig, Kit._blob(0.2), hull, Vector3(side * 0.22, 0.82, 0.55), Vector3.ZERO, Vector3(1.0, 0.8, 2.2))
		_tube(rig, steel, Vector3(side * 0.24, 0.86, 1.1), 0.08, 0.22, Vector3(PI * 0.5, 0.0, 0.0), 8)
		Kit._part(rig, Kit._blob(0.2), hull, Vector3(side * 0.56, 0.05, 0.4), Vector3.ZERO, Vector3(0.6, 0.7, 1.8))
		Kit._part(rig, Kit._box(Vector3(0.04, 0.04, 0.5)), dark, Vector3(side * 0.34, 0.6, -0.85), Vector3(0.0, 0.0, -side * 0.6))
	for zc in [-1.0, -0.6, -0.2]:
		Kit._part(rig, Kit._box(Vector3(0.62, 0.04, 0.04)), dark, Vector3(0.0, 0.7, zc))
	for zs in [-0.6, 0.6]:
		Kit._part(rig, Kit._box(Vector3(1.5, 0.05, 0.05)), dark, Vector3(0.0, -0.5, zs))
	Kit._part(rig, Kit._blob(0.1), dark, Vector3(0.0, 0.5, 4.0), Vector3.ZERO, Vector3(1.0, 1.0, 1.4))
	Kit._part(rig, Kit._box(Vector3(0.05, 0.05, 0.05)), glow, Vector3(0.0, 1.26, 4.0))
	if gunship:
		Kit._part(rig, Kit._blob(0.16), dark, Vector3(0.0, -0.34, -1.1))
		_tube(rig, steel, Vector3(0.0, -0.36, -1.5), 0.035, 0.7, Vector3(PI * 0.5, 0.0, 0.0), 6)
		for k in 3:
			Kit._part(rig, Kit._box(Vector3(0.12, 0.02, 0.02)), glow, Vector3(0.0, 0.55 - 0.1 * float(k), -1.1 - 0.12 * float(k)))
