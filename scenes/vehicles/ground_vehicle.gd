extends "res://scenes/vehicles/aircraft.gd"
## Land vehicles: Buggy, Armoured car and Battle tank. They share boarding, damage, weapons,
## the chase camera and the pad logic with the aircraft (see aircraft.gd) but drive on the ground.
##
## Controls:  W accelerate   S brake, then reverse   F coast   A/D steer (needs speed)
##            Space fire (aim assist helps)   E when stopped near the base to get out.
## Vehicles stay on the ground, are pushed round the lighthouse, the hangar and the tower,
## and can drive all the way out to the colonies (press E near one to dock).

const DetailKit := preload("res://scripts/detail_kit.gd")
const TradeSim := preload("res://scripts/trade_sim.gd")
const WaterKit := preload("res://scripts/water_kit.gd")

const ACCEL_FACTOR := 0.4   ## of top speed per second
const BRAKE_RATE := 26.0
const COAST_DRAG := 5.0
const REVERSE_FACTOR := 0.35
const OBSTACLES := [
	# [centre x, centre z, radius]: the lighthouse and the control tower
	[0.0, 0.0, 6.3], [99.0, 30.0, 6.75],
]
const HANGAR_RECT := Rect2(1.5, 22.5, 82.5, 21.0)

var _wheels: Array[Node3D] = []
var _wheel_radius := 0.5
var _lean := 0.0
var _pitch_body := 0.0
var _prev_fwd := 0.0
var _turret: Node3D
var _inside_fence := true
var _last_dry := Vector2.INF
var _route := {}
const BOOST_SPEED := 1.45
const RAM_MIN_SPEED := 10.0
const SPLASH_RADIUS := 7.0
## Manned turret: the mouse swings it (armoured car, tank). Crouch key re-centres it.
var _gun_yaw := 0.0
var _boost := 1.0
var _boosting := false
var _ram_cd := {}
var _ram_kills := 0


func _build_model() -> void:
	var hull_color: Color = spec["hull_color"]
	var accent: Color = spec["accent"]
	match item_id:
		"armoured_car":
			_build_armoured_car(hull_color, accent)
		"battle_tank":
			_build_tank(hull_color, accent)
		_:
			_build_buggy(hull_color, accent)


# --- Models (all boxes and low-sided cylinders; the ground is at local y = -GROUND_Y) ---

var _mats: Dictionary = {}


func _m(color: Color, glow: float = 0.0, metallic: float = 0.3) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [color.to_html(true), glow, metallic]
	if _mats.has(key):
		return _mats[key]
	var material := StandardMaterial3D.new()
	_mats[key] = material
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.6
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


func _part(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = rot
	parent.add_child(instance)
	return instance


func _tube(parent: Node3D, radius: float, length: float, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, sides: int = 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = rot
	parent.add_child(instance)
	return instance


## A wheel that spins about the x axis: tyre, hub and one spoke so the spin is visible.
func _wheel(pos: Vector3, radius: float, width: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	_model.add_child(holder)
	_tube(holder, radius, width, Vector3.ZERO, _m(Color(0.07, 0.07, 0.08), 0.0, 0.0), Vector3(0, 0, PI * 0.5), 10)
	_tube(holder, radius * 0.5, width * 1.05, Vector3.ZERO, _m(Color(0.6, 0.62, 0.68), 0.0, 0.7), Vector3(0, 0, PI * 0.5), 8)
	_part(holder, Vector3(width * 1.1, radius * 1.5, radius * 0.18), Vector3.ZERO, _m(Color(0.3, 0.3, 0.34)))
	if radius >= 0.45:
		# Stage 116: tread blocks round the tyre (they show the spin) and a drilled brake disc.
		var tread := _m(Color(0.03, 0.03, 0.035), 0.0, 0.0)
		for lug in 8:
			var ang := TAU * float(lug) / 8.0
			_part(holder, Vector3(width * 1.04, radius * 0.16, radius * 0.34), Vector3(0.0, cos(ang) * radius, sin(ang) * radius), tread, Vector3(-ang, 0.0, 0.0))
		_tube(holder, radius * 0.4, width * 0.3, Vector3.ZERO, _m(Color(0.45, 0.46, 0.5), 0.0, 0.9), Vector3(0, 0, PI * 0.5), 12)
	_wheels.append(holder)
	_wheel_radius = radius


func _lights(front_z: float, y: float, half_width: float, accent: Color) -> void:
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.28, 0.2, 0.08), Vector3(side * half_width, y, front_z), _m(Color(1.0, 0.95, 0.8), 2.5))
		_part(_model, Vector3(0.28, 0.14, 0.08), Vector3(side * half_width, y, -front_z), _m(Color(1.0, 0.2, 0.15), 1.6))
	_part(_model, Vector3(half_width * 1.6, 0.05, 0.05), Vector3(0, y + 0.3, front_z), _m(accent, 1.8))


func _gun(parent: Node3D, pos: Vector3, length: float, radius: float, accent: Color) -> void:
	_tube(parent, radius, length, pos + Vector3(0, 0, -length * 0.5), _m(Color(0.15, 0.16, 0.2), 0.0, 0.7), Vector3(PI * 0.5, 0, 0), 8)
	_tube(parent, radius * 1.6, 0.14, pos + Vector3(0, 0, -length), _m(accent, 1.2), Vector3(PI * 0.5, 0, 0), 8)


func _build_buggy(hull_color: Color, accent: Color) -> void:
	var body := _m(hull_color)
	var dark := _m(Color(0.1, 0.11, 0.14), 0.0, 0.5)
	_part(_model, Vector3(1.7, 0.4, 3.6), Vector3(0, -0.1, 0.0), body)
	_part(_model, Vector3(1.5, 0.25, 1.2), Vector3(0, 0.15, -1.2), body, Vector3(0.18, 0, 0))
	_part(_model, Vector3(1.4, 0.18, 1.2), Vector3(0, 0.2, 1.2), dark)
	_part(_model, Vector3(1.2, 0.15, 0.9), Vector3(0, 0.05, 0.1), _m(Color(0.2, 0.2, 0.25)))
	# Roll cage.
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.08, 1.0, 0.08), Vector3(side * 0.7, 0.55, -0.3), dark, Vector3(0.15, 0, 0))
		_part(_model, Vector3(0.08, 1.0, 0.08), Vector3(side * 0.7, 0.55, 0.9), dark, Vector3(-0.15, 0, 0))
		_part(_model, Vector3(0.08, 0.08, 1.45), Vector3(side * 0.7, 1.05, 0.3), dark)
	_part(_model, Vector3(1.5, 0.08, 0.08), Vector3(0, 1.05, -0.2), dark)
	# Seat, spoiler and a roof gun.
	_part(_model, Vector3(0.9, 0.5, 0.2), Vector3(0, 0.55, 0.5), _m(Color(0.15, 0.15, 0.2), 0.0, 0.0))
	_part(_model, Vector3(1.6, 0.08, 0.4), Vector3(0, 0.95, 1.75), body)
	_part(_model, Vector3(0.08, 0.5, 0.3), Vector3(-0.6, 0.7, 1.7), dark)
	_part(_model, Vector3(0.08, 0.5, 0.3), Vector3(0.6, 0.7, 1.7), dark)
	_turret = Node3D.new()
	_turret.position = Vector3(0, 1.2, 0.2)
	_model.add_child(_turret)
	_part(_turret, Vector3(0.3, 0.25, 0.4), Vector3.ZERO, dark)
	_gun(_turret, Vector3(0, 0.05, -0.15), 1.1, 0.05, accent)
	for sx in [-0.95, 0.95]:
		_wheel(Vector3(sx, -0.25, -1.2), 0.45, 0.4)
		_wheel(Vector3(sx, -0.25, 1.2), 0.5, 0.45)
	_lights(-1.8, 0.2, 0.55, accent)
	_detail_buggy(body, dark, accent)
	_detail112("buggy")
	_detail116_buggy(hull_color, accent)


