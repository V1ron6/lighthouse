extends Node3D
## Stage 83e: the enterable Barracks. Walk in through the front door (it faces the troop bay).
##   Centre: the command room with a holographic war table (press E at the table to open the
##           dispatch board), a wall screen, a radio desk and Captain Novak, who runs the soldiers.
##   West:   the bunk room with eight bunks and lockers; the soldiers currently at the lighthouse
##           rest or stand about here.
##   East:   the armoury racks and a small mess.
## Walls are solid; the doorway and the inner doorways are 3 to 4 m wide. World metres, built
## around Layout.BARRACKS (the front wall is 2 m north of that point).

const Layout := preload("res://scripts/station_layout.gd")
const GameClock := preload("res://scripts/game_clock.gd")
const NpcScript := preload("res://scenes/interior/interior_npc.gd")

const HALF_W := 18.0
const FRONT_Z := -2.0
const BACK_Z := -16.0
const WALL_H := 5.0
const SOLDIER_NAMES := ["Pvt Haas", "Cpl Alves", "Pvt Tanaka", "Pvt Kowalski", "Cpl Bhatt", "Pvt Moreau"]
const TABLE_LOCAL := Vector3(0.0, 0.0, -10.0)

var _origin := Vector3.ZERO
var _mats: Dictionary = {}
var _colonies: Array = []
var _dots: Array = []  # {"entry", "mat", "label"}
var _screen: Label3D = null
var _tick := 0.0
var captain = null  # InteriorNpc (untyped: it has its own methods)


func setup(colonies: Array) -> void:
	_colonies = colonies
	_origin = Layout.BARRACKS
	_make_materials()
	_shell()
	_command_room()
	_bunk_room()
	_armoury_and_mess()
	_people()


## True while a point is inside the building footprint.
func inside(p: Vector3) -> bool:
	return absf(p.x - _origin.x) < HALF_W and p.z > _origin.z + BACK_Z and p.z < _origin.z + FRONT_Z + 0.5


## True when the player stands at the war table.
func near_table(p: Vector3) -> bool:
	var t := _origin + TABLE_LOCAL
	return Vector2(p.x - t.x, p.z - t.z).length() < 4.2 and absf(p.y - _origin.y) < 4.0


func _process(delta: float) -> void:
	_sync_clock -= delta
	if _sync_clock <= 0.0:
		_sync_clock = 5.0
		_sync_soldiers()
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0
	for dot in _dots:
		var entry: Dictionary = dot["entry"]
		var fallen := bool(entry["fallen"])
		var m: StandardMaterial3D = dot["mat"]
		var col := Color(1.0, 0.2, 0.15) if fallen else Color(0.3, 0.88, 1.0)
		m.albedo_color = col
		m.emission = col
		var id := str(entry["id"])
		var posted := GameManager.garrison_ready(id)
		var moving := int(GameManager.garrison_transit.get(id, 0))
		var text := str(entry["name"]).to_upper() + ("\nLOST" if fallen else "\nGARRISON %d" % posted + (" (+%d)" % moving if moving > 0 else ""))
		(dot["label"] as Label3D).text = text
	if _screen != null:
		_screen.text = "COMMAND ROOM  %s\nAt the lighthouse: %d\nPosted to colonies: %d\nIn hospital: %d   Fallen: %d\nLeader auto-dispatch: %s" % [
			GameClock.date_text(GameManager.day_count), GameManager.usable_comrades(), GameManager.garrisoned_total(), GameManager.wounded.size(), GameManager.fallen_soldiers.size(), "ON" if GameManager.auto_dispatch else "OFF"]


# --- Building helpers ---

func _make_materials() -> void:
	var table := {
		"wall": Color(0.3, 0.36, 0.22), "floor": Color(0.2, 0.21, 0.23), "dark": Color(0.08, 0.09, 0.11),
		"steel": Color(0.32, 0.36, 0.42), "wood": Color(0.42, 0.3, 0.2), "sheet": Color(0.72, 0.74, 0.7),
		"blanket": Color(0.25, 0.3, 0.42), "glass": Color(0.18, 0.4, 0.5), "roof": Color(0.12, 0.14, 0.12),
		"yellow": Color(0.95, 0.75, 0.1), "crate": Color(0.35, 0.3, 0.2), "table": Color(0.12, 0.16, 0.2),
	}
	for key in table:
		var m := StandardMaterial3D.new()
		m.albedo_color = table[key]
		m.roughness = 0.85
		_mats[key] = m
	for key in ["cyan", "amber", "red"]:
		var c: Color = {"cyan": Color(0.3, 0.88, 1.0), "amber": Color(1.0, 0.8, 0.4), "red": Color(1.0, 0.2, 0.15)}[key]
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.8
		_mats["glow_" + key] = m


