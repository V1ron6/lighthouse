extends RefCounted
## Builds the trade roads: a raised, sloped-shoulder asphalt strip with edge lines and a dashed
## centre line, following each convoy route. The road top is TOP metres above the ground, with
## shoulders sloping down to the grass over a metre or so, so nothing hits a vertical step.
## Near the lighthouse the road also gets collision, so you can walk on it. Vehicles ride its
## height through TradeSim.surface_height (which uses the same numbers).

const WaterKit := preload("res://scripts/water_kit.gd")
const TOP := 0.3
const HALF := 5.0
const OUTER := 6.4
const EDGE_LINE := 4.3
const LINE_Y := 0.04
const DASH_PERIOD := 9.0
const DASH_ON := 3.0
const NEAR_COLLISION := 320.0


static func build(parent: Node3D, routes: Array, depot: Vector3) -> void:
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.15, 0.16, 0.19)
	road_mat.roughness = 0.95
	road_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color(0.85, 0.86, 0.88)
	edge_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = Color(0.95, 0.8, 0.3)
	dash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var seen := {}
	var collision := StaticBody3D.new()
	parent.add_child(collision)
	for pts in _cut_for_bridges(routes):
		var road := SurfaceTool.new()
		road.begin(Mesh.PRIMITIVE_TRIANGLES)
		road.set_material(road_mat)
		var edges := SurfaceTool.new()
		edges.begin(Mesh.PRIMITIVE_TRIANGLES)
		edges.set_material(edge_mat)
		var dashes := SurfaceTool.new()
		dashes.begin(Mesh.PRIMITIVE_TRIANGLES)
		dashes.set_material(dash_mat)
		var made := _strip(pts, seen, road, edges, dashes)
		if made == 0:
			continue
		var mesh := ArrayMesh.new()
		road.commit(mesh)
		edges.commit(mesh)
		dashes.commit(mesh)
		var inst := MeshInstance3D.new()
		inst.mesh = mesh
		parent.add_child(inst)
		var near := false
		for p in pts:
			if Vector2((p as Vector3).x, (p as Vector3).z).length() < NEAR_COLLISION:
				near = true
				break
		if near:
			var road_only := ArrayMesh.new()
			var again := SurfaceTool.new()
			again.begin(Mesh.PRIMITIVE_TRIANGLES)
			var spare_a := SurfaceTool.new()
			spare_a.begin(Mesh.PRIMITIVE_TRIANGLES)
			var spare_b := SurfaceTool.new()
			spare_b.begin(Mesh.PRIMITIVE_TRIANGLES)
			_strip(pts, {}, again, spare_a, spare_b)
			again.commit(road_only)
			var shape := CollisionShape3D.new()
			shape.shape = road_only.create_trimesh_shape()
			collision.add_child(shape)
	_depot_pad(parent, depot)


## The routes with the stretches under a bridge taken out (the bridge deck carries the road there).
static func _cut_for_bridges(routes: Array) -> Array:
	if WaterKit.bridges.is_empty():
		return routes
	var out: Array = []
	for pts in routes:
		var cur: Array = []
		for k in pts.size() - 1:
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[k + 1]
			if cur.is_empty():
				cur.append(a)
			var seg_len := Vector2(b.x - a.x, b.z - a.z).length()
			var cuts: Array = []
			if seg_len > 0.01:
				for br in WaterKit.bridges:
					var c: Vector2 = br["c"]
					var closest := Geometry2D.get_closest_point_to_segment(c, Vector2(a.x, a.z), Vector2(b.x, b.z))
					if closest.distance_to(c) < 3.0:
						var tc := Vector2(a.x, a.z).distance_to(closest)
						var reach := float(br["span"]) + float(br["ramp"])
						cuts.append([tc - reach, tc + reach])
			if cuts.is_empty():
				cur.append(b)
				continue
			cuts.sort_custom(func(m, n): return float(m[0]) < float(n[0]))
			var dir := (b - a) / seg_len
			var at := 0.0
			for cut in cuts:
				var t0 := maxf(float(cut[0]), at)
				var t1 := minf(float(cut[1]), seg_len)
				if t0 > at + 1.0:
					cur.append(a + dir * t0)
				if cur.size() >= 2:
					out.append(cur)
				cur = []
				at = t1
				if t1 < seg_len:
					cur.append(a + dir * t1)
			if at < seg_len - 0.5:
				cur.append(b)
			else:
				cur = []
		if cur.size() >= 2:
			out.append(cur)
	return out


