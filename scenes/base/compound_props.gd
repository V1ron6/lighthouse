extends Node3D
## Stage 83b: fills the enlarged compound (fence radius 190) with the things a base this size
## needs. Everything is merged into one mesh per material, so hundreds of props cost a handful
## of draw calls. World metres, lighthouse at the origin, fence centred on (21, 0).
##   Central Bus Station + barracks / troop bay (north), watchtowers and floodlights on the inner
##   fence ring, sandbag nests, a solar field, water tower, fuel depot, medical tent, firing range,
##   radio mast, wind turbines, container stacks, a rest garden and scattered trees and rocks.
## Nothing here is solid (you walk through it); the existing structures are left alone.

const DetailKit := preload("res://scripts/detail_kit.gd")
const Layout := preload("res://scripts/station_layout.gd")

const FENCE_CENTRE := Vector3(21.0, 0.0, 0.0)
const GATE_ANGLE := -0.98  # radians from the fence centre toward the runway gate (126, -158)

var _parts: Dictionary = {}
var _mats: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _taken: Array = []  # [Vector2 centre, float radius] of props placed by scatter


func build() -> void:
	_rng.seed = 8321
	_make_materials()
	_station()
	_barracks()
	_towers_and_lights()
	_solar_field()
	_water_tower()
	_fuel_depot()
	_medical_camp()
	_firing_range()
	_radio_mast()
	_wind_turbines()
	_containers()
	_rest_garden()
	_scatter_trees_and_rocks()
	_flush()


# --- Placement helpers ---

## True when a spot is clear of the existing compound (everything built before this stage lives
## in x -110..150, z -115..115 and the runway deck column) and inside the fence.
func _free(p: Vector3, margin: float = 0.0) -> bool:
	if absf(p.x - 20.0) < 130.0 + margin and absf(p.z) < 115.0 + margin:
		return false
	if p.x > 100.0 - margin and p.x < 152.0 + margin:
		return false
	if Vector2(p.x - FENCE_CENTRE.x, p.z - FENCE_CENTRE.z).length() > 176.0 - margin:
		return false
	if Vector2(p.x - Layout.STATION.x, p.z - Layout.STATION.z).length() < 26.0 + margin:
		return false
	if Vector2(p.x - Layout.BARRACKS.x, p.z - Layout.BARRACKS.z).length() < 26.0 + margin:
		return false
	for t in _taken:
		if (t[0] as Vector2).distance_to(Vector2(p.x, p.z)) < float(t[1]) + margin:
			return false
	return true


## An invisible solid block (world position of its floor centre, size) so props can be bumped into.
func _collider(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 128
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos + Vector3(0.0, size.y * 0.5, 0.0)
	add_child(body)


func _claim(p: Vector3, radius: float) -> void:
	_taken.append([Vector2(p.x, p.z), radius])


func _make_materials() -> void:
	var table := {
		"concrete": [Color(0.55, 0.57, 0.6), 0.0], "dark": [Color(0.08, 0.09, 0.11), 0.0],
		"steel": [Color(0.3, 0.34, 0.4), 0.0], "olive": [Color(0.28, 0.34, 0.2), 0.0],
		"white": [Color(0.9, 0.92, 0.94), 0.0], "yellow": [Color(0.95, 0.75, 0.1), 0.0],
		"red": [Color(0.75, 0.2, 0.18), 0.0], "blue": [Color(0.2, 0.4, 0.7), 0.0],
		"panel": [Color(0.1, 0.2, 0.42), 0.3], "wood": [Color(0.4, 0.28, 0.18), 0.0],
		"leaf": [Color(0.16, 0.4, 0.2), 0.0], "leaf2": [Color(0.22, 0.46, 0.18), 0.0],
		"rock": [Color(0.42, 0.42, 0.45), 0.0], "sand": [Color(0.62, 0.55, 0.38), 0.0],
		"glass": [Color(0.18, 0.4, 0.5), 0.2], "tarmac": [Color(0.14, 0.15, 0.18), 0.0],
		"lawn": [Color(0.15, 0.33, 0.2), 0.0], "green": [Color(0.3, 0.5, 0.3), 0.0],
		"glow_cyan": [Color(0.3, 0.88, 1.0), 2.0], "glow_amber": [Color(1.0, 0.8, 0.4), 2.2],
		"glow_red": [Color(1.0, 0.2, 0.15), 2.0],
	}
	for key in table:
		var m := StandardMaterial3D.new()
		m.albedo_color = table[key][0]
		m.roughness = 0.85
		var glow: float = table[key][1]
		if key.begins_with("glow_"):
			m.emission_enabled = true
			m.emission = table[key][0]
			m.emission_energy_multiplier = glow
		_mats[key] = m
	# Stage 113: lamps and signs that follow the time of day, and a light pool under each lamp.
	_mats["glow_amber"] = DetailKit.lit(Color(1.0, 0.8, 0.4), 0.2, 2.2)
	_mats["glow_cyan"] = DetailKit.lit(Color(0.3, 0.88, 1.0), 0.8, 2.0)
	_mats["pool"] = DetailKit.pool(Color(1.0, 0.8, 0.4), 0.2)


func _add(key: String, mesh: Mesh, xf: Transform3D) -> void:
	if not _parts.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[key] = st
	(_parts[key] as SurfaceTool).append_from(mesh, 0, xf)


func _box(key: String, pos: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(key, mesh, Transform3D(Basis(Vector3.UP, yaw), pos + Vector3(0.0, size.y * 0.5, 0.0)))


func _cyl(key: String, pos: Vector3, radius: float, height: float, sides: int = 8, top_radius: float = -1.0) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_add(key, mesh, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, height * 0.5, 0.0)))


