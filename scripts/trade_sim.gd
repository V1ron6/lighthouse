extends RefCounted
## The colonies trade with each other all day. Tankers, cargo trucks and flatbed haulers run
## fixed routes between colony depots (and the lighthouse's own freight depot), load, drive,
## unload and come back with a different cargo.
##
## Nothing is stored: every convoy's position, status and cargo is a pure function of the
## clock, so the outdoor scene, the server floor screens and the Market all agree without
## sharing any state. Deliveries also move prices: a colony that has just received a load of
## something sees it get cheaper, a colony that has just shipped it out sees it get dearer
## (see `price_mod`, used by GameManager.buy_price / sell_price).

const ColonyData := preload("res://data/colony_data.gd")
const FarColonies := preload("res://scenes/base/far_colonies.gd")

## The lighthouse's freight depot (the apron west of the fence), and the road out through the gate.
const DEPOT_POS := Vector3(-42.0, 0.0, 25.0)
const DEPOT_ID := "lighthouse"
const DEPOT_NAME := "Lighthouse Depot"
const GATE_POS := Vector3(84.0, 0.0, -53.3)
## Trucks stop this far from a colony's middle (just off its platform edge).
const STOP_DISTANCE := 96.0
const DWELL := 12.0
const ROAD_Y := 0.3
## Road cross-section: flat top half-width and where the shoulder meets the grass (see road_kit.gd).
const ROAD_HALF := 5.0
const ROAD_SHOULDER := 6.4
## The fence ring (matches base_defence.gd) and the way from the depot to the gate: north of the
## lighthouse and the motor pool, both of which stay clear.
const FENCE_CENTRE := Vector3(14.0, 0.0, 0.0)
const DEPOT_WAYPOINTS := [Vector3(-42.0, 0.0, -42.0), Vector3(70.0, 0.0, -46.0)]
## Colony roads keep this far from the lighthouse.
const AVOID_RADIUS := 300.0

## kind: tanker / transport / hauler.  a, b: colony id or DEPOT_ID.  out: goods A->B, back: B->A.
const CONVOYS := [
	{"name": "Tanker T-1", "kind": "tanker", "a": "lighthouse", "b": "kestrel_hold", "out": "ammo", "back": "fuel", "amount": 40, "speed": 36.0, "offset": 0.0},
	{"name": "Cargo C-2", "kind": "transport", "a": "lighthouse", "b": "ashgrove", "out": "supplies", "back": "ammo", "amount": 30, "speed": 44.0, "offset": 21.0},
	{"name": "Tanker T-3", "kind": "tanker", "a": "ashgrove", "b": "northreach", "out": "fuel", "back": "supplies", "amount": 55, "speed": 34.0, "offset": 8.0},
	{"name": "Hauler H-4", "kind": "hauler", "a": "helix_point", "b": "dunmore", "out": "ammo", "back": "supplies", "amount": 24, "speed": 40.0, "offset": 33.0},
	{"name": "Cargo C-5", "kind": "transport", "a": "sable_bay", "b": "ironvale", "out": "supplies", "back": "fuel", "amount": 36, "speed": 46.0, "offset": 15.0},
	{"name": "Tanker T-6", "kind": "tanker", "a": "kestrel_hold", "b": "lumen_reach", "out": "fuel", "back": "ammo", "amount": 60, "speed": 35.0, "offset": 47.0},
	{"name": "Hauler H-7", "kind": "hauler", "a": "tidewater", "b": "vantage", "out": "ammo", "back": "supplies", "amount": 28, "speed": 42.0, "offset": 5.0},
	{"name": "Cargo C-8", "kind": "transport", "a": "northreach", "b": "kestrel_hold", "out": "supplies", "back": "fuel", "amount": 32, "speed": 45.0, "offset": 29.0},
	{"name": "Tanker T-9", "kind": "tanker", "a": "lighthouse", "b": "dunmore", "out": "fuel", "back": "supplies", "amount": 50, "speed": 37.0, "offset": 38.0},
	{"name": "Hauler H-10", "kind": "hauler", "a": "lumen_reach", "b": "tidewater", "out": "supplies", "back": "ammo", "amount": 26, "speed": 41.0, "offset": 12.0},
]

static var _route_cache: Dictionary = {}


