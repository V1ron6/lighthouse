extends Node
## A mission played in the real grounds. Each mission has a marked site out in the world (a gold
## beacon and ring); fly or drive there, and the mission runs while you are inside the ring.
## Types: eliminate, survive, hunt, boss, and (Stage 99) rescue, retrieve, nest, defend
## (see data/mission_data.gd). Missions may carry modifiers, a time limit and bonus goals (flawless, swift).
##
## The base may still be attacked while you are out. The game pauses and you pick: defend the base
## (mission lost) or carry on (the base fends for itself and you lose rank points).
## Progress survives a trip into a colony or the lighthouse and back.

const ScoutScript := preload("res://scenes/enemies/scout.gd")
const SoldierScript := preload("res://scenes/enemies/soldier.gd")
const HeavyScript := preload("res://scenes/enemies/heavy.gd")
const FlyerScript := preload("res://scenes/enemies/flyer.gd")
const MothershipScript := preload("res://scenes/enemies/mothership.gd")
const Builder := preload("res://scripts/level_builder.gd")
const MissionData := preload("res://data/mission_data.gd")
const MissionSite := preload("res://scripts/mission_site.gd")
const FarColonies := preload("res://scenes/base/far_colonies.gd")
const PodScript := preload("res://scenes/missions/survivor_pod.gd")
const CrateScript := preload("res://scenes/missions/cargo_crate.gd")
const NestScript := preload("res://scenes/missions/hive_nest.gd")
const RelayScript := preload("res://scenes/missions/relay_generator.gd")
const HealthPickup := preload("res://scenes/pickups/health_pickup.gd")

const SELECT_SCENE := "res://scenes/missions/mission_select.tscn"
const BASE_SCENE := "res://scenes/base/base_defence.tscn"
const GOLD := Color(1.0, 0.8, 0.3)
## Inside this ring the mission runs.
const ZONE_R := 75.0
const SPAWN_DISTANCE := 32.0
## Mission aliens far from the site are removed, so a horde never follows you home.
const FREE_DISTANCE := 320.0
const BOSS_WAKE_DISTANCE := 600.0

var hud = null
var enemy_parent: Node3D = null
var player = null
## Returns where you are right now (on foot, or the craft you fly).
var actor_pos: Callable

var _mission: Dictionary = {}
var _site := Vector3.ZERO
var _kills := 0
var _target_kills := 0
var _boss = null
var _elapsed := 0.0
var _attack_time := -1.0
var _attack_pending := false
var _spawn_timer := 0.0
var _ended := false
## "attack", "result" or "fell"
var _mode := ""
var _summary: Dictionary = {}
var _in_zone := false
var _on_foot := false
var _told := false
var _freed := false
## Stage 99: objectives done (rescued / collected / nests), modifiers, bonus tracking, events.
var _done := 0
var _mods: Array = []
var _time_limit := 0.0
var _damaged := false
var _last_health := -1
var _event_t := 45.0
var _relay = null


func _ready() -> void:
	_mission = MissionData.get_mission(GameManager.current_mission_id)
	if _mission.is_empty():
		queue_free()
		return
	_site = MissionSite.position_of(str(_mission["id"]))
	_build_site()
	var saved: Dictionary = GameManager.mission_progress
	if str(saved.get("id", "")) == str(_mission["id"]):
		_kills = int(saved.get("kills", 0))
		_target_kills = int(saved.get("target", 0))
		_elapsed = float(saved.get("elapsed", 0.0))
		_attack_time = float(saved.get("attack_time", -1.0))
		_attack_pending = bool(saved.get("attack_pending", false))
		_done = int(saved.get("done", 0))
		_mods = saved.get("mods", []) as Array
		_damaged = bool(saved.get("damaged", false))
		_event_t = float(saved.get("event_t", 45.0))
	else:
		if randf() < float(_mission["attack_chance"]):
			_attack_time = float(_mission["attack_after"]) + randf_range(-5.0, 5.0)
			_attack_pending = true
		_mods = (_mission.get("mods", []) as Array).duplicate()
		_roll_modifier()
	if saved.is_empty():
		GameManager.broadcast("start_" + String(_mission["id"]))
	_time_limit = float(_mission.get("time_limit", 0.0))
	if _mods.has("blitz") and _time_limit <= 0.0:
		_time_limit = MissionData.par_time(_mission) * 1.15
	_spawn_objectives()
	hud.panel_choice.connect(_on_panel_choice)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	if player != null:
		player.died.connect(_on_player_died)
		player.health_changed.connect(_on_player_health)
	hud.show_banner("%s: head for the gold beacon%s" % [String(_mission["name"]), _mods_text()], 4.5)


