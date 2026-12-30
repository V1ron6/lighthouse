extends Node3D
## The lighthouse interior: the game's home. Twelve round floors joined by an elevator.
##   Floor 1 (top)  Command Centre (ids below are internal; the tower order is in ORDER: roof, airlock, then the rest underground): all the consoles, the big status screen, the crew. You land here.
##   Floor 2        Conference Hall: the council table (hold a meeting) and the lighthouse leaders.
##   Floor 3        Family quarters: Grandma Rose and Daniel live here. Bunk = rest and save.
##   Floor 4        Galley and garden: the cook and the gardener.
##   Floor 5        Hospital: Finch, Hart, Clara and Old Pete; beds, theatre, treatment bay.
##   Floor 6        Workshop and airlock: repair bay, and the door out to the grounds.
##   Floor 7        School: Sarah teaches Ben and Lily here. The classroom board gives a lesson.
##   Floor 8        Library and archive: Edith and Arthur, the archive terminal (history lines).
##   Floor 9        Training hall: sparring ring, weights, shooting range; Hale, Maya and Tom.
##   Floor 10       Laboratory: captured aliens in cells and tanks; Whitlock, Ayres and Pike.
##   Floor 11       Reactor control: screens, the schematic, Nora and Eddie; reactor controls = repair panel.
##   Floor 12       Reactor core: vessel, fuel and control rods, coolant pool, pumps, crane; Marsh and Rachel.
## Only the floor you are on is visible. Walk up to a console, door or person and press E
## (or the fire button on a phone). People talk through data/dialogue_data.gd.

const Keybinds := preload("res://scripts/keybinds.gd")

const PlayerScript := preload("res://scenes/interior/interior_player.gd")
const NpcScript := preload("res://scenes/interior/interior_npc.gd")
const AudioPanel := preload("res://scenes/ui/audio_panel.gd")
const PauseMenu := preload("res://scenes/ui/pause_menu.gd")
const DialoguePanel := preload("res://scenes/ui/dialogue_panel.gd")
const DialogueData := preload("res://data/dialogue_data.gd")
const StoryData := preload("res://data/story_data.gd")
const ColonyData := preload("res://data/colony_data.gd")
const GameClock := preload("res://scripts/game_clock.gd")
const MissionData := preload("res://data/mission_data.gd")
const ItemData := preload("res://data/item_data.gd")
const LoanSystem := preload("res://scripts/loan_system.gd")
const GroundsKit := preload("res://scenes/base/grounds_kit.gd")
const TradeSim := preload("res://scripts/trade_sim.gd")
const Icons := preload("res://scripts/icons.gd")
const RoomPanel := preload("res://scenes/ui/room_panel.gd")
const MenuKit := preload("res://scenes/ui/menu_kit.gd")
const CharacterPanel := preload("res://scenes/ui/character_panel.gd")
const InteriorKit := preload("res://scripts/interior_kit.gd")

const ROOM_RADIUS := 10.0
const ROOM_HEIGHT := 7.0
const FLOOR_GAP := 8.0
const FAR_FENCE_R := 88.0
const CONSOLE_RADIUS := 8.6
const USE_RANGE := 3.0
const TALK_RANGE := 2.4
const ACCENT := Color(0.3, 0.88, 1.0)
const AMBER := Color(1.0, 0.8, 0.4)
const CORE_LOW := Color(1.0, 0.15, 0.1)
const LIFT_ANGLE := 270.0  # degrees; the elevator is at the same spot on every floor

## Floor 1 is the top. `tint` colours the floor's light, `wall` its walls.
## The floor with the reactor.
const CORE_FLOOR := 14
## The server hall sits below the reactor core.
const SERVER_FLOOR := 15
## Your own room, the lowest floor.
const ROOM_FLOOR := 16

## Vertical order, top first. The rooftop and the airlock are above ground; every floor from the
## third down is underground and has square-cornered walls. The ids in FLOORS never change (the
## dialogue and stations use them); only where a floor sits in the tower does.
const ORDER := [0, 7, 1, 2, 17, 18, 3, 5, 19, 8, 10, 12, 22, 14, 15, 16]
## Stage 87: similar floors share one level (one elevator stop). An annex floor keeps its own id,
## furniture, people and consoles, but its room is built beside its host room at the same height
## and joined to it by a doorway. annex id: [host id, side of the host it sits on].
const ANNEX := {13: [14, "E"], 6: [12, "W"], 9: [8, "W"], 4: [5, "W"], 21: [5, "E"], 11: [10, "W"], 23: [10, "E"], 24: [22, "E"], 20: [19, "E"]}
## Centre-to-centre distance between a host room and its annex (the two walls touch).
const ANNEX_DX := 25.6
const GROUP_NAMES := {14: "Reactor: Control and Core", 12: "Medical and Research", 8: "School and Library", 5: "Mess, Galley and Farm", 10: "Armoury, Training and Security", 22: "Depot and Utilities", 19: "Gym and Cinema"}
## Half-width of the square underground rooms (the round layout fits inside).
const RECT_HALF_X := 12.5
const RECT_HALF_Z := 11.5

const FLOORS := {
	0: {"name": "Observation Deck", "tint": Color(0.75, 0.9, 1.0), "wall": Color(0.2, 0.22, 0.26), "floor": Color(0.16, 0.18, 0.22)},
	1: {"name": "Command Centre", "tint": Color(0.3, 0.88, 1.0), "wall": Color(0.12, 0.2, 0.3), "floor": Color(0.09, 0.13, 0.19)},
	2: {"name": "Conference Hall", "tint": Color(1.0, 0.85, 0.55), "wall": Color(0.2, 0.22, 0.3), "floor": Color(0.13, 0.15, 0.2)},
	3: {"name": "Family Quarters", "tint": Color(1.0, 0.78, 0.55), "wall": Color(0.32, 0.24, 0.2), "floor": Color(0.26, 0.19, 0.14)},
	4: {"name": "Galley and Garden", "tint": Color(0.7, 1.0, 0.65), "wall": Color(0.2, 0.3, 0.24), "floor": Color(0.17, 0.2, 0.16)},
	6: {"name": "Hospital", "tint": Color(0.85, 1.0, 1.0), "wall": Color(0.7, 0.78, 0.8), "floor": Color(0.55, 0.62, 0.65)},
	7: {"name": "Workshop and Airlock", "tint": Color(1.0, 0.65, 0.3), "wall": Color(0.22, 0.25, 0.28), "floor": Color(0.14, 0.15, 0.17)},
	8: {"name": "School", "tint": Color(1.0, 0.95, 0.6), "wall": Color(0.28, 0.3, 0.22), "floor": Color(0.22, 0.2, 0.14)},
	9: {"name": "Library and Archive", "tint": Color(0.85, 0.65, 1.0), "wall": Color(0.24, 0.17, 0.28), "floor": Color(0.17, 0.12, 0.2)},
	11: {"name": "Training Hall", "tint": Color(1.0, 0.55, 0.45), "wall": Color(0.26, 0.2, 0.2), "floor": Color(0.16, 0.14, 0.15)},
	12: {"name": "Laboratory", "tint": Color(0.5, 1.0, 0.8), "wall": Color(0.16, 0.26, 0.24), "floor": Color(0.1, 0.16, 0.15)},
	13: {"name": "Reactor Control", "tint": Color(0.4, 0.95, 1.0), "wall": Color(0.14, 0.2, 0.24), "floor": Color(0.1, 0.13, 0.16)},
	14: {"name": "Reactor Core", "tint": Color(1.0, 0.8, 0.4), "wall": Color(0.16, 0.14, 0.2), "floor": Color(0.1, 0.09, 0.13)},
	5: {"name": "Mess Hall", "tint": Color(1.0, 0.8, 0.5), "wall": Color(0.3, 0.22, 0.16), "floor": Color(0.22, 0.16, 0.12)},
	15: {"name": "Server Hall", "tint": Color(0.35, 0.8, 1.0), "wall": Color(0.1, 0.15, 0.21), "floor": Color(0.07, 0.1, 0.14)},
	16: {"name": "Your Room", "tint": Color(0.75, 0.55, 1.0), "wall": Color(0.15, 0.12, 0.22), "floor": Color(0.2, 0.15, 0.12)},
	10: {"name": "Armoury and Vault", "tint": Color(0.7, 0.85, 1.0), "wall": Color(0.2, 0.22, 0.26), "floor": Color(0.13, 0.14, 0.16)},
	17: {"name": "Commons Plaza", "tint": Color(0.7, 0.9, 1.0), "wall": Color(0.26, 0.28, 0.34), "floor": Color(0.2, 0.21, 0.26)},
	18: {"name": "Worship Centre", "tint": Color(1.0, 0.85, 0.6), "wall": Color(0.34, 0.28, 0.24), "floor": Color(0.3, 0.24, 0.2)},
	19: {"name": "Gymnasium and Pool", "tint": Color(0.5, 0.85, 1.0), "wall": Color(0.2, 0.28, 0.34), "floor": Color(0.15, 0.2, 0.25)},
	20: {"name": "Cinema and Arcade", "tint": Color(1.0, 0.45, 0.7), "wall": Color(0.2, 0.1, 0.16), "floor": Color(0.14, 0.06, 0.1)},
	21: {"name": "Hydroponic Farm", "tint": Color(0.8, 0.5, 1.0), "wall": Color(0.16, 0.24, 0.2), "floor": Color(0.12, 0.17, 0.14)},
	22: {"name": "Supply Depot", "tint": Color(1.0, 0.8, 0.45), "wall": Color(0.26, 0.24, 0.2), "floor": Color(0.17, 0.16, 0.14)},
	23: {"name": "Security and Brig", "tint": Color(0.5, 1.0, 0.75), "wall": Color(0.16, 0.2, 0.24), "floor": Color(0.1, 0.13, 0.16)},
	24: {"name": "Utilities and Cistern", "tint": Color(0.4, 0.7, 1.0), "wall": Color(0.15, 0.2, 0.26), "floor": Color(0.1, 0.14, 0.18)},
}

## Where the player stands when coming back from a screen: in front of the last station used.
## Who stays up at night; everybody else sleeps (and is not on the floors).
const NIGHT_CREW := ["ken", "nora", "eddie", "finch", "clara", "irene", "tamsin"]

static var last_floor := 1
static var last_station_id := ""

var _player: CharacterBody3D
var _floor := 1
var _room_tick := 0.0
## Stage 89: wounded soldiers lie in the recovery ward until they have healed.
var _ward_wing: Node3D = null
var _ward_cots: Array = []
var _patients: Dictionary = {}  # soldier name -> {"npc", "cot"}
var _patient_tick := 0.0
var _roots: Dictionary = {}  # floor number -> Node3D
var _stations: Array = []  # {"id","floor","label","icon","style","pos": Vector3 (world),"action": Callable}
const COT_COUNT := 41
var _cot_root: Node3D
var _cots: Array = []
var _was_night := false
var _sleep_timer := 0.0
var _npcs: Array = []  # {"node","id","floor"}
var _core_mats: Array[StandardMaterial3D] = []
var _off_mats: Array = []  # {"mat","color","glow"}: glows that only switch off with the core
var _rods: Array = []  # control rods sliding in the reactor
var _lit_state := true
var _core_lights: Array[OmniLight3D] = []
var _world_env: WorldEnvironment
var _env_in: Environment
var _env_deck: Environment
var _deck_sky: ProceduralSkyMaterial
var _deck_sun: DirectionalLight3D
var _deck_lamp: Array = []  # materials that glow only at night
var _crowd: Array = []  # {"node", "floor"}: people with no lines, who just live here
var _blink_mats: Array = []  # {"mat", "speed", "phase"}: server lights
var _server_board: Dictionary = {}
var _board_label: Label3D  ## Stage 115: briefing-room mission board text, refreshed on every visit
var _board_timer := 0.0
var _bars: Array = []  # rod position bars in the reactor control room
var _spinners: Array = []  # {"node": Node3D, "speed": float}
var _beam: Node3D
var _core_title: Label3D
var _mats: Dictionary = {}
var _screen: Dictionary = {}
var _screen_timer := 0.0
var _t := 0.0

var _prompt: Label
var _toast: Label
var _toast_time := 0.0
var _rank_label: Label
var _qubit_label: Label
var _floor_label: Label
var _fade: ColorRect
var _alert: ColorRect
var _overlay_layer: CanvasLayer
var _overlay: Control
var _dim: ColorRect
var _target: Dictionary = {}  # {"kind": "station"/"npc", "index": int}
var _touch: Control
var _fire_was_held := false
var _travelling := false
## Stage 110: daily duties (reset each game day) and the stamina bar.
const DUTIES := [
	{"id": "eat", "text": "Share a meal at the mess hall", "need": 1},
	{"id": "pray", "text": "Sit quietly in the worship centre", "need": 1},
	{"id": "train", "text": "Work out in the gym", "need": 1},
	{"id": "talk", "text": "Talk with the crew", "need": 3},
	{"id": "tour", "text": "Visit different floors", "need": 4},
]
const DUTY_REWARD := 40
const DUTY_BONUS := 150
var _duty_day := -1
var _duty_prog: Dictionary = {}
var _duty_floors: Dictionary = {}
var _duty_label: Label
var _stam_bar: ProgressBar
## Stage 109: the player sitting down (a seat from NpcScript.seats).
var _sitting := false
var _sitting_seat: Dictionary = {}


func _ready() -> void:
	NpcScript.seats.clear()
	# First launch: the intro story, then back here.
	if not GameManager.has_seen_intro:
		GameManager.call_deferred("open_story", StoryData.INTRO_PAGES, "HOW IT CAME TO THIS", "intro")
		return

	Music.set_floor(0.1)
	_build_environment()
	for f in FLOORS:
		var root := Node3D.new()
		root.position = Vector3(_annex_dx(f), -float(_level(f) - 1) * FLOOR_GAP, 0)
		root.visible = false
		add_child(root)
		_roots[f] = root
		_build_shell(f, root)
	_define_stations()
	_build_stations()
	_welcome_tips()
	_furnish_command(_roots[1])
	_furnish_conference(_roots[2])
	_furnish_family(_roots[3])
	_furnish_galley(_roots[4])
	_furnish_mess(_roots[5])
	_furnish_hospital(_roots[6])
	_furnish_workshop(_roots[7])
	_furnish_school(_roots[8])
	_furnish_library(_roots[9])
	_furnish_armoury(_roots[10])
	_furnish_training(_roots[11])
	_furnish_lab(_roots[12])
	_furnish_control(_roots[13])
	_furnish_core(_roots[CORE_FLOOR])
	_furnish_servers(_roots[SERVER_FLOOR])
	_furnish_room(_roots[ROOM_FLOOR])
	_furnish_plaza(_roots[17])
	_furnish_worship(_roots[18])
	_furnish_gym(_roots[19])
	_furnish_cinema(_roots[20])
	_furnish_farm(_roots[21])
	_furnish_depot(_roots[22])
	_furnish_security(_roots[23])
	_furnish_utilities(_roots[24])
	_clear_door_lanes()
	_dress_rooms()
	_build_npcs()
	_build_crowd()
	_refresh_patients()
	_build_player()
	_build_ui()
	EventBus.qubits_changed.connect(func(_q): _refresh_stats())
	EventBus.base_attacked.connect(func(strength: int): _player.call("shake", 0.3 + 0.1 * float(strength)))
	EventBus.core_destroyed.connect(func(): _player.call("shake", 1.0))
	EventBus.points_changed.connect(func(_p): _refresh_stats())
	EventBus.rank_changed.connect(func(_a, _b): _refresh_stats())
	_refresh_stats()
	_show_floor(_floor, false)
	_refresh_screen()
	_welcome()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# --- Building blocks ---

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.02, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.6, 0.8)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env_in = env
	InteriorKit.polish_env(env)
	_world_env = WorldEnvironment.new()
	_world_env.environment = env
	add_child(_world_env)