## Seconds on the shared clock.
static func clock() -> float:
	return float(Time.get_ticks_msec()) * 0.001


static func place_name(id: String) -> String:
	return DEPOT_NAME if id == DEPOT_ID else ColonyData.colony_name(id)


## The middle of a colony, or the depot.
static func place_pos(id: String) -> Vector3:
	if id == DEPOT_ID:
		return DEPOT_POS
	var index := ColonyData.ids().find(id)
	return FarColonies.position_of(maxi(index, 0))


## Where a truck waits at a place (for colonies: at the platform edge toward `toward`).
static func stop_pos(id: String, toward: Vector3) -> Vector3:
	if id == DEPOT_ID:
		return DEPOT_POS
	var centre := place_pos(id)
	var d := Vector3(toward.x - centre.x, 0.0, toward.z - centre.z)
	if d.length() < 1.0:
		d = Vector3(1.0, 0.0, 0.0)
	return centre + d.normalized() * STOP_DISTANCE


## The road a convoy follows from its A end to its B end, as a list of points.
## From the depot the road runs north round the lighthouse and the motor pool to the runway
## gate, out through it, then round the outside of the fence to face its colony. Between two
## colonies it is a straight road, bent away from the lighthouse if it would pass close to it.
static func route(index: int) -> Array:
	if _route_cache.has(index):
		return _route_cache[index]
	var c: Dictionary = CONVOYS[index]
	var a: String = c["a"]
	var b: String = c["b"]
	var pts: Array = []
	var b_centre := place_pos(b)
	var a_centre := place_pos(a)
	if a == DEPOT_ID:
		pts.append(DEPOT_POS)
		for w in DEPOT_WAYPOINTS:
			pts.append(w)
		pts.append(GATE_POS)
		var out := (GATE_POS - FENCE_CENTRE)
		out.y = 0.0
		var exit_pt := GATE_POS + out.normalized() * 38.0
		pts.append(exit_pt)
		var ring_r := Vector3(exit_pt.x - FENCE_CENTRE.x, 0.0, exit_pt.z - FENCE_CENTRE.z).length()
		var a0 := atan2(exit_pt.z - FENCE_CENTRE.z, exit_pt.x - FENCE_CENTRE.x)
		var a1 := atan2(b_centre.z - FENCE_CENTRE.z, b_centre.x - FENCE_CENTRE.x)
		var diff := wrapf(a1 - a0, -PI, PI)
		var steps := maxi(1, int(ceil(absf(diff) / deg_to_rad(30.0))))
		var last := exit_pt
		for k in range(1, steps + 1):
			var ang := a0 + diff * float(k) / float(steps)
			last = FENCE_CENTRE + Vector3(cos(ang), 0.0, sin(ang)) * ring_r
			pts.append(last)
		pts.append(stop_pos(b, last))
	else:
		var p0 := stop_pos(a, b_centre)
		var p1 := stop_pos(b, a_centre)
		pts.append(p0)
		var d := p1 - p0
		var len2 := maxf(d.length_squared(), 1.0)
		var tt := clampf(-p0.dot(d) / len2, 0.0, 1.0)
		var closest := p0 + d * tt
		closest.y = 0.0
		if closest.length() < AVOID_RADIUS:
			var away := closest.normalized() if closest.length() > 1.0 else Vector3(-d.z, 0.0, d.x).normalized()
			pts.append(away * (AVOID_RADIUS + 60.0))
		pts.append(p1)
	pts = _round_corners(pts)
	_route_cache[index] = pts
	return pts


static func route_length(index: int) -> float:
	var pts := route(index)
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector3).distance_to(pts[i + 1])
	return total


## Seconds for one full cycle: load, drive over, unload, drive back.
static func period(index: int) -> float:
	var c: Dictionary = CONVOYS[index]
	return 2.0 * route_length(index) / float(c["speed"]) + 2.0 * DWELL


## Point and heading `dist` metres along the route.
static func _along(index: int, dist: float) -> Dictionary:
	var pts := route(index)
	var left := dist
	for i in pts.size() - 1:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var seg := p0.distance_to(p1)
		if left <= seg or i == pts.size() - 2:
			var dir := (p1 - p0) / maxf(seg, 0.001)
			return {"pos": p0 + dir * clampf(left, 0.0, seg), "dir": dir}
		left -= seg
	return {"pos": pts[0], "dir": Vector3(0, 0, -1)}