## A new mission may roll one random modifier (never on the boss fight).
func _roll_modifier() -> void:
	if String(_mission["type"]) == "boss" or not _mods.is_empty() or randf() > 0.4:
		return
	var picks: Array = ["swarm", "ambush", "elite", "supply"]
	if MissionData.par_time(_mission) > 0.0 and _time_limit <= 0.0:
		picks.append("blitz")
	_mods.append(picks[randi() % picks.size()])


func _mods_text() -> String:
	if _mods.is_empty():
		return ""
	var names: Array[String] = []
	for id in _mods:
		names.append(str(MissionData.MODS[id][0]))
	return "  [" + ", ".join(names) + "]"


func _mod_multiplier() -> float:
	var total := 1.0
	for id in _mods:
		total *= float(MissionData.MODS[id][1])
	return total


func _on_player_health(current: int, _maximum: int) -> void:
	if _last_health >= 0 and current < _last_health:
		_damaged = true
	_last_health = current


## Survivors, crates, nests or the relay, placed on a ring inside the site. Resumed missions only
## place what is still left.
func _spawn_objectives() -> void:
	var type := String(_mission["type"])
	if not ["rescue", "retrieve", "nest", "defend"].has(type):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(_mission["id"])) + 5
	var goal := int(_mission["goal"])
	if type == "defend":
		_relay = RelayScript.new()
		_relay.position = _site + Vector3(6.0, 0.0, 6.0)
		_relay.destroyed.connect(_on_relay_destroyed)
		enemy_parent.add_child(_relay)
		return
	for i in goal:
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(18.0, 58.0)
		if i < _done:
			continue
		var spot := _site + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		match type:
			"rescue":
				var pod = PodScript.new()
				pod.position = spot
				pod.rescued.connect(_on_pod_rescued)
				enemy_parent.add_child(pod)
			"retrieve":
				var crate = CrateScript.new()
				crate.position = spot
				crate.collected.connect(_on_crate_collected)
				enemy_parent.add_child(crate)
			"nest":
				var nest = NestScript.new()
				nest.max_health = 200 + 90 * int(_mission["risk"])
				nest.position = spot
				nest.spawner = _spawn_near
				nest.destroyed.connect(_on_nest_destroyed)
				enemy_parent.add_child(nest)


func _on_pod_rescued(survivor_name: String) -> void:
	EventBus.survivor_rescued.emit(survivor_name)
	hud.show_banner("%s is free." % survivor_name, 2.0)
	_objective_done()


func _on_crate_collected() -> void:
	hud.show_banner("Crate secured.", 1.5)
	_objective_done()


func _on_nest_destroyed() -> void:
	GameManager.add_gadget("grenade", 1)
	hud.show_banner("Nest destroyed. Alien tech salvaged: +1 grenade.", 2.5)
	_objective_done()


func _objective_done() -> void:
	if _ended:
		return
	_done += 1
	if _done >= int(_mission["goal"]):
		_complete()


func _on_relay_destroyed() -> void:
	_fail("The relay was destroyed.")


func _exit_tree() -> void:
	if _mission.is_empty():
		return
	if not _ended and GameManager.current_mission_id == str(_mission["id"]):
		GameManager.mission_progress = {"id": str(_mission["id"]), "kills": _kills, "target": _target_kills,
			"elapsed": _elapsed, "attack_time": _attack_time, "attack_pending": _attack_pending,
			"done": _done, "mods": _mods, "damaged": _damaged, "event_t": _event_t}
	else:
		GameManager.mission_progress = {}


## The beacon, the ring on the ground and some cover.
func _build_site() -> void:
	var holder := Node3D.new()
	holder.position = _site
	enemy_parent.add_child(holder)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.3)
	glow.emission_enabled = true
	glow.emission = GOLD
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	var column := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 2.5
	cylinder.bottom_radius = 2.5
	cylinder.height = 700.0
	cylinder.radial_segments = 8
	column.mesh = cylinder
	column.material_override = glow
	column.position.y = 350.0
	column.visibility_range_end = 0.0
	holder.add_child(column)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = ZONE_R - 1.2
	torus.outer_radius = ZONE_R
	torus.rings = 24
	torus.ring_segments = 4
	ring.mesh = torus
	ring.material_override = glow
	ring.position.y = 0.3
	ring.scale = Vector3(1.0, 0.3, 1.0)
	holder.add_child(ring)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(_mission["id"]))
	for i in 12:
		var pos := Vector3(rng.randf_range(-40, 40), 0.0, rng.randf_range(-40, 40))
		if pos.length() < 6.0:
			continue
		var size := Vector3(rng.randf_range(2, 5), rng.randf_range(1.2, 2.5), rng.randf_range(1, 3))
		pos.y = size.y / 2.0
		Builder.add_box(holder, pos, size, Color(0.3, 0.88, 1.0), true)


