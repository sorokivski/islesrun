extends Node3D

enum TreeState { READY, COOLDOWN }

@export var gem_scene: PackedScene
@export var apple_scene: PackedScene

@export var min_gems := 5
@export var max_gems := 10
@export var cooldown_time := 7.0
@export var terrain: Terrain3D

@export var spawn_interval := 4.0
@export var max_ground_apples := 12


@onready var growth_timer: Timer = $GrowthTimer
@onready var animation_player: AnimationPlayer = $AnimationPlayer
 
@onready var ground_p1: Marker3D =  $GroundSpawn/Point1
@onready var ground_p2: Marker3D =  $GroundSpawn/Point2

@onready var crown_p1: Marker3D =  $CrownSpawn/Point1
@onready var crown_p2: Marker3D =  $CrownSpawn/Point2
@onready var apple_audio = $appleAudioStreamPlayer3D

var state: TreeState = TreeState.READY
var player_inside := false
var spawning := false
var ground_apples := []


func _process(_delta: float) -> void:
	if state == TreeState.READY:
		if not animation_player.is_playing():
			animation_player.play("ArmatureAction")
		
	elif state == TreeState.COOLDOWN: 
		if animation_player.is_playing():
			animation_player.stop()
		

 
# =====================================================
# STATE MANAGEMENT
# =====================================================

func enter_cooldown():
	state = TreeState.COOLDOWN
	growth_timer.start(cooldown_time)



func _on_growth_timer_timeout() -> void:
	state = TreeState.READY
	
	if player_inside and not spawning:
		spawn_loop()
		drop_gems()
		enter_cooldown()


# =====================================================
# AREA EVENTS
# =====================================================

func _on_tree_area_3d_body_entered(body: Node3D) -> void:
	if not body.is_in_group("Player"):
		return
	
	player_inside = true 
	
	if state == TreeState.READY and not spawning: 
			spawning = true
			spawn_loop()
			drop_gems()
			enter_cooldown() 


func _on_tree_area_3d_body_exited(body: Node3D) -> void:
	if not body.is_in_group("Player"):
		return
	player_inside = false
	spawning = false


# =====================================================
# SPAWNING
# =====================================================

func spawn_loop(): 
	while spawning:
		if not is_inside_tree():
			return
		if not player_inside:
			return

		await get_tree().create_timer(spawn_interval).timeout

		if not spawning or not player_inside or not is_inside_tree():
			return	
		if ground_apples.size() < max_ground_apples:
			spawn_single_apple()


func spawn_single_apple():
	if not is_inside_tree():
		return
	
	if apple_scene == null:
		push_error("Apple scene not assigned!")
		return
	
	var item_instance = apple_scene.instantiate()

	item_instance.terrain = terrain
	
	var local_pos = get_random_point_inside(
		crown_p1.position,
		crown_p2.position
	)
	
	get_tree().current_scene.add_child(item_instance) # on swap - throws to 0.0.0
	var world_pos = global_transform * local_pos 
	item_instance.global_position = world_pos # not instantiated yet 
	
	item_instance.scale = Vector3.ONE * 0.2
	item_instance.falling = true
	ground_apples.append(item_instance)
	await get_tree().create_timer(0.5).timeout
	apple_audio.play()

	item_instance.tree_exited.connect(func():
		ground_apples.erase(item_instance)
	)
	


func drop_gems():
	if gem_scene == null:
		push_error("Gem scene not assigned!")
		return
	
	if terrain == null:
		push_error("Terrain not assigned!")
		return
	 
	
	var amount = randi_range(min_gems, max_gems)
	
	for i in range(amount):
		var item_instance = gem_scene.instantiate()
		get_tree().current_scene.add_child(item_instance)

		var local_pos = get_random_point_inside(
			ground_p1.position,
			ground_p2.position
		)
		
		var world_pos = global_transform * local_pos
		
		var height = terrain.get_data().get_height(world_pos)
		world_pos.y = height 
		
		item_instance.global_position = world_pos + Vector3.UP * 2.0
		
		if item_instance.has_method("start_fall_animation"):
			item_instance.start_fall_animation()


# ===============
# SPAWNING POINTS
# ===============

func get_random_point_inside(p1: Vector3, p2: Vector3) -> Vector3:
	return Vector3(
		randf_range(min(p1.x, p2.x), max(p1.x, p2.x)),
		randf_range(min(p1.y, p2.y), max(p1.y, p2.y)),
		randf_range(min(p1.z, p2.z), max(p1.z, p2.z))
	)
	
