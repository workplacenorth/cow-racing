extends Control

## Credit for the game this one is built on. Shown on the main menu only.

const ORIGINAL_URL := "https://github.com/yphil-dev/president_racer"
const MAIN_MENU := "res://scenes/main_menu.tscn"

@onready var credit: Button = $Credit

func _ready() -> void:
	credit.pressed.connect(func() -> void: OS.shell_open(ORIGINAL_URL))

func configure_navigation(scene: Node) -> void:
	credit.visible = scene != null and scene.scene_file_path == MAIN_MENU
	set_interactive(credit.visible)

func set_interactive(interactive: bool) -> void:
	credit.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if not interactive:
		credit.hide()
