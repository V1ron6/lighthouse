extends Node3D
## Defend the lighthouse. Waves of scouts attack the base. The player and
## the turrets hold them off. If the power core is destroyed, it is game over.

const Keybinds := preload("res://scripts/keybinds.gd")

const PlayerScene := preload("res://scenes/player/player.tscn")
const HudScript := preload("res://scenes/ui/game_hud.gd")
const MinimapScript := preload("res://scenes/ui/minimap.gd")
const VehicleHud := preload("res://scenes/ui/vehicle_hud.gd")
const BaseScript := preload("res://scenes/base/lighthouse_base.gd")
const TurretScript := preload("res://scenes/base/turret.gd")
const SiloScript := preload("res://scenes/base/missile_silo.gd")
const MissileScript := preload("res://scenes/base/missile.gd")
const FeedbackScript := preload("res://scenes/ui/combat_feedback.gd")
const NightLifeScript := preload("res://scenes/base/night_life.gd")
const ComradeScript := preload("res://scenes/base/comrade.gd")
const AircraftScript := preload("res://scenes/vehicles/aircraft.gd")
const LiftScript := preload("res://scenes/base/lift_platform.gd")
const JetScript := preload("res://scenes/vehicles/fighter_jet.gd")
const HeliScript := preload("res://scenes/vehicles/helicopter.gd")
const GroundScript := preload("res://scenes/vehicles/ground_vehicle.gd")
const GroundKit := preload("res://scripts/ground_kit.gd")
const GuardScript := preload("res://scenes/base/patrol_guard.gd")
const Fx := preload("res://scripts/fx.gd")
const WaveScript := preload("res://scenes/base/wave_manager.gd")
const GroundsKit := preload("res://scenes/base/grounds_kit.gd")
const WaterKit := preload("res://scripts/water_kit.gd")
const DialoguePanel := preload("res://scenes/ui/dialogue_panel.gd")
const FenceScript := preload("res://scenes/base/perimeter_fence.gd")
const FarColonies := preload("res://scenes/base/far_colonies.gd")
const LandscapeKit := preload("res://scripts/landscape_kit.gd")
const WeatherKit := preload("res://scripts/weather_kit.gd")
const WorldEvents := preload("res://scenes/base/world_events.gd")
const DispatchService := preload("res://scenes/base/dispatch_service.gd")
const CoachService := preload("res://scenes/base/coach_service.gd")
const Layout := preload("res://scripts/station_layout.gd")
const Coast := preload("res://scenes/base/coast.gd")
const Ocean := preload("res://scenes/base/ocean.gd")
const HiveMind := preload("res://scenes/base/hive_mind.gd")
const ExpeditionService := preload("res://scenes/base/expedition_service.gd")
const CoastLife := preload("res://scenes/base/coast_life.gd")
const ReliefKit := preload("res://scripts/relief_kit.gd")
const ColonyLandmarks := preload("res://scenes/base/colony_landmarks.gd")
const RoadFurniture := preload("res://scenes/base/road_furniture.gd")
const GroundDetail := preload("res://scenes/base/ground_detail.gd")
const BarracksBuilding := preload("res://scenes/base/barracks_building.gd")
const CompoundProps := preload("res://scenes/base/compound_props.gd")
const HiveAssault := preload("res://scenes/base/hive_assault.gd")
const AlienEcology := preload("res://scenes/base/alien_ecology.gd")
const ColonyWatch := preload("res://scenes/base/colony_watch.gd")
const CompoundLife := preload("res://scenes/base/compound_life.gd")
const NpcScript := preload("res://scenes/interior/interior_npc.gd")
const NpcNav := preload("res://scripts/npc_nav.gd")
const GameClock := preload("res://scripts/game_clock.gd")
const CrewTalk := preload("res://data/crew_talk.gd")
const ChatterScript := preload("res://scenes/base/radio_chatter.gd")
const AlienNest := preload("res://scenes/base/alien_nest.gd")
const RaidDirector := preload("res://scenes/base/raid_director.gd")
const MarketScript := preload("res://scenes/ui/market.gd")
const TownScript := preload("res://scenes/colonies/colony_town.gd")
const ColonyData := preload("res://data/colony_data.gd")
const TradeSim := preload("res://scripts/trade_sim.gd")
const VegetationKit := preload("res://scripts/vegetation_kit.gd")
const BirdKit := preload("res://scripts/bird_kit.gd")
const AnimalKit := preload("res://scripts/animal_kit.gd")
const RoadKit := preload("res://scenes/base/road_kit.gd")
const TruckScript := preload("res://scenes/vehicles/convoy_truck.gd")

const MAIN_SCENE := "res://scenes/interior/lighthouse_interior.tscn"
const MissionRunner := preload("res://scenes/base/mission_runner.gd")
const SELECT_SCENE := "res://scenes/missions/mission_select.tscn"
const WS := preload("res://scripts/world_scale.gd")
const PLAYER_START := Vector3(0, 1, 24)
## Peaceful visits start at the lighthouse door.
const SILO_POS := Vector3(-10, 0, -60)  # Stage 115: moved off the freight depot (x -62..-22, z 8..42), north of the garden
const DOOR_POS := Vector3(0, 0, 7.8)
const DOOR_RANGE := 6.75
## The fenced perimeter: a ring around the grounds. Ground aliens break it before the tower.
const DAY_LENGTH := 240.0  ## seconds for one full day and night (2 min day + 2 min night)
const FENCE_CENTRE := Vector3(21, 0, 0)
const FENCE_RADIUS := 190.0  # enlarged in stage 70 (was 132) so the compound has room
## Where the runway leaves the fence (left open as a gate).
const RUNWAY_GATE := Vector3(126, 0, -158.35)  # on the fence ring, under the runway deck
## Jets take off from here, heading down the runway (-Z), and land back on it.
const RUNWAY_START := Vector3(126, 16.5, 36)  # y = deck height (GroundsKit.DECK_H x WS.S)
## Gun towers stand on the perimeter, just inside the fence, at these bearings (degrees, atan2(z, x)
## around FENCE_CENTRE). Most useful first: north faces the hive. The runway gate (~304 deg) is skipped.
const TURRET_RING := 178.0
const TURRET_BEARINGS: Array[float] = [270.0, 235.0, 335.0, 200.0, 10.0, 165.0, 45.0, 130.0, 100.0, 75.0, 255.0, 215.0, 350.0, 25.0, 150.0, 115.0]
## The hangar and its launch pad. The jet is boarded from the pad.
const HANGAR_POS := Vector3(24, 0, 25.5)
const PAD_POS := Vector3(24, 0, 13.5)
## One pad per parked aircraft, in a row. Any number may be owned; this many are shown.
## The runway deck's height in the world (GroundsKit.DECK_H x WS.S) and the x of the parking row on it.
const DECK_Y := 16.5
const DECK_PAD_X := 134.0
const PAD_X: Array[float] = [24.0, 45.0, 66.0, 87.0, 108.0, 129.0]
const VEHICLE_ORDER: Array[String] = ["fighter_jet", "interceptor", "helicopter", "gunship"]
const GROUND_ORDER: Array[String] = ["buggy", "armoured_car", "battle_tank"]
const BOARD_DISTANCE := 9.0
## Base health restored when a wave is cleared (endless mode only).
const WAVE_REPAIR := 150

