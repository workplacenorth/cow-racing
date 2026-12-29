extends Node3D

## Follows a single player like the scrolling camera in Super Skidmarks, or shows the whole
## track when several people share the screen. C switches between the two.

const FOLLOW_DISTANCE := 37.0
const PHONE_DISTANCE := 32.0 # a little nearer on a small screen
const CLOSE_UP_DISTANCE := 12.0
const PULL_BACK_SECONDS := 2.4
const ROAD_AHEAD := 16.0 # metres of coming road that the camera makes room for
const SLACK := 1.2 # the cow can move this far before the camera does
const EDGE := 7.0 # how close to the outermost road the camera may centre
const PHONE_SHIFT := Vector2(0.0, 3.2) # lifts the cow clear of the steering slider
const HUD_SHIFT := 2.6 # keeps the player clear of the panel on the left

@export_group("Properties")
@export var target: Vehicle

@onready var camera: Camera3D = $Camera

var _overview: Transform3D
var _focus := Vector3.ZERO
var _following: float = 0.0
var _close_up: float = 0.0
var _holding := false
var _nearest: int = -1
var _bounds := AABB()
var _jolt: float = 0.0
var _watched: Vehicle

@onready var _road: AIWaypointGenerator = $"../PATH/WaypointGenerator"

func _ready() -> void:
	_overview = camera.global_transform

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.physical_keycode == KEY_V:
		Handling.follow_camera = not Handling.follow_camera
		Handling.save()

func show_close_up() -> void:
	_close_up = 1.0
	_holding = true
	_following = 1.0
	_focus = target.sphere.global_position

func pull_back() -> void:
	_holding = false

func _process(delta: float) -> void:
	if target == null:
		return
	if _watched != target:
		if _watched != null:
			_watched.struck.disconnect(_feel_blow)
		_watched = target
		_watched.struck.connect(_feel_blow)
	var follow := Handling.follow_camera and RaceSelection.get_human_driver_ids().size() == 1
	if not _holding:
		_close_up = move_toward(_close_up, 0.0, delta / PULL_BACK_SECONDS)
	var near := smoothstep(0.0, 1.0, _close_up)
	var wanted := _limit(_road_view(target.sphere.global_position))
	if _following < 0.01:
		_focus = wanted
	var drift := wanted - _focus
	if drift.length() > SLACK:
		_focus = _focus.lerp(wanted - drift.normalized() * SLACK, 1.0 - exp(-2.6 * delta))
	_following = move_toward(_following, float(follow or _close_up > 0.0), delta / 1.4)
	var basis := _overview.basis
	var distance := lerpf(PHONE_DISTANCE if Touch.on else FOLLOW_DISTANCE, CLOSE_UP_DISTANCE, near)
	var centre := _focus.lerp(target.sphere.global_position, near)
	var shift := (-basis.x * HUD_SHIFT if not Touch.on else basis.x * PHONE_SHIFT.x - basis.y * PHONE_SHIFT.y) * distance / FOLLOW_DISTANCE
	var close := Transform3D(basis, centre + basis.z * distance + shift)
	camera.global_transform = _overview.interpolate_with(close, smoothstep(0.0, 1.0, _following))
	if _jolt > 0.01:
		var beat := Time.get_ticks_msec() * 0.001
		camera.global_position += (basis.y * sin(beat * 61.0) + basis.x * sin(beat * 47.0) * 0.6) * _jolt * _following
		_jolt *= exp(-9.0 * delta)

## A hard blow jolts the picture for a moment.
func _feel_blow(force: float) -> void:
	if force > 3.0:
		_jolt = maxf(_jolt, minf(force * 0.05, 0.45))

## Halfway between the cow and the road it is about to reach.
func _road_view(cow: Vector3) -> Vector3:
	var points := _road.waypoints
	if points.is_empty():
		return cow
	var count := points.size()
	var nearest := INF
	var from := _nearest
	for offset in range(-4, 6) if _nearest >= 0 else range(count):
		var index := posmod(maxi(from, 0) + offset, count)
		var gap := points[index].center.distance_squared_to(cow)
		if gap < nearest:
			nearest = gap
			_nearest = index
	if nearest > 150.0:
		_nearest = -1 # lost it, so look at the whole track next time
		return cow
	var steps := ceili(ROAD_AHEAD / _road.waypoint_spacing)
	var ahead := Vector3.ZERO
	for step in steps:
		ahead += points[(_nearest + step + 1) % count].center / steps
	cow.y *= 0.3 # a jump should lift the cow, not the view
	return cow.lerp(ahead, 0.6)

## Stops at the edge of the track, so the screen is not spent on empty fields.
func _limit(spot: Vector3) -> Vector3:
	if _bounds.size == Vector3.ZERO:
		for point in _road.waypoints:
			_bounds = AABB(point.center, Vector3.ZERO) if _bounds.size == Vector3.ZERO and _bounds.position == Vector3.ZERO else _bounds.expand(point.center)
	var least := _bounds.position + Vector3(EDGE, 0, EDGE)
	var most := _bounds.end - Vector3(EDGE, 0, EDGE)
	return Vector3(clampf(spot.x, least.x, maxf(least.x, most.x)), spot.y, clampf(spot.z, least.z, maxf(least.z, most.z)))
