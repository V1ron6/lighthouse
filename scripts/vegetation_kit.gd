extends RefCounted
## Life for the world outside the fence: forests, bushes, grass and rocks over the plains, and
## plants on each colony's mound that suit its biome (dry scrub on the desert rises, pines on the
## mountains, rocks and scrub on the rocky hills, lush grass round the shores).
##
## Everything is drawn with MultiMesh, one per kind per 200 m cell, so a whole forest costs a few
## draw calls and far cells switch off by distance. Plants keep clear of the fence, the runway, the
## roads and the colony platforms. Built once by base_defence.gd.

const TradeSim := preload("res://scripts/trade_sim.gd")
const WaterKit := preload("res://scripts/water_kit.gd")
const ColonyData := preload("res://data/colony_data.gd")

const CELL := 200.0
const PLAIN_RADIUS := 1900.0
## [file, variants, height (m), view range (m), role]
## How far the top of each plant leans, in metres.
const SWAY_AMP := {"tree": 0.22, "bush": 0.05, "grass": 0.09}
const SWAY_CODE := """
shader_type spatial;
global uniform float wind_strength;
uniform vec4 albedo : source_color = vec4(0.4, 0.5, 0.3, 1.0);
uniform float height = 8.0;
uniform float amp = 0.2;
void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = origin.x * 0.13 + origin.z * 0.17;
	float h = clamp(VERTEX.y / height, 0.0, 1.0);
	h = h * h;
	float gust = 0.65 + 0.35 * sin(TIME * 0.35 + origin.x * 0.01);
	VERTEX.x += (sin(TIME * 1.3 + phase) + 0.5 * sin(TIME * 2.7 + phase * 1.7)) * amp * h * gust * wind_strength;
	VERTEX.z += cos(TIME * 1.1 + phase * 1.3) * amp * 0.6 * h * gust * wind_strength;
}
void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = 0.9;
}
"""

const KINDS := {
	"tree": ["Tree", 2, 8.5, 480.0],
	"bush": ["Bush", 1, 1.6, 260.0],
	"grass": ["Grass", 1, 0.9, 120.0],
	"rock": ["Rock", 2, 2.0, 380.0],
}
## Palette (see environment_data.gd) for each colony's mound.
const COLONY_BIOME := {
	"ashgrove": "dry", "northreach": "highland", "helix_point": "badlands", "dunmore": "dry",
	"sable_bay": "shore", "ironvale": "badlands", "kestrel_hold": "highland", "lumen_reach": "dry",
	"tidewater": "shore", "vantage": "highland",
	"halcyon": "shore", "obsidian_gate": "badlands", "wrens_rest": "highland", "solace": "dry",
}
## Area (m2) per plant on a mound, by palette: [tree, bush, grass, rock]; 0 means none.
const MOUND_DENSITY := {
	"dry": [0.0, 9000.0, 4500.0, 7000.0],
	"highland": [5000.0, 9000.0, 9000.0, 4000.0],
	"badlands": [30000.0, 9000.0, 12000.0, 2500.0],
	"shore": [8000.0, 5000.0, 2500.0, 12000.0],
}

static var _protos := {}
static var _sway_shader: Shader = null
static var _wind_ready := false


## The wind shader reads one global, wind_strength (1 = breeze). Weather raises it in rain.
static func ensure_wind() -> void:
	if _wind_ready:
		return
	_wind_ready = true
	RenderingServer.global_shader_parameter_add("wind_strength", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 1.0)


static func set_wind(strength: float) -> void:
	ensure_wind()
	RenderingServer.global_shader_parameter_set("wind_strength", strength)


