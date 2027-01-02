extends Node3D
## A colony you can walk around: a round platform with a plaza, market stalls, houses, streets,
## and a depot yard where the real convoys (scripts/trade_sim.gd) arrive and leave. Its people
## are the locals from data/colony_people.gd; you talk with E and trade through the Market.
##
## Set `ColonyTown.pending` to a colony id and change to colony_town.tscn.
## Physics: the platform, rail, houses, stalls, counters and board are solid; crates and barrels
## are rigid bodies that fall, stack and slide; trucks are moving solid bodies on the same
## road schedule you see from the air, so a convoy you watched leave the lighthouse arrives here.

const DetailKit := preload("res://scripts/detail_kit.gd")
const GameClock := preload("res://scripts/game_clock.gd")
const Keybinds := preload("res://scripts/keybinds.gd")

const PlayerScene := preload("res://scenes/player/player.tscn")
const HudScript := preload("res://scenes/ui/game_hud.gd")
const DialoguePanel := preload("res://scenes/ui/dialogue_panel.gd")
const ColonyData := preload("res://data/colony_data.gd")
const FlyerScript := preload("res://scenes/enemies/flyer.gd")
const ColonyPeople := preload("res://data/colony_people.gd")
const ItemData := preload("res://data/item_data.gd")
const TradeSim := preload("res://scripts/trade_sim.gd")
const TruckScript := preload("res://scenes/vehicles/convoy_truck.gd")
const LocalScript := preload("res://scenes/colonies/colony_local.gd")
const MarketScript := preload("res://scenes/ui/market.gd")

const BASE_SCENE := "res://scenes/base/base_defence.tscn"
const TOWN_SCENE := "res://scenes/colonies/colony_town.tscn"
const RADIUS := 130.0
## How much taller than first drawn the colony tower is (and 2x wider).
const TOWER_STRETCH := 4.2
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
const BIOMES := {
	"desert": {"ground": Color(0.76, 0.63, 0.4), "far": Color(0.82, 0.68, 0.44), "tint": Color(1.0, 0.9, 0.72), "far_y": -6.0},
	"shore": {"ground": Color(0.5, 0.38, 0.27), "far": Color(0.1, 0.36, 0.52), "tint": Color(0.8, 0.92, 1.0), "far_y": -2.5},
	"mountain": {"ground": Color(0.8, 0.84, 0.9), "far": Color(0.3, 0.38, 0.34), "tint": Color(0.85, 0.9, 1.0), "far_y": -90.0},
	"rocky": {"ground": Color(0.42, 0.38, 0.34), "far": Color(0.34, 0.3, 0.27), "tint": Color(0.95, 0.88, 0.82), "far_y": -6.0},
}
const KIND_TINT := {"tanker": Color(0.8, 0.35, 0.2), "transport": Color(0.25, 0.5, 0.75), "hauler": Color(0.35, 0.65, 0.35), "plane": Color(0.85, 0.85, 0.9)}
const ACTS := {
	"trader": ["work", "look", "wave"], "mayor": ["think", "look", "wave"], "engineer": ["work", "look"],
	"guard": ["look", "think"], "dockhand": ["work", "stretch", "look"], "kid": ["jump", "spin", "wave"],
	"elder": ["think", "look"], "clerk": ["work", "think"], "medic": ["work", "look"], "citizen": ["wave", "look", "stretch", "think"],
}

## The colony to visit. Set before changing to the scene.
static var pending := ""
## Exterior mode: only the visible shell of the town, placed in the base scene when you fly near
## (set `exterior` and `exterior_id` before add_child). Same layout as the real town, no people,
## physics props, lights or small details.
var exterior := false
var exterior_id := ""

var _id := ""
var _top := 3.0
## Outside view: the whole shell is drawn this much bigger (ColonyData.EXT_SCALE); 1 inside.
var _k := 1.0
var _smokers := 0
var _biome := "rocky"
var _stalls: Array = []
var _placed: Array = []
var _boats: Array = []
var _clock := 0.0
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
var _hall_root: Node3D = null
var _near_pad := false
var _talk_t := 0.0
var _board_t := 0.0
var _truck_t := 0.0
var _critters: Array = []
var _flock: Array = []


func _ready() -> void:
	_id = exterior_id if exterior else pending
	if not exterior and (_id == "" or not ColonyData.ids().has(_id) or _id in GameManager.fallen_colonies):
		GameManager.grounds_visit = true
		SceneLoader.go.call_deferred(BASE_SCENE)
		return
	_name = ColonyData.colony_name(_id)
	_centre = TradeSim.place_pos(_id)
	_prof = ColonyPeople.profile(_id)
	_biome = str(_prof.get("biome", "rocky"))
	_top = ColonyData.platform_top(_id)
	if exterior:
		_k = ColonyData.EXT_SCALE
		scale = Vector3.ONE * _k
	_detail = Quality.detail()
	_rng.seed = hash(_id) ^ 0x51ED
	_find_roads()
	if exterior:
		_build_ground()
		_build_rail()
		_build_streets()
		_build_plaza()
		_build_stalls()
		_build_yards()
		_build_hall()
		_build_houses()
		_build_pad()
		_build_scenery()
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	_build_environment()
	_build_ground()
	_build_rail()
	_build_streets()
	_build_plaza()
	_build_stalls()
	_build_yards()
	_build_hall()
	_build_houses()
	_build_pad()
	_build_scenery()
	_build_board()
	_build_trucks()
	_spawn_locals()
	_build_life()
	_spawn_player()
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 20
	add_child(_ui_layer)
	_hud.show_banner("You arrive. Walk the streets. Press %s to talk or trade." % Keybinds.label("use"), 4.0)
	Music.set_floor(0.1)
	_start_raid()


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


## Every colony is built in the lighthouse's own palette: dark navy steel, lit from within by cyan
## and amber. Plain colours keep their light and dark but become steel blue; glowing ones are left alone.
const NAVY_DARK := Color(0.06, 0.1, 0.19)
const STEEL_LIGHT := Color(0.4, 0.55, 0.74)


