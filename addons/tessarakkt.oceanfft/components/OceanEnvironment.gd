extends WorldEnvironment
class_name OceanEnvironment
## Manages environment settings, including above water/under water transitions
## for a scene containing an Ocean3D.

@export var wind_strength: float = 20.0
@export var wave_amplitude: float = 2.0


## The ocean simulation this environment is based on.
@export var ocean:Ocean3D
@export var player: Node3D 
@export var terrain: Terrain3D 

## The environments sun light. This should be angled to align with to shine in
## the desired direction of the sunlight. Used above and under water.
@export var sun_light:DirectionalLight3D
 
## The environments sky light. This should be pointed downwards (aligned to -Y).
## This is used under water to illuminate the environmental volumetric fog near
## the surface, and darker as depth increases. It is disabled above water, and
## the environments sky is used for sky lighting above water.
@export var sky_light:DirectionalLight3D

@export_group("Surfaced Environment Settings")
  
## Particle emitter for ambient wave splashes. Only emits particles when above
## water, disabled under water. Setting this is optional.
@export var splash_particles:GPUParticles3D

## Particle sub emitter for making ambient wave splashes bigger. Only emits as
## secondary emission to splash_particles emissions. Setting this is optional.
@export var splash_sub_particles:GPUParticles3D


@export_group("Underwater Environment Settings")


## Particle emitter for underwater particles/bubbles. Only emits particles
## when under water, disabled above water. To disable this effect, simply do not
## set a particle emitter here.
@export var underwater_particles:GPUParticles3D
@export var underwater_env_particles: GPUParticles3D
## Particle emitter for bubbles emitted when the camera first dives below the
## surface. To disable this effect, do not set a particle emitter here.
@export var dive_particles:GPUParticles3D

# =====
# SWIMING CONSTRAINTS
# =======
@export var max_swim_radius := 450.0
@export var max_swim_time := 50.0
var swim_timer := 0.0
var swim_start_position: Vector3
var is_tracking_swim := false


## True if the camera has transitioned to above water. False if the camera has
## transitioned to below water.
var player_is_surfaced := true


var island_center: Vector3
var extent_x: float
var extent_z: float

var island_mask_image: Image
var debug_enabled := true
var debug_grid_half_extent := 4       # 4 tiles around center → 9 samples total
var debug_grid_step := 128.0   

func _ready() -> void:
	var camera := get_viewport().get_camera_3d()
	
	if ocean and not ocean.initialized:
		ocean.initialize_simulation()
	
	ocean.material.set_shader_parameter("fft_waves_texture_set", ocean.get_all_waves_textures())
	ocean.material.set_shader_parameter("wind_uv_offset", ocean.wind_uv_offset)
	ocean.material.set_shader_parameter("cascade_scales", ocean.cascade_scales)
	ocean.material.set_shader_parameter("uv_scale", ocean._uv_scale)

	if splash_particles != null:
		splash_particles.process_material.set_shader_parameter("view_distance_max", camera.far)
		splash_particles.process_material.set_shader_parameter("wind_uv_offset", ocean.wind_uv_offset)
		splash_particles.process_material.set_shader_parameter("cascade_uv_scales", ocean.cascade_scales)
		splash_particles.process_material.set_shader_parameter("cascade_displacements", ocean.get_all_waves_textures())
		splash_particles.process_material.set_shader_parameter("uv_scale", ocean._uv_scale)
		
		if splash_sub_particles != null:
			splash_sub_particles.process_material.set_shader_parameter("view_distance_max", camera.far)
			splash_sub_particles.process_material.set_shader_parameter("wind_uv_offset", ocean.wind_uv_offset)
			splash_sub_particles.process_material.set_shader_parameter("cascade_uv_scales", ocean.cascade_scales)
			splash_sub_particles.process_material.set_shader_parameter("cascade_displacements", ocean.get_all_waves_textures())
			splash_sub_particles.process_material.set_shader_parameter("uv_scale", ocean._uv_scale)


