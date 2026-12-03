class_name ModelKit
extends RefCounted
## Places imported Quaternius models (sci-fi props, spaceships) into a scene.
## Everything placed under one `group()` is merged per material by `finish()`, so a whole
## hangar or starport costs a handful of draw calls instead of hundreds.
## The models face and scale differently, so every placement fits a target height or width.

const ROOT := "res://assets/models/"


## A Node3D to put models in. Call `finish(group)` after the last placement.
static func group(parent: Node, pos: Vector3 = Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node


## Loads "scifi_modular/fbx/Props_Crate.fbx" style paths. Null if the file is missing.
static func load_model(relative_path: String) -> Node3D:
	var path := ROOT + relative_path
	if not ResourceLoader.exists(path):
		return null
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	return scene.instantiate() as Node3D


## Adds the model, scaled so it is `height` tall, feet at `pos`, turned `yaw` radians.
static func place_height(parent: Node3D, relative_path: String, pos: Vector3, height: float, yaw: float = 0.0) -> Node3D:
	var model := load_model(relative_path)
	if model == null:
		return null
	var holder := NatureKit._fit_height(model, height)
	holder.position = pos
	holder.rotation.y = yaw
	parent.add_child(holder)
	return holder


## Same, scaled to a target width (the larger of X and Z), floating `lift` above `pos`.
static func place_width(parent: Node3D, relative_path: String, pos: Vector3, width: float, yaw: float = 0.0, lift: float = 0.0) -> Node3D:
	var model := load_model(relative_path)
	if model == null:
		return null
	var box := NatureKit._bounds(model)
	var holder := Node3D.new()
	holder.add_child(model)
	var longest := maxf(box.size.x, box.size.z)
	if longest > 0.001:
		var s := width / longest
		model.scale = Vector3.ONE * s
		var centre := box.position + box.size * 0.5
		model.position = Vector3(-centre.x * s, -box.position.y * s + lift, -centre.z * s)
	holder.position = pos
	holder.rotation.y = yaw
	parent.add_child(holder)
	return holder


## Floor tile scaled to a square of `size` metres, top face at `pos.y`.
static func place_tile(parent: Node3D, relative_path: String, pos: Vector3, size: float) -> Node3D:
	var model := load_model(relative_path)
	if model == null:
		return null
	var box := NatureKit._bounds(model)
	var holder := Node3D.new()
	holder.add_child(model)
	var longest := maxf(box.size.x, box.size.z)
	if longest > 0.001:
		var s := size / longest
		model.scale = Vector3.ONE * s
		var centre := box.position + box.size * 0.5
		model.position = Vector3(-centre.x * s, -box.position.y * s - box.size.y * s, -centre.z * s)
	holder.position = pos
	parent.add_child(holder)
	return holder


## Merge everything under the group by material.
static func finish(node: Node3D) -> void:
	NatureKit._flatten(node)


## Merge each direct child separately (use when children move independently, like ships).
static func finish_each(node: Node3D) -> void:
	for child in node.get_children():
		if child is Node3D:
			NatureKit._flatten(child as Node3D)
