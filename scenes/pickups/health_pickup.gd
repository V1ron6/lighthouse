extends RigidBody3D
## A health pack dropped by a dead alien. It falls and bounces like a real object, spins, glows,
## and heals whoever walks over it. It fades out after 40 seconds.

var heal := 20

var _age := 0.0
var _taken := false
var _glow: Node3D


func _ready() -> void:
	mass = 0.8
	collision_layer = 0
	collision_mask = 1
	angular_damp = 2.0
	var bounce := PhysicsMaterial.new()
	bounce.bounce = 0.45
	bounce.friction = 0.7
	physics_material_override = bounce
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 0.4, 0.4)
	shape.shape = box
	add_child(shape)

	_glow = Node3D.new()
	add_child(_glow)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 1.0, 0.55)
	material.emission_enabled = true
	material.emission = Color(0.2, 1.0, 0.55)
	material.emission_energy_multiplier = 1.8
	for size in [Vector3(0.36, 0.12, 0.12), Vector3(0.12, 0.12, 0.36)]:
		var bar := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh.material = material
		bar.mesh = mesh
		_glow.add_child(bar)
	var light := OmniLight3D.new()
	light.light_color = Color(0.3, 1.0, 0.6)
	light.omni_range = 3.5
	light.light_energy = 0.8
	add_child(light)

	# The pick-up zone sits on the pack and follows it as it bounces.
	var zone := Area3D.new()
	zone.collision_layer = 0
	zone.collision_mask = 1
	var zone_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.1
	zone_shape.shape = sphere
	zone.add_child(zone_shape)
	zone.body_entered.connect(_on_body)
	add_child(zone)


func _physics_process(delta: float) -> void:
	_age += delta
	_glow.rotate_y(delta * 2.5)
	if _age > 36.0:
		var fade := clampf((40.0 - _age) / 4.0, 0.0, 1.0)
		scale = Vector3.ONE * fade
		if _age >= 40.0:
			queue_free()


func _on_body(body) -> void:
	if _taken or not body.is_in_group("player") or not body.has_method("needs_healing"):
		return
	if not body.needs_healing():
		return
	_taken = true
	body.heal(heal)
	Sfx.play("chime", -8.0)
	queue_free()