func _paint(color: Color, glow: float) -> Color:
	if glow > 0.0:
		return color
	return NAVY_DARK.lerp(STEEL_LIGHT, clampf(color.get_luminance() * 1.5, 0.0, 1.0))


func _visual(parent: Node, pos: Vector3, size: Vector3, color: Color, glow: float = 0.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = _mat(_paint(color, glow), glow)
	mesh.mesh = box
	mesh.position = pos
	parent.add_child(mesh)
	return mesh


func _solid(parent: Node, pos: Vector3, size: Vector3, color: Color, glow: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1 | 128  # solid on foot, in a vehicle and in the air
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	box_mesh.material = _mat(_paint(color, glow), glow)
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
		if str(c["kind"]) == "plane":
			continue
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
	var want := int(_prof.get("streets", 4))
	var cand := deg_to_rad(float(_prof.get("spin", 0.0)))
	var limit := cand + TAU
	while _street_angles.size() < want and cand < limit:
		var best := PI
		for a in _street_angles:
			best = minf(best, absf(wrapf(float(a) - cand, -PI, PI)))
		if best > deg_to_rad(216.0 / float(want)):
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
	var biome: Dictionary = BIOMES[_biome]
	world.setup(GameManager.day_time, 1.0 / DAY_LENGTH, biome["tint"])
	world.follow_game_clock = true
	world.fog_scale = 0.25


func _build_ground() -> void:
	var biome: Dictionary = BIOMES[_biome]
	var tint: Color = _prof["tint"]
	var ground := StaticBody3D.new()
	var thick := 4.0 if exterior else 1.0
	ground.position = Vector3(0.0, -thick * 0.5, 0.0)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS
	cyl.height = thick
	shape.shape = cyl
	ground.add_child(shape)
	var mesh := MeshInstance3D.new()
	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.top_radius = RADIUS
	cyl_mesh.bottom_radius = RADIUS
	cyl_mesh.height = thick
	cyl_mesh.radial_segments = 48
	cyl_mesh.rings = 1
	var ground_col: Color = biome["ground"]
	cyl_mesh.material = _mat(ground_col.lerp(tint, 0.12))
	mesh.mesh = cyl_mesh
	ground.add_child(mesh)
	add_child(ground)
	if exterior:
		return
	# The land (or sea) far below, so the platform floats like the colonies seen from the air.
	var far := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(9000.0, 9000.0)
	var far_col: Color = biome["far"]
	if _biome == "shore":
		var water := StandardMaterial3D.new()
		water.albedo_color = Color(far_col.r, far_col.g, far_col.b, 0.88)
		water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		water.roughness = 0.12
		water.metallic = 0.25
		plane.material = water
	else:
		plane.material = _mat(far_col)
	far.mesh = plane
	far.position = Vector3(0.0, float(biome["far_y"]), 0.0)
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
		if not exterior:
			wall.add_child(shape)
		else:
			shape.free()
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
	box.material = _mat(_paint(color, 0.0))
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
	var top := _build_tower()
	_visual(self, Vector3(0.0, top + 0.6, 0.0), Vector3(1.4, 1.2, 1.4), Color(1.0, 0.9, 0.55), 2.2)
	if exterior:
		return
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, top + 1.5, 0.0)
	light.omni_range = 40.0
	light.light_energy = 1.2
	light.light_color = Color(1.0, 0.9, 0.65)
	add_child(light)
	var spin := deg_to_rad(float(_prof.get("spin", 0.0)))
	for k in 4:
		var a := spin + deg_to_rad(45.0 + 90.0 * float(k))
		var bench := _solid(self, _dir(a) * 6.2 + Vector3(0.0, 0.3, 0.0), Vector3(2.6, 0.6, 0.7), Color(0.45, 0.32, 0.2))
		bench.rotation.y = -(a + PI * 0.5)


## The colony's tower, shaped by its land. Returns the height of its top.
func _build_tower() -> float:
	var tint: Color = _prof["tint"]
	# Drawn in a node stretched tall, so the town tower matches the 70 m landmark seen from afar.
	var t := Node3D.new()
	t.scale = Vector3(2.0, TOWER_STRETCH, 2.0)
	add_child(t)
	match _biome:
		"shore":
			var white := Color(0.92, 0.93, 0.95)
			var red := Color(0.8, 0.22, 0.2)
			for k in 4:
				_solid(t, Vector3(0.0, 1.8 + 3.6 * float(k), 0.0), Vector3(2.8 - 0.3 * float(k), 3.6, 2.8 - 0.3 * float(k)), white if k % 2 == 0 else red)
			return 14.4 * TOWER_STRETCH
		"desert":
			_solid(t, Vector3(0.0, 1.0, 0.0), Vector3(7.0, 2.0, 7.0), Color(0.78, 0.65, 0.42))
			_solid(t, Vector3(0.0, 3.5, 0.0), Vector3(5.2, 3.0, 5.2), Color(0.74, 0.6, 0.38))
			_solid(t, Vector3(0.0, 6.5, 0.0), Vector3(3.6, 3.0, 3.6), Color(0.7, 0.56, 0.34))
			_solid(t, Vector3(0.0, 10.0, 0.0), Vector3(2.2, 4.0, 2.2), Color(0.66, 0.52, 0.32))
			return 12.0 * TOWER_STRETCH
		"mountain":
			_solid(t, Vector3(0.0, 3.5, 0.0), Vector3(4.6, 7.0, 4.6), Color(0.55, 0.57, 0.6))
			_solid(t, Vector3(0.0, 9.0, 0.0), Vector3(3.2, 4.0, 3.2), Color(0.62, 0.64, 0.68))
			_cone(t, Vector3(0.0, 12.6, 0.0), 2.6, 3.2, Color(0.35, 0.3, 0.3))
			return 13.5 * TOWER_STRETCH
		_:
			_solid(t, Vector3(0.0, 0.75, 0.0), Vector3(4.4, 1.5, 4.4), Color(0.35, 0.32, 0.3).lerp(tint, 0.2))
			var crystal := _solid(t, Vector3(0.0, 7.0, 0.0), Vector3(2.4, 11.0, 2.4), Color(0.3, 0.85, 0.9), 0.7)
			crystal.rotation.z = 0.06
			return 12.5 * TOWER_STRETCH


func _cone(parent: Node, pos: Vector3, radius: float, height: float, color: Color, glow: float = 0.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = height
	cone.radial_segments = 8
	cone.rings = 1
	cone.material = _mat(_paint(color, glow), glow)
	mesh.mesh = cone
	mesh.position = pos
	parent.add_child(mesh)
	return mesh


func _build_stalls() -> void:
	_stalls.clear()
	var mode := str(_prof.get("stalls", "ring"))
	var spin := deg_to_rad(float(_prof.get("spin", 0.0)))
	for k in 6:
		var spot := Vector3.ZERO
		var face := Vector3.ZERO
		match mode:
			"line":
				var row := 1 if k >= 3 else 0
				var col := k - row * 3
				spot = Vector3(-8.0 + 8.0 * float(col), 0.0, 7.0 if row == 1 else -7.0).rotated(Vector3.UP, spin)
				face = Vector3(0.0, 0.0, 1.0 if row == 1 else -1.0).rotated(Vector3.UP, spin)
			"arc":
				face = _dir(spin + (float(k) - 2.5) * 0.5)
				spot = face * 12.0
			_:
				face = _dir(spin + deg_to_rad(30.0 + 60.0 * float(k)))
				spot = face * STALL_RADIUS
		_stalls.append({"pos": spot, "face": face})
		var good: String = GOODS[k % 3]
		var col_good: Color = GOOD_COLORS[good]
		var root := Node3D.new()
		root.position = spot
		root.rotation.y = _yaw_facing(face)
		add_child(root)
		_solid(root, Vector3(0.0, 0.5, 0.0), Vector3(3.2, 1.0, 1.0), Color(0.5, 0.4, 0.3))
		_visual(root, Vector3(0.0, 2.7, 0.3), Vector3(3.8, 0.14, 2.8), col_good.darkened(0.1))
		if exterior:
			continue
		for sx in [-1.7, 1.7]:
			for sz in [-0.9, 1.4]:
				_visual(root, Vector3(float(sx), 1.35, float(sz)), Vector3(0.12, 2.7, 0.12), Color(0.3, 0.3, 0.32))
		for c in 3:
			_visual(root, Vector3(-0.9 + 0.9 * float(c), 1.25, 0.0), Vector3(0.6, 0.5, 0.6), col_good)
		var sign_label := Label3D.new()
		sign_label.text = ItemData.item_name(good).to_upper()
		sign_label.font_size = 40
		sign_label.pixel_size = 0.008
		sign_label.outline_size = 8
		sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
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
			if exterior:
				break
			for sz in [-7.5, 7.5]:
				var p := centre + _dir(ang) * float(sx) + perp * float(sz)
				_visual(self, p + Vector3(0.0, 0.9, 0.0), Vector3(0.3, 1.8, 0.3), Color(1.0, 0.75, 0.25), 1.6)
		var shed := _solid(self, centre + perp * 15.0 + Vector3(0.0, 2.6, 0.0), Vector3(11.0, 5.2, 8.0), Color(0.55, 0.57, 0.6))
		shed.rotation.y = -ang
		_visual(self, centre + perp * 15.0 + Vector3(0.0, 5.4, 0.0), Vector3(11.6, 0.4, 8.6), Color(0.3, 0.32, 0.36))
		if exterior:
			continue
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
	if exterior:
		return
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
	body.add_to_group("phys_props")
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
	body.add_to_group("phys_props")
	add_child(body)
	_crates.append(body)


# --- Town hall and clinic (Stage 91): the one house you can walk into ---

## A single-room hall with a door facing the plaza. The west half is the clinic (cots and a
## medicine cabinet), the east half is the clerk's office (desk, notice board, map).
func _build_hall() -> void:
	var tint: Color = _prof["tint"]
	var spot := Vector3.ZERO
	var found := false
	for k in 24:
		var p := _dir(deg_to_rad(15.0 * float(k) + _rng.randf() * 6.0)) * 36.0
		if _is_clear(p, 14.0):
			spot = p
			found = true
			break
	if not found:
		return
	_placed.append(spot)
	var w := 12.0
	var d := 9.0
	var h := 3.6
	var wall := tint.lightened(0.25)
	var root := Node3D.new()
	root.position = spot
	root.rotation.y = _yaw_facing(-spot.normalized())
	add_child(root)
	_hall_root = root
	# The door is in the -Z wall, toward the plaza.
	var door := 2.6
	var seg := (w - door) * 0.5
	_solid(root, Vector3(0.0, h * 0.5, d * 0.5), Vector3(w, h, 0.3), wall)
	_solid(root, Vector3(-w * 0.5, h * 0.5, 0.0), Vector3(0.3, h, d), wall)
	_solid(root, Vector3(w * 0.5, h * 0.5, 0.0), Vector3(0.3, h, d), wall)
	_solid(root, Vector3(-(door * 0.5 + seg * 0.5), h * 0.5, -d * 0.5), Vector3(seg, h, 0.3), wall)
	_solid(root, Vector3(door * 0.5 + seg * 0.5, h * 0.5, -d * 0.5), Vector3(seg, h, 0.3), wall)
	_visual(root, Vector3(0.0, h - 0.5, -d * 0.5), Vector3(door, 1.0, 0.3), wall)
	_visual(root, Vector3(0.0, 0.02, 0.0), Vector3(w, 0.04, d), Color(0.55, 0.5, 0.45))
	_visual(root, Vector3(0.0, h + 0.15, 0.0), Vector3(w + 0.8, 0.3, d + 0.8), wall.darkened(0.45))
	_visual(root, Vector3(0.0, h + 0.7, 0.0), Vector3(1.6, 0.9, 1.6), Color(0.3, 0.9, 0.85), 1.4)
	var sign_label := Label3D.new()
	sign_label.text = "TOWN HALL  +  CLINIC"
	sign_label.font_size = 64
	sign_label.pixel_size = 0.012
	sign_label.position = Vector3(0.0, h + 0.55, -d * 0.5 - 0.5)
	sign_label.rotation.y = PI
	sign_label.modulate = Color(1.0, 0.95, 0.7)
	sign_label.no_depth_test = false
	root.add_child(sign_label)
	# West half: the clinic.
	for i in 3:
		var z := -2.4 + 2.4 * float(i)
		_solid(root, Vector3(-4.6, 0.35, z), Vector3(2.0, 0.7, 0.95), Color(0.85, 0.88, 0.9))
		_visual(root, Vector3(-5.2, 0.8, z), Vector3(0.6, 0.12, 0.8), Color(0.95, 0.95, 1.0))
	_solid(root, Vector3(-5.7, 1.2, 3.8), Vector3(0.7, 2.4, 1.6), Color(0.8, 0.85, 0.85))
	_visual(root, Vector3(-5.34, 1.6, 3.8), Vector3(0.06, 0.8, 0.2), Color(0.2, 1.0, 0.7), 1.6)
	_visual(root, Vector3(-5.34, 1.6, 3.8), Vector3(0.06, 0.2, 0.8), Color(0.2, 1.0, 0.7), 1.6)
	# East half: the office.
	_solid(root, Vector3(3.8, 0.45, 1.6), Vector3(3.4, 0.9, 1.3), Color(0.4, 0.28, 0.18))
	_visual(root, Vector3(3.8, 1.1, 1.6), Vector3(0.6, 0.4, 0.1), Color(0.5, 1.0, 1.0), 1.2)
	_visual(root, Vector3(5.8, 1.9, 1.0), Vector3(0.08, 1.6, 2.6), Color(0.6, 0.45, 0.25))
	_visual(root, Vector3(2.0, 1.9, d * 0.5 - 0.2), Vector3(3.0, 1.8, 0.06), Color(0.15, 0.3, 0.45), 0.5)
	DetailKit.hall(root, w + 0.3, d + 0.3, h, door, _paint(wall.darkened(0.35), 0.0), _paint(wall.darkened(0.55), 0.0), Color(1.0, 0.85, 0.5))
	if exterior:
		return
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, h - 0.6, 0.0)
	light.omni_range = 13.0
	light.light_energy = 1.1
	light.light_color = Color(1.0, 0.95, 0.8)
	root.add_child(light)


## A spot inside the hall in the hall's own space, as a position in the town's space.
func _hall_point(local: Vector3) -> Vector3:
	if _hall_root == null:
		return Vector3.ZERO
	return _hall_root.transform * local


func _build_houses() -> void:
	var count := 10 + int(8.0 * _detail)
	var mode := str(_prof.get("houses", "scatter"))
	var tint: Color = _prof["tint"]
	var spots: Array = []
	match mode:
		"rows":
			for a in _street_angles:
				var s := _dir(float(a))
				var side := Vector3(-s.z, 0.0, s.x)
				var r := 36.0
				while r < 86.0:
					for sgn in [-1.0, 1.0]:
						spots.append({"pos": s * r + side * (9.5 * float(sgn)), "face": -side * float(sgn)})
					r += 15.0
			count += 6
		"ring":
			var turn := _rng.randf() * TAU
			for ring_r in [42.0, 66.0, 90.0]:
				var n := int(float(ring_r) / 6.0)
				for k in n:
					var p := _dir(turn + TAU * float(k) / float(n)) * float(ring_r)
					spots.append({"pos": p, "face": -p.normalized()})
		"cluster":
			for c in 3:
				var centre := _dir(_rng.randf() * TAU) * _rng.randf_range(58.0, 92.0)
				for k in 7:
					var p := centre + _dir(TAU * float(k) / 7.0 + _rng.randf()) * _rng.randf_range(8.0, 14.0)
					spots.append({"pos": p, "face": (centre - p).normalized()})
		_:
			for k in 120:
				var p := _dir(_rng.randf() * TAU) * _rng.randf_range(32.0, 110.0)
				spots.append({"pos": p, "face": -p.normalized()})
	var gap := 16.0 if mode == "scatter" else 13.0
	var street_gap := 6.5 if mode == "rows" else 10.0
	for spot in spots:
		if _placed.size() >= count:
			break
		var pos: Vector3 = spot["pos"]
		if pos.length() < 30.0 or pos.length() > 112.0:
			continue
		if not _is_clear(pos, street_gap) and mode != "rows":
			continue
		if mode == "rows" and not _off_yards(pos):
			continue
		var too_close := false
		for p2 in _placed:
			if (p2 as Vector3).distance_to(pos) < gap:
				too_close = true
				break
		if too_close:
			continue
		_placed.append(pos)
		var w := _rng.randf_range(6.0, 9.0)
		var d := _rng.randf_range(6.0, 9.0)
		var h := _rng.randf_range(3.2, 5.5)
		if _rng.randf() < 0.4:
			h *= _rng.randf_range(1.7, 2.6)  # two and three storeys
		var wall_col := tint.lightened(_rng.randf_range(0.0, 0.25)).darkened(_rng.randf_range(0.0, 0.2))
		var root := Node3D.new()
		root.position = pos
		root.rotation.y = _yaw_facing(spot["face"])
		add_child(root)
		_solid(root, Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d), wall_col)
		_visual(root, Vector3(0.0, h + 0.15, 0.0), Vector3(w + 0.5, 0.3, d + 0.5), wall_col.darkened(0.4))
		if _placed.size() % 3 == 0 and _smokers < 4 and _biome != "desert":
			_smokers += 1
			_chimney(root, Vector3(w * 0.25, h + 0.3, d * 0.2))
		_visual(root, Vector3(-w * 0.22, 1.7, -d * 0.5 - 0.03), Vector3(w * 0.3, 0.8, 0.06), Color(1.0, 0.85, 0.5), 0.9)
		_visual(root, Vector3(w * 0.22, 1.2, -d * 0.5 - 0.03), Vector3(1.0, 2.2, 0.08), Color(0.18, 0.15, 0.13))
		var variant := absi(int(pos.x * 7.0 + pos.z * 13.0)) % 3
		DetailKit.house(root, w, d, h, _paint(wall_col.darkened(0.35), 0.0), _paint(wall_col.darkened(0.55), 0.0), Color(1.0, 0.85, 0.5), variant)


