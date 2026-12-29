extends Control

class_name GameUI

@onready var result_background: TextureRect = $ResultBackground
@onready var result_shade: ColorRect = $ResultShade
@onready var live_container: MarginContainer = $MarginContainer
@onready var list: VBoxContainer = $MarginContainer/VBoxContainer
@onready var classification_countdown: Control = $ClassificationCountdown
@onready var classification_label: Label = $ClassificationCountdown/Label
@onready var classification_timer: ProgressBar = $ClassificationCountdown/Timer
@onready var race_again: Button = $RaceAgain
@onready var pause_overlay: Control = $PauseOverlay
@onready var pause_back_button: Button = $PauseOverlay/Panel/Back
@onready var pause_restart_button: Button = $PauseOverlay/Panel/Restart
@onready var pause_resume_button: Button = $PauseOverlay/Panel/Resume

const CAR_UI_SCENE: PackedScene = preload("res://scenes/CarUI/car_ui.tscn")
const RESULT_WIDTH: float = 760.0
const BACKGROUND_FADE_DURATION: float = 1.12
const REORDER_DURATION: float = 0.35

var _cards_by_vehicle: Dictionary = {}
var _active_cards: Array[CarUI] = []
var _reorder_tween: Tween
var _reorder_generation: int = 0
var _results_active: bool = false
var _restarting: bool = false
var _controller: RaceController
var _classification_duration: float = 0.0
var _classification_countdown_active: bool = false
var _paused: bool = false
var _lap_label: Label

func _ready() -> void:
	pause_overlay.hide()
	pause_back_button.pressed.connect(_return_to_menu_from_pause)
	pause_restart_button.pressed.connect(_restart_from_pause)
	pause_resume_button.pressed.connect(_resume_from_pause)

func setup(controller: RaceController, initial_standings: Array[CarRaceState]) -> void:
	_cards_by_vehicle.clear()
	_set_pause_audio(false)
	_paused = false
	get_tree().paused = false
	pause_overlay.hide()
	_controller = controller
	_classification_duration = 0.0
	_classification_countdown_active = false
	classification_countdown.hide()

	_active_cards.clear()
	_ensure_card_count(initial_standings.size())
	var card_nodes: Array[Node] = list.get_children()
	for card_node in card_nodes:
		(card_node as CarUI).hide()
	for index in initial_standings.size():
		var state: CarRaceState = initial_standings[index]
		var card := card_nodes[index] as CarUI
		card.setup(state)
		_active_cards.append(card)
		_cards_by_vehicle[state.vehicle] = card
		list.move_child(card, index)

	if not controller.standings_updated.is_connected(_on_standings_updated):
		controller.standings_updated.connect(_on_standings_updated)
	if not controller.classification_started.is_connected(_on_classification_started):
		controller.classification_started.connect(_on_classification_started)
	if not controller.race_finished.is_connected(_on_race_finished):
		controller.race_finished.connect(_on_race_finished)
	if not race_again.pressed.is_connected(_restart_race):
		race_again.pressed.connect(_restart_race)
	_apply_initial_standings(initial_standings)
	_add_lap_label()
	_add_touch_buttons()
	_write_lap(initial_standings)

## One lap count and one clock above the list, instead of a clock for every cow.
func _add_lap_label() -> void:
	if _lap_label != null:
		return
	_lap_label = Label.new()
	_lap_label.position = Vector2(8, 4)
	_lap_label.custom_minimum_size = Vector2(196, 0)
	_lap_label.add_theme_font_override("font", preload("res://fonts/Ezarion-Bold.ttf"))
	_lap_label.add_theme_font_size_override("font_size", 20)
	_lap_label.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.05))
	_lap_label.add_theme_constant_override("outline_size", 6)
	add_child(_lap_label)
	move_child(_lap_label, live_container.get_index() + 1)
	live_container.add_theme_constant_override("margin_top", 36)
	list.add_theme_constant_override("separation", 3)

## What the T and V keys do, for a phone. The pause menu has room for them.
func _add_touch_buttons() -> void:
	if not Touch.on:
		return
	classification_countdown.position.x -= 170.0 # clear of the pause button
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	pause_overlay.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	line.offset_top = 74.0
	line.offset_bottom = 130.0
	line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var actions := {
		"TUNE": func() -> void: _controller.tuning.open(),
		"CAMERA": func() -> void:
			Handling.follow_camera = not Handling.follow_camera
			Handling.save()
			_resume_from_pause(),
	}
	for title: String in actions:
		var button := Button.new()
		button.text = title
		button.custom_minimum_size = Vector2(150, 56)
		button.theme_type_variation = &"CompactButton"
		button.add_theme_font_override("font", preload("res://fonts/Ezarion-Bold.ttf"))
		button.add_theme_font_size_override("font_size", 22)
		button.pressed.connect(actions[title])
		line.add_child(button)

