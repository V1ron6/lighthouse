extends Node3D
## The far landscape, everything past the colonies' own neighbourhood: a ring of snow-capped
## mountains on the horizon, rolling hills, lakes, glowing crystal fields, floating islands and a
## ringed planet with a moon hanging in the sky. Each kind is one batched mesh (or a handful of
## instances), so it costs a few draw calls. Mountains, hills, crystals and islands are solid
## (you stop on them, aircraft crash into them); lakes and the sky bodies are not.
##
## Placement keeps clear of the colonies and of every trade road, so lorries never drive through
## a hill. The mountains, planet and moon ignore fog (they are too far for it) and are tinted by
## the time of day instead.

const TradeSim := preload("res://scripts/trade_sim.gd")
const FarColonies := preload("res://scenes/base/far_colonies.gd")
const ColonyData := preload("res://data/colony_data.gd")
const AlienNest := preload("res://scenes/base/alien_nest.gd")
const MissionSite := preload("res://scripts/mission_site.gd")
const WaterKit := preload("res://scripts/water_kit.gd")
const ReliefKit := preload("res://scripts/relief_kit.gd")

const MOUNTAIN_RING := 27000.0
const SKY_DISTANCE := 3000.0

var _rng := RandomNumberGenerator.new()
var _colony_pos: Array[Vector3] = []
var _segments: Array = []
var _haze_materials: Array[StandardMaterial3D] = []
var _glow_material: StandardMaterial3D
var _planet: Node3D
var _islands: Array[Node3D] = []
var _island_base: Array[float] = []
var _t := 0.0
var _tint_timer := 0.0


func _ready() -> void:
	_rng.seed = 90210
	for i in ColonyData.ids().size():
		_colony_pos.append(FarColonies.position_of(i))
	_colony_pos.append(AlienNest.POS)
	# Mission sites stay clear of hills, lakes and crystals (they are not roads, so after the segments).
	_collect_segments()
	for site in MissionSite.all_positions():
		_colony_pos.append(site)
	var detail := clampf(Quality.detail(), 0.4, 1.0)
	_mountains(int(90.0 * detail))
	_hills(int(110.0 * detail))
	WaterKit.clear()
	_lakes(12)
	_rivers(7)
	_crystals(int(34.0 * detail))
	_floating_islands(6)
	_sky_bodies()
	_retint()


func _process(delta: float) -> void:
	_t += delta
	_tint_timer -= delta
	if _tint_timer <= 0.0:
		_tint_timer = 0.3
		_retint()
	for i in _islands.size():
		_islands[i].position.y = _island_base[i] + sin(_t * 0.25 + float(i) * 1.7) * 9.0
	if _planet != null:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			_planet.global_position = cam.global_position


# --- Placement helpers ---

func _collect_segments() -> void:
	var seen := {}
	for convoy in TradeSim.CONVOYS:
		var key := str(convoy["a"]) + ">" + str(convoy["b"])
		if seen.has(key):
			continue
		seen[key] = true
		_segments.append([TradeSim.place_pos(str(convoy["a"])), TradeSim.place_pos(str(convoy["b"]))])
	for p in _colony_pos:
		_segments.append([Vector3.ZERO, p])


func _clear(p: Vector3, colony_margin: float, road_margin: float) -> bool:
	var flat := Vector2(p.x, p.z)
	if flat.length() < 700.0:
		return false
	# Stage 122: lakes, cone hills and crystals keep off the rolling swells.
	if ReliefKit.blocked(p.x, p.z, 500.0):
		return false
	for c in _colony_pos:
		if flat.distance_to(Vector2(c.x, c.z)) < colony_margin:
			return false
	for seg in _segments:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var closest := Geometry2D.get_closest_point_to_segment(flat, Vector2(a.x, a.z), Vector2(b.x, b.z))
		if flat.distance_to(closest) < road_margin:
			return false
	return true


func _random_spot(min_r: float, max_r: float, colony_margin: float, road_margin: float) -> Vector3:
	for attempt in 40:
		var angle := _rng.randf() * TAU
		var r := _rng.randf_range(min_r, max_r)
		var p := Vector3(cos(angle) * r, 0.0, sin(angle) * r)
		if _clear(p, colony_margin, road_margin):
			return p
	return Vector3.INF


