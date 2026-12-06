extends "res://scenes/vehicles/helicopter.gd"
## A starship from the starport. Flies like the helicopter (lifts straight up, hovers when you
## let go of the controls, tilts to fly). The ships are built from code out of boxes and
## low-sided cylinders; parts are merged into one mesh per material so each ship costs a
## few draw calls. The base scene sets `model_file` (a design name) and `model_width` (length
## in metres) before adding it. Nose points to -Z.

var model_file := "shuttle"
var model_width := 10.0

var _parts: Dictionary = {}  # material -> SurfaceTool


func _build_model() -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0.0, -GROUND_Y, 0.0)
	holder.scale = Vector3.ONE * (model_width / 10.0)
	_model.add_child(holder)
	var hull := _m(Color(0.62, 0.66, 0.72), 0.0, 0.5)
	var dark := _m(Color(0.16, 0.18, 0.22), 0.0, 0.4)
	var accent := _m(Color(0.95, 0.55, 0.2), 0.0, 0.3)
	var glow := _m(Color(0.3, 0.88, 1.0), 2.0, 0.0)
	match model_file:
		"fighter":
			_fighter(hull, dark, accent, glow)
		"freighter":
			_freighter(hull, dark, accent, glow)
		"scout":
			_scout(hull, dark, accent, glow)
		"skiff":
			_skiff(hull, dark, accent, glow)
		_:
			_shuttle(hull, dark, accent, glow)
	_flush(holder)


# --- Helpers ---

func _m(color: Color, glow_energy: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.6
	if glow_energy > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow_energy
	return material


func _add(mesh: Mesh, transform: Transform3D, material: Material) -> void:
	if not _parts.has(material):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[material] = st
	var surface_tool: SurfaceTool = _parts[material]
	surface_tool.append_from(mesh, 0, transform)


func _flush(holder: Node3D) -> void:
	for material in _parts:
		var surface_tool: SurfaceTool = _parts[material]
		var merged := surface_tool.commit()
		merged.surface_set_material(0, material)
		var instance := MeshInstance3D.new()
		instance.mesh = merged
		holder.add_child(instance)
	_parts = {}


func _bx(size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(mesh, Transform3D(Basis.from_euler(rot), pos), material)


## A cylinder lying along Z (engines, fuselages). `r_back` is the radius at +Z.
func _tube(radius: float, length: float, pos: Vector3, material: Material, r_back: float = -1.0, sides: int = 8) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius if r_back < 0.0 else r_back
	mesh.height = length
	mesh.radial_segments = sides
	mesh.rings = 1
	# Top of the cylinder (+Y) turned to -Z: the narrow end is the nose when r_back is bigger.
	_add(mesh, Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.0, 0.0)), pos), material)


func _cone_nose(radius: float, length: float, pos: Vector3, material: Material) -> void:
	_tube(0.0, length, pos, material, radius, 8)


func _disc(radius: float, height: float, pos: Vector3, material: Material, sides: int = 14) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_add(mesh, Transform3D(Basis.IDENTITY, pos), material)


func _leg(x: float, z: float, height: float, dark: Material) -> void:
	_bx(Vector3(0.14, height, 0.14), Vector3(x, height * 0.5, z), dark)
	_bx(Vector3(0.5, 0.08, 0.5), Vector3(x, 0.04, z), dark)


# --- Designs (length about 10 along Z, nose at -5, belly at y = 0.3) ---

func _shuttle(hull: Material, dark: Material, accent: Material, glow: Material) -> void:
	_bx(Vector3(2.4, 1.6, 6.0), Vector3(0, 1.3, 0.8), hull)
	_cone_nose(1.2, 3.0, Vector3(0, 1.3, -3.7), hull)
	_bx(Vector3(1.6, 0.5, 1.6), Vector3(0, 2.2, -1.2), glow)
	for side in [-1.0, 1.0]:
		_bx(Vector3(4.2, 0.18, 2.4), Vector3(side * 3.0, 1.0, 1.6), hull, Vector3(0, side * 0.45, 0))
		_bx(Vector3(0.5, 0.14, 1.0), Vector3(side * 5.0, 1.0, 2.6), accent)
		_tube(0.45, 1.6, Vector3(side * 1.5, 1.0, 4.1), dark, 0.6, 8)
		_tube(0.3, 0.2, Vector3(side * 1.5, 1.0, 4.95), glow, 0.3, 8)
		_leg(side * 1.1, -1.0, 0.8, dark)
		_leg(side * 1.1, 2.4, 0.8, dark)
	_bx(Vector3(0.2, 1.6, 1.6), Vector3(0, 2.5, 3.2), accent, Vector3(-0.35, 0, 0))


