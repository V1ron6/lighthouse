extends RefCounted
## Mission definitions: 20 main missions, the 10-mission "Hallucination" arc (Stage 99) and daily
## contracts that are generated fresh every game day (see make_contracts).
##   type             "eliminate" (kill `goal` aliens), "survive" (last `goal` seconds),
##                    "hunt" (kill `goal` of `target`), "boss" (kill the Queen)
##   goal             kills, seconds, or number of the target type
##   target           alien type to hunt (hunt missions only)
##   mix              spawn weights: scout, soldier, flyer, heavy
##   risk             1 to 3, shown to the player. Higher risk pays more.
##   min_rank         rank index needed (0 = Recruit)
##   attack_chance    chance (0 to 1) that the base is attacked during the mission
##   attack_after     seconds into the mission when the attack hits (plus or minus 5)
##   attack_strength  number of attackers in the base attack
## New in Stage 99 (all optional):
##   type "rescue"    free `goal` stranded survivors (walk up to their pods)
##   type "retrieve"  collect `goal` cargo crates lying around the site
##   type "nest"      destroy `goal` hive nests; they keep spawning aliens until they fall
##   type "defend"    keep the relay generator alive for `goal` seconds
##   requires         ids of missions that must be won first
##   time_limit       seconds inside the site before the mission is lost
##   par              seconds for the "swift" bonus (0 or missing: no swift bonus)
##   mods             modifiers always on for this mission (see MODS)

