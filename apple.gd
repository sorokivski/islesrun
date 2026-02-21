extends "res://demo/systems/interaction/collectible.gd"

@export var rotten_scene: PackedScene
@export var rot_time := 30.0
@export var terrain: Terrain3D
@export var heal_amount := 20

func _ready():
	super._ready()
	await start_fall_animation()
	#
	## Start rot countdown
	await get_tree().create_timer(rot_time).timeout
	turn_rotten()
	
func _physics_process(delta: float) -> void: 
	if falling == true:
		start_fall_animation()
	else:
		return		#fixes global pos issue by holding back falling func call
		
func start_fall_animation():
	if falling == true:
		 
		var local_to_terrain = terrain.to_local(global_position)
		var height = terrain.get_data().get_height(local_to_terrain)
		var target = Vector3(
		global_position.x,
		terrain.to_global(Vector3(local_to_terrain.x, height, local_to_terrain.z)).y,
		global_position.z
		)

		
		var tween = create_tween()
		tween.tween_property(self, "global_position", target, 0.6)\
			.set_trans(Tween.TRANS_BOUNCE)\
			.set_ease(Tween.EASE_OUT)
		
		await tween.finished
		enable_interaction()
		Telemetry.increment_scene_object("apples")

func turn_rotten():
	if not is_inside_tree():
		return
	
	if rotten_scene == null:
		return
	
	var rotten = rotten_scene.instantiate()
	get_parent().add_child(rotten)
	rotten.global_position = global_position
	
	#   crossfade
	rotten.scale = Vector3.ZERO
	var tween = create_tween()
	tween.parallel().tween_property(rotten, "scale", base_scale, 0.4)
	tween.parallel().tween_property(mesh, "scale", Vector3.ZERO, 0.4)
	
	await tween.finished
	tree_exited.emit()
	
	queue_free()


func _on_interactable_interacted(interactor: Interactor) -> void:
	if falling:
		return
	
	var player = interactor.controller
	
	if player.has_node("Damageable"):
		player.get_node("Damageable").stats.heal(heal_amount)
	
	Telemetry.player_stats.apples_collected += 1
	play_pickup_and_destroy()
