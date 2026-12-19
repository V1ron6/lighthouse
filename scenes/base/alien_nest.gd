extends Node3D
## The alien hive at the furthest north point of the map. Raids launch from here and fly back
## to it (see raid_director.gd). A jagged crater of dark spires around a tall hive heart with a
## pulsing magenta core, a slow ring and a pillar of light you can see for kilometres.
## Once the last mission is complete the hive goes dark: no glow, no beam, no raids.
## Solid: you stop on it, and aircraft crash into it.

const POS := Vector3(0.0, 0.0, -22000.0)
## The hive is drawn this many times larger than its model: a crater almost 2 km wide and a heart
## nearly 900 m tall.
const HIVE_SCALE := 2.2
const FINAL_MISSION := "the_mothership"
const HEART := Color(1.0, 0.45, 0.75)

var _dormant := false
var _core: MeshInstance3D
var _ring: MeshInstance3D
var _beam: MeshInstance3D
var _glow_materials: Array[StandardMaterial3D] = []
var _t := 0.0


## True once the last mission has been completed: raids stop for good.
static func defeated() -> bool:
	return GameManager.is_mission_done(FINAL_MISSION)


func _ready() -> void:
	position = POS
	scale = Vector3.ONE * HIVE_SCALE
	_dormant = defeated()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6660
	var rock := StandardMaterial3D.new()
	rock.vertex_color_use_as_albedo = true
	rock.roughness = 1.0
	rock.disable_fog = false
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gems := SurfaceTool.new()
	gems.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The crater: a wide low ring of rock.
	_spire(st, rng, Vector3.ZERO, 430.0, 40.0, Color(0.16, 0.12, 0.18), 12)
	# Spires round the rim.
	for i in 9:
		var a := TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / 9.0
		var r := rng.randf_range(150.0, 260.0)
		var centre := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var height := rng.randf_range(90.0, 260.0)
		_spire(st, rng, centre, rng.randf_range(22.0, 46.0), height, Color(0.22, 0.12, 0.26), 6)
		for k in 3:
			var gy := height * (0.25 + 0.22 * float(k))
			var gr := (1.0 - gy / height) * 22.0
			_gem(gems, centre + Vector3(cos(a + 0.3) * gr, gy, sin(a + 0.3) * gr))
	# The hive heart.
	_spire(st, rng, Vector3.ZERO, 85.0, 400.0, Color(0.26, 0.12, 0.3), 8)
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	body.material_override = rock
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	body.create_trimesh_collision()
	for child in body.get_children():
		var solid := child as StaticBody3D
		if solid != null:
			solid.collision_layer = 1 | 128

	var gem_material := _glow(Color(1.0, 0.3, 0.8), 2.0)
	gem_material.vertex_color_use_as_albedo = true
	var gem_mesh := MeshInstance3D.new()
	gem_mesh.mesh = gems.commit()
	gem_mesh.material_override = gem_material
	gem_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gem_mesh)

	# Pulsing core and a slow ring around the heart.
	_core = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 42.0
	sphere.height = 84.0
	sphere.radial_segments = 14
	sphere.rings = 7
	sphere.material = _glow(HEART, 3.0)
	_core.mesh = sphere
	_core.position = Vector3(0.0, 330.0, 0.0)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 95.0
	torus.outer_radius = 110.0
	torus.rings = 20
	torus.ring_segments = 6
	torus.material = _glow(Color(0.85, 0.3, 0.95), 2.0)
	_ring.mesh = torus
	_ring.position = Vector3(0.0, 330.0, 0.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	# A pillar of light, so the hive can be seen from anywhere in the north.
	_beam = MeshInstance3D.new()
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 7.0
	beam_mesh.bottom_radius = 12.0
	beam_mesh.height = 1800.0
	beam_mesh.radial_segments = 8
	var beam_material := StandardMaterial3D.new()
	beam_material.albedo_color = Color(1.0, 0.3, 0.7, 0.35)
	beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_material.disable_fog = true
	beam_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mesh.material = beam_material
	_beam.mesh = beam_mesh
	_beam.position = Vector3(0.0, 330.0 + 900.0, 0.0)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_apply_dormant()


func _process(delta: float) -> void:
	_t += delta
	if not _dormant and defeated():
		_dormant = true
		_apply_dormant()
	if _dormant:
		return
	var pulse := 0.5 + 0.5 * sin(_t * 1.6)
	_core.scale = Vector3.ONE * (0.92 + 0.12 * pulse)
	_ring.rotation.y = _t * 0.25
	_ring.rotation.x = 0.35 * sin(_t * 0.2)


func _apply_dormant() -> void:
	_beam.visible = not _dormant
	for m in _glow_materials:
		m.emission_enabled = not _dormant
		if _dormant:
			m.albedo_color = Color(0.1, 0.08, 0.1)
	if _dormant:
		_core.scale = Vector3.ONE * 0.7


func _glow(colour: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = energy
	m.disable_fog = true
	_glow_materials.append(m)
	return m


## A jagged cone: three rings and a crown.
func _spire(st: SurfaceTool, rng: RandomNumberGenerator, centre: Vector3, radius: float, height: float, base: Color, sides: int) -> void:
	var rings := [[-0.05, 1.0], [0.4, 0.62], [0.78, 0.3]]
	var layers: Array = []
	for ring in rings:
		var pts: Array[Vector3] = []
		for k in sides:
			var a := TAU * (float(k) + rng.randf_range(-0.28, 0.28)) / float(sides)
			var rad := radius * float(ring[1]) * rng.randf_range(0.8, 1.2)
			pts.append(centre + Vector3(cos(a) * rad, float(ring[0]) * height * rng.randf_range(0.92, 1.08), sin(a) * rad))
		layers.append(pts)
	var apex := centre + Vector3(rng.randf_range(-0.1, 0.1) * radius, height, rng.randf_range(-0.1, 0.1) * radius)
	for li in layers.size() - 1:
		var lower: Array[Vector3] = layers[li]
		var upper: Array[Vector3] = layers[li + 1]
		var shade := base.lightened(0.05 * float(li)) * rng.randf_range(0.85, 1.15)
		shade.a = 1.0
		for k in sides:
			var k2 := (k + 1) % sides
			_tri(st, lower[k], lower[k2], upper[k], shade, centre)
			_tri(st, lower[k2], upper[k2], upper[k], shade, centre)
	var top: Array[Vector3] = layers[layers.size() - 1]
	for k in sides:
		_tri(st, top[k], top[(k + 1) % sides], apex, base.lightened(0.12), centre)


func _gem(st: SurfaceTool, at: Vector3) -> void:
	var s := 5.0
	var top := at + Vector3(0.0, s * 1.6, 0.0)
	var bottom := at - Vector3(0.0, s * 1.6, 0.0)
	var ring: Array[Vector3] = [at + Vector3(s, 0, 0), at + Vector3(0, 0, s), at + Vector3(-s, 0, 0), at + Vector3(0, 0, -s)]
	for k in 4:
		_tri(st, ring[k], ring[(k + 1) % 4], top, Color(1.0, 0.5, 0.9), at)
		_tri(st, ring[(k + 1) % 4], ring[k], bottom, Color(0.9, 0.2, 0.7), at)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, outward_from: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 0.0001:
		return
	n = n.normalized()
	var v2 := b
	var v3 := c
	if n.dot((a + b + c) / 3.0 - outward_from) < 0.0:
		v2 = c
		v3 = b
		n = -n
	for v in [a, v2, v3]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)
