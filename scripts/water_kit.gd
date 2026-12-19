extends RefCounted
## Lakes and rivers of the landscape: where the water is, and what it does to whoever is in it.
## landscape_kit.gd registers the shapes while it builds the meshes; the player, the cars and
## the vegetation ask here. The plains are flat, so the water is a surface slightly above
## them: in it you wade slowly with the water at your chest, a car is bogged down to a crawl.
## Rivers are missing where a road crosses them (the road is a causeway there).

## Height of the water surface above the plains.
const SURFACE := 0.4
## What a car can do while it is in water, as a share of its normal top speed.
const CAR_SPEED := 0.28

static var lakes: Array = []   ## {x, z, rx, rz}
static var rivers: Array = []  ## {min: Vector2, max: Vector2, segs: Array of [Vector2 a, Vector2 b, float half_width]}


static func clear() -> void:
	lakes = []
	rivers = []


static func add_lake(x: float, z: float, rx: float, rz: float) -> void:
	lakes.append({"x": x, "z": z, "rx": rx, "rz": rz})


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


static func in_water(x: float, z: float) -> bool:
	for lake in lakes:
		var dx := (x - float(lake["x"])) / float(lake["rx"])
		var dz := (z - float(lake["z"])) / float(lake["rz"])
		if dx * dx + dz * dz < 0.9:
			return true
	var p := Vector2(x, z)
	for river in rivers:
		var lo: Vector2 = river["min"]
		var hi: Vector2 = river["max"]
		if x < lo.x or x > hi.x or z < lo.y or z > hi.y:
			continue
		for s in river["segs"]:
			var a: Vector2 = s[0]
			var b: Vector2 = s[1]
			var closest := Geometry2D.get_closest_point_to_segment(p, a, b)
			if p.distance_to(closest) < float(s[2]) * 0.9:
				return true
	return false


## Share of its normal top speed a car can reach here.
static func car_factor(x: float, z: float) -> float:
	return CAR_SPEED if in_water(x, z) else 1.0
