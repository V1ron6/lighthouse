extends RefCounted
## The fourteen colonies, far away from the lighthouse in every direction (4.9 to 16.3 km). Each is a small low-poly
## town on a raised platform with a tall tower, and (while standing) a pillar of light you can see for kilometres. Fallen colonies are dark
## ruins with a dim red beacon. Fly to one and press E to dock and trade.
##
## build(parent, fallen_ids) returns [{id, name, pos, fallen}] for the base scene.

const ColonyData := preload("res://data/colony_data.gd")
const CoastRing := preload("res://scripts/coast_ring.gd")

## Distance from the lighthouse in metres, in the order of ColonyData.COLONIES.
const DISTANCES := [4940.0, 8360.0, 11780.0, 6840.0, 10260.0, 14060.0, 6080.0, 9500.0, 12920.0, 16340.0, 8200.0, 13400.0, 10800.0, 15600.0]
## Bearing of each colony in degrees (scattered, not evenly spaced). 270 is due north, where the hive is.
const ANGLES := [20.0, 150.0, 60.0, 210.0, 330.0, 112.0, 265.0, 180.0, 300.0, 235.0, 355.0, 135.0, 190.0, 48.0]
const CYAN := Color(0.3, 0.88, 1.0)
const RUIN_RED := Color(1.0, 0.25, 0.15)
## Platform: the same size as the walkable town (scenes/colonies/colony_town.gd).
const PLATFORM_R := 130.0 * ColonyData.EXT_SCALE
const PLATFORM_H := 3.0
## Where the ramp up to the platform meets the road level.
const RAMP_END := 170.0
## Closer than NEAR_BUILD the real town shell is built; beyond NEAR_FREE it is removed again.
const NEAR_BUILD := 2000.0
const NEAR_FREE := 2700.0
const GROUNDS := {"desert": Color(0.76, 0.63, 0.4), "shore": Color(0.5, 0.38, 0.27), "mountain": Color(0.8, 0.84, 0.9), "rocky": Color(0.42, 0.38, 0.34)}


static func build(parent: Node3D, fallen_ids: Array) -> Array:
	var result: Array = []
	var ids := ColonyData.ids()
	for i in ids.size():
		var id: String = ids[i]
		var pos := position_of(i)
		var fallen := id in fallen_ids
		var far_group := _town(parent, pos, i, fallen, id)
		result.append({"id": id, "name": ColonyData.colony_name(id), "pos": pos, "fallen": fallen, "parent": parent, "far": far_group, "near": null})
	return result


## Where colony number `i` (in ColonyData order) stands.
static func position_of(i: int) -> Vector3:
	var angle_deg := float(ANGLES[i % ANGLES.size()])
	var angle := deg_to_rad(angle_deg)
	var dist := float(DISTANCES[i % DISTANCES.size()])
	# Stage 118: the shore colonies stand on the coast instead of the middle of the plains.
	var colony_id: String = str(ColonyData.COLONIES[i % ColonyData.COLONIES.size()]["id"])
	if CoastRing.COASTAL.has(colony_id):
		dist = CoastRing.shore_radius(angle_deg) - float(CoastRing.COASTAL[colony_id])
	return Vector3(cos(angle), 0.0, sin(angle)) * dist


## Builds the real walkable town's outer shell when the eye is close, and frees it when far, so
## a colony you approach looks exactly like the one you can land in.
static func update_lod(colonies: Array, eye: Vector3) -> void:
	for entry in colonies:
		if bool(entry["fallen"]):
			continue
		var p: Vector3 = entry["pos"]
		var d := Vector2(p.x - eye.x, p.z - eye.z).length()
		var near = entry["near"]
		if near == null and d < NEAR_BUILD:
			var town = (load("res://scenes/colonies/colony_town.gd") as GDScript).new()
			town.exterior = true
			town.exterior_id = str(entry["id"])
			town.position = p + Vector3(0.0, ColonyData.platform_top(str(entry["id"])), 0.0)
			(entry["parent"] as Node3D).add_child(town)
			entry["near"] = town
			(entry["far"] as Node3D).visible = false
		elif near != null and d > NEAR_FREE:
			if is_instance_valid(near):
				near.queue_free()
			entry["near"] = null
			(entry["far"] as Node3D).visible = true