func _mat(color: Color, glow: float = 0.0, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [color.to_html(true), glow, metallic]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = 0.7
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


func _cyl(parent: Node, radius: float, height: float, pos: Vector3, material: Material, sides: int = 32) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance


func _box(parent: Node, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance


## A coloured box. `solid` adds collision so people walk around it.
func _b(parent: Node, size: Vector3, pos: Vector3, color: Color, glow: float = 0.0, solid: bool = false, yaw: float = 0.0) -> MeshInstance3D:
	var instance := _box(parent, size, pos, _mat(color, glow))
	instance.rotation.y = yaw
	if solid:
		_solid_box(instance, size)
	return instance


func _c(parent: Node, radius: float, height: float, pos: Vector3, color: Color, glow: float = 0.0, solid: bool = false, sides: int = 16) -> MeshInstance3D:
	var instance := _cyl(parent, radius, height, pos, _mat(color, glow), sides)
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


func _blob(parent: Node, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.7
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = _mat(color)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance


func _solid_box(node: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	node.add_child(body)


func _polar(radius: float, degrees: float, y: float = 0.0) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(cos(a) * radius, y, sin(a) * radius)


## Ben that makes a node's local +Z point at the room centre.
func _yaw_in(pos: Vector3) -> float:
	var to_centre := -pos
	return atan2(to_centre.x, to_centre.z)


func _label(parent: Node, text: String, pos: Vector3, size: int, pixel: float, color: Color = Color(0.9, 1.0, 1.0)) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = pixel
	label.position = pos
	label.outline_size = 6
	label.modulate = color
	_apply_font(label)
	parent.add_child(label)
	return label


func _apply_font(label: Label3D) -> void:
	var path := "res://assets/fonts/Baloo2-SemiBold.ttf"
	if ResourceLoader.exists(path):
		label.font = load(path) as Font


func _omni(parent: Node, pos: Vector3, color: Color, energy: float, range_m: float = 14.0) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_m
	parent.add_child(light)
	return light


# --- Floor shell (walls, floor, ceiling, windows, lights) ---

## The number shown for a floor: its place in the tower from the top (roof 0, airlock 1, ...).
func _level(f: int) -> int:
	return ORDER.find(_host_of(f))


## The floor an annex belongs to (any other floor is its own host).
func _host_of(f: int) -> int:
	return int(ANNEX[f][0]) if ANNEX.has(f) else f


## How far a room sits to the east (+) or west (-) of its host's middle.
func _annex_dx(f: int) -> float:
	if not ANNEX.has(f):
		return 0.0
	return ANNEX_DX if str(ANNEX[f][1]) == "E" else -ANNEX_DX


## Which side walls of a room open into another room of its group.
func _link_sides(f: int) -> Dictionary:
	var sides := {"E": false, "W": false}
	for a in ANNEX:
		if int(ANNEX[a][0]) == f:
			sides[str(ANNEX[a][1])] = true
	if ANNEX.has(f):
		sides["W" if str(ANNEX[f][1]) == "E" else "E"] = true
	return sides


func _has_doors(f: int) -> bool:
	var sides := _wing_sides(f)
	return bool(sides["E"]) or bool(sides["W"])


func _is_underground(f: int) -> bool:
	return _level(f) >= 2


func _build_shell(f: int, root: Node3D) -> void:
	if f == 0:
		_build_deck(root)
		return
	var info: Dictionary = FLOORS[f]
	var tint: Color = info["tint"]
	var body := StaticBody3D.new()
	root.add_child(body)
	if _is_underground(f):
		_build_rect_shell(f, root, body, info, tint)
		return
	_cyl(root, ROOM_RADIUS, 0.2, Vector3(0, -0.1, 0), _mat(info["floor"], 0.0, 0.3))
	_cyl(root, 3.7, 0.02, Vector3(0, 0.011, 0), _mat(tint.darkened(0.25), 0.9))
	_cyl(root, 3.55, 0.02, Vector3(0, 0.02, 0), _mat(Color(info["floor"]).darkened(0.3)))
	_cyl(root, ROOM_RADIUS, 0.2, Vector3(0, ROOM_HEIGHT + 0.1, 0), _mat(Color(0.06, 0.09, 0.14)))
	var floor_shape := CollisionShape3D.new()
	var floor_box := CylinderShape3D.new()
	floor_box.radius = ROOM_RADIUS
	floor_box.height = 0.4
	floor_shape.shape = floor_box
	floor_shape.position = Vector3(0, -0.2, 0)
	body.add_child(floor_shape)

	var wall := SurfaceTool.new()
	wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 40
	for i in segments:
		var a0 := TAU * float(i) / segments
		var a1 := TAU * float(i + 1) / segments
		var p0b := Vector3(cos(a0), 0.0, sin(a0)) * ROOM_RADIUS
		var p1b := Vector3(cos(a1), 0.0, sin(a1)) * ROOM_RADIUS
		var p0t := p0b + Vector3(0, ROOM_HEIGHT, 0)
		var p1t := p1b + Vector3(0, ROOM_HEIGHT, 0)
		var n0 := -Vector3(cos(a0), 0.0, sin(a0))
		var n1 := -Vector3(cos(a1), 0.0, sin(a1))
		for v in [[p0b, n0], [p0t, n0], [p1t, n1], [p0b, n0], [p1t, n1], [p1b, n1]]:
			wall.set_normal(v[1])
			wall.add_vertex(v[0])
	var wall_mesh := wall.commit()
	wall_mesh.surface_set_material(0, _mat(info["wall"], 0.0, 0.2))
	var wall_instance := MeshInstance3D.new()
	wall_instance.mesh = wall_mesh
	root.add_child(wall_instance)

	var chord := TAU * (ROOM_RADIUS + 0.5) / 24.0 + 0.2
	for i in 24:
		var a := TAU * float(i) / 24.0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(chord, ROOM_HEIGHT, 1.0)
		shape.shape = box
		shape.position = Vector3(cos(a), 0.0, sin(a)) * (ROOM_RADIUS + 0.5) + Vector3(0, ROOM_HEIGHT * 0.5, 0)
		shape.rotation.y = -a + PI * 0.5
		body.add_child(shape)

	# Windows between the consoles. The Command Centre leaves room for the big screen.
	for k in 12:
		var deg := 15.0 + 30.0 * k
		if f == 1 and absf(wrapf(deg - 90.0, -180.0, 180.0)) < 24.0:
			continue
		var wa := deg_to_rad(deg)
		var window := _box(root, Vector3(1.8, 2.6, 0.12), Vector3(cos(wa), 0.0, sin(wa)) * (ROOM_RADIUS - 0.08) + Vector3(0, 3.0, 0), _mat(tint.darkened(0.35), 0.8))
		window.rotation.y = -wa + PI * 0.5

	_cyl(root, 6.5, 0.12, Vector3(0, ROOM_HEIGHT - 0.1, 0), _mat(tint, 1.3))
	_cyl(root, 6.2, 0.14, Vector3(0, ROOM_HEIGHT - 0.1, 0), _mat(Color(0.06, 0.09, 0.14)))
	_omni(root, Vector3(4.5, 5.5, 0), tint, 0.9)
	_omni(root, Vector3(-4.5, 5.5, 0), tint, 0.9)
	_label(root, "FLOOR %d" % _level(f), Vector3(0, 6.3, -9.6), 56, 0.012, tint)
	_label(root, str(info["name"]).to_upper(), Vector3(0, 5.7, -9.6), 36, 0.008, Color(1, 1, 1, 0.8))
	# Lift on the 270 degree wall; the Command Centre also keeps the big screen clear.
	InteriorKit.detail_round(root, ROOM_RADIUS, ROOM_HEIGHT, info["wall"], info["floor"], tint, [LIFT_ANGLE, 90.0] if f == 1 else [LIFT_ANGLE])

	if f == 1:
		_beam = Node3D.new()
		_beam.position = Vector3(0, ROOM_HEIGHT - 0.6, 0)
		root.add_child(_beam)
		var spot := SpotLight3D.new()
		spot.light_color = AMBER
		spot.light_energy = 2.0
		spot.spot_range = 16.0
		spot.spot_angle = 28.0
		spot.rotation_degrees = Vector3(-62.0, 0.0, 0.0)
		_beam.add_child(spot)


## Underground floors: a square-cornered room. The consoles and furniture keep their round layout
## inside it; there are no windows this deep.
func _build_rect_shell(f: int, root: Node3D, body: StaticBody3D, info: Dictionary, tint: Color) -> void:
	var hx := RECT_HALF_X
	var hz := RECT_HALF_Z
	var wall_mat := _mat(info["wall"], 0.0, 0.2)
	_box(root, Vector3(hx * 2.0, 0.2, hz * 2.0), Vector3(0, -0.1, 0), _mat(info["floor"], 0.0, 0.3))
	_box(root, Vector3(hx * 2.0, 0.2, hz * 2.0), Vector3(0, ROOM_HEIGHT + 0.1, 0), _mat(Color(0.06, 0.09, 0.14)))
	_cyl(root, 3.7, 0.02, Vector3(0, 0.011, 0), _mat(tint.darkened(0.25), 0.9))
	_cyl(root, 3.55, 0.02, Vector3(0, 0.02, 0), _mat(Color(info["floor"]).darkened(0.3)))
	# Floor collision.
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(hx * 2.0 + 2.0, 0.4, hz * 2.0 + 2.0)
	floor_shape.shape = floor_box
	floor_shape.position = Vector3(0, -0.2, 0)
	body.add_child(floor_shape)
	# North and south walls (mesh and collision). Each entry: size, centre.
	var walls := [
		[Vector3(hx * 2.0, ROOM_HEIGHT, 0.3), Vector3(0, ROOM_HEIGHT * 0.5, -hz - 0.15)],
		[Vector3(hx * 2.0, ROOM_HEIGHT, 0.3), Vector3(0, ROOM_HEIGHT * 0.5, hz + 0.15)],
	]
	for w in walls:
		_box(root, w[0], w[1], wall_mat)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(w[0].x + 0.6, w[0].y, w[0].z + 0.6)
		shape.shape = box
		shape.position = w[1]
		body.add_child(shape)
	# East and west walls: a doorway where a joint room (wing) sits behind them.
	var door_sides := _wing_sides(f)
	_side_wall(root, body, wall_mat, -hx - 0.15, bool(door_sides["W"]), tint)
	_side_wall(root, body, wall_mat, hx + 0.15, bool(door_sides["E"]), tint)
	if ANNEX.has(f):
		# The two walls of joined rooms touch: a floor patch closes the gap in the doorway.
		var toward := 1.0 if str(ANNEX[f][1]) == "W" else -1.0
		_box(root, Vector3(0.9, 0.2, DOOR_HALF * 2.0 + 0.4), Vector3(toward * (hx + 0.3), -0.1, 0), _mat(info["floor"], 0.0, 0.3))
	# Light strips along the walls instead of windows.
	var strip_mat := _mat(tint, 1.1)
	_box(root, Vector3(hx * 2.0 - 1.0, 0.08, 0.06), Vector3(0, 5.0, -hz + 0.05), strip_mat)
	_box(root, Vector3(hx * 2.0 - 1.0, 0.08, 0.06), Vector3(0, 5.0, hz - 0.05), strip_mat)
	_box(root, Vector3(0.06, 0.08, hz * 2.0 - 1.0), Vector3(-hx + 0.05, 5.0, 0), strip_mat)
	_box(root, Vector3(0.06, 0.08, hz * 2.0 - 1.0), Vector3(hx - 0.05, 5.0, 0), strip_mat)
	_cyl(root, 6.5, 0.12, Vector3(0, ROOM_HEIGHT - 0.1, 0), _mat(tint, 1.3))
	_cyl(root, 6.2, 0.14, Vector3(0, ROOM_HEIGHT - 0.1, 0), _mat(Color(0.06, 0.09, 0.14)))
	_omni(root, Vector3(4.5, 5.5, 0), tint, 0.9)
	_omni(root, Vector3(-4.5, 5.5, 0), tint, 0.9)
	_omni(root, Vector3(hx - 3.0, 5.5, hz - 3.0), tint, 0.5)
	_omni(root, Vector3(-hx + 3.0, 5.5, -hz + 3.0), tint, 0.5)
	_label(root, "FLOOR %d" % _level(f), Vector3(0, 6.3, -hz + 0.2), 56, 0.012, tint)
	_label(root, str(info["name"]).to_upper(), Vector3(0, 5.7, -hz + 0.2), 36, 0.008, Color(1, 1, 1, 0.8))
	var detail_sides := _wing_sides(f)
	InteriorKit.detail_rect(root, hx, hz, ROOM_HEIGHT, DOOR_HALF, info["wall"], info["floor"], tint, bool(detail_sides["E"]), bool(detail_sides["W"]))
	_build_wings(f, root, body, info, tint)
	_door_signs(f, root, tint)
	if f == 1:
		_beam = Node3D.new()
		_beam.position = Vector3(0, ROOM_HEIGHT - 0.6, 0)
		root.add_child(_beam)
		var spot := SpotLight3D.new()
		spot.light_color = AMBER
		spot.light_energy = 2.0
		spot.spot_range = 16.0
		spot.spot_angle = 28.0
		spot.rotation_degrees = Vector3(-62.0, 0.0, 0.0)
		_beam.add_child(spot)


# --- Observation deck (open roof floor above the Command Centre) ---

func _build_deck(root: Node3D) -> void:
	var body := StaticBody3D.new()
	root.add_child(body)
	var steel := _mat(Color(0.3, 0.34, 0.4), 0.0, 0.6)
	var dark := _mat(Color(0.1, 0.12, 0.16), 0.0, 0.4)
	_cyl(root, ROOM_RADIUS, 0.2, Vector3(0, -0.1, 0), _mat(Color(0.16, 0.18, 0.22), 0.0, 0.3))
	_cyl(root, 9.0, 0.02, Vector3(0, 0.012, 0), _mat(Color(0.2, 0.24, 0.3)))
	_cyl(root, 3.9, 0.02, Vector3(0, 0.02, 0), _mat(Color(0.3, 0.88, 1.0).darkened(0.4), 0.9))
	var floor_shape := CollisionShape3D.new()
	var floor_cyl := CylinderShape3D.new()
	floor_cyl.radius = ROOM_RADIUS
	floor_cyl.height = 0.4
	floor_shape.shape = floor_cyl
	floor_shape.position = Vector3(0, -0.2, 0)
	body.add_child(floor_shape)
	# Railing: collision ring, posts and two rails.
	var chord := TAU * (ROOM_RADIUS + 0.5) / 24.0 + 0.2
	for i in 24:
		var a := TAU * float(i) / 24.0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(chord, 3.0, 1.0)
		shape.shape = box
		shape.position = Vector3(cos(a), 0.0, sin(a)) * (ROOM_RADIUS + 0.45) + Vector3(0, 1.5, 0)
		shape.rotation.y = -a + PI * 0.5
		body.add_child(shape)
		var post := _box(root, Vector3(0.12, 1.2, 0.12), Vector3(cos(a), 0.0, sin(a)) * (ROOM_RADIUS - 0.2) + Vector3(0, 0.6, 0), steel)
		post.rotation.y = -a
	for h in [1.2, 0.65]:
		var rail := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = ROOM_RADIUS - 0.26
		torus.outer_radius = ROOM_RADIUS - 0.14
		torus.rings = 40
		torus.ring_segments = 4
		torus.material = steel
		rail.mesh = torus
		rail.position = Vector3(0, float(h), 0)
		root.add_child(rail)
	# The lamp: a pedestal, a glass lens that glows at night and a sweeping beam.
	_cyl(root, 1.6, 1.2, Vector3(0, 0.6, 0), dark, 12)
	_cyl(root, 1.7, 0.2, Vector3(0, 1.25, 0), steel, 12)
	var lens := StandardMaterial3D.new()
	lens.albedo_color = Color(1.0, 0.85, 0.5)
	lens.emission_enabled = true
	lens.emission = Color(1.0, 0.8, 0.4)
	lens.emission_energy_multiplier = 0.2
	lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens.albedo_color.a = 0.7
	_deck_lamp.append(lens)
	_cyl(root, 1.2, 2.2, Vector3(0, 2.45, 0), lens, 12)
	_cyl(root, 1.5, 0.2, Vector3(0, 3.65, 0), steel, 12)
	_cyl(root, 0.9, 0.5, Vector3(0, 3.9, 0), dark, 12)
	var sweep := Node3D.new()
	sweep.position = Vector3(0, 2.45, 0)
	root.add_child(sweep)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(1.0, 0.85, 0.45, 0.25)
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_deck_lamp.append(beam_mat)
	for side in [-1.0, 1.0]:
		var beam := _box(sweep, Vector3(0.5, 0.5, 40.0), Vector3(0, 0, side * 21.0), beam_mat)
		beam.rotation.y = PI * 0.5
		beam.position = Vector3(side * 21.0, 0, 0)
	_spinners.append({"node": sweep, "speed": 0.6})
	# Benches facing outwards and a compass rose set into the floor.
	for deg in [30.0, 150.0, 210.0]:
		var pos := _polar(8.2, deg)
		var yaw := _yaw_in(pos)
		var bench := _b(root, Vector3(2.4, 0.15, 0.6), pos + Vector3(0, 0.5, 0), Color(0.45, 0.32, 0.2), 0.0, true, yaw)
		bench.name = "Bench"
		_b(root, Vector3(2.4, 0.5, 0.1), pos + Vector3(0, 0.8, 0) + Vector3(sin(yaw), 0, cos(yaw)) * -0.28, Color(0.4, 0.28, 0.18), 0.0, false, yaw)
		_b(root, Vector3(0.1, 0.5, 0.5), pos + Vector3(0, 0.25, 0), Color(0.2, 0.2, 0.24), 0.0, false, yaw)
	for k in 4:
		var rose := _b(root, Vector3(0.3, 0.02, 7.0), Vector3(0, 0.03, 0), Color(0.3, 0.88, 1.0).darkened(0.3), 0.7)
		rose.rotation.y = PI * 0.25 * float(k)
	_label(root, "N", Vector3(0, 0.05, -5.2), 64, 0.02, Color(1, 1, 1, 0.7)).rotation_degrees = Vector3(-90, 0, 0)
	_omni(root, Vector3(0, 5.0, 0), Color(0.9, 0.95, 1.0), 0.6, 18.0)
	_label(root, "OBSERVATION DECK", Vector3(0, 2.0, -9.4), 48, 0.01, Color(0.75, 0.9, 1.0))
	_build_view(root)
	# Sun and sky for the open air.
	_deck_sun = DirectionalLight3D.new()
	root.add_child(_deck_sun)
	_env_deck = Environment.new()
	_deck_sky = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _deck_sky
	_env_deck.background_mode = Environment.BG_SKY
	_env_deck.sky = sky
	_env_deck.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env_deck.fog_enabled = true
	_env_deck.fog_density = 0.0035
	_env_deck.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	InteriorKit.polish_env(_env_deck)


## The grounds seen from far above: the tower below, ground, fence ring, stands and trees.
func _build_view(root: Node3D) -> void:
	var ground_y := -120.1
	var ground := _cyl(root, 2600.0, 0.4, Vector3(0, ground_y - 0.2, 0), _mat(Color(0.2, 0.36, 0.2)), 24)
	ground.name = "FarGround"
	# The tower wall under the deck, with red bands.
	var tower := MeshInstance3D.new()
	var tower_mesh := CylinderMesh.new()
	tower_mesh.top_radius = ROOM_RADIUS + 0.6
	tower_mesh.bottom_radius = ROOM_RADIUS + 3.2
	tower_mesh.height = -ground_y - 0.25
	tower_mesh.radial_segments = 24
	tower_mesh.rings = 1
	tower_mesh.material = _mat(Color(0.85, 0.88, 0.92), 0.0, 0.2)
	tower.mesh = tower_mesh
	tower.position = Vector3(0, -0.25 + ground_y * 0.5 + 0.125, 0)
	root.add_child(tower)
	var depth_total := -ground_y - 0.25
	for k in 5:
		var d := 10.0 + 22.0 * float(k)
		var r := lerpf(ROOM_RADIUS + 0.6, ROOM_RADIUS + 3.2, d / depth_total) + 0.06
		_cyl(root, r, 6.0, Vector3(0, -0.25 - d, 0), _mat(Color(0.8, 0.2, 0.18)), 24)
	var y := ground_y + 0.08
	# Fence ring.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = FAR_FENCE_R - 0.5
	torus.outer_radius = FAR_FENCE_R + 0.5
	torus.rings = 64
	torus.ring_segments = 3
	torus.material = _mat(Color(0.3, 0.88, 1.0).darkened(0.35), 0.8)
	ring.mesh = torus
	ring.position = Vector3(14.0, y + 0.3, 0.0)
	root.add_child(ring)
	# Aircraft stand, motor pool and freight depot.
	_b(root, Vector3(52.0, 0.2, 8.0), Vector3(28.0, y, 20.0), Color(0.2, 0.24, 0.3))
	_b(root, Vector3(56.0, 0.2, 14.0), Vector3(32.5, y, -22.0), Color(0.12, 0.14, 0.17))
	_b(root, Vector3(40.0, 0.2, 34.0), Vector3(-42.0, y, 25.0), Color(0.22, 0.26, 0.32))
	_b(root, Vector3(2.0, 3.0, 2.0), Vector3(84.0, y + 1.5, -53.3), Color(0.3, 0.88, 1.0), 1.0)
	# Trees: one draw call.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 2.2
	cone.height = 7.0
	cone.radial_segments = 6
	cone.rings = 1
	cone.material = _mat(Color(0.2, 0.5, 0.25))
	multi.mesh = cone
	multi.instance_count = 160
	for i in 160:
		var a := rng.randf() * TAU
		var dist := rng.randf_range(110.0, 420.0)
		var pos2 := Vector3(cos(a) * dist, y + 3.5, sin(a) * dist)
		var sc := rng.randf_range(0.8, 1.7)
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), pos2))
	var trees := MultiMeshInstance3D.new()
	trees.multimesh = multi
	root.add_child(trees)


func _refresh_deck_sky() -> void:
	if _deck_sky == null:
		return
	var t := GameManager.day_time
	var h := sin(deg_to_rad((t - 0.25) * 360.0))
	var day := smoothstep(-0.15, 0.35, h)
	var night := 1.0 - day
	var dusk := clampf(1.0 - absf(h) * 4.0, 0.0, 1.0) * 0.85
	var top: Color = WorldEnv.NIGHT_TOP.lerp(WorldEnv.DAY_TOP, day).lerp(WorldEnv.DUSK_TOP, dusk)
	var horizon: Color = WorldEnv.NIGHT_HORIZON.lerp(WorldEnv.DAY_HORIZON, day).lerp(WorldEnv.DUSK_HORIZON, dusk)
	_deck_sky.sky_top_color = top
	_deck_sky.sky_horizon_color = horizon
	_deck_sky.ground_horizon_color = horizon
	_deck_sky.ground_bottom_color = horizon.darkened(0.5)
	_env_deck.fog_light_color = horizon
	_env_deck.ambient_light_color = Color(0.25, 0.3, 0.55).lerp(Color(0.85, 0.9, 1.0), day)
	_env_deck.ambient_light_energy = lerpf(0.5, 0.9, day)
	_deck_sun.rotation_degrees = Vector3(-(t - 0.25) * 360.0 if h >= 0.0 else -((t - 0.25) * 360.0 + 180.0), 30.0, 0.0)
	_deck_sun.light_energy = lerpf(0.25, 1.1, day)
	_deck_sun.light_color = Color(1.0, 0.96, 0.86).lerp(Color(0.6, 0.7, 1.0), night)
	# The lamp glows (and its beam shows) at night.
	_env_deck.fog_enabled = Quality.fog
	_deck_sun.shadow_enabled = Quality.shadows
	var lens: StandardMaterial3D = _deck_lamp[0]
	lens.emission_energy_multiplier = lerpf(0.2, 3.0, night)
	var beam: StandardMaterial3D = _deck_lamp[1]
	beam.albedo_color.a = lerpf(0.0, 0.3, night)


# --- Stations ---

func _define_stations() -> void:
	_stations = []
	for f in FLOORS:
		_stations.append({"id": "lift%d" % f, "floor": f, "label": "Elevator", "icon": "base", "style": "lift", "action": _open_elevator})
	var top := [
		{"id": "missions", "label": "Missions", "icon": "missions", "action": func(): _go("res://scenes/missions/mission_select.tscn")},
		{"id": "market", "label": "Market (trade with colonies)", "icon": "market", "action": func(): _go("res://scenes/ui/market.tscn")},
		{"id": "loans", "label": "Loans", "icon": "qubit", "action": func(): _go("res://scenes/ui/loans.tscn")},
		{"id": "armoury", "label": "Armoury", "icon": "armoury", "action": func(): _go("res://scenes/ui/armoury.tscn")},
		{"id": "ranks", "label": "Ranks", "icon": "rank", "action": _show_ranks},
		{"id": "radio", "label": "Radio log", "icon": "radio", "action": _open_radio_log},
		{"id": "colonies", "label": "Colonies", "icon": "colonies", "action": _open_colonies},
		{"id": "hangar", "label": "Hangar and defence", "icon": "jet", "action": func(): _go("res://scenes/base/base_defence.tscn")},
		{"id": "audio", "label": "Audio", "icon": "audio", "action": func(): _open_overlay(AudioPanel.new())},
		{"id": "menu", "label": "Command desk (save, menu)", "icon": "base", "action": func(): _go("res://scenes/levels/main.tscn")},
	]
	if GameManager.can_make_final_choice():
		top.insert(0, {"id": "final", "label": "FINAL TRANSMISSION", "icon": "core", "action": _open_final})
	for s in top:
		s["floor"] = 1
		_stations.append(s)
	_stations.append({"id": "scope", "floor": 0, "label": "Telescope (look out over the world)", "icon": "colonies", "action": func(): _go("res://scenes/base/telescope_view.tscn")})
	_stations.append({"id": "bunk", "floor": 3, "label": "Bunk (rest and save)", "icon": "base", "action": _rest})
	_stations.append({"id": "repair", "floor": 7, "label": "Repair bay", "icon": "armoury", "action": _open_repair})
	_stations.append({"id": "exit", "floor": 7, "label": "Door to the grounds", "icon": "jet", "style": "door", "action": _exit_to_grounds})
	_stations.append({"id": "council", "floor": 2, "label": "Council table (hold a meeting)", "icon": "radio", "action": _open_council})
	_stations.append({"id": "ward", "floor": 6, "label": "Ward round (wounded soldiers)", "icon": "base", "action": _ward_round})
	_stations.append({"id": "treat", "floor": 6, "label": "Treatment bay (check-up)", "icon": "base", "action": _treat})
	_stations.append({"id": "labterm", "floor": 12, "label": "Lab terminal (experiment log)", "icon": "radio", "action": _lab_terminal})
	_stations.append({"id": "board", "floor": 8, "label": "Classroom board (today's lesson)", "icon": "radio", "action": _lesson})
	_stations.append({"id": "archive", "floor": 9, "label": "Archive terminal (history)", "icon": "radio", "action": _archive})
	_stations.append({"id": "range", "floor": 11, "label": "Range console (drill: 30 qubits)", "icon": "armoury", "action": _train})
	_stations.append({"id": "reactorctl", "floor": 13, "label": "Reactor controls", "icon": "core", "action": _open_repair})
	_stations.append({"id": "mess", "floor": 5, "label": "Serving hatch (a hot meal)", "icon": "base", "action": _mess_meal})
	_stations.append({"id": "armoury", "floor": 10, "label": "Weapon racks (open the Armoury)", "icon": "armoury", "action": _armoury_open})
	_stations.append({"id": "vault", "floor": 10, "label": "Vault console (inventory)", "icon": "radio", "action": _armoury_open})
	_stations.append({"id": "tradenet", "floor": SERVER_FLOOR, "label": "Trade network (live market)", "icon": "market", "action": func(): _go("res://scenes/ui/market.tscn")})
	_stations.append({"id": "character", "floor": ROOM_FLOOR, "label": "Character (your desk machine)", "icon": "rank", "style": "desk", "fixed_angle": 225.0, "action": func(): _open_overlay(CharacterPanel.new())})
	_stations.append({"id": "settings", "floor": ROOM_FLOOR, "label": "Settings and controls terminal", "icon": "audio", "action": func(): _open_overlay(AudioPanel.new())})
	_stations.append({"id": "cheats", "floor": ROOM_FLOOR, "label": "Cheats and sandbox console", "icon": "armoury", "action": func(): _open_room("cheats")})
	_stations.append({"id": "saves", "floor": ROOM_FLOOR, "label": "Save, load and missions", "icon": "missions", "action": func(): _open_room("saves")})
	_stations.append({"id": "plaza", "floor": 17, "label": "Commons board (colony news)", "icon": "radio", "action": _plaza_board})
	_stations.append({"id": "cafe", "floor": 17, "label": "Cafe counter", "icon": "base", "action": func(): _flavour("shop")})
	_stations.append({"id": "worship", "floor": 18, "label": "Take a quiet moment", "icon": "base", "action": func(): _flavour("worship")})
	_stations.append({"id": "memorial", "floor": 18, "label": "Memorial Book", "icon": "colonies", "action": _memorial_book})
	_stations.append({"id": "gym", "floor": 19, "label": "Weights", "icon": "armoury", "action": func(): _flavour("gym")})
	_stations.append({"id": "film", "floor": 20, "label": "Projector (tonight's film)", "icon": "radio", "action": func(): _flavour("film")})
	_stations.append({"id": "arcade", "floor": 20, "label": "Arcade cabinet", "icon": "missions", "action": func(): _flavour("arcade")})
	_stations.append({"id": "farm", "floor": 21, "label": "Hydroponic controls", "icon": "base", "action": func(): _flavour("farm")})
	_stations.append({"id": "depot", "floor": 22, "label": "Supply manifest (market)", "icon": "market", "action": func(): _go("res://scenes/ui/market.tscn")})
	_stations.append({"id": "cams", "floor": 23, "label": "Security board", "icon": "radio", "action": func(): _flavour("cams")})
	_stations.append({"id": "util", "floor": 24, "label": "Utilities panel", "icon": "core", "action": func(): _flavour("util")})
	_stations.append({"id": "coreterm", "floor": CORE_FLOOR, "label": "Core terminal", "icon": "core", "action": _open_repair})


## Angle in degrees of each station on its floor: the elevator first, then evenly round.
func _floor_station_angle(f: int, index_in_floor: int, count: int) -> float:
	return LIFT_ANGLE + 360.0 * float(index_in_floor) / float(count)


## Keeps a console out of the lane in front of a doorway (east = 0 degrees, west = 180).
func _away_from_doors(f: int, deg: float) -> float:
	if f == 0 or not _is_underground(f):
		return deg
	var sides := _wing_sides(f)
	var out := deg
	for side in ["E", "W"]:
		if not bool(sides[side]):
			continue
		var a := 0.0 if side == "E" else 180.0
		var diff := wrapf(out - a, -180.0, 180.0)
		if absf(diff) < 28.0:
			out = a + (30.0 if diff >= 0.0 else -30.0)
	return fposmod(out, 360.0)


func _build_stations() -> void:
	for f in FLOORS:
		var here: Array = []
		for s in _stations:
			if int(s["floor"]) == f:
				here.append(s)
		var spread := 0
		for s in here:
			if not s.has("fixed_angle"):
				spread += 1
		var root: Node3D = _roots[f]
		var slot := 0
		for k in here.size():
			var s: Dictionary = here[k]
			var deg := 0.0
			if s.has("fixed_angle"):
				deg = float(s["fixed_angle"])
			else:
				deg = _floor_station_angle(f, slot, spread)
				slot += 1
				deg = _away_from_doors(f, deg)
			var local := _polar(CONSOLE_RADIUS, deg)
			s["pos"] = root.position + local
			s["angle"] = deg
			var node := Node3D.new()
			node.position = local
			node.rotation.y = _yaw_in(local)
			root.add_child(node)
			match str(s.get("style", "console")):
				"lift":
					_build_lift(node)
				"door":
					_build_door(node, s)
				"desk":
					pass
				_:
					_build_console(node, s)


func _build_console(root: Node3D, s: Dictionary) -> void:
	_b(root, Vector3(2.0, 1.0, 0.8), Vector3(0, 0.5, 0), Color(0.1, 0.16, 0.24), 0.0, true)
	_box(root, Vector3(1.9, 0.08, 0.9), Vector3(0, 1.02, 0), _mat(ACCENT, 1.2))
	_box(root, Vector3(1.7, 0.95, 0.07), Vector3(0, 1.65, -0.25), _mat(Color(0.05, 0.25, 0.35), 1.1))
	var sprite := Sprite3D.new()
	sprite.texture = Icons.get_icon(s["icon"])
	sprite.pixel_size = 0.012
	sprite.position = Vector3(0, 1.68, -0.2)
	sprite.modulate = Color(0.85, 1.0, 1.0)
	sprite.shaded = false
	root.add_child(sprite)
	_label(root, s["label"], Vector3(0, 2.45, -0.2), 40, 0.0065)


func _build_lift(root: Node3D) -> void:
	_b(root, Vector3(3.2, 3.6, 0.5), Vector3(0, 1.8, -0.7), Color(0.12, 0.17, 0.24), 0.0, true)
	_box(root, Vector3(2.4, 3.0, 0.1), Vector3(0, 1.5, -0.4), _mat(Color(0.55, 0.6, 0.68), 0.0, 0.7))
	_box(root, Vector3(0.05, 3.0, 0.12), Vector3(0, 1.5, -0.38), _mat(Color(0.1, 0.12, 0.16)))
	_box(root, Vector3(3.0, 0.1, 0.12), Vector3(0, 3.35, -0.38), _mat(ACCENT, 1.5))
	_box(root, Vector3(0.3, 0.45, 0.1), Vector3(1.9, 1.3, -0.4), _mat(Color(0.05, 0.25, 0.35), 1.4))
	_label(root, "ELEVATOR", Vector3(0, 3.9, -0.4), 44, 0.008, ACCENT)


func _build_door(root: Node3D, s: Dictionary) -> void:
	var green := Color(0.35, 1.0, 0.55)
	_b(root, Vector3(3.6, 3.8, 0.5), Vector3(0, 1.9, -0.7), Color(0.14, 0.2, 0.17), 0.0, true)
	_box(root, Vector3(2.8, 3.2, 0.1), Vector3(0, 1.6, -0.4), _mat(green.darkened(0.4), 0.7))
	_box(root, Vector3(0.08, 3.2, 0.12), Vector3(0, 1.6, -0.36), _mat(Color(0.05, 0.1, 0.08)))
	_box(root, Vector3(3.2, 0.12, 0.14), Vector3(0, 3.35, -0.36), _mat(green, 1.6))
	_label(root, "AIRLOCK", Vector3(0, 4.05, -0.4), 44, 0.008, green)
	_label(root, str(s["label"]), Vector3(0, 0.3, 0.1), 32, 0.006, green)


# --- Floor 1: Command Centre ---

func _furnish_command(root: Node3D) -> void:
	var gaps := [15, 45, 75, 105, 135, 165, 195, 225, 255, 285, 315, 345]
	# Holo-map table in the middle with a small pulsing core hologram.
	_c(root, 1.7, 0.2, Vector3(0, 0.1, 0), Color(0.08, 0.12, 0.18), 0.0, false, 24)
	_c(root, 1.3, 0.9, Vector3(0, 0.55, 0), Color(0.1, 0.16, 0.24), 0.0, true, 24)
	_c(root, 1.45, 0.08, Vector3(0, 1.02, 0), ACCENT, 1.3, false, 24)
	var map := _c(root, 1.1, 0.03, Vector3(0, 1.1, 0), Color(0.1, 0.45, 0.6), 0.9, false, 24)
	_spinners.append({"node": map, "speed": 0.15})
	var holo_ring := _c(root, 0.95, 0.04, Vector3(0, 1.9, 0), ACCENT, 1.2, false, 24)
	_spinners.append({"node": holo_ring, "speed": 1.4, "core": true})
	var core_mat_own := StandardMaterial3D.new()
	core_mat_own.albedo_color = AMBER
	core_mat_own.emission_enabled = true
	core_mat_own.emission = AMBER
	core_mat_own.emission_energy_multiplier = 2.0
	_core_mats.append(core_mat_own)
	var sphere := MeshInstance3D.new()
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = 0.35
	sphere_mesh.height = 0.7
	sphere_mesh.radial_segments = 14
	sphere_mesh.rings = 7
	sphere_mesh.material = core_mat_own
	sphere.mesh = sphere_mesh
	sphere.position = Vector3(0, 1.9, 0)
	root.add_child(sphere)
	_core_lights.append(_omni(root, Vector3(0, 2.2, 0), AMBER, 1.2, 10.0))
	_label(root, "COASTAL MAP", Vector3(0, 2.6, 0), 36, 0.007, ACCENT).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# The big status screen: three panels curving round the south wall.
	_screen = {}
	var panel_names := ["lighthouse", "occupants", "fleet"]
	for k in 3:
		var deg := 90.0 + (k - 1) * 14.0
		var pos := _polar(9.65, deg, 4.7)
		var node := Node3D.new()
		node.position = pos
		node.rotation.y = _yaw_in(Vector3(pos.x, 0, pos.z))
		root.add_child(node)
		_b(node, Vector3(2.5, 3.1, 0.12), Vector3(0, 0, -0.08), Color(0.05, 0.08, 0.12), 0.0)
		_box(node, Vector3(2.38, 2.98, 0.04), Vector3(0, 0, -0.01), _mat(Color(0.03, 0.14, 0.2), 0.8))
		_box(node, Vector3(2.5, 0.06, 0.14), Vector3(0, 1.58, -0.04), _mat(ACCENT, 1.4))
		var text := _label(node, "", Vector3(-1.08, 1.35, 0.03), 34, 0.0055)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		text.outline_size = 4
		_screen[panel_names[k]] = {"text": text, "node": node}
	# Two health bars on the lighthouse panel.
	for bar_name in ["base", "core"]:
		var y := -0.15 if bar_name == "base" else -0.85
		var node: Node3D = _screen["lighthouse"]["node"]
		_box(node, Vector3(2.0, 0.2, 0.03), Vector3(0, y, 0.0), _mat(Color(0.08, 0.12, 0.16)))
		var fill_mat := StandardMaterial3D.new()
		fill_mat.emission_enabled = true
		fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var fill := _box(node, Vector3(1.0, 0.16, 0.04), Vector3(0, y, 0.015), fill_mat)
		_screen[bar_name] = {"fill": fill, "mat": fill_mat}

	# Desks with chairs in some gaps between the consoles, plants and banners in the rest.
	var desk_gaps := [195, 225, 345, 315]
	for deg in gaps:
		var pos := _polar(7.2, deg)
		if deg in desk_gaps:
			var desk := Node3D.new()
			desk.position = pos
			desk.rotation.y = _yaw_in(pos)
			root.add_child(desk)
			_b(desk, Vector3(1.6, 0.08, 0.8), Vector3(0, 0.78, 0), Color(0.18, 0.22, 0.28), 0.0, false)
			_b(desk, Vector3(1.5, 0.78, 0.7), Vector3(0, 0.39, 0), Color(0.12, 0.16, 0.22), 0.0, true)
			_b(desk, Vector3(0.7, 0.45, 0.05), Vector3(0, 1.12, -0.2), Color(0.1, 0.5, 0.7), 1.0)
			_b(desk, Vector3(0.5, 0.06, 0.4), Vector3(0.0, 0.83, 0.12), Color(0.2, 0.3, 0.4), 0.4)
			_b(desk, Vector3(0.5, 0.05, 0.5), Vector3(0, 0.5, 0.95), Color(0.15, 0.2, 0.3), 0.0)
			_b(desk, Vector3(0.5, 0.5, 0.06), Vector3(0, 0.78, 1.2), Color(0.15, 0.2, 0.3), 0.0)
		else:
			_plant(root, _polar(9.2, deg))
		var wa := deg_to_rad(deg)
		if deg not in [75, 105]:
			# The Command Centre is underground, so its walls are square: hang banners on them.
			var dir := Vector2(cos(wa), sin(wa))
			var reach := minf(RECT_HALF_X / maxf(absf(dir.x), 0.001), RECT_HALF_Z / maxf(absf(dir.y), 0.001))
			var on_z_wall := RECT_HALF_Z / maxf(absf(dir.y), 0.001) < RECT_HALF_X / maxf(absf(dir.x), 0.001)
			var wall_pos := Vector3(dir.x, 0.0, dir.y) * (reach - 0.12) + Vector3(0, 5.6, 0)
			var banner := _b(root, Vector3(0.9, 2.0, 0.05), wall_pos, Color(0.08, 0.2, 0.3), 0.3)
			var stripe := _b(root, Vector3(0.12, 1.8, 0.06), Vector3(dir.x, 0.0, dir.y) * (reach - 0.16) + Vector3(0, 5.6, 0), ACCENT, 1.2)
			if not on_z_wall:
				banner.rotation.y = PI * 0.5
				stripe.rotation.y = PI * 0.5


func _plant(root: Node3D, pos: Vector3) -> void:
	InteriorKit.plant(_holder(root, pos))


# --- Floor 3: Family quarters ---

func _furnish_family(root: Node3D) -> void:
	# Big warm rug, sofa, armchairs and a low table.
	_c(root, 3.4, 0.03, Vector3(0, 0.02, 0), Color(0.55, 0.22, 0.2), 0.0, false, 28)
	_c(root, 2.6, 0.035, Vector3(0, 0.03, 0), Color(0.78, 0.55, 0.3), 0.0, false, 28)
	_c(root, 0.85, 0.4, Vector3(0, 0.2, 0), Color(0.4, 0.28, 0.2), 0.0, true, 14)
	_c(root, 0.9, 0.04, Vector3(0, 0.42, 0), Color(0.55, 0.4, 0.28), 0.0, false, 14)
	_sofa(root, _polar(2.4, 90.0))
	_sofa(root, _polar(2.4, 180.0), 0.7)
	for deg in [20.0, 340.0]:
		var pos := _polar(2.3, deg)
		var chair := Node3D.new()
		chair.position = pos
		chair.rotation.y = _yaw_in(pos)
		root.add_child(chair)
		_b(chair, Vector3(0.9, 0.5, 0.9), Vector3(0, 0.25, 0), Color(0.5, 0.3, 0.25), 0.0, true)
		_b(chair, Vector3(0.9, 0.6, 0.2), Vector3(0, 0.75, -0.4), Color(0.5, 0.3, 0.25))
	# Bunk beds round the wall, a few shelves and a toy corner.
	for deg in [0.0, 40.0, 140.0, 180.0, 220.0]:
		var pos := _polar(8.55, deg)
		var bed := Node3D.new()
		bed.position = pos
		bed.rotation.y = _yaw_in(pos)
		root.add_child(bed)
		_b(bed, Vector3(1.2, 0.35, 2.2), Vector3(0, 0.35, 0), Color(0.7, 0.35, 0.3), 0.0, true)
		_b(bed, Vector3(1.1, 0.12, 1.6), Vector3(0, 0.6, 0.25), Color(0.9, 0.85, 0.75))
		_b(bed, Vector3(1.0, 0.15, 0.4), Vector3(0, 0.66, -0.75), Color(0.95, 0.95, 0.95))
		_b(bed, Vector3(1.2, 0.12, 2.2), Vector3(0, 1.6, 0), Color(0.7, 0.35, 0.3))
		_b(bed, Vector3(1.1, 0.12, 1.6), Vector3(0, 1.72, 0.25), Color(0.6, 0.75, 0.9))
		for corner in [Vector2(-0.55, -1.0), Vector2(0.55, -1.0), Vector2(-0.55, 1.0), Vector2(0.55, 1.0)]:
			_b(bed, Vector3(0.08, 1.7, 0.08), Vector3(corner.x, 0.85, corner.y), Color(0.3, 0.2, 0.15))
	for deg in [320.0, 100.0]:
		var pos := _polar(9.3, deg)
		var shelf := Node3D.new()
		shelf.position = pos
		shelf.rotation.y = _yaw_in(pos)
		root.add_child(shelf)
		_b(shelf, Vector3(2.0, 2.4, 0.4), Vector3(0, 1.2, 0), Color(0.35, 0.24, 0.18), 0.0, true)
		for row in 4:
			for col in 5:
				_b(shelf, Vector3(0.28, 0.35, 0.3), Vector3(-0.8 + col * 0.4, 0.4 + row * 0.55, 0.05), Color.from_hsv(randf(), 0.5, 0.8))
	# Toy box and blocks.
	var toys := _polar(7.4, 300.0)
	_b(root, Vector3(0.8, 0.5, 0.5), toys + Vector3(0, 0.25, 0), Color(0.9, 0.5, 0.2), 0.0, true)
	for i in 4:
		_b(root, Vector3(0.22, 0.22, 0.22), toys + Vector3(0.6 + i * 0.28, 0.11, randf_range(-0.3, 0.3)), Color.from_hsv(randf(), 0.7, 0.9), 0.0, false, randf() * TAU)
	_build_cots(root)
	_plant(root, _polar(9.2, 280.0))
	_plant(root, _polar(9.2, 255.0))
	_label(root, "HOME", Vector3(0, 4.6, 9.5), 60, 0.012, Color(1.0, 0.8, 0.55)).rotation.y = PI


## Cots rolled out in a ring at night, one per sleeper. Hidden by day.
func _build_cots(root: Node3D) -> void:
	_cot_root = Node3D.new()
	_cot_root.visible = false
	root.add_child(_cot_root)
	for i in COT_COUNT:
		var deg := LIFT_ANGLE + 14.0 + float(i) * 8.4
		var pos := _polar(5.6, deg)
		var out := Vector3(pos.x, 0.0, pos.z).normalized()
		var cot := Node3D.new()
		cot.position = pos
		cot.rotation.y = atan2(out.x, out.z)
		_cot_root.add_child(cot)
		InteriorKit.cot(cot, Color(0.75, 0.45, 0.35))
		_cots.append(cot)


func _sofa(root: Node3D, pos: Vector3, length: float = 1.0) -> void:
	var holder := _holder(root, pos, _yaw_in(pos))
	InteriorKit.sofa(holder, length, Color(0.3, 0.45, 0.55))
	for side in [-1.0, 1.0]:
		_register_seat(holder, Vector3((2.6 * length + 0.4) * 0.25 * side, 0, 0.1), Vector3(0, 0, 1), "sofa")


# --- Floor 4: Galley and garden ---

func _furnish_galley(root: Node3D) -> void:
	# Long dining table with stools.
	_b(root, Vector3(5.6, 0.12, 1.4), Vector3(0, 0.82, 0), Color(0.55, 0.4, 0.28))
	_b(root, Vector3(5.2, 0.8, 1.0), Vector3(0, 0.4, 0), Color(0.35, 0.25, 0.18), 0.0, true)
	for i in 4:
		for side in [-1.0, 1.0]:
			_c(root, 0.25, 0.5, Vector3(-2.0 + i * 1.3, 0.25, side * 1.1), Color(0.6, 0.45, 0.3), 0.0, false, 10)
	for i in 3:
		_c(root, 0.2, 0.05, Vector3(-1.5 + i * 1.5, 0.9, 0.0), Color(0.9, 0.9, 0.85), 0.0, false, 12)
		_c(root, 0.07, 0.3, Vector3(-1.5 + i * 1.5, 1.05, 0.3), Color(0.9, 0.3, 0.2), 0.0, false, 8)
	# Kitchen counters, stove with glowing rings, hood and a fridge along the wall.
	for deg in [0.0, 14.0, 28.0, 42.0, 56.0, 70.0]:
		var pos := _polar(8.9, deg)
		var counter := Node3D.new()
		counter.position = pos
		counter.rotation.y = _yaw_in(pos)
		root.add_child(counter)
		_b(counter, Vector3(1.7, 0.95, 0.8), Vector3(0, 0.48, 0), Color(0.75, 0.75, 0.72), 0.0, true)
		_b(counter, Vector3(1.75, 0.06, 0.85), Vector3(0, 0.98, 0), Color(0.3, 0.3, 0.32))
		if deg == 28.0 or deg == 42.0:
			for bx in [-0.4, 0.4]:
				_c(counter, 0.22, 0.03, Vector3(bx, 1.03, 0.0), Color(1.0, 0.45, 0.2), 1.4, false, 10)
			_b(counter, Vector3(1.4, 0.5, 0.6), Vector3(0, 2.3, -0.1), Color(0.4, 0.4, 0.44))
		if deg == 70.0:
			_b(counter, Vector3(1.3, 2.0, 0.8), Vector3(0, 1.0, 0), Color(0.85, 0.88, 0.9), 0.0, true)
	# Hydroponic garden: planter troughs with plants under purple grow lights.
	for deg in [120.0, 138.0, 156.0, 174.0, 192.0, 210.0]:
		var pos := _polar(8.7, deg)
		var bed := Node3D.new()
		bed.position = pos
		bed.rotation.y = _yaw_in(pos)
		root.add_child(bed)
		_b(bed, Vector3(1.8, 0.7, 0.9), Vector3(0, 0.35, 0), Color(0.3, 0.32, 0.36), 0.0, true)
		_b(bed, Vector3(1.6, 0.06, 0.7), Vector3(0, 0.72, 0), Color(0.3, 0.2, 0.12))
		for p in 4:
			_blob(bed, 0.26, Vector3(-0.6 + p * 0.4, 0.95, 0), Color(0.2, 0.65 + randf() * 0.2, 0.3))
		_b(bed, Vector3(1.6, 0.06, 0.2), Vector3(0, 2.0, 0.1), Color(0.9, 0.3, 1.0), 1.6)
		_b(bed, Vector3(0.04, 1.3, 0.04), Vector3(-0.7, 1.35, 0.1), Color(0.3, 0.3, 0.35))
		_b(bed, Vector3(0.04, 1.3, 0.04), Vector3(0.7, 1.35, 0.1), Color(0.3, 0.3, 0.35))
	_omni(root, Vector3(_polar(7.0, 165.0).x, 2.4, _polar(7.0, 165.0).z), Color(0.9, 0.35, 1.0), 0.8, 8.0)
	_plant(root, _polar(9.2, 255.0))
	_plant(root, _polar(9.2, 285.0))
	_plant(root, _polar(9.2, 100.0))
	_label(root, "GALLEY AND GARDEN", Vector3(0, 4.6, 9.5), 44, 0.01, Color(0.75, 1.0, 0.7)).rotation.y = PI


# --- Floor 7: Workshop, airlock ---

func _furnish_workshop(root: Node3D) -> void:
	# Engine on a stand with a spinning fan.
	_b(root, Vector3(3.2, 0.5, 1.4), Vector3(0, 0.25, 0), Color(0.18, 0.2, 0.24), 0.0, true)
	var body := _cyl(root, 0.7, 2.6, Vector3(0, 1.2, 0), _mat(Color(0.5, 0.52, 0.58), 0.0, 0.7), 16)
	body.rotation_degrees = Vector3(0, 0, 90)
	var fan := _cyl(root, 0.62, 0.05, Vector3(1.35, 1.2, 0), _mat(Color(0.2, 0.7, 0.9), 0.8), 6)
	fan.rotation_degrees = Vector3(0, 0, 90)
	_spinners.append({"node": fan, "speed": 4.0, "axis": "x"})
	_c(root, 0.5, 0.5, Vector3(-1.5, 1.2, 0), Color(0.9, 0.5, 0.2), 0.6, false, 12).rotation_degrees = Vector3(0, 0, 90)
	# Workbenches with tool racks.
	for deg in [335.0, 350.0, 75.0, 105.0]:
		var pos := _polar(8.7, deg)
		var bench := Node3D.new()
		bench.position = pos
		bench.rotation.y = _yaw_in(pos)
		root.add_child(bench)
		_b(bench, Vector3(2.0, 0.95, 0.9), Vector3(0, 0.48, 0), Color(0.3, 0.32, 0.36), 0.0, true)
		_b(bench, Vector3(2.0, 0.06, 0.95), Vector3(0, 0.98, 0), Color(0.55, 0.4, 0.25))
		_b(bench, Vector3(1.9, 1.1, 0.08), Vector3(0, 1.8, -0.4), Color(0.2, 0.22, 0.26))
		for t in 5:
			_b(bench, Vector3(0.08, 0.5, 0.06), Vector3(-0.7 + t * 0.35, 1.8, -0.33), Color.from_hsv(0.08 + t * 0.05, 0.7, 0.9), 0.3)
	# Barrels and crates.
	for deg in [0.0, 5.0, 10.0]:
		_c(root, 0.35, 0.9, _polar(8.9, deg) + Vector3(0, 0.45, 0), Color(0.8, 0.45, 0.15), 0.0, true, 10)
	_b(root, Vector3(1.0, 1.0, 1.0), _polar(9.0, 55.0) + Vector3(0, 0.5, 0), Color(0.4, 0.34, 0.25), 0.0, true)
	# Medbay: two white beds with curtains and a red cross.
	for deg in [190.0, 215.0]:
		var pos := _polar(8.3, deg)
		var bed := Node3D.new()
		bed.position = pos
		bed.rotation.y = _yaw_in(pos)
		root.add_child(bed)
		_b(bed, Vector3(1.0, 0.5, 2.0), Vector3(0, 0.45, 0), Color(0.9, 0.92, 0.95), 0.0, true)
		_b(bed, Vector3(0.9, 0.1, 0.5), Vector3(0, 0.75, -0.7), Color(1, 1, 1))
		_b(bed, Vector3(0.05, 1.8, 1.2), Vector3(0.65, 1.0, 0.2), Color(0.5, 0.8, 0.85))
	var cross_pos := _polar(9.8, 202.0)
	var cross := Node3D.new()
	cross.position = Vector3(cross_pos.x, 4.2, cross_pos.z)
	cross.rotation.y = _yaw_in(cross_pos)
	root.add_child(cross)
	_b(cross, Vector3(0.9, 0.3, 0.06), Vector3.ZERO, Color(1.0, 0.2, 0.2), 1.6)
	_b(cross, Vector3(0.3, 0.9, 0.06), Vector3.ZERO, Color(1.0, 0.2, 0.2), 1.6)
	_label(root, "MEDBAY", Vector3(_polar(9.7, 202.0).x, 3.4, _polar(9.7, 202.0).z), 36, 0.008, Color(1.0, 0.5, 0.5)).rotation.y = _yaw_in(_polar(9.7, 202.0))
	_workshop_extras(root)


## The rest of the workshop and the airlock: hazard-striped floor, suit lockers, warning beacons,
## a hoist rail with a hanging engine block, a welding bay with a flickering arc, a half-built
## drone on a lift, tool wall, parts bins, cable drums, pipes and a pressure gauge board.
func _workshop_extras(root: Node3D) -> void:
	# Hazard stripes on the floor in front of the airlock door (it sits at 150 degrees).
	for k in 15:
		var deg := 150.0 - 14.0 + 2.0 * float(k)
		var p := _polar(7.0, deg, 0.04)
		var stripe := Color(0.95, 0.75, 0.1) if k % 2 == 0 else Color(0.08, 0.08, 0.09)
		_b(root, Vector3(2.2, 0.02, 0.7), p, stripe, 0.0, false, -deg_to_rad(deg))
	# Two rotating warning beacons either side of the door.
	for side in [-1.0, 1.0]:
		var bp := _polar(9.4, 150.0 + float(side) * 9.0)
		var beacon := Node3D.new()
		beacon.position = Vector3(bp.x, 4.4, bp.z)
		root.add_child(beacon)
		_c(beacon, 0.18, 0.4, Vector3.ZERO, Color(1.0, 0.45, 0.1), 2.0, false, 8)
		var arm := Node3D.new()
		beacon.add_child(arm)
		_b(arm, Vector3(0.9, 0.06, 0.06), Vector3.ZERO, Color(1.0, 0.7, 0.2), 2.5)
		_spinners.append({"node": arm, "speed": 5.0, "axis": "y"})
	# Suit lockers beside the airlock with helmets in the open doors.
	for deg in [118.0, 128.0, 172.0, 182.0]:
		var lp := _polar(9.45, deg)
		var locker := Node3D.new()
		locker.position = lp
		locker.rotation.y = _yaw_in(lp)
		root.add_child(locker)
		_b(locker, Vector3(0.8, 2.2, 0.6), Vector3(0, 1.1, 0), Color(0.22, 0.3, 0.36), 0.0, true)
		_b(locker, Vector3(0.6, 1.8, 0.04), Vector3(0, 1.1, 0.32), Color(0.35, 0.45, 0.55))
		_blob(locker, 0.2, Vector3(0, 1.7, 0.4), Color(0.85, 0.9, 0.95))
		_box(locker, Vector3(0.28, 0.14, 0.05), Vector3(0, 1.72, 0.58), _off_mat(Color(0.3, 0.8, 1.0), 1.4))
		_b(locker, Vector3(0.4, 0.7, 0.2), Vector3(0, 1.0, 0.4), Color(0.9, 0.5, 0.15))
	# Airlock warning sign and a pressure gauge board.
	var sign_pos := _polar(9.7, 150.0)
	_label(root, "PRESSURE CHECK\nSUIT UP BEFORE EXIT", Vector3(sign_pos.x, 5.2, sign_pos.z), 30, 0.008, Color(1.0, 0.7, 0.3)).rotation.y = _yaw_in(sign_pos)
	for g in 3:
		var gp := _polar(9.75, 150.0 + 4.5 * float(g - 1) + 24.0)
		var gauge := Node3D.new()
		gauge.position = Vector3(gp.x, 3.0, gp.z)
		gauge.rotation.y = _yaw_in(gp)
		root.add_child(gauge)
		_cyl(gauge, 0.4, 0.06, Vector3.ZERO, _mat(Color(0.9, 0.92, 0.95)), 14).rotation_degrees = Vector3(90, 0, 0)
		_b(gauge, Vector3(0.04, 0.3, 0.02), Vector3(0, 0.1, 0.05), Color(0.85, 0.1, 0.1))
	# Overhead hoist rail across the room with a hanging engine block.
	_b(root, Vector3(14.0, 0.2, 0.3), Vector3(0, 5.6, 0), Color(0.9, 0.7, 0.1))
	_b(root, Vector3(0.7, 0.4, 0.7), Vector3(-2.5, 5.3, 0), Color(0.25, 0.27, 0.3))
	_cyl(root, 0.02, 1.8, Vector3(-2.5, 4.3, 0), _mat(Color(0.2, 0.2, 0.22)), 6)
	_b(root, Vector3(0.9, 0.7, 0.9), Vector3(-2.5, 3.2, 0), Color(0.55, 0.57, 0.62), 0.0, false)
	_c(root, 0.2, 0.3, Vector3(-2.5, 3.65, 0), Color(0.95, 0.75, 0.1), 0.0, false, 6)
	# Welding bay: a table, a mask rack, and an arc that flickers.
	var wp := _polar(8.4, 300.0)
	var weld := Node3D.new()
	weld.position = wp
	weld.rotation.y = _yaw_in(wp)
	root.add_child(weld)
	_b(weld, Vector3(2.2, 0.9, 1.0), Vector3(0, 0.45, 0), Color(0.3, 0.3, 0.34), 0.0, true)
	_b(weld, Vector3(2.3, 0.08, 1.1), Vector3(0, 0.94, 0), Color(0.6, 0.6, 0.66))
	_b(weld, Vector3(0.1, 1.0, 0.1), Vector3(0.7, 1.5, 0.0), Color(0.2, 0.2, 0.22))
	var arc := _blob(weld, 0.1, Vector3(0.4, 1.05, 0.0), Color(0.7, 0.9, 1.0))
	arc.scale = Vector3(1.4, 1.4, 1.4)
	_omni(weld, Vector3(0.4, 1.5, 0.3), Color(0.6, 0.85, 1.0), 0.6, 5.0)
	# A half-built drone on a lift pad.
	var dp := _polar(5.5, 215.0)
	_c(root, 0.9, 0.2, dp + Vector3(0, 0.1, 0), Color(0.25, 0.27, 0.3), 0.0, true, 12)
	_c(root, 0.15, 0.7, dp + Vector3(0, 0.55, 0), Color(0.5, 0.52, 0.58), 0.0, false, 8)
	_blob(root, 0.45, dp + Vector3(0, 1.15, 0), Color(0.3, 0.7, 0.85))
	for q in 4:
		var qa := TAU * float(q) / 4.0 + 0.8
		_b(root, Vector3(0.9, 0.05, 0.12), dp + Vector3(cos(qa) * 0.6, 1.15, sin(qa) * 0.6), Color(0.2, 0.22, 0.26), 0.0, false, -qa)
		_c(root, 0.16, 0.04, dp + Vector3(cos(qa) * 1.0, 1.2, sin(qa) * 1.0), Color(0.3, 0.9, 1.0), 1.4, false, 8)
	_blob(root, 0.1, dp + Vector3(0, 1.2, -0.42), Color(1.0, 0.3, 0.2))
	# Tool wall, parts bins, cable drums and pipes round the back.
	for q in 5:
		var tp := _polar(9.7, 40.0 + 7.0 * float(q))
		var tool := Node3D.new()
		tool.position = Vector3(tp.x, 0.0, tp.z)
		tool.rotation.y = _yaw_in(tp)
		root.add_child(tool)
		_b(tool, Vector3(1.3, 0.9, 0.5), Vector3(0, 0.45, 0), Color(0.5, 0.2, 0.2), 0.0, true)
		_b(tool, Vector3(1.2, 0.04, 0.45), Vector3(0, 0.92, 0), Color(0.3, 0.3, 0.33))
		for t in 3:
			_b(tool, Vector3(1.1, 0.04, 0.02), Vector3(0, 0.25 + 0.25 * float(t), 0.26), Color(0.8, 0.8, 0.85))
	for k in 3:
		var cp := _polar(6.8, 80.0 + 14.0 * float(k))
		_c(root, 0.5, 0.6, cp + Vector3(0, 0.3, 0), Color(0.55, 0.38, 0.2), 0.0, true, 12)
		_c(root, 0.52, 0.06, cp + Vector3(0, 0.6, 0), Color(0.3, 0.3, 0.32), 0.0, false, 12)
	_pipe(root, 0.0, 4.9, 6.0, 9.2, 0.12, Color(0.45, 0.5, 0.55))
	_pipe(root, 120.0, 5.2, 6.0, 9.2, 0.12, Color(0.5, 0.45, 0.4))
	_pipe(root, 240.0, 4.6, 6.0, 9.2, 0.12, Color(0.4, 0.5, 0.45), true)


# --- Floor 8: School ---

const LESSONS := [
	"Lesson: the lighthouse lamp is older than the colonies. Its light was the first thing the survivors steered by.",
	"Lesson: numbers. If a ship flies 3 km at 60 metres a second, how long until it arrives? (50 seconds.)",
	"Lesson: the fourteen colonies trade with each other. When one falls, prices everywhere change.",
	"Lesson: stars are suns, far away. Once, people lived under them without being afraid.",
	"Lesson: a quiet voice carries further than a loud one, if everyone is listening.",
	"Lesson: plants turn light into food. That is why Hazel's garden matters as much as the guns.",
	"Lesson: reading. Sarah's rule: one new word every day, and use it before bedtime.",
]
var _lesson_index := 0


func _lesson() -> void:
	_say(LESSONS[_lesson_index % LESSONS.size()], 6.0)
	_lesson_index += 1


func _furnish_school(root: Node3D) -> void:
	# A big blackboard on the wall behind the teacher's console.
	var board_pos := _polar(9.55, 90.0)
	var board := Node3D.new()
	board.position = board_pos
	board.rotation.y = _yaw_in(board_pos)
	root.add_child(board)
	_b(board, Vector3(6.0, 2.6, 0.12), Vector3(0, 2.4, 0), Color(0.06, 0.16, 0.12))
	_b(board, Vector3(6.3, 0.14, 0.2), Vector3(0, 3.75, 0), Color(0.45, 0.3, 0.18))
	_b(board, Vector3(6.3, 0.14, 0.2), Vector3(0, 1.05, 0), Color(0.45, 0.3, 0.18))
	_label(board, "TODAY: READING, NUMBERS, THE STARS", Vector3(0, 2.7, 0.1), 40, 0.007, Color(0.95, 0.95, 0.85))
	_label(board, "2 + 2 = 4", Vector3(-1.8, 1.8, 0.1), 40, 0.007, Color(0.9, 0.9, 0.6))
	# Rows of small desks facing the board.
	for row in 2:
		for col in 3:
			var pos := Vector3((float(col) - 1.0) * 1.9, 0.0, 1.9 + float(row) * 1.8)
			var desk := Node3D.new()
			desk.position = pos
			desk.rotation.y = PI
			root.add_child(desk)
			_b(desk, Vector3(1.1, 0.06, 0.6), Vector3(0, 0.62, 0), Color(0.62, 0.45, 0.28), 0.0, true)
			for corner in [Vector2(-0.48, -0.24), Vector2(0.48, -0.24), Vector2(-0.48, 0.24), Vector2(0.48, 0.24)]:
				_b(desk, Vector3(0.05, 0.6, 0.05), Vector3(corner.x, 0.3, corner.y), Color(0.3, 0.3, 0.34))
			_b(desk, Vector3(0.4, 0.04, 0.3), Vector3(0.0, 0.67, 0.0), Color(0.95, 0.95, 0.9))
	# Teacher's desk, a globe and bookshelves round the wall.
	_b(root, Vector3(1.6, 0.8, 0.7), Vector3(0, 0.4, 6.8), Color(0.5, 0.35, 0.22), 0.0, true)
	_c(root, 0.3, 0.6, Vector3(1.0, 1.1, 6.8), Color(0.3, 0.55, 0.85), 0.2, false, 12)
	for deg in [150.0, 210.0, 30.0, 330.0]:
		var pos := _polar(9.3, deg)
		var shelf := Node3D.new()
		shelf.position = pos
		shelf.rotation.y = _yaw_in(pos)
		root.add_child(shelf)
		_b(shelf, Vector3(2.0, 2.4, 0.4), Vector3(0, 1.2, 0), Color(0.35, 0.24, 0.18), 0.0, true)
		for row in 4:
			for k in 6:
				_b(shelf, Vector3(0.22, 0.4, 0.28), Vector3(-0.8 + 0.32 * float(k), 0.35 + 0.55 * float(row), -0.05), Color.from_hsv(randf(), 0.5, 0.8))


# --- Shared helpers for the deeper floors ---

## A glowing material that simply goes dark when the core is severed (screens, coolant, signs).
func _off_mat(color: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = glow
	_off_mats.append({"mat": m, "color": color, "glow": glow})
	return m


## A glowing material that pulses with the core (amber, turns red when the core is hurt).
func _core_glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = AMBER
	m.emission_enabled = true
	m.emission = AMBER
	m.emission_energy_multiplier = 2.0
	_core_mats.append(m)
	return m


func _shelf(root: Node3D, deg: float, radius: float = 9.3) -> void:
	var pos := _polar(radius, deg)
	var shelf := Node3D.new()
	shelf.position = pos
	shelf.rotation.y = _yaw_in(pos)
	root.add_child(shelf)
	_b(shelf, Vector3(2.0, 2.8, 0.4), Vector3(0, 1.4, 0), Color(0.35, 0.24, 0.18), 0.0, true)
	for row in 5:
		for k in 7:
			_b(shelf, Vector3(0.2, 0.42, 0.28), Vector3(-0.85 + 0.28 * float(k), 0.35 + 0.52 * float(row), -0.05), Color.from_hsv(fmod(float(row * 7 + k) * 0.13, 1.0), 0.5, 0.8))


## A pipe from radius `r_from` to `r_to` at height `y`, pointing along compass angle `deg`.
func _pipe(root: Node3D, deg: float, y: float, r_from: float, r_to: float, radius: float, color: Color, band: bool = false) -> void:
	var holder := Node3D.new()
	holder.rotation.y = -deg_to_rad(deg)
	holder.position = Vector3(0, y, 0)
	root.add_child(holder)
	var length := r_to - r_from
	var pipe := _cyl(holder, radius, length, Vector3((r_from + r_to) * 0.5, 0, 0), _mat(color, 0.0, 0.5), 10)
	pipe.rotation_degrees = Vector3(0, 0, 90)
	if band:
		for k in 3:
			var ring := _cyl(holder, radius * 1.25, 0.18, Vector3(r_from + length * (0.25 + 0.25 * float(k)), 0, 0), _off_mat(Color(0.3, 0.9, 1.0), 1.4), 10)
			ring.rotation_degrees = Vector3(0, 0, 90)


# --- Floor 9: Library and Archive ---

const ARCHIVE_LINES := [
	"Archive 001: The lamp was lit before the colonies had names. The first keeper wrote only: someone should always be here.",
	"Archive 014: The fourteen colonies agreed to trade rather than fight. The treaty fits on one page and has held for eleven years.",
	"Archive 027: The aliens do not answer hails. Every recorded attempt to talk to them ended with silence or a shot.",
	"Archive 033: The power core is not a weapon. It was built to keep a single light burning for a thousand years.",
	"Archive 045: Sever the core and the light dies, the grid dies, the aliens lose what they are drawn to. Nobody has tested it.",
	"Archive 052: Quaternion crystals are grown, not mined. Growing one takes a year. That is why qubits are precious.",
]
var _archive_index := 0


func _archive() -> void:
	_say(ARCHIVE_LINES[_archive_index % ARCHIVE_LINES.size()], 7.0)
	_archive_index += 1


func _furnish_library(root: Node3D) -> void:
	_c(root, 4.6, 0.03, Vector3(0, 0.02, 0), Color(0.3, 0.16, 0.3), 0.0, false, 32)
	_c(root, 3.8, 0.035, Vector3(0, 0.03, 0), Color(0.5, 0.35, 0.5), 0.0, false, 32)
	for k in 16:
		var deg := 11.25 + 22.5 * float(k)
		if absf(wrapf(deg - 90.0, -180.0, 180.0)) < 14.0 or absf(wrapf(deg - 270.0, -180.0, 180.0)) < 14.0:
			continue
		_shelf(root, deg)
	# Reading tables with lamps, and a ladder against the shelves.
	for deg in [30.0, 150.0, 210.0, 330.0]:
		var pos := _polar(5.6, deg)
		_c(root, 0.95, 0.07, pos + Vector3(0, 0.78, 0), Color(0.5, 0.36, 0.24), 0.0, false, 16)
		_c(root, 0.12, 0.78, pos + Vector3(0, 0.39, 0), Color(0.3, 0.22, 0.16), 0.0, true, 8)
		_c(root, 0.2, 0.25, pos + Vector3(0, 0.98, 0), Color(1.0, 0.85, 0.5), 1.2, false, 10)
		for chair_deg in [0.0, 120.0, 240.0]:
			var chair := pos + _polar(1.35, chair_deg + deg)
			_c(root, 0.25, 0.45, chair + Vector3(0, 0.22, 0), Color(0.35, 0.2, 0.2), 0.0, false, 8)
	# The orrery: a model of the sky turning slowly on a pedestal.
	_c(root, 0.9, 0.9, Vector3(0, 0.45, 0), Color(0.18, 0.12, 0.2), 0.0, true, 16)
	_c(root, 1.0, 0.1, Vector3(0, 0.95, 0), Color(0.8, 0.6, 0.3), 0.0, false, 16)
	_blob(root, 0.28, Vector3(0, 1.9, 0), Color(1.0, 0.85, 0.4))
	for i in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.55 + 0.3 * float(i)
		torus.outer_radius = 0.59 + 0.3 * float(i)
		torus.rings = 24
		torus.ring_segments = 6
		torus.material = _mat(Color(0.8, 0.65, 0.35), 0.4, 0.6)
		ring.mesh = torus
		ring.position = Vector3(0, 1.9, 0)
		ring.rotation_degrees = Vector3(20.0 * float(i), 0.0, 25.0 * float(i))
		root.add_child(ring)
		_spinners.append({"node": ring, "speed": 0.5 + 0.3 * float(i), "axis": "y"})
		var planet := _blob(ring, 0.1, Vector3(0.57 + 0.3 * float(i), 0, 0), Color.from_hsv(0.1 + 0.25 * float(i), 0.7, 0.9))
		planet.name = "planet"
	_plant(root, _polar(9.0, 90.0 + 25.0))
	_plant(root, _polar(9.0, 90.0 - 25.0))


# --- Floor 11: Training Hall ---

const TRAINING_LINES := [
	"Range card: hits 18 of 20. Hale says the other two were 'a matter of opinion'.",
	"Range card: you squeeze off six rounds at the paper alien. Dead centre, five times. The sixth hit the wall.",
	"Range card: Hale's rule number one. Breathe out, then shoot. Rule number two. Do not argue with rule number one.",
	"Range card: a quick drill on landing without the autopilot. You walk away. Mostly.",
]
var _training_index := 0


func _train() -> void:
	# A paid drill: 30 qubits buys range time and 5 points of experience.
	if not GameManager.spend_qubits(30):
		_say("Range console: ammunition costs 30 qubits. Hale says come back when you can afford to miss.", 5.0)
		return
	GameManager.add_points(5)
	_say("%s  (-30 qubits, +5 points)" % TRAINING_LINES[_training_index % TRAINING_LINES.size()], 6.0)
	_training_index += 1


func _furnish_training(root: Node3D) -> void:
	# Sparring ring in the middle: mat, corner posts and ropes.
	_b(root, Vector3(6.0, 0.25, 6.0), Vector3(0, 0.125, 0), Color(0.15, 0.25, 0.5), 0.0, true)
	_b(root, Vector3(6.2, 0.05, 6.2), Vector3(0, 0.02, 0), Color(0.9, 0.9, 0.9))
	_c(root, 1.2, 0.02, Vector3(0, 0.27, 0), Color(0.9, 0.2, 0.2), 0.0, false, 20)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_c(root, 0.08, 1.4, Vector3(sx * 2.9, 0.95, sz * 2.9), Color(0.85, 0.15, 0.15), 0.0, false, 8)
		for h in [0.7, 1.0, 1.3]:
			_b(root, Vector3(0.04, 0.04, 5.8), Vector3(sx * 2.9, h + 0.25, 0.0), Color(0.9, 0.9, 0.9))
			_b(root, Vector3(5.8, 0.04, 0.04), Vector3(0.0, h + 0.25, sx * 2.9), Color(0.9, 0.9, 0.9))
	# Punching bags on chains.
	for deg in [10.0, 40.0, 140.0, 170.0]:
		var pos := _polar(7.4, deg)
		_c(root, 0.015, 3.0, pos + Vector3(0, 5.2, 0), Color(0.6, 0.6, 0.65), 0.0, false, 4)
		_c(root, 0.3, 1.1, pos + Vector3(0, 3.1, 0), Color(0.7, 0.2, 0.15), 0.0, false, 10)
	# Weight racks, benches and treadmills.
	for deg in [200.0, 225.0, 315.0, 340.0]:
		var pos := _polar(8.4, deg)
		var rack := Node3D.new()
		rack.position = pos
		rack.rotation.y = _yaw_in(pos)
		root.add_child(rack)
		_b(rack, Vector3(1.4, 0.4, 0.5), Vector3(0, 0.2, 0.6), Color(0.15, 0.15, 0.18), 0.0, true)
		_b(rack, Vector3(1.8, 0.05, 0.05), Vector3(0, 1.1, 0.0), Color(0.7, 0.7, 0.75))
		_b(rack, Vector3(0.1, 0.5, 0.5), Vector3(-0.85, 1.1, 0.0), Color(0.1, 0.1, 0.1))
		_b(rack, Vector3(0.1, 0.5, 0.5), Vector3(0.85, 1.1, 0.0), Color(0.1, 0.1, 0.1))
		_b(rack, Vector3(0.08, 1.1, 0.08), Vector3(-0.5, 0.55, 0.0), Color(0.4, 0.4, 0.45))
		_b(rack, Vector3(0.08, 1.1, 0.08), Vector3(0.5, 0.55, 0.0), Color(0.4, 0.4, 0.45))
	for deg in [20.0, 160.0]:
		var pos := _polar(8.3, deg)
		var belt := Node3D.new()
		belt.position = pos
		belt.rotation.y = _yaw_in(pos)
		root.add_child(belt)
		_b(belt, Vector3(0.8, 0.25, 1.8), Vector3(0, 0.2, 0.2), Color(0.12, 0.12, 0.14), 0.0, true)
		_b(belt, Vector3(0.7, 0.03, 1.5), Vector3(0, 0.34, 0.2), Color(0.25, 0.25, 0.3))
		_box(belt, Vector3(0.7, 0.4, 0.1), Vector3(0, 1.1, -0.6), _off_mat(Color(0.3, 0.9, 0.6), 1.2))
	# Shooting range: paper targets on the wall behind the range console.
	for k in 5:
		var deg := 90.0 + (float(k) - 2.0) * 9.0
		var pos := _polar(9.55, deg)
		var target := Node3D.new()
		target.position = pos + Vector3(0, 1.9, 0)
		target.rotation.y = _yaw_in(pos)
		root.add_child(target)
		for ring_i in 3:
			var disc := _cyl(target, 0.42 - 0.13 * float(ring_i), 0.02, Vector3(0, 0, 0.02 * float(ring_i)), _mat(Color(0.95, 0.95, 0.95) if ring_i != 1 else Color(0.9, 0.2, 0.2)), 16)
			disc.rotation_degrees = Vector3(90, 0, 0)
	_label(root, "TRAINING HALL", _polar(9.5, 90.0, 4.4), 48, 0.01, Color(1.0, 0.8, 0.5)).rotation.y = _yaw_in(_polar(9.5, 90.0))


# --- Floor 13: Reactor Control ---

func _furnish_control(root: Node3D) -> void:
	# Banks of screens round the wall, and a desk in front of each.
	for k in 12:
		var deg := 15.0 + 30.0 * float(k)
		if absf(wrapf(deg - 90.0, -180.0, 180.0)) < 20.0 or absf(wrapf(deg - 270.0, -180.0, 180.0)) < 20.0:
			continue
		var pos := _polar(9.2, deg)
		var bank := Node3D.new()
		bank.position = pos
		bank.rotation.y = _yaw_in(pos)
		root.add_child(bank)
		_b(bank, Vector3(2.2, 1.0, 0.7), Vector3(0, 0.5, 0.6), Color(0.1, 0.13, 0.18), 0.0, true)
		var colour := Color(0.3, 0.9, 1.0) if k % 3 != 0 else Color(0.5, 1.0, 0.5)
		for s in 3:
			var screen := _box(bank, Vector3(0.62, 0.8, 0.05), Vector3(-0.7 + 0.7 * float(s), 1.6, 0.0), _off_mat(colour, 1.3))
			screen.rotation_degrees = Vector3(-8, 0, 0)
		_box(bank, Vector3(2.2, 0.06, 0.4), Vector3(0, 1.04, 0.6), _off_mat(colour.darkened(0.4), 0.7))
	# Reactor schematic: a hologram column with rods over a round table.
	_c(root, 1.7, 0.7, Vector3(0, 0.35, 0), Color(0.1, 0.14, 0.2), 0.0, true, 24)
	_c(root, 1.5, 0.05, Vector3(0, 0.72, 0), Color(0.3, 0.9, 1.0), 0.0, false, 24).material_override = _off_mat(Color(0.3, 0.9, 1.0), 1.5)
	var holo := StandardMaterial3D.new()
	holo.albedo_color = Color(0.3, 0.9, 1.0, 0.25)
	holo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	holo.emission_enabled = true
	holo.emission = Color(0.3, 0.9, 1.0)
	holo.emission_energy_multiplier = 0.8
	_off_mats.append({"mat": holo, "color": Color(0.3, 0.9, 1.0, 0.25), "glow": 0.8})
	_cyl(root, 0.7, 1.9, Vector3(0, 1.7, 0), holo, 16)
	for k in 6:
		var rod := _cyl(root, 0.04, 1.6, _polar(0.5, 60.0 * float(k), 1.7), _off_mat(Color(1.0, 0.8, 0.4), 1.8), 6)
		rod.name = "holo_rod"
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.0
	torus.outer_radius = 1.05
	torus.rings = 24
	torus.ring_segments = 6
	torus.material = _off_mat(Color(0.3, 0.9, 1.0), 1.5)
	ring.mesh = torus
	ring.position = Vector3(0, 1.7, 0)
	root.add_child(ring)
	_spinners.append({"node": ring, "speed": 0.9, "axis": "y", "core": true})
	var title := _label(root, "REACTOR 1: NOMINAL", Vector3(0, 3.3, 0), 56, 0.01, Color(0.4, 0.95, 1.0))
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Big gauge dials on the wall opposite the lift.
	var names := ["TEMPERATURE", "COOLANT FLOW", "PRESSURE"]
	for k in 3:
		var deg := 75.0 + 15.0 * float(k)
		var pos := _polar(9.75, deg)
		var gauge := Node3D.new()
		gauge.position = pos + Vector3(0, 4.6, 0)
		gauge.rotation.y = _yaw_in(pos)
		root.add_child(gauge)
		var face := _cyl(gauge, 0.7, 0.06, Vector3.ZERO, _mat(Color(0.9, 0.92, 0.95)), 20)
		face.rotation_degrees = Vector3(90, 0, 0)
		var needle := _box(gauge, Vector3(0.05, 0.55, 0.03), Vector3(0, 0.0, 0.06), _mat(Color(0.8, 0.1, 0.1)))
		needle.rotation_degrees = Vector3(0, 0, -20.0 + 40.0 * float(k))
		_label(gauge, names[k], Vector3(0, -0.9, 0.05), 32, 0.007, Color(1, 1, 1))
	_plant(root, _polar(9.0, 90.0 + 30.0))
	_plant(root, _polar(9.0, 270.0 + 30.0))
	_control_extras(root)


# --- Floor 14: Reactor Core ---

func _furnish_core(root: Node3D) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.5, 0.85, 1.0, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Coolant pool with a thick concrete rim, and the glass vessel inside it.
	_c(root, 3.6, 0.9, Vector3(0, 0.45, 0), Color(0.2, 0.2, 0.24), 0.0, true, 28)
	_cyl(root, 3.35, 0.03, Vector3(0, 0.92, 0), _off_mat(Color(0.2, 0.7, 1.0), 1.1), 28)
	_cyl(root, 2.3, 5.2, Vector3(0, 3.5, 0), glass, 24)
	_c(root, 2.5, 0.2, Vector3(0, 0.95, 0), Color(0.08, 0.1, 0.16), 0.0, false, 24)
	_c(root, 2.9, 0.35, Vector3(0, 6.2, 0), Color(0.08, 0.1, 0.16), 0.0, false, 24)
	# The core itself, a sphere of light.
	var mat := _core_glow()
	var sphere := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.15
	mesh.height = 2.3
	mesh.radial_segments = 20
	mesh.rings = 10
	mesh.material = mat
	sphere.mesh = mesh
	sphere.position = Vector3(0, 3.5, 0)
	root.add_child(sphere)
	_core_lights.append(_omni(root, Vector3(0, 3.5, 0), AMBER, 2.2, 18.0))
	for i in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 1.5 + i * 0.25
		torus.outer_radius = 1.58 + i * 0.25
		torus.rings = 24
		torus.ring_segments = 6
		torus.material = _mat(AMBER, 1.3)
		ring.mesh = torus
		ring.position = Vector3(0, 3.5, 0)
		ring.rotation_degrees = Vector3(30.0 * i, 0.0, 60.0 * i)
		root.add_child(ring)
		_spinners.append({"node": ring, "speed": 0.8 + 0.5 * i, "axis": "y", "core": true})
	# Fuel rods (glowing) and control rods (grey) that slide up and down.
	for k in 8:
		_cyl(root, 0.08, 4.0, _polar(2.12, 45.0 * float(k), 3.05), mat, 6)
	for k in 4:
		var rod := Node3D.new()
		rod.position = _polar(2.12, 22.5 + 90.0 * float(k), 3.6)
		root.add_child(rod)
		_cyl(rod, 0.14, 4.4, Vector3.ZERO, _mat(Color(0.45, 0.47, 0.52), 0.0, 0.7), 8)
		_cyl(rod, 0.16, 0.25, Vector3(0, -2.2, 0), _off_mat(Color(0.4, 0.8, 1.0), 1.4), 8)
		_rods.append({"node": rod, "base": 3.6, "phase": 1.6 * float(k), "range": 0.9})
	_core_title = _label(root, "REACTOR CORE", Vector3(0, 6.7, 0), 64, 0.012, AMBER)
	_core_title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Overhead crane bridge across the hall, with a trolley over the vessel.
	_b(root, Vector3(0.4, 0.4, 14.0), Vector3(-4.6, 6.4, 0), Color(0.55, 0.45, 0.1))
	_b(root, Vector3(0.4, 0.4, 14.0), Vector3(4.6, 6.4, 0), Color(0.55, 0.45, 0.1))
	_b(root, Vector3(9.4, 0.3, 0.5), Vector3(0, 6.45, 0), Color(0.7, 0.55, 0.1))
	_b(root, Vector3(1.0, 0.5, 0.9), Vector3(0, 6.1, 0), Color(0.2, 0.2, 0.24))
	# Hazard ring round the pool and a low rail.
	for k in 36:
		var deg := 10.0 * float(k)
		var seg := _b(root, Vector3(1.0, 0.03, 0.4), _polar(4.0, deg, 0.02), Color(0.95, 0.75, 0.1) if k % 2 == 0 else Color(0.08, 0.08, 0.08))
		seg.rotation.y = -deg_to_rad(deg) + PI * 0.5
	for k in 24:
		var deg := 15.0 * float(k)
		if absf(wrapf(deg - 270.0, -180.0, 180.0)) < 8.0 or absf(wrapf(deg - 90.0, -180.0, 180.0)) < 8.0:
			continue
		_cyl(root, 0.03, 1.0, _polar(4.5, deg, 0.5), _mat(Color(0.95, 0.75, 0.1)), 6)
	# Handrails between the posts, pool-edge lights, and the crane hook on its cable.
	for k in 24:
		var deg_a := 15.0 * float(k)
		var deg_b := deg_a + 15.0
		var mid := deg_a + 7.5
		if absf(wrapf(mid - 270.0, -180.0, 180.0)) < 16.0 or absf(wrapf(mid - 90.0, -180.0, 180.0)) < 16.0:
			continue
		for rail_y in [0.55, 1.0]:
			InteriorKit.box(root, Vector3(1.2, 0.04, 0.04), _polar(4.5 * cos(deg_to_rad(7.5)), mid, rail_y), _mat(Color(0.95, 0.75, 0.1)), -deg_to_rad(mid) + PI * 0.5)
		if deg_b > 0.0:
			InteriorKit.box(root, Vector3(0.12, 0.03, 0.12), _polar(4.5, deg_a, 0.015), _mat(Color(0.3, 0.3, 0.34)))
	for k in 16:
		var ring_deg := 22.5 * float(k)
		_b(root, Vector3(0.14, 0.06, 0.14), _polar(3.6, ring_deg, 0.93), Color(0.3, 0.9, 1.0), 1.8)
	InteriorKit.pipe(root, 0.025, 1.7, Vector3(0, 5.25, 0), _mat(Color(0.2, 0.2, 0.22)), "y")
	InteriorKit.box(root, Vector3(0.3, 0.18, 0.3), Vector3(0, 4.3, 0), _mat(Color(0.7, 0.55, 0.1)))
	# Coolant pipes from the vessel to the walls, each with a pump and flywheel.
	for k in 4:
		var deg := 22.5 + 90.0 * float(k)
		_pipe(root, deg, 3.4, 2.3, 9.2, 0.2, Color(0.35, 0.37, 0.42), true)
		InteriorKit.valve_wheel(root, _polar(5.6, deg, 3.4) + Vector3(0, 0.45, 0), -deg_to_rad(deg), Color(0.9, 0.2, 0.15))
		var pump := _polar(7.4, deg)
		_c(root, 0.7, 1.4, pump + Vector3(0, 0.7, 0), Color(0.22, 0.24, 0.3), 0.0, true, 14)
		var wheel := MeshInstance3D.new()
		var wheel_mesh := TorusMesh.new()
		wheel_mesh.inner_radius = 0.45
		wheel_mesh.outer_radius = 0.6
		wheel_mesh.rings = 18
		wheel_mesh.ring_segments = 5
		wheel_mesh.material = _off_mat(Color(0.3, 0.9, 1.0), 1.0)
		wheel.mesh = wheel_mesh
		wheel.position = pump + Vector3(0, 1.55, 0)
		root.add_child(wheel)
		_spinners.append({"node": wheel, "speed": 2.5, "axis": "y", "core": true})
	# Generator pillars round the walls and glowing floor studs.
	for deg in [0.0, 45.0, 135.0, 180.0, 225.0, 315.0]:
		var pos := _polar(8.8, deg)
		_c(root, 0.55, 5.0, pos + Vector3(0, 2.5, 0), Color(0.14, 0.14, 0.2), 0.0, true, 12)
		for y in [1.0, 2.5, 4.0]:
			_cyl(root, 0.58, 0.12, pos + Vector3(0, y, 0), _off_mat(AMBER, 1.1), 12)
		var gauge_dir := _polar(1.0, deg + 180.0)
		InteriorKit.box(root, Vector3(0.34, 0.34, 0.05), pos + gauge_dir * 0.56 + Vector3(0, 1.7, 0), _mat(Color(0.05, 0.08, 0.1), 0.0, 0.5), -deg_to_rad(deg) - PI * 0.5)
		InteriorKit.box(root, Vector3(0.26, 0.26, 0.05), pos + gauge_dir * 0.58 + Vector3(0, 1.7, 0), _mat(AMBER, 1.0), -deg_to_rad(deg) - PI * 0.5)
	# Radiation warning sign on the wall.
	var sign_pos := _polar(9.7, 180.0)
	var warn := Node3D.new()
	warn.position = sign_pos + Vector3(0, 3.0, 0)
	warn.rotation.y = _yaw_in(sign_pos)
	root.add_child(warn)
	_b(warn, Vector3(2.4, 1.6, 0.08), Vector3.ZERO, Color(0.95, 0.8, 0.1))
	_label(warn, "RADIATION", Vector3(0, 0.3, 0.06), 56, 0.012, Color(0.05, 0.05, 0.05))
	_label(warn, "AUTHORISED KEEPERS ONLY", Vector3(0, -0.35, 0.06), 28, 0.008, Color(0.05, 0.05, 0.05))
	_plant(root, _polar(9.2, 90.0 + 20.0))


# --- Floor 15: Server Hall ---

const SERVER_COLS := 4
const SERVER_ROWS := 3


## Racks round the wall, three rows of operator desks (operators sit behind their monitors,
## facing the elevator), cable trays and two big boards fed by the colonies' trade (trade_sim).
func _furnish_servers(root: Node3D) -> void:
	var colours := [Color(0.3, 1.0, 0.5), Color(0.3, 0.8, 1.0), Color(1.0, 0.75, 0.3)]
	var blink: Array[StandardMaterial3D] = []
	for k in 6:
		var m := StandardMaterial3D.new()
		var c: Color = colours[k % 3]
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.6
		blink.append(m)
		_blink_mats.append({"mat": m, "speed": 2.5 + 1.7 * float(k), "phase": 1.3 * float(k)})
	for k in 18:
		var deg := 20.0 * float(k)
		if absf(wrapf(deg - LIFT_ANGLE, -180.0, 180.0)) < 25.0 or absf(wrapf(deg - 90.0, -180.0, 180.0)) < 22.0:
			continue
		var pos := _polar(9.0, deg)
		var rack := Node3D.new()
		rack.position = pos
		rack.rotation.y = _yaw_in(pos)
		root.add_child(rack)
		_b(rack, Vector3(2.9, 2.8, 0.9), Vector3(0, 1.4, 0), Color(0.09, 0.1, 0.13), 0.0, true)
		_b(rack, Vector3(2.7, 2.5, 0.04), Vector3(0, 1.4, 0.47), Color(0.14, 0.16, 0.2))
		_b(rack, Vector3(0.05, 2.5, 0.05), Vector3(0, 1.4, 0.5), Color(0.05, 0.05, 0.07))
		for row in 4:
			var y := 0.7 + 0.55 * float(row)
			_box(rack, Vector3(1.0, 0.07, 0.02), Vector3(-0.7, y, 0.5), blink[(k + row) % blink.size()])
			_box(rack, Vector3(1.0, 0.07, 0.02), Vector3(0.7, y, 0.5), blink[(k + row + 3) % blink.size()])
	# Cable trays overhead and cold-aisle light strips in the floor.
	for x in [-5.0, 0.0, 5.0]:
		_b(root, Vector3(0.6, 0.15, 17.0), Vector3(x, 6.3, 0), Color(0.12, 0.13, 0.16))
	for z in [-3.0, 3.0]:
		_b(root, Vector3(17.0, 0.15, 0.6), Vector3(0, 6.15, z), Color(0.12, 0.13, 0.16))
	for x in [-3.6, 0.0, 3.6]:
		_b(root, Vector3(0.12, 0.02, 15.0), Vector3(x, 0.03, 0), Color(0.3, 0.88, 1.0), 0.9)
	_omni(root, Vector3(0, 5.5, -4.0), Color(0.55, 0.8, 1.0), 0.7)
	_omni(root, Vector3(0, 5.5, 4.0), Color(0.55, 0.8, 1.0), 0.7)
	# Operator desks.
	var names := ["Ivo", "Mara", "Dev", "Yui", "Sol", "Anke", "Tobi", "Lena", "Cass", "Ravi", "Noor", "Pim"]
	var index := 0
	for row in SERVER_ROWS:
		for col in SERVER_COLS:
			var desk_pos := Vector3(-5.4 + 3.6 * float(col), 0.0, -3.0 + 4.0 * float(row))
			_workstation(root, desk_pos, index, blink)
			var npc := NpcScript.new()
			root.add_child(npc)
			npc.setup(str(names[index % names.size()]), 0.0, 5.0, Color(0.25, 0.4 + 0.05 * float(index % 4), 0.55), index, _random_look(index))
			npc.configure("", 1.0, 0.0, ["work"], false)
			npc.position = desk_pos + Vector3(0.0, 0.0, 1.05)
			npc.sit(0.0)
			_crowd.append({"node": npc, "floor": SERVER_FLOOR})
			index += 1
	# Big boards on the side walls, above the racks.
	# Stage 115: boards sit 30 degrees off the wing doors so they no longer cover the door labels.
	var specs := [[150.0, "LIVE CONVOYS"], [30.0, "MARKET SWING"]]
	for spec in specs:
		var bpos := _polar(9.75, float(spec[0]))
		var board := Node3D.new()
		board.position = bpos + Vector3(0, 4.7, 0)
		board.rotation.y = _yaw_in(bpos)
		root.add_child(board)
		_b(board, Vector3(6.0, 3.4, 0.1), Vector3.ZERO, Color(0.04, 0.07, 0.11))
		_box(board, Vector3(6.1, 0.06, 0.12), Vector3(0, 1.73, 0.0), _mat(ACCENT, 0.8))
		var title := _label(board, str(spec[1]), Vector3(0, 1.4, 0.07), 36, 0.007, ACCENT)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var body := _label(board, "", Vector3(-2.85, 1.0, 0.07), 26, 0.0055, Color(0.8, 0.95, 1.0))
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_server_board["convoys" if float(spec[0]) > 90.0 else "prices"] = body
	_refresh_server_boards()


func _workstation(root: Node3D, pos: Vector3, index: int, blink: Array[StandardMaterial3D]) -> void:
	var ws := Node3D.new()
	ws.position = pos
	root.add_child(ws)
	_b(ws, Vector3(2.4, 0.78, 0.9), Vector3(0, 0.39, 0), Color(0.14, 0.17, 0.22), 0.0, true)
	_b(ws, Vector3(2.5, 0.05, 1.0), Vector3(0, 0.8, 0), Color(0.25, 0.3, 0.36))
	for side in [-1.0, 1.0]:
		var sx: float = side * 0.6
		_b(ws, Vector3(0.95, 0.58, 0.07), Vector3(sx, 1.25, -0.1), Color(0.05, 0.06, 0.08))
		_b(ws, Vector3(0.1, 0.3, 0.1), Vector3(sx, 0.97, -0.1), Color(0.08, 0.08, 0.1))
		_box(ws, Vector3(0.88, 0.5, 0.02), Vector3(sx, 1.25, -0.055), blink[(index + int(side) + 2) % blink.size()])
	_b(ws, Vector3(0.7, 0.03, 0.25), Vector3(0, 0.84, 0.25), Color(0.06, 0.06, 0.08))
	# The operator's chair.
	_b(ws, Vector3(0.55, 0.08, 0.55), Vector3(0, 0.48, 1.1), Color(0.1, 0.12, 0.16))
	_b(ws, Vector3(0.55, 0.6, 0.08), Vector3(0, 0.85, 1.4), Color(0.1, 0.12, 0.16))
	_b(ws, Vector3(0.08, 0.45, 0.08), Vector3(0, 0.22, 1.1), Color(0.2, 0.2, 0.24))


func _random_look(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + seed_value
	var female := rng.randf() < 0.5
	var hairs := [Color(0.1, 0.08, 0.07), Color(0.3, 0.2, 0.1), Color(0.55, 0.35, 0.15), Color(0.7, 0.7, 0.72), Color(0.15, 0.1, 0.08)]
	var styles: Array = ["long", "bun"] if female else ["short", "beard", "short"]
	return {"female": female, "hair": hairs[rng.randi() % hairs.size()], "style": styles[rng.randi() % styles.size()]}


func _refresh_server_boards() -> void:
	if _server_board.is_empty():
		return
	var t := TradeSim.clock()
	var lines := ""
	for i in TradeSim.CONVOYS.size():
		var s := TradeSim.state(i, t, GameManager.fallen_colonies)
		if bool(s["suspended"]):
			lines += "%s   %s <> %s   HALTED\n" % [s["name"], str(s["from"]).replace("Lighthouse Depot", "Depot"), str(s["to"]).replace("Lighthouse Depot", "Depot")]
			continue
		lines += "%s  %s > %s  %s x%d  %s %ds\n" % [
			s["name"], str(s["from"]).replace("Lighthouse Depot", "Depot"), str(s["to"]).replace("Lighthouse Depot", "Depot"),
			ItemData.item_name(str(s["cargo"])), int(s["amount"]), str(s["status"]), int(ceil(float(s["eta"])))]
	(_server_board["convoys"] as Label3D).text = lines
	var price_lines := ""
	for cid in ColonyData.ids():
		var row := "%-12s" % ColonyData.colony_name(cid)
		for good in ["ammo", "fuel", "supplies"]:
			row += "  %s %+d%%" % [ItemData.item_name(good).split(" ")[0], roundi((TradeSim.price_mod(cid, good, t) - 1.0) * 100.0)]
		price_lines += row + "\n"
	(_server_board["prices"] as Label3D).text = price_lines


func _animate_servers(t: float) -> void:
	for entry in _blink_mats:
		var m: StandardMaterial3D = entry["mat"]
		var on := sin(t * float(entry["speed"]) + float(entry["phase"])) > -0.2
		m.emission_energy_multiplier = 1.8 if on else 0.2


# --- Crowds: ordinary people on every floor ---

## How many extra people wander each floor (the named crew are not counted).
const CROWD_PER_FLOOR := {0: 4, 1: 8, 2: 6, 3: 9, 4: 8, 5: 12, 6: 9, 7: 9, 8: 8, 9: 8, 10: 7, 11: 10, 12: 8, 13: 3, 15: 3, 17: 11, 18: 7, 19: 8, 20: 8, 21: 5, 22: 4, 23: 3, 24: 3}
## Floors that stay busy at night; the rest empty out.
const CROWD_NIGHT := [0, 1, 6, 13, 15, 23, 24]
const CROWD_NAMES := ["Abe", "Bea", "Cy", "Dana", "Eli", "Fay", "Gil", "Hana", "Ian", "Jo", "Kai", "Lou", "Mo", "Nia", "Ola", "Pax", "Quin", "Rae", "Sam", "Tess", "Uma", "Vic", "Wren", "Yara", "Zed"]


func _crowd_acts(f: int) -> Array:
	match f:
		0:
			return ["look", "think", "stretch", "wave"]
		4, 5:
			return ["work", "sweep", "look", "wave"]
		6, 8, 9:
			return ["work", "think", "look"]
		11, 19:
			return ["stretch", "jump", "look", "wave"]
		18:
			return ["look", "think", "wave"]
		21, 22, 24:
			return ["work", "sweep", "look"]
		17:
			return ["wave", "look", "think", "stretch"]
		_:
			return ["stretch", "look", "think", "work"]


## What the people posted at a bench on each floor are doing (shown on a small sign).
const POST_JOBS := {
	1: "DISPATCH", 2: "MINUTES", 3: "HOUSEKEEPING", 4: "PREP", 5: "SERVING", 6: "TRIAGE", 7: "REPAIRS",
	8: "MARKING", 9: "CATALOGUE", 10: "STOCKTAKE", 11: "DRILL LOG", 12: "SAMPLES", 13: "MONITORING",
	17: "STALL ACCOUNTS", 18: "VESTRY", 19: "BOOKINGS", 20: "TICKETS", 21: "GROW LOG", 22: "INVENTORY",
	23: "WATCH LOG", 24: "METERS",
}


## A standing workbench against the wall with a lit screen and a sign.
func _work_post(root: Node3D, deg: float, tint: Color, job: String) -> void:
	var pos := _polar(8.9, deg)
	var bench := _holder(root, pos, _yaw_in(pos))
	_b(bench, Vector3(2.0, 1.0, 0.7), Vector3(0, 0.5, 0), Color(0.16, 0.19, 0.24), 0.0, true)
	_b(bench, Vector3(2.1, 0.06, 0.8), Vector3(0, 1.02, 0), Color(0.3, 0.34, 0.4))
	_b(bench, Vector3(1.1, 0.6, 0.05), Vector3(-0.2, 1.5, -0.1), tint.darkened(0.2), 1.2)
	_b(bench, Vector3(0.5, 0.25, 0.4), Vector3(0.7, 1.17, 0.05), Color(0.5, 0.4, 0.3))
	_label(bench, job, Vector3(0, 2.3, -0.05), 24, 0.007, Color(1, 1, 1, 0.6))


func _post_angle_ok(deg: float, has_wings: bool) -> bool:
	if absf(wrapf(deg - LIFT_ANGLE, -180.0, 180.0)) < 18.0:
		return false
	if has_wings and (absf(wrapf(deg, -180.0, 180.0)) < 16.0 or absf(wrapf(deg - 180.0, -180.0, 180.0)) < 16.0):
		return false
	return true


func _build_crowd() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for f in CROWD_PER_FLOOR:
		var tint: Color = FLOORS[f]["tint"]
		var count: int = CROWD_PER_FLOOR[f]
		# Half of them have a job: they stand at a workbench and work instead of strolling.
		var posts := 0
		if POST_JOBS.has(f) and f != SERVER_FLOOR:
			posts = floori(float(count) * 0.5)
		for k in count:
			var npc := NpcScript.new()
			_roots[f].add_child(npc)
			if k < posts:
				var deg := 25.0 + 360.0 * float(k) / float(posts)
				var guard := 0
				while not _post_angle_ok(fposmod(deg, 360.0), _has_doors(f)) and guard < 12:
					deg += 11.0
					guard += 1
				deg = fposmod(deg, 360.0)
				_work_post(_roots[f], deg, tint, str(POST_JOBS[f]))
				var d := Vector3(cos(deg_to_rad(deg)), 0.0, sin(deg_to_rad(deg)))
				npc.setup(str(CROWD_NAMES[rng.randi() % CROWD_NAMES.size()]), deg_to_rad(deg), 7.9, Color.from_hsv(rng.randf(), 0.35, 0.6).lerp(tint, 0.2), rng.randi_range(0, 7), _random_look(int(rng.randi() % 100000)))
				npc.configure("", 1.0, 0.0, ["work"], false)
				npc.seat_drop = 0.0
				npc.sit(atan2(-d.x, -d.z))
				_crowd.append({"node": npc, "floor": f})
				continue
			var angle := rng.randf_range(0.0, 360.0)
			if f != 0 and absf(wrapf(angle - LIFT_ANGLE, -180.0, 180.0)) < 15.0:
				angle += 40.0
			var ring := rng.randf_range(4.2, 7.6)
			if f == SERVER_FLOOR:
				ring = rng.randf_range(8.2, 8.5)
			var body := Color.from_hsv(rng.randf(), 0.35, 0.6).lerp(tint, 0.2)
			var look := _random_look(int(rng.randi() % 100000))
			npc.setup(str(CROWD_NAMES[rng.randi() % CROWD_NAMES.size()]), deg_to_rad(angle), ring, body, rng.randi_range(0, 7), look)
			npc.configure("", 1.0, deg_to_rad(rng.randf_range(30.0, 80.0)), _crowd_acts(f), false)
			npc.seat_chance = 0.25
			_crowd.append({"node": npc, "floor": f})


## Only the people on the floor you are on run, and at night most floors empty out.
func _refresh_crowd() -> void:
	var night := GameManager.is_night()
	for entry in _crowd:
		var crowd_ref: Variant = entry["node"]
		if not is_instance_valid(crowd_ref):
			continue
		var node := crowd_ref as Node3D
		var f := int(entry["floor"])
		var on := _host_of(f) == _host_of(_floor) and (not night or f in CROWD_NIGHT)
		node.visible = on
		node.set_process(on)


# --- Reactor control room extras (floor 13) ---

func _control_extras(root: Node3D) -> void:
	var dark := Color(0.08, 0.1, 0.13)
	# Hazard ring and a yellow path from the elevator to the reactor table.
	_c(root, 2.6, 0.02, Vector3(0, 0.015, 0), Color(0.95, 0.75, 0.1), 0.0, false, 36)
	_c(root, 2.4, 0.02, Vector3(0, 0.024, 0), Color(0.07, 0.08, 0.1), 0.0, false, 36)
	_b(root, Vector3(0.3, 0.015, 5.2), Vector3(0, 0.02, -5.6), Color(0.95, 0.75, 0.1))
	# Operator horseshoe: five desks round the table, each manned.
	for k in 5:
		var deg := 120.0 + 30.0 * float(k)
		var pos := _polar(3.9, deg)
		var desk := Node3D.new()
		desk.position = pos
		desk.rotation.y = _yaw_in(pos)
		root.add_child(desk)
		_b(desk, Vector3(1.9, 0.85, 0.9), Vector3(0, 0.425, 0), dark, 0.0, true)
		_b(desk, Vector3(2.0, 0.05, 1.0), Vector3(0, 0.87, 0), Color(0.22, 0.27, 0.32))
		for side in [-1.0, 1.0]:
			var sx: float = side * 0.5
			_b(desk, Vector3(0.8, 0.5, 0.06), Vector3(sx, 1.3, 0.1), Color(0.04, 0.05, 0.07))
			var face := _box(desk, Vector3(0.74, 0.44, 0.02), Vector3(sx, 1.3, 0.06), _off_mat(Color(0.3, 0.9, 1.0) if k % 2 == 0 else Color(0.5, 1.0, 0.5), 1.3))
			face.rotation_degrees = Vector3(-6, 0, 0)
		_b(desk, Vector3(0.6, 0.03, 0.22), Vector3(0, 0.9, -0.2), Color(0.06, 0.06, 0.08))
		_b(desk, Vector3(0.55, 0.08, 0.55), Vector3(0, 0.48, -1.1), Color(0.12, 0.14, 0.18))
		_b(desk, Vector3(0.55, 0.6, 0.08), Vector3(0, 0.85, -1.4), Color(0.12, 0.14, 0.18))
		_b(desk, Vector3(0.08, 0.45, 0.08), Vector3(0, 0.22, -1.1), Color(0.2, 0.2, 0.24))
		var npc := NpcScript.new()
		desk.add_child(npc)
		npc.setup("Operator", 0.0, 5.0, Color(0.2, 0.5, 0.55), k + 2, _random_look(300 + k))
		npc.configure("", 1.0, 0.0, ["work"], false)
		npc.position = Vector3(0.0, 0.0, -1.05)
		npc.sit(PI)
		_crowd.append({"node": npc, "floor": 13})
	# Mimic board (flow diagram) above the banks on one side, rod positions on the other.
	var left := _polar(9.75, 180.0)
	var mimic := Node3D.new()
	mimic.position = left + Vector3(0, 4.7, 0)
	mimic.rotation.y = _yaw_in(left)
	root.add_child(mimic)
	_b(mimic, Vector3(6.0, 2.5, 0.1), Vector3.ZERO, Color(0.04, 0.07, 0.1))
	_label(mimic, "PRIMARY LOOP", Vector3(0, 1.0, 0.07), 36, 0.007, Color(0.4, 0.95, 1.0))
	var node_x := [-2.3, -0.9, 0.5, 1.9]
	var node_colours := [Color(1.0, 0.7, 0.25), Color(0.3, 0.8, 1.0), Color(0.3, 1.0, 0.5), Color(1.0, 0.9, 0.4)]
	var node_names := ["CORE", "EXCHANGER", "TURBINE", "GRID"]
	for k in 4:
		_box(mimic, Vector3(0.9, 0.7, 0.04), Vector3(float(node_x[k]), 0.0, 0.07), _off_mat(node_colours[k], 1.2))
		_label(mimic, str(node_names[k]), Vector3(float(node_x[k]), -0.55, 0.08), 22, 0.0045, Color(0.85, 0.95, 1.0))
		if k < 3:
			_box(mimic, Vector3(0.5, 0.06, 0.03), Vector3(float(node_x[k]) + 0.7, 0.0, 0.07), _off_mat(Color(0.3, 0.9, 1.0), 1.5))
	_box(mimic, Vector3(4.2, 0.05, 0.03), Vector3(-0.2, 0.6, 0.07), _off_mat(Color(0.3, 0.6, 1.0), 1.2))
	_box(mimic, Vector3(4.2, 0.05, 0.03), Vector3(-0.2, -0.85, 0.07), _off_mat(Color(1.0, 0.45, 0.25), 1.2))
	var right := _polar(9.75, 0.0)
	var rods := Node3D.new()
	rods.position = right + Vector3(0, 4.7, 0)
	rods.rotation.y = _yaw_in(right)
	root.add_child(rods)
	_b(rods, Vector3(6.0, 2.5, 0.1), Vector3.ZERO, Color(0.04, 0.07, 0.1))
	_label(rods, "CONTROL ROD POSITION", Vector3(0, 1.0, 0.07), 36, 0.007, Color(1.0, 0.85, 0.4))
	for k in 8:
		var bar := _box(rods, Vector3(0.38, 1.0, 0.04), Vector3(-2.45 + 0.7 * float(k), -0.2, 0.07), _off_mat(Color(1.0, 0.8, 0.4), 1.3))
		_bars.append({"node": bar, "phase": 0.8 * float(k), "speed": 0.45 + 0.07 * float(k)})
	# Annunciator board with status tiles.
	var wall := _polar(9.7, 300.0)
	var ann := Node3D.new()
	ann.position = wall + Vector3(0, 4.3, 0)
	ann.rotation.y = _yaw_in(wall)
	root.add_child(ann)
	_b(ann, Vector3(3.3, 1.7, 0.08), Vector3.ZERO, Color(0.05, 0.06, 0.08))
	var tiles := ["COOLANT", "TURBINE", "GRID", "FUEL", "PRESSURE", "RADIATION", "SCRAM", "PUMP A", "PUMP B", "BACKUP", "ALARMS", "SENSORS"]
	for k in tiles.size():
		var tx := -1.2 + 0.8 * float(k % 4)
		var ty := 0.5 - 0.5 * float(k >> 2)
		var warn := k == 5 or k == 9
		_box(ann, Vector3(0.7, 0.38, 0.03), Vector3(tx, ty, 0.06), _off_mat(Color(1.0, 0.7, 0.2) if warn else Color(0.3, 0.9, 0.5), 0.9))
		_label(ann, str(tiles[k]), Vector3(tx, ty, 0.085), 24, 0.0036, Color(0.02, 0.05, 0.04))
	# The SCRAM button: a red cover on a hazard-striped pedestal.
	var scram := _polar(8.0, 252.0)
	_c(root, 0.4, 0.95, scram + Vector3(0, 0.475, 0), Color(0.12, 0.12, 0.14), 0.0, true, 12)
	_c(root, 0.42, 0.1, scram + Vector3(0, 0.9, 0), Color(0.95, 0.75, 0.1), 0.0, false, 12)
	_c(root, 0.28, 0.16, scram + Vector3(0, 1.03, 0), Color(1.0, 0.1, 0.08), 1.2, false, 12)
	var scram_label := _label(root, "SCRAM", scram + Vector3(0, 1.45, 0), 32, 0.006, Color(1.0, 0.3, 0.25))
	scram_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Cable trays overhead.
	for x in [-4.0, 4.0]:
		_b(root, Vector3(0.6, 0.15, 17.0), Vector3(x, 6.3, 0), Color(0.12, 0.13, 0.16))


func _animate_control(t: float) -> void:
	if GameManager.core_off():
		return
	for entry in _bars:
		var bar_ref: Variant = entry["node"]
		if not is_instance_valid(bar_ref):
			continue
		var bar := bar_ref as MeshInstance3D
		var h := 0.35 + 0.65 * (0.5 + 0.5 * sin(t * float(entry["speed"]) + float(entry["phase"])))
		bar.scale.y = h * 1.5
		bar.position.y = -1.1 + h * 0.75


# --- Floor 2: Conference Hall ---

func _furnish_conference(root: Node3D) -> void:
	_c(root, 7.2, 0.03, Vector3(0, 0.02, 0), Color(0.12, 0.16, 0.24), 0.0, false, 40)
	# The council table: a wide slab on a thick pedestal, with a ring of chairs.
	_c(root, 3.4, 0.12, Vector3(0, 0.78, 0), Color(0.34, 0.24, 0.17), 0.0, true, 24)
	_c(root, 1.0, 0.78, Vector3(0, 0.39, 0), Color(0.16, 0.14, 0.16), 0.0, false, 12)
	_c(root, 3.45, 0.04, Vector3(0, 0.86, 0), Color(0.7, 0.55, 0.25), 0.4, false, 24)
	for k in 12:
		var deg := 30.0 * float(k) + 15.0
		var pos := _polar(4.2, deg)
		var chair := Node3D.new()
		chair.position = pos
		chair.rotation.y = _yaw_in(pos)
		root.add_child(chair)
		_b(chair, Vector3(0.7, 0.1, 0.7), Vector3(0, 0.5, 0), Color(0.2, 0.25, 0.4))
		_b(chair, Vector3(0.7, 0.9, 0.1), Vector3(0, 0.95, -0.34), Color(0.2, 0.25, 0.4))
		_b(chair, Vector3(0.1, 0.5, 0.1), Vector3(0, 0.25, 0), Color(0.25, 0.25, 0.28))
	# A holographic map in the middle of the table: a beacon for each colony.
	_c(root, 1.3, 0.04, Vector3(0, 0.92, 0), Color(0.1, 0.2, 0.3), 0.0, false, 24).material_override = _off_mat(Color(0.3, 0.9, 1.0), 1.0)
	var ids: Array = ColonyData.ids()
	for i in ids.size():
		var a := deg_to_rad(36.0 * float(i))
		var at := Vector3(cos(a), 0.0, sin(a)) * (0.5 + 0.12 * float(i % 4))
		var fallen: bool = ids[i] in GameManager.fallen_colonies
		var beacon := _cyl(root, 0.05, 0.5, at + Vector3(0, 1.2, 0), _off_mat(Color(1.0, 0.3, 0.2) if fallen else Color(0.4, 1.0, 0.8), 1.8), 6)
		beacon.name = "colony_beacon"
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.25
	torus.outer_radius = 1.3
	torus.rings = 24
	torus.ring_segments = 6
	torus.material = _off_mat(Color(0.3, 0.9, 1.0), 1.4)
	ring.mesh = torus
	ring.position = Vector3(0, 1.7, 0)
	root.add_child(ring)
	_spinners.append({"node": ring, "speed": 0.4, "axis": "y", "core": true})
	var title := _label(root, "COUNCIL OF THE LIGHT", Vector3(0, 2.7, 0), 56, 0.01, Color(0.95, 0.85, 0.5))
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Banners for the colonies round the walls.
	var step := 360.0 / float(maxi(ids.size(), 1))
	for i in ids.size():
		var deg := step * 0.5 + step * float(i)
		if absf(wrapf(deg - 90.0, -180.0, 180.0)) < 14.0 or absf(wrapf(deg - 270.0, -180.0, 180.0)) < 14.0:
			continue
		var pos := _polar(9.75, deg)
		var banner := Node3D.new()
		banner.position = pos + Vector3(0, 3.6, 0)
		banner.rotation.y = _yaw_in(pos)
		root.add_child(banner)
		var fallen2: bool = ids[i] in GameManager.fallen_colonies
		var colour := Color.from_hsv(float(i) / float(ids.size()), 0.55, 0.6) if not fallen2 else Color(0.2, 0.2, 0.22)
		_b(banner, Vector3(1.4, 2.6, 0.06), Vector3.ZERO, colour)
		_b(banner, Vector3(1.6, 0.08, 0.1), Vector3(0, 1.35, 0), Color(0.6, 0.5, 0.3))
		_label(banner, ColonyData.colony_name(ids[i]) if not fallen2 else ColonyData.colony_name(ids[i]) + " (lost)", Vector3(0, 0.1, 0.06), 36, 0.0085, Color(1, 1, 1))
	_plant(root, _polar(9.0, 90.0 + 28.0))
	_plant(root, _polar(9.0, 270.0 - 28.0))


# --- The council session (a conversation with "council", see data/dialogue_data.gd) ---

func _open_council() -> void:
	var panel := DialoguePanel.create("council")
	_open_overlay(panel)


# --- Floor 6: Hospital ---

const HOSPITAL_LINES := [
	"Treatment bay: Clara checks your pulse, shines a light in your eyes and pronounces you 'annoyingly healthy'.",
	"Treatment bay: Hart stitches an old scratch you forgot about. 'Keepers always forget,' she says.",
	"Treatment bay: a quick scan, a cold gel pack, a lecture on sleep. You feel better already.",
]
var _hospital_index := 0


func _treat() -> void:
	_say(HOSPITAL_LINES[_hospital_index % HOSPITAL_LINES.size()], 6.0)
	_hospital_index += 1


# --- Floor 5: Mess Hall and Rec Room ---

const MESS_LINES := [
	"Serving hatch: Dot slides you a bowl of Daniel's soup. It tastes better than Pete says.",
	"Serving hatch: flatbread, beans and a pickled something. 'Eat it before it eats you,' says Dot.",
	"Serving hatch: a mug of hot, sweet tea. It warms your hands, and your mood.",
]
var _mess_index := 0


func _mess_meal() -> void:
	_say(MESS_LINES[_mess_index % MESS_LINES.size()], 6.0)
	_mess_index += 1


func _furnish_mess(root: Node3D) -> void:
	_c(root, 8.0, 0.03, Vector3(0, 0.02, 0), Color(0.3, 0.22, 0.16), 0.0, false, 40)
	# Long tables with benches in a rough ring, each with a hanging lamp.
	for deg in [20.0, 60.0, 140.0, 180.0, 220.0, 320.0]:
		var pos := _polar(5.2, deg)
		var table := Node3D.new()
		table.position = pos
		table.rotation.y = _yaw_in(pos) + PI * 0.5
		root.add_child(table)
		_b(table, Vector3(2.8, 0.08, 0.9), Vector3(0, 0.78, 0), Color(0.55, 0.4, 0.26), 0.0, true)
		for sx in [-1.2, 1.2]:
			_b(table, Vector3(0.1, 0.78, 0.7), Vector3(sx, 0.39, 0), Color(0.3, 0.25, 0.2))
		for sz in [-0.8, 0.8]:
			_b(table, Vector3(2.6, 0.08, 0.3), Vector3(0, 0.48, sz), Color(0.45, 0.32, 0.2))
			_b(table, Vector3(0.08, 0.48, 0.2), Vector3(-1.1, 0.24, sz), Color(0.25, 0.2, 0.16))
			_b(table, Vector3(0.08, 0.48, 0.2), Vector3(1.1, 0.24, sz), Color(0.25, 0.2, 0.16))
		_cyl(table, 0.07, 0.1, Vector3(-0.5, 0.88, 0), _mat(Color(0.85, 0.85, 0.9)), 8)
		_cyl(table, 0.07, 0.1, Vector3(0.5, 0.88, 0), _mat(Color(0.85, 0.85, 0.9)), 8)
		_cyl(table, 0.02, 2.4, Vector3(0, 3.4, 0), _mat(Color(0.2, 0.2, 0.22)), 6)
		_cyl(table, 0.35, 0.2, Vector3(0, 2.1, 0), _off_mat(Color(1.0, 0.85, 0.55), 2.0), 10)
		for bench_z in [-0.8, 0.8]:
			for bench_x in [-0.9, 0.0, 0.9]:
				_register_seat(table, Vector3(bench_x, 0, bench_z), Vector3(0, 0, -signf(bench_z)), "bench")
		for tx in [-1.0, 0.0, 1.0]:
			InteriorKit.place_setting(table, Vector3(tx, 0.82, -0.27), Color(0.95, 0.95, 0.92))
			InteriorKit.place_setting(table, Vector3(tx, 0.82, 0.27), Color(0.9, 0.93, 0.98))
	# The serving counter with hot pots, a tray stack and a steam pipe.
	var counter_pos := _polar(8.9, 90.0)
	var counter := Node3D.new()
	counter.position = counter_pos
	counter.rotation.y = _yaw_in(counter_pos)
	root.add_child(counter)
	_b(counter, Vector3(5.0, 1.0, 0.9), Vector3(0, 0.5, 0), Color(0.7, 0.72, 0.76), 0.0, true)
	_b(counter, Vector3(5.2, 0.08, 1.0), Vector3(0, 1.02, 0), Color(0.5, 0.52, 0.58))
	for k in 4:
		_cyl(counter, 0.28, 0.4, Vector3(-1.8 + 1.2 * float(k), 1.25, 0.0), _off_mat(Color(1.0, 0.55, 0.25), 0.8), 10)
		_cyl(counter, 0.29, 0.06, Vector3(-1.8 + 1.2 * float(k), 1.47, 0.0), _mat(Color(0.6, 0.62, 0.68), 0.0, 0.6), 10)
	_b(counter, Vector3(5.0, 0.12, 0.5), Vector3(0, 3.0, -0.4), Color(0.4, 0.42, 0.48))
	_label(counter, "HOT MEALS: SOUP, FLATBREAD, TEA", Vector3(0, 2.4, -0.38), 40, 0.007, Color(1.0, 0.9, 0.6))
	InteriorKit.serving_extras(counter)
	# Jukebox, vending machine and a notice board.
	var juke_pos := _polar(9.3, 200.0)
	var juke := Node3D.new()
	juke.position = juke_pos
	juke.rotation.y = _yaw_in(juke_pos)
	root.add_child(juke)
	_b(juke, Vector3(1.0, 1.9, 0.7), Vector3(0, 0.95, 0), Color(0.5, 0.15, 0.25), 0.0, true)
	_box(juke, Vector3(0.7, 0.6, 0.05), Vector3(0, 1.4, 0.36), _off_mat(Color(1.0, 0.6, 0.9), 1.6))
	_c(juke, 0.35, 0.3, Vector3(0, 0.3, 0.3), Color(0.15, 0.12, 0.15), 0.0, false, 10)
	_label(juke, "JUKEBOX", Vector3(0, 1.95, 0.36), 32, 0.007, Color(1.0, 0.7, 0.9))
	var vend_pos := _polar(9.3, 230.0)
	var vend := Node3D.new()
	vend.position = vend_pos
	vend.rotation.y = _yaw_in(vend_pos)
	root.add_child(vend)
	_b(vend, Vector3(1.1, 2.0, 0.8), Vector3(0, 1.0, 0), Color(0.2, 0.3, 0.55), 0.0, true)
	for row in 4:
		for col in 3:
			_box(vend, Vector3(0.25, 0.25, 0.04), Vector3(-0.3 + 0.3 * float(col), 1.7 - 0.3 * float(row), 0.42), _off_mat(Color.from_hsv(0.13 * float(row + col), 0.7, 0.9), 1.0))
	var board_pos := _polar(9.75, 330.0)
	var board := Node3D.new()
	board.position = board_pos + Vector3(0, 2.2, 0)
	board.rotation.y = _yaw_in(board_pos)
	root.add_child(board)
	_b(board, Vector3(2.4, 1.4, 0.08), Vector3.ZERO, Color(0.45, 0.32, 0.2))
	_label(board, "ROTA\nWATCH: HALE\nKITCHEN: CHARLIE\nTRAINING: 18:00\nCOUNCIL: FRI", Vector3(0, 0, 0.06), 28, 0.008, Color(0.95, 0.95, 0.85))
	# Rec corner: a pool table and a dartboard.
	var pool := Node3D.new()
	pool.position = _polar(4.4, 270.0 + 50.0)
	pool.rotation.y = 0.4
	root.add_child(pool)
	_b(pool, Vector3(2.2, 0.15, 1.2), Vector3(0, 0.85, 0), Color(0.12, 0.5, 0.3), 0.0, true)
	_b(pool, Vector3(2.4, 0.18, 0.12), Vector3(0, 0.92, 0.6), Color(0.35, 0.22, 0.14))
	_b(pool, Vector3(2.4, 0.18, 0.12), Vector3(0, 0.92, -0.6), Color(0.35, 0.22, 0.14))
	_b(pool, Vector3(0.12, 0.18, 1.2), Vector3(1.1, 0.92, 0), Color(0.35, 0.22, 0.14))
	_b(pool, Vector3(0.12, 0.18, 1.2), Vector3(-1.1, 0.92, 0), Color(0.35, 0.22, 0.14))
	for sx in [-0.95, 0.95]:
		for sz in [-0.45, 0.45]:
			_b(pool, Vector3(0.12, 0.85, 0.12), Vector3(sx, 0.42, sz), Color(0.25, 0.17, 0.12))
	for k in 6:
		_blob(pool, 0.05, Vector3(0.2 + 0.1 * float(k % 3), 0.97, -0.1 + 0.1 * floorf(float(k) / 3.0)), Color.from_hsv(0.15 * float(k), 0.8, 0.9))
	var dart_pos := _polar(9.75, 300.0)
	var dart := Node3D.new()
	dart.position = dart_pos + Vector3(0, 1.8, 0)
	dart.rotation.y = _yaw_in(dart_pos)
	root.add_child(dart)
	for i in 3:
		var disc := _cyl(dart, 0.5 - 0.15 * float(i), 0.04, Vector3(0, 0, 0.02 * float(i)), _mat(Color(0.9, 0.15, 0.15) if i % 2 == 0 else Color(0.95, 0.95, 0.9)), 16)
		disc.rotation_degrees = Vector3(90, 0, 0)
	_plant(root, _polar(9.0, 90.0 + 25.0))
	_plant(root, _polar(9.0, 90.0 - 25.0))


# --- Floor 10: Armoury and Vault ---

const ARMOURY_LINES := [
	"Weapon racks: energy rifles, carbines, scatterguns, each oiled and tagged. Bram has tagged one 'for emergencies and arguments'.",
	"Weapon racks: a laser cannon on a stand, lens wrapped in cloth. 'Do not look at it,' says Quill. 'It looks back.'",
	"Weapon racks: boxes of cells, labelled in three different handwritings. One label reads 'definitely not explosive'.",
]
var _armoury_index := 0


func _armoury_browse() -> void:
	_say(ARMOURY_LINES[_armoury_index % ARMOURY_LINES.size()], 7.0)
	_armoury_index += 1


## The racks and the vault open the real Armoury screen.
func _armoury_open() -> void:
	SceneLoader.go("res://scenes/ui/armoury.tscn")


## The vault console: a summary of everything the base owns.
func _vault_summary() -> void:
	var lines: Array[String] = []
	for id in ItemData.ITEMS:
		var count := int(GameManager.inventory.get(id, 0))
		if count > 0 and String(ItemData.ITEMS[id].get("type", "")) != "raw":
			lines.append("%s x%d" % [ItemData.ITEMS[id]["name"], count])
	GameManager.open_story(["Qubits in the vault: %d\n\n%s" % [GameManager.qubits, "\n".join(lines) if not lines.is_empty() else "Nothing yet."]], "THE VAULT")


func _furnish_armoury(root: Node3D) -> void:
	_c(root, 8.0, 0.03, Vector3(0, 0.02, 0), Color(0.18, 0.2, 0.22), 0.0, false, 40)
	# Weapon racks round the wall: long guns on pegs.
	for k in 11:
		var deg := 15.0 + 22.0 * float(k)
		if absf(wrapf(deg - 90.0, -180.0, 180.0)) < 12.0 or absf(wrapf(deg - 270.0, -180.0, 180.0)) < 14.0 or absf(wrapf(deg - 150.0, -180.0, 180.0)) < 12.0:
			continue
		var pos := _polar(9.55, deg)
		var rack := Node3D.new()
		rack.position = pos
		rack.rotation.y = _yaw_in(pos)
		root.add_child(rack)
		_b(rack, Vector3(2.0, 2.4, 0.12), Vector3(0, 1.4, 0), Color(0.22, 0.24, 0.28), 0.0, true)
		for g in 4:
			var barrel := _b(rack, Vector3(0.07, 0.07, 1.0 + 0.1 * float(g % 2)), Vector3(-0.7 + 0.45 * float(g), 1.7, 0.15), Color(0.12, 0.12, 0.14))
			barrel.rotation_degrees = Vector3(0, 90, 0)
			barrel.scale = Vector3(1, 1, 1)
			_b(rack, Vector3(0.1, 0.1, 0.4), Vector3(-0.7 + 0.45 * float(g), 1.65, 0.15), Color(0.35, 0.25, 0.18))
		for g in 4:
			_b(rack, Vector3(0.3, 0.2, 0.18), Vector3(-0.7 + 0.45 * float(g), 0.9, 0.18), Color(0.3, 0.38, 0.3))
		_box(rack, Vector3(1.8, 0.05, 0.05), Vector3(0, 2.4, 0.08), _off_mat(Color(1.0, 0.5, 0.3), 1.2))
		for g in 3:
			InteriorKit.rifle(rack, Vector3(-0.45 + 0.45 * float(g), 2.05, 0.15), Color(0.3, 0.95, 1.0))
		for g in 4:
			InteriorKit.helmet(rack, Vector3(-0.7 + 0.45 * float(g), 0.58, 0.2), Color(0.28, 0.34, 0.3))
	# Central display case with a glowing rifle and two armour stands.
	_b(root, Vector3(1.6, 0.9, 0.8), Vector3(0, 0.45, 0), Color(0.15, 0.17, 0.2), 0.0, true)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.9, 1.0, 0.15)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_box(root, Vector3(1.6, 0.7, 0.8), Vector3(0, 1.25, 0), glass)
	_box(root, Vector3(1.2, 0.1, 0.12), Vector3(0, 1.1, 0), _off_mat(Color(0.3, 0.95, 1.0), 2.0))
	_box(root, Vector3(0.3, 0.2, 0.1), Vector3(-0.5, 1.0, 0), _mat(Color(0.12, 0.12, 0.14)))
	for sx in [-3.0, 3.0]:
		var stand := Node3D.new()
		stand.position = Vector3(sx, 0, 1.5)
		root.add_child(stand)
		_cyl(stand, 0.4, 0.1, Vector3(0, 0.05, 0), _mat(Color(0.2, 0.2, 0.24)), 8)
		_box(stand, Vector3(0.1, 1.0, 0.1), Vector3(0, 0.6, 0), _mat(Color(0.25, 0.25, 0.28)))
		_box(stand, Vector3(0.55, 0.7, 0.3), Vector3(0, 1.4, 0), _mat(Color(0.3, 0.45, 0.65), 0.2, 0.4))
		_blob(stand, 0.2, Vector3(0, 1.95, 0), Color(0.3, 0.45, 0.65))
		for side in [-1.0, 1.0]:
			_b(stand, Vector3(0.14, 0.6, 0.14), Vector3(side * 0.38, 1.35, 0), Color(0.3, 0.45, 0.65))
	# The vault door: a big round steel door with spokes and glowing locks.
	var door_pos := _polar(9.6, 150.0)
	var door := Node3D.new()
	door.position = door_pos + Vector3(0, 2.0, 0)
	door.rotation.y = _yaw_in(door_pos)
	root.add_child(door)
	_b(door, Vector3(3.6, 3.6, 0.3), Vector3.ZERO, Color(0.2, 0.22, 0.26), 0.0, true)
	var disc := _cyl(door, 1.4, 0.3, Vector3(0, 0, 0.2), _mat(Color(0.5, 0.52, 0.58), 0.0, 0.8), 20)
	disc.rotation_degrees = Vector3(90, 0, 0)
	for s in 4:
		var spoke := _b(door, Vector3(2.4, 0.14, 0.14), Vector3(0, 0, 0.4), Color(0.7, 0.72, 0.78))
		spoke.rotation_degrees = Vector3(0, 0, 45.0 * float(s))
	for s in 8:
		var a := TAU * float(s) / 8.0
		_box(door, Vector3(0.18, 0.18, 0.1), Vector3(cos(a) * 1.6, sin(a) * 1.6, 0.3), _off_mat(Color(1.0, 0.7, 0.2), 1.6))
	_label(door, "VAULT", Vector3(0, 2.2, 0.2), 56, 0.012, Color(1.0, 0.85, 0.4))
	# Safe-deposit wall with qubit crystals glowing in a case.
	for row in 4:
		for col in 6:
			_b(root, Vector3(0.45, 0.35, 0.1), _polar(9.6, 210.0 + 4.0 * float(col), 0.5 + 0.4 * float(row)) - Vector3(0, 0, 0), Color(0.3, 0.32, 0.36))
	for k in 5:
		var crystal := _cyl(root, 0.14, 0.5, _polar(2.6, 72.0 * float(k), 1.2), _off_mat(Color(0.3, 0.95, 1.0), 2.2), 4)
		crystal.rotation_degrees = Vector3(0, 45, 0)
	_plant(root, _polar(9.0, 90.0 + 25.0))


func _furnish_hospital(root: Node3D) -> void:
	_c(root, 8.0, 0.03, Vector3(0, 0.02, 0), Color(0.82, 0.88, 0.9), 0.0, false, 40)
	# Eight beds round the walls, each with a curtain, an IV stand and a heart monitor.
	for k in 9:
		var deg := 20.0 + 17.5 * float(k)
		if absf(wrapf(deg - 90.0, -180.0, 180.0)) < 12.0:
			continue
		var pos := _polar(8.6, deg)
		var bed := Node3D.new()
		bed.position = pos
		bed.rotation.y = _yaw_in(pos)
		root.add_child(bed)
		_b(bed, Vector3(1.0, 0.35, 2.1), Vector3(0, 0.45, 0.2), Color(0.7, 0.72, 0.78), 0.0, true)
		_b(bed, Vector3(0.94, 0.16, 1.9), Vector3(0, 0.7, 0.25), Color(0.95, 0.96, 1.0))
		_b(bed, Vector3(0.6, 0.12, 0.4), Vector3(0, 0.82, -0.55), Color(1.0, 1.0, 1.0))
		_b(bed, Vector3(1.04, 0.5, 0.06), Vector3(0, 0.9, -0.85), Color(0.5, 0.55, 0.65))
		_b(bed, Vector3(1.0, 0.3, 0.9), Vector3(0, 0.82, 0.55), Color(0.35, 0.6, 0.75))
		var stand := Vector3(0.8, 0, -0.3)
		_cyl(bed, 0.02, 1.8, stand + Vector3(0, 0.9, 0), _mat(Color(0.7, 0.7, 0.75), 0.0, 0.6), 6)
		_b(bed, Vector3(0.14, 0.24, 0.05), stand + Vector3(0, 1.75, 0), Color(0.8, 0.9, 1.0))
		_box(bed, Vector3(0.5, 0.35, 0.06), Vector3(-0.9, 1.35, -0.7), _off_mat(Color(0.3, 1.0, 0.5), 1.5))
		_label(bed, "~/\\~", Vector3(-0.9, 1.35, -0.66), 36, 0.007, Color(0.05, 0.2, 0.1))
		# A curtain on a rail: a translucent blue panel.
		var curtain := StandardMaterial3D.new()
		curtain.albedo_color = Color(0.45, 0.65, 0.85, 0.35)
		curtain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		curtain.cull_mode = BaseMaterial3D.CULL_DISABLED
		_box(bed, Vector3(0.05, 1.9, 1.7), Vector3(-0.6, 1.2, 0.35), curtain)
		InteriorKit.ward_bed_extras(bed)
	# Operating theatre in the middle: table, big lamp, instrument tray and monitor.
	_b(root, Vector3(1.0, 0.12, 2.2), Vector3(0, 0.95, 0), Color(0.85, 0.9, 0.95), 0.0, true)
	_c(root, 0.25, 0.9, Vector3(0, 0.45, 0), Color(0.5, 0.52, 0.6), 0.0, false, 8)
	_b(root, Vector3(0.7, 0.05, 0.4), Vector3(1.2, 1.0, 0.3), Color(0.8, 0.82, 0.88))
	_cyl(root, 0.03, 2.2, Vector3(1.0, 1.1, 0.3), _mat(Color(0.7, 0.7, 0.75), 0.0, 0.6), 6)
	_cyl(root, 0.7, 0.12, Vector3(0, 3.6, 0), _off_mat(Color(1.0, 1.0, 0.9), 2.0), 12)
	for s in 6:
		_cyl(root, 0.09, 0.14, _polar(0.5, 60.0 * float(s), 3.55), _off_mat(Color(1.0, 1.0, 0.8), 2.5), 6)
	_box(root, Vector3(0.1, 2.5, 0.1), Vector3(0, 4.9, 0), _mat(Color(0.6, 0.6, 0.66)))
	_box(root, Vector3(0.7, 0.5, 0.06), Vector3(-1.6, 1.5, 0.0), _off_mat(Color(0.3, 1.0, 0.5), 1.5))
	# Red cross on the wall and a pharmacy shelf with bottles.
	var cross_pos := _polar(9.75, 200.0)
	var cross := Node3D.new()
	cross.position = cross_pos + Vector3(0, 3.6, 0)
	cross.rotation.y = _yaw_in(cross_pos)
	root.add_child(cross)
	_box(cross, Vector3(2.2, 0.6, 0.1), Vector3.ZERO, _off_mat(Color(1.0, 0.2, 0.2), 1.6))
	_box(cross, Vector3(0.6, 2.2, 0.1), Vector3.ZERO, _off_mat(Color(1.0, 0.2, 0.2), 1.6))
	_label(cross, "HOSPITAL", Vector3(0, -1.6, 0.06), 48, 0.01, Color(0.9, 1.0, 1.0))
	for deg in [250.0, 232.0, 328.0, 346.0]:
		_shelf(root, deg)
	for deg in [150.0, 170.0]:
		var wheel_pos := _polar(7.0, deg)
		_b(root, Vector3(0.6, 0.08, 0.6), wheel_pos + Vector3(0, 0.5, 0), Color(0.2, 0.25, 0.35))
		_b(root, Vector3(0.6, 0.6, 0.08), wheel_pos + Vector3(0, 0.85, -0.3), Color(0.2, 0.25, 0.35))
		for side in [-1.0, 1.0]:
			var w := _c(root, 0.3, 0.05, wheel_pos + Vector3(side * 0.34, 0.3, 0), Color(0.1, 0.1, 0.12), 0.0, false, 10)
			w.rotation_degrees = Vector3(0, 0, 90)
	_plant(root, _polar(9.0, 90.0 + 25.0))
	_plant(root, _polar(9.0, 90.0 - 25.0))


# --- Floor 12: Laboratory ---

const LAB_LINES := [
	"Experiment 14: specimen exposed to the beacon light. It stopped moving toward the wall and moved toward the lamp instead. Whitlock underlined the word 'toward' three times.",
	"Experiment 21: specimens respond to sound at a particular pitch. Ayres hums it by accident and all four tanks swirl.",
	"Experiment 27: the creatures are not made of anything we know. The shell is a lattice grown, not formed.",
	"Experiment 33: a captured specimen pushed a plate of food back through the slot. Nobody knows what that means yet.",
	"Experiment 40: Subject 6 has stopped eating. Ayres wants it released. Whitlock wants more data. Nobody has decided.",
]
var _lab_index := 0
var _lab_aliens: Array = []  # {"node","base","phase"}


func _lab_terminal() -> void:
	_say(LAB_LINES[_lab_index % LAB_LINES.size()], 8.0)
	_lab_index += 1


## A low-poly alien: segmented body, four legs, three eyes, a spiked back.
func _alien(parent: Node3D, scale_value: float, tint: Color) -> Node3D:
	var alien := Node3D.new()
	alien.scale = Vector3.ONE * scale_value
	parent.add_child(alien)
	var body := _blob(alien, 0.5, Vector3(0, 0.7, 0), tint)
	body.scale = Vector3(1.0, 0.7, 1.5)
	var head := _blob(alien, 0.28, Vector3(0, 0.85, -0.75), tint.lightened(0.1))
	head.scale = Vector3(1.0, 0.9, 1.2)
	for e in 3:
		_b(alien, Vector3(0.09, 0.09, 0.05), Vector3(-0.12 + 0.12 * float(e), 0.92, -1.0), Color(0.5, 1.0, 0.3), 2.5)
	for side in [-1.0, 1.0]:
		for z in [-0.35, 0.4]:
			var leg := _b(alien, Vector3(0.08, 0.5, 0.08), Vector3(side * 0.45, 0.35, z), tint.darkened(0.3))
			leg.rotation_degrees = Vector3(0, 0, -side * 25.0)
	for s in 5:
		var spike := _b(alien, Vector3(0.07, 0.3, 0.07), Vector3(0, 1.15, -0.35 + 0.22 * float(s)), tint.darkened(0.4))
		spike.rotation_degrees = Vector3(20, 0, 0)
	_b(alien, Vector3(0.1, 0.1, 0.5), Vector3(0, 0.6, 0.95), tint.darkened(0.2))
	return alien


func _furnish_lab(root: Node3D) -> void:
	_c(root, 8.0, 0.03, Vector3(0, 0.02, 0), Color(0.16, 0.22, 0.2), 0.0, false, 40)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.5, 0.95, 0.8, 0.14)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Containment cells for living aliens on the far side: glass, energy bars, a pacing creature.
	for k in 4:
		var deg := 130.0 + 20.0 * float(k)
		var pos := _polar(8.4, deg)
		var cell := Node3D.new()
		cell.position = pos
		cell.rotation.y = _yaw_in(pos)
		root.add_child(cell)
		_b(cell, Vector3(2.6, 0.12, 2.6), Vector3(0, 0.06, 0.3), Color(0.12, 0.14, 0.16))
		_box(cell, Vector3(2.6, 2.6, 0.05), Vector3(0, 1.4, 1.55), glass)
		_box(cell, Vector3(0.05, 2.6, 2.6), Vector3(-1.3, 1.4, 0.3), glass)
		_box(cell, Vector3(0.05, 2.6, 2.6), Vector3(1.3, 1.4, 0.3), glass)
		for bar in 7:
			_box(cell, Vector3(0.04, 2.6, 0.04), Vector3(-1.2 + 0.4 * float(bar), 1.4, 1.62), _off_mat(Color(1.0, 0.45, 0.2), 2.0))
		_box(cell, Vector3(2.6, 0.08, 0.1), Vector3(0, 2.7, 1.62), _off_mat(Color(1.0, 0.45, 0.2), 2.0))
		_label(cell, "SUBJECT %d" % (k + 3), Vector3(0, 3.0, 1.55), 36, 0.008, Color(1.0, 0.6, 0.4))
		var holder := Node3D.new()
		holder.position = Vector3(0, 0.1, 0.3)
		cell.add_child(holder)
		var creature := _alien(holder, 0.9, Color(0.25, 0.4, 0.3) if k % 2 == 0 else Color(0.35, 0.3, 0.45))
		creature.name = "alien"
		_lab_aliens.append({"node": holder, "phase": float(k) * 1.3, "kind": "pace"})
	# Dissection / examination table in the middle with a sedated specimen and a scanner arch.
	_b(root, Vector3(1.4, 0.12, 2.6), Vector3(0, 0.95, 0), Color(0.75, 0.8, 0.82), 0.0, true)
	_c(root, 0.3, 0.9, Vector3(0, 0.45, 0), Color(0.4, 0.42, 0.48), 0.0, false, 8)
	var sedated := _alien(root, 0.7, Color(0.3, 0.35, 0.3))
	sedated.position = Vector3(0, 1.0, 0)
	for z in [-0.8, 0.0, 0.8]:
		_b(root, Vector3(1.55, 0.06, 0.1), Vector3(0, 1.62, z), Color(0.8, 0.8, 0.85))
	var arch := MeshInstance3D.new()
	var arch_mesh := TorusMesh.new()
	arch_mesh.inner_radius = 1.0
	arch_mesh.outer_radius = 1.1
	arch_mesh.rings = 24
	arch_mesh.ring_segments = 6
	arch_mesh.material = _off_mat(Color(0.4, 1.0, 0.8), 1.8)
	arch.mesh = arch_mesh
	arch.position = Vector3(0, 1.8, 0)
	arch.rotation_degrees = Vector3(90, 0, 0)
	root.add_child(arch)
	_spinners.append({"node": arch, "speed": 0.7, "axis": "y", "core": true})
	_cyl(root, 0.8, 0.14, Vector3(0, 4.2, 0), _off_mat(Color(0.9, 1.0, 0.95), 2.0), 12)
	# Specimen tanks with floating creatures, on the other side.
	for deg in [330.0, 350.0, 10.0, 30.0]:
		var pos := _polar(8.2, deg)
		_c(root, 0.8, 0.3, pos + Vector3(0, 0.15, 0), Color(0.15, 0.17, 0.2), 0.0, true, 14)
		_cyl(root, 0.7, 2.6, pos + Vector3(0, 1.6, 0), _off_mat(Color(0.3, 1.0, 0.6), 0.6), 14)
		_cyl(root, 0.74, 0.2, pos + Vector3(0, 3.0, 0), _mat(Color(0.15, 0.17, 0.2)), 14)
		var floater := Node3D.new()
		floater.position = pos + Vector3(0, 1.4, 0)
		root.add_child(floater)
		_alien(floater, 0.35, Color(0.2, 0.5, 0.3))
		_lab_aliens.append({"node": floater, "phase": deg * 0.05, "kind": "float", "base": floater.position.y})
	# Benches with microscopes and flasks, and a biohazard sign.
	for deg in [205.0, 223.0, 241.0]:
		var pos := _polar(8.6, deg)
		var bench := Node3D.new()
		bench.position = pos
		bench.rotation.y = _yaw_in(pos)
		root.add_child(bench)
		_b(bench, Vector3(2.0, 0.9, 0.8), Vector3(0, 0.45, 0.3), Color(0.8, 0.82, 0.85), 0.0, true)
		_b(bench, Vector3(0.2, 0.4, 0.2), Vector3(-0.5, 1.1, 0.3), Color(0.15, 0.15, 0.2))
		_b(bench, Vector3(0.1, 0.1, 0.35), Vector3(-0.5, 1.35, 0.4), Color(0.15, 0.15, 0.2))
		for f in 3:
			_cyl(bench, 0.1, 0.25, Vector3(0.2 + 0.25 * float(f), 1.02, 0.3), _off_mat(Color.from_hsv(0.3 + 0.2 * float(f), 0.8, 0.9), 1.2), 8)
		InteriorKit.microscope(bench, Vector3(-0.85, 0.9, 0.3))
		InteriorKit.beaker(bench, Vector3(0.88, 0.9, 0.55), Color(0.4, 1.0, 0.6))
		InteriorKit.beaker(bench, Vector3(0.78, 0.9, 0.1), Color(1.0, 0.6, 0.3), 0.2)
	var sign_pos := _polar(9.75, 180.0)
	var warn := Node3D.new()
	warn.position = sign_pos + Vector3(0, 3.5, 0)
	warn.rotation.y = _yaw_in(sign_pos)
	root.add_child(warn)
	_b(warn, Vector3(2.6, 1.6, 0.08), Vector3.ZERO, Color(0.95, 0.5, 0.1))
	_label(warn, "BIOHAZARD", Vector3(0, 0.3, 0.06), 56, 0.012, Color(0.05, 0.05, 0.05))
	_label(warn, "CONTAINMENT LEVEL 4", Vector3(0, -0.35, 0.06), 30, 0.008, Color(0.05, 0.05, 0.05))
	_plant(root, _polar(9.0, 90.0 + 25.0))


## Gentle animation for the lab creatures: cell occupants pace, tank occupants float.
func _animate_lab(t: float) -> void:
	var lit := not GameManager.core_off()
	for entry in _lab_aliens:
		var alien_ref: Variant = entry["node"]
		if not is_instance_valid(alien_ref):
			continue
		var node := alien_ref as Node3D
		var phase: float = entry["phase"]
		if String(entry["kind"]) == "float":
			if lit:
				node.position.y = float(entry["base"]) + sin(t * 0.8 + phase) * 0.25
				node.rotation.y = t * 0.4 + phase
		elif lit:
			node.position.x = sin(t * 0.7 + phase) * 0.7
			node.rotation.y = (PI * 0.5) if cos(t * 0.7 + phase) > 0.0 else (-PI * 0.5)


# --- People ---

func _build_npcs() -> void:
	for id in DialogueData.ids():
		var data: Dictionary = DialogueData.get_person(id)
		var f := int(data["floor"])
		if f < 1:
			continue
		var npc := NpcScript.new()
		_roots[f].add_child(npc)
		npc.setup(str(data["name"]), deg_to_rad(float(data["angle"])), float(data["ring"]), data["color"], int(data["variant"]), data.get("look", {}))
		# Staff do their jobs rather than wave: the wave is dropped unless it is all they have.
		var acts: Array = data.get("acts", [])
		var busy: Array = acts.filter(func(a): return str(a) != "wave")
		if not busy.is_empty():
			acts = busy
		npc.configure(id, float(data["scale"]), deg_to_rad(float(data["arc"])), acts)
		npc.seat_chance = 0.3
		_npcs.append({"node": npc, "id": id, "floor": f, "home_floor": f})


# --- Player and UI ---

## Night routine: the night crew stays at their posts, everyone else sleeps on a cot
## in the family quarters (floor 3). In the morning they walk back to their floors.
func _update_sleepers() -> void:
	var night := GameManager.is_night()
	if night == _was_night:
		return
	_was_night = night
	if night:
		var slot := 0
		for entry in _npcs:
			if str(entry["id"]) in NIGHT_CREW or slot >= _cots.size():
				continue
			var node = entry["node"]
			node.sleep_at(_cots[slot] as Node3D)
			entry["asleep"] = true
			entry["floor"] = 3
			slot += 1
		_cot_root.visible = true
		_refresh_crowd()
		_say("Night: the crew have turned in. Cots are out in the family quarters.", 4.0)
	else:
		for entry in _npcs:
			if not bool(entry.get("asleep", false)):
				continue
			var node = entry["node"]
			node.wake()
			entry["asleep"] = false
			entry["floor"] = int(entry["home_floor"])
		_cot_root.visible = false
		_refresh_crowd()
		_say("Morning: the lighthouse is waking up.", 3.5)


func _build_player() -> void:
	_player = PlayerScript.new()
	_player.set("touch", Gamepad)
	_floor = last_floor if FLOORS.has(last_floor) else 1
	var deg := LIFT_ANGLE
	for s in _stations:
		if str(s["id"]) == last_station_id and int(s["floor"]) == last_floor:
			deg = float(s["angle"])
	_player.position = _arrival(_floor, deg)
	_player.rotation.y = _look_in(deg)
	add_child(_player)


func _arrival(f: int, deg: float) -> Vector3:
	var local := _polar(5.8, deg)
	return Vector3(local.x + _annex_dx(f), -float(_level(f) - 1) * FLOOR_GAP, local.z)


func _look_in(deg: float) -> float:
	var local := _polar(5.8, deg)
	return atan2(local.x, local.z)


## The bottom prompt shows only while it has something to say.
func _set_prompt(text: String) -> void:
	_prompt.text = text
	_prompt.visible = text != ""


## HUD plate: navy fill, thin cyan edge, and a thicker accent stripe down the left side.
func _hud_plate(stripe: Color) -> StyleBoxFlat:
	var box := MenuKit.style(Color(0.03, 0.08, 0.14, 0.88), Color(0.3, 0.88, 1.0, 0.35), 1, 3)
	box.border_width_left = 4
	box.border_color = stripe
	box.content_margin_left = 14.0
	box.content_margin_right = 16.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	return box


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var stats := PanelContainer.new()
	stats.add_theme_stylebox_override("panel", _hud_plate(Color(1.0, 0.8, 0.3)))
	stats.position = Vector2(20, 20)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stats)
	var box := VBoxContainer.new()
	stats.add_child(box)
	_floor_label = Label.new()
	_floor_label.add_theme_font_size_override("font_size", 20)
	_floor_label.modulate = Color(1.0, 0.8, 0.3)
	box.add_child(_floor_label)
	_rank_label = Label.new()
	_rank_label.add_theme_font_size_override("font_size", 22)
	box.add_child(_rank_label)
	_qubit_label = Label.new()
	_qubit_label.add_theme_font_size_override("font_size", 22)
	box.add_child(_qubit_label)
	_stam_bar = ProgressBar.new()
	_stam_bar.min_value = 0.0
	_stam_bar.max_value = 1.0
	_stam_bar.value = 1.0
	_stam_bar.show_percentage = false
	_stam_bar.custom_minimum_size = Vector2(170, 8)
	box.add_child(_stam_bar)
	_duty_label = Label.new()
	_duty_label.add_theme_font_size_override("font_size", 16)
	_duty_label.modulate = Color(0.75, 0.95, 1.0)
	box.add_child(_duty_label)

	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.55)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dot.offset_left = -2.5
	dot.offset_top = -2.5
	dot.offset_right = 2.5
	dot.offset_bottom = 2.5
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dot)

	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 28)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = -150
	_prompt.offset_bottom = -100
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.add_theme_stylebox_override("normal", _hud_plate(Color(0.3, 0.88, 1.0)))
	_prompt.add_theme_font_size_override("font_size", 24)
	_prompt.visible = false
	layer.add_child(_prompt)

	_toast = Label.new()
	_toast.add_theme_font_size_override("font_size", 24)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.custom_minimum_size = Vector2(640, 0)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.offset_top = 24
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_theme_stylebox_override("normal", _hud_plate(Color(1.0, 0.8, 0.3)))
	_toast.modulate.a = 0.0
	layer.add_child(_toast)

	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 5
	add_child(_overlay_layer)

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 20
	add_child(fade_layer)
	_alert = ColorRect.new()
	_alert.color = Color(1.0, 0.05, 0.05, 0.0)
	_alert.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_alert)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)

	# PC only: no touch controls (_touch stays null).


