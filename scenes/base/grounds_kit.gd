extends RefCounted
## Everything outside the lighthouse except the tower itself: the hangar (built from code), taxiway and runway, control tower, the starport apron with hovering spaceships,
## and the lighthouse door. Built once by base_defence.gd, for both defence and peaceful visits.
## Layout (metres, lighthouse at the origin, aircraft pads in a row along z = 9, nose to -Z):
##   hangar    x 2..54, z 16..28 (behind the pads)
##   taxiway   z -1..5 from the lighthouse to the runway
##   runway    x 75..93, z +30 to -330 (aircraft take off toward -Z)
##   freight depot  x -62..-22, z 8..42, trade trucks load and unload here

const ColonyData := preload("res://data/colony_data.gd")
const WS := preload("res://scripts/world_scale.gd")
const NpcScript := preload("res://scenes/interior/interior_npc.gd")
const WindProp := preload("res://scenes/base/wind_prop.gd")
const CYAN := Color(0.3, 0.88, 1.0)
const STEEL := Color(0.13, 0.19, 0.28)
const TARMAC := Color(0.12, 0.14, 0.17)
const AMBER := Color(1.0, 0.8, 0.4)

## The motor pool: six bays in a row for land vehicles, nose to -Z.
const MOTOR_POOL_X0 := 10.0
const MOTOR_POOL_STEP := 9.0
const MOTOR_POOL_Z := -22.0
const MOTOR_POOL_BAYS := 6

## The runway is a raised deck on pillars (local units, before the grounds scale): the road
## and the fence gate pass underneath. Deck top height, centre x, half width, z ends.
const DECK_H := 11.0
const RUNWAY_CX := 84.0
const RUNWAY_HALF_W := 9.0
const RUNWAY_Z0 := 30.0
const RUNWAY_Z1 := -330.0

## Helicopters have their own pads on a ground apron south of the aircraft stand (local units).
const HELI_PADS := [
	Vector3(6.0, 0.0, 48.0), Vector3(28.0, 0.0, 48.0), Vector3(50.0, 0.0, 48.0),
	Vector3(6.0, 0.0, 64.0), Vector3(28.0, 0.0, 64.0), Vector3(50.0, 0.0, 64.0),
]

const HANGAR_X0 := 2.0
const HANGAR_X1 := 54.0
const HANGAR_Z0 := 16.0
const HANGAR_Z1 := 28.0
const HANGAR_H := 7.0
## Parking bays on the freight depot apron (trade trucks load and unload here).
const DEPOT_BAYS := [
	Vector3(-53.0, 0.0, 21.0),
	Vector3(-40.0, 0.0, 33.0),
	Vector3(-30.0, 0.0, 20.0),
	Vector3(-54.0, 0.0, 34.0),
	Vector3(-28.0, 0.0, 36.0),
]


static func build(parent: Node3D, bobbers: Array) -> void:
	_batch_root = parent
	_batches = {}
	_hangar(parent)
	_taxiway_and_runway(parent)
	_control_tower(parent, TOWER_POS)
	_starport(parent, bobbers)
	_motor_pool(parent)
	_heliport(parent)
	_approach_lights(parent)
	_garden(parent)
	_power_yard(parent)
	_cargo_yard(parent)
	_signposts(parent)
	_crew_all(parent)
	_settlers(parent)
	_memorial(parent)
	_flush_batches()
	_batch_root = null
	_door(parent)


# --- Batching: static, non-solid pieces added straight to the grounds root are merged into one
# mesh per material, so hundreds of boxes cost a handful of draw calls. ---

static var _batch_root: Node3D = null
## Added to every box, cylinder, cone and label while a yard is being built (see _power_yard).
static var _off := Vector3.ZERO
static var _batches: Dictionary = {}


static func _batch_add(mesh: Mesh, transform: Transform3D, material: Material) -> void:
	var key := "plain"
	if material is StandardMaterial3D:
		var std := material as StandardMaterial3D
		key = "%s|%d|%.2f|%.2f|%d" % [std.albedo_color.to_html(true), int(std.emission_enabled), std.emission_energy_multiplier, std.metallic, int(std.transparency)]
		if std.emission_enabled:
			key += std.emission.to_html(false)
	if not _batches.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[key] = {"tool": st, "material": material}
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
		m.emission_energy_multiplier = glow * 0.6
	return m


static func _box(parent: Node, pos_in: Vector3, size: Vector3, material: Material, solid: bool = false, rot: Vector3 = Vector3.ZERO) -> Node3D:
	var pos := pos_in + _off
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
		body.collision_layer = 1 | 128
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		instance.add_child(body)
	return instance


static func _label(parent: Node, text: String, pos_in: Vector3, size: float, yaw: float = 0.0, pitch: float = 0.0, color: Color = CYAN) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = size / 64.0
	label.position = pos_in + _off
	label.rotation = Vector3(pitch, yaw, 0.0)
	label.modulate = color
	label.outline_size = 8
	var font := "res://assets/fonts/Baloo2-Bold.ttf"
	if ResourceLoader.exists(font):
		label.font = load(font) as Font
	parent.add_child(label)
	return label


# --- Hangar ---

static func _cyl(parent: Node, pos_in: Vector3, radius: float, height: float, material: Material, sides: int = 8, solid: bool = false, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var pos := pos_in + _off
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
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
		body.collision_layer = 1 | 128
		var shape := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = radius
		cylinder.height = height
		shape.shape = cylinder
		body.add_child(shape)
		instance.add_child(body)
	return instance


## The aircraft stand (replaces the old walled hangar, which cost hundreds of draw calls): a
## service strip behind the pads with a gantry sign, light posts, fuel tanks, crates and a bench.
## Aircraft park on the pads in front of it.
static func _hangar(parent: Node3D) -> void:
	var cx := (HANGAR_X0 + HANGAR_X1) * 0.5
	var z := HANGAR_Z0 + 2.0
	var steel := _mat(Color(0.3, 0.35, 0.42), 0.0, 0.6)
	var dark := _mat(Color(0.1, 0.12, 0.16), 0.0, 0.5)
	var yellow := _mat(Color(0.95, 0.75, 0.1))
	var cyan := _mat(CYAN, 1.6)

	# Service slab with a hazard strip along its front edge.
	_box(parent, Vector3(cx, 0.04, z + 2.0), Vector3(HANGAR_X1 - HANGAR_X0, 0.08, 8.0), _mat(Color(0.2, 0.24, 0.3), 0.0, 0.3))
	_box(parent, Vector3(cx, 0.1, z - 1.8), Vector3(HANGAR_X1 - HANGAR_X0, 0.02, 0.35), yellow)

	# Gantry sign on two posts, with a glowing trim.
	for x in [HANGAR_X0 + 4.0, HANGAR_X1 - 4.0]:
		_box(parent, Vector3(x, 3.0, z + 2.0), Vector3(0.3, 6.0, 0.3), steel, true)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 6.0, z + 0.5)
		lamp.omni_range = 22.0
		lamp.light_energy = 1.0
		lamp.light_color = Color(0.85, 0.95, 1.0)
		parent.add_child(lamp)
	_box(parent, Vector3(cx, 5.4, z + 2.0), Vector3(HANGAR_X1 - HANGAR_X0 - 8.0, 0.9, 0.2), _mat(Color(0.06, 0.1, 0.16), 0.0, 0.5))
	_box(parent, Vector3(cx, 4.9, z + 1.9), Vector3(HANGAR_X1 - HANGAR_X0 - 8.0, 0.08, 0.1), cyan)
	_label(parent, "AIRCRAFT STAND", Vector3(cx, 5.4, z + 1.85), 1.8, PI)

	# Fuel tanks on cradles, a crate stack, barrels and a workbench.
	for k in 3:
		var tx := HANGAR_X0 + 10.0 + 3.2 * float(k)
		var tank := _cyl(parent, Vector3(tx, 1.2, z + 5.0), 0.95, 3.4, _mat(Color(0.75, 0.78, 0.82), 0.0, 0.7), 8, true)
		tank.rotation.x = PI * 0.5
		_box(parent, Vector3(tx, 0.3, z + 4.0), Vector3(1.6, 0.6, 0.3), dark)
		_box(parent, Vector3(tx, 0.3, z + 6.0), Vector3(1.6, 0.6, 0.3), dark)
	for k in 3:
		_box(parent, Vector3(HANGAR_X0 + 24.0 + 1.5 * float(k), 0.6, z + 5.0), Vector3(1.2, 1.2, 1.2), _mat(Color(0.45, 0.35, 0.22)), true)
	_box(parent, Vector3(HANGAR_X0 + 25.5, 1.5, z + 5.0), Vector3(1.0, 0.8, 1.0), _mat(Color(0.5, 0.4, 0.25)))
	for k in 3:
		_cyl(parent, Vector3(HANGAR_X0 + 31.0 + 0.9 * float(k), 0.55, z + 5.0), 0.36, 1.1, _mat(Color(0.9, 0.4, 0.1) if k % 2 == 0 else Color(0.2, 0.4, 0.8)), 8, true)
	_box(parent, Vector3(HANGAR_X0 + 38.0, 0.45, z + 5.0), Vector3(3.2, 0.9, 1.0), dark, true)
	_box(parent, Vector3(HANGAR_X0 + 38.0, 0.95, z + 5.0), Vector3(3.3, 0.1, 1.1), steel)


