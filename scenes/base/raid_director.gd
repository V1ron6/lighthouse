extends Node
## Free-roam raids. From the alien hive in the far north, swarms of flyers launch at a colony or
## at the lighthouse, attack for a while, then fly back to the hive. They keep coming until the
## last mission has been completed (then the hive goes dark and the raids stop for good).
##
## Out and home they fly in a straight line at 110 m/s with their own AI switched off; at the
## target their normal flyer AI takes over (they dive, fire, break off). Kill them and the raid is
## repelled (a few points). A swarm that spends its time over a colony and has done enough damage
## to it takes the colony: it falls, as after a lost mission. Colonies already fallen are not
## raided. Tuning: RAID_GAP, ATTACK_TIME, FALL_DAMAGE and the count formula in _launch().

const FlyerScript := preload("res://scenes/enemies/flyer.gd")
const RaidTarget := preload("res://scenes/base/raid_target.gd")
const AlienNest := preload("res://scenes/base/alien_nest.gd")
const ColonyData := preload("res://data/colony_data.gd")
const HiveState := preload("res://scripts/hive_state.gd")

const TRANSIT_SPEED := 210.0
const CRUISE_ALT := 65.0
const FIRST_DELAY := 90.0
const GAP_MIN := 240.0
const GAP_MAX := 420.0
const ARRIVE_DISTANCE := 160.0
const COLONY_ATTACK_TIME := 45.0
const LIGHTHOUSE_ATTACK_TIME := 70.0
## Damage the swarm must do to a colony's raid target for it to fall.
const FALL_DAMAGE := 1100

## Set before adding to the tree.
var hud: Node
var colonies: Array = []
var enemy_parent: Node
## Stage 83: the troop dispatch service (untyped: it has its own methods). Optional.
var dispatch = null

var _phase := "idle"  # idle, out, attack, home
var _timer := FIRST_DELAY
var _raiders: Array[CharacterBody3D] = []
var _offsets: Array[Vector3] = []
var _goal := Vector3.ZERO
var _entry: Dictionary = {}
var _anchor: Node3D
var _attack_left := 0.0
var _count := 0
var _fell := false
var _warned := false
var _reached := false  # the swarm got to its colony (garrison losses count from here)
var _fire_clock := 0.0
## Stage 119: where this raid came from (the home hive, or a mature daughter hive) and what to call it.
var _from := AlienNest.POS
var _from_name := "the northern hive"


func _ready() -> void:
	_resume()


## Back from a colony with a raid still going: put the surviving raiders back over it.
func _resume() -> void:
	var raid: Dictionary = GameManager.raid
	if raid.is_empty():
		return
	GameManager.raid = {}
	if AlienNest.defeated():
		return
	for entry in colonies:
		if str(entry["id"]) == str(raid.get("id", "")) and not bool(entry["fallen"]):
			_entry = entry
	var alive := int(raid.get("alive", 0))
	if _entry.is_empty() or alive <= 0:
		return
	_count = int(raid.get("total", alive))
	var pos: Vector3 = _entry["pos"]
	_goal = Vector3(pos.x, CRUISE_ALT, pos.z)
	_anchor = RaidTarget.new()
	enemy_parent.add_child(_anchor)
	_anchor.global_position = pos + Vector3(0.0, ColonyData.platform_top(str(_entry["id"])) + 6.0, 0.0)
	_anchor.set("damage", int(raid.get("damage", 0)))
	_raiders.clear()
	_offsets.clear()
	for i in alive:
		var flyer: CharacterBody3D = FlyerScript.new()
		enemy_parent.add_child(flyer)
		var a := TAU * float(i) / float(alive)
		var offset := Vector3(cos(a) * 24.0, randf_range(-6.0, 6.0), sin(a) * 24.0)
		flyer.global_position = _goal + offset
		flyer.set("fixed_target", _anchor)
		_raiders.append(flyer)
		_offsets.append(offset)
	_phase = "attack"
	_attack_left = maxf(20.0, float(raid.get("left", 0.0)))
	_fell = false


## Written every frame of an attack so the colony town can pick the fight up.
func _publish() -> void:
	if _entry.is_empty():
		GameManager.raid = {}
		return
	GameManager.raid = {"id": str(_entry["id"]), "name": str(_entry["name"]), "alive": _raiders.size(),
		"total": _count, "damage": _entry_damage(), "left": _attack_left}


