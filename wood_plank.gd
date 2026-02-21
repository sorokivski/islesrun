extends "res://demo/systems/interaction/collectible.gd"

@onready var visual: Node3D = $Sketchfab_model
@onready var light: OmniLight3D = $OmniLight3D

var base_y: float
var light_radius: float

func _ready():
	super._ready()
	 
	interactable.monitoring = true
	
	base_y = global_position.y
	
	if light:
		light_radius = light.omni_range
	
	start_idle_effect()


func _process(delta):
	var time := Time.get_ticks_msec() * 0.001
	global_position.y = base_y + 0.4 * sin(2.0 * time)
	
	if light:
		light.light_energy = 1.2 + 0.3 * sin(time * 3.0)


func start_idle_effect():
	if visual == null:
		return
	
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(visual, "scale", base_scale * 1.08, 0.8)
	tween.tween_property(visual, "scale", base_scale, 0.8)


func _on_interactable_interacted(interactor):
		
	Inventory.add_item("wood", 1)
	play_pickup_and_destroy()