# --- Taxiway and runway ---

static func _taxiway_and_runway(parent: Node3D) -> void:
	var tarmac := _mat(TARMAC, 0.0, 0.2)
	# Taxiway from the lighthouse apron to the runway.
	_box(parent, Vector3(46.0, 0.02, 2.0), Vector3(64.0, 0.04, 6.0), tarmac)
	for k in 10:
		_box(parent, Vector3(18.0 + k * 6.0, 0.045, 2.0), Vector3(3.0, 0.02, 0.25), _mat(AMBER, 0.8))
	# Runway deck: x 75..93, z +30 to -330, raised on pillars so the road runs underneath.
	var cx := RUNWAY_CX
	var z0 := RUNWAY_Z0
	var z1 := RUNWAY_Z1
	var h := DECK_H
	var length := z0 - z1
	var cz := (z0 + z1) * 0.5
	var concrete := _mat(Color(0.5, 0.53, 0.57), 0.0, 0.6)
	var steel := _mat(Color(0.32, 0.36, 0.42), 0.0, 0.5)
	var slab := _box(parent, Vector3(cx, h - 0.6, cz), Vector3(RUNWAY_HALF_W * 2.0 + 1.2, 1.2, length), concrete, true)
	(slab.get_child(0) as StaticBody3D).collision_layer = 1  # walkable, but aircraft land on it
	_box(parent, Vector3(cx, h + 0.025, cz), Vector3(18.0, 0.05, length), tarmac)
	_box(parent, Vector3(cx - 8.6, h + 0.055, cz), Vector3(0.35, 0.02, length), _mat(Color(0.9, 0.92, 0.95), 0.3))
	_box(parent, Vector3(cx + 8.6, h + 0.055, cz), Vector3(0.35, 0.02, length), _mat(Color(0.9, 0.92, 0.95), 0.3))
	# Truss girders under both edges: a chord along the length and a diagonal every bay.
	var bay := 6.0
	var diag_len := sqrt(bay * bay + 1.6 * 1.6)
	var diag_angle := atan2(1.6, bay)
	for side in [-1.0, 1.0]:
		var gx: float = cx + float(side) * 9.0
		_box(parent, Vector3(gx, h - 2.2, cz), Vector3(0.4, 0.4, length), steel)
		for k in int(length / bay):
			var gz := z0 - bay * 0.5 - float(k) * bay
			var lean := diag_angle if k % 2 == 0 else -diag_angle
			_box(parent, Vector3(gx, h - 1.5, gz), Vector3(0.25, 0.25, diag_len), steel, false, Vector3(lean, 0.0, 0.0))
	# Piers: two columns and a cap every 36 units, leaving the road's gap (z -68..-92) clear.
	var pier_z := z0 - 12.0
	while pier_z > z1 + 6.0:
		if pier_z < -68.0 and pier_z > -92.0:
			pier_z -= 36.0
			continue
		_box(parent, Vector3(cx, h - 2.4, pier_z), Vector3(17.0, 1.0, 2.6), concrete, true)
		for side in [-1.0, 1.0]:
			_cyl(parent, Vector3(cx + float(side) * 5.5, (h - 2.9) * 0.5, pier_z), 1.15, h - 2.9, concrete, 10, true)
		pier_z -= 36.0
	# The aircraft lift (scenes/base/lift_platform.gd, built by base_defence.gd) stands beside the
	# deck's west edge; here only its painted landing square on the ground.
	_box(parent, Vector3(cx - RUNWAY_HALF_W - 0.6 - 2.67, 0.05, z0 - 8.0), Vector3(6.4, 0.02, 6.4), _mat(AMBER, 0.6))
	_box(parent, Vector3(cx - RUNWAY_HALF_W - 0.6 - 2.67, 0.07, z0 - 8.0), Vector3(5.6, 0.02, 5.6), tarmac)

	# Centre dashes and edge lights as multimeshes (one draw call each).
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(0.5, 0.02, 9.0)
	dash_mesh.material = _mat(Color(0.95, 0.95, 0.9), 0.4)
	var dashes := MultiMesh.new()
	dashes.transform_format = MultiMesh.TRANSFORM_3D
	dashes.mesh = dash_mesh
	dashes.instance_count = 17
	for k in 17:
		dashes.set_instance_transform(k, Transform3D(Basis(), Vector3(cx, h + 0.06, z0 - 14.0 - k * 21.0)))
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
		lights.set_instance_transform(k * 2, Transform3D(Basis(), Vector3(cx - 9.4, h + 0.2, z)))
		lights.set_instance_transform(k * 2 + 1, Transform3D(Basis(), Vector3(cx + 9.4, h + 0.2, z)))
	var light_instance := MultiMeshInstance3D.new()
	light_instance.multimesh = lights
	parent.add_child(light_instance)

	# Threshold bars and the runway number at the near end.
	for k in 8:
		_box(parent, Vector3(cx - 7.0 + k * 2.0, h + 0.06, z0 - 4.0), Vector3(0.9, 0.02, 6.0), _mat(Color(0.95, 0.95, 0.9), 0.3))
	_label(parent, "09", Vector3(cx, h + 0.08, z0 - 14.0), 6.0, 0.0, -PI * 0.5, Color(0.95, 0.95, 0.9))


## The runway in world units, for aircraft that land on it (aircraft.gd `runway`).
static func runway_for_world(world_scale: float) -> Dictionary:
	return {"x": RUNWAY_CX * world_scale, "y": DECK_H * world_scale, "z0": RUNWAY_Z0 * world_scale,
		"z1": RUNWAY_Z1 * world_scale, "half_w": RUNWAY_HALF_W * world_scale}


## The runway deck as [Rect2 in world x/z, height], for aircraft.gd's `decks` (world = local x scale).
static func deck_for_world(world_scale: float) -> Array:
	var x0 := (RUNWAY_CX - RUNWAY_HALF_W) * world_scale
	var z_far := RUNWAY_Z1 * world_scale
	var rect := Rect2(x0, z_far, RUNWAY_HALF_W * 2.0 * world_scale, (RUNWAY_Z0 - RUNWAY_Z1) * world_scale)
	return [[rect, DECK_H * world_scale]]


# --- Compound life (stage 70): heliport, approach lights, garden, power and cargo yards ---

static func heli_pad(index: int) -> Vector3:
	return HELI_PADS[index % HELI_PADS.size()]


