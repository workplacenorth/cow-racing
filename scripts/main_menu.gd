extends Control

const DRIVER_SELECTION_SCENE := "res://scenes/options_menu.tscn"
const DAY_ICON: Texture2D = preload("res://sprites/daytime-day.svg")
const NIGHT_ICON: Texture2D = preload("res://sprites/daytime-night.svg")
const WEATHER_ICONS: Dictionary = {
	RaceSelection.WEATHER_FAIR: preload("res://sprites/weather-fair.svg"),
	RaceSelection.WEATHER_RAIN: preload("res://sprites/weather-rain.svg"),
	RaceSelection.WEATHER_SNOW: preload("res://sprites/weather-snow.svg"),
}
const LAPS_ICONS: Dictionary = {
	1: preload("res://sprites/laps-one.svg"),
	2: preload("res://sprites/laps-two.svg"),
	3: preload("res://sprites/laps-three.svg"),
}
const CPU_ICON: Texture2D = preload("res://sprites/cpu.svg")
const QUIT_ICON: Texture2D = preload("res://sprites/quit.svg")

const TRACK_SCENES: Array[String] = [
	"res://scenes/tracks/paris.tscn",
	"res://scenes/tracks/milkyway.tscn",
	"res://scenes/tracks/marseille.tscn",
	"res://scenes/tracks/limoges.tscn",
	"res://scenes/tracks/lyon.tscn",
]

## Drawn beforehand by tools/render_previews.tscn, so that the menu opens at once.
const TRACK_PICTURES: Array[Texture2D] = [
	preload("res://sprites/tracks/paris.jpg"),
	preload("res://sprites/tracks/milkyway.jpg"),
	preload("res://sprites/tracks/marseille.jpg"),
	preload("res://sprites/tracks/limoges.jpg"),
	preload("res://sprites/tracks/lyon.jpg"),
]

const CARD := Vector2(280, 158)
const CARD_GAP := 22.0
const CARDS_TOP := 88.0
const CARDS_IN_ROW := 3
const TITLE_SIZE := 32

const SELECTED_SCALE := Vector2.ONE
const NORMAL_SCALE := Vector2.ONE
const SELECTED_SHADE := Color(0, 0, 0, 0.04)
const NORMAL_SHADE := Color(0, 0, 0, 0.28)
const SELECTED_LABEL_COLOR := UIColors.SELECTED_LABEL_COLOR
const NORMAL_LABEL_COLOR := UIColors.NORMAL_LABEL_COLOR
const INTRO_DURATION: float = 0.8
const INTRO_STAGGER: float = 0.14

@onready var options_button: Button = $Options
@onready var quit_button: Button = $Quit
@onready var quit_icon: TextureRect = $Quit/Icon
@onready var selected_driver_portrait: TextureRect = $Options/Portrait
@onready var selected_laps_icon: TextureRect = $Options/LapIcon
@onready var selected_time_icon: TextureRect = $Options/TimeIcon
@onready var selected_weather_icon: TextureRect = $Options/WeatherIcon
@onready var track_buttons: Array[Button] = [
	$TrackGrid/Paris,
	$TrackGrid/MilkyWay,
	$TrackGrid/Marseille,
	$TrackGrid/Limoges,
	$TrackGrid/Lyon,
]
@onready var selectable_buttons: Array[Button] = [
	$TrackGrid/Paris,
	$TrackGrid/MilkyWay,
	$TrackGrid/Marseille,
	$TrackGrid/Limoges,
	$TrackGrid/Lyon,
	$Options,
	$Quit,
]
@onready var previews: Array[TextureRect] = [
	$TrackGrid/Paris/Preview,
	$TrackGrid/MilkyWay/Preview,
	$TrackGrid/Marseille/Preview,
	$TrackGrid/Limoges/Preview,
	$TrackGrid/Lyon/Preview,
]
@onready var selection_shades: Array[ColorRect] = [
	$TrackGrid/Paris/Shade,
	$TrackGrid/MilkyWay/Shade,
	$TrackGrid/Marseille/Shade,
	$TrackGrid/Limoges/Shade,
	$TrackGrid/Lyon/Shade,
	$Options/Shade,
]
@onready var selection_frames: Array[Panel] = [
	$TrackGrid/Paris/SelectionFrame,
	$TrackGrid/MilkyWay/SelectionFrame,
	$TrackGrid/Marseille/SelectionFrame,
	$TrackGrid/Limoges/SelectionFrame,
	$TrackGrid/Lyon/SelectionFrame,
]
@onready var selection_labels: Array[Control] = [
	$TrackGrid/Paris/CityLabel,
	$TrackGrid/MilkyWay/CityLabel,
	$TrackGrid/Marseille/CityLabel,
	$TrackGrid/Limoges/CityLabel,
	$TrackGrid/Lyon/CityLabel,
	$Options/LapIcon,
	$Quit/Icon,
]
var _button_tweens: Dictionary = {}
var _selected_index: int = 0
var _startup_hover_locked: bool = true
var _launching: bool = false
var _practice_button: Button

