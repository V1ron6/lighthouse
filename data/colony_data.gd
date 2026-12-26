extends RefCounted
## The fourteen NPC colonies (ten at first, four more added in Stage 94). Trade partners for the Market.
## A fallen colony pays less when you sell and charges less when you buy.

const COLONIES: Array[Dictionary] = [
	{"id": "ashgrove", "name": "Ashgrove"},
	{"id": "northreach", "name": "Northreach"},
	{"id": "helix_point", "name": "Helix Point"},
	{"id": "dunmore", "name": "Dunmore"},
	{"id": "sable_bay", "name": "Sable Bay"},
	{"id": "ironvale", "name": "Ironvale"},
	{"id": "kestrel_hold", "name": "Kestrel Hold"},
	{"id": "lumen_reach", "name": "Lumen Reach"},
	{"id": "tidewater", "name": "Tidewater"},
	{"id": "vantage", "name": "Vantage"},
	{"id": "halcyon", "name": "Halcyon"},
	{"id": "obsidian_gate", "name": "Obsidian Gate"},
	{"id": "wrens_rest", "name": "Wren's Rest"},
	{"id": "solace", "name": "Solace"},
]


static func colony_name(colony_id: String) -> String:
	for colony in COLONIES:
		if colony["id"] == colony_id:
			return colony["name"]
	return colony_id


static func ids() -> Array[String]:
	var result: Array[String] = []
	for colony in COLONIES:
		result.append(colony["id"])
	return result


## --- Where each colony stands: on a mound of land (mountain, mesa, dune or low island) ---
## ELEVATION is the height of the ground the platform sits on; GRADE is the average steepness of
## the slope down to the plains. The roads climb these slopes (scripts/trade_sim.gd).
## Colonies seen from outside (and their mounds) are this many times bigger than the walkable town inside.
const EXT_SCALE := 2.0
const PLATFORM_R := 130.0 * EXT_SCALE
const PLATFORM_THICK := 3.0
const ELEVATION := {
	"ashgrove": 14.0, "northreach": 70.0, "helix_point": 35.0, "dunmore": 10.0, "sable_bay": 2.0,
	"ironvale": 40.0, "kestrel_hold": 100.0, "lumen_reach": 18.0, "tidewater": 2.0, "vantage": 80.0,
	"halcyon": 3.0, "obsidian_gate": 22.0, "wrens_rest": 28.0, "solace": 6.0,
}
const GRADE := {
	"ashgrove": 0.07, "northreach": 0.14, "helix_point": 0.12, "dunmore": 0.07, "sable_bay": 0.15,
	"ironvale": 0.12, "kestrel_hold": 0.15, "lumen_reach": 0.07, "tidewater": 0.15, "vantage": 0.14,
	"halcyon": 0.15, "obsidian_gate": 0.09, "wrens_rest": 0.1, "solace": 0.1,
}


## Height of the platform top above the plains.
static func platform_top(colony_id: String) -> float:
	return float(ELEVATION.get(colony_id, 0.0)) + PLATFORM_THICK


## Distance from the colony's middle where its mound meets the plains.
static func mound_radius(colony_id: String) -> float:
	return PLATFORM_R + platform_top(colony_id) / float(GRADE.get(colony_id, 0.1))


## The mound's surface height (a little below 0 at its outer edge so it tucks under the plains).
## dx, dz: offset from the colony's middle. Smooth, with a slow three-lobed wobble.
static func mound_profile(colony_id: String, dx: float, dz: float) -> float:
	var r := sqrt(dx * dx + dz * dz)
	var top := platform_top(colony_id)
	if r <= PLATFORM_R:
		return top
	var length := top / float(GRADE.get(colony_id, 0.1))
	var t := (r - PLATFORM_R) / length
	if t >= 1.0:
		return -0.3
	var s := t * t * (3.0 - 2.0 * t)
	var wobble := 1.0 + 0.1 * sin(3.0 * atan2(dz, dx) + float(hash(colony_id) % 628) * 0.01) * sin(t * PI)
	return top * (1.0 - s) * wobble - 0.3 * s


## Ground height for driving: never below the plains.
static func mound_height(colony_id: String, dx: float, dz: float) -> float:
	return maxf(mound_profile(colony_id, dx, dz), 0.0)
