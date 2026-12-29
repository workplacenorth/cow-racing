extends Node

## The numbers behind how a cow drives. The tuning panel (T during a race) edits them live.

signal changed
## A number was picked on purpose, by name. Empty when all went back to standard.
signal chosen(setting: String)
## Practice put a number on trial, or took it off.
signal tried

const PATH := "user://handling.cfg"
## name: [default, minimum, maximum, what it does]
const SETTINGS := {
	"power": [30.0, 4.0, 30.0, "How hard it pulls away"],
	"top_speed": [18.0, 6.0, 18.0, "Flat-out speed"],
	"grip": [7.8, 4.0, 32.0, "Force the tyres can fight a corner with"],
	"slide_grip": [0.98, 0.2, 1.0, "Share of that grip left once sliding"],
	"steering": [7.0, 1.5, 7.0, "How fast the nose swings round"],
	"steering_bite": [16.0, 2.0, 16.0, "How quickly the steering takes hold"],
	"stability": [1.42, 0.0, 6.0, "How firmly the nose swings back straight"],
	"lift_turn": [1.5, 0.0, 3.0, "How much lifting off tightens the line"],
	"gravity": [2.32, 0.6, 4.0, "Higher keeps the cows on the track"],
	"air_turn": [1.44, 0.0, 8.0, "How fast you can turn in mid-air"],
	"trailer_weight": [0.65, 0.1, 1.5, "Heavier drags you round and hits harder"],
}

## Raised whenever the driving model changes so much that numbers tuned for the old one mislead.
const MODEL := 2

var power: float
var top_speed: float
var grip: float
var slide_grip: float
var steering: float
var steering_bite: float
var stability: float
var lift_turn: float
var gravity: float
var air_turn: float
var trailer_weight: float
var trailers: bool = false
var follow_camera: bool = true
## The number on trial in practice, and the player's own, which is the one that gets saved.
var _trial_key := ""
var _trial_own: float = 0.0

func _ready() -> void:
	reset()
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		if int(file.get_value("handling", "model", 1)) == MODEL:
			for key: String in SETTINGS:
				set(key, clampf(float(file.get_value("handling", key, get(key))), SETTINGS[key][1], SETTINGS[key][2]))
		trailers = bool(file.get_value("handling", "trailers", false))
		follow_camera = bool(file.get_value("handling", "follow_camera", true))

func reset() -> void:
	for key: String in SETTINGS:
		set(key, SETTINGS[key][0])

## The player's own number, also while another is on trial.
func own(key: String) -> float:
	return _trial_own if key == _trial_key else get(key)

func try_out(key: String, value: float) -> void:
	if _trial_key != key:
		end_trial()
		_trial_key = key
		_trial_own = get(key)
	set(key, value)
	tried.emit()

func end_trial() -> void:
	if _trial_key.is_empty():
		return
	set(_trial_key, _trial_own)
	_trial_key = ""
	tried.emit()

## The player's own choice, from a slider or from practice.
func choose(key: String, value: float) -> void:
	if key == _trial_key:
		_trial_key = ""
	set(key, value)
	save()
	chosen.emit(key)

func back_to_standard() -> void:
	_trial_key = ""
	reset()
	save()
	chosen.emit("")

func set_trailers(on: bool) -> void:
	trailers = on
	save()
	changed.emit()

func save() -> void:
	var file := ConfigFile.new()
	for key: String in SETTINGS:
		# Only what the player moved, so that better standard values still reach them.
		if not is_equal_approx(own(key), SETTINGS[key][0]):
			file.set_value("handling", key, own(key))
	file.set_value("handling", "model", MODEL)
	file.set_value("handling", "trailers", trailers)
	file.set_value("handling", "follow_camera", follow_camera)
	file.save(PATH)
