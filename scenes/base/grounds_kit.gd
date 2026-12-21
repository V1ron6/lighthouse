extends RefCounted
## Everything outside the lighthouse except the tower itself: the hangar (built from code), taxiway and runway, control tower, the starport apron with hovering spaceships,
## and the lighthouse door. Built once by base_defence.gd, for both defence and peaceful visits.
## Layout (metres, lighthouse at the origin, aircraft pads in a row along z = 9, nose to -Z):
##   hangar    x 2..54, z 16..28 (behind the pads)
##   taxiway   z -1..5 from the lighthouse to the runway
##   runway    x 75..93, z +30 to -330 (aircraft take off toward -Z)
##   freight depot  x -62..-22, z 8..42, trade trucks load and unload here

const WS := preload("res://scripts/world_scale.gd")
const NpcScript := preload("res://scenes/interior/interior_npc.gd")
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
		body.collision_layer = 1 | 128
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


## The runway deck as [Rect2 in world x/z, height], for aircraft.gd's `decks` (world = local x scale).
static func deck_for_world(world_scale: float) -> Array:
	var x0 := (RUNWAY_CX - RUNWAY_HALF_W) * world_scale
	var z_far := RUNWAY_Z1 * world_scale
	var rect := Rect2(x0, z_far, RUNWAY_HALF_W * 2.0 * world_scale, (RUNWAY_Z0 - RUNWAY_Z1) * world_scale)
	return [[rect, DECK_H * world_scale]]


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
	_tower_desk(t, Vector3(-2.4, top, -8.0), 0.0, "Ama", "ground", look_f, 1)
	_tower_desk(t, Vector3(2.4, top, -8.0), 0.0, "Kojo", "radar", look_m, 2)
	_tower_desk(t, Vector3(8.0, top, 0.0), -PI * 0.5, "Efua", "weather", {"female": true, "hair": Color(0.3, 0.15, 0.08), "style": "bun"}, 4)
	_tower_desk(t, Vector3(-3.0, top, 8.0), PI, "Yaw", "lights", look_b, 6)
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
