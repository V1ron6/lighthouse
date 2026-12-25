extends RefCounted
## Stage 86: walking help for the people in the grounds. Keeps the obstacles (buildings),
## shelters and points of interest of the compound (world metres, x and z), and finds paths
## around the obstacles with a small grid A* followed by string pulling.
## People have no physics bodies; the obstacles only keep their routes out of buildings.

const CELL := 3.0
const PAD := 24.0
const MAX_NODES := 9000
const MAX_STEPS := 1600
const MARGIN := 0.9

static var boxes: Array = []  # Rect2 in (x, z)
static var circles: Array = []  # Vector3 (x, z, radius)
static var shelters: Array = []  # Vector3 world points
static var pois: Array = []  # {"name": String, "pos": Vector3}
## Time (seconds since start) until which a raid on the base counts as going on.
static var raid_until := 0.0


static func reset() -> void:
	boxes = []
	circles = []
	shelters = []
	pois = []


static func add_box(centre: Vector3, half_x: float, half_z: float) -> void:
	boxes.append(Rect2(centre.x - half_x, centre.z - half_z, half_x * 2.0, half_z * 2.0))


static func add_circle(centre: Vector3, radius: float) -> void:
	circles.append(Vector3(centre.x, centre.z, radius))


static func add_shelter(point: Vector3) -> void:
	shelters.append(point)


static func add_poi(poi_name: String, point: Vector3) -> void:
	pois.append({"name": poi_name, "pos": point})


static func raid_on() -> bool:
	return Time.get_ticks_msec() / 1000.0 < raid_until


## Nearest shelter to a point, or Vector3.INF when none is within `reach` metres.
static func nearest_shelter(from: Vector3, reach: float) -> Vector3:
	var best := Vector3.INF
	var best_d := reach
	for s in shelters:
		var spot: Vector3 = s
		var d := Vector2(spot.x - from.x, spot.z - from.z).length()
		if d < best_d:
			best_d = d
			best = spot
	return best


static func blocked(p: Vector2, margin: float = MARGIN) -> bool:
	for r in boxes:
		if (r as Rect2).grow(margin).has_point(p):
			return true
	for c in circles:
		var circle: Vector3 = c
		if p.distance_to(Vector2(circle.x, circle.y)) < circle.z + margin:
			return true
	return false


## True when the straight line between two points touches no obstacle.
static func clear_line(a: Vector2, b: Vector2) -> bool:
	var length := a.distance_to(b)
	var steps := maxi(1, ceili(length / 1.0))
	for i in range(1, steps):
		var p := a.lerp(b, float(i) / float(steps))
		if blocked(p, 0.4):
			return false
	return true


## Waypoints from `from` to `to` (the start is not included, the goal is the last point).
static func find_path(from: Vector3, to: Vector3) -> Array:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	if clear_line(a, b):
		return [to]
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(PAD, PAD)
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(PAD, PAD)
	var cols := ceili((hi.x - lo.x) / CELL)
	var rows := ceili((hi.y - lo.y) / CELL)
	if cols * rows > MAX_NODES:
		return [to]
	var start := _index(a, lo, cols, rows)
	var goal := _index(b, lo, cols, rows)
	var cost := {start: 0.0}
	var came := {}
	var score := {start: _heuristic(start, goal, cols)}
	var open: Array = [start]
	var closed := {}
	var free_cache := {}
	var steps := 0
	var found := false
	while not open.is_empty() and steps < MAX_STEPS:
		steps += 1
		var best_i := 0
		var best_f := INF
		for i in open.size():
			var f: float = score[open[i]]
			if f < best_f:
				best_f = f
				best_i = i
		var cur: int = open[best_i]
		open[best_i] = open[open.size() - 1]
		open.pop_back()
		if cur == goal:
			found = true
			break
		closed[cur] = true
		var cx := cur % cols
		var cy := floori(float(cur) / float(cols))
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var nx := cx + dx
				var ny := cy + dy
				if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
					continue
				var nxt := ny * cols + nx
				if closed.has(nxt):
					continue
				if not _free(nxt, lo, cols, free_cache, start, goal):
					continue
				if dx != 0 and dy != 0:
					if not _free(cy * cols + nx, lo, cols, free_cache, start, goal) or not _free(ny * cols + cx, lo, cols, free_cache, start, goal):
						continue
				var step_cost := 1.414 if (dx != 0 and dy != 0) else 1.0
				var g: float = float(cost[cur]) + step_cost
				if not cost.has(nxt) or g < float(cost[nxt]):
					cost[nxt] = g
					came[nxt] = cur
					score[nxt] = g + _heuristic(nxt, goal, cols)
					if not open.has(nxt):
						open.append(nxt)
	if not found:
		return [to]
	var cells: Array = []
	var node := goal
	while node != start:
		cells.append(_centre(node, lo, cols))
		node = int(came[node])
	cells.reverse()
	var pts: Array = [a]
	for c in cells:
		pts.append(c)
	pts[pts.size() - 1] = b
	# String pulling: skip every waypoint that can be bypassed in a straight line.
	var out: Array = []
	var k := 0
	while k < pts.size() - 1:
		var j := pts.size() - 1
		while j > k + 1 and not clear_line(pts[k], pts[j]):
			j -= 1
		var p: Vector2 = pts[j]
		out.append(Vector3(p.x, to.y, p.y))
		k = j
	return out


static func _index(p: Vector2, lo: Vector2, cols: int, rows: int) -> int:
	var cx := clampi(floori((p.x - lo.x) / CELL), 0, cols - 1)
	var cy := clampi(floori((p.y - lo.y) / CELL), 0, rows - 1)
	return cy * cols + cx


static func _centre(index: int, lo: Vector2, cols: int) -> Vector2:
	var cx := index % cols
	var cy := floori(float(index) / float(cols))
	return lo + Vector2((float(cx) + 0.5) * CELL, (float(cy) + 0.5) * CELL)


static func _heuristic(index: int, goal: int, cols: int) -> float:
	var ax := index % cols
	var ay := floori(float(index) / float(cols))
	var bx := goal % cols
	var by := floori(float(goal) / float(cols))
	return Vector2(float(ax - bx), float(ay - by)).length()


static func _free(index: int, lo: Vector2, cols: int, cache: Dictionary, start: int, goal: int) -> bool:
	if index == start or index == goal:
		return true
	if not cache.has(index):
		cache[index] = not blocked(_centre(index, lo, cols))
	return bool(cache[index])