func _ready() -> void:
	RaceSelection.end_practice()
	if OS.has_feature("arm64") or OS.has_feature("arm32"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var win := get_window()
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		win.content_scale_size = Vector2i(960, 540)
		var vp := get_viewport()
		vp.use_hdr_2d = false
		vp.use_occlusion_culling = false
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.scaling_3d_scale = 1.0

	_lay_out_tracks()
	for index in track_buttons.size():
		previews[index].texture = TRACK_PICTURES[index]
		track_buttons[index].pressed.connect(_launch_track.bind(index))

	_add_practice_button()
	options_button.pressed.connect(_open_options)
	quit_button.pressed.connect(_quit_game)
	quit_icon.texture = QUIT_ICON
	if OS.has_feature("web"):
		quit_button.hide()
		quit_button.focus_mode = Control.FOCUS_NONE
	for index in selectable_buttons.size():
		selectable_buttons[index].focus_entered.connect(_select_button.bind(index))
		if index < track_buttons.size():
			selectable_buttons[index].mouse_entered.connect(_hover_button.bind(index))

	_initialize_selection.call_deferred()


## Rows of three, the last one centred, joined up for the arrow keys.
func _lay_out_tracks() -> void:
	var count := track_buttons.size()
	for index in count:
		var row := index / CARDS_IN_ROW
		var in_row := mini(CARDS_IN_ROW, count - row * CARDS_IN_ROW)
		var button := track_buttons[index]
		button.size = CARD
		button.position = Vector2(
			480.0 + (index % CARDS_IN_ROW - in_row * 0.5) * (CARD.x + CARD_GAP) + CARD_GAP * 0.5,
			CARDS_TOP + row * (CARD.y + CARD_GAP)
		)
		button.focus_neighbor_left = button.get_path_to(track_buttons[posmod(index - 1, count)])
		button.focus_neighbor_right = button.get_path_to(track_buttons[(index + 1) % count])
		if row > 0:
			button.focus_neighbor_top = button.get_path_to(track_buttons[index - CARDS_IN_ROW])
		var below := index + CARDS_IN_ROW
		if row == 0:
			button.focus_neighbor_bottom = button.get_path_to(track_buttons[mini(below, count - 1)])

func _add_practice_button() -> void:
	_practice_button = Button.new()
	_practice_button.name = "Practice"
	_practice_button.text = "PRACTICE"
	_practice_button.theme_type_variation = &"CompactButton"
	_practice_button.add_theme_font_override("font", preload("res://fonts/Ezarion-Bold.ttf"))
	_practice_button.add_theme_font_size_override("font_size", 24)
	add_child(_practice_button)
	_practice_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_practice_button.offset_left = -441
	_practice_button.offset_right = -271
	_practice_button.offset_top = options_button.offset_top
	_practice_button.offset_bottom = options_button.offset_bottom
	_practice_button.focus_neighbor_right = _practice_button.get_path_to(options_button)
	_practice_button.focus_neighbor_top = _practice_button.get_path_to(track_buttons[-1])
	options_button.focus_neighbor_left = options_button.get_path_to(_practice_button)
	options_button.focus_neighbor_top = options_button.get_path_to(track_buttons[-1])
	for index in range(CARDS_IN_ROW, track_buttons.size()):
		track_buttons[index].focus_neighbor_bottom = track_buttons[index].get_path_to(_practice_button)
	_practice_button.focus_entered.connect(_select_button.bind(-1))
	_practice_button.pressed.connect(_start_practice)

## Always on the first track, the one that is being tuned.
func _start_practice() -> void:
	if _launching:
		return
	PracticeCoach.start_over()
	RaceSelection.start_practice()
	_launch_track(0)

func _initialize_selection() -> void:
	await get_tree().process_frame
	RaceSelection.prepare_next_race()
	for index in selectable_buttons.size():
		selectable_buttons[index].modulate = Color(1, 1, 1, 0)

	if _all_drivers_cpu():
		selected_driver_portrait.texture = CPU_ICON
	else:
		var selected_profile := DriverRoster.get_profile(RaceSelection.selected_driver_id)
		selected_driver_portrait.texture = selected_profile["portrait"]
	selected_laps_icon.texture = LAPS_ICONS.get(RaceSelection.selected_laps, LAPS_ICONS[2])
	selected_time_icon.texture = NIGHT_ICON if RaceSelection.night_enabled else DAY_ICON
	selected_weather_icon.texture = WEATHER_ICONS.get(
		RaceSelection.selected_weather,
		WEATHER_ICONS[RaceSelection.WEATHER_FAIR]
	)

	var initial_focus_index := 0
	if (
		SceneTransition.consume_main_menu_focus_target() == &"quit"
		and quit_button.visible
	):
		initial_focus_index = selectable_buttons.find(quit_button)
	_select_button(initial_focus_index)
	selectable_buttons[initial_focus_index].grab_focus()
	if not WarmUp.is_open:
		await WarmUp.opened
	_play_intro()
	_unlock_startup_hover.call_deferred()

func _all_drivers_cpu() -> bool:
	return not RaceSelection.has_human_driver()

func _play_intro() -> void:
	for index in selectable_buttons.size():
		var tween := create_tween()
		tween.tween_interval(index * INTRO_STAGGER)
		tween.tween_property(
			selectable_buttons[index],
			"modulate",
			Color.WHITE,
			INTRO_DURATION
		).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

func _unlock_startup_hover() -> void:
	var intro_end := INTRO_DURATION + INTRO_STAGGER * (selectable_buttons.size() - 1)
	await get_tree().create_timer(intro_end + 0.1).timeout
	_startup_hover_locked = false

func _hover_button(index: int) -> void:
	if _launching or _startup_hover_locked:
		return
	var button := selectable_buttons[index]
	button.set_meta(&"suppress_focus_sound", true)
	button.grab_focus()
	button.remove_meta(&"suppress_focus_sound")

func _select_button(index: int) -> void:
	if _launching:
		return

	_selected_index = index
	for button_index in selectable_buttons.size():
		_animate_button(button_index, button_index == _selected_index)

func _animate_button(index: int, selected: bool) -> void:
	var previous_tween := _button_tweens.get(index) as Tween
	if previous_tween != null and previous_tween.is_valid():
		previous_tween.kill()

	var button := selectable_buttons[index]
	button.z_index = 1 if selected else 0
	if selection_labels[index] is Label:
		_style_title_label(selection_labels[index] as Label, selected)
	var target_scale := NORMAL_SCALE
	if selected and index < track_buttons.size():
		target_scale = SELECTED_SCALE

	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_QUART)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target_scale, 0.14)
	if index < track_buttons.size():
		selection_frames[index].visible = selected
		tween.tween_property(
			selection_shades[index],
			"color",
			SELECTED_SHADE if selected else NORMAL_SHADE,
			0.14
		)
	tween.tween_property(
		selection_labels[index],
		"modulate",
		SELECTED_LABEL_COLOR if selected else NORMAL_LABEL_COLOR,
		0.14
	)
	_button_tweens[index] = tween