func _build_armoured_car(hull_color: Color, accent: Color) -> void:
	var body := _m(hull_color)
	var dark := _m(Color(0.1, 0.11, 0.14), 0.0, 0.5)
	_part(_model, Vector3(2.3, 0.9, 5.6), Vector3(0, 0.15, 0.0), body)
	_part(_model, Vector3(2.0, 0.5, 1.6), Vector3(0, 0.5, -1.9), body, Vector3(0.45, 0, 0))
	_part(_model, Vector3(2.1, 0.7, 2.6), Vector3(0, 0.95, 0.6), body)
	_part(_model, Vector3(1.8, 0.35, 0.06), Vector3(0, 1.05, -0.72), _m(accent.darkened(0.3), 1.0))
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.06, 0.9, 5.2), Vector3(side * 1.18, 0.15, 0.0), dark)
		_part(_model, Vector3(0.1, 0.2, 2.2), Vector3(side * 1.12, 1.0, 0.6), _m(accent, 0.8))
	# Turret ring and gun.
	_tube(_model, 0.8, 0.2, Vector3(0, 1.4, 0.6), dark, Vector3.ZERO, 10)
	_turret = Node3D.new()
	_turret.position = Vector3(0, 1.7, 0.6)
	_model.add_child(_turret)
	_part(_turret, Vector3(1.3, 0.5, 1.4), Vector3.ZERO, body)
	_part(_turret, Vector3(0.5, 0.3, 0.4), Vector3(0, 0.0, -0.8), dark)
	_gun(_turret, Vector3(0, 0.0, -0.9), 1.6, 0.09, accent)
	_part(_model, Vector3(0.05, 0.9, 0.05), Vector3(0.9, 1.4, 2.0), dark)
	for sx in [-1.2, 1.2]:
		_wheel(Vector3(sx, -0.1, -1.9), 0.55, 0.5)
		_wheel(Vector3(sx, -0.1, 0.0), 0.55, 0.5)
		_wheel(Vector3(sx, -0.1, 1.9), 0.55, 0.5)
	_lights(-2.8, 0.45, 0.8, accent)
	_detail_armoured(body, dark, accent)
	_detail112("armoured_car")


func _build_tank(hull_color: Color, accent: Color) -> void:
	var body := _m(hull_color)
	var dark := _m(Color(0.1, 0.11, 0.14), 0.0, 0.5)
	# Tracks: a long dark slab each side with road wheels along it.
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.8, 0.8, 5.6), Vector3(side * 1.45, -0.05, 0.0), dark)
		_part(_model, Vector3(0.8, 0.6, 1.4), Vector3(side * 1.45, 0.0, -3.0), dark, Vector3(0.5, 0, 0))
		_part(_model, Vector3(0.9, 0.12, 5.4), Vector3(side * 1.45, 0.4, 0.0), body)
		for k in 5:
			_wheel(Vector3(side * 1.45, -0.2, -2.2 + 1.1 * float(k)), 0.38, 0.6)
	# Hull and turret.
	_part(_model, Vector3(2.2, 0.8, 5.8), Vector3(0, 0.15, 0.0), body)
	_part(_model, Vector3(2.0, 0.4, 1.8), Vector3(0, 0.45, -2.5), body, Vector3(0.4, 0, 0))
	_part(_model, Vector3(1.8, 0.1, 5.0), Vector3(0, 0.6, 0.3), _m(accent.darkened(0.4), 0.6))
	_turret = Node3D.new()
	_turret.position = Vector3(0, 1.0, 0.4)
	_model.add_child(_turret)
	_part(_turret, Vector3(2.0, 0.8, 2.4), Vector3.ZERO, body)
	_part(_turret, Vector3(1.6, 0.5, 1.0), Vector3(0, 0.1, -1.4), body, Vector3(0.3, 0, 0))
	_part(_turret, Vector3(0.6, 0.35, 0.8), Vector3(0.6, 0.6, 0.4), dark)
	_part(_turret, Vector3(0.06, 0.9, 0.06), Vector3(-0.7, 0.9, 1.0), dark)
	_gun(_turret, Vector3(0, 0.1, -1.7), 3.4, 0.13, accent)
	_part(_turret, Vector3(0.5, 0.06, 0.06), Vector3(0, 0.15, -1.5), _m(accent, 1.5))
	_lights(-3.0, 0.2, 0.7, accent)
	_detail_tank(body, dark, accent)
	_detail112("battle_tank")


# --- Extra detail (stage 70): every vehicle carries fittings, markings and stowage ---

## Rows of small bolt heads along an edge.
func _bolts(parent: Node3D, from: Vector3, to: Vector3, count: int, size: float, material: Material) -> void:
	for i in count:
		var t := float(i) / maxf(1.0, float(count - 1))
		_part(parent, Vector3(size, size, size), from.lerp(to, t), material)


func _jerrycan(pos: Vector3, color: Color) -> void:
	_part(_model, Vector3(0.28, 0.38, 0.16), pos, _m(color, 0.0, 0.2))
	_part(_model, Vector3(0.1, 0.08, 0.1), pos + Vector3(-0.06, 0.22, 0.0), _m(Color(0.1, 0.1, 0.1)))
	_part(_model, Vector3(0.18, 0.04, 0.17), pos + Vector3(0.0, 0.1, 0.0), _m(color.darkened(0.3), 0.0, 0.2))


func _whip(pos: Vector3, height: float, flag: Color) -> void:
	_tube(_model, 0.015, height, pos + Vector3(0.0, height * 0.5, 0.0), _m(Color(0.1, 0.1, 0.12)), Vector3.ZERO, 5)
	_part(_model, Vector3(0.02, 0.14, 0.24), pos + Vector3(0.0, height - 0.1, 0.13), _m(flag, 0.8))
	_part(_model, Vector3(0.05, 0.05, 0.05), pos + Vector3(0.0, height + 0.02, 0.0), _m(Color(1.0, 0.2, 0.15), 3.0))


func _exhaust(pos: Vector3, radius: float, length: float) -> void:
	_tube(_model, radius, length, pos, _m(Color(0.3, 0.3, 0.34), 0.0, 0.8), Vector3(PI * 0.5, 0, 0), 8)
	_tube(_model, radius * 0.7, 0.05, pos + Vector3(0.0, 0.0, length * 0.5), _m(Color(0.02, 0.02, 0.02)), Vector3(PI * 0.5, 0, 0), 8)


