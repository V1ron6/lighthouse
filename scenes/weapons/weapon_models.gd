extends RefCounted
## First-person weapon models, built from code out of boxes and low-sided cylinders.
## Every model lives in the camera's lower right and points down -Z. `build` returns the
## rig node that holds the model (so the weapon can recoil it) and writes the muzzle node into
## the `out` dictionary under "muzzle".

const BASE := Vector3(0.22, -0.2, -0.5)


static func _mat(color: Color, metallic: float = 0.5) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.55
	return material


static func _glow(color: Color, energy: float = 1.6) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func _bx(rig: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = rot
	rig.add_child(instance)


## A cylinder lying along Z.
static func _tube(rig: Node3D, radius: float, length: float, pos: Vector3, material: Material, sides: int = 8) -> void:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = sides
	mesh.rings = 1
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	instance.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	rig.add_child(instance)


## A ring (flat disc) around the barrel, facing along Z.
static func _ring(rig: Node3D, radius: float, thickness: float, pos: Vector3, material: Material) -> void:
	_tube(rig, radius, thickness, pos, material, 10)


static func _muzzle(rig: Node3D, pos: Vector3, color: Color, out: Dictionary) -> void:
	var muzzle := Node3D.new()
	muzzle.position = pos
	rig.add_child(muzzle)
	out["muzzle"] = muzzle
	var flash := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.08
	mesh.height = 0.16
	var flash_material := _glow(Color(1.0, 0.85, 0.5).lerp(color, 0.35), 2.5)
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = flash_material
	flash.mesh = mesh
	flash.visible = false
	muzzle.add_child(flash)
	out["flash"] = flash


## Builds the ranged weapon `id` under `parent`. `out` receives "muzzle" and "flash".
static func build(parent: Node3D, id: String, color: Color, out: Dictionary) -> Node3D:
	var rig := Node3D.new()
	rig.position = BASE
	parent.add_child(rig)
	var steel := _mat(Color(0.14, 0.17, 0.24), 0.6)
	var dark := _mat(Color(0.07, 0.08, 0.11), 0.4)
	var grey := _mat(Color(0.45, 0.48, 0.55), 0.7)
	var glow := _glow(color)
	var tan := _mat(Color(0.5, 0.38, 0.22), 0.2)
	match id:
		"plasma_pistol":
			_bx(rig, Vector3(0.09, 0.1, 0.3), Vector3(0, 0, -0.05), steel)
			_bx(rig, Vector3(0.07, 0.04, 0.26), Vector3(0, 0.07, -0.05), grey)
			_tube(rig, 0.025, 0.14, Vector3(0, 0.0, -0.28), dark)
			_bx(rig, Vector3(0.075, 0.2, 0.09), Vector3(0, -0.14, 0.06), dark, Vector3(0.25, 0, 0))
			_bx(rig, Vector3(0.092, 0.03, 0.12), Vector3(0, 0.0, -0.0), glow)
			_bx(rig, Vector3(0.02, 0.03, 0.02), Vector3(0, 0.1, 0.08), glow)
			_bx(rig, Vector3(0.02, 0.025, 0.02), Vector3(0, 0.1, -0.18), grey)
			_muzzle(rig, Vector3(0, 0, -0.38), color, out)
		"scatter_blaster":
			_bx(rig, Vector3(0.16, 0.16, 0.42), Vector3(0, 0, -0.1), steel)
			_tube(rig, 0.045, 0.62, Vector3(-0.045, 0.02, -0.52), dark)
			_tube(rig, 0.045, 0.62, Vector3(0.045, 0.02, -0.52), dark)
			_tube(rig, 0.052, 0.05, Vector3(-0.045, 0.02, -0.84), glow)
			_tube(rig, 0.052, 0.05, Vector3(0.045, 0.02, -0.84), glow)
			_bx(rig, Vector3(0.1, 0.08, 0.22), Vector3(0, -0.1, -0.5), tan)
			_bx(rig, Vector3(0.12, 0.16, 0.3), Vector3(0, -0.04, 0.3), tan, Vector3(-0.15, 0, 0))
			_bx(rig, Vector3(0.07, 0.17, 0.08), Vector3(0, -0.15, 0.1), dark, Vector3(0.3, 0, 0))
			_bx(rig, Vector3(0.17, 0.03, 0.18), Vector3(0, 0.0, -0.15), glow)
			_bx(rig, Vector3(0.14, 0.02, 0.02), Vector3(0, 0.1, -0.78), grey)
			_muzzle(rig, Vector3(0, 0.02, -0.9), color, out)
		"pulse_carbine":
			_bx(rig, Vector3(0.1, 0.13, 0.4), Vector3(0, 0, -0.1), steel)
			_tube(rig, 0.03, 0.34, Vector3(0, 0.02, -0.46), dark)
			_bx(rig, Vector3(0.07, 0.07, 0.1), Vector3(0, 0.02, -0.66), grey)
			_bx(rig, Vector3(0.08, 0.2, 0.09), Vector3(0, -0.15, -0.05), glow, Vector3(0.12, 0, 0))
			_bx(rig, Vector3(0.07, 0.17, 0.08), Vector3(0, -0.14, 0.14), dark, Vector3(0.3, 0, 0))
			_bx(rig, Vector3(0.05, 0.09, 0.3), Vector3(0, 0.0, 0.3), grey)
			_bx(rig, Vector3(0.06, 0.05, 0.1), Vector3(0, 0.1, -0.12), dark)
			_bx(rig, Vector3(0.04, 0.03, 0.01), Vector3(0, 0.12, -0.17), glow)
			_bx(rig, Vector3(0.102, 0.02, 0.3), Vector3(0, 0.0, -0.12), glow)
			_muzzle(rig, Vector3(0, 0.02, -0.72), color, out)
		"burst_rifle":
			_bx(rig, Vector3(0.12, 0.14, 0.46), Vector3(0, 0, -0.1), steel)
			for k in 3:
				var a := TAU * float(k) / 3.0 + PI * 0.5
				_tube(rig, 0.022, 0.42, Vector3(cos(a) * 0.04, 0.02 + sin(a) * 0.04, -0.6), dark, 6)
			_ring(rig, 0.07, 0.04, Vector3(0, 0.02, -0.5), grey)
			_ring(rig, 0.07, 0.04, Vector3(0, 0.02, -0.7), glow)
			_bx(rig, Vector3(0.08, 0.22, 0.09), Vector3(0, -0.16, -0.02), grey, Vector3(0.1, 0, 0))
			_bx(rig, Vector3(0.07, 0.17, 0.08), Vector3(0, -0.14, 0.15), dark, Vector3(0.3, 0, 0))
			_bx(rig, Vector3(0.1, 0.14, 0.28), Vector3(0, 0.0, 0.32), steel)
			_bx(rig, Vector3(0.05, 0.05, 0.14), Vector3(0, 0.11, -0.1), dark)
			_muzzle(rig, Vector3(0, 0.02, -0.84), color, out)
		"rail_sniper":
			_bx(rig, Vector3(0.1, 0.13, 0.5), Vector3(0, 0, -0.05), steel)
			_bx(rig, Vector3(0.025, 0.04, 1.0), Vector3(-0.04, 0.05, -0.75), glow)
			_bx(rig, Vector3(0.025, 0.04, 1.0), Vector3(0.04, 0.05, -0.75), glow)
			_bx(rig, Vector3(0.1, 0.05, 1.0), Vector3(0, 0.0, -0.75), dark)
			_tube(rig, 0.045, 0.34, Vector3(0, 0.13, -0.12), dark)
			_tube(rig, 0.05, 0.03, Vector3(0, 0.13, -0.3), glow)
			_bx(rig, Vector3(0.05, 0.05, 0.05), Vector3(0, 0.08, -0.12), grey)
			_bx(rig, Vector3(0.08, 0.18, 0.08), Vector3(0, -0.15, 0.08), dark, Vector3(0.3, 0, 0))
			_bx(rig, Vector3(0.1, 0.18, 0.38), Vector3(0, -0.01, 0.4), grey, Vector3(-0.1, 0, 0))
			_bx(rig, Vector3(0.02, 0.2, 0.02), Vector3(-0.05, -0.1, -0.7), grey, Vector3(0, 0, 0.4))
			_bx(rig, Vector3(0.02, 0.2, 0.02), Vector3(0.05, -0.1, -0.7), grey, Vector3(0, 0, -0.4))
			_muzzle(rig, Vector3(0, 0.02, -1.3), color, out)
		"plasma_cannon":
			_bx(rig, Vector3(0.2, 0.2, 0.5), Vector3(0, 0, -0.1), steel)
			_tube(rig, 0.1, 0.56, Vector3(0, 0.02, -0.55), dark, 10)
			_ring(rig, 0.12, 0.05, Vector3(0, 0.02, -0.4), glow)
			_ring(rig, 0.12, 0.05, Vector3(0, 0.02, -0.6), glow)
			_ring(rig, 0.12, 0.05, Vector3(0, 0.02, -0.8), grey)
			for sx in [-1.0, 1.0]:
				_tube(rig, 0.07, 0.28, Vector3(float(sx) * 0.15, 0.1, -0.05), grey, 8)
				_tube(rig, 0.055, 0.1, Vector3(float(sx) * 0.15, 0.1, -0.22), glow, 8)
			_bx(rig, Vector3(0.08, 0.2, 0.1), Vector3(0, -0.2, 0.02), dark, Vector3(0.2, 0, 0))
			_bx(rig, Vector3(0.08, 0.1, 0.1), Vector3(0, -0.12, -0.45), dark)
			_bx(rig, Vector3(0.14, 0.14, 0.2), Vector3(0, 0.0, 0.25), steel)
			_muzzle(rig, Vector3(0, 0.02, -0.9), color, out)
		"rocket_launcher":
			_tube(rig, 0.1, 0.95, Vector3(0, 0.02, -0.3), steel, 10)
			_tube(rig, 0.12, 0.12, Vector3(0, 0.02, -0.82), grey, 10)
			_tube(rig, 0.11, 0.1, Vector3(0, 0.02, 0.2), grey, 10)
			_tube(rig, 0.07, 0.05, Vector3(0, 0.02, -0.89), glow, 8)
			_ring(rig, 0.105, 0.05, Vector3(0, 0.02, -0.5), dark)
			_ring(rig, 0.105, 0.05, Vector3(0, 0.02, -0.1), dark)
			_bx(rig, Vector3(0.07, 0.17, 0.08), Vector3(0, -0.15, -0.15), dark, Vector3(0.25, 0, 0))
			_bx(rig, Vector3(0.07, 0.12, 0.08), Vector3(0, -0.12, -0.55), dark)
			_bx(rig, Vector3(0.04, 0.1, 0.18), Vector3(0, 0.14, -0.25), grey)
			_bx(rig, Vector3(0.02, 0.03, 0.1), Vector3(0, 0.2, -0.25), glow)
			_bx(rig, Vector3(0.08, 0.08, 0.14), Vector3(0, -0.06, 0.28), tan)
			_muzzle(rig, Vector3(0, 0.02, -0.95), color, out)
		"arc_launcher":
			_bx(rig, Vector3(0.14, 0.15, 0.4), Vector3(0, 0, -0.05), steel)
			_tube(rig, 0.035, 0.7, Vector3(0, 0.02, -0.55), glow, 6)
			for k in 5:
				_ring(rig, 0.085 - 0.006 * float(k), 0.035, Vector3(0, 0.02, -0.3 - 0.13 * float(k)), grey if k % 2 == 0 else dark)
			_bx(rig, Vector3(0.015, 0.1, 0.12), Vector3(-0.09, 0.02, -0.9), glow, Vector3(0, 0, 0.0))
			_bx(rig, Vector3(0.015, 0.1, 0.12), Vector3(0.09, 0.02, -0.9), glow)
			_bx(rig, Vector3(0.17, 0.03, 0.2), Vector3(0, 0.09, -0.05), glow)
			_bx(rig, Vector3(0.07, 0.17, 0.08), Vector3(0, -0.14, 0.08), dark, Vector3(0.3, 0, 0))
			_bx(rig, Vector3(0.08, 0.14, 0.2), Vector3(0, 0.0, 0.25), steel)
			_muzzle(rig, Vector3(0, 0.02, -0.98), color, out)
		_:
			# Energy rifle.
			_bx(rig, Vector3(0.12, 0.14, 0.46), Vector3(0, 0, -0.1), steel)
			_tube(rig, 0.03, 0.44, Vector3(0, 0.02, -0.55), dark)
			_bx(rig, Vector3(0.09, 0.09, 0.2), Vector3(0, 0.01, -0.45), grey)
			_bx(rig, Vector3(0.125, 0.03, 0.34), Vector3(0, 0.075, -0.1), glow)
			_bx(rig, Vector3(0.05, 0.05, 0.16), Vector3(0, 0.13, -0.05), dark)
			_bx(rig, Vector3(0.03, 0.04, 0.03), Vector3(0, 0.15, -0.12), glow)
			_bx(rig, Vector3(0.07, 0.17, 0.08), Vector3(0, -0.14, 0.1), dark, Vector3(0.3, 0, 0))
			_bx(rig, Vector3(0.07, 0.14, 0.1), Vector3(0, -0.13, -0.12), glow)
			_bx(rig, Vector3(0.1, 0.13, 0.26), Vector3(0, -0.01, 0.3), steel, Vector3(-0.06, 0, 0))
			for k in 3:
				_bx(rig, Vector3(0.122, 0.015, 0.03), Vector3(0, -0.03, -0.2 - 0.05 * float(k)), dark)
			_muzzle(rig, Vector3(0, 0.02, -0.8), color, out)
	_hands(rig, id, glow)
	return rig


## Stage 112: a gloved right hand on the grip with a sleeve running back to the camera, and a
## support hand under the handguard on two-handed weapons.
static func _hands(rig: Node3D, id: String, glow: Material) -> void:
	var glove := _mat(Color(0.09, 0.1, 0.13), 0.1)
	var sleeve := _mat(Color(0.14, 0.2, 0.3), 0.1)
	var grip_z := 0.06 if id == "plasma_pistol" else 0.09
	_bx(rig, Vector3(0.095, 0.11, 0.12), Vector3(0.0, -0.17, grip_z), glove)
	for k in 3:
		_bx(rig, Vector3(0.1, 0.022, 0.03), Vector3(0.0, -0.14 - 0.03 * float(k), grip_z - 0.07), glove)
	_bx(rig, Vector3(0.1, 0.03, 0.04), Vector3(0.0, -0.19, grip_z + 0.07), glove)
	# Stage 115: the sleeve used to run back through the camera (rig sits 0.5 m ahead of it) and
	# filled the screen. It now stops about 0.3 m in front of the lens.
	_bx(rig, Vector3(0.09, 0.08, 0.16), Vector3(0.06, -0.25, grip_z + 0.15), sleeve, Vector3(0.35, 0.0, 0.0))
	_bx(rig, Vector3(0.095, 0.016, 0.07), Vector3(0.06, -0.205, grip_z + 0.1), glow)
	if id != "plasma_pistol":
		var reach := -0.42 if id != "rail_sniper" else -0.5
		_bx(rig, Vector3(0.1, 0.09, 0.13), Vector3(-0.03, -0.1, reach), glove)
		_bx(rig, Vector3(0.1, 0.09, 0.3), Vector3(-0.1, -0.22, reach + 0.28), sleeve, Vector3(0.5, 0.3, 0.0))


## Builds the melee weapon `id`. Returns the swinging blade pivot.
static func build_melee(parent: Node3D, id: String, color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0.3, -0.3, -0.5)
	parent.add_child(pivot)
	var grip_material := _mat(Color(0.1, 0.1, 0.12), 0.2)
	var steel := _mat(Color(0.75, 0.82, 0.9), 0.9)
	var guard := _mat(Color(0.3, 0.32, 0.38), 0.7)
	if id == "vibro_blade":
		_bx(pivot, Vector3(0.06, 0.78, 0.14), Vector3(0, 0.42, 0), _mat(Color(0.18, 0.2, 0.26), 0.8))
		_bx(pivot, Vector3(0.025, 0.74, 0.03), Vector3(0, 0.42, -0.07), _glow(color, 2.2))
		_bx(pivot, Vector3(0.025, 0.74, 0.03), Vector3(0, 0.42, 0.07), _glow(color, 2.2))
		_bx(pivot, Vector3(0.05, 0.1, 0.1), Vector3(0, 0.84, 0), _glow(color, 2.0), Vector3(0.6, 0, 0))
		_bx(pivot, Vector3(0.1, 0.05, 0.26), Vector3(0, 0.02, 0), guard)
		for k in 3:
			_bx(pivot, Vector3(0.015, 0.08, 0.06), Vector3(0, 0.3 + 0.2 * float(k), 0), _glow(color, 1.2))
	else:
		_bx(pivot, Vector3(0.045, 0.62, 0.12), Vector3(0, 0.35, 0), steel)
		_bx(pivot, Vector3(0.05, 0.12, 0.14), Vector3(0, 0.66, 0.01), steel, Vector3(0.5, 0, 0))
		_bx(pivot, Vector3(0.05, 0.6, 0.03), Vector3(0, 0.35, 0.07), guard)
		_bx(pivot, Vector3(0.07, 0.04, 0.2), Vector3(0, 0.03, 0), guard)
	_bx(pivot, Vector3(0.06, 0.22, 0.06), Vector3(0, -0.1, 0), grip_material)
	for k in 4:
		_bx(pivot, Vector3(0.068, 0.012, 0.068), Vector3(0, -0.04 - 0.045 * float(k), 0), guard)
	_bx(pivot, Vector3(0.08, 0.05, 0.08), Vector3(0, -0.23, 0), guard)
	pivot.rotation_degrees = Vector3(0.0, 0.0, -20.0)
	return pivot
