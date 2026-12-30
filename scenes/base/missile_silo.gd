extends Node3D
## Stage 114: the buried missile silo. A flush concrete pad in the compound with two sliding
## hatch doors, a pit, warning stripes, rim lights and a console that shows whether the silo
## is locked (rank), reloading (one missile per game day) or ready. The base scene decides what
## E does here; this script is only the model and its status.

const DetailKit := preload("res://scripts/detail_kit.gd")

const HALF_X := 3.0   ## the hatch opening, half width
const HALF_Z := 4.5   ## and half length
const REACH := 9.0
const DOOR_SLIDE := 2.9

var _door_l: Node3D
var _door_r: Node3D
var _status_mat: StandardMaterial3D
var _status_label: Label3D
var _open_target := 0.0
var _open_now := 0.0
var _refresh_timer := 0.0


func _ready() -> void:
	_build()
	refresh()


func _build() -> void:
	var b := DetailKit.Batch.new()
	var concrete := DetailKit.mat(Color(0.42, 0.44, 0.47), 0.0, 0.1, 0.9)
	var dark := DetailKit.mat(Color(0.07, 0.08, 0.1), 0.0, 0.3, 0.7)
	var steel := DetailKit.mat(Color(0.3, 0.33, 0.38), 0.0, 0.6, 0.5)
	var yellow := DetailKit.mat(Color(0.95, 0.75, 0.1), 0.0, 0.0, 0.8)
	var rim := DetailKit.lit(Color(1.0, 0.55, 0.15), 0.6, 2.0)
	var pit := DetailKit.mat(Color(0.01, 0.01, 0.015), 0.0, 0.0, 1.0)
	# Apron, a raised lip round the opening, the pit and the corner rim lights.
	b.box(concrete, Vector3(0.0, 0.1, 0.0), Vector3(15.0, 0.2, 17.0))
	b.box(steel, Vector3(0.0, 0.24, -(HALF_Z + 0.35)), Vector3(HALF_X * 2.0 + 1.4, 0.16, 0.5))
	b.box(steel, Vector3(0.0, 0.24, HALF_Z + 0.35), Vector3(HALF_X * 2.0 + 1.4, 0.16, 0.5))
	for sx in [-1.0, 1.0]:
		b.box(steel, Vector3(sx * (HALF_X + 0.35), 0.24, 0.0), Vector3(0.5, 0.16, HALF_Z * 2.0))
		for sz in [-1.0, 1.0]:
			b.box(rim, Vector3(sx * (HALF_X + 0.35), 0.4, sz * (HALF_Z + 0.35)), Vector3(0.3, 0.16, 0.3))
	b.box(pit, Vector3(0.0, 0.205, 0.0), Vector3(HALF_X * 2.0, 0.02, HALF_Z * 2.0))
	# Hazard stripes round the apron edge.
	for k in 14:
		var z := -7.5 + float(k)
		for sx2 in [-1.0, 1.0]:
			if k % 2 == 0:
				b.box(yellow, Vector3(sx2 * 7.3, 0.21, z), Vector3(0.3, 0.02, 0.6))
	# The console: a pedestal with a sloped screen.
	b.box(dark, Vector3(HALF_X + 3.2, 0.7, 0.0), Vector3(0.9, 1.1, 0.6))
	b.box(steel, Vector3(HALF_X + 3.2, 1.35, 0.0), Vector3(1.0, 0.1, 0.7), Basis(Vector3.BACK, 0.0))
	b.flush(self)

	_status_mat = DetailKit.lit(Color(0.2, 1.0, 0.4), 1.5, 1.5)
	var lamp := MeshInstance3D.new()
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.18
	lamp_mesh.height = 0.36
	lamp_mesh.radial_segments = 8
	lamp_mesh.rings = 4
	lamp.mesh = lamp_mesh
	lamp.material_override = _status_mat
	lamp.position = Vector3(HALF_X + 3.2, 1.55, 0.0)
	add_child(lamp)

	var title := Label3D.new()
	title.text = "MISSILE SILO"
	title.font_size = 48
	title.pixel_size = 0.01
	title.position = Vector3(HALF_X + 3.2, 2.15, 0.0)
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.modulate = Color(1.0, 0.75, 0.3)
	add_child(title)
	_status_label = Label3D.new()
	_status_label.font_size = 36
	_status_label.pixel_size = 0.008
	_status_label.position = Vector3(HALF_X + 3.2, 1.8, 0.0)
	_status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_status_label)

	# The two hatch doors slide apart along X.
	_door_l = _make_door(-1.0, steel, yellow)
	_door_r = _make_door(1.0, steel, yellow)


func _make_door(side: float, steel: Material, yellow: Material) -> Node3D:
	var door := Node3D.new()
	door.position = Vector3(side * HALF_X * 0.5, 0.3, 0.0)
	add_child(door)
	var slab := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(HALF_X, 0.18, HALF_Z * 2.0)
	slab.mesh = mesh
	slab.material_override = steel
	door.add_child(slab)
	# Chevrons along the leading edge and a handle strip.
	for k in 6:
		var chevron := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.5, 0.02, 0.5)
		chevron.mesh = cm
		chevron.material_override = yellow
		chevron.position = Vector3(-side * (HALF_X * 0.5 - 0.5), 0.1, -3.9 + 1.55 * float(k))
		chevron.rotation.y = side * 0.7
		door.add_child(chevron)
	return door


## Slides the hatch open or closed.
func open_doors(on: bool) -> void:
	_open_target = 1.0 if on else 0.0


func is_open() -> bool:
	return _open_target > 0.5


## Where a missile leaves the silo, in world space.
func launch_point() -> Vector3:
	return global_position + Vector3(0.0, 0.6, 0.0)


func near(p: Vector3) -> bool:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return d <= REACH


func refresh() -> void:
	if _status_label == null:
		return
	var text := GameManager.missile_status()
	_status_label.text = text
	var color := Color(0.2, 1.0, 0.4)
	if not GameManager.missile_unlocked():
		color = Color(1.0, 0.2, 0.15)
	elif not GameManager.missile_ready():
		color = Color(1.0, 0.7, 0.2)
	_status_label.modulate = color
	_status_mat.albedo_color = color.darkened(0.55)
	_status_mat.emission = color


func _process(delta: float) -> void:
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = 1.0
		refresh()
	_open_now = move_toward(_open_now, _open_target, delta * 0.6)
	var slide := DOOR_SLIDE * smoothstep(0.0, 1.0, _open_now)
	_door_l.position.x = -HALF_X * 0.5 - slide
	_door_r.position.x = HALF_X * 0.5 + slide
