extends RefCounted
## Stage 118: the map is an island. A wavy shoreline runs round it at about 18 km from the
## lighthouse and the ocean lies beyond. The three shore colonies (Tidewater, Sable Bay, Halcyon)
## stand on that coast, a few hundred metres from the water, so their stilt houses, drying racks and
## harbours make sense. Every other colony has at least 700 m of land between its mound and the sea.

const BASE := 18100.0
const OUTER := 46000.0
## Distance from a colony's middle to the shoreline, in metres.
const COASTAL := {"tidewater": 850.0, "sable_bay": 900.0, "halcyon": 800.0}


## Radius of the shoreline along a bearing (degrees, measured like the colony bearings).
static func shore_radius(angle_deg: float) -> float:
	var a := deg_to_rad(angle_deg)
	return BASE + 330.0 * sin(3.0 * a + 0.7) + 200.0 * sin(7.0 * a + 2.1) + 110.0 * sin(13.0 * a)


static func is_coastal(colony_id: String) -> bool:
	return COASTAL.has(colony_id)
