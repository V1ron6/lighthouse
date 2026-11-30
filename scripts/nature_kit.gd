class_name NatureKit
extends RefCounted
## Scatters plants and rocks from the nature pack, coloured by biome, merged per kind
## so the whole field costs a handful of draw calls.

const MODELS := "res://assets/models/nature_vol3/FBX/"
const KINDS := [
	{"file": "Tree", "variants": 4, "key": "trees", "height": 6.0, "role": "tree"},
	{"file": "Bush", "variants": 3, "key": "bushes", "height": 1.3, "role": "tree"},
	{"file": "Grass", "variants": 3, "key": "grass_n", "height": 0.7, "role": "grass"},
	{"file": "Rock", "variants": 3, "key": "rocks", "height": 1.4, "role": "rock"},
]


## Fills a ring (inner..outer radius around the origin) with plants. `keep_clear` is a list of
## [Vector3 centre, float radius]. `density` scales counts (use <1 on weak devices).
static func scatter(parent: Node3D, biome: String, inner: float, outer: float, keep_clear: Array = [], density: float = 1.0, seed_value: int = 14) -> void:
	var look: Dictionary = EnvironmentData.BIOMES.get(biome, EnvironmentData.BIOMES["meadow"])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var root := Node3D.new()
	root.name = "Vegetation"
	parent.add_child(root)
	for kind in KINDS:
		var count := int(round(float(look[kind["key"]]) * density))
		for i in count:
			var variant := 1 + rng.randi() % int(kind["variants"])
			var path: String = MODELS + "%s%d.fbx" % [kind["file"], variant]
			if not ResourceLoader.exists(path):
				break
			var scene := load(path) as PackedScene
			if scene == null:
				break
			var model := scene.instantiate() as Node3D
			if model == null:
				break
			_paint(model, kind["file"] + str(variant), look)
			var holder := _fit_height(model, float(kind["height"]) * rng.randf_range(0.8, 1.3))
			var angle := rng.randf() * TAU
			var dist := rng.randf_range(inner, outer)
			var pos := Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
			var blocked := false
			for zone in keep_clear:
				if pos.distance_to(zone[0]) < float(zone[1]):
					blocked = true
			if blocked:
				holder.free()
				continue
			holder.position = pos
			holder.rotation.y = rng.randf() * TAU
			_flatten(holder)
			for mi in holder.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).visibility_range_end = 75.0
			root.add_child(holder)


static func _paint(model: Node, file: String, look: Dictionary) -> void:
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var material := mi.get_active_material(i)
			if not (material is BaseMaterial3D):
				continue
			var key := material.resource_name.to_lower()
			var color: Color = Color(0.5, 0.5, 0.5)
			if file.begins_with("Rock"):
				color = look["rock"]
			elif file.begins_with("Grass"):
				color = look["grass"]
			elif key.contains("leaves"):
				color = look["tree"]
			elif key == "tree" or key == "tree.001":
				color = look["trunk"]
			elif file == "Tree1":
				color = look["tree"] if key == "material.005" else look["trunk"]
			elif file.begins_with("Bush"):
				color = look["tree"]
			var copy := (material as BaseMaterial3D).duplicate() as BaseMaterial3D
			copy.albedo_color = color
			mi.set_surface_override_material(i, copy)


static func _bounds(node: Node) -> AABB:
	var box := AABB()
	var first := true
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null:
			continue
		var piece := _relative(mi, node) * mi.mesh.get_aabb()
		box = piece if first else box.merge(piece)
		first = false
	return box


static func _fit_height(model: Node3D, height: float) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(model)
	var box := _bounds(model)
	if box.size.y > 0.001:
		var s := height / box.size.y
		model.scale = Vector3.ONE * s
		var centre := box.position + box.size * 0.5
		model.position = Vector3(-centre.x * s, -box.position.y * s, -centre.z * s)
	return holder


static func _relative(node: Node3D, ancestor: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var walker: Node = node
	while walker != null and walker != ancestor:
		if walker is Node3D:
			t = (walker as Node3D).transform * t
		walker = walker.get_parent()
	return t


static func _material_key(material: Material) -> String:
	if material is BaseMaterial3D:
		var m := material as BaseMaterial3D
		return "%s|%s|%s" % [m.albedo_color.to_html(), m.metallic, m.roughness]
	return str(material.get_instance_id()) if material != null else "none"


static func _flatten(root: Node3D) -> void:
	var buckets := {}
	var old: Array = []
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null:
			continue
		old.append(mi)
		var t := _relative(mi, root)
		var normal_basis := t.basis.inverse().transposed()
		for surface in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(surface)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if verts.is_empty():
				continue
			var material := mi.get_active_material(surface)
			var key := _material_key(material)
			if not buckets.has(key):
				buckets[key] = {"material": material, "v": PackedVector3Array(), "n": PackedVector3Array(), "i": PackedInt32Array()}
			var bucket: Dictionary = buckets[key]
			var offset: int = bucket["v"].size()
			var normals = arrays[Mesh.ARRAY_NORMAL]
			for k in verts.size():
				bucket["v"].append(t * verts[k])
				if normals != null and normals.size() == verts.size():
					bucket["n"].append((normal_basis * normals[k]).normalized())
				else:
					bucket["n"].append(Vector3.UP)
			var indices = arrays[Mesh.ARRAY_INDEX]
			if indices != null and indices.size() > 0:
				for k in indices.size():
					bucket["i"].append(offset + indices[k])
			else:
				for k in verts.size():
					bucket["i"].append(offset + k)
	if buckets.is_empty():
		return
	var merged := ArrayMesh.new()
	for key in buckets:
		var bucket: Dictionary = buckets[key]
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = bucket["v"]
		out[Mesh.ARRAY_NORMAL] = bucket["n"]
		out[Mesh.ARRAY_INDEX] = bucket["i"]
		merged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		merged.surface_set_material(merged.get_surface_count() - 1, bucket["material"])
	for mi in old:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	var holder := MeshInstance3D.new()
	holder.name = "Merged"
	holder.mesh = merged
	root.add_child(holder)
