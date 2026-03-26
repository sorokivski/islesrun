extends Node

var session_start_time: float
var session_saved := false
var game_result := "unfinished"


var player_stats := {
	"total_playtime": 0.0,
	"total_jumps": 0,
	"total_death": 0,
	"total_distance": 0.0,
	"distance_sprinting": 0.0,
	"time_idle": 0.0,
	"time_running": 0.0,
	"time_swimming": 0.0,
	"time_floating": 0.0,
	"time_in_water": 0.0,
	"health_gained": 0.0,
	"health_lost": 0.0,
	"objects_interacted": 0,
	"gems_collected": 0,
	"apples_collected": 0,
	"rotten_apples_collected": 0,
	"wood": 0,
	"metal": 0,
	"hammer": 0
}

var performance_stats := {
	"avg_fps": 0.0,
	"min_fps": 9999.0,
	"max_fps": 0.0,
	"memory_peak_mb": 0.0,
	"physics_time_avg": 0.0,
	"draw_calls_avg": 0.0,
}
#idk how many were spawned in general
var scene_objects := {
	"apples": 0,
	"gems": 0
}

var perf_timer := 0.0
 
	 
func _ready():
	session_start_time = Time.get_ticks_msec() / 1000.0
	set_process(true)

func _process(delta):
	player_stats.total_playtime += delta
	perf_timer += delta
	if perf_timer >= 1.0:
		perf_timer = 0.0
		sample_performance()


# PLAYER-RELATED

func add_distance(amount: float, sprinting: bool):
	player_stats.total_distance += amount
	if sprinting:
		player_stats.distance_sprinting += amount


 
func add_state_time(delta: float, state: String):
	match state:
		"idle":
			player_stats.time_idle += delta
		"run":
			player_stats.time_running += delta
		"swim":
			player_stats.time_swimming += delta
		"float":
			player_stats.time_floating += delta

#ITEMS RELATED

func increment_scene_object(type: String):
	if not scene_objects.has(type):
		push_warning("Unknown scene object type: " + type)
		return
	
	scene_objects[type] += 1

# SYS RELATED

func sample_performance():
	var fps = Performance.get_monitor(Performance.TIME_FPS)
	var mem = Performance.get_monitor(Performance.MEMORY_STATIC) / 1024.0 / 1024.0
	
	performance_stats.avg_fps = (performance_stats.avg_fps + fps) * 0.5
	performance_stats.min_fps = min(performance_stats.min_fps, fps)
	performance_stats.max_fps = max(performance_stats.max_fps, fps)
	performance_stats.memory_peak_mb = max(performance_stats.memory_peak_mb, mem)



# END GAME

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_safe_save("WM_CLOSE_REQUEST")

func _exit_tree():
	_safe_save("EXIT_TREE")


func _safe_save(reason: String):
	if session_saved:
		return
	
	session_saved = true
	print("Saving session due to:", reason)
	if OS.is_debug_build():
		save_session()


func save_session():
	var dir_path = "user://gameplay_stats/"
	
	if not DirAccess.dir_exists_absolute(dir_path):
		DirAccess.make_dir_absolute(dir_path)

	var timestamp = Time.get_datetime_string_from_system().replace(":", "-")
	var filename = dir_path + "session_" + timestamp + ".json"

	var file = FileAccess.open(filename, FileAccess.WRITE)
	print("Absolute path:", ProjectSettings.globalize_path(filename))

	if file:
		file.store_string(JSON.stringify({
			"player": player_stats,
			"performance": performance_stats,
			"collected_objects": scene_objects,
			"result": game_result,
			"timestamp": timestamp
		}, "\t"))
		file.close()


func send_telemetry_to_talo() -> void:
	var stats = Telemetry.player_stats
	if player_stats.total_playtime < 15:
		return
	await Talo.stats.track("deaths", stats.total_death)
	await Talo.stats.track("distance", stats.total_distance)
	await Talo.stats.track("rotten_apples", stats.gems_collected)
	await Talo.stats.track("apples", stats.apples_collected)
	await Talo.stats.track("wood", stats.wood)
	await Talo.stats.track("metal", stats.metal)
	await Talo.stats.track("hammer", stats.hammer)
	await Talo.stats.track("watertime", stats.time_in_water)
	await Talo.stats.track("jumps", stats.total_jumps)
	await Talo.stats.track("gems", stats.gems_collected)
	await Talo.stats.track("obj_interacted", stats.objects_interacted)
