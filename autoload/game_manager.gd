extends Node
## Central game state (autoload: GameManager).
## Tracks qubits, points and rank, base health, mission state and inventory.
## Other scenes read from here and listen to EventBus for changes.

const ItemData := preload("res://data/item_data.gd")
const WeaponData := preload("res://data/weapon_data.gd")
const ColonyData := preload("res://data/colony_data.gd")
const TradeSim := preload("res://scripts/trade_sim.gd")
const Accounts := preload("res://scripts/accounts.gd")
const SaveVault := preload("res://scripts/save_vault.gd")
const RibbonData := preload("res://data/ribbon_data.gd")
const MissionData := preload("res://data/mission_data.gd")
const StoryData := preload("res://data/story_data.gd")
## Loaded when needed, not preloaded: the loan script refers back to this autoload.
const LOAN_SCRIPT := "res://scripts/loan_system.gd"
const STORY_SCENE := "res://scenes/story/story_screen.tscn"

enum MissionState { NONE, ACTIVE, BASE_UNDER_ATTACK, COMPLETE, FAILED, ABANDONED }

const SAVE_PATH := "user://lighthouse_save.json"  # the old single save, adopted by the first user
const PROFILE_PATH := "user://profile.cfg"
const NAME_MAX := 16

const STARTING_QUBITS := 3500
const MAX_BASE_HEALTH := 1000
const MAX_CORE_INTEGRITY := 1000

const RANK_NAMES: Array[String] = [
	"Recruit", "Cadet", "Operative", "Sentinel", "Warden", "Commander", "Keeper of the Light",
]
## Points needed to reach each rank. Still placeholders: tune after playtesting.
const RANK_THRESHOLDS: Array[int] = [0, 100, 300, 600, 1000, 1600, 2500]

## Base attack while the player is away on a mission (they chose to continue).
## Each turret stops this many attackers. The rest damage the base.
const DEFENDED_PER_TURRET := 4
## Each comrade left at the base stops this many attackers while the player is away.
const DEFENDED_PER_COMRADE := 2
## Comrades the lighthouse can station: this plus one per rank.
const BASE_COMRADE_SLOTS := 2
const DAMAGE_PER_LEAKED := 60
## Turrets the lighthouse can run at once: this plus one per rank.
const BASE_TURRET_SLOTS := 1
## Market. Selling returns this share of the price. Fallen colonies pay less and charge less.
const SELL_SHARE := 0.5
const FALLEN_SELL_FACTOR := 0.7
const FALLEN_BUY_FACTOR := 0.8
const MAX_TRADE_ORDERS := 6
## Raw goods prices move by up to this much each roll, within 50% to 150% of base.
const PRICE_SWING := 0.15
## Colonies. Each ended mission may cost one: a chance after a win, a higher one after
## a failed or abandoned mission. At most MAX_FALLEN are down at once. A fallen colony
## is retaken after RETAKE_AFTER won missions.
const FALL_CHANCE_WIN := 0.25
const FALL_CHANCE_LOSS := 0.35
const MAX_FALLEN := 5
const RETAKE_AFTER := 3


## Won missions needed to retake a fallen colony (the council's aid ruling makes it one fewer).
func retake_after() -> int:
	return RETAKE_AFTER - (1 if bool(npc_flags.get("policy_aid", false)) else 0)


## True once the lab has finished that research (bought through Whitlock).
func has_research(id: String) -> bool:
	return bool(npc_flags.get("res_" + id, false))
## Rank points lost for leaving the base: a flat part plus a part per leaked attacker.
const PENALTY_BASE := 10
const PENALTY_PER_LEAKED := 12
## Points for repelling a base attack by hand: base plus 2 per attacker.
const DEFEND_POINTS_BASE := 25
## Repair prices, in qubits per hit point.
const BASE_REPAIR_HP_PER_QUBIT := 5.0
const CORE_REPAIR_HP_PER_QUBIT := 2.0

## What the player owns at the start of a new game.
const STARTING_INVENTORY := {
	"fighter_jet": 1,
	"helicopter": 1,
	"buggy": 1,
	"turret": 1,
	"comrade": 2,
	"energy_rifle": 1,
	"machete": 1,
}

var qubits: int = STARTING_QUBITS
var points: int = 0
var rank_index: int = 0
var base_health: int = MAX_BASE_HEALTH
var core_integrity: int = MAX_CORE_INTEGRITY
var mission_state: MissionState = MissionState.NONE
var current_mission_id: String = ""
## Progress of the running mission while you visit a colony or the lighthouse and come back. Not saved.
var mission_progress: Dictionary = {}
var inventory: Dictionary = {}
const LOADOUT_SLOTS := 4
var loadout: Array = ["energy_rifle", "machete"]
var fallen_colonies: Array[String] = []
## Stage 81: names of rescued survivors who now live in the compound, and every colony that has
## ever fallen (kept on the memorial even after it is retaken).
var rescued: Array[String] = []

## Stage 83: soldiers (comrades) sent out to garrison colonies: colony id -> count. Saved. Soldiers
## still on the bus are in `garrison_transit` (runtime only) and do not defend yet.
var garrison: Dictionary = {}
var garrison_transit: Dictionary = {}
## Stage 89: soldiers hurt defending colonies recover in the lighthouse hospital (recovery ward);
## the ones who died are remembered. wounded: [{"name", "colony", "left" seconds}]. Saved.
## Days since the story began (one game day = DAY_SECONDS real seconds). Saved.
var day_count := 0
var wounded: Array = []
var fallen_soldiers: Array[String] = []
## Names of soldiers who recovered since the last radio announcement (runtime only).
var recovered_pending: Array[String] = []
## The soldiers' leader may send troops to a threatened colony on his own (saved).
var auto_dispatch := true
var memorials: Array[String] = []
var has_seen_intro: bool = false
## Set from the cheat console in the player's room; never saved.
var god_mode: bool = false
## Set when the player chose to defend the base. Read by the base defence level.
var pending_attack: Dictionary = {}
## Current prices of raw goods: item_id -> qubits.
var raw_prices: Dictionary = {}
## Automated trades: item_id -> {"mode": "buy" or "sell", "colony": colony_id}.
## One unit of each is traded per trade cycle (after every mission).
var trade_orders: Dictionary = {}
var last_trade_log: Array[String] = []
var missions_completed: int = 0
## Counted stats and the ribbons they earned (data/ribbon_data.gd).
var stats: Dictionary = {}
var ribbons: Array = []
## Ids of missions already won. A replay pays a quarter of the qubits and no rank points.
var completed_missions: Array[String] = []
const REPEAT_QUBIT_SHARE := 0.25
## Throwables (Stage 101): id -> count and the most you can carry. Refilled by winning missions,
## destroying nests and each new game day.
var gadgets: Dictionary = {"grenade": 3, "emp": 1}
const GADGET_CAP := {"grenade": 6, "emp": 3}
## Weapon tuning: weapon id -> level 0 to 3. Each level adds 15% damage.
var weapon_levels: Dictionary = {}
const MAX_WEAPON_LEVEL := 3

