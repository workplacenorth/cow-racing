extends Node

## Runs a full CPU-only race on one track and reports the result:
##   godot --headless --fixed-fps 60 res://tools/race_check.tscn -- paris [fair|rain|snow] [caravans] [detail] [hands] [player] [long] [solo] [flatout]
## With hands, every cow is driven like a person on a keyboard. With flatout it never lifts off.
## With solo there is one cow, and its rounds of the Daisy Field loop are measured.

var _elapsed := 0.0
var _stats: Dictionary = {}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	RaceSelection.random_mode = false
	RaceSelection.selected_laps = 4 if args.has("long") else 2
	RaceSelection.selected_weather = "rain" if args.has("rain") else "snow" if args.has("snow") else "fair"
	Handling.reset()
	Handling.trailers = args.has("caravans")
	CpuCar.by_hand = args.has("hands")
	CpuCar.never_lifts = args.has("flatout")
	for state in RaceSelection.pilot_states:
		state["mode"] = RaceSelection.PilotMode.CPU
		state["player_slot"] = RaceSelection.NO_PLAYER_SLOT
		if args.has("solo") and not is_same(state, RaceSelection.pilot_states[0]):
			state["mode"] = RaceSelection.PilotMode.OFF
	var track := (load("res://scenes/tracks/%s.tscn" % args[0]) as PackedScene).instantiate()
	add_child(track)
	if args.has("solo"):
		_grid = track.get_node("GridMap")
	var race := track.get_node("RaceController") as RaceController
	race.race_started.connect(_watch_hits.bind(race))
	race.race_finished.connect(func(standings: Array) -> void:
		var line: Array[String] = []
		for state: CarRaceState in standings:
			line.append("%s %s" % [state.vehicle.driver_name, ("DNF" if state.dnf else "%.1fs" % state.finish_time) + " (%d rescues)" % state.rescues])
		print("RESULT %s: %s" % [" ".join(args), ", ".join(line)])
		var moos := 0
		for state: CarRaceState in standings:
			moos += state.vehicle.moos
		print("RESULT    moos %d, place changes %d, meetings at the crossing %d" % [moos, _swaps, _meetings])
		if Handling.trailers:
			var hits := 0
			for state: CarRaceState in standings:
				hits += state.vehicle.caravan.hits
			print("RESULT    caravan hits %d, deepest into its own cow %.2f m, into another %.2f m" % [hits, _sunk["own"], _sunk["other"]])
		for line_round: String in _rounds:
			print("RESULT    loop ", line_round)
		if args.has("detail"):
			for driver: String in _stats:
				var stat: Dictionary = _stats[driver]
				print("RESULT    %-11s sliding %2.0f%%  airborne %2.0f%%  top %4.1f m/s  longest jump %.2fs  spins %d  sideways %2.0f%%  off road %dx  stuck %4.1fs %s  into mud %dx  oil %dx" % [
					driver, 100.0 * stat["slide"] / stat["time"], 100.0 * stat["air"] / stat["time"],
					stat["top"], stat["jump"], stat["spins"], 100.0 * stat["wild"] / stat["time"], stat["grass"], stat["stuck"], stat["at"], stat["mud"], stat["oil"],
				])
		get_tree().quit()
	)
	if args.has("player"): # counts moos as if a person drove Daisy
		await get_tree().create_timer(1.0).timeout
		for cow in race.cars.get_children():
			if cow is Vehicle and cow.driver_id == "daisy":
				cow._player_label = "YOU"

## Counts places changing hands, and hits between cows that are far apart on the track.
var _swaps := 0
var _meetings := 0
var _places: Dictionary = {}

func _count(standings: Array) -> void:
	for state: CarRaceState in standings:
		if _places.get(state, state.rank) != state.rank:
			_swaps += 1
		_places[state] = state.rank

func _watch_hits(race: RaceController) -> void:
	race.standings_updated.connect(_count)
	for state: CarRaceState in race.standings:
		state.vehicle.struck.connect(func(force: float) -> void:
			for other: CarRaceState in race.standings:
				if other != state and force > 1.5 and other.car.global_position.distance_to(state.car.global_position) < 2.2 \
						and absf(other.total_progress - state.total_progress) > 15.0:
					_meetings += 1
		)

## How far a caravan has sunk into any cow, its own included, in metres.
var _sunk := {"own": -9.0, "other": -9.0}

