class_name WrongWay
extends CanvasLayer

## Tells a player who has been spun round that their cow faces the wrong way, with an arrow that
## points along the road as it lies on the screen.

## How far round, as the cosine between nose and road, and for how long, before the sign comes up.
const TURNED := -0.3
const TURNED_BACK := 0.2
const PATIENCE := 0.5

var showing := false
var _away: Dictionary = {}
var _sign: PanelContainer
var _words: Label
var _arrow: Control
var _pointing := Vector2.UP
var _clock := 0.0

func _ready() -> void:
	layer = 5
	_sign = PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.78, 0.1, 0.08, 0.94)
	back.border_color = Color.WHITE
	back.set_border_width_all(4)
	back.set_corner_radius_all(12)
	back.content_margin_left = 20
	back.content_margin_right = 24
	back.content_margin_top = 6
	back.content_margin_bottom = 6
	_sign.add_theme_stylebox_override("panel", back)
	_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_sign.add_child(row)
	_arrow = Control.new()
	_arrow.custom_minimum_size = Vector2(56, 56)
	_arrow.draw.connect(_draw_arrow)
	row.add_child(_arrow)
	_words = Label.new()
	_words.add_theme_font_override("font", preload("res://fonts/Ezarion-Bold.ttf"))
	_words.add_theme_font_size_override("font_size", 38)
	_words.add_theme_color_override("font_color", Color.WHITE)
	row.add_child(_words)
	add_child(_sign)
	_sign.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_sign.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sign.offset_top = 84.0
	_sign.hide()

func watch(standings: Array[CarRaceState], waypoints: Array[TrackWaypoint], delta: float) -> void:
	var lost: CarRaceState
	var several := 0
	for state in standings:
		if not state.vehicle is PlayerCar:
			continue
		several += 1
		var nose: Vector3 = state.vehicle.vehicle_model.global_basis.z
		var facing := Vector2(nose.x, nose.z).normalized().dot(_road(state, waypoints))
		var time: float = _away.get(state, 0.0)
		if state.finished or state.dnf or facing > TURNED_BACK:
			time = 0.0
		elif facing < TURNED or time >= PATIENCE:
			time += delta
		_away[state] = time
		if time >= PATIENCE and lost == null:
			lost = state
	showing = lost != null
	_sign.visible = showing
	if not showing:
		_clock = 0.0
		return
	_words.text = "%sWRONG WAY" % ("P%d " % ((lost.vehicle as PlayerCar).player_slot + 1) if several > 1 else "")
	_clock += delta
	_sign.modulate.a = 1.0 if fmod(_clock, 0.8) < 0.6 else 0.55
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var here := lost.car.global_position
		var on := _road(lost, waypoints)
		_pointing = (camera.unproject_position(here + Vector3(on.x, 0, on.y)) - camera.unproject_position(here)).normalized()
		_arrow.queue_redraw()

func _road(state: CarRaceState, waypoints: Array[TrackWaypoint]) -> Vector2:
	var forward := waypoints[maxi(state.waypoint_segment_index, 0)].forward
	return Vector2(forward.x, forward.z).normalized()

func _draw_arrow() -> void:
	var middle := _arrow.size * 0.5
	var side := _pointing.orthogonal()
	var shape := PackedVector2Array()
	for corner: Vector2 in [Vector2(28, 0), Vector2(2, 24), Vector2(2, 9), Vector2(-26, 9), Vector2(-26, -9), Vector2(2, -9), Vector2(2, -24)]:
		shape.append(middle + _pointing * corner.x + side * corner.y)
	_arrow.draw_colored_polygon(shape, Color.WHITE)
