extends RefCounted
## The plains: a flat green ground with the lake and river beds dug into it (see water_kit.gd).
## Built as a grid of big cells. A cell with no water is one flat rectangle (long runs of them are
## merged into one); a cell with water is split four ways again and again, down to about 23 m, and
## those smallest squares take their corner heights from the bed. Every piece has its own
## collision, so you can walk down a bank and into the water.

const WaterKit := preload("res://scripts/water_kit.gd")

const RANGE := 48000.0
const ROOT := 3000.0
const LEVELS := 7
const LAND := Color(0.2, 0.36, 0.2)
const BED := Color(0.3, 0.27, 0.2)
## Dug cells further than this from the eye are not drawn (the dark floor below the plains shows).
const VISIBLE := 12000.0

static var _heights: Dictionary = {}


class MeshData:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()


static func build(parent: Node3D, visual_layer: int) -> void:
	_heights = {}
	var min_cell := ROOT / pow(2.0, float(LEVELS))
	var count := int(RANGE * 2.0 / ROOT)
	var flat := MeshData.new()
	for row in count:
		var z0 := -RANGE + float(row) * ROOT
		var run := -1
		for col in count + 1:
			var x0 := -RANGE + float(col) * ROOT
			var wet := false
			if col < count:
				wet = WaterKit.touches(x0, z0, x0 + ROOT, z0 + ROOT)
			if col < count and not wet:
				if run < 0:
					run = col
				continue
			if run >= 0:
				_quad(flat, -RANGE + float(run) * ROOT, z0, x0, z0 + ROOT, 0.0, 0.0, 0.0, 0.0)
				run = -1
			if wet:
				var cell := MeshData.new()
				_split(cell, x0, z0, ROOT, min_cell)
				_emit(parent, cell, visual_layer, true)
	_emit(parent, flat, visual_layer, false)


static func _split(m: MeshData, x0: float, z0: float, size: float, min_cell: float) -> void:
	var x1 := x0 + size
	var z1 := z0 + size
	if not WaterKit.touches(x0, z0, x1, z1):
		_quad(m, x0, z0, x1, z1, 0.0, 0.0, 0.0, 0.0)
		return
	if size <= min_cell * 1.01:
		_quad(m, x0, z0, x1, z1, _h(x0, z0, min_cell), _h(x1, z0, min_cell), _h(x1, z1, min_cell), _h(x0, z1, min_cell))
		return
	var half := size * 0.5
	_split(m, x0, z0, half, min_cell)
	_split(m, x0 + half, z0, half, min_cell)
	_split(m, x0, z0 + half, half, min_cell)
	_split(m, x0 + half, z0 + half, half, min_cell)


## Height of the bed at a grid corner (cached: neighbours share corners).
static func _h(x: float, z: float, min_cell: float) -> float:
	var key := Vector2i(roundi(x / min_cell), roundi(z / min_cell))
	if _heights.has(key):
		return float(_heights[key])
	var h := -WaterKit.depth_at(x, z)
	_heights[key] = h
	return h


static func _colour(h: float) -> Color:
	return LAND.lerp(BED, clampf(-h / 1.5, 0.0, 1.0))


static func _quad(m: MeshData, x0: float, z0: float, x1: float, z1: float, h00: float, h10: float, h11: float, h01: float) -> void:
	var a := Vector3(x0, h00, z0)
	var b := Vector3(x1, h10, z0)
	var c := Vector3(x1, h11, z1)
	var d := Vector3(x0, h01, z1)
	_tri(m, a, b, c, h00, h10, h11)
	_tri(m, a, c, d, h00, h11, h01)


static func _tri(m: MeshData, a: Vector3, b: Vector3, c: Vector3, ha: float, hb: float, hc: float) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length() < 0.000001:
		normal = Vector3.UP
	normal = normal.normalized()
	if normal.y < 0.0:
		normal = -normal
	m.v.append(a)
	m.v.append(b)
	m.v.append(c)
	m.n.append(normal)
	m.n.append(normal)
	m.n.append(normal)
	m.c.append(_colour(ha))
	m.c.append(_colour(hb))
	m.c.append(_colour(hc))


static func _emit(parent: Node3D, m: MeshData, visual_layer: int, ranged: bool) -> void:
	if m.v.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m.v
	arrays[Mesh.ARRAY_NORMAL] = m.n
	arrays[Mesh.ARRAY_COLOR] = m.c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	mesh.surface_set_material(0, material)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.layers = visual_layer
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ranged:
		instance.visibility_range_end = VISIBLE
	parent.add_child(instance)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.set_faces(m.v)
	concave.backface_collision = true
	shape.shape = concave
	body.add_child(shape)
	parent.add_child(body)
