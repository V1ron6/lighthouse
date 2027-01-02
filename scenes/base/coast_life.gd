extends Node3D
## Stage 121: life on the shore. The ocean (ocean.gd) and the south bay (coast.gd) had sand and
## foam but nothing living on them. This adds, all round the coast:
##  - leaning coconut palms on the dry edge of the beach (none across the bay mouth),
##  - reed and cattail beds in the shallows along both banks of the bay,
##  - driftwood logs and dark kelp lines on the sand.
## Each of 24 sectors of the coast is one PropBatch (a handful of meshes) that switches off when
## you are far from it, so the whole coast costs a few dozen draw calls. Fixed seed.

const CoastRing := preload("res://scripts/coast_ring.gd")
const PropBatch := preload("res://scripts/prop_batch.gd")
const VegetationKit := preload("res://scripts/vegetation_kit.gd")

## Stage 122: the same global wind the inland plants use (weather raises it in storms). Every plant
## leans by its height above the sand; each gets its own phase from where it stands.
const SWAY_CODE := """
shader_type spatial;
global uniform float wind_strength;
uniform vec4 albedo : source_color = vec4(0.3, 0.5, 0.3, 1.0);
uniform float height = 10.0;
uniform float amp = 0.4;
void vertex() {
	float phase = VERTEX.x * 0.09 + VERTEX.z * 0.11;
	float h = clamp(VERTEX.y / height, 0.0, 1.0);
	h = h * h;
	float gust = 0.65 + 0.35 * sin(TIME * 0.35 + VERTEX.x * 0.004);
	VERTEX.x += (sin(TIME * 1.4 + phase) + 0.5 * sin(TIME * 2.9 + phase * 1.7)) * amp * h * gust * wind_strength;
	VERTEX.z += cos(TIME * 1.2 + phase * 1.3) * amp * 0.6 * h * gust * wind_strength;
}
void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = 0.9;
}
"""

const SECTORS := 24
const VIEW := 5500.0
const PALM_SPACING := 90.0
const REED_SPACING := 38.0

var _batches: Array = []
var _origins: Array = []
var _rng := RandomNumberGenerator.new()


static func at(angle_deg: float, radius: float, y: float = 0.0) -> Vector3:
	var a := deg_to_rad(angle_deg)
	return Vector3(cos(a) * radius, y, sin(a) * radius)


func _ready() -> void:
	_rng.seed = 2121
	for s in SECTORS:
		var centre := (float(s) + 0.5) * 360.0 / float(SECTORS)
		_origins.append(at(centre, CoastRing.shore_radius(centre)))
		var b := PropBatch.new()
		b.colour("palm_trunk", Color(0.42, 0.32, 0.22))
		b.colour("palm_leaf", Color(0.2, 0.5, 0.22))
		b.colour("palm_leaf2", Color(0.3, 0.6, 0.25))
		b.colour("nut", Color(0.35, 0.22, 0.12))
		b.colour("reed", Color(0.45, 0.6, 0.3))
		b.colour("cattail", Color(0.3, 0.2, 0.12))
		b.colour("wood", Color(0.52, 0.44, 0.34))
		b.colour("kelp", Color(0.16, 0.3, 0.2))
		_batches.append(b)
	_palms()
	_reeds()
	_driftwood()
	VegetationKit.ensure_wind()
	var shader := Shader.new()
	shader.code = SWAY_CODE
	# Trunk and fronds share one height and strength so the crown stays joined to the trunk.
	var sway := {"palm_trunk": [10.0, 0.45], "palm_leaf": [10.0, 0.45], "palm_leaf2": [10.0, 0.45], "nut": [10.0, 0.45], "reed": [2.4, 0.14], "cattail": [2.4, 0.14]}
	for s in SECTORS:
		var made: Dictionary = (_batches[s] as PropBatch).flush(self, VIEW, _origins[s])
		for key in sway:
			if not made.has(key):
				continue
			var mi: MeshInstance3D = made[key]
			var source := mi.material_override as StandardMaterial3D
			var wind := ShaderMaterial.new()
			wind.shader = shader
			wind.set_shader_parameter("albedo", source.albedo_color)
			wind.set_shader_parameter("height", float(sway[key][0]))
			wind.set_shader_parameter("amp", float(sway[key][1]))
			mi.material_override = wind
	_batches.clear()


func _sector(angle_deg: float) -> int:
	return clampi(int(fposmod(angle_deg, 360.0) / (360.0 / float(SECTORS))), 0, SECTORS - 1)


