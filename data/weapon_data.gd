extends RefCounted
## Firing stats for the ranged weapons. The machete is separate (scenes/weapons/machete.gd).
## `pellets` shots per trigger pull, `spread` in radians, `splash` radius of an area blast,
## `chain` extra enemies an arc jumps to. All numbers are placeholders to tune.

const ORDER: Array[String] = ["energy_rifle", "plasma_pistol", "machete", "vibro_blade", "scatter_blaster", "pulse_carbine", "burst_rifle", "rail_sniper", "plasma_cannon", "rocket_launcher", "arc_launcher"]

## Melee weapons: `reach` in metres, `damage` per enemy in the cone, `interval` between swings.
const MELEE := {
	"machete": {"name": "Machete", "damage": 45, "interval": 0.5, "reach": 2.8, "color": Color(0.7, 0.8, 0.9), "blurb": "Quick, quiet and free to use. Cuts everything in front of you."},
	"vibro_blade": {"name": "Vibro blade", "damage": 85, "interval": 0.42, "reach": 3.4, "color": Color(0.3, 1.0, 0.8), "blurb": "A humming monomolecular edge. Nearly doubles the machete and swings faster."},
}

## One line shown in the Armoury for each ranged weapon.
const BLURBS := {
	"energy_rifle": "Reliable all-rounder. Builds heat, never needs reloading.",
	"plasma_pistol": "Light sidearm with low heat: fire for a long time before it locks.",
	"scatter_blaster": "Eight pellets per shot. Devastating up close, useless at range.",
	"pulse_carbine": "Very fast and accurate. Low damage per shot, great sustained fire.",
	"burst_rifle": "Three tight rounds per pull. Hits harder than the rifle at mid range.",
	"rail_sniper": "One slow, enormous shot with huge range. Overheats fast, so make it count.",
	"plasma_cannon": "Heavy shot with a small blast radius that hits groups.",
	"rocket_launcher": "A big rocket with a wide blast. Clears whole packs, slowly.",
	"arc_launcher": "Lightning that jumps from the target to three more enemies.",
}

const STATS := {
	"energy_rifle": {"name": "Energy rifle", "damage": 25, "interval": 0.15, "pellets": 1, "spread": 0.0,
		"heat": 8.0, "range": 100.0, "splash": 0.0, "chain": 0, "color": Color(0.3, 0.88, 1.0), "sound": "rifle"},
	"scatter_blaster": {"name": "Scatter blaster", "damage": 12, "interval": 0.7, "pellets": 8, "spread": 0.07,
		"heat": 30.0, "range": 40.0, "splash": 0.0, "chain": 0, "color": Color(1.0, 0.6, 0.2), "sound": "scatter"},
	"pulse_carbine": {"name": "Pulse carbine", "damage": 18, "interval": 0.07, "pellets": 1, "spread": 0.012,
		"heat": 5.0, "range": 90.0, "splash": 0.0, "chain": 0, "color": Color(0.5, 1.0, 0.4), "sound": "carbine"},
	"plasma_cannon": {"name": "Plasma cannon", "damage": 90, "interval": 0.9, "pellets": 1, "spread": 0.0,
		"heat": 40.0, "range": 80.0, "splash": 4.0, "chain": 0, "color": Color(1.0, 0.3, 0.9), "sound": "cannon"},
	"plasma_pistol": {"name": "Plasma pistol", "damage": 20, "interval": 0.28, "pellets": 1, "spread": 0.01,
		"heat": 6.0, "range": 70.0, "splash": 0.0, "chain": 0, "color": Color(0.6, 0.9, 1.0), "sound": "carbine"},
	"burst_rifle": {"name": "Burst rifle", "damage": 14, "interval": 0.4, "pellets": 3, "spread": 0.014,
		"heat": 14.0, "range": 85.0, "splash": 0.0, "chain": 0, "color": Color(0.95, 0.9, 0.3), "sound": "rifle"},
	"rail_sniper": {"name": "Rail sniper", "damage": 140, "interval": 1.3, "pellets": 1, "spread": 0.0,
		"heat": 55.0, "range": 260.0, "splash": 0.0, "chain": 0, "color": Color(1.0, 0.4, 0.4), "sound": "cannon"},
	"rocket_launcher": {"name": "Rocket launcher", "damage": 70, "interval": 1.5, "pellets": 1, "spread": 0.0,
		"heat": 55.0, "range": 90.0, "splash": 6.0, "chain": 0, "color": Color(1.0, 0.7, 0.2), "sound": "cannon"},
	"arc_launcher": {"name": "Arc launcher", "damage": 40, "interval": 0.5, "pellets": 1, "spread": 0.0,
		"heat": 25.0, "range": 70.0, "splash": 0.0, "chain": 3, "color": Color(0.7, 0.5, 1.0), "sound": "cannon"},
}


static func stats(id: String) -> Dictionary:
	return STATS.get(id, STATS["energy_rifle"])