## A chimney with a slow plume of smoke drifting off downwind.
func _chimney(parent: Node3D, pos: Vector3) -> void:
	_visual(parent, pos + Vector3(0.0, 0.6, 0.0), Vector3(0.6, 1.2, 0.6), Color(0.22, 0.2, 0.2))
	var smoke := GPUParticles3D.new()
	smoke.amount = 18
	smoke.lifetime = 7.0
	smoke.position = pos + Vector3(0.0, 1.3, 0.0)
	smoke.visibility_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 40, 40))
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.35, 1.0, 0.15)
	process.spread = 8.0
	process.initial_velocity_min = 1.4
	process.initial_velocity_max = 2.2
	process.gravity = Vector3(0.0, 0.0, 0.0)
	process.scale_min = 0.6
	process.scale_max = 1.2
	process.color = Color(0.6, 0.6, 0.62, 0.5)
	smoke.process_material = process
	var puff := SphereMesh.new()
	puff.radius = 0.7
	puff.height = 1.4
	puff.radial_segments = 6
	puff.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1, 1, 1, 0.5)
	puff.material = mat
	smoke.draw_pass_1 = puff
	parent.add_child(smoke)


## True when `pos` is away from the depot yards and the landing pad (rows ignore the street check).
func _off_yards(pos: Vector3) -> bool:
	for a in _yard_angles:
		if (_dir(float(a)) * YARD_RADIUS).distance_to(pos) < 27.0:
			return false
	return _pad_pos.distance_to(pos) > 16.0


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
		lines.append("Next delivery in %s" % GameClock.span(soon))
	else:
		lines.append("No delivery on the road")
	_board_label.text = "\n".join(lines)