## Gun towers (Stage 103): pad number (as text) -> level 1 to 3. A pad is empty until you build.
var tower_levels: Dictionary = {}
## Stage 114: the missile silo. Only the top rank can use it, and only once per game day.
var missile_day := -1
## Stage 119: the alien hive society (see scripts/hive_state.gd). Saved with the game.
var hive := {}
## Stage 120: found and looted expedition sites (scenes/base/expedition_service.gd).
var expedition := {}
const TOWER_BUILD_COST := 800
const TOWER_MAX_LEVEL := 3


func tower_level(pad: int) -> int:
	return int(tower_levels.get(str(pad), 0))


func towers_built() -> int:
	return tower_levels.size()


## A new tower needs a free turret (one you own and your rank allows) and the qubits.
func can_build_tower() -> bool:
	return towers_built() < usable_turrets()


func build_tower(pad: int) -> bool:
	if tower_level(pad) > 0 or not can_build_tower() or not spend_qubits(TOWER_BUILD_COST):
		return false
	tower_levels[str(pad)] = 1
	return true


func tower_upgrade_cost(pad: int) -> int:
	return 600 * tower_level(pad)


func upgrade_tower(pad: int) -> bool:
	var level := tower_level(pad)
	if level < 1 or level >= TOWER_MAX_LEVEL or not spend_qubits(tower_upgrade_cost(pad)):
		return false
	tower_levels[str(pad)] = level + 1
	return true


func gadget_count(id: String) -> int:
	return int(gadgets.get(id, 0))


func use_gadget(id: String) -> bool:
	if gadget_count(id) <= 0:
		return false
	gadgets[id] = gadget_count(id) - 1
	return true


func add_gadget(id: String, amount: int = 1) -> void:
	gadgets[id] = mini(gadget_count(id) + amount, int(GADGET_CAP.get(id, 3)))


func weapon_level(id: String) -> int:
	return int(weapon_levels.get(id, 0))


func tune_cost(id: String) -> int:
	return 500 * (weapon_level(id) + 1)


## Buys the next tuning level. Returns false at the cap or without enough qubits.
func tune_weapon(id: String) -> bool:
	if weapon_level(id) >= MAX_WEAPON_LEVEL or not spend_qubits(tune_cost(id)):
		return false
	weapon_levels[id] = weapon_level(id) + 1
	return true
## Today's contracts (Stage 99): three generated missions that refresh every game day.
var contracts: Array = []
var contract_day := -1
## Fallen colony id -> missions won since it fell.
var colony_progress: Dictionary = {}
## Loans (see scripts/loan_system.gd).
var loans: Array[Dictionary] = []
var loan_requests: Array[Dictionary] = []
var loan_news: Array[String] = []
var next_loan_id := 0
## Conversation memory: flags set by talks, and how well each person knows you (0..5).
var npc_flags: Dictionary = {}
var npc_bond: Dictionary = {}
## Set by the lighthouse door: the next base scene is a peaceful stroll, not a defence. Not saved.
var grounds_visit := false
## The craft the player flew to a colony: {"craft": index, "colony": id, "name": text, "pad": Vector3 offset}.
## Set when docking; read when leaving the colony so the player is put back in it. Not saved.
var dock: Dictionary = {}
## A raid in progress at a colony: {"id", "name", "alive", "damage", "left", "repelled"}. Not saved.
## The grounds' raid director writes it; the colony town reads it so the fight can follow the player down.
var raid: Dictionary = {}
## Scorch marks and wreckage left by raids on the lighthouse: [{pos, total, left}] (kept while the game runs).
var compound_damage: Array = []
## Ids of the once-only radio messages already heard.
var radio_heard: Array[String] = []
## Every transmission received: {"title", "text"}.
var radio_log: Array[Dictionary] = []
## "", "sever" or "keep".
var ending: String = ""
## Content for the story screen. See story_screen.gd.
var pending_story: Dictionary = {}


## World clock, 0..1 (0.5 = noon). The grounds' sky and the interior routines both follow it.
const DAY_SECONDS := 240.0
var day_time := 0.3


## Autosave every 90 s once a game is running (set by new_game / a successful load_game).
const AUTOSAVE_SECONDS := 90.0
var autosave_armed := false
var _autosave_t := 0.0


func _process(delta: float) -> void:
	var day_before := day_time
	day_time = fposmod(day_time + delta / DAY_SECONDS, 1.0)
	if day_time < day_before:
		day_count += 1
		add_gadget("grenade", 1)
	if not wounded.is_empty():
		var healed: Array = []
		for entry in wounded:
			entry["left"] = float(entry["left"]) - delta
			if float(entry["left"]) <= 0.0:
				healed.append(entry)
		for entry in healed:
			wounded.erase(entry)
			recovered_pending.append(str(entry["name"]))
	if autosave_armed:
		_autosave_t += delta
		if _autosave_t >= AUTOSAVE_SECONDS:
			_autosave_t = 0.0
			save_game()


## Stage 109: sleep until it is light. The clock jumps to the morning (a new day if it wraps),
## wounded soldiers heal for the time skipped, and the game saves. Returns the hours slept.
func sleep_until_morning() -> int:
	var target := 0.3
	var gap := target - day_time
	if gap <= 0.0:
		gap += 1.0
		day_count += 1
		add_gadget("grenade", 1)
	var skip := gap * DAY_SECONDS
	day_time = target
	var healed: Array = []
	for entry in wounded:
		entry["left"] = float(entry["left"]) - skip
		if float(entry["left"]) <= 0.0:
			healed.append(entry)
	for entry in healed:
		wounded.erase(entry)
		recovered_pending.append(str(entry["name"]))
	bump_stat("sleeps")
	save_game()
	return maxi(1, roundi(gap * 24.0))


## True while the sky is dark (matches the grounds' night).
func is_night() -> bool:
	return sin(deg_to_rad((day_time - 0.25) * 360.0)) < 0.0