func _refresh_stats() -> void:
	var to_next := GameManager.points_to_next_rank()
	_rank_label.text = "%s   %s" % [GameManager.get_rank_name(), "(max rank)" if to_next == 0 else "(%d to next)" % to_next]
	_qubit_label.text = "%d qubits" % GameManager.qubits


func _welcome() -> void:
	var text := "Welcome back, %s." % GameManager.get_rank_name()
	if _floor == 1:
		for loan in GameManager.loans:
			if loan["borrower"] == LoanSystem.PLAYER and int(loan["due"]) <= 1:
				text += "\nDebt due after the next mission: %d qubits." % LoanSystem.owed(loan)
				break
		if GameManager.loan_requests.size() > 0:
			text += "\nA colony is asking for a loan at the Loans desk."
	_say(text, 5.0)


func _say(text: String, seconds: float = 4.0) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	_toast_time = seconds


# --- Floors and the elevator ---

func _show_floor(f: int, announce: bool = true) -> void:
	_floor = f
	if is_instance_valid(_board_label):
		_board_label.text = _board_text()
	for key in _roots:
		_roots[key].visible = (_host_of(int(key)) == _host_of(f))
	_refresh_crowd()
	_set_floor_label(f)
	_duty_floor(f)
	if _world_env != null:
		_world_env.environment = _env_deck if f == 0 else _env_in
		if f == 0:
			_refresh_deck_sky()
	if announce:
		_say(("The roof: %s" % _floor_name(f)) if f == 0 else ("Floor %d: %s" % [_level(f), _floor_name(f)]), 2.5)


