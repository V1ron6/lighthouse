extends Node3D
## A colony you can walk around: a round platform with a plaza, market stalls, houses, streets,
## and a depot yard where the real convoys (scripts/trade_sim.gd) arrive and leave. Its people
## are the locals from data/colony_people.gd; you talk with E and trade through the Market.
##
## Set `ColonyTown.pending` to a colony id and change to colony_town.tscn.
## Physics: the platform, rail, houses, stalls, counters and board are solid; crates and barrels
## are rigid bodies that fall, stack and slide; trucks are moving solid bodies on the same
## road schedule you see from the air, so a convoy you watched leave the lighthouse arrives here.

const PlayerScene := preload("res://scenes/player/player.tscn")
const HudScript := preload("res://scenes/ui/game_hud.gd")
const DialoguePanel := preload("res://scenes/ui/dialogue_panel.gd")
const ColonyData := preload("res://data/colony_data.gd")
const ColonyPeople := preload("res://data/colony_people.gd")
const ItemData := preload("res://data/item_data.gd")
const TradeSim := preload("res://scripts/trade_sim.gd")
const TruckScript := preload("res://scenes/vehicles/convoy_truck.gd")
const LocalScript := preload("res://scenes/colonies/colony_local.gd")
const MarketScript := preload("res://scenes/ui/market.gd")

const BASE_SCENE := "res://scenes/base/base_defence.tscn"
const TOWN_SCENE := "res://scenes/colonies/colony_town.tscn"
const RADIUS := 130.0
const RAIL_RADIUS := 126.0
const PLAZA_RADIUS := 14.0
const STALL_RADIUS := 11.0
const YARD_RADIUS := 96.0
const DAY_LENGTH := 240.0
const TALK_RANGE := 3.2
const PAD_RANGE := 7.0
const TRUCK_SHOW := 300.0
const GOODS := ["ammo", "fuel", "supplies"]
const GOOD_COLORS := {"ammo": Color(0.85, 0.35, 0.25), "fuel": Color(0.95, 0.75, 0.2), "supplies": Color(0.3, 0.75, 0.45)}
const KIND_TINT := {"tanker": Color(0.8, 0.35, 0.2), "transport": Color(0.25, 0.5, 0.75), "hauler": Color(0.35, 0.65, 0.35)}
const ACTS := {
	"trader": ["work", "look", "wave"], "mayor": ["think", "look", "wave"], "engineer": ["work", "look"],
	"guard": ["look", "think"], "dockhand": ["work", "stretch", "look"], "kid": ["jump", "spin", "wave"],
	"elder": ["think", "look"], "citizen": ["wave", "look", "stretch", "think"],
}

## The colony to visit. Set before changing to the scene.
static var pending := ""

var _id := ""
var _name := ""
var _centre := Vector3.ZERO
var _prof: Dictionary = {}
var _detail := 1.0
var _rng := RandomNumberGenerator.new()
var _mats: Dictionary = {}

var _hud = null
var _player = null
var _ui_layer: CanvasLayer
var _overlay: Control = null
var _after := ""

var _convoy_idx: Array = []
var _yard_angles: Array = []
var _street_angles: Array = []
var _road_angles: Array = []
var _pad_angle := 0.0
var _pad_pos := Vector3.ZERO
var _yard_cleared: Array = []

var _trucks: Array = []
var _locals: Array = []
var _crates: Array = []
var _board_label: Label3D
var _talk_target = null
var _near_pad := false
var _talk_t := 0.0
var _board_t := 0.0
var _truck_t := 0.0


func _ready() -> void:
	_id = pending
	if _id == "" or not ColonyData.ids().has(_id) or _id in GameManager.fallen_colonies:
		GameManager.grounds_visit = true
		get_tree().change_scene_to_file.call_deferred(BASE_SCENE)
		return
	_name = ColonyData.colony_name(_id)
	_centre = TradeSim.place_pos(_id)
	_prof = ColonyPeople.profile(_id)
	_detail = Quality.detail()
	_rng.seed = hash(_id) ^ 0x51ED
	_find_roads()
	_build_environment()
	_build_ground()
	_build_rail()
	_build_streets()
	_build_plaza()
	_build_stalls()
	_build_yards()
	_build_houses()
	_build_pad()
	_build_board()
	_build_trucks()
	_spawn_locals()
	_spawn_player()
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 20
	add_child(_ui_layer)
	_hud.show_banner("You arrive. Walk the streets. Press E to talk or trade.", 4.0)
	Music.set_floor(0.1)


