extends CharacterBody3D
 
@export var buoyancy_strength := 18.0
@export var water_drag := 6.0
@export var swim_damage_per_second := 15.0 

@export var MOVE_SPEED: float = 30.0
@export var JUMP_SPEED: float = 10

@export var first_person: bool = false :
	set(p_value):
		first_person = p_value
		if first_person:
			var tween: Tween = create_tween()
			tween.tween_property($CameraManager/Arm, "spring_length", 0.0, .33)
			tween.tween_callback($Body.set_visible.bind(false))
			
			
		else:
			$Body.visible = true
			create_tween().tween_property($CameraManager/Arm, "spring_length", 6.0, .33)
			

@export var gravity_enabled: bool = true :
	set(p_value):
		gravity_enabled = p_value
		if not gravity_enabled:
			velocity.y = 0

@export var collision_enabled: bool = true :
	set(p_value):
		collision_enabled = p_value
		$CollisionShapeBody.disabled = ! collision_enabled
		$CollisionShapeRay.disabled = ! collision_enabled

@export var rotation_speed: float = 8.0

@export var is_dead : bool = false

@export var terrain: Terrain3D 

@onready var animation_tree : AnimationTree = $Body/AnimationTree
@onready var locomotion_playback: AnimationNodeStateMachinePlayback = \
	animation_tree.get("parameters/Locomotion/playback")

@onready var buoyancy_root := $BuoyancyPoints
@onready var float_rig := $BuoyancyPoints/Float
@onready var swim_rig  := $BuoyancyPoints/Swim

@onready var ground_collider := $CollisionShapeBody
@onready var swim_collider   := $CollisionShapeSwim
@onready var dead_collider := $CollisionShapeDead

@onready var damageable = $Damageable
@onready var stats = $Damageable.stats

@onready var run_audio : AudioStreamPlayer3D = $AudioSFX/runAudioStreamPlayer3D
@onready var jump_audio : AudioStreamPlayer3D = $AudioSFX/jumpAudioStreamPlayer3D
@onready var die_audio : AudioStreamPlayer3D  = $AudioSFX/dieAudioStreamPlayer3D

var active_foot : Marker3D
var active_chest : Marker3D

var is_climbing : bool = false
var is_repairing := false
var is_jumping : bool = false
var is_drowning: bool = false

var current_interactable: Node = null

var drowning_timer: float = 0.0
var time_in_water: float = 0.0 


var last_position: Vector3
var last_state: String = ""

enum WaterMode { NONE, FLOAT, SWIM , DROWN}
var water_mode : WaterMode = WaterMode.NONE
  

var gravity = ProjectSettings.get("physics/3d/default_gravity")


var last_moved_to: Vector3 = Vector3.BACK
var sprint_multiplier := 2.0


func _ready():
	stats.died.connect(_on_died)
	last_position = global_position



