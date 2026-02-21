extends Resource
class_name Stats

@export var max_health: float = 100.0
@export var health: float = 75.0 
@export var strength: int = 10

@export var speed: int = 10
@export var xp: float = 0

signal health_changed(new_value)
signal died
signal xp_changed(new_value)

func take_damage(amount: float):
	var dmg = max(0.0, amount)
	#var dmg = max(0.0, amount)
	health = max(0.0, health - dmg)
	emit_signal("health_changed", health)
	if health <= 0.0:
		print("EMITTING DIED")
		emit_signal("died")

func heal(amount: float):
	health = min(max_health, health + amount)
	emit_signal("health_changed", health)
	Telemetry.player_stats.health_gained += amount

func add_xp(amount: float):
	xp += amount
	emit_signal("xp_changed", xp)
 