const MISSIONS: Array[Dictionary] = [
	{
		"id": "perimeter_sweep",
		"name": "Perimeter sweep",
		"description": "Clear scouts from the outer ring.",
		"type": "eliminate",
		"goal": 8,
		"mix": {"scout": 1},
		"risk": 1,
		"min_rank": 0,
		"reward_qubits": 300,
		"reward_points": 40,
		"attack_chance": 0.35,
		"attack_after": 25.0,
		"attack_strength": 4,
	},
	{
		"id": "night_watch",
		"name": "Night watch",
		"description": "Hold your ground until dawn. Scouts only.",
		"type": "survive",
		"goal": 60,
		"mix": {"scout": 1},
		"risk": 1,
		"min_rank": 0,
		"reward_qubits": 350,
		"reward_points": 45,
		"attack_chance": 0.35,
		"attack_after": 25.0,
		"attack_strength": 4,
	},
	{
		"id": "supply_run",
		"name": "Supply run",
		"description": "Clear the road. A few soldiers have been seen.",
		"type": "eliminate",
		"goal": 10,
		"mix": {"scout": 0.85, "soldier": 0.15},
		"risk": 1,
		"min_rank": 0,
		"reward_qubits": 400,
		"reward_points": 50,
		"attack_chance": 0.35,
		"attack_after": 28.0,
		"attack_strength": 5,
	},
	{
		"id": "nest_raid",
		"name": "Nest raid",
		"description": "Hit the nest and thin out the swarm.",
		"type": "eliminate",
		"goal": 14,
		"mix": {"scout": 0.8, "soldier": 0.2},
		"risk": 2,
		"min_rank": 1,
		"reward_qubits": 700,
		"reward_points": 90,
		"attack_chance": 0.6,
		"attack_after": 30.0,
		"attack_strength": 8,
	},
	{
		"id": "signal_tower",
		"name": "Signal tower",
		"description": "Protect the relay until the signal goes out.",
		"type": "survive",
		"goal": 90,
		"mix": {"scout": 0.75, "soldier": 0.25},
		"risk": 2,
		"min_rank": 1,
		"reward_qubits": 750,
		"reward_points": 95,
		"attack_chance": 0.6,
		"attack_after": 30.0,
		"attack_strength": 8,
	},
	{
		"id": "soldier_hunt",
		"name": "Soldier hunt",
		"description": "Soldiers are organising. Take six of them down.",
		"type": "hunt",
		"goal": 6,
		"target": "soldier",
		"mix": {"scout": 0.4, "soldier": 0.6},
		"risk": 2,
		"min_rank": 1,
		"reward_qubits": 800,
		"reward_points": 100,
		"attack_chance": 0.6,
		"attack_after": 30.0,
		"attack_strength": 8,
	},
	{
		"id": "skyfall",
		"name": "Skyfall",
		"description": "Flyers are circling the ridge. Bring five down.",
		"type": "hunt",
		"goal": 5,
		"target": "flyer",
		"mix": {"scout": 0.4, "flyer": 0.6},
		"risk": 2,
		"min_rank": 2,
		"reward_qubits": 1000,
		"reward_points": 120,
		"attack_chance": 0.6,
		"attack_after": 32.0,
		"attack_strength": 9,
	},
	{
		"id": "relay_defence",
		"name": "Relay defence",
		"description": "Survive two minutes against a mixed assault.",
		"type": "survive",
		"goal": 120,
		"mix": {"scout": 0.5, "soldier": 0.4, "flyer": 0.1},
		"risk": 2,
		"min_rank": 2,
		"reward_qubits": 1000,
		"reward_points": 125,
		"attack_chance": 0.6,
		"attack_after": 32.0,
		"attack_strength": 9,
	},
	{
		"id": "deep_strike",
		"name": "Deep strike",
		"description": "Push deep into alien ground. Big reward, big risk.",
		"type": "eliminate",
		"goal": 22,
		"mix": {"scout": 0.5, "soldier": 0.3, "flyer": 0.2},
		"risk": 3,
		"min_rank": 2,
		"reward_qubits": 1400,
		"reward_points": 180,
		"attack_chance": 0.85,
		"attack_after": 35.0,
		"attack_strength": 12,
	},
	{
		"id": "armour_breaker",
		"name": "Armour breaker",
		"description": "Heavies lead the swarm. Break three. Shoot when their chest glows.",
		"type": "hunt",
		"goal": 3,
		"target": "heavy",
		"mix": {"scout": 0.3, "soldier": 0.3, "heavy": 0.4},
		"risk": 3,
		"min_rank": 3,
		"reward_qubits": 1600,
		"reward_points": 200,
		"attack_chance": 0.85,
		"attack_after": 35.0,
		"attack_strength": 12,
	},
	{
		"id": "long_night",
		"name": "Long night",
		"description": "Two and a half minutes of everything they have.",
		"type": "survive",
		"goal": 150,
		"mix": {"scout": 0.4, "soldier": 0.35, "flyer": 0.15, "heavy": 0.1},
		"risk": 3,
		"min_rank": 3,
		"reward_qubits": 1700,
		"reward_points": 210,
		"attack_chance": 0.85,
		"attack_after": 35.0,
		"attack_strength": 12,
	},
	{
		"id": "hive_approach",
		"name": "Hive approach",
		"description": "Fight through the outer hive.",
		"type": "eliminate",
		"goal": 30,
		"mix": {"scout": 0.35, "soldier": 0.3, "flyer": 0.2, "heavy": 0.15},
		"risk": 3,
		"min_rank": 3,
		"reward_qubits": 1900,
		"reward_points": 240,
		"attack_chance": 0.85,
		"attack_after": 35.0,
		"attack_strength": 13,
	},
	{
		"id": "sky_hunters",
		"name": "Sky hunters",
		"description": "Ten flyers. Clear the air.",
		"type": "hunt",
		"goal": 10,
		"target": "flyer",
		"mix": {"scout": 0.2, "soldier": 0.2, "flyer": 0.6},
		"risk": 3,
		"min_rank": 4,
		"reward_qubits": 2100,
		"reward_points": 260,
		"attack_chance": 0.85,
		"attack_after": 38.0,
		"attack_strength": 13,
	},
	{
		"id": "iron_gate",
		"name": "Iron gate",
		"description": "Five heavies guard the gate. Break them.",
		"type": "hunt",
		"goal": 5,
		"target": "heavy",
		"mix": {"scout": 0.2, "soldier": 0.3, "heavy": 0.5},
		"risk": 3,
		"min_rank": 4,
		"reward_qubits": 2300,
		"reward_points": 290,
		"attack_chance": 0.85,
		"attack_after": 38.0,
		"attack_strength": 14,
	},
	{
		"id": "siege",
		"name": "Siege",
		"description": "Three minutes under siege.",
		"type": "survive",
		"goal": 180,
		"mix": {"scout": 0.3, "soldier": 0.3, "flyer": 0.2, "heavy": 0.2},
		"risk": 3,
		"min_rank": 4,
		"reward_qubits": 2500,
		"reward_points": 320,
		"attack_chance": 0.9,
		"attack_after": 38.0,
		"attack_strength": 14,
	},
	{
		"id": "swarm_heart",
		"name": "Swarm heart",
		"description": "Forty kills in the heart of the swarm.",
		"type": "eliminate",
		"goal": 40,
		"mix": {"scout": 0.3, "soldier": 0.3, "flyer": 0.2, "heavy": 0.2},
		"risk": 3,
		"min_rank": 5,
		"reward_qubits": 2800,
		"reward_points": 360,
		"attack_chance": 0.9,
		"attack_after": 40.0,
		"attack_strength": 15,
	},
	{
		"id": "black_wing",
		"name": "Black wing",
		"description": "Fourteen flyers. The sky must be ours.",
		"type": "hunt",
		"goal": 14,
		"target": "flyer",
		"mix": {"scout": 0.15, "soldier": 0.15, "flyer": 0.7},
		"risk": 3,
		"min_rank": 5,
		"reward_qubits": 3000,
		"reward_points": 380,
		"attack_chance": 0.9,
		"attack_after": 40.0,
		"attack_strength": 15,
	},
	{
		"id": "last_bastion",
		"name": "Last bastion",
		"description": "Four minutes. Hold.",
		"type": "survive",
		"goal": 240,
		"mix": {"scout": 0.25, "soldier": 0.3, "flyer": 0.2, "heavy": 0.25},
		"risk": 3,
		"min_rank": 5,
		"reward_qubits": 3300,
		"reward_points": 420,
		"attack_chance": 0.9,
		"attack_after": 40.0,
		"attack_strength": 16,
	},
	{
		"id": "harvest_gate",
		"name": "Harvest gate",
		"description": "Fifty kills at the gate of the harvest.",
		"type": "eliminate",
		"goal": 50,
		"mix": {"scout": 0.2, "soldier": 0.3, "flyer": 0.2, "heavy": 0.3},
		"risk": 3,
		"min_rank": 6,
		"reward_qubits": 3800,
		"reward_points": 480,
		"attack_chance": 0.9,
		"attack_after": 42.0,
		"attack_strength": 16,
	},
	{
		"id": "lost_patrol",
		"name": "Lost patrol",
		"description": "A patrol went silent near the ridge. Find the survivors before the scouts do.",
		"type": "rescue", "goal": 3, "mix": {"scout": 0.8, "soldier": 0.2}, "risk": 1, "min_rank": 1,
		"reward_qubits": 600, "reward_points": 70, "attack_chance": 0.3, "attack_after": 30.0, "attack_strength": 5,
	},
	{
		"id": "dead_drop",
		"name": "Dead drop",
		"description": "Supply crates fell short of the lighthouse. Collect them all.",
		"type": "retrieve", "goal": 4, "mix": {"scout": 0.7, "soldier": 0.3}, "risk": 1, "min_rank": 1,
		"reward_qubits": 650, "reward_points": 70, "attack_chance": 0.3, "attack_after": 30.0, "attack_strength": 5,
	},
	{
		"id": "hive_tap",
		"name": "Hive tap",
		"description": "Two brood nests feed the scouts. Burn them out.",
		"type": "nest", "goal": 2, "mix": {"scout": 0.6, "soldier": 0.4}, "risk": 2, "min_rank": 2,
		"reward_qubits": 1100, "reward_points": 120, "attack_chance": 0.5, "attack_after": 35.0, "attack_strength": 8,
	},
	{
		"id": "hold_the_relay",
		"name": "Hold the relay",
		"description": "The radio relay must stay up for ninety seconds. Do not let them reach it.",
		"type": "defend", "goal": 90, "mix": {"scout": 0.5, "soldier": 0.4, "flyer": 0.1}, "risk": 2, "min_rank": 2,
		"reward_qubits": 1200, "reward_points": 130, "attack_chance": 0.5, "attack_after": 35.0, "attack_strength": 8,
	},
	{
		"id": "lightning_raid",
		"name": "Lightning raid",
		"description": "Fifteen kills in a hundred seconds. No time to think.",
		"type": "eliminate", "goal": 15, "mix": {"scout": 0.5, "soldier": 0.4, "heavy": 0.1}, "risk": 2, "min_rank": 3,
		"reward_qubits": 1500, "reward_points": 170, "attack_chance": 0.4, "attack_after": 30.0, "attack_strength": 9,
		"time_limit": 100.0, "par": 70.0,
	},
	{
		"id": "ghost_signal",
		"name": "Ghost signal",
		"description": "Five voices on a dead channel. Some of them are not human. Reach the pods.",
		"type": "rescue", "goal": 5, "mix": {"scout": 0.4, "soldier": 0.35, "flyer": 0.25}, "risk": 2, "min_rank": 3,
		"reward_qubits": 1700, "reward_points": 190, "attack_chance": 0.6, "attack_after": 35.0, "attack_strength": 10,
		"requires": ["lost_patrol"],
	},
	{
		"id": "burn_the_brood",
		"name": "Burn the brood",
		"description": "Four nests in a ring. Break the ring.",
		"type": "nest", "goal": 4, "mix": {"scout": 0.3, "soldier": 0.4, "heavy": 0.3}, "risk": 3, "min_rank": 4,
		"reward_qubits": 2400, "reward_points": 280, "attack_chance": 0.8, "attack_after": 38.0, "attack_strength": 13,
		"requires": ["hive_tap"],
	},
	{
		"id": "convoy_salvage",
		"name": "Convoy salvage",
		"description": "A convoy was cut to pieces. Seven crates are worth the trip.",
		"type": "retrieve", "goal": 7, "mix": {"scout": 0.3, "soldier": 0.3, "flyer": 0.2, "heavy": 0.2}, "risk": 3, "min_rank": 4,
		"reward_qubits": 2500, "reward_points": 280, "attack_chance": 0.8, "attack_after": 38.0, "attack_strength": 13,
		"requires": ["dead_drop"],
	},
	{
		"id": "siege_of_the_relay",
		"name": "Siege of the relay",
		"description": "Three minutes. The whole swarm wants that antenna.",
		"type": "defend", "goal": 180, "mix": {"scout": 0.25, "soldier": 0.3, "flyer": 0.2, "heavy": 0.25}, "risk": 3, "min_rank": 5,
		"reward_qubits": 3200, "reward_points": 380, "attack_chance": 0.9, "attack_after": 40.0, "attack_strength": 15,
		"requires": ["hold_the_relay"],
	},
	{
		"id": "fever_dream",
		"name": "Fever dream",
		"description": "The swarm is broadcasting inside our heads. Silence the relay that carries it.",
		"type": "defend", "goal": 240, "mix": {"scout": 0.2, "soldier": 0.3, "flyer": 0.25, "heavy": 0.25}, "risk": 3, "min_rank": 6,
		"reward_qubits": 5000, "reward_points": 600, "attack_chance": 0.9, "attack_after": 45.0, "attack_strength": 16,
		"requires": ["ghost_signal", "burn_the_brood", "convoy_salvage", "siege_of_the_relay"],
		"mods": ["swarm"],
	},
	{
		"id": "the_mothership",
		"name": "The Queen",
		"description": "She rules the hive: a huge, clever heavy with a crown of bone. Cut down her guards as she calls them and break her armour when her core opens.",
		"type": "boss",
		"goal": 1,
		"mix": {"scout": 1},
		"risk": 3,
		"min_rank": 6,
		"reward_qubits": 6000,
		"reward_points": 800,
		"attack_chance": 0.0,
		"attack_after": 40.0,
		"attack_strength": 16,
	},
]


