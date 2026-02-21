extends Node3D


@onready var interactable: Interactable = $Interactable
@onready var particles: GPUParticles3D = $RepairParticles
@onready var mist_particles: GPUParticles3D = $RepairParticlesMist
@onready var hint_label: Label = $CanvasLayer/HintLabel

@onready var group6: MeshInstance3D = $"Sketchfab_model/Collada visual scene group/group6/defaultMaterial"
@onready var group5: MeshInstance3D = $"Sketchfab_model/Collada visual scene group/group5/defaultMaterial2"
@onready var poly146: MeshInstance3D =  $"Sketchfab_model/Collada visual scene group/polySurface146/defaultMaterial4"


@onready var repair_position: Marker3D = $Marker3D
@onready var repair_audio : AudioStreamPlayer3D = $Audio/repairAudioStreamPlayer3D
@onready var sail_audio : AudioStreamPlayer3D = $Audio/slideAudioStreamPlayer3D

var repairing := false
var repaired := false

var hint_tween: Tween
var pulse_tween: Tween

var broken_rotation := Vector3(-15, 20, 0) 
var broken_offset := Vector3(0, -2, 0)   
var original_transform: Transform3D
var last_boat_pos: Vector3
var carried_player: CharacterBody3D





func _ready():
	original_transform = global_transform
 
	global_rotation_degrees = broken_rotation
	global_position += broken_offset

	hide_broken_parts()
	hint_label.visible = false
	start_broken_wobble()



# =============
# BOAT STATES
# =============

func hide_broken_parts():
	group6.scale = Vector3.ZERO
	group5.scale = Vector3.ZERO
	poly146.scale = Vector3.ZERO
	particles.emitting = false
 
func start_broken_wobble():
	var wobble = create_tween().set_loops()
	wobble.tween_property(self, "rotation_degrees:z", broken_rotation.z + 3, 2.0)
	wobble.tween_property(self, "rotation_degrees:z", broken_rotation.z - 3, 2.0)


func start_repair(interactor: Interactor) -> void:

	repairing = true
	hide_hint()
	
	Inventory.consume_required_items()
	
	
	var player := interactor.controller
	if player and player.has_method("play_repair_animation"):
		player.global_transform = repair_position.global_transform
		player.scale = Vector3(1.5, 1.5, 1.5)
		await player.play_repair_animation() 
	
	repair_audio.play()
	particles.emitting = true
	mist_particles.emitting = true

	var tween = create_tween()
	tween.set_parallel(true)

	tween.tween_property(group6, "scale", Vector3.ONE, 1.5)
	tween.tween_property(group5, "scale", Vector3.ONE, 1.5).set_delay(0.4)
	tween.tween_property(poly146, "scale", Vector3.ONE, 1.5).set_delay(0.6)

	await tween.finished
	
	repaired = true
	repairing = false

	await animate_boat_repair_finish(interactor)
	go_to_final_scene()

 
func animate_boat_repair_finish(interactor):
	
	sail_audio.play()
	var player  = interactor.controller
	if player: 
		
		player.set_physics_process(false) 
		player.global_transform = player.global_transform
		

	var tween = create_tween()
	tween.set_parallel(true)

	tween.tween_property(self, "global_rotation_degrees", Vector3.ZERO, 1.2)
	tween.tween_property(self, "global_position", original_transform.origin, 1.2)

	await tween.finished

	# movement simulation
	var slide_target := global_position + Vector3(20, -1, -10) # move dir
	var slide_tween = create_tween()
	carried_player = interactor.controller
	last_boat_pos = global_position
	slide_tween.tween_method(_move_boat_and_player, global_position, slide_target, 10.5)


	await slide_tween.finished

	go_to_final_scene()


func _move_boat_and_player(new_pos: Vector3):
	var delta := new_pos - last_boat_pos

	global_position = new_pos

	if carried_player:
		carried_player.global_position += delta

	last_boat_pos = new_pos


 
func go_to_final_scene():
	Telemetry.game_result = "won"
	GameManager.end_game()

 
# ===============
# AREA3D SINALS
# ===============

func _on_interactable_focused(interactor: Interactor) -> void:
	if repaired:
		show_hint("Boat is ready.", Color.ALICE_BLUE)
		return

	if Inventory.has_required_items():
		show_hint("Press E to repair boat", Color(1.0, 0.9, 0.3), false, true)

	else:
		show_hint("Not enough materials to repair", Color.AZURE)


func _on_interactable_interacted(interactor: Interactor) -> void:
	if repairing or repaired:
		return

	if not Inventory.has_required_items():
		show_hint("Not enough materials to repair", Color.RED, true, false)
		return

	start_repair(interactor)


func _on_interactable_unfocused(interactor: Interactor) -> void:
	hide_hint()




func show_hint(text: String, color: Color = Color.WHITE, blinking := false, pulsing := false) -> void:
	hint_label.text = text
	hint_label.visible = true

	# Kill previous tweens
	if hint_tween:
		hint_tween.kill()
	if pulse_tween:
		pulse_tween.kill()

	# Set base color
	hint_label.modulate = color
	hint_label.modulate.a = 0.0

	# Fade in
	hint_tween = create_tween()
	hint_tween.tween_property(hint_label, "modulate:a", 1.0, 0.2)

	# Blinking (for NOT ENOUGH MATERIALS)
	if blinking:
		pulse_tween = create_tween().set_loops()  # infinite
		pulse_tween.tween_property(hint_label, "modulate:a", 0.3, 0.4)
		pulse_tween.tween_property(hint_label, "modulate:a", 1.0, 0.4)

	# Pulsing (for READY TO REPAIR)
	if pulsing:
		pulse_tween = create_tween().set_loops()
		pulse_tween.tween_property(hint_label, "scale", Vector2.ONE * 1.05, 1.0)
		pulse_tween.tween_property(hint_label, "scale", Vector2.ONE, 1.0)

func hide_hint() -> void:
	if hint_tween:
		hint_tween.kill()
	if pulse_tween:
		pulse_tween.kill()

	var tween = create_tween()
	tween.tween_property(hint_label, "modulate:a", 0.0, 0.2)
	await tween.finished
	hint_label.visible = false


#func _on_interactable_body_entered(body: Node3D) -> void:
	#if body.is_in_group("Player"): 
		#if body.has_method("disable_swim"): 
			#body.disable_swim()
#
#
#func _on_interactable_body_exited(body: Node3D) -> void:
	#if body.is_in_group("Player"):
		#if body.has_method("enable_swim"):
			#body.enable_swim()