# --- Materials and boxes ---

func _mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), glow]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


func _visual(parent: Node, pos: Vector3, size: Vector3, color: Color, glow: float = 0.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = _mat(color, glow)
	mesh.mesh = box
	mesh.position = pos
	parent.add_child(mesh)
	return mesh


func _solid(parent: Node, pos: Vector3, size: Vector3, color: Color, glow: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	box_mesh.material = _mat(color, glow)
	mesh.mesh = box_mesh
	body.add_child(mesh)
	parent.add_child(body)
	return body


func _dir(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))


func _yaw_facing(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


# --- Roads: where the convoys of this colony come in ---

func _find_roads() -> void:
	for i in TradeSim.CONVOYS.size():
		var c: Dictionary = TradeSim.CONVOYS[i]
		if str(c["a"]) != _id and str(c["b"]) != _id:
			continue
		_convoy_idx.append(i)
		var pts: Array = TradeSim.route(i)
		var stop: Vector3 = pts[pts.size() - 1]
		if str(c["a"]) == _id:
			stop = pts[0]
		var ang := atan2(stop.z - _centre.z, stop.x - _centre.x)
		var known := false
		for a in _yard_angles:
			if absf(wrapf(float(a) - ang, -PI, PI)) < deg_to_rad(14.0):
				known = true
		if not known:
			_yard_angles.append(ang)
	if _yard_angles.is_empty():
		_yard_angles.append(PI * 0.25)
	_road_angles = _yard_angles.duplicate()
	_street_angles = _yard_angles.duplicate()
	var cand := 0.0
	while _street_angles.size() < 4 and cand < TAU:
		var best := PI
		for a in _street_angles:
			best = minf(best, absf(wrapf(float(a) - cand, -PI, PI)))
		if best > deg_to_rad(40.0):
			_street_angles.append(cand)
		cand += deg_to_rad(15.0)
	# The pad sits in the middle of the widest gap between streets.
	var sorted: Array = []
	for a in _street_angles:
		sorted.append(fposmod(float(a), TAU))
	sorted.sort()
	var best_gap := -1.0
	_pad_angle = 0.0
	for k in sorted.size():
		var a0: float = sorted[k]
		var a1: float = sorted[(k + 1) % sorted.size()]
		var gap := fposmod(a1 - a0, TAU)
		if sorted.size() == 1:
			gap = TAU
		if gap > best_gap:
			best_gap = gap
			_pad_angle = a0 + gap * 0.5
	_pad_pos = _dir(_pad_angle) * 72.0


## True if a footprint of radius `margin` at `pos` stays off the streets, yards and pad.
func _is_clear(pos: Vector3, margin: float) -> bool:
	for a in _street_angles:
		var s := _dir(float(a))
		var along := pos.x * s.x + pos.z * s.z
		var dist := pos.length()
		if along > 0.0:
			dist = absf(pos.x * s.z - pos.z * s.x)
		if dist < 2.8 + margin:
			return false
	for a in _yard_angles:
		if (_dir(float(a)) * YARD_RADIUS).distance_to(pos) < 26.0 + margin * 0.3:
			return false
	if _pad_pos.distance_to(pos) < 12.0 + margin:
		return false
	return pos.length() > PLAZA_RADIUS + 14.0


# --- World ---

func _build_environment() -> void:
	var world := WorldEnv.new()
	add_child(world)
	world.setup(GameManager.day_time, 1.0 / DAY_LENGTH)
	world.fog_scale = 0.25


func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.position = Vector3(0.0, -0.5, 0.0)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS
	cyl.height = 1.0
	shape.shape = cyl
	ground.add_child(shape)
	var mesh := MeshInstance3D.new()
	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.top_radius = RADIUS
	cyl_mesh.bottom_radius = RADIUS
	cyl_mesh.height = 1.0
	cyl_mesh.radial_segments = 48
	cyl_mesh.rings = 1
	var tint: Color = _prof["tint"]
	cyl_mesh.material = _mat(Color(0.36, 0.4, 0.34).lerp(tint, 0.25))
	mesh.mesh = cyl_mesh
	ground.add_child(mesh)
	add_child(ground)
	# The land far below, so the platform floats like the colonies seen from the air.
	var far := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(9000.0, 9000.0)
	plane.material = _mat(Color(0.2, 0.34, 0.2))
	far.mesh = plane
	far.position = Vector3(0.0, -6.0, 0.0)
	add_child(far)


func _build_rail() -> void:
	var count := 64
	var step := TAU / float(count)
	var seg_len := TAU * RAIL_RADIUS / float(count)
	var wall := StaticBody3D.new()
	add_child(wall)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	unit.material = _mat(Color(0.55, 0.6, 0.65))
	multi.mesh = unit
	var transforms: Array[Transform3D] = []
	for k in count:
		var a := step * float(k)
		var pos := _dir(a) * RAIL_RADIUS
		var rot := Basis(Vector3.UP, -(a + PI * 0.5))
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(seg_len + 0.2, 3.0, 0.8)
		shape.shape = box
		shape.transform = Transform3D(rot, pos + Vector3(0.0, 1.5, 0.0))
		wall.add_child(shape)
		var gap := false
		for ra in _road_angles:
			if absf(wrapf(float(ra) - a, -PI, PI)) < step * 0.9:
				gap = true
		if gap:
			continue
		transforms.append(Transform3D(rot.scaled(Vector3(seg_len, 0.12, 0.2)), pos + Vector3(0.0, 1.05, 0.0)))
		transforms.append(Transform3D(rot.scaled(Vector3(seg_len, 0.12, 0.2)), pos + Vector3(0.0, 0.55, 0.0)))
		transforms.append(Transform3D(Basis().scaled(Vector3(0.22, 1.2, 0.22)), pos + Vector3(0.0, 0.6, 0.0)))
	multi.instance_count = transforms.size()
	for k in transforms.size():
		multi.set_instance_transform(k, transforms[k])
	var rail := MultiMeshInstance3D.new()
	rail.multimesh = multi
	add_child(rail)
	# Amber posts mark where a convoy road leaves the platform.
	for ra in _road_angles:
		for side in [-1.0, 1.0]:
			var perp := Vector3(-sin(float(ra)), 0.0, cos(float(ra)))
			_visual(self, _dir(float(ra)) * (RAIL_RADIUS - 0.5) + perp * (5.2 * float(side)) + Vector3(0.0, 1.2, 0.0), Vector3(0.4, 2.4, 0.4), Color(1.0, 0.75, 0.25), 1.6)


func _strip(angle: float, r0: float, r1: float, width: float, color: Color, y: float) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(r1 - r0, 0.06, width)
	box.material = _mat(color)
	mesh.mesh = box
	mesh.position = _dir(angle) * ((r0 + r1) * 0.5) + Vector3(0.0, y, 0.0)
	mesh.rotation.y = -angle
	add_child(mesh)


func _build_streets() -> void:
	for a in _street_angles:
		_strip(float(a), PLAZA_RADIUS - 2.0, YARD_RADIUS - 4.0, 5.0, Color(0.24, 0.26, 0.29), 0.04)
	for a in _yard_angles:
		_strip(float(a), YARD_RADIUS - 8.0, RADIUS + 3.0, 7.0, Color(0.2, 0.21, 0.24), 0.05)
		_strip(float(a), YARD_RADIUS - 8.0, RADIUS + 3.0, 0.3, Color(0.9, 0.75, 0.25), 0.07)


func _build_plaza() -> void:
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = PLAZA_RADIUS
	cyl.bottom_radius = PLAZA_RADIUS
	cyl.height = 0.1
	cyl.radial_segments = 32
	cyl.rings = 1
	cyl.material = _mat(Color(0.5, 0.52, 0.55))
	disc.mesh = cyl
	disc.position = Vector3(0.0, 0.05, 0.0)
	add_child(disc)
	# The tower in the middle: a solid pillar topped with a beacon.
	var tint: Color = _prof["tint"]
	_solid(self, Vector3(0.0, 6.0, 0.0), Vector3(3.0, 12.0, 3.0), Color(0.6, 0.64, 0.7).lerp(tint, 0.2))
	_visual(self, Vector3(0.0, 12.6, 0.0), Vector3(1.4, 1.2, 1.4), Color(1.0, 0.9, 0.55), 2.2)
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 13.5, 0.0)
	light.omni_range = 40.0
	light.light_energy = 1.2
	light.light_color = Color(1.0, 0.9, 0.65)
	add_child(light)
	for k in 4:
		var a := deg_to_rad(45.0 + 90.0 * float(k))
		var bench := _solid(self, _dir(a) * 6.2 + Vector3(0.0, 0.3, 0.0), Vector3(2.6, 0.6, 0.7), Color(0.45, 0.32, 0.2))
		bench.rotation.y = -(a + PI * 0.5)


func _build_stalls() -> void:
	for k in 6:
		var a := deg_to_rad(30.0 + 60.0 * float(k))
		var out := _dir(a)
		var good: String = GOODS[k % 3]
		var col: Color = GOOD_COLORS[good]
		var root := Node3D.new()
		root.position = out * STALL_RADIUS
		root.rotation.y = _yaw_facing(out)
		add_child(root)
		_solid(root, Vector3(0.0, 0.5, 0.0), Vector3(3.2, 1.0, 1.0), Color(0.5, 0.4, 0.3))
		_visual(root, Vector3(0.0, 2.7, 0.3), Vector3(3.8, 0.14, 2.8), col.darkened(0.1))
		for sx in [-1.7, 1.7]:
			for sz in [-0.9, 1.4]:
				_visual(root, Vector3(float(sx), 1.35, float(sz)), Vector3(0.12, 2.7, 0.12), Color(0.3, 0.3, 0.32))
		for c in 3:
			_visual(root, Vector3(-0.9 + 0.9 * float(c), 1.25, 0.0), Vector3(0.6, 0.5, 0.6), col)
		var sign_label := Label3D.new()
		sign_label.text = ItemData.item_name(good).to_upper()
		sign_label.font_size = 40
		sign_label.pixel_size = 0.008
		sign_label.outline_size = 8
		sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign_label.position = Vector3(0.0, 3.3, 0.0)
		add_child(sign_label)
		sign_label.global_position = root.global_position + Vector3(0.0, 3.3, 0.0)


func _build_yards() -> void:
	var mats := [Color(0.62, 0.45, 0.25), Color(0.4, 0.5, 0.62), Color(0.35, 0.55, 0.38)]
	for a in _yard_angles:
		var ang: float = a
		var centre := _dir(ang) * YARD_RADIUS
		var perp := Vector3(-sin(ang), 0.0, cos(ang))
		var pad := _visual(self, centre + Vector3(0.0, 0.05, 0.0), Vector3(20.0, 0.08, 16.0), Color(0.3, 0.31, 0.33))
		pad.rotation.y = -ang
		for sx in [-9.5, 9.5]:
			for sz in [-7.5, 7.5]:
				var p := centre + _dir(ang) * float(sx) + perp * float(sz)
				_visual(self, p + Vector3(0.0, 0.9, 0.0), Vector3(0.3, 1.8, 0.3), Color(1.0, 0.75, 0.25), 1.6)
		var shed := _solid(self, centre + perp * 15.0 + Vector3(0.0, 2.6, 0.0), Vector3(11.0, 5.2, 8.0), Color(0.55, 0.57, 0.6))
		shed.rotation.y = -ang
		_visual(self, centre + perp * 15.0 + Vector3(0.0, 5.4, 0.0), Vector3(11.6, 0.4, 8.6), Color(0.3, 0.32, 0.36))
		_visual(self, centre + perp * 15.0 - perp * 4.05 + Vector3(0.0, 1.6, 0.0), Vector3(5.0, 3.2, 0.1), Color(0.15, 0.17, 0.2)).rotation.y = -ang
		# Goods waiting to be loaded: crates in a pyramid and barrels in a row.
		var stack := centre - perp * 8.2 - _dir(ang) * 3.0
		var n := 0
		for level in 3:
			for slot in 3 - level:
				var offset := (float(slot) - float(2 - level) * 0.5) * 0.9
				_crate(stack + perp * offset + Vector3(0.0, 0.42 + 0.84 * float(level), 0.0), mats[n % 3])
				n += 1
		if _detail >= 0.75:
			for b in 4:
				_barrel(centre - perp * 8.6 + _dir(ang) * (2.0 + 1.0 * float(b)) + Vector3(0.0, 0.52, 0.0))
	# A few spare crates beside the stalls.
	for k in 3:
		var a := deg_to_rad(60.0 * float(k) + 5.0)
		_crate(_dir(a) * (STALL_RADIUS + 3.4) + Vector3(0.0, 0.42, 0.0), Color(0.6, 0.45, 0.3))


func _crate(pos: Vector3, color: Color) -> void:
	var body := RigidBody3D.new()
	body.position = pos
	body.mass = 8.0
	var phys := PhysicsMaterial.new()
	phys.friction = 0.9
	phys.bounce = 0.05
	body.physics_material_override = phys
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 0.8, 0.8)
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.8, 0.8, 0.8)
	box_mesh.material = _mat(color)
	mesh.mesh = box_mesh
	body.add_child(mesh)
	add_child(body)
	_crates.append(body)