static func build(parent: Node3D, fence_centre: Vector3, fence_radius: float, keep_clear: Array, density: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	var root := Node3D.new()
	root.name = "Vegetation"
	parent.add_child(root)
	var chunks := {}
	var forest := FastNoiseLite.new()
	forest.seed = 11
	forest.frequency = 0.0022
	var meadow := FastNoiseLite.new()
	meadow.seed = 29
	meadow.frequency = 0.004

	# --- The plains: forests in clumps, bushes and grass in wide patches, a few rocks. ---
	var plain := {"tree": 5000, "bush": 6000, "grass": 9000, "rock": 1000}
	## Grass is only seen up close, so it is packed into the area round the compound.
	var reach := {"tree": PLAIN_RADIUS, "bush": PLAIN_RADIUS, "grass": 600.0, "rock": PLAIN_RADIUS}
	for kind in plain:
		var attempts := int(float(plain[kind]) * density)
		for i in attempts:
			var angle := rng.randf() * TAU
			var dist := sqrt(rng.randf()) * float(reach[kind])
			var x := cos(angle) * dist
			var z := sin(angle) * dist
			var n := forest.get_noise_2d(x, z)
			if kind == "tree" and n < 0.05:
				continue
			if kind == "bush" and n < -0.15 and rng.randf() < 0.7:
				continue
			if kind == "grass" and meadow.get_noise_2d(x, z) < -0.25:
				continue
			if not _clear_at(x, z, fence_centre, fence_radius + 10.0, keep_clear):
				continue
			if TradeSim.terrain_height(x, z) > 0.4 or WaterKit.depth_at(x, z) > 0.0:
				continue
			_place(chunks, "meadow", kind, Vector3(x, 0.0, z), rng)

	# --- The colony mounds. ---
	for id in COLONY_BIOME:
		var palette: String = COLONY_BIOME[id]
		var centre := TradeSim.place_pos(str(id))
		var radius := ColonyData.mound_radius(str(id))
		var top := ColonyData.platform_top(str(id))
		var area := PI * radius * radius
		var table: Array = MOUND_DENSITY[palette]
		for k in 4:
			var per := float(table[k])
			if per <= 0.0:
				continue
			var kind: String = ["tree", "bush", "grass", "rock"][k]
			var attempts := int(area / per * density)
			for i in attempts:
				var angle := rng.randf() * TAU
				var dist := lerpf(ColonyData.PLATFORM_R + 25.0, radius, sqrt(rng.randf()))
				var x := centre.x + cos(angle) * dist
				var z := centre.z + sin(angle) * dist
				var y := TradeSim.terrain_height(x, z)
				if y < 0.4:
					continue
				# Pines only on the lower slopes; the high peaks are bare rock and snow.
				if kind != "rock" and palette == "highland" and y > top * 0.6:
					continue
				if TradeSim.road_lateral(x, z) < 14.0:
					continue
				_place(chunks, palette, kind, Vector3(x, y, z), rng)

	# --- One MultiMesh per cell and kind. ---
	for key in chunks:
		var entry: Dictionary = chunks[key]
		if entry["mesh"] == null:
			continue
		var list: Array = entry["xf"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = entry["mesh"]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_end = float(entry["range"]) * clampf(density, 0.6, 1.0)
		inst.visibility_range_end_margin = 20.0
		inst.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		root.add_child(inst)


static func _clear_at(x: float, z: float, centre: Vector3, fence_r: float, keep_clear: Array) -> bool:
	if Vector2(x - centre.x, z - centre.z).length() < fence_r:
		return false
	for zone in keep_clear:
		var c: Vector3 = zone[0]
		if Vector2(x - c.x, z - c.z).length() < float(zone[1]):
			return false
	return TradeSim.road_lateral(x, z) >= 14.0


static func _place(chunks: Dictionary, palette: String, kind: String, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var def: Array = KINDS[kind]
	var variant := 1 + rng.randi() % int(def[1])
	var key := "%s|%s|%d|%d,%d" % [palette, kind, variant, floori(pos.x / CELL), floori(pos.z / CELL)]
	if not chunks.has(key):
		var mesh := _proto(palette, kind, variant)
		if mesh == null:
			chunks[key] = {"mesh": null, "xf": [], "range": 0.0}
		else:
			chunks[key] = {"mesh": mesh, "xf": [], "range": float(def[3])}
	var entry: Dictionary = chunks[key]
	if entry["mesh"] == null:
		return
	var scale := rng.randf_range(0.75, 1.35)
	var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale)
	var list: Array = entry["xf"]
	list.append(Transform3D(basis, pos + Vector3(0.0, -0.08, 0.0)))


## One merged, painted mesh per palette, kind and variant (cached for the session).
static func _proto(palette: String, kind: String, variant: int) -> Mesh:
	var key := "%s|%s|%d" % [palette, kind, variant]
	if _protos.has(key):
		return _protos[key]
	var def: Array = KINDS[kind]
	var file := "%s%d" % [str(def[0]), variant]
	var path := NatureKit.MODELS + file + ".fbx"
	var mesh: Mesh = null
	if ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		if scene != null:
			var model := scene.instantiate() as Node3D
			if model != null:
				var look: Dictionary = EnvironmentData.BIOMES.get(palette, EnvironmentData.BIOMES["meadow"])
				NatureKit._paint(model, file, look)
				var holder := NatureKit._fit_height(model, float(def[2]))
				NatureKit._flatten(holder)
				var merged := holder.get_node_or_null("Merged") as MeshInstance3D
				if merged != null:
					mesh = merged.mesh
				holder.free()
	if mesh != null and kind != "rock":
		_add_sway(mesh, float(def[2]), float(SWAY_AMP[kind]))
	_protos[key] = mesh
	return mesh


## Swaps each surface for a wind shader: the top of the plant leans and eases back, every
## instance on its own phase (taken from where it stands), so a forest moves like one.
static func _add_sway(mesh: Mesh, height: float, amp: float) -> void:
	ensure_wind()
	if _sway_shader == null:
		_sway_shader = Shader.new()
		_sway_shader.code = SWAY_CODE
	for i in mesh.get_surface_count():
		var source := mesh.surface_get_material(i) as BaseMaterial3D
		if source == null:
			continue
		var wind := ShaderMaterial.new()
		wind.shader = _sway_shader
		wind.set_shader_parameter("albedo", source.albedo_color)
		wind.set_shader_parameter("height", height)
		wind.set_shader_parameter("amp", amp)
		mesh.surface_set_material(i, wind)
