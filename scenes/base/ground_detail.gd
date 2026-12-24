extends Node3D
## Stage 84: ground cover that follows the eye. Grass tufts and pebbles are scattered in a ring
## around the camera (deterministic per 5 m cell, so a spot always looks the same), as two
## MultiMeshes of under 1000 instances. Hidden when you are high up, inside the compound fence,
## in water, or on a road.

const WaterKit := preload("res://scripts/water_kit.gd")

const CELL := 5.0
const HALF := 8  # cells each way: a 85 m square
const TUFTS_PER_CELL := 3
const HIDE_ABOVE := 70.0
const FENCE_CENTRE := Vector3(21.0, 0.0, 0.0)
const FENCE_CLEAR := 188.0
const MOVE_TO_REFRESH := 6.0

var _grass: MultiMeshInstance3D = null
var _pebbles: MultiMeshInstance3D = null
var _last := Vector3(1.0e9, 0.0, 1.0e9)
var _road_cells: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _density := 1.0


## `routes`: the road polylines (arrays of Vector3), so tufts keep off the tarmac.
func setup(routes: Array) -> void:
	_density = clampf(Quality.detail(), 0.3, 1.0)
	for route in routes:
		var pts: Array = route
		for i in range(1, pts.size()):
			var a: Vector3 = pts[i - 1]
			var c: Vector3 = pts[i]
			var steps := maxi(1, int(a.distance_to(c) / 6.0))
			for s in steps + 1:
				var p := a.lerp(c, float(s) / float(steps))
				_road_cells[Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))] = true
	var max_grass := (HALF * 2 + 1) * (HALF * 2 + 1) * TUFTS_PER_CELL
	_grass = _make_multimesh(_grass_mesh(), max_grass, Color(1, 1, 1))
	_pebbles = _make_multimesh(_pebble_mesh(), (HALF * 2 + 1) * (HALF * 2 + 1), Color(1, 1, 1))


func _make_multimesh(mesh: Mesh, count: int, _tint: Color) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	add_child(mi)
	return mi


func _grass_mesh() -> Mesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = 0.14
	mesh.top_radius = 0.0
	mesh.height = 0.55
	mesh.radial_segments = 4
	mesh.rings = 1
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	mesh.material = m
	return mesh


func _pebble_mesh() -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.2
	mesh.radial_segments = 5
	mesh.rings = 2
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	mesh.material = m
	return mesh


func _process(_delta: float) -> void:
	if _grass == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var low := eye.y < HIDE_ABOVE and Quality.ground_cover
	_grass.visible = low
	_pebbles.visible = low
	if not low:
		return
	if Vector2(eye.x - _last.x, eye.z - _last.z).length() < MOVE_TO_REFRESH:
		return
	_last = eye
	_refresh(eye)


func _refresh(eye: Vector3) -> void:
	var gm := _grass.multimesh
	var pm := _pebbles.multimesh
	var gi := 0
	var pn := 0
	var cx0 := floori(eye.x / CELL)
	var cz0 := floori(eye.z / CELL)
	for dz in range(-HALF, HALF + 1):
		for dx in range(-HALF, HALF + 1):
			var cx := cx0 + dx
			var cz := cz0 + dz
			var centre := Vector3((float(cx) + 0.5) * CELL, 0.0, (float(cz) + 0.5) * CELL)
			if Vector2(centre.x - FENCE_CENTRE.x, centre.z - FENCE_CENTRE.z).length() < FENCE_CLEAR:
				continue
			if _road_cells.has(Vector2i(floori(centre.x / 8.0), floori(centre.z / 8.0))):
				continue
			if WaterKit.in_water(centre.x, centre.z) or WaterKit.depth_at(centre.x, centre.z) > 0.0:
				continue
			_rng.seed = hash(Vector2i(cx, cz))
			# Thinner toward the edge of the ring, and thinner on weaker graphics.
			var edge := float(maxi(absi(dx), absi(dz))) / float(HALF)
			var keep := (1.0 - edge * 0.6) * _density
			for t in TUFTS_PER_CELL:
				var jitter := Vector3(_rng.randf() * CELL, 0.0, _rng.randf() * CELL)
				var scale_y := _rng.randf_range(0.7, 1.6)
				var shade := _rng.randf_range(0.0, 1.0)
				if _rng.randf() > keep:
					continue
				var p := Vector3(float(cx) * CELL, 0.0, float(cz) * CELL) + jitter
				var spin := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(1.0, scale_y, 1.0))
				gm.set_instance_transform(gi, Transform3D(spin, p + Vector3(0.0, 0.27 * scale_y, 0.0)))
				gm.set_instance_color(gi, Color(0.18, 0.38, 0.12).lerp(Color(0.42, 0.5, 0.2), shade))
				gi += 1
			if _rng.randf() < 0.4 * keep:
				var q := Vector3(float(cx) * CELL, 0.0, float(cz) * CELL) + Vector3(_rng.randf() * CELL, 0.0, _rng.randf() * CELL)
				var grey := _rng.randf_range(0.35, 0.55)
				pm.set_instance_transform(pn, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.6, 1.6)), q + Vector3(0.0, 0.05, 0.0)))
				pm.set_instance_color(pn, Color(grey, grey, grey * 1.05))
				pn += 1
	gm.visible_instance_count = gi
	pm.visible_instance_count = pn
