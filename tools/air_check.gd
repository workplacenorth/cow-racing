extends "res://tools/handling_check.gd"

## Launches one cow, holds the steering in the air and prints how far it turns:
##   godot --headless --fixed-fps 60 res://tools/air_check.tscn

func _turn(towing: bool, steer: bool) -> void:
	Handling.trailers = towing
	var cow := (load("res://scenes/vehicle.tscn") as PackedScene).instantiate()
	cow.set_script(ScriptedCow)
	cow.driver_id = "daisy"
	add_child(cow)
	await _wait(0.5)
	cow.set_driving_enabled(true)
	cow.controls = Vector2(0, 1)
	await _wait(1.5)
	cow.sphere.linear_velocity.y = 4.5
	await _wait(0.12)
	cow.controls = Vector2(1.0 if steer else 0.0, 1)
	var longest := 0.0
	while cow.air_time > 0.0:
		longest = cow.air_time
		await _wait(0.02)
	var nose: float = rad_to_deg(cow.vehicle_model.global_basis.z.signed_angle_to(Vector3.BACK, Vector3.UP))
	var going: Vector3 = cow.sphere.linear_velocity
	var path: float = rad_to_deg(Vector3(going.x, 0, going.z).signed_angle_to(Vector3.BACK, Vector3.UP))
	print("RESULT caravan %s, steering %s: %.2f s in the air, nose turned %.0f°, flight bent %.0f°" % [towing, steer, longest, nose, path])
	cow.queue_free()
	await _wait(0.1)
