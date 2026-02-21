extends Node3D

@export var value := 10.0
@export var affects_health := true
@export var auto_cleanup_time := -1.0  

@onready var interactable: Interactable = $Interactable
@onready var mesh: Node3D = find_child("Sketchfab_model", true, false)

var base_scale: Vector3
var focus_tween: Tween
@export var falling := false

func _ready():
	if mesh == null:
		push_error("Collectible mesh not found.")
		return

	base_scale = mesh.scale
	interactable.monitoring = false
	
	if auto_cleanup_time > 0:
		await get_tree().create_timer(auto_cleanup_time).timeout
		fade_and_destroy()

func enable_interaction():
	falling = false
	interactable.monitoring = true

func _on_interactable_focused(_interactor):
	if falling or mesh == null:
		return
	
	if focus_tween:
		focus_tween.kill()
	
	focus_tween = create_tween()
	focus_tween.tween_property(mesh, "scale", base_scale * 1.2, 0.15)

func _on_interactable_unfocused(_interactor):
	if falling or mesh == null:
		return
	
	if focus_tween:
		focus_tween.kill()
	
	focus_tween = create_tween()
	focus_tween.tween_property(mesh, "scale", base_scale, 0.15)

func play_pickup_and_destroy():
	interactable.queue_free()
	
	if mesh == null:
		queue_free()
		return
	
	var tween = create_tween()
	tween.tween_property(mesh, "scale", Vector3.ZERO, 0.25)
	await tween.finished
	queue_free()

func fade_and_destroy():
	interactable.queue_free()
	
	if mesh == null:
		queue_free()
		return
	
	var tween = create_tween()
	tween.tween_property(mesh, "scale", Vector3.ZERO, 0.3)
	await tween.finished
	queue_free()
