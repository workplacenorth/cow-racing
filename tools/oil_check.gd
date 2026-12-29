extends Node

## Drives a player's cow over the first oil patch and prints how it spins. With a folder, takes pictures:
##   godot --headless --fixed-fps 60 res://tools/oil_check.tscn -- paris [caravans] [picture folder]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[-1] if args[-1].begins_with("/") else ""
	RaceSelection.random_mode = false
	Handling.reset()
	Handling.trailers = args.has("caravans")
	var track := (load("res://scenes/tracks/%s.tscn" % args[0]) as PackedScene).instantiate()
	add_child(track)
	var race := track.get_node("RaceController") as RaceController
	await race.race_started
	var cow: Vehicle
	for state: CarRaceState in race.standings:
		if state.vehicle is PlayerCar:
			cow = state.vehicle
	var patches := track.get_node("RoadPatches") as RoadPatches
	for number in patches.oils.size():
		var oil := patches.oils[number]
		var along: Vector3 = oil["along"]
		var spot: Vector3 = oil["middle"] - along * 7.0
		cow.rescue(spot - Vector3.UP * 1.4, along)
		cow.sphere.linear_velocity = along * 13.0
		var nearest := 0
		for index in race.waypoint_generator.waypoints.size():
			var waypoint := race.waypoint_generator.waypoints[index]
			if waypoint.forward.dot(along) > 0.7 and waypoint.center.distance_to(spot) < race.waypoint_generator.waypoints[nearest].center.distance_to(spot):
				nearest = index
		for state: CarRaceState in race.standings:
			if state.vehicle == cow:
				state.waypoint_segment_index = nearest
		Touch.drive = Vector2(0, 1)
		var turned := 0.0
		var before: Vector3 = cow.vehicle_model.global_basis.z
		var line: Array[String] = []
		var warned := false
		for tick in 150:
			await get_tree().physics_frame
			var nose: Vector3 = cow.vehicle_model.global_basis.z
			turned += Vector2(nose.x, nose.z).angle_to(Vector2(before.x, before.z))
			before = nose
			warned = warned or race.wrong_way.showing
			if tick % 15 == 0:
				line.append("%d°/%.0f" % [rad_to_deg(turned), cow.sphere.linear_velocity.length()])
			if folder != "" and number == 0 and tick in [10, 50]:
				await _shoot("%s/%s_oil%d.png" % [folder, args[0], tick])
		print("RESULT patch %d spun %dx, turned/speed every quarter second: %s, warned %s" % [number, cow.oil_spins, " ".join(line), warned])
	# Facing backwards on purpose: the sign must come up.
	var waypoint := race.waypoint_generator.waypoints[20]
	cow.rescue(waypoint.center - Vector3.UP * 1.4, -waypoint.forward)
	for state: CarRaceState in race.standings:
		if state.vehicle == cow:
			state.waypoint_segment_index = 20
	Touch.drive = Vector2.ZERO
	for tick in 60:
		await get_tree().process_frame
	print("RESULT facing backwards, sign shown: ", race.wrong_way.showing)
	if folder != "":
		await _shoot("%s/%s_wrong.png" % [folder, args[0]])
	get_tree().quit()

func _shoot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