var _hud = null
var _minimap = null
var _barracks = null  # BarracksBuilding
var _dispatch = null  # DispatchService
var _coaches = null  # CoachService
var _events = null  # WorldEvents (untyped: it has its own properties)
var _vehicle_hud = null
var _player = null
var _waves = null
var _craft: Array = []
var _current = null
var _flying := false
var _mounted: StaticBody3D = null
var _silo = null  # MissileSilo
var _expedition = null  # ExpeditionService (free roam only)
var _missile = null  # Missile in flight, or null
## Stage 103: where each tower pad is (index = pad number), its yaw, the empty-pad markers and the towers.
var _pad_spots: Array[Vector3] = []
var _pad_yaws: Array[float] = []
var _pad_markers: Dictionary = {}
var _pad_towers: Dictionary = {}
var _prompt_shown := false
var _talk_layer: CanvasLayer = null
var _talk_panel: Control = null
## True when the player walked out of the lighthouse for a stroll: no waves, free roaming.
var _peaceful := false
var _runner: Node = null
var _chatter: Node = null
var _world: Node = null
var _wrist: Node3D = null
var _bobbers: Array = []
var _fence = null
var _colonies: Array = []
var _trucks: Array = []
var _traffic_t := 0.0
## How far aircraft may roam from the lighthouse (reaches the farthest colony).
const FLIGHT_RADIUS := 25000.0
## How close (flat metres) and how low an aircraft must be to dock with a colony.
const DOCK_RANGE := 520.0
const DOCK_HEIGHT := 180.0
var _t := 0.0
## True when the player chose to defend the base during a mission.
var _attack_mode := false
var _attack_strength := 0
## "gameover", "fell" or "repelled"
var _panel_mode := ""


func _exit_tree() -> void:
	AircraftScript.decks = []
	AircraftScript.runway = {}


func _ready() -> void:
	_peaceful = GameManager.grounds_visit
	GameManager.grounds_visit = false
	_attack_mode = not GameManager.pending_attack.is_empty() and not _peaceful
	if _attack_mode:
		_attack_strength = int(GameManager.pending_attack["strength"])
	elif not _peaceful:
		GameManager.reset_base()
	_build_environment()
	_build_ground()
	var grounds := Node3D.new()
	grounds.scale = Vector3.ONE * WS.S
	add_child(grounds)
	GroundsKit.build(grounds, _bobbers)
	_register_nav()
	var life := CompoundLife.new()
	add_child(life)
	life.setup(grounds, _world, _chatter)
	AircraftScript.decks = GroundsKit.deck_for_world(WS.S)
	AircraftScript.runway = GroundsKit.runway_for_world(WS.S)
	# The open lift up to the runway deck, flush against the deck's west edge.
	var lift: AnimatableBody3D = LiftScript.new()
	add_child(lift)
	lift.setup(Vector3(8.0, 0.5, 8.0), 0.0, DECK_Y)
	lift.global_position = Vector3(107.6, 0.0, (GroundsKit.RUNWAY_Z0 - 8.0) * WS.S)
	_fence = FenceScript.new()
	add_child(_fence)
	_fence.count = 64
	_fence.build(FENCE_CENTRE, FENCE_RADIUS, [RUNWAY_GATE])
	_fence.segment_destroyed.connect(_on_fence_breached)

	var lighthouse := BaseScript.new()
	lighthouse.scale = Vector3.ONE * 2.0 * WS.S  # three times the original size
	add_child(lighthouse)
	_build_turrets()
	_build_silo()
	_build_comrades()
	_build_hangar()
	_build_motor_pool()
	_build_guards()
	_start_patrols()
	_build_traffic()
	_fence.extra_openers = _trucks
	_colonies = FarColonies.build(self, GameManager.fallen_colonies)
	var watch := ColonyWatch.new()
	add_child(watch)
	watch.setup(_colonies, _trucks, _world, _chatter)
	var ecology := AlienEcology.new()
	add_child(ecology)
	ecology.setup(_colonies, _chatter)
	var assault := HiveAssault.new()
	add_child(assault)
	assault.setup(_chatter)
	_events = WorldEvents.new()
	add_child(_events)
	_events.setup(_colonies, _world, _chatter)
	# Colony platforms count as floors for jets and helicopters (cars already ride them).
	for entry in _colonies:
		var cp: Vector3 = entry["pos"]
		AircraftScript.decks.append([Rect2(cp.x - 100.0 * ColonyData.EXT_SCALE, cp.z - 100.0 * ColonyData.EXT_SCALE, 200.0 * ColonyData.EXT_SCALE, 200.0 * ColonyData.EXT_SCALE), ColonyData.platform_top(str(entry["id"]))])
	for craft in _craft:
		craft.arena_radius = FLIGHT_RADIUS
	_tune_lights()

	_hud = HudScript.new()
	add_child(FeedbackScript.new())
	add_child(_hud)
	_minimap = MinimapScript.new()
	_minimap.colonies = _colonies
	_minimap.fence_centre = FENCE_CENTRE
	_minimap.fence_radius = FENCE_RADIUS
	_minimap.blocks = [
		[Vector3(42.0, 0.0, 30.0), Vector2(78.0, 12.0)],
		[Vector3(48.75, 0.0, -33.0), Vector2(84.0, 21.0)],
		[RUNWAY_GATE, Vector2(9.0, 9.0)],
		[Vector3(0.0, 0.0, 0.0), Vector2(15.0, 15.0)],
	]
	_minimap.blocks.append([TradeSim.DEPOT_POS, Vector2(60.0, 51.0)])
	_minimap.traffic = _trucks
	_minimap.markers = _events.markers
	_hud.add_child(_minimap)
	_vehicle_hud = VehicleHud.new()
	_hud.add_child(_vehicle_hud)
	_spawn_player()
	_hud.action_pressed.connect(_on_action_pressed)

	_waves = WaveScript.new()
	_waves.enemy_parent = self
	_waves.spawn_centre = FENCE_CENTRE
	_waves.spawn_radius = FENCE_RADIUS + 16.0
	if _peaceful:
		_waves.running = false
	if _attack_mode:
		_waves.single_wave = true
		_waves.wave_size_override = _attack_strength
	add_child(_waves)

	_hud.back_pressed.connect(_go_back)
	_hud.flight_toggle.connect(_on_flight_toggle)
	_hud.set_flight_states(AircraftScript.settings)
	_hud.panel_choice.connect(_on_panel_choice)
	EventBus.wave_started.connect(_on_wave_started)
	EventBus.wave_cleared.connect(_on_wave_cleared)
	EventBus.core_destroyed.connect(_on_core_destroyed)
	if _peaceful:
		# Free roam: the alien hive in the far north, and raids from it until the last mission.
		add_child(AlienNest.new())
		var raids := RaidDirector.new()
		raids.hud = _hud
		raids.colonies = _colonies
		raids.enemy_parent = self
		var hive_mind := HiveMind.new()
		hive_mind.colonies = _colonies
		hive_mind.enemy_parent = self
		hive_mind.chatter = _chatter
		add_child(hive_mind)
		var exped := ExpeditionService.new()
		exped.colonies = _colonies
		exped.enemy_parent = self
		exped.chatter = _chatter
		add_child(exped)
		_expedition = exped
		var dispatch := DispatchService.new()
		add_child(dispatch)
		dispatch.setup(_colonies, _chatter, _hud, _player)
		dispatch.can_open = func() -> bool: return not _flying and _talk_panel == null
		_dispatch = dispatch
		_barracks = BarracksBuilding.new()
		add_child(_barracks)
		_barracks.setup(_colonies)
		dispatch.in_barracks = func() -> bool: return _player != null and _barracks.inside(_player.global_position)
		raids.dispatch = dispatch
		add_child(raids)
		var props := CompoundProps.new()
		add_child(props)
		props.build()
		var coaches := CoachService.new()
		add_child(coaches)
		coaches.setup(_colonies, _chatter)
		_coaches = coaches
		coaches.rider_exit.connect(_on_coach_exit)
		if _events != null:
			_events.markers.append({"pos": Layout.STATION, "colour": Color(0.3, 0.88, 1.0), "label": "Bus station"})
			_events.markers.append({"pos": Layout.BARRACKS, "colour": Color(0.5, 1.0, 0.6), "label": "Barracks"})
		_hud.show_banner("The grounds. Walk to the door to go back inside.", 3.5)
		Music.set_floor(0.1)
		_resume_dock()
		if GameManager.current_mission_id != "":
			# A mission is running: it is played at its marked site out in the grounds.
			_runner = MissionRunner.new()
			_runner.hud = _hud
			_runner.enemy_parent = self
			_runner.player = _player
			_runner.actor_pos = _actor_position
			add_child(_runner)
	else:
		_hud.show_alert("The lighthouse is under attack!" if _attack_mode else "Defend the lighthouse", 3.0)


