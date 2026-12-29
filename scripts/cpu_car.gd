class_name CpuCar
extends Vehicle

@export_category("CPU Driving")
@export_node_path("AIWaypointGenerator") var waypoint_generator_path: NodePath = ^"../PATH/WaypointGenerator"
@export_range(1, 10, 1) var waypoint_look_ahead: int = 2
@export_range(-1.0, 1.0, 0.05) var lane_offset: float = 0.0
@export_range(0.1, 5.0, 0.05) var cpu_steering_gain: float = 1.5
@export_range(0.0, 1.0, 0.05) var cruise_throttle: float = 0.85
@export_range(0.0, 1.0, 0.05) var corner_throttle: float = 0.5
@export_range(0.1, 3.14, 0.05) var full_corner_angle: float = 0.8

@export_category("CPU Avoidance")
@export_range(0.5, 10.0, 0.25) var avoidance_distance: float = 3.0
@export_range(5.0, 60.0, 1.0) var avoidance_spread_degrees: float = 25.0
@export_range(0.0, 3.0, 0.05) var avoidance_strength: float = 1.25
@export_range(0.0, 1.0, 0.05) var blocked_throttle_multiplier: float = 0.35
@export var prefer_right_pass: bool = true

@export_category("CPU Recovery")
@export_range(1.0, 10.0, 0.5) var no_progress_timeout: float = 4.0
@export_range(0.5, 4.0, 0.1) var wedged_timeout: float = 1.2
@export_range(0.05, 1.0, 0.05) var wedged_velocity_threshold: float = 0.9
@export_range(0.2, 2.0, 0.1) var recovery_reverse_duration: float = 1.0
@export_range(0.1, 1.0, 0.05) var recovery_reverse_throttle: float = 0.9
@export_range(0.5, 5.0, 0.1) var recovery_guidance_duration: float = 1.2
@export_range(1, 8, 1) var recovery_window_behind: int = 3
@export_range(1, 12, 1) var recovery_window_ahead: int = 6

## How far ahead, in seconds of travel, the cow aims.
const AIM_SECONDS := 0.32
## After a rescue: how long it drives gently, and how much of its usual cornering speed it dares.
const CAREFUL_SECONDS := 4.0
const CAREFUL_HOLD := 0.35
var _careful_time := 0.0

var behavior_id: String = ""
var waypoint_generator: AIWaypointGenerator
var _current_waypoint_index: int = -1
## Below 1 while it is well ahead of the player, to keep the race close.
var pace_share: float = 1.0
var _can_drive: bool = false
var _last_progress_waypoint: int = -1
var _no_progress_time: float = 0.0
var _wedged_time: float = 0.0
var _reverse_time_remaining: float = 0.0
var _guidance_time_remaining: float = 0.0

func configure_behavior(p_behavior_id: String) -> void:
	var profile := CpuBehaviorRoster.get_profile(p_behavior_id)
	if profile.is_empty():
		return

	behavior_id = p_behavior_id
	waypoint_look_ahead = int(profile["waypoint_look_ahead"])
	lane_offset = float(profile["lane_offset"])
	cpu_steering_gain = float(profile["cpu_steering_gain"])
	cruise_throttle = float(profile["cruise_throttle"])
	corner_throttle = float(profile["corner_throttle"])
	full_corner_angle = float(profile["full_corner_angle"])
	avoidance_distance = float(profile["avoidance_distance"])
	avoidance_spread_degrees = float(profile["avoidance_spread_degrees"])
	avoidance_strength = float(profile["avoidance_strength"])
	blocked_throttle_multiplier = float(profile["blocked_throttle_multiplier"])
	prefer_right_pass = bool(profile["prefer_right_pass"])

func _ready() -> void:
	super._ready()

	waypoint_generator = get_node_or_null(waypoint_generator_path) as AIWaypointGenerator
	if waypoint_generator == null:
		push_error("%s cannot find its AIWaypointGenerator at %s." % [name, waypoint_generator_path])
		return

	if not waypoint_generator.is_ready:
		await waypoint_generator.waypoints_ready

	if waypoint_generator.waypoints.is_empty():
		push_error("%s cannot drive because no AI waypoints were generated." % name)
		return

	_current_waypoint_index = _find_nearest_waypoint()
	_last_progress_waypoint = _current_waypoint_index
	_can_drive = true
	if Debug.DEBUG_VERBOSE:
		print("CPU car %s ready at waypoint %d" % [sphere.car_name, _current_waypoint_index])

## Tests only: drive like a person on a keyboard, with full or no steering, slow to react and never braking.
static var by_hand := false
static var never_lifts := false
var _presses: Array[Vector2] = []

func get_control_input() -> Vector2:
	var wanted := _choose_controls()
	if not by_hand:
		return wanted
	_presses.append(Vector2(signf(wanted.x) * float(absf(wanted.x) > 0.3), float(wanted.y > -0.3) if _reverse_time_remaining <= 0.0 else -1.0))
	var now: Vector2 = _presses.pop_front() if _presses.size() > 10 else Vector2.ZERO
	if never_lifts and _reverse_time_remaining <= 0.0:
		now.y = 1.0
	return now

