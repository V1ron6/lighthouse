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
static var rivers: Array = []  ## {min: Vector2, max: Vector2, segs: Array, chunks: Array of {min, max, from, to}}
## Where a road crosses a river it runs over a bridge: {c: Vector2 centre, dir: Vector2 along the road,
## span: half length of the flat part over the water, ramp: length of each approach, half_w, h: deck
## height above the land, base: height where the ramp meets the road}.
static var bridges: Array = []

const CHUNK := 8  ## river segments per bounding box (so a query skips most of a long river)


static func clear() -> void:
	lakes = []
	rivers = []
	bridges = []


static func add_bridge(c: Vector2, dir: Vector2, span: float, ramp: float, half_w: float, h: float, base: float) -> void:
	bridges.append({"c": c, "dir": dir.normalized(), "span": span, "ramp": ramp, "half_w": half_w, "h": h, "base": base})


## Height of the bridge deck or its approach ramp at this spot, or -1000 where there is no bridge.
static func deck_height(x: float, z: float) -> float:
	for br in bridges:
		var rel := Vector2(x, z) - Vector2(br["c"])
		var dir: Vector2 = br["dir"]
		var s := absf(rel.dot(dir))
		var reach := float(br["span"]) + float(br["ramp"])
		if s > reach or absf(rel.dot(Vector2(-dir.y, dir.x))) > float(br["half_w"]):
			continue
		if s <= float(br["span"]):
			return float(br["h"])
		return lerpf(float(br["h"]), float(br["base"]), (s - float(br["span"])) / float(br["ramp"]))
	return -1000.0


## On the flat part of a bridge deck (over the water)?
static func on_span(x: float, z: float) -> bool:
	for br in bridges:
		var rel := Vector2(x, z) - Vector2(br["c"])
		var dir: Vector2 = br["dir"]
		if absf(rel.dot(dir)) <= float(br["span"]) and absf(rel.dot(Vector2(-dir.y, dir.x))) <= float(br["half_w"]):
			return true
	return false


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
	var chunks: Array = []
	var i := 0
	while i < segs.size():
		var j := mini(i + CHUNK, segs.size())
		var clo := Vector2(1.0e12, 1.0e12)
		var chi := Vector2(-1.0e12, -1.0e12)
		for k in range(i, j):
			var ca: Vector2 = segs[k][0]
			var cb: Vector2 = segs[k][1]
			var cw := float(segs[k][2])
			clo = Vector2(minf(clo.x, minf(ca.x, cb.x) - cw), minf(clo.y, minf(ca.y, cb.y) - cw))
			chi = Vector2(maxf(chi.x, maxf(ca.x, cb.x) + cw), maxf(chi.y, maxf(ca.y, cb.y) + cw))
		chunks.append({"min": clo, "max": chi, "from": i, "to": j})
		i = j
	rivers.append({"min": lo, "max": hi, "segs": segs, "chunks": chunks})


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
		var list: Array = river["segs"]
		for chunk in river["chunks"]:
			var clo: Vector2 = chunk["min"]
			var chi: Vector2 = chunk["max"]
			if x < clo.x or x > chi.x or z < clo.y or z > chi.y:
				continue
			for index in range(int(chunk["from"]), int(chunk["to"])):
				var s: Array = list[index]
				var a: Vector2 = s[0]
				var b: Vector2 = s[1]
				var half := float(s[2])
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				if d < half:
					var t := d / half
					best = maxf(best, float(s[3]) * (1.0 - t * t))
	return best


## How deep the water is above the bed here (0 on land and on the dry banks).
## Pass `y` (your height) to be dry on a bridge: above the deck you are over the water, not in it.
static func water_depth(x: float, z: float, y: float = -1000.0) -> float:
	if y > 1.5 and on_span(x, z):
		return 0.0
	return maxf(0.0, depth_at(x, z) + SURFACE)


static func in_water(x: float, z: float) -> bool:
	return depth_at(x, z) > 0.05


## Share of its normal top speed a car can reach here (it slows as the water deepens).
static func car_factor(x: float, z: float, y: float = -1000.0) -> float:
	return 1.0 - 0.65 * clampf(water_depth(x, z, y) / MAX_FORD, 0.0, 1.0)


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
		var list: Array = river["segs"]
		for chunk in river["chunks"]:
			var clo: Vector2 = chunk["min"]
			var chi: Vector2 = chunk["max"]
			if x1 < clo.x or x0 > chi.x or z1 < clo.y or z0 > chi.y:
				continue
			for index in range(int(chunk["from"]), int(chunk["to"])):
				var s: Array = list[index]
				var a: Vector2 = s[0]
				var b: Vector2 = s[1]
				var closest := Geometry2D.get_closest_point_to_segment(centre, a, b)
				if centre.distance_to(closest) < float(s[2]) + diag:
					return true
	return false