func _detail_buggy(body: Material, dark: Material, accent: Color) -> void:
	var metal := _m(Color(0.35, 0.37, 0.42), 0.0, 0.8)
	var rubber := _m(Color(0.06, 0.06, 0.07), 0.0, 0.0)
	var stripe := _m(accent, 0.7)
	# Fender arches over each wheel and a bull bar with a winch.
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.5, 0.08, 1.1), Vector3(side * 0.95, 0.12, -1.2), body, Vector3(0.0, 0.0, side * 0.1))
		_part(_model, Vector3(0.55, 0.08, 1.2), Vector3(side * 0.98, 0.14, 1.2), body, Vector3(0.0, 0.0, side * 0.1))
		_part(_model, Vector3(0.06, 0.06, 0.9), Vector3(side * 0.5, -0.3, -1.2), metal, Vector3(0.0, 0.0, 0.0))
		# Suspension arms and dampers.
		_part(_model, Vector3(0.5, 0.06, 0.06), Vector3(side * 0.72, -0.25, -1.2), metal, Vector3(0.0, 0.0, side * 0.12))
		_part(_model, Vector3(0.5, 0.06, 0.06), Vector3(side * 0.72, -0.25, 1.2), metal, Vector3(0.0, 0.0, side * 0.12))
		_tube(_model, 0.04, 0.5, Vector3(side * 0.78, 0.0, -1.2), _m(Color(0.9, 0.5, 0.1), 0.4), Vector3(0.0, 0.0, side * 0.35), 6)
		_tube(_model, 0.04, 0.5, Vector3(side * 0.78, 0.0, 1.2), _m(Color(0.9, 0.5, 0.1), 0.4), Vector3(0.0, 0.0, side * 0.35), 6)
		# Side stripe, door outline and a step bar.
		_part(_model, Vector3(0.02, 0.1, 2.6), Vector3(side * 0.86, 0.05, 0.1), stripe)
		_part(_model, Vector3(0.02, 0.3, 0.02), Vector3(side * 0.86, 0.15, -0.5), rubber)
		_part(_model, Vector3(0.02, 0.3, 0.02), Vector3(side * 0.86, 0.15, 0.7), rubber)
		_part(_model, Vector3(0.1, 0.05, 1.8), Vector3(side * 0.92, -0.25, 0.1), metal)
		# Mirror on a stalk.
		_part(_model, Vector3(0.04, 0.04, 0.2), Vector3(side * 0.82, 0.7, -0.5), metal)
		_part(_model, Vector3(0.14, 0.1, 0.03), Vector3(side * 0.9, 0.74, -0.62), _m(Color(0.6, 0.8, 0.9), 0.6))
		# Light bar posts.
		_part(_model, Vector3(0.05, 0.2, 0.05), Vector3(side * 0.5, 1.15, -0.2), dark)
	_part(_model, Vector3(1.2, 0.12, 0.14), Vector3(0, 1.28, -0.2), _m(Color(1.0, 0.95, 0.8), 2.4))
	for k in 4:
		_part(_model, Vector3(0.06, 0.1, 0.16), Vector3(-0.45 + 0.3 * float(k), 1.28, -0.28), _m(Color(1.0, 0.5, 0.1) if k % 2 == 0 else Color(0.2, 0.7, 1.0), 2.2))
	_part(_model, Vector3(1.6, 0.08, 0.08), Vector3(0, 0.0, -1.95), metal)
	_part(_model, Vector3(0.08, 0.5, 0.08), Vector3(-0.5, 0.2, -1.92), metal)
	_part(_model, Vector3(0.08, 0.5, 0.08), Vector3(0.5, 0.2, -1.92), metal)
	_part(_model, Vector3(0.4, 0.22, 0.2), Vector3(0, -0.05, -1.88), _m(Color(0.9, 0.5, 0.1), 0.3))
	_tube(_model, 0.06, 0.34, Vector3(0, -0.05, -1.78), metal, Vector3(0.0, 0.0, PI * 0.5), 8)
	# Dashboard, steering wheel and a pilot's helmet.
	_part(_model, Vector3(1.1, 0.2, 0.2), Vector3(0, 0.3, -0.45), dark, Vector3(-0.3, 0.0, 0.0))
	_tube(_model, 0.17, 0.04, Vector3(0.0, 0.5, -0.3), rubber, Vector3(0.9, 0.0, 0.0), 10)
	_part(_model, Vector3(0.24, 0.3, 0.22), Vector3(0.0, 0.68, 0.25), _m(Color(0.25, 0.3, 0.4)))
	_part(_model, Vector3(0.22, 0.2, 0.22), Vector3(0.0, 0.92, 0.25), _m(accent, 0.2, 0.6))
	_part(_model, Vector3(0.2, 0.08, 0.04), Vector3(0.0, 0.93, 0.13), _m(Color(0.1, 0.2, 0.3), 0.8))
	# Spare tyre and jerrycans on the tail, twin exhaust, tow hook, plate.
	_tube(_model, 0.4, 0.22, Vector3(0.0, 0.5, 2.0), rubber, Vector3(PI * 0.5, 0.0, 0.0), 12)
	_tube(_model, 0.2, 0.24, Vector3(0.0, 0.5, 2.0), metal, Vector3(PI * 0.5, 0.0, 0.0), 8)
	_jerrycan(Vector3(-0.62, 0.3, 1.8), Color(0.75, 0.2, 0.15))
	_jerrycan(Vector3(0.62, 0.3, 1.8), Color(0.2, 0.5, 0.25))
	_exhaust(Vector3(-0.25, -0.15, 1.95), 0.07, 0.3)
	_exhaust(Vector3(0.25, -0.15, 1.95), 0.07, 0.3)
	_part(_model, Vector3(0.1, 0.1, 0.2), Vector3(0.0, -0.1, 1.9), metal)
	_part(_model, Vector3(0.35, 0.12, 0.02), Vector3(0.0, 0.1, 1.82), _m(Color(0.95, 0.95, 0.9), 0.4))
	_whip(Vector3(-0.78, 0.9, 1.2), 1.6, accent)
	# Skid plate and a hazard-yellow nose stripe.
	_part(_model, Vector3(1.3, 0.05, 2.4), Vector3(0, -0.34, 0.0), metal)
	_part(_model, Vector3(1.5, 0.04, 0.3), Vector3(0, 0.3, -1.45), _m(Color(0.95, 0.75, 0.1), 0.4), Vector3(0.18, 0, 0))