## A box turned by `yaw` about `org`, so a yawed prop can still be merged into the batches.
static func _yb(parent: Node, org: Vector3, yaw: float, lp: Vector3, size: Vector3, material: Material, solid: bool = false) -> void:
	_box(parent, org + lp.rotated(Vector3.UP, yaw), size, material, solid, Vector3(0.0, yaw, 0.0))


static func _cone(parent: Node, pos_in: Vector3, radius: float, height: float, material: Material, sides: int = 6) -> void:
	var pos := pos_in + _off
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.material = material
	if parent == _batch_root and _batch_root != null:
		_batch_add(mesh, Transform3D(Basis.IDENTITY, pos), material)
		return
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)


static func _lamp_post(parent: Node, pos: Vector3, height: float = 4.2) -> void:
	_cyl(parent, pos + Vector3(0.0, height * 0.5, 0.0), 0.1, height, _mat(STEEL, 0.0, 0.5), 6)
	_box(parent, pos + Vector3(0.0, height + 0.1, 0.0), Vector3(0.7, 0.18, 0.7), _mat(Color(1.0, 0.95, 0.75), 2.2))


static func _bench(parent: Node, org: Vector3, yaw: float) -> void:
	var wood := _mat(Color(0.5, 0.34, 0.2))
	var metal := _mat(STEEL, 0.0, 0.4)
	_yb(parent, org, yaw, Vector3(0.0, 0.5, 0.0), Vector3(2.0, 0.1, 0.6), wood)
	_yb(parent, org, yaw, Vector3(0.0, 0.85, -0.28), Vector3(2.0, 0.45, 0.08), wood)
	for x in [-0.8, 0.8]:
		_yb(parent, org, yaw, Vector3(float(x), 0.25, 0.0), Vector3(0.1, 0.5, 0.5), metal)


static func _tree(parent: Node, pos: Vector3, scale_f: float, shade: int) -> void:
	var leaves: Array[Color] = [Color(0.13, 0.36, 0.2), Color(0.18, 0.44, 0.24), Color(0.1, 0.3, 0.26)]
	var leaf: Color = leaves[shade % 3]
	_cyl(parent, pos + Vector3(0.0, 0.8 * scale_f, 0.0), 0.2 * scale_f, 1.6 * scale_f, _mat(Color(0.32, 0.22, 0.14)), 5)
	_cone(parent, pos + Vector3(0.0, 2.3 * scale_f, 0.0), 1.5 * scale_f, 2.6 * scale_f, _mat(leaf), 6)
	_cone(parent, pos + Vector3(0.0, 3.6 * scale_f, 0.0), 1.0 * scale_f, 2.2 * scale_f, _mat(leaf.lightened(0.08)), 6)


static func _floodlight(parent: Node, pos: Vector3, lit: bool) -> void:
	_cyl(parent, pos + Vector3(0.0, 4.5, 0.0), 0.15, 9.0, _mat(STEEL, 0.0, 0.5), 6)
	_box(parent, pos + Vector3(0.0, 9.1, 0.0), Vector3(1.6, 0.4, 0.6), _mat(Color(1.0, 0.97, 0.85), 2.4))
	if lit:
		var l := OmniLight3D.new()
		l.position = pos + Vector3(0.0, 8.0, 0.0)
		l.omni_range = 30.0
		l.light_energy = 0.9
		l.light_color = Color(0.9, 0.95, 1.0)
		_batch_root.add_child(l)


## Six helipads on a ground apron: a lit ring, a big H, perimeter lights and a number each.
static func _heliport(parent: Node3D) -> void:
	var dark := _mat(Color(0.14, 0.16, 0.2), 0.0, 0.2)
	var yellow := _mat(Color(0.95, 0.75, 0.1), 0.5)
	_box(parent, Vector3(26.0, 0.03, 56.0), Vector3(62.0, 0.06, 38.0), _mat(TARMAC, 0.0, 0.25))
	_box(parent, Vector3(26.0, 0.09, 56.0), Vector3(62.0, 0.02, 0.25), yellow)
	_box(parent, Vector3(28.0, 0.09, 31.0), Vector3(0.25, 0.02, 14.0), yellow)
	for edge_x in [-4.7, 56.7]:
		_box(parent, Vector3(float(edge_x), 0.1, 56.0), Vector3(0.3, 0.04, 38.0), _mat(CYAN, 1.2))
	for i in HELI_PADS.size():
		var c: Vector3 = HELI_PADS[i]
		_cyl(parent, c + Vector3(0.0, 0.05, 0.0), 5.5, 0.06, _mat(CYAN, 1.4), 24)
		_cyl(parent, c + Vector3(0.0, 0.07, 0.0), 5.15, 0.06, dark, 24)
		_label(parent, "H", c + Vector3(0.0, 0.14, 0.0), 5.6, 0.0, -PI * 0.5, Color(0.95, 0.95, 0.9))
		_label(parent, str(i + 1), c + Vector3(0.0, 0.14, 4.3), 1.3, 0.0, -PI * 0.5, Color(1.0, 0.8, 0.4))
		for k in 12:
			var a := TAU * float(k) / 12.0
			_box(parent, c + Vector3(cos(a) * 5.8, 0.18, sin(a) * 5.8), Vector3(0.3, 0.3, 0.3), _mat(AMBER, 2.2))
	# Gantry sign.
	for x in [-1.0, 53.0]:
		_box(parent, Vector3(x, 3.0, 40.0), Vector3(0.3, 6.0, 0.3), _mat(STEEL, 0.0, 0.5), true)
	_box(parent, Vector3(26.0, 5.4, 40.0), Vector3(50.0, 0.9, 0.2), _mat(Color(0.06, 0.1, 0.16), 0.0, 0.5))
	_label(parent, "HELIPORT", Vector3(26.0, 5.4, 39.85), 1.8, PI)
	# Windsock, fuel bowser, fire station.
	WindProp.make(parent, Vector3(-3.0, 0.0, 74.0), "sock")
	_cyl(parent, Vector3(42.0, 1.25, 41.5), 1.0, 4.2, _mat(Color(0.85, 0.2, 0.15), 0.0, 0.5), 10, true, Vector3(0.0, 0.0, PI * 0.5))
	_box(parent, Vector3(39.4, 1.2, 41.5), Vector3(1.6, 1.6, 2.0), _mat(Color(0.9, 0.9, 0.92)), true)
	for wx in [40.0, 44.0]:
		for wz in [40.5, 42.5]:
			_cyl(parent, Vector3(float(wx), 0.4, float(wz)), 0.4, 0.3, _mat(Color(0.05, 0.05, 0.06)), 8, false, Vector3(PI * 0.5, 0.0, 0.0))
	_label(parent, "JET A-1", Vector3(42.0, 2.0, 40.35), 0.7, PI, 0.0, Color.WHITE)
	_box(parent, Vector3(63.0, 2.4, 50.0), Vector3(10.0, 4.8, 7.0), _mat(Color(0.35, 0.38, 0.44)), true)
	_box(parent, Vector3(57.9, 1.8, 50.0), Vector3(0.2, 3.4, 5.4), _mat(Color(0.9, 0.15, 0.1), 0.8))
	_box(parent, Vector3(63.0, 4.9, 50.0), Vector3(10.4, 0.2, 7.4), _mat(Color(0.9, 0.15, 0.1)))
	_label(parent, "FIRE & RESCUE", Vector3(57.7, 4.0, 50.0), 0.9, -PI * 0.5, 0.0, Color.WHITE)
	# Floodlights.
	var masts: Array[Vector3] = [Vector3(-4.0, 0.0, 39.0), Vector3(56.0, 0.0, 39.0), Vector3(-4.0, 0.0, 73.0), Vector3(56.0, 0.0, 73.0)]
	for i in masts.size():
		_floodlight(parent, masts[i], i == 0 or i == 3)


