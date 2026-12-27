extends StaticBody3D
## The relay generator to defend (Stage 99). Aliens that get within reach of it damage it; the
## mission is lost if it falls. The runner reads `health` and listens for `destroyed`.

const PhysKit := preload("res://scripts/phys_kit.gd")

signal destroyed

const REACH := 9.0
const DPS_PER_ALIEN := 9.0

var max_health := 600
var health := 600
var _dead := false
var _core: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	health = max_health
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 8.0, 3.0)
	shape.shape = box
	shape.position.y = 4.0
	add_child(shape)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.26, 0.36)
	steel.metallic = 0.6
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.3, 0.9, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.3, 0.9, 1.0)
	glow.emission_energy_multiplier = 1.6
	for spec in [[Vector3(3.0, 1.0, 3.0), 0.5], [Vector3(1.6, 6.0, 1.6), 4.0]]:
		var mesh := BoxMesh.new()
		mesh.size = spec[0]
		mesh.material = steel
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position.y = float(spec[1])
		add_child(node)
	_core = MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.9
	orb.height = 1.8
	orb.material = glow
	_core.mesh = orb
	_core.position.y = 7.6
	add_child(_core)
	var dish := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 1.8
	cone.bottom_radius = 0.2
	cone.height = 0.5
	cone.material = steel
	dish.mesh = cone
	dish.position.y = 6.4
	add_child(dish)
	var light := OmniLight3D.new()
	light.light_color = Color(0.3, 0.9, 1.0)
	light.omni_range = 18.0
	light.position.y = 7.6
	add_child(light)


func take_hit(_amount: int) -> void:
	pass  # the player's shots pass it by


func fraction() -> float:
	return float(health) / float(max_health)


func _process(delta: float) -> void:
	if _dead:
		return
	_t += delta
	var pulse := 1.0 + 0.15 * sin(_t * 4.0)
	_core.scale = Vector3.ONE * pulse * (0.5 + 0.5 * fraction())
	var attackers := 0
	for node in get_tree().get_nodes_in_group("mission_enemy"):
		var enemy := node as Node3D
		if enemy != null and Vector2(enemy.global_position.x - global_position.x, enemy.global_position.z - global_position.z).length() < REACH:
			attackers += 1
	if attackers > 0:
		health -= int(ceilf(DPS_PER_ALIEN * float(attackers) * delta))
		if health <= 0:
			health = 0
			_dead = true
			PhysKit.blast(get_tree(), global_position, 10.0, 16.0)
			destroyed.emit()
