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

## The swarm: crawlers walk the real rock surface (each follows a line across one triangle of the
## hive mesh, so they sit on it exactly), and fliers circle the heart. Drawn as two multimeshes and
## moved in script at 20 Hz, only while the camera is within SWARM_RANGE.
const CRAWLERS := 420
const FLIERS := 70
const SWARM_RANGE := 7000.0
const SWARM_STEP := 0.05

var _crawl_view: MultiMeshInstance3D
var _flier_view: MultiMeshInstance3D
var _c_a := PackedVector3Array()
var _c_b := PackedVector3Array()
var _c_n := PackedVector3Array()
var _c_phase := PackedFloat32Array()
var _c_speed := PackedFloat32Array()
var _c_size := PackedFloat32Array()
var _f_orbit := PackedVector3Array()  # radius, height, phase
var _f_speed := PackedFloat32Array()
var _swarm_clock := 0.0

## Hive guards: real hostile aliens (the same scouts, soldiers, heavies and flyers as the missions,
## set to hunt the player) that rise from the hive whenever someone on foot comes within
## GUARD_RANGE. More of them the closer you get; they are removed when you leave.
const ScoutScript := preload("res://scenes/enemies/scout.gd")
const SoldierScript := preload("res://scenes/enemies/soldier.gd")
const HeavyScript := preload("res://scenes/enemies/heavy.gd")
const FlyerScript := preload("res://scenes/enemies/flyer.gd")
const GUARD_RANGE := 1500.0
const GUARD_MAX := 14
const GUARD_TICK := 1.2

var _guards: Array = []
var _guard_timer := 2.0
var _swarm_acc := 0.0
var _pulse_ring: MeshInstance3D
var _pulse_age := 99.0
var _pulse_power := 0.0
var _heartbeat := 60.0
const PULSE_TIME := 4.0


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
	_build_swarm(body.mesh)
	_build_pulse()
	EventBus.hive_pulse.connect(_on_pulse)
	_apply_dormant()


func _process(delta: float) -> void:
	_t += delta
	if not _dormant and defeated():
		_dormant = true
		_apply_dormant()
	if _dormant:
		return
	_swarm_clock += delta
	_swarm_acc += delta
	if _swarm_acc >= SWARM_STEP:
		_swarm_acc = 0.0
		var cam := get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_to(global_position) < SWARM_RANGE:
			_update_swarm()
	_guard_step(delta)
	_heartbeat -= delta
	if _heartbeat <= 0.0:
		_heartbeat = randf_range(90.0, 150.0)
		EventBus.hive_pulse.emit(0)
	_pulse_step(delta)
	var pulse := 0.5 + 0.5 * sin(_t * 1.6)
	_core.scale = Vector3.ONE * (0.92 + 0.12 * pulse + 0.35 * _pulse_power * maxf(0.0, 1.0 - _pulse_age / 1.2))
	_ring.rotation.y = _t * 0.25
	_ring.rotation.x = 0.35 * sin(_t * 0.2)


func _apply_dormant() -> void:
	_beam.visible = not _dormant
	if _dormant:
		_clear_guards(0.0, Vector3.ZERO)
	if _crawl_view != null:
		_crawl_view.visible = not _dormant
		_flier_view.visible = not _dormant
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


# --- The swarm ---

func _build_swarm(rock_mesh: Mesh) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var arrays := rock_mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tri_count := floori(verts.size() / 3.0)
	# Pick triangles by area, favouring ones that face up (the floor and the slopes).
	var cumulative := PackedFloat32Array()
	var total := 0.0
	for t in tri_count:
		var area := 0.5 * (verts[t * 3 + 1] - verts[t * 3]).cross(verts[t * 3 + 2] - verts[t * 3]).length()
		var facing := 3.0 if normals[t * 3].y > 0.2 else 1.0
		total += area * facing
		cumulative.append(total)
	for i in CRAWLERS:
		var pick := rng.randf() * total
		var lo := 0
		var hi := tri_count - 1
		while lo < hi:
			var mid := floori((lo + hi) / 2.0)
			if cumulative[mid] < pick:
				lo = mid + 1
			else:
				hi = mid
		var p0 := verts[lo * 3]
		var p1 := verts[lo * 3 + 1]
		var p2 := verts[lo * 3 + 2]
		var a := _bary(rng, p0, p1, p2)
		var b := _bary(rng, p0, p1, p2)
		for _attempt in 6:
			if a.distance_to(b) >= 14.0:
				break
			b = _bary(rng, p0, p1, p2)
		_c_a.append(a)
		_c_b.append(b)
		_c_n.append(normals[lo * 3])
		_c_phase.append(rng.randf() * 2.0)
		_c_speed.append(rng.randf_range(2.5, 7.0))
		_c_size.append(rng.randf_range(0.7, 1.5))
	_crawl_view = _swarm_view(_crawler_mesh(), CRAWLERS, rng, [Color(0.55, 0.2, 0.3), Color(0.4, 0.16, 0.42), Color(0.3, 0.3, 0.2), Color(0.6, 0.3, 0.15)])
	add_child(_crawl_view)
	for i in FLIERS:
		_f_orbit.append(Vector3(rng.randf_range(130.0, 340.0), rng.randf_range(60.0, 420.0), rng.randf() * TAU))
		_f_speed.append(rng.randf_range(18.0, 40.0) * (1.0 if rng.randf() < 0.5 else -1.0))
	_flier_view = _swarm_view(_flier_mesh(), FLIERS, rng, [Color(0.5, 0.2, 0.55), Color(0.65, 0.2, 0.35), Color(0.3, 0.25, 0.5)])
	add_child(_flier_view)
	_update_swarm()


