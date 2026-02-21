extends Area3D

@export var damage_per_second := 10.0

func _process(delta):
	for body in get_overlapping_bodies():
		if body.has_node("Damageable"):
			var dmg = body.get_node("Damageable")
			dmg.apply_damage(damage_per_second * delta)