## Approach lights: a row of strobes on poles leading to the runway threshold.
static func _approach_lights(parent: Node3D) -> void:
	for k in 4:
		var z := RUNWAY_Z0 + 3.0 + 5.0 * float(k)
		var h := DECK_H - 1.2 - 0.25 * float(k)
		_cyl(parent, Vector3(RUNWAY_CX, h * 0.5, z), 0.12, h, _mat(STEEL, 0.0, 0.5), 6)
		_box(parent, Vector3(RUNWAY_CX, h + 0.1, z), Vector3(5.0, 0.15, 0.3), _mat(Color(0.9, 0.9, 0.95), 1.4))
		_box(parent, Vector3(RUNWAY_CX, h + 0.3, z), Vector3(0.5, 0.35, 0.5), _mat(Color(1.0, 1.0, 1.0), 3.0))
	_label(parent, "RWY 09", Vector3(RUNWAY_CX - 12.0, 0.5, RUNWAY_Z0 + 4.0), 1.2, PI * 0.5)


## A garden west of the lighthouse: lawn, paths, fountain, trees, benches, lamps, play corner.
## `c` plus an offset with its ground-plane part squeezed to 60% (the garden is a compact version of its design).
static func _gv(c: Vector3, x: float, y: float, z: float) -> Vector3:
	return c + Vector3(x * 0.6, y, z * 0.6)


static func _garden(parent: Node3D) -> void:
	var c := Vector3(-24.0, 0.0, -26.0)  # between the depot road (x -42) and the lighthouse
	var lawn := _mat(Color(0.15, 0.33, 0.2))
	var path := _mat(Color(0.55, 0.56, 0.6), 0.0, 0.3)
	_box(parent, _gv(c, 0.0, 0.02, 0.0), Vector3(24.0, 0.04, 18.0), lawn)
	_box(parent, _gv(c, 0.0, 0.05, 0.0), Vector3(24.0, 0.03, 2.0), path)
	_box(parent, _gv(c, 0.0, 0.05, 0.0), Vector3(2.0, 0.03, 18.0), path)
	_cyl(parent, _gv(c, 0.0, 0.07, 0.0), 4.2, 0.04, path, 20)
	# Fountain.
	_cyl(parent, _gv(c, 0.0, 0.3, 0.0), 3.4, 0.6, _mat(Color(0.6, 0.62, 0.68), 0.0, 0.3), 16)
	_cyl(parent, _gv(c, 0.0, 0.5, 0.0), 3.0, 0.5, _mat(Color(0.2, 0.7, 0.95), 1.3), 16)
	_cyl(parent, _gv(c, 0.0, 1.5, 0.0), 0.3, 2.4, _mat(Color(0.75, 0.9, 1.0), 1.0), 8)
	_cyl(parent, _gv(c, 0.0, 2.7, 0.0), 1.1, 0.25, _mat(Color(0.6, 0.62, 0.68), 0.0, 0.3), 12)
	var fl := OmniLight3D.new()
	fl.position = _gv(c, 0.0, 2.0, 0.0)
	fl.omni_range = 11.0
	fl.light_energy = 0.8
	fl.light_color = Color(0.5, 0.85, 1.0)
	parent.add_child(fl)
	# Hedges around the lawn, with gaps for the paths.
	var hedge := _mat(Color(0.1, 0.28, 0.16))
	for side in [-1.0, 1.0]:
		for part in [-1.0, 1.0]:
			_box(parent, _gv(c, float(side) * 20.0, 0.5, float(part) * 8.0), Vector3(0.8, 1.0, 7.0), hedge)
			_box(parent, _gv(c, float(part) * 10.0, 0.5, float(side) * 15.0), Vector3(9.0, 1.0, 0.8), hedge)
	# Benches facing the fountain, lamps along the paths.
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI * 0.25
		var bp := _gv(c, cos(a) * 7.5, 0.0, sin(a) * 7.5)
		_bench(parent, bp, -a - PI * 0.5)
	for lp in [Vector3(-12.0, 0.0, 2.0), Vector3(12.0, 0.0, 2.0), Vector3(-12.0, 0.0, -2.0), Vector3(12.0, 0.0, -2.0), Vector3(2.0, 0.0, 10.0), Vector3(-2.0, 0.0, -10.0)]:
		_lamp_post(parent, _gv(c, lp.x, lp.y, lp.z))
	# Trees (fixed spots so the garden looks the same every visit) and flower beds.
	var tree_spots := [Vector2(-17, -12), Vector2(-16, 10), Vector2(-9, -12), Vector2(-8, 12), Vector2(8, -12), Vector2(9, 12),
		Vector2(16, -11), Vector2(17, 11), Vector2(-14, -4), Vector2(14, 5), Vector2(-5, -8), Vector2(6, 8)]
	for i in tree_spots.size():
		var t: Vector2 = tree_spots[i]
		_tree(parent, _gv(c, t.x, 0.0, t.y), 0.85 + 0.12 * float(i % 4), i)
	var flowers := [Color(0.95, 0.35, 0.4), Color(1.0, 0.8, 0.25), Color(0.75, 0.45, 0.95), Color(1.0, 0.6, 0.2)]
	for i in 4:
		var bed := _gv(c, -7.0 + 14.0 * float(i % 2), 0.0, -6.0 + 12.0 * floorf(i / 2.0))
		_box(parent, bed + Vector3(0.0, 0.15, 0.0), Vector3(3.6, 0.3, 2.2), _mat(Color(0.3, 0.2, 0.12)))
		for k in 6:
			_box(parent, bed + Vector3(-1.4 + 0.56 * float(k), 0.42, -0.5 + 0.9 * float(k % 2)), Vector3(0.32, 0.3, 0.32), _mat(flowers[(i + k) % 4], 0.6))
	# Memorial obelisk at the north-west corner and a picnic table.
	var ob := _gv(c, -16.0, 0.0, -11.0)
	_box(parent, ob + Vector3(0.0, 0.3, 0.0), Vector3(2.4, 0.6, 2.4), _mat(Color(0.35, 0.37, 0.42), 0.0, 0.4), true)
	_box(parent, ob + Vector3(0.0, 2.4, 0.0), Vector3(0.9, 3.6, 0.9), _mat(Color(0.5, 0.52, 0.58), 0.0, 0.4), true)
	_box(parent, ob + Vector3(0.0, 4.4, 0.0), Vector3(0.5, 0.5, 0.5), _mat(CYAN, 2.2))
	_label(parent, "THEY HELD THE LIGHT", ob + Vector3(0.0, 1.0, 0.5), 0.5, 0.0, 0.0, Color(0.9, 0.95, 1.0))
	var pt := _gv(c, 14.0, 0.0, -8.0)
	_box(parent, pt + Vector3(0.0, 0.85, 0.0), Vector3(2.6, 0.12, 1.2), _mat(Color(0.5, 0.34, 0.2)))
	for z in [-0.9, 0.9]:
		_box(parent, pt + Vector3(0.0, 0.45, float(z)), Vector3(2.6, 0.08, 0.35), _mat(Color(0.5, 0.34, 0.2)))
		_box(parent, pt + Vector3(0.0, 0.4, float(z)), Vector3(0.12, 0.8, 0.12), _mat(STEEL, 0.0, 0.4))
	# Play corner: swing frame and a slide.
	var pl := _gv(c, -15.0, 0.0, 9.0)
	var red := _mat(Color(0.85, 0.25, 0.2))
	for x in [-1.6, 1.6]:
		_box(parent, pl + Vector3(float(x), 1.2, 0.0), Vector3(0.12, 2.4, 0.12), red, false, Vector3(0.0, 0.0, 0.2 * signf(float(x))))
	_box(parent, pl + Vector3(0.0, 2.35, 0.0), Vector3(3.6, 0.12, 0.12), red)
	for x in [-0.6, 0.6]:
		_box(parent, pl + Vector3(float(x), 1.2, 0.0), Vector3(0.04, 2.2, 0.04), _mat(STEEL))
		_box(parent, pl + Vector3(float(x), 0.45, 0.0), Vector3(0.5, 0.06, 0.25), _mat(Color(0.2, 0.2, 0.25)))
	_box(parent, pl + Vector3(3.2, 1.0, 0.0), Vector3(1.2, 0.1, 1.0), _mat(Color(0.2, 0.5, 0.9)))
	_box(parent, pl + Vector3(4.6, 0.55, 0.0), Vector3(2.6, 0.08, 0.9), _mat(Color(0.95, 0.75, 0.2)), false, Vector3(0.0, 0.0, 0.5))
	_label(parent, "GARDEN", _gv(c, 0.0, 3.4, 14.0), 1.8, PI)