var _lod_t := 0.0


## Hides actors that are far from the camera: far fewer draw calls on weak GPUs.
func _update_lod(delta: float) -> void:
	_lod_t -= delta
	if _lod_t > 0.0:
		return
	_lod_t = 0.4
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	FarColonies.update_lod(_colonies, eye)
	for node in get_tree().get_nodes_in_group("allies"):
		(node as Node3D).visible = (node as Node3D).global_position.distance_to(eye) < 82.0 * Quality.detail()
	for node in get_tree().get_nodes_in_group("turrets"):
		(node as Node3D).visible = (node as Node3D).global_position.distance_to(eye) < 230.0 * Quality.detail()
	for craft in _craft:
		if craft == _current:
			craft.visible = true
		else:
			craft.visible = craft.global_position.distance_to(eye) < 135.0 * Quality.detail()


func _process(delta: float) -> void:
	_t += delta
	_update_lod(delta)
	_traffic_t -= delta
	if _traffic_t <= 0.0:
		_traffic_t = 0.1
		_update_traffic()
	for item in _bobbers:
		var node: Node3D = item[0]
		node.position.y = float(item[1]) + sin(_t * 0.8 + float(item[2])) * 0.35
	var wave_line := ""
	if _peaceful:
		wave_line = "Free roam"
		if _runner != null and is_instance_valid(_runner):
			wave_line = _runner.status(_actor_position())
	elif _attack_mode:
		wave_line = "Attackers left: %d" % _waves.enemies_left()
	elif _waves.is_active():
		wave_line = "Wave %d   |   %d left" % [_waves.wave, _waves.enemies_left()]
	else:
		wave_line = "Next wave in %d" % ceili(_waves.seconds_to_next_wave())
	if _flying and _current != null:
		# The cockpit HUD shows the craft's readout; these lines become its objectives.
		var goals: Array = [wave_line]
		var hint := _colony_hint()
		if hint != "":
			goals.append(hint)
		if _peaceful:
			goals.append(_hive_hint())
		goals.append(_home_hint())
		_vehicle_hud.objectives = goals
	_hud.set_status("Base %d/%d   Core %s\n%s" % [
		GameManager.base_health, GameManager.MAX_BASE_HEALTH,
		GameManager.core_text(),
		wave_line,
	])
	_update_prompt()


## Visual layer used only by the ground plane.
const GROUND_LAYER := 4


## Point lights are costly on weak GPUs when the screen-filling ground is lit by all of them.
## Keep the ground sun-lit only, and fade far lights out.
func _tune_lights() -> void:
	for node in find_children("*", "OmniLight3D", true, false):
		var light := node as OmniLight3D
		light.light_cull_mask = 0xFFFFF & ~GROUND_LAYER
		light.distance_fade_enabled = true
		light.distance_fade_begin = 105.0
		light.distance_fade_length = 45.0
	# Patrol guards and ground vehicles are many small meshes: skip drawing them when far away.
	for child in get_children():
		var script: Variant = child.get_script()
		if script == GuardScript or script == GroundScript:
			for geo in child.find_children("*", "GeometryInstance3D", true, false):
				(geo as GeometryInstance3D).visibility_range_end = 110.0


func _build_environment() -> void:
	# Day/night cycle at the base: DAY_LENGTH seconds per full day.
	var world := WorldEnv.new()
	add_child(world)
	_world = world
	world.setup(GameManager.day_time, 1.0 / DAY_LENGTH)
	world.fog_scale = 0.2
	world.follow_game_clock = true
	var weather := WeatherKit.new()
	weather.world = world
	add_child(weather)
	add_child(BirdKit.new())
	var night_life := NightLifeScript.new()
	night_life.world = world
	night_life.centre = FENCE_CENTRE
	night_life.radius = 90.0
	add_child(night_life)
	_chatter = ChatterScript.new()
	add_child(_chatter)
	add_child(ReliefKit.new())
	add_child(LandscapeKit.new())
	add_child(Coast.new())
	add_child(Ocean.new())
	add_child(CoastLife.new())
	add_child(ColonyLandmarks.new())
	var herds := AnimalKit.new()
	herds.fence_centre = FENCE_CENTRE
	herds.fence_radius = FENCE_RADIUS
	herds.keep_clear = [[Vector3(126, 0, -120), 140.0], [Vector3(126, 0, -300), 128.0], [Vector3(126, 0, -450), 110.0], [Vector3(-63, 0, 37.5), 51.0]]
	add_child(herds)
	VegetationKit.build(self, FENCE_CENTRE, FENCE_RADIUS, [[Vector3(126, 0, -120), 140.0], [Vector3(126, 0, -300), 128.0], [Vector3(126, 0, -450), 110.0], [Vector3(-63, 0, 37.5), 51.0]], Quality.detail())


func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.position = Vector3(0, -0.5, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(750, 1, 750)
	shape.shape = box
	ground.add_child(shape)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(90000, 1, 90000)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.36, 0.2)
	box_mesh.material = material
	mesh.mesh = box_mesh
	# The huge ground lives on its own visual layer so point lights skip it (see _tune_lights).
	mesh.layers = GROUND_LAYER
	# The plains themselves (with the river and lake beds dug in) are built by GroundKit; this
	# old box now only supplies the dark floor far below them, in the same green.
	mesh.position = Vector3(0.0, -14.0, 0.0)
	ground.add_child(mesh)
	add_child(ground)
	GroundKit.build(self, GROUND_LAYER)

	# Invisible walls so nobody walks off the map.
	var edge := 285.0
	_add_wall(Vector3(0, 2, -edge), Vector3(edge * 2.0, 4, 1))
	_add_wall(Vector3(0, 2, edge), Vector3(edge * 2.0, 4, 1))
	_add_wall(Vector3(-edge, 2, 0), Vector3(1, 4, edge * 2.0))
	_add_wall(Vector3(edge, 2, 0), Vector3(1, 4, edge * 2.0))