func _process(delta: float) -> void:
	if AlienNest.defeated():
		if _phase != "idle" or not _raiders.is_empty():
			_clear()
		return
	match _phase:
		"idle":
			# No new raids while a mission is running; it brings its own danger.
			if GameManager.current_mission_id != "":
				return
			_timer -= delta
			if _timer <= 25.0 and not _warned:
				_warned = true
				EventBus.hive_pulse.emit(1)
			if _timer <= 0.0:
				_launch()
		"out":
			_prune()
			_publish()
			if _raiders.is_empty():
				_finish(true)
			elif _fly(delta, _goal):
				_begin_attack()
		"attack":
			_prune()
			_attack_left -= delta
			_garrison_fire(delta)
			_publish()
			if _raiders.is_empty():
				_finish(true)
			elif _entry_damage() >= _fall_damage() and not _fell:
				_colony_falls()
			elif _attack_left <= 0.0:
				_go_home()
		"home":
			var lost := _prune()
			if lost > 0:
				GameManager.add_points(30 * lost)
				_say("Food recovered: a forager shot down. +%d points" % (30 * lost), 3.0)
			if _raiders.is_empty() or _fly(delta, _from + Vector3(0.0, CRUISE_ALT, 0.0)):
				_finish(false)


func _launch() -> void:
	var standing: Array = []
	for entry in colonies:
		if not bool(entry["fallen"]):
			standing.append(entry)
	_entry = {}
	_fell = false
	_from = AlienNest.POS
	_from_name = "the northern hive"
	var daughters := HiveState.mature()
	if not daughters.is_empty() and randf() < 0.5:
		var hive: Dictionary = daughters.pick_random()
		_from = HiveState.position_of(hive)
		_from_name = "a daughter hive to the %s" % HiveState.compass(float(hive["angle"]))
	var at_colony := not standing.is_empty() and randf() < 0.6
	_count = clampi(3 + floori(float(GameManager.missions_completed) / 3.0), 3, 8)
	var target_name := "the lighthouse"
	if at_colony:
		_entry = standing.pick_random()
		var pos: Vector3 = _entry["pos"]
		_goal = Vector3(pos.x, CRUISE_ALT, pos.z)
		target_name = str(_entry["name"])
		_anchor = RaidTarget.new()
		enemy_parent.add_child(_anchor)
		_anchor.global_position = pos + Vector3(0.0, ColonyData.platform_top(str(_entry["id"])) + 6.0, 0.0)
	else:
		_goal = Vector3(0.0, CRUISE_ALT, 0.0)
	_raiders.clear()
	_offsets.clear()
	for i in _count:
		var flyer: CharacterBody3D = FlyerScript.new()
		enemy_parent.add_child(flyer)
		flyer.set_physics_process(false)
		var a := TAU * float(i) / float(_count)
		var offset := Vector3(cos(a) * 320.0, randf_range(-6.0, 6.0), sin(a) * 320.0)
		flyer.global_position = _from + Vector3(0.0, CRUISE_ALT, 0.0) + offset
		if _anchor != null:
			flyer.set("fixed_target", _anchor)
		_raiders.append(flyer)
		_offsets.append(offset)
	_phase = "out"
	_warned = false
	_attack_left = COLONY_ATTACK_TIME if at_colony else LIGHTHOUSE_ATTACK_TIME
	var seconds := int(Vector2(_goal.x - _from.x, _goal.z - _from.z).length() / TRANSIT_SPEED)
	EventBus.raid_launched.emit(target_name, _count, seconds, at_colony)
	_say("RAID: %d aliens have left %s for %s (about %d s away)" % [_count, _from_name, target_name, seconds], 5.0)
	if at_colony:
		GameManager.add_radio_entry("Raid on %s" % target_name, "A swarm of %d left %s heading for %s. Fly there and shoot them down before they do real damage." % [_count, _from_name, target_name])
	else:
		GameManager.add_radio_entry("Raid on the lighthouse", "A swarm of %d left %s heading for us. Man the turrets." % [_count, _from_name])


## Moves every raider toward goal (plus its own offset). True when the lead raider is there.
func _fly(delta: float, goal: Vector3) -> bool:
	var arrived := false
	for i in _raiders.size():
		var raider := _raiders[i]
		var want := goal + _offsets[i % _offsets.size()]
		var to := want - raider.global_position
		var step := TRANSIT_SPEED * delta
		if to.length() > 0.5:
			raider.global_position += to.normalized() * minf(step, to.length())
			var flat := Vector3(to.x, 0.0, to.z)
			if flat.length() > 1.0:
				raider.look_at(raider.global_position + flat, Vector3.UP)
		var flat_distance := Vector2(raider.global_position.x - goal.x, raider.global_position.z - goal.z).length()
		if flat_distance < ARRIVE_DISTANCE:
			arrived = true
	return arrived