## Power and comms behind the lighthouse: generator hall, tanks, solar rows, a wind turbine,
## a radar dish and a blinking mast.
static func _power_yard(parent: Node3D) -> void:
	_off = Vector3(0.0, 0.0, -17.0)  # the transport road runs along z -42 to -46 (local), keep north of it
	var steel := _mat(Color(0.3, 0.34, 0.4), 0.0, 0.6)
	var dark := _mat(Color(0.1, 0.12, 0.16), 0.0, 0.5)
	var yellow := _mat(Color(0.95, 0.75, 0.1))
	_box(parent, Vector3(-4.0, 0.03, -45.0), Vector3(44.0, 0.06, 20.0), _mat(Color(0.2, 0.22, 0.26), 0.0, 0.3))
	# Generator hall.
	_box(parent, Vector3(-10.0, 2.6, -42.0), Vector3(10.0, 5.2, 6.0), steel, true)
	_box(parent, Vector3(-10.0, 5.3, -42.0), Vector3(10.4, 0.2, 6.4), dark)
	for k in 5:
		_box(parent, Vector3(-13.5 + 1.75 * float(k), 3.0, -38.95), Vector3(1.0, 2.2, 0.08), _mat(Color(1.0, 0.7, 0.2), 1.0))
	for k in 3:
		_cyl(parent, Vector3(-13.0 + 3.0 * float(k), 7.0, -42.0), 0.45, 3.4, dark, 8)
		_cyl(parent, Vector3(-13.0 + 3.0 * float(k), 8.8, -42.0), 0.5, 0.15, _mat(Color(1.0, 0.45, 0.15), 1.5), 8)
	_label(parent, "POWER", Vector3(-10.0, 4.4, -38.9), 1.3, 0.0, 0.0, Color(1.0, 0.85, 0.5))
	# Fuel tanks with hazard bands.
	for k in 2:
		var tp := Vector3(-22.0, 0.0, -48.0 + 6.0 * float(k))
		_cyl(parent, tp + Vector3(0.0, 2.5, 0.0), 2.4, 5.0, _mat(Color(0.75, 0.78, 0.82), 0.0, 0.7), 12, true)
		_cyl(parent, tp + Vector3(0.0, 1.0, 0.0), 2.45, 0.5, yellow, 12)
		_cyl(parent, tp + Vector3(0.0, 5.1, 0.0), 1.6, 0.25, dark, 12)
	# Solar rows: tilted panels on posts.
	for row in 3:
		for k in 5:
			var pp := Vector3(6.0 + 5.0 * float(k), 0.0, -51.0 + 5.0 * float(row))
			_box(parent, pp + Vector3(0.0, 1.0, 0.0), Vector3(4.0, 0.1, 2.6), _mat(Color(0.05, 0.12, 0.3), 0.0, 0.6), false, Vector3(-0.5, 0.0, 0.0))
			_box(parent, pp + Vector3(0.0, 1.04, 0.0), Vector3(3.8, 0.04, 0.06), _mat(CYAN, 0.7), false, Vector3(-0.5, 0.0, 0.0))
			_box(parent, pp + Vector3(0.0, 0.5, 0.3), Vector3(0.15, 1.0, 0.15), steel)
	# Wind turbine (the blades are set at a fixed angle) and radar dish.
	var wt := Vector3(-2.0, 0.0, -58.0)
	WindProp.make(parent, wt + _off, "turbine")
	var rd := Vector3(14.0, 0.0, -58.0)
	_cyl(parent, rd + Vector3(0.0, 5.0, 0.0), 0.35, 10.0, steel, 8, true)
	_cyl(parent, rd + Vector3(0.0, 10.6, 0.0), 2.6, 0.25, _mat(Color(0.85, 0.88, 0.92), 0.0, 0.4), 16, false, Vector3(0.9, 0.0, 0.0))
	_cyl(parent, rd + Vector3(0.0, 11.6, -0.9), 0.08, 1.8, steel, 6)
	# Comms mast with red beacons.
	var mast := Vector3(26.0, 0.0, -58.0)
	_cyl(parent, mast + Vector3(0.0, 15.0, 0.0), 0.25, 30.0, steel, 6, true)
	for h in [8.0, 16.0, 24.0, 30.2]:
		_box(parent, mast + Vector3(0.0, float(h), 0.0), Vector3(0.6, 0.6, 0.6), _mat(Color(1.0, 0.15, 0.1), 2.8))
	for h in [10.0, 20.0]:
		_box(parent, mast + Vector3(0.0, float(h), 0.0), Vector3(3.0, 0.1, 0.1), steel)
	_label(parent, "POWER AND COMMS", Vector3(-4.0, 0.1, -36.5), 1.4, 0.0, -PI * 0.5, Color(1.0, 0.85, 0.5))
	_off = Vector3.ZERO


## A container yard with a gantry crane, pallets and a forklift.
static func _cargo_yard(parent: Node3D) -> void:
	_off = Vector3(0.0, 0.0, -17.0)
	var cols := [Color(0.75, 0.25, 0.2), Color(0.2, 0.4, 0.7), Color(0.85, 0.65, 0.15), Color(0.25, 0.5, 0.35), Color(0.6, 0.6, 0.65), Color(0.45, 0.25, 0.5)]
	_box(parent, Vector3(46.0, 0.03, -43.0), Vector3(34.0, 0.06, 20.0), _mat(Color(0.22, 0.22, 0.25), 0.0, 0.3))
	var n := 0
	for row in 3:
		for k in 4:
			if (row + k) % 5 == 4:
				continue
			var p := Vector3(34.0 + 7.0 * float(k), 0.0, -50.0 + 5.5 * float(row))
			var col: Color = cols[(n * 5 + row) % cols.size()]
			_box(parent, p + Vector3(0.0, 1.3, 0.0), Vector3(6.0, 2.6, 2.4), _mat(col, 0.0, 0.4), true)
			_box(parent, p + Vector3(0.0, 1.3, 1.22), Vector3(5.6, 2.4, 0.06), _mat(col.darkened(0.25), 0.0, 0.4))
			if n % 2 == 0:
				_box(parent, p + Vector3(0.0, 3.9, 0.0), Vector3(6.0, 2.6, 2.4), _mat(cols[(n * 3 + 1) % cols.size()], 0.0, 0.4))
			n += 1
	# Gantry crane over the first row.
	for x in [31.0, 59.0]:
		_box(parent, Vector3(float(x), 4.5, -53.5), Vector3(0.6, 9.0, 0.6), _mat(Color(0.9, 0.7, 0.1)), true)
		_box(parent, Vector3(float(x), 4.5, -36.5), Vector3(0.6, 9.0, 0.6), _mat(Color(0.9, 0.7, 0.1)), true)
	_box(parent, Vector3(45.0, 9.2, -53.5), Vector3(28.6, 0.7, 0.7), _mat(Color(0.9, 0.7, 0.1)))
	_box(parent, Vector3(45.0, 9.2, -36.5), Vector3(28.6, 0.7, 0.7), _mat(Color(0.9, 0.7, 0.1)))
	_box(parent, Vector3(40.0, 9.2, -45.0), Vector3(0.7, 0.7, 17.0), _mat(Color(0.9, 0.7, 0.1)))
	_box(parent, Vector3(40.0, 7.6, -45.0), Vector3(1.4, 0.5, 1.4), _mat(STEEL, 0.0, 0.4))
	# Pallets and a forklift.
	for k in 5:
		_box(parent, Vector3(31.0 + 1.5 * float(k % 3), 0.15 + 0.55 * floorf(k / 3.0), -34.0), Vector3(1.2, 0.3, 1.2), _mat(Color(0.55, 0.4, 0.25)))
		_box(parent, Vector3(31.0 + 1.5 * float(k % 3), 0.7 + 0.55 * floorf(k / 3.0), -34.0), Vector3(1.0, 0.8, 1.0), _mat(Color(0.6, 0.55, 0.4)))
	var f := Vector3(46.0, 0.0, -33.0)
	_box(parent, f + Vector3(0.0, 0.6, 0.0), Vector3(1.6, 0.8, 1.0), _mat(Color(0.95, 0.65, 0.1)), true)
	_box(parent, f + Vector3(-0.2, 1.4, 0.0), Vector3(0.9, 0.8, 0.9), _mat(Color(0.95, 0.65, 0.1)))
	_box(parent, f + Vector3(0.95, 1.1, 0.0), Vector3(0.1, 2.0, 0.8), _mat(STEEL, 0.0, 0.5))
	for fz in [-0.2, 0.2]:
		_box(parent, f + Vector3(1.5, 0.15, float(fz)), Vector3(1.0, 0.08, 0.12), _mat(STEEL, 0.0, 0.5))
	_label(parent, "CARGO YARD", Vector3(46.0, 0.1, -33.0), 1.4, 0.0, -PI * 0.5, Color(1.0, 0.85, 0.5))
	_off = Vector3.ZERO


