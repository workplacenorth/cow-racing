class_name CowBreeds
extends RefCounted

const WHITE := Color(0.96, 0.95, 0.92)
const BLACK := Color(0.12, 0.11, 0.13)
const PINK := Color(0.95, 0.7, 0.67)

const BREEDS: Dictionary = {
	# Holstein Friesian
	"daisy": {
		"pattern": "patches", "seed": 7, "coat": WHITE, "markings": BLACK, "face": BLACK,
		"blaze": WHITE, "ears": BLACK, "muzzle": PINK, "legs": WHITE, "tail": BLACK, "horns": 0.1,
	},
	# Jersey
	"bessie": {
		"pattern": "underside", "coat": Color(0.8, 0.56, 0.33), "markings": Color(0.95, 0.85, 0.68),
		"face": Color(0.72, 0.48, 0.28), "ears": Color(0.6, 0.38, 0.22), "muzzle": Color(0.3, 0.22, 0.2),
		"legs": Color(0.95, 0.85, 0.68), "tail": Color(0.4, 0.25, 0.16), "horns": 0.09,
	},
	# Aberdeen Angus
	"angus": {
		"pattern": "plain", "coat": Color(0.17, 0.155, 0.18), "markings": BLACK,
		"face": Color(0.17, 0.155, 0.18), "ears": BLACK, "muzzle": Color(0.36, 0.32, 0.35),
		"legs": BLACK, "tail": BLACK, "horns": 0.0,
	},
	# Highland
	"hamish": {
		"pattern": "plain", "shaggy": true, "coat": Color(0.8, 0.4, 0.13), "markings": WHITE,
		"face": Color(0.76, 0.37, 0.12), "ears": Color(0.88, 0.5, 0.2), "muzzle": PINK,
		"legs": Color(0.68, 0.32, 0.1), "tail": Color(0.9, 0.55, 0.24), "horns": 0.27,
	},
	# Hereford
	"clementine": {
		"pattern": "underside", "coat": Color(0.6, 0.2, 0.12), "markings": WHITE, "face": WHITE,
		"ears": Color(0.6, 0.2, 0.12), "muzzle": PINK, "legs": WHITE, "tail": WHITE, "horns": 0.11,
	},
	# Belted Galloway
	"luna": {
		"pattern": "belt", "coat": BLACK, "markings": WHITE, "face": BLACK, "ears": BLACK,
		"muzzle": Color(0.32, 0.29, 0.32), "legs": BLACK, "tail": BLACK, "horns": 0.0,
	},
}

static func get_breed(driver_id: String) -> Dictionary:
	return BREEDS.get(driver_id, BREEDS["daisy"])