## Height of a colony's platform top above the plains.
static func platform_top(colony_id: String) -> float:
	return ColonyData.platform_top(colony_id)


const MOUND_BASE := {"desert": Color(0.76, 0.63, 0.4), "shore": Color(0.56, 0.5, 0.34), "mountain": Color(0.4, 0.42, 0.46), "rocky": Color(0.42, 0.38, 0.34)}


static func _vert(st: SurfaceTool, v: Array) -> void:
	st.set_color(v[2])
	st.set_normal(v[1])
	st.add_vertex(v[0])


## The land the colony stands on: a smooth mound (mountain, mesa, dune or island) that the roads
## climb. Built from the same height function the roads and vehicles use (ColonyData.mound_profile).
static func _mound(root: Node3D, colony_id: String, elev: float, biome: String, fallen: bool) -> void:
	var rings := 28
	var segs := 48
	var radius := ColonyData.mound_radius(colony_id)
	var top := ColonyData.platform_top(colony_id)
	var base: Color = MOUND_BASE.get(biome, Color(0.4, 0.4, 0.4))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var grid: Array = []
	for i in rings + 1:
		var t := float(i) / float(rings)
		var r := ColonyData.PLATFORM_R + (radius - ColonyData.PLATFORM_R) * t
		var row: Array = []
		for j in segs:
			var ang := TAU * float(j) / float(segs)
			var dx := cos(ang) * r
			var dz := sin(ang) * r
			var h := ColonyData.mound_profile(colony_id, dx, dz)
			var hx := ColonyData.mound_profile(colony_id, dx + 2.0, dz) - ColonyData.mound_profile(colony_id, dx - 2.0, dz)
			var hz := ColonyData.mound_profile(colony_id, dx, dz + 2.0) - ColonyData.mound_profile(colony_id, dx, dz - 2.0)
			var n := Vector3(-hx / 4.0, 1.0, -hz / 4.0).normalized()
			var f := clampf(h / top, 0.0, 1.0)
			var col := base.darkened(0.3 * (1.0 - f)).lightened(0.05 * sin(ang * 9.0 + r * 0.02))
			if biome == "mountain":
				col = col.lerp(Color(0.2, 0.36, 0.2), 0.5 * (1.0 - smoothstep(0.0, 0.3, f)))
				col = col.lerp(Color(0.95, 0.96, 0.98), smoothstep(0.55, 0.75, f))
			if fallen:
				col = col.darkened(0.5)
			row.append([Vector3(dx, h - elev, dz), n, col])
		grid.append(row)
	for i in rings:
		for j in segs:
			var j2 := (j + 1) % segs
			var a: Array = grid[i][j]
			var b: Array = grid[i][j2]
			var c: Array = grid[i + 1][j2]
			var d: Array = grid[i + 1][j]
			_vert(st, a)
			_vert(st, b)
			_vert(st, c)
			_vert(st, a)
			_vert(st, c)
			_vert(st, d)
	var inst := MeshInstance3D.new()
	inst.mesh = st.commit()
	root.add_child(inst)