## Today's contracts (set by GameManager). They are looked up like any other mission.
static var extra: Array[Dictionary] = []

## Modifiers: id -> [label, reward multiplier, what it does].
const MODS := {
	"swarm": ["Swarm", 1.25, "More aliens at once"],
	"ambush": ["Ambush", 1.15, "Ambushes are more likely"],
	"elite": ["Elite guard", 1.3, "Soldiers and heavies lead the attack"],
	"supply": ["Supply line", 0.9, "Supply drops are more likely"],
	"blitz": ["Blitz", 1.2, "A tight time limit"],
}

const NAMES_A := ["Silent", "Broken", "Crimson", "Hollow", "Iron", "Last", "Pale", "Burning", "Distant", "Cold"]
const NAMES_B := ["Ridge", "Harbour", "Signal", "Crossing", "Furnace", "Lantern", "Outpost", "Tide", "Orchard", "Spire"]


static func all() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for mission in extra:
		list.append(mission)
	for mission in MISSIONS:
		list.append(mission)
	return list


static func get_mission(id: String) -> Dictionary:
	for mission in MISSIONS:
		if mission["id"] == id:
			return mission
	for mission in extra:
		if mission["id"] == id:
			return mission
	return {}


static func is_contract(id: String) -> bool:
	return id.begins_with("c_")