func _detail_armoured(_body: Material, dark: Material, accent: Color) -> void:
	var metal := _m(Color(0.35, 0.37, 0.42), 0.0, 0.8)
	var plate := _m(Color(0.2, 0.22, 0.27), 0.0, 0.6)
	var bolt := _m(Color(0.5, 0.52, 0.56), 0.0, 0.8)
	var glass := _m(Color(0.1, 0.35, 0.45), 1.0)
	# Add-on armour slabs along the sides with bolt rows and vision slits.
	for side in [-1.0, 1.0]:
		for k in 3:
			var z := -1.6 + 1.9 * float(k)
			_part(_model, Vector3(0.08, 0.55, 1.6), Vector3(side * 1.22, 0.35, z), plate)
			_bolts(_model, Vector3(side * 1.27, 0.58, z - 0.65), Vector3(side * 1.27, 0.58, z + 0.65), 4, 0.08, bolt)
			_bolts(_model, Vector3(side * 1.27, 0.12, z - 0.65), Vector3(side * 1.27, 0.12, z + 0.65), 4, 0.08, bolt)
		_part(_model, Vector3(0.04, 0.12, 0.6), Vector3(side * 1.06, 1.1, -0.1), glass)
		_part(_model, Vector3(0.04, 0.12, 0.6), Vector3(side * 1.06, 1.1, 1.2), glass)
		# Side skirt, mud flaps and a handrail.
		_part(_model, Vector3(0.08, 0.3, 4.4), Vector3(side * 1.25, -0.3, 0.0), plate)
		_part(_model, Vector3(0.5, 0.35, 0.04), Vector3(side * 1.2, -0.25, 2.5), _m(Color(0.07, 0.07, 0.08), 0.0, 0.0))
		_tube(_model, 0.03, 1.6, Vector3(side * 1.0, 1.35, 0.7), metal, Vector3(PI * 0.5, 0, 0), 5)
		# Wing mirror.
		_part(_model, Vector3(0.05, 0.05, 0.25), Vector3(side * 1.18, 1.4, -0.6), metal)
		_part(_model, Vector3(0.18, 0.2, 0.04), Vector3(side * 1.28, 1.42, -0.75), plate)
	# Front: winch bumper, tow shackles, headlight cages, grille slats.
	_part(_model, Vector3(2.4, 0.3, 0.35), Vector3(0, -0.15, -2.95), plate)
	_tube(_model, 0.12, 0.5, Vector3(0, -0.12, -3.1), metal, Vector3(0, 0, PI * 0.5), 8)
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.1, 0.18, 0.1), Vector3(side * 0.8, -0.1, -3.15), _m(Color(0.9, 0.7, 0.1)))
		_part(_model, Vector3(0.36, 0.3, 0.06), Vector3(side * 0.8, 0.45, -2.88), plate)
	for k in 5:
		_part(_model, Vector3(1.1, 0.03, 0.04), Vector3(0, 0.1 + 0.07 * float(k), -2.52 - 0.12 * float(k) * 0.5), dark)
	_part(_model, Vector3(0.5, 0.1, 0.05), Vector3(0.0, 0.3, -2.6), _m(accent, 1.2))
	# Roof: commander cupola with a machine gun, searchlight, antennas, hatches.
	_tube(_model, 0.35, 0.2, Vector3(0.5, 1.5, 1.7), plate, Vector3.ZERO, 10)
	_tube(_model, 0.28, 0.08, Vector3(0.5, 1.64, 1.7), _m(Color(0.15, 0.17, 0.2)), Vector3.ZERO, 10)
	_part(_model, Vector3(0.08, 0.1, 0.7), Vector3(0.5, 1.75, 1.35), metal)
	_part(_model, Vector3(0.1, 0.12, 0.25), Vector3(0.5, 1.7, 1.78), plate)
	_part(_model, Vector3(0.5, 0.06, 0.5), Vector3(-0.55, 1.33, 1.6), _m(Color(0.25, 0.28, 0.32)))
	_bolts(_model, Vector3(-0.75, 1.37, 1.4), Vector3(-0.35, 1.37, 1.8), 3, 0.07, bolt)
	_part(_model, Vector3(0.3, 0.25, 0.3), Vector3(-0.6, 1.5, -0.1), plate)
	_part(_model, Vector3(0.2, 0.18, 0.04), Vector3(-0.6, 1.5, -0.27), _m(Color(1.0, 0.95, 0.8), 2.4))
	_whip(Vector3(0.9, 1.3, 2.0), 1.8, accent)
	_whip(Vector3(-0.9, 1.3, 2.0), 1.5, Color(0.9, 0.9, 0.9))
	# Turret: smoke dischargers, sight, mantlet, side stowage.
	for side in [-1.0, 1.0]:
		for k in 3:
			_tube(_turret, 0.05, 0.28, Vector3(side * 0.7, 0.1, -0.2 + 0.18 * float(k)), dark, Vector3(0.0, 0.0, side * -0.5), 6)
	_part(_turret, Vector3(0.4, 0.25, 0.3), Vector3(0.0, 0.4, 0.2), plate)
	_part(_turret, Vector3(0.28, 0.12, 0.04), Vector3(0.0, 0.42, 0.04), glass)
	_part(_turret, Vector3(0.9, 0.4, 0.12), Vector3(0.0, 0.0, -0.75), plate)
	_part(_turret, Vector3(0.5, 0.3, 0.3), Vector3(0.0, 0.0, 0.85), plate)
	_tube(_turret, 0.04, 0.9, Vector3(0.0, 0.0, -1.4), metal, Vector3(PI * 0.5, 0, 0), 6)
	# Tail: spare wheel, stowage lockers, exhaust, plate, tail lamps' guards.
	_tube(_model, 0.5, 0.3, Vector3(0.0, 0.7, 2.9), _m(Color(0.06, 0.06, 0.07), 0.0, 0.0), Vector3(PI * 0.5, 0, 0), 12)
	_tube(_model, 0.25, 0.32, Vector3(0.0, 0.7, 2.9), metal, Vector3(PI * 0.5, 0, 0), 8)
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.7, 0.5, 0.4), Vector3(side * 0.75, 0.2, 2.95), plate)
		_exhaust(Vector3(side * 1.0, -0.2, 2.9), 0.09, 0.4)
	_part(_model, Vector3(0.4, 0.14, 0.02), Vector3(0.0, 0.0, 3.2), _m(Color(0.95, 0.95, 0.9), 0.4))
	_jerrycan(Vector3(-0.9, 1.45, 2.5), Color(0.2, 0.45, 0.3))
	_jerrycan(Vector3(0.9, 1.45, 2.5), Color(0.2, 0.45, 0.3))
	# Hull number and unit stripe.
	_part(_model, Vector3(0.02, 0.2, 1.2), Vector3(1.28, 0.75, 0.5), _m(accent, 0.8))
	_part(_model, Vector3(0.02, 0.2, 1.2), Vector3(-1.28, 0.75, 0.5), _m(accent, 0.8))


func _detail_tank(body: Material, dark: Material, accent: Color) -> void:
	var metal := _m(Color(0.35, 0.37, 0.42), 0.0, 0.8)
	var plate := _m(Color(0.2, 0.22, 0.27), 0.0, 0.6)
	var bolt := _m(Color(0.5, 0.52, 0.56), 0.0, 0.8)
	var glass := _m(Color(0.1, 0.35, 0.45), 1.0)
	var rubber := _m(Color(0.06, 0.06, 0.07), 0.0, 0.0)
	for side in [-1.0, 1.0]:
		var tx: float = side * 1.45
		# Track links: ridges across the track, sprocket at the back, idler at the front,
		# return rollers on top and a fender with a mud flap.
		for k in 16:
			var z := -2.7 + 0.36 * float(k)
			_part(_model, Vector3(0.84, 0.05, 0.12), Vector3(tx, 0.38, z), rubber)
			_part(_model, Vector3(0.84, 0.05, 0.12), Vector3(tx, -0.45, z), rubber)
		_tube(_model, 0.5, 0.7, Vector3(tx, -0.05, 2.8), plate, Vector3(0, 0, PI * 0.5), 10)
		_tube(_model, 0.28, 0.76, Vector3(tx, -0.05, 2.8), metal, Vector3(0, 0, PI * 0.5), 8)
		_tube(_model, 0.4, 0.7, Vector3(tx, 0.0, -2.9), plate, Vector3(0, 0, PI * 0.5), 10)
		_tube(_model, 0.22, 0.76, Vector3(tx, 0.0, -2.9), metal, Vector3(0, 0, PI * 0.5), 8)
		for k in 3:
			_tube(_model, 0.12, 0.6, Vector3(tx, 0.32, -1.6 + 1.6 * float(k)), metal, Vector3(0, 0, PI * 0.5), 6)
		_part(_model, Vector3(1.0, 0.06, 5.6), Vector3(side * 1.5, 0.55, 0.0), body)
		_part(_model, Vector3(1.0, 0.3, 0.05), Vector3(side * 1.5, 0.4, -2.85), rubber)
		_bolts(_model, Vector3(side * 1.9, 0.6, -2.6), Vector3(side * 1.9, 0.6, 2.6), 9, 0.07, bolt)
		# Skirt plates over the road wheels, unit stripe, towing cable.
		_part(_model, Vector3(0.06, 0.45, 1.2), Vector3(side * 1.9, 0.15, -1.9), plate)
		_part(_model, Vector3(0.06, 0.45, 1.2), Vector3(side * 1.9, 0.15, -0.5), plate)
		_part(_model, Vector3(0.06, 0.45, 1.2), Vector3(side * 1.9, 0.15, 0.9), plate)
		_part(_model, Vector3(0.02, 0.08, 1.0), Vector3(side * 1.94, 0.15, 0.9), _m(accent, 0.9))
		_tube(_model, 0.04, 4.4, Vector3(side * 1.1, 0.74, 0.5), _m(Color(0.3, 0.3, 0.34), 0.0, 0.8), Vector3(PI * 0.5, 0, 0), 5)
	# Glacis: reactive armour blocks in a grid, driver's hatch and periscopes.
	for ix in 4:
		for iz in 2:
			_part(_model, Vector3(0.38, 0.1, 0.38), Vector3(-0.66 + 0.44 * float(ix), 0.62 - 0.12 * float(iz), -2.1 - 0.4 * float(iz)), plate, Vector3(0.4, 0, 0))
	_part(_model, Vector3(0.6, 0.14, 0.6), Vector3(0.0, 0.88, -1.7), plate)
	for k in 3:
		_part(_model, Vector3(0.14, 0.08, 0.05), Vector3(-0.2 + 0.2 * float(k), 0.92, -2.0), glass)
	# Engine deck: grille slats, exhaust stacks, tow shackles.
	for k in 7:
		_part(_model, Vector3(1.2, 0.04, 0.08), Vector3(0.0, 0.64, 1.7 + 0.2 * float(k)), dark)
	_part(_model, Vector3(1.4, 0.1, 1.6), Vector3(0.0, 0.58, 2.2), plate)
	for side in [-1.0, 1.0]:
		_exhaust(Vector3(side * 0.7, 0.45, 3.05), 0.12, 0.4)
		_part(_model, Vector3(0.12, 0.2, 0.1), Vector3(side * 0.7, 0.2, -3.05), _m(Color(0.9, 0.7, 0.1)))
	# Rear stowage rack with fuel drums and a spare track.
	_part(_model, Vector3(1.8, 0.08, 0.6), Vector3(0.0, 0.62, 3.0), metal)
	for k in 2:
		_tube(_model, 0.2, 0.5, Vector3(-0.45 + 0.9 * float(k), 0.95, 3.0), _m(Color(0.2, 0.35, 0.55) if k == 0 else Color(0.75, 0.3, 0.15), 0.0, 0.4), Vector3.ZERO, 10)
	# Turret: bustle, cupola, loader's gun, smoke dischargers, sights, mantlet, antenna.
	_part(_turret, Vector3(1.8, 0.7, 0.9), Vector3(0.0, 0.0, 1.55), body)
	_part(_turret, Vector3(1.6, 0.1, 0.8), Vector3(0.0, 0.4, 1.55), plate)
	_bolts(_turret, Vector3(-0.7, 0.47, 1.2), Vector3(0.7, 0.47, 1.2), 6, 0.07, bolt)
	_tube(_turret, 0.38, 0.22, Vector3(-0.55, 0.5, 0.5), plate, Vector3.ZERO, 10)
	_tube(_turret, 0.3, 0.06, Vector3(-0.55, 0.63, 0.5), _m(Color(0.12, 0.14, 0.18)), Vector3.ZERO, 10)
	_part(_turret, Vector3(0.07, 0.07, 0.6), Vector3(-0.55, 0.78, 0.2), metal)
	for side in [-1.0, 1.0]:
		for k in 4:
			_tube(_turret, 0.06, 0.3, Vector3(side * 1.05, 0.18, -0.5 + 0.2 * float(k)), dark, Vector3(0.0, 0.0, side * -0.6), 6)
		_part(_turret, Vector3(0.06, 0.35, 0.9), Vector3(side * 1.03, -0.1, 0.5), plate)
	_part(_turret, Vector3(0.4, 0.3, 0.4), Vector3(0.6, 0.45, 0.4), plate)
	_part(_turret, Vector3(0.3, 0.14, 0.04), Vector3(0.6, 0.48, 0.18), glass)
	_part(_turret, Vector3(1.3, 0.6, 0.2), Vector3(0.0, 0.0, -1.55), plate)
	_tube(_turret, 0.18, 0.3, Vector3(0.0, 0.1, -2.2), dark, Vector3(PI * 0.5, 0, 0), 8)
	_tube(_turret, 0.17, 0.5, Vector3(0.0, 0.1, -3.35), metal, Vector3(PI * 0.5, 0, 0), 8)
	_tube(_turret, 0.22, 0.2, Vector3(0.0, 0.1, -3.55), _m(accent, 1.0), Vector3(PI * 0.5, 0, 0), 8)
	# Whip antennas on the bustle.
	_tube(_turret, 0.015, 2.2, Vector3(0.8, 1.3, 1.8), _m(Color(0.1, 0.1, 0.12)), Vector3.ZERO, 5)
	_part(_turret, Vector3(0.05, 0.05, 0.05), Vector3(0.8, 2.4, 1.8), _m(Color(1.0, 0.2, 0.15), 3.0))
	# Headlights with guards and a hull number stripe.
	for side in [-1.0, 1.0]:
		_part(_model, Vector3(0.3, 0.2, 0.1), Vector3(side * 0.9, 0.5, -3.1), plate)
		_part(_model, Vector3(0.02, 0.14, 1.4), Vector3(side * 1.12, 0.7, 0.5), _m(accent, 0.9))