func _flush() -> void:
	for key in _parts:
		var mi := MeshInstance3D.new()
		mi.mesh = (_parts[key] as SurfaceTool).commit()
		mi.material_override = _mats[key]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 1500.0 if Quality.detail() > 0.5 else 700.0
		add_child(mi)
	_parts = {}


func _label(text: String, pos: Vector3, size: float, yaw: float = 0.0, color: Color = Color(0.3, 0.88, 1.0)) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = size / 64.0
	label.modulate = color
	label.outline_size = 8
	label.position = pos
	label.rotation.y = yaw
	label.double_sided = true
	add_child(label)


# --- Bus station and barracks ---

func _station() -> void:
	var c := Layout.STATION
	_claim(c, 30.0)
	_box("tarmac", c + Vector3(0.0, 0.0, 6.0), Vector3(54.0, 0.1, 30.0))
	_box("concrete", c + Vector3(0.0, 0.0, -2.0), Vector3(40.0, 0.4, 8.0))  # platform
	_box("yellow", c + Vector3(0.0, 0.4, 2.1), Vector3(40.0, 0.02, 0.3))  # platform edge line
	# Canopy on posts, with a glowing roof edge.
	_box("steel", c + Vector3(0.0, 4.6, -2.0), Vector3(42.0, 0.35, 10.0))
	_box("glow_cyan", c + Vector3(0.0, 4.5, 3.2), Vector3(42.0, 0.15, 0.2))
	for i in 6:
		var x := -17.5 + float(i) * 7.0
		_cyl("steel", c + Vector3(x, 0.4, 1.8), 0.18, 4.2, 6)
		_collider(c + Vector3(x, 0.4, 1.8), Vector3(0.4, 4.2, 0.4))
		_box("glass", c + Vector3(x + 3.5, 0.4, -6.4), Vector3(6.6, 2.4, 0.1))
	# Benches, info board, ticket kiosk, bins.
	for i in 5:
		var x := -16.0 + float(i) * 8.0
		_box("wood", c + Vector3(x, 0.4, -4.5), Vector3(2.6, 0.12, 0.6))
		_box("dark", c + Vector3(x, 0.4, -4.2), Vector3(2.6, 0.5, 0.08))
	_box("dark", c + Vector3(15.0, 0.4, -1.0), Vector3(2.4, 2.4, 1.2))
	_collider(c + Vector3(15.0, 0.4, -1.0), Vector3(2.4, 2.4, 1.2))
	_box("glow_amber", c + Vector3(15.0, 1.8, 0.62), Vector3(1.6, 0.5, 0.05))
	_box("steel", c + Vector3(-19.0, 0.4, -1.0), Vector3(0.7, 0.9, 0.7))
	# Bay markings on the road: three bays along the curb.
	for i in 3:
		_box("white", c + Vector3(-12.0 + float(i) * 12.0, 0.11, 11.0), Vector3(0.3, 0.02, 8.0))
	_box("white", c + Vector3(24.0, 0.11, 11.0), Vector3(0.3, 0.02, 8.0))
	# Canopy ribs, post base plates and post lamps.
	for i in 8:
		_box("steel", c + Vector3(-21.0 + float(i) * 6.0, 4.35, -2.0), Vector3(0.2, 0.25, 10.0))
	for i in 6:
		var px := -17.5 + float(i) * 7.0
		_cyl("concrete", c + Vector3(px, 0.4, 1.8), 0.35, 0.3, 6)
		_box("glow_amber", c + Vector3(px, 4.0, 1.5), Vector3(0.4, 0.15, 0.4))
	# Beacon column and big sign.
	_cyl("steel", c + Vector3(-26.0, 0.0, -2.0), 0.5, 30.0, 6)
	_cyl("glow_cyan", c + Vector3(-26.0, 30.0, -2.0), 1.4, 2.0, 8)
	_box("dark", c + Vector3(0.0, 4.95, -2.0), Vector3(22.0, 1.8, 0.3))
	_label("CENTRAL BUS STATION", c + Vector3(0.0, 5.9, -1.8), 1.6)
	_label("Coaches to the colonies", c + Vector3(0.0, 4.9, -1.8), 0.7, 0.0, Color(1.0, 0.8, 0.4))
	_box("yellow", c + Vector3(0.0, 4.0, 3.4), Vector3(42.0, 0.2, 0.12))
	# Lamp posts along the curb.
	for x in [-24.0, -8.0, 8.0, 24.0]:
		_lamp(c + Vector3(x, 0.0, 13.0))