## Everything about convoy `index` at time `t`.
## {name, kind, pos, yaw, status, from, to, cargo, amount, eta, suspended}
static func state(index: int, t: float, fallen: Array = []) -> Dictionary:
	var c: Dictionary = CONVOYS[index]
	var a: String = c["a"]
	var b: String = c["b"]
	var length := route_length(index)
	var speed: float = c["speed"]
	var leg := length / speed
	var p := period(index)
	var result := {"name": c["name"], "kind": c["kind"], "amount": int(c["amount"]), "suspended": false}
	if a in fallen or b in fallen:
		var start := _along(index, 0.0)
		result["pos"] = start["pos"]
		result["yaw"] = _yaw(start["dir"])
		result["status"] = "HALTED (colony lost)"
		result["from"] = place_name(a)
		result["to"] = place_name(b)
		result["cargo"] = ""
		result["eta"] = 0.0
		result["suspended"] = true
		return result
	var u := fposmod(t + float(c["offset"]), p)
	var dist := 0.0
	var forward := true
	var status := ""
	var cargo: String = c["out"]
	var from_id := a
	var to_id := b
	var eta := 0.0
	if u < DWELL:
		status = "LOADING"
		dist = 0.0
		eta = DWELL - u
	elif u < DWELL + leg:
		status = "EN ROUTE"
		dist = (u - DWELL) * speed
		eta = DWELL + leg - u
	elif u < 2.0 * DWELL + leg:
		status = "UNLOADING"
		dist = length
		eta = 2.0 * DWELL + leg - u
	else:
		status = "EN ROUTE"
		forward = false
		cargo = c["back"]
		from_id = b
		to_id = a
		dist = length - (u - 2.0 * DWELL - leg) * speed
		eta = p - u
	var at := _along(index, dist)
	var dir: Vector3 = at["dir"]
	if not forward:
		dir = -dir
	if status == "UNLOADING":
		cargo = c["out"]
	if status == "LOADING" and u < DWELL:
		cargo = c["out"]
	result["pos"] = at["pos"]
	result["yaw"] = _yaw(dir)
	result["status"] = status
	result["from"] = place_name(from_id)
	result["to"] = place_name(to_id)
	result["cargo"] = cargo
	result["eta"] = eta
	return result


