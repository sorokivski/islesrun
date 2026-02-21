extends Node3D
class_name WaterEnvironment

@export var island_mask: Texture2D
var island_center_world := Vector3(699.5, 0.0, -635.0)
var island_size_world   := Vector2(1453.0, 3178.0)
@export var ocean: Ocean3D

var island_mask_image: Image

func _ready():
	if island_mask:
		island_mask_image = island_mask.get_image()
		if island_mask_image.is_compressed():
			island_mask_image.decompress()
		island_mask_image.convert(Image.FORMAT_RGBA8)

func sample_mask(world_pos: Vector3) -> float:
	if island_mask == null:
		return 1.0

	var uv_x = (world_pos.x - (island_center_world.x - island_size_world.x / 2.0)) / island_size_world.x
	var uv_y = (world_pos.z - (island_center_world.z - island_size_world.y / 2.0)) / island_size_world.y

	if uv_x < 0 or uv_x > 1 or uv_y < 0 or uv_y > 1:
		return 1.0 

	var img = island_mask.get_image()
	var px = img.get_pixel(
		int(uv_x * img.get_width()),
		int(uv_y * img.get_height())
	)

	return px.r  


func get_masked_wave_height(global_pos: Vector3) -> float:
	var base_height = ocean.get_wave_height(
		get_viewport().get_camera_3d(),
		global_pos,
		2,
		4
	)

	var mask = sample_mask(global_pos)
	return base_height * mask
