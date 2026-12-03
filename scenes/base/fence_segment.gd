extends StaticBody3D
## One section of the perimeter fence. Aliens bite it; at 0 health it falls.

var fence: Node = null
var index := 0
var health := 150


func get_attack_radius() -> float:
	return 1.4


func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0 and fence != null:
		fence.segment_broken(index)


## Turret and rifle hits do nothing: only aliens are stopped by the fence, not bullets.
func take_hit(_damage: int) -> void:
	pass