static func _yaw(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


## One line for a ticker: "Tanker T-1  Lighthouse Depot > Kestrel Hold  Fuel cell x40  EN ROUTE 31s".
static func line(index: int, t: float, fallen: Array = []) -> String:
	var s := state(index, t, fallen)
	if bool(s["suspended"]):
		return "%s   %s <> %s   %s" % [s["name"], s["from"], s["to"], s["status"]]
	var goods := _good_name(str(s["cargo"]))
	return "%s   %s > %s   %s x%d   %s %ds" % [s["name"], s["from"], s["to"], goods, int(s["amount"]), s["status"], int(ceil(float(s["eta"])))]


static func _good_name(id: String) -> String:
	var items = load("res://data/item_data.gd")
	return str(items.item_name(id)) if id != "" else "-"


## Price multiplier for a raw good at a colony right now (about 0.7 to 1.35). A slow swing per
## colony and good, a glut right after a delivery, a shortage right after a load goes out.
static func price_mod(colony_id: String, item_id: String, t: float = -1.0) -> float:
	if t < 0.0:
		t = clock()
	var mod := 1.0 + 0.07 * sin(t / 150.0 + float(hash(colony_id + item_id) % 628) * 0.01)
	for i in CONVOYS.size():
		var c: Dictionary = CONVOYS[i]
		var a: String = c["a"]
		var b: String = c["b"]
		if colony_id != a and colony_id != b:
			continue
		var leg := route_length(i) / float(c["speed"])
		var p := 2.0 * leg + 2.0 * DWELL
		var u := fposmod(t + float(c["offset"]), p)
		if colony_id == a:
			if str(c["out"]) == item_id:
				mod += 0.10 * exp(-fposmod(u - DWELL, p) / 80.0)
			if str(c["back"]) == item_id:
				mod -= 0.14 * exp(-fposmod(u - (2.0 * DWELL + 2.0 * leg), p) / 80.0)
		if colony_id == b:
			if str(c["out"]) == item_id:
				mod -= 0.14 * exp(-fposmod(u - (DWELL + leg), p) / 80.0)
			if str(c["back"]) == item_id:
				mod += 0.10 * exp(-fposmod(u - (2.0 * DWELL + leg), p) / 80.0)
	return clampf(mod, 0.7, 1.35)


## Rounds every interior corner of a route with a short curve (the ends stay exactly where they are).
static func _round_corners(pts: Array) -> Array:
	if pts.size() < 3:
		return pts
	var out: Array = [pts[0]]
	for i in range(1, pts.size() - 1):
		var p: Vector3 = pts[i]
		var d_in: Vector3 = p - (pts[i - 1] as Vector3)
		var d_out: Vector3 = (pts[i + 1] as Vector3) - p
		var l_in := d_in.length()
		var l_out := d_out.length()
		if l_in < 1.0 or l_out < 1.0:
			out.append(p)
			continue
		var r := minf(24.0, minf(l_in, l_out) * 0.45)
		var s: Vector3 = p - d_in / l_in * r
		var e: Vector3 = p + d_out / l_out * r
		for k in 6:
			var t := float(k) / 5.0
			out.append(s.lerp(p, t).lerp(p.lerp(e, t), t))
	out.append(pts[pts.size() - 1])
	return out


# --- Ground height (roads, depot apron, colony platforms) for vehicles ---

static var _segs: Array = []
static var _centres: Array = []


static func _ensure_surface() -> void:
	if not _centres.is_empty():
		return
	for id in ColonyData.ids():
		_centres.append(place_pos(id))
	var seen := {}
	for i in CONVOYS.size():
		var pts: Array = route(i)
		for k in pts.size() - 1:
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[k + 1]
			var key := "%d,%d,%d,%d" % [roundi(a.x), roundi(a.z), roundi(b.x), roundi(b.z)]
			var rkey := "%d,%d,%d,%d" % [roundi(b.x), roundi(b.z), roundi(a.x), roundi(a.z)]
			if seen.has(key) or seen.has(rkey):
				continue
			seen[key] = true
			_segs.append([a, b])


## Height of the drivable surface at a flat position: grass 0, road 0.3 with sloped shoulders,
## the depot apron, a ramp up to each colony platform, and the platform itself.
static func surface_height(x: float, z: float) -> float:
	_ensure_surface()
	var nearest := 1.0e9
	for c in _centres:
		var cv: Vector3 = c
		nearest = minf(nearest, Vector2(x - cv.x, z - cv.z).length())
	var plat: float = FarColonies.PLATFORM_H
	if nearest < FarColonies.PLATFORM_R:
		return plat
	var best := 0.0
	var edge := maxf(absf(x - DEPOT_POS.x), absf(z - DEPOT_POS.z))
	if edge < 16.5:
		best = ROAD_Y * clampf((16.5 - edge) / 1.5, 0.0, 1.0)
	var lateral := 1.0e9
	for s in _segs:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var abx := b.x - a.x
		var abz := b.z - a.z
		var len2 := abx * abx + abz * abz
		var t := 0.0
		if len2 > 0.01:
			t = clampf(((x - a.x) * abx + (z - a.z) * abz) / len2, 0.0, 1.0)
		var dx := a.x + abx * t - x
		var dz := a.z + abz * t - z
		var d2 := dx * dx + dz * dz
		if d2 < lateral:
			lateral = d2
	lateral = sqrt(lateral)
	if lateral < ROAD_SHOULDER:
		var h := ROAD_Y * clampf((ROAD_SHOULDER - lateral) / (ROAD_SHOULDER - ROAD_HALF), 0.0, 1.0)
		if lateral < ROAD_HALF and nearest < FarColonies.RAMP_END:
			var ramp := ROAD_Y + (plat - ROAD_Y) * clampf((FarColonies.RAMP_END - nearest) / (FarColonies.RAMP_END - FarColonies.PLATFORM_R), 0.0, 1.0)
			h = maxf(h, ramp)
		best = maxf(best, h)
	return best
