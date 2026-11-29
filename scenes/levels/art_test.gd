extends Node3D
## Stage 14a art test. Not part of the game: a place to judge the imported models,
## the day and night cycle and the performance on your machine.
##
## Controls: WASD move, Q/E down/up, Shift fast, hold right mouse (or left mouse) to look.
## Everything is built in code. Models are loaded at run time; anything missing is skipped
## with a warning in the Output panel, so a failed import never crashes the scene.

const MODELS := "res://assets/models/"
const DAY_TOP := Color(0.32, 0.58, 0.95)
const DAY_HORIZON := Color(0.72, 0.86, 1.0)
const DUSK_TOP := Color(0.36, 0.2, 0.55)
const DUSK_HORIZON := Color(1.0, 0.52, 0.34)
const NIGHT_TOP := Color(0.02, 0.03, 0.1)
const NIGHT_HORIZON := Color(0.09, 0.06, 0.22)
const ALIEN_SCOUT := Color(0.55, 1.0, 0.45)
const ALIEN_SOLDIER := Color(0.8, 0.45, 1.0)
const ALIEN_HEAVY := Color(1.0, 0.45, 0.7)
const ALIEN_FLYER := Color(0.45, 0.9, 1.0)
const AGENCY := Color(0.8, 0.95, 1.0)
## Each step tries its names in order; the shortest matching animation name wins.
## Bat and Dragon have no Idle, only Flying.
const ANIM_SETS := [["idle", "flying"], ["run", "running", "flying"], ["walk"], ["attack"], ["death"]]
const VIEWS := {
	KEY_1: [Vector3(-2.0, 4.0, 14.0), 0.0, -0.12],
	KEY_2: [Vector3(0.0, 2.6, 15.0), 0.0, -0.05],
	KEY_3: [Vector3(0.0, 7.0, -6.0), 0.0, 0.12],
	KEY_4: [Vector3(32.0, 9.0, 24.0), 0.0, -0.3],
	KEY_5: [Vector3(0.0, 10.0, 10.0), 0.0, 0.22],
}

var _sun: DirectionalLight3D
var _env: Environment
var _sky: ProceduralSkyMaterial
var _sky_follow: Node3D
var _moons: Node3D
var _stars: MultiMeshInstance3D
var _beam_pivot: Node3D
var _beam_cone: MeshInstance3D
var _lamp_material: StandardMaterial3D
var _vegetation: Node3D
var _camera: Camera3D
var _yaw := 0.0
var _pitch := -0.12
var _time := 0.42
var _auto := false
var _keyword_index := 0
var _players: Array[AnimationPlayer] = []
var _group: Node3D
var _aliens_root: Node3D
var _people_root: Node3D
var _hangar_root: Node3D
var _ships_root: Node3D
var _paused := false
var _tri_text := ""
var _lighthouse_root: Node3D
var _loaded := 0
var _failed := 0
var _fliers: Array = []
var _ships: Array[Node3D] = []
var _report: Array[String] = []

var _info: Label
var _anim_label: Label
var _slider: HSlider
var _auto_button: Button
var _shadow_button: Button
var _veg_button: Button


func _ready() -> void:
	_build_world()
	_build_lighthouse(Vector3(0.0, 0.0, -26.0))
	_build_aliens()
	_build_people()
	_build_hangar(Vector3(26.0, 0.0, -4.0))
	_build_ships()
	_build_vegetation()
	_build_camera()
	_build_sanity_cubes()
	_build_ui()
	_set_time(_time)
	_tri_text = "Triangles by group: aliens %d, humans %d, hangar %d, ships %d, plants %d, lighthouse %d" % [
		_tri_count(_aliens_root), _tri_count(_people_root), _tri_count(_hangar_root),
		_tri_count(_ships_root), _tri_count(_vegetation), _tri_count(_lighthouse_root)]
	_tri_text += "\nDraw surfaces: hangar %d, ships %d, plants %d, lighthouse %d" % [
		_mesh_count(_hangar_root), _mesh_count(_ships_root), _mesh_count(_vegetation), _mesh_count(_lighthouse_root)]
	print(_tri_text)
	for line in _report:
		print(line)
	_anim_label.text = "\n".join(PackedStringArray(_report))