## A signpost outside the lighthouse door, readable as you walk out.
static func _signposts(parent: Node3D) -> void:
	var base := Vector3(7.0, 0.0, 13.0)
	_cyl(parent, base + Vector3(0.0, 4.1, 0.0), 0.15, 8.2, _mat(STEEL, 0.0, 0.5), 6)
	var texts := ["< HANGAR/RUNWAY", "< TOWER", "HELIPORT  v", "GARDEN  >", "MOTOR POOL  <", "^ BUS STATION", "^ BARRACKS"]
	for i in texts.size():
		var y := 7.8 - 0.9 * float(i)
		_box(parent, base + Vector3(0.0, y, -0.15), Vector3(5.4, 0.7, 0.12), _mat(Color(0.06, 0.1, 0.16), 0.0, 0.5))
		_box(parent, base + Vector3(0.0, y - 0.38, -0.15), Vector3(5.4, 0.05, 0.14), _mat(CYAN, 1.2))
		_label(parent, texts[i], base + Vector3(0.0, y, -0.23), 0.45, PI)
	_lamp_post(parent, Vector3(-4.0, 0.0, 12.0))
	_lamp_post(parent, Vector3(4.0, 0.0, 12.0))


# --- Ground crew ---

## Stage 86: how often each kind of person walks off to somewhere else and back.
const ERRAND_CHANCE := {"Walker": 0.6, "Settler": 0.35, "Child": 0.3, "Gardener": 0.1, "Mechanic": 0.12, "Fuel tech": 0.12, "Dockhand": 0.12}


static func _crew(parent: Node3D, who: String, role: String, pos: Vector3, ring: float, arc: float, acts: Array, size: float, color: Color, variant: int, look: Dictionary) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.scale = Vector3.ONE / WS.S
	parent.add_child(holder)
	var npc := NpcScript.new()
	holder.add_child(npc)
	npc.setup("%s (%s)" % [who, role], 0.0, ring, color, variant, look)
	npc.configure("gr_" + role.to_lower().replace(" ", "_"), size, arc, acts, true)
	npc.errand_chance = float(ERRAND_CHANCE.get(role, 0.0))


## Rescued survivors settle in the garden. Their look is taken from their name, so it never changes.
static func _settlers(parent: Node3D) -> void:
	var hairs := [Color(0.08, 0.08, 0.08), Color(0.25, 0.12, 0.06), Color(0.4, 0.28, 0.1), Color(0.14, 0.1, 0.08)]
	var styles := ["short", "long", "bun", "beard"]
	var tints := [Color(0.5, 0.3, 0.55), Color(0.2, 0.5, 0.45), Color(0.8, 0.55, 0.2), Color(0.3, 0.45, 0.7), Color(0.7, 0.3, 0.35)]
	for i in GameManager.rescued.size():
		var who: String = GameManager.rescued[i]
		var h := absi(who.hash())
		var style: String = styles[h % styles.size()]
		var look := {"female": style == "long" or style == "bun", "hair": hairs[floori(h / 7.0) % hairs.size()], "style": style}
		var ring := 3.0 + float(i % 6) * 1.6
		var arc := 0.8 + float(i % 3) * 0.5
		_crew(parent, who, "Settler", Vector3(-24.0, 0.0, -26.0), ring, arc, ["look", "think"], 1.0, tints[h % tints.size()], h % 8, look)


## A memorial wall for every colony that has ever fallen, at the north edge of the garden.
static func _memorial(parent: Node3D) -> void:
	var c := Vector3(-24.0, 0.0, -26.0)
	var stone := _mat(Color(0.12, 0.13, 0.16), 0.0, 0.3)
	_box(parent, _gv(c, 0.0, 1.6, -10.0), Vector3(9.0, 3.2, 0.6), stone)
	_box(parent, _gv(c, 0.0, 0.15, -9.2), Vector3(9.4, 0.3, 1.4), _mat(Color(0.3, 0.31, 0.35), 0.0, 0.3))
	var lines := PackedStringArray(["IN MEMORY"])
	for id in GameManager.memorials:
		var tag := "retaken" if id not in GameManager.fallen_colonies else "lost"
		lines.append("%s  (%s)" % [ColonyData.colony_name(id), tag])
	if GameManager.memorials.is_empty():
		lines.append("No colony has fallen.")
	_label(parent, "\n".join(lines), _gv(c, 0.0, 1.7, -9.2), clampf(2.6 / float(lines.size()), 0.2, 0.45), 0.0, 0.0, Color(0.95, 0.9, 0.8))
	for k in 5:
		_box(parent, _gv(c, -3.6 + 1.8 * float(k), 0.5, -8.4), Vector3(0.25, 0.4, 0.25), _mat(Color(1.0, 0.8, 0.35), 1.6))


static func _crew_all(parent: Node3D) -> void:
	var fem := {"female": true, "hair": Color(0.1, 0.08, 0.08), "style": "long"}
	var fem2 := {"female": true, "hair": Color(0.25, 0.12, 0.06), "style": "bun"}
	var man := {"female": false, "hair": Color(0.08, 0.08, 0.08), "style": "short"}
	var man2 := {"female": false, "hair": Color(0.14, 0.1, 0.08), "style": "beard"}
	var orange := Color(0.9, 0.5, 0.15)
	_crew(parent, "Kwesi", "Mechanic", Vector3(14.0, 0.0, 20.0), 0.0, 0.0, ["work"], 1.0, orange, 2, man)
	_crew(parent, "Sofia", "Mechanic", Vector3(32.0, 0.0, 20.0), 0.0, 0.0, ["work"], 1.0, orange, 4, fem2)
	_crew(parent, "Dmitri", "Fuel tech", Vector3(45.0, 0.0, 43.5), 0.0, 0.0, ["work", "look"], 1.0, Color(0.85, 0.85, 0.2), 6, man2)
	_crew(parent, "Akua", "Marshal", Vector3(28.0, 0.0, 56.0), 0.0, 0.0, ["look", "think"], 1.0, Color(0.95, 0.75, 0.1), 1, fem)
	_crew(parent, "Sgt Mensah", "Guard", Vector3(2.0, 0.0, 12.0), 0.0, 0.0, ["look", "think"], 1.0, Color(0.25, 0.35, 0.5), 5, man)
	_crew(parent, "Mei", "Walker", Vector3(-24.0, 0.0, -26.0), 4.5, 1.4, ["look", "think"], 1.0, Color(0.5, 0.3, 0.55), 3, fem)
	_crew(parent, "Mateo", "Walker", Vector3(-24.0, 0.0, -26.0), 7.0, 1.0, ["look", "think"], 1.0, Color(0.2, 0.5, 0.45), 7, man2)
	_crew(parent, "Ingrid", "Gardener", Vector3(-30.0, 0.0, -22.0), 0.0, 0.0, ["work"], 1.0, Color(0.3, 0.55, 0.3), 4, fem2)
	_crew(parent, "Yaa", "Child", Vector3(-33.0, 0.0, -20.5), 1.5, 0.8, ["look", "think"], 0.6, Color(0.9, 0.4, 0.5), 1, fem)
	_crew(parent, "Tariq", "Electrician", Vector3(-6.0, 0.0, -54.0), 0.0, 0.0, ["work"], 1.0, Color(0.9, 0.8, 0.2), 6, man)
	_crew(parent, "Selasi", "Dockhand", Vector3(38.0, 0.0, -49.0), 0.0, 0.0, ["work", "look"], 1.0, Color(0.7, 0.3, 0.2), 2, man2)


