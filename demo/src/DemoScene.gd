@tool
extends Node

@onready var terrain: Terrain3D = find_child("Terrain3D")

 
func _ready():
	if not Engine.is_editor_hint() and has_node("UI"):
		$UI.player = $Player
		var ocean_env := $Ocean
		ocean_env.player = $Player
		ocean_env.terrain = $NavigationRegion3D/Terrain3D
		#var dragon := $Dragon/DragonBody3D
		#dragon.terrain = $NavigationRegion3D/Terrain3D
		$UI.player.terrain = $NavigationRegion3D/Terrain3D
		$LandscapeElements/treew.terrain = $NavigationRegion3D/Terrain3D
		$UI.setup() 
	
	
	