func _barracks() -> void:
	var c := Layout.BARRACKS
	_claim(c, 30.0)
	_box("tarmac", c + Vector3(0.0, 0.0, 6.0), Vector3(50.0, 0.1, 26.0))
	# The building itself (walls, rooms, people) is scenes/base/barracks_building.gd.
	# Flag pole, sandbag walls, training dummies and a vehicle stand.
	_cyl("steel", c + Vector3(-24.0, 0.0, 2.0), 0.15, 12.0, 6)
	_box("red", c + Vector3(-22.6, 9.5, 2.0), Vector3(2.6, 1.6, 0.05))
	for i in 8:
		_box("sand", c + Vector3(14.0 + float(i % 4) * 1.5, 0.0, 4.0 + floorf(float(i) / 4.0) * 0.6), Vector3(1.4, 0.6 + 0.4 * floorf(float(i) / 4.0), 0.7))
	for i in 3:
		var p := c + Vector3(-18.0 + float(i) * 3.0, 0.0, 14.0)
		_cyl("wood", p, 0.12, 1.6, 6)
		_cyl("sand", p + Vector3(0.0, 1.4, 0.0), 0.35, 0.8, 8)
	for x in [-20.0, 20.0]:
		_lamp(c + Vector3(x, 0.0, 14.0))


# --- Perimeter ---

func _towers_and_lights() -> void:
	var steps := 8
	for i in steps:
		var a := TAU * float(i) / float(steps) + 0.2
		if absf(angle_difference(a, GATE_ANGLE)) < 0.35:
			continue
		var p := FENCE_CENTRE + Vector3(cos(a), 0.0, sin(a)) * 172.0
		_claim(p, 8.0)
		_watchtower(p, a)
		# A sandbag nest between towers.
		var b := FENCE_CENTRE + Vector3(cos(a + TAU / 16.0), 0.0, sin(a + TAU / 16.0)) * 170.0
		_claim(b, 5.0)
		for k in 6:
			var ang := a + TAU / 16.0 + PI * 0.5
			var off := Vector3(cos(ang), 0.0, sin(ang)) * (float(k) - 2.5) * 1.1
			_box("sand", b + off, Vector3(1.2, 0.8, 0.7), -(a + TAU / 16.0))
	# Floodlight poles along the inner fence.
	for i in 24:
		var a := TAU * float(i) / 24.0
		if absf(angle_difference(a, GATE_ANGLE)) < 0.2:
			continue
		var p := FENCE_CENTRE + Vector3(cos(a), 0.0, sin(a)) * 178.0
		_lamp(p, 7.0)