func _add_wall(pos: Vector3, wall_size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = wall_size
	shape.shape = box
	wall.add_child(shape)
	add_child(wall)


func _build_silo() -> void:
	_silo = SiloScript.new()
	_silo.position = SILO_POS
	add_child(_silo)


## Stage 120: "Enter the cave", "Leave the cave" or "Open the chest" when one applies here.
func _expedition_prompt() -> String:
	if _expedition == null or _player == null or _flying or _mounted != null:
		return ""
	return str(_expedition.prompt(_player.global_position))


func _silo_near() -> bool:
	return _silo != null and _player != null and not _flying and _mounted == null and _missile == null and _silo.near(_player.global_position)


## E at the silo: launch, or explain why not. The player's body stays put and the camera rides the missile.
func _launch_missile() -> void:
	if not GameManager.missile_unlocked():
		_hud.show_alert("The silo is locked. Only the Keeper of the Light may launch.", 3.5)
		return
	if not GameManager.missile_ready():
		_hud.show_alert("Reloading. The next missile is ready at dawn.", 3.5)
		return
	GameManager.use_missile()
	_player.remove_from_group("player")
	_player.visible = false
	_player.velocity = Vector3.ZERO
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_missile = MissileScript.new()
	add_child(_missile)
	_missile.finished.connect(_on_missile_finished)
	_silo.open_doors(true)
	_hud.hide_action()
	_hud.show_banner("Missile away. Steer with the mouse.", 3.0)
	_missile.launch(_silo.launch_point(), -_player.global_transform.basis.z)


func _on_missile_finished(impact: Vector3) -> void:
	_missile = null
	_silo.open_doors(false)
	_silo.refresh()
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_player.visible = true
	_player.add_to_group("player")
	_player.camera.make_current()
	if impact.length() < 30.0:
		GameManager.damage_base(80)
		_hud.show_alert("The missile came down on the lighthouse grounds!", 3.5)
	else:
		_hud.show_banner("Missile detonated.", 2.5)


## Stage 117: the passenger gets off the coach, at the station or at a colony's stop.
func _on_coach_exit(colony_id: String, forced: bool) -> void:
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_player.visible = true
	_player.add_to_group("player")
	_player.camera.make_current()
	if colony_id == "" or forced:
		_player.global_position = Layout.COACH_BAY + Vector3(4.0, 1.0, -6.0)
		if forced:
			_hud.show_alert("Recalled to the lighthouse. The base is under attack!", 3.5)
		else:
			_hud.show_banner("Central Station.", 2.5)
		return
	TownScript.pending = colony_id
	GameManager.dock = {"craft": -1, "colony": colony_id, "name": "Coach", "pad": Vector3.INF}
	GameManager.save_game()
	SceneLoader.go("res://scenes/colonies/colony_town.tscn")


func _build_turrets() -> void:
	for i in TURRET_BEARINGS.size():
		var bearing: float = TURRET_BEARINGS[i]
		var spot := Vector3.ZERO
		# Slide along the ring if the first choice is in the water.
		for _try in 12:
			var a := deg_to_rad(bearing)
			spot = FENCE_CENTRE + Vector3(cos(a), 0.0, sin(a)) * TURRET_RING
			if WaterKit.water_depth(spot.x, spot.z, 0.0) <= 0.3:
				break
			bearing += 3.0
		_pad_spots.append(spot)
		_pad_yaws.append(-deg_to_rad(bearing) - PI * 0.5)  # ladder (+Z face) points at the centre
		_place_pad(i)


## Puts a tower on the pad if one has been built there, otherwise a glowing empty-pad marker.
func _place_pad(pad: int) -> void:
	if _pad_markers.has(pad):
		(_pad_markers[pad] as Node).queue_free()
		_pad_markers.erase(pad)
	var level := GameManager.tower_level(pad)
	if level > 0:
		var turret: StaticBody3D = TurretScript.new()
		turret.pad = pad
		turret.level = level
		turret.position = _pad_spots[pad]
		turret.rotation.y = _pad_yaws[pad]
		add_child(turret)
		_pad_towers[pad] = turret
		return
	var marker := Node3D.new()
	marker.position = _pad_spots[pad]
	var plate := CylinderMesh.new()
	plate.top_radius = 3.2
	plate.bottom_radius = 3.4
	plate.height = 0.25
	plate.radial_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.88, 1.0, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.88, 1.0)
	mat.emission_energy_multiplier = 0.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plate.material = mat
	var mesh := MeshInstance3D.new()
	mesh.mesh = plate
	mesh.position.y = 0.12
	marker.add_child(mesh)
	var tag := Label3D.new()
	tag.text = "TOWER PAD"
	tag.font_size = 44
	tag.pixel_size = 0.012
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.6
	tag.modulate = Color(0.5, 0.95, 1.0)
	marker.add_child(tag)
	add_child(marker)
	_pad_markers[pad] = marker


## The empty pad the player stands on, or -1.
func _pad_near() -> int:
	if _player == null or _flying or _mounted != null:
		return -1
	for pad in _pad_markers:
		var spot: Vector3 = _pad_spots[pad]
		var here: Vector3 = _player.global_position
		if Vector2(here.x - spot.x, here.z - spot.z).length() < 4.5:
			return int(pad)
	return -1


func _build_tower_here(pad: int) -> void:
	if GameManager.can_build_tower() and GameManager.build_tower(pad):
		_place_pad(pad)
		GameManager.save_game()
		_hud.show_banner("Gun tower built. Climb the ladder to man it.", 3.0)
		Sfx.play("promote", -6.0)
	else:
		_hud.show_banner("Cannot build: needs a free turret and %d qubits." % GameManager.TOWER_BUILD_COST, 3.0)


func _upgrade_tower_near() -> void:
	var turret := _turret_near()
	if turret == null:
		return
	var pad := int(turret.get("pad"))
	if GameManager.upgrade_tower(pad):
		turret.call("apply_level", GameManager.tower_level(pad))
		GameManager.save_game()
		_hud.show_banner("Tower upgraded to level %d." % GameManager.tower_level(pad), 3.0)
		Sfx.play("promote", -6.0)
	else:
		_hud.show_banner("Cannot upgrade: max level or %d qubits needed." % GameManager.tower_upgrade_cost(pad), 3.0)


func _turret_near() -> StaticBody3D:
	if _player == null or _flying:
		return null
	for node in get_tree().get_nodes_in_group("turrets"):
		var turret := node as StaticBody3D
		if turret != null and turret.has_method("can_mount_from") and turret.can_mount_from(_player.global_position):
			return turret
	return null


func _mount_turret(turret: StaticBody3D) -> void:
	_mounted = turret
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_player.remove_from_group("player")
	_player.visible = false
	_player.velocity = Vector3.ZERO
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = turret.seat_point()
	turret.mount(_player)
	_hud.hide_action()


func _leave_turret() -> void:
	var turret := _mounted
	_mounted = null
	if turret == null:
		return
	turret.dismount()
	_player.global_position = turret.exit_point()
	_player.velocity = Vector3.ZERO
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_player.visible = true
	_player.add_to_group("player")
	_player.camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The player's comrades, stationed in a ring around the lighthouse.
func _build_comrades() -> void:
	var count: int = GameManager.usable_comrades()
	for i in count:
		var angle := TAU * float(i) / maxf(1.0, float(count)) + 0.4
		var comrade: CharacterBody3D = ComradeScript.new()
		comrade.post = Vector3(cos(angle) * 21.0, 0.0, sin(angle) * 21.0)
		comrade.position = comrade.post + Vector3(0.0, 0.1, 0.0)
		add_child(comrade)


# --- Hangar and jet ---

func _build_hangar() -> void:
	# One aircraft per owned vehicle: jets on the runway deck, helicopters on their own helipads.
	var jets := 0
	var helis := 0
	for id in VEHICLE_ORDER:
		if not GameManager.can_use(id):
			continue
		var is_jet := String(AircraftScript.SPECS[id]["kind"]) == "jet"
		for n in int(GameManager.inventory.get(id, 0)):
			if (jets if is_jet else helis) >= PAD_X.size():
				break
			var craft = (JetScript if is_jet else HeliScript).new()
			craft.setup(id)
			add_child(craft)
			craft.park(_pad_position(jets) if is_jet else _heli_pad_position(helis))
			craft.shot_down.connect(_on_craft_shot_down.bind(craft))
			craft.landed.connect(_on_craft_landed.bind(craft))
			_craft.append(craft)
			if is_jet:
				jets += 1
			else:
				helis += 1
	for i in maxi(jets, 1):
		var pad := MeshInstance3D.new()
		var pad_mesh := CylinderMesh.new()
		pad_mesh.top_radius = 5.5
		pad_mesh.bottom_radius = 5.5
		pad_mesh.height = 0.1
		pad_mesh.material = Fx.glow_material(Color(0.3, 0.88, 1.0).darkened(0.55))
		pad.mesh = pad_mesh
		pad.position = _pad_position(i) + Vector3(0.0, 0.05, 0.0)
		add_child(pad)