## A slot number for the mission's site. Contracts share slots 30 to 49 so they stay close.
static func site_index(id: String) -> int:
	for i in MISSIONS.size():
		if str(MISSIONS[i]["id"]) == id:
			return i
	return 30 + absi(hash(id)) % 20


## "" when the mission can be started, otherwise why not.
static func lock_reason(mission: Dictionary) -> String:
	if GameManager.rank_index < int(mission["min_rank"]):
		return "Locked: needs %s" % GameManager.RANK_NAMES[int(mission["min_rank"])]
	for needed in mission.get("requires", []):
		if not GameManager.is_mission_done(str(needed)):
			var before := get_mission(str(needed))
			return "Locked: win %s first" % str(before.get("name", needed))
	return ""


static func par_time(mission: Dictionary) -> float:
	if mission.has("par"):
		return float(mission["par"])
	var goal := float(mission["goal"])
	match str(mission["type"]):
		"eliminate":
			return goal * 10.0
		"hunt":
			return goal * 16.0
		"rescue":
			return goal * 30.0
		"retrieve":
			return goal * 25.0
		"nest":
			return goal * 70.0
	return 0.0


static func objective_text(mission: Dictionary) -> String:
	var goal := int(mission["goal"])
	match str(mission["type"]):
		"eliminate":
			return "Eliminate %d hostiles" % goal
		"hunt":
			return "Hunt down %d %ss" % [goal, str(mission.get("target", "alien"))]
		"survive":
			return "Hold out for %d seconds" % goal
		"rescue":
			return "Free %d stranded survivors" % goal
		"retrieve":
			return "Collect %d cargo crates" % goal
		"nest":
			return "Destroy %d hive nests" % goal
		"defend":
			return "Keep the relay alive for %d seconds" % goal
		"boss":
			return "Destroy the Queen"
	return "Complete the goal (%d)" % goal


