extends RefCounted
## Lakes and rivers: where the water is, how deep the bed is, and what the water does to whoever
## is in it. landscape_kit.gd registers the shapes while it builds the water meshes; ground_kit.gd
## digs the beds into the ground from the same shapes; the player, the cars and the vegetation ask
## here. Rivers are missing where a road crosses them (the road is a causeway over a ford).
##
## The land is at y = 0 and the water surface a little below it, so water only shows where the
## bed has been dug lower than SURFACE. A river's bed is a parabola across its width; a lake's is
## a bowl that deepens toward the middle.

## Height of the water surface (a little under the land, so banks meet it cleanly).
const SURFACE := -0.3
## Deepest water (m) a car can drive through; deeper than this it is stopped at the bank.
const MAX_FORD := 0.9
## Water this deep (m) and you swim instead of wading.
const SWIM_DEPTH := 1.3

static var lakes: Array = []   ## {x, z, rx, rz, depth}
static var rivers: Array = []  ## {min: Vector2, max: Vector2, segs: Array of [Vector2 a, Vector2 b, float half_width, float depth]}


static func clear() -> void:
	lakes = []
	rivers = []


static func add_lake(x: float, z: float, rx: float, rz: float, depth: float) -> void:
	lakes.append({"x": x, "z": z, "rx": rx, "rz": rz, "depth": depth})


static func add_river(segs: Array) -> void:
	if segs.is_empty():
		return
	var lo := Vector2(1.0e12, 1.0e12)
	var hi := Vector2(-1.0e12, -1.0e12)
	for s in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var w := float(s[2])
		lo = Vector2(minf(lo.x, minf(a.x, b.x) - w), minf(lo.y, minf(a.y, b.y) - w))
		hi = Vector2(maxf(hi.x, maxf(a.x, b.x) + w), maxf(hi.y, maxf(a.y, b.y) + w))
	rivers.append({"min": lo, "max": hi, "segs": segs})


## How far the bed is dug below the land here (0 on land).
static func depth_at(x: float, z: float) -> float:
	var best := 0.0
	for lake in lakes:
		var dx := (x - float(lake["x"])) / float(lake["rx"])
		var dz := (z - float(lake["z"])) / float(lake["rz"])
		var r2 := dx * dx + dz * dz
		if r2 < 1.0:
			best = maxf(best, float(lake["depth"]) * (1.0 - r2))
	var p := Vector2(x, z)
	for river in rivers:
		var lo: Vector2 = river["min"]
		var hi: Vector2 = river["max"]
		if x < lo.x or x > hi.x or z < lo.y or z > hi.y:
			continue
		for s in river["segs"]:
			var a: Vector2 = s[0]
			var b: Vector2 = s[1]
			var half := float(s[2])
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			if d < half:
				var t := d / half
				best = maxf(best, float(s[3]) * (1.0 - t * t))
	return best


## How deep the water is above the bed here (0 on land and on the dry banks).
static func water_depth(x: float, z: float) -> float:
	return maxf(0.0, depth_at(x, z) + SURFACE)


static func in_water(x: float, z: float) -> bool:
	return depth_at(x, z) > 0.05


## Share of its normal top speed a car can reach here (it slows as the water deepens).
static func car_factor(x: float, z: float) -> float:
	return 1.0 - 0.65 * clampf(water_depth(x, z) / MAX_FORD, 0.0, 1.0)


## Could any of this rectangle (x0, z0)-(x1, z1) be dug out? Conservative: a yes may be a near miss.
static func touches(x0: float, z0: float, x1: float, z1: float) -> bool:
	for lake in lakes:
		var cx := float(lake["x"])
		var cz := float(lake["z"])
		var rx := float(lake["rx"])
		var rz := float(lake["rz"])
		var qx := clampf(0.0, (x0 - cx) / rx, (x1 - cx) / rx)
		var qz := clampf(0.0, (z0 - cz) / rz, (z1 - cz) / rz)
		if qx * qx + qz * qz < 1.0:
			return true
	var centre := Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)
	var diag := Vector2(x1 - x0, z1 - z0).length() * 0.5
	for river in rivers:
		var lo: Vector2 = river["min"]
		var hi: Vector2 = river["max"]
		if x1 < lo.x or x0 > hi.x or z1 < lo.y or z0 > hi.y:
			continue
		for s in river["segs"]:
			var a: Vector2 = s[0]
			var b: Vector2 = s[1]
			var closest := Geometry2D.get_closest_point_to_segment(centre, a, b)
			if centre.distance_to(closest) < float(s[2]) + diag:
				return true
	return false