# --- Convoy trucks ---

func _build_trucks() -> void:
	for i in _convoy_idx:
		var c: Dictionary = TradeSim.CONVOYS[int(i)]
		if str(c["kind"]) == "plane":
			var jet = TruckScript.new()
			jet.setup("plane", str(c["name"]), KIND_TINT["plane"])
			add_child(jet)
			_trucks.append({"index": int(i), "body": jet, "plane": true})
			continue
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
		if entry.has("plane"):
			var jet: Node3D = entry["body"]
			jet.position = Vector3(local.x, local.y - _top, local.z) / _k
			jet.scale = Vector3.ONE / _k
			jet.rotation = Vector3(float(s["pitch"]), float(s["yaw"]), 0.0)
			## Planes show only while airborne over the town (parked ones stay off the streets).
			jet.visible = local.y - _top > 6.0 and Vector2(local.x, local.z).length() < 1500.0
			continue
		var body: AnimatableBody3D = entry["body"]
		body.position = Vector3(local.x, 0.06, local.z) / _k
		body.scale = Vector3.ONE / _k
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
				var st: Dictionary = _stalls[slot % _stalls.size()]
				var face: Vector3 = st["face"]
				start = (st["pos"] as Vector3) - face * 1.3
				npc.position = start
				npc.rotation.y = _yaw_facing(face)
			"hall":
				if _hall_root == null:
					npc.queue_free()
					continue
				var local := Vector3(3.8, 0.0, 0.5) if slot == 0 else Vector3(-2.2, 0.0, 3.0)
				start = _hall_point(local)
				npc.position = start
				npc.rotation.y = _hall_root.rotation.y + (0.0 if slot == 0 else PI * 0.5)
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
		if where != "stall" and where != "hall":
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
	_player.died.connect(_on_player_died)
	_holster()


