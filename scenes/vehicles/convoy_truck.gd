extends Node3D
## A trade truck: tanker, cargo transport or flatbed hauler. Pure scenery driven by
## scripts/trade_sim.gd (nothing to board). Each truck is merged into a handful of meshes, one
## per material, so a whole convoy fleet costs next to nothing to draw.
## Forward is -Z, origin is on the ground in the middle of the truck.

var kind := "tanker"
var truck_name := ""
var _parts: Dictionary = {}
var _mats: Dictionary = {}


func setup(truck_kind: String, display_name: String, tint: Color) -> void:
	kind = truck_kind
	truck_name = display_name
	_mats = {
		"dark": _mat(Color(0.1, 0.11, 0.13), 0.0),
		"body": _mat(tint, 0.0),
		"trim": _mat(Color(0.9, 0.9, 0.92), 0.0),
		"glass": _mat(Color(0.12, 0.3, 0.38), 0.4),
		"glow": _mat(Color(1.0, 0.75, 0.25), 2.0),
		"cargo": _mat(tint.darkened(0.25), 0.0),
		"hazard": _mat(Color(0.95, 0.75, 0.1), 0.0),
	}
	match kind:
		"tanker":
			_build_tanker()
		"transport":
			_build_transport()
		"plane":
			_build_plane()
		_:
			_build_hauler()
	_flush()


# --- Designs ---

func _chassis(length: float) -> void:
	_add("dark", BoxMesh.new(), Vector3(3.0, 0.7, length), Vector3(0.0, 0.95, 0.0))
	# Three axles, six wheels.
	for z in [-length * 0.36, length * 0.12, length * 0.34]:
		for side in [-1.0, 1.0]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.75
			wheel.bottom_radius = 0.75
			wheel.height = 0.55
			wheel.radial_segments = 10
			_add_xf("dark", wheel, Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(side * 1.55, 0.75, z)))


func _cab(length: float) -> void:
	var front := -length * 0.5 + 1.8
	_add("body", BoxMesh.new(), Vector3(3.2, 2.5, 3.2), Vector3(0.0, 2.55, front))
	_add("glass", BoxMesh.new(), Vector3(2.9, 1.0, 0.1), Vector3(0.0, 3.05, front - 1.62))
	_add("trim", BoxMesh.new(), Vector3(3.3, 0.25, 3.3), Vector3(0.0, 1.35, front))
	for side in [-1.0, 1.0]:
		_add("glow", BoxMesh.new(), Vector3(0.5, 0.3, 0.1), Vector3(side * 1.1, 1.55, front - 1.62))
	_add("glow", BoxMesh.new(), Vector3(0.7, 0.35, 0.7), Vector3(0.0, 4.0, front + 0.2))


func _build_tanker() -> void:
	var length := 15.0
	_chassis(length)
	_cab(length)
	var tank_len := length - 5.4
	var tank := CylinderMesh.new()
	tank.top_radius = 1.5
	tank.bottom_radius = 1.5
	tank.height = tank_len
	tank.radial_segments = 14
	_add_xf("trim", tank, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0.0, 2.75, 2.6)))
	for k in 4:
		var band := CylinderMesh.new()
		band.top_radius = 1.56
		band.bottom_radius = 1.56
		band.height = 0.4
		band.radial_segments = 14
		_add_xf("hazard" if k % 2 == 0 else "body", band, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0.0, 2.75, 2.6 - tank_len * 0.38 + float(k) * tank_len * 0.25)))
	_add("dark", BoxMesh.new(), Vector3(0.6, 0.3, 0.8), Vector3(0.0, 4.35, 2.6))


func _build_transport() -> void:
	var length := 15.0
	_chassis(length)
	_cab(length)
	var box_len := length - 5.4
	_add("cargo", BoxMesh.new(), Vector3(3.2, 3.2, box_len), Vector3(0.0, 3.1, 2.6))
	for k in 5:
		_add("body", BoxMesh.new(), Vector3(3.3, 3.3, 0.18), Vector3(0.0, 3.1, 2.6 - box_len * 0.5 + 0.6 + float(k) * (box_len - 1.2) / 4.0))
	_add("trim", BoxMesh.new(), Vector3(3.3, 0.3, box_len), Vector3(0.0, 4.55, 2.6))
	_add("hazard", BoxMesh.new(), Vector3(0.1, 0.5, box_len * 0.7), Vector3(1.66, 3.1, 2.6))
	_add("hazard", BoxMesh.new(), Vector3(0.1, 0.5, box_len * 0.7), Vector3(-1.66, 3.1, 2.6))


