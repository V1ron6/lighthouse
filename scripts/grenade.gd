extends RigidBody3D
## A thrown grenade (Stage 101). "grenade" explodes after a short fuse and hurts everything near it.
## "emp" freezes every alien in a wide radius for a few seconds and does light damage.

const PhysKit := preload("res://scripts/phys_kit.gd")

const FUSE := 1.6
const FRAG_RADIUS := 8.0
const FRAG_DAMAGE := 130
const EMP_RADIUS := 15.0
const EMP_SECONDS := 5.0
const EMP_DAMAGE := 25

var kind := "grenade"
var _t := FUSE
var _done := false


func _ready() -> void:
	mass = 0.6
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.16
	shape.shape = ball
	add_child(shape)
	var color := Color(1.0, 0.55, 0.2) if kind == "grenade" else Color(0.4, 0.8, 1.0)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = color
	glow.emission_enabled = true
	glow.emission = color
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = glow
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
	var bounce := PhysicsMaterial.new()
	bounce.bounce = 0.35
	bounce.friction = 0.8
	physics_material_override = bounce


func _physics_process(delta: float) -> void:
	if _done:
		return
	_t -= delta
	if _t <= 0.0:
		_explode()


func _explode() -> void:
	_done = true
	var origin := global_position
	var tree := get_tree()
	var radius := FRAG_RADIUS if kind == "grenade" else EMP_RADIUS
	Sfx.play_at("explosion", origin, 0.0, 160.0)
	PhysKit.blast(tree, origin, radius + 1.0, 12.0 if kind == "grenade" else 4.0)
	for node in tree.get_nodes_in_group("enemies"):
		var enemy := node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var distance := enemy.global_position.distance_to(origin)
		if distance > radius:
			continue
		if kind == "grenade":
			enemy.call("take_hit", int(float(FRAG_DAMAGE) * (1.0 - 0.6 * distance / radius)))
		else:
			enemy.call("take_hit", EMP_DAMAGE)
			if is_instance_valid(enemy):
				_freeze(enemy, tree)
	_flash(origin, radius, tree)
	queue_free()


## Switches an alien off for a few seconds, then back on.
func _freeze(enemy: Node3D, tree: SceneTree) -> void:
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	tree.create_timer(EMP_SECONDS).timeout.connect(func():
		if is_instance_valid(enemy):
			enemy.process_mode = Node.PROCESS_MODE_INHERIT)


## An expanding glowing ball that fades.
func _flash(origin: Vector3, radius: float, tree: SceneTree) -> void:
	if tree.current_scene == null:
		return
	var color := Color(1.0, 0.6, 0.2, 0.6) if kind == "grenade" else Color(0.4, 0.85, 1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.material = mat
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	tree.current_scene.add_child(ball)
	ball.global_position = origin
	ball.scale = Vector3.ONE * 0.5
	var tween := ball.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ball, "scale", Vector3.ONE * radius * 0.8, 0.35)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tween.chain().tween_callback(ball.queue_free)
