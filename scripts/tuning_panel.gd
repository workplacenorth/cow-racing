class_name TuningPanel
extends CanvasLayer

## Sliders for the handling, opened with T while racing. Changes apply straight away.

var _rows: Dictionary = {}
var _caravans: CheckButton

func _ready() -> void:
	layer = 20
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_right = -12
	panel.offset_left = -12
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.1, 0.07, 0.05, 0.86)
	look.set_corner_radius_all(8)
	look.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", look)
	add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 1)
	panel.add_child(list)
	var heading := HBoxContainer.new()
	list.add_child(heading)
	var title_label := _label("Tune the feel" if Touch.on else "Tune the feel (T closes)", 17)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title_label)
	var sliders: Container = list
	if Touch.on:
		# Room for a thumb: two columns, and sliders that are easy to catch.
		sliders = GridContainer.new()
		(sliders as GridContainer).columns = 2
		sliders.add_theme_constant_override("h_separation", 28)
		sliders.add_theme_constant_override("v_separation", 2)
		list.add_child(sliders)
		var close := Button.new()
		close.text = "Done"
		close.theme_type_variation = &"CompactButton"
		close.custom_minimum_size = Vector2(120, 46)
		close.focus_mode = Control.FOCUS_NONE
		close.pressed.connect(hide)
		heading.add_child(close)
	for key: String in Handling.SETTINGS:
		var setting: Array = Handling.SETTINGS[key]
		var title := _label("", 14)
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 1)
		sliders.add_child(cell)
		cell.add_child(title)
		var slider := HSlider.new()
		slider.custom_minimum_size = Vector2(340, 38) if Touch.on else Vector2(230, 13)
		slider.min_value = setting[1]
		slider.max_value = setting[2]
		slider.step = 0.05
		slider.focus_mode = Control.FOCUS_NONE # the arrow keys keep driving
		slider.tooltip_text = setting[3]
		slider.value_changed.connect(func(value: float) -> void:
			Handling.choose(key, value)
			_write(key)
		)
		cell.add_child(slider)
		_rows[key] = [title, slider]
	_caravans = CheckButton.new()
	_caravans.text = "Caravans"
	_caravans.focus_mode = Control.FOCUS_NONE
	_caravans.toggled.connect(func(on: bool) -> void: Handling.set_trailers(on))
	list.add_child(_caravans)
	var reset := Button.new()
	reset.text = "Back to standard"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func() -> void:
		Handling.back_to_standard()
		_refresh()
	)
	list.add_child(reset)
	Handling.tried.connect(func() -> void:
		if visible:
			_refresh()
	)

func open() -> void:
	visible = true
	_refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode == KEY_T:
		visible = not visible
		_refresh()

func _refresh() -> void:
	for key: String in _rows:
		(_rows[key][1] as HSlider).set_value_no_signal(Handling.own(key))
		_write(key)
	_caravans.set_pressed_no_signal(Handling.trailers)

func _write(key: String) -> void:
	(_rows[key][0] as Label).text = "%s  %.2f" % [key.capitalize(), Handling.own(key)]

func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label
