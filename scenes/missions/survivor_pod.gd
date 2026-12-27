extends Node3D
## A stranded survivor in a rescue pod (Stage 99). Walk up to it on foot to free them.

signal rescued(survivor_name: String)

const NAMES := ["Aiko", "Nana Yaa", "Mateo", "Ingrid", "Kofi", "Priya", "Lars", "Esi", "Omar", "Chiara", "Yaw", "Sven", "Amara", "Dmitri", "Akosua", "Hana"]

var survivor_name := ""
var _t := 0.0
var _ring: MeshInstance3D
var _done := false


func _ready() -> void:
	survivor_name = NAMES[randi() % NAMES.size()]
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.3, 0.9, 1.0, 0.45)
	glow.emission_enabled = true
	glow.emission = Color(0.3, 0.9, 1.0)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var pod := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.9
	capsule.height = 2.6
	capsule.material = glow
	pod.mesh = capsule
	pod.position.y = 1.3
	add_child(pod)
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.4
	disc.bottom_radius = 1.6
	disc.height = 0.3
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.26, 0.36)
	disc.material = steel
	base.mesh = disc
	base.position.y = 0.15
	add_child(base)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.6
	torus.outer_radius = 2.9
	torus.material = glow
	_ring.mesh = torus
	_ring.position.y = 0.4
	_ring.scale = Vector3(1.0, 0.2, 1.0)
	add_child(_ring)
	var label := Label3D.new()
	label.text = survivor_name
	label.font_size = 48
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 3.6
	label.modulate = Color(0.6, 0.95, 1.0)
	add_child(label)
	var light := OmniLight3D.new()
	light.light_color = Color(0.3, 0.9, 1.0)
	light.omni_range = 9.0
	light.position.y = 2.0
	add_child(light)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_ring.scale = Vector3(1.0 + 0.12 * sin(_t * 3.0), 0.2, 1.0 + 0.12 * sin(_t * 3.0))
	var who := get_tree().get_first_node_in_group("player") as Node3D
	if who != null and Vector2(who.global_position.x - global_position.x, who.global_position.z - global_position.z).length() < 3.4:
		_done = true
		rescued.emit(survivor_name)
		queue_free()
