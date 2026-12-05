extends RefCounted
## Everything outside the lighthouse except the tower itself: the hangar (built from code), taxiway and runway, control tower, the starport apron with hovering spaceships,
## and the lighthouse door. Built once by base_defence.gd, for both defence and peaceful visits.
## Layout (metres, lighthouse at the origin, aircraft pads in a row along z = 9, nose to -Z):
##   hangar    x 2..54, z 16..28 (behind the pads)
##   taxiway   z -1..5 from the lighthouse to the runway
##   runway    x 75..93, z +30 to -330 (aircraft take off toward -Z)
##   starport  x -62..-22, z 8..42, spaceships hover above it

const CYAN := Color(0.3, 0.88, 1.0)
const STEEL := Color(0.13, 0.19, 0.28)
const TARMAC := Color(0.12, 0.14, 0.17)
const AMBER := Color(1.0, 0.8, 0.4)

## The motor pool: six bays in a row for land vehicles, nose to -Z.
const MOTOR_POOL_X0 := 10.0
const MOTOR_POOL_STEP := 9.0
const MOTOR_POOL_Z := -22.0
const MOTOR_POOL_BAYS := 6

const HANGAR_X0 := 2.0
const HANGAR_X1 := 54.0
const HANGAR_Z0 := 16.0
const HANGAR_Z1 := 28.0
const HANGAR_H := 7.0
## The starport apron's ships: [model file, position, width in metres].
const STARSHIP_SPOTS := [
	["Spaceship.fbx", Vector3(-53.0, 0.0, 21.0), 12.0],
	["Spaceship2.fbx", Vector3(-40.0, 0.0, 33.0), 10.0],
	["Spaceship3.fbx", Vector3(-30.0, 0.0, 20.0), 11.0],
	["Spaceship4.fbx", Vector3(-54.0, 0.0, 34.0), 8.0],
	["Spaceship5.fbx", Vector3(-28.0, 0.0, 36.0), 8.0],
]


static func build(parent: Node3D, bobbers: Array) -> void:
	_batch_root = parent
	_batches = {}
	_hangar(parent)
	_taxiway_and_runway(parent)
	_control_tower(parent, Vector3(66.0, 0.0, 20.0))
	_starport(parent, bobbers)
	_motor_pool(parent)
	_flush_batches()
	_batch_root = null
	_door(parent)


# --- Batching: static, non-solid pieces added straight to the grounds root are merged into one
# mesh per material, so hundreds of boxes cost a handful of draw calls. ---

static var _batch_root: Node3D = null
static var _batches: Dictionary = {}


static func _batch_add(mesh: Mesh, transform: Transform3D, material: Material) -> void:
	var key := "plain"
	if material is StandardMaterial3D:
		var std := material as StandardMaterial3D
		key = "%s|%d|%.2f|%.2f|%d" % [std.albedo_color.to_html(true), int(std.emission_enabled), std.emission_energy_multiplier, std.metallic, int(std.transparency)]
		if std.emission_enabled:
			key += std.emission.to_html(false)
	if not _batches.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[key] = {"tool": tool, "material": material}
	var entry: Dictionary = _batches[key]
	var surface_tool: SurfaceTool = entry["tool"]
	surface_tool.append_from(mesh, 0, transform)


static func _flush_batches() -> void:
	for key in _batches:
		var entry: Dictionary = _batches[key]
		var surface_tool: SurfaceTool = entry["tool"]
		var merged := surface_tool.commit()
		merged.surface_set_material(0, entry["material"])
		var instance := MeshInstance3D.new()
		instance.mesh = merged
		_batch_root.add_child(instance)
	_batches = {}


# --- Helpers ---

