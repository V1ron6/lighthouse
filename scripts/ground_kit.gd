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
## The ground colour is made in a shader from world position (patches of lush, dry and bare
## earth, with fine grain that fades out with distance); the mesh only says how bed-like each
## point is (0 land .. 1 river or lake bed) in its vertex colour.
const GROUND_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 lush : source_color = vec3(0.17, 0.33, 0.12);
uniform vec3 meadow : source_color = vec3(0.27, 0.43, 0.15);
uniform vec3 dry : source_color = vec3(0.47, 0.46, 0.22);
uniform vec3 earth : source_color = vec3(0.4, 0.31, 0.2);
uniform vec3 bed : source_color = vec3(0.26, 0.22, 0.15);
varying vec3 wpos;
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wpos.xz;
	float big = vnoise(p / 900.0) * 0.65 + vnoise(p / 260.0) * 0.35;
	float mid = vnoise(p / 45.0);
	float fine = vnoise(p / 3.5) * 0.6 + vnoise(p / 1.1) * 0.4;
	float near = 1.0 - clamp(length(VERTEX) / 700.0, 0.0, 1.0);
	vec3 col = mix(lush, meadow, smoothstep(0.3, 0.7, mid * 0.5 + big * 0.5));
	col = mix(col, dry, smoothstep(0.5, 0.78, big) * 0.85);
	col = mix(col, earth, smoothstep(0.7, 0.86, vnoise(p / 70.0 + 9.0) * 0.6 + big * 0.4) * 0.8);
	col *= 1.0 + (fine - 0.5) * 0.22 * near;
	col = mix(col, bed, COLOR.r);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
"""

static var _material: ShaderMaterial = null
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
				var from_x := -RANGE + float(run) * ROOT
				_quad(flat, from_x, z0, x0, z0 + ROOT, 0.0, 0.0, 0.0, 0.0)
				_floor_box(parent, from_x, z0, x0, z0 + ROOT)
				run = -1
			if wet:
				var cell := MeshData.new()
				_split(cell, x0, z0, ROOT, min_cell)
				_emit(parent, cell, visual_layer, true, true)
	_emit(parent, flat, visual_layer, false, false)


static func _split(m: MeshData, x0: float, z0: float, size: float, min_cell: float) -> void:
	var x1 := x0 + size
	var z1 := z0 + size
	if not WaterKit.touches(x0, z0, x1, z1):
		if size > 375.0:
			# Flat, but cut into smaller squares so no collision triangle is huge.
			var part := size * 0.5
			_split(m, x0, z0, part, min_cell)
			_split(m, x0 + part, z0, part, min_cell)
			_split(m, x0, z0 + part, part, min_cell)
			_split(m, x0 + part, z0 + part, part, min_cell)
		else:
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


## How much the bed shows through the grass: more the deeper the bed is dug.
static func _colour(h: float) -> Color:
	var t := clampf(-h / 1.5, 0.0, 1.0)
	return Color(t, t, t, 1.0)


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


## A thick box under a flat run of cells: solid ground that is cheap and cannot be tunnelled.
static func _floor_box(parent: Node3D, x0: float, z0: float, x1: float, z1: float) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3((x0 + x1) * 0.5, -10.0, (z0 + z1) * 0.5)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(x1 - x0, 20.0, z1 - z0)
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)


static func _ground_material() -> ShaderMaterial:
	if _material == null:
		var shader := Shader.new()
		shader.code = GROUND_SHADER
		_material = ShaderMaterial.new()
		_material.shader = shader
	return _material


static func _emit(parent: Node3D, m: MeshData, visual_layer: int, ranged: bool, collide: bool) -> void:
	if m.v.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m.v
	arrays[Mesh.ARRAY_NORMAL] = m.n
	arrays[Mesh.ARRAY_COLOR] = m.c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _ground_material())
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.layers = visual_layer
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ranged:
		instance.visibility_range_end = VISIBLE
	parent.add_child(instance)
	if not collide:
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.set_faces(m.v)
	concave.backface_collision = true
	shape.shape = concave
	body.add_child(shape)
	parent.add_child(body)