func _set_floor_label(f: int) -> void:
	_floor_label.text = ("ROOF  %s" % str(_floor_name(f)).to_upper()) if f == 0 else ("FLOOR %d  %s" % [_level(f), str(_floor_name(f)).to_upper()])


## Walking from room to room inside a joined floor: the room you stand in is the current floor.
func _track_room() -> void:
	var host := _host_of(_floor)
	var best := _floor
	var best_d := INF
	for key in _roots:
		var rid := int(key)
		if _host_of(rid) != host:
			continue
		var d := absf(_player.position.x - (_roots[key] as Node3D).position.x)
		if d < best_d:
			best_d = d
			best = rid
	if best != _floor:
		_floor = best
		_set_floor_label(best)
		_refresh_crowd()
		_say(str(_floor_name(best)), 2.0)
		_duty_floor(best)


func _travel_to(f: int) -> void:
	_close_overlay()
	if f == _floor or _travelling:
		return
	_travelling = true
	_player.enabled = false
	Sfx.play("alert", -10.0)
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.35)
	tween.tween_interval(0.5)
	tween.tween_callback(func():
		_player.position = _arrival(f, LIFT_ANGLE)
		_player.rotation.y = _look_in(LIFT_ANGLE)
		_player.velocity = Vector3.ZERO
		_show_floor(f))
	tween.tween_property(_fade, "color:a", 0.0, 0.4)
	tween.tween_callback(func():
		_travelling = false
		_player.enabled = true)


