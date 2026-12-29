extends Node3D

## Swings a caravan behind one cow on flat ground, and prints how far it swings and how far it drags
## the cow round after the steering is let go, against the same cow with nothing behind:
##   godot --headless --fixed-fps 60 res://tools/caravan_check.tscn

class ScriptedCow extends Vehicle:
	var controls := Vector2.ZERO
	func get_control_input() -> Vector2:
		return controls

func _ready() -> void:
	Handling.reset()
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	add_child(floor_body)
	for test: Array in [
		["short turn on the power", 1.2, [[Vector2(1, 1), 0.4], [Vector2(0, 1), 1.6]]],
		["long turn on the power", 1.6, [[Vector2(1, 1), 1.0], [Vector2(0, 1), 1.6]]],
		["lifts off in the turn", 1.6, [[Vector2(1, 0), 0.7], [Vector2(0, 0), 1.6]]],
		["brakes in the turn", 1.6, [[Vector2(1, -1), 0.6], [Vector2(0, 0), 1.6]]],
		["left then right flick", 1.2, [[Vector2(-1, 1), 0.4], [Vector2(1, 1), 0.5], [Vector2(0, 1), 1.6]]],
		["catches it by steering back", 1.6, [[Vector2(1, 1), 0.7], [Vector2(-1, 1), 0.35], [Vector2(0, 1), 1.6]]],
	]:
		for weight: float in [0.0, Handling.SETTINGS["trailer_weight"][0], 1.5]:
			await _run(test[0], test[1], test[2], weight)
	for speed: float in [2.0, 4.0, 7.0]:
		await _swing_at(speed)
	get_tree().quit()

func _run(title: String, run_up: float, moves: Array, weight: float) -> void:
	Handling.trailers = weight > 0.0
	Handling.trailer_weight = weight
	var cow := (load("res://scenes/vehicle.tscn") as PackedScene).instantiate()
	cow.set_script(ScriptedCow)
	cow.driver_id = "daisy"
	add_child(cow)
	await _wait(0.5)
	cow.set_driving_enabled(true)
	cow.controls = Vector2(0, 1)
	await _wait(run_up)
	var turned := 0.0
	var steered := 0.0
	var fold := 0.0
	var slip := 0.0
	var before: Vector3 = cow.vehicle_model.global_basis.z
	for move: Array in moves:
		cow.controls = move[0]
		steered = turned
		for step in int(move[1] * 60.0):
			await get_tree().physics_frame
			var nose: Vector3 = cow.vehicle_model.global_basis.z
			turned -= rad_to_deg(before.signed_angle_to(nose, Vector3.UP))
			before = nose
			if cow.sphere.linear_velocity.length() > 2.0:
				slip = maxf(slip, rad_to_deg(nose.angle_to(cow.sphere.linear_velocity)))
			if cow.caravan != null:
				fold = maxf(fold, absf(rad_to_deg(nose.signed_angle_to(cow.sphere.global_position - nose * Caravan.HITCH - cow.caravan.body.global_position, Vector3.UP))))
	print("RESULT %-28s weight %.1f: turned %4.0f, then %4.0f more after letting go, most sideways %3.0f, caravan folds %3.0f, ends at %.1f m/s" % [title, weight, steered, turned - steered, slip, fold, cow.sphere.linear_velocity.length()])
	cow.queue_free()
	await _wait(0.1)

## A caravan swings sideways into a cow standing beside it.
func _swing_at(speed: float) -> void:
	Handling.trailer_weight = Handling.SETTINGS["trailer_weight"][0]
	var cows: Array[Node] = []
	for index in 2:
		Handling.trailers = index == 0
		var cow := (load("res://scenes/vehicle.tscn") as PackedScene).instantiate()
		cow.set_script(ScriptedCow)
		cow.driver_id = ["daisy", "bessie"][index]
		cow.position = Vector3(1.6 * index, 0, -2.4 * index)
		add_child(cow)
		cows.append(cow)
	await _wait(0.6)
	for cow in cows:
		cow.set_driving_enabled(true)
	cows[0].caravan.body.linear_velocity = Vector3(speed, 0, 0)
	var start: Vector3 = cows[1].sphere.global_position
	var most := 0.0
	var turned := 0.0
	for step in 60:
		await get_tree().physics_frame
		most = maxf(most, cows[1].sphere.linear_velocity.length())
	turned = rad_to_deg(cows[1].vehicle_model.global_basis.z.angle_to(Vector3.BACK))
	print("RESULT caravan swings in at %.0f m/s: hits %d, the other cow is knocked away at %.1f m/s, moves %.1f m and turns %.0f degrees" % [
		speed, cows[0].caravan.hits, most, cows[1].sphere.global_position.distance_to(start), turned])
	for cow in cows:
		cow.queue_free()
	await _wait(0.1)

func _wait(seconds: float) -> void:
	for step in int(seconds * 60.0):
		await get_tree().physics_frame
