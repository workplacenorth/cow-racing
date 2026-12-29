extends CanvasLayer

## Playing on a phone. The left thumb has a big button for power and a smaller one below it for
## brake and reverse; the right thumb has a slider that steers as far as it is pushed and springs
## back to the middle. It all appears when the screen is touched, and goes when a key is pressed.

signal changed

const EDGE := 30.0 # keeps clear of round corners and camera holes
const POWER_SIZE := 74.0
const REVERSE_SIZE := 48.0
const SLIDER_HALF := 135.0
const KNOB := 46.0
const SMALL_SIZE := 31.0
const DEAD_ZONE := 0.06
const INK := Color(0.1, 0.07, 0.05, 0.55)
const CREAM := Color(0.98, 0.95, 0.86, 0.9)
const YELLOW := Color(1.0, 0.86, 0.15, 0.92)
const RED := Color(0.85, 0.15, 0.17, 0.62)
## Height of the 3D picture in dots, from fine to coarse. The last step also drops the shadows.
const DETAIL := [800.0, 620.0, 480.0, 400.0]
const TOO_SLOW := 38.0 # pictures a second

var on := false
## Steering to the right, and power, both from -1 to 1.
var drive := Vector2.ZERO

var _race: RaceController
var _pad: Control
var _fingers: Dictionary = {} # finger: "drive" or "steer"
## Fingers still on the glass from driving when a menu came up, and the one that taps in the menu
## meanwhile. The engine only lets the first finger press buttons, so the others are passed on here.
var _down: Dictionary = {}
var _resting: Dictionary = {}
var _tapping := -1
var _taps: Array[Array] = [] # [control, what to do]
var _detail := 1
var _slow_time := 0.0
var _slow_frames := 0

func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pad = Control.new()
	_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_draw_pad)
	_pad.hide()
	add_child(_pad)
	if OS.has_feature("web"):
		var page := JavaScriptBridge.get_interface("cowRacing")
		if page != null and page.touch:
			on = true
			_use_detail()

func begin_race(race: RaceController) -> void:
	_race = race
	_slow_time = -2.0 # the first moments say nothing about the speed
	_slow_frames = 0
	_fit_screen()
	_use_detail()

func end_race() -> void:
	_race = null
	_taps.clear()
	_let_go()
	_fit_screen()

## A control that can be tapped while both thumbs are driving, when the usual buttons cannot.
func add_tap(control: Control, action: Callable) -> void:
	_taps.append([control, action])

func is_driving() -> bool:
	return on and _race != null and not get_tree().paused

## A phone is wider than the picture. The race fills the whole screen, the menus keep their shape.
func _fit_screen() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if on and _race != null else Window.CONTENT_SCALE_ASPECT_KEEP

func _switch(to: bool) -> void:
	if on == to:
		return
	on = to
	_let_go()
	_fit_screen()
	_use_detail()
	changed.emit()

func _let_go() -> void:
	_fingers.clear()
	drive = Vector2.ZERO
	_pad.queue_redraw()