## Three fresh contracts for one game day, scaled to the player's rank. Same day and rank, same list.
static func make_contracts(day: int, rank: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 7919 + 17
	var kinds: Array = ["eliminate", "hunt", "survive", "rescue", "retrieve", "nest", "defend"]
	var out: Array[Dictionary] = []
	for slot in 3:
		var kind: String = kinds[rng.randi() % kinds.size()]
		var risk := clampi(1 + floori(float(rank) / 3.0), 1, 3)
		var goal := 8 + rank * 3
		var target := ""
		match kind:
			"hunt":
				var pool: Array = ["scout", "soldier"] if rank < 2 else (["soldier", "heavy", "flyer"] if rank < 4 else ["heavy", "flyer"])
				target = pool[rng.randi() % pool.size()]
				goal = 5 + rank * 2
			"survive":
				goal = 50 + rank * 20
			"rescue":
				goal = clampi(2 + floori(float(rank) / 2.0), 3, 6)
			"retrieve":
				goal = clampi(3 + floori(float(rank) / 2.0), 3, 7)
			"nest":
				goal = clampi(1 + floori(float(rank) / 2.0), 1, 4)
			"defend":
				goal = 60 + rank * 15
		var mix := {"scout": 0.8, "soldier": 0.2}
		if risk == 2:
			mix = {"scout": 0.4, "soldier": 0.35, "flyer": 0.15, "heavy": 0.1}
		elif risk == 3:
			mix = {"scout": 0.2, "soldier": 0.3, "flyer": 0.25, "heavy": 0.25}
		var desc: String = {
			"eliminate": "Clear the area. Kill %d." % goal,
			"hunt": "Hunt %d %ss.",
			"survive": "Hold the position for %d seconds." % goal,
			"rescue": "%d survivors are stranded out there." % goal,
			"retrieve": "%d crates to bring in." % goal,
			"nest": "%d brood nests to burn." % goal,
			"defend": "Protect the relay for %d seconds." % goal,
		}[kind]
		if kind == "hunt":
			desc = desc % [goal, target]
		var mission := {
			"id": "c_%d_%d" % [day, slot],
			"name": "Contract: %s %s" % [NAMES_A[rng.randi() % NAMES_A.size()], NAMES_B[rng.randi() % NAMES_B.size()]],
			"description": desc,
			"type": kind, "goal": goal, "mix": mix, "risk": risk, "min_rank": 0,
			"reward_qubits": 300 + rank * 220 + goal * 25 * risk,
			"reward_points": 30 + rank * 25,
			"attack_chance": 0.3 + 0.1 * float(risk), "attack_after": 30.0, "attack_strength": 3 + rank * 2,
			"mods": [],
		}
		if target != "":
			mission["target"] = target
		if rng.randf() < 0.5:
			var picks := ["swarm", "ambush", "elite", "supply"]
			mission["mods"] = [picks[rng.randi() % picks.size()]]
		out.append(mission)
	return out