## Land vehicles wait in the motor pool, one bay each.
func _build_motor_pool() -> void:
	var bay := 0
	for id in GROUND_ORDER:
		if not GameManager.can_use(id):
			continue
		for n in int(GameManager.inventory.get(id, 0)):
			if bay >= GroundsKit.MOTOR_POOL_BAYS:
				return
			var car = GroundScript.new()
			car.setup(id)
			add_child(car)
			car.park(GroundsKit.bay_position(bay) * WS.S)
			car.shot_down.connect(_on_craft_shot_down.bind(car))
			_craft.append(car)
			bay += 1


## Guards on the inside of the fence. Foot guards each walk a beat; guard vehicles drive longer
## beats. Every beat stays clear of the gate (and guards never open it), so the free arc of
## the fence is split between them.
func _build_guards() -> void:
	var gate_angle := atan2(RUNWAY_GATE.z - FENCE_CENTRE.z, RUNWAY_GATE.x - FENCE_CENTRE.x)
	var margin := 0.45
	var free_start := gate_angle + margin
	var free_span := TAU - 2.0 * margin
	var foot := mini(4 + GameManager.rank_index, 8) + (2 if bool(GameManager.npc_flags.get("policy_patrols", false)) else 0)
	var sector := free_span / float(foot)
	for i in foot:
		var guard = GuardScript.new()
		guard.route_centre = FENCE_CENTRE
		guard.route_radius = FENCE_RADIUS - 5.0
		guard.arc_start = free_start + sector * float(i) + sector * 0.1
		guard.arc_end = free_start + sector * float(i + 1) - sector * 0.1
		add_child(guard)
		guard.begin_route()
	# Two armed sentries stand either side of the gate, outside its trigger distance.
	for side in [-1.0, 1.0]:
		var sentry = GuardScript.new()
		sentry.route_centre = FENCE_CENTRE
		sentry.route_radius = FENCE_RADIUS - 5.0
		sentry.arc_start = gate_angle + side * 0.27
		sentry.arc_end = sentry.arc_start
		sentry.face_point = RUNWAY_GATE
		sentry.has_face_point = true
		add_child(sentry)
		sentry.begin_route()
	var cars := mini(2 + floori(float(GameManager.rank_index) / 3.0), 4)
	var car_sector := free_span / float(cars)
	for i in cars:
		var id := "armoured_car" if (i % 2 == 1 and GameManager.rank_index >= 2) else "buggy"
		var car = GroundScript.new()
		car.setup(id)
		add_child(car)
		car.start_guard_route(FENCE_CENTRE, FENCE_RADIUS - 10.0, free_start + car_sector * float(i) + 0.05, free_start + car_sector * float(i + 1) - 0.05)


## Spare aircraft fly laps round the fence: one for every two beyond the first (3 aircraft: 1,
## 5: 2, 7: 3 at most), so the player always has aircraft to board.
func _start_patrols() -> void:
	var air: Array = []
	for craft in _craft:
		if String(craft.spec["kind"]) != "car":
			air.append(craft)
	var total := air.size()
	var count := mini(int(floorf((total - 1) / 2.0)), 3)
	for i in count:
		var craft = air[total - 1 - i]
		craft.start_patrol(FENCE_CENTRE, FENCE_RADIUS + 8.0, TAU * float(i) / float(maxi(count, 1)) + 0.4,
			24.0 + 6.0 * i, i % 2 == 0)


## Trade traffic: tankers, cargo trucks and haulers drive between the colonies and the
## lighthouse depot all day (see scripts/trade_sim.gd). Roads and depot pads are built once;
## the trucks are moved from the shared clock every frame.
func _build_traffic() -> void:
	var routes: Array = []
	var kinds_tint := {"tanker": Color(0.8, 0.35, 0.2), "transport": Color(0.25, 0.5, 0.75), "hauler": Color(0.35, 0.65, 0.35), "plane": Color(0.85, 0.85, 0.9)}
	for i in TradeSim.CONVOYS.size():
		var c: Dictionary = TradeSim.CONVOYS[i]
		if str(c["kind"]) != "plane":
			routes.append(TradeSim.route(i))
		var truck = TruckScript.new()
		truck.setup(str(c["kind"]), str(c["name"]), kinds_tint[str(c["kind"])])
		add_child(truck)
		_trucks.append(truck)
	RoadKit.build(self, routes, TradeSim.DEPOT_POS)
	RoadFurniture.build(self, routes)
	var detail := GroundDetail.new()
	add_child(detail)
	detail.setup(routes)
	_update_traffic()


## Moves every truck to where the clock says it is; far ones are hidden.
func _update_traffic() -> void:
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else Vector3.ZERO
	var t := TradeSim.clock()
	for i in _trucks.size():
		var truck = _trucks[i]
		var s := TradeSim.state(i, t, GameManager.fallen_colonies)
		var pos: Vector3 = s["pos"]
		var plane := str(s["kind"]) == "plane"
		var deck := WaterKit.deck_height(pos.x, pos.z) if not plane else -1000.0
		truck.position = Vector3(pos.x, deck if deck > -100.0 else pos.y + (0.0 if plane else TradeSim.ROAD_Y), pos.z)
		truck.rotation = Vector3(float(s["pitch"]), float(s["yaw"]), 0.0)
		var dist: float = truck.position.distance_to(eye)
		truck.visible = dist < (3500.0 if plane else 2000.0)


func _pad_position(index: int) -> Vector3:
	# Aircraft park on the raised runway deck, in a row along its east edge.
	return Vector3(DECK_PAD_X, DECK_Y, 24.0 - 20.0 * float(index % PAD_X.size()))


## Helicopters stand on their own helipads on the ground, off the runway and taxiway.
func _heli_pad_position(index: int) -> Vector3:
	return GroundsKit.heli_pad(index) * WS.S


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The parked aircraft the player could board right now, or null.
func _nearest_craft(max_distance: float = BOARD_DISTANCE):
	var best = null
	var best_distance := max_distance
	for craft in _craft:
		if not craft.can_board():
			continue
		var d := _flat_distance(_player.global_position, craft.global_position)
		if d <= best_distance:
			best_distance = d
			best = craft
	return best


## Stage 86: tell the people of the compound where the buildings, shelters and favourite places are.
func _register_nav() -> void:
	NpcNav.reset()
	NpcNav.raid_until = 0.0
	NpcNav.add_circle(Vector3.ZERO, 8.5)  # the lighthouse
	NpcNav.add_box(Layout.BARRACKS + Vector3(0.0, 0.0, -9.0), 18.5, 7.5)
	NpcNav.add_box(Layout.STATION + Vector3(0.0, 0.0, -2.0), 10.0, 6.0)
	var tower: Vector3 = GroundsKit.TOWER_POS * WS.S
	NpcNav.add_box(tower, 8.5, 8.5)
	# Where to run when a raid or a storm hits: under the lighthouse, the barracks front, the station.
	NpcNav.add_shelter(Vector3(0.0, 0.0, 10.0))
	NpcNav.add_shelter(Layout.BARRACKS + Vector3(0.0, 0.0, 4.0))
	NpcNav.add_shelter(Layout.COACH_BAY + Vector3(0.0, 0.0, 3.0))
	# Places people walk to on their own errands.
	NpcNav.add_poi("bus station", Layout.COACH_BAY + Vector3(4.0, 0.0, 4.0))
	NpcNav.add_poi("barracks", Layout.BARRACKS + Vector3(-6.0, 0.0, 6.0))
	NpcNav.add_poi("lighthouse steps", Vector3(5.0, 0.0, 12.0))
	NpcNav.add_poi("control tower", tower + Vector3(-13.0, 0.0, 0.0))
	NpcNav.add_poi("garden", Vector3(-24.0, 0.0, -26.0) * WS.S)
	NpcNav.add_poi("fuel depot", Vector3(45.0, 0.0, 43.5) * WS.S + Vector3(-6.0, 0.0, 0.0))