func _bary(rng: RandomNumberGenerator, p0: Vector3, p1: Vector3, p2: Vector3) -> Vector3:
	var r1 := sqrt(rng.randf())
	var r2 := rng.randf()
	return p0 * (1.0 - r1) + p1 * (r1 * (1.0 - r2)) + p2 * (r1 * r2)


func _swarm_view(mesh: Mesh, count: int, rng: RandomNumberGenerator, palette: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var col: Color = palette[rng.randi() % palette.size()]
		mm.set_instance_color(i, col.lightened(rng.randf_range(-0.1, 0.15)))
	var view := MultiMeshInstance3D.new()
	view.multimesh = mm
	view.custom_aabb = AABB(Vector3(-480.0, -10.0, -480.0), Vector3(960.0, 460.0, 960.0))
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view


func _update_swarm() -> void:
	var mm := _crawl_view.multimesh
	for i in _c_a.size():
		var a := _c_a[i]
		var b := _c_b[i]
		var length := maxf(a.distance_to(b), 0.001)
		var p := fposmod(_c_phase[i] + _swarm_clock * _c_speed[i] / length, 2.0)
		var forward := p < 1.0
		var along := p if forward else 2.0 - p
		var dir := (b - a) / length
		if not forward:
			dir = -dir
		var n := _c_n[i]
		var z := -dir
		var x := n.cross(z).normalized()
		var size := _c_size[i]
		var bob := absf(sin(_swarm_clock * _c_speed[i] * 2.5 + float(i))) * 0.12
		var bas := Basis(x * size, n * size, z * size)
		mm.set_instance_transform(i, Transform3D(bas, a.lerp(b, along) + n * (0.1 + bob)))
	var fm := _flier_view.multimesh
	for i in _f_orbit.size():
		var o := _f_orbit[i]
		var ang := o.z + _swarm_clock * _f_speed[i] / o.x
		var pos := Vector3(cos(ang) * o.x, o.y + sin(ang * 3.0) * 14.0, sin(ang) * o.x)
		var tangent := Vector3(-sin(ang), 0.0, cos(ang)) * signf(_f_speed[i])
		var fz := -tangent
		var fx := Vector3.UP.cross(fz).normalized()
		var flap := Basis(fz, sin(_swarm_clock * 6.0 + float(i) * 1.7) * 0.35)
		fm.set_instance_transform(i, Transform3D(flap * Basis(fx, Vector3.UP, fz), pos))


func _cube(st: SurfaceTool, c: Vector3, h: Vector3, col: Color) -> void:
	for axis in 3:
		for sgn in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var o := c + n * h[axis]
			var q: Array[Vector3] = [o - u - v, o + u - v, o + u + v, o - u + v]
			var order := [0, 1, 2, 0, 2, 3]
			if (q[1] - q[0]).cross(q[2] - q[0]).dot(n) < 0.0:
				order = [0, 2, 1, 0, 3, 2]
			for k in order:
				st.set_color(col)
				st.set_normal(n)
				st.add_vertex(q[int(k)])


func _body_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	return m


## A six-legged crawler: segmented body, head with mandibles, glowing eyes. About 7 m long here.
func _crawler_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := Color(1, 1, 1)
	var dim := Color(0.55, 0.55, 0.55)
	_cube(st, Vector3(0.0, 0.7, 0.0), Vector3(0.7, 0.45, 1.3), white)
	_cube(st, Vector3(0.0, 0.9, 1.6), Vector3(0.55, 0.5, 0.8), dim.lightened(0.2))
	_cube(st, Vector3(0.0, 0.8, -1.6), Vector3(0.45, 0.35, 0.5), white)
	for sx in [-1.0, 1.0]:
		_cube(st, Vector3(float(sx) * 0.3, 0.55, -2.15), Vector3(0.08, 0.08, 0.45), dim)
		for z in [-0.7, 0.2, 1.1]:
			_cube(st, Vector3(float(sx) * 1.1, 0.5, float(z)), Vector3(0.9, 0.07, 0.07), dim)
			_cube(st, Vector3(float(sx) * 2.0, 0.3, float(z)), Vector3(0.07, 0.3, 0.07), dim)
	var mesh := st.commit()
	var eyes := SurfaceTool.new()
	eyes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in [-1.0, 1.0]:
		_cube(eyes, Vector3(float(sx) * 0.25, 0.95, -2.05), Vector3(0.1, 0.1, 0.06), Color(1, 1, 1))
	eyes.commit(mesh)
	mesh.surface_set_material(0, _body_material())
	mesh.surface_set_material(1, _glow(Color(1.0, 0.75, 0.2), 3.0))
	return mesh


## A winged flier: slim body, broad flat wings, glowing eyes.
func _flier_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := Color(1, 1, 1)
	var dim := Color(0.6, 0.6, 0.6)
	_cube(st, Vector3.ZERO, Vector3(0.4, 0.3, 1.1), white)
	_cube(st, Vector3(0.0, 0.0, 1.6), Vector3(0.12, 0.1, 0.7), dim)
	_cube(st, Vector3(0.0, 0.0, -1.3), Vector3(0.3, 0.25, 0.35), white)
	for sx in [-1.0, 1.0]:
		_cube(st, Vector3(float(sx) * 2.4, 0.2, 0.0), Vector3(2.0, 0.04, 0.8), dim)
	var mesh := st.commit()
	var eyes := SurfaceTool.new()
	eyes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in [-1.0, 1.0]:
		_cube(eyes, Vector3(float(sx) * 0.15, 0.1, -1.62), Vector3(0.08, 0.08, 0.05), Color(1, 1, 1))
	eyes.commit(mesh)
	mesh.surface_set_material(0, _body_material())
	mesh.surface_set_material(1, _glow(Color(1.0, 0.4, 0.8), 3.0))
	return mesh


# --- Hive guards ---

func _guard_step(delta: float) -> void:
	_guard_timer -= delta
	if _guard_timer > 0.0:
		return
	_guard_timer = GUARD_TICK
	var live: Array = []
	for g in _guards:
		if is_instance_valid(g) and not (g as Node).is_queued_for_deletion():
			live.append(g)
	_guards = live
	var subject := get_tree().get_first_node_in_group("player") as Node3D
	if subject == null:
		_clear_guards(GUARD_RANGE + 400.0, Vector3.INF)
		return
	var here := subject.global_position
	var distance := Vector2(here.x - POS.x, here.z - POS.z).length()
	if distance > GUARD_RANGE:
		_clear_guards(300.0, here)
		return
	var wanted := 5 + floori(clampf((GUARD_RANGE - distance) / GUARD_RANGE, 0.0, 1.0) * float(GUARD_MAX - 5))
	var spawns := 0
	while _guards.size() < wanted and spawns < 2:
		spawns += 1
		_spawn_guard(here)


func _spawn_guard(here: Vector3) -> void:
	var roll := randf()
	var enemy: CharacterBody3D
	var high := 12.0
	if roll < 0.5:
		enemy = ScoutScript.new()
	elif roll < 0.8:
		enemy = SoldierScript.new()
	elif roll < 0.9:
		enemy = HeavyScript.new()
	else:
		enemy = FlyerScript.new()
		high = 28.0
	enemy.set("hunt_only", true)
	var angle := randf() * TAU
	var spot := here + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(55.0, 90.0)
	spot.y = here.y + high
	enemy.add_to_group("hive_guard")
	get_parent().add_child(enemy)
	enemy.global_position = spot
	_guards.append(enemy)


## Remove guards farther than `beyond` from `centre` (everything when centre is INF or beyond is 0).
func _clear_guards(beyond: float, centre: Vector3) -> void:
	var keep: Array = []
	for g in _guards:
		var node := g as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var far := true
		if beyond > 0.0 and centre != Vector3.INF:
			far = Vector2(node.global_position.x - centre.x, node.global_position.z - centre.z).length() > beyond
		if far:
			node.queue_free()
		else:
			keep.append(node)
	_guards = keep


# --- Hive pulse (Stage 73) ---

func _build_pulse() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 6
	_pulse_ring = MeshInstance3D.new()
	_pulse_ring.mesh = torus
	_pulse_ring.position = Vector3(0.0, 330.0, 0.0)
	_pulse_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(HEART.r, HEART.g, HEART.b, 0.0)
	_pulse_ring.material_override = mat
	_pulse_ring.visible = false
	add_child(_pulse_ring)


func _on_pulse(strength: int) -> void:
	if _dormant or _pulse_ring == null:
		return
	_pulse_power = 1.0 if strength > 0 else 0.4
	_pulse_age = 0.0
	_pulse_ring.visible = true


func _pulse_step(delta: float) -> void:
	if _pulse_age >= PULSE_TIME:
		return
	_pulse_age += delta
	var k := clampf(_pulse_age / PULSE_TIME, 0.0, 1.0)
	if k >= 1.0:
		_pulse_ring.visible = false
		_pulse_power = 0.0
		return
	var radius := 40.0 + k * (1800.0 if _pulse_power > 0.5 else 900.0)
	_pulse_ring.scale = Vector3(radius, radius * 0.25, radius)
	var mat := _pulse_ring.material_override as StandardMaterial3D
	mat.albedo_color = Color(HEART.r, HEART.g, HEART.b, (1.0 - k) * 0.8 * _pulse_power)
