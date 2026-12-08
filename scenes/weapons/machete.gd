extends Node3D
## Machete: melee. Hold to swing. Hits every enemy in a short forward cone.
## Same interface as the energy rifle so the player can swap freely.

signal fired
signal heat_changed(heat: float, overheated: bool)

const WeaponData := preload("res://data/weapon_data.gd")
const FxScript := preload("res://scripts/fx.gd")
const WeaponModels := preload("res://scenes/weapons/weapon_models.gd")
const CONE_DOT := 0.5

var reach := 2.8
var damage := 45
var interval := 0.5
var weapon_id := "machete"
var weapon_name := "Machete"
var bolt_color := Color(0.7, 0.8, 0.9)
var trigger_held := false
var exclude_rid: RID
var heat := 0.0
var overheated := false

var _cooldown := 0.0
var _swing := 0.0
var _camera: Camera3D
var _blade: Node3D


## Call before adding to the tree: "machete" or "vibro_blade".
func configure(id: String) -> void:
	var stats: Dictionary = WeaponData.MELEE.get(id, WeaponData.MELEE["machete"])
	weapon_id = id
	weapon_name = String(stats["name"])
	damage = int(stats["damage"])
	interval = float(stats["interval"])
	reach = float(stats["reach"])
	bolt_color = stats["color"]


func _ready() -> void:
	_camera = get_parent() as Camera3D
	_blade = WeaponModels.build_melee(self, weapon_id, bolt_color)


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	if _swing > 0.0:
		_swing = maxf(0.0, _swing - delta * 5.0)
		_blade.rotation_degrees = Vector3(-110.0 * sin(_swing * PI), 0.0, -20.0)
	if trigger_held and _cooldown <= 0.0:
		_swipe()


func _swipe() -> void:
	_cooldown = interval
	_swing = 1.0
	fired.emit()
	var origin := _camera.global_position
	var forward := -_camera.global_transform.basis.z
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.has_method("take_hit"):
			continue
		var offset: Vector3 = enemy.global_position + Vector3(0.0, 1.0, 0.0) - origin
		if offset.length() <= reach + 1.0 and offset.normalized().dot(forward) >= CONE_DOT:
			enemy.take_hit(damage)
			EventBus.hit_landed.emit()
			FxScript.damage_number(self, (enemy as Node3D).global_position + Vector3(0.0, 1.2, 0.0), damage, Color(1.0, 0.7, 0.6))
	Sfx.play("hit", -3.0)