func _ready() -> void:
	_load_profile()
	new_game()
	load_game()
	EventBus.mission_completed.connect(_on_mission_completed)
	EventBus.survivor_rescued.connect(_on_survivor_rescued)
	EventBus.mission_abandoned.connect(func(_id): _advance_colonies(false))
	EventBus.rank_changed.connect(_on_rank_promoted)
	EventBus.enemy_killed.connect(func(kind: String):
		bump_stat("kills")
		bump_stat("kills_" + kind))
	EventBus.mission_completed.connect(func(_id: String, success: bool):
		if success:
			bump_stat("missions"))
	EventBus.colony_retaken.connect(func(_id: String): bump_stat("retaken"))
	EventBus.survivor_rescued.connect(func(_who: String): bump_stat("rescues"))


# --- New game / reset ---

func new_game() -> void:
	autosave_armed = true
	qubits = STARTING_QUBITS
	points = 0
	rank_index = 0
	base_health = MAX_BASE_HEALTH
	core_integrity = MAX_CORE_INTEGRITY
	mission_state = MissionState.NONE
	current_mission_id = ""
	inventory = STARTING_INVENTORY.duplicate()
	loadout = ["energy_rifle", "machete"]
	fallen_colonies.clear()
	rescued.clear()
	garrison.clear()
	garrison_transit.clear()
	wounded.clear()
	fallen_soldiers.clear()
	recovered_pending.clear()
	day_count = 0
	memorials.clear()
	has_seen_intro = false
	pending_attack = {}
	trade_orders = {}
	last_trade_log.clear()
	missions_completed = 0
	stats = {}
	ribbons = []
	completed_missions.clear()
	contracts = []
	contract_day = -1
	MissionData.extra.clear()
	gadgets = {"grenade": 3, "emp": 1}
	weapon_levels = {}
	tower_levels = {}
	missile_day = -1
	hive = {}
	expedition = {}
	colony_progress = {}
	loans.clear()
	loan_requests.clear()
	loan_news.clear()
	next_loan_id = 0
	npc_flags = {}
	npc_bond = {}
	radio_heard.clear()
	radio_log.clear()
	ending = ""
	pending_story = {}
	_reset_prices()
	_emit_all()


# --- Missile silo (Stage 114) ---

## The silo only answers to the highest rank.
func missile_unlocked() -> bool:
	return rank_index >= RANK_NAMES.size() - 1


## One missile per game day: reloading takes the rest of the day.
func missile_ready() -> bool:
	return missile_unlocked() and missile_day != day_count


func missile_status() -> String:
	if not missile_unlocked():
		return "LOCKED  needs rank %s" % RANK_NAMES[RANK_NAMES.size() - 1]
	if missile_day == day_count:
		return "RELOADING  ready at dawn"
	return "READY"


func use_missile() -> void:
	missile_day = day_count
	bump_stat("missiles")
	save_game()


# --- Qubits ---

## Counts something the player did and awards any ribbon it completes.
func bump_stat(key: String, amount: int = 1) -> void:
	var total := int(stats.get(key, 0)) + amount
	stats[key] = total
	for ribbon in RibbonData.RIBBONS:
		if str(ribbon["stat"]) != key or str(ribbon["id"]) in ribbons or total < int(ribbon["need"]):
			continue
		ribbons.append(str(ribbon["id"]))
		add_qubits(int(ribbon["reward"]))
		add_radio_entry("Service ribbon: %s" % ribbon["name"], "%s Command has added the ribbon to your record and sent %d qubits." % [ribbon["blurb"], int(ribbon["reward"])])


func add_qubits(amount: int) -> void:
	if amount <= 0:
		return
	qubits += amount
	EventBus.qubits_changed.emit(qubits)


## Returns false and changes nothing if the player cannot afford it.
func spend_qubits(amount: int) -> bool:
	if amount < 0 or qubits < amount:
		return false
	qubits -= amount
	EventBus.qubits_changed.emit(qubits)
	return true


# --- Points and rank ---

func add_points(amount: int) -> void:
	if amount <= 0:
		return
	points += amount
	EventBus.points_changed.emit(points)
	_update_rank()


## Points can fall below a rank's threshold, which demotes the player.
func remove_points(amount: int) -> void:
	if amount <= 0:
		return
	points = maxi(0, points - amount)
	EventBus.points_changed.emit(points)
	_update_rank()


func get_rank_name() -> String:
	return RANK_NAMES[rank_index]


## 0 when already at the top rank.
func points_to_next_rank() -> int:
	if rank_index >= RANK_NAMES.size() - 1:
		return 0
	return RANK_THRESHOLDS[rank_index + 1] - points


## Points still needed for the next rank as a 0..1 fraction of this rank's span.
func rank_progress() -> float:
	if rank_index >= RANK_NAMES.size() - 1:
		return 1.0
	var low := RANK_THRESHOLDS[rank_index]
	var high := RANK_THRESHOLDS[rank_index + 1]
	return clampf(float(points - low) / float(high - low), 0.0, 1.0)


## True if the player owns the item and has the rank to use it.
func can_use(item_id: String) -> bool:
	return has_item(item_id) and rank_index >= ItemData.min_rank(item_id)


## Turrets the lighthouse can run: owned, capped by rank.
func usable_turrets() -> int:
	return mini(inventory.get("turret", 0), max_turrets())


## Comrades stationed at the lighthouse: owned, capped by rank.
func usable_comrades() -> int:
	return maxi(0, mini(inventory.get("comrade", 0), max_comrades()) - garrisoned_total() - wounded.size())


## Every soldier posted to a colony (including those still on the bus).
func garrisoned_total() -> int:
	var total := 0
	for id in garrison:
		total += int(garrison[id])
	return total


## Soldiers standing at the colony and ready to fight (not still travelling).
func garrison_ready(colony_id: String) -> int:
	return maxi(0, int(garrison.get(colony_id, 0)) - int(garrison_transit.get(colony_id, 0)))


## Reserve `count` soldiers for a colony. False if the lighthouse cannot spare them.
func garrison_add(colony_id: String, count: int, travelling: bool = true) -> bool:
	if count <= 0 or count > usable_comrades():
		return false
	garrison[colony_id] = int(garrison.get(colony_id, 0)) + count
	if travelling:
		garrison_transit[colony_id] = int(garrison_transit.get(colony_id, 0)) + count
	return true


func garrison_arrived(colony_id: String, count: int) -> void:
	garrison_transit[colony_id] = maxi(0, int(garrison_transit.get(colony_id, 0)) - count)


