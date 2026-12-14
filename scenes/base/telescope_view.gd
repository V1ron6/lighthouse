extends Node3D
## The telescope on the lighthouse rooftop: a real look out over the world from the top of the
## tower. Move the mouse to turn, scroll to zoom (up to 30x), Esc or E to step away. Colonies are
## the real thing: zoom in on one and its detailed town builds in front of you, lit windows,
## smoke, tower and all. No labels; you find them by looking.

const Keybinds := preload("res://scripts/keybinds.gd")

const FarColonies := preload("res://scenes/base/far_colonies.gd")
const TradeSim := preload("res://scripts/trade_sim.gd")
const RoadKit := preload("res://scenes/base/road_kit.gd")
const VegetationKit := preload("res://scripts/vegetation_kit.gd")
const WeatherKit := preload("res://scripts/weather_kit.gd")
const BirdKit := preload("res://scripts/bird_kit.gd")
const WS := preload("res://scripts/world_scale.gd")

const RETURN_SCENE := "res://scenes/interior/lighthouse_interior.tscn"
## The lamp gallery of the (3x) lighthouse.
const EYE := Vector3(0.0, 36.0, 0.0)
const FOV_WIDE := 62.0
const FOV_MIN := 2.0
const TURN := 0.0032

var _camera: Camera3D
var _colonies: Array = []
var _yaw := 0.0
var _pitch := -0.02
var _zoom := 1.0
var _label: Label
var _scope: ColorRect


func _ready() -> void:
	var world := WorldEnv.new()
	add_child(world)
	world.setup(GameManager.day_time, 0.0)
	world.fog_scale = 0.1
	_build_ground()
	_colonies = FarColonies.build(self, GameManager.fallen_colonies)
	var routes: Array = []
	for i in TradeSim.CONVOYS.size():
		if str(TradeSim.CONVOYS[i]["kind"]) != "plane":
			routes.append(TradeSim.route(i))
	RoadKit.build(self, routes, TradeSim.DEPOT_POS)
	var clear := [[Vector3(126, 0, -90), 128.0], [Vector3(126, 0, -300), 128.0], [Vector3(126, 0, -450), 110.0], [Vector3(-63, 0, 37.5), 51.0]]
	VegetationKit.build(self, Vector3(21, 0, 0), 132.0, clear, Quality.detail())
	var weather := WeatherKit.new()
	weather.world = world
	add_child(weather)
	add_child(BirdKit.new())
	_camera = Camera3D.new()
	_camera.position = EYE
	_camera.fov = FOV_WIDE
	_camera.far = 9000.0
	_camera.current = true
	add_child(_camera)
	_build_overlay()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_apply_view()


func _build_ground() -> void:
	var mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(20000.0, 1.0, 20000.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.36, 0.2)
	plane.material = mat
	mesh.mesh = plane
	mesh.position = Vector3(0.0, -0.5, 0.0)
	add_child(mesh)


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_scope = ColorRect.new()
	_scope.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float aspect = 1.777;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(aspect, 1.0);
	float r = length(p);
	float edge = smoothstep(0.43, 0.45, r);
	float ring = smoothstep(0.425, 0.43, r) * (1.0 - smoothstep(0.43, 0.436, r));
	float cross_h = step(abs(p.y), 0.0007) * step(r, 0.42) * step(0.02, r);
	float cross_v = step(abs(p.x), 0.0007) * step(r, 0.42) * step(0.02, r);
	vec3 col = vec3(0.0);
	float a = edge;
	a = max(a, ring * 0.6);
	a = max(a, (cross_h + cross_v) * 0.55);
	COLOR = vec4(col, a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_scope.material = mat
	layer.add_child(_scope)
	_label = Label.new()
	_label.position = Vector2(24.0, 20.0)
	_label.add_theme_font_size_override("font_size", 20)
	layer.add_child(_label)
	var hint := Label.new()
	hint.text = "Mouse: turn    Scroll: zoom    Esc / E: step away"
	hint.add_theme_font_size_override("font_size", 16)
	hint.modulate = Color(1, 1, 1, 0.7)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 24.0
	hint.offset_top = -40.0
	layer.add_child(hint)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var turn := TURN * (_camera.fov / FOV_WIDE) * 1.4 + 0.00004
		_yaw -= event.relative.x * turn
		_pitch = clampf(_pitch - event.relative.y * turn, -1.2, 1.2)
		_apply_view()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = minf(_zoom * 1.18, 30.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = maxf(_zoom / 1.18, 1.0)
		_apply_view()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or int(event.keycode) == Keybinds.key("use"):
			_leave()


func _apply_view() -> void:
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)
	_camera.fov = clampf(FOV_WIDE / _zoom, FOV_MIN, FOV_WIDE)
	var heading := fposmod(-rad_to_deg(_yaw), 360.0)
	_label.text = "Zoom %.0fx     Heading %03d deg" % [_zoom, int(heading)]
	var size := get_viewport().get_visible_rect().size
	(_scope.material as ShaderMaterial).set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))


func _process(_delta: float) -> void:
	# Zoomed in on a colony: build its detailed town as if you stood close to it.
	var eye := EYE
	if _zoom > 4.0:
		var look := -_camera.global_transform.basis.z
		var best := -1
		var best_dot := cos(deg_to_rad(10.0))
		for i in _colonies.size():
			var to: Vector3 = (_colonies[i]["pos"] as Vector3) - EYE
			var d := look.dot(to.normalized())
			if d > best_dot:
				best_dot = d
				best = i
		if best >= 0:
			eye = (_colonies[best]["pos"] as Vector3) + Vector3(300.0, 40.0, 0.0)
	FarColonies.update_lod(_colonies, eye)


func _leave() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(RETURN_SCENE)