func _barrel(pos: Vector3) -> void:
	var body := RigidBody3D.new()
	body.position = pos
	body.mass = 14.0
	var phys := PhysicsMaterial.new()
	phys.friction = 0.7
	phys.bounce = 0.1
	body.physics_material_override = phys
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.4
	cyl.height = 1.0
	shape.shape = cyl
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.top_radius = 0.4
	cyl_mesh.bottom_radius = 0.4
	cyl_mesh.height = 1.0
	cyl_mesh.radial_segments = 10
	cyl_mesh.rings = 1
	cyl_mesh.material = _mat(Color(0.3, 0.45, 0.6))
	mesh.mesh = cyl_mesh
	body.add_child(mesh)
	add_child(body)
	_crates.append(body)


func _build_houses() -> void:
	var count := 10 + int(8.0 * _detail)
	var placed: Array = []
	var tint: Color = _prof["tint"]
	var tries := 0
	while placed.size() < count and tries < 500:
		tries += 1
		var ang := _rng.randf() * TAU
		var r := _rng.randf_range(32.0, 110.0)
		var pos := _dir(ang) * r
		if not _is_clear(pos, 10.0):
			continue
		var too_close := false
		for p in placed:
			if (p as Vector3).distance_to(pos) < 16.0:
				too_close = true
				break
		if too_close:
			continue
		placed.append(pos)
		var w := _rng.randf_range(6.0, 9.0)
		var d := _rng.randf_range(6.0, 9.0)
		var h := _rng.randf_range(3.2, 5.5)
		var wall_col := tint.lightened(_rng.randf_range(0.0, 0.25)).darkened(_rng.randf_range(0.0, 0.2))
		var root := Node3D.new()
		root.position = pos
		root.rotation.y = _yaw_facing(-pos.normalized())
		add_child(root)
		_solid(root, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), wall_col)
		_visual(root, Vector3(0.0, h + 0.15, 0.0), Vector3(w + 0.5, 0.3, d + 0.5), wall_col.darkened(0.4))
		_visual(root, Vector3(-w * 0.22, 1.7, -d * 0.5 - 0.03), Vector3(w * 0.3, 0.8, 0.06), Color(1.0, 0.85, 0.5), 0.9)
		_visual(root, Vector3(w * 0.22, 1.2, -d * 0.5 - 0.03), Vector3(1.0, 2.2, 0.08), Color(0.18, 0.15, 0.13))