func _process(delta: float) -> void:
	if _auto:
		_time = fposmod(_time + delta / 60.0, 1.0)
		_slider.set_value_no_signal(_time)
		_set_time(_time)

	_move_camera(delta)
	_sky_follow.global_position = _camera.global_position
	_beam_pivot.rotation.y += delta * 0.8

	var clock := Time.get_ticks_msec() / 1000.0
	for entry in _fliers:
		var node: Node3D = entry["node"]
		var phase: float = entry["phase"]
		node.position.y = float(entry["y"]) + sin(clock * 2.0 + phase) * 0.4
		node.rotation.y += delta * 0.6
	for ship in _ships:
		ship.rotation.y += delta * 0.25

	_info.text = "FPS %d   draw calls %d   triangles %d   models %d ok, %d failed   time %s\nWASD move, Q/E down/up, Shift fast, hold right mouse to look.  Keys 1 aliens, 2 humans, 3 lighthouse, 4 hangar, 5 ships, R reset.\nArrow keys also look. Click the view to capture the mouse, Esc to release.\n%s" % [
		Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		_loaded, _failed,
		_time_text(),
		_tri_text,
	]


# --- World, sky and day/night ---

func _build_world() -> void:
	_sky = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.fog_enabled = true
	_env.fog_density = 0.004
	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	add_child(world_env)

	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = false
	add_child(_sun)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400.0, 400.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.3, 0.58, 0.34)
	plane.material = ground_material
	ground.mesh = plane
	add_child(ground)

	# Moons and stars ride along with the camera so they stay at infinity.
	_sky_follow = Node3D.new()
	add_child(_sky_follow)
	_moons = Node3D.new()
	_sky_follow.add_child(_moons)
	_add_moon(Vector3(-160.0, 230.0, -300.0), 34.0, Color(1.0, 0.55, 0.25))
	_add_moon(Vector3(210.0, 290.0, -240.0), 20.0, Color(0.88, 0.82, 1.0))
	_build_stars()


func _add_moon(at: Vector3, radius: float, color: Color) -> void:
	var moon := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	sphere.material = _unshaded(color)
	moon.mesh = sphere
	moon.position = at
	_moons.add_child(moon)


func _build_stars() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var dot := SphereMesh.new()
	dot.radius = 0.9
	dot.height = 1.8
	dot.radial_segments = 4
	dot.rings = 2
	dot.material = _unshaded(Color.WHITE)
	mm.mesh = dot
	mm.instance_count = 160
	for i in mm.instance_count:
		var dir := Vector3(randf_range(-1.0, 1.0), randf_range(0.05, 1.0), randf_range(-1.0, 1.0)).normalized()
		var basis := Basis.IDENTITY.scaled(Vector3.ONE * randf_range(0.6, 1.6))
		mm.set_instance_transform(i, Transform3D(basis, dir * 450.0))
	_stars = MultiMeshInstance3D.new()
	_stars.multimesh = mm
	_sky_follow.add_child(_stars)


