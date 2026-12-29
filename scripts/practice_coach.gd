class_name PracticeCoach
extends CanvasLayer

## Runs practice mode, one handling setting at a time. The player switches it between low, medium
## (their own number) and high for as long as they like. Going on to the next setting, or back one,
## keeps and saves the level they were on and adds it to the list at the side.

const NAMES := ["LOW", "MEDIUM", "HIGH"]
## In the order they are tried, with how far low and high are from the player's own number.
const SPREAD := {
	"power": [0.6, 1.5],
	"grip": [0.6, 1.5],
	"lift_turn": [0.4, 1.8],
	"gravity": [0.6, 1.6],
	"steering": [0.65, 1.5],
	"stability": [0.3, 2.2],
	"slide_grip": [0.6, 1.3],
	"top_speed": [0.75, 1.3],
	"steering_bite": [0.5, 1.8],
	"air_turn": [0.4, 1.8],
	"trailer_weight": [0.5, 1.8],
}
## The least step worth feeling, as a share of the slider's whole range.
const LEAST_STEP := 0.08
const YELLOW := Color(1.0, 0.86, 0.15)
const INK := Color(0.13, 0.08, 0.04)
const CREAM := Color(0.98, 0.95, 0.86)

## Kept when the lap is restarted from the pause menu.
static var _setting_index := 0
## setting: {levels, own (which level is the player's number), level, best (lap times), chosen}
static var _sheet: Dictionary = {}

var _mid_lap := false
var _saving := false
var _title: Label
var _about: Label
var _rows: Array[Dictionary] = []
var _choices: PanelContainer
var _choice_grid: GridContainer
var _progress: Label
var _flash: Label
var _flash_tween: Tween

static func start_over() -> void:
	_setting_index = 0
	_sheet.clear()

func _ready() -> void:
	layer = 10
	_build()
	Handling.chosen.connect(_on_chosen)
	Handling.changed.connect(_on_caravans_changed)
	_open_setting(false)

func _exit_tree() -> void:
	Handling.end_trial()

func _keys() -> Array:
	return SPREAD.keys().filter(func(key: String) -> bool: return key != "trailer_weight" or Handling.trailers)

func key() -> String:
	return _keys()[_setting_index % _keys().size()]

static func levels_for(setting: String, own: float) -> Array:
	var least: float = Handling.SETTINGS[setting][1]
	var most: float = Handling.SETTINGS[setting][2]
	var step := (most - least) * LEAST_STEP
	var low := maxf(least, own * float(SPREAD[setting][0]))
	var high := minf(most, own * float(SPREAD[setting][1]))
	# At the end of a slider there is no room on one side, so the player's number becomes low or high.
	if most - own < step:
		var down := maxf(own - low, step)
		return [maxf(least, own - down * 2.0), own - down, own, 2]
	if own - least < step:
		var up := maxf(high - own, step)
		return [own, own + up, minf(most, own + up * 2.0), 0]
	return [maxf(least, minf(low, own - step)), own, minf(most, maxf(high, own + step)), 1]

## What is known about the setting being tried. Its levels stay put when the player comes back to it.
func entry() -> Dictionary:
	if not _sheet.has(key()):
		var found := levels_for(key(), Handling.own(key()))
		_sheet[key()] = {"levels": found.slice(0, 3), "own": found[3], "level": found[3],
			"best": [-1.0, -1.0, -1.0], "chosen": false}
	return _sheet[key()]

func _open_setting(mid_lap: bool) -> void:
	Handling.end_trial()
	_mid_lap = mid_lap
	_try_level()

func _try_level() -> void:
	Handling.try_out(key(), entry()["levels"][entry()["level"]])
	_write()
	_show_flash(_level_name())

func _level_name() -> String:
	return "%s %s" % [NAMES[entry()["level"]], key().replace("_", " ").to_upper()]

## Called at the finish line.
func finish_lap(seconds: float) -> void:
	# A lap that began on another level says nothing about this one.
	if not _mid_lap:
		var best: Array = entry()["best"]
		var level: int = entry()["level"]
		if best[level] < 0.0 or seconds < best[level]:
			best[level] = seconds
	_mid_lap = false
	_write()

## Switches the level and stays on this setting.
func use_level(index: int) -> void:
	if index != entry()["level"]:
		entry()["level"] = index
		_mid_lap = true
	_try_level()

## Keeps the level the player is on and opens another setting.
func move(step: int) -> void:
	var value: float = entry()["levels"][entry()["level"]]
	entry()["chosen"] = true
	Handling.end_trial()
	if not is_equal_approx(value, Handling.get(key())):
		_saving = true
		Handling.choose(key(), value)
		_saving = false
	_setting_index = posmod(_setting_index % _keys().size() + step, _keys().size())
	_open_setting(true)

func _unhandled_key_input(event: InputEvent) -> void:
	var pressed := event as InputEventKey
	if not pressed.pressed or pressed.echo or get_tree().paused:
		return
	match pressed.physical_keycode:
		KEY_1, KEY_KP_1: use_level(0)
		KEY_2, KEY_KP_2: use_level(1)
		KEY_3, KEY_KP_3: use_level(2)
		KEY_N: move(1)
		KEY_B: move(-1)

## The player moved a slider, so that setting gets new levels round the new number.
func _on_chosen(setting: String) -> void:
	if _saving:
		return
	if setting.is_empty():
		_sheet.clear()
	elif _sheet.has(setting):
		var was_chosen: bool = _sheet[setting]["chosen"]
		var found := levels_for(setting, Handling.own(setting))
		_sheet[setting] = {"levels": found.slice(0, 3), "own": found[3], "level": found[3],
			"best": [-1.0, -1.0, -1.0], "chosen": was_chosen}
	if setting == key() or setting.is_empty():
		_open_setting(true)
	else:
		_write()

