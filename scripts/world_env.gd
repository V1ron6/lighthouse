class_name WorldEnv
extends Node3D
## Sky, sun, fog and ambient light driven by one time-of-day value (0..1, 0.5 = noon).
## Night is darker AND shortens vision through denser fog. Set `cycle_speed` > 0 for a slow
## day/night cycle (the hub); missions keep a fixed time.

const DetailKit := preload("res://scripts/detail_kit.gd")
const DAY_TOP := Color(0.28, 0.5, 0.85)
const DAY_HORIZON := Color(0.7, 0.82, 0.92)
const NIGHT_TOP := Color(0.01, 0.02, 0.07)
const NIGHT_HORIZON := Color(0.04, 0.07, 0.16)
const DUSK_TOP := Color(0.25, 0.2, 0.45)
const DUSK_HORIZON := Color(0.95, 0.5, 0.3)

var time := 0.45
var cycle_speed := 0.0  ## time units per second; 1/600 = ten-minute day
var fog_scale := 1.0  ## multiplies fog density; the base scene lowers it so far colonies can be seen
var tint := Color(1, 1, 1)  ## biome tint on fog/ambient
## Stage 121: follow GameManager.day_time (the game clock) instead of running its own clock.
var follow_game_clock := false

var _env: Environment
var _sky: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _stars: MeshInstance3D


func setup(start_time: float, speed: float = 0.0, biome_tint: Color = Color(1, 1, 1)) -> void:
	add_to_group("world_env")
	time = start_time
	cycle_speed = speed
	tint = biome_tint
	_sky = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.fog_enabled = true
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	DetailKit.polish(_env, Quality.glow)
	_env.fog_aerial_perspective = 0.35
	var world_env := WorldEnvironment.new()
	world_env.environment = _env
	add_child(world_env)
	_sun = DirectionalLight3D.new()
	add_child(_sun)
	_stars = _make_stars()
	add_child(_stars)
	_apply()


func _process(delta: float) -> void:
	if follow_game_clock:
		var clock := GameManager.day_time
		if absf(clock - time) > 0.0003:
			time = clock
			_apply()
		return
	if cycle_speed > 0.0:
		time = fposmod(time + cycle_speed * delta, 1.0)
		_apply()


func is_night() -> bool:
	return _day_amount() < 0.3


## 0 in full day, 1 at night; the lighthouse lamp follows this.
func night_amount() -> float:
	return 1.0 - _day_amount()


func _day_amount() -> float:
	var h := sin(deg_to_rad((time - 0.25) * 360.0))
	return smoothstep(-0.15, 0.35, h)


func _apply() -> void:
	var angle := (time - 0.25) * 360.0
	var h := sin(deg_to_rad(angle))
	var day := _day_amount()
	var night := 1.0 - day
	var dusk := clampf(1.0 - absf(h) * 4.0, 0.0, 1.0) * 0.85

	_sun.rotation_degrees = Vector3(-angle, 30.0, 0.0)
	_sun.light_energy = lerpf(0.25, 1.0, day)  # at night the same light acts as faint moonlight
	var warm := 1.0 - clampf(absf(h) * 2.5, 0.0, 1.0)
	var sun_color := Color(1.0, 0.96, 0.86).lerp(Color(1.0, 0.55, 0.3), warm)
	_sun.light_color = sun_color.lerp(Color(0.6, 0.7, 1.0), night)
	if h < 0.0:
		# Below the horizon: keep the light shining down from the "moon" side.
		_sun.rotation_degrees = Vector3(-(angle + 180.0), 30.0, 0.0)

	var top := NIGHT_TOP.lerp(DAY_TOP, day).lerp(DUSK_TOP, dusk)
	var horizon := NIGHT_HORIZON.lerp(DAY_HORIZON, day).lerp(DUSK_HORIZON, dusk)
	_sky.sky_top_color = top
	_sky.sky_horizon_color = horizon
	_sky.ground_horizon_color = horizon
	_sky.ground_bottom_color = horizon.darkened(0.5)

	_env.ambient_light_color = Color(0.25, 0.3, 0.55).lerp(Color(0.85, 0.9, 1.0), day) * tint
	_env.ambient_light_energy = lerpf(0.3, 0.65, day)
	_env.fog_light_color = horizon * tint
	# Vision: dense fog at night shortens how far you can see.
	_env.fog_enabled = Quality.fog
	_sun.shadow_enabled = Quality.shadows
	_sun.directional_shadow_max_distance = 90.0
	_env.fog_density = lerpf(0.035, 0.006, day) * fog_scale
	# Stage 113: bloom, grading, and windows, lamps and light pools that come on at night.
	_env.glow_enabled = Quality.glow
	_env.adjustment_contrast = lerpf(1.08, 1.14, night)
	_env.adjustment_saturation = lerpf(1.12, 0.92, night)
	DetailKit.set_night(night)
	_stars.visible = night > 0.3


func _make_stars() -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var verts := PackedVector3Array()
	for i in 160:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 1), rng.randf_range(-1, 1)).normalized()
		var p := dir * 220.0
		var s := rng.randf_range(0.5, 1.0)
		verts.append(p)
		verts.append(p + Vector3(s, 0, 0))
		verts.append(p + Vector3(0, s, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.9, 0.95, 1.0)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
