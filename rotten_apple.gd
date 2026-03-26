extends  "res://demo/systems/interaction/collectible.gd"


@export var damage := 10.0

func _ready():
	value = damage
	affects_health = false   
	auto_cleanup_time = 15.0
	super._ready()
	
	await get_tree().create_timer(auto_cleanup_time).timeout
	fade_and_destroy()

func _on_interactable_interacted(interactor):
	var player = interactor.controller 
	if player.has_node("Damageable"):
		player.get_node("Damageable").stats.take_damage(damage)
	Telemetry.player_stats.rotten_apples_collected += 1
	play_pickup_and_destroy()