func _on_player_died() -> void:
	_player.global_position = _pad_pos + Vector3(0.0, 1.0, 0.0)
	_player.reset()
	_hud.show_banner("You were downed. Back at the pad.", 2.0)


## No weapons in the town: they are disabled and hidden.
func _holster() -> void:
	if _raid_active():
		return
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
	_clock += delta
	for b in _boats:
		var boat: Node3D = b["node"]
		boat.position.y = -2.5 + 0.12 * sin(_clock * 1.3 + float(b["phase"]))
		boat.rotation.z = 0.04 * sin(_clock * 0.9 + float(b["phase"]))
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
	_update_life(delta)
	_update_raid(delta)


# --- A raid in progress: the swarm follows you down and attacks the town ---

var _raiders: Array = []
var _raid_left := 0.0
var _raid_total := 0


func _start_raid() -> void:
	var raid: Dictionary = GameManager.raid
	if raid.is_empty() or str(raid.get("id", "")) != _id:
		return
	var alive := int(raid.get("alive", 0))
	if alive <= 0:
		GameManager.raid = {}
		return
	_raid_total = int(raid.get("total", alive))
	_raid_left = maxf(60.0, float(raid.get("left", 0.0)))
	for i in alive:
		var flyer: CharacterBody3D = FlyerScript.new()
		add_child(flyer)
		var a := TAU * float(i) / float(alive) + randf() * 0.5
		flyer.global_position = _player.global_position + Vector3(cos(a) * 50.0, 22.0 + randf() * 8.0, sin(a) * 50.0)
		flyer.died.connect(_on_raider_died)
		_raiders.append(flyer)
	_arm()
	_hud.show_alert("%s is under attack! Shoot the raiders down." % _name, 3.0)


func _raid_active() -> bool:
	return not _raiders.is_empty()


func _arm() -> void:
	for w in _player.weapons:
		(w as Node).process_mode = Node.PROCESS_MODE_INHERIT
	_player._select_weapon(_player.weapon_index())