## Whoever is within reach of the player and not busy running for cover.
func _crew_target(p: Vector3) -> Dictionary:
	var npc: Node3D = NpcScript.pick_talk(p, 3.4)
	if npc == null:
		return {}
	var who := str(npc.get("display_name")).get_slice(" (", 0)
	return {"kind": "talk", "index": -1, "npc": npc, "name": who, "text": "Talk to %s" % who}


## What the player can do in the control tower right now: ride a lift or talk to someone. {} if nothing.
func _tower_target() -> Dictionary:
	if not _peaceful or _flying or _player == null:
		return {}
	var p: Vector3 = _player.global_position
	var rel := p - GroundsKit.TOWER_POS * WS.S
	if absf(rel.x) > 30.0 or absf(rel.z) > 30.0:
		return _crew_target(p)
	var up := rel.y > GroundsKit.TOWER_H - 3.0
	var lift: Vector3 = GroundsKit.TOWER_LIFT_CAB if up else GroundsKit.TOWER_LIFT_LOBBY
	if (up or rel.y < 5.0) and Vector2(rel.x - lift.x, rel.z - lift.z).length() < 2.4:
		return {"kind": "down" if up else "up", "text": "Ride down to the ground" if up else "Ride up to the control room"}
	var best := -1
	var best_d := 3.2
	for i in GroundsKit.tower_people.size():
		var node: Node3D = GroundsKit.tower_people[i]["node"]
		var d := Vector2(node.global_position.x - p.x, node.global_position.z - p.z).length()
		var same_level := absf(node.global_position.y - p.y) < 4.0
		node.set_hold(same_level and d < best_d + 1.0, p)
		if same_level and d < best_d:
			best_d = d
			best = i
	if best >= 0:
		return {"kind": "talk", "index": best, "text": "Talk to %s" % GroundsKit.tower_people[best]["name"]}
	return _crew_target(p)


func _tower_do(target: Dictionary) -> void:
	var base: Vector3 = GroundsKit.TOWER_POS * WS.S
	match str(target["kind"]):
		"up":
			_player.global_position = base + Vector3(4.0, GroundsKit.TOWER_H + 0.4, 3.5)
			_player.velocity = Vector3.ZERO
			_hud.show_banner("Flight control room", 2.0)
		"down":
			_player.global_position = base + Vector3(0.8, 0.4, 0.0)
			_player.velocity = Vector3.ZERO
		"talk":
			var person: Dictionary
			if target.has("npc"):
				var crew_node: Node3D = target["npc"]
				person = {"node": crew_node, "name": str(target["name"]), "role": "", "talk_id": str(crew_node.get("person_id"))}
				CrewTalk.speaker = str(target["name"])
				CrewTalk.doing = str(crew_node.call("status_line"))
			else:
				person = GroundsKit.tower_people[int(target["index"])]
			_open_talk(person)


## The same conversation screen as in the lighthouse, on top of the grounds.
func _open_talk(person: Dictionary) -> void:
	Sfx.play("click")
	person["node"].face(_player.global_position)
	if _talk_layer == null:
		_talk_layer = CanvasLayer.new()
		_talk_layer.layer = 30
		add_child(_talk_layer)
	_talk_panel = DialoguePanel.create(str(person.get("talk_id", "tw_" + str(person["role"]))))
	_talk_panel.closed.connect(_close_talk)
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud.hide_action()
	_prompt_shown = false
	_talk_layer.add_child(_talk_panel)


func _close_talk() -> void:
	_talk_panel = null
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _near_door() -> bool:
	return _peaceful and not _flying and _player != null and _flat_distance(_player.global_position, DOOR_POS) <= DOOR_RANGE


## "Nearest colony: Ashgrove 1.2 km NE" for the flight status line.
func _colony_hint() -> String:
	if _colonies.is_empty() or _current == null:
		return ""
	var found := FarColonies.nearest(_colonies, _current.global_position)
	if found.is_empty():
		return ""
	var entry: Dictionary = found["entry"]
	var distance: float = found["distance"]
	var where := "%d m" % int(distance) if distance < 1000.0 else "%.1f km" % (distance / 1000.0)
	return "Nearest colony: %s  %s %s%s" % [entry["name"], where, FarColonies.compass(_current.global_position, entry["pos"]), "  (lost)" if entry["fallen"] else ""]


## "Alien hive: 10.0 km N" until the last mission is done.
func _hive_hint() -> String:
	if AlienNest.defeated():
		return "Alien hive: silent"
	var here: Vector3 = _current.global_position
	var distance := _flat_distance(here, AlienNest.POS)
	var where := "%d m" % int(distance) if distance < 1000.0 else "%.1f km" % (distance / 1000.0)
	return "Alien hive: %s %s" % [where, FarColonies.compass(here, AlienNest.POS)]


## "Home: 3.2 km SW   heading NE" for the flight status line, so the lighthouse is never lost.
func _home_hint() -> String:
	var here: Vector3 = _current.global_position
	var distance := _flat_distance(here, Vector3.ZERO)
	var where := "%d m" % int(distance) if distance < 1000.0 else "%.1f km" % (distance / 1000.0)
	var forward: Vector3 = -_current.global_transform.basis.z
	var bearing := fposmod(rad_to_deg(atan2(forward.x, -forward.z)), 360.0)
	var names := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	return "Home: %s %s   heading %s (%d deg)" % [where, FarColonies.compass(here, Vector3.ZERO), names[int(round(bearing / 45.0)) % 8], int(bearing)]


## The colony an aircraft is close and low enough to dock with, or {}.
func _colony_near() -> Dictionary:
	if not _flying or _current == null or _colonies.is_empty():
		return {}
	var pos: Vector3 = _current.global_position
	var found := FarColonies.nearest(_colonies, pos)
	if found.is_empty() or float(found["distance"]) > DOCK_RANGE:
		return {}
	var entry: Dictionary = found["entry"]
	if pos.y - FarColonies.platform_top(str(entry["id"])) > DOCK_HEIGHT:
		return {}
	return entry


