extends Node3D
## Drifting clouds and the odd rain shower over the lighthouse grounds and the wide world.
##
## Clouds: one MultiMesh of flat blobs laid out as a repeating pattern, 5 x 5 tiles of TILE metres,
## that follows the camera and drifts with the wind, so the sky never runs out. Rain: a particle
## box that follows the camera; the world fog thickens while it falls. Built by base_defence.gd.

const TILE := 1800.0
const CLOUD_HEIGHT := 420.0
const WIND := Vector2(6.0, 2.5)

## The WorldEnv node, so rain can thicken the fog. Set before adding this node.
var world = null

var _clouds: MultiMeshInstance3D
var _cloud_material: StandardMaterial3D
var _rain: GPUParticles3D
var _rain_amount := 0.0
var _rain_target := 0.0
var _next_change := 90.0
var _t := 0.0
var _base_fog := 0.2
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if world != null:
		_base_fog = float(world.fog_scale)
	_build_clouds()
	if Quality.detail() >= 0.6:
		_build_rain()


func _build_clouds() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	_cloud_material = StandardMaterial3D.new()
	_cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloud_material.albedo_color = Color(1, 1, 1, 0.82)
	_cloud_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = _cloud_material
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	# One tile: a handful of clumps, each made of a few overlapping blobs.
	var tile: Array[Transform3D] = []
	for c in 7:
		var cx := rng.randf() * TILE
		var cz := rng.randf() * TILE
		var cy := CLOUD_HEIGHT + rng.randf_range(-40.0, 60.0)
		for b in rng.randi_range(3, 5):
			var sx := rng.randf_range(90.0, 210.0)
			var sz := rng.randf_range(70.0, 150.0)
			var pos := Vector3(cx + rng.randf_range(-120.0, 120.0), cy + rng.randf_range(-10.0, 18.0), cz + rng.randf_range(-90.0, 90.0))
			tile.append(Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, 0.0)).scaled(Vector3(sx, rng.randf_range(16.0, 30.0), sz)), pos))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = tile.size() * 25
	var n := 0
	for gx in 5:
		for gz in 5:
			var shift := Vector3(float(gx - 2) * TILE, 0.0, float(gz - 2) * TILE)
			for xf in tile:
				mm.set_instance_transform(n, Transform3D(xf.basis, xf.origin + shift))
				n += 1
	_clouds = MultiMeshInstance3D.new()
	_clouds.multimesh = mm
	_clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clouds.layers = 4
	add_child(_clouds)


func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.amount = 700
	_rain.lifetime = 1.1
	_rain.emitting = false
	_rain.visibility_aabb = AABB(Vector3(-60, -50, -60), Vector3(120, 100, 120))
	_rain.local_coords = false
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(45.0, 1.0, 45.0)
	process.direction = Vector3(0.12, -1.0, 0.0)
	process.spread = 2.0
	process.initial_velocity_min = 38.0
	process.initial_velocity_max = 46.0
	process.gravity = Vector3(0.0, -6.0, 0.0)
	_rain.process_material = process
	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.7, 0.025)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.75, 0.85, 1.0, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = mat
	_rain.draw_pass_1 = drop
	_rain.position = Vector3(0.0, 28.0, 0.0)
	add_child(_rain)


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	# Clouds: follow the camera in whole tiles, drift with the wind inside one tile.
	var drift := Vector2(fmod(_t * WIND.x, TILE), fmod(_t * WIND.y, TILE))
	_clouds.global_position = Vector3(floorf(eye.x / TILE) * TILE + drift.x, 0.0, floorf(eye.z / TILE) * TILE + drift.y)
	# Weather: now and then a shower.
	_next_change -= delta
	if _next_change <= 0.0:
		if _rain_target > 0.0:
			_rain_target = 0.0
			_next_change = _rng.randf_range(120.0, 300.0)
		else:
			_rain_target = 1.0 if _rng.randf() < 0.55 else 0.0
			_next_change = _rng.randf_range(60.0, 130.0) if _rain_target > 0.0 else _rng.randf_range(60.0, 150.0)
	_rain_amount = move_toward(_rain_amount, _rain_target, delta / 12.0)
	if _rain != null:
		_rain.emitting = _rain_amount > 0.05
		_rain.amount_ratio = clampf(_rain_amount, 0.05, 1.0)
		_rain.global_position = eye + Vector3(0.0, 28.0, 0.0)
	if world != null:
		world.fog_scale = _base_fog * (1.0 + 1.8 * _rain_amount)
	# Clouds darken at night and in rain.
	var night := 0.0
	if world != null:
		night = float(world.night_amount())
	var grey := lerpf(1.0, 0.18, night) * lerpf(1.0, 0.62, _rain_amount)
	_cloud_material.albedo_color = Color(grey, grey, grey * 1.04, lerpf(0.82, 0.95, _rain_amount))
