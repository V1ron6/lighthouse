extends Node3D
## Night sky and night life (Stage 97): a slow aurora to the north over the hive, shooting stars,
## and fireflies drifting over the compound. All of it fades in with WorldEnv.night_amount().

const Fx := preload("res://scripts/fx.gd")

const FIREFLIES := 90
const AURORA_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform float strength = 0.0;
void fragment() {
	float v = 1.0 - UV.y;
	float x = UV.x * 6.0;
	float band = 0.5 + 0.5 * sin(x * 3.0 + TIME * 0.35 + sin(x * 1.7 + TIME * 0.2) * 2.0);
	float fade = smoothstep(0.0, 0.08, v) * (1.0 - smoothstep(0.3, 1.0, v));
	vec3 col = mix(vec3(0.1, 1.0, 0.5), vec3(0.45, 0.3, 1.0), v);
	ALBEDO = col * band * fade * strength;
}
"""

var world = null  ## WorldEnv
var centre := Vector3.ZERO
var radius := 80.0

var _aurora: MeshInstance3D
var _aurora_mat: ShaderMaterial
var _flies: MultiMeshInstance3D
var _seeds: PackedFloat32Array = PackedFloat32Array()
var _star: MeshInstance3D = null
var _star_life := 0.0
var _star_dir := Vector3.ZERO
var _next_star := 6.0
var _t := 0.0


func _ready() -> void:
	var shader := Shader.new()
	shader.code = AURORA_SHADER
	_aurora_mat = ShaderMaterial.new()
	_aurora_mat.shader = shader
	var quad := QuadMesh.new()
	quad.size = Vector2(1100.0, 260.0)
	quad.material = _aurora_mat
	_aurora = MeshInstance3D.new()
	_aurora.mesh = quad
	_aurora.position = centre + Vector3(0.0, 190.0, -760.0)
	_aurora.visible = false
	add_child(_aurora)

	var bug := BoxMesh.new()
	bug.size = Vector3(0.14, 0.14, 0.14)
	bug.material = Fx.glow_material(Color(0.85, 1.0, 0.4))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = bug
	multi.instance_count = FIREFLIES
	_flies = MultiMeshInstance3D.new()
	_flies.multimesh = multi
	_flies.visible = false
	add_child(_flies)
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	for i in FIREFLIES:
		_seeds.append(rng.randf() * TAU)
		_seeds.append(rng.randf())
		_seeds.append(rng.randf())


func _process(delta: float) -> void:
	_t += delta
	var night: float = 0.0
	if world != null and is_instance_valid(world):
		night = float(world.night_amount())
	var dark := night > 0.55
	_aurora.visible = dark
	_flies.visible = dark
	if not dark:
		_clear_star()
		return
	_aurora_mat.set_shader_parameter("strength", clampf((night - 0.55) * 2.2, 0.0, 1.0) * 0.55)
	_move_flies()
	_shooting_star(delta)


func _move_flies() -> void:
	var multi := _flies.multimesh
	for i in FIREFLIES:
		var a: float = _seeds[i * 3]
		var d: float = _seeds[i * 3 + 1]
		var h: float = _seeds[i * 3 + 2]
		var ang: float = a + _t * (0.05 + 0.04 * h)
		var dist: float = 8.0 + d * radius
		var pos := centre + Vector3(cos(ang) * dist, 0.6 + h * 2.4 + sin(_t * 1.3 + a * 3.0) * 0.4, sin(ang) * dist)
		pos.x += sin(_t * 0.7 + a * 5.0) * 1.5
		multi.set_instance_transform(i, Transform3D(Basis(), pos))


func _shooting_star(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _star == null:
		_next_star -= delta
		if _next_star > 0.0:
			return
		_next_star = randf_range(7.0, 16.0)
		_star_life = 0.9
		var bar := BoxMesh.new()
		bar.size = Vector3(0.6, 0.6, 28.0)
		bar.material = Fx.glow_material(Color(0.9, 0.95, 1.0))
		_star = MeshInstance3D.new()
		_star.mesh = bar
		add_child(_star)
		var yaw := randf() * TAU
		var start := cam.global_position + Vector3(cos(yaw) * 600.0, randf_range(260.0, 380.0), sin(yaw) * 600.0)
		_star.global_position = start
		_star_dir = Vector3(-sin(yaw) * 0.6 + randf_range(-0.2, 0.2), -0.25, cos(yaw) * 0.6).normalized()
		_star.look_at(start + _star_dir, Vector3.UP)
		return
	_star_life -= delta
	_star.global_position += _star_dir * 520.0 * delta
	if _star_life <= 0.0:
		_clear_star()


func _clear_star() -> void:
	if _star != null:
		_star.queue_free()
		_star = null
