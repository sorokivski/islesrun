extends "res://demo/systems/interaction/collectible.gd"

@onready var visual: Node3D = $Sketchfab_model
@onready var light: OmniLight3D = $OmniLight3D

var base_y: float

func _ready():
	super._ready() 
	interactable.monitoring = true
	
	base_y = global_position.y
	start_idle_effect()


func _process(delta):
	var time := Time.get_ticks_msec() * 0.001
	global_position.y = base_y + 0.35 * sin(2.5 * time)

	visual.rotate_x(delta * 0.3)
	visual.rotate_y(delta * 0.3)


func start_idle_effect():
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(visual, "scale", base_scale * 1.1, 0.7)
	tween.tween_property(visual, "scale", base_scale, 0.7)


func _on_interactable_interacted(interactor):
	 
	Inventory.add_item("hammer", 1)
	play_pickup_and_destroy()
