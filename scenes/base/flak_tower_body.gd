extends StaticBody3D
## Collision body of a hive flak tower. Rays and cannon fire call take_hit; the assault
## director listens to the `hit` signal.

signal hit(amount: int)


func take_hit(amount: int) -> void:
	hit.emit(amount)