func _watchtower(p: Vector3, a: float) -> void:
	for dx in [-2.0, 2.0]:
		for dz in [-2.0, 2.0]:
			_cyl("steel", p + Vector3(dx, 0.0, dz), 0.25, 11.0, 6)
			_collider(p + Vector3(dx, 0.0, dz), Vector3(0.6, 11.0, 0.6))
	_box("steel", p + Vector3(0.0, 5.0, 0.0), Vector3(4.6, 0.2, 0.2), a)
	_box("olive", p + Vector3(0.0, 11.0, 0.0), Vector3(5.6, 2.2, 5.6), a)
	_box("glass", p + Vector3(0.0, 11.8, 0.0), Vector3(5.7, 0.9, 5.7), a)
	_box("dark", p + Vector3(0.0, 13.2, 0.0), Vector3(6.4, 0.4, 6.4), a)
	_cyl("dark", p + Vector3(0.0, 13.6, 0.0), 3.4, 0.9, 8, 0.5)
	_box("glow_amber", p + Vector3(0.0, 14.5, 0.0), Vector3(0.6, 0.5, 0.6))
	_box("steel", p + Vector3(0.0, 0.0, 2.6), Vector3(0.8, 11.0, 0.15), a)  # ladder
	# Cross bracing between the legs, ladder rungs, a cabin rail and a searchlight.
	for level in [3.0, 8.0]:
		for edge in [-2.0, 2.0]:
			_box("steel", p + Vector3(0.0, level, edge), Vector3(4.2, 0.15, 0.15), a)
			_box("steel", p + Vector3(edge, level, 0.0), Vector3(0.15, 0.15, 4.2), a)
	for rung in 10:
		_box("steel", p + Vector3(0.0, 0.5 + float(rung), 2.55), Vector3(0.8, 0.07, 0.07), a)
	for edge2 in [-2.9, 2.9]:
		_box("steel", p + Vector3(0.0, 12.9, edge2), Vector3(5.8, 0.1, 0.1), a)
		_box("steel", p + Vector3(edge2, 12.9, 0.0), Vector3(0.1, 0.1, 5.8), a)
	_box("steel", p + Vector3(0.0, 11.4, -3.0), Vector3(0.7, 0.5, 0.6), a)
	_box("glow_amber", p + Vector3(0.0, 11.5, -3.35), Vector3(0.45, 0.3, 0.1), a)


func _lamp(p: Vector3, height: float = 6.0) -> void:
	_cyl("pool", p + Vector3(0.0, 0.06, 0.0), 3.6, 0.02, 14)
	_cyl("concrete", p, 0.3, 0.5, 8, 0.2)
	_cyl("steel", p + Vector3(0.0, 0.5, 0.0), 0.12, height - 0.5, 6, 0.08)
	_box("steel", p + Vector3(0.35, height - 0.15, 0.0), Vector3(0.8, 0.1, 0.1))
	_box("dark", p + Vector3(0.0, height + 0.2, 0.0), Vector3(1.1, 0.12, 1.1))
	_box("glow_amber", p + Vector3(0.0, height, 0.0), Vector3(0.9, 0.18, 0.9))


# --- Yards ---