func _build_pad() -> void:
	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 4.6
	cyl.bottom_radius = 4.6
	cyl.height = 0.08
	cyl.radial_segments = 24
	cyl.rings = 1
	cyl.material = _mat(Color(0.3, 0.88, 1.0), 1.2)
	ring.mesh = cyl
	ring.position = _pad_pos + Vector3(0.0, 0.05, 0.0)
	add_child(ring)
	var disc := MeshInstance3D.new()
	var cyl2 := CylinderMesh.new()
	cyl2.top_radius = 4.0
	cyl2.bottom_radius = 4.0
	cyl2.height = 0.1
	cyl2.radial_segments = 24
	cyl2.rings = 1
	cyl2.material = _mat(Color(0.18, 0.2, 0.24))
	disc.mesh = cyl2
	disc.position = _pad_pos + Vector3(0.0, 0.07, 0.0)
	add_child(disc)
	_visual(self, _pad_pos + Vector3(5.2, 1.6, 0.0), Vector3(0.3, 3.2, 0.3), Color(0.3, 0.88, 1.0), 1.8)


func _build_board() -> void:
	var a := _pad_angle
	var out := _dir(a)
	var root := Node3D.new()
	root.position = out * 24.0
	root.rotation.y = atan2(out.x, out.z)
	add_child(root)
	_solid(root, Vector3(0.0, 2.7, 0.0), Vector3(5.4, 3.0, 0.25), Color(0.12, 0.14, 0.18))
	_visual(root, Vector3(-2.2, 0.9, 0.0), Vector3(0.2, 1.8, 0.2), Color(0.4, 0.42, 0.46))
	_visual(root, Vector3(2.2, 0.9, 0.0), Vector3(0.2, 1.8, 0.2), Color(0.4, 0.42, 0.46))
	_board_label = Label3D.new()
	_board_label.font_size = 44
	_board_label.pixel_size = 0.0065
	_board_label.outline_size = 6
	_board_label.modulate = Color(0.7, 1.0, 0.85)
	_board_label.position = Vector3(0.0, 2.7, 0.16)
	root.add_child(_board_label)
	_refresh_board()