func _on_raider_died() -> void:
	var alive: Array = []
	for r in _raiders:
		if is_instance_valid(r) and r.is_in_group("enemies"):
			alive.append(r)
	_raiders = alive
	if not _raiders.is_empty():
		return
	var reward := 20 + 4 * _raid_total
	GameManager.add_points(reward)
	GameManager.raid = {}
	_hud.show_alert("Raid repelled! +%d points. The colony is safe." % reward, 3.0)


func _update_raid(delta: float) -> void:
	if _raiders.is_empty():
		return
	_raid_left -= delta
	if _raid_left > 0.0:
		return
	# Too slow: the swarm overruns the town.
	for r in _raiders:
		if is_instance_valid(r):
			r.queue_free()
	_raiders.clear()
	GameManager.raid = {}
	if _id not in GameManager.fallen_colonies and GameManager.fallen_colonies.size() < GameManager.MAX_FALLEN:
		GameManager.mark_colony_fallen(_id)
		_hud.show_alert("%s has fallen to the raid." % _name, 3.0)
	else:
		_hud.show_alert("The swarm withdraws.", 3.0)


# --- Small life: strays that wander the streets and birds that circle the tower ---

func _build_life() -> void:
	var coats := [Color(0.55, 0.4, 0.28), Color(0.85, 0.8, 0.7), Color(0.2, 0.18, 0.17), Color(0.7, 0.55, 0.3)]
	for i in 3 + int(4.0 * _detail):
		var node := Node3D.new()
		var sz := 0.8 if i % 2 == 1 else 0.6
		var coat: Color = coats[_rng.randi() % coats.size()]
		_visual(node, Vector3(0.0, 0.65 * sz, 0.0), Vector3(1.0 * sz, 0.5 * sz, 0.4 * sz), coat)
		_visual(node, Vector3(0.62 * sz, 0.85 * sz, 0.0), Vector3(0.4 * sz, 0.35 * sz, 0.3 * sz), coat.lightened(0.12))
		_visual(node, Vector3(-0.55 * sz, 0.8 * sz, 0.0), Vector3(0.3 * sz, 0.1 * sz, 0.1 * sz), coat.darkened(0.2))
		for lx in [-0.35, 0.35]:
			for lz in [-0.14, 0.14]:
				_visual(node, Vector3(float(lx) * sz, 0.2 * sz, float(lz) * sz), Vector3(0.1 * sz, 0.4 * sz, 0.1 * sz), coat.darkened(0.3))
		var start := _critter_spot()
		node.position = start
		add_child(node)
		_critters.append({"node": node, "target": start, "wait": _rng.randf_range(0.0, 4.0), "speed": _rng.randf_range(0.9, 1.6), "phase": _rng.randf() * TAU})
	var plume := Color(0.85, 0.87, 0.9)
	for i in 4 + int(4.0 * _detail):
		var bird := Node3D.new()
		_visual(bird, Vector3.ZERO, Vector3(0.4, 0.1, 0.14), plume)
		var wing := _visual(bird, Vector3.ZERO, Vector3(0.12, 0.03, 0.8), plume.darkened(0.1))
		add_child(bird)
		_flock.append({"node": bird, "wing": wing, "angle": _rng.randf() * TAU, "radius": _rng.randf_range(20.0, 46.0), "height": _rng.randf_range(22.0, 38.0), "speed": _rng.randf_range(0.12, 0.22) * (1.0 if i % 2 == 0 else -1.0), "phase": _rng.randf() * TAU})


## A spot on a street or in the open, away from houses, for a stray to walk to.
func _critter_spot() -> Vector3:
	for attempt in 24:
		var p := _dir(_rng.randf() * TAU) * _rng.randf_range(PLAZA_RADIUS + 4.0, 88.0)
		if not _is_clear(p, 0.0):
			continue
		var blocked := false
		for house in _placed:
			if (house as Vector3).distance_to(p) < 8.0:
				blocked = true
				break
		if not blocked:
			return p
	return _dir(_rng.randf() * TAU) * (PLAZA_RADIUS + 5.0)


func _update_life(delta: float) -> void:
	for c in _critters:
		var node: Node3D = c["node"]
		var wait: float = c["wait"]
		if wait > 0.0:
			c["wait"] = wait - delta
			continue
		var to: Vector3 = (c["target"] as Vector3) - node.position
		to.y = 0.0
		if to.length() < 0.5:
			c["wait"] = _rng.randf_range(2.0, 7.0)
			c["target"] = _critter_spot()
			continue
		var heading := to.normalized()
		node.position += heading * float(c["speed"]) * delta
		node.position.y = absf(sin(_clock * 9.0 + float(c["phase"]))) * 0.06
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-heading.z, heading.x), minf(delta * 6.0, 1.0))
	for b in _flock:
		var bird: Node3D = b["node"]
		var a: float = float(b["angle"]) + float(b["speed"]) * delta
		b["angle"] = a
		var r: float = b["radius"]
		bird.position = Vector3(cos(a) * r, float(b["height"]) + sin(_clock * 0.7 + float(b["phase"])) * 2.0, sin(a) * r)
		var tangent := signf(float(b["speed"]))
		bird.rotation.y = atan2(-cos(a) * tangent, -sin(a) * tangent)
		var wing: Node3D = b["wing"]
		wing.scale.z = 0.35 + absf(sin(_clock * 7.0 + float(b["phase"]))) * 0.9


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
		var d: float = (npc.global_position - here).length()
		if d < best_d:
			best_d = d
			best = npc
	for npc in _locals:
		npc.set_hold(npc == best, here)
	_talk_target = best
	_near_pad = _pad_pos.distance_to(Vector3(here.x, 0.0, here.z)) < PAD_RANGE
	_holster()
	if _talk_target != null:
		_hud.show_action("[%s] Talk to %s" % [Keybinds.label("use"), _talk_target.display_name])
	elif _near_pad:
		var back := "your " + str(GameManager.dock["name"]).to_lower() if not GameManager.dock.is_empty() else "the lighthouse"
		_hud.show_action("[%s] Return to %s" % [Keybinds.label("use"), back])
	else:
		_hud.hide_action()


