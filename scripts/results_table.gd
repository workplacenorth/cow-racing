class_name ResultsTable
extends VBoxContainer

## The page after a race: one row for each cow, from first at the top to last at the bottom.

const YELLOW := Color(1.0, 0.86, 0.15)
const INK := Color(0.13, 0.08, 0.04)
const CREAM := Color(0.98, 0.95, 0.86)
const MEDALS: Array[Color] = [Color(1.0, 0.78, 0.12), Color(0.8, 0.84, 0.9), Color(0.85, 0.52, 0.27)]
const ENDINGS: Array[String] = ["TH", "ST", "ND", "RD"]
const WIDTHS: Array[float] = [96, 58, 0, 118, 118, 118]
const HEADINGS: Array[String] = ["PLACE", "", "COW", "TIME", "BEHIND", "BEST LAP"]

func fill(standings: Array) -> void:
	add_theme_constant_override("separation", 5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := _label(_headline(standings), 38, YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_color_override("font_outline_color", INK)
	title.add_theme_constant_override("outline_size", 14)
	add_child(title)
	var headings := _row(Color.TRANSPARENT, 0)
	for column in HEADINGS.size():
		var heading := _cell(headings, column, HEADINGS[column], 14, CREAM)
		heading.add_theme_color_override("font_outline_color", INK)
		heading.add_theme_constant_override("outline_size", 6)
	var leader := standings[0] as CarRaceState
	for index in standings.size():
		_add_cow(standings[index], index + 1, leader)

static func place_name(place: int) -> String:
	return "%d%s" % [place, ENDINGS[place] if place < 4 else ENDINGS[0]]

func _headline(standings: Array) -> String:
	if RaceSelection.get_human_driver_ids().size() == 1:
		for index in standings.size():
			var state := standings[index] as CarRaceState
			if RaceSelection.is_driver_human(state.vehicle.driver_id):
				if state.dnf:
					return "YOU DID NOT FINISH"
				return "YOU WON!" if index == 0 else "YOU CAME %s" % place_name(index + 1)
	return "%s WINS!" % _name_of(standings[0]).to_upper()

func _name_of(state: CarRaceState) -> String:
	if not RaceSelection.is_driver_human(state.vehicle.driver_id):
		return state.vehicle.driver_name
	if RaceSelection.get_human_driver_ids().size() == 1:
		return "%s (you)" % state.vehicle.driver_name
	return "%s (P%d)" % [state.vehicle.driver_name, state.vehicle.get("player_slot") + 1]

func _add_cow(state: CarRaceState, place: int, leader: CarRaceState) -> void:
	var is_player := RaceSelection.is_driver_human(state.vehicle.driver_id)
	var ink := INK if is_player else CREAM
	var row := _row(YELLOW if is_player else Color(0.1, 0.07, 0.05, 0.86), 58)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(WIDTHS[0], 0)
	var look := StyleBoxFlat.new()
	look.set_corner_radius_all(6)
	look.bg_color = MEDALS[place - 1] if place <= 3 else Color(1, 1, 1, 0.14)
	if is_player and place > 1:
		look.border_color = INK
		look.set_border_width_all(2)
	if is_player and place > 3:
		look.bg_color = CREAM
	badge.add_theme_stylebox_override("panel", look)
	badge.add_child(_label(place_name(place), 32, INK if place <= 3 or is_player else CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	row.add_child(badge)
	var face := TextureRect.new()
	face.texture = state.vehicle.portrait
	face.custom_minimum_size = Vector2(WIDTHS[1], 50)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(face)
	_cell(row, 2, _name_of(state), 24, ink)
	if state.dnf:
		_cell(row, 3, "Did not finish", 18, ink).custom_minimum_size.x = WIDTHS[3] + WIDTHS[4] + 10.0
	else:
		_cell(row, 3, _clock(state.finish_time), 22, ink)
		_cell(row, 4, "" if place == 1 else "+%.1f s" % (state.finish_time - leader.finish_time), 20, ink)
	_cell(row, 5, _clock(state.best_lap_time) if state.best_lap_time >= 0.0 else "", 20, ink)

func _row(color: Color, height: float) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, height)
	var look := StyleBoxFlat.new()
	look.bg_color = color
	look.set_corner_radius_all(8)
	look.content_margin_left = 5
	look.content_margin_right = 14
	look.content_margin_top = 4 if height > 0.0 else 0
	look.content_margin_bottom = 4 if height > 0.0 else 0
	panel.add_theme_stylebox_override("panel", look)
	add_child(panel)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	panel.add_child(line)
	return line

func _cell(row: HBoxContainer, column: int, text: String, size: int, color: Color) -> Label:
	var side := HORIZONTAL_ALIGNMENT_RIGHT if column > 2 else HORIZONTAL_ALIGNMENT_CENTER if column == 0 else HORIZONTAL_ALIGNMENT_LEFT
	var cell := _label(text, size, color, side)
	cell.custom_minimum_size.x = WIDTHS[column]
	if column == 2:
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cell)
	return cell

func _label(text: String, size: int, color: Color, side: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = side
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", preload("res://fonts/Ezarion-Bold.ttf"))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _clock(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds / 60.0), fmod(seconds, 60.0)]
