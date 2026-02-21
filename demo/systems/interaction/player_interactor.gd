extends Interactor

@onready var interact_audio: AudioStreamPlayer3D = $interactAudioStreamPlayer3D
@export var player: CharacterBody3D

var cached_closest: Interactable

func _ready() -> void:
	controller = player

func _physics_process(_delta: float) -> void:
	var new_closest: Interactable = get_closest_interactable()
	 
	if new_closest != cached_closest:
		if is_instance_valid(cached_closest):
			unfocus(cached_closest)
		if new_closest:
			focus(new_closest)

		cached_closest = new_closest

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if is_instance_valid(cached_closest):
			interact(cached_closest)
			_play_sound()

func _on_area_exited(area: Interactable) -> void:
	if cached_closest == area:
		unfocus(area)


func _play_sound() -> void:
	if interact_audio.playing:
		interact_audio.stop() 
	interact_audio.play()
