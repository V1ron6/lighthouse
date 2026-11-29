extends Node3D
## Stage 14b preview: every code-built character on a turntable.
## Left/Right orbit, Up/Down zoom, buttons switch idle, walk, run and attack.
## Not part of the game; use it to judge the look before tuning.

const Kit := preload("res://scripts/character_kit.gd")

const SPEEDS := {"Idle": 0.0, "Walk": 3.0, "Run": 7.0}

var _rigs: Array[Node3D] = []
var _speed := 3.0
var _yaw := 0.0
var _distance := 14.0
var _height := 3.0
var _spin := true
var _camera: Camera3D
var _info: Label
var _triangles := 0


func _ready() -> void:
	_build_world()
	_build_cast()
	_build_camera()
	_build_ui()
	_triangles = Kit.triangles(self)


func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_LEFT):
		_yaw += 1.4 * delta
	if Input.is_key_pressed(KEY_RIGHT):
		_yaw -= 1.4 * delta
	if Input.is_key_pressed(KEY_UP):
		_distance = maxf(4.0, _distance - 8.0 * delta)
	if Input.is_key_pressed(KEY_DOWN):
		_distance = minf(40.0, _distance + 8.0 * delta)
	_place_camera()

	for rig in _rigs:
		var holder := rig.get_parent() as Node3D
		if _spin:
			holder.rotation.y += 0.6 * delta
		Kit.animate(rig, delta, _speed)

	var info := Engine.get_frames_per_second()
	_info.text = "FPS %d   draw calls %d   triangles (all characters) %d   speed %.0f\nLeft/Right orbit, Up/Down zoom" % [
		info, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		_triangles, _speed]


func _build_world() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.32, 0.58, 0.95)
	sky_material.sky_horizon_color = Color(0.72, 0.86, 1.0)
	sky_material.ground_horizon_color = Color(0.72, 0.86, 1.0)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.78, 0.95)
	env.ambient_light_energy = 0.6
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.light_energy = 1.1
	add_child(sun)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80.0, 80.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.45, 0.36)
	plane.material = material
	ground.mesh = plane
	add_child(ground)


func _build_cast() -> void:
	var body := Color(0.25, 0.55, 0.8)
	var glow := Color(0.3, 0.88, 1.0)
	var cast := [
		["Scout", Kit.scout(Color(0.75, 0.35, 0.4), Color(0.45, 0.5, 0.58), Color(1.0, 0.65, 0.2)), 0.0],
		["Soldier", Kit.soldier(Color(0.62, 0.3, 0.42), Color(0.4, 0.46, 0.56), Color(1.0, 0.35, 0.3)), 0.0],
		["Heavy", Kit.heavy(Color(0.62, 0.3, 0.42), Color(0.4, 0.46, 0.56), Color(1.0, 0.35, 0.3), Color(0.35, 0.2, 0.25)), 0.0],
		["Flyer", Kit.flyer(Color(0.55, 0.3, 0.5), Color(0.4, 0.46, 0.56), Color(0.6, 1.0, 0.4)), 2.2],
		["Comrade 1", Kit.comrade(body, glow, 0), 0.0],
		["Comrade 2", Kit.comrade(body.lerp(Color(0.8, 0.5, 0.2), 0.5), glow, 1), 0.0],
		["Comrade 3", Kit.comrade(body.lerp(Color(0.3, 0.7, 0.4), 0.5), glow, 2), 0.0],
	]
	for i in cast.size():
		var holder := Node3D.new()
		holder.position = Vector3(-9.0 + 3.0 * i, float(cast[i][2]), 0.0)
		add_child(holder)
		var rig: Node3D = cast[i][1]
		holder.add_child(rig)
		_rigs.append(rig)
		var label := Label3D.new()
		label.text = "%s\n%d tris" % [cast[i][0], Kit.triangles(rig)]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.006
		label.font_size = 36
		label.position = holder.position + Vector3(0.0, 3.2 + float(cast[i][2]), 0.0)
		add_child(label)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.far = 300.0
	add_child(_camera)
	_camera.make_current()
	_place_camera()


func _place_camera() -> void:
	var centre := Vector3(0.0, 1.2, 0.0)
	_camera.position = centre + Vector3(sin(_yaw), 0.0, cos(_yaw)) * _distance + Vector3(0.0, _height, 0.0)
	_camera.look_at(centre, Vector3.UP)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_info = Label.new()
	_info.position = Vector2(16.0, 12.0)
	_info.add_theme_font_size_override("font_size", 18)
	layer.add_child(_info)

	var bar := HBoxContainer.new()
	bar.position = Vector2(16.0, 640.0)
	bar.add_theme_constant_override("separation", 8)
	layer.add_child(bar)
	for key in SPEEDS:
		var button := Button.new()
		button.text = key
		button.pressed.connect(func(): _speed = SPEEDS[key])
		bar.add_child(button)
	var attack := Button.new()
	attack.text = "Attack"
	attack.pressed.connect(func():
		for rig in _rigs:
			Kit.attack(rig))
	bar.add_child(attack)
	var spin := Button.new()
	spin.text = "Turntable: on"
	spin.pressed.connect(func():
		_spin = not _spin
		spin.text = "Turntable: %s" % ("on" if _spin else "off"))
	bar.add_child(spin)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/levels/main.tscn"))
	bar.add_child(back)