func _process(delta: float) -> void:
	
	if player == null:
		return
	# Initialize ocean if needed
	if ocean and not ocean.initialized:
		ocean.initialize_simulation()
		
	# Skip debug if disabled
	if not debug_enabled:
		return

	var pos := player.global_position
	#var v := get_island_mask(pos)

		# Run FFT simulation
	ocean.simulate(delta)
	
		# Handle above/below water transitions
	var wave_y := get_wave_height(pos, 2)
	var player_y := player.global_position.y
	var terrain_y := terrain.data.get_height(pos)
	var on_land := terrain_y > wave_y 
	var depth := player_y - wave_y
	
	var max_blur_dist := 3.0
	var blur := clamp(1.0 - depth / max_blur_dist, 0.0, 1.0)
	blur = smoothstep(0.0, 1.0, blur)

	
	if not player.is_in_water():
		player.first_person = false
		remove_water_effects()
	else:		
		player.first_person = true
		match player.get_water_mode():
			player.WaterMode.SWIM, player.WaterMode.FLOAT:
				go_under_water()
			player.WaterMode.DROWN:
				go_above_water()	
		
		if underwater_particles != null:
			underwater_particles.global_position = player.global_position
			underwater_env_particles.global_position.y = player.global_position.y - 2.0
			underwater_particles.emitting = player.is_in_water()
		
		if underwater_env_particles != null:
			underwater_env_particles.global_position = player.global_position 
			underwater_env_particles.global_position.y = player.global_position.y +1.0
			underwater_env_particles.emitting = player.is_in_water()
		if splash_particles != null:
			splash_particles.global_position = player.global_position + (-player.global_transform.basis.z * 300.0)
			splash_particles.emitting = not player.is_in_water()
					

		# Update splash particles
		if splash_particles != null:
			splash_particles.emitting = true
			splash_particles.process_material.set_shader_parameter("wind_uv_offset", ocean.wind_uv_offset)
			splash_particles.process_material.set_shader_parameter("camera_position_world", player.global_position)
			splash_particles.global_position = player.global_position + (-player.global_transform.basis.z * 300.0)

			if splash_sub_particles != null:
				splash_sub_particles.emitting = true
				splash_sub_particles.process_material.set_shader_parameter("wind_uv_offset", ocean.wind_uv_offset)
				splash_sub_particles.process_material.set_shader_parameter("camera_position_world", player.global_position)

		
	handle_swim_constraints(delta)
		

		

## Transition to under water environment settings.
func go_under_water() -> void:
	
	#underwater_post_proc.visible = true
	
	sky_light.visible = true
	sun_light.light_energy = 0.75
	
	
	ocean.planetary_curve_strength = 0.35

	
	ocean.material.set_shader_parameter("normal_factor", -1.0)
	ocean.material.set_shader_parameter("refraction_distance_power", 1.0)
	
	if splash_particles != null:
		splash_particles.restart()
		splash_particles.emitting = false
		
		if splash_sub_particles != null:
			splash_sub_particles.restart()
	
	if underwater_particles != null:
		underwater_particles.global_position = player.global_position
		underwater_particles.emitting = true
	
	if dive_particles != null:
		dive_particles.restart()


## Transition to above water environment settings.
func go_above_water() -> void:
	#var cam := get_viewport().get_camera_3d()
	#if cam == null:
		#return
	player_is_surfaced = true

	if sky_light: sky_light.visible = false
	if sun_light: sun_light.light_energy = 0.5


	if ocean and ocean.material:
		ocean.material.set_shader_parameter("normal_factor", 1.0)
		ocean.material.set_shader_parameter("refraction_distance_power", 1.55)

	if splash_particles != null:
		splash_particles.emitting = true

	if underwater_particles != null:
		underwater_particles.restart()
		underwater_particles.emitting = false


## Query the wave height at a given location on the horizontal XZ plane. The Y
## coordinate is ignored, and global position in this context is the position
## relative to the oceans parent node. Since each pixel encodes both a vertical
## and horizontal displacement, we need to offset the horizontal displacement
## and resample a few times to get an accurate height. The number of resample
## iterations is defined by steps parameter.
func get_wave_height(global_pos:Vector3, max_cascade:int = 1, steps:int = 2) -> float:
	return ocean.get_wave_height(get_viewport().get_camera_3d(), global_pos, max_cascade, steps)


func remove_water_effects():
	environment.fog_enabled = false
	environment.volumetric_fog_enabled = false
	underwater_env_particles.emitting = false
	underwater_particles.emitting = false
	
func handle_swim_constraints(delta: float) -> void:
	if player == null:
		return

	# Only care when actually swimming
	if not player.is_in_water():
		is_tracking_swim = false
		swim_timer = 0.0
		return

	var height := terrain.data.get_height(player.global_position)

	# If terrain height is invalid → player is over deep water
	var over_deep_water := is_nan(height)

	if over_deep_water:
		# First frame entering deep water
		if not is_tracking_swim:
			is_tracking_swim = true
			swim_timer = 0.0
			swim_start_position = player.global_position
			print("Started deep-water tracking")

		# Continue tracking
		swim_timer += delta

		var current_pos := player.global_position
		var horizontal_distance := Vector2(
			current_pos.x - swim_start_position.x,
			current_pos.z - swim_start_position.z
		).length()

		var distance_exceeded := horizontal_distance > max_swim_radius
		var time_exceeded := swim_timer > max_swim_time

		if distance_exceeded or time_exceeded:
			player.apply_swim_penalty(delta)

	else:
		# Back over terrain → reset
		if is_tracking_swim:
			print("Returned to shallow water")
		is_tracking_swim = false
		swim_timer = 0.0


func _get_configuration_warnings() -> PackedStringArray:
	var result:PackedStringArray = []
	
	if not ocean:
		result.push_back("OceanEnvironment requires an Ocean3D to be assigned")
	
	return result