func _open_elevator() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(900, 0)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	panel.add_child(outer)
	var title := Label.new()
	title.text = "ELEVATOR"
	title.add_theme_font_size_override("font_size", 28)
	outer.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 430)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var box := GridContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.columns = 2
	box.add_theme_constant_override("h_separation", 8)
	box.add_theme_constant_override("v_separation", 6)
	scroll.add_child(box)
	for f in ORDER:
		var button := Button.new()
		var tag := "  (top)" if f == 0 else ("  (core)" if f == CORE_FLOOR else ("  (servers)" if f == SERVER_FLOOR else ("  (your room)" if f == ROOM_FLOOR else "")))
		button.text = "%s   %s%s%s" % ["Roof" if f == 0 else str(_level(f)), GROUP_NAMES.get(f, _floor_name(f)), tag, "   <  you are here" if f == _host_of(_floor) else ""]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(440, 46)
		button.disabled = (f == _floor)
		button.pressed.connect(_travel_to.bind(f))
		box.add_child(button)
	var close := Button.new()
	close.text = "Stay here"
	close.custom_minimum_size = Vector2(0, 52)
	close.pressed.connect(_close_overlay)
	outer.add_child(close)
	_open_overlay(panel)


# --- Big status screen (Command Centre) ---

func _refresh_screen() -> void:
	if _screen.is_empty():
		return
	var base_pct := float(GameManager.base_health) / float(GameManager.MAX_BASE_HEALTH)
	var core_pct := float(GameManager.core_integrity) / float(GameManager.MAX_CORE_INTEGRITY)
	var core_line := "OFFLINE" if GameManager.core_off() else "%d%%" % int(core_pct * 100.0)
	_screen["lighthouse"]["text"].text = "LIGHTHOUSE\n%s\nStructure   %d%%\nRibbons     %d of %d\n\n\nPower core  %s" % [GameClock.date_text(GameManager.day_count), int(base_pct * 100.0), GameManager.ribbons.size(), GameManager.RibbonData.count(), core_line]
	_set_bar(_screen["base"], base_pct)
	_set_bar(_screen["core"], 0.0 if GameManager.core_off() else core_pct)
	var standing := ColonyData.COLONIES.size() - GameManager.fallen_colonies.size()
	_screen["occupants"]["text"].text = "OCCUPANTS\n\n%d residents\n+ you, %s\n\nColonies %d of %d\nTurrets  %d\nQubits   %d" % [
		GameManager.occupant_count(), GameManager.get_rank_name(), standing, ColonyData.COLONIES.size(),
		GameManager.usable_turrets(), GameManager.qubits]
	# Fleet: one line per craft type, rolling like a ticker when the list is longer than the panel.
	_fleet_lines = []
	_fleet_total = 0
	for row in GameManager.fleet_rows():
		_fleet_total += int(row["count"])
		_fleet_lines.append("%s x%d  H%d" % [row["name"], row["count"], row["hull"]])
	_draw_fleet()