func _on_caravans_changed() -> void:
	_open_setting(true)

func _build() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(4, 36)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _box(Color(0.1, 0.07, 0.05, 0.84), 8, 10))
	add_child(panel)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(262, 0)
	list.add_theme_constant_override("separation", 4)
	panel.add_child(list)
	_title = _label(28, YELLOW)
	list.add_child(_title)
	_about = _label(14, CREAM)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.visible = not Touch.on # its room is needed for the power button
	list.add_child(_about)
	for index in 3:
		var row := PanelContainer.new()
		var line := HBoxContainer.new()
		row.add_child(line)
		var parts: Array[Label] = []
		for part in 4:
			var label := _label([18, 18, 18, 14][part], CREAM)
			line.add_child(label)
			parts.append(label)
		parts[0].custom_minimum_size = Vector2(18, 0)
		parts[1].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		parts[2].custom_minimum_size = Vector2(48, 0)
		parts[2].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		parts[3].custom_minimum_size = Vector2(50, 0)
		parts[3].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		list.add_child(row)
		_rows.append({"row": row, "parts": parts})
		Touch.add_tap(row, use_level.bind(index))
	_progress = _label(14, CREAM)
	list.add_child(_progress)
	var keys := _label(13, Color(CREAM, 0.8))
	keys.text = "1 2 3  switch level, as often as you like\nN  keep it, next setting    B  keep it, back one"
	keys.visible = not Touch.on
	list.add_child(keys)
	if Touch.on:
		_add_touch_buttons(list)

	_choices = PanelContainer.new()
	# On the left, because the cow drives under the right-hand corner.
	_choices.position = Vector2(4, 291)
	if Touch.on:
		# The power button is there on a phone.
		_choices.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_choices.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_choices.offset_right = -Touch.EDGE
		_choices.offset_top = 86.0
	_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices.add_theme_stylebox_override("panel", _box(Color(0.1, 0.07, 0.05, 0.84), 8, 8))
	add_child(_choices)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(266, 0)
	side.add_theme_constant_override("separation", 1)
	_choices.add_child(side)
	var heading := _label(17, YELLOW)
	heading.text = "Your choices"
	side.add_child(heading)
	_choice_grid = GridContainer.new()
	_choice_grid.columns = 3
	_choice_grid.add_theme_constant_override("h_separation", 10)
	_choice_grid.add_theme_constant_override("v_separation", 0)
	side.add_child(_choice_grid)

	_flash = _label(36, YELLOW)
	_flash.add_theme_color_override("font_outline_color", INK)
	_flash.add_theme_constant_override("outline_size", 14)
	_flash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flash.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_flash.offset_left = 290
	_flash.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flash.offset_top = 24
	add_child(_flash)

## Keeps the level and goes on, or back, for a phone.
func _add_touch_buttons(list: Control) -> void:
	var line := HBoxContainer.new()
	list.add_child(line)
	for way: int in [-1, 1]:
		var button := PanelContainer.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_stylebox_override("panel", _box(Color(1, 1, 1, 0.2), 6, 7))
		var label := _label(18, CREAM)
		label.text = "BACK" if way < 0 else "KEEP, NEXT"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_child(label)
		line.add_child(button)
		Touch.add_tap(button, move.bind(way))

func _box(color: Color, radius: int, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(margin)
	return box

func _label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", preload("res://fonts/Ezarion-Bold.ttf"))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _write() -> void:
	_title.text = key().replace("_", " ").capitalize()
	_about.text = Handling.SETTINGS[key()][3]
	var now := entry()
	for index in 3:
		var here: bool = index == now["level"]
		var parts: Array[Label] = _rows[index]["parts"]
		(_rows[index]["row"] as PanelContainer).add_theme_stylebox_override(
			"panel", _box(YELLOW if here else Color(1, 1, 1, 0.08), 5, 5))
		parts[0].text = str(index + 1)
		parts[1].text = NAMES[index] + (" (yours)" if index == now["own"] else "")
		parts[2].text = "%.2f" % now["levels"][index]
		parts[3].text = "%.1f s" % now["best"][index] if now["best"][index] >= 0.0 else ""
		for part in parts:
			part.add_theme_color_override("font_color", INK if here else CREAM)
	_progress.text = "Setting %d of %d.  %s" % [_setting_index % _keys().size() + 1, _keys().size(),
		"Timed from the next lap" if _mid_lap else "This lap is timed"]
	_write_choices()

func _write_choices() -> void:
	for old in _choice_grid.get_children():
		_choice_grid.remove_child(old)
		old.queue_free()
	for setting: String in _keys():
		if not _sheet.has(setting) or not _sheet[setting]["chosen"]:
			continue
		var picked: Dictionary = _sheet[setting]
		var color := YELLOW if setting == key() else CREAM
		for text: String in [setting.capitalize(), NAMES[picked["level"]], "%.2f" % picked["levels"][picked["level"]]]:
			var cell := _label(14, color)
			cell.text = text
			if _choice_grid.get_child_count() % 3 == 0:
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_choice_grid.add_child(cell)
	_choices.visible = _choice_grid.get_child_count() > 0

func _show_flash(text: String) -> void:
	_flash.text = text
	_flash.modulate = Color.WHITE
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_interval(1.8)
	_flash_tween.tween_property(_flash, "modulate", Color(1, 1, 1, 0), 0.5)