func _local(pos: Vector3) -> Vector3:
	return pos - (_origins[_sector(rad_to_deg(atan2(pos.z, pos.x)))] as Vector3)


func _batch(pos: Vector3) -> PropBatch:
	return _batches[_sector(rad_to_deg(atan2(pos.z, pos.x)))]


# --- Palms ---

func _palms() -> void:
	var mouth := CoastRing.bay_mouth_deg()
	var a := 0.0
	while a < 360.0:
		var step_deg := rad_to_deg(PALM_SPACING / CoastRing.BASE) * _rng.randf_range(0.5, 1.5)
		a += step_deg
		if absf(fposmod(a - CoastRing.BAY_C + 180.0, 360.0) - 180.0) < mouth + 1.0:
			continue
		var r := CoastRing.shore_radius(a) - _rng.randf_range(35.0, 150.0)
		_palm(at(a, r), _rng.randf_range(0.85, 1.4))


func _palm(base: Vector3, scale_factor: float) -> void:
	var b := _batch(base)
	var p := _local(base)
	var lean_yaw := _rng.randf() * TAU
	var lean := Vector3(sin(lean_yaw), 0.0, cos(lean_yaw)) * _rng.randf_range(0.2, 0.6) * scale_factor
	var seg_h := 2.6 * scale_factor
	var top := p
	for i in 3:
		var radius := (0.3 - 0.06 * float(i)) * scale_factor
		b.cyl("palm_trunk", top, radius, seg_h, 6, radius * 0.85)
		top += Vector3(lean.x, seg_h, lean.z)
	b.sphere("nut", top + Vector3(0.0, -0.3, 0.0), 0.28 * scale_factor, Vector3.ONE, 5)
	for k in 7:
		var yaw := TAU * float(k) / 7.0 + _rng.randf_range(-0.2, 0.2)
		var orient := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _rng.randf_range(0.35, 0.8))
		var length := 3.4 * scale_factor
		var xf := Transform3D(orient, top + orient * Vector3(0.0, 0.0, length * 0.5))
		b.box_xf("palm_leaf" if k % 2 == 0 else "palm_leaf2", Vector3(0.7 * scale_factor, 0.05, length), xf)


# --- Reeds ---

func _reeds() -> void:
	for side in [-1.0, 1.0]:
		var r := CoastRing.BAY_START + 150.0
		while r < 17600.0:
			r += REED_SPACING * _rng.randf_range(0.6, 1.6)
			var w := CoastRing.bay_width(r) + _rng.randf_range(-5.0, 14.0) * side
			var ang := CoastRing.BAY_C + side * rad_to_deg(asin(clampf(w / r, 0.0, 0.95)))
			if r > CoastRing.shore_radius(ang) - 60.0:
				break
			_reed_clump(at(ang, r))


func _reed_clump(pos: Vector3) -> void:
	var b := _batch(pos)
	var p := _local(pos)
	for i in 5:
		var off := Vector3(_rng.randf_range(-0.6, 0.6), 0.0, _rng.randf_range(-0.6, 0.6))
		var h := _rng.randf_range(1.2, 2.3)
		b.cyl("reed", p + off, 0.035, h, 3, 0.012)
		if i % 2 == 0:
			b.cyl("cattail", p + off + Vector3(0.0, h - 0.45, 0.0), 0.07, 0.35, 5, 0.05)


# --- Driftwood and kelp ---

func _driftwood() -> void:
	for i in 260:
		var a := _rng.randf_range(0.0, 360.0)
		if absf(fposmod(a - CoastRing.BAY_C + 180.0, 360.0) - 180.0) < CoastRing.bay_mouth_deg() + 1.0:
			continue
		var pos := at(a, CoastRing.shore_radius(a) - _rng.randf_range(-4.0, 22.0))
		var b := _batch(pos)
		var yaw := _rng.randf() * TAU
		if i % 3 == 0:
			b.box("kelp", _local(pos) + Vector3(0.0, 0.02, 0.0), Vector3(_rng.randf_range(2.0, 6.0), 0.06, _rng.randf_range(0.6, 1.4)), yaw)
		else:
			var length := _rng.randf_range(1.8, 5.5)
			var radius := _rng.randf_range(0.12, 0.32)
			var orient := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
			b.box_xf("wood", Vector3(radius * 2.0, length, radius * 2.0), Transform3D(orient, _local(pos) + Vector3(0.0, radius, 0.0)))
