extends Control

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var continue_button: Button = $Button


signal intro_finished



func _ready():
	anim.play("intro")


 