## t: 0 midnight, 0.25 dawn, 0.5 noon, 0.75 dusk.
func _set_time(t: float) -> void:
	_time = t
	var angle := (t - 0.25) * 360.0
	var h := sin(deg_to_rad(angle))
	var day := smoothstep(-0.15, 0.35, h)
	var dusk := clampf(1.0 - absf(h) * 4.0, 0.0, 1.0) * 0.85
	var night := 1.0 - day

	_sun.rotation_degrees = Vector3(-angle, 30.0, 0.0)
	_sun.light_energy = lerpf(0.0, 1.15, day)
	_sun.visible = h > -0.08
	var warm := 1.0 - clampf(absf(h) * 2.5, 0.0, 1.0)
	_sun.light_color = Color(1.0, 0.96, 0.86).lerp(Color(1.0, 0.55, 0.3), warm)

	var top := NIGHT_TOP.lerp(DAY_TOP, day).lerp(DUSK_TOP, dusk)
	var horizon := NIGHT_HORIZON.lerp(DAY_HORIZON, day).lerp(DUSK_HORIZON, dusk)
	_sky.sky_top_color = top
	_sky.sky_horizon_color = horizon
	_sky.ground_horizon_color = horizon
	_sky.ground_bottom_color = horizon.darkened(0.5)
	_env.ambient_light_color = Color(0.25, 0.3, 0.55).lerp(Color(0.85, 0.9, 1.0), day)
	_env.ambient_light_energy = lerpf(0.35, 0.8, day)
	_env.fog_light_color = horizon

	_moons.visible = night > 0.45
	_stars.visible = night > 0.3

	_lamp_material.emission_energy_multiplier = lerpf(0.4, 4.0, night)
	_beam_cone.visible = night > 0.3


func _time_text() -> String:
	var hours := int(_time * 24.0)
	var minutes := int((_time * 24.0 - hours) * 60.0)
	return "%02d:%02d" % [hours, minutes]


# --- Lighthouse diorama ---