func _write_lap(standings: Array) -> void:
	var shown := standings[0] as CarRaceState
	if RaceSelection.get_human_driver_ids().size() == 1:
		for state: CarRaceState in standings:
			if RaceSelection.is_driver_human(state.vehicle.driver_id):
				shown = state
	var seconds := shown.current_time
	if RaceSelection.practice:
		list.hide()
		seconds = shown.lap_time()
		_lap_label.text = "Practice lap %d    %d:%04.1f" % [shown.laps_completed + 1, int(seconds / 60.0), fmod(seconds, 60.0)]
		return
	_lap_label.text = "Lap %d of %d    %d:%04.1f" % [
		mini(shown.laps_completed + 1, shown.target_laps), shown.target_laps, int(seconds / 60.0), fmod(seconds, 60.0),
	]

func _ensure_card_count(required_count: int) -> void:
	while list.get_child_count() < required_count:
		var card := CAR_UI_SCENE.instantiate() as CarUI
		card.name = "CarUI%d" % (list.get_child_count() + 1)
		card.hide()
		list.add_child(card)

func is_results_active() -> bool:
	return _results_active

func toggle_pause() -> void:
	if _results_active or _restarting:
		return

	_paused = not _paused
	_set_pause_audio(_paused)
	get_tree().paused = _paused
	if _paused:
		pause_overlay.show()
		pause_resume_button.grab_focus()
	else:
		pause_overlay.hide()

func _resume_from_pause() -> void:
	if not _paused:
		return

	_set_pause_audio(false)
	_paused = false
	get_tree().paused = false
	pause_overlay.hide()

func _return_to_menu_from_pause() -> void:
	if not _paused:
		return

	_set_pause_audio(false)
	_paused = false
	get_tree().paused = false
	pause_overlay.hide()
	_controller.return_to_menu()

func _restart_from_pause() -> void:
	if not _paused:
		return

	_set_pause_audio(false)
	_paused = false
	get_tree().paused = false
	_controller.restart_race()



func _set_pause_audio(paused: bool) -> void:
	for node in get_tree().root.find_children("*", "", true, false):
		if node.get_meta(&"ui_interaction_audio", false):
			continue
		if node is AudioStreamPlayer:
			(node as AudioStreamPlayer).stream_paused = paused
		elif node is AudioStreamPlayer2D:
			(node as AudioStreamPlayer2D).stream_paused = paused
		elif node is AudioStreamPlayer3D:
			(node as AudioStreamPlayer3D).stream_paused = paused

func _process(_delta: float) -> void:
	if not _classification_countdown_active or _controller == null:
		return

	var remaining := maxf(0.0, _controller.classification_time_remaining)
	var progress := 0.0
	if _classification_duration > 0.0:
		progress = remaining / _classification_duration * 100.0
	classification_timer.value = progress
	classification_label.text = str(ceili(remaining))

func _on_classification_started(duration: float) -> void:
	_classification_duration = duration
	_classification_countdown_active = true
	classification_timer.value = 100.0
	classification_label.text = str(ceili(duration))
	classification_countdown.show()

func _apply_initial_standings(current_standings: Array) -> void:
	for index in current_standings.size():
		var state := current_standings[index] as CarRaceState
		var card := _cards_by_vehicle.get(state.vehicle) as CarUI
		if card == null:
			continue

		card.update_state(state)
		card.show_gap(state, current_standings[0])
		list.move_child(card, index)

func _on_standings_updated(current_standings: Array) -> void:
	if _results_active:
		return

	for state_value in current_standings:
		var state := state_value as CarRaceState
		var card := _cards_by_vehicle.get(state.vehicle) as CarUI
		if card != null:
			card.update_state(state)
			card.show_gap(state, current_standings[0])
	_write_lap(current_standings)

	if _order_changed(current_standings):
		_animate_reorder(current_standings.duplicate())

func _order_changed(current_standings: Array) -> bool:
	for index in current_standings.size():
		var state := current_standings[index] as CarRaceState
		var desired_card := _cards_by_vehicle.get(state.vehicle) as CarUI
		if list.get_child(index) != desired_card:
			return true
	return false

var _reorder_queued_standings: Array = []