# --- Gunner seat, boost and ramming ---

func _manual_gun() -> bool:
	return item_id == "armoured_car" or item_id == "battle_tank"


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if not active or not _manual_gun():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_gun_yaw = wrapf(_gun_yaw - motion.relative.x * 0.003, -PI, PI)
	elif Keybinds.hit(event, "crouch"):
		_gun_yaw = 0.0


func _fire_dir() -> Vector3:
	var forward := -global_transform.basis.z
	if _manual_gun() and active:
		return forward.rotated(Vector3.UP, _gun_yaw)
	return forward


## Shell burst: the tank's round hurts everything near where it lands.
func _fire(forward: Vector3) -> void:
	super._fire(forward)
	if item_id != "battle_tank":
		return
	Fx.burst(self, _last_end, Color(1.0, 0.6, 0.25), 14, 5.0)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var node := enemy as Node3D
		if node != null and node.has_method("take_hit") and node.global_position.distance_to(_last_end) < SPLASH_RADIUS:
			node.take_hit(int(int(spec["cannon"]) * 0.5))


## Run aliens down. Faster means harder; the heavy cars shrug it off, the buggy feels it.
func _ram(delta: float) -> void:
	for key in _ram_cd.keys():
		_ram_cd[key] = float(_ram_cd[key]) - delta
		if float(_ram_cd[key]) <= 0.0:
			_ram_cd.erase(key)
	var speed := vel.dot(-global_transform.basis.z)
	if speed < RAM_MIN_SPEED:
		return
	var reach := 3.0 * _k
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var node := enemy as Node3D
		if node == null or not node.has_method("take_hit") or _ram_cd.has(node.get_instance_id()):
			continue
		var rel := to_local(node.global_position)
		if rel.z > 1.0 or rel.z < -reach or absf(rel.x) > 1.6 * _k:
			continue
		_ram_cd[node.get_instance_id()] = 0.6
		var weight := 1.0 if item_id == "buggy" else (1.6 if item_id == "armoured_car" else 2.4)
		node.take_hit(int(speed * 1.8 * weight))
		_ram_kills += 1
		EventBus.hit_landed.emit()
		Fx.burst(self, node.global_position + Vector3(0.0, 0.6, 0.0), Color(0.6, 1.0, 0.7), 8, 3.0)
		Sfx.play("slam", -8.0)
		if item_id == "buggy":
			take_damage(3)


# --- Driving ---

func _begin_launch() -> void:
	rotation = Vector3.ZERO
	global_position = home_pad + Vector3(0.0, GROUND_Y, 0.0)
	vel = Vector3.ZERO
	throttle = 0.0
	phase = "flying"
	var fence = get_tree().get_first_node_in_group("fence")
	if fence != null:
		_inside_fence = Vector2(global_position.x - fence.centre.x, global_position.z - fence.centre.z).length() < fence.radius


var _steer := 0.0


## On a gamepad the left stick drives: up is gas, down is brake and reverse, sideways steers.
func _read_input() -> Dictionary:
	var input := super._read_input()
	if touch != null:
		input["throttle"] = clampf(float(input["throttle"]) + maxf(0.0, -touch.move_vector.y), -1.0, 1.0)
		if touch.move_vector.y > 0.3:
			input["brake"] = true
		input["pitch"] = 0.0
	return input