func _process(delta: float) -> void:
	var driving := is_driving()
	if _pad.visible != driving:
		_pad.visible = driving
		_let_go()
		_resting = {} if driving else _down.duplicate()
		_tapping = -1
	# While driving, a thumb on the power button must not also press whatever is under it.
	Input.emulate_mouse_from_touch = not driving and _resting.is_empty() and _tapping < 0
	if driving:
		_watch_speed(delta)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_switch(true)
	elif event is InputEventKey and event.pressed and not event.echo:
		_switch(false)
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			_down[touch.index] = true
		else:
			_down.erase(touch.index)
	if not is_driving():
		_tap_beside_thumb(event)
		return
	if touch != null:
		if touch.pressed:
			_press(touch.index, touch.position)
		else:
			_release(touch.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_move(event.index, event.position)
		get_viewport().set_input_as_handled()

func _tap_beside_thumb(event: InputEvent) -> void:
	if Input.emulate_mouse_from_touch:
		return
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	if touch != null:
		if _resting.has(touch.index):
			if not touch.pressed:
				_resting.erase(touch.index)
			return
		if touch.pressed and _tapping >= 0 or not touch.pressed and _tapping != touch.index:
			return
		_tapping = touch.index if touch.pressed else -1
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = touch.pressed
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if touch.pressed else 0
		click.position = touch.position
		click.global_position = touch.position
		get_viewport().push_input(click, true)
	elif drag != null and drag.index == _tapping:
		var slide := InputEventMouseMotion.new()
		slide.button_mask = MOUSE_BUTTON_MASK_LEFT
		slide.position = drag.position
		slide.global_position = drag.position
		slide.relative = drag.relative
		get_viewport().push_input(slide, true)

func _press(finger: int, spot: Vector2) -> void:
	var size := _pad.size
	if spot.distance_to(_pause_spot()) < SMALL_SIZE + 12.0:
		_race.game_ui.toggle_pause()
		return
	if spot.distance_to(_rescue_spot()) < SMALL_SIZE + 12.0:
		_race.rescue_players()
		return
	for tap in _taps:
		var control := tap[0] as Control
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().grow(3.0).has_point(spot):
			(tap[1] as Callable).call()
			return
	# Thumbs land roughly, so a wide area round each control counts.
	if spot.x < size.x * 0.38 and spot.y > size.y * 0.4:
		_fingers[finger] = "drive"
	elif spot.x > size.x * 0.5 and spot.y > size.y * 0.35:
		_fingers[finger] = "steer"
	_move(finger, spot)

func _move(finger: int, spot: Vector2) -> void:
	match _fingers.get(finger, ""):
		"drive":
			var border := (_power_spot().y + POWER_SIZE + _reverse_spot().y - REVERSE_SIZE) * 0.5
			drive.y = -1.0 if spot.y > border else 1.0
		"steer":
			var pushed := clampf((spot.x - _slider_spot().x) / SLIDER_HALF, -1.0, 1.0)
			drive.x = 0.0 if absf(pushed) < DEAD_ZONE else pushed
	_pad.queue_redraw()

func _release(finger: int) -> void:
	match _fingers.get(finger, ""):
		"drive": drive.y = 0.0
		"steer": drive.x = 0.0
	_fingers.erase(finger)
	_pad.queue_redraw()

func _power_spot() -> Vector2:
	return Vector2(EDGE + 84.0, _pad.size.y - 194.0)

func _reverse_spot() -> Vector2:
	return Vector2(EDGE + 84.0, _pad.size.y - 60.0)

func _slider_spot() -> Vector2:
	return Vector2(_pad.size.x - EDGE - SLIDER_HALF - KNOB, _pad.size.y - 100.0)

func _pause_spot() -> Vector2:
	return Vector2(_pad.size.x - EDGE - SMALL_SIZE, 42.0)

func _rescue_spot() -> Vector2:
	return _pause_spot() - Vector2(84.0, 0.0)

func _draw_pad() -> void:
	_draw_button(_power_spot(), POWER_SIZE, drive.y > 0.0, INK)
	_draw_arrow(_power_spot(), 36.0, -1.0, drive.y > 0.0)
	_draw_button(_reverse_spot(), REVERSE_SIZE, drive.y < 0.0, RED)
	_draw_arrow(_reverse_spot(), 21.0, 1.0, drive.y < 0.0)

	var middle := _slider_spot()
	var half := Vector2(SLIDER_HALF, 0)
	var steering := _fingers.values().has("steer")
	for end: Vector2 in [middle - half, middle + half]:
		_pad.draw_circle(end, 25.0, INK, true, -1.0, true)
	_pad.draw_rect(Rect2(middle - half - Vector2(0, 25), Vector2(SLIDER_HALF * 2.0, 50)), INK)
	_pad.draw_line(middle - Vector2(0, 14), middle + Vector2(0, 14), Color(CREAM, 0.6), 3.0)
	for side: float in [-1.0, 1.0]:
		var tip := middle + half * side + Vector2(9.0 * side, 0)
		_pad.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-17.0 * side, -12), tip + Vector2(-17.0 * side, 12)]), CREAM)
	_draw_button(middle + half * drive.x, KNOB, steering, Color(0.1, 0.07, 0.05, 0.75))

	var pause := _pause_spot()
	_draw_button(pause, SMALL_SIZE, false, INK)
	for side: float in [-1.0, 1.0]:
		_pad.draw_rect(Rect2(pause + Vector2(side * 7.0 - 3.5, -12), Vector2(7, 24)), CREAM)
	# A curved arrow: back on the road.
	var back := _rescue_spot()
	_draw_button(back, SMALL_SIZE, false, INK)
	_pad.draw_arc(back, 13.0, deg_to_rad(-60), deg_to_rad(210), 20, CREAM, 5.0, true)
	var end_of_arc := back + Vector2.from_angle(deg_to_rad(-60)) * 13.0
	_pad.draw_colored_polygon(PackedVector2Array([end_of_arc + Vector2(-13, -5), end_of_arc + Vector2(4, -10), end_of_arc + Vector2(3, 9)]), CREAM)

func _draw_button(spot: Vector2, size: float, pressed: bool, color: Color) -> void:
	_pad.draw_circle(spot, size, YELLOW if pressed else color, true, -1.0, true)
	_pad.draw_arc(spot, size, 0.0, TAU, 48, CREAM, 3.0, true)

func _draw_arrow(spot: Vector2, size: float, way: float, pressed: bool) -> void:
	_pad.draw_colored_polygon(PackedVector2Array([
		spot + Vector2(0, size * way), spot + Vector2(size, -size * 0.7 * way), spot + Vector2(-size, -size * 0.7 * way),
	]), Color(0.13, 0.08, 0.04) if pressed else CREAM)

## A phone's screen has more dots than its graphics chip can keep up with. The 3D picture is drawn
## coarser, and coarser still if the race runs slowly; buttons and text stay sharp.
func _use_detail() -> void:
	var tall := float(get_window().size.y)
	get_viewport().scaling_3d_scale = clampf(DETAIL[_detail] / maxf(tall, 1.0), 0.25, 1.0) if on else 1.0
	if on and _race != null and _detail == DETAIL.size() - 1:
		for light in _race.race_track.find_children("*", "Light3D", true, false):
			(light as Light3D).shadow_enabled = false

func _watch_speed(delta: float) -> void:
	_slow_time += delta
	if _slow_time < 0.0:
		return
	_slow_frames += 1
	if _slow_time < 1.5:
		return
	if _slow_frames / _slow_time < TOO_SLOW and _detail < DETAIL.size() - 1:
		_detail += 1
		_use_detail()
	_slow_time = 0.0
	_slow_frames = 0
