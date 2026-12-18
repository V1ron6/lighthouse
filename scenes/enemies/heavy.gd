extends "res://scenes/enemies/soldier.gd"
## Heavy: a tall, thin, almost human brute. Uses the soldier's brain, always cunning (it flanks,
## judges the fight and retreats when it is going badly), but it does not circle or pounce: it walks
## straight in and swings its long arms from three metres away.
##
## Armour: shots do half damage. Its weak spot is the organic core between its ribs, which flares
## open for a short moment after each swing and takes double damage. Learn the rhythm: shoot it
## right after it hits.

const EXPOSED_TIME := 1.2
const ARMOUR_FACTOR := 0.5
const EXPOSED_FACTOR := 2.0
const CLOSED_COLOR := Color(0.35, 0.2, 0.25)
const OPEN_COLOR := Color(1.0, 0.75, 0.3)

var _exposed := 0.0
var _core_material: StandardMaterial3D


func _ready() -> void:
	super()
	intelligence = 2
	max_health = 220
	health = max_health
	move_speed = 3.6
	fire_interval = 2.0
	shot_damage = 26
	circles = false
	strike_range = 3.4
	preferred_range = 5.0
	enemy_type = "heavy"

	# Replace the soldier's body with the heavy's, which carries the chest core.
	remove_child(_rig)
	_rig.queue_free()
	_rig = Kit.heavy(FLESH_COLOR, METAL_COLOR, EYE_COLOR, CLOSED_COLOR)
	add_child(_rig)
	_body_material = Kit.body_material(_rig)
	_core_material = Kit.core_material(_rig)
	var capsule := _shape.shape as CapsuleShape3D
	capsule.height = 3.0
	capsule.radius = 0.5
	_shape.position = Vector3(0.0, 1.5, 0.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if _exposed > 0.0:
		_exposed -= delta
		if _exposed <= 0.0 and _core_material != null:
			_core_material.albedo_color = CLOSED_COLOR
			_core_material.emission = CLOSED_COLOR


func _strike(damage: int) -> void:
	super(damage)
	Sfx.play("slam", -4.0)
	_exposed = EXPOSED_TIME
	_core_material.albedo_color = OPEN_COLOR
	_core_material.emission = OPEN_COLOR


func take_hit(damage: int) -> void:
	var factor := EXPOSED_FACTOR if _exposed > 0.0 else ARMOUR_FACTOR
	super(maxi(1, roundi(damage * factor)))