## A soldier is hurt and sent to the hospital in the lighthouse.
func admit_wounded(soldier_name: String, colony_id: String) -> void:
	# Four days to two weeks, by how bad the wound is.
	wounded.append({"name": soldier_name, "colony": colony_id, "left": float(randi_range(4, 14)) * DAY_SECONDS})


## A soldier dies: one comrade is gone for good and the name goes on the memorial.
func soldier_killed(soldier_name: String, colony_id: String) -> void:
	remove_item("comrade", 1)
	fallen_soldiers.append("%s (%s)" % [soldier_name, ColonyData.colony_name(colony_id)])
	while fallen_soldiers.size() > 40:
		fallen_soldiers.remove_at(0)


## Soldiers who left hospital since the last call.
func take_recovered() -> Array[String]:
	var out: Array[String] = recovered_pending.duplicate()
	if not out.is_empty():
		bump_stat("recovered", out.size())
	recovered_pending.clear()
	return out


## Soldiers die or are called home. Returns how many were actually removed.
func garrison_remove(colony_id: String, count: int) -> int:
	var have := int(garrison.get(colony_id, 0))
	var removed := mini(have, maxi(0, count))
	if have - removed <= 0:
		garrison.erase(colony_id)
		garrison_transit.erase(colony_id)
	else:
		garrison[colony_id] = have - removed
		garrison_transit[colony_id] = mini(int(garrison_transit.get(colony_id, 0)), have - removed)
	return removed


func max_comrades() -> int:
	return BASE_COMRADE_SLOTS + rank_index


func max_turrets() -> int:
	return BASE_TURRET_SLOTS + rank_index


func _update_rank() -> void:
	var new_index := 0
	for i in RANK_THRESHOLDS.size():
		if points >= RANK_THRESHOLDS[i]:
			new_index = i
	if new_index != rank_index:
		var old_index := rank_index
		rank_index = new_index
		EventBus.rank_changed.emit(rank_index, old_index)


# --- Base ---

func damage_base(amount: int) -> void:
	if amount <= 0:
		return
	base_health = maxi(0, base_health - amount)
	EventBus.base_health_changed.emit(base_health, MAX_BASE_HEALTH)


func repair_base(amount: int) -> void:
	if amount <= 0:
		return
	base_health = mini(MAX_BASE_HEALTH, base_health + amount)
	EventBus.base_health_changed.emit(base_health, MAX_BASE_HEALTH)


func repair_core(amount: int) -> void:
	if amount <= 0:
		return
	core_integrity = mini(MAX_CORE_INTEGRITY, core_integrity + amount)
	EventBus.core_integrity_changed.emit(core_integrity, MAX_CORE_INTEGRITY)


## Full health for the base and core, and no mission running.
func reset_base() -> void:
	base_health = MAX_BASE_HEALTH
	core_integrity = MAX_CORE_INTEGRITY
	mission_state = MissionState.NONE
	current_mission_id = ""
	EventBus.base_health_changed.emit(base_health, MAX_BASE_HEALTH)
	EventBus.core_integrity_changed.emit(core_integrity, MAX_CORE_INTEGRITY)


## True after the ending "Sever the Core": the core is dark for good (no glow, light or health).
func core_off() -> bool:
	return ending == "sever"


## "OFFLINE" after the core is severed, otherwise "current/max".
func core_text() -> String:
	if core_off():
		return "OFFLINE"
	return "%d/%d" % [core_integrity, MAX_CORE_INTEGRITY]


func damage_core(amount: int) -> void:
	if amount <= 0 or core_off():
		return
	core_integrity = maxi(0, core_integrity - amount)
	EventBus.core_integrity_changed.emit(core_integrity, MAX_CORE_INTEGRITY)
	if core_integrity == 0:
		EventBus.core_destroyed.emit()


## Starts an attack on the base. If a mission is running, the player must choose
## between defending and continuing (handled in a later stage).
func trigger_base_attack(strength: int) -> void:
	if mission_state == MissionState.ACTIVE:
		mission_state = MissionState.BASE_UNDER_ATTACK
	EventBus.base_attacked.emit(strength)


## What would happen if the player carried on with the mission while the base
## is attacked by `strength` enemies. Changes nothing.
func preview_unattended_attack(strength: int) -> Dictionary:
	var turrets: int = usable_turrets()
	var comrades: int = usable_comrades()
	var defended := turrets * DEFENDED_PER_TURRET + comrades * DEFENDED_PER_COMRADE
	var leaked := maxi(0, strength - defended)
	var raw_damage := leaked * DAMAGE_PER_LEAKED
	var base_damage := mini(base_health, raw_damage)
	return {
		"turrets": turrets,
		"comrades": comrades,
		"defended": mini(defended, strength),
		"leaked": leaked,
		"base_damage": base_damage,
		"core_damage": raw_damage - base_damage,
		"points_lost": PENALTY_BASE + leaked * PENALTY_PER_LEAKED,
	}


## The player carries on with the mission. The base fends for itself and the
## player pays the rank penalty. Returns the same dictionary as the preview.
func resolve_unattended_attack(strength: int) -> Dictionary:
	var result := preview_unattended_attack(strength)
	damage_base(result["base_damage"])
	damage_core(result["core_damage"])
	remove_points(result["points_lost"])
	if mission_state == MissionState.BASE_UNDER_ATTACK:
		mission_state = MissionState.ACTIVE
	EventBus.base_attack_resolved.emit("continue")
	return result


# --- Occupants and fleet (read by the Command Centre screen) ---

## Everyone living in the lighthouse (crew and family), not counting the player.
func occupant_count() -> int:
	# The "council" entry is a meeting, not a person (floor 0).
	var count := 0
	var people: Dictionary = load("res://data/dialogue_data.gd").people()
	for id in people:
		if int(people[id]["floor"]) >= 1:
			count += 1
	return count


## One row per owned aircraft type: {name, count, hull}. Aircraft are repaired on the pads
## after each flight, so every owned craft counts as ready.
func fleet_rows() -> Array:
	var rows: Array = []
	var specs: Dictionary = load("res://scenes/vehicles/aircraft.gd").SPECS
	for id in specs:
		var n := int(inventory.get(id, 0))
		if n > 0 and can_use(id):
			rows.append({"name": str(specs[id]["name"]), "count": n, "hull": int(specs[id]["hull"])})
	return rows


# --- Repairs ---

func repair_cost() -> int:
	var base_missing := MAX_BASE_HEALTH - base_health
	var core_missing := 0 if core_off() else MAX_CORE_INTEGRITY - core_integrity
	return ceili(base_missing / BASE_REPAIR_HP_PER_QUBIT) + ceili(core_missing / CORE_REPAIR_HP_PER_QUBIT)


