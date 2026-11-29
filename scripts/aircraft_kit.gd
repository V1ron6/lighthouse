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
	return rig