func _solar_field() -> void:
	var c := Vector3(-15.0, 0.0, 142.0)
	if not _free(c, 25.0):
		c = Vector3(10.0, 0.0, 135.0)
	_claim(c, 34.0)
	_box("concrete", c + Vector3(0.0, 0.0, 0.0), Vector3(52.0, 0.08, 26.0))
	for row in 3:
		for col in 8:
			var p := c + Vector3(-21.0 + float(col) * 6.0, 0.0, -7.0 + float(row) * 7.0)
			_cyl("steel", p + Vector3(0.0, 0.0, 0.5), 0.1, 1.2, 6)
			_box("panel", p + Vector3(0.0, 1.2, 0.0), Vector3(5.2, 0.12, 3.0), 0.0)
	_box("white", c + Vector3(26.5, 0.0, 12.0), Vector3(3.0, 2.4, 2.4))
	_label("SOLAR ARRAY", c + Vector3(0.0, 3.2, 14.0), 1.0, PI, Color(1.0, 0.8, 0.4))


func _water_tower() -> void:
	var c := Vector3(-135.0, 0.0, 70.0)
	_claim(c, 14.0)
	for dx in [-2.5, 2.5]:
		for dz in [-2.5, 2.5]:
			_cyl("steel", c + Vector3(dx, 0.0, dz), 0.3, 14.0, 6)
			_collider(c + Vector3(dx, 0.0, dz), Vector3(0.7, 14.0, 0.7))
	_cyl("blue", c + Vector3(0.0, 14.0, 0.0), 5.0, 6.0, 12)
	_cyl("blue", c + Vector3(0.0, 20.0, 0.0), 5.0, 3.0, 12, 0.2)
	_cyl("glow_red", c + Vector3(0.0, 23.0, 0.0), 0.3, 0.6, 6)
	_box("concrete", c + Vector3(7.0, 0.0, 0.0), Vector3(3.0, 1.8, 3.0))
	# Bands, a catwalk ring, cross bracing, a down pipe and a pump house roof.
	for band in [16.0, 19.0]:
		_cyl("steel", c + Vector3(0.0, band, 0.0), 5.1, 0.2, 12)
	_cyl("steel", c + Vector3(0.0, 13.9, 0.0), 5.8, 0.15, 12)
	for level in [4.0, 9.0]:
		for edge in [-2.5, 2.5]:
			_box("steel", c + Vector3(0.0, level, edge), Vector3(5.0, 0.15, 0.15))
			_box("steel", c + Vector3(edge, level, 0.0), Vector3(0.15, 0.15, 5.0))
	_cyl("steel", c + Vector3(0.0, 0.0, 5.2), 0.22, 14.0, 6)
	_box("dark", c + Vector3(7.0, 1.8, 0.0), Vector3(3.4, 0.25, 3.4))
	_cyl("steel", c + Vector3(7.0, 2.05, 0.0), 0.3, 0.7, 8)


func _fuel_depot() -> void:
	var c := Vector3(-140.0, 0.0, -70.0)
	_claim(c, 24.0)
	_box("tarmac", c, Vector3(30.0, 0.1, 22.0))
	for i in 3:
		var p := c + Vector3(-8.0 + float(i) * 8.0, 0.0, -4.0)
		_cyl("white", p, 2.8, 5.0, 12)
		_collider(p, Vector3(5.2, 5.0, 5.2))
		_cyl("red", p + Vector3(0.0, 2.4, 0.0), 2.85, 0.5, 12)
		_cyl("steel", p + Vector3(0.0, 5.0, 0.0), 0.3, 1.4, 6)
	for i in 2:
		var p := c + Vector3(-6.0 + float(i) * 12.0, 0.0, 7.0)
		_box("red", p, Vector3(0.9, 2.2, 0.9))
		_box("dark", p + Vector3(0.0, 1.6, 0.0), Vector3(1.0, 0.7, 0.95))
		_box("yellow", p + Vector3(0.0, 2.2, 0.0), Vector3(2.6, 0.15, 3.0))
	_label("FUEL DEPOT", c + Vector3(0.0, 7.0, 8.0), 1.0, PI, Color(1.0, 0.8, 0.4))


