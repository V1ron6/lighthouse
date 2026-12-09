extends RefCounted
## The ten colonies, far away from the lighthouse in every direction. Each is a small low-poly
## town on a raised platform with a tall tower, a name tag that stays readable at any distance
## and (while standing) a pillar of light you can see for kilometres. Fallen colonies are dark
## ruins with a dim red beacon. Fly to one and press E to dock and trade.
##
## build(parent, fallen_ids) returns [{id, name, pos, fallen}] for the base scene.

const ColonyData := preload("res://data/colony_data.gd")

## Distance from the lighthouse in metres, in the order of ColonyData.COLONIES.
const DISTANCES := [1200.0, 2100.0, 3000.0, 1700.0, 2600.0, 3600.0, 1500.0, 2400.0, 3300.0, 4200.0]
const CYAN := Color(0.3, 0.88, 1.0)
const RUIN_RED := Color(1.0, 0.25, 0.15)


static func build(parent: Node3D, fallen_ids: Array) -> Array:
	var result: Array = []
	var ids := ColonyData.ids()
	for i in ids.size():
		var id: String = ids[i]
		var pos := position_of(i)
		var fallen := id in fallen_ids
		_town(parent, pos, i, ColonyData.colony_name(id), fallen)
		result.append({"id": id, "name": ColonyData.colony_name(id), "pos": pos, "fallen": fallen})
	return result


## Where colony number `i` (in ColonyData order) stands.
static func position_of(i: int) -> Vector3:
	var angle := deg_to_rad(20.0 + 36.0 * float(i))
	return Vector3(cos(angle), 0.0, sin(angle)) * float(DISTANCES[i % DISTANCES.size()])


static func _town(parent: Node3D, pos: Vector3, seed_value: int, label_text: String, fallen: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + seed_value
	var tint := Color(0.5, 0.52, 0.58) if not fallen else Color(0.2, 0.18, 0.18)

	# Raised platform (tall enough to avoid flicker against the ground at long range).
	var platform := MeshInstance3D.new()
	var platform_mesh := CylinderMesh.new()
	platform_mesh.top_radius = 75.0
	platform_mesh.bottom_radius = 80.0
	platform_mesh.height = 3.0
	platform_mesh.radial_segments = 24
	platform_mesh.material = _mat(Color(0.14, 0.17, 0.22) if not fallen else Color(0.1, 0.09, 0.09), 0.0)
	platform.mesh = platform_mesh
	platform.position = Vector3(0, 1.5, 0)
	root.add_child(platform)

	# Buildings in one MultiMesh.
	var count := 18
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	cube.material = _mat(tint, 0.25 if not fallen else 0.0)
	multi.mesh = cube
	multi.instance_count = count
	for b in count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(14.0, 62.0)
		var w := rng.randf_range(6.0, 14.0)
		var d := rng.randf_range(6.0, 14.0)
		var h := rng.randf_range(6.0, 26.0) * (0.4 if fallen else 1.0)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * PI).scaled(Vector3(w, h, d)), Vector3(cos(a) * r, 3.0 + h * 0.5, sin(a) * r))
		multi.set_instance_transform(b, t)
	var buildings := MultiMeshInstance3D.new()
	buildings.multimesh = multi
	root.add_child(buildings)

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
	root.add_child(tower)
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
	root.add_child(beacon)

	if not fallen:
		# A pillar of light, visible through the fog from far away.
		var pillar := MeshInstance3D.new()
		var pillar_mesh := CylinderMesh.new()
		pillar_mesh.top_radius = 1.4
		pillar_mesh.bottom_radius = 2.2
		pillar_mesh.height = 700.0
		pillar_mesh.radial_segments = 8
		var pillar_mat := StandardMaterial3D.new()
		pillar_mat.albedo_color = Color(CYAN.r, CYAN.g, CYAN.b, 0.22)
		pillar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pillar_mat.disable_fog = true
		pillar_mesh.material = pillar_mat
		pillar.mesh = pillar_mesh
		pillar.position = Vector3(0, 350.0, 0)
		root.add_child(pillar)
		var light := OmniLight3D.new()
		light.light_color = CYAN
		light.omni_range = 90.0
		light.light_energy = 1.2
		light.position = Vector3(0, 3.0 + tower_height + 6.0, 0)
		root.add_child(light)

	var label := Label3D.new()
	label.text = label_text + ("  (lost)" if fallen else "")
	label.font_size = 64
	label.pixel_size = 0.0016
	label.outline_size = 12
	label.fixed_size = true
	label.no_depth_test = true
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.55, 0.5) if fallen else Color(0.8, 1.0, 1.0)
	label.position = Vector3(0, 3.0 + tower_height + 22.0, 0)
	root.add_child(label)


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