## A lake round a shore colony; its causeway roads stand above it.
## Moving water: drifting ripples that tilt the surface normal, a deeper colour in the troughs,
## faint foam on the crests and a clearer edge at grazing angles.
## Stage 123: no more repeating sine lattice. Three rotated, scrolling layers of value noise give
## wandering swells; the normal comes from the slope of that height field, fades to flat with
## distance (so far water does not shimmer), crests pick up foam, and the surface reflects the sky
## at grazing angles.
const WATER_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled;
uniform vec4 deep : source_color = vec4(0.03, 0.2, 0.36, 0.92);
uniform vec4 shallow : source_color = vec4(0.14, 0.5, 0.6, 0.86);
varying vec3 wpos;
float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float waves(vec2 p, float t) {
	mat2 r = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float h = vnoise(p * 0.07 + vec2(t * 0.05, t * 0.03)) * 0.55;
	h += vnoise(r * p * 0.19 + vec2(-t * 0.09, t * 0.06)) * 0.3;
	h += vnoise(r * r * p * 0.53 + vec2(t * 0.17, -t * 0.12)) * 0.15;
	return h;
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wpos.xz;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float detail = 1.0 / (1.0 + dist * 0.0035);
	float e = 0.6;
	float h = waves(p, TIME);
	float hx = waves(p + vec2(e, 0.0), TIME);
	float hz = waves(p + vec2(0.0, e), TIME);
	vec3 n = normalize(vec3(-(hx - h) / e * 0.45 * detail, 1.0, -(hz - h) / e * 0.45 * detail));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec4 col = mix(deep, shallow, smoothstep(0.3, 0.75, h) * 0.75 + 0.1);
	float foam = smoothstep(0.66, 0.84, h + 0.12 * vnoise(p * 1.7 - TIME * 0.4)) * detail;
	ALBEDO = mix(col.rgb, vec3(0.92, 0.97, 1.0), foam * 0.55);
	ALPHA = mix(col.a, 0.75, fres);
	EMISSION = vec3(0.8, 0.9, 1.0) * smoothstep(0.75, 0.95, h) * 0.05 * detail;
	ROUGHNESS = mix(0.06, 0.6, foam);
	METALLIC = 0.15;
	SPECULAR = 0.6;
}
"""


static func _water(root: Node3D, elev: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 620.0
	mesh.bottom_radius = 620.0
	mesh.height = 0.1
	mesh.radial_segments = 40
	mesh.rings = 1
	var shader := Shader.new()
	shader.code = WATER_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mesh.material = mat
	var disc := MeshInstance3D.new()
	disc.mesh = mesh
	disc.position = Vector3(0.0, 0.1 - elev, 0.0)
	root.add_child(disc)


## The distant version of a colony: platform, a few blocks, a tall tower and the pillar of
## light. Returns the part that hides when the real town shell is built.
static func _town(parent: Node3D, pos: Vector3, seed_value: int, fallen: bool, colony_id: String) -> Node3D:
	var root := Node3D.new()
	var elev := ColonyData.platform_top(colony_id) - ColonyData.PLATFORM_THICK
	root.position = pos + Vector3(0.0, elev, 0.0)
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + seed_value
	var tint := Color(0.5, 0.52, 0.58) if not fallen else Color(0.2, 0.18, 0.18)
	var people = load("res://data/colony_people.gd")
	var prof: Dictionary = people.profile(colony_id)
	var ground_col: Color = GROUNDS.get(str(prof.get("biome", "rocky")), Color(0.4, 0.4, 0.4))
	if fallen:
		ground_col = Color(0.1, 0.09, 0.09)
	else:
		# The lighthouse's steel blue, with only a hint of the colony's own colour.
		tint = Color(0.2, 0.32, 0.5).lerp(prof["tint"] as Color, 0.1)
	var far_group := Node3D.new()
	var ek := ColonyData.EXT_SCALE
	far_group.scale = Vector3.ONE * ek
	far_group.position = Vector3(0.0, PLATFORM_H * (1.0 - ek), 0.0)
	root.add_child(far_group)

	# Raised platform (tall enough to avoid flicker against the ground at long range).
	var platform := MeshInstance3D.new()
	var platform_mesh := CylinderMesh.new()
	platform_mesh.top_radius = PLATFORM_R
	platform_mesh.bottom_radius = PLATFORM_R
	platform_mesh.height = PLATFORM_H
	platform_mesh.radial_segments = 32
	platform_mesh.material = _mat(ground_col, 0.0)
	platform.mesh = platform_mesh
	platform.position = Vector3(0, PLATFORM_H * 0.5, 0)
	root.add_child(platform)
	var biome := str(prof.get("biome", "rocky"))
	_mound(root, colony_id, elev, biome, fallen)
	if biome == "shore":
		_water(root, elev)

	# Buildings in one MultiMesh.
	var count := 18
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	cube.material = _mat(tint, 0.1 if not fallen else 0.0)
	multi.mesh = cube
	multi.instance_count = count
	for b in count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(30.0, 110.0)
		var w := rng.randf_range(6.0, 14.0)
		var d := rng.randf_range(6.0, 14.0)
		var h := rng.randf_range(6.0, 26.0) * (0.4 if fallen else 1.0)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * PI).scaled(Vector3(w, h, d)), Vector3(cos(a) * r, 3.0 + h * 0.5, sin(a) * r))
		multi.set_instance_transform(b, t)
	var buildings := MultiMeshInstance3D.new()
	buildings.multimesh = multi
	far_group.add_child(buildings)

	# Central tower with a beacon.
	var tower_height := 70.0 if not fallen else 28.0
	var tower := MeshInstance3D.new()
	var tower_mesh := CylinderMesh.new()
	tower_mesh.top_radius = 2.0
	tower_mesh.bottom_radius = 4.0
	tower_mesh.height = tower_height
	tower_mesh.radial_segments = 10
	tower_mesh.material = _mat(tint.darkened(0.2), 0.0)
	tower.mesh = tower_mesh
	tower.position = Vector3(0, 3.0 + tower_height * 0.5, 0)
	far_group.add_child(tower)
	var beacon_colour := RUIN_RED if fallen else CYAN
	var beacon := MeshInstance3D.new()
	var beacon_mesh := SphereMesh.new()
	beacon_mesh.radius = 4.0 if not fallen else 2.0
	beacon_mesh.height = beacon_mesh.radius * 2.0
	beacon_mesh.radial_segments = 10
	beacon_mesh.rings = 5
	beacon_mesh.material = _mat(beacon_colour, 2.0 if not fallen else 0.8)
	beacon.mesh = beacon_mesh
	beacon.position = Vector3(0, 3.0 + tower_height + 3.0, 0)
	far_group.add_child(beacon)

	if not fallen:
		# A pillar of light, visible through the fog from far away.
		var pillar := MeshInstance3D.new()
		var pillar_mesh := CylinderMesh.new()
		pillar_mesh.top_radius = 1.4
		pillar_mesh.bottom_radius = 2.2
		pillar_mesh.height = 1400.0
		pillar_mesh.radial_segments = 8
		var pillar_mat := StandardMaterial3D.new()
		pillar_mat.albedo_color = Color(CYAN.r, CYAN.g, CYAN.b, 0.22)
		pillar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pillar_mat.disable_fog = true
		pillar_mesh.material = pillar_mat
		pillar.mesh = pillar_mesh
		pillar.position = Vector3(0, 700.0, 0)
		root.add_child(pillar)
		var light := OmniLight3D.new()
		light.light_color = CYAN
		light.omni_range = 180.0
		light.light_energy = 1.2
		light.position = Vector3(0, (3.0 + tower_height + 6.0) * ek + PLATFORM_H * (1.0 - ek), 0)
		root.add_child(light)
	return far_group


static func _mat(color: Color, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


## The colony nearest to a point (flat distance), as {entry, distance}; empty when none.
static func nearest(colonies: Array, from: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for entry in colonies:
		var p: Vector3 = entry["pos"]
		var d := Vector2(p.x - from.x, p.z - from.z).length()
		if d < best_d:
			best_d = d
			best = {"entry": entry, "distance": d}
	return best


## Compass word for the direction from `from` to `to` (north is -Z).
static func compass(from: Vector3, to: Vector3) -> String:
	var bearing := fposmod(rad_to_deg(atan2(to.x - from.x, -(to.z - from.z))), 360.0)
	var names := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	return names[int(round(bearing / 45.0)) % 8]