func _medical_camp() -> void:
	var c := Vector3(-138.0, 0.0, -15.0)
	_claim(c, 18.0)
	_box("tarmac", c, Vector3(22.0, 0.08, 16.0))
	for i in 2:
		var p := c + Vector3(-5.0 + float(i) * 10.0, 0.0, 0.0)
		_box("white", p, Vector3(7.0, 3.0, 8.0))
		_collider(p, Vector3(7.0, 3.0, 8.0))
		_box("white", p + Vector3(0.0, 3.0, 0.0), Vector3(5.0, 1.5, 7.0))
		_box("red", p + Vector3(0.0, 1.2, 4.05), Vector3(1.6, 0.4, 0.05))
		_box("red", p + Vector3(0.0, 0.8, 4.05), Vector3(0.4, 1.2, 0.05))
	_label("FIELD HOSPITAL", c + Vector3(0.0, 5.6, 4.5), 0.9, PI, Color(1.0, 0.5, 0.5))
	for i in 3:
		_box("white", c + Vector3(-6.0 + float(i) * 6.0, 0.0, 9.0), Vector3(1.0, 0.7, 2.2))


func _firing_range() -> void:
	var c := Vector3(172.0, 0.0, 0.0)
	_claim(c, 40.0)
	_box("tarmac", c + Vector3(0.0, 0.0, 0.0), Vector3(14.0, 0.08, 70.0))
	_box("concrete", c + Vector3(0.0, 0.0, 33.0), Vector3(14.0, 0.5, 4.0))
	_box("steel", c + Vector3(0.0, 0.5, 33.0), Vector3(14.0, 0.15, 0.3))
	for i in 5:
		var x := -5.0 + float(i) * 2.5
		_cyl("wood", c + Vector3(x, 0.0, -30.0), 0.1, 2.0, 6)
		_cyl("red", c + Vector3(x, 1.2, -30.0), 0.7, 0.12, 12)
		_cyl("white", c + Vector3(x, 1.22, -30.0), 0.4, 0.12, 12)
	for i in 12:
		_box("sand", c + Vector3(-7.0 + float(i) * 1.3, 0.0, -34.0), Vector3(1.3, 2.4, 1.0))
	_collider(c + Vector3(0.0, 0.0, -34.0), Vector3(15.6, 2.4, 1.0))
	_label("FIRING RANGE", c + Vector3(0.0, 3.4, 33.0), 0.9, 0.0, Color(1.0, 0.8, 0.4))


func _radio_mast() -> void:
	var c := Vector3(-100.0, 0.0, -128.0)
	_claim(c, 14.0)
	_cyl("steel", c, 0.45, 40.0, 6, 0.2)
	_collider(c, Vector3(1.0, 6.0, 1.0))
	_collider(c + Vector3(4.0, 0.0, 3.0), Vector3(4.0, 2.6, 3.0))
	for h in [10.0, 20.0, 30.0]:
		_box("steel", c + Vector3(0.0, h, 0.0), Vector3(6.0 - h * 0.12, 0.12, 0.12))
		_box("steel", c + Vector3(0.0, h, 0.0), Vector3(0.12, 0.12, 6.0 - h * 0.12))
	_cyl("glow_red", c + Vector3(0.0, 40.0, 0.0), 0.5, 0.8, 6)
	_box("olive", c + Vector3(4.0, 0.0, 3.0), Vector3(4.0, 2.6, 3.0))
	# A plinth, platforms with antennas, a strobe and a hut roof.
	_cyl("concrete", c, 1.3, 0.6, 8)
	for level in [10.0, 20.0, 30.0]:
		_cyl("steel", c + Vector3(0.0, level, 0.0), 1.0, 0.12, 8)
		for edge in [-1.0, 1.0]:
			_cyl("steel", c + Vector3(edge * (2.8 - level * 0.06), level, 0.0), 0.05, 2.6, 4)
	_cyl("glow_red", c + Vector3(0.0, 20.2, 0.0), 0.2, 0.3, 6)
	_box("dark", c + Vector3(4.0, 2.6, 3.0), Vector3(4.4, 0.2, 3.4))
	_cyl("steel", c + Vector3(5.5, 2.8, 3.0), 0.25, 0.8, 8)