func _choose_controls() -> Vector2:
	if not _can_drive:
		return Vector2.ZERO

	_advance_waypoint()
	_update_recovery(get_physics_process_delta_time())
	_careful_time -= get_physics_process_delta_time()

	var forward := _flat(vehicle_model.global_basis.z)
	var travel := _flat(sphere.linear_velocity)
	var speed := Vector2(sphere.linear_velocity.x, sphere.linear_velocity.z).length()

	# Aim further ahead when going faster, so the nose turns before the bend.
	var ahead := 3.0 if _is_recovering() else 2.6 + speed * AIM_SECONDS
	var target := _point_ahead(ahead)
	var direction := _flat(target - sphere.global_position)
	if direction == Vector3.ZERO:
		return Vector2(0.0, corner_throttle)

	# Correct for where the cow is really sliding to, not only for where it points.
	var error := forward.signed_angle_to(direction, Vector3.UP)
	if speed > 2.0:
		error += 0.45 * clampf(travel.signed_angle_to(direction, Vector3.UP), -0.8, 0.8)
	var path_steering := clampf(-error * cpu_steering_gain * 1.5 + angular_speed * 0.16, -1.0, 1.0)

	if _reverse_time_remaining > 0.0:
		return Vector2(-path_steering, -recovery_reverse_throttle)

	var limit := minf(_safe_speed(speed), Handling.top_speed * pace_share)
	var throttle := 1.0
	if speed > limit * 1.12:
		throttle = -0.8
	elif speed > limit:
		throttle = 0.15
	elif speed > limit * 0.85:
		throttle = 0.6
	if absf(error) > 1.2:
		throttle = minf(throttle, 0.4)
	if _guidance_time_remaining > 0.0:
		throttle = minf(throttle, corner_throttle)
	# Climbing a ramp takes everything it has, above all with a caravan behind.
	if vehicle_model.global_basis.z.y > 0.1 and speed < limit:
		throttle = 1.0

	var avoidance := _get_avoidance(forward)
	var steering := clampf(path_steering + avoidance.x * avoidance_strength * 0.5, -1.0, 1.0)
	if throttle > 0.0:
		throttle *= lerpf(1.0, blocked_throttle_multiplier, avoidance.y * 0.6)
	return Vector2(steering, throttle)

func _flat(vector: Vector3) -> Vector3:
	vector.y = 0.0
	return vector.normalized()

func _point_ahead(distance: float) -> Vector3:
	var points := waypoint_generator.waypoints
	var steps := distance / waypoint_generator.waypoint_spacing
	var index := _current_waypoint_index + int(steps)
	# Keep off the inside wall: the tighter the bend, the closer to the middle.
	var before := _flat(points[_current_waypoint_index].forward)
	var bend := absf(before.signed_angle_to(_flat(points[(index + 1) % points.size()].forward), Vector3.UP))
	var lane := lane_offset * (1.0 - clampf(bend * 0.8, 0.0, 0.9))
	var from := points[index % points.size()].get_lane_point(lane)
	var to := points[(index + 1) % points.size()].get_lane_point(lane)
	return from.lerp(to, steps - floorf(steps))

## The fastest this cow can go now and still slow down for the bends it can see.
func _safe_speed(speed: float) -> float:
	var points := waypoint_generator.waypoints
	var spacing := waypoint_generator.waypoint_spacing
	var hold := Handling.grip * weather_grip * cruise_throttle * (0.6 if caravan != null else 1.0)
	# The banks help the computer cows as well.
	hold *= 1.25
	if _careful_time > 0.0:
		hold *= CAREFUL_HOLD
	var limit := INF
	for step in 2 + int(speed * 1.1 / spacing) + 1:
		var here := points[(_current_waypoint_index + step) % points.size()].forward
		var next := points[(_current_waypoint_index + step + 2) % points.size()].forward
		var bend := absf(_flat(here).signed_angle_to(_flat(next), Vector3.UP)) / (spacing * 2.0)
		if bend < 0.02:
			continue
		var corner := sqrt(hold / bend)
		limit = minf(limit, sqrt(corner * corner + 2.0 * hold * 0.6 * step * spacing))
	return limit

func _update_recovery(delta: float) -> void:
	if _current_waypoint_index != _last_progress_waypoint:
		_last_progress_waypoint = _current_waypoint_index
		_no_progress_time = 0.0
		_wedged_time = 0.0
		_reverse_time_remaining = 0.0
		_guidance_time_remaining = 0.0
		return

	if _reverse_time_remaining > 0.0:
		_reverse_time_remaining = maxf(0.0, _reverse_time_remaining - delta)
		return
	if _guidance_time_remaining > 0.0:
		_guidance_time_remaining = maxf(0.0, _guidance_time_remaining - delta)
		return

	_no_progress_time += delta
	var horizontal_velocity := sphere.linear_velocity
	horizontal_velocity.y = 0.0
	if absf(input.z) > 0.25 and horizontal_velocity.length() < wedged_velocity_threshold:
		_wedged_time += delta
	else:
		_wedged_time = 0.0

	var is_wedged := _wedged_time >= wedged_timeout
	if _no_progress_time >= no_progress_timeout or is_wedged:
		_begin_recovery(is_wedged)