func _flat_to_site(p: Vector3) -> float:
	return Vector2(p.x - _site.x, p.z - _site.z).length()


func _process(delta: float) -> void:
	if _ended or _mission.is_empty() or not actor_pos.is_valid():
		return
	var here: Vector3 = actor_pos.call()
	var d := _flat_to_site(here)
	_in_zone = d <= ZONE_R
	_on_foot = player != null and player.is_in_group("player")
	var type := String(_mission["type"])
	var goal := int(_mission["goal"])
	var risk := int(_mission["risk"])

	if type == "boss" and _boss == null and d <= BOSS_WAKE_DISTANCE:
		_boss = MothershipScript.new()
		_boss.position = _site + Vector3(0.0, 0.0, -10.0)
		enemy_parent.add_child(_boss)
		_boss.add_to_group("mission_enemy")

	if d > FREE_DISTANCE:
		if not _freed:
			_freed = true
			for node in get_tree().get_nodes_in_group("mission_enemy"):
				if node != _boss:
					node.queue_free()
		return
	_freed = false

	if _in_zone:
		_elapsed += delta
		if not _on_foot and not _told and type != "boss":
			_told = true
			hud.show_banner("At the site. Get out of your vehicle to start the fight.", 4.0)
		_spawn_timer -= delta
		if _spawn_timer <= 0.0 and type != "boss" and _on_foot:
			var alive := get_tree().get_nodes_in_group("mission_enemy").size()
			var cap := 7
			if type == "eliminate":
				cap = 5 + risk * 2
			elif type == "survive" or type == "defend":
				cap = 6 + risk * 2
			elif type == "nest":
				cap = 4 + risk
			if _mods.has("swarm"):
				cap = int(ceilf(float(cap) * 1.5))
			var wants_more := true
			if type == "eliminate":
				wants_more = _kills + alive < goal
			if alive < cap and wants_more:
				_spawn_timer = maxf(0.8, 2.4 - 0.4 * risk) * (0.7 if _mods.has("swarm") else 1.0)
				if type == "defend" and _relay != null and is_instance_valid(_relay):
					_spawn_enemy((_relay as Node3D).global_position)
				else:
					_spawn_enemy(here)
		if (type == "survive" or type == "defend") and _elapsed >= float(goal):
			_complete()
			return
		if _time_limit > 0.0 and _elapsed >= _time_limit:
			_fail("Time ran out.")
			return
		if _on_foot and type != "boss":
			_event_t -= delta
			if _event_t <= 0.0:
				_event_t = randf_range(35.0, 70.0)
				_random_event(here)
		if _attack_pending and _elapsed >= _attack_time:
			_attack_pending = false
			_trigger_attack()


## The mission lines for the status panel and the cockpit objectives.
func status(here: Vector3) -> String:
	if _mission.is_empty():
		return "Free roam"
	var type := String(_mission["type"])
	var goal := int(_mission["goal"])
	var d := _flat_to_site(here)
	var lead := "Mission: %s" % String(_mission["name"])
	if d > ZONE_R:
		var where := "%d m" % int(d) if d < 1000.0 else "%.1f km" % (d / 1000.0)
		return "%s\nSite: %s %s" % [lead, where, FarColonies.compass(here, _site)]
	var objective := ""
	match type:
		"eliminate":
			objective = "Eliminate aliens %d/%d" % [_kills, goal]
		"survive":
			objective = "Survive %d/%d s" % [mini(int(_elapsed), goal), goal]
		"hunt":
			objective = "Hunt %ss %d/%d" % [String(_mission["target"]), _target_kills, goal]
		"rescue":
			objective = "Free survivors %d/%d" % [_done, goal]
		"retrieve":
			objective = "Collect crates %d/%d" % [_done, goal]
		"nest":
			objective = "Destroy nests %d/%d" % [_done, goal]
		"defend":
			objective = "Defend the relay %d/%d s" % [mini(int(_elapsed), goal), goal]
			if _relay != null and is_instance_valid(_relay):
				objective += "   relay %d%%" % int(_relay.fraction() * 100.0)
		"boss":
			objective = "Destroy the Mothership"
			if _boss != null and is_instance_valid(_boss):
				objective += "  [%d/%d, phase %d%s]" % [
					maxi(_boss.health, 0), _boss.max_health, _boss.phase_number(),
					", SHIELDED" if _boss.shielded else ""]
	if not _on_foot and type != "boss":
		objective = "Leave your vehicle to begin"
	if _time_limit > 0.0:
		objective += "   time left %d s" % maxi(0, int(_time_limit - _elapsed))
	return "%s%s\n%s" % [lead, _mods_text(), objective]