func _refresh_board() -> void:
	var t := TradeSim.clock()
	var lines := PackedStringArray(["MARKET PRICES"])
	for good in GOODS:
		var m := TradeSim.price_mod(_id, str(good), t)
		lines.append("%s: %+d%%" % [ItemData.item_name(str(good)), roundi((m - 1.0) * 100.0)])
	var soon := -1.0
	for i in _convoy_idx:
		var s := TradeSim.state(int(i), t, GameManager.fallen_colonies)
		if bool(s["suspended"]) or str(s["to"]) != _name or str(s["status"]) != "EN ROUTE":
			continue
		var eta := float(s["eta"])
		if soon < 0.0 or eta < soon:
			soon = eta
	if soon >= 0.0:
		lines.append("Next delivery in %d s" % int(soon))
	else:
		lines.append("No delivery on the road")
	_board_label.text = "\n".join(lines)


# --- Convoy trucks ---

func _build_trucks() -> void:
	for i in _convoy_idx:
		var c: Dictionary = TradeSim.CONVOYS[int(i)]
		var body := AnimatableBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.8, 2.8, 7.5)
		shape.shape = box
		shape.position = Vector3(0.0, 1.4, 0.0)
		body.add_child(shape)
		var truck = TruckScript.new()
		truck.setup(str(c["kind"]), str(c["name"]), KIND_TINT[str(c["kind"])])
		body.add_child(truck)
		add_child(body)
		_trucks.append({"index": int(i), "body": body})
	_update_trucks()


