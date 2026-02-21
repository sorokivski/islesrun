extends Control

var player: Node
var visible_mode: int = 1

var damageable
var stats

@onready var health_bar = $CanvasLayer/Healthbar
@onready var info_label = %Label

@onready var  anim_player =  $CanvasLayer/AnimationPlayer

func _ready():
	anim_player.play("RESET")
	anim_player.play("intro")
	Inventory.inventory_changed.connect(_update_inventory_label)
	_update_inventory_label()


func setup():  
	damageable = player.get_node("Damageable")
	stats = damageable.stats

	stats.health_changed.connect(_on_health_changed)
	stats.died.connect(_on_player_died)

	health_bar.init_health(stats.max_health)


func _on_health_changed(value):  
	health_bar.health = value


func _on_player_died():
	info_label.visible = false
	player.is_dead = true


# INVENTORY DISPLAY
func _update_inventory_label():
	var text := ""

	text += "FPS: %d\n" % Engine.get_frames_per_second()

	text += "\n--- Boat Materials ---\n"

	for key in Inventory.required_for_boat:
		var current = Inventory.items.get(key, 0)
		var required = Inventory.required_for_boat[key]

		text += "%s: %d/%d\n" % [
			key.capitalize(),
			current,
			required
		]

	info_label.text = text


 