func _fighter(hull: Material, dark: Material, accent: Material, glow: Material) -> void:
	_bx(Vector3(1.0, 0.9, 8.0), Vector3(0, 1.0, 0.5), hull)
	_cone_nose(0.5, 3.0, Vector3(0, 1.0, -5.0), hull)
	_bx(Vector3(0.7, 0.4, 1.6), Vector3(0, 1.6, -1.8), glow)
	for side in [-1.0, 1.0]:
		_bx(Vector3(4.2, 0.12, 3.6), Vector3(side * 2.5, 0.9, 1.8), hull, Vector3(0, side * 0.7, 0))
		_bx(Vector3(0.1, 1.2, 1.4), Vector3(side * 1.0, 1.8, 4.0), accent, Vector3(0, 0, side * 0.35))
		_bx(Vector3(0.9, 0.3, 0.3), Vector3(side * 4.2, 0.85, 3.2), glow)
		_leg(side * 0.9, 1.2, 0.7, dark)
	_leg(0.0, -2.0, 0.7, dark)
	_tube(0.55, 1.0, Vector3(0, 1.0, 4.9), dark, 0.65, 8)
	_tube(0.4, 0.2, Vector3(0, 1.0, 5.5), glow, 0.4, 8)


func _freighter(hull: Material, dark: Material, accent: Material, glow: Material) -> void:
	_bx(Vector3(3.2, 1.6, 9.0), Vector3(0, 1.5, 0.5), hull)
	_bx(Vector3(2.6, 1.4, 2.0), Vector3(0, 2.8, -3.0), dark)
	_bx(Vector3(2.2, 0.4, 0.2), Vector3(0, 3.0, -4.05), glow)
	for k in 3:
		_bx(Vector3(2.6, 1.2, 1.7), Vector3(0, 3.0, -0.2 + 1.9 * float(k)), accent if k % 2 == 0 else dark)
	for side in [-1.0, 1.0]:
		for z in [3.2, 5.0]:
			_tube(0.6, 1.4, Vector3(side * 1.0, 1.0, float(z)), dark, 0.7, 8)
			_tube(0.4, 0.2, Vector3(side * 1.0, 1.0, float(z) + 0.8), glow, 0.4, 8)
		_leg(side * 1.4, -2.5, 0.9, dark)
		_leg(side * 1.4, 3.0, 0.9, dark)


func _scout(hull: Material, dark: Material, accent: Material, glow: Material) -> void:
	_disc(4.4, 0.7, Vector3(0, 1.3, 0), hull, 16)
	_disc(3.4, 0.5, Vector3(0, 0.9, 0), dark, 16)
	_disc(2.0, 1.0, Vector3(0, 1.9, 0), accent, 12)
	_disc(1.3, 0.8, Vector3(0, 2.7, 0), glow, 10)
	_bx(Vector3(0.6, 0.12, 1.4), Vector3(0, 1.3, -4.5), glow)
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.5
		_leg(cos(a) * 3.0, sin(a) * 3.0, 0.9, dark)


func _skiff(hull: Material, dark: Material, accent: Material, glow: Material) -> void:
	_bx(Vector3(1.6, 0.8, 6.0), Vector3(0, 1.0, 0.2), hull)
	_cone_nose(0.8, 3.0, Vector3(0, 1.0, -4.0), hull)
	_bx(Vector3(1.0, 0.4, 1.4), Vector3(0, 1.6, -1.0), glow)
	for side in [-1.0, 1.0]:
		_tube(0.6, 5.0, Vector3(side * 2.1, 1.0, 1.0), accent, 0.6, 8)
		_bx(Vector3(1.0, 0.1, 0.5), Vector3(side * 1.2, 1.0, 0.0), dark)
		_tube(0.45, 0.2, Vector3(side * 2.1, 1.0, 3.6), glow, 0.45, 8)
		_leg(side * 2.1, -0.8, 0.7, dark)
		_leg(side * 2.1, 2.6, 0.7, dark)