func _wind_turbines() -> void:
	for i in 4:
		var c := Vector3(-120.0 + float(i) * 24.0, 0.0, 128.0 + float(i % 2) * 6.0)
		if not _free(c, 6.0):
			continue
		_claim(c, 9.0)
		_cyl("white", c, 0.6, 22.0, 8, 0.35)
		_collider(c, Vector3(1.3, 6.0, 1.3))
		_box("white", c + Vector3(0.0, 22.0, 0.0), Vector3(1.4, 1.4, 3.4))
		for k in 3:
			var a := TAU * float(k) / 3.0 + float(i)
			var blade := Transform3D(Basis(Vector3(0.0, 0.0, 1.0), a), c + Vector3(0.0, 22.7, -2.0) + Vector3(-sin(a), cos(a), 0.0) * 5.0)
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.4, 10.0, 0.12)
			_add("white", mesh, blade)


func _containers() -> void:
	var cols := ["red", "blue", "yellow", "green", "white", "olive"]
	var origin := Vector3(-115.0, 0.0, 112.0)
	if not _free(origin, 14.0):
		origin = Vector3(-30.0, 0.0, 165.0)
	_claim(origin, 22.0)
	_box("tarmac", origin + Vector3(0.0, 0.0, 0.0), Vector3(30.0, 0.08, 20.0))
	for row in 2:
		for col in 4:
			var p := origin + Vector3(-11.0 + float(col) * 7.2, float(row) * 2.6, -5.0 + float(row % 2) * 0.3)
			_box(cols[(row * 3 + col) % cols.size()], p, Vector3(6.4, 2.5, 2.5))
			if row == 0:
				_collider(p, Vector3(6.4, 5.1, 2.5))
	for col in 3:
		_box(cols[(col + 2) % cols.size()], origin + Vector3(-8.0 + float(col) * 8.0, 0.0, 5.0), Vector3(6.4, 2.5, 2.5))
		_collider(origin + Vector3(-8.0 + float(col) * 8.0, 0.0, 5.0), Vector3(6.4, 2.5, 2.5))
	_box("yellow", origin + Vector3(13.0, 0.0, 6.0), Vector3(1.6, 2.4, 1.6))
	_box("steel", origin + Vector3(13.0, 2.4, 6.0), Vector3(6.0, 0.2, 0.3))


func _rest_garden() -> void:
	var c := Vector3(-80.0, 0.0, -150.0)
	if not _free(c, 12.0):
		return
	_claim(c, 18.0)
	_cyl("lawn", c, 15.0, 0.1, 20)
	_cyl("concrete", c, 4.0, 0.14, 16)
	_cyl("steel", c, 0.5, 1.0, 8)
	_cyl("glow_cyan", c + Vector3(0.0, 1.0, 0.0), 0.35, 0.8, 8)
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.4
		var p := c + Vector3(cos(a), 0.0, sin(a)) * 7.0
		_box("wood", p, Vector3(2.4, 0.5, 0.7), -a + PI * 0.5)
		_tree(c + Vector3(cos(a + 0.8), 0.0, sin(a + 0.8)) * 11.0, 1.0 + 0.1 * float(i))


# --- Scatter ---

func _tree(p: Vector3, s: float) -> void:
	_collider(p, Vector3(0.6 * s, 2.2 * s, 0.6 * s))
	_cyl("wood", p, 0.28 * s, 2.2 * s, 6)
	_cyl("leaf", p + Vector3(0.0, 1.6 * s, 0.0), 1.9 * s, 2.6 * s, 7, 0.1)
	_cyl("leaf2", p + Vector3(0.0, 3.4 * s, 0.0), 1.4 * s, 2.2 * s, 7, 0.1)


func _scatter_trees_and_rocks() -> void:
	var placed := 0
	var tries := 0
	while placed < 90 and tries < 1200:
		tries += 1
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(60.0, 170.0)
		var p := FENCE_CENTRE + Vector3(cos(a), 0.0, sin(a)) * r
		if not _free(p, 4.0):
			continue
		if placed % 5 == 4:
			var mesh := SphereMesh.new()
			mesh.radius = _rng.randf_range(0.8, 1.8)
			mesh.height = mesh.radius * 1.4
			mesh.radial_segments = 6
			mesh.rings = 3
			_add("rock", mesh, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), p + Vector3(0.0, mesh.height * 0.3, 0.0)))
		else:
			_tree(p, _rng.randf_range(0.8, 1.5))
		placed += 1