## Pays for a full repair of the base and core. False if it cannot be afforded.
func repair_all() -> bool:
	var cost := repair_cost()
	if cost == 0 or not spend_qubits(cost):
		return false
	repair_base(MAX_BASE_HEALTH)
	if not core_off():
		repair_core(MAX_CORE_INTEGRITY)
	return true


# --- Missions ---

func start_mission(mission_id: String) -> void:
	current_mission_id = mission_id
	mission_progress = {}
	mission_state = MissionState.ACTIVE
	EventBus.mission_started.emit(mission_id)


func end_mission(success: bool) -> void:
	var finished_id := current_mission_id
	mission_state = MissionState.COMPLETE if success else MissionState.FAILED
	current_mission_id = ""
	EventBus.mission_completed.emit(finished_id, success)


func abandon_mission() -> void:
	var abandoned_id := current_mission_id
	mission_state = MissionState.ABANDONED
	current_mission_id = ""
	EventBus.mission_abandoned.emit(abandoned_id)


# --- Market ---

func _reset_prices() -> void:
	raw_prices = {}
	for id in ItemData.ITEMS:
		if ItemData.is_raw(id):
			raw_prices[id] = ItemData.base_price(id)


func current_price(item_id: String) -> int:
	if ItemData.is_raw(item_id):
		return int(raw_prices.get(item_id, ItemData.base_price(item_id)))
	return ItemData.base_price(item_id)


## Nudges every raw good price up or down.
func roll_prices() -> void:
	for id in raw_prices:
		var base := ItemData.base_price(id)
		var moved := roundi(raw_prices[id] * randf_range(1.0 - PRICE_SWING, 1.0 + PRICE_SWING))
		raw_prices[id] = clampi(moved, roundi(base * 0.5), roundi(base * 1.5))


## The colonies' own trade (scripts/trade_sim.gd) pushes raw-good prices up and down.
func _trade_mod(colony_id: String, item_id: String) -> float:
	if not ItemData.is_raw(item_id):
		return 1.0
	return TradeSim.price_mod(colony_id, item_id)


func buy_price(item_id: String, colony_id: String) -> int:
	var factor := FALLEN_BUY_FACTOR if colony_id in fallen_colonies else 1.0
	return maxi(1, roundi(current_price(item_id) * factor * _trade_mod(colony_id, item_id)))


func sell_price(item_id: String, colony_id: String) -> int:
	var factor := FALLEN_SELL_FACTOR if colony_id in fallen_colonies else 1.0
	return maxi(1, roundi(current_price(item_id) * SELL_SHARE * factor * _trade_mod(colony_id, item_id)))


## False if unknown item or not enough qubits.
func buy_item(item_id: String, colony_id: String) -> bool:
	if not ItemData.exists(item_id):
		return false
	var price := buy_price(item_id, colony_id)
	if not spend_qubits(price):
		return false
	add_item(item_id)
	EventBus.item_purchased.emit(item_id, price)
	return true


## False if the player does not own the item.
func sell_item(item_id: String, colony_id: String) -> bool:
	if not ItemData.exists(item_id) or not has_item(item_id):
		return false
	var price := sell_price(item_id, colony_id)
	remove_item(item_id)
	add_qubits(price)
	EventBus.item_sold.emit(item_id, price)
	return true


## Sets, changes or (mode "") removes an automated trade. False if the order list is full.
func set_trade_order(item_id: String, mode: String, colony_id: String) -> bool:
	if mode == "":
		trade_orders.erase(item_id)
		return true
	if not trade_orders.has(item_id) and trade_orders.size() >= MAX_TRADE_ORDERS:
		return false
	trade_orders[item_id] = {"mode": mode, "colony": colony_id}
	return true


## Runs every automated trade once and moves raw prices. Called after each mission.
func run_trade_cycle() -> void:
	last_trade_log.clear()
	for id in trade_orders:
		var order: Dictionary = trade_orders[id]
		var colony_name := ColonyData.colony_name(order["colony"])
		var item_name := ItemData.item_name(id)
		if order["mode"] == "buy":
			var price := buy_price(id, order["colony"])
			if buy_item(id, order["colony"]):
				last_trade_log.append("Bought %s from %s for %d" % [item_name, colony_name, price])
			else:
				last_trade_log.append("Could not buy %s (not enough qubits)" % item_name)
		else:
			var price := sell_price(id, order["colony"])
			if sell_item(id, order["colony"]):
				last_trade_log.append("Sold %s to %s for %d" % [item_name, colony_name, price])
			else:
				last_trade_log.append("Could not sell %s (none owned)" % item_name)
	roll_prices()


# --- Inventory ---

func has_item(item_id: String) -> bool:
	return inventory.get(item_id, 0) > 0


func add_item(item_id: String, count: int = 1) -> void:
	if count <= 0:
		return
	inventory[item_id] = inventory.get(item_id, 0) + count
	if WeaponData.ORDER.has(item_id) and not loadout.has(item_id) and loadout.size() < LOADOUT_SLOTS:
		loadout.append(item_id)


func _weapon_ok(id: String) -> bool:
	return id == "energy_rifle" or (has_item(id) and can_use(id))


## Weapons the player carries, in slot order (only ones they own and may use).
func equipped_weapons() -> Array:
	var out: Array = []
	for id in loadout:
		var wid := str(id)
		if _weapon_ok(wid) and not out.has(wid):
			out.append(wid)
	if out.is_empty():
		out.append("energy_rifle")
	return out


func is_equipped(id: String) -> bool:
	return loadout.has(id)


## Equip or unequip. Returns false if refused (full, or it would leave no weapon).
func toggle_equipped(id: String) -> bool:
	if loadout.has(id):
		if equipped_weapons().size() <= 1 and equipped_weapons().has(id):
			return false
		loadout.erase(id)
		return true
	if not _weapon_ok(id) or loadout.size() >= LOADOUT_SLOTS:
		return false
	loadout.append(id)
	return true


## Returns false if the player does not have enough of the item.
func remove_item(item_id: String, count: int = 1) -> bool:
	if count <= 0 or inventory.get(item_id, 0) < count:
		return false
	inventory[item_id] -= count
	if inventory[item_id] == 0:
		inventory.erase(item_id)
	return true


# --- Colonies ---

func _on_survivor_rescued(survivor_name: String) -> void:
	if survivor_name not in rescued:
		rescued.append(survivor_name)
		save_game()