static func _mat(color: Color, glow: float = 0.0, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = 0.65
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


static func _box(parent: Node, pos: Vector3, size: Vector3, material: Material, solid: bool = false, rot: Vector3 = Vector3.ZERO) -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	if not solid and parent == _batch_root and _batch_root != null:
		_batch_add(mesh, Transform3D(Basis.from_euler(rot), pos), material)
		return null
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = rot
	parent.add_child(instance)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		instance.add_child(body)
	return instance


static func _label(parent: Node, text: String, pos: Vector3, size: float, yaw: float = 0.0, pitch: float = 0.0, color: Color = CYAN) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = size / 64.0
	label.position = pos
	label.rotation = Vector3(pitch, yaw, 0.0)
	label.modulate = color
	label.outline_size = 8
	var font := "res://assets/fonts/Baloo2-Bold.ttf"
	if ResourceLoader.exists(font):
		label.font = load(font) as Font
	parent.add_child(label)
	return label


# --- Hangar ---

static func _cyl(parent: Node, pos: Vector3, radius: float, height: float, material: Material, sides: int = 8, solid: bool = false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.material = material
	if not solid and parent == _batch_root and _batch_root != null:
		_batch_add(mesh, Transform3D(Basis.IDENTITY, pos), material)
		return null
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = radius
		cylinder.height = height
		shape.shape = cylinder
		body.add_child(shape)
		instance.add_child(body)
	return instance


## The hangar, all built from boxes and low-sided cylinders: slab floor with safety lines,
## hexagonal columns, roof trusses, a gantry crane, a robot arm, fuel tanks, crates, racks.
static func _hangar(parent: Node3D) -> void:
	var width := HANGAR_X1 - HANGAR_X0
	var depth := HANGAR_Z1 - HANGAR_Z0
	var cx := (HANGAR_X0 + HANGAR_X1) * 0.5
	var cz := (HANGAR_Z0 + HANGAR_Z1) * 0.5
	var concrete := _mat(Color(0.2, 0.24, 0.3), 0.0, 0.3)
	var steel := _mat(Color(0.3, 0.35, 0.42), 0.0, 0.6)
	var dark := _mat(Color(0.1, 0.12, 0.16), 0.0, 0.5)
	var yellow := _mat(Color(0.95, 0.75, 0.1))
	var black := _mat(Color(0.07, 0.07, 0.08))
	var cyan := _mat(CYAN, 1.6)

	# Floor slab with yellow lane lines and a hazard strip along the open front.
	_box(parent, Vector3(cx, 0.04, cz), Vector3(width, 0.1, depth), concrete)
	for k in 6:
		_box(parent, Vector3(HANGAR_X0 + 4.0 + 8.4 * float(k), 0.1, cz), Vector3(0.15, 0.02, depth - 2.0), yellow)
	var strips := int(width / 1.6)
	for k in strips:
		_box(parent, Vector3(HANGAR_X0 + 0.8 + 1.6 * float(k), 0.1, HANGAR_Z0 + 0.5), Vector3(0.8, 0.02, 0.5), yellow if k % 2 == 0 else black)

	# Hexagonal columns front and back, each with a base collar, a glowing band and a cap.
	for k in 7:
		var x := HANGAR_X0 + 2.0 + float(k) * 8.0
		for z in [HANGAR_Z0 + 0.6, HANGAR_Z1 - 0.6]:
			_cyl(parent, Vector3(x, HANGAR_H * 0.5, z), 0.42, HANGAR_H, steel, 6)
			_cyl(parent, Vector3(x, 0.3, z), 0.62, 0.6, dark, 6)
			_cyl(parent, Vector3(x, 3.2, z), 0.46, 0.14, cyan, 6)
			_cyl(parent, Vector3(x, HANGAR_H - 0.2, z), 0.6, 0.4, dark, 6)

	# Roof: slab, trusses across the depth with diagonal braces, and a few roof vents.
	_box(parent, Vector3(cx, HANGAR_H + 0.2, cz), Vector3(width + 1.0, 0.4, depth + 1.0), _mat(Color(0.08, 0.12, 0.18), 0.0, 0.4))
	for k in 7:
		var x := HANGAR_X0 + 2.0 + float(k) * 8.0
		_box(parent, Vector3(x, HANGAR_H - 0.5, cz), Vector3(0.3, 0.3, depth - 0.8), steel)
		for side in [-1.0, 1.0]:
			_box(parent, Vector3(x, HANGAR_H - 1.1, cz + side * depth * 0.25), Vector3(0.18, 0.18, depth * 0.34), steel, false, Vector3(side * 0.5, 0.0, 0.0))
	for k in 4:
		_box(parent, Vector3(HANGAR_X0 + 8.0 + 12.0 * float(k), HANGAR_H + 0.7, cz), Vector3(3.0, 0.6, 2.0), dark)
	for corner in [Vector2(HANGAR_X0, HANGAR_Z0), Vector2(HANGAR_X1, HANGAR_Z0)]:
		_cyl(parent, Vector3(corner.x, HANGAR_H + 0.7, corner.y), 0.2, 0.6, _mat(Color(1.0, 0.3, 0.2), 2.0), 6)

	# Back wall with ribs and numbered bays; side walls with ribs.
	var wall := _mat(STEEL, 0.0, 0.5)
	_box(parent, Vector3(cx, HANGAR_H * 0.5, HANGAR_Z1 + 0.2), Vector3(width + 0.8, HANGAR_H, 0.4), wall, true)
	_box(parent, Vector3(HANGAR_X0 - 0.2, HANGAR_H * 0.5, cz), Vector3(0.4, HANGAR_H, depth), wall, true)
	_box(parent, Vector3(HANGAR_X1 + 0.2, HANGAR_H * 0.5, cz), Vector3(0.4, HANGAR_H, depth), wall, true)
	for k in 14:
		_box(parent, Vector3(HANGAR_X0 + 1.5 + 4.0 * float(k), HANGAR_H * 0.5, HANGAR_Z1 - 0.1), Vector3(0.3, HANGAR_H, 0.2), dark)
	for k in 6:
		var bx := HANGAR_X0 + 5.0 + 8.4 * float(k)
		_box(parent, Vector3(bx, 5.0, HANGAR_Z1 - 0.12), Vector3(3.0, 0.8, 0.06), _mat(CYAN.darkened(0.5), 0.8))
		_label(parent, "BAY %d" % (k + 1), Vector3(bx, 5.0, HANGAR_Z1 - 0.2), 0.8, PI)

	# Light strips, the glowing trim over the opening and two lamps.
	for k in 5:
		_box(parent, Vector3(cx, HANGAR_H - 0.05, HANGAR_Z0 + 2.0 + float(k) * 2.2), Vector3(width - 4.0, 0.08, 0.35), _mat(Color(0.85, 0.95, 1.0), 2.0))
	_box(parent, Vector3(cx, HANGAR_H - 0.6, HANGAR_Z0 - 0.1), Vector3(width, 0.25, 0.2), cyan)
	for x in [cx - 16.0, cx + 16.0]:
		var light := OmniLight3D.new()
		light.position = Vector3(x, HANGAR_H - 1.5, cz)
		light.omni_range = 26.0
		light.light_energy = 1.2
		light.light_color = Color(0.85, 0.95, 1.0)
		parent.add_child(light)

	# Gantry crane: two rails along the hangar, a bridge across and a hoist with a hook.
	for z in [HANGAR_Z0 + 2.2, HANGAR_Z1 - 2.2]:
		_box(parent, Vector3(cx, HANGAR_H - 1.6, z), Vector3(width - 2.0, 0.25, 0.3), yellow)
	_box(parent, Vector3(cx - 6.0, HANGAR_H - 1.6, cz), Vector3(0.5, 0.35, depth - 4.0), yellow)
	_box(parent, Vector3(cx - 6.0, HANGAR_H - 2.1, cz + 1.0), Vector3(0.9, 0.6, 1.0), dark)
	_box(parent, Vector3(cx - 6.0, HANGAR_H - 3.5, cz + 1.0), Vector3(0.04, 2.2, 0.04), steel)
	_box(parent, Vector3(cx - 6.0, HANGAR_H - 4.7, cz + 1.0), Vector3(0.4, 0.25, 0.25), yellow)

	# Robot arm on a round base in the middle of the floor.
	var arm := Node3D.new()
	arm.position = Vector3(cx + 8.0, 0.0, cz + 1.5)
	parent.add_child(arm)
	_cyl(arm, Vector3(0, 0.3, 0), 1.0, 0.6, dark, 8, true)
	_cyl(arm, Vector3(0, 0.9, 0), 0.5, 0.6, yellow, 8)
	var lower := _box(arm, Vector3(0.3, 2.4, -0.2), Vector3(0.45, 2.6, 0.45), yellow)
	lower.rotation.z = 0.25
	var upper := _box(arm, Vector3(1.4, 3.9, -0.2), Vector3(0.35, 2.2, 0.35), yellow)
	upper.rotation.z = -0.8
	_box(arm, Vector3(2.4, 4.4, -0.2), Vector3(0.5, 0.3, 0.3), dark)
	_cyl(arm, Vector3(0.05, 1.7, -0.2), 0.3, 0.4, dark, 8)

	# Fuel tanks on cradles, barrels, crates, tool cabinets, parts racks and a workbench.
	for k in 3:
		var tx := HANGAR_X0 + 5.0 + 3.2 * float(k)
		var tank := _cyl(parent, Vector3(tx, 1.2, HANGAR_Z1 - 2.4), 0.95, 3.4, _mat(Color(0.75, 0.78, 0.82), 0.0, 0.7), 10, true)
		tank.rotation.x = PI * 0.5
		_box(parent, Vector3(tx, 0.3, HANGAR_Z1 - 3.4), Vector3(1.6, 0.6, 0.3), dark)
		_box(parent, Vector3(tx, 0.3, HANGAR_Z1 - 1.4), Vector3(1.6, 0.6, 0.3), dark)
		_cyl(parent, Vector3(tx, 2.35, HANGAR_Z1 - 2.4), 0.18, 0.3, yellow, 6)
	for k in 5:
		_cyl(parent, Vector3(HANGAR_X0 + 16.0 + 0.9 * float(k % 3), 0.55, HANGAR_Z1 - 2.0 - 0.9 * floorf(float(k) / 3.0)), 0.36, 1.1, _mat(Color(0.9, 0.4, 0.1) if k % 2 == 0 else Color(0.2, 0.4, 0.8)), 8, true)
	for k in 3:
		var base := Vector3(HANGAR_X0 + 22.0 + 1.5 * float(k), 0.0, HANGAR_Z1 - 2.0)
		_box(parent, base + Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), _mat(Color(0.45, 0.35, 0.22)), true)
		if k != 1:
			_box(parent, base + Vector3(0.1, 1.5, 0), Vector3(1.0, 0.8, 1.0), _mat(Color(0.5, 0.4, 0.25)))
	for k in 4:
		var rx := HANGAR_X0 + 28.0 + 1.3 * float(k)
		_box(parent, Vector3(rx, 1.1, HANGAR_Z1 - 1.6), Vector3(1.1, 2.2, 0.6), _mat(Color(0.55, 0.15, 0.15), 0.0, 0.4), true)
		_box(parent, Vector3(rx, 1.1, HANGAR_Z1 - 1.28), Vector3(0.9, 0.04, 0.02), _mat(Color(0.9, 0.9, 0.9)))
	for k in 3:
		var sx := HANGAR_X0 + 36.0 + 3.2 * float(k)
		_box(parent, Vector3(sx, 1.2, HANGAR_Z1 - 1.5), Vector3(2.6, 0.08, 0.7), steel)
		for leg in [-1.2, 1.2]:
			_box(parent, Vector3(sx + leg, 0.6, HANGAR_Z1 - 1.5), Vector3(0.08, 1.2, 0.7), steel)
		_box(parent, Vector3(sx, 1.6, HANGAR_Z1 - 1.5), Vector3(0.7, 0.7, 0.5), _mat(Color(0.3, 0.55, 0.8)))
		_box(parent, Vector3(sx + 0.6, 1.4, HANGAR_Z1 - 1.5), Vector3(0.4, 0.3, 0.4), yellow)
	_box(parent, Vector3(HANGAR_X0 + 46.0, 0.45, HANGAR_Z1 - 2.0), Vector3(3.2, 0.9, 1.0), dark, true)
	_box(parent, Vector3(HANGAR_X0 + 46.0, 0.95, HANGAR_Z1 - 2.0), Vector3(3.3, 0.1, 1.1), steel)
	_cyl(parent, Vector3(HANGAR_X0 + 47.0, 1.6, HANGAR_Z1 - 2.0), 0.05, 1.2, steel, 6)
	_box(parent, Vector3(HANGAR_X0 + 47.0, 2.2, HANGAR_Z1 - 2.0), Vector3(0.5, 0.2, 0.3), _mat(Color(1.0, 0.9, 0.5), 2.0))
	_label(parent, "HANGAR", Vector3(cx, HANGAR_H + 1.6, HANGAR_Z0 - 0.2), 3.0, PI)


# --- Taxiway and runway ---

static func _taxiway_and_runway(parent: Node3D) -> void:
	var tarmac := _mat(TARMAC, 0.0, 0.2)
	# Taxiway from the lighthouse apron to the runway.
	_box(parent, Vector3(46.0, 0.02, 2.0), Vector3(64.0, 0.04, 6.0), tarmac)
	for k in 10:
		_box(parent, Vector3(18.0 + k * 6.0, 0.045, 2.0), Vector3(3.0, 0.02, 0.25), _mat(AMBER, 0.8))
	# Runway: x 75..93, z +30 to -330.
	var cx := 84.0
	var z0 := 30.0
	var z1 := -330.0
	var length := z0 - z1
	var cz := (z0 + z1) * 0.5
	_box(parent, Vector3(cx, 0.025, cz), Vector3(18.0, 0.05, length), tarmac)
	_box(parent, Vector3(cx - 8.6, 0.055, cz), Vector3(0.35, 0.02, length), _mat(Color(0.9, 0.92, 0.95), 0.3))
	_box(parent, Vector3(cx + 8.6, 0.055, cz), Vector3(0.35, 0.02, length), _mat(Color(0.9, 0.92, 0.95), 0.3))

	# Centre dashes and edge lights as multimeshes (one draw call each).
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(0.5, 0.02, 9.0)
	dash_mesh.material = _mat(Color(0.95, 0.95, 0.9), 0.4)
	var dashes := MultiMesh.new()
	dashes.transform_format = MultiMesh.TRANSFORM_3D
	dashes.mesh = dash_mesh
	dashes.instance_count = 17
	for k in 17:
		dashes.set_instance_transform(k, Transform3D(Basis(), Vector3(cx, 0.06, z0 - 14.0 - k * 21.0)))
	var dash_instance := MultiMeshInstance3D.new()
	dash_instance.multimesh = dashes
	parent.add_child(dash_instance)

	var light_mesh := BoxMesh.new()
	light_mesh.size = Vector3(0.35, 0.35, 0.35)
	light_mesh.material = _mat(Color(1.0, 0.95, 0.7), 2.5)
	var lights := MultiMesh.new()
	lights.transform_format = MultiMesh.TRANSFORM_3D
	lights.mesh = light_mesh
	var count := int(length / 15.0)
	lights.instance_count = count * 2
	for k in count:
		var z := z0 - 4.0 - k * 15.0
		lights.set_instance_transform(k * 2, Transform3D(Basis(), Vector3(cx - 9.4, 0.2, z)))
		lights.set_instance_transform(k * 2 + 1, Transform3D(Basis(), Vector3(cx + 9.4, 0.2, z)))
	var light_instance := MultiMeshInstance3D.new()
	light_instance.multimesh = lights
	parent.add_child(light_instance)

	# Threshold bars and the runway number at the near end.
	for k in 8:
		_box(parent, Vector3(cx - 7.0 + k * 2.0, 0.06, z0 - 4.0), Vector3(0.9, 0.02, 6.0), _mat(Color(0.95, 0.95, 0.9), 0.3))
	_label(parent, "09", Vector3(cx, 0.08, z0 - 14.0), 6.0, 0.0, -PI * 0.5, Color(0.95, 0.95, 0.9))


static func _control_tower(parent: Node3D, pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)
	_box(holder, Vector3(0, 5.0, 0), Vector3(3.2, 10.0, 3.2), _mat(STEEL, 0.0, 0.5), true)
	_box(holder, Vector3(0, 10.6, 0), Vector3(5.6, 1.8, 5.6), _mat(Color(0.2, 0.55, 0.7, 0.9), 0.8))
	_box(holder, Vector3(0, 11.8, 0), Vector3(6.2, 0.4, 6.2), _mat(STEEL, 0.0, 0.5))
	_box(holder, Vector3(0, 13.4, 0), Vector3(0.12, 3.0, 0.12), _mat(Color(0.7, 0.75, 0.8)))
	_box(holder, Vector3(0, 14.9, 0), Vector3(0.4, 0.4, 0.4), _mat(Color(1.0, 0.2, 0.2), 3.0))
	for k in 3:
		_box(holder, Vector3(0, 2.0 + k * 3.0, 1.62), Vector3(1.6, 0.5, 0.05), _mat(CYAN, 1.2))
	_label(holder, "TOWER", Vector3(0, 12.8, 3.3), 1.6)


# --- Starport ---

static func _starport(parent: Node3D, bobbers: Array) -> void:
	var cx := -42.0
	var cz := 25.0
	_box(parent, Vector3(cx, 0.03, cz), Vector3(40.0, 0.06, 34.0), _mat(TARMAC, 0.0, 0.3))
	var edge := _mat(CYAN, 1.2)
	_box(parent, Vector3(cx, 0.07, cz - 17.0), Vector3(40.0, 0.04, 0.35), edge)
	_box(parent, Vector3(cx, 0.07, cz + 17.0), Vector3(40.0, 0.04, 0.35), edge)
	_box(parent, Vector3(cx - 20.0, 0.07, cz), Vector3(0.35, 0.04, 34.0), edge)
	_box(parent, Vector3(cx + 20.0, 0.07, cz), Vector3(0.35, 0.04, 34.0), edge)
	_label(parent, "STARPORT", Vector3(cx, 0.1, cz - 14.5), 4.0, 0.0, -PI * 0.5)

	# A landing ring under each starship; the ships themselves are flyable aircraft that the
	# base scene creates (see STARSHIP_SPOTS and scenes/vehicles/starship.gd).
	for spot in STARSHIP_SPOTS:
		var ring := MeshInstance3D.new()
		var ring_mesh := CylinderMesh.new()
		ring_mesh.top_radius = float(spot[2]) * 0.55
		ring_mesh.bottom_radius = float(spot[2]) * 0.55
		ring_mesh.height = 0.02
		ring_mesh.material = _mat(CYAN.darkened(0.45), 0.9)
		ring.mesh = ring_mesh
		ring.position = Vector3(spot[1].x, 0.08, spot[1].z)
		parent.add_child(ring)
	var light := OmniLight3D.new()
	light.position = Vector3(cx, 8.0, cz)
	light.omni_range = 36.0
	light.light_energy = 1.0
	light.light_color = Color(0.7, 0.9, 1.0)
	parent.add_child(light)


# --- Motor pool ---

static func bay_position(index: int) -> Vector3:
	return Vector3(MOTOR_POOL_X0 + MOTOR_POOL_STEP * float(index % MOTOR_POOL_BAYS), 0.0, MOTOR_POOL_Z)


static func _motor_pool(parent: Node3D) -> void:
	var cx := MOTOR_POOL_X0 + MOTOR_POOL_STEP * float(MOTOR_POOL_BAYS - 1) * 0.5
	_box(parent, Vector3(cx, 0.03, MOTOR_POOL_Z), Vector3(MOTOR_POOL_STEP * float(MOTOR_POOL_BAYS) + 2.0, 0.06, 14.0), _mat(TARMAC))
	var yellow := _mat(Color(0.95, 0.75, 0.1))
	for i in MOTOR_POOL_BAYS + 1:
		_box(parent, Vector3(MOTOR_POOL_X0 - MOTOR_POOL_STEP * 0.5 + MOTOR_POOL_STEP * float(i), 0.07, MOTOR_POOL_Z), Vector3(0.18, 0.02, 11.0), yellow)
	for i in MOTOR_POOL_BAYS:
		var bay := bay_position(i)
		_box(parent, Vector3(bay.x, 0.07, MOTOR_POOL_Z + 5.0), Vector3(MOTOR_POOL_STEP - 1.2, 0.02, 0.18), _mat(CYAN, 1.0))
		_label(parent, str(i + 1), Vector3(bay.x, 0.2, MOTOR_POOL_Z + 3.6), 1.6, 0.0, -PI * 0.5, Color(1, 1, 1, 0.7))
	# A gantry sign over the pool and two light posts.
	for x in [MOTOR_POOL_X0 - 5.0, MOTOR_POOL_X0 + MOTOR_POOL_STEP * float(MOTOR_POOL_BAYS - 1) + 5.0]:
		_box(parent, Vector3(x, 3.0, MOTOR_POOL_Z + 6.8), Vector3(0.3, 6.0, 0.3), _mat(STEEL, 0.0, 0.5))
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 6.0, MOTOR_POOL_Z + 6.0)
		lamp.omni_range = 18.0
		lamp.light_energy = 0.9
		lamp.light_color = Color(0.85, 0.95, 1.0)
		parent.add_child(lamp)
	_box(parent, Vector3(cx, 5.4, MOTOR_POOL_Z + 6.8), Vector3(MOTOR_POOL_STEP * float(MOTOR_POOL_BAYS) - 6.0, 0.9, 0.2), _mat(Color(0.06, 0.1, 0.16), 0.0, 0.5))
	_label(parent, "MOTOR POOL", Vector3(cx, 5.4, MOTOR_POOL_Z + 6.95), 1.8, 0.0)


# --- Lighthouse door ---

static func _door(parent: Node3D) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0.0, 0.0, 4.75)
	parent.add_child(holder)
	_box(holder, Vector3(0, 1.8, 0.0), Vector3(3.0, 3.6, 0.3), _mat(CYAN, 1.4))
	_box(holder, Vector3(0, 1.7, 0.2), Vector3(2.3, 3.3, 0.2), _mat(Color(0.06, 0.1, 0.16), 0.0, 0.6))
	_box(holder, Vector3(0, 1.7, 0.31), Vector3(0.06, 3.3, 0.04), _mat(CYAN, 2.0))
	_label(holder, "ENTER", Vector3(0, 4.3, 0.5), 1.1)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 3.0, 2.5)
	light.omni_range = 9.0
	light.light_energy = 1.6
	light.light_color = AMBER
	holder.add_child(light)
