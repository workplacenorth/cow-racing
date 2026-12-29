extends Node3D

## Throws cows at the barriers all the way round a track, hard and high, and counts those that get out:
##   godot --headless --fixed-fps 60 res://tools/barrier_check.tscn -- paris

const SPEED := 15.0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	RaceSelection.random_mode = false
	RaceSelection.selected_weather = "fair"
	Handling.reset()
	Handling.trailers = false
	var track := (load("res://scenes/tracks/%s.tscn" % args[0]) as PackedScene).instantiate()
	add_child(track)
	await _wait(1.0)
	var race := track.get_node("RaceController") as RaceController
	race.process_mode = Node.PROCESS_MODE_DISABLED # nobody is put back on the road
	var points: Array = race.waypoint_generator.waypoints
	var cows := race.cars.get_children().filter(func(node: Node) -> bool: return node is Vehicle)
	for cow: Vehicle in cows:
		cow.set_driving_enabled(false)
		cow.set_physics_process(false)
		cow.sphere.collision_mask = 1
	for gravity: float in [1.7, 0.6]:
		for lift: float in [0.0, 6.0]:
			var out := 0
			var thrown := 0
			var where: Array[String] = []
			var jobs: Array = []
			for index in points.size():
				for angle: float in [-90.0, -50.0, -20.0, 20.0, 50.0, 90.0]:
					jobs.append([index, angle])
			while not jobs.is_empty():
				var batch: Array = []
				for cow: Vehicle in cows:
					if jobs.is_empty():
						break
					var job: Array = jobs.pop_back()
					var point: Variant = points[job[0]]
					cow.sphere.gravity_scale = gravity
					cow.sphere.global_position = _floor(point.center) + Vector3.UP * 0.7
					cow.sphere.linear_velocity = point.forward.rotated(Vector3.UP, deg_to_rad(job[1])) * SPEED + Vector3.UP * lift
					batch.append([cow, job[0]])
				# Out means over the grass at any time, not only where it comes to rest.
				var gone: Dictionary = {}
				for step in 24:
					await _wait(0.05)
					for entry: Array in batch:
						if not race._road_map.is_road(entry[0].sphere.global_position):
							gone[entry[0]] = entry[1]
				thrown += batch.size()
				for cow: Vehicle in gone:
					out += 1
					where.append(str((points[gone[cow]].center as Vector3).snapped(Vector3.ONE)))
			var spots: Dictionary = {}
			for spot in where:
				spots[spot] = int(spots.get(spot, 0)) + 1
			print("RESULT %s gravity %.1f lift %.0f: %d of %d got out %s" % [args[0], gravity, lift, out, thrown, spots if spots.size() < 40 else "all round"])
	get_tree().quit()

func _floor(spot: Vector3) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 4.0, spot + Vector3.DOWN * 2.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if hit else spot

func _wait(seconds: float) -> void:
	for step in int(round(seconds * 60.0)):
		await get_tree().physics_frame
