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
const DEPOT_POS := Vector3(-63.0, 0.0, 37.5)
## Half the width of the raised depot apron.
const DEPOT_HALF := 24.75
const DEPOT_ID := "lighthouse"
const DEPOT_NAME := "Lighthouse Depot"
const GATE_POS := Vector3(126.0, 0.0, -158.35)
## Trucks stop this far from a colony's middle (just off its platform edge).
const STOP_DISTANCE := 96.0
const DWELL := 12.0
const ROAD_Y := 0.3
## Clearance kept around other colonies' mounds by roads that are not theirs.
const MOUND_MARGIN := 60.0
## Road cross-section: flat top half-width and where the shoulder meets the grass (see road_kit.gd).
const ROAD_HALF := 5.0
const ROAD_SHOULDER := 6.4
## The fence ring (matches base_defence.gd) and the way from the depot to the gate: north of the
## lighthouse and the motor pool, both of which stay clear.
const FENCE_CENTRE := Vector3(21.0, 0.0, 0.0)
const DEPOT_WAYPOINTS := [Vector3(-63.0, 0.0, -150.0), Vector3(100.0, 0.0, -150.0)]
## Colony roads keep this far from the lighthouse.
const AVOID_RADIUS := 300.0

## kind: tanker / transport / hauler.  a, b: colony id or DEPOT_ID.  out: goods A->B, back: B->A.
const CONVOYS := [
	{"name": "Tanker T-1", "kind": "tanker", "a": "lighthouse", "b": "kestrel_hold", "out": "ammo", "back": "fuel", "amount": 40, "speed": 68.4, "offset": 0.0},
	{"name": "Cargo C-2", "kind": "transport", "a": "lighthouse", "b": "ashgrove", "out": "supplies", "back": "ammo", "amount": 30, "speed": 83.6, "offset": 21.0},
	{"name": "Tanker T-3", "kind": "tanker", "a": "ashgrove", "b": "northreach", "out": "fuel", "back": "supplies", "amount": 55, "speed": 64.6, "offset": 8.0},
	{"name": "Hauler H-4", "kind": "hauler", "a": "helix_point", "b": "dunmore", "out": "ammo", "back": "supplies", "amount": 24, "speed": 76.0, "offset": 33.0},
	{"name": "Cargo C-5", "kind": "transport", "a": "sable_bay", "b": "ironvale", "out": "supplies", "back": "fuel", "amount": 36, "speed": 87.4, "offset": 15.0},
	{"name": "Tanker T-6", "kind": "tanker", "a": "kestrel_hold", "b": "lumen_reach", "out": "fuel", "back": "ammo", "amount": 60, "speed": 66.5, "offset": 47.0},
	{"name": "Hauler H-7", "kind": "hauler", "a": "tidewater", "b": "vantage", "out": "ammo", "back": "supplies", "amount": 28, "speed": 79.8, "offset": 5.0},
	{"name": "Cargo C-8", "kind": "transport", "a": "northreach", "b": "kestrel_hold", "out": "supplies", "back": "fuel", "amount": 32, "speed": 85.5, "offset": 29.0},
	{"name": "Air A-11", "kind": "plane", "a": "helix_point", "b": "kestrel_hold", "out": "ammo", "back": "fuel", "amount": 90, "speed": 133.0, "offset": 9.0},
	{"name": "Air A-12", "kind": "plane", "a": "sable_bay", "b": "vantage", "out": "supplies", "back": "ammo", "amount": 80, "speed": 140.6, "offset": 31.0},
	{"name": "Air A-13", "kind": "plane", "a": "ironvale", "b": "ashgrove", "out": "fuel", "back": "supplies", "amount": 100, "speed": 129.2, "offset": 18.0},
	{"name": "Tanker T-9", "kind": "tanker", "a": "lighthouse", "b": "dunmore", "out": "fuel", "back": "supplies", "amount": 50, "speed": 70.3, "offset": 38.0},
	{"name": "Cargo C-14", "kind": "transport", "a": "lighthouse", "b": "halcyon", "out": "supplies", "back": "fuel", "amount": 30, "speed": 84.0, "offset": 3.0},
	{"name": "Tanker T-15", "kind": "tanker", "a": "obsidian_gate", "b": "ironvale", "out": "ammo", "back": "fuel", "amount": 45, "speed": 66.0, "offset": 26.0},
	{"name": "Air A-17", "kind": "plane", "a": "solace", "b": "dunmore", "out": "fuel", "back": "supplies", "amount": 85, "speed": 135.0, "offset": 14.0},
	{"name": "Hauler H-10", "kind": "hauler", "a": "lumen_reach", "b": "tidewater", "out": "supplies", "back": "ammo", "amount": 26, "speed": 77.9, "offset": 12.0},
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
	if str(c["kind"]) == "plane":
		var air := _air_route(index, a, b)
		_route_cache[index] = air
		return air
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
	pts = _avoid_colonies(pts, a, b)
	pts = _round_corners(pts)
	pts = _resample(pts, 25.0)
	_route_cache[index] = pts
	return pts


## Flight path: park on the platform, roll out, climb to a cruise height of its own (so planes
## never share a level), cruise, descend and touch down at the other colony's parking spot.
static func _air_route(index: int, a: String, b: String) -> Array:
	var ac := place_pos(a)
	var bc := place_pos(b)
	var fwd := Vector3(bc.x - ac.x, 0.0, bc.z - ac.z).normalized()
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var pa := ac + side * 105.0
	var pb := bc + side * 105.0
	pa.y = ColonyData.platform_top(a) + 0.5
	pb.y = ColonyData.platform_top(b) + 0.5
	var run := Vector3(pb.x - pa.x, 0.0, pb.z - pa.z).normalized()
	var alt := 240.0 + 35.0 * float(index % 3)
	var roll := pa + run * 150.0
	roll.y = pa.y
	var climb := pa + run * 750.0
	climb.y = alt
	var cruise := pb - run * 750.0
	cruise.y = alt
	var flare := pb - run * 150.0
	flare.y = pb.y
	var out: Array = [pa, roll, climb, cruise, flare, pb]
	return _round_corners(out)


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
static func _raw_state(index: int, t: float, fallen: Array) -> Dictionary:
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
		result["pitch"] = 0.0
		result["dist"] = 0.0
		result["fwd"] = true
		result["dir"] = start["dir"]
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
	result["pitch"] = asin(clampf(dir.y, -1.0, 1.0)) if str(c["kind"]) == "plane" else 0.0
	result["dist"] = dist
	result["fwd"] = forward
	result["dir"] = dir
	result["status"] = status
	result["from"] = place_name(from_id)
	result["to"] = place_name(to_id)
	result["cargo"] = cargo
	result["eta"] = eta
	return result


const GAP := 20.0
const LANE := 2.1
static var _fleet: Array = []
static var _fleet_t := -999.0
static var _fleet_n := -1


## Everything about convoy `index` at time `t`, after traffic rules (see _resolve).
## {name, kind, pos, yaw, pitch, status, from, to, cargo, amount, eta, suspended}
static func state(index: int, t: float, fallen: Array = []) -> Dictionary:
	if _fleet.is_empty() or absf(t - _fleet_t) > 0.03 or fallen.size() != _fleet_n:
		_fleet = _resolve(t, fallen)
		_fleet_t = t
		_fleet_n = fallen.size()
	return _fleet[index]


## Traffic rules for the land fleet, worked out fresh from the clock each time: every truck
## keeps to the right-hand lane (oncoming trucks pass side by side), a truck never closes up on
## one ahead of it going the same way, and at a crossing the one with the lower number goes first
## (a truck that is loading or unloading always has the right of way).
static func _resolve(t: float, fallen: Array) -> Array:
	var raw: Array = []
	for i in CONVOYS.size():
		raw.append(_raw_state(i, t, fallen))
	var out: Array = []
	for i in raw.size():
		var s: Dictionary = raw[i]
		if str(s["kind"]) == "plane" or bool(s["suspended"]):
			out.append(s)
			continue
		var here: Vector3 = s["pos"]
		var di: Vector3 = s["dir"]
		di.y = 0.0
		di = di.normalized()
		var moving := str(s["status"]) == "EN ROUTE"
		var hold := 0.0
		if moving:
			for j in raw.size():
				if j == i:
					continue
				var o: Dictionary = raw[j]
				if str(o["kind"]) == "plane" or bool(o["suspended"]):
					continue
				var po: Vector3 = o["pos"]
				var d := Vector3(po.x - here.x, 0.0, po.z - here.z)
				var dist := d.length()
				if dist > GAP or dist < 0.01:
					continue
				var dj: Vector3 = o["dir"]
				dj.y = 0.0
				dj = dj.normalized()
				var along := d.dot(di)
				if along <= 0.0:
					continue
				var cosang := di.dot(dj)
				if cosang < -0.5:
					continue
				var o_moving := str(o["status"]) == "EN ROUTE"
				if cosang > 0.5 or not o_moving or j < i:
					hold = maxf(hold, GAP - dist)
		var res := s.duplicate()
		var length := route_length(i)
		var nd := float(s["dist"])
		nd = nd - hold if bool(s["fwd"]) else nd + hold
		nd = clampf(nd, 0.0, length)
		var at := _along(i, nd)
		var pos: Vector3 = at["pos"]
		var dir: Vector3 = at["dir"]
		if not bool(s["fwd"]):
			dir = -dir
		var right := Vector3(-dir.z, 0.0, dir.x).normalized()
		pos += right * LANE
		res["pos"] = pos
		res["yaw"] = _yaw(dir)
		out.append(res)
	return out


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


## Bends a road away from any colony mound it would cross (the road's own two colonies excepted).
static func _avoid_colonies(pts: Array, a_id: String, b_id: String) -> Array:
	for pass_index in 4:
		var changed := false
		var out: Array = [pts[0]]
		for k in pts.size() - 1:
			var p0: Vector3 = pts[k]
			var p1: Vector3 = pts[k + 1]
			for id in ColonyData.ids():
				if id == a_id or id == b_id:
					continue
				var c := place_pos(id)
				var foot := ColonyData.mound_radius(id) + MOUND_MARGIN
				var d := p1 - p0
				d.y = 0.0
				var len2 := maxf(d.length_squared(), 1.0)
				var t := clampf(((c.x - p0.x) * d.x + (c.z - p0.z) * d.z) / len2, 0.0, 1.0)
				var closest := p0 + d * t
				var off := Vector3(closest.x - c.x, 0.0, closest.z - c.z)
				if off.length() < foot:
					var away := off.normalized() if off.length() > 1.0 else Vector3(-d.z, 0.0, d.x).normalized()
					out.append(c + away * (foot + 60.0))
					changed = true
					break
			out.append(p1)
		pts = out
		if not changed:
			break
	return pts


## Splits long segments into steps of about `step` metres and puts every point on the ground
## (roads climb the colony mounds).
static func _resample(pts: Array, step: float) -> Array:
	var out: Array = []
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var n := maxi(1, int(ceil(a.distance_to(b) / step)))
		for i in n:
			out.append(a.lerp(b, float(i) / float(n)))
	out.append(pts[pts.size() - 1])
	for i in out.size():
		var p: Vector3 = out[i]
		p.y = terrain_height(p.x, p.z)
		out[i] = p
	return out


# --- Ground height (mounds, roads, depot apron, colony platforms) for vehicles and builders ---

static var _ids: Array = []
static var _centres: Array = []
static var _radii: Array = []
static var _segs: Array = []
static var _grid: Dictionary = {}
const CELL := 100.0


static func _ensure_centres() -> void:
	if not _centres.is_empty():
		return
	for id in ColonyData.ids():
		_ids.append(id)
		_centres.append(place_pos(id))
		_radii.append(ColonyData.mound_radius(id))


static func _ensure_surface() -> void:
	_ensure_centres()
	if not _segs.is_empty():
		return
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
			var index := _segs.size()
			_segs.append([a, b])
			var x0 := floori((minf(a.x, b.x) - 8.0) / CELL)
			var x1 := floori((maxf(a.x, b.x) + 8.0) / CELL)
			var z0 := floori((minf(a.z, b.z) - 8.0) / CELL)
			var z1 := floori((maxf(a.z, b.z) + 8.0) / CELL)
			for cx in range(x0, x1 + 1):
				for cz in range(z0, z1 + 1):
					var cell := Vector2i(cx, cz)
					if not _grid.has(cell):
						_grid[cell] = []
					(_grid[cell] as Array).append(index)


## Height of the land at a flat position: 0 on the plains, up to the platform top on a mound.
static func terrain_height(x: float, z: float) -> float:
	_ensure_centres()
	var best := 0.0
	for i in _centres.size():
		var c: Vector3 = _centres[i]
		var dx := x - c.x
		var dz := z - c.z
		var reach: float = _radii[i]
		if absf(dx) > reach or absf(dz) > reach:
			continue
		best = maxf(best, ColonyData.mound_height(str(_ids[i]), dx, dz))
	return best


## Distance to the nearest road centreline, but only reliable under ~8 m (used for driving).
static func road_lateral(x: float, z: float) -> float:
	_ensure_surface()
	var list = _grid.get(Vector2i(floori(x / CELL), floori(z / CELL)))
	if list == null:
		return 1.0e9
	var best := 1.0e9
	for index in list:
		var seg: Array = _segs[int(index)]
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var abx := b.x - a.x
		var abz := b.z - a.z
		var len2 := abx * abx + abz * abz
		var t := 0.0
		if len2 > 0.01:
			t = clampf(((x - a.x) * abx + (z - a.z) * abz) / len2, 0.0, 1.0)
		var dx := a.x + abx * t - x
		var dz := a.z + abz * t - z
		best = minf(best, dx * dx + dz * dz)
	return sqrt(best)


## True distance to the nearest road (slow: loops over every segment; use only while building).
static func road_distance(x: float, z: float) -> float:
	_ensure_surface()
	var best := 1.0e18
	for seg in _segs:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var abx := b.x - a.x
		var abz := b.z - a.z
		var len2 := abx * abx + abz * abz
		var t := 0.0
		if len2 > 0.01:
			t = clampf(((x - a.x) * abx + (z - a.z) * abz) / len2, 0.0, 1.0)
		var dx := a.x + abx * t - x
		var dz := a.z + abz * t - z
		best = minf(best, dx * dx + dz * dz)
	return sqrt(best)


## Height of the drivable surface: the land, plus the road's raised top and sloped shoulders and
## the depot apron.
static func surface_height(x: float, z: float) -> float:
	_ensure_surface()
	for i in _centres.size():
		var c: Vector3 = _centres[i]
		if Vector2(x - c.x, z - c.z).length() < ColonyData.PLATFORM_R:
			return ColonyData.platform_top(str(_ids[i]))
	var base := terrain_height(x, z)
	var bump := 0.0
	var edge := maxf(absf(x - DEPOT_POS.x), absf(z - DEPOT_POS.z))
	if edge < DEPOT_HALF:
		bump = ROAD_Y * clampf((DEPOT_HALF - edge) / 2.25, 0.0, 1.0)
	var lateral := road_lateral(x, z)
	if lateral < ROAD_SHOULDER:
		bump = maxf(bump, ROAD_Y * clampf((ROAD_SHOULDER - lateral) / (ROAD_SHOULDER - ROAD_HALF), 0.0, 1.0))
	return base + bump