## The control tower is built in real metres (a node scales the grounds scale back out), so desks
## and people are normal size. You walk in through the west door, ride the lift to the control
## room at the top, and the controllers there are at work.
const TOWER_POS := Vector3(66.0, 0.0, 20.0)
const TOWER_H := 46.5  ## height of the control room floor, in metres
const TOWER_HALF := 5.25
const CAB_HALF := 9.25
const TOWER_LIFT_LOBBY := Vector3(3.2, 0.0, 0.0)
const TOWER_LIFT_CAB := Vector3(6.6, 0.0, 6.6)

## The people in the tower: {"node", "name", "role"}.
static var tower_people: Array = []


static func _glass(color: Color, alpha: float) -> StandardMaterial3D:
	var m := _mat(color, 0.25)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	return m


static func _tower_person(parent: Node3D, person_name: String, role: String, pos: Vector3, look: Dictionary, color: Color, variant: int, seated: bool, yaw: float = 0.0) -> void:
	var npc := NpcScript.new()
	parent.add_child(npc)
	npc.setup(person_name, 0.0, 0.0, color, variant, look)
	npc.configure("tw_" + role, 1.0, 0.0, ["work"], false)
	npc.position = pos
	if seated:
		npc.sit(yaw)
	tower_people.append({"node": npc, "name": person_name, "role": role})


static func _tower_desk(parent: Node3D, pos: Vector3, yaw: float, person_name: String, role: String, look: Dictionary, variant: int) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = yaw
	parent.add_child(h)
	var dark := _mat(Color(0.1, 0.13, 0.18), 0.0, 0.4)
	_box(h, Vector3(0, 0.45, 0), Vector3(4.0, 0.9, 1.2), dark, true)
	_box(h, Vector3(0, 0.94, 0), Vector3(4.1, 0.08, 1.3), _mat(Color(0.2, 0.26, 0.34), 0.0, 0.4))
	for k in 2:
		var x := -1.0 + 2.0 * float(k)
		_box(h, Vector3(x, 1.4, -0.3), Vector3(1.2, 0.7, 0.06), _mat(Color(0.03, 0.04, 0.06)))
		_box(h, Vector3(x, 1.4, -0.26), Vector3(1.08, 0.58, 0.02), _mat(Color(0.3, 0.9, 1.0) if k == 0 else Color(0.5, 1.0, 0.55), 1.4))
	_box(h, Vector3(0, 1.0, 0.25), Vector3(1.4, 0.04, 0.45), _mat(Color(0.05, 0.05, 0.07)))
	_box(h, Vector3(0, 0.5, 1.0), Vector3(0.55, 0.08, 0.55), _mat(Color(0.12, 0.14, 0.18)))
	_box(h, Vector3(0, 0.85, 1.3), Vector3(0.55, 0.6, 0.08), _mat(Color(0.12, 0.14, 0.18)))
	_tower_person(h, person_name, role, Vector3(0, 0, 1.0), look, Color(0.2, 0.5, 0.58), variant, true, 0.0)