func _measure_caravan(tower: Vehicle) -> void:
	var middle := tower.caravan.body.global_position
	var along: Vector3 = tower.caravan._model.global_basis.z * Caravan.ENDS
	for node in get_tree().get_nodes_in_group("race_vehicles"):
		var cow := node as Vehicle
		var key := "own" if cow == tower else "other"
		var nose: Vector3 = cow.vehicle_model.global_basis.z * 0.35
		for part: Vector3 in [middle, middle + along, middle - along]:
			for spot: Vector3 in [cow.sphere.global_position, cow.sphere.global_position - nose]:
				_sunk[key] = maxf(_sunk[key], Caravan.RADIUS + 0.4 - part.distance_to(spot))

## How each round of the loop after the crossing went: time, speed, and how far outside the middle line.
const LOOP: Array[Vector3i] = [Vector3i(-2, 0, -1), Vector3i(-3, 0, -1), Vector3i(-3, 0, 0)]
var _grid: GridMap
var _rounds: Array[String] = []
var _loop := {}

func _watch_loop(cow: Vehicle, delta: float) -> void:
	var spot := _grid.to_local(cow.sphere.global_position)
	var cell := _grid.local_to_map(spot)
	if LOOP.has(Vector3i(cell.x, 0, cell.z)):
		var middle := (_grid.map_to_local(LOOP[0]) + _grid.map_to_local(LOOP[2])) * 0.5
		var out := (Vector2(spot.x - middle.x, spot.z - middle.z).length() - _grid.cell_size.x * 0.5) * _grid.global_basis.x.length()
		if _loop.is_empty():
			_loop = {"time": 0.0, "out": 0.0, "most": -9.0, "speed": 0.0, "wild": 0.0}
		_loop["time"] += delta
		_loop["out"] += out * delta
		_loop["most"] = maxf(_loop["most"], out)
		_loop["speed"] += cow.sphere.linear_velocity.length() * delta
	elif not _loop.is_empty() and _loop["time"] > 0.5:
		var time: float = _loop["time"]
		_rounds.append("%.2f s, %.1f m/s, on average %.1f m outside the middle, at most %.1f m" % [time, _loop["speed"] / time, _loop["out"] / time, _loop["most"]])
		_loop = {}

func _physics_process(delta: float) -> void:
	for node in get_tree().get_nodes_in_group("race_vehicles"):
		var cow := node as Vehicle
		if not cow.driving_enabled:
			continue
		var stat: Dictionary = _stats.get_or_add(cow.driver_name, {"time": 0.0, "slide": 0.0, "top": 0.0, "air": 0.0, "stuck": 0.0, "at": Vector3.ZERO, "jump": 0.0, "grass": 0, "spins": 0, "wild": 0.0, "spun": false, "mud": 0, "oil": 0, "wading": 0})
		stat["time"] += delta
		stat["mud"] += int(cow.wading == RoadPatches.MUD and stat["wading"] != RoadPatches.MUD)
		stat["wading"] = cow.wading
		stat["oil"] = cow.oil_spins
		if cow.caravan != null:
			_measure_caravan(cow)
		if _grid != null:
			_watch_loop(cow, delta)
		stat["slide"] += delta * float(absf(cow.side_slip) > 1.5)
		stat["air"] += delta * float(not cow.colliding)
		stat["jump"] = maxf(stat["jump"], cow.air_time)
		if cow.on_grass and not stat.get("was", false):
			stat["grass"] += 1
		stat["was"] = cow.on_grass
		var heading := cow.sphere.linear_velocity
		if Vector2(heading.x, heading.z).length() > 3.0:
			var nose: Vector3 = cow.vehicle_model.global_basis.z
			var slip := absf(Vector2(nose.x, nose.z).angle_to(Vector2(heading.x, heading.z)))
			stat["wild"] += delta * float(slip > 0.7)
			if slip > 1.4 and not stat["spun"]:
				stat["spins"] += 1
			stat["spun"] = slip > 1.4 or (stat["spun"] and slip > 0.7)
		stat["top"] = maxf(stat["top"], cow.ground_speed)
		if cow.sphere.linear_velocity.length() < 0.8 and stat["time"] > 2.0:
			stat["stuck"] += delta
			stat["at"] = cow.sphere.global_position.snapped(Vector3.ONE * 0.1)

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed > 400.0:
		print("RESULT %s: no finish after 400 s" % " ".join(OS.get_cmdline_user_args()))
		get_tree().quit(1)
