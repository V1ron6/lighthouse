extends Node3D
## A prop that reacts to the weather's wind: a windsock that points downwind and lifts with the
## strength, or a wind turbine whose blades spin faster in gusts. Built from boxes.

const WeatherKit := preload("res://scripts/weather_kit.gd")

var kind := "sock"
var _head: Node3D
var _spin: Node3D
var _angle := 0.0


static func make(parent: Node3D, pos: Vector3, prop_kind: String) -> Node3D:
	var prop := Node3D.new()
	prop.set_script(load("res://scenes/base/wind_prop.gd"))
	prop.set("kind", prop_kind)
	prop.position = pos
	parent.add_child(prop)
	return prop


func _ready() -> void:
	if kind == "turbine":
		_build_turbine()
	else:
		_build_sock()


func _mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.7
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, glow: float = 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color, glow)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)


func _build_sock() -> void:
	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.12
	cyl.height = 7.0
	cyl.radial_segments = 6
	cyl.material = _mat(Color(0.13, 0.19, 0.28))
	pole.mesh = cyl
	pole.position = Vector3(0.0, 3.5, 0.0)
	add_child(pole)
	_head = Node3D.new()
	_head.position = Vector3(0.0, 6.9, 0.0)
	add_child(_head)
	for k in 5:
		var col := Color(1.0, 0.45, 0.1) if k % 2 == 0 else Color(0.95, 0.95, 0.95)
		var s := 0.9 - 0.14 * float(k)
		_box(_head, Vector3(0.45 + 0.8 * float(k), 0.0, 0.0), Vector3(0.8, s, s), col)


func _build_turbine() -> void:
	_box(self, Vector3(0.0, 11.0, 0.0), Vector3(0.7, 22.0, 0.7), Color(0.9, 0.92, 0.95))
	_head = Node3D.new()
	_head.position = Vector3(0.0, 22.4, 0.0)
	add_child(_head)
	_box(_head, Vector3.ZERO, Vector3(1.2, 1.2, 2.4), Color(0.9, 0.92, 0.95))
	_spin = Node3D.new()
	_spin.position = Vector3(0.0, 0.0, 1.4)
	_head.add_child(_spin)
	for k in 3:
		var arm := Node3D.new()
		arm.rotation.z = TAU * float(k) / 3.0
		_spin.add_child(arm)
		_box(arm, Vector3(0.0, 3.2, 0.0), Vector3(0.35, 6.4, 0.1), Color(0.95, 0.95, 0.98))


func _process(delta: float) -> void:
	var wind := WeatherKit.wind_dir
	var heading := atan2(wind.x, wind.y)
	if kind == "turbine":
		# Faces into the wind and spins with its strength.
		_head.rotation.y = lerp_angle(_head.rotation.y, heading + PI, minf(1.0, 0.5 * delta))
		_angle += delta * (0.4 + 0.9 * WeatherKit.wind_strength)
		_spin.rotation.z = _angle
	else:
		# The sock points downwind; in a calm it hangs, in a gale it flies level.
		var target := atan2(-wind.y, wind.x)
		_head.rotation.y = lerp_angle(_head.rotation.y, target, minf(1.0, 1.5 * delta))
		var lift := clampf((WeatherKit.wind_strength - 0.8) / 2.5, 0.0, 1.0)
		_head.rotation.z = lerpf(_head.rotation.z, -(1.0 - lift) * 1.2, minf(1.0, 2.0 * delta))
