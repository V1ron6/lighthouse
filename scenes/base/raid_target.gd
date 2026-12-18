extends Node3D
## A stand-in target over a colony: raiders shoot at it, and the damage it collects decides
## whether the colony holds. The raid director reads `damage`.

var damage := 0


func take_damage(amount: int) -> void:
	damage += amount * 3  # talons and claws are slower than bolts were; a colony takes more from each