const FLEET_ROWS := 6
var _fleet_lines: Array[String] = []
var _fleet_total := 0
var _fleet_off := 0
var _fleet_timer := 0.0


func _draw_fleet() -> void:
	if _screen.is_empty() or not _screen.has("fleet"):
		return
	var text := "FLEET\n\n"
	var n := _fleet_lines.size()
	if n == 0:
		text += "No aircraft yet.\nBuy one at the\narmoury."
	else:
		var shown := mini(n, FLEET_ROWS)
		for i in shown:
			text += _fleet_lines[(_fleet_off + i) % n] + "\n"
		if n > FLEET_ROWS:
			text += "\n... %d more" % (n - FLEET_ROWS)
		text += "\n%d aircraft in total" % _fleet_total
	_screen["fleet"]["text"].text = text


func _tick_fleet(delta: float) -> void:
	if _fleet_lines.size() <= FLEET_ROWS:
		return
	_fleet_timer -= delta
	if _fleet_timer <= 0.0:
		_fleet_timer = 1.6
		_fleet_off = (_fleet_off + 1) % _fleet_lines.size()
		_draw_fleet()


func _set_bar(bar: Dictionary, pct: float) -> void:
	var width := 2.0
	var fill: MeshInstance3D = bar["fill"]
	fill.scale.x = maxf(0.02, pct)
	fill.position.x = -width * 0.5 + width * maxf(0.02, pct) * 0.5
	var mat: StandardMaterial3D = bar["mat"]
	var color := Color(0.3, 1.0, 0.5) if pct > 0.6 else (Color(1.0, 0.75, 0.25) if pct > 0.3 else Color(1.0, 0.25, 0.2))
	mat.albedo_color = color
	mat.emission = color


# --- Loop ---

func _process(delta: float) -> void:
	if _player == null:
		return
	_t += delta
	_duty_tick()
	if _stam_bar != null:
		_stam_bar.value = float(_player.get("stamina"))
		_stam_bar.modulate = Color(1.0, 0.45, 0.35) if _stam_bar.value < 0.25 else Color(0.5, 0.95, 1.0)
	if _sitting and (Keybinds.held("forward") or Keybinds.held("back") or Keybinds.held("left") or Keybinds.held("right")):
		_stand_player()
	_tick_fleet(delta)
	_patient_tick -= delta
	if _patient_tick <= 0.0:
		_patient_tick = 3.0
		_refresh_patients()
	_room_tick -= delta
	if _room_tick <= 0.0 and not _travelling:
		_room_tick = 0.2
		_track_room()
	_sleep_timer -= delta
	if _sleep_timer <= 0.0:
		_sleep_timer = 0.5
		_update_sleepers()
	# Alert mode: a slow red pulse while the base or the core is badly hurt.
	if _alert != null:
		var in_alert := GameManager.base_health * 2 < GameManager.MAX_BASE_HEALTH or (not GameManager.core_off() and GameManager.core_integrity * 2 < GameManager.MAX_CORE_INTEGRITY)
		var target_alpha := (0.05 + 0.05 * sin(_t * 3.0)) if in_alert else 0.0
		_alert.color.a = lerpf(_alert.color.a, target_alpha, minf(1.0, delta * 3.0))
	if _floor == 12:
		_animate_lab(_t)
	elif _floor == SERVER_FLOOR:
		_animate_servers(_t)
		_board_timer -= delta
		if _board_timer <= 0.0:
			_board_timer = 1.0
			_refresh_server_boards()
	elif _floor == 13:
		_animate_control(_t)
	if _beam != null:
		_beam.rotation.y += delta * 0.6
	if GameManager.core_off():
		# Severed: the core is dark, the lamp is out, nothing pulses.
		for m in _core_mats:
			m.albedo_color = Color(0.04, 0.04, 0.05)
			m.emission_enabled = false
		for light in _core_lights:
			light.visible = false
		if _beam != null:
			_beam.visible = false
		if _core_title != null:
			_core_title.text = "CORE OFFLINE"
			_core_title.modulate = Color(0.45, 0.5, 0.55)
	else:
		var ratio := float(GameManager.core_integrity) / float(GameManager.MAX_CORE_INTEGRITY)
		var color := CORE_LOW.lerp(AMBER, ratio)
		var pulse := 1.6 + 0.6 * sin(_t * 2.4)
		for m in _core_mats:
			m.albedo_color = color
			m.emission = color
			m.emission_energy_multiplier = pulse
		for light in _core_lights:
			light.light_color = color
			light.light_energy = 1.4 + 0.4 * sin(_t * 2.4)
	var lit := not GameManager.core_off()
	if lit != _lit_state:
		_lit_state = lit
		for entry in _off_mats:
			var m: StandardMaterial3D = entry["mat"]
			m.emission_enabled = lit
			m.albedo_color = entry["color"] if lit else Color(0.04, 0.04, 0.05, Color(entry["color"]).a)
	if lit:
		for rod in _rods:
			var rod_ref: Variant = rod["node"]
			if not is_instance_valid(rod_ref):
				continue
			var rod_node := rod_ref as Node3D
			rod_node.position.y = float(rod["base"]) + sin(_t * 0.5 + float(rod["phase"])) * float(rod["range"])
	for entry in _spinners:
		if GameManager.core_off() and bool(entry.get("core", false)):
			continue
		var node_ref: Variant = entry["node"]
		if not is_instance_valid(node_ref):
			continue  # the node was freed (a floor rebuilt or the scene changed)
		var node := node_ref as Node3D
		match str(entry.get("axis", "y")):
			"x":
				node.rotate_object_local(Vector3.UP, delta * float(entry["speed"]))
			_:
				node.rotate_y(delta * float(entry["speed"]))

	_screen_timer -= delta
	if _screen_timer <= 0.0 and _floor == 1:
		_screen_timer = 0.5
		_refresh_screen()

	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			var tween := create_tween()
			tween.tween_property(_toast, "modulate:a", 0.0, 0.6)

	_update_target()
	if _touch != null:
		var held: bool = _touch.fire_held
		if held and not _fire_was_held and _overlay == null:
			_interact()
		_fire_was_held = held


func _update_target() -> void:
	_target = {}
	if _overlay != null or _travelling:
		_set_prompt("")
		return
	var best := INF
	var here := _player.global_position
	for i in _stations.size():
		if int(_stations[i]["floor"]) != _floor:
			continue
		var d := here.distance_to(_stations[i]["pos"])
		if d < USE_RANGE and d < best:
			best = d
			_target = {"kind": "station", "index": i}
	var closest_npc := INF
	for i in _npcs.size():
		var entry: Dictionary = _npcs[i]
		var npc_node = entry["node"]
		if int(entry["floor"]) != _floor or bool(entry.get("asleep", false)):
			npc_node.set_hold(false, here)
			continue
		var d := here.distance_to(npc_node.global_position)
		# Whoever you walk up to stops and looks at you.
		npc_node.set_hold(d < TALK_RANGE + 1.0, here)
		if d < TALK_RANGE and d < closest_npc:
			closest_npc = d
			# People win over a console that happens to be behind them.
			best = -1.0
			_target = {"kind": "npc", "index": i}
	if _target.is_empty():
		if _sitting:
			_target = {"kind": "stand"}
		else:
			var near_seat := _nearest_seat(here)
			if not near_seat.is_empty():
				_target = {"kind": "seat", "seat": near_seat}
	if _target.is_empty():
		_set_prompt("")
		return
	var label := ""
	if _target["kind"] == "station":
		label = _stations[_target["index"]]["label"]
	elif _target["kind"] == "stand":
		label = "Stand up"
	elif _target["kind"] == "seat":
		var seat_kind := str(_target["seat"]["kind"])
		label = "Sleep until morning" if seat_kind == "bed" else ("Work out" if seat_kind == "gym" else "Sit down")
	else:
		var npc: Dictionary = _npcs[_target["index"]]
		label = "Talk to %s" % npc["node"].display_name
	_set_prompt(("Tap fire:  %s" % label) if _touch != null else "[E]  %s" % label.to_upper())


func _unhandled_input(event: InputEvent) -> void:
	if _overlay != null or _travelling:
		return
	var pk := event as InputEventKey
	if pk != null and pk.pressed and not pk.echo and (Keybinds.matches(int(pk.keycode), "pause") or pk.keycode == KEY_ESCAPE):
		var menu := PauseMenu.new()
		menu.show_leave = false
		_open_overlay(menu)
		return
	if event is InputEventKey and event.pressed and not event.echo and Keybinds.matches(int(event.keycode), "use"):
		_interact()


func _interact() -> void:
	if _target.is_empty() or _overlay != null or _travelling:
		return
	Sfx.play("click")
	if _target["kind"] == "station":
		var station: Dictionary = _stations[int(_target["index"])]
		last_floor = int(station["floor"])
		last_station_id = str(station["id"])
		var action: Callable = station["action"]
		action.call()
	elif _target["kind"] == "stand":
		_stand_player()
	elif _target["kind"] == "seat":
		_use_seat(_target["seat"])
	else:
		var entry: Dictionary = _npcs[int(_target["index"])]
		entry["node"].face(_player.global_position)
		var panel := DialoguePanel.create(str(entry["id"]))
		_open_overlay(panel)
		_duty_event("talk")


# --- Sitting, sleeping and working out (Stage 109) ---

## The nearest free seat, bed or machine in reach on this floor ({} when there is none).
func _nearest_seat(here: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 1.7
	var root: Node3D = _roots.get(_floor)
	if root == null:
		return best
	for entry in NpcScript.seats:
		var holder_ref: Variant = entry["node"]
		if not is_instance_valid(holder_ref):
			continue
		var user_ref: Variant = entry["user"]
		if user_ref != null and is_instance_valid(user_ref):
			continue
		var holder := holder_ref as Node3D
		if not root.is_ancestor_of(holder):
			continue
		var local: Vector3 = entry["local"]
		var spot := holder.to_global(local)
		if absf(spot.y - here.y) > 1.5:
			continue
		var d := Vector2(spot.x - here.x, spot.z - here.z).length()
		if d < best_d:
			best_d = d
			best = entry
	return best


func _use_seat(seat: Dictionary) -> void:
	var kind := str(seat["kind"])
	if kind == "bed":
		_sleep_in_bed(seat)
	elif kind == "gym":
		_work_out()
	else:
		_sit_player(seat)


func _sit_player(seat: Dictionary) -> void:
	var seat_kind := str(seat.get("kind", ""))
	if seat_kind == "bench":
		_duty_event("eat")
	elif seat_kind == "pew":
		_duty_event("pray")
	var holder := seat["node"] as Node3D
	var local: Vector3 = seat["local"]
	var face: Vector3 = seat["face"]
	var spot := holder.to_global(local)
	var dir: Vector3 = holder.global_transform.basis * face
	_player.global_position = Vector3(spot.x, _player.global_position.y, spot.z)
	_player.rotation.y = atan2(-dir.x, -dir.z)
	_player.call("set_seated", true)
	seat["user"] = _player
	_sitting_seat = seat
	_sitting = true


func _stand_player() -> void:
	if not _sitting:
		return
	_sitting = false
	if not _sitting_seat.is_empty():
		var holder_ref: Variant = _sitting_seat["node"]
		if is_instance_valid(holder_ref):
			# Step out backwards, away from the way you were facing.
			var holder := holder_ref as Node3D
			var local: Vector3 = _sitting_seat["local"]
			var face: Vector3 = _sitting_seat["face"]
			var back: Vector3 = holder.global_transform.basis * face
			var spot := holder.to_global(local) - back.normalized() * 0.9
			_player.global_position = Vector3(spot.x, _player.global_position.y, spot.z)
		_sitting_seat["user"] = null
	_sitting_seat = {}
	_player.call("set_seated", false)


## Lie down: the clock jumps to the morning, wounded soldiers heal for the time skipped, the game saves.
func _sleep_in_bed(seat: Dictionary) -> void:
	if _travelling:
		return
	_travelling = true
	_player.enabled = false
	var holder := seat["node"] as Node3D
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.6)
	tween.tween_interval(0.6)
	tween.tween_callback(func():
		var hours := GameManager.sleep_until_morning()
		var foot := holder.to_global(Vector3(0.0, 0.0, 1.5))
		_player.global_position = Vector3(foot.x, _player.global_position.y, foot.z)
		_refresh_stats()
		_say("You slept %d hours. Game saved." % hours, 4.0))
	tween.tween_property(_fade, "color:a", 0.0, 0.8)
	tween.tween_callback(func():
		_travelling = false
		_player.enabled = true)


## A short workout at a treadmill: half an hour passes.
func _work_out() -> void:
	if _travelling:
		return
	_travelling = true
	_player.enabled = false
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.4)
	tween.tween_interval(0.5)
	tween.tween_callback(func():
		GameManager.day_time = minf(0.999, GameManager.day_time + 0.02)
		GameManager.bump_stat("workouts")
		_duty_event("train")
		_say("You push through a workout. Half an hour gone, and you feel good.", 4.0))
	tween.tween_property(_fade, "color:a", 0.0, 0.5)
	tween.tween_callback(func():
		_travelling = false
		_player.enabled = true)


# --- Daily duties (Stage 110) ---

func _duty_tick() -> void:
	if _duty_day == GameManager.day_count:
		return
	_duty_day = GameManager.day_count
	_duty_prog.clear()
	_duty_floors.clear()
	_duty_text()


func _duty_floor(f: int) -> void:
	if _duty_label == null:
		return
	_duty_floors[f] = true
	_duty_prog["tour"] = mini(_duty_floors.size(), 4)
	_duty_check("tour")
	_duty_text()


func _duty_event(id: String) -> void:
	var need := 1
	for d in DUTIES:
		if str(d["id"]) == id:
			need = int(d["need"])
	if int(_duty_prog.get(id, 0)) >= need:
		return
	_duty_prog[id] = int(_duty_prog.get(id, 0)) + 1
	_duty_check(id)
	_duty_text()


func _duty_check(id: String) -> void:
	var need := 1
	var title := ""
	for d in DUTIES:
		if str(d["id"]) == id:
			need = int(d["need"])
			title = str(d["text"])
	if int(_duty_prog.get(id, 0)) < need or _duty_prog.has(id + "_paid"):
		return
	_duty_prog[id + "_paid"] = true
	GameManager.add_qubits(DUTY_REWARD)
	GameManager.bump_stat("duties")
	var all_done := true
	for other in DUTIES:
		if not _duty_prog.has(str(other["id"]) + "_paid"):
			all_done = false
	if all_done:
		GameManager.add_qubits(DUTY_BONUS)
		GameManager.bump_stat("duty_days")
		_say("Duty done: %s. That was the last of today's duties: +%d qubits." % [title, DUTY_REWARD + DUTY_BONUS], 5.0)
	else:
		_say("Duty done: %s. +%d qubits." % [title, DUTY_REWARD], 3.5)


func _duty_text() -> void:
	if _duty_label == null:
		return
	var lines: Array[String] = ["TODAY'S DUTIES"]
	for d in DUTIES:
		var id := str(d["id"])
		var need := int(d["need"])
		var done := _duty_prog.has(id + "_paid")
		var mark := "[x] " if done else "[ ] "
		var count := "" if need <= 1 else " (%d/%d)" % [int(_duty_prog.get(id, 0)), need]
		lines.append(mark + str(d["text"]) + count)
	_duty_label.text = "\n".join(lines)


# --- First-time tips (shown once per save) ---

func _welcome_tips() -> void:
	if bool(GameManager.npc_flags.get("tip_welcome", false)) or GameManager.missions_completed > 0:
		return
	GameManager.npc_flags["tip_welcome"] = true
	var lines := [
		"Welcome aboard, %s. Walk up to a glowing console and press %s to use it." % [GameManager.display_name(), Keybinds.label("use")],
		"The elevator moves you between floors. Missions, the Market and the Hangar are the consoles to start with.",
		"The door on floor 1, the airlock, leads out to the grounds, where your aircraft and vehicles wait.",
		"Colonies trade with you. Buy low, sell high, and keep the lighthouse stocked.",
		"Floor 16, the lowest, is your own room: settings, saves, and the sandbox console.",
	]
	for line in lines:
		await get_tree().create_timer(0.8).timeout
		if not is_inside_tree():
			return
		_say(str(line), 5.5)
		await get_tree().create_timer(6.0).timeout
		if not is_inside_tree():
			return


# --- Actions ---

func _go(scene: String) -> void:
	SceneLoader.go(scene)


# --- Floor 16: your room ---

func _furnish_room(root: Node3D) -> void:
	# Rug and lamp glow.
	_c(root, 4.6, 0.03, Vector3(0, 0.03, 0), Color(0.3, 0.18, 0.4), 0.0, false, 32)
	_c(root, 3.2, 0.04, Vector3(0, 0.04, 0), Color(0.42, 0.26, 0.55), 0.0, false, 32)
	# Bed against the wall.
	var bed := Node3D.new()
	var bed_pos := _polar(8.4, 135.0)
	bed.position = bed_pos
	bed.rotation.y = _yaw_in(bed_pos)
	root.add_child(bed)
	_b(bed, Vector3(2.4, 0.5, 3.6), Vector3(0, 0.25, 0), Color(0.2, 0.15, 0.3), 0.0, true)
	_b(bed, Vector3(2.2, 0.25, 2.6), Vector3(0, 0.62, 0.4), Color(0.5, 0.35, 0.7))
	_b(bed, Vector3(1.6, 0.2, 0.7), Vector3(0, 0.75, -1.3), Color(0.9, 0.9, 0.95))
	_b(bed, Vector3(2.6, 1.4, 0.2), Vector3(0, 0.9, -1.9), Color(0.15, 0.11, 0.22))
	# Desk with the machine.
	var desk := Node3D.new()
	var desk_pos := _polar(8.5, 225.0)
	desk.position = desk_pos
	desk.rotation.y = _yaw_in(desk_pos)
	root.add_child(desk)
	_b(desk, Vector3(3.6, 0.1, 1.4), Vector3(0, 0.95, 0), Color(0.3, 0.2, 0.14), 0.0, true)
	_b(desk, Vector3(0.12, 0.95, 1.2), Vector3(-1.7, 0.47, 0), Color(0.2, 0.14, 0.1))
	_b(desk, Vector3(0.12, 0.95, 1.2), Vector3(1.7, 0.47, 0), Color(0.2, 0.14, 0.1))
	for side in [-1.0, 0.0, 1.0]:
		_b(desk, Vector3(1.0, 0.62, 0.05), Vector3(side * 1.05, 1.5, -0.35), Color(0.05, 0.3, 0.4), 1.2)
	_b(desk, Vector3(1.4, 0.04, 0.5), Vector3(0, 1.02, 0.25), Color(0.1, 0.1, 0.13), 0.0)
	_b(desk, Vector3(0.45, 0.04, 0.3), Vector3(1.0, 1.03, 0.3), Color(0.1, 0.12, 0.16), 0.0)
	_b(desk, Vector3(0.9, 0.5, 0.9), Vector3(2.4, 0.25, 0.4), Color(0.12, 0.13, 0.18), 0.0, true)
	_b(desk, Vector3(0.9, 0.04, 0.06), Vector3(2.4, 0.4, -0.03), Color(0.3, 1.0, 0.5), 1.6)
	_label(desk, GameManager.display_name().to_upper(), Vector3(0, 2.4, -0.4), 44, 0.008, Color(0.75, 0.55, 1.0))
	# Shelf of trophies and a plant.
	var shelf_pos := _polar(9.1, 315.0)
	var shelf := Node3D.new()
	shelf.position = shelf_pos
	shelf.rotation.y = _yaw_in(shelf_pos)
	root.add_child(shelf)
	_b(shelf, Vector3(2.6, 2.4, 0.5), Vector3(0, 1.2, 0), Color(0.25, 0.17, 0.12), 0.0, true)
	for row in 3:
		for col in 3:
			_b(shelf, Vector3(0.5, 0.35, 0.3), Vector3(-0.8 + 0.8 * float(col), 0.5 + 0.7 * float(row), 0.28), Color.from_hsv(0.08 * float(row * 3 + col), 0.5, 0.8), 0.2)
	_plant(root, _polar(7.0, 20.0))
	_plant(root, _polar(7.0, 250.0))
	_sofa(root, _polar(7.2, 45.0), 0.8)
	_label(root, ("%s'S ROOM" % GameManager.display_name()).to_upper(), Vector3(0, 5.2, 9.5), 48, 0.01, Color(0.85, 0.7, 1.0, 0.6))


func _floor_name(f: int) -> String:
	if f == ROOM_FLOOR:
		return "%s's Room" % GameManager.display_name()
	return str(FLOORS[f]["name"])


func _open_room(kind: String) -> void:
	var panel = RoomPanel.new()
	panel.setup(kind)
	panel.go.connect(_room_go)
	_open_overlay(panel)


func _room_go(what: String) -> void:
	match what:
		"missions":
			_go("res://scenes/missions/mission_select.tscn")
		"reload":
			get_tree().reload_current_scene()


func _rest() -> void:
	GameManager.save_game()
	_say("You rest a while. Game saved.", 3.0)


func _exit_to_grounds() -> void:
	GameManager.grounds_visit = true
	GameManager.save_game()
	_go("res://scenes/base/base_defence.tscn")


func _open_overlay(control: Control) -> void:
	# Only one menu at a time: a second request while one is open is dropped.
	if _overlay != null and is_instance_valid(_overlay) and not _overlay.is_queued_for_deletion():
		control.queue_free()
		return
	_overlay = control
	_player.enabled = false
	_dim_on()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_overlay_layer.add_child(control)
	if control.has_signal("closed"):
		control.connect("closed", _close_overlay)
	control.tree_exited.connect(_on_overlay_gone)


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()


func _dim_on() -> void:
	if _dim != null and is_instance_valid(_dim):
		return
	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.02, 0.05, 0.5)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_dim)
	_overlay_layer.move_child(_dim, 0)


func _on_overlay_gone() -> void:
	_overlay = null
	if _dim != null and is_instance_valid(_dim):
		_dim.queue_free()
		_dim = null
	if not _travelling:
		_player.enabled = true


func _open_repair() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(620, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "REPAIR BAY"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	var info := Label.new()
	info.add_theme_font_size_override("font_size", 22)
	info.text = "Lighthouse structure  %d%%\nPower core  %s" % [
		int(100.0 * GameManager.base_health / GameManager.MAX_BASE_HEALTH),
		"OFFLINE" if GameManager.core_off() else "%d%%" % int(100.0 * GameManager.core_integrity / GameManager.MAX_CORE_INTEGRITY)]
	box.add_child(info)
	var cost: int = GameManager.repair_cost()
	var repair := Button.new()
	repair.custom_minimum_size = Vector2(0, 58)
	if cost == 0:
		repair.text = "Everything is in order"
		repair.disabled = true
	else:
		repair.text = "Repair lighthouse and core  (%d qubits)" % cost
		repair.disabled = GameManager.qubits < cost
		repair.pressed.connect(func():
			if GameManager.repair_all():
				_say("Repaired. The core steadies.", 3.0)
			_close_overlay())
	box.add_child(repair)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 52)
	close.pressed.connect(_close_overlay)
	box.add_child(close)
	_open_overlay(panel)


func _show_ranks() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(760, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var title := Label.new()
	title.text = "RANKS   |   %d points" % GameManager.points
	title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	for i in GameManager.RANK_NAMES.size():
		var unlocks: Array[String] = []
		for id in ItemData.ITEMS:
			var item: Dictionary = ItemData.ITEMS[id]
			if item.get("type", "") != "raw" and int(item.get("min_rank", 0)) == i:
				unlocks.append(String(item["name"]))
		var row := Label.new()
		var marker := "  <  YOU ARE HERE" if i == GameManager.rank_index else ""
		var unlock_text := "" if unlocks.is_empty() else "\n      unlocks: " + ", ".join(unlocks)
		row.text = "%d. %s   (%d pts)%s%s" % [i + 1, GameManager.RANK_NAMES[i], GameManager.RANK_THRESHOLDS[i], marker, unlock_text]
		row.add_theme_font_size_override("font_size", 20)
		if i == GameManager.rank_index:
			row.modulate = ACCENT
		elif i > GameManager.rank_index:
			row.modulate = Color(0.7, 0.75, 0.8)
		box.add_child(row)
	var note := Label.new()
	note.text = "Win missions to earn points. Lose too many and you are demoted."
	note.add_theme_font_size_override("font_size", 18)
	box.add_child(note)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 56)
	close.pressed.connect(_close_overlay)
	box.add_child(close)
	_open_overlay(panel)


func _open_radio_log() -> void:
	var pages: Array = []
	for i in range(GameManager.radio_log.size() - 1, -1, -1):
		var entry: Dictionary = GameManager.radio_log[i]
		pages.append("%s\n\n%s" % [entry["title"], entry["text"]])
	if pages.is_empty():
		pages.append("No transmissions yet. Win a mission to hear from Command.")
	GameManager.open_story(pages, "RADIO LOG (newest first)")


func _open_colonies() -> void:
	var lines: Array[String] = []
	for id in ColonyData.ids():
		var colony := ColonyData.colony_name(id)
		if id in GameManager.fallen_colonies:
			var left: int = GameManager.retake_after() - int(GameManager.colony_progress.get(id, 0))
			lines.append("%s: FALLEN (retaken after %d more won missions)" % [colony, left])
		else:
			lines.append("%s: standing" % colony)
	GameManager.open_story(["\n".join(lines)], "COLONIES  |  %d of %d standing" % [
		ColonyData.COLONIES.size() - GameManager.fallen_colonies.size(), ColonyData.COLONIES.size()])


func _open_final() -> void:
	GameManager.open_story(StoryData.FINAL_PAGES, "FINAL TRANSMISSION", "", [
		{"label": "Sever the Core", "key": "sever"},
		{"label": "Keep the light", "key": "keep"},
	])


# =====================================================================
# Stage 65: joint wings, and the new floors
# =====================================================================

const WING_DEPTH := 14.0
const WING_HALF_Z := 8.0
const DOOR_HALF := 2.2
const FACE_FAR := PI * 0.5
const FACE_DOOR := -PI * 0.5
const FACE_N := PI

## Joint rooms: every underground floor has one or two annexes behind a doorway in its east (E)
## or west (W) wall. `kind` picks how the annex is furnished.
const WINGS := {
	2: [{"side": "E", "name": "Briefing Room", "kind": "briefing"}],
	3: [{"side": "E", "name": "Bunk Dorm", "kind": "dorm"}, {"side": "W", "name": "Laundry", "kind": "laundry"}],
	4: [{"side": "W", "name": "Kitchen", "kind": "kitchen"}, {"side": "W", "slot": 1, "name": "Cold Store", "kind": "storage"}],
	6: [{"side": "W", "name": "Pharmacy", "kind": "pharmacy"}, {"side": "W", "slot": 1, "name": "Recovery Ward", "kind": "ward"}],
	8: [{"side": "E", "name": "Art Room", "kind": "art"}],
	9: [{"side": "W", "name": "Reading Room", "kind": "reading"}],
	11: [{"side": "W", "name": "Locker Room", "kind": "lockers"}, {"side": "W", "slot": 1, "name": "Firing Lane", "kind": "lane"}],
	12: [{"side": "E", "name": "Clean Room", "kind": "cleanroom"}],
	13: [{"side": "E", "name": "Coolant Pump Room", "kind": "pumps"}],
	14: [{"side": "W", "name": "Turbine Hall", "kind": "pumps"}],
	15: [{"side": "E", "name": "Cold Aisle", "kind": "racks"}],
	16: [{"side": "E", "name": "Wardrobe and Bath", "kind": "lounge"}],
	17: [{"side": "E", "name": "Market Arcade", "kind": "shops"}, {"side": "W", "name": "Barber and Tailor", "kind": "salon"}],
	18: [{"side": "E", "name": "Prayer Room", "kind": "prayer"}, {"side": "W", "name": "Memorial Hall", "kind": "memorial"}],
	19: [{"side": "W", "name": "Sauna", "kind": "sauna"}],
	20: [{"side": "E", "name": "Arcade", "kind": "arcade"}, {"side": "E", "slot": 1, "name": "Swimming Pool", "kind": "pool"}],
	21: [{"side": "E", "name": "Seed Vault", "kind": "seeds"}],
	22: [{"side": "W", "name": "Loading Dock", "kind": "dock"}],
	23: [{"side": "E", "name": "Cell Block", "kind": "cells"}],
	24: [{"side": "E", "name": "Water Cistern", "kind": "cistern"}, {"side": "E", "slot": 1, "name": "Cold Room", "kind": "storage"}],
}

const FLAVOUR := {
	"film": [
		"Projector: tonight's film is 'The Long Way Home'. Half the hall is already asleep.",
		"Projector: a cartoon reel for the kids. Ben asked for it twice.",
		"Projector: an old pre-war comedy. The laughing is contagious.",
	],
	"arcade": [
		"Arcade: Skyfall Defender, high score held by Maya. It says so in big letters.",
		"Arcade: the claw machine ate somebody's last coin again.",
	],
	"gym": [
		"Weights: Hale left a note on the rack. 'Sets, not excuses.'",
		"Weights: you lift something heavy and feel a little better about the day.",
	],
	"farm": [
		"Hydroponics: tomatoes ripening, beans climbing, the lettuce bed is thriving. Hazel approves.",
		"Hydroponics: the grow lights hum. Something green is always growing here.",
	],
	"cams": [
		"Security board: every corridor is quiet. A cat is on camera 7 again.",
		"Security board: the grounds fence is clear, and so is the sky.",
	],
	"util": [
		"Utilities panel: water pressure steady, generators idling, backup tanks full.",
		"Utilities panel: the recycler is running at 98 percent. Daniel is oddly proud of it.",
	],
	"worship": [
		"A quiet moment. The room asks for nothing. People of every belief sit here together.",
		"You sit in a pew. The coloured light moves slowly across the floor and you let your shoulders drop.",
		"Somebody is humming softly by the candles. You stay until it ends.",
	],
	"shop": [
		"Cafe: a cup of real tea, a rarity. The cook behind the counter pretends it is nothing.",
		"Cafe: flatbread with a smear of garden tomato. Better than it has any right to be.",
	],
}

var _flavour_index: Dictionary = {}


func _flavour(key: String) -> void:
	var lines: Array = FLAVOUR[key]
	var i := int(_flavour_index.get(key, 0))
	_say(str(lines[i % lines.size()]), 5.5)
	_flavour_index[key] = i + 1


func _plaza_board() -> void:
	var total := ColonyData.COLONIES.size()
	var standing := total - GameManager.fallen_colonies.size()
	_say("Commons board: %d of %d colonies still answering the radio. Choir practice Thursday, film night Saturday." % [standing, total], 6.0)


func _memorial_book() -> void:
	Sfx.play("bell", -6.0)
	var names: Array[String] = []
	for c in ColonyData.COLONIES:
		if str(c["id"]) in GameManager.fallen_colonies:
			names.append(str(c["name"]))
	var text := ""
	if names.is_empty():
		text = "The Memorial Book lies open on a blank page. No colony has fallen. Keep it that way."
	else:
		text = "Memorial Book: %s. We remember them." % ", ".join(names)
	var recent: Array[String] = []
	var lost: Array = GameManager.fallen_soldiers
	for i in range(maxi(0, lost.size() - 4), lost.size()):
		recent.append(str(lost[i]))
	if not recent.is_empty():
		text += " Soldiers lost in service: %s." % ", ".join(recent)
	_say(text, 9.0)


# --- Stage 88: re-furnishing the rectangular rooms ---

## What each joined room opens into, shown over the doorway, a lit guide strip on the floor to every
## door, and a directory of the whole floor on the north wall.
func _door_signs(f: int, root: Node3D, tint: Color) -> void:
	var sides := _wing_sides(f)
	var link := _link_sides(f)
	for side in ["E", "W"]:
		if not bool(sides[side]):
			continue
		var east: bool = side == "E"
		var sx := 1.0 if east else -1.0
		var strip := _b(root, Vector3(8.0, 0.02, 0.45), Vector3(sx * 8.4, 0.03, 0), tint.darkened(0.15), 0.8)
		strip.set_meta("keep", true)
		if bool(link[side]):
			var other := _neighbour_floor(f, side)
			var door_sign := _label(root, str(_floor_name(other)).to_upper(), Vector3((RECT_HALF_X - 0.3) * sx, 4.5, 0), 44, 0.008, tint)
			door_sign.rotation.y = FACE_DOOR if east else -FACE_DOOR
	_label(root, _directory_text(f), Vector3(7.2, 3.6, -RECT_HALF_Z + 0.2), 26, 0.007, Color(0.85, 0.95, 1.0, 0.9))


## The room on the other side of this room's doorway on that side (-1 if none).
func _neighbour_floor(f: int, side: String) -> int:
	if ANNEX.has(f) and str(ANNEX[f][1]) != side:
		return int(ANNEX[f][0])
	for a in ANNEX:
		if int(ANNEX[a][0]) == f and str(ANNEX[a][1]) == side:
			return int(a)
	return -1


func _directory_text(f: int) -> String:
	var host := _host_of(f)
	var rooms: Array = [host]
	for a in ANNEX:
		if int(ANNEX[a][0]) == host:
			rooms.append(int(a))
	var lines: Array = ["ON THIS FLOOR"]
	for r in rooms:
		var line := str(_floor_name(int(r)))
		var names: Array = []
		for wg in WINGS.get(int(r), []):
			names.append(str(wg["name"]))
		if not names.is_empty():
			line += ": " + ", ".join(names)
		lines.append(line)
	return "\n".join(lines)


## Takes away anything the furnishing put in the lane in front of a doorway.
func _clear_door_lanes() -> void:
	for f in FLOORS:
		if f == 0 or not _is_underground(f):
			continue
		var sides := _wing_sides(f)
		var root: Node3D = _roots[f]
		for child in root.get_children():
			var prop := child as Node3D
			if prop == null or prop is Light3D or prop is Label3D or prop is StaticBody3D or prop.has_meta("keep"):
				continue
			for side in ["E", "W"]:
				if not bool(sides[side]):
					continue
				var sx := 1.0 if side == "E" else -1.0
				var along := prop.position.x * sx
				if along > 5.5 and along < 12.2 and absf(prop.position.z) < DOOR_HALF + 0.9 and prop.position.y < 4.5:
					prop.queue_free()
					break


## Corner and wall dressing per theme: [north-west, north-east, south-west, south-east,
## north wall left, north wall right, south wall left, south wall right].
const THEMES := {
	"crew": ["plant", "lockers", "bench", "plant", "banner", "shelf", "banner", "lockers"],
	"larder": ["barrels", "crates", "shelf", "crates", "banner", "barrels", "shelf", "plant"],
	"medical": ["plant", "terminal", "bench", "plant", "banner", "shelf", "banner", "terminal"],
	"school": ["shelf", "plant", "shelf", "bench", "banner", "terminal", "banner", "plant"],
	"military": ["lockers", "crates", "lockers", "barrels", "banner", "crates", "banner", "lockers"],
	"tech": ["terminal", "tank", "pipes", "terminal", "pipes", "banner", "tank", "pipes"],
	"utility": ["pipes", "barrels", "crates", "pipes", "tank", "barrels", "tank", "crates"],
	"rec": ["plant", "bench", "plant", "bench", "banner", "shelf", "banner", "shelf"],
}
const THEME_OF := {2: "crew", 3: "crew", 17: "rec", 18: "crew", 4: "larder", 5: "larder", 21: "larder", 6: "medical", 12: "medical",
	8: "school", 9: "school", 10: "military", 11: "military", 23: "military", 13: "tech", 14: "tech", 15: "tech", 16: "crew",
	19: "rec", 20: "rec", 22: "utility", 24: "utility"}
