extends "res://scenes/vehicles/helicopter.gd"
## A starship from the starport. Flies like the helicopter (lifts straight up, hovers when you
## let go of the controls, tilts to fly) but looks like one of the Quaternius spaceships.
## The base scene sets `model_file` and `model_width` before adding it.

const ModelKit := preload("res://scripts/model_kit.gd")

var model_file := "Spaceship.fbx"
var model_width := 10.0


func _build_model() -> void:
	var ship := ModelKit.place_width(_model, "spaceships/fbx/" + model_file, Vector3(0.0, -GROUND_Y, 0.0), model_width, 0.0)
	if ship == null:
		# Model missing: a plain hull so the craft is still there.
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(model_width * 0.5, 1.4, model_width)
		mesh.mesh = box
		mesh.position = Vector3(0.0, 0.7 - GROUND_Y, 0.0)
		_model.add_child(mesh)
	else:
		ModelKit.finish_each(_model)