func mark_colony_fallen(colony_id: String) -> void:
	if colony_id in fallen_colonies:
		return
	fallen_colonies.append(colony_id)
	if colony_id not in memorials:
		memorials.append(colony_id)
	colony_progress[colony_id] = 0
	EventBus.colony_fell.emit(colony_id)


func mark_colony_retaken(colony_id: String) -> void:
	if colony_id not in fallen_colonies:
		return
	fallen_colonies.erase(colony_id)
	colony_progress.erase(colony_id)
	EventBus.colony_retaken.emit(colony_id)


func is_mission_done(mission_id: String) -> bool:
	return mission_id in completed_missions


## New contracts when the game day has changed since they were made. Finished ones are not replaced
## until the next day.
func refresh_contracts() -> void:
	if contract_day != day_count:
		contract_day = day_count
		contracts = []
		for mission in MissionData.make_contracts(day_count, rank_index):
			contracts.append(mission)
	_sync_contracts()


func _sync_contracts() -> void:
	MissionData.extra.clear()
	for mission in contracts:
		if typeof(mission) == TYPE_DICTIONARY:
			MissionData.extra.append(mission)


func _on_mission_completed(id: String, success: bool) -> void:
	run_trade_cycle()
	if success and id != "":
		broadcast("done_" + id)
	if success:
		add_gadget("grenade", 2)
		add_gadget("emp", 1)
	if success and MissionData.is_contract(id):
		for i in range(contracts.size() - 1, -1, -1):
			if str((contracts[i] as Dictionary).get("id", "")) == id:
				contracts.remove_at(i)
		_sync_contracts()
		missions_completed += 1
		bump_stat("contracts")
		broadcast("mission_%d" % missions_completed)
	elif success and id != "" and id not in completed_missions:
		completed_missions.append(id)
		missions_completed += 1
		broadcast("mission_%d" % missions_completed)
	load(LOAN_SCRIPT).tick()
	_advance_colonies(success)


## Retakes colonies that waited long enough, then may let a new one fall.
func _advance_colonies(success: bool) -> void:
	if success:
		for id in colony_progress.keys():
			colony_progress[id] += 1
			if colony_progress[id] >= retake_after():
				mark_colony_retaken(id)
				broadcast("first_retake")
				add_radio_entry("Colony retaken: %s" % ColonyData.colony_name(id),
					"%s is ours again. The swarm has been driven out and the traders are returning." % ColonyData.colony_name(id))
	var chance := FALL_CHANCE_WIN if success else FALL_CHANCE_LOSS
	if fallen_colonies.size() >= MAX_FALLEN or randf() >= chance:
		save_game()
		return
	var standing: Array[String] = []
	for id in ColonyData.ids():
		if id not in fallen_colonies:
			standing.append(id)
	if standing.is_empty():
		save_game()
		return
	var fallen_id: String = standing.pick_random()
	mark_colony_fallen(fallen_id)
	broadcast("first_fall")
	add_radio_entry("Colony lost: %s" % ColonyData.colony_name(fallen_id),
		"%s has stopped answering. The swarm took it. Win %d more missions and we will take it back. Until then it pays less and sells cheaper." % [
			ColonyData.colony_name(fallen_id), retake_after()])
	save_game()


# --- Radio and story ---

func _on_rank_promoted(new_index: int, old_index: int) -> void:
	for i in range(old_index + 1, new_index + 1):
		broadcast("rank_%d" % i)


## Plays a once-only transmission from StoryData.RADIO.
func broadcast(message_id: String) -> void:
	if message_id in radio_heard or not StoryData.RADIO.has(message_id):
		return
	radio_heard.append(message_id)
	var message: Dictionary = StoryData.RADIO[message_id]
	add_radio_entry(message["title"], message["text"])


func add_radio_entry(title: String, text: String) -> void:
	radio_log.append({"title": title, "text": text})
	while radio_log.size() > 60:
		radio_log.pop_front()
	EventBus.radio_message.emit(title)
	EventBus.radio_spoken.emit(title, text)


## Set up the story screen and open it.
func open_story(pages: Array, title: String, done_key: String = "", choices: Array = []) -> void:
	pending_story = {"pages": pages, "title": title, "done": done_key, "choices": choices}
	SceneLoader.go(STORY_SCENE)


func finish_story(done_key: String) -> void:
	if done_key == "intro":
		has_seen_intro = true
		save_game()


func can_make_final_choice() -> bool:
	return ending == "" and rank_index >= RANK_NAMES.size() - 1


func choose_ending(choice: String) -> void:
	ending = choice
	save_game()
	var ending_pages: Array = (StoryData.ENDINGS[choice] as Array).duplicate()
	if is_mission_done("fever_dream") and StoryData.ARC_EPILOGUE.has(choice):
		ending_pages.append(StoryData.ARC_EPILOGUE[choice])
	pending_story = {
		"pages": ending_pages,
		"title": "ENDING",
		"done": "",
	}


# --- Save / load ---

func has_save() -> bool:
	for slot in range(1, SLOT_COUNT + 1):
		if has_slot(slot):
			return true
	return false


# --- Login: the username, its own save file, and the list of users on this computer ---

## The logged-in username ("" until someone logs in).
var player_name := ""
var known_users: Array = []


## The name the game calls you by.
func display_name() -> String:
	return player_name if player_name != "" else "Keeper"