static func _control_tower(parent: Node3D, pos: Vector3) -> void:
	tower_people = []
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)
	var t := Node3D.new()
	t.scale = Vector3.ONE / WS.S
	holder.add_child(t)
	var steel := _mat(STEEL, 0.0, 0.5)
	var cyan := _mat(CYAN, 1.4)
	var hh := TOWER_HALF
	var wall := 0.5
	var top := TOWER_H
	var wh := top - 0.5
	var inner := hh - wall
	var door := 1.6
	# Shaft walls, with a doorway in the west face.
	_box(t, Vector3(0, wh * 0.5, -(hh - wall * 0.5)), Vector3(hh * 2.0, wh, wall), steel, true)
	_box(t, Vector3(0, wh * 0.5, hh - wall * 0.5), Vector3(hh * 2.0, wh, wall), steel, true)
	_box(t, Vector3(hh - wall * 0.5, wh * 0.5, 0), Vector3(wall, wh, inner * 2.0), steel, true)
	var seg := inner - door
	for sz in [-1.0, 1.0]:
		_box(t, Vector3(-(hh - wall * 0.5), wh * 0.5, sz * (door + seg * 0.5)), Vector3(wall, wh, seg), steel, true)
	_box(t, Vector3(-(hh - wall * 0.5), 3.6 + (wh - 3.6) * 0.5, 0), Vector3(wall, wh - 3.6, door * 2.0), steel, false)
	for sz in [-1.0, 1.0]:
		_box(t, Vector3(-hh - 0.03, 1.8, sz * (door + 0.08)), Vector3(0.1, 3.6, 0.15), cyan)
	_box(t, Vector3(-hh - 0.03, 3.65, 0), Vector3(0.1, 0.15, door * 2.0 + 0.3), cyan)
	_label(t, "FLIGHT CONTROL", Vector3(-hh - 0.15, 4.7, 0), 1.1, -PI * 0.5)
	# Light bands up the outside, all four faces.
	for level in [10.0, 18.0, 26.0, 34.0, 41.0]:
		_box(t, Vector3(0, level, -hh - 0.03), Vector3(hh * 1.4, 0.5, 0.06), cyan)
		_box(t, Vector3(0, level, hh + 0.03), Vector3(hh * 1.4, 0.5, 0.06), cyan)
		_box(t, Vector3(hh + 0.03, level, 0), Vector3(0.06, 0.5, hh * 1.4), cyan)
		_box(t, Vector3(-hh - 0.03, level, 0), Vector3(0.06, 0.5, hh * 1.4), cyan)
	# Lobby: ceiling, floor, light, lift pad, reception, benches, a notice.
	_box(t, Vector3(0, 6.0, 0), Vector3(inner * 2.0, 0.3, inner * 2.0), _mat(Color(0.07, 0.1, 0.15)))
	_box(t, Vector3(0, 0.03, 0), Vector3(inner * 2.0, 0.04, inner * 2.0), _mat(Color(0.1, 0.13, 0.18), 0.0, 0.3))
	var lobby_light := OmniLight3D.new()
	lobby_light.position = Vector3(0, 4.8, 0)
	lobby_light.omni_range = 14.0
	lobby_light.light_energy = 1.5
	lobby_light.light_color = Color(0.8, 0.95, 1.0)
	t.add_child(lobby_light)
	_cyl(t, TOWER_LIFT_LOBBY + Vector3(0, 0.05, 0), 1.3, 0.1, _mat(CYAN, 1.6), 20)
	_label(t, "LIFT TO THE\nCONTROL ROOM", Vector3(inner - 0.05, 3.2, 0), 0.4, -PI * 0.5)
	_box(t, Vector3(0.5, 0.5, -3.5), Vector3(3.2, 1.0, 0.9), _mat(Color(0.2, 0.26, 0.34), 0.0, 0.4), true)
	_box(t, Vector3(0.5, 1.4, -3.75), Vector3(0.9, 0.5, 0.05), _mat(Color(0.3, 0.9, 1.0), 1.3))
	_box(t, Vector3(0.5, 0.5, -4.35), Vector3(0.5, 0.08, 0.5), _mat(Color(0.12, 0.14, 0.18)))
	_tower_person(t, "Efia", "desk", Vector3(0.5, 0.0, -4.2), {"female": true, "hair": Color(0.1, 0.1, 0.12), "style": "bun"}, Color(0.25, 0.45, 0.55), 3, true, PI)
	for bz in [-1.5, 1.5]:
		_box(t, Vector3(-3.6, 0.25, bz), Vector3(0.7, 0.5, 2.0), _mat(Color(0.3, 0.45, 0.55)), true)
	_label(t, "FLIGHT CONTROL\nTake-offs and landings\nare logged here", Vector3(0, 2.8, inner - 0.05), 0.4, PI)

	# The control room: a floor slab, glass on all four sides, a roof, mast and beacon.
	var gh := 4.4
	var cab := CAB_HALF
	_box(t, Vector3(0, top - 0.25, 0), Vector3(cab * 2.0, 0.5, cab * 2.0), steel, true)
	_box(t, Vector3(0, top - 0.85, 0), Vector3(cab * 2.0 + 0.8, 0.5, cab * 2.0 + 0.8), steel)
	var glass := _glass(Color(0.35, 0.75, 0.9), 0.22)
	var gy := top + gh * 0.5
	_box(t, Vector3(0, gy, -cab + 0.1), Vector3(cab * 2.0, gh, 0.2), glass, true)
	_box(t, Vector3(0, gy, cab - 0.1), Vector3(cab * 2.0, gh, 0.2), glass, true)
	_box(t, Vector3(-cab + 0.1, gy, 0), Vector3(0.2, gh, cab * 2.0), glass, true)
	_box(t, Vector3(cab - 0.1, gy, 0), Vector3(0.2, gh, cab * 2.0), glass, true)
	for i in 5:
		var m := -cab + (cab * 2.0 / 4.0) * float(i)
		_box(t, Vector3(m, gy, -cab + 0.1), Vector3(0.3, gh, 0.3), steel)
		_box(t, Vector3(m, gy, cab - 0.1), Vector3(0.3, gh, 0.3), steel)
		_box(t, Vector3(-cab + 0.1, gy, m), Vector3(0.3, gh, 0.3), steel)
		_box(t, Vector3(cab - 0.1, gy, m), Vector3(0.3, gh, 0.3), steel)
	_box(t, Vector3(0, top + gh + 0.25, 0), Vector3(cab * 2.0 + 1.2, 0.5, cab * 2.0 + 1.2), steel)
	_box(t, Vector3(0, top + gh + 0.55, 0), Vector3(cab * 2.0 + 1.3, 0.1, cab * 2.0 + 1.3), _mat(CYAN, 0.9))
	_box(t, Vector3(0, top + gh - 0.04, 0), Vector3(12.0, 0.06, 12.0), _mat(Color(0.95, 0.97, 1.0), 0.9))
	_box(t, Vector3(0, top + gh + 5.0, 0), Vector3(0.25, 9.0, 0.25), _mat(Color(0.7, 0.75, 0.8)))
	_box(t, Vector3(0, top + gh + 7.0, 0), Vector3(3.0, 0.15, 0.15), _mat(Color(0.7, 0.75, 0.8)))
	_box(t, Vector3(0, top + gh + 9.7, 0), Vector3(0.6, 0.6, 0.6), _mat(Color(1.0, 0.2, 0.2), 3.0))
	for lp in [Vector3(0, 3.7, 0), Vector3(-5.5, 3.5, -5.5), Vector3(5.5, 3.5, 5.5)]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(lp.x, top + lp.y, lp.z)
		lamp.omni_range = 20.0
		lamp.light_energy = 1.0
		lamp.light_color = Color(0.85, 0.95, 1.0)
		t.add_child(lamp)
	_label(t, "FLIGHT CONTROL", Vector3(0, top + 3.7, -cab + 0.3), 0.9)
	# Lift pad down (corner), with a sign.
	_cyl(t, TOWER_LIFT_CAB + Vector3(0, top + 0.05, 0), 1.3, 0.1, _mat(CYAN, 1.6), 20)
	_label(t, "LIFT DOWN", Vector3(TOWER_LIFT_CAB.x, top + 2.6, TOWER_LIFT_CAB.z), 0.45, -PI * 0.75)
	# Radar table in the middle, with the chief walking round it.
	_cyl(t, Vector3(0, top + 0.5, 0), 1.4, 1.0, _mat(Color(0.1, 0.12, 0.16), 0.0, 0.5), 20, true)
	_cyl(t, Vector3(0, top + 1.03, 0), 1.25, 0.05, _mat(CYAN, 1.4), 24)
	_cyl(t, Vector3(0, top + 1.05, 0), 1.1, 0.06, _mat(Color(0.03, 0.08, 0.1)), 24)
	_cyl(t, Vector3(0, top + 1.07, 0), 0.95, 0.06, _mat(CYAN, 0.9), 24)
	_cyl(t, Vector3(0, top + 1.09, 0), 0.8, 0.06, _mat(Color(0.03, 0.08, 0.1)), 24)
	for blip in [Vector3(0.4, 0, 0.3), Vector3(-0.5, 0, 0.1), Vector3(0.1, 0, -0.55), Vector3(-0.2, 0, 0.6)]:
		_box(t, Vector3(blip.x, top + 1.16, blip.z), Vector3(0.1, 0.08, 0.1), _mat(AMBER, 2.0))
	var chief_home := Node3D.new()
	chief_home.position = Vector3(0, top, 0)
	t.add_child(chief_home)
	var chief := NpcScript.new()
	chief_home.add_child(chief)
	chief.setup("Chief Nana", 1.2, 2.0, Color(0.25, 0.4, 0.55), 5, {"female": true, "hair": Color(0.1, 0.1, 0.1), "style": "short"})
	chief.configure("tw_chief", 1.0, 1.0, ["look", "think", "work"], false)
	tower_people.append({"node": chief, "name": "Chief Nana", "role": "chief"})
	# Five controllers at desks along the glass, each looking out.
	var look_f := {"female": true, "hair": Color(0.08, 0.06, 0.06), "style": "long"}
	var look_m := {"female": false, "hair": Color(0.1, 0.1, 0.1), "style": "short"}
	var look_b := {"female": false, "hair": Color(0.15, 0.12, 0.1), "style": "beard"}
	_tower_desk(t, Vector3(-2.4, top, -8.0), 0.0, "Yuki", "ground", look_f, 1)
	_tower_desk(t, Vector3(2.4, top, -8.0), 0.0, "Kojo", "radar", look_m, 2)
	_tower_desk(t, Vector3(8.0, top, 0.0), -PI * 0.5, "Priya", "weather", {"female": true, "hair": Color(0.3, 0.15, 0.08), "style": "bun"}, 4)
	_tower_desk(t, Vector3(-3.0, top, 8.0), PI, "Lars", "lights", look_b, 6)
	_tower_desk(t, Vector3(-8.0, top, 0.0), PI * 0.5, "Abena", "comms", {"female": true, "hair": Color(0.1, 0.1, 0.12), "style": "pigtails"}, 7)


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
	_label(parent, "FREIGHT DEPOT", Vector3(cx, 0.1, cz - 14.5), 4.0, 0.0, -PI * 0.5)

	# Parking bays for the trade trucks, with a hazard-yellow outline each.
	var bay_mat := _mat(Color(0.95, 0.75, 0.1), 0.6)
	for bay in DEPOT_BAYS:
		for side in [-1.0, 1.0]:
			_box(parent, Vector3(bay.x + side * 2.6, 0.08, bay.z), Vector3(0.25, 0.03, 16.0), bay_mat)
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
		_box(parent, Vector3(x, 3.0, MOTOR_POOL_Z + 6.8), Vector3(0.3, 6.0, 0.3), _mat(STEEL, 0.0, 0.5), true)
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