func _begin_recovery(reverse_first: bool) -> void:
	_current_waypoint_index = _find_local_recovery_waypoint()
	_last_progress_waypoint = _current_waypoint_index
	_no_progress_time = 0.0
	_wedged_time = 0.0
	_reverse_time_remaining = recovery_reverse_duration if reverse_first else 0.0
	_guidance_time_remaining = recovery_guidance_duration
	if Debug.DEBUG_VERBOSE:
		print("CPU recovery: %s reacquired waypoint %d%s." % [
			driver_name,
			_current_waypoint_index,
			" after becoming wedged" if reverse_first else " after losing progress",
		])

## Forget where it was heading, after being put back further round the track.
func resume_from(waypoint_index: int) -> void:
	_current_waypoint_index = waypoint_index
	_last_progress_waypoint = waypoint_index
	_no_progress_time = 0.0
	_wedged_time = 0.0
	_reverse_time_remaining = 0.0
	# Take the bend that caught it out slowly this time.
	_careful_time = CAREFUL_SECONDS
	_guidance_time_remaining = 0.0

func _is_recovering() -> bool:
	return _reverse_time_remaining > 0.0 or _guidance_time_remaining > 0.0

func _find_local_recovery_waypoint() -> int:
	var waypoint_count := waypoint_generator.waypoints.size()
	var nearest_index := _current_waypoint_index
	var nearest_distance := INF

	for offset in range(-recovery_window_behind, recovery_window_ahead + 1):
		var candidate_index := posmod(_current_waypoint_index + offset, waypoint_count)
		var distance := sphere.global_position.distance_squared_to(
			waypoint_generator.waypoints[candidate_index].center
		)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = candidate_index

	return nearest_index

func _get_avoidance(current_forward: Vector3) -> Vector2:
	var spread := deg_to_rad(avoidance_spread_degrees)
	var left_direction := current_forward.rotated(Vector3.UP, spread)
	var right_direction := current_forward.rotated(Vector3.UP, -spread)

	var center_hit := _cast_for_vehicle(current_forward)
	var left_hit := _cast_for_vehicle(left_direction)
	var right_hit := _cast_for_vehicle(right_direction)

	var center_threat := _threat_from_hit(center_hit)
	var left_threat := _threat_from_hit(left_hit)
	var right_threat := _threat_from_hit(right_hit)
	var strongest_threat := maxf(center_threat, maxf(left_threat, right_threat))

	var avoidance_steering := left_threat - right_threat
	if center_threat > 0.0:
		var passing_steering := 1.0 if prefer_right_pass else -1.0
		var hit_position: Vector3 = center_hit.position
		var vehicle_right: Vector3 = -vehicle_model.global_basis.x.normalized()
		var obstacle_side := (hit_position - sphere.global_position).dot(vehicle_right)
		if absf(obstacle_side) > 0.05:
			passing_steering = -signf(obstacle_side)
		avoidance_steering += passing_steering * center_threat

	return Vector2(clampf(avoidance_steering, -1.0, 1.0), strongest_threat)

func _cast_for_vehicle(direction: Vector3) -> Dictionary:
	var origin := sphere.global_position
	var query := PhysicsRayQueryParameters3D.create(
		origin,
		origin + direction * avoidance_distance,
		1 << 3
	)
	query.exclude = [sphere.get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return get_world_3d().direct_space_state.intersect_ray(query)

func _threat_from_hit(hit: Dictionary) -> float:
	if hit.is_empty():
		return 0.0

	var hit_position: Vector3 = hit.position
	var distance := sphere.global_position.distance_to(hit_position)
	return 1.0 - clampf(distance / avoidance_distance, 0.0, 1.0)

func _find_nearest_waypoint() -> int:
	var nearest_index := 0
	var nearest_distance := INF

	for index in waypoint_generator.waypoints.size():
		var distance := sphere.global_position.distance_squared_to(
			waypoint_generator.waypoints[index].center
		)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_index = index

	return nearest_index

func _advance_waypoint() -> void:
	var waypoint_count := waypoint_generator.waypoints.size()

	for step in waypoint_count:
		var next_index := (_current_waypoint_index + 1) % waypoint_count
		var current_distance := sphere.global_position.distance_squared_to(
			waypoint_generator.waypoints[_current_waypoint_index].center
		)
		var next_distance := sphere.global_position.distance_squared_to(
			waypoint_generator.waypoints[next_index].center
		)

		if next_distance >= current_distance:
			break

		_current_waypoint_index = next_index
