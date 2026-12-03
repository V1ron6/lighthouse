extends RefCounted
## Everything outside the lighthouse except the tower itself: the modelled hangar (sci-fi
## pack), taxiway and runway, control tower, the starport apron with hovering spaceships,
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

const HANGAR_X0 := 2.0
const HANGAR_X1 := 54.0
const HANGAR_Z0 := 16.0
const HANGAR_Z1 := 28.0
const HANGAR_H := 7.0


static func build(parent: Node3D, bobbers: Array) -> void:
	_hangar(parent)
	_taxiway_and_runway(parent)
	_control_tower(parent, Vector3(66.0, 0.0, 20.0))
	_starport(parent, bobbers)
	_door(parent)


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


static func _box(parent: Node, pos: Vector3, size: Vector3, material: Material, solid: bool = false) -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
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

static func _hangar(parent: Node3D) -> void:
	var width := HANGAR_X1 - HANGAR_X0
	var depth := HANGAR_Z1 - HANGAR_Z0
	var cx := (HANGAR_X0 + HANGAR_X1) * 0.5
	var cz := (HANGAR_Z0 + HANGAR_Z1) * 0.5
	var models := ModelKit.group(parent)

	# Floor: sci-fi floor tiles, 4 m each.
	var tiles_x := int(width / 4.0)
	var tiles_z := int(depth / 4.0)
	var tile_found := false
	for gx in tiles_x:
		for gz in tiles_z:
			var tile := ModelKit.place_tile(models, "scifi_modular/fbx/FloorTile_Basic.fbx",
				Vector3(HANGAR_X0 + 2.0 + gx * 4.0, 0.03, HANGAR_Z0 + 2.0 + gz * 4.0), 4.0)
			tile_found = tile != null
			if not tile_found:
				break
		if not tile_found:
			break
	if not tile_found:  # model missing: plain floor
		_box(parent, Vector3(cx, 0.02, cz), Vector3(width, 0.04, depth), _mat(Color(0.16, 0.2, 0.26), 0.0, 0.4))

	# Columns along the front and back, and props against the back wall.
	for k in 7:
		var x := HANGAR_X0 + 2.0 + k * 8.0
		var column := "Column_1" if k % 2 == 0 else "Column_2"
		ModelKit.place_height(models, "scifi_modular/fbx/%s.fbx" % column, Vector3(x, 0.0, HANGAR_Z0 + 0.6), HANGAR_H)
		ModelKit.place_height(models, "scifi_modular/fbx/Column_3.fbx", Vector3(x, 0.0, HANGAR_Z1 - 0.6), HANGAR_H)
	var back_props := [
		["Props_Shelf_Tall", 6.0, 3.6], ["Props_Crate", 10.0, 1.4], ["Props_CrateLong", 13.5, 1.4], ["Props_Computer", 18.0, 1.8],
		["Props_ContainerFull", 23.0, 2.6], ["Props_Teleporter_1", 29.0, 3.2], ["Props_Pod", 35.0, 2.8],
		["Props_Vessel_Tall", 40.0, 4.2], ["Props_Shelf", 45.0, 2.4], ["Props_Chest", 49.0, 1.2],
	]
	for p in back_props:
		ModelKit.place_height(models, "scifi_modular/fbx/%s.fbx" % p[0], Vector3(float(p[1]), 0.0, HANGAR_Z1 - 2.2), float(p[2]), PI)
	ModelKit.place_height(models, "scifi_modular/fbx/Props_Statue.fbx", Vector3(cx, 0.0, cz + 1.0), 4.2)
	ModelKit.place_height(models, "scifi_modular/fbx/Props_Laser.fbx", Vector3(cx - 8.0, 0.0, cz - 1.5), 2.4)
	ModelKit.place_height(models, "scifi_modular/fbx/Props_Laser.fbx", Vector3(cx + 8.0, 0.0, cz - 1.5), 2.4)
	ModelKit.finish(models)

	# Shell: back wall, side walls, roof (the front faces the pads and is open).
	var wall := _mat(STEEL, 0.0, 0.5)
	_box(parent, Vector3(cx, HANGAR_H * 0.5, HANGAR_Z1 + 0.2), Vector3(width + 0.8, HANGAR_H, 0.4), wall, true)
	_box(parent, Vector3(HANGAR_X0 - 0.2, HANGAR_H * 0.5, cz), Vector3(0.4, HANGAR_H, depth), wall, true)
	_box(parent, Vector3(HANGAR_X1 + 0.2, HANGAR_H * 0.5, cz), Vector3(0.4, HANGAR_H, depth), wall, true)
	_box(parent, Vector3(cx, HANGAR_H + 0.2, cz), Vector3(width + 1.0, 0.4, depth + 1.0), _mat(Color(0.08, 0.12, 0.18), 0.0, 0.4))
	# Light strips under the roof and a glowing trim above the opening.
	for k in 5:
		_box(parent, Vector3(cx, HANGAR_H - 0.05, HANGAR_Z0 + 2.0 + k * 2.2), Vector3(width - 4.0, 0.08, 0.35), _mat(Color(0.85, 0.95, 1.0), 2.0))
	_box(parent, Vector3(cx, HANGAR_H - 0.6, HANGAR_Z0 - 0.1), Vector3(width, 0.25, 0.2), _mat(CYAN, 1.6))
	for x in [cx - 16.0, cx + 16.0]:
		var light := OmniLight3D.new()
		light.position = Vector3(x, HANGAR_H - 1.5, cz)
		light.omni_range = 26.0
		light.light_energy = 1.2
		light.light_color = Color(0.85, 0.95, 1.0)
		parent.add_child(light)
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

	var ships := ModelKit.group(parent)
	var spots := [
		["Spaceship.fbx", Vector3(cx - 11.0, 0.0, cz - 4.0), 12.0],
		["Spaceship2.fbx", Vector3(cx + 2.0, 0.0, cz + 8.0), 10.0],
		["Spaceship3.fbx", Vector3(cx + 12.0, 0.0, cz - 5.0), 11.0],
		["Spaceship4.fbx", Vector3(cx - 12.0, 0.0, cz + 9.0), 8.0],
		["Spaceship5.fbx", Vector3(cx + 14.0, 0.0, cz + 11.0), 8.0],
	]
	var index := 0
	for spot in spots:
		var base_y := 4.0 + float(index % 3) * 1.2
		var ship := ModelKit.place_width(ships, "spaceships/fbx/" + spot[0], spot[1], float(spot[2]), float(index) * 1.1)
		if ship != null:
			ship.position.y = base_y
			bobbers.append([ship, base_y, float(index) * 1.7])
			# A landing ring on the apron under it.
			var ring := MeshInstance3D.new()
			var ring_mesh := CylinderMesh.new()
			ring_mesh.top_radius = float(spot[2]) * 0.45
			ring_mesh.bottom_radius = float(spot[2]) * 0.45
			ring_mesh.height = 0.02
			ring_mesh.material = _mat(CYAN.darkened(0.45), 0.9)
			ring.mesh = ring_mesh
			ring.position = Vector3(spot[1].x, 0.08, spot[1].z)
			parent.add_child(ring)
		index += 1
	ModelKit.finish_each(ships)
	var light := OmniLight3D.new()
	light.position = Vector3(cx, 8.0, cz)
	light.omni_range = 36.0
	light.light_energy = 1.0
	light.light_color = Color(0.7, 0.9, 1.0)
	parent.add_child(light)


# --- Lighthouse door ---

static func _door(parent: Node3D) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0.0, 0.0, 4.75)
	parent.add_child(holder)
	_box(holder, Vector3(0, 1.8, 0.0), Vector3(3.0, 3.6, 0.3), _mat(CYAN, 1.4))
	_box(holder, Vector3(0, 1.7, 0.2), Vector3(2.3, 3.3, 0.2), _mat(Color(0.06, 0.1, 0.16), 0.0, 0.6))
	_box(holder, Vector3(0, 1.7, 0.31), Vector3(0.06, 3.3, 0.04), _mat(CYAN, 2.0))
	var model_holder := ModelKit.group(holder)
	var door := ModelKit.place_height(model_holder, "scifi_modular/fbx/Door_Double.fbx", Vector3(0, 0.0, 0.45), 3.4, 0.0)
	if door != null:
		ModelKit.finish(model_holder)
	_label(holder, "ENTER", Vector3(0, 4.3, 0.5), 1.1)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 3.0, 2.5)
	light.omni_range = 9.0
	light.light_energy = 1.6
	light.light_color = AMBER
	holder.add_child(light)