func _physics_process(delta: float) -> void:
	if is_drowning:
		return
	if ground_collider == null or swim_collider == null or dead_collider == null:
		print("collider is not ready")
		return	

	# ===============================
	# INPUT  
	# ===============================
	var direction: Vector3 = get_camera_relative_input()

	var speed := MOVE_SPEED
	if Input.is_key_pressed(KEY_SHIFT):
		speed *= sprint_multiplier

	var move_vec := Vector2(direction.x, direction.z)
	if move_vec.length() > 0.01:
		move_vec = move_vec.normalized()
		last_moved_to = Vector3(move_vec.x, 0, move_vec.y)
 
	var distance = global_position.distance_to(last_position)
	Telemetry.add_distance(distance,  speed == MOVE_SPEED)
	last_position = global_position

	# ===============================
	# JUMP  
	# ===============================
	if Input.is_action_just_pressed("jump") and is_on_floor() and water_mode == WaterMode.NONE:
		velocity.y = JUMP_SPEED
		Telemetry.player_stats.total_jumps += 1
		if not jump_audio.playing:
			jump_audio.play()
			
	
	 
	# ===============================
	# WATER  DETECTION
	# ===============================
	 
	var water_height := get_wave_height(global_position, 2.0)
	
	var foot_y = global_position.y	
	
	var chest_y = 	global_position.y + 1.0
	
	var foot_depth = water_height - foot_y
	var chest_depth = water_height - chest_y

	if chest_depth > 1 and foot_depth > 6:
		first_person = true
		set_water_mode(WaterMode.FLOAT)	
		first_person = false
	elif foot_depth > 1:
		first_person = false
		set_water_mode(WaterMode.FLOAT)
	else:
		set_water_mode(WaterMode.NONE)
		first_person = false


	# ===============================
	# WATER PHYSICS
	# ===============================
	
	match water_mode:
		WaterMode.NONE:
			if gravity_enabled:
				velocity.y -= gravity * delta
			velocity.x = move_vec.x * speed
			velocity.z = move_vec.y * speed
			
		WaterMode.FLOAT, WaterMode.SWIM:
			var swim_speed := MOVE_SPEED * 0.33
			velocity.x = move_vec.x * swim_speed
			velocity.z = move_vec.y * swim_speed
			
			var target_depth
			if water_mode == WaterMode.FLOAT :
				target_depth = 1.1
			if water_mode == WaterMode.SWIM:
				target_depth = 1	
			var target_foot_y = water_height - target_depth
			var error = target_foot_y - foot_y

			velocity.y += error * buoyancy_strength * delta
			velocity.y -= velocity.y * water_drag * delta


	# ===============================
	# MOVE
	# ===============================
	move_and_slide()


	# ===============================
	# ROTATION 
	# ===============================
	if last_moved_to.length() > 0.01:
		var target_angle := Vector3.BACK.signed_angle_to(last_moved_to, Vector3.UP)
		var new_rot = lerp_angle(
			$Body.rotation.y,
			target_angle,
			rotation_speed * delta
		)
		$Body.rotation.y = new_rot
		
		#TODO to change 
		$PlayerInteractor.global_position = Vector3($Body.global_position.x, $Body.global_position.y +3, $Body.global_position.z)
		$PlayerInteractor.rotation.y = new_rot


	update_animation_parameters(delta)

	