func _begin_attack() -> void:
	_reached = true
	_phase = "attack"
	_attack_left = COLONY_ATTACK_TIME if not _entry.is_empty() else LIGHTHOUSE_ATTACK_TIME
	for raider in _raiders:
		raider.set_physics_process(true)
	EventBus.raid_arrived.emit("the lighthouse" if _entry.is_empty() else str(_entry["name"]), not _entry.is_empty())
	if _entry.is_empty():
		_say("The swarm is over the lighthouse!", 3.0)
	else:
		_say("The swarm is attacking %s!" % str(_entry["name"]), 3.5)


func _go_home() -> void:
	_phase = "home"
	GameManager.raid = {}
	for raider in _raiders:
		raider.set("fixed_target", null)
		raider.set_physics_process(false)
		raider.global_position.y = maxf(raider.global_position.y, 30.0)
		_load_food(raider)


## Garrisoned colonies take longer to overrun: +60% per posted soldier.
func _fall_damage() -> int:
	if _entry.is_empty():
		return FALL_DAMAGE
	return int(float(FALL_DAMAGE) * (1.0 + 0.6 * float(GameManager.garrison_ready(str(_entry["id"])))))


## Every posted soldier shoots at the swarm now and then.
func _garrison_fire(delta: float) -> void:
	if _entry.is_empty() or _raiders.is_empty():
		return
	var posted := GameManager.garrison_ready(str(_entry["id"]))
	if posted <= 0:
		return
	_fire_clock -= delta
	if _fire_clock > 0.0:
		return
	_fire_clock = 3.0
	for _i in posted:
		var target: CharacterBody3D = _raiders.pick_random()
		if is_instance_valid(target) and target.has_method("take_hit"):
			target.call("take_hit", 30)
			if dispatch != null:
				dispatch.tracer(str(_entry["id"]), target.global_position)


func _entry_damage() -> int:
	if _anchor != null and is_instance_valid(_anchor):
		return int(_anchor.get("damage"))
	return 0


func _colony_falls() -> void:
	_fell = true
	var id := str(_entry["id"])
	if id not in GameManager.fallen_colonies and GameManager.fallen_colonies.size() < GameManager.MAX_FALLEN:
		GameManager.mark_colony_fallen(id)
		_entry["fallen"] = true
		GameManager.add_radio_entry("Colony lost: %s" % str(_entry["name"]), "%s was overrun by a raid from the northern hive. Win missions to take it back." % str(_entry["name"]))
		_say("%s has fallen to the raid." % str(_entry["name"]), 5.0)
	_go_home()


## A forager flying home with a glowing load of food.
func _load_food(raider: Node3D) -> void:
	raider.add_to_group("carrier")
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.7, 0.25)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.6, 0.2)
	glow.emission_energy_multiplier = 2.5
	var orb := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.7
	ball.height = 1.4
	ball.radial_segments = 8
	ball.rings = 4
	orb.mesh = ball
	orb.material_override = glow
	orb.position = Vector3(0.0, -1.0, 0.0)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raider.add_child(orb)


## Drops dead or freed raiders; returns how many were removed.
func _prune() -> int:
	var alive: Array[CharacterBody3D] = []
	var kept: Array[Vector3] = []
	for i in _raiders.size():
		var raider := _raiders[i]
		if is_instance_valid(raider) and raider.is_in_group("enemies"):
			alive.append(raider)
			kept.append(_offsets[i])
	var removed := _raiders.size() - alive.size()
	_raiders = alive
	_offsets = kept
	return removed


func _finish(repelled: bool) -> void:
	# Foragers that made it home hand their food to the examiners.
	if _phase == "home" and not repelled and not AlienNest.defeated():
		HiveState.deliver(_raiders.size())
	if _reached and not _entry.is_empty() and dispatch != null:
		dispatch.resolve_raid(str(_entry["id"]), _fell)
	_reached = false
	GameManager.raid = {}
	for raider in _raiders:
		if is_instance_valid(raider):
			raider.queue_free()
	_raiders.clear()
	_offsets.clear()
	if _anchor != null and is_instance_valid(_anchor):
		_anchor.queue_free()
	_anchor = null
	if repelled and _phase != "home":
		var reward := 20 + 4 * _count
		GameManager.add_points(reward)
		_say("Raid repelled. +%d points" % reward, 4.0)
	_phase = "idle"
	_timer = randf_range(GAP_MIN, GAP_MAX)


## The last mission is done: whatever is in flight vanishes with the hive's power.
func _clear() -> void:
	_finish(false)
	_phase = "idle"


func _say(text: String, seconds: float) -> void:
	if hud != null and hud.has_method("show_alert"):
		hud.show_alert(text, minf(seconds, 3.0))
