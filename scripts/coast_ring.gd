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


## Stage 119: the south bay (scenes/base/coast.gd). It starts as the old 22 degree harbour beach
## 2.4 km from the lighthouse and widens and wanders as it runs south until it opens into the ocean.
const BAY_C := 83.0
const BAY_W0 := 458.0
const BAY_START := 2400.0
const BAY_END := 19500.0


## Half width of the bay in metres at distance r from the lighthouse.
static func bay_width(r: float) -> float:
	var t := maxf(r - BAY_START, 0.0)
	var wiggle := 90.0 * sin(r / 520.0 + 0.8) * smoothstep(0.0, 1500.0, t)
	return BAY_W0 + 0.27 * t + 1500.0 * smoothstep(13000.0, 18500.0, r) + wiggle


## Half angle of the bay in degrees at distance r.
static func bay_half_angle(r: float) -> float:
	return rad_to_deg(asin(clampf(bay_width(r) / r, 0.0, 0.95)))


## Half angle of the bay where it meets the ocean; the beach skips these bearings.
static func bay_mouth_deg() -> float:
	return bay_half_angle(shore_radius(BAY_C))


## Is this spot sea: beyond the shoreline, or inside the south bay? `margin` pushes the test
## inland (metres) so callers can keep clear of the shore.
static func is_sea(x: float, z: float, margin: float = 0.0) -> bool:
	var r := Vector2(x, z).length()
	if r < 1.0:
		return false
	var angle := rad_to_deg(atan2(z, x))
	if r > shore_radius(angle) - margin:
		return true
	var along := cos(deg_to_rad(angle - BAY_C))
	var lateral := absf(r * sin(deg_to_rad(angle - BAY_C)))
	return r > BAY_START - margin and along > 0.0 and lateral < bay_width(r) + margin
