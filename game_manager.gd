extends Node

const MAIN_SCENE_PATH := "res://demo/Demo.tscn"
const END_SCENE_PATH := "res://demo/components/EndScene.tscn"

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		
		match event.keycode:
			KEY_F11:
				_toggle_fullscreen()
			
			KEY_ESCAPE, KEY_F12:
				_release_mouse()


func _toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _release_mouse() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _capture_mouse() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func end_game():
	_release_mouse() 
	get_tree().change_scene_to_file(END_SCENE_PATH)


func restart_game():
	# Reset inventory
	for key in Inventory.items:
		Inventory.items[key] = 0
	
	_capture_mouse()
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func quit_game():
	get_tree().quit()