func update_animation_parameters(delta: float):
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	
	if is_dead and water_mode == WaterMode.NONE:
		animation_tree.set("parameters/State/transition_request" , "dead")
		return
	
	# WATER
	if water_mode == WaterMode.SWIM:
		run_audio.stop()
		if horizontal_speed < 0.1:
			locomotion_playback.travel("float")
			update_state_time(delta, "float")
		else:
			locomotion_playback.travel("swim")
			update_state_time(delta, "swim")
			
		return

	if water_mode == WaterMode.FLOAT:
		run_audio.stop()
		locomotion_playback.travel("float")
		update_state_time(delta, "float")
		
		return

	# AIR
	if not is_on_floor() and velocity.y < -0.5 and not is_jumping:
		locomotion_playback.travel("jump_down")
		return

	if velocity.y > 0 and horizontal_speed < 0.5:
		is_jumping = true # prevents from playing animation of jump down when velocity direction changes
		animation_tree.set("parameters/Interaction/transition_request", "jump_up")
		animation_tree.set("parameters/Action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		await get_tree().create_timer(1.9).timeout # animation duration 
		animation_tree.set("parameters/Action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
		is_jumping = false
		return
		
	elif velocity.y > 0 and horizontal_speed > 0.5:
		is_jumping = true
		animation_tree.set("parameters/Interaction/transition_request", "jump_up") #can be diff anim for run jump 
		animation_tree.set("parameters/Action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		await get_tree().create_timer(1.5).timeout

		animation_tree.set("parameters/Action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
		is_jumping = false
		#animation_tree.set("parameters/Locomotion/conditions/run", true)
		return
	
	# GROUND
	if horizontal_speed > 0.3 and is_on_floor():
		locomotion_playback.travel("run")
		update_state_time(delta, "run")
		if not run_audio.playing:
			run_audio.play()
		
	elif horizontal_speed == 0 and is_on_floor() and not is_jumping:
		locomotion_playback.travel("idle")
		update_state_time(delta, "idle")
		if run_audio.playing:
			run_audio.stop()
		




func get_camera_relative_input() -> Vector3:
	var input_dir: Vector3 = Vector3.ZERO

	if Input.is_action_pressed("left"):
		input_dir -= %Camera3D.global_transform.basis.x
	if Input.is_action_pressed("right"):
		input_dir += %Camera3D.global_transform.basis.x
	if Input.is_action_pressed("forward"):
		input_dir -= %Camera3D.global_transform.basis.z
	if Input.is_action_pressed("backward"):
		input_dir += %Camera3D.global_transform.basis.z

	return input_dir.normalized()



func _input(p_event: InputEvent) -> void:
	if p_event is InputEventMouseButton and p_event.pressed:
		if p_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			MOVE_SPEED = clamp(MOVE_SPEED + 5, 5, 9999)
		elif p_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			MOVE_SPEED = clamp(MOVE_SPEED - 5, 5, 9999)

	elif p_event is InputEventKey:
		if p_event.pressed:
			if p_event.keycode == KEY_V:
				first_person = ! first_person
			elif p_event.keycode == KEY_G:
				gravity_enabled = ! gravity_enabled
			elif p_event.keycode == KEY_C:
				collision_enabled = ! collision_enabled
		#elif p_event.keycode in [KEY_Q, KEY_E, KEY_SPACE]:
			#velocity.y = 0
 

# ============
#  WATER
# ============


func get_wave_height(pos: Vector3, sc: float) -> float:
	var x = pos.x * 0.1
	var z = pos.z * 0.1
	return sin(x + Time.get_ticks_msec() * 0.001) * sc \
		 + cos(z + Time.get_ticks_msec() * 0.001) * sc

func is_in_water() -> bool:
	return water_mode != WaterMode.NONE

func get_water_mode() -> int:
	return water_mode


func set_water_mode(mode: WaterMode) -> void:
	if water_mode == mode:
		return

	water_mode = mode

	match water_mode:
		WaterMode.NONE:
			ground_collider.disabled = false
			swim_collider.disabled = true

		WaterMode.FLOAT:
			active_foot = float_rig.get_node("Foot")
			active_chest = float_rig.get_node("Chest")
			ground_collider.disabled = true
			swim_collider.disabled = false

		WaterMode.SWIM:
			active_foot = swim_rig.get_node("Foot")
			active_chest = swim_rig.get_node("Chest")
			ground_collider.disabled = true
			swim_collider.disabled = false


func apply_swim_penalty(delta: float) -> void:
	if is_dead:
		return

	stats.take_damage(swim_damage_per_second * delta)

 


# ===========
# INTERACT
# ===========

func set_interactable(node: Node) -> void:
	current_interactable = node

func clear_interactable(node: Node) -> void:
	if current_interactable == node:
		current_interactable = null



func heal(amount: float) -> void:
	stats.heal(amount)

func play_repair_animation() -> void:
	if is_repairing:
		return
	
	is_repairing = true
	set_physics_process(false)
	velocity = Vector3.ZERO

	animation_tree.set("parameters/Interaction/transition_request", "repair")
	animation_tree.set("parameters/Action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

	await get_tree().create_timer(2.5).timeout

	animation_tree.set("parameters/Action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)

	is_repairing = false
	set_physics_process(true)



# +++++++++++++++ 
# DYING LOGIC
# +++++++++++++++ 


#TODO problem with the camera effects, should be replaced
func start_drowning_sequence() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	velocity = Vector3.ZERO
	
	var sink_time := 4.0
	var sink_distance := -40.0  # how far down you sink
	
	var start_pos := global_position
	var target_pos := global_position + Vector3(0, sink_distance, 0)
	
	var tween := create_tween()
	tween.tween_method(_move_player, start_pos, target_pos, sink_time)
	
	await tween.finished
	
	is_dead = true
	die()


func _move_player(new_position: Vector3) -> void:
	global_position = new_position

func _on_died():
	if is_dead:
		return
	# If player died while in water → drowning sequence
	if water_mode == WaterMode.SWIM or water_mode == WaterMode.FLOAT:
		start_drowning_sequence()
	else:
		await get_tree().create_timer(0.6).timeout 
		die_audio.play()
		die()


func die():
	is_dead = true
	print("R.I.P")

	velocity = Vector3.ZERO
	ground_collider.disabled = true
	swim_collider.disabled = true
	dead_collider.disabled = false

	set_physics_process(false)
	update_animation_parameters(0.0)
	Telemetry.player_stats.total_death += 1
	Telemetry.game_result = "died"
	
	await get_tree().create_timer(2.8).timeout 
	GameManager.end_game()


# *****************
# TELEMETRY UPDATE
# *****************


func update_state_time(delta, state):
	if last_state != state:
		last_state = state
	
	Telemetry.add_state_time(delta, state)
