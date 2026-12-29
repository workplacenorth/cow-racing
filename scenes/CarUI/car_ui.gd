extends PanelContainer

class_name CarUI

const FINISHED_ICON: Texture2D = preload("res://sprites/results-finish-flag.svg")
const DNF_ICON: Texture2D = preload("res://sprites/results-dnf.png")
const ARROW_KEYS_ICON: Texture2D = preload("res://sprites/arrow-keys.svg")
const GAME_CONTROLLER_ICON: Texture2D = preload("res://sprites/game-controller.svg")
const CPU_ICON: Texture2D = preload("res://sprites/cpu.svg")

@onready var margin: MarginContainer = $Margin
@onready var hbox: HBoxContainer = $Margin/HBox
@onready var accent: ColorRect = $Margin/HBox/Accent
@onready var portrait: TextureRect = $Margin/HBox/Portrait
@onready var info: VBoxContainer = $Margin/HBox/Info
@onready var header: HBoxContainer = $Margin/HBox/Info/Header
@onready var rank_label: Label = $Margin/HBox/Info/Header/RankLabel
@onready var name_label: Label = $Margin/HBox/Info/Header/NameLabel
@onready var time_label: Label = $Margin/HBox/Info/TimeLabel
@onready var status_row: HBoxContainer = $Margin/HBox/Info/StatusRow
@onready var status_icon: TextureRect = $Margin/HBox/Info/StatusRow/StatusBadge/StatusIcon
@onready var status_label: Label = $Margin/HBox/Info/StatusRow/StatusLabel
@onready var best_icon: TextureRect = $Margin/HBox/Info/BestRow/Icon
@onready var best_label: Label = $Margin/HBox/Info/BestRow/BestLabel

const LIVE_WIDTH := 224.0
const LIVE_HEIGHT := 36.0
const PLAYER_YELLOW := Color(1.0, 0.86, 0.15)
const INK := Color(0.13, 0.08, 0.04)

var race_state: CarRaceState

func _ready() -> void:
	var name_settings := LabelSettings.new()
	name_settings.font = name_label.get_theme_font("font")
	name_settings.font_size = name_label.get_theme_font_size("font_size")
	name_settings.font_color = name_label.get_theme_color("font_color")
	name_settings.shadow_color = Color.BLACK
	name_settings.shadow_offset = Vector2(0.8, 0.8)
	name_label.label_settings = name_settings

func setup(state: CarRaceState) -> void:
	race_state = state
	_prepare_live_layout(RaceSelection.is_driver_human(state.vehicle.driver_id))
	portrait.texture = state.vehicle.portrait
	accent.color = state.vehicle.car_color
	_write_name(state)
	update_state(state)
	show()

func update_state(state: CarRaceState) -> void:
	race_state = state
	rank_label.text = str(state.rank)
	_write_name(state)
	accent.color = state.vehicle.car_color

	if state.dnf:
		time_label.text = "--:--.--"
		status_icon.texture = DNF_ICON
		status_label.text = ""
	elif state.finished:
		time_label.text = format_time(state.finish_time)
		status_icon.texture = FINISHED_ICON
		status_label.text = ""
	else:
		time_label.text = format_time(state.current_time)
		status_icon.texture = _control_icon_for_driver(state.vehicle.driver_id)
		status_label.text = "%d / %d" % [state.laps_completed, state.target_laps]

func _control_icon_for_driver(driver_id: String) -> Texture2D:
	if not RaceSelection.is_driver_human(driver_id):
		return CPU_ICON
	var input_source: int = RaceSelection.get_input_source_for_driver(driver_id)
	match input_source:
		RaceSelection.InputSource.ARROWS:
			return ARROW_KEYS_ICON
	return GAME_CONTROLLER_ICON

## During the race: one line each, with the place, the cow, its name and how far it is behind.
func _prepare_live_layout(is_player: bool) -> void:
	custom_minimum_size = Vector2(LIVE_WIDTH, LIVE_HEIGHT)
	best_icon.hide()
	best_label.hide()
	status_row.hide()
	portrait.custom_minimum_size = Vector2(30, 30)
	hbox.add_theme_constant_override("separation", 6)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	rank_label.reparent(hbox)
	hbox.move_child(rank_label, 1)
	rank_label.show()
	rank_label.custom_minimum_size = Vector2(20, 0)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rank_label.add_theme_font_size_override("font_size", 24)
	time_label.reparent(header)
	time_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	time_label.add_theme_font_size_override("font_size", 15)
	name_label.label_settings.font_size = 18
	margin.add_theme_constant_override("margin_right", 8)
	var look := StyleBoxFlat.new()
	look.bg_color = PLAYER_YELLOW if is_player else Color(0.1, 0.07, 0.05, 0.78)
	look.set_corner_radius_all(5)
	add_theme_stylebox_override("panel", look)
	var ink := INK if is_player else Color.WHITE
	rank_label.add_theme_color_override("font_color", ink)
	time_label.add_theme_color_override("font_color", INK if is_player else Color(1.0, 0.9, 0.55))
	name_label.label_settings.font_color = ink
	name_label.label_settings.shadow_color = Color.TRANSPARENT if is_player else Color.BLACK

## How far behind the leader, in metres.
func show_gap(state: CarRaceState, leader: CarRaceState) -> void:
	if state.finished:
		time_label.text = "finished"
	elif state == leader:
		time_label.text = "leads"
	else:
		time_label.text = "+%d m" % roundi(maxf(0.0, leader.total_progress - state.total_progress))

func format_time(seconds: float) -> String:
	var safe_seconds := maxf(0.0, seconds)
	var minutes: int = int(safe_seconds / 60.0)
	var remaining := fmod(safe_seconds, 60.0)
	return "%02d:%05.2f" % [minutes, remaining]

func _write_name(state: CarRaceState) -> void:
	var is_player := RaceSelection.is_driver_human(state.vehicle.driver_id)
	name_label.text = state.vehicle.driver_name
	if is_player:
		name_label.text = "YOU" if RaceSelection.get_human_driver_ids().size() == 1 else "P%d" % (state.vehicle.get("player_slot") + 1)