func _update_trucks() -> void:
	var t := TradeSim.clock()
	for entry in _trucks:
		var s := TradeSim.state(int(entry["index"]), t, GameManager.fallen_colonies)
		var local: Vector3 = (s["pos"] as Vector3) - _centre
		var body: AnimatableBody3D = entry["body"]
		body.position = Vector3(local.x, TradeSim.ROAD_Y, local.z)
		body.rotation.y = float(s["yaw"])
		body.visible = local.length() < TRUCK_SHOW


# --- People ---

func _spawn_locals() -> void:
	var list := ColonyPeople.locals_for(_id, _detail)
	for entry in list:
		var info: Dictionary = entry
		var kind := str(info["kind"])
		var npc = LocalScript.new()
		npc.setup(str(info["name"]), 0.0, 1.0, info["color"], int(info["variant"]), info["look"])
		npc.configure(str(info["id"]), float(info["size"]), 0.0, ACTS.get(kind, ["look"]), false)
		add_child(npc)
		var where := str(info["where"])
		var slot := int(info["slot"])
		var start := Vector3.ZERO
		var route: Array = []
		match where:
			"stall":
				var a := deg_to_rad(30.0 + 60.0 * float(slot))
				start = _dir(a) * (STALL_RADIUS - 1.3)
				npc.position = start
				npc.rotation.y = _yaw_facing(_dir(a))
			"plaza":
				var a := deg_to_rad(20.0 + 140.0 * float(slot))
				start = _dir(a) * (4.0 + 1.5 * float(slot))
				route = [_dir(a) * 4.5, _dir(a + 1.2) * 8.0, _dir(a - 1.2) * 8.0]
			"street":
				var sa: float = _street_angles[slot % _street_angles.size()]
				var side := Vector3(-sin(sa), 0.0, cos(sa)) * 3.2
				start = _dir(sa) * 30.0 + side
				route = [_dir(sa) * 20.0 + side, _dir(sa) * 45.0 - side, _dir(sa) * 70.0 + side, _dir(sa) * 40.0 + side]
			"depot":
				var ya: float = _yard_angles[slot % _yard_angles.size()]
				var yc := _dir(ya) * YARD_RADIUS
				var yp := Vector3(-sin(ya), 0.0, cos(ya))
				start = yc + yp * (5.0 if slot == 0 else -5.0) + _dir(ya) * 4.0
				route = [yc + yp * 6.0 - _dir(ya) * 5.0, yc - yp * 6.0 + _dir(ya) * 5.0, yc - yp * 9.0 - _dir(ya) * 3.0]
			_:
				var a := deg_to_rad(40.0 * float(slot) + 10.0)
				start = _dir(a) * 18.0
				route = [_dir(a) * 18.0, _dir(a + 0.9) * 26.0, _dir(a + 1.8) * 16.0, _dir(a - 0.9) * 34.0]
		if where != "stall":
			npc.position = start
			npc.rotation.y = _rng.randf() * TAU
		npc.position.y = 0.0
		npc.set_route(route)
		_add_body(npc)
		_locals.append(npc)