func _unhandled_input(event: InputEvent) -> void:
	if _overlay != null or _player == null:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and Keybinds.matches(int(key.keycode), "use"):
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
	SceneLoader.go("res://scenes/ui/market.tscn")


func _leave() -> void:
	get_tree().paused = false
	GameManager.grounds_visit = true
	if not GameManager.dock.is_empty():
		GameManager.dock["pad"] = _pad_pos
	# Raiders still alive come back up with you.
	if _raid_active() and not GameManager.raid.is_empty():
		var alive := 0
		for r in _raiders:
			if is_instance_valid(r) and r.is_in_group("enemies"):
				alive += 1
		GameManager.raid["alive"] = alive
		GameManager.raid["left"] = _raid_left
	GameManager.save_game()
	SceneLoader.go(BASE_SCENE)


# --- Land around the colony: shore, desert, mountains or rocks ---

func _xf(pos: Vector3, yaw: float, scl: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(scl), pos)


func _multi(mesh: Mesh, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for k in transforms.size():
		multi.set_instance_transform(k, transforms[k])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = multi
	add_child(inst)


func _cyl_mesh(radius: float, top: float, height: float, color: Color, sides: int = 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	m.material = _mat(color)
	return m


func _prop_spot(gap: float) -> Vector3:
	for i in 40:
		var p := _dir(_rng.randf() * TAU) * _rng.randf_range(24.0, 118.0)
		if not _is_clear(p, 4.0):
			continue
		var ok := true
		for q in _placed:
			if (q as Vector3).distance_to(p) < gap:
				ok = false
				break
		if ok:
			_placed.append(p)
			return p
	return Vector3(0.0, -99.0, 0.0)


## Exterior only: is there room for something `radius` wide here, away from roads, the
## lighthouse and other colonies' mounds? (Local coordinates.)
func _site_ok(local: Vector3, radius: float) -> bool:
	if not exterior:
		return true
	var wx := _centre.x + local.x * _k
	var wz := _centre.z + local.z * _k
	if Vector2(wx, wz).length() < radius * _k + 350.0:
		return false
	if TradeSim.terrain_height(wx, wz) > 0.5:
		return false
	return TradeSim.road_distance(wx, wz) >= radius * _k + 30.0


func _build_scenery() -> void:
	var n := int(16.0 * _detail)
	var far_y := float(BIOMES[_biome]["far_y"])
	var mr := ColonyData.PLATFORM_R / ColonyData.EXT_SCALE
	if exterior:
		far_y = -_top / _k
		mr = ColonyData.mound_radius(_id) / _k
	match _biome:
		"desert":
			var dunes: Array[Transform3D] = []
			for k in int(24.0 * _detail):
				var s := _rng.randf_range(30.0, 100.0)
				var r := _rng.randf_range(mr + 1.4 * s + 30.0, mr + 1.4 * s + 700.0)
				var a := _rng.randf() * TAU
				if not _site_ok(_dir(a) * r, 1.4 * s):
					continue
				dunes.append(_xf(_dir(a) * r + Vector3(0.0, far_y - 2.0, 0.0), _rng.randf() * TAU, Vector3(s * 1.4, s * 0.12, s)))
			var sphere := SphereMesh.new()
			sphere.radius = 1.0
			sphere.height = 2.0
			sphere.radial_segments = 12
			sphere.rings = 6
			sphere.material = _mat(Color(0.78, 0.63, 0.4))
			_multi(sphere, dunes)
			var trunks: Array[Transform3D] = []
			var arms: Array[Transform3D] = []
			for k in n:
				var p := _prop_spot(8.0)
				if p.y < -50.0:
					continue
				var h := _rng.randf_range(1.8, 3.2)
				trunks.append(_xf(p + Vector3(0.0, h * 0.5, 0.0), 0.0, Vector3(1.0, h, 1.0)))
				arms.append(_xf(p + Vector3(0.5, h * 0.65, 0.0), 0.0, Vector3(0.7, h * 0.35, 0.7)))
			_multi(_cyl_mesh(0.35, 0.3, 1.0, Color(0.3, 0.55, 0.3)), trunks)
			_multi(_cyl_mesh(0.25, 0.22, 1.0, Color(0.3, 0.55, 0.3)), arms)
		"shore":
			if exterior:
				return
			var piles: Array[Transform3D] = []
			for k in 60:
				var a := TAU * float(k) / 60.0
				piles.append(_xf(_dir(a) * (RADIUS - 3.0) + Vector3(0.0, -3.0, 0.0), 0.0, Vector3(1.0, 6.0, 1.0)))
			for k in 30:
				var a2 := TAU * float(k) / 30.0
				piles.append(_xf(_dir(a2) * (RADIUS - 40.0) + Vector3(0.0, -3.0, 0.0), 0.0, Vector3(1.0, 6.0, 1.0)))
			_multi(_cyl_mesh(0.45, 0.45, 1.0, Color(0.32, 0.24, 0.17), 6), piles)
			for k in 4:
				var a3 := _rng.randf() * TAU
				var clear := true
				for ra in _road_angles:
					if absf(wrapf(float(ra) - a3, -PI, PI)) < 0.4:
						clear = false
				if not clear:
					continue
				var boat := Node3D.new()
				boat.position = _dir(a3) * _rng.randf_range(150.0, 200.0) + Vector3(0.0, -2.5, 0.0)
				boat.rotation.y = _rng.randf() * TAU
				add_child(boat)
				_visual(boat, Vector3(0.0, 0.2, 0.0), Vector3(2.4, 0.9, 6.4), Color(0.2, 0.3, 0.5))
				_visual(boat, Vector3(0.0, 1.0, 0.8), Vector3(1.6, 1.0, 2.0), Color(0.92, 0.92, 0.94))
				_visual(boat, Vector3(0.0, 2.2, -0.6), Vector3(0.12, 3.0, 0.12), Color(0.5, 0.45, 0.4))
				_boats.append({"node": boat, "phase": _rng.randf() * TAU})
			var trunks2: Array[Transform3D] = []
			var crowns: Array[Transform3D] = []
			for k in int(10.0 * _detail):
				var p2 := _prop_spot(9.0)
				if p2.y < -50.0:
					continue
				var h2 := _rng.randf_range(4.0, 6.0)
				trunks2.append(_xf(p2 + Vector3(0.0, h2 * 0.5, 0.0), 0.0, Vector3(1.0, h2, 1.0)))
				crowns.append(_xf(p2 + Vector3(0.0, h2 + 0.2, 0.0), _rng.randf() * TAU, Vector3(3.0, 0.9, 3.0)))
			_multi(_cyl_mesh(0.3, 0.2, 1.0, Color(0.5, 0.38, 0.25), 6), trunks2)
			var crown := SphereMesh.new()
			crown.radius = 1.0
			crown.height = 2.0
			crown.radial_segments = 8
			crown.rings = 4
			crown.material = _mat(Color(0.2, 0.55, 0.3))
			_multi(crown, crowns)
		"mountain":
			var peaks: Array[Transform3D] = []
			var caps: Array[Transform3D] = []
			for k in int(22.0 * _detail):
				var b := _rng.randf_range(60.0, 160.0)
				var h := _rng.randf_range(120.0, 300.0)
				var r := _rng.randf_range(mr + b + 40.0, mr + b + 700.0)
				var a := _rng.randf() * TAU
				if not _site_ok(_dir(a) * r, b * 0.9):
					continue
				var base := _dir(a) * r
				peaks.append(_xf(base + Vector3(0.0, far_y + h * 0.5, 0.0), 0.0, Vector3(b, h, b)))
				caps.append(_xf(base + Vector3(0.0, far_y + h * 0.8, 0.0), 0.0, Vector3(b * 0.4, h * 0.4, b * 0.4)))
			_multi(_cyl_mesh(1.0, 0.0, 1.0, Color(0.42, 0.42, 0.46), 7), peaks)
			_multi(_cyl_mesh(1.0, 0.0, 1.0, Color(0.95, 0.96, 0.98), 7), caps)
			var boles: Array[Transform3D] = []
			var low: Array[Transform3D] = []
			var high: Array[Transform3D] = []
			for k in n:
				var p3 := _prop_spot(7.0)
				if p3.y < -50.0:
					continue
				var h3 := _rng.randf_range(4.0, 7.0)
				boles.append(_xf(p3 + Vector3(0.0, 0.8, 0.0), 0.0, Vector3(0.4, 1.6, 0.4)))
				low.append(_xf(p3 + Vector3(0.0, 1.6 + h3 * 0.25, 0.0), 0.0, Vector3(h3 * 0.35, h3 * 0.5, h3 * 0.35)))
				high.append(_xf(p3 + Vector3(0.0, 1.6 + h3 * 0.65, 0.0), 0.0, Vector3(h3 * 0.25, h3 * 0.45, h3 * 0.25)))
			_multi(_cyl_mesh(1.0, 1.0, 1.0, Color(0.3, 0.22, 0.15), 5), boles)
			_multi(_cyl_mesh(1.0, 0.0, 1.0, Color(0.15, 0.4, 0.25), 7), low)
			_multi(_cyl_mesh(1.0, 0.0, 1.0, Color(0.2, 0.46, 0.3), 7), high)
		_:
			var boulders: Array[Transform3D] = []
			for k in int(40.0 * _detail):
				var sx := _rng.randf_range(6.0, 30.0)
				var sy := _rng.randf_range(4.0, 22.0)
				var sz := _rng.randf_range(6.0, 30.0)
				var r := _rng.randf_range(mr + 0.9 * maxf(sx, sz) + 15.0, mr + 0.9 * maxf(sx, sz) + 500.0)
				var a := _rng.randf() * TAU
				if not _site_ok(_dir(a) * r, 0.9 * maxf(sx, sz)):
					continue
				var basis_r := Basis.from_euler(Vector3(_rng.randf() * 0.5, _rng.randf() * TAU, _rng.randf() * 0.5)) * Basis.from_scale(Vector3(sx, sy, sz))
				boulders.append(Transform3D(basis_r, _dir(a) * r + Vector3(0.0, far_y + sy * 0.3, 0.0)))
			var rock := BoxMesh.new()
			rock.size = Vector3.ONE
			rock.material = _mat(Color(0.45, 0.4, 0.36))
			_multi(rock, boulders)
			var spires: Array[Transform3D] = []
			for k in int(12.0 * _detail):
				var rr := _rng.randf_range(6.0, 14.0)
				var hh := _rng.randf_range(40.0, 110.0)
				var dist := _rng.randf_range(mr + rr + 30.0, mr + rr + 500.0)
				var spire_dir := _dir(_rng.randf() * TAU)
				if not _site_ok(spire_dir * dist, rr):
					continue
				spires.append(_xf(spire_dir * dist + Vector3(0.0, far_y + hh * 0.5, 0.0), 0.0, Vector3(rr, hh, rr)))
			_multi(_cyl_mesh(1.0, 0.15, 1.0, Color(0.4, 0.35, 0.32), 6), spires)
			for k in int(10.0 * _detail):
				var p4 := _prop_spot(9.0)
				if p4.y < -50.0:
					continue
				var sz4 := Vector3(_rng.randf_range(2.0, 4.0), _rng.randf_range(1.5, 3.0), _rng.randf_range(2.0, 4.0))
				var big := _solid(self, p4 + Vector3(0.0, sz4.y * 0.4, 0.0), sz4, Color(0.47, 0.42, 0.38))
				big.rotation.y = _rng.randf() * TAU
			for k in int(5.0 * _detail):
				var p5 := _prop_spot(9.0)
				if p5.y < -50.0:
					continue
				for j in 3:
					var cr := _visual(self, p5 + Vector3(float(j) * 0.7, 1.2, 0.0), Vector3(0.5, 2.6, 0.5), Color(0.3, 0.85, 0.9), 0.9)
					cr.rotation = Vector3(0.0, float(j), 0.25 * float(j - 1))
