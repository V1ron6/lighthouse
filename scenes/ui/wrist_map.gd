extends Node3D
## A map on the player's left wrist (Stage 78). The minimap is drawn into a small viewport that
## is shown on a screen strapped to the forearm, so on foot there is no map on the HUD: you
## look down at your arm. Child of the player's camera. M changes the zoom.

const MinimapScript := preload("res://scenes/ui/minimap.gd")
const Keybinds := preload("res://scripts/keybinds.gd")

var _view: SubViewport
var _map = null  # the minimap (untyped: it has its own properties)


func setup(proto) -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(210, 210)
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_map = MinimapScript.new()
	_map.colonies = proto.colonies
	_map.fence_centre = proto.fence_centre
	_map.fence_radius = proto.fence_radius
	_map.blocks = proto.blocks
	_map.traffic = proto.traffic
	_map.markers = proto.markers
	_view.add_child(_map)
	_map.scale = Vector2.ONE
	_map.anchor_left = 0.0
	_map.anchor_right = 0.0
	_map.anchor_top = 0.0
	_map.anchor_bottom = 0.0
	_map.offset_left = 0.0
	_map.offset_top = 0.0
	_map.offset_right = 210.0
	_map.offset_bottom = 238.0

	# Bracer plate and strap, then the screen.
	var plate := MeshInstance3D.new()
	var plate_mesh := BoxMesh.new()
	plate_mesh.size = Vector3(0.2, 0.2, 0.02)
	plate.mesh = plate_mesh
	plate.position.z = -0.014
	var plate_mat := StandardMaterial3D.new()
	plate_mat.albedo_color = Color(0.06, 0.08, 0.11)
	plate_mat.metallic = 0.5
	plate_mat.roughness = 0.5
	plate.material_override = plate_mat
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)
	var strap := MeshInstance3D.new()
	var strap_mesh := BoxMesh.new()
	strap_mesh.size = Vector3(0.09, 0.09, 0.4)
	strap.mesh = strap_mesh
	strap.position = Vector3(0.0, -0.02, 0.2)
	strap.material_override = plate_mat
	strap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strap)
	var screen := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.18)
	screen.mesh = quad
	var screen_mat := StandardMaterial3D.new()
	screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	screen_mat.albedo_texture = _view.get_texture()
	screen.material_override = screen_mat
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(screen)
	position = Vector3(-0.29, -0.25, -0.52)
	rotation_degrees = Vector3(-38.0, 26.0, 6.0)
	visible = false


## Turns the wrist map on (following `target`, normally the player) or off.
func set_active(on: bool, target: Node3D = null) -> void:
	visible = on
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_map.set_craft(target if on else null)


func _unhandled_input(event: InputEvent) -> void:
	if visible and Keybinds.hit(event, "map"):
		_map.cycle_zoom()