func _flight_step(delta: float, input: Dictionary) -> void:
	var top := float(spec["speed"])
	var forward := -global_transform.basis.z
	var speed := vel.dot(forward)
	# In a ford the car is bogged down: the deeper the water, the slower it can go.
	var wet := WaterKit.car_factor(global_position.x, global_position.z, global_position.y)
	if wet < 1.0:
		var crawl := top * wet
		speed = move_toward(speed, clampf(speed, -crawl, crawl), 40.0 * delta)
		top = crawl
	var gas := float(input["throttle"])
	_boosting = Keybinds.held("sprint") and _boost > 0.05 and gas > 0.0 and not bool(input["brake"])
	if _boosting:
		_boost = maxf(0.0, _boost - 0.35 * delta)
		top *= BOOST_SPEED
	else:
		_boost = minf(1.0, _boost + 0.12 * delta)
	if bool(input["brake"]):
		if speed > 0.5:
			speed = maxf(0.0, speed - BRAKE_RATE * delta)
		else:
			speed = maxf(-top * REVERSE_FACTOR, speed - top * ACCEL_FACTOR * 0.6 * delta)
	elif gas > 0.0:
		if speed > top:
			speed = move_toward(speed, top, 14.0 * delta)
		else:
			speed = minf(top, speed + top * ACCEL_FACTOR * gas * (2.0 if _boosting else 1.0) * delta)
	else:
		speed = move_toward(speed, 0.0, COAST_DRAG * delta)
	throttle = clampf(absf(speed) / top, 0.0, 1.0)
	# Steering needs speed; reversing flips it like a real car.
	# The wheel eases toward the key (and back to centre), and turns less at speed.
	var wanted := float(input["roll"])
	var rate := 2.2 if absf(wanted) > 0.01 else 4.0
	_steer = move_toward(_steer, wanted, rate * delta)
	var steer := _steer
	var grip := clampf(absf(speed) / (top * 0.25), 0.0, 1.0)
	var at_speed := lerpf(1.0, 0.45, clampf(absf(speed) / top, 0.0, 1.0))
	rotate_y(-steer * float(spec.get("turn", 1.7)) * grip * at_speed * signf(speed) * delta)
	_lean = lerpf(_lean, -steer * grip * 0.06, minf(1.0, 6.0 * delta))
	forward = -global_transform.basis.z
	vel = forward * speed