func _update_prompt() -> void:
	if _coaches != null and _coaches.riding():
		_hud.hide_action()
		_prompt_shown = false
		return
	if _talk_panel != null or _missile != null:
		if _missile != null:
			_hud.hide_action()
		_prompt_shown = false
		return
	var turret_here := _turret_near() if _mounted == null else null
	var pad_here := _pad_near()
	var silo_here := _silo_near()
	var exped_text := _expedition_prompt()
	if _craft.is_empty() and not _peaceful and turret_here == null and _mounted == null and pad_here < 0 and not silo_here:
		return
	var text := ""
	if _mounted != null:
		text = "Leave the turret [%s]" % Keybinds.label("use")
		_hud.hide_action()
		_prompt_shown = true
		return
	if turret_here != null and not _flying:
		text = "Man the turret [%s]" % Keybinds.label("use")
		var tower_pad := int(turret_here.get("pad"))
		if GameManager.tower_level(tower_pad) < GameManager.TOWER_MAX_LEVEL:
			text += "    Upgrade to level %d, %d qubits [%s]" % [GameManager.tower_level(tower_pad) + 1, GameManager.tower_upgrade_cost(tower_pad), Keybinds.label("tower_upgrade")]
	elif pad_here >= 0:
		text = "Build a gun tower here, %d qubits [%s]" % [GameManager.TOWER_BUILD_COST, Keybinds.label("use")]
		if not GameManager.can_build_tower():
			text = "Tower pad: you need a free turret (Market, or a higher rank for more slots)"
	elif silo_here:
		if GameManager.missile_ready():
			text = "Launch the missile [%s]" % Keybinds.label("use")
		else:
			text = "Missile silo: %s" % GameManager.missile_status()
	elif exped_text != "":
		text = "%s [%s]" % [exped_text, Keybinds.label("use")]
	elif _near_door():
		text = "Enter the lighthouse [%s]" % Keybinds.label("use")
	elif _flying and _current != null:
		var colony := _colony_near()
		if not colony.is_empty():
			text = "Visit %s [%s]" % [colony["name"], Keybinds.label("use")]
		elif _current.can_exit():
			text = "Leave the %s [%s]" % [_current.display_name.to_lower(), Keybinds.label("use")]
		elif _current.can_autoland():
			text = "Auto-land [%s]" % Keybinds.label("use")
		_hud.show_flight_bar(2)
	else:
		var tower := _tower_target()
		if _barracks != null and _player != null and _barracks.near_table(_player.global_position):
			text = "Command table: direct the soldiers [%s]" % Keybinds.label("use")
			_hud.show_flight_bar(0)
		elif _coaches != null and _player != null and not _coaches.ride_offer(_player.global_position).is_empty():
			text = "Board the coach to %s [%s]" % [_coaches.ride_offer(_player.global_position)["name"], Keybinds.label("use")]
			_hud.show_flight_bar(0)
		elif _coaches != null and _player != null and _coaches.call_offer(_player.global_position):
			text = "Call the coach to the station [%s]" % Keybinds.label("use")
			_hud.show_flight_bar(0)
		elif not tower.is_empty():
			text = "%s [%s]" % [tower["text"], Keybinds.label("use")]
			_hud.show_flight_bar(0)
		else:
			var near = _nearest_craft()
			if near != null:
				text = "Board the %s [%s]" % [near.display_name.to_lower(), Keybinds.label("use")]
			_hud.show_flight_bar(1 if _nearest_craft(BOARD_DISTANCE * 3.0) != null else 0)
	if text != "":
		_hud.show_action(text)
	else:
		_hud.hide_action()
	_prompt_shown = text != ""


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _talk_panel != null:
		return
	var code := int(key.keycode)
	if Keybinds.matches(code, "use"):
		if _prompt_shown:
			_on_action_pressed()
	elif Keybinds.matches(code, "tower_upgrade"):
		_upgrade_tower_near()
	elif Keybinds.matches(code, "assist"):
		_on_flight_toggle("assist")
	elif Keybinds.matches(code, "land"):
		_on_flight_toggle("land")
	elif Keybinds.matches(code, "launch"):
		_on_flight_toggle("launch")


func _on_flight_toggle(which: String) -> void:
	AircraftScript.toggle(which)
	_hud.set_flight_states(AircraftScript.settings)


func _on_action_pressed() -> void:
	if _missile != null:
		return
	if _mounted != null:
		_leave_turret()
		return
	if not _prompt_shown:
		return
	var turret_here := _turret_near()
	if turret_here != null:
		_mount_turret(turret_here)
		return
	var pad_here := _pad_near()
	if pad_here >= 0:
		_build_tower_here(pad_here)
		return
	if _silo_near():
		_launch_missile()
		return
	if _expedition_prompt() != "" and _expedition.act(_player):
		return
	if _near_door():
		GameManager.raid = {}
		GameManager.save_game()
		SceneLoader.go(MAIN_SCENE)
		return
	if _flying and _current != null:
		var colony := _colony_near()
		if not colony.is_empty():
			if bool(colony["fallen"]):
				_hud.show_alert("%s is silent. Win missions to retake it." % colony["name"], 3.0)
			else:
				TownScript.pending = str(colony["id"])
				GameManager.dock = {"craft": _craft.find(_current), "colony": str(colony["id"]),
					"name": _current.display_name, "pad": Vector3.INF}
				GameManager.save_game()
				SceneLoader.go("res://scenes/colonies/colony_town.tscn")
			return
		if _current.can_exit():
			_exit_craft()
		elif _current.can_autoland():
			_current.start_autoland()
			_hud.hide_action()
	elif not _flying:
		if _barracks != null and _player != null and _barracks.near_table(_player.global_position):
			_dispatch.open_board()
			return
		if _coaches != null and _player != null:
			var ride: Dictionary = _coaches.ride_offer(_player.global_position)
			if not ride.is_empty():
				# Stage 117: board as a passenger; the body stays here, hidden, like on a turret.
				_player.remove_from_group("player")
				_player.visible = false
				_player.velocity = Vector3.ZERO
				_player.process_mode = Node.PROCESS_MODE_DISABLED
				_hud.hide_action()
				_coaches.board(_player)
				_hud.show_banner("You are on the coach.", 2.5)
				return
			if _coaches.call_offer(_player.global_position):
				_coaches.call_coach()
				_hud.show_banner("The coach is on its way.", 2.5)
				return
		var tower := _tower_target()
		if not tower.is_empty():
			_tower_do(tower)
			return
		var near = _nearest_craft()
		if near != null:
			_board(near)


## The player steps into the aircraft. Aliens stop seeing the player while it is up.
## Back from a colony: climb into the craft that flew there, on the colony's pad.
func _resume_dock() -> void:
	var dock: Dictionary = GameManager.dock
	GameManager.dock = {}
	if dock.is_empty():
		return
	if str(dock.get("name", "")) == "Coach":
		# Stage 117: back from a colony by coach (this branch used to be unreachable): step
		# off at the bus station.
		if _player != null:
			_player.global_position = Layout.COACH_BAY + Vector3(4.0, 1.0, -6.0)
		return
	if dock.get("pad", Vector3.INF) == Vector3.INF:
		return
	var index := int(dock["craft"])
	if index < 0 or index >= _craft.size():
		return
	var colony := {}
	for entry in _colonies:
		if str(entry["id"]) == str(dock["colony"]):
			colony = entry
	if colony.is_empty():
		return
	var craft = _craft[index]
	var cpos: Vector3 = colony["pos"]
	var offset: Vector3 = dock["pad"]
	var pad := Vector3(cpos.x + offset.x * ColonyData.EXT_SCALE, ColonyData.platform_top(str(colony["id"])), cpos.z + offset.z * ColonyData.EXT_SCALE)
	var outward := Vector3(offset.x, 0.0, offset.z).normalized()
	_board(craft, pad, outward)


func _board(craft, launch_pad := Vector3.INF, launch_dir := Vector3.ZERO) -> void:
	if WeatherKit.storm > 0.5 and String(craft.spec["kind"]) != "car" and launch_pad == Vector3.INF and not bool(craft.get_meta("parked_away", false)):
		_hud.show_banner("Storm warning: aircraft are grounded until it passes", 3.0)
		return
	_flying = true
	_current = craft
	# Armoured car and tank: the mouse swings the turret, so it is captured while driving.
	var gunner: bool = String(craft.spec["kind"]) == "car" and (craft.item_id == "armoured_car" or craft.item_id == "battle_tank")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if gunner else Input.MOUSE_MODE_VISIBLE
	_player.remove_from_group("player")
	_player.visible = false
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	craft.touch = _hud.touch
	var pad: Vector3 = craft.home_pad
	craft.set_meta("hangar_pad", pad)
	if String(craft.spec["kind"]) == "jet":
		# Jets use the runway: they are on it already when the engines start.
		pad = RUNWAY_START
		craft.launch_dir = Vector3(0.0, 0.0, -1.0)
	if launch_pad != Vector3.INF:
		# Leaving a colony: lift off from its pad; home is still the lighthouse.
		var home := pad
		craft.return_pad = home
		craft.take_off(launch_pad)
		if String(craft.spec["kind"]) == "jet":
			# No catapult on a colony pad: leave already flying, outward over the rim.
			craft.global_position = launch_pad + Vector3(0.0, 30.0, 0.0)
			craft.rotation = Vector3(0.0, atan2(-launch_dir.x, -launch_dir.z), 0.0)
			craft.vel = launch_dir * 80.0
			craft.throttle = 0.7
			craft.phase = "flying"
			craft._airborne = true
			craft._has_flown = true
	elif bool(craft.get_meta("parked_away", false)):
		# Get back into a car you left out in the grounds, where it stands.
		var yaw: float = craft.rotation.y
		craft.return_pad = pad
		craft.take_off(craft.global_position - Vector3(0.0, craft.GROUND_Y, 0.0))
		craft.rotation.y = yaw
		craft.set_meta("parked_away", false)
	else:
		craft.take_off(pad)
	if _chatter != null:
		_chatter.takeoff(craft)
	_hud.set_aircraft_mode(true)
	_wrist_on(false)
	_minimap.dock("bottom")
	_minimap.set_craft(craft)
	_vehicle_hud.set_craft(craft)
	_hud.hide_action()
	if String(craft.spec["kind"]) == "car":
		_hud.show_banner("%s: %s accelerate, %s brake / reverse, %s/%s steer, %s fire" % [craft.display_name, Keybinds.label("forward"), Keybinds.label("back"), Keybinds.label("left"), Keybinds.label("right"), Keybinds.label("fire")], 3.5)
	elif String(craft.spec["kind"]) == "jet":
		_hud.show_banner("%s: W throttle, S brake, A/D turn, arrows pitch, T assist, L auto-land" % craft.display_name, 3.5)
	else:
		_hud.show_banner("%s: W climb, S descend, B brake, A/D turn, arrows tilt, T assist, L auto-land" % craft.display_name, 3.5)