func _mesh_box(size: Vector3, pos: Vector3, material: Material, solid: bool, yaw: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = _origin + pos + Vector3(0.0, size.y * 0.5, 0.0)
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1 | 128
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		mi.add_child(body)
	return mi


func _solid(key: String, pos: Vector3, size: Vector3) -> void:
	_mesh_box(size, pos, _mats[key], true)


func _deco(key: String, pos: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	_mesh_box(size, pos, _mats[key], false, yaw)


func _label(text: String, pos: Vector3, size: float, color: Color = Color(0.3, 0.88, 1.0), yaw: float = 0.0, billboard: bool = false) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = size / 64.0
	label.modulate = color
	label.outline_size = 8
	label.position = _origin + pos
	label.rotation.y = yaw
	label.double_sided = true
	if billboard:
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	return label


## Invisible solid block for furniture (local position of the floor centre).
func _collide(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 128
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = _origin + pos + Vector3(0.0, size.y * 0.5, 0.0)
	add_child(body)


func _light(pos: Vector3, color: Color, energy: float, light_range: float) -> void:
	var l := OmniLight3D.new()
	l.position = _origin + pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.shadow_enabled = false
	add_child(l)


# --- Shell ---

func _shell() -> void:
	var depth := FRONT_Z - BACK_Z
	var mid_z := (FRONT_Z + BACK_Z) * 0.5
	_deco("floor", Vector3(0.0, 0.0, mid_z), Vector3(HALF_W * 2.0, 0.12, depth))
	# Back and side walls.
	_solid("wall", Vector3(0.0, 0.0, BACK_Z), Vector3(HALF_W * 2.0 + 0.4, WALL_H, 0.4))
	for side in [-1.0, 1.0]:
		_solid("wall", Vector3(side * HALF_W, 0.0, mid_z), Vector3(0.4, WALL_H, depth))
	# Front wall with a 4 m doorway in the middle and a lintel over it.
	var seg := HALF_W - 2.0
	for side in [-1.0, 1.0]:
		_solid("wall", Vector3(side * (2.0 + seg * 0.5), 0.0, FRONT_Z), Vector3(seg, WALL_H, 0.4))
	_deco("wall", Vector3(0.0, 3.4, FRONT_Z), Vector3(4.2, WALL_H - 3.4, 0.4))
	_deco("yellow", Vector3(0.0, 3.3, FRONT_Z + 0.22), Vector3(4.4, 0.12, 0.06))
	# Front windows (glass strips on the wall face).
	for x in [-14.0, -9.0, 9.0, 14.0]:
		_deco("glass", Vector3(x, 1.8, FRONT_Z + 0.22), Vector3(2.6, 1.6, 0.06))
	# Roof slab and rim.
	_deco("roof", Vector3(0.0, WALL_H, mid_z), Vector3(HALF_W * 2.0 + 1.0, 0.4, depth + 1.0))
	_label("BARRACKS", Vector3(0.0, WALL_H + 1.6, FRONT_Z + 0.3), 2.2, Color(0.5, 1.0, 0.6))
	_label("Soldiers' command", Vector3(0.0, 3.9, FRONT_Z + 0.3), 0.7, Color(1.0, 0.8, 0.4))
	# Inner partitions at x = -6 and x = 6 with a 3.2 m doorway at mid depth.
	for x in [-6.0, 6.0]:
		var gap := 3.2
		var front_len := FRONT_Z - (mid_z + gap * 0.5)
		var back_len := (mid_z - gap * 0.5) - BACK_Z
		_solid("wall", Vector3(x, 0.0, FRONT_Z - front_len * 0.5), Vector3(0.3, WALL_H, front_len))
		_solid("wall", Vector3(x, 0.0, BACK_Z + back_len * 0.5), Vector3(0.3, WALL_H, back_len))
		_deco("wall", Vector3(x, 3.2, mid_z), Vector3(0.3, WALL_H - 3.2, gap))
	_light(Vector3(0.0, 4.2, -9.0), Color(0.7, 0.9, 1.0), 1.4, 13.0)
	_light(Vector3(-12.0, 4.2, -9.0), Color(1.0, 0.9, 0.7), 1.1, 11.0)
	_light(Vector3(12.0, 4.2, -9.0), Color(1.0, 0.9, 0.7), 1.1, 11.0)
	# Ceiling light strips.
	for x in [-12.0, 0.0, 12.0]:
		_deco("glow_amber" if x != 0.0 else "glow_cyan", Vector3(x, WALL_H - 0.15, -9.0), Vector3(0.4, 0.1, 8.0))


# --- Command room ---

func _command_room() -> void:
	var t := TABLE_LOCAL
	_solid("table", t + Vector3(0.0, 0.0, 0.0), Vector3(4.2, 1.0, 2.0))
	_deco("glow_cyan", t + Vector3(0.0, 1.0, 0.0), Vector3(3.9, 0.03, 1.7))
	# Colony markers on the table: positions scaled to fit, plus a lighthouse marker in the middle.
	var reach := 1.0
	for entry in _colonies:
		var p: Vector3 = entry["pos"]
		reach = maxf(reach, maxf(absf(p.x), absf(p.z)))
	for entry in _colonies:
		var p: Vector3 = entry["pos"]
		var dot_pos := t + Vector3(p.x / reach * 1.8, 1.04, p.z / reach * 0.75)
		var mat := StandardMaterial3D.new()
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 2.0
		var mi := _mesh_box(Vector3(0.12, 0.12, 0.12), dot_pos - Vector3(0.0, 0.06, 0.0), mat, false)
		var label := _label("", dot_pos + Vector3(0.0, 0.32, 0.0), 0.22, Color(0.9, 1.0, 1.0), 0.0, true)
		_dots.append({"entry": entry, "mat": mat, "label": label})
		mi.name = "Dot"
	_deco("glow_amber", t + Vector3(0.0, 1.03, 0.0), Vector3(0.18, 0.18, 0.18))
	_label("LIGHTHOUSE", t + Vector3(0.0, 1.5, 0.0), 0.22, Color(1.0, 0.8, 0.4), 0.0, true)
	_label("COMMAND TABLE", t + Vector3(0.0, 2.2, 1.6), 0.55, Color(0.3, 0.88, 1.0), 0.0, true)
	# Wall screen on the back wall.
	_deco("dark", Vector3(0.0, 1.6, BACK_Z + 0.25), Vector3(8.0, 2.4, 0.12))
	_screen = _label("", Vector3(0.0, 2.8, BACK_Z + 0.36), 0.6, Color(0.3, 0.88, 1.0))
	_screen.rotation.y = 0.0
	# Radio desk with a headset and a dish on the roof line.
	_solid("steel", Vector3(-4.2, 0.0, -14.4), Vector3(2.4, 0.9, 1.0))
	_deco("glow_amber", Vector3(-4.2, 0.9, -14.5), Vector3(0.6, 0.2, 0.3))
	_label("RADIO", Vector3(-4.2, 2.0, -14.4), 0.4, Color(1.0, 0.8, 0.4), 0.0, true)
	# Map pins on the side wall and a flag.
	_deco("yellow", Vector3(5.7, 2.2, -12.0), Vector3(0.06, 1.2, 1.8))
	# Door mat.
	_deco("dark", Vector3(0.0, 0.0, FRONT_Z - 1.0), Vector3(3.6, 0.14, 1.6))


# --- Bunk room (west) ---

func _bunk_room() -> void:
	for i in 4:
		for side in [0, 1]:
			var x := -16.2 if side == 0 else -8.4
			var z := -4.5 - float(i) * 2.9
			_bunk(Vector3(x, 0.0, z), 0.0)
	for i in 5:
		_deco("steel", Vector3(-17.4, 0.0, -4.0 - float(i) * 2.4), Vector3(0.7, 2.2, 0.9))
		_collide(Vector3(-17.4, 0.0, -4.0 - float(i) * 2.4), Vector3(0.7, 2.2, 0.9))
	_deco("wood", Vector3(-11.8, 0.0, -14.8), Vector3(5.0, 0.8, 1.0))
	_collide(Vector3(-11.8, 0.0, -14.8), Vector3(5.0, 0.8, 1.0))
	_label("BUNKS", Vector3(-12.0, 3.6, -15.6), 0.6, Color(0.5, 1.0, 0.6), 0.0)


func _bunk(p: Vector3, yaw: float) -> void:
	_collide(p, Vector3(1.1, 2.0, 2.2))
	for level in 2:
		var y := 0.5 + float(level) * 1.1
		_deco("sheet", p + Vector3(0.0, y, 0.0), Vector3(1.0, 0.18, 2.1), yaw)
		_deco("blanket", p + Vector3(0.0, y + 0.1, 0.35), Vector3(1.0, 0.1, 1.4), yaw)
	for dx in [-0.5, 0.5]:
		for dz in [-1.0, 1.0]:
			_deco("steel", p + Vector3(dx, 0.0, dz), Vector3(0.07, 2.0, 0.07), yaw)


# --- Armoury and mess (east) ---

func _armoury_and_mess() -> void:
	# Weapon racks along the back wall.
	for i in 4:
		var x := 8.0 + float(i) * 2.6
		_deco("dark", Vector3(x, 0.0, -15.5), Vector3(2.0, 2.2, 0.4))
		_collide(Vector3(x, 0.0, -15.5), Vector3(2.0, 2.2, 0.4))
		for k in 4:
			_deco("glow_cyan", Vector3(x - 0.7 + float(k) * 0.45, 1.5, -15.28), Vector3(0.1, 0.9, 0.06))
	_label("ARMOURY", Vector3(12.0, 3.4, -15.7), 0.7, Color(1.0, 0.8, 0.4))
	# Ammo and supply crates.
	for i in 3:
		_deco("crate", Vector3(16.3, 0.0, -4.0 - float(i) * 1.6), Vector3(1.2, 1.0, 1.2))
		_collide(Vector3(16.3, 0.0, -4.0 - float(i) * 1.6), Vector3(1.2, 1.8, 1.2))
	_deco("crate", Vector3(16.3, 1.0, -5.6), Vector3(1.0, 0.8, 1.0))
	# Mess table with benches.
	_solid("wood", Vector3(12.0, 0.0, -9.0), Vector3(3.2, 0.9, 1.2))
	for z in [-7.6, -10.4]:
		_deco("steel", Vector3(12.0, 0.0, z), Vector3(3.2, 0.45, 0.4))
		_collide(Vector3(12.0, 0.0, z), Vector3(3.2, 0.45, 0.4))
	_label("MESS", Vector3(12.0, 2.4, -9.0), 0.4, Color(0.5, 1.0, 0.6), 0.0, true)


# --- People ---

const SPOTS := [Vector3(-12.2, 0.0, -5.0), Vector3(-14.0, 0.0, -12.0), Vector3(11.0, 0.0, -6.0), Vector3(13.2, 0.0, -11.0), Vector3(8.5, 0.0, -13.0), Vector3(-3.0, 0.0, -5.0)]
var _soldiers: Array = []
var _sync_clock := 5.0


func _people() -> void:
	captain = _person("Captain Novak", "br_captain", Vector3(0.0, 0.0, -12.4), Color(0.25, 0.3, 0.2), 2)
	if captain != null:
		captain.face(_origin + Vector3(0.0, 0.0, FRONT_Z))
	_sync_soldiers()


## Keeps the soldiers standing about inside equal to the ones at the lighthouse right now.
func _sync_soldiers() -> void:
	var want := mini(GameManager.usable_comrades(), SOLDIER_NAMES.size())
	while _soldiers.size() > want:
		var gone = _soldiers.pop_back()
		if is_instance_valid(gone):
			gone.queue_free()
	while _soldiers.size() < want:
		var i := _soldiers.size()
		_soldiers.append(_person(SOLDIER_NAMES[i], "br_soldier", SPOTS[i % SPOTS.size()], Color(0.28, 0.34, 0.2), i))


func _person(person_name: String, id: String, local: Vector3, color: Color, variant: int):
	var npc := NpcScript.new()
	add_child(npc)
	npc.setup(person_name, 0.0, 0.0, color, variant, {})
	npc.configure(id, 1.0, 0.0, ["work"], true)
	npc.position = _origin + local
	return npc