func _after_move(delta: float) -> void:
	# Ride the road: raised asphalt, the depot apron, colony ramps and platforms.
	# Bridges: the deck (and its ramps) is the ground; the river underneath does not matter.
	var deck := WaterKit.deck_height(global_position.x, global_position.z)
	var ground := deck if deck > -100.0 else TradeSim.surface_height(global_position.x, global_position.z) - WaterKit.depth_at(global_position.x, global_position.z)
	global_position.y = lerpf(global_position.y, GROUND_Y + ground, minf(1.0, 12.0 * delta))
	vel.y = 0.0
	# Walk round the lighthouse, the tower and the hangar.
	var p := Vector2(global_position.x, global_position.z)
	for o in OBSTACLES:
		var centre := Vector2(float(o[0]), float(o[1]))
		var radius := float(o[2])
		var away := p - centre
		if away.length() < radius:
			p = centre + (away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * radius
			vel *= 0.6
	if HANGAR_RECT.has_point(p):
		var left := p.x - HANGAR_RECT.position.x
		var right := HANGAR_RECT.end.x - p.x
		var top := p.y - HANGAR_RECT.position.y
		var bottom := HANGAR_RECT.end.y - p.y
		var least := minf(minf(left, right), minf(top, bottom))
		if least == left:
			p.x = HANGAR_RECT.position.x
		elif least == right:
			p.x = HANGAR_RECT.end.x
		elif least == top:
			p.y = HANGAR_RECT.position.y
		else:
			p.y = HANGAR_RECT.end.y
		vel *= 0.6
	# The perimeter fence is solid unless a segment is broken or the gate is open.
	var fence = get_tree().get_first_node_in_group("fence")
	if fence != null:
		var centre := Vector2(fence.centre.x, fence.centre.z)
		var rel := p - centre
		var r := rel.length()
		if absf(r - fence.radius) < 1.8 and fence.solid_at(Vector3(p.x, 0.0, p.y)):
			var keep: float = float(fence.radius) - 2.0 if _inside_fence else float(fence.radius) + 2.0
			p = centre + rel.normalized() * keep
			vel *= 0.4
		elif absf(r - fence.radius) >= 1.8:
			_inside_fence = r < fence.radius
	global_position.x = p.x
	global_position.z = p.y
	# Deep water stops a car at the bank.
	if WaterKit.water_depth(p.x, p.y, global_position.y) > WaterKit.MAX_FORD:
		if _last_dry != Vector2.INF:
			global_position.x = _last_dry.x
			global_position.z = _last_dry.y
			vel = Vector3.ZERO
			_warning = "DEEP WATER - CAN'T CROSS"
	else:
		_last_dry = p
	if p.length() > arena_radius:
		_warning = "LEAVING AREA"
		var back := -p.normalized()
		var back3 := Vector3(back.x, 0.0, back.y)
		vel = vel.lerp(back3 * vel.length(), minf(1.0, 3.0 * delta))
		global_position += back3 * 40.0 * delta
	_ram(delta)


func _animate_parts(delta: float) -> void:
	var spin := vel.dot(-global_transform.basis.z) / _wheel_radius * delta
	for wheel in _wheels:
		wheel.rotation.x -= spin
	_model.rotation.z = _lean
	# Body pitch: the nose lifts when accelerating and dips when braking.
	var fwd_speed: float = vel.dot(-global_transform.basis.z)
	var accel: float = (fwd_speed - _prev_fwd) / maxf(delta, 0.001)
	_prev_fwd = fwd_speed
	_pitch_body = lerpf(_pitch_body, clampf(accel * 0.0035, -0.05, 0.05), minf(1.0, 6.0 * delta))
	_model.rotation.x = _pitch_body
	if _turret != null and active and phase == "flying" and not patrolling and _manual_gun():
		_turret.rotation.y = lerp_angle(_turret.rotation.y, _gun_yaw, minf(1.0, 10.0 * delta))
	elif _turret != null and active and phase == "flying" and not patrolling:
		# The turret swings towards the nearest alien in range, otherwise straight ahead.
		var target_yaw := 0.0
		var best := 60.0
		for enemy in get_tree().get_nodes_in_group("enemies"):
			var node := enemy as Node3D
			if node == null:
				continue
			var d := node.global_position.distance_to(global_position)
			if d < best:
				best = d
				var local := to_local(node.global_position)
				target_yaw = atan2(-local.x, -local.z)
		_turret.rotation.y = lerp_angle(_turret.rotation.y, clampf(target_yaw, -2.5, 2.5), minf(1.0, 6.0 * delta))
	elif _turret != null:
		_turret.rotation.y = lerp_angle(_turret.rotation.y, 0.0, minf(1.0, 4.0 * delta))


## Guard duty: drive back and forth along an arc of the fence ring (a0 to a1, radians) and shoot
## aliens in range. A guard vehicle is not a "jet" node, so it never opens the gate.
func start_guard_route(centre: Vector3, radius: float, a0: float, a1: float) -> void:
	patrolling = true
	active = false
	_route = {"c": centre, "r": radius, "a0": a0, "a1": a1, "a": a0, "dir": 1.0, "pause": 0.0}
	_patrol_step(0.0)


func _patrol_step(delta: float) -> void:
	if _route.is_empty():
		return
	var radius: float = _route["r"]
	var dir: float = _route["dir"]
	var angle: float = _route["a"]
	var speed := float(spec["speed"]) * 0.3
	var pause: float = _route["pause"]
	if pause > 0.0:
		_route["pause"] = pause - delta
		speed = 0.0
	else:
		angle += dir * speed / radius * delta
		if angle >= float(_route["a1"]):
			angle = float(_route["a1"])
			_route["dir"] = -1.0
			_route["pause"] = 2.5
		elif angle <= float(_route["a0"]):
			angle = float(_route["a0"])
			_route["dir"] = 1.0
			_route["pause"] = 2.5
		_route["a"] = angle
	var centre: Vector3 = _route["c"]
	global_position = centre + Vector3(cos(angle), 0.0, sin(angle)) * radius + Vector3(0.0, GROUND_Y, 0.0)
	var heading := Vector3(-sin(angle) * dir, 0.0, cos(angle) * dir)
	rotation.y = lerp_angle(rotation.y, atan2(-heading.x, -heading.z), minf(1.0, 3.0 * delta) if delta > 0.0 else 1.0)
	vel = heading * speed
	_animate_parts(delta)
	if _cooldown <= 0.0:
		var best := 70.0
		var target: Node3D = null
		for enemy in get_tree().get_nodes_in_group("enemies"):
			var node := enemy as Node3D
			if node == null:
				continue
			var d := node.global_position.distance_to(global_position)
			if d < best:
				best = d
				target = node
		if target != null:
			_cooldown = float(spec["interval"]) * 3.0
			_fire((target.global_position + Vector3(0.0, 0.6, 0.0) - global_position).normalized())


## Stopped: you can get out anywhere.
func can_exit() -> bool:
	return active and phase == "flying" and Vector2(vel.x, vel.z).length() < 2.5


func can_autoland() -> bool:
	return false


func _camera_target() -> Vector3:
	var forward := _fire_dir()
	var flat := Vector3(forward.x, 0.0, forward.z)
	if flat.length() < 0.01:
		flat = Vector3(0.0, 0.0, -1.0)
	return global_position - flat.normalized() * 9.0 + Vector3(0.0, 3.6, 0.0)


func _aim_camera() -> void:
	var forward := _fire_dir()
	camera.look_at(global_position + forward * 10.0 + Vector3(0.0, 1.0, 0.0), Vector3.UP)


func status_text() -> String:
	var text := "%s   speed %d km/h   hull %d/%d" % [display_name.to_upper(), int(speed_kmh()), hull, max_hull]
	text += "\n%s accelerate, %s brake / reverse, %s/%s steer, %s fire" % [Keybinds.label("forward"), Keybinds.label("back"), Keybinds.label("left"), Keybinds.label("right"), Keybinds.label("fire")]
	text += "\nBOOST %s %d%%  (%s)   rams: %d" % ["ON" if _boosting else "  ", int(_boost * 100.0), Keybinds.label("sprint"), _ram_kills]
	if _manual_gun():
		text += "\nMouse aims the turret, %s centres it" % Keybinds.label("crouch")
	if can_exit():
		text += "   (stop near the base and press %s to get out)" % Keybinds.label("use")
	if _warning != "":
		text += "\n!! " + _warning
	return text

# --- Stage 112: realistic detail, merged into a few meshes (the turret one rotates with the turret) ---

func _detail112(kind: String) -> void:
	var hull := DetailKit.Batch.new()
	var top := DetailKit.Batch.new()
	var body_dark := DetailKit.mat(Color(0.1, 0.11, 0.14), 0.0, 0.5, 0.6)
	var steel := DetailKit.mat(Color(0.32, 0.34, 0.4), 0.0, 0.7, 0.5)
	var rubber := DetailKit.mat(Color(0.05, 0.05, 0.06), 0.0, 0.0, 0.9)
	var link := DetailKit.mat(Color(0.2, 0.2, 0.23), 0.0, 0.4, 0.7)
	var lamp := DetailKit.mat(Color(1.0, 0.95, 0.8), 2.0)
	match kind:
		"buggy":
			for side in [-1.0, 1.0]:
				hull.box(body_dark, Vector3(side * 0.95, 0.28, -1.2), Vector3(0.55, 0.06, 1.1))
				hull.box(body_dark, Vector3(side * 0.95, 0.33, 1.2), Vector3(0.55, 0.06, 1.2))
				hull.box(steel, Vector3(side * 0.5, 0.1, -1.95), Vector3(0.06, 0.5, 0.06))
				hull.box(steel, Vector3(side * 0.8, 0.6, -0.9), Vector3(0.18, 0.12, 0.04))
				hull.box(lamp, Vector3(side * 0.55, 0.18, -1.84), Vector3(0.1, 0.1, 0.05))
			hull.box(steel, Vector3(0.0, 0.3, -1.95), Vector3(1.1, 0.06, 0.06))
			hull.box(steel, Vector3(0.0, 0.0, -1.95), Vector3(1.1, 0.05, 0.05))
			for k in 3:
				hull.box(body_dark, Vector3(0.0, 0.3, -1.0 - 0.14 * float(k)), Vector3(0.5, 0.02, 0.05))
			hull.box(steel, Vector3(0.0, 0.62, -0.15), Vector3(0.05, 0.3, 0.05))
			hull.ring(rubber, Vector3(0.0, 0.78, -0.15), 0.15, 0.022, 14)
			hull.tube_z(rubber, Vector3(0.0, 0.3, 1.95), 0.34, 0.2, 10)
			hull.tube_z(steel, Vector3(0.0, 0.3, 2.06), 0.12, 0.05, 8)
			hull.box(body_dark, Vector3(0.0, 0.35, 1.85), Vector3(0.7, 0.5, 0.1))
		"armoured_car":
			for side in [-1.0, 1.0]:
				for z in [-1.9, 0.0, 1.9]:
					hull.box(body_dark, Vector3(side * 1.25, 0.62, z), Vector3(0.75, 0.07, 1.3))
				hull.box(steel, Vector3(side * 0.7, 0.4, -2.88), Vector3(0.12, 0.1, 0.08))
				for k in 3:
					top.tube_z(steel, Vector3(side * 0.72, 0.18, -0.3 + 0.14 * float(k)), 0.04, 0.2, 6)
			hull.box(body_dark, Vector3(0.0, -0.2, -2.88), Vector3(2.2, 0.2, 0.15))
			hull.tube_x(steel, Vector3(-0.7, -0.2, -2.98), 0.06, 0.14, 8)
			hull.tube_x(steel, Vector3(0.7, -0.2, -2.98), 0.06, 0.14, 8)
			for k in 5:
				hull.box(body_dark, Vector3(0.0, 0.62, 1.9 + 0.16 * float(k)), Vector3(1.4, 0.03, 0.08))
			hull.box(steel, Vector3(0.0, 0.7, 2.55), Vector3(1.6, 0.06, 0.9))
			for side in [-1.0, 1.0]:
				hull.box(body_dark, Vector3(side * 0.6, 0.85, 2.55), Vector3(0.5, 0.3, 0.5))
			top.cyl(steel, Vector3(0.35, 0.32, 0.2), 0.28, 0.12, 10)
			top.cyl(body_dark, Vector3(-0.35, 0.34, 0.45), 0.2, 0.2, 8)
			top.box(body_dark, Vector3(-0.35, 0.46, 0.45), Vector3(0.2, 0.06, 0.12))
			top.box(steel, Vector3(0.0, 0.0, -0.8), Vector3(0.6, 0.42, 0.08))
			top.tube_z(steel, Vector3(0.0, 0.0, -2.55), 0.13, 0.5, 8)
		_:
			for side in [-1.0, 1.0]:
				for k in 5:
					hull.box(body_dark, Vector3(side * 1.95, 0.15, -2.0 + 1.0 * float(k)), Vector3(0.1, 0.5, 0.82))
				for k in 14:
					hull.box(link, Vector3(side * 1.45, 0.37, -2.7 + 0.42 * float(k)), Vector3(0.8, 0.05, 0.14))
				hull.box(steel, Vector3(side * 1.45, 0.45, -3.2), Vector3(0.9, 0.08, 0.7), Basis(Vector3.RIGHT, 0.4))
				hull.tube_x(steel, Vector3(side * 0.9, 0.0, -3.0), 0.07, 0.2, 8)
			for k in 6:
				hull.box(body_dark, Vector3(0.0, 0.66, 1.3 + 0.22 * float(k)), Vector3(1.4, 0.03, 0.1))
			hull.tube_z(steel, Vector3(0.6, 0.35, 3.0), 0.09, 0.3, 8)
			hull.tube_z(steel, Vector3(-0.6, 0.35, 3.0), 0.09, 0.3, 8)
			hull.box(body_dark, Vector3(0.0, 0.2, -2.95), Vector3(1.8, 0.4, 0.12))
			top.box(body_dark, Vector3(0.0, 0.1, -1.75), Vector3(1.1, 0.7, 0.3))
			top.tube_z(steel, Vector3(0.0, 0.1, -3.4), 0.18, 0.7, 10)
			top.tube_z(steel, Vector3(0.0, 0.1, -5.0), 0.2, 0.4, 8)
			for k in 3:
				top.box(body_dark, Vector3(0.0, 0.1, -4.95 + 0.12 * float(k)), Vector3(0.42, 0.06, 0.04))
			top.box(body_dark, Vector3(0.0, 0.0, 1.6), Vector3(1.8, 0.6, 0.7))
			top.cyl(steel, Vector3(-0.55, 0.45, 0.6), 0.3, 0.12, 10)
			top.cyl(body_dark, Vector3(-0.55, 0.55, 0.6), 0.22, 0.12, 8)
			top.cyl(steel, Vector3(0.65, 0.45, 0.9), 0.24, 0.1, 10)
			for side in [-1.0, 1.0]:
				for k in 4:
					top.tube_z(steel, Vector3(side * 1.05, 0.2, -0.5 + 0.13 * float(k)), 0.04, 0.2, 6)
	hull.flush(_model)
	top.flush(_turret if _turret != null else _model)


## Stage 116: the buggy rebuilt with finer parts: a tube roll cage with cross braces, bucket seats
## with harnesses, dash and steering wheel, a rear engine bay with finned block, air filter and
## twin pipes, coil-over springs on the dampers, a lofted bonnet and fuel cell, LED bar, spare
## tyre, tow hooks, mud flaps and a sump guard.
func _detail116_buggy(hull_color: Color, accent: Color) -> void:
	var b := DetailKit.Batch.new()
	var body := DetailKit.mat(hull_color, 0.0, 0.4, 0.55)
	var tube := DetailKit.mat(Color(0.12, 0.13, 0.16), 0.0, 0.6, 0.5)
	var steel := DetailKit.mat(Color(0.55, 0.58, 0.64), 0.0, 0.9, 0.35)
	var rubber := DetailKit.mat(Color(0.05, 0.05, 0.06), 0.0, 0.0, 0.9)
	var seat := DetailKit.mat(Color(0.16, 0.16, 0.2), 0.0, 0.0, 0.9)
	var harness := DetailKit.mat(Color(0.85, 0.35, 0.1), 0.0, 0.0, 0.8)
	var spring := DetailKit.mat(Color(0.9, 0.7, 0.1), 0.0, 0.5, 0.5)
	var lamp := DetailKit.mat(Color(1.0, 0.97, 0.85), 2.4)
	var glow := DetailKit.mat(accent, 1.6)
	var dial := DetailKit.mat(Color(0.3, 1.0, 0.8), 1.5)
	# Roll cage: a front hoop, a main hoop and diagonal braces, all in round tube.
	for side in [-1.0, 1.0]:
		b.cyl(tube, Vector3(side * 0.7, 0.9, -0.2), 0.035, 0.9, 6)
		b.cyl(tube, Vector3(side * 0.7, 0.85, 0.85), 0.035, 0.95, 6)
		b.tube_z(tube, Vector3(side * 0.7, 1.28, 0.3), 0.035, 1.1, 6)
		b.box(tube, Vector3(side * 0.7, 0.95, 0.3), Vector3(0.05, 0.05, 1.3), Basis(Vector3.RIGHT, 0.0))
		b.box(tube, Vector3(side * 0.5, 0.95, -0.6), Vector3(0.05, 0.05, 0.9), Basis(Vector3.RIGHT, -0.28))
	b.tube_x(tube, Vector3(0.0, 1.28, 0.9), 0.035, 1.4, 6)
	b.tube_x(tube, Vector3(0.0, 0.7, 0.9), 0.03, 1.4, 6)
	b.box(tube, Vector3(0.0, 1.0, 0.9), Vector3(1.3, 0.04, 0.04), Basis(Vector3.BACK, 0.7))
	b.box(tube, Vector3(0.0, 1.0, 0.9), Vector3(1.3, 0.04, 0.04), Basis(Vector3.BACK, -0.7))
	# Bucket seats with side bolsters, headrests and harness straps; dash with dials and wheel.
	for side in [-0.34, 0.34]:
		b.box(seat, Vector3(side, 0.32, 0.5), Vector3(0.5, 0.1, 0.5))
		b.box(seat, Vector3(side, 0.62, 0.74), Vector3(0.46, 0.55, 0.1), Basis(Vector3.RIGHT, -0.12))
		b.box(seat, Vector3(side - signf(side) * 0.22, 0.5, 0.55), Vector3(0.08, 0.3, 0.4))
		b.box(seat, Vector3(side, 0.95, 0.78), Vector3(0.26, 0.14, 0.08))
		b.box(harness, Vector3(side - 0.1, 0.72, 0.66), Vector3(0.05, 0.5, 0.015), Basis(Vector3.BACK, 0.25))
		b.box(harness, Vector3(side + 0.1, 0.72, 0.66), Vector3(0.05, 0.5, 0.015), Basis(Vector3.BACK, -0.25))
	b.box(tube, Vector3(0.0, 0.42, -0.45), Vector3(1.3, 0.22, 0.4))
	b.box(dial, Vector3(-0.3, 0.55, -0.27), Vector3(0.2, 0.1, 0.01))
	b.box(dial, Vector3(0.3, 0.55, -0.27), Vector3(0.12, 0.08, 0.01))
	b.cyl(steel, Vector3(-0.34, 0.5, -0.12), 0.02, 0.4, 6, -1.0)
	b.ring(rubber, Vector3(-0.34, 0.68, -0.05), 0.15, 0.02, 14)
	# Rear engine bay: finned block, air filter, intake snorkel and twin exhaust pipes.
	b.box(tube, Vector3(0.0, 0.28, 1.65), Vector3(0.9, 0.4, 0.7))
	for k in 6:
		b.box(steel, Vector3(0.0, 0.5, 1.4 + 0.12 * float(k)), Vector3(0.84, 0.03, 0.06))
	b.cyl(steel, Vector3(-0.28, 0.62, 1.7), 0.14, 0.2, 10)
	b.cyl(tube, Vector3(-0.28, 0.76, 1.7), 0.1, 0.08, 8)
	b.cyl(rubber, Vector3(-0.72, 0.9, 1.0), 0.06, 1.1, 6)
	for side in [-1.0, 1.0]:
		b.tube_z(steel, Vector3(side * 0.32, 0.12, 2.15), 0.07, 0.6, 8)
		b.tube_z(rubber, Vector3(side * 0.32, 0.12, 2.46), 0.045, 0.06, 8)
	# Coil springs round each damper, with spring seats.
	for side in [-1.0, 1.0]:
		for z in [-1.2, 1.2]:
			for k in 5:
				b.ring(spring, Vector3(side * 0.78 - side * 0.03 * float(k - 2), -0.1 + 0.1 * float(k), z), 0.06, 0.012, 8)
	# Lofted bonnet and a fuel cell behind the seats.
	b.loft(body, [Vector4(-1.9, 0.5, 0.04, 0.18), Vector4(-1.4, 0.68, 0.1, 0.24), Vector4(-0.7, 0.7, 0.08, 0.32)], 8)
	b.loft(tube, [Vector4(0.95, 0.3, 0.14, 0.25), Vector4(1.2, 0.36, 0.2, 0.28), Vector4(1.45, 0.3, 0.14, 0.25)], 8)
	# LED bar on the cage, tow hooks, spare tyre, mud flaps and a sump guard.
	b.box(lamp, Vector3(0.0, 1.36, -0.22), Vector3(1.1, 0.07, 0.07))
	for k in 8:
		b.box(glow, Vector3(-0.49 + 0.14 * float(k), 1.36, -0.26), Vector3(0.03, 0.05, 0.02))
	for side in [-1.0, 1.0]:
		b.ring(steel, Vector3(side * 0.4, -0.12, -2.0), 0.06, 0.012, 8)
		b.box(rubber, Vector3(side * 1.0, -0.35, 1.7), Vector3(0.04, 0.3, 0.4))
		b.box(rubber, Vector3(side * 1.0, -0.35, -1.5), Vector3(0.04, 0.3, 0.35))
	b.tube_z(rubber, Vector3(0.0, 0.62, 2.28), 0.3, 0.2, 12)
	b.tube_z(steel, Vector3(0.0, 0.62, 2.39), 0.12, 0.04, 8)
	b.box(steel, Vector3(0.0, -0.32, -0.2), Vector3(1.1, 0.04, 2.4))
	b.flush(_model)
