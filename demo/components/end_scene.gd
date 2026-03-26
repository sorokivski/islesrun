extends Control


@onready var stats_label: Label = $StatsLabel
@onready var title_label: Label = $Label
@onready var restart_button: Button = $RestartContainer/RestartButton
@onready var quit_button: Button = $QuitContainer/QuitButton
@onready var congrats_audio = $congratsAudioStreamPlayer2D
@onready var died_audio = $diedAudioStreamPlayer2D
 
func _ready():
	_update_end_screen()
	await get_tree().process_frame
	$AnimationPlayer.play("end")



func _update_end_screen():
	 

	# Title based on result
	match Telemetry.game_result:
		"won":
			title_label.text = "CONGRATULATIONS\nYOU CAN LEAVE BOREDOM ISLAND NOW :)"
			congrats_audio.play()
		"drown":
			title_label.text = "GAME OVER\nYou Drowned"
		"died":
			title_label.text = "GAME OVER\nYou Died"
			died_audio.play()
		_:
			title_label.text = "GAME OVER"

	# Extract only requested stats
	var wood = Telemetry.player_stats.wood
	var metal = Telemetry.player_stats.metal 
	var hammer = Telemetry.player_stats.hammer 
	var time = Telemetry.player_stats.total_playtime
	var distance = Telemetry.player_stats.total_distance
	var deaths = Telemetry.player_stats.total_death

	stats_label.text = \
		"BTW YOUR STATS\n\n" + \
		"Wood: %d\n" % wood + \
		"Metal: %d\n" % metal + \
		"Hammers: %d\n\n" % hammer + \
		"Playtime: %.1f sec\n" % time + \
		"Death number: %d \n" % deaths + \
		"Distance: %.1f m\n" % distance


func _on_quit_button_pressed() -> void:
	GameManager.quit_game()


func _on_restart_button_pressed() -> void:
	GameManager.restart_game()


func _on_button_pressed() -> void:
	var scene = load("res://addons/talo/samples/leaderboards/leaderboard.tscn").instantiate()
	get_tree().current_scene.add_child(scene)
	
	await scene.load_leaderboard()