func _animate_reorder(current_standings: Array) -> void:
	# If a glide is already running, queue the latest order so it never stutters mid-glide
	if _reorder_tween != null and _reorder_tween.is_valid():
		_reorder_queued_standings = current_standings.duplicate()
		return

	_reorder_generation += 1
	var generation: int = _reorder_generation
	var current_positions: Dictionary = {}
	var previous_indices: Dictionary = {}
	for i in list.get_child_count():
		var child := list.get_child(i)
		if child is CarUI:
			previous_indices[child] = i
			current_positions[child] = (child as CarUI).global_position

	for index in current_standings.size():
		var state := current_standings[index] as CarRaceState
		var card := _cards_by_vehicle.get(state.vehicle) as CarUI
		if card != null:
			list.move_child(card, index)

	await list.sort_children
	if _results_active or generation != _reorder_generation:
		return

	_reorder_tween = create_tween()
	_reorder_tween.set_parallel(true)

	for new_index in current_standings.size():
		var state := current_standings[new_index] as CarRaceState
		var card := _cards_by_vehicle.get(state.vehicle) as CarUI
		if card == null or not current_positions.has(card):
			continue

		var old_index: int = int(previous_indices.get(card, new_index))
		var target_position: Vector2 = card.global_position
		var start_position: Vector2 = current_positions[card]
		card.global_position = start_position
		card.modulate.a = 1.0
		card.z_index = 10 if new_index < old_index else 0

		_reorder_tween.tween_property(
			card,
			"global_position:y",
			target_position.y,
			REORDER_DURATION
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_reorder_tween.chain().tween_callback(func() -> void:
		_reset_reorder_card_visuals()
		_reorder_tween = null
		if not _reorder_queued_standings.is_empty() and not _results_active:
			var next_order: Array = _reorder_queued_standings
			_reorder_queued_standings = []
			_animate_reorder(next_order)
	)

func _reset_reorder_card_visuals() -> void:
	for card in _active_cards:
		card.modulate.a = 1.0
		card.scale = Vector2.ONE
		card.z_index = 0

func _on_race_finished(final_standings: Array) -> void:
	_results_active = true
	_reorder_generation += 1
	if _reorder_tween != null and _reorder_tween.is_valid():
		_reorder_queued_standings.clear()
		_reorder_tween.kill()
	_reorder_tween = null
	_reset_reorder_card_visuals()
	for state_value in final_standings:
		var state := state_value as CarRaceState
		if state.vehicle != null:
			state.vehicle.fade_engine_sound()
	_classification_countdown_active = false
	classification_countdown.hide()
	result_background.show()
	result_shade.show()
	AudioPlayer.play_result(_did_player_win(final_standings))

	var background_tween := create_tween()
	background_tween.set_parallel(true)
	background_tween.set_trans(Tween.TRANS_QUART)
	background_tween.set_ease(Tween.EASE_OUT)
	background_tween.tween_property(
		result_background,
		"modulate",
		Color.WHITE,
		BACKGROUND_FADE_DURATION
	)
	background_tween.tween_property(
		result_shade,
		"modulate",
		Color.WHITE,
		BACKGROUND_FADE_DURATION
	)

	_show_race_again()

	var table := ResultsTable.new()
	add_child(table)
	move_child(table, race_again.get_index())
	table.fill(final_standings)
	table.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	table.offset_left = -RESULT_WIDTH * 0.5
	table.offset_right = RESULT_WIDTH * 0.5
	table.offset_top = 60.0 # below the game title in the picture
	table.modulate.a = 0.0
	background_tween.tween_property(table, "modulate:a", 1.0, 0.5)

	live_container.hide()
	_lap_label.hide()

func _did_player_win(final_standings: Array) -> bool:
	var has_human_driver := false
	for state_value in final_standings:
		var state := state_value as CarRaceState
		if not RaceSelection.is_driver_human(state.vehicle.driver_id):
			continue
		has_human_driver = true
		return state.winner
	return not has_human_driver

func _show_race_again() -> void:
	race_again.modulate = Color(1, 1, 1, 0)
	if Touch.on:
		race_again.custom_minimum_size = Vector2(88, 88)
		race_again.offset_left = -96.0
		race_again.offset_top = -96.0
	race_again.show()
	race_again.grab_focus()

	var intro_tween := create_tween()
	intro_tween.tween_interval(0.6)
	intro_tween.tween_property(race_again, "modulate", Color.WHITE, 0.6).set_trans(
		Tween.TRANS_QUART
	).set_ease(Tween.EASE_OUT)

func _restart_race() -> void:
	if _restarting:
		return

	_restarting = true
	race_again.disabled = true
	await NavButtonAnimation.play(race_again)
	SceneTransition.transition_to_menu()
