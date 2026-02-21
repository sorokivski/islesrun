extends Node
class_name Damageable

@export var stats: Stats

func apply_damage(amount: float):
	if stats and stats.health > 0.0:
		stats.take_damage(amount) 
		Telemetry.player_stats.health_lost += amount