func _build_lighthouse(at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	_lighthouse_root = root

	# Rocks from the nature pack, scaled up into a cliff. Falls back to nothing if missing.
	for i in 5:
		var rock := _load_model("nature_vol3/FBX/Rock%d.fbx" % (1 + i % 3))
		if rock == null:
			break
		var angle := TAU * float(i) / 5.0
		var holder := _fit_height(rock, randf_range(3.0, 5.0))
		holder.position = Vector3(cos(angle) * 4.0, 0.0, sin(angle) * 4.0)
		holder.rotation.y = randf() * TAU
		root.add_child(holder)

	var white := _lit(Color(0.92, 0.92, 0.95))
	var red := _lit(Color(0.78, 0.2, 0.18))
	var dark := _lit(Color(0.12, 0.12, 0.15))
	_add_cylinder(root, 2.3, 2.0, 3.0, 8, white, Vector3(0.0, 1.5, 0.0))
	_add_cylinder(root, 2.0, 1.7, 3.0, 8, red, Vector3(0.0, 4.5, 0.0))
	_add_cylinder(root, 1.7, 1.45, 3.0, 8, white, Vector3(0.0, 7.5, 0.0))
	_add_cylinder(root, 2.3, 2.3, 0.3, 8, dark, Vector3(0.0, 9.1, 0.0))

	_lamp_material = StandardMaterial3D.new()
	_lamp_material.albedo_color = Color(1.0, 0.9, 0.5)
	_lamp_material.emission_enabled = true
	_lamp_material.emission = Color(1.0, 0.85, 0.4)
	_lamp_material.emission_energy_multiplier = 2.0
	_add_cylinder(root, 1.1, 1.1, 1.5, 8, _lamp_material, Vector3(0.0, 10.0, 0.0))
	_add_cylinder(root, 0.1, 1.6, 1.2, 8, dark, Vector3(0.0, 11.3, 0.0))

	_beam_pivot = Node3D.new()
	_beam_pivot.position = Vector3(0.0, 10.0, 0.0)
	root.add_child(_beam_pivot)
	_beam_cone = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 6.0
	cone.bottom_radius = 0.2
	cone.height = 30.0
	var cone_material := StandardMaterial3D.new()
	cone_material.albedo_color = Color(1.0, 0.92, 0.6, 0.12)
	cone_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.material = cone_material
	_beam_cone.mesh = cone
	_beam_cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_beam_cone.position = Vector3(0.0, 0.0, -15.0)
	_beam_pivot.add_child(_beam_cone)
	_label(root, "Lighthouse (built from shapes)", 13.5)


func _add_cylinder(parent: Node3D, top: float, bottom: float, height: float, sides: int, material: Material, at: Vector3) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.material = material
	mesh_instance.mesh = mesh
	mesh_instance.position = at
	parent.add_child(mesh_instance)


# --- Characters ---

## Aliens and comrades will be built in code in Stage 14b. Empty groups for now,
## so the toggles and the triangle counter keep working.
func _build_aliens() -> void:
	_aliens_root = Node3D.new()
	add_child(_aliens_root)


func _build_people() -> void:
	_people_root = Node3D.new()
	add_child(_people_root)


func _place_character(path: String, at: Vector3, height: float, tint: Color, title: String, hover: float) -> void:
	var model := _load_model(path)
	if model == null:
		return
	var raw := _bounds(model).size
	var holder := _fit_height(model, height)
	holder.position = at
	_group.add_child(holder)
	_tint(model, tint, 0.15)
	_label(holder, title, height + 0.6)
	var player := _setup_animation(model, ANIM_SETS[0])
	if player != null:
		_players.append(player)
		_report.append("%s | raw size %.1f x %.1f x %.1f | animations: %s" % [title, raw.x, raw.y, raw.z, ", ".join(player.get_animation_list())])
	else:
		_report.append("%s: no AnimationPlayer found" % title)
	if hover > 0.0:
		holder.position.y = hover
		_fliers.append({"node": holder, "y": hover, "phase": randf() * TAU})


## Plays the shortest animation matching the first keyword that has a match.
func _play_like(player: AnimationPlayer, keywords: Array) -> void:
	for keyword in keywords:
		var best := ""
		for anim_name in player.get_animation_list():
			var lower := String(anim_name).to_lower()
			if lower.contains(String(keyword)) and (best == "" or lower.length() < best.length()):
				best = String(anim_name)
		if best != "":
			player.play(best)
			return
	var all := player.get_animation_list()
	if all.size() > 0:
		player.play(String(all[0]))


func _setup_animation(model: Node, keywords: Array) -> AnimationPlayer:
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		return null
	var player := found[0] as AnimationPlayer
	for anim_name in player.get_animation_list():
		var anim := player.get_animation(anim_name)
		if anim != null:
			anim.loop_mode = Animation.LOOP_LINEAR
	_play_like(player, keywords)
	return player


func _next_animation() -> void:
	_keyword_index = (_keyword_index + 1) % ANIM_SETS.size()
	var keywords: Array = ANIM_SETS[_keyword_index]
	for player in _players:
		_play_like(player, keywords)


# --- Hangar mock-up from the sci-fi pack ---

func _build_hangar(at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	_hangar_root = root

	var tile := _load_model("scifi_modular/fbx/FloorTile_Basic.fbx")
	if tile == null:
		return
	var tile_size := _bounds(tile).size
	var unit := maxf(tile_size.x, tile_size.z)
	if unit <= 0.001:
		return
	var k := 4.0 / unit
	tile.free()

	for gx in 4:
		for gz in 4:
			var piece := _load_model("scifi_modular/fbx/FloorTile_Basic.fbx")
			if piece == null:
				return
			piece.scale = Vector3.ONE * k
			piece.position = Vector3(gx * 4.0, 0.0, gz * 4.0)
			root.add_child(piece)

	var props := {
		"Column_1": Vector3(0.0, 0.0, 0.0),
		"Column_2": Vector3(12.0, 0.0, 0.0),
		"Column_3": Vector3(0.0, 0.0, 12.0),
		"Column_Slim": Vector3(12.0, 0.0, 12.0),
		"Props_Crate": Vector3(2.0, 0.0, 2.0),
		"Props_CrateLong": Vector3(5.0, 0.0, 2.0),
		"Props_Computer": Vector3(8.0, 0.0, 2.0),
		"Props_Shelf_Tall": Vector3(10.0, 0.0, 6.0),
		"Props_Teleporter_1": Vector3(6.0, 0.0, 9.0),
		"Props_Statue": Vector3(2.0, 0.0, 9.0),
	}
	for key in props:
		var prop := _load_model("scifi_modular/fbx/%s.fbx" % key)
		if prop == null:
			continue
		prop.scale = Vector3.ONE * k
		prop.position = props[key]
		root.add_child(prop)
	_flatten(root)
	_label(root, "Sci-fi pack: modular hangar test", 6.0, Vector3(6.0, 0.0, 6.0))


func _build_ships() -> void:
	_ships_root = Node3D.new()
	add_child(_ships_root)
	for i in 5:
		var file := "Spaceship.fbx" if i == 0 else "Spaceship%d.fbx" % (i + 1)
		var ship := _load_model("spaceships/fbx/" + file)
		if ship == null:
			continue
		var holder := _fit_width(ship, 8.0)
		holder.position = Vector3(-24.0 + 12.0 * i, 14.0, -12.0)
		_ships_root.add_child(holder)
		_ships.append(holder)
		_flatten(holder)
		_label(holder, file.get_basename(), 4.0)


# --- Vegetation ---

func _build_vegetation() -> void:
	_vegetation = Node3D.new()
	add_child(_vegetation)
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	var kinds := [
		{"file": "Tree", "count": 4, "total": 10, "height": 6.0},
		{"file": "Bush", "count": 3, "total": 8, "height": 1.3},
		{"file": "Grass", "count": 3, "total": 20, "height": 0.7},
		{"file": "Rock", "count": 3, "total": 6, "height": 1.4},
	]
	for kind in kinds:
		var total: int = kind["total"]
		for i in total:
			var variant := 1 + rng.randi() % int(kind["count"])
			var model := _load_model("nature_vol3/FBX/%s%d.fbx" % [kind["file"], variant])
			if model == null:
				break
			var height: float = float(kind["height"]) * rng.randf_range(0.8, 1.3)
			var holder := _fit_height(model, height)
			var angle := rng.randf() * TAU
			var dist := rng.randf_range(14.0, 70.0)
			var pos := Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
			# Keep the lighthouse and hangar plots clear.
			if pos.distance_to(Vector3(0.0, 0.0, -26.0)) < 12.0 or pos.distance_to(Vector3(34.0, 0.0, 4.0)) < 14.0:
				holder.free()
				continue
			holder.position = pos
			holder.rotation.y = rng.randf() * TAU
			_flatten(holder)
			_limit_range(holder, 70.0)
			_vegetation.add_child(holder)


# --- Model helpers ---

func _load_model(relative_path: String) -> Node3D:
	var path := MODELS + relative_path
	if not ResourceLoader.exists(path):
		push_warning("Art test: missing model " + path)
		_failed += 1
		return null
	var scene := load(path) as PackedScene
	if scene == null:
		push_warning("Art test: could not load " + path)
		_failed += 1
		return null
	var model := scene.instantiate() as Node3D
	if model == null:
		_failed += 1
		return null
	_loaded += 1
	if relative_path.begins_with("nature_vol3/"):
		_paint_nature(model, relative_path.get_file().get_basename())
	return model


## The nature pack ships with plain grey materials (colours were not exported), so colour
## it here by material name. Tree1 has unnamed materials; which one is the trunk is a guess.
func _paint_nature(model: Node, file: String) -> void:
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(i)
			if not (material is BaseMaterial3D):
				continue
			var key := material.resource_name.to_lower()
			var color := Color(0.5, 0.5, 0.5)
			if file.begins_with("Rock"):
				color = Color(0.52, 0.5, 0.48)
			elif file.begins_with("Grass"):
				color = Color(0.46, 0.74, 0.3)
			elif key.contains("leaves"):
				color = Color(0.27, 0.62, 0.3)
			elif key == "tree" or key == "tree.001":
				color = Color(0.42, 0.28, 0.18)
			elif file == "Tree1":
				color = Color(0.27, 0.62, 0.3) if key == "material.005" else Color(0.42, 0.28, 0.18)
			var copy := (material as BaseMaterial3D).duplicate() as BaseMaterial3D
			copy.albedo_color = color
			mesh_instance.set_surface_override_material(i, copy)


## Bounds of all meshes under the node, in the node's own space.
func _bounds(node: Node) -> AABB:
	var box := AABB()
	var first := true
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var walker: Node = mesh_instance
		while walker != null and walker != node:
			if walker is Node3D:
				t = (walker as Node3D).transform * t
			walker = walker.get_parent()
		var piece := t * mesh_instance.mesh.get_aabb()
		if first:
			box = piece
			first = false
		else:
			box = box.merge(piece)
	return box


## Wraps the model in a holder scaled to the target height, feet on the holder's origin.
func _fit_height(model: Node3D, height: float) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(model)
	var box := _bounds(model)
	if box.size.y > 0.001:
		var s := height / box.size.y
		model.scale = Vector3.ONE * s
		var centre := box.position + box.size * 0.5
		model.position = Vector3(-centre.x * s, -box.position.y * s, -centre.z * s)
	return holder


func _fit_width(model: Node3D, width: float) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(model)
	var box := _bounds(model)
	var longest := maxf(box.size.x, box.size.z)
	if longest > 0.001:
		var s := width / longest
		model.scale = Vector3.ONE * s
		model.position = -(box.position + box.size * 0.5) * s
	return holder


## Transform of a node relative to an ancestor, without needing the scene tree.
func _relative(node: Node3D, ancestor: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var walker: Node = node
	while walker != null and walker != ancestor:
		if walker is Node3D:
			t = (walker as Node3D).transform * t
		walker = walker.get_parent()
	return t


func _material_key(material: Material) -> String:
	if material is BaseMaterial3D:
		var m := material as BaseMaterial3D
		return "%s|%s|%s|%s|%s" % [m.albedo_color.to_html(), m.metallic, m.roughness,
			m.emission_enabled, m.emission.to_html() if m.emission_enabled else ""]
	return str(material.get_instance_id()) if material != null else "none"


## Merges every mesh under the root into one mesh with a surface per distinct material,
## so a whole model costs a few draw calls instead of hundreds. Static geometry only.
func _flatten(root: Node3D) -> void:
	var buckets := {}
	var old: Array = []
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null:
			continue
		old.append(mi)
		var t := _relative(mi, root)
		var normal_basis := t.basis.inverse().transposed()
		for surface in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(surface)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if verts.is_empty():
				continue
			var material := mi.get_active_material(surface)
			var key := _material_key(material)
			if not buckets.has(key):
				buckets[key] = {"material": material, "v": PackedVector3Array(), "n": PackedVector3Array(), "i": PackedInt32Array()}
			var bucket: Dictionary = buckets[key]
			var out_v: PackedVector3Array = bucket["v"]
			var out_n: PackedVector3Array = bucket["n"]
			var out_i: PackedInt32Array = bucket["i"]
			var offset := out_v.size()
			var normals = arrays[Mesh.ARRAY_NORMAL]
			for k in verts.size():
				out_v.append(t * verts[k])
				if normals != null and normals.size() == verts.size():
					out_n.append((normal_basis * normals[k]).normalized())
				else:
					out_n.append(Vector3.UP)
			var indices = arrays[Mesh.ARRAY_INDEX]
			if indices != null and indices.size() > 0:
				for k in indices.size():
					out_i.append(offset + indices[k])
			else:
				for k in verts.size():
					out_i.append(offset + k)
			bucket["v"] = out_v
			bucket["n"] = out_n
			bucket["i"] = out_i
	if buckets.is_empty():
		return
	var merged := ArrayMesh.new()
	for key in buckets:
		var bucket: Dictionary = buckets[key]
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = bucket["v"]
		out[Mesh.ARRAY_NORMAL] = bucket["n"]
		out[Mesh.ARRAY_INDEX] = bucket["i"]
		merged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		merged.surface_set_material(merged.get_surface_count() - 1, bucket["material"])
	for mi in old:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	var holder := MeshInstance3D.new()
	holder.name = "Merged"
	holder.mesh = merged
	root.add_child(holder)


func _mesh_count(node: Node) -> int:
	if node == null:
		return 0
	var total := 0
	for child in node.find_children("*", "MeshInstance3D", true, false):
		total += (child as MeshInstance3D).mesh.get_surface_count() if (child as MeshInstance3D).mesh != null else 0
	return total


## Hides meshes beyond a distance, so far-away plants cost nothing.
func _limit_range(node: Node, distance: float) -> void:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).visibility_range_end = distance


## Recolours a model towards the tint, keeping its shading. Textured materials are multiplied
## (keeps the texture); plain-colour materials take the tint at their own brightness.
func _tint(node: Node, color: Color, glow: float) -> void:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(i)
			if material is BaseMaterial3D:
				var copy := (material as BaseMaterial3D).duplicate() as BaseMaterial3D
				var base := copy.albedo_color
				if copy.albedo_texture != null:
					copy.albedo_color = base * color
				else:
					var lum := base.get_luminance() * 1.6
					copy.albedo_color = Color(clampf(color.r * lum, 0.0, 1.0), clampf(color.g * lum, 0.0, 1.0), clampf(color.b * lum, 0.0, 1.0), base.a)
				if glow > 0.0:
					copy.emission_enabled = true
					copy.emission = copy.albedo_color
					copy.emission_energy_multiplier = glow
				mesh_instance.set_surface_override_material(i, copy)


func _label(parent: Node3D, text: String, height: float, offset: Vector3 = Vector3.ZERO) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.01
	label.outline_size = 12
	label.no_depth_test = true
	label.position = offset + Vector3(0.0, height, 0.0)
	parent.add_child(label)


func _unshaded(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _lit(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


## Three bright unlit cubes just ahead of the start position. If you cannot see these,
## the problem is the camera or rendering, not the models.
func _build_sanity_cubes() -> void:
	var colors := [Color(1.0, 0.1, 0.1), Color(0.1, 1.0, 0.1), Color(0.2, 0.4, 1.0)]
	for i in 3:
		var cube := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.2, 1.2, 1.2)
		box.material = _unshaded(colors[i])
		cube.mesh = box
		cube.position = Vector3(-2.5 + 2.5 * i, 3.5, 14.0)
		add_child(cube)


func _tri_count(node: Node) -> int:
	if node == null:
		return 0
	var total := 0
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var arrays := mesh_instance.mesh.surface_get_arrays(i)
			var indices = arrays[Mesh.ARRAY_INDEX]
			if indices != null and indices.size() > 0:
				total += indices.size() / 3
			else:
				var verts = arrays[Mesh.ARRAY_VERTEX]
				if verts != null:
					total += verts.size() / 3
	return total


# --- Camera and UI ---

func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.far = 1200.0
	_camera.position = Vector3(0.0, 3.5, 20.0)
	add_child(_camera)
	_camera.make_current()
	_apply_look()


func _apply_look() -> void:
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key == KEY_R:
			_camera.position = Vector3(0.0, 3.5, 20.0)
			_yaw = 0.0
			_pitch = -0.12
			_apply_look()
		if VIEWS.has(key):
			var view: Array = VIEWS[key]
			_camera.position = view[0]
			_yaw = view[1]
			_pitch = view[2]
			_apply_look()
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var held := (motion.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_LEFT)) != 0
		if held or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_yaw -= motion.relative.x * 0.004
			_pitch = clampf(_pitch - motion.relative.y * 0.004, -1.5, 1.5)
			_apply_look()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _move_camera(delta: float) -> void:
	var turn := 1.8 * delta
	if Input.is_key_pressed(KEY_LEFT):
		_yaw += turn
	if Input.is_key_pressed(KEY_RIGHT):
		_yaw -= turn
	if Input.is_key_pressed(KEY_UP):
		_pitch = minf(_pitch + turn, 1.5)
	if Input.is_key_pressed(KEY_DOWN):
		_pitch = maxf(_pitch - turn, -1.5)
	_apply_look()
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		dir.z -= 1.0
	if Input.is_key_pressed(KEY_S):
		dir.z += 1.0
	if Input.is_key_pressed(KEY_A):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_E):
		dir.y += 1.0
	if Input.is_key_pressed(KEY_Q):
		dir.y -= 1.0
	if dir == Vector3.ZERO:
		return
	var speed := 24.0 if Input.is_key_pressed(KEY_SHIFT) else 9.0
	var basis := Basis.from_euler(Vector3(0.0, _yaw, 0.0))
	var move := basis * Vector3(dir.x, 0.0, dir.z) + Vector3(0.0, dir.y, 0.0)
	_camera.position += move.normalized() * speed * delta


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_info = Label.new()
	_info.position = Vector2(16.0, 12.0)
	_info.add_theme_font_size_override("font_size", 20)
	layer.add_child(_info)

	_anim_label = Label.new()
	_anim_label.position = Vector2(16.0, 140.0)
	_anim_label.add_theme_font_size_override("font_size", 13)
	_anim_label.visible = false
	layer.add_child(_anim_label)

	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -64.0
	bar.offset_left = 12.0
	bar.offset_right = -12.0
	bar.offset_bottom = -10.0
	bar.add_theme_constant_override("separation", 8)
	layer.add_child(bar)

	var bar2 := HBoxContainer.new()
	bar2.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar2.offset_top = -118.0
	bar2.offset_left = 12.0
	bar2.offset_right = -12.0
	bar2.offset_bottom = -68.0
	bar2.add_theme_constant_override("separation", 8)
	layer.add_child(bar2)
	_toggle_node(bar2, "Aliens", _aliens_root)
	_toggle_node(bar2, "Humans", _people_root)
	_toggle_node(bar2, "Hangar", _hangar_root)
	_toggle_node(bar2, "Ships", _ships_root)
	_toggle_node(bar2, "Beam", _beam_pivot)
	var fog_button := _button(bar2, "Fog: on", func(): pass)
	fog_button.pressed.connect(func():
		_env.fog_enabled = not _env.fog_enabled
		fog_button.text = "Fog: %s" % ("on" if _env.fog_enabled else "off"))
	var pause_button := _button(bar2, "Animations: playing", func(): pass)
	pause_button.pressed.connect(func():
		_paused = not _paused
		for player in _players:
			player.speed_scale = 0.0 if _paused else 1.0
		pause_button.text = "Animations: %s" % ("paused" if _paused else "playing"))

	_slider = HSlider.new()
	_slider.min_value = 0.0
	_slider.max_value = 1.0
	_slider.step = 0.001
	_slider.value = _time
	_slider.custom_minimum_size = Vector2(380.0, 40.0)
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.value_changed.connect(func(v: float): _set_time(v))
	bar.add_child(_slider)

	_auto_button = _button(bar, "Auto cycle: off", _toggle_auto)
	_button(bar, "Next animation", _next_animation)
	_button(bar, "Animation names", func(): _anim_label.visible = not _anim_label.visible)
	_shadow_button = _button(bar, "Shadows: off", _toggle_shadows)
	_veg_button = _button(bar, "Vegetation: on", _toggle_vegetation)
	_button(bar, "Back", func(): get_tree().change_scene_to_file("res://scenes/levels/main.tscn"))


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 48.0)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button


## Shows or hides a group and stops it processing, to find what costs frames.
func _toggle_node(parent: Node, label: String, node: Node3D) -> void:
	var button := _button(parent, label + ": on", func(): pass)
	button.pressed.connect(func():
		node.visible = not node.visible
		node.process_mode = Node.PROCESS_MODE_INHERIT if node.visible else Node.PROCESS_MODE_DISABLED
		button.text = "%s: %s" % [label, "on" if node.visible else "off"])


func _toggle_auto() -> void:
	_auto = not _auto
	_auto_button.text = "Auto cycle: %s" % ("on" if _auto else "off")


func _toggle_shadows() -> void:
	_sun.shadow_enabled = not _sun.shadow_enabled
	_shadow_button.text = "Shadows: %s" % ("on" if _sun.shadow_enabled else "off")


func _toggle_vegetation() -> void:
	_vegetation.visible = not _vegetation.visible
	_veg_button.text = "Vegetation: %s" % ("on" if _vegetation.visible else "off")
