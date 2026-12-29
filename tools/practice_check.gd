extends Node3D

## Plays practice mode with a computer at the wheel and checks what it changes and what it saves:
##   godot --headless --fixed-fps 60 res://tools/practice_check.tscn

var _failed := 0

func _ready() -> void:
	var had_file := FileAccess.file_exists(Handling.PATH)
	var kept_file := FileAccess.get_file_as_bytes(Handling.PATH) if had_file else PackedByteArray()
	Handling.back_to_standard()
	Handling.choose("power", 20.0)
	RaceSelection.selected_weather = "rain"
	PracticeCoach.start_over()
	RaceSelection.start_practice()
	var track := (load("res://scenes/tracks/paris.tscn") as PackedScene).instantiate()
	add_child(track)
	var race := track.get_node("RaceController") as RaceController
	await race.race_started
	_check("one cow, alone", race.standings.size() == 1 and race.standings[0].vehicle is PlayerCar)
	var coach := race.coach
	var state := race.standings[0]
	var points := race.waypoint_generator.waypoints
	_check("starts at the player's own number", coach.key() == "power" and is_equal_approx(Handling.power, 20.0))
	coach.use_level(2)
	for lap in 3:
		await _drive_lap(state, points)
		_check("lap %d stays on high power" % (lap + 1), coach.key() == "power" and is_equal_approx(Handling.power, 30.0))
		_check("only whole laps are timed", (coach.entry()["best"][2] > 0.0) == (lap > 0))
	Handling.save()
	_check("a level being tried is not saved", is_equal_approx(_saved("power"), 20.0))
	coach.use_level(0)
	_check("switches on the same setting", coach.key() == "power" and is_equal_approx(Handling.power, 12.0))
	_check("nothing on the list yet", not coach._choices.visible)
	coach.use_level(2)
	coach.move(1)
	_check("next keeps and saves the level", coach.key() == "grip" and not _saved("power") and is_equal_approx(Handling.power, 30.0))
	_check("list has one line", coach._choice_grid.get_child_count() == 3)
	coach.move(1)
	_check("passing by changes nothing", is_equal_approx(Handling.grip, Handling.SETTINGS["grip"][0]) and not _saved("grip"))
	coach.move(-1)
	coach.move(-1)
	_check("back shows the same levels", coach.key() == "power" and coach.entry()["levels"] == [12.0, 20.0, 30.0] and coach.entry()["level"] == 2)
	_check("list has a line for each setting", coach._choice_grid.get_child_count() == 9)
	coach.use_level(1)
	coach.move(1)
	_check("a choice can be changed", is_equal_approx(_saved("power"), 20.0) and coach._choice_grid.get_child_count() == 9)
	coach.move(1)
	coach.move(1)
	Handling.choose("gravity", 4.0)
	_check("a moved slider gives new levels", coach.key() == "gravity" and is_equal_approx(coach.entry()["levels"][2], 4.0))
	coach.use_level(0)
	for setting: String in PracticeCoach.SPREAD:
		for own: float in [Handling.SETTINGS[setting][1], Handling.SETTINGS[setting][0], Handling.SETTINGS[setting][2]]:
			var found := PracticeCoach.levels_for(setting, own)
			var fits: bool = found[0] < found[1] and found[1] < found[2] and is_equal_approx(found[found[3]], own) \
				and found[0] >= Handling.SETTINGS[setting][1] - 0.001 and found[2] <= Handling.SETTINGS[setting][2] + 0.001
			if not fits:
				_check("levels for %s at %.2f %s" % [setting, own, found], false)
	track.queue_free()
	await get_tree().process_frame
	_check("leaving restores the numbers", is_equal_approx(Handling.gravity, 4.0))
	RaceSelection.end_practice()
	_check("leaving restores the race", RaceSelection.get_active_driver_ids().size() == 6 and RaceSelection.selected_weather == "rain")
	if had_file:
		FileAccess.open(Handling.PATH, FileAccess.WRITE).store_buffer(kept_file)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Handling.PATH))
	print("RESULT %d failed" % _failed)
	get_tree().quit(_failed)

## Carried round the road, since there is nobody to steer.
func _drive_lap(state: CarRaceState, points: Array) -> void:
	var lap := state.laps_completed
	var index := state.waypoint_segment_index
	while state.laps_completed == lap:
		index = (index + 1) % points.size()
		state.car.global_position = points[index].center + Vector3.UP * 1.2
		state.car.linear_velocity = Vector3.ZERO
		await get_tree().physics_frame
		await get_tree().process_frame
		await get_tree().process_frame

func _saved(key: String) -> Variant:
	var file := ConfigFile.new()
	file.load(Handling.PATH)
	return file.get_value("handling", key, 0.0)

func _check(what: String, passed: bool) -> void:
	_failed += int(not passed)
	print("RESULT %s %s" % ["ok  " if passed else "FAIL", what])
