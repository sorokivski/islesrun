@tool
extends GPUParticles3D


## Distance between particle instances
@export_range(0.125, 2.0, 0.015625) var instance_spacing: float = 0.5:
	set(value):
		instance_spacing = value
		_update_rows()
		_set_offsets()

## Width of one particle-cell
@export_range(8.0, 256.0, 1.0) var cell_width: float = 32.0:
	set(value):
		cell_width = clamp(value, 8.0, 256.0)
		_update_rows()
		_set_offsets()
		_update_aabb()

## Grid width (must be odd)
@export_range(1, 15, 2) var grid_width: int = 9:
	set(value):
		grid_width = value
		_create_grid()

@export_storage var rows: int = 1

#@export_storage var amount: int = 1:
	#set(value):
		#amount = value
		#for p in particle_nodes:
			#p.amount = amount

## Timestep for particles
@export_range(1, 256, 1) var process_fixed_fps: int = 30:
	set(value):
		process_fixed_fps = max(value, 1)
		for p in particle_nodes:
			p.fixed_fps = process_fixed_fps
			p.preprocess = 1.0 / float(process_fixed_fps)

## Material driving particle behaviour
#@export var process_material: ShaderMaterial

## Particle mesh
@export var mesh: Mesh

## Override mesh material
@export var mesh_material_override: Material:
	set(value):
		mesh_material_override = value
		for p in particle_nodes:
			p.material_override = mesh_material_override

@export var shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
	set(value):
		shadow_mode = value
		for p in particle_nodes:
			p.cast_shadow = value

## Minimum draw distance (clamped to grid size)
@export var min_draw_distance: float = 1.0:
	set(value):
		min_draw_distance = float(cell_width * grid_width) * 0.5

## For debug
@export var particle_count: int = 3


var offsets: Array[Vector3] = []
var last_pos: Vector3 = Vector3.ZERO
var particle_nodes: Array[GPUParticles3D] = []
var aabb := AABB()



func _ready() -> void:
	_create_grid()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_destroy_grid()

func _physics_process(_delta: float) -> void:
	_update_camera_tracking()
	_update_process_parameters()

# ##############
# Grid 
# ##############

func _create_grid() -> void:
	_destroy_grid()
	_set_offsets()
	_update_aabb()

	var half := grid_width / 2

	for x in range(-half, half + 1):
		for z in range(-half, half + 1):
			var p := GPUParticles3D.new()
			p.amount = amount
			p.lifetime = 200.0
			p.explosiveness = 1.0
			p.amount_ratio = 0.8
			p.process_material = process_material
			p.draw_pass_1 = mesh
			p.speed_scale = 0.5
			p.custom_aabb = aabb
			p.cast_shadow = shadow_mode
			p.fixed_fps = process_fixed_fps
			p.preprocess = 1.0 / float(process_fixed_fps)
			p.use_fixed_seed = true

			if mesh_material_override:
				p.material_override = mesh_material_override
			
			if particle_nodes.size() > 0:
				p.seed = particle_nodes[0].seed

			add_child(p)
			p.emitting = true
			particle_nodes.push_back(p)

	particle_count = amount * grid_width * grid_width

# ##############
# Helpers  
# ###########3#

func _destroy_grid() -> void:
	for p in particle_nodes:
		if is_instance_valid(p):
			p.queue_free()
	particle_nodes.clear()

func _set_offsets() -> void:
	offsets.clear()
	var half := grid_width / 2
	for x in range(-half, half + 1):
		for z in range(-half, half + 1):
			offsets.append(Vector3(
				x * rows * instance_spacing,
				0,
				z * rows * instance_spacing
			))

func _update_rows() -> void:
	rows = max(int(cell_width / instance_spacing), 1)
	amount = rows * rows

func _update_aabb() -> void:
	aabb.size = Vector3(cell_width, 1.0, cell_width)
	aabb.position = aabb.size * -0.5

func _update_camera_tracking() -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return

	if last_pos.distance_squared_to(cam.global_position) > 1.0:
		_position_grid(cam.global_position.snapped(Vector3.ONE))
		last_pos = cam.global_position

func _position_grid(pos: Vector3) -> void:
	for i in particle_nodes.size():
		var p := particle_nodes[i]
		var snap := Vector3(pos.x, 0, pos.z).snapped(Vector3.ONE) + offsets[i]
		p.global_position = (snap / instance_spacing).round() * instance_spacing
		p.reset_physics_interpolation()
		p.restart(true)

func _update_process_parameters() -> void:
	if process_material:
		var id = process_material.get_rid()
		if not id.is_valid():
			return
		RenderingServer.material_set_param(id, "instance_spacing", instance_spacing)
		RenderingServer.material_set_param(id, "instance_rows", rows)
		RenderingServer.material_set_param(id, "max_dist", min_draw_distance)
