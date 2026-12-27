extends Node3D
## A cargo crate (Stage 99). Walk onto it on foot to collect it.

signal collected

var _t := 0.0
var _body: Node3D
var _done := false


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.45, 0.36, 0.2)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(1.0, 0.8, 0.3)
	trim.emission_enabled = true
	trim.emission = Color(1.0, 0.8, 0.3)
	trim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for spec in [[Vector3(1.6, 1.2, 1.6), Vector3(0.0, 0.6, 0.0), wood], [Vector3(1.7, 0.12, 1.7), Vector3(0.0, 0.2, 0.0), trim], [Vector3(1.7, 0.12, 1.7), Vector3(0.0, 1.0, 0.0), trim]]:
		var mesh := BoxMesh.new()
		mesh.size = spec[0]
		mesh.material = spec[2]
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = spec[1]
		_body.add_child(node)
	var beam := MeshInstance3D.new()
	var column := CylinderMesh.new()
	column.top_radius = 0.15
	column.bottom_radius = 0.15
	column.height = 40.0
	column.material = trim
	beam.mesh = column
	beam.position.y = 20.0
	add_child(beam)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_body.rotation.y = _t * 0.8
	_body.position.y = 0.2 + sin(_t * 2.0) * 0.12
	var who := get_tree().get_first_node_in_group("player") as Node3D
	if who != null and Vector2(who.global_position.x - global_position.x, who.global_position.z - global_position.z).length() < 2.8:
		_done = true
		collected.emit()
		Sfx.play("chime")
		queue_free()