## The raised, sloped depot apron the trucks load on (a square frustum, with collision).
static func _depot_pad(parent: Node3D, depot: Vector3) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 22.5 * sqrt(2.0)
	mesh.bottom_radius = 24.75 * sqrt(2.0)
	mesh.height = TOP
	mesh.radial_segments = 4
	mesh.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.22, 0.27)
	mesh.material = mat
	var body := StaticBody3D.new()
	body.position = depot + Vector3(0.0, TOP * 0.5, 0.0)
	body.rotation.y = PI * 0.25
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_convex_shape()
	body.add_child(shape)
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	body.add_child(inst)
	parent.add_child(body)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.75, 0.25)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.75, 0.25)
	glow.emission_energy_multiplier = 2.0
	var post := MeshInstance3D.new()
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(1.0, 6.0, 1.0)
	post_mesh.material = glow
	post.mesh = post_mesh
	post.position = depot + Vector3(19.5, 3.2, 19.5)
	parent.add_child(post)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	st.set_normal(na)
	st.add_vertex(a)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_normal(nc)
	st.add_vertex(c)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3) -> void:
	_tri(st, a, b, c, na, nb, nb)
	_tri(st, a, c, d, na, nb, na)


## Left-pointing flat normal of a flat direction.
static func _left(dir: Vector3) -> Vector3:
	return Vector3(dir.z, 0.0, -dir.x).normalized()


## Adds one route to the three surface tools; returns how many new segments were made.
static func _strip(pts: Array, seen: Dictionary, road: SurfaceTool, edges: SurfaceTool, dashes: SurfaceTool) -> int:
	var count := pts.size()
	if count < 2:
		return 0
	var tangents: Array = []
	for i in count:
		var dir_in := Vector3.ZERO
		var dir_out := Vector3.ZERO
		if i > 0:
			dir_in = ((pts[i] as Vector3) - (pts[i - 1] as Vector3))
			dir_in.y = 0.0
			dir_in = dir_in.normalized()
		if i < count - 1:
			dir_out = ((pts[i + 1] as Vector3) - (pts[i] as Vector3))
			dir_out.y = 0.0
			dir_out = dir_out.normalized()
		var t := (dir_in + dir_out)
		if t.length() < 0.01:
			t = dir_out if dir_out.length() > 0.0 else dir_in
		tangents.append(t.normalized())
	var made := 0
	var acc := 0.0
	var up := Vector3.UP
	for k in count - 1:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var seg_len := Vector2(b.x - a.x, b.z - a.z).length()
		var seg_dir := (b - a)
		seg_dir.y = 0.0
		seg_dir = seg_dir.normalized()
		var key := "%d,%d,%d,%d" % [roundi(a.x), roundi(a.z), roundi(b.x), roundi(b.z)]
		var rkey := "%d,%d,%d,%d" % [roundi(b.x), roundi(b.z), roundi(a.x), roundi(a.z)]
		var fresh := not seen.has(key) and not seen.has(rkey)
		if fresh:
			seen[key] = true
		var u0 := acc
		acc += seg_len
		if not fresh:
			continue
		made += 1
		var na := _left(tangents[k])
		var nb := _left(tangents[k + 1])
		var offsets := [OUTER, HALF, -HALF, -OUTER]
		var heights := [-0.15, TOP, TOP, -0.15]
		var ring_a: Array = []
		var ring_b: Array = []
		for e in 4:
			ring_a.append(Vector3(a.x, a.y, a.z) + na * float(offsets[e]) + up * float(heights[e]))
			ring_b.append(Vector3(b.x, b.y, b.z) + nb * float(offsets[e]) + up * float(heights[e]))
		var shoulder_l := (na * 0.2 + up).normalized()
		var shoulder_r := (-na * 0.2 + up).normalized()
		_quad(road, ring_a[0], ring_a[1], ring_b[1], ring_b[0], shoulder_l, shoulder_l)
		_quad(road, ring_a[1], ring_a[2], ring_b[2], ring_b[1], up, up)
		_quad(road, ring_a[2], ring_a[3], ring_b[3], ring_b[2], shoulder_r, shoulder_r)
		# Edge lines.
		var y := TOP + LINE_Y
		for side in [-1.0, 1.0]:
			var o0: float = EDGE_LINE * float(side) - 0.11
			var o1: float = EDGE_LINE * float(side) + 0.11
			_quad(edges, Vector3(a.x, a.y + y, a.z) + na * o0, Vector3(a.x, a.y + y, a.z) + na * o1, Vector3(b.x, b.y + y, b.z) + nb * o1, Vector3(b.x, b.y + y, b.z) + nb * o0, up, up)
		# Dashed centre line, in step along the whole route.
		var seg_n := _left(seg_dir)
		var u := u0
		var end := u0 + seg_len
		while u < end:
			var phase := fposmod(u, DASH_PERIOD)
			if phase < DASH_ON:
				var on_len := minf(DASH_ON - phase, end - u)
				var f0 := (u - u0) / maxf(seg_len, 0.01)
				var f1 := (u - u0 + on_len) / maxf(seg_len, 0.01)
				var p0 := Vector3(a.x, lerpf(a.y, b.y, f0) + y, a.z) + seg_dir * (u - u0)
				var p1 := Vector3(a.x, lerpf(a.y, b.y, f1) + y, a.z) + seg_dir * (u - u0 + on_len)
				_quad(dashes, p0 + seg_n * -0.12, p0 + seg_n * 0.12, p1 + seg_n * 0.12, p1 + seg_n * -0.12, up, up)
				u += on_len
			else:
				u += DASH_PERIOD - phase
	return made
