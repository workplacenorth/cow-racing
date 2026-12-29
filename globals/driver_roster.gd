class_name DriverRoster
extends RefCounted

const DRIVER_IDS: Array[String] = [
	"daisy",
	"bessie",
	"angus",
	"hamish",
	"clementine",
	"luna",
]

const PROFILES: Dictionary = {
	"daisy": {
		"display_name": "Daisy",
		"last_name": "Daisy",
		"car_number": 0,
		"portrait": preload("res://sprites/cows/daisy.png"),
		"car_color": Color(0.92, 0.13, 0.13),
	},
	"bessie": {
		"display_name": "Bessie",
		"last_name": "Bessie",
		"car_number": 1,
		"portrait": preload("res://sprites/cows/bessie.png"),
		"car_color": Color(0.12, 0.36, 0.95),
	},
	"angus": {
		"display_name": "Angus",
		"last_name": "Angus",
		"car_number": 2,
		"portrait": preload("res://sprites/cows/angus.png"),
		"car_color": Color(1.0, 0.8, 0.08),
	},
	"hamish": {
		"display_name": "Hamish",
		"last_name": "Hamish",
		"car_number": 3,
		"portrait": preload("res://sprites/cows/hamish.png"),
		"car_color": Color(0.05, 0.78, 0.82),
	},
	"clementine": {
		"display_name": "Clementine",
		"last_name": "Clementine",
		"car_number": 4,
		"portrait": preload("res://sprites/cows/clementine.png"),
		"car_color": Color(1.0, 0.3, 0.66),
	},
	"luna": {
		"display_name": "Luna",
		"last_name": "Luna",
		"car_number": 5,
		"portrait": preload("res://sprites/cows/luna.png"),
		"car_color": Color(0.55, 0.22, 0.92),
	},
}


static func has_driver(driver_id: String) -> bool:
	return PROFILES.has(driver_id)

static func get_profile(driver_id: String) -> Dictionary:
	if PROFILES.has(driver_id):
		return PROFILES[driver_id]

	push_error("Unknown driver_id: %s" % driver_id)
	return {}
