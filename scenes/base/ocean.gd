extends Node3D
## Stage 118: the ocean round the island. A water sheet from the shoreline (scripts/coast_ring.gd)
## out to 46 km, a sand beach and a foam line along the whole coast, rocks along the shore and
## round the three shore colonies, and fishing boats anchored off them. Like the south sea
## (coast.gd) the sheet is visual, 0.3 m above the plains, and not solid.

const CoastRing := preload("res://scripts/coast_ring.gd")
const FarColonies := preload("res://scenes/base/far_colonies.gd")
const ColonyData := preload("res://data/colony_data.gd")
const PropBatch := preload("res://scripts/prop_batch.gd")
const DetailKit := preload("res://scripts/detail_kit.gd")

const SEA_Y := 0.3
const STEP := 1.0  ## degrees per segment


static func at(angle_deg: float, radius: float, y: float = 0.0) -> Vector3:
	var a := deg_to_rad(angle_deg)
	return Vector3(cos(a) * radius, y, sin(a) * radius)


func _ready() -> void:
	_sheet()
	_beach()
	_rocks()
	_boats()


func _sheet() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(360.0 / STEP)
	for i in n:
		var a0 := STEP * float(i)
		var a1 := a0 + STEP
		var p00 := at(a0, CoastRing.shore_radius(a0), SEA_Y)
		var p01 := at(a1, CoastRing.shore_radius(a1), SEA_Y)
		var p10 := at(a0, CoastRing.OUTER, SEA_Y)
		var p11 := at(a1, CoastRing.OUTER, SEA_Y)
		for v in [p00, p10, p11, p00, p11, p01]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var shader := Shader.new()
	shader.code = FarColonies.WATER_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 40000.0
	add_child(mi)


func _beach() -> void:
	var sand := SurfaceTool.new()
	sand.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foam := SurfaceTool.new()
	foam.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(360.0 / STEP)
	for i in n:
		var a0 := STEP * float(i)
		var a1 := a0 + STEP
		# The south bay opens into the ocean here: no beach across its mouth.
		if absf(a0 + STEP * 0.5 - CoastRing.BAY_C) < CoastRing.bay_mouth_deg():
			continue
		_strip(sand, a0, a1, -160.0, 6.0, 0.06)
		_strip(sand, a0, a1, -20.0, 6.0, 0.09)
		_strip(foam, a0, a1, 1.0, 7.0, SEA_Y + 0.03)
	_flat(sand, Color(0.74, 0.66, 0.46), false)
	_flat(foam, Color(0.92, 0.98, 1.0), true)


## A band of the beach between two distances from the shoreline, following its wiggles.
func _strip(st: SurfaceTool, a0: float, a1: float, d_in: float, d_out: float, y: float) -> void:
	var s0 := CoastRing.shore_radius(a0)
	var s1 := CoastRing.shore_radius(a1)
	var p00 := at(a0, s0 + d_in, y)
	var p01 := at(a1, s1 + d_in, y)
	var p10 := at(a0, s0 + d_out, y)
	var p11 := at(a1, s1 + d_out, y)
	for v in [p00, p10, p11, p00, p11, p01]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)


func _flat(st: SurfaceTool, color: Color, glowing: bool) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glowing:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.5
		m.albedo_color.a = 0.7
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 30000.0
	add_child(mi)


func _rocks() -> void:
	var b := PropBatch.new()
	b.colour("rock", Color(0.38, 0.38, 0.42))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1818
	for i in 260:
		var a := rng.randf_range(0.0, 360.0)
		var r := CoastRing.shore_radius(a) + rng.randf_range(-30.0, 90.0)
		var size := rng.randf_range(2.0, 9.0)
		b.sphere("rock", at(a, r, size * 0.15), size, Vector3(1.0, rng.randf_range(0.4, 0.8), rng.randf_range(0.7, 1.2)), 6)
	# Bigger stacks standing in the water off each shore colony.
	for id in CoastRing.COASTAL.keys():
		var idx := ColonyData.ids().find(str(id))
		var centre := FarColonies.position_of(idx)
		var bearing := rad_to_deg(atan2(centre.z, centre.x))
		for k in 14:
			var a2 := bearing + rng.randf_range(-6.0, 6.0)
			var r2 := CoastRing.shore_radius(a2) + rng.randf_range(60.0, 700.0)
			var size2 := rng.randf_range(6.0, 22.0)
			b.sphere("rock", at(a2, r2, size2 * 0.1), size2, Vector3(1.0, rng.randf_range(0.5, 1.1), rng.randf_range(0.7, 1.2)), 6)
	b.flush(self, 20000.0)


## Small fishing boats anchored off the shore colonies: a lofted hull, a cabin, a mast and a lamp.
func _boats() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2929
	var hull_mat := DetailKit.mat(Color(0.75, 0.3, 0.2), 0.0, 0.2, 0.7)
	var white := DetailKit.mat(Color(0.9, 0.9, 0.88), 0.0, 0.1, 0.7)
	var dark := DetailKit.mat(Color(0.12, 0.13, 0.16), 0.0, 0.3, 0.6)
	var lamp := DetailKit.mat(Color(1.0, 0.85, 0.5), 2.0)
	for id in CoastRing.COASTAL.keys():
		var idx := ColonyData.ids().find(str(id))
		var centre := FarColonies.position_of(idx)
		var bearing := rad_to_deg(atan2(centre.z, centre.x))
		for k in 9:
			var a := bearing + rng.randf_range(-3.5, 3.5)
			var r := CoastRing.shore_radius(a) + rng.randf_range(80.0, 420.0)
			var boat := Node3D.new()
			boat.position = at(a, r, SEA_Y + 0.15)
			boat.rotation.y = rng.randf_range(0.0, TAU)
			boat.scale = Vector3.ONE * rng.randf_range(2.2, 3.4)
			add_child(boat)
			var b := DetailKit.Batch.new()
			b.loft(hull_mat, [Vector4(-2.4, 0.04, 0.1, 0.3), Vector4(-1.4, 0.5, 0.3, 0.3), Vector4(0.2, 0.72, 0.38, 0.3), Vector4(1.8, 0.62, 0.34, 0.3), Vector4(2.3, 0.45, 0.2, 0.34)], 8)
			b.box(white, Vector3(0.0, 0.78, 0.9), Vector3(0.9, 0.5, 1.0))
			b.box(dark, Vector3(0.0, 0.82, 0.38), Vector3(0.7, 0.22, 0.03))
			b.cyl(dark, Vector3(0.0, 1.6, -0.5), 0.04, 1.8, 6)
			b.box(lamp, Vector3(0.0, 2.5, -0.5), Vector3(0.12, 0.12, 0.12))
			b.flush(boat)
