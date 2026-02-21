extends Node3D

@export var terrain: Terrain3D

@export var wood_scene: PackedScene
@export var hammer_scene: PackedScene
@export var metal_scene: PackedScene

@export var spawn_surplus := 2
@export var spawn_height_offset := 1.5

@onready var p1: Marker3D = $Point1
@onready var p2: Marker3D = $Point2


func _ready():
	spawn_items()


func spawn_items():
	if terrain == null:
		push_error("Terrain missing in SpawnZone")
		return
	
	spawn_group(wood_scene, Inventory.required_for_boat["wood"] + spawn_surplus)
	spawn_group(hammer_scene, Inventory.required_for_boat["hammer"] + spawn_surplus)
	spawn_group(metal_scene, Inventory.required_for_boat["metal"] + spawn_surplus) 


func spawn_group(scene: PackedScene, amount: int):
	if scene == null:
		return
	
	for i in range(amount):
		var instance = scene.instantiate()
		
		
		var local_pos = get_random_point_inside(p1.position, p2.position)
		var world_pos = global_transform * local_pos
		
		var local_to_terrain = terrain.to_local(world_pos)
		var height = terrain.get_data().get_height(local_to_terrain)
		var final_y = terrain.to_global(Vector3(local_to_terrain.x, height, local_to_terrain.z)).y
		
		world_pos.y = final_y + spawn_height_offset
		get_tree().current_scene.add_child.call_deferred(instance)
		#instance.global_position = world_pos
		


func get_random_point_inside(p1: Vector3, p2: Vector3) -> Vector3:
	return Vector3(
		randf_range(min(p1.x, p2.x), max(p1.x, p2.x)),
		randf_range(min(p1.y, p2.y), max(p1.y, p2.y)),
		randf_range(min(p1.z, p2.z), max(p1.z, p2.z))
	)
