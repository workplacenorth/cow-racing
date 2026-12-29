extends Node3D

## Drives one cow through the same turn on flat ground and prints how it answers:
##   godot --headless --fixed-fps 60 res://tools/handling_check.tscn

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
	for towing: bool in [false, true]:
		for pedal: float in [1.0, 0.0, -0.7]:
			for run_up: float in [0.9, 2.0]:
				await _turn(towing, pedal, run_up)
	for run_up: float in [0.5, 0.9, 2.0]:
		await _hold(run_up)
	get_tree().quit()

func _turn(towing: bool, pedal: float, run_up: float) -> void:
	Handling.trailers = towing
	var cow := (load("res://scenes/vehicle.tscn") as PackedScene).instantiate()
	cow.set_script(ScriptedCow)
	cow.driver_id = "daisy"
	add_child(cow)
	await _wait(0.5)
	cow.set_driving_enabled(true)
	cow.controls = Vector2(0, 1)
	await _wait(run_up)
	print("RESULT caravan %s, %s: entry %.1f m/s" % [towing, {1.0: "keeps the power on", 0.0: "lifts off", -0.7: "brakes"}[pedal], cow.ground_speed])
	cow.controls = Vector2(1, pedal)
	for tick in 7:
		await _wait(0.15)
		if tick == 3:
			cow.controls = Vector2(0, 1)
		var nose: float = rad_to_deg(cow.vehicle_model.global_basis.z.signed_angle_to(Vector3.BACK, Vector3.UP))
		var going: Vector3 = cow.sphere.linear_velocity
		var path: float = rad_to_deg(Vector3(going.x, 0, going.z).signed_angle_to(Vector3.BACK, Vector3.UP))
		print("RESULT   %.2fs nose %4.0f°  travel %4.0f°  slip %4.0f°  speed %.1f%s" % [
			(tick + 1) * 0.15, nose, path, wrapf(nose - path, -180, 180), going.length(), "  <- steering released" if tick == 3 else "",
		])
	cow.queue_free()
	await _wait(0.1)

## Holds the steering off the power, to see that the cow rolls round a bend and does not spin.
func _hold(run_up: float) -> void:
	Handling.trailers = false
	var cow := (load("res://scenes/vehicle.tscn") as PackedScene).instantiate()
	cow.set_script(ScriptedCow)
	cow.driver_id = "daisy"
	add_child(cow)
	await _wait(0.5)
	cow.set_driving_enabled(true)
	cow.controls = Vector2(0, 1)
	await _wait(run_up)
	cow.controls = Vector2(1, 0)
	for tick in 6:
		var turned := 0.0
		var before: Vector3 = cow.vehicle_model.global_basis.z
		for step in 12:
			await get_tree().physics_frame
			var nose: Vector3 = cow.vehicle_model.global_basis.z
			turned += absf(rad_to_deg(before.signed_angle_to(nose, Vector3.UP)))
			before = nose
		print("RESULT held off the power %.1fs: turned %3.0f degrees, speed %.1f" % [(tick + 1) * 0.2, turned, cow.sphere.linear_velocity.length()])
	cow.queue_free()
	await _wait(0.1)

func _wait(seconds: float) -> void:
	for step in int(seconds * 60.0):
		await get_tree().physics_frame