## A capsule so people can't be walked through.
func _add_body(npc: Node3D) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.85, 0.0)
	body.add_child(shape)
	npc.add_child(body)


func _spawn_player() -> void:
	_hud = HudScript.new()
	add_child(_hud)
	_player = PlayerScene.instantiate()
	_player.position = _pad_pos + Vector3(0.0, 1.0, 0.0)
	_player.rotation.y = _yaw_facing(-_dir(_pad_angle))
	_player.touch = _hud.touch
	add_child(_player)
	_hud.bind_player(_player)
	_hud.back_pressed.connect(_leave)
	_holster()


## No weapons in the town: they are disabled and hidden.
func _holster() -> void:
	for w in _player.weapons:
		var node := w as Node3D
		if node == null:
			continue
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.visible = false


# --- Each frame ---

func _process(delta: float) -> void:
	if _player == null:
		return
	_truck_t -= delta
	if _truck_t <= 0.0:
		_truck_t = 0.05
		_update_trucks()
	_board_t -= delta
	if _board_t <= 0.0:
		_board_t = 2.0
		_refresh_board()
	_talk_t -= delta
	if _talk_t <= 0.0:
		_talk_t = 0.1
		_update_nearby()


func _physics_process(_delta: float) -> void:
	if _player == null or _overlay != null:
		return
	# Walking into a crate shoves it along.
	var v: Vector3 = _player.velocity
	if v.length() < 0.3:
		return
	var here: Vector3 = _player.global_position
	for crate in _crates:
		var body := crate as RigidBody3D
		if body == null:
			continue
		var offset := body.global_position - here
		offset.y = 0.0
		if offset.length() < 1.4:
			body.apply_central_force(Vector3(v.x, 0.0, v.z) * body.mass * 3.0)


func _update_nearby() -> void:
	if _overlay != null:
		return
	var here: Vector3 = _player.global_position
	var best = null
	var best_d := TALK_RANGE
	for npc in _locals:
		var d := (npc.global_position - here).length()
		if d < best_d:
			best_d = d
			best = npc
	for npc in _locals:
		npc.set_hold(npc == best, here)
	_talk_target = best
	_near_pad = _pad_pos.distance_to(Vector3(here.x, 0.0, here.z)) < PAD_RANGE
	_holster()
	if _talk_target != null:
		_hud.show_action("[E] Talk to %s" % _talk_target.display_name)
	elif _near_pad:
		_hud.show_action("[E] Return to the lighthouse")
	else:
		_hud.hide_action()


func _unhandled_input(event: InputEvent) -> void:
	if _overlay != null or _player == null:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_E:
		if _talk_target != null:
			_open_dialogue(_talk_target)
		elif _near_pad:
			_leave()


func _open_dialogue(npc) -> void:
	Sfx.play("click")
	npc.face(_player.global_position)
	var panel = DialoguePanel.create(str(npc.person_id))
	panel.action.connect(_on_dialogue_action)
	panel.closed.connect(_on_dialogue_closed)
	_overlay = panel
	_after = ""
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud.hide_action()
	_ui_layer.add_child(panel)


func _on_dialogue_action(action_name: String) -> void:
	_after = action_name


func _on_dialogue_closed() -> void:
	_overlay = null
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _after == "trade":
		_after = ""
		_open_market()


func _open_market() -> void:
	MarketScript.preselect = _id
	MarketScript.return_scene = TOWN_SCENE
	pending = _id
	GameManager.save_game()
	get_tree().change_scene_to_file("res://scenes/ui/market.tscn")


func _leave() -> void:
	get_tree().paused = false
	GameManager.grounds_visit = true
	GameManager.save_game()
	get_tree().change_scene_to_file(BASE_SCENE)
