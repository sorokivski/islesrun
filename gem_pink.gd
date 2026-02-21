extends Node3D

@export var heal_amount := 10.0

@onready var interactable: Interactable = $Interactable
 


var focus_tween: Tween
var falling := true
 
#TODO shouldn`t be healing meybe smth else like speeding up or whatever
func _on_interactable_interacted(interactor: Interactor) -> void:
	if falling:
		return
	
	var player = interactor.controller
	
	if player.has_node("Damageable"):
		player.get_node("Damageable").stats.heal(heal_amount)
	
	play_pickup_and_destroy()


#TODO needs some visulal cues and better animation
func _on_interactable_focused(_interactor: Interactor) -> void:
	if falling:
		return
	
	if focus_tween:
		focus_tween.kill()
	
	focus_tween = create_tween()
	focus_tween.tween_property(self, "scale", Vector3.ONE * 1.4, 0.3)
 


#TODO needs some visulal cues and better animation
func _on_interactable_unfocused(_interactor: Interactor) -> void:
	if falling:
		return
	
	if focus_tween:
		focus_tween.kill()
	
	Telemetry.player_stats.gems_collected += 1
	focus_tween = create_tween()
	focus_tween.tween_property(self, "scale", Vector3.ONE, 0.15)
  

func start_fall_animation():
	var tween = create_tween()
	var target = global_position - Vector3.UP * 2.0
	
	tween.tween_property(self, "global_position", target, 0.5)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "rotation_degrees:y", 360, 0.5)
	
	Telemetry.increment_scene_object("gems")
	await tween.finished
	falling = false



func play_pickup_and_destroy():
	interactable.queue_free()
	
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.3)

	tween.parallel().tween_property(self, "rotation_degrees:y", 720, 0.3)
	
	await tween.finished
	queue_free()