func _style_title_label(label: Label, selected: bool) -> void:
	if not label.has_meta(&"local_label_settings"):
		var settings := label.label_settings
		label.label_settings = settings.duplicate() if settings != null else LabelSettings.new()
		label.label_settings.font_size = TITLE_SIZE
		label.set_meta(&"local_label_settings", true)

	var settings := label.label_settings
	settings.outline_color = (
		UIColors.SELECTED_LABEL_OUTLINE_COLOR
		if selected
		else UIColors.NORMAL_LABEL_OUTLINE_COLOR
	)
	settings.outline_size = (
		UIColors.SELECTED_LABEL_OUTLINE_SIZE
		if selected
		else UIColors.NORMAL_LABEL_OUTLINE_SIZE
	)

func _launch_track(index: int) -> void:
	if _launching:
		return

	_launching = true
	_selected_index = index
	for button in selectable_buttons:
		button.disabled = true
	_practice_button.disabled = true

	var button := track_buttons[index]
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUART)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(button, "scale", Vector2(0.97, 0.97), 0.08)
	tween.tween_property(button, "scale", Vector2(1.04, 1.04), 0.1)
	await tween.finished

	button.scale = SELECTED_SCALE
	RaceSelection.mark_race_started()
	var start_rect := _get_control_global_rect(button)
	SceneTransition.transition_to_track(
		TRACK_SCENES[index],
		previews[index].texture,
		start_rect
	)

func _get_control_global_rect(control: Control) -> Rect2:
	var global_transform := control.get_global_transform()
	var top_left := global_transform * Vector2.ZERO
	var bottom_right := global_transform * control.size
	return Rect2(top_left, bottom_right - top_left)

func _open_options() -> void:
	if _launching:
		return

	_launching = true
	for button in selectable_buttons:
		button.disabled = true
	_practice_button.disabled = true

	var index := selectable_buttons.size() - 2
	var previous_tween := _button_tweens.get(index) as Tween
	if previous_tween != null and previous_tween.is_valid():
		previous_tween.kill()

	await NavButtonAnimation.play(options_button)
	SceneTransition.transition_to_scene(DRIVER_SELECTION_SCENE)

func _quit_game() -> void:
	if _launching:
		return

	_launching = true
	for button in selectable_buttons:
		button.disabled = true
	_practice_button.disabled = true

	await NavButtonAnimation.play(quit_button)
	SceneTransition.quit_game()
