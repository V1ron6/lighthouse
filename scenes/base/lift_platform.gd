extends AnimatableBody3D
## A slow open lift: a flat platform with no sides. Step on and it carries you between the
## ground and the runway deck. It stays where it stops; stepping off and on again sends it
## the other way. The player is anything in the "player" group.

const SPEED := 3.2  ## world units per second (slow on purpose)
const START_DELAY := 0.8

var bottom_y := 0.2
var top_y := 16.5
var _target := 0.2
var _moving := false
var _delay := 0.0
var _at_top := false


func setup(size: Vector3, ground_y: float, deck_y: float) -> void:
	bottom_y = ground_y
	top_y = deck_y
	_target = ground_y
	sync_to_physics = true
	var slab := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, 0.5, size.z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.24, 0.3)
	mesh.material = mat
	slab.mesh = mesh
	slab.position = Vector3(0.0, -0.25, 0.0)
	add_child(slab)
	var edge := MeshInstance3D.new()
	var edge_mesh := BoxMesh.new()
	edge_mesh.size = Vector3(size.x, 0.06, 0.4)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.3, 0.88, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.3, 0.88, 1.0)
	glow.emission_energy_multiplier = 1.6
	edge_mesh.material = glow
	edge.mesh = edge_mesh
	edge.position = Vector3(0.0, 0.03, -size.z * 0.5 + 0.3)
	add_child(edge)
	var edge_b := edge.duplicate() as MeshInstance3D
	edge_b.position.z = size.z * 0.5 - 0.3
	add_child(edge_b)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 0.5, size.z)
	shape.shape = box
	shape.position = Vector3(0.0, -0.25, 0.0)
	add_child(shape)
	var label := Label3D.new()
	label.text = "LIFT  (step on)"
	label.font_size = 40
	label.pixel_size = 0.02
	label.rotation.x = -PI * 0.5
	label.position = Vector3(0.0, 0.05, 0.0)
	label.modulate = Color(0.3, 0.88, 1.0)
	add_child(label)
	var zone := Area3D.new()
	var zone_shape := CollisionShape3D.new()
	var zone_box := BoxShape3D.new()
	zone_box.size = Vector3(size.x - 0.6, 2.4, size.z - 0.6)
	zone_shape.shape = zone_box
	zone_shape.position = Vector3(0.0, 1.3, 0.0)
	zone.add_child(zone_shape)
	zone.body_entered.connect(_on_body_entered)
	add_child(zone)
	global_position.y = bottom_y


func _on_body_entered(body: Node3D) -> void:
	if _moving or not body.is_in_group("player"):
		return
	_target = bottom_y if _at_top else top_y
	_delay = START_DELAY
	_moving = true


func _physics_process(delta: float) -> void:
	if not _moving:
		return
	if _delay > 0.0:
		_delay -= delta
		return
	var y := move_toward(global_position.y, _target, SPEED * delta)
	global_position.y = y
	if is_equal_approx(y, _target):
		_moving = false
		_at_top = _target == top_y
