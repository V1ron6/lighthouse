extends StaticBody3D
## A brood nest (Stage 99). Shoot it down. Until it falls it keeps hatching aliens: the runner gives
## it a `spawner` callable that places an alien near a point.

const PhysKit := preload("res://scripts/phys_kit.gd")

signal destroyed

const SPAWN_EVERY := 8.0
const MAX_HATCHED := 5

var max_health := 300
var health := 300
var spawner := Callable()
var _t := 3.0
var _glow: Array[MeshInstance3D] = []
var _dead := false
var _flash := 0.0


func _ready() -> void:
	health = max_health
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 3.0
	shape.shape = sphere
	shape.position.y = 2.2
	add_child(shape)
	var flesh := StandardMaterial3D.new()
	flesh.albedo_color = Color(0.22, 0.12, 0.2)
	flesh.roughness = 0.9
	var pulse := StandardMaterial3D.new()
	pulse.albedo_color = Color(1.0, 0.35, 0.5)
	pulse.emission_enabled = true
	pulse.emission = Color(1.0, 0.2, 0.4)
	pulse.emission_energy_multiplier = 1.6
	var mound := MeshInstance3D.new()
	var blob := SphereMesh.new()
	blob.radius = 3.0
	blob.height = 4.4
	blob.radial_segments = 8
	blob.rings = 5
	blob.material = flesh
	mound.mesh = blob
	mound.position.y = 1.6
	add_child(mound)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(global_position.x * 7.0 + global_position.z))
	for i in 7:
		var bulb := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = rng.randf_range(0.35, 0.6)
		s.height = s.radius * 2.0
		s.radial_segments = 6
		s.rings = 3
		s.material = pulse
		bulb.mesh = s
		var a := rng.randf() * TAU
		bulb.position = Vector3(cos(a) * 2.6, rng.randf_range(0.8, 3.0), sin(a) * 2.6)
		add_child(bulb)
		_glow.append(bulb)
	var spike := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.8
	cone.height = 4.0
	cone.material = flesh
	spike.mesh = cone
	spike.position.y = 4.8
	add_child(spike)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.25, 0.4)
	light.omni_range = 14.0
	light.position.y = 3.0
	add_child(light)


func take_hit(amount: int) -> void:
	if _dead:
		return
	health -= amount
	_flash = 0.15
	if health <= 0:
		_dead = true
		Sfx.play_at("explosion", global_position, 0.0, 120.0)
		PhysKit.blast(get_tree(), global_position, 8.0, 14.0)
		destroyed.emit()
		queue_free()


func _process(delta: float) -> void:
	if _dead:
		return
	_t -= delta
	_flash = maxf(0.0, _flash - delta)
	var beat := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.006) + _flash * 2.0
	for bulb in _glow:
		bulb.scale = Vector3.ONE * beat
	if _t <= 0.0 and spawner.is_valid():
		_t = SPAWN_EVERY
		var hatched := 0
		for node in get_tree().get_nodes_in_group("mission_enemy"):
			if (node as Node3D).global_position.distance_to(global_position) < 30.0:
				hatched += 1
		if hatched < MAX_HATCHED:
			spawner.call(global_position)
