extends RefCounted
## Stage 84: collects boxes, cylinders and spheres per material and turns each material into ONE
## mesh, so a whole landmark or a road's worth of lamps costs a handful of draw calls.
## Keys starting with "glow" are bright (emissive). Colours are registered with colour().

var _colours: Dictionary = {}
var _parts: Dictionary = {}


func colour(key: String, color: Color) -> void:
	_colours[key] = color


func box(key: String, pos: Vector3, size: Vector3, yaw: float = 0.0, centred: bool = false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var lift := Vector3.ZERO if centred else Vector3(0.0, size.y * 0.5, 0.0)
	_add(key, mesh, Transform3D(Basis(Vector3.UP, yaw), pos + lift))


## A box with any orientation; `pos` is its centre.
func box_xf(key: String, size: Vector3, xf: Transform3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(key, mesh, xf)


func cyl(key: String, pos: Vector3, radius: float, height: float, sides: int = 8, top_radius: float = -1.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_add(key, mesh, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, height * 0.5, 0.0)))


func sphere(key: String, pos: Vector3, radius: float, squash: Vector3 = Vector3.ONE, sides: int = 8) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = maxi(3, sides / 2)
	_add(key, mesh, Transform3D(Basis.from_scale(squash), pos))


func _add(key: String, mesh: Mesh, xf: Transform3D) -> void:
	if not _parts.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[key] = st
	(_parts[key] as SurfaceTool).append_from(mesh, 0, xf)


## Builds one MeshInstance3D per material under `parent`. Returns key -> instance.
func flush(parent: Node3D, range_end: float = 0.0, origin: Vector3 = Vector3.ZERO) -> Dictionary:
	var made := {}
	for key in _parts:
		var color: Color = _colours.get(key, Color(0.6, 0.6, 0.62))
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.85
		if str(key).begins_with("glow"):
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = 2.2
		var mi := MeshInstance3D.new()
		mi.mesh = (_parts[key] as SurfaceTool).commit()
		mi.material_override = m
		mi.position = origin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if range_end > 0.0:
			mi.visibility_range_end = range_end
		parent.add_child(mi)
		made[key] = mi
	_parts = {}
	return made