func _build_hauler() -> void:
	var length := 14.0
	_chassis(length)
	_cab(length)
	var deck_len := length - 5.4
	_add("trim", BoxMesh.new(), Vector3(3.2, 0.3, deck_len), Vector3(0.0, 1.45, 2.4))
	var crate_z := 2.4 - deck_len * 0.5 + 1.1
	for row in 3:
		for col in 2:
			var tall := 1.3 + 0.5 * float((row + col) % 2)
			_add("cargo" if (row + col) % 2 == 0 else "body", BoxMesh.new(), Vector3(1.35, tall, 1.7), Vector3(-0.78 + 1.56 * float(col), 1.6 + tall * 0.5, crate_z + 2.0 * float(row)))
	_add("dark", BoxMesh.new(), Vector3(3.3, 0.08, 0.2), Vector3(0.0, 3.0, crate_z + 2.0))


## Twin-engine cargo plane, about 24 m long with a 28 m wingspan. Origin is under the wheels.
func _build_plane() -> void:
	var body := CylinderMesh.new()
	body.top_radius = 1.9
	body.bottom_radius = 1.9
	body.height = 20.0
	body.radial_segments = 10
	_add_xf("body", body, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0.0, 3.4, 0.0)))
	var nose := CylinderMesh.new()
	nose.top_radius = 0.3
	nose.bottom_radius = 1.9
	nose.height = 4.0
	nose.radial_segments = 10
	_add_xf("trim", nose, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0.0, 3.4, -12.0)))
	var tail := CylinderMesh.new()
	tail.top_radius = 1.9
	tail.bottom_radius = 0.5
	tail.height = 5.0
	tail.radial_segments = 10
	_add_xf("body", tail, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0.0, 3.7, 12.5)))
	_add("glass", BoxMesh.new(), Vector3(2.6, 0.9, 1.6), Vector3(0.0, 4.5, -9.4))
	_add("trim", BoxMesh.new(), Vector3(28.0, 0.35, 4.2), Vector3(0.0, 3.0, 0.8))
	_add("hazard", BoxMesh.new(), Vector3(28.2, 0.37, 0.5), Vector3(0.0, 3.0, -1.0))
	_add("body", BoxMesh.new(), Vector3(0.3, 4.2, 3.4), Vector3(0.0, 6.2, 13.6))
	_add("trim", BoxMesh.new(), Vector3(9.5, 0.25, 2.4), Vector3(0.0, 4.2, 14.0))
	for side in [-1.0, 1.0]:
		var eng := CylinderMesh.new()
		eng.top_radius = 0.8
		eng.bottom_radius = 0.8
		eng.height = 3.6
		eng.radial_segments = 8
		_add_xf("dark", eng, Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(side * 6.5, 2.4, -0.8)))
		_add("glow", BoxMesh.new(), Vector3(1.0, 1.0, 0.1), Vector3(side * 6.5, 2.4, -2.65))
		_add("glow", BoxMesh.new(), Vector3(0.25, 0.25, 0.25), Vector3(side * 13.9, 3.0, 2.6))
		_add("dark", BoxMesh.new(), Vector3(0.4, 1.4, 0.4), Vector3(side * 1.4, 1.5, 1.5))
		_add("dark", BoxMesh.new(), Vector3(0.5, 1.0, 1.0), Vector3(side * 1.4, 0.5, 1.5))
	_add("dark", BoxMesh.new(), Vector3(0.3, 1.4, 0.3), Vector3(0.0, 1.5, -8.0))
	_add("dark", BoxMesh.new(), Vector3(0.45, 0.8, 0.8), Vector3(0.0, 0.4, -8.0))
	_add("cargo", BoxMesh.new(), Vector3(2.2, 0.7, 7.0), Vector3(0.0, 1.35, 3.0))


# --- Merging helpers ---

func _mat(color: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func _add(key: String, mesh: PrimitiveMesh, size: Vector3, pos: Vector3) -> void:
	if mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	_add_xf(key, mesh, Transform3D(Basis.IDENTITY, pos))


func _add_xf(key: String, mesh: Mesh, xf: Transform3D) -> void:
	if not _parts.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[key] = st
	(_parts[key] as SurfaceTool).append_from(mesh, 0, xf)


func _flush() -> void:
	for key in _parts:
		var st: SurfaceTool = _parts[key]
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _mats[key]
		add_child(mi)
	_parts = {}