## Weighted pick from the mission's mix. Non-scouts are held back for the first few kills.
func _pick_enemy() -> CharacterBody3D:
	var mix: Dictionary = _mission["mix"]
	var weights := {}
	for key in ["scout", "soldier", "flyer", "heavy"]:
		weights[key] = float(mix.get(key, 0.0))
	if _mods.has("elite"):
		weights["soldier"] += 0.3
		weights["heavy"] += 0.2
	if _kills < 3 and not _mods.has("elite"):
		weights["soldier"] = 0.0
		weights["flyer"] = 0.0
		weights["heavy"] = 0.0
		weights["scout"] = maxf(1.0, weights["scout"])
	var total := 0.0
	for key in weights:
		total += weights[key]
	if total <= 0.0:
		return ScoutScript.new()
	var roll := randf() * total
	for key in ["scout", "soldier", "flyer", "heavy"]:
		roll -= weights[key]
		if roll <= 0.0:
			match key:
				"soldier":
					return SoldierScript.new()
				"flyer":
					return FlyerScript.new()
				"heavy":
					return HeavyScript.new()
				_:
					return ScoutScript.new()
	return ScoutScript.new()


func _spawn_enemy(here: Vector3) -> void:
	var enemy: CharacterBody3D = _pick_enemy()
	enemy.set("hunt_only", true)
	var angle := randf() * TAU
	var spawn: Vector3 = here + Vector3(cos(angle), 0.0, sin(angle)) * SPAWN_DISTANCE
	spawn.y = 0.2
	enemy.position = spawn
	enemy.add_to_group("mission_enemy")
	enemy_parent.add_child(enemy)


## Used by nests: an alien at a point near the nest.
func _spawn_near(centre: Vector3) -> void:
	var enemy: CharacterBody3D = _pick_enemy()
	enemy.set("hunt_only", true)
	var angle := randf() * TAU
	enemy.position = centre + Vector3(cos(angle), 0.0, sin(angle)) * 5.0
	enemy.position.y = 0.2
	enemy.add_to_group("mission_enemy")
	enemy_parent.add_child(enemy)


## Something happens mid-mission: an ambush from all sides, or a supply drop.
func _random_event(here: Vector3) -> void:
	var ambush_chance := 0.75 if _mods.has("ambush") else (0.15 if _mods.has("supply") else 0.4)
	if randf() < ambush_chance:
		hud.show_banner("Ambush! They are closing in from all sides.", 3.0)
		Sfx.play("alert")
		for i in 3 + int(_mission["risk"]):
			_spawn_enemy(here)
	else:
		var pack := HealthPickup.new()
		pack.heal = 40
		enemy_parent.add_child(pack)
		pack.global_position = here + Vector3(randf_range(-4.0, 4.0), 1.5, randf_range(-4.0, 4.0))
		hud.show_banner("Supply drop: a health pack landed close by.", 3.0)


# --- The choice ---

func _trigger_attack() -> void:
	var strength := int(_mission["attack_strength"])
	GameManager.trigger_base_attack(strength)
	var preview := GameManager.preview_unattended_attack(strength)
	var text := "ALERT: the lighthouse is under attack!\nAttackers: %d\n\n" % strength
	text += "Defend the base: this mission is abandoned and its reward (%d qubits, %d points) is lost.\n\n" % [
		int(_mission["reward_qubits"]), int(_mission["reward_points"])]
	text += "Carry on: your %d turrets and %d comrades stop %d attackers. The base takes about %d damage and you lose about %d rank points." % [
		int(preview["turrets"]), int(preview["comrades"]), int(preview["defended"]), int(preview["base_damage"]) + int(preview["core_damage"]), int(preview["points_lost"])]
	_mode = "attack"
	get_tree().paused = true
	hud.show_panel(text, ["Defend the base", "Carry on with the mission"])


func _on_panel_choice(index: int) -> void:
	if _mode == "":
		return
	var mode := _mode
	_mode = ""
	get_tree().paused = false
	match mode:
		"attack":
			if index == 0:
				_defend_base()
			else:
				_carry_on()
		"fell":
			GameManager.reset_base()
			GameManager.save_game()
			SceneLoader.go(SELECT_SCENE)
		"result":
			if index == 1:
				SceneLoader.go(SELECT_SCENE)