func _on_fence_breached(alive: int, total: int) -> void:
	if _hud != null:
		_hud.show_alert("Fence breached! %d of %d sections standing" % [alive, total], 3.0)


func _on_craft_shot_down(craft) -> void:
	if craft != _current:
		return
	_exit_craft()
	_hud.show_banner("Shot down! The %s needs %s of repairs" % [craft.display_name.to_lower(), GameClock.span(craft.REPAIR_TIME)], 3.0)


func _on_craft_landed(info: Dictionary, craft) -> void:
	if craft != _current:
		return
	var quality := String(info["quality"])
	if _chatter != null:
		_chatter.landing(quality, craft)
	if quality == "rough":
		_hud.show_banner("Rough landing: -%d hull" % int(info["damage"]), 2.5)
	elif quality == "crash":
		_hud.show_banner("CRASH LANDING: -%d hull" % int(info["damage"]), 3.0)
	elif quality == "smooth":
		_hud.show_banner("Smooth landing", 1.5)
	if bool(info["auto_exit"]):
		_exit_craft()


func _exit_craft() -> void:
	var craft = _current
	if craft == null:
		return
	var pad: Vector3 = craft.get_meta("hangar_pad", craft.home_pad)
	var drive_stop: Vector3 = craft.global_position
	var drive_side: Vector3 = craft.global_transform.basis.x
	# A car left far from its bay stays exactly where it is, so you can get back in.
	var away: bool = String(craft.spec["kind"]) == "car" and _flat_distance(drive_stop, pad) > 14.0
	craft.set_meta("parked_away", away)
	var result: Dictionary = craft.park(pad, away)
	_flying = false
	_current = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if String(craft.spec["kind"]) == "car":
		# Step out beside the vehicle where it stopped; it drives itself back to its bay.
		_player.global_position = drive_stop - drive_side * 3.0 + Vector3(0.0, 0.1, 0.0)
	else:
		_player.global_position = pad + Vector3(-6.75, 0.1, 0.0)
	_player.velocity = Vector3.ZERO
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_player.visible = true
	_player.add_to_group("player")
	_player.camera.make_current()
	_hud.set_aircraft_mode(false)
	_minimap.dock("top")
	_minimap.set_craft(_player)
	_wrist_on(true)
	_vehicle_hud.set_craft(null)
	_hud.hide_action()
	var cost := int(result["cost"])
	if cost > 0 and bool(result["paid"]):
		_hud.show_banner("Landing damage repaired: -%d qubits" % cost, 3.0)
	elif cost > 0:
		_hud.show_banner("Not enough qubits for repairs (%d). The %s is grounded for %s" % [cost, craft.display_name.to_lower(), GameClock.span(craft.repair_left)], 4.0)
	else:
		_hud.show_banner("Landed", 1.5)


## Stage 118: the wrist map is gone (its slab covered the screen). The HUD minimap is shown on
## foot (docked at the top) and in vehicles (docked at the bottom) again.
func _wrist_on(on: bool) -> void:
	if _wrist != null:
		_wrist.call("set_active", false, _player)
		_wrist.queue_free()
		_wrist = null
	if on:
		_minimap.visible = true


func _spawn_player() -> void:
	_player = PlayerScene.instantiate()
	_player.rescue_floor = true
	_player.position = DOOR_POS + Vector3(0, 1, 3.75) if _peaceful else PLAYER_START
	if _peaceful:
		_player.rotation.y = PI  # face away from the door
	_player.touch = _hud.touch
	add_child(_player)
	_player.camera.far = 34000.0
	_hud.bind_player(_player)
	_minimap.dock("top")
	_minimap.set_craft(_player)
	_wrist_on(true)
	_hud.set_status_top(204.0)
	_player.died.connect(_on_player_died)


## Where you are: in the craft you fly, otherwise on foot.
func _actor_position() -> Vector3:
	if _flying and _current != null:
		return _current.global_position
	return _player.global_position


func _on_player_died() -> void:
	_player.global_position = DOOR_POS + Vector3(0, 1, 3.75) if _peaceful else PLAYER_START
	_player.reset()
	_hud.show_banner("You were downed. Back in the fight.", 2.0)


func _on_wave_started(wave: int) -> void:
	if not _attack_mode:
		_hud.show_banner("Wave %d" % wave, 2.0)


func _on_wave_cleared(wave: int) -> void:
	if _attack_mode:
		_on_attack_repelled()
		return
	GameManager.repair_base(WAVE_REPAIR)
	_hud.show_banner("Wave %d cleared. Base repaired." % wave, 2.5)


func _on_attack_repelled() -> void:
	var points := GameManager.DEFEND_POINTS_BASE + _attack_strength * 2
	GameManager.add_points(points)
	GameManager.pending_attack = {}
	GameManager.save_game()
	_panel_mode = "repelled"
	get_tree().paused = true
	_hud.show_panel("ATTACK REPELLED\n+%d points\nBase %d/%d" % [points, GameManager.base_health, GameManager.MAX_BASE_HEALTH],
		["Back to missions", "Main menu"])


func _on_core_destroyed() -> void:
	_waves.running = false
	get_tree().paused = true
	if _attack_mode:
		_panel_mode = "fell"
		_hud.show_panel("GAME OVER\nThe power core has been destroyed.", ["Rebuild the lighthouse", "Main menu"])
	else:
		_panel_mode = "gameover"
		var survived := maxi(0, _waves.wave - 1)
		_hud.show_panel("GAME OVER\nThe power core has been destroyed.\nWaves survived: %d" % survived, ["Try again", "Back to menu"])


func _on_panel_choice(index: int) -> void:
	get_tree().paused = false
	match _panel_mode:
		"gameover":
			if index == 0:
				get_tree().reload_current_scene()
			else:
				SceneLoader.go(MAIN_SCENE)
		"fell":
			GameManager.reset_base()
			GameManager.pending_attack = {}
			GameManager.save_game()
			SceneLoader.go(SELECT_SCENE if index == 0 else MAIN_SCENE)
		"repelled":
			SceneLoader.go(SELECT_SCENE if index == 0 else MAIN_SCENE)


func _go_back() -> void:
	get_tree().paused = false
	if _attack_mode:
		GameManager.pending_attack = {}
		SceneLoader.go(SELECT_SCENE)
	else:
		SceneLoader.go(MAIN_SCENE)
