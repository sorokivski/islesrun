extends Node
#
#var active := false
#var t := 0.0
#
#func activate_sway():
	#active = true
	#t = 0.0
#
#func _process(delta):
	#if not active:
		#return
	#t += delta
	#var cam = get_parent().get_node("Camera3D")
	#cam.rotation.z = sin(t * 1.5) * 0.15
	#cam.rotation.x = sin(t * 0.8) * 0.1
