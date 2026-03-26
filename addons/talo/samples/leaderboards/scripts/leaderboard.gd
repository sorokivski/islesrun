extends Node2D

var entry_scene = preload("res://addons/talo/samples/leaderboards/entry.tscn")

@export var leaderboard_internal_name: String = ""
@export var include_archived: bool

@onready var leaderboard_name: Label = %LeaderboardName
@onready var entries_container: VBoxContainer = %Entries
@onready var info_label: Label = %InfoLabel
@onready var username: TextEdit = %Username
@onready var submit_button: Button = %Submit

var _entries_error: bool
var _filter: String = "All"
var _filter_idx: int

func _ready() -> void:
	var has_won = (Telemetry.game_result == "won")
	username.visible = has_won
	submit_button.visible = has_won
	print("has user won: ", has_won)
	
	leaderboard_name.text = leaderboard_name.text.replace("{leaderboard}", leaderboard_internal_name)
	print(" board name: ", leaderboard_internal_name)
	#await _load_entries()
	#_set_entry_count()

func load_leaderboard():
	 
	await _load_entries()
	_set_entry_count()

func _set_entry_count():
	if entries_container.get_child_count() == 0:
		info_label.text = "No entries yet!" if not _entries_error else "Failed loading leaderboard" 
	else:
		info_label.text = "%s entries" % entries_container.get_child_count()
		if _filter != "All":
			info_label.text += " (%s team)" % _filter

func _create_entry(entry: TaloLeaderboardEntry) -> void:
	var entry_instance = entry_scene.instantiate()
	entry_instance.set_data(entry)
	entries_container.add_child(entry_instance)

func _build_entries() -> void:
	for child in entries_container.get_children():
		child.queue_free()

	var entries = Talo.leaderboards.get_cached_entries(leaderboard_internal_name)

	for entry in entries:
		_create_entry(entry)

func _load_entries() -> void:
	var page := 0
	var done := false

	while !done:
		var options := Talo.leaderboards.GetEntriesOptions.new()
		options.page = page
		options.include_archived = include_archived

		var res := await Talo.leaderboards.get_entries(leaderboard_internal_name, options)

		if not is_instance_valid(res):
			_entries_error = true
			return

		var entries := res.entries
		var is_last_page := res.is_last_page

		if is_last_page:
			done = true
		else:
			page += 1

	_build_entries()

func _calculate_score() -> int:
	
	var stats = Telemetry.player_stats

	var base_score = stats.wood * 2 
	+ stats.metal * 4 + stats.hammer * 8 
	+ stats.apples_collected * 5 + stats.total_distance * 0.05
	
	var penalty_score = stats.total_death * 20 
	+ stats.rotten_apples_collected * 10 + stats.health_lost * 0.5 
	+ stats.time_floating * 0.1 + stats.time_idle * 0.05 + stats.total_death*8
	
	var skill_bonus = clamp(stats.distance_sprinting * 0.1, 0, 200) 
	+ clamp(stats.health_gained * 0.5, 0, 100)
	+ stats.gems_collected * 3 
	
	var raw_score = int(base_score - penalty_score + skill_bonus)

	return max(0, raw_score)

func _on_submit_pressed() -> void:
	if Telemetry.game_result != "won":
		info_label.text = "You must win to submit!"
		return
	if username.text.strip_edges() == "":
		info_label.text = "Enter username!"
		return

	await Talo.players.identify("username", username.text)
	await Telemetry.send_telemetry_to_talo()

	var score := _calculate_score()

	var res := await Talo.leaderboards.add_entry(
		leaderboard_internal_name,
		score,
		{
			"collected": Telemetry.player_stats.gems_collected + Telemetry.player_stats.apples_collected,
			"distance": Telemetry.player_stats.total_distance,
			"playtime": Telemetry.player_stats.total_playtime,
			"materials": Telemetry.player_stats.wood + Telemetry.player_stats.metal + Telemetry.player_stats.hammer,
			"deaths": Telemetry.player_stats.total_death,
			"lostxp": Telemetry.player_stats.health_lost, 
			"gainedxp": Telemetry.player_stats.health_gained
		}
	)

	if not is_instance_valid(res):
		info_label.text = "Failed to submit score"
		return

	info_label.text = "Score submitted: %s" % score

	await _load_entries()
	_set_entry_count()
	submit_button.disabled = true


func _on_back_pressed() -> void: 
	queue_free()