const SPOTS := [Vector2(-10.9, -9.7), Vector2(10.9, -9.7), Vector2(-10.9, 9.7), Vector2(10.9, 9.7),
	Vector2(-6.2, -10.9), Vector2(6.2, -10.9), Vector2(-6.2, 10.9), Vector2(6.2, 10.9)]


func _dress_rooms() -> void:
	for f in THEME_OF:
		if not _roots.has(f):
			continue
		var list: Array = THEMES[THEME_OF[f]]
		var tint: Color = FLOORS[f]["tint"]
		for i in SPOTS.size():
			var spot: Vector2 = SPOTS[i]
			var pos := Vector3(spot.x, 0.0, spot.y)
			_dress_prop(_roots[f], str(list[i]), pos, atan2(-pos.x, -pos.z), tint)


func _dress_prop(root: Node3D, kind: String, pos: Vector3, yaw: float, tint: Color) -> void:
	match kind:
		"crates":
			_crates_at(root, pos, yaw, 2)
			_crates_at(root, pos + Vector3(1.3 * cos(yaw), 0.0, -1.3 * sin(yaw)), yaw + 0.3, 1)
		"lockers":
			_lockers_at(root, pos, yaw, 3, tint.darkened(0.2), 0.1)
		"shelf":
			_shelf_at(root, pos, yaw, 2.4, 3, tint.h)
		"plant":
			_plant(root, pos)
			_plant(root, pos + Vector3(0.9 * cos(yaw), 0.0, -0.9 * sin(yaw)))
		"bench":
			_table_at(root, pos, Vector3(2.2, 0.45, 0.6), Color(0.3, 0.3, 0.34), yaw)
		"terminal":
			_table_at(root, pos, Vector3(1.6, 0.8, 0.7), Color(0.22, 0.25, 0.3), yaw)
			InteriorKit.monitor(_holder(root, pos, yaw), 0.84, tint)
		"tank":
			InteriorKit.tank(_holder(root, pos, yaw), tint)
		"barrels":
			for k in 3:
				var off := Vector3(0.75 * float(k) - 0.75, 0.0, 0.25 * float(k % 2))
				InteriorKit.barrel(_holder(root, pos + off), Color(0.45, 0.3, 0.2).darkened(0.1 * float(k)))
		"pipes":
			_c(root, 0.13, 6.4, pos + Vector3(0.3, 3.2, 0), Color(0.35, 0.4, 0.46), 0.0, false, 8)
			_c(root, 0.1, 6.4, pos + Vector3(-0.1, 3.2, 0.1), tint.darkened(0.3), 0.3, false, 8)
		"banner":
			var h2 := _holder(root, pos, yaw)
			_b(h2, Vector3(0.9, 2.2, 0.05), Vector3(0, 3.0, -0.2), tint.darkened(0.1), 0.8)
			_b(h2, Vector3(1.0, 0.06, 0.08), Vector3(0, 4.15, -0.2), Color(0.8, 0.8, 0.85))


# --- Doorways and wing shells ---

func _wing_sides(f: int) -> Dictionary:
	var sides := {"E": false, "W": false}
	var list: Array = WINGS.get(f, [])
	for wg in list:
		sides[str(wg["side"])] = true
	var link := _link_sides(f)
	for k in link:
		if bool(link[k]):
			sides[k] = true
	return sides


## One of the two side walls, with a doorway cut in the middle when a wing sits behind it.
func _side_wall(root: Node3D, body: StaticBody3D, wall_mat: Material, x: float, has_door: bool, tint: Color) -> void:
	var hz := RECT_HALF_Z
	var segments: Array = []
	if has_door:
		var seg := hz - DOOR_HALF
		segments.append([seg, -(DOOR_HALF + seg * 0.5)])
		segments.append([seg, DOOR_HALF + seg * 0.5])
		# Lintel above the door, glowing frame round it.
		_box(root, Vector3(0.3, ROOM_HEIGHT - 3.6, DOOR_HALF * 2.0), Vector3(x, 3.6 + (ROOM_HEIGHT - 3.6) * 0.5, 0), wall_mat)
		for sz in [-DOOR_HALF, DOOR_HALF]:
			_b(root, Vector3(0.4, 3.6, 0.15), Vector3(x, 1.8, sz), tint, 0.9)
		_b(root, Vector3(0.4, 0.15, DOOR_HALF * 2.0 + 0.3), Vector3(x, 3.65, 0), tint, 0.9)
	else:
		segments.append([hz * 2.0, 0.0])
	for s in segments:
		var length: float = s[0]
		var cz: float = s[1]
		var size := Vector3(0.3, ROOM_HEIGHT, length)
		var centre := Vector3(x, ROOM_HEIGHT * 0.5, cz)
		_box(root, size, centre, wall_mat)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(size.x + 0.6, size.y, size.z + 0.6)
		shape.shape = box
		shape.position = centre
		body.add_child(shape)


func _wing_collider(body: StaticBody3D, w: Node3D, size: Vector3, local_pos: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = w.position + w.basis * local_pos
	body.add_child(shape)


## A wing's far wall with a doorway, where another wing continues behind it.
func _wing_far_door(w: Node3D, body: StaticBody3D, wall_mat: Material, depth: float, whz: float, tint: Color) -> void:
	var x := depth * 0.5 + 0.15
	var seg := whz + 0.3 - DOOR_HALF
	for sz in [-1.0, 1.0]:
		var cz: float = sz * (DOOR_HALF + seg * 0.5)
		_box(w, Vector3(0.3, ROOM_HEIGHT, seg), Vector3(x, ROOM_HEIGHT * 0.5, cz), wall_mat)
		_wing_collider(body, w, Vector3(0.9, ROOM_HEIGHT, seg + 0.6), Vector3(x, ROOM_HEIGHT * 0.5, cz))
		_b(w, Vector3(0.4, 3.6, 0.15), Vector3(x, 1.8, sz * DOOR_HALF), tint, 0.9)
	_box(w, Vector3(0.3, ROOM_HEIGHT - 3.6, DOOR_HALF * 2.0), Vector3(x, 3.6 + (ROOM_HEIGHT - 3.6) * 0.5, 0), wall_mat)
	_b(w, Vector3(0.4, 0.15, DOOR_HALF * 2.0 + 0.3), Vector3(x, 3.65, 0), tint, 0.9)


func _build_wings(f: int, root: Node3D, body: StaticBody3D, info: Dictionary, tint: Color) -> void:
	var list: Array = WINGS.get(f, [])
	var wall_mat := _mat(Color(info["wall"]).lightened(0.04), 0.0, 0.2)
	var depth := WING_DEPTH
	var whz := WING_HALF_Z
	for wg in list:
		var east := str(wg["side"]) == "E"
		var sign_x := 1.0 if east else -1.0
		var slot := int(wg.get("slot", 0))
		var has_next := false
		for other in list:
			if str(other["side"]) == str(wg["side"]) and int(other.get("slot", 0)) == slot + 1:
				has_next = true
		var w := Node3D.new()
		w.position = Vector3((RECT_HALF_X + depth * 0.5 + depth * float(slot)) * sign_x, 0, 0)
		w.rotation.y = 0.0 if east else PI
		root.add_child(w)
		# Floor, ceiling, walls (local space: the door is at -x, the far wall at +x).
		_box(w, Vector3(depth, 0.2, whz * 2.0), Vector3(0, -0.1, 0), _mat(Color(info["floor"]).lightened(0.06), 0.0, 0.3))
		_box(w, Vector3(depth, 0.2, whz * 2.0), Vector3(0, ROOM_HEIGHT + 0.1, 0), _mat(Color(0.06, 0.09, 0.14)))
		_wing_collider(body, w, Vector3(depth + 1.0, 0.4, whz * 2.0 + 1.0), Vector3(0, -0.2, 0))
		var far := Vector3(depth * 0.5 + 0.15, ROOM_HEIGHT * 0.5, 0)
		if has_next:
			_wing_far_door(w, body, wall_mat, depth, whz, tint)
		else:
			_box(w, Vector3(0.3, ROOM_HEIGHT, whz * 2.0 + 0.6), far, wall_mat)
			_wing_collider(body, w, Vector3(0.9, ROOM_HEIGHT, whz * 2.0 + 1.2), far)
		for sz in [-1.0, 1.0]:
			var side := Vector3(0, ROOM_HEIGHT * 0.5, sz * (whz + 0.15))
			_box(w, Vector3(depth, ROOM_HEIGHT, 0.3), side, wall_mat)
			_wing_collider(body, w, Vector3(depth + 0.6, ROOM_HEIGHT, 0.9), side)
		# Light strip along the ceiling and two lamps.
		_box(w, Vector3(depth - 1.5, 0.08, 0.2), Vector3(0, ROOM_HEIGHT - 0.1, 0), _mat(tint, 1.2))
		_omni(w, Vector3(-2.5, 5.5, 0), tint, 0.8, 11.0)
		_omni(w, Vector3(3.5, 5.5, 0), tint, 0.8, 11.0)
		# Signs: over the door in the hall, and on the far wall inside.
		var hall_sign := _label(root, str(wg["name"]).to_upper(), Vector3((RECT_HALF_X + depth * float(slot) - 0.3) * sign_x, 4.5, 0), 44, 0.008, tint)
		hall_sign.rotation.y = FACE_DOOR if east else -FACE_DOOR
		var inner := _label(w, str(wg["name"]).to_upper(), Vector3(depth * 0.5 - 0.2, 5.5, 0), 56, 0.01, Color(1, 1, 1, 0.85))
		inner.rotation.y = FACE_DOOR
		InteriorKit.detail_wing(w, depth, whz, ROOM_HEIGHT, info["wall"], info["floor"], tint, has_next)
		_furnish_wing(str(wg["kind"]), w)


# --- Furnishing helpers (everything is built from boxes and cylinders) ---

func _holder(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	return n


func _table_at(parent: Node3D, pos: Vector3, size: Vector3, color: Color, yaw: float = 0.0) -> void:
	InteriorKit.table(_holder(parent, pos, yaw), size, color)


func _chair_at(parent: Node3D, pos: Vector3, yaw: float, color: Color) -> void:
	var holder := _holder(parent, pos, yaw)
	InteriorKit.chair(holder, color)
	_register_seat(holder, Vector3.ZERO, Vector3(0, 0, 1), "chair")


func _shelf_at(parent: Node3D, pos: Vector3, yaw: float, length: float, tiers: int, hue: float) -> void:
	InteriorKit.shelf(_holder(parent, pos, yaw), length, tiers, hue)


func _bed_at(parent: Node3D, pos: Vector3, yaw: float, sheet: Color) -> void:
	var holder := _holder(parent, pos, yaw)
	InteriorKit.bed(holder, sheet)
	_register_seat(holder, Vector3(0, 0, 0), Vector3(0, 0, 1), "bed")


## Stage 109: a place someone can sit, sleep or work out.
func _register_seat(holder: Node3D, local: Vector3, face: Vector3, kind: String) -> void:
	NpcScript.seats.append({"node": holder, "local": local, "face": face, "kind": kind, "user": null})


func _lockers_at(parent: Node3D, pos: Vector3, yaw: float, count: int, color: Color, glow: float = 0.0) -> void:
	InteriorKit.lockers(_holder(parent, pos, yaw), count, color, glow)


func _crates_at(parent: Node3D, pos: Vector3, yaw: float, rows: int) -> void:
	InteriorKit.crates(_holder(parent, pos, yaw), rows)


# --- Wing furniture ---

func _furnish_wing(kind: String, w: Node3D) -> void:
	match kind:
		"briefing":
			_wing_briefing(w)
		"dorm":
			_wing_dorm(w)
		"laundry":
			_wing_laundry(w)
		"storage":
			_wing_storage(w)
		"kitchen":
			_wing_kitchen(w)
		"ward":
			_wing_ward(w)
		"pharmacy":
			_wing_pharmacy(w)
		"art":
			_wing_art(w)
		"reading":
			_wing_reading(w)
		"lane":
			_wing_lane(w)
		"lockers":
			_wing_lockers(w)
		"cleanroom":
			_wing_cleanroom(w)
		"pumps":
			_wing_pumps(w)
		"racks":
			_wing_racks(w)
		"lounge":
			_wing_lounge(w)
		"shops":
			_wing_shops(w)
		"salon":
			_wing_salon(w)
		"prayer":
			_wing_prayer(w)
		"memorial":
			_wing_memorial(w)
		"pool":
			_wing_pool(w)
		"sauna":
			_wing_sauna(w)
		"arcade":
			_wing_arcade(w)
		"seeds":
			_wing_seeds(w)
		"dock":
			_wing_dock(w)
		"cells":
			_wing_cells(w)
		"cistern":
			_wing_cistern(w)


## Live text for the briefing-room wall: the next open mission and how the war is going.
func _board_text() -> String:
	var next := {}
	var open := 0
	var done := 0
	for mission in MissionData.MISSIONS:
		if GameManager.is_mission_done(str(mission["id"])):
			done += 1
		elif MissionData.lock_reason(mission) == "":
			open += 1
			if next.is_empty():
				next = mission
	var lines := PackedStringArray(["MISSION BOARD"])
	if next.is_empty():
		lines.append("No open orders.")
		lines.append("Awaiting Command.")
	else:
		lines.append("NEXT: %s" % str(next["name"]).to_upper())
		lines.append(_wrap(str(next["description"]), 30))
	lines.append("")
	lines.append("Open %d   Done %d / %d" % [open, done, MissionData.MISSIONS.size()])
	lines.append("Colonies lost: %d" % GameManager.fallen_colonies.size())
	lines.append("Rank: %s" % GameManager.get_rank_name())
	return "\n".join(lines)


func _wrap(text: String, width: int) -> String:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" "):
		if line != "" and line.length() + 1 + word.length() > width:
			out.append(line)
			line = word
		else:
			line = word if line == "" else line + " " + word
	if line != "":
		out.append(line)
	return "\n".join(out)


func _wing_briefing(w: Node3D) -> void:
	# Stage 115: panel taller and text smaller so the whole board fits (it ran off the panel).
	_b(w, Vector3(0.1, 3.6, 7.6), Vector3(6.8, 3.2, 0), Color(0.04, 0.2, 0.3), 0.35)
	var title := _label(w, _board_text(), Vector3(6.7, 3.2, 0), 28, 0.0075, Color(0.75, 1.0, 1.0))
	title.rotation.y = FACE_DOOR
	_board_label = title
	for row in 3:
		for col in 4:
			_chair_at(w, Vector3(-1.0 + 2.2 * float(row), 0, -4.5 + 3.0 * float(col)), FACE_FAR, Color(0.25, 0.32, 0.45))
	_b(w, Vector3(0.8, 1.1, 0.6), Vector3(5.0, 0.55, 0), Color(0.4, 0.3, 0.22), 0.0, true)
	_shelf_at(w, Vector3(0, 0, -7.5), 0.0, 5.0, 2, 0.55)


func _wing_dorm(w: Node3D) -> void:
	for k in 4:
		var x := -3.5 + 3.0 * float(k)
		_bed_at(w, Vector3(x, 0, -6.6), 0.0, Color(0.3, 0.4, 0.6))
		_bed_at(w, Vector3(x, 1.2, -6.6), 0.0, Color(0.45, 0.3, 0.3))
		_bed_at(w, Vector3(x, 0, 6.6), FACE_N, Color(0.3, 0.5, 0.4))
		_bed_at(w, Vector3(x, 1.2, 6.6), FACE_N, Color(0.5, 0.45, 0.25))
	_lockers_at(w, Vector3(6.6, 0, 0), FACE_DOOR, 6, Color(0.3, 0.35, 0.4))


func _wing_laundry(w: Node3D) -> void:
	for k in 5:
		var z := -5.6 + 2.8 * float(k)
		var h := _holder(w, Vector3(6.4, 0, z), FACE_DOOR)
		_b(h, Vector3(1.4, 1.6, 1.2), Vector3(0, 0.8, 0), Color(0.85, 0.87, 0.9), 0.0, true)
		_c(h, 0.4, 0.06, Vector3(0, 0.95, 0.6), Color(0.3, 0.6, 0.9), 0.7, false, 14).rotation_degrees = Vector3(90, 0, 0)
	_table_at(w, Vector3(0, 0, 0), Vector3(3.4, 0.95, 1.2), Color(0.6, 0.6, 0.65))
	for k in 3:
		_b(w, Vector3(0.9, 0.3, 0.6), Vector3(-1.0 + 1.0 * float(k), 1.1, 0), Color.from_hsv(0.1 + 0.3 * float(k), 0.4, 0.9))
	for k in 3:
		_b(w, Vector3(4.0, 0.03, 0.03), Vector3(-2.0, 3.3 + 0.0 * float(k), -5.0 + 2.2 * float(k)), Color(0.8, 0.8, 0.85))


func _wing_storage(w: Node3D) -> void:
	_b(w, Vector3(0.1, 0.1, WING_HALF_Z * 2.0 - 1.0), Vector3(-6.9, 4.6, 0), Color(0.5, 0.8, 1.0), 1.4)
	for k in 4:
		_shelf_at(w, Vector3(-2.0 + 2.8 * float(k), 0, -7.5), 0.0, 2.4, 3, 0.55)
		_shelf_at(w, Vector3(-2.0 + 2.8 * float(k), 0, 7.5), FACE_N, 2.4, 3, 0.1)
	_crates_at(w, Vector3(0, 0, -2.0), 0.3, 3)
	_crates_at(w, Vector3(0.2, 0, 2.2), 0.0, 2)
	_crates_at(w, Vector3(2.2, 0, 2.2), 0.4, 1)


func _wing_kitchen(w: Node3D) -> void:
	for k in 4:
		var h := _holder(w, Vector3(6.4, 0, -5.0 + 3.3 * float(k)), FACE_DOOR)
		_b(h, Vector3(2.4, 1.0, 1.0), Vector3(0, 0.5, 0), Color(0.7, 0.72, 0.76), 0.0, true)
		_c(h, 0.35, 0.3, Vector3(-0.5, 1.15, 0), Color(0.3, 0.3, 0.33), 0.0, false, 12)
		_c(h, 0.35, 0.3, Vector3(0.5, 1.15, 0), Color(1.0, 0.45, 0.2), 0.6, false, 12)
	_table_at(w, Vector3(-1.0, 0, -1.8), Vector3(4.0, 0.95, 1.2), Color(0.75, 0.75, 0.8))
	_table_at(w, Vector3(-1.0, 0, 1.8), Vector3(4.0, 0.95, 1.2), Color(0.75, 0.75, 0.8))
	for k in 5:
		_c(w, 0.18, 0.25, Vector3(-2.5 + 1.2 * float(k), 1.2, 1.8), Color(0.8, 0.6, 0.3), 0.0, false, 10)
		_c(w, 0.02, 1.0, Vector3(-2.5 + 1.2 * float(k), 5.8, -1.8), Color(0.3, 0.3, 0.32), 0.0, false, 6)
		_c(w, 0.25, 0.3, Vector3(-2.5 + 1.2 * float(k), 5.2, -1.8), Color(0.6, 0.62, 0.68), 0.0, false, 10)
	_shelf_at(w, Vector3(0, 0, -7.5), 0.0, 6.0, 3, 0.08)


func _wing_ward(w: Node3D) -> void:
	for k in 3:
		var z := -5.4 + 5.4 * float(k)
		_bed_at(w, Vector3(5.8, 0, z), FACE_DOOR, Color(0.55, 0.8, 0.9))
		_b(w, Vector3(0.1, 2.2, 2.2), Vector3(5.8, 1.1, z + 1.4), Color(0.6, 0.85, 0.9), 0.3)
		_b(w, Vector3(0.4, 0.3, 0.1), Vector3(6.6, 1.5, z), Color(0.1, 0.8, 0.5), 1.5)
		_bed_at(w, Vector3(-1.0, 0, z), FACE_N, Color(0.8, 0.85, 0.95))
		_b(w, Vector3(0.1, 2.2, 2.2), Vector3(-1.0, 1.1, z + 1.4), Color(0.6, 0.85, 0.9), 0.3)
	_plant(w, Vector3(-5.0, 0, 6.5))
	# A cot node over every bed: wounded soldiers lie down on these.
	_ward_wing = w
	_ward_cots = []
	for k in 3:
		var cz := -5.4 + 5.4 * float(k)
		_ward_cot(w, Vector3(5.8, 0.0, cz), FACE_DOOR)
		_ward_cot(w, Vector3(-1.0, 0.0, cz), FACE_N)


func _ward_cot(w: Node3D, pos: Vector3, yaw: float) -> void:
	var cot := Node3D.new()
	cot.position = pos + Vector3(0, 0.3, 0)
	cot.rotation.y = yaw + PI
	w.add_child(cot)
	_ward_cots.append(cot)


## Soldiers hurt defending colonies, lying in the recovery ward beds (as many as there are beds).
func _refresh_patients() -> void:
	if _ward_wing == null:
		return
	var want: Array[String] = []
	for entry in GameManager.wounded:
		if want.size() >= _ward_cots.size():
			break
		want.append(str(entry["name"]))
	for key in _patients.keys():
		if not want.has(str(key)):
			var gone = _patients[key]["npc"]
			if is_instance_valid(gone):
				gone.queue_free()
			_patients.erase(key)
	for who in want:
		if _patients.has(who):
			continue
		var used: Array = []
		for k in _patients:
			used.append(int(_patients[k]["cot"]))
		var slot := 0
		while used.has(slot):
			slot += 1
		var npc := NpcScript.new()
		_ward_wing.add_child(npc)
		npc.setup(who, 0.0, 0.0, Color(0.28, 0.34, 0.2), slot % 8, {})
		npc.configure("patient", 1.0, 0.0, [], true)
		npc.sleep_at(_ward_cots[slot] as Node3D)
		_patients[who] = {"npc": npc, "cot": slot}


func _ward_round() -> void:
	Sfx.play("chime", -6.0)
	if GameManager.wounded.is_empty():
		_say("Recovery ward: every bed is empty. Nurse Clara: 'Long may it stay that way.'", 6.0)
		return
	var parts: Array[String] = []
	for entry in GameManager.wounded:
		parts.append("%s (%s, %s left)" % [entry["name"], ColonyData.colony_name(str(entry["colony"])), GameClock.span(float(entry["left"]))])
	_say("Recovery ward, %s: %s." % [GameClock.date_text(GameManager.day_count), "; ".join(parts)], 9.0)


func _wing_pharmacy(w: Node3D) -> void:
	_b(w, Vector3(0.7, 1.1, 8.0), Vector3(-1.0, 0.55, 0), Color(0.85, 0.9, 0.92), 0.0, true)
	for k in 4:
		_shelf_at(w, Vector3(6.6, 0, -5.5 + 3.6 * float(k)), FACE_DOOR, 3.0, 4, 0.5 + 0.1 * float(k))
	_b(w, Vector3(0.1, 0.5, 3.0), Vector3(-1.0, 1.7, 0), Color(0.3, 1.0, 0.7), 1.3)
	var dispensary := _label(w, "DISPENSARY", Vector3(-1.0, 2.3, 0), 36, 0.008, Color(0.5, 1.0, 0.8))
	dispensary.rotation.y = FACE_DOOR


func _wing_art(w: Node3D) -> void:
	for k in 4:
		var h := _holder(w, Vector3(-1.0 + 2.4 * float(k), 0, -2.6 + 1.5 * float(k % 2)), 0.5 * float(k))
		_b(h, Vector3(0.7, 1.4, 0.05), Vector3(0, 1.4, 0), Color(0.93, 0.93, 0.9))
		_b(h, Vector3(0.5, 0.4, 0.06), Vector3(0.0, 1.6, 0.03), Color.from_hsv(0.15 * float(k), 0.8, 0.9), 0.3)
		_b(h, Vector3(0.06, 1.4, 0.06), Vector3(-0.3, 0.7, -0.2), Color(0.4, 0.3, 0.2))
		_b(h, Vector3(0.06, 1.4, 0.06), Vector3(0.3, 0.7, -0.2), Color(0.4, 0.3, 0.2))
	_table_at(w, Vector3(3.0, 0, 5.0), Vector3(4.0, 0.9, 1.2), Color(0.6, 0.45, 0.3))
	for k in 6:
		_b(w, Vector3(0.9, 1.1, 0.05), Vector3(-5.5 + 2.0 * float(k) * 0.9, 3.0, -7.8), Color.from_hsv(0.12 * float(k), 0.6, 0.85), 0.2)
	_crates_at(w, Vector3(6.0, 0, -6.5), 0.0, 1)


func _wing_reading(w: Node3D) -> void:
	for k in 3:
		_shelf_at(w, Vector3(-2.0 + 3.6 * float(k), 0, -7.5), 0.0, 3.2, 4, 0.7)
		_shelf_at(w, Vector3(-2.0 + 3.6 * float(k), 0, 7.5), FACE_N, 3.2, 4, 0.3)
	for k in 2:
		var z := -2.2 + 4.4 * float(k)
		_table_at(w, Vector3(1.0, 0, z), Vector3(3.0, 0.85, 1.4), Color(0.4, 0.28, 0.2))
		_c(w, 0.12, 0.3, Vector3(1.0, 1.1, z), Color(1.0, 0.85, 0.5), 1.8, false, 8)
		_chair_at(w, Vector3(1.0, 0, z - 1.2), 0.0, Color(0.4, 0.2, 0.3))
		_chair_at(w, Vector3(1.0, 0, z + 1.2), PI, Color(0.4, 0.2, 0.3))
	_sofa(w, Vector3(6.0, 0, 0), 0.6)


func _wing_lane(w: Node3D) -> void:
	for k in 4:
		var z := -4.8 + 3.2 * float(k)
		_b(w, Vector3(1.4, 1.1, 0.1), Vector3(-3.0, 0.55, z - 1.5), Color(0.2, 0.22, 0.26), 0.0, true)
		_b(w, Vector3(1.4, 0.1, 0.8), Vector3(-3.0, 1.1, z - 1.1), Color(0.3, 0.32, 0.36))
		_b(w, Vector3(0.1, 1.5, 0.9), Vector3(6.8, 1.6, z), Color(0.9, 0.9, 0.85), 0.2)
		for r in 3:
			var ring := _c(w, 0.42 - 0.13 * float(r), 0.04, Vector3(6.7, 1.6, z), Color(0.9, 0.15, 0.15) if r % 2 == 0 else Color(0.95, 0.95, 0.9), 0.0, false, 14)
			ring.rotation_degrees = Vector3(0, 0, 90)
		_b(w, Vector3(10.0, 0.03, 0.08), Vector3(1.0, 0.03, z - 0.75), Color(1.0, 0.8, 0.2), 0.8)
	_b(w, Vector3(0.1, 0.4, 14.0), Vector3(-6.6, 4.5, 0), Color(1.0, 0.3, 0.2), 1.0)


func _wing_lockers(w: Node3D) -> void:
	_lockers_at(w, Vector3(0, 0, -7.5), 0.0, 10, Color(0.25, 0.4, 0.6))
	_lockers_at(w, Vector3(0, 0, 7.5), FACE_N, 10, Color(0.6, 0.3, 0.25))
	for k in 3:
		_b(w, Vector3(0.5, 0.5, 6.0), Vector3(-1.0 + 2.4 * float(k), 0.25, 0), Color(0.5, 0.36, 0.22), 0.0, true)
	_b(w, Vector3(0.1, 1.2, 2.0), Vector3(6.8, 2.5, 0), Color(0.8, 0.85, 0.9), 0.3)


func _wing_cleanroom(w: Node3D) -> void:
	_b(w, Vector3(10.0, 0.03, 0.3), Vector3(0, 0.025, 0), Color(0.3, 0.8, 1.0), 1.0)
	for k in 3:
		var z := -5.2 + 5.2 * float(k)
		var h := _holder(w, Vector3(3.5, 0, z), 0.0)
		_b(h, Vector3(3.2, 0.9, 1.8), Vector3(0, 0.45, 0), Color(0.88, 0.9, 0.93), 0.0, true)
		_b(h, Vector3(2.6, 1.8, 0.05), Vector3(0, 1.8, -0.8), Color(0.5, 0.85, 0.95), 0.4)
		_b(h, Vector3(0.18, 1.0, 0.18), Vector3(0.4, 1.4, 0), Color(0.7, 0.72, 0.76))
		_b(h, Vector3(0.9, 0.14, 0.14), Vector3(0.0, 1.9, 0), Color(0.7, 0.72, 0.76))
		_b(h, Vector3(0.5, 0.4, 0.3), Vector3(-0.8, 1.1, 0.2), Color(0.3, 1.0, 0.8), 1.3)
	_b(w, Vector3(1.4, 2.2, 0.1), Vector3(-5.0, 1.1, -6.0), Color(0.5, 0.85, 0.95), 0.5)


func _wing_pumps(w: Node3D) -> void:
	for k in 3:
		var z := -4.8 + 4.8 * float(k)
		_c(w, 1.0, 4.5, Vector3(2.0, 2.25, z), Color(0.35, 0.38, 0.42), 0.0, true, 18)
		_c(w, 1.05, 0.2, Vector3(2.0, 3.3, z), Color(1.0, 0.6, 0.2), 1.0, false, 18)
		_b(w, Vector3(9.0, 0.35, 0.35), Vector3(2.0, 1.0, z + 1.6), Color(0.55, 0.3, 0.2))
		var wheel := _c(w, 0.35, 0.06, Vector3(-2.0, 1.2, z + 1.6), Color(0.85, 0.2, 0.15), 0.4, false, 10)
		wheel.rotation_degrees = Vector3(90, 0, 0)
	_b(w, Vector3(0.4, 6.0, 0.4), Vector3(6.4, 3.0, -5.5), Color(0.5, 0.52, 0.58))
	_b(w, Vector3(0.4, 6.0, 0.4), Vector3(6.4, 3.0, 5.5), Color(0.5, 0.52, 0.58))
	_b(w, Vector3(1.6, 0.9, 0.1), Vector3(-5.0, 2.2, -7.8), Color(0.2, 0.9, 0.9), 1.2)


func _wing_racks(w: Node3D) -> void:
	for row in 3:
		for k in 4:
			var h := _holder(w, Vector3(-3.5 + 3.4 * float(k), 0, -4.8 + 4.8 * float(row)), 0.0)
			_b(h, Vector3(1.0, 2.4, 0.9), Vector3(0, 1.2, 0), Color(0.1, 0.12, 0.16), 0.0, true)
			for lamp in 5:
				_b(h, Vector3(0.7, 0.05, 0.03), Vector3(0, 0.5 + 0.4 * float(lamp), 0.47), Color.from_hsv(0.5 + 0.08 * float(lamp), 0.8, 1.0), 1.5)
	_b(w, Vector3(14.0, 0.05, 0.6), Vector3(0, 6.6, 0), Color(0.4, 0.9, 1.0), 1.1)


func _wing_lounge(w: Node3D) -> void:
	_b(w, Vector3(3.4, 2.2, 0.7), Vector3(-1.0, 1.1, -7.4), Color(0.35, 0.25, 0.18), 0.0, true)
	_b(w, Vector3(3.0, 2.0, 0.05), Vector3(2.5, 1.5, -7.8), Color(0.75, 0.85, 0.95), 0.5)
	var tub := _holder(w, Vector3(5.0, 0, 5.0), FACE_DOOR)
	_b(tub, Vector3(3.0, 0.7, 1.4), Vector3(0, 0.35, 0), Color(0.9, 0.92, 0.95), 0.0, true)
	_b(tub, Vector3(2.7, 0.06, 1.1), Vector3(0, 0.72, 0), Color(0.4, 0.75, 1.0), 0.6)
	_b(w, Vector3(1.2, 0.9, 0.7), Vector3(0, 0.45, 6.6), Color(0.85, 0.87, 0.9), 0.0, true)
	_plant(w, Vector3(-4.5, 0, 6.5))
	_plant(w, Vector3(6.2, 0, -5.5))
	_b(w, Vector3(5.0, 0.03, 3.0), Vector3(1.0, 0.03, 0), Color(0.45, 0.3, 0.6))


func _wing_shops(w: Node3D) -> void:
	for k in 3:
		var z := -5.2 + 5.2 * float(k)
		var h := _holder(w, Vector3(5.2, 0, z), FACE_DOOR)
		_b(h, Vector3(3.0, 1.0, 1.0), Vector3(0, 0.5, 0), Color(0.45, 0.32, 0.22), 0.0, true)
		_b(h, Vector3(3.4, 0.15, 1.8), Vector3(0, 3.0, -0.3), Color.from_hsv(0.1 + 0.3 * float(k), 0.7, 0.85))
		_b(h, Vector3(0.08, 3.0, 0.08), Vector3(-1.6, 1.5, 0.5), Color(0.3, 0.3, 0.3))
		_b(h, Vector3(0.08, 3.0, 0.08), Vector3(1.6, 1.5, 0.5), Color(0.3, 0.3, 0.3))
		for g in 4:
			_b(h, Vector3(0.4, 0.4, 0.4), Vector3(-1.1 + 0.7 * float(g), 1.2, 0.0), Color.from_hsv(0.2 * float(g), 0.6, 0.9), 0.3)
	var names := ["SPARES", "SEEDS", "GIFTS"]
	for k in 3:
		var stall_sign := _label(w, str(names[k]), Vector3(6.6, 3.8, -5.2 + 5.2 * float(k)), 36, 0.008, Color(1.0, 0.9, 0.6))
		stall_sign.rotation.y = FACE_DOOR
	for k in 6:
		_c(w, 0.02, 3.0, Vector3(-4.0 + 1.5 * float(k), 5.0, 0), Color(0.3, 0.3, 0.3), 0.0, false, 6)
		_c(w, 0.18, 0.25, Vector3(-4.0 + 1.5 * float(k), 3.4, 0), Color(1.0, 0.8, 0.4), 1.5, false, 8)


func _wing_salon(w: Node3D) -> void:
	for k in 3:
		var z := -4.6 + 4.6 * float(k)
		var h := _holder(w, Vector3(6.5, 0, z), FACE_DOOR)
		_b(h, Vector3(1.6, 2.0, 0.06), Vector3(0, 1.6, 0.6), Color(0.7, 0.82, 0.9), 0.4)
		_b(h, Vector3(1.6, 0.9, 0.3), Vector3(0, 0.45, 0.6), Color(0.4, 0.3, 0.25), 0.0, true)
		_chair_at(h, Vector3(0, 0, -0.5), PI, Color(0.6, 0.15, 0.2))
	_b(w, Vector3(3.0, 1.0, 0.8), Vector3(-1.0, 0.5, -7.3), Color(0.35, 0.3, 0.4), 0.0, true)
	for k in 5:
		_b(w, Vector3(0.12, 1.6, 0.12), Vector3(-2.2 + 0.9 * float(k), 1.9, -6.9), Color.from_hsv(0.15 * float(k), 0.5, 0.9), 0.2)
	_table_at(w, Vector3(-1.0, 0, 4.0), Vector3(3.0, 0.95, 1.2), Color(0.5, 0.4, 0.3))


func _wing_prayer(w: Node3D) -> void:
	_b(w, Vector3(0.2, 3.6, 3.0), Vector3(6.8, 2.4, 0), Color(1.0, 0.85, 0.5), 1.4)
	_b(w, Vector3(8.0, 0.03, 8.0), Vector3(0.5, 0.03, 0), Color(0.25, 0.4, 0.3))
	for r in 3:
		for k in 3:
			_b(w, Vector3(0.7, 0.03, 1.2), Vector3(-1.0 + 2.2 * float(r), 0.05, -2.8 + 2.8 * float(k)), Color.from_hsv(0.55 + 0.1 * float(k), 0.5, 0.6))
	for z in [-4.5, 4.5]:
		_c(w, 0.05, 1.2, Vector3(6.2, 0.6, z), Color(0.8, 0.7, 0.4), 0.0, false, 6)
		_c(w, 0.07, 0.2, Vector3(6.2, 1.3, z), Color(1.0, 0.7, 0.3), 2.0, false, 6)
	_omni(w, Vector3(5.5, 2.5, 0), Color(1.0, 0.8, 0.5), 0.9, 8.0)
	for k in 3:
		_b(w, Vector3(0.5, 0.4, 0.5), Vector3(-3.5, 0.2, -3.0 + 3.0 * float(k)), Color(0.4, 0.3, 0.35), 0.0, true)


func _wing_memorial(w: Node3D) -> void:
	var list := ColonyData.COLONIES
	var n := list.size()
	for i in n:
		var z := -6.4 + 12.8 * float(i) / float(maxi(n - 1, 1))
		var fallen: bool = str(list[i]["id"]) in GameManager.fallen_colonies
		var colour := Color(0.3, 0.04, 0.04) if fallen else Color(0.4, 0.9, 1.0)
		_b(w, Vector3(0.1, 1.5, 1.1), Vector3(6.8, 2.4, z), colour, 0.0 if fallen else 0.9)
		var name_label := _label(w, str(list[i]["name"]), Vector3(6.7, 2.4, z), 26, 0.006, Color(0.9, 0.9, 0.95) if not fallen else Color(0.7, 0.4, 0.4))
		name_label.rotation.y = FACE_DOOR
	_c(w, 1.0, 0.7, Vector3(1.0, 0.35, 0), Color(0.3, 0.3, 0.35), 0.0, true, 14)
	_c(w, 0.18, 0.5, Vector3(1.0, 0.95, 0), Color(1.0, 0.65, 0.2), 2.2, false, 8)
	_omni(w, Vector3(1.0, 2.0, 0), Color(1.0, 0.7, 0.35), 1.0, 9.0)
	var head := _label(w, "THEY KEPT THE LIGHT", Vector3(6.7, 4.6, 0), 44, 0.008, Color(1.0, 0.85, 0.6))
	head.rotation.y = FACE_DOOR
	var soldier_lines: Array[String] = ["SOLDIERS LOST IN SERVICE"]
	var fallen_list: Array = GameManager.fallen_soldiers
	for i in range(maxi(0, fallen_list.size() - 5), fallen_list.size()):
		soldier_lines.append(str(fallen_list[i]))
	if fallen_list.is_empty():
		soldier_lines.append("None. Not yet.")
	var plaque := _label(w, "\n".join(soldier_lines), Vector3(6.7, 0.85, 0), 22, 0.006, Color(0.8, 0.8, 0.88))
	plaque.rotation.y = FACE_DOOR


func _wing_pool(w: Node3D) -> void:
	var rim := Color(0.8, 0.85, 0.9)
	_b(w, Vector3(8.0, 0.05, 7.0), Vector3(2.0, 0.1, 0), Color(0.15, 0.55, 0.95), 0.9)
	_b(w, Vector3(8.6, 0.5, 0.3), Vector3(2.0, 0.25, -3.65), rim, 0.0, true)
	_b(w, Vector3(8.6, 0.5, 0.3), Vector3(2.0, 0.25, 3.65), rim, 0.0, true)
	_b(w, Vector3(0.3, 0.5, 7.0), Vector3(-2.15, 0.25, 0), rim, 0.0, true)
	_b(w, Vector3(0.3, 0.5, 7.0), Vector3(6.15, 0.25, 0), rim, 0.0, true)
	for z in [-1.2, 1.2]:
		_b(w, Vector3(8.0, 0.04, 0.04), Vector3(2.0, 0.22, z), Color(0.95, 0.3, 0.3))
	_b(w, Vector3(0.8, 0.9, 0.8), Vector3(6.6, 0.45, 0), Color(0.6, 0.6, 0.65), 0.0, true)
	_b(w, Vector3(1.6, 0.08, 0.5), Vector3(6.9, 0.95, 0), Color(0.9, 0.9, 0.95))
	for z in [-5.8, 5.8]:
		_b(w, Vector3(0.8, 0.35, 1.8), Vector3(2.0, 0.2, z), Color(0.9, 0.55, 0.2), 0.0, true)
	_omni(w, Vector3(2.0, 1.5, 0), Color(0.3, 0.7, 1.0), 1.0, 9.0)


func _wing_sauna(w: Node3D) -> void:
	var wood := Color(0.55, 0.36, 0.2)
	_b(w, Vector3(14.0, 0.1, 0.2), Vector3(0, 0.05, 0), wood.darkened(0.3))
	for k in 3:
		_b(w, Vector3(1.0, 0.5 + 0.4 * float(k), 12.0), Vector3(6.2 - 1.0 * float(k), 0.25 + 0.2 * float(k), 0), wood, 0.0, true)
	_c(w, 0.7, 0.8, Vector3(-3.0, 0.4, -5.2), Color(0.25, 0.25, 0.28), 0.0, true, 10)
	_c(w, 0.5, 0.2, Vector3(-3.0, 0.9, -5.2), Color(1.0, 0.4, 0.15), 1.8, false, 10)
	_omni(w, Vector3(-3.0, 1.6, -5.2), Color(1.0, 0.5, 0.2), 1.0, 8.0)
	_b(w, Vector3(0.6, 0.4, 0.3), Vector3(-3.0, 0.2, 5.5), Color(0.3, 0.5, 0.8), 0.0, true)


func _wing_arcade(w: Node3D) -> void:
	for k in 6:
		var hue := 0.15 * float(k)
		var z := -6.5 + 2.6 * float(k)
		var h := _holder(w, Vector3(6.3, 0, z), FACE_DOOR)
		_b(h, Vector3(1.0, 2.0, 0.9), Vector3(0, 1.0, 0), Color(0.15, 0.1, 0.25), 0.0, true)
		_b(h, Vector3(0.8, 0.6, 0.06), Vector3(0, 1.5, 0.46), Color.from_hsv(hue, 0.8, 1.0), 1.6)
		_b(h, Vector3(0.8, 0.2, 0.4), Vector3(0, 1.0, 0.5), Color.from_hsv(hue + 0.5, 0.7, 0.9), 0.6)
	var claw := _holder(w, Vector3(-1.0, 0, -7.0), 0.0)
	_b(claw, Vector3(1.4, 2.2, 1.2), Vector3(0, 1.1, 0), Color(0.8, 0.2, 0.3), 0.0, true)
	_b(claw, Vector3(1.2, 1.3, 0.05), Vector3(0, 1.3, 0.62), Color(0.7, 0.9, 1.0), 0.5)
	_b(w, Vector3(3.0, 1.0, 1.0), Vector3(-2.0, 0.5, 6.6), Color(0.4, 0.2, 0.5), 0.0, true)
	_b(w, Vector3(14.0, 0.05, 0.1), Vector3(0, 6.5, 0), Color(1.0, 0.3, 0.9), 1.6)


func _wing_seeds(w: Node3D) -> void:
	_b(w, Vector3(0.1, 0.1, 14.0), Vector3(-6.9, 4.6, 0), Color(0.6, 1.0, 0.7), 1.4)
	for k in 4:
		var h := _holder(w, Vector3(6.7, 0, -6.0 + 4.0 * float(k)), FACE_DOOR)
		_b(h, Vector3(3.2, 2.6, 0.5), Vector3(0, 1.3, 0), Color(0.25, 0.28, 0.3), 0.0, true)
		for row in 5:
			for col in 4:
				_b(h, Vector3(0.6, 0.35, 0.04), Vector3(-1.1 + 0.73 * float(col), 0.4 + 0.48 * float(row), 0.27), Color(0.55, 0.6, 0.65))
	_table_at(w, Vector3(0, 0, 0), Vector3(4.0, 0.9, 1.4), Color(0.7, 0.72, 0.75))
	for k in 5:
		_c(w, 0.14, 0.3, Vector3(-1.5 + 0.75 * float(k), 1.1, 0), Color(0.5, 0.9, 0.5), 0.6, false, 8)


func _wing_dock(w: Node3D) -> void:
	_b(w, Vector3(0.2, 4.6, 9.0), Vector3(6.8, 2.3, 0), Color(0.7, 0.55, 0.15))
	for k in 8:
		_b(w, Vector3(0.22, 4.6, 0.3), Vector3(6.78, 2.3, -4.0 + 1.1 * float(k)), Color(0.18, 0.18, 0.2))
	for z in [-3.0, 3.0]:
		_crates_at(w, Vector3(3.0, 0, z), 0.2, 3)
	var fork := _holder(w, Vector3(-1.0, 0, 4.5), 0.4)
	_b(fork, Vector3(1.2, 0.8, 2.0), Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.1), 0.0, true)
	_b(fork, Vector3(0.1, 2.2, 0.1), Vector3(0.4, 1.6, 1.0), Color(0.3, 0.3, 0.3))
	_b(fork, Vector3(0.8, 0.08, 1.3), Vector3(0, 0.25, 1.9), Color(0.3, 0.3, 0.3))
	for k in 6:
		_b(w, Vector3(0.6, 0.02, 1.2), Vector3(-5.0 + 2.2 * float(k), 0.03, 0), Color(1.0, 0.8, 0.1) if k % 2 == 0 else Color(0.1, 0.1, 0.1))


