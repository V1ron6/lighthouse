extends Node3D
## Drifting clouds and the odd rain shower over the lighthouse grounds and the wide world.
##
## Clouds: one MultiMesh of flat blobs laid out as a repeating pattern, 5 x 5 tiles of TILE metres,
## that follows the camera and drifts with the wind, so the sky never runs out. Rain: a particle
## box that follows the camera; the world fog thickens while it falls. Built by base_defence.gd.

const VegetationKit := preload("res://scripts/vegetation_kit.gd")

const TILE := 1800.0
const CLOUD_HEIGHT := 420.0
const WIND := Vector2(6.0, 2.5)

## Stage 123: soft, puffy clouds. Unlit, but shaded by the surface direction: bright tops, blue-grey
## undersides, and edges that fade out where the blob turns away from you (no hard cut-out look).
const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.85);
varying vec3 wn;
varying vec3 wp;
float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float facing = clamp(dot(normalize(wn), v), 0.0, 1.0);
	float soft = pow(facing, 0.7);
	float n = vnoise(wp.xz * 0.02 + wp.y * 0.05 + TIME * 0.01);
	float up = wn.y * 0.5 + 0.5;
	vec3 shade = mix(vec3(0.55, 0.6, 0.7), vec3(1.0, 1.0, 1.0), up);
	ALBEDO = shade * tint.rgb;
	ALPHA = soft * tint.a * mix(0.65, 1.0, n) * 0.7;
}
"""

## The WorldEnv node, so rain can thicken the fog. Set before adding this node.
var world = null

## Read by aircraft, props and the camera: the wind right now.
static var wind_dir := Vector2(0.92, 0.38)  ## unit vector, the way the wind blows (x, z)
static var wind_strength := 1.0  ## 1 = breeze, 2 to 3 = gusty rain, 4+ = storm gust
static var gust := 0.0  ## 0 to 1, how hard the current gust is
static var storm := 0.0  ## 0 to 1, only above zero in a real storm (heavy rain with thunder)

var _flash_layer: CanvasLayer
var _flash_rect: ColorRect
var _flash := 0.0
var _flash_again := -1.0

var _clouds: MultiMeshInstance3D
var _cloud_material: ShaderMaterial
var _rain: GPUParticles3D
var _rain_amount := 0.0
var _rain_target := 0.0
var _next_change := 90.0
var _t := 0.0
var _base_fog := 0.2
var _rng := RandomNumberGenerator.new()
var _rain_audio: AudioStreamPlayer
var _wind_audio: AudioStreamPlayer
var _thunder_audio: AudioStreamPlayer
var _thunder_timer := 20.0
var _thunder_delay := -1.0


func _ready() -> void:
	_rng.randomize()
	if world != null:
		_base_fog = float(world.fog_scale)
	_build_clouds()
	if Quality.detail() >= 0.6:
		_build_rain()
	_build_audio()
	_build_flash()


func _exit_tree() -> void:
	storm = 0.0
	gust = 0.0
	wind_strength = 1.0


func _build_flash() -> void:
	_flash_layer = CanvasLayer.new()
	_flash_layer.layer = 60
	add_child(_flash_layer)
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(0.85, 0.9, 1.0, 1.0)
	_flash_rect.modulate.a = 0.0
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_layer.add_child(_flash_rect)


func _build_clouds() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var cloud_shader := Shader.new()
	cloud_shader.code = CLOUD_SHADER
	_cloud_material = ShaderMaterial.new()
	_cloud_material.shader = cloud_shader
	mesh.material = _cloud_material
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	# One tile: a handful of clumps, each made of a few overlapping blobs.
	var tile: Array[Transform3D] = []
	for c in 7:
		var cx := rng.randf() * TILE
		var cz := rng.randf() * TILE
		var cy := CLOUD_HEIGHT + rng.randf_range(-40.0, 60.0)
		for b in rng.randi_range(5, 8):
			var sx := rng.randf_range(70.0, 170.0)
			var sz := rng.randf_range(60.0, 130.0)
			var pos := Vector3(cx + rng.randf_range(-120.0, 120.0), cy + rng.randf_range(-10.0, 18.0), cz + rng.randf_range(-90.0, 90.0))
			tile.append(Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, 0.0)).scaled(Vector3(sx, rng.randf_range(34.0, 70.0), sz)), pos))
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


## Rain, wind and thunder are made from filtered noise when the scene loads (no sound files).
func _build_audio() -> void:
	var rate := 22050
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	# Rain: bright hiss. White noise with the low end taken out.
	var rain := PackedFloat32Array()
	rain.resize(rate * 2)
	var low := 0.0
	for i in rain.size():
		var white := rng.randf_range(-1.0, 1.0)
		low += (white - low) * 0.35
		rain[i] = (white - low) * 0.7
	# Wind: dark rush that swells and fades, in whole cycles so the loop is seamless.
	var wind := PackedFloat32Array()
	wind.resize(rate * 4)
	var soft := 0.0
	for i in wind.size():
		soft += (rng.randf_range(-1.0, 1.0) - soft) * 0.03
		var swell := 0.65 + 0.35 * sin(float(i) / float(wind.size()) * TAU * 2.0)
		wind[i] = soft * 5.0 * swell
	# Thunder: a crack, then a long rolling rumble.
	var thunder := PackedFloat32Array()
	thunder.resize(rate * 5)
	var rumble := 0.0
	for i in thunder.size():
		var time := float(i) / float(rate)
		rumble += (rng.randf_range(-1.0, 1.0) - rumble) * 0.015
		var env := exp(-time * 0.9) * (1.0 + 0.6 * sin(time * 9.0))
		var crack := exp(-time * 22.0) * rng.randf_range(-1.0, 1.0)
		thunder[i] = clampf(rumble * 9.0 * env * 0.5 + crack * 0.7, -1.0, 1.0)
	_rain_audio = _player(_wav(rain, rate, true))
	_wind_audio = _player(_wav(wind, rate, true))
	_thunder_audio = _player(_wav(thunder, rate, false))
	_wind_audio.volume_db = -80.0
	_rain_audio.volume_db = -80.0
	_wind_audio.play()
	_rain_audio.play()


func _wav(samples: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _player(stream: AudioStream) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.stream = stream
	audio.bus = "Sfx"
	add_child(audio)
	return audio


func _update_audio(delta: float) -> void:
	if _rain_audio == null:
		return
	_rain_audio.volume_db = linear_to_db(maxf(_rain_amount * 0.22, 0.0001))
	_wind_audio.volume_db = linear_to_db(0.025 + 0.12 * _rain_amount)
	if _thunder_delay >= 0.0:
		_thunder_delay -= delta
		if _thunder_delay < 0.0:
			_thunder_audio.volume_db = -4.0
			_thunder_audio.play()
	if _rain_amount > 0.8:
		_thunder_timer -= delta
		if _thunder_timer <= 0.0:
			_thunder_timer = _rng.randf_range(15.0, 45.0)
			_flash = 1.0
			_flash_again = _rng.randf_range(0.12, 0.3)
			_thunder_delay = _rng.randf_range(0.5, 3.0)


func _process(delta: float) -> void:
	_t += delta
	_update_audio(delta)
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
			var roll := _rng.randf()
			_rain_target = 0.0 if roll >= 0.55 else (1.0 if roll < 0.1 else 0.55)
			_next_change = _rng.randf_range(60.0, 130.0) if _rain_target > 0.0 else _rng.randf_range(60.0, 150.0)
	_rain_amount = move_toward(_rain_amount, _rain_target, delta / 12.0)
	# Gusts: two slow waves multiplied together, squared, so most of the time it is a breeze and now
	# and then a hard gust; rain and storms make it stronger.
	gust = pow(0.5 + 0.5 * sin(_t * 0.37) * sin(_t * 0.93 + 1.3), 2.0)
	wind_strength = 1.0 + (0.6 + 1.2 * _rain_amount) * gust + 2.2 * _rain_amount
	storm = clampf((_rain_amount - 0.75) / 0.25, 0.0, 1.0)
	var turn := sin(_t * 0.05) * 0.5
	wind_dir = Vector2(WIND.x, WIND.y).normalized().rotated(turn)
	VegetationKit.set_wind(wind_strength)
	# Lightning: a white flash, a second flicker, then it fades.
	if _flash_again >= 0.0:
		_flash_again -= delta
		if _flash_again < 0.0:
			_flash = maxf(_flash, 0.7)
	_flash = maxf(0.0, _flash - delta * 4.0)
	if _flash_rect != null:
		_flash_rect.modulate.a = _flash * 0.5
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
	_cloud_material.set_shader_parameter("tint", Color(grey, grey, grey * 1.04, lerpf(0.82, 0.95, _rain_amount)))
