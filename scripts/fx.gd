extends RefCounted
## Small visual-effect helpers shared by weapons and turrets.


static func glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


## A thin glowing bolt between two points that disappears after `life` seconds.
static func tracer(node: Node, from: Vector3, to: Vector3, color: Color, life: float = 0.05) -> void:
	var length := from.distance_to(to)
	if length < 0.1:
		return
	var bolt := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.025, 0.025, length)
	mesh.material = glow_material(color)
	bolt.mesh = mesh
	node.get_tree().current_scene.add_child(bolt)
	bolt.global_position = (from + to) / 2.0
	var dir := (to - from).normalized()
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	bolt.look_at(to, up)
	node.get_tree().create_timer(life).timeout.connect(bolt.queue_free)


## A puff of glowing chunks that fly out, drop and shrink (enemy deaths, explosions).
static func burst(node: Node, pos: Vector3, color: Color, count: int = 9, power: float = 3.0) -> void:
	var scene := node.get_tree().current_scene
	if scene == null:
		return
	var material := glow_material(color)
	for i in count:
		var chunk := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		var edge := randf_range(0.08, 0.2)
		mesh.size = Vector3(edge, edge, edge)
		mesh.material = material
		chunk.mesh = mesh
		scene.add_child(chunk)
		chunk.global_position = pos
		var out := Vector3(randf_range(-1.0, 1.0), randf_range(0.2, 1.4), randf_range(-1.0, 1.0)).normalized() * power * randf_range(0.5, 1.0)
		var tween := chunk.create_tween()
		tween.set_parallel(true)
		tween.tween_property(chunk, "global_position", pos + out + Vector3(0.0, -0.6, 0.0), 0.55)
		tween.tween_property(chunk, "scale", Vector3.ZERO, 0.55)
		tween.chain().tween_callback(chunk.queue_free)


## A number that floats up from a hit and fades.
static func damage_number(node: Node, pos: Vector3, amount: int, color: Color = Color(1.0, 0.9, 0.5)) -> void:
	var scene := node.get_tree().current_scene
	if scene == null:
		return
	var label := Label3D.new()
	label.text = str(amount)
	label.font_size = 48
	label.pixel_size = 0.006
	label.modulate = color
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	scene.add_child(label)
	label.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.3, randf_range(-0.3, 0.3))
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y + 1.2, 0.7)
	tween.tween_property(label, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(label.queue_free)