## Letters, digits, spaces, dot, dash and underscore only, trimmed, at most NAME_MAX long.
func clean_name(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges():
		var code := ch.unicode_at(0)
		var ok := (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122)
		if ok or ch == " " or ch == "." or ch == "-" or ch == "_":
			out += ch
	return out.strip_edges().left(NAME_MAX)


func _slug(user: String) -> String:
	var out := ""
	for ch in user.to_lower():
		var code := ch.unicode_at(0)
		out += ch if ((code >= 48 and code <= 57) or (code >= 97 and code <= 122)) else "_"
	return out


func save_path() -> String:
	if player_name == "":
		return SAVE_PATH
	return "user://lighthouse_save_%s.json" % _slug(player_name)


func _load_profile() -> void:
	var config := ConfigFile.new()
	if SaveVault.load_config(config, PROFILE_PATH) != OK:
		return
	player_name = clean_name(str(config.get_value("profile", "name", "")))
	var users: Variant = config.get_value("profile", "users", [])
	known_users = []
	if typeof(users) == TYPE_ARRAY:
		for entry in users:
			var cleaned := clean_name(str(entry))
			if cleaned != "" and not known_users.has(cleaned):
				known_users.append(cleaned)


func _save_profile() -> void:
	var config := ConfigFile.new()
	config.set_value("profile", "name", player_name)
	config.set_value("profile", "users", known_users)
	SaveVault.save_config(config, PROFILE_PATH)


## Logs in as this username (a new one starts fresh; a known one gets its own save).
## Returns false if the name is empty after cleaning.
func login(raw: String) -> bool:
	var cleaned := clean_name(raw)
	if cleaned == "":
		return false
	# The first user on a computer adopts the old single save, so nobody loses progress.
	var first_ever := known_users.is_empty()
	var matched := ""
	for existing in known_users:
		if str(existing).to_lower() == cleaned.to_lower():
			matched = str(existing)
	if matched != "":
		cleaned = matched
	elif not known_users.has(cleaned):
		known_users.append(cleaned)
	player_name = cleaned
	if first_ever and FileAccess.file_exists(SAVE_PATH) and not FileAccess.file_exists(save_path()):
		DirAccess.copy_absolute(SAVE_PATH, save_path())
	_save_profile()
	new_game()
	load_game()
	return true


## Removes a user from this computer and deletes their save. The user who is logged in cannot be
## deleted. Returns true when the user was removed.
func delete_user(user: String) -> bool:
	var found := ""
	for existing in known_users:
		if str(existing).to_lower() == user.to_lower():
			found = str(existing)
	if found == "" or found.to_lower() == player_name.to_lower():
		return false
	known_users.erase(found)
	Accounts.remove(found)
	for slot in range(1, SLOT_COUNT + 1):
		var path := "user://lighthouse_save_%s.json" % _slug(found)
		if slot > 1:
			path = path.trim_suffix(".json") + "_slot%d.json" % slot
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(path + suffix)
	_save_profile()
	return true


## Slot 1 is the autosave (written by the game itself); slots 2 to 10 are the player's own.
const SLOT_COUNT := 10


func slot_path(slot: int) -> String:
	if slot <= 1:
		return save_path()
	return save_path().trim_suffix(".json") + "_slot%d.json" % slot


## What a slot shows: {} when empty or unreadable, else time, rank, points, qubits, day, missions, colonies.
func slot_info(slot: int) -> Dictionary:
	if not FileAccess.file_exists(slot_path(slot)) and not FileAccess.file_exists(slot_path(slot) + ".bak"):
		return {}
	var parsed: Variant = JSON.parse_string(SaveVault.read_text(slot_path(slot)))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var meta: Variant = (parsed as Dictionary).get("_meta", {})
	if typeof(meta) == TYPE_DICTIONARY:
		return meta
	return {"time": "", "points": int((parsed as Dictionary).get("points", 0)), "qubits": int((parsed as Dictionary).get("qubits", 0))}


func has_slot(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


## The autosave, called by the game all the time.
func save_game() -> void:
	_write_slot(1)


## A manual save into slot 2 to 10. Returns false for a bad slot or a failed write.
func save_to_slot(slot: int) -> bool:
	if slot < 2 or slot > SLOT_COUNT:
		return false
	return _write_slot(slot)


func _write_slot(slot: int) -> bool:
	var data := _snapshot()
	var standing := ColonyData.COLONIES.size() - fallen_colonies.size()
	data["_meta"] = {
		"time": Time.get_datetime_string_from_system(false, true),
		"rank": get_rank_name(), "points": points, "qubits": qubits, "day": day_count,
		"missions": missions_completed, "colonies": standing,
	}
	if not SaveVault.write_text(slot_path(slot), JSON.stringify(data)):
		push_warning("Could not write the save file.")
		return false
	return true


func _snapshot() -> Dictionary:
	var data := {
		"qubits": qubits,
		"points": points,
		"base_health": base_health,
		"core_integrity": core_integrity,
		"inventory": inventory,
		"loadout": loadout,
		"fallen_colonies": fallen_colonies,
		"rescued": rescued,
		"garrison": garrison,
		"day_count": day_count,
		"wounded": wounded,
		"fallen_soldiers": fallen_soldiers,
		"auto_dispatch": auto_dispatch,
		"memorials": memorials,
		"has_seen_intro": has_seen_intro,
		"raw_prices": raw_prices,
		"trade_orders": trade_orders,
		"missions_completed": missions_completed,
		"stats": stats,
		"ribbons": ribbons,
		"completed_missions": completed_missions,
		"contracts": contracts,
		"gadgets": gadgets,
		"tower_levels": tower_levels,
		"missile_day": missile_day,
		"hive": hive,
		"expedition": expedition,
		"weapon_levels": weapon_levels,
		"contract_day": contract_day,
		"colony_progress": colony_progress,
		"radio_heard": radio_heard,
		"radio_log": radio_log,
		"ending": ending,
		"loans": loans,
		"loan_requests": loan_requests,
		"loan_news": loan_news,
		"next_loan_id": next_loan_id,
		"npc_flags": npc_flags,
		"npc_bond": npc_bond,
	}
	return data


## Returns true if a save was found and loaded. Slot 1 is the autosave.
func load_game(slot: int = 1) -> bool:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(SaveVault.read_text(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	autosave_armed = true
	qubits = int(data.get("qubits", STARTING_QUBITS))
	points = int(data.get("points", 0))
	base_health = int(data.get("base_health", MAX_BASE_HEALTH))
	core_integrity = int(data.get("core_integrity", MAX_CORE_INTEGRITY))
	has_seen_intro = bool(data.get("has_seen_intro", false))
	inventory = {}
	var saved_inventory: Variant = data.get("inventory", {})
	if typeof(saved_inventory) == TYPE_DICTIONARY:
		for key in saved_inventory:
			inventory[str(key)] = int(saved_inventory[key])
	loadout = []
	var saved_loadout: Variant = data.get("loadout", null)
	if typeof(saved_loadout) == TYPE_ARRAY:
		for wid in saved_loadout:
			loadout.append(str(wid))
	else:
		for wid in WeaponData.ORDER:
			if loadout.size() < LOADOUT_SLOTS and (wid == "energy_rifle" or inventory.get(wid, 0) > 0):
				loadout.append(wid)
	# Older saves: everyone now starts with a helicopter beside the fighter jet.
	if not inventory.has("helicopter"):
		inventory["helicopter"] = 1
	if not inventory.has("buggy"):
		inventory["buggy"] = 1
	fallen_colonies.clear()
	var saved_fallen: Variant = data.get("fallen_colonies", [])
	if typeof(saved_fallen) == TYPE_ARRAY:
		for colony in saved_fallen:
			fallen_colonies.append(str(colony))
	rescued.clear()
	var saved_rescued: Variant = data.get("rescued", [])
	if typeof(saved_rescued) == TYPE_ARRAY:
		for survivor in saved_rescued:
			rescued.append(str(survivor))
	auto_dispatch = bool(data.get("auto_dispatch", true))
	garrison.clear()
	garrison_transit.clear()
	var saved_garrison: Variant = data.get("garrison", {})
	if typeof(saved_garrison) == TYPE_DICTIONARY:
		for colony in saved_garrison:
			var n := int(saved_garrison[colony])
			if n > 0:
				garrison[str(colony)] = n
	wounded.clear()
	var saved_wounded: Variant = data.get("wounded", [])
	if typeof(saved_wounded) == TYPE_ARRAY:
		for w in saved_wounded:
			if typeof(w) == TYPE_DICTIONARY:
				wounded.append({"name": str(w.get("name", "Pvt")), "colony": str(w.get("colony", "")), "left": float(w.get("left", 4.0 * DAY_SECONDS))})
	fallen_soldiers.clear()
	var saved_soldiers: Variant = data.get("fallen_soldiers", [])
	if typeof(saved_soldiers) == TYPE_ARRAY:
		for n in saved_soldiers:
			fallen_soldiers.append(str(n))
	memorials.clear()
	var saved_memorials: Variant = data.get("memorials", [])
	if typeof(saved_memorials) == TYPE_ARRAY:
		for colony in saved_memorials:
			memorials.append(str(colony))
	for colony in fallen_colonies:
		if colony not in memorials:
			memorials.append(colony)
	day_count = int(data.get("day_count", 0))
	missions_completed = int(data.get("missions_completed", 0))
	var saved_stats: Variant = data.get("stats", {})
	stats = saved_stats if typeof(saved_stats) == TYPE_DICTIONARY else {}
	var saved_ribbons: Variant = data.get("ribbons", [])
	ribbons = saved_ribbons if typeof(saved_ribbons) == TYPE_ARRAY else []
	completed_missions.clear()
	var saved_done: Variant = data.get("completed_missions", [])
	if typeof(saved_done) == TYPE_ARRAY:
		for done_id in saved_done:
			completed_missions.append(str(done_id))
	var saved_contracts: Variant = data.get("contracts", [])
	contracts = saved_contracts if typeof(saved_contracts) == TYPE_ARRAY else []
	contract_day = int(data.get("contract_day", -1))
	refresh_contracts()
	var saved_gadgets: Variant = data.get("gadgets", null)
	gadgets = (saved_gadgets as Dictionary) if typeof(saved_gadgets) == TYPE_DICTIONARY else {"grenade": 3, "emp": 1}
	var saved_towers: Variant = data.get("tower_levels", null)
	if typeof(saved_towers) == TYPE_DICTIONARY:
		tower_levels = saved_towers
	else:
		# An older save: the turrets you already owned stand on the first pads, level 1.
		tower_levels = {}
		for pad in usable_turrets():
			tower_levels[str(pad)] = 1
	missile_day = int(data.get("missile_day", -1))
	hive = (data.get("hive", {}) as Dictionary).duplicate(true)
	expedition = (data.get("expedition", {}) as Dictionary).duplicate(true)
	var saved_levels: Variant = data.get("weapon_levels", {})
	weapon_levels = (saved_levels as Dictionary) if typeof(saved_levels) == TYPE_DICTIONARY else {}
	ending = str(data.get("ending", ""))
	colony_progress = {}
	var saved_progress: Variant = data.get("colony_progress", {})
	if typeof(saved_progress) == TYPE_DICTIONARY:
		for key in saved_progress:
			if str(key) in fallen_colonies:
				colony_progress[str(key)] = int(saved_progress[key])
	for id in fallen_colonies:
		if not colony_progress.has(id):
			colony_progress[id] = 0
	radio_heard.clear()
	var saved_heard: Variant = data.get("radio_heard", [])
	if typeof(saved_heard) == TYPE_ARRAY:
		for id in saved_heard:
			radio_heard.append(str(id))
	radio_log.clear()
	var saved_log: Variant = data.get("radio_log", [])
	if typeof(saved_log) == TYPE_ARRAY:
		for entry in saved_log:
			if typeof(entry) == TYPE_DICTIONARY:
				radio_log.append({"title": str(entry.get("title", "")), "text": str(entry.get("text", ""))})
	_reset_prices()
	var saved_prices: Variant = data.get("raw_prices", {})
	if typeof(saved_prices) == TYPE_DICTIONARY:
		for key in saved_prices:
			if raw_prices.has(str(key)):
				raw_prices[str(key)] = int(saved_prices[key])
	trade_orders = {}
	var saved_orders: Variant = data.get("trade_orders", {})
	if typeof(saved_orders) == TYPE_DICTIONARY:
		for key in saved_orders:
			var order: Variant = saved_orders[key]
			if typeof(order) == TYPE_DICTIONARY and ItemData.exists(str(key)):
				trade_orders[str(key)] = {"mode": str(order.get("mode", "buy")), "colony": str(order.get("colony", "ashgrove"))}
	loans = load(LOAN_SCRIPT).clean_loans(data.get("loans", []))
	loan_requests = load(LOAN_SCRIPT).clean_requests(data.get("loan_requests", []))
	loan_news.clear()
	var saved_news: Variant = data.get("loan_news", [])
	if typeof(saved_news) == TYPE_ARRAY:
		for line in saved_news:
			loan_news.append(str(line))
	next_loan_id = int(data.get("next_loan_id", 0))
	npc_flags = {}
	npc_bond = {}
	var saved_flags: Variant = data.get("npc_flags", {})
	if typeof(saved_flags) == TYPE_DICTIONARY:
		for key in saved_flags:
			npc_flags[str(key)] = bool(saved_flags[key])
	var saved_bond: Variant = data.get("npc_bond", {})
	if typeof(saved_bond) == TYPE_DICTIONARY:
		for key in saved_bond:
			npc_bond[str(key)] = int(saved_bond[key])
	rank_index = 0
	_update_rank()
	_emit_all()
	return true


func _emit_all() -> void:
	EventBus.qubits_changed.emit(qubits)
	EventBus.points_changed.emit(points)
	EventBus.base_health_changed.emit(base_health, MAX_BASE_HEALTH)
	EventBus.core_integrity_changed.emit(core_integrity, MAX_CORE_INTEGRITY)
