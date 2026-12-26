extends RefCounted
## Shared physics helpers (Stage 93): blast shoves, tumbling debris and health drops.
## Not a global class: use `const PhysKit := preload("res://scripts/phys_kit.gd")`.

const HealthPickup := preload("res://scenes/pickups/health_pickup.gd")

const MAX_DEBRIS := 36
## Debris bodies live on no layer (nothing bumps into them) and only collide with the world (layer 1).
const WORLD_MASK := 1

static var _debris_live := 0


## Throws every prop in group "phys_props" away from `centre`. `speed` is the velocity change in
## m/s at the centre of the blast; it fades to nothing at `radius`.
static func blast(tree: SceneTree, centre: Vector3, radius: float, speed: float) -> void:
	for node in tree.get_nodes_in_group("phys_props"):
		var body := node as RigidBody3D
		if body == null or not is_instance_valid(body):
			continue
		var offset := body.global_position - centre
		var dist := offset.length()
		if dist > radius:
			continue
		var fall := 1.0 - dist / maxf(radius, 0.1)
		var dir := (offset + Vector3(0.0, 0.7, 0.0)).normalized()
		body.sleeping = false
		body.apply_central_impulse(dir * speed * fall * body.mass)
		body.apply_torque_impulse(Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * fall * body.mass * 0.4)


## A bullet hit: a small shove on the prop that was hit, at the point it was hit.
static func nudge(collider: Object, point: Vector3, dir: Vector3, strength: float) -> void:
	var body := collider as RigidBody3D
	if body == null:
		return
	body.sleeping = false
	body.apply_impulse(dir.normalized() * strength, point - body.global_position)


## Shards that fly out, fall under gravity, bounce, settle, then shrink away.
static func debris(tree: SceneTree, at: Vector3, color: Color, count: int, speed: float) -> void:
	var root := tree.current_scene
	if root == null:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.6
	var bounce := PhysicsMaterial.new()
	bounce.bounce = 0.35
	bounce.friction = 0.8
	for i in count:
		if _debris_live >= MAX_DEBRIS:
			return
		_debris_live += 1
		var body := RigidBody3D.new()
		body.mass = 0.4
		body.collision_layer = 0
		body.collision_mask = WORLD_MASK
		body.physics_material_override = bounce
		var size := randf_range(0.1, 0.28)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(size, size * 0.6, size)
		shape.shape = box
		body.add_child(shape)
		var mesh := MeshInstance3D.new()
		var box_mesh := BoxMesh.new()
		box_mesh.size = box.size
		box_mesh.material = material
		mesh.mesh = box_mesh
		body.add_child(mesh)
		root.add_child(body)
		body.global_position = at + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.3), randf_range(-0.2, 0.2))
		var kick := Vector3(randf_range(-1.0, 1.0), randf_range(0.6, 1.5), randf_range(-1.0, 1.0)).normalized()
		body.linear_velocity = kick * speed * randf_range(0.5, 1.0)
		body.angular_velocity = Vector3(randf_range(-9.0, 9.0), randf_range(-9.0, 9.0), randf_range(-9.0, 9.0))
		body.tree_exited.connect(_debris_gone)
		var tween := body.create_tween()
		tween.tween_interval(randf_range(1.6, 2.6))
		tween.tween_property(body, "scale", Vector3.ZERO, 0.4)
		tween.tween_callback(body.queue_free)


static func _debris_gone() -> void:
	_debris_live = maxi(0, _debris_live - 1)


## Maybe leaves a health pack that drops, bounces and waits to be picked up.
static func maybe_drop(tree: SceneTree, at: Vector3, chance: float, heal: int) -> void:
	if randf() > chance or tree.current_scene == null:
		return
	var pack := HealthPickup.new()
	pack.heal = heal
	tree.current_scene.add_child(pack)
	pack.global_position = at + Vector3(0.0, 0.5, 0.0)
	pack.linear_velocity = Vector3(randf_range(-1.5, 1.5), 3.0, randf_range(-1.5, 1.5))


## What every enemy does when it dies: shards, and sometimes a health pack.
## Deferred, because enemies die in the middle of physics callbacks where bodies can't be added.
static func death(tree: SceneTree, at: Vector3, color: Color, shards: int, drop_chance: float, heal: int) -> void:
	_death_now.bind(tree, at, color, shards, drop_chance, heal).call_deferred()


static func _death_now(tree: SceneTree, at: Vector3, color: Color, shards: int, drop_chance: float, heal: int) -> void:
	if tree == null:
		return
	debris(tree, at, color, shards, 5.5)
	maybe_drop(tree, at, drop_chance, heal)