func _defend_base() -> void:
	var strength := int(_mission["attack_strength"])
	var id := String(_mission["id"])
	_ended = true
	GameManager.abandon_mission()
	GameManager.pending_attack = {"strength": strength, "mission_id": id}
	EventBus.base_attack_resolved.emit("defend")
	SceneLoader.go(BASE_SCENE)


func _carry_on() -> void:
	_summary = GameManager.resolve_unattended_attack(int(_mission["attack_strength"]))
	if GameManager.core_integrity == 0:
		_ended = true
		_mode = "fell"
		GameManager.end_mission(false)
		get_tree().paused = true
		hud.show_panel("GAME OVER\nWhile you were away the lighthouse fell.\nThe power core was destroyed.", ["Rebuild the lighthouse"])
	else:
		hud.show_banner("The base is on its own. Finish the job.", 3.0)


# --- Ending the mission ---

func _on_enemy_killed(enemy_type: String) -> void:
	if _ended or _mission.is_empty():
		return
	var type := String(_mission["type"])
	if type == "boss":
		if enemy_type == "mothership":
			GameManager.broadcast("mothership_down")
			_complete()
		return
	# Only kills made at the site count (raiders shot down elsewhere do not).
	if not _in_zone:
		return
	_kills += 1
	var goal := int(_mission["goal"])
	match type:
		"eliminate":
			if _kills >= goal:
				_complete()
		"hunt":
			if enemy_type == String(_mission["target"]):
				_target_kills += 1
				if _target_kills >= goal:
					_complete()


func _complete() -> void:
	_ended = true
	var repeat := GameManager.is_mission_done(str(_mission["id"]))
	GameManager.end_mission(true)
	var qubits := int(_mission["reward_qubits"])
	if GameManager.has_research("trade"):
		qubits = int(float(qubits) * 1.2)
	var points := int(_mission["reward_points"])
	# The lab's way of working colours the base's name: humane earns respect, ruthless earns results.
	if bool(GameManager.npc_flags.get("lab_ruthless", false)):
		qubits = int(float(qubits) * 1.1)
	if bool(GameManager.npc_flags.get("lab_humane", false)):
		points = int(float(points) * 1.1)
	# Bonus goals: flawless (never hurt) and swift (under the par time, when the mission has one).
	var par := MissionData.par_time(_mission)
	var flawless := not _damaged
	var swift := par > 0.0 and _elapsed <= par
	var available := 2 if par > 0.0 else 1
	var earned := (1 if flawless else 0) + (1 if swift else 0)
	var ratio := float(earned) / float(available)
	var grade := "S" if ratio >= 1.0 else ("A" if ratio >= 0.5 else "B")
	var multiplier := _mod_multiplier() * (1.0 + 0.2 * float(earned))
	qubits = int(float(qubits) * multiplier)
	points = int(float(points) * (1.0 + 0.1 * float(earned)))
	if repeat:
		# Already won once: a quarter of the qubits and no rank points, so replays can't farm ranks.
		qubits = int(float(qubits) * GameManager.REPEAT_QUBIT_SHARE)
		points = 0
	GameManager.add_qubits(qubits)
	GameManager.add_points(points)
	GameManager.save_game()
	for node in get_tree().get_nodes_in_group("mission_enemy"):
		if node != _boss:
			node.queue_free()

	var text := "MISSION COMPLETE   Grade %s\n+%d qubits   +%d points" % [grade, qubits, points]
	text += "\nFlawless: %s" % ("yes (+20%)" if flawless else "no")
	if par > 0.0:
		text += "   Swift (under %d s): %s" % [int(par), "yes (+20%)" if swift else "no"]
	if not _mods.is_empty():
		text += "\nModifiers:%s" % _mods_text()
	if repeat:
		text += "\n(replay: reduced reward)"
	if not _summary.is_empty():
		text += "\n\nWhile you were away: %d attackers got through, the base lost %d health and the core lost %d. You lost %d rank points." % [
			int(_summary["leaked"]), int(_summary["base_damage"]), int(_summary["core_damage"]), int(_summary["points_lost"])]
	_show_result(text)


func _fail(reason: String) -> void:
	if _ended:
		return
	_ended = true
	GameManager.end_mission(false)
	GameManager.save_game()
	for node in get_tree().get_nodes_in_group("mission_enemy"):
		node.queue_free()
	_show_result("MISSION FAILED\n%s" % reason)


func _on_player_died() -> void:
	if _ended:
		return
	_ended = true
	GameManager.end_mission(false)
	GameManager.save_game()
	_show_result("MISSION FAILED\nYou were taken down.")


func _show_result(text: String) -> void:
	_mode = "result"
	get_tree().paused = true
	hud.show_panel(text, ["Keep roaming", "Back to missions"])
