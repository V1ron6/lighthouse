class_name EnvironmentData
extends RefCounted
## Biome looks and the fixed time of day for each mission. Time is 0..1 (0.5 = noon, 0 = midnight).

const BIOMES := {
	"meadow": {
		"ground": Color(0.2, 0.36, 0.2), "tree": Color(0.27, 0.62, 0.3), "trunk": Color(0.42, 0.28, 0.18),
		"grass": Color(0.46, 0.74, 0.3), "rock": Color(0.52, 0.5, 0.48), "trees": 14, "bushes": 12, "grass_n": 30, "rocks": 8,
	},
	"badlands": {
		"ground": Color(0.5, 0.33, 0.2), "tree": Color(0.6, 0.5, 0.2), "trunk": Color(0.35, 0.22, 0.15),
		"grass": Color(0.72, 0.58, 0.28), "rock": Color(0.62, 0.4, 0.3), "trees": 4, "bushes": 10, "grass_n": 14, "rocks": 16,
	},
	"dry": {
		"ground": Color(0.72, 0.6, 0.38), "tree": Color(0.5, 0.52, 0.24), "trunk": Color(0.4, 0.28, 0.18),
		"grass": Color(0.76, 0.66, 0.36), "rock": Color(0.72, 0.58, 0.42), "trees": 3, "bushes": 8, "grass_n": 12, "rocks": 10,
	},
	"highland": {
		"ground": Color(0.3, 0.38, 0.3), "tree": Color(0.14, 0.4, 0.26), "trunk": Color(0.32, 0.22, 0.16),
		"grass": Color(0.38, 0.56, 0.34), "rock": Color(0.46, 0.46, 0.52), "trees": 14, "bushes": 6, "grass_n": 10, "rocks": 12,
	},
	"shore": {
		"ground": Color(0.3, 0.5, 0.3), "tree": Color(0.3, 0.68, 0.36), "trunk": Color(0.45, 0.32, 0.2),
		"grass": Color(0.5, 0.8, 0.36), "rock": Color(0.58, 0.56, 0.52), "trees": 12, "bushes": 14, "grass_n": 30, "rocks": 6,
	},
	"alien": {
		"ground": Color(0.16, 0.12, 0.26), "tree": Color(0.75, 0.3, 0.8), "trunk": Color(0.25, 0.2, 0.4),
		"grass": Color(0.3, 0.85, 0.8), "rock": Color(0.35, 0.3, 0.5), "trees": 10, "bushes": 12, "grass_n": 24, "rocks": 8,
	},
	"frost": {
		"ground": Color(0.78, 0.86, 0.92), "tree": Color(0.7, 0.85, 0.85), "trunk": Color(0.4, 0.38, 0.4),
		"grass": Color(0.85, 0.92, 0.95), "rock": Color(0.6, 0.66, 0.72), "trees": 8, "bushes": 6, "grass_n": 10, "rocks": 12,
	},
}

## mission id -> [biome, time of day]
const MISSIONS := {
	"perimeter_sweep": ["meadow", 0.42],
	"night_watch": ["meadow", 0.02],
	"supply_run": ["badlands", 0.55],
	"nest_raid": ["alien", 0.3],
	"signal_tower": ["frost", 0.5],
	"soldier_hunt": ["badlands", 0.7],
	"skyfall": ["meadow", 0.76],
	"relay_defence": ["frost", 0.92],
	"deep_strike": ["alien", 0.45],
	"armour_breaker": ["badlands", 0.6],
	"long_night": ["frost", 0.0],
	"hive_approach": ["alien", 0.8],
	"sky_hunters": ["meadow", 0.5],
	"iron_gate": ["badlands", 0.25],
	"siege": ["frost", 0.4],
	"swarm_heart": ["alien", 0.05],
	"black_wing": ["badlands", 0.95],
	"last_bastion": ["meadow", 0.78],
	"harvest_gate": ["alien", 0.65],
	"the_mothership": ["alien", 0.97],
}


static func for_mission(id: String) -> Array:
	return MISSIONS.get(id, ["meadow", 0.45])