func _mesh_node(st: SurfaceTool, material: Material, visible_range: float = 0.0, solid: bool = false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if visible_range > 0.0:
		instance.visibility_range_end = visible_range
	add_child(instance)
	if solid:
		# A trimesh body from the same mesh: you stop on it, and aircraft crash into it.
		instance.create_trimesh_collision()
		for child in instance.get_children():
			var body := child as StaticBody3D
			if body != null:
				body.collision_layer = 1 | 128
	return instance


func _vertex_material(unshaded: bool, no_fog: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = no_fog
	return m


# --- Mesh primitives (flat-shaded, front faces point outward) ---

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, outward_from: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 0.0001:
		return
	n = n.normalized()
	var middle := (a + b + c) / 3.0
	var v2 := b
	var v3 := c
	if n.dot(middle - outward_from) < 0.0:
		v2 = c
		v3 = b
		n = -n
	for v in [a, v2, v3]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)


## Stage 123: a rugged peak, not a pyramid. Five rings that narrow unevenly, three broad ridges
## that run down the flanks (so the outline differs from every side), ragged vertices, and a snow
## line that wanders. `snow` turns the upper rings white.
func _massif(st: SurfaceTool, centre: Vector3, radius: float, height: float, base: Color, snow: bool, sides: int) -> void:
	var rings := [[-0.05, 1.0], [0.2, 0.8], [0.44, 0.6], [0.66, 0.42], [0.85, 0.22]]
	var ridge_phase := _rng.randf() * TAU
	var ridge_count := float(_rng.randi_range(2, 4))
	var ridge_depth := _rng.randf_range(0.18, 0.38)
	var layers: Array = []
	for r in rings:
		var pts: Array[Vector3] = []
		for k in sides:
			var a := TAU * (float(k) + _rng.randf_range(-0.3, 0.3)) / float(sides)
			var ridge := 1.0 + ridge_depth * sin(a * ridge_count + ridge_phase) * (1.0 - float(r[0]) * 0.5)
			var rad := radius * float(r[1]) * ridge * _rng.randf_range(0.78, 1.22)
			var y := float(r[0]) * height * _rng.randf_range(0.9, 1.1) * (1.0 + 0.15 * sin(a * ridge_count + ridge_phase))
			pts.append(centre + Vector3(cos(a) * rad, y, sin(a) * rad))
		layers.append(pts)
	var apex := centre + Vector3(_rng.randf_range(-0.1, 0.1) * radius, height, _rng.randf_range(-0.1, 0.1) * radius)
	var out_from := centre + Vector3(0.0, 0.0, 0.0)
	for li in layers.size() - 1:
		var lower: Array[Vector3] = layers[li]
		var upper: Array[Vector3] = layers[li + 1]
		var shade := base.darkened(0.1 * float(maxi(0, 2 - li))) * _rng.randf_range(0.9, 1.1)
		for k in sides:
			var k2 := (k + 1) % sides
			var col := shade * _rng.randf_range(0.93, 1.07)
			if snow and (li >= 2 or (li == 1 and _rng.randf() < 0.4)):
				col = Color(0.93, 0.96, 1.0).darkened(_rng.randf_range(0.0, 0.08))
			col.a = 1.0
			_tri(st, lower[k], lower[k2], upper[k], col, out_from)
			_tri(st, lower[k2], upper[k2], upper[k], col, out_from)
	var top: Array[Vector3] = layers[layers.size() - 1]
	for k in sides:
		var cap := Color(0.95, 0.97, 1.0) if snow else base.lightened(0.1)
		_tri(st, top[k], top[(k + 1) % sides], apex, cap, out_from)


# --- The pieces ---

func _mountains(count: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var angle := TAU * (float(i) + _rng.randf_range(-0.3, 0.3)) / float(count)
		var r := MOUNTAIN_RING + _rng.randf_range(-700.0, 1400.0)
		if Vector2(cos(angle) * r - AlienNest.POS.x, sin(angle) * r - AlienNest.POS.z).length() < 6500.0:
			continue  # keep the hive's skyline clear
		var radius := _rng.randf_range(1400.0, 3000.0)
		var height := _rng.randf_range(850.0, 2600.0)
		var tone := _rng.randf_range(0.85, 1.0)
		var base := Color(0.46, 0.5, 0.58) * tone
		base.a = 1.0
		_massif(st, Vector3(cos(angle) * r, 0.0, sin(angle) * r), radius, height, base, height > 900.0, _rng.randi_range(10, 14))
	var material := _vertex_material(false, true)
	_haze_materials.append(material)
	_mesh_node(st, material, 0.0, true)


func _hills(count: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette := [Color(0.34, 0.5, 0.28), Color(0.42, 0.52, 0.3), Color(0.5, 0.46, 0.3), Color(0.3, 0.44, 0.3)]
	for i in count:
		var p := _random_spot(1500.0, 23000.0, 900.0, 450.0)
		if p == Vector3.INF:
			continue
		var radius := _rng.randf_range(160.0, 420.0)
		var height := radius * _rng.randf_range(0.18, 0.42)
		var base: Color = palette[_rng.randi() % palette.size()]
		_massif(st, p, radius, height, base, false, _rng.randi_range(8, 11))
	var material := _vertex_material(false, false)
	_mesh_node(st, material, 18000.0, true)


func _water_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = FarColonies.WATER_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _lakes(count: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := WaterKit.SURFACE
	for i in count:
		var p := _random_spot(2000.0, 21000.0, 1500.0, 520.0)
		if p == Vector3.INF:
			continue
		if Vector2(p.x - AlienNest.POS.x, p.z - AlienNest.POS.z).length() < 2800.0:
			continue
		var radius := _rng.randf_range(160.0, 480.0)
		var sides := 24
		var stretch := _rng.randf_range(0.6, 1.0)
		# Bigger lakes are deeper: about 5 m to 12 m in the middle.
		WaterKit.add_lake(p.x, p.z, radius, radius * stretch, clampf(radius * 0.025, 5.0, 12.0))
		for k in sides:
			var a0 := TAU * float(k) / float(sides)
			var a1 := TAU * float(k + 1) / float(sides)
			# The water surface reaches a little past the shore; the land hides the excess.
			var p0 := p + Vector3(cos(a0) * radius * 1.05, y, sin(a0) * radius * stretch * 1.05)
			var p1 := p + Vector3(cos(a1) * radius * 1.05, y, sin(a1) * radius * stretch * 1.05)
			_tri(st, p + Vector3(0.0, y, 0.0), p1, p0, Color.WHITE, p + Vector3(0.0, -10.0, 0.0))
	_mesh_node(st, _water_material(), 20000.0)


## Is this spot fit for a river: far from colonies, their mounds, the hive and the lighthouse?
func _river_ok(p: Vector3) -> bool:
	if not _clear(p, 1200.0, 0.0):
		return false
	if Vector2(p.x - AlienNest.POS.x, p.z - AlienNest.POS.z).length() < 2800.0:
		return false
	return TradeSim.terrain_height(p.x, p.z) < 0.5


## Rivers wander from a lake (or the far plains) toward the middle of the world, widening as they
## go (about 50 to 140 m across, 3 to 8 m deep). They meander: the bend changes slowly, so the
## course is a smooth S-curve rather than a zigzag. They bend away from colonies and the hive
## (looking ahead and steering round them), and where a road crosses one the road goes over a
## bridge (see _bridges and WaterKit.bridges).
func _rivers(count: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := WaterKit.SURFACE
	var roads := _road_pieces()
	for i in count:
		var start := Vector3.INF
		var lake_count := WaterKit.lakes.size()
		if lake_count > 0 and i < lake_count:
			var lake: Dictionary = WaterKit.lakes[(i * 2) % lake_count]
			var around := _rng.randf() * TAU
			start = Vector3(float(lake["x"]) + cos(around) * float(lake["rx"]) * 0.8, 0.0, float(lake["z"]) + sin(around) * float(lake["rz"]) * 0.8)
		else:
			start = _random_spot(9000.0, 22000.0, 1500.0, 0.0)
		if start == Vector3.INF:
			continue
		var heading := atan2(-start.z, -start.x) + _rng.randf_range(-0.8, 0.8)
		var turn := 0.0
		var phase_a := _rng.randf() * TAU
		var phase_b := _rng.randf() * TAU
		var half_start := _rng.randf_range(24.0, 34.0)
		var half_end := half_start * _rng.randf_range(1.4, 2.0)
		var steps := 150
		var step_len := 110.0
		var p := start
		var segs: Array = []
		for k in steps:
			var half_base := lerpf(half_start, half_end, float(k) / float(steps))
			var half := half_base * (1.0 + 0.1 * sin(float(k) * 0.37 + phase_a))
			# Meander: the bend drifts slowly, with a faint pull toward the middle of the world.
			var pull := wrapf(atan2(-p.z, -p.x) - heading, -PI, PI)
			turn = turn * 0.9 + _rng.randf_range(-0.03, 0.03) + sin(float(k) * 0.11 + phase_a) * 0.012 + sin(float(k) * 0.047 + phase_b) * 0.01 + pull * 0.004
			turn = clampf(turn, -0.12, 0.12)
			heading += turn
			# Steer round whatever lies ahead: the smallest turn that clears the way.
			if not _river_way_ok(p, heading, half, step_len):
				var found := false
				var prefer := 1.0 if turn >= 0.0 else -1.0
				for off in [0.2, 0.4, 0.7, 1.0, 1.4, 1.9]:
					for sign_k in [prefer, -prefer]:
						if _river_way_ok(p, heading + float(off) * float(sign_k), half, step_len):
							heading += clampf(float(off) * float(sign_k), -0.24, 0.24)
							turn = clampf(float(off) * float(sign_k) * 0.3, -0.12, 0.12)
							found = true
							break
					if found:
						break
				if not found:
					break
			var q := p + Vector3(cos(heading), 0.0, sin(heading)) * step_len
			if q.length() > 24000.0:
				break
			if not _river_piece_ok(p, q, half):
				break
			var depth := clampf(half * 0.14, 3.0, 8.0)
			segs.append([Vector2(p.x, p.z), Vector2(q.x, q.z), half, depth])
			_note_crossings(roads, Vector2(p.x, p.z), Vector2(q.x, q.z), half)
			var wide := half * 1.15
			var side := Vector3(-sin(heading), 0.0, cos(heading)) * wide
			var a := Vector3(p.x, y, p.z)
			var b := Vector3(q.x, y, q.z)
			var below := a + Vector3(0.0, -10.0, 0.0)
			_tri(st, a + side, a - side, b - side, Color.WHITE, below)
			_tri(st, a + side, b - side, b + side, Color.WHITE, below)
			# Round the ends and joints with a small fan.
			for f in 8:
				var f0 := TAU * float(f) / 8.0
				var f1 := TAU * float(f + 1) / 8.0
				_tri(st, b, b + Vector3(cos(f1), 0.0, sin(f1)) * wide, b + Vector3(cos(f0), 0.0, sin(f0)) * wide, Color.WHITE, below)
			if segs.size() == 1:
				for f in 8:
					var f0 := TAU * float(f) / 8.0
					var f1 := TAU * float(f + 1) / 8.0
					_tri(st, a, a + Vector3(cos(f1), 0.0, sin(f1)) * wide, a + Vector3(cos(f0), 0.0, sin(f0)) * wide, Color.WHITE, below)
			p = q
		WaterKit.add_river(segs)
	_mesh_node(st, _water_material(), 20000.0)
	_bridges()


## Is the ground ahead (a few steps along `heading`) free of colonies, the hive and the lighthouse?
func _river_way_ok(p: Vector3, heading: float, half: float, step_len: float) -> bool:
	var dir := Vector3(cos(heading), 0.0, sin(heading))
	for reach in [1.0, 2.0, 3.0, 5.0, 8.0]:
		var at := p + dir * step_len * float(reach)
		if not _river_ok(at):
			return false
		if not _clear(at, 0.0, 0.0):
			return false
	return true


## A river piece p to q (half-width `half`) is only dug if every few metres along it is clear of
## colonies, the hive and the lighthouse. Roads are fine: they get a bridge.
func _river_piece_ok(p: Vector3, q: Vector3, half: float) -> bool:
	for k in 9:
		var at := p.lerp(q, float(k) / 8.0)
		if not _river_ok(at):
			return false
		if not _clear(at, 0.0, 0.0):
			return false
	return true


## The trade roads as flat segments, the same ones the road strips are built from.
func _road_pieces() -> Array:
	var out: Array = []
	for i in TradeSim.CONVOYS.size():
		if str(TradeSim.CONVOYS[i]["kind"]) == "plane":
			continue
		var pts: Array = TradeSim.route(i)
		for k in pts.size() - 1:
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[k + 1]
			if Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) < 1.0:
				continue
			out.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	return out


## If the river piece p to q crosses a road, put a bridge there (once per spot).
func _note_crossings(roads: Array, p: Vector2, q: Vector2, half: float) -> void:
	for road in roads:
		var ra: Vector2 = road[0]
		var rb: Vector2 = road[1]
		var hit: Variant = Geometry2D.segment_intersects_segment(p, q, ra, rb)
		if hit == null:
			continue
		var at: Vector2 = hit
		if at.length() < 700.0:
			continue
		var near := false
		for br in WaterKit.bridges:
			if at.distance_to(Vector2(br["c"])) < 160.0:
				near = true
				break
		if near:
			continue
		var road_dir := (rb - ra).normalized()
		var river_dir := (q - p).normalized()
		var across := clampf(absf(road_dir.cross(river_dir)), 0.3, 1.0)
		var span := minf((half * 1.15 + 12.0) / across, 240.0)
		WaterKit.add_bridge(at, road_dir, span, 48.0, 6.5, 3.4, 0.3)


## Builds the bridges registered in WaterKit: a deck with ramps down to the road at each end,
## guard rails, and piers in the water.
func _bridges() -> void:
	var deck_mat := StandardMaterial3D.new()
	deck_mat.vertex_color_use_as_albedo = true
	deck_mat.roughness = 0.9
	var pier_mat := StandardMaterial3D.new()
	pier_mat.albedo_color = Color(0.5, 0.53, 0.58)
	pier_mat.roughness = 0.8
	for br in WaterKit.bridges:
		var centre: Vector2 = br["c"]
		var dir: Vector2 = br["dir"]
		var span := float(br["span"])
		var ramp := float(br["ramp"])
		var w := float(br["half_w"])
		var h := float(br["h"])
		var base := float(br["base"])
		var thick := 1.0
		var holder := Node3D.new()
		holder.position = Vector3(centre.x, 0.0, centre.y)
		holder.rotation.y = atan2(-dir.y, dir.x)
		add_child(holder)
		var profile := [[-span - ramp, base], [-span, h], [span, h], [span + ramp, base]]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var asphalt := Color(0.15, 0.16, 0.19)
		var concrete := Color(0.5, 0.53, 0.58)
		for i in profile.size() - 1:
			var s0 := float(profile[i][0])
			var y0 := float(profile[i][1])
			var s1 := float(profile[i + 1][0])
			var y1 := float(profile[i + 1][1])
			var mid_s := (s0 + s1) * 0.5
			var mid_y := (y0 + y1) * 0.5
			var below := Vector3(mid_s, mid_y - 20.0, 0.0)
			var above := Vector3(mid_s, mid_y + 20.0, 0.0)
			var axis := Vector3(mid_s, mid_y, 0.0)
			# Road surface, underside, and the two sides of the slab.
			_quad_out(st, Vector3(s0, y0, -w), Vector3(s0, y0, w), Vector3(s1, y1, w), Vector3(s1, y1, -w), asphalt, below)
			_quad_out(st, Vector3(s0, y0 - thick, -w), Vector3(s0, y0 - thick, w), Vector3(s1, y1 - thick, w), Vector3(s1, y1 - thick, -w), concrete, above)
			for sg in [-1.0, 1.0]:
				var zo := float(sg) * w
				var zi := float(sg) * (w - 0.35)
				_quad_out(st, Vector3(s0, y0 - thick, zo), Vector3(s0, y0, zo), Vector3(s1, y1, zo), Vector3(s1, y1 - thick, zo), concrete, axis)
				# Guard rail: inner face, top and outer face.
				_quad_out(st, Vector3(s0, y0, zi), Vector3(s0, y0 + 1.1, zi), Vector3(s1, y1 + 1.1, zi), Vector3(s1, y1, zi), concrete, axis)
				_quad_out(st, Vector3(s0, y0 + 1.1, zi), Vector3(s0, y0 + 1.1, zo), Vector3(s1, y1 + 1.1, zo), Vector3(s1, y1 + 1.1, zi), concrete.lightened(0.15), below)
				_quad_out(st, Vector3(s0, y0, zo), Vector3(s0, y0 + 1.1, zo), Vector3(s1, y1 + 1.1, zo), Vector3(s1, y1, zo), concrete, axis)
		var inst := MeshInstance3D.new()
		inst.mesh = st.commit()
		inst.material_override = deck_mat
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_end = 12000.0
		holder.add_child(inst)
		inst.create_trimesh_collision()
		for child in inst.get_children():
			var body := child as StaticBody3D
			if body != null:
				body.collision_layer = 1 | 128
		# Piers: walls across the deck standing on the river bed.
		var pier_count := maxi(2, int(span / 45.0) + 1)
		for k in pier_count:
			var at_s := -span * 0.85 + (span * 1.7) * float(k) / float(maxi(pier_count - 1, 1))
			var pier := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(2.0, h + 9.0 - thick, w * 2.0 - 2.0)
			pier.mesh = box
			pier.material_override = pier_mat
			pier.position = Vector3(at_s, (h - thick - 9.0) * 0.5, 0.0)
			holder.add_child(pier)
			var pier_body := StaticBody3D.new()
			pier_body.collision_layer = 1 | 128
			var pier_shape := CollisionShape3D.new()
			var pier_box := BoxShape3D.new()
			pier_box.size = box.size
			pier_shape.shape = pier_box
			pier_body.add_child(pier_shape)
			pier.add_child(pier_body)


## A flat quad whose lit side faces away from `outward_from`.
static func _quad_out(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, outward_from: Vector3) -> void:
	_tri(st, a, b, c, col, outward_from)
	_tri(st, a, c, d, col, outward_from)


func _crystals(count: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var p := _random_spot(2000.0, 22000.0, 1000.0, 400.0)
		if p == Vector3.INF:
			continue
		var spikes := _rng.randi_range(4, 8)
		var hue := _rng.randf()
		for s in spikes:
			var base := p + Vector3(_rng.randf_range(-40.0, 40.0), -3.0, _rng.randf_range(-40.0, 40.0))
			var height := _rng.randf_range(18.0, 75.0)
			var radius := height * _rng.randf_range(0.1, 0.2)
			var lean := Vector3(_rng.randf_range(-0.25, 0.25), 0.0, _rng.randf_range(-0.25, 0.25)) * height
			var col := Color.from_hsv(lerpf(0.5, 0.78, hue), 0.55, 1.0)
			var tip := base + Vector3(lean.x, height, lean.z)
			var ring: Array[Vector3] = []
			for k in 5:
				var a := TAU * float(k) / 5.0
				ring.append(base + Vector3(cos(a) * radius, 0.0, sin(a) * radius))
			var mid: Array[Vector3] = []
			for k in 5:
				var a2 := TAU * float(k) / 5.0
				mid.append(base + lean * 0.5 + Vector3(cos(a2) * radius * 0.85, height * 0.62, sin(a2) * radius * 0.85))
			for k in 5:
				var k2 := (k + 1) % 5
				_tri(st, ring[k], ring[k2], mid[k], col, base)
				_tri(st, ring[k2], mid[k2], mid[k], col, base)
				_tri(st, mid[k], mid[k2], tip, col.lightened(0.25), base)
	_glow_material = _vertex_material(false, false)
	_glow_material.emission_enabled = true
	_glow_material.emission = Color(0.4, 0.85, 1.0)
	_glow_material.emission_energy_multiplier = 0.4
	_mesh_node(st, _glow_material, 19000.0, true)


func _floating_islands(count: int) -> void:
	for i in count:
		var p := _random_spot(2500.0, 20000.0, 1200.0, 600.0)
		if p == Vector3.INF:
			continue
		var radius := _rng.randf_range(90.0, 220.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sides := 9
		var top: Array[Vector3] = []
		var mid: Array[Vector3] = []
		for k in sides:
			var a := TAU * (float(k) + _rng.randf_range(-0.25, 0.25)) / float(sides)
			top.append(Vector3(cos(a) * radius, 0.0, sin(a) * radius))
			mid.append(Vector3(cos(a) * radius * 0.7, -radius * 0.5, sin(a) * radius * 0.7))
		var keel := Vector3(0.0, -radius * 1.5, 0.0)
		var grass := Color(0.36, 0.56, 0.3)
		var rock := Color(0.4, 0.38, 0.42)
		for k in sides:
			var k2 := (k + 1) % sides
			_tri(st, Vector3.ZERO, top[k2], top[k], grass, Vector3(0.0, -50.0, 0.0))
			_tri(st, top[k], top[k2], mid[k], rock, Vector3.ZERO)
			_tri(st, top[k2], mid[k2], mid[k], rock.darkened(0.08), Vector3.ZERO)
			_tri(st, mid[k], mid[k2], keel, rock.darkened(0.2), Vector3.ZERO)
		# A glowing crystal hanging from the keel.
		_tri(st, keel + Vector3(-6, 0, -6), keel + Vector3(6, 0, -6), keel + Vector3(0, -radius * 0.45, 0), Color(0.4, 0.9, 1.0), keel + Vector3(0, 30, 0))
		_tri(st, keel + Vector3(6, 0, -6), keel + Vector3(6, 0, 6), keel + Vector3(0, -radius * 0.45, 0), Color(0.4, 0.9, 1.0), keel + Vector3(0, 30, 0))
		_tri(st, keel + Vector3(6, 0, 6), keel + Vector3(-6, 0, 6), keel + Vector3(0, -radius * 0.45, 0), Color(0.4, 0.9, 1.0), keel + Vector3(0, 30, 0))
		_tri(st, keel + Vector3(-6, 0, 6), keel + Vector3(-6, 0, -6), keel + Vector3(0, -radius * 0.45, 0), Color(0.4, 0.9, 1.0), keel + Vector3(0, 30, 0))
		var instance := _mesh_node(st, _vertex_material(false, false), 19000.0, true)
		var height := _rng.randf_range(260.0, 520.0)
		instance.position = Vector3(p.x, height, p.z)
		instance.rotation.y = _rng.randf() * TAU
		_islands.append(instance)
		_island_base.append(height)


## A ringed planet and a small moon in the sky. They are drawn first (no depth test), at a
## distance the cameras can always reach, and follow the camera so they never get closer.
func _sky_bodies() -> void:
	_planet = Node3D.new()
	add_child(_planet)
	var dir := Vector3(0.55, 0.42, -0.72).normalized()
	var planet := _sky_sphere(380.0, Color(0.78, 0.66, 0.9))
	planet.position = dir * SKY_DISTANCE
	_planet.add_child(planet)
	# Ring: a flat annulus, tilted.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := 520.0
	var outer := 780.0
	var segs := 36
	for k in segs:
		var a0 := TAU * float(k) / float(segs)
		var a1 := TAU * float(k + 1) / float(segs)
		var i0 := Vector3(cos(a0) * inner, 0.0, sin(a0) * inner)
		var i1 := Vector3(cos(a1) * inner, 0.0, sin(a1) * inner)
		var o0 := Vector3(cos(a0) * outer, 0.0, sin(a0) * outer)
		var o1 := Vector3(cos(a1) * outer, 0.0, sin(a1) * outer)
		var col := Color(0.86, 0.8, 0.95) if k % 2 == 0 else Color(0.7, 0.62, 0.82)
		for tri in [[i0, o0, i1], [i1, o0, o1]]:
			for v in tri:
				st.set_color(col)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var ring := MeshInstance3D.new()
	ring.mesh = st.commit()
	var ring_material := _vertex_material(true, true)
	ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_material.no_depth_test = true
	ring_material.render_priority = -99
	_haze_materials.append(ring_material)
	ring.material_override = ring_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = dir * SKY_DISTANCE
	ring.rotation = Vector3(0.45, 0.3, 0.2)
	_planet.add_child(ring)
	var moon := _sky_sphere(70.0, Color(0.85, 0.87, 0.92))
	moon.position = Vector3(-0.5, 0.5, -0.6).normalized() * SKY_DISTANCE
	_planet.add_child(moon)


func _sky_sphere(radius: float, colour: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	material.no_depth_test = true
	material.render_priority = -100
	_sky_colours[material] = colour
	_sky_materials.append(material)
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


var _sky_materials: Array[StandardMaterial3D] = []
var _sky_colours := {}


## Day and night tint for the fog-free pieces, and the crystals' glow.
func _retint() -> void:
	var night := 0.0
	var world := get_tree().get_first_node_in_group("world_env")
	if world != null and world.has_method("night_amount"):
		night = float(world.call("night_amount"))
	var haze := Color(1.0, 1.0, 1.0).lerp(Color(0.12, 0.14, 0.3), night)
	for m in _haze_materials:
		m.albedo_color = haze
	for m in _sky_materials:
		var base: Color = _sky_colours.get(m, Color(1, 1, 1))
		m.albedo_color = base.lerp(base * Color(0.55, 0.6, 0.9), night * 0.6)
	if _glow_material != null:
		_glow_material.emission_energy_multiplier = lerpf(0.4, 2.6, night)