func _wing_cells(w: Node3D) -> void:
	for k in 4:
		var z := -6.0 + 4.0 * float(k)
		var h := _holder(w, Vector3(5.0, 0, z), 0.0)
		_b(h, Vector3(3.6, 0.4, 0.1), Vector3(0, 0.2, 1.8), Color(0.25, 0.25, 0.3))
		for b in 8:
			_b(h, Vector3(0.06, 3.4, 0.06), Vector3(-1.6 + 0.46 * float(b), 1.7, 1.8), Color(0.45, 0.47, 0.52))
		_b(h, Vector3(3.6, 0.1, 0.1), Vector3(0, 3.4, 1.8), Color(0.35, 0.37, 0.42))
		_b(h, Vector3(1.0, 0.4, 2.0), Vector3(1.0, 0.25, 0.0), Color(0.5, 0.52, 0.56), 0.0, true)
		_b(h, Vector3(3.6, 3.4, 0.1), Vector3(0, 1.7, -1.8), Color(0.3, 0.32, 0.36), 0.0, true)
	_table_at(w, Vector3(-4.0, 0, 0), Vector3(2.6, 0.95, 1.2), Color(0.35, 0.35, 0.4))
	_b(w, Vector3(0.4, 0.4, 0.04), Vector3(-4.0, 1.3, -0.3), Color(0.9, 0.2, 0.2), 1.2)


func _wing_cistern(w: Node3D) -> void:
	for k in 3:
		var z := -4.8 + 4.8 * float(k)
		_c(w, 1.7, 5.5, Vector3(3.5, 2.75, z), Color(0.2, 0.45, 0.75), 0.5, true, 20)
		_c(w, 1.75, 0.2, Vector3(3.5, 2.2, z), Color(0.7, 0.85, 1.0), 1.0, false, 20)
		_b(w, Vector3(0.3, 5.0, 0.3), Vector3(3.5, 2.5, z + 2.0), Color(0.55, 0.57, 0.62))
	_b(w, Vector3(12.0, 0.35, 0.35), Vector3(0, 6.2, -5.5), Color(0.5, 0.52, 0.58))
	_b(w, Vector3(12.0, 0.35, 0.35), Vector3(0, 6.2, 5.5), Color(0.5, 0.52, 0.58))
	_b(w, Vector3(5.0, 0.03, 12.0), Vector3(-3.0, 0.03, 0), Color(0.2, 0.5, 0.9), 0.6)
	var wheel := _c(w, 0.4, 0.06, Vector3(-6.0, 1.3, -7.7), Color(0.85, 0.2, 0.15), 0.4, false, 10)
	wheel.rotation_degrees = Vector3(90, 0, 0)
	_omni(w, Vector3(0, 4.0, 0), Color(0.3, 0.6, 1.0), 1.0, 10.0)


# --- Floor 17: Commons Plaza ---

func _furnish_plaza(root: Node3D) -> void:
	_c(root, 9.8, 0.02, Vector3(0, 0.02, 0), Color(0.22, 0.23, 0.28), 0.0, false, 40)
	_c(root, 6.6, 0.025, Vector3(0, 0.03, 0), Color(0.3, 0.3, 0.36), 0.0, false, 40)
	# An artificial sky panel in the ceiling.
	_c(root, 6.0, 0.1, Vector3(0, ROOM_HEIGHT - 0.12, 0), Color(0.55, 0.78, 1.0), 1.2, false, 32)
	# Fountain.
	_c(root, 2.4, 0.6, Vector3(0, 0.3, 0), Color(0.55, 0.56, 0.62), 0.0, true, 24)
	_c(root, 2.1, 0.05, Vector3(0, 0.62, 0), Color(0.25, 0.6, 1.0), 1.0, false, 24)
	_c(root, 0.3, 1.8, Vector3(0, 0.9, 0), Color(0.6, 0.62, 0.68), 0.0, false, 10)
	_blob(root, 0.4, Vector3(0, 2.0, 0), Color(0.5, 0.85, 1.0))
	var spray := Node3D.new()
	spray.position = Vector3(0, 1.3, 0)
	root.add_child(spray)
	for k in 6:
		var a := TAU * float(k) / 6.0
		_blob(spray, 0.13, Vector3(cos(a) * 1.3, 0.2, sin(a) * 1.3), Color(0.6, 0.9, 1.0))
	_spinners.append({"node": spray, "speed": 0.8})
	_omni(root, Vector3(0, 2.5, 0), Color(0.4, 0.75, 1.0), 1.0, 10.0)
	# Benches and lamp posts.
	for deg in [75.0, 105.0, 210.0, 330.0]:
		var pos := _polar(6.0, deg)
		var bench := _holder(root, pos, _yaw_in(pos))
		_b(bench, Vector3(2.0, 0.1, 0.55), Vector3(0, 0.5, 0), Color(0.5, 0.36, 0.22), 0.0, true)
		_b(bench, Vector3(2.0, 0.55, 0.08), Vector3(0, 0.85, -0.25), Color(0.45, 0.32, 0.2))
		_b(bench, Vector3(0.1, 0.5, 0.5), Vector3(-0.9, 0.25, 0), Color(0.2, 0.2, 0.22))
		_b(bench, Vector3(0.1, 0.5, 0.5), Vector3(0.9, 0.25, 0), Color(0.2, 0.2, 0.22))
	for deg in [45.0, 135.0, 225.0, 315.0]:
		var lp := _polar(7.2, deg)
		_c(root, 0.06, 3.2, lp + Vector3(0, 1.6, 0), Color(0.25, 0.25, 0.3), 0.0, false, 6)
		_c(root, 0.22, 0.3, lp + Vector3(0, 3.3, 0), Color(1.0, 0.9, 0.65), 1.6, false, 8)
	for deg in [60.0, 120.0, 240.0, 300.0]:
		_plant(root, _polar(8.2, deg))
	# Cafe kiosk with a striped awning.
	var kpos := _polar(9.0, 90.0)
	var kiosk := _holder(root, kpos, _yaw_in(kpos))
	_b(kiosk, Vector3(4.0, 1.0, 1.0), Vector3(0, 0.5, 0), Color(0.5, 0.35, 0.25), 0.0, true)
	for k in 6:
		_b(kiosk, Vector3(0.7, 0.1, 1.6), Vector3(-1.75 + 0.7 * float(k), 3.0, 0.2), Color(0.9, 0.25, 0.25) if k % 2 == 0 else Color(0.95, 0.95, 0.9))
	_c(kiosk, 0.3, 0.4, Vector3(-1.2, 1.2, 0), Color(0.85, 0.85, 0.9), 0.0, false, 10)
	_c(kiosk, 0.3, 0.4, Vector3(0.0, 1.2, 0), Color(1.0, 0.7, 0.3), 0.5, false, 10)
	_label(kiosk, "CAFE", Vector3(0, 3.6, 0.2), 48, 0.01, Color(1.0, 0.85, 0.6))
	# Two shopfronts on the far corners.
	var names := ["PARTS AND SPARES", "BOOKS AND GAMES"]
	var degs := [205.0, 335.0]
	for k in 2:
		var spos := _polar(9.6, float(degs[k]))
		var shop := _holder(root, spos, _yaw_in(spos))
		_b(shop, Vector3(3.4, 2.6, 0.4), Vector3(0, 1.3, 0), Color(0.22, 0.25, 0.32), 0.0, true)
		_b(shop, Vector3(2.6, 1.6, 0.05), Vector3(0, 1.3, 0.22), Color(0.9, 0.8, 0.5), 0.7)
		_label(shop, str(names[k]), Vector3(0, 2.9, 0.25), 32, 0.008, Color(1.0, 0.9, 0.6))


# --- Floor 18: Worship Centre ---

func _furnish_worship(root: Node3D) -> void:
	# Carpet down the aisle and the dais at the far end.
	_b(root, Vector3(2.0, 0.03, 14.0), Vector3(0, 0.025, 1.5), Color(0.5, 0.08, 0.12))
	_b(root, Vector3(9.0, 0.4, 3.4), Vector3(0, 0.2, 9.3), Color(0.35, 0.3, 0.26), 0.0, true)
	_b(root, Vector3(2.4, 1.1, 0.9), Vector3(0, 0.95, 9.8), Color(0.9, 0.9, 0.92), 0.0, true)
	_b(root, Vector3(0.7, 1.2, 0.5), Vector3(-3.0, 1.0, 8.2), Color(0.4, 0.28, 0.2), 0.0, true)
	# Choir risers either side of the dais.
	for sx in [-1.0, 1.0]:
		_b(root, Vector3(3.0, 0.5, 2.2), Vector3(sx * 6.6, 0.25, 9.6), Color(0.38, 0.3, 0.25), 0.0, true)
		_b(root, Vector3(3.0, 0.9, 1.0), Vector3(sx * 6.6, 0.45, 10.6), Color(0.34, 0.27, 0.22), 0.0, true)
	# A sunburst on the wall behind the altar: open to every belief.
	_b(root, Vector3(0.9, 0.9, 0.1), Vector3(0, 4.8, 11.3), Color(1.0, 0.85, 0.4), 2.2, false, PI * 0.25)
	for k in 12:
		var a := TAU * float(k) / 12.0
		_b(root, Vector3(0.35, 0.35, 0.1), Vector3(cos(a) * 1.6, 4.8 + sin(a) * 1.6, 11.3), Color.from_hsv(float(k) / 12.0, 0.6, 1.0), 1.6, false, PI * 0.25)
	var motto := _label(root, "ALL ARE WELCOME", Vector3(0, 6.3, 11.3), 52, 0.01, Color(1.0, 0.9, 0.65))
	motto.rotation.y = FACE_N
	# Pews: two blocks of six.
	for sx in [-1.0, 1.0]:
		for row in 6:
			var z := -3.2 + 1.45 * float(row)
			_b(root, Vector3(3.0, 0.45, 0.6), Vector3(sx * 3.4, 0.25, z), Color(0.45, 0.3, 0.2), 0.0, true)
			_b(root, Vector3(3.0, 0.9, 0.12), Vector3(sx * 3.4, 0.75, z - 0.3), Color(0.4, 0.27, 0.18))
			InteriorKit.pew_extras(root, sx * 3.4, z)
			for pew_k in 3:
				_register_seat(root, Vector3(sx * 3.4 - 1.0 + float(pew_k), 0, z + 0.05), Vector3(0, 0, 1), "pew")
	# Stained glass in the side walls, each lit from behind.
	for k in 4:
		var zz := 4.0 + 2.2 * float(k)
		_b(root, Vector3(0.08, 3.4, 1.2), Vector3(12.4, 3.3, zz), Color.from_hsv(0.12 * float(k) + 0.02, 0.7, 1.0), 1.1)
		_b(root, Vector3(0.08, 3.4, 1.2), Vector3(-12.4, 3.3, zz), Color.from_hsv(0.12 * float(k) + 0.55, 0.7, 1.0), 1.1)
		InteriorKit.glass_frame(root, Vector3(12.45, 3.3, zz))
		InteriorKit.glass_frame(root, Vector3(-12.45, 3.3, zz))
	_omni(root, Vector3(10.0, 3.5, 7.0), Color(0.9, 0.6, 1.0), 0.8, 10.0)
	_omni(root, Vector3(-10.0, 3.5, 7.0), Color(0.5, 0.8, 1.0), 0.8, 10.0)
	_omni(root, Vector3(0, 4.5, 8.0), Color(1.0, 0.85, 0.55), 0.9, 10.0)
	InteriorKit.altar_dress(root, Vector3(0, 1.0, 9.8))
	for k in 3:
		InteriorKit.chandelier(root, Vector3(0, 4.3, -2.0 + 3.0 * float(k)), 0.7)
	# Candle stands.
	for pos in [Vector3(-6.0, 0, 6.5), Vector3(6.0, 0, 6.5), Vector3(-1.4, 0, 7.4), Vector3(1.4, 0, 7.4)]:
		_c(root, 0.05, 1.2, pos + Vector3(0, 0.6, 0), Color(0.8, 0.7, 0.4), 0.0, false, 6)
		_c(root, 0.07, 0.2, pos + Vector3(0, 1.3, 0), Color(1.0, 0.7, 0.3), 2.0, false, 6)
	# Hanging lamps over the nave.
	for k in 3:
		_c(root, 0.02, 2.0, Vector3(0, 6.0, -2.0 + 3.0 * float(k)), Color(0.3, 0.3, 0.32), 0.0, false, 6)
		_c(root, 0.3, 0.25, Vector3(0, 4.9, -2.0 + 3.0 * float(k)), Color(1.0, 0.85, 0.55), 1.8, false, 10)


# --- Floor 19: Gymnasium and Pool ---

func _furnish_gym(root: Node3D) -> void:
	_b(root, Vector3(7.0, 0.05, 5.0), Vector3(0, 0.03, 0), Color(0.1, 0.3, 0.5))
	_c(root, 1.6, 0.02, Vector3(0, 0.07, 0), Color(0.95, 0.9, 0.3), 0.0, false, 24)
	_b(root, Vector3(20.0, 3.0, 0.05), Vector3(0, 2.2, 11.3), Color(0.6, 0.75, 0.85), 0.3)
	# Treadmills along the south wall.
	for k in 5:
		var h := _holder(root, Vector3(-6.0 + 3.0 * float(k), 0, 9.0), PI)
		_b(h, Vector3(0.9, 0.25, 2.0), Vector3(0, 0.15, 0), Color(0.15, 0.15, 0.18), 0.0, true)
		_b(h, Vector3(0.9, 1.2, 0.15), Vector3(0, 1.0, 0.9), Color(0.2, 0.2, 0.24))
		_b(h, Vector3(0.7, 0.4, 0.05), Vector3(0, 1.5, 0.8), Color(0.3, 1.0, 0.6), 1.3)
		_register_seat(h, Vector3(0, 0, -0.2), Vector3(0, 0, 1), "gym")
	# Bench presses.
	for deg in [40.0, 140.0]:
		var pos := _polar(6.5, deg)
		var press := _holder(root, pos, _yaw_in(pos))
		_b(press, Vector3(0.5, 0.45, 1.6), Vector3(0, 0.3, 0), Color(0.15, 0.15, 0.2), 0.0, true)
		_b(press, Vector3(2.4, 0.06, 0.06), Vector3(0, 1.1, -0.5), Color(0.6, 0.6, 0.65))
		_b(press, Vector3(0.2, 0.7, 0.7), Vector3(-1.1, 1.1, -0.5), Color(0.1, 0.1, 0.12))
		_b(press, Vector3(0.2, 0.7, 0.7), Vector3(1.1, 1.1, -0.5), Color(0.1, 0.1, 0.12))
	# Punching bags on chains.
	for deg in [215.0, 325.0]:
		var bp := _polar(6.5, deg)
		_c(root, 0.02, 2.2, bp + Vector3(0, 5.9, 0), Color(0.5, 0.5, 0.55), 0.0, false, 6)
		_c(root, 0.35, 1.3, bp + Vector3(0, 3.5, 0), Color(0.75, 0.15, 0.15), 0.0, true, 10)
	# Weight racks on the side walls.
	for sx in [-1.0, 1.0]:
		_b(root, Vector3(0.6, 1.4, 3.0), Vector3(sx * 11.8, 0.7, 6.5), Color(0.2, 0.2, 0.24), 0.0, true)
		for k in 5:
			_blob(root, 0.18, Vector3(sx * 11.4, 1.5, 5.4 + 0.5 * float(k)), Color(0.12, 0.12, 0.15))
	var banner := _label(root, "KEEP FIT, KEEP THE LIGHT", Vector3(0, 5.2, 11.3), 44, 0.01, Color(1.0, 0.6, 0.4))
	banner.rotation.y = FACE_N


# --- Floor 20: Cinema and Arcade ---

func _furnish_cinema(root: Node3D) -> void:
	_b(root, Vector3(14.0, 5.0, 0.15), Vector3(0, 3.8, 11.3), Color(0.9, 0.92, 1.0), 0.9)
	for sx in [-1.0, 1.0]:
		_b(root, Vector3(1.6, 6.0, 0.4), Vector3(sx * 8.0, 3.0, 11.1), Color(0.6, 0.08, 0.15))
	_b(root, Vector3(24.0, 0.8, 0.1), Vector3(0, 6.6, 11.1), Color(0.5, 0.06, 0.12))
	_b(root, Vector3(24.0, 0.04, 22.0), Vector3(0, 0.025, 0), Color(0.2, 0.06, 0.1))
	# Five rows of seats in two blocks, an aisle down the middle.
	for sx in [-1.0, 1.0]:
		for row in 5:
			var z := -2.5 + 1.8 * float(row)
			_b(root, Vector3(4.8, 0.5, 0.7), Vector3(sx * 4.6, 0.3, z), Color(0.65, 0.1, 0.2), 0.0, true)
			_b(root, Vector3(4.8, 0.9, 0.15), Vector3(sx * 4.6, 0.8, z - 0.35), Color(0.55, 0.08, 0.17))
	# Projector window at the back.
	_b(root, Vector3(1.2, 0.8, 0.1), Vector3(0, 4.6, -11.3), Color(0.9, 0.95, 1.0), 1.6)
	_omni(root, Vector3(0, 4.0, 9.0), Color(0.7, 0.8, 1.0), 0.7, 12.0)
	# Popcorn stand.
	var ppos := _polar(9.2, 200.0)
	var pop := _holder(root, ppos, _yaw_in(ppos))
	_b(pop, Vector3(2.6, 1.0, 0.9), Vector3(0, 0.5, 0), Color(0.7, 0.2, 0.2), 0.0, true)
	_b(pop, Vector3(1.2, 1.4, 0.8), Vector3(0.7, 1.7, 0), Color(0.95, 0.9, 0.7), 0.6)
	_label(pop, "POPCORN", Vector3(0, 2.6, 0.2), 36, 0.008, Color(1.0, 0.9, 0.5))
	var title := _label(root, "NOW SHOWING", Vector3(0, 6.9, 11.0), 52, 0.01, Color(1.0, 0.85, 0.5))
	title.rotation.y = FACE_N


# --- Floor 21: Hydroponic Farm ---

func _furnish_farm(root: Node3D) -> void:
	for sx in [-1.0, 1.0]:
		for z in [1.5, 6.0]:
			var rack := _holder(root, Vector3(sx * 5.0, 0, z), 0.0)
			_b(rack, Vector3(5.0, 0.1, 1.0), Vector3(0, 0.1, 0), Color(0.2, 0.22, 0.25), 0.0, true)
			for t in 3:
				var y := 0.9 + 1.3 * float(t)
				_b(rack, Vector3(5.0, 0.08, 1.0), Vector3(0, y, 0), Color(0.25, 0.27, 0.3))
				_b(rack, Vector3(5.0, 0.06, 0.8), Vector3(0, y + 0.9, 0), Color(1.0, 0.3, 0.85), 1.7)
				for k in 7:
					_blob(rack, 0.2, Vector3(-2.2 + 0.73 * float(k), y + 0.25, 0), Color.from_hsv(0.28 + 0.03 * float(k % 3), 0.7, 0.6))
			for px in [-2.4, 2.4]:
				_b(rack, Vector3(0.08, 3.8, 0.08), Vector3(px, 1.9, 0.45), Color(0.3, 0.3, 0.33))
	_c(root, 1.0, 3.0, Vector3(0, 1.5, 9.5), Color(0.2, 0.5, 0.8), 0.5, true, 16)
	_b(root, Vector3(20.0, 0.3, 0.3), Vector3(0, 6.3, 3.5), Color(0.45, 0.48, 0.52))
	_omni(root, Vector3(0, 4.0, 4.0), Color(1.0, 0.4, 0.9), 0.9, 12.0)
	var banner := _label(root, "FARM: FRESH EVERY DAY", Vector3(0, 5.5, 11.3), 44, 0.01, Color(0.7, 1.0, 0.6))
	banner.rotation.y = FACE_N


# --- Floor 22: Supply Depot ---

func _furnish_depot(root: Node3D) -> void:
	for sx in [-1.0, 1.0]:
		for z in [0.0, 3.5, 7.0]:
			_shelf_at(root, Vector3(sx * 5.0, 0, z), 0.0, 5.0, 4, 0.08 + 0.1 * z)
	_crates_at(root, Vector3(-9.0, 0, -4.0), 0.3, 3)
	_crates_at(root, Vector3(9.0, 0, -4.0), -0.2, 3)
	_crates_at(root, Vector3(-9.0, 0, -6.0), 0.0, 2)
	var pos := _polar(7.5, 60.0)
	var fork := _holder(root, pos, _yaw_in(pos))
	_b(fork, Vector3(1.2, 0.8, 2.0), Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.1), 0.0, true)
	_b(fork, Vector3(0.1, 2.2, 0.1), Vector3(0.4, 1.6, 1.0), Color(0.3, 0.3, 0.3))
	for k in 6:
		_b(root, Vector3(0.12, 0.02, 3.0), Vector3(-2.5 + 1.0 * float(k), 0.03, 4.0), Color(1.0, 0.8, 0.1) if k % 2 == 0 else Color(0.1, 0.1, 0.1))
	var banner := _label(root, "SUPPLY DEPOT", Vector3(0, 5.2, 11.3), 52, 0.01, Color(1.0, 0.8, 0.4))
	banner.rotation.y = FACE_N


# --- Floor 23: Security and Brig ---

func _furnish_security(root: Node3D) -> void:
	# A wall of camera feeds.
	for row in 2:
		for col in 4:
			var hue := 0.5 + 0.04 * float(col)
			_b(root, Vector3(2.4, 1.4, 0.1), Vector3(-5.4 + 3.6 * float(col), 2.0 + 1.6 * float(row), 11.3), Color.from_hsv(hue, 0.7, 0.8), 1.0)
	var cams := _label(root, "CAMERAS: ALL CLEAR", Vector3(0, 5.9, 11.3), 44, 0.01, Color(0.6, 1.0, 0.8))
	cams.rotation.y = FACE_N
	# Duty desk in a horseshoe.
	for deg in [60.0, 90.0, 120.0]:
		var pos := _polar(6.0, deg)
		var desk := _holder(root, pos, _yaw_in(pos))
		_b(desk, Vector3(2.4, 0.95, 0.9), Vector3(0, 0.48, 0), Color(0.25, 0.27, 0.32), 0.0, true)
		_b(desk, Vector3(0.9, 0.55, 0.05), Vector3(0, 1.4, -0.2), Color(0.1, 0.5, 0.6), 1.2)
		_chair_at(desk, Vector3(0, 0, -0.9), PI, Color(0.2, 0.2, 0.25))
	_lockers_at(root, Vector3(-9.0, 0, 8.5), FACE_N, 6, Color(0.3, 0.33, 0.4))
	for k in 4:
		var a := TAU * float(k) / 4.0
		_blob(root, 0.2, Vector3(cos(a) * 9.0, ROOM_HEIGHT - 0.3, sin(a) * 8.0), Color(0.15, 0.15, 0.18))
	for k in 6:
		_b(root, Vector3(0.6, 0.02, 1.2), Vector3(-3.0 + 1.2 * float(k), 0.03, 0.0), Color(1.0, 0.8, 0.1) if k % 2 == 0 else Color(0.1, 0.1, 0.1))


# --- Floor 24: Utilities and Cistern ---

func _furnish_utilities(root: Node3D) -> void:
	for sx in [-1.0, 1.0]:
		var gen := _holder(root, Vector3(sx * 5.5, 0, 3.0), 0.0)
		_b(gen, Vector3(3.5, 2.2, 2.2), Vector3(0, 1.1, 0), Color(0.25, 0.3, 0.35), 0.0, true)
		_b(gen, Vector3(3.0, 0.1, 1.9), Vector3(0, 2.25, 0), Color(1.0, 0.6, 0.2), 0.8)
		_c(gen, 0.25, 4.0, Vector3(1.0, 4.2, 0.5), Color(0.45, 0.45, 0.5), 0.0, false, 8)
		_b(gen, Vector3(0.6, 0.4, 0.05), Vector3(-1.0, 1.2, 1.12), Color(0.3, 1.0, 0.4), 1.4)
	for k in 3:
		_c(root, 1.1, 3.4, Vector3(-4.0 + 4.0 * float(k), 1.7, 8.8), Color(0.25, 0.5, 0.8), 0.4, true, 16)
		_b(root, Vector3(0.3, 4.0, 0.3), Vector3(-4.0 + 4.0 * float(k), 5.0, 8.8), Color(0.5, 0.52, 0.58))
	_b(root, Vector3(20.0, 0.35, 0.35), Vector3(0, 6.3, 6.0), Color(0.5, 0.52, 0.58))
	_b(root, Vector3(20.0, 0.35, 0.35), Vector3(0, 6.3, -6.0), Color(0.5, 0.52, 0.58))
	for k in 8:
		_b(root, Vector3(0.5, 0.5, 0.1), Vector3(-10.0 + 1.1 * float(k), 3.0, -11.3), Color(0.12, 0.14, 0.18))
		_b(root, Vector3(0.2, 0.2, 0.04), Vector3(-10.0 + 1.1 * float(k), 3.0, -11.2), Color.from_hsv(0.33 if k % 3 != 0 else 0.08, 0.8, 1.0), 1.5)
	for k in 8:
		_b(root, Vector3(0.6, 0.02, 1.5), Vector3(-5.0 + 1.4 * float(k), 0.03, -2.0), Color(1.0, 0.8, 0.1) if k % 2 == 0 else Color(0.1, 0.1, 0.1))
