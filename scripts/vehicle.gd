class_name Vehicle extends Node3D

## A cow slides like the ones in Super Skidmarks. Steering turns the nose, but the cow keeps
## travelling the way it was going until the tyres have pushed it round. That push is limited,
## pulling away uses some of it up, and once the cow slides there is less of it. So the nose has
## to be turned before the bend, and power then drives the cow out of it.

const BRAKING := 13.0
const CLIMBING := 11.0
const REVERSE_SPEED := 3.5
const REVERSE_POWER := 7.0
const ROLLING_DRAG := 0.12
const TYRE_STIFFNESS := 9.0
## Sideways speeds, in metres a second, at which the tyres start to let go and have let go.
const SLIDE_STARTS := 1.0
const SLIDE_FULL := 3.6
## The least blow a cow complains about, and how long before any cow complains again.
const ANNOYING_BLOW := 6.5
const HUSH_MSEC := 15000
## Share of the grip that full power uses up, and how much it helps the back end step out.
const POWER_COSTS_GRIP := 0.5
const POWER_SWINGS := 0.1
## Off the power the weight goes on to the front wheels: they pull the cow round harder (the
## lift_turn setting) and the engine slows it a little. So lifting off tightens the line, and power pushes it wide.
const ENGINE_BRAKING := 1.2
## Least share of the steering that is left at a crawl, off the power.
const CRAWL_STEER := 0.3
## Share of the steering bite left with a caravan straight behind, and with one swung right out.
const TOWING_BITE := 0.7
const SWUNG_BITE := 0.2
## The tightest circle a cow rolls round off the power, as a radius in metres.
const TIGHTEST_CIRCLE := 2.2
## How far the nose can be steered away from the way the cow travels, in radians: where it starts
## to resist, and where it goes no further.
const SLIDE_ANGLE_EASY := 0.35
const SLIDE_ANGLE_MOST := 0.95
## Extra hold on a bank, per unit of lean. A steep one leans about 0.3.
const BANK_HOLD := 2.5
## A blow mostly shoves a cow along, and only turns it a little.
const HIT_SHOVE := 0.45
const HIT_TWIST := 0.1

## Height of the cow's middle above the road: at rest, and where the wheels have left it.
const RIDE_HEIGHT := 0.66
const LIFT_OFF := 0.86
## How quickly the flight path follows the nose while steering in the air.
const AIR_CARVE := 1.6
const GRASS_GRIP := 0.5
const GRASS_DRAG := 0.9

## Mud: little to push against, and it drags at the wheels. Water slows a cow less, and holds it better.
const MUD_GRIP := 0.5
const MUD_DRAG := 2.6
const WATER_GRIP := 0.75
const WATER_DRAG := 0.6

## Oil: the cow goes on the way it was going and spins, about once round, whatever its driver does.
const OIL_PACE := 4.0 # slower than this it only slithers
const OIL_GRIP := 0.12
const OIL_SECONDS := 1.15
const OIL_SPIN := 10.5 # radians a second at first

const RAIN_GRIP := 0.72
const SNOW_GRIP := 0.45
const COW_SCALE := 1.2
const SHEEN_SHADER: Shader = preload("res://shaders/car_sheen_sweep.gdshader")

## A blow from another cow or a barrier, as the speed it changed in metres a second.
signal struck(force: float)

@export_category("Skidmarks")
@export var skidmarks_enabled: bool = true
@export_range(0.05, 1.0, 0.05) var rear_skid_threshold: float = 0.3
@export_range(0.1, 1.0, 0.05) var severe_lateral_ratio: float = 0.5
@export_range(0.1, 1.0, 0.05) var skidmark_minimum_speed: float = 0.2
@export_range(0.05, 0.5, 0.01) var wheel_ray_start_offset: float = 0.18
@export_range(0.2, 1.0, 0.05) var wheel_ray_length: float = 0.5

@export_category("Driver")
@export var driver_id: String = ""

var driver_name: String = "Driver"
var car_number: int = -1
var portrait: Texture2D
var car_color: Color = Color.WHITE

@export_category("Race")
@export var driving_enabled: bool = false

# Nodes

# ─── KEY CHANGE: Explicitly typed as your new VehicleSphere class ───
@onready var sphere: VehicleSphere = $Sphere
@onready var raycast: RayCast3D = $Ground

# Vehicle elements

@onready var vehicle_model = $Container
@onready var cow: CowModel = _add_cow()
@onready var vehicle_body = _find_visible_model_part("body")


@onready var wheel_fl = _find_visible_model_part("wheel-front-left")
@onready var wheel_fr = _find_visible_model_part("wheel-front-right")
@onready var wheel_bl = _find_visible_model_part("wheel-back-left")
@onready var wheel_br = _find_visible_model_part("wheel-back-right")

# Effects

@onready var trail_left = get_node_or_null("Container/TrailLeft")
@onready var trail_right = get_node_or_null("Container/TrailRight")
@onready var headlights: Node3D = $Container/Lights/HeadLights
@onready var skidmark_emitter: Node = $SkidmarkEmitter
var _finish_coast_distance: float = 0.0
var _finish_coast_start: Vector3
var _finish_coast_speed: float = 0.0
var _race_finished: bool = false
var _engine_sound_suppressed: bool = false
var _engine_fade_tween: Tween
var weather_grip: float = 1.0
var side_slip: float = 0.0
var ground_speed: float = 0.0
var caravan: Caravan
var _place_tag: Label3D
var _player_label := ""
var _ring: MeshInstance3D
var _arm_performance_profile := false
var _sheen_material: ShaderMaterial
var _sheen_meshes: Array[MeshInstance3D] = []

# Sounds

@onready var screech_sound: AudioStreamPlayer3D = $Container/ScreechSound
@onready var engine_sound: AudioStreamPlayer3D = $Container/EngineSound
@onready var impact_sound: AudioStreamPlayer3D = $Container/ImpactSound
@onready var moo_sound: AudioStreamPlayer3D = $Container/MooSound

# Verif

var _verification_count: int = 0
var _verified: bool = false

# Time


var input: Vector3
var normal: Vector3

var acceleration: float
var angular_speed: float
var linear_speed: float

var colliding: bool
## 1 with the wheels pressed on the road, 0 once they have left it.
var wheel_load: float = 1.0
var on_grass: bool = false
## Seconds of spinning left after driving over oil, and which way round.
var oil_time := 0.0
var _oil_turn := 1.0
var _oil_pace := 0.0
var oil_spins := 0
## Mud, oil or water under the wheels, one of the kinds in RoadPatches.
var wading: int = RoadPatches.NOTHING
var _patches: RoadPatches
var _spray: CPUParticles3D
var _splash_sound: AudioStreamPlayer3D
var air_time: float = 0.0
## Pitch and roll, in radians a second about world axes, while flying.
var tumble := Vector3.ZERO
var _shaken: float = 0.0
var _last_velocity := Vector3.ZERO
## Shared by the whole herd, so that moos stay rare.
static var _last_moo := -HUSH_MSEC
var moos := 0

var linear_velocity: Vector3
var prev_position: Vector3

var calculated_lean: float

# Public Functions

func get_vehicle_position() -> Vector3: return vehicle_model.global_position

func set_start_highlight(enabled: bool) -> void:
	if enabled:
		if _sheen_material == null:
			_sheen_material = ShaderMaterial.new()
			_sheen_material.shader = SHEEN_SHADER
		_sheen_material.set_shader_parameter("sheen_color", car_color.lightened(0.6))
		_sheen_meshes.clear()
		for node in find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			mesh.material_overlay = _sheen_material
			_sheen_meshes.append(mesh)
		return

	for mesh in _sheen_meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = null
	_sheen_meshes.clear()

func set_driving_enabled(enabled: bool) -> void:
	driving_enabled = enabled
	if driving_enabled:
		_race_finished = false
		_finish_coast_distance = 0.0
	elif not driving_enabled:
		input = Vector3.ZERO
		linear_speed = 0.0
		angular_speed = 0.0

func fade_engine_sound(duration: float = 0.25) -> void:
	_engine_sound_suppressed = true
	if _engine_fade_tween != null and _engine_fade_tween.is_valid():
		_engine_fade_tween.kill()
	_engine_fade_tween = create_tween()
	_engine_fade_tween.tween_property(engine_sound, "volume_db", -80.0, duration)
	_engine_fade_tween.tween_callback(engine_sound.stop)

func stop_race_audio() -> void:
	_engine_sound_suppressed = true
	if _engine_fade_tween != null and _engine_fade_tween.is_valid():
		_engine_fade_tween.kill()
	engine_sound.stop()
	screech_sound.stop()
	impact_sound.stop()
	moo_sound.stop()

func begin_finish_coast(distance: float) -> void:
	_race_finished = true
	_finish_coast_distance = maxf(distance, 0.0)
	_finish_coast_start = sphere.global_position
	_finish_coast_speed = maxf(linear_speed, 0.25)
	driving_enabled = _finish_coast_distance > 0.0
	if not driving_enabled:
		set_driving_enabled(false)

## The only time a cow moos: something has just hit it, or it has hit something, hard.
## Force is the speed lost or gained in the blow, in metres a second.
func _annoy(force: float, by_player: bool) -> void:
	# Computer cows only complain about the player: their own squabbles stay quiet.
	if _player_label.is_empty() and not by_player:
		return
	if not driving_enabled or _race_finished or force < ANNOYING_BLOW or moo_sound.playing:
		return
	var now := int(Engine.get_physics_frames() * 1000.0 / Engine.physics_ticks_per_second)
	if now - _last_moo < HUSH_MSEC:
		return
	_last_moo = now
	moos += 1
	# Each cow keeps its own voice. A harder blow gets a louder complaint.
	moo_sound.pitch_scale = 0.88 + 0.06 * (absi(hash(driver_id)) % 6)
	moo_sound.volume_db = remap(clampf(force, ANNOYING_BLOW, 12.0), ANNOYING_BLOW, 12.0, -7.0, 0.0)
	moo_sound.play()

# Functions

func start_weather_transition(weather: String, duration: float) -> void:
	if weather != RaceSelection.WEATHER_SNOW:
		return
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "weather_grip", SNOW_GRIP, duration)

func set_place(place: int) -> void:
	const ENDINGS := ["TH", "ST", "ND", "RD"]
	var ordinal: String = "%d%s" % [place, ENDINGS[place] if place < 4 else "TH"]
	if RaceSelection.practice:
		ordinal = ""
	_place_tag.text = ordinal if _player_label.is_empty() else ("%s %s" % [_player_label, ordinal]).strip_edges()

## A larger bright tag, and a ring on the ground that also shows where a jump will land.
func mark_as_player(label: String) -> void:
	_player_label = label
	_place_tag.text = label
	_place_tag.font_size = 66
	_place_tag.outline_size = 22
	_place_tag.modulate = Color(1.0, 0.93, 0.2)
	_place_tag.render_priority = 2
	_place_tag.outline_render_priority = 1
	_ring = MeshInstance3D.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 1.25
	hoop.outer_radius = 1.5
	hoop.rings = 40
	hoop.ring_segments = 6
	_ring.mesh = hoop
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(1.0, 0.93, 0.2)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.material_override = paint
	add_child(_ring)
	_ring.top_level = true

func _place_ring() -> void:
	var middle := sphere.global_position
	var query := PhysicsRayQueryParameters3D.create(middle, middle + Vector3.DOWN * 12.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	_ring.visible = not hit.is_empty()
	if hit.is_empty():
		return
	var up: Vector3 = hit.normal
	var side := up.cross(Vector3.FORWARD).normalized()
	_ring.global_transform = Transform3D(Basis(side, up, side.cross(up)).scaled_local(Vector3(1, 0.35, 1)), hit.position + up * 0.03)

func _add_place_tag() -> void:
	_place_tag = Label3D.new()
	_place_tag.font = preload("res://fonts/Ezarion-Bold.ttf")
	_place_tag.font_size = 48
	_place_tag.pixel_size = 0.011
	_place_tag.outline_size = 14
	_place_tag.modulate = car_color.lightened(0.55)
	_place_tag.outline_modulate = Color(0.12, 0.08, 0.05)
	_place_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_place_tag.no_depth_test = true
	add_child(_place_tag)

func _match_caravan() -> void:
	if Handling.trailers and caravan == null:
		caravan = Caravan.attach(self, sphere, vehicle_model.global_basis.z, car_color)
	elif not Handling.trailers and caravan != null:
		caravan.queue_free()
		caravan = null

## Puts a stranded cow back on the road.
func rescue(spot: Vector3, facing: Vector3) -> void:
	facing.y = 0.0
	sphere.global_position = spot + Vector3.UP * 2.2 # above the bank, where there is one
	sphere.linear_velocity = Vector3.ZERO
	angular_speed = 0.0
	tumble = Vector3.ZERO
	_shaken = 0.0
	oil_time = 0.0
	on_grass = false
	vehicle_model.global_basis = Basis.looking_at(-facing.normalized())
	vehicle_model.position = sphere.position - Vector3(0, 0.65, 0)
	prev_position = vehicle_model.position
	if caravan != null:
		caravan.follow(sphere.global_position, facing.normalized())

func _prepare_sphere() -> void:
	# The sphere only carries weight and bumps into things. It no longer rolls.
	sphere.lock_rotation = true
	sphere.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	sphere.linear_damp = 0.0
	sphere.physics_material_override = PhysicsMaterial.new()
	sphere.physics_material_override.friction = 0.0
	sphere.physics_material_override.bounce = 0.35

func _add_cow() -> CowModel:
	var model := CowModel.create(
		CowBreeds.get_breed(driver_id),
		DriverRoster.get_profile(driver_id).get("car_color", Color.WHITE)
	)
	model.scale = Vector3.ONE * COW_SCALE
	$Container.add_child(model)
	return model

func _find_visible_model_part(part_name: String) -> MeshInstance3D:
	var container := get_node_or_null("Container")
	if container == null:
		return null

	var fallback: MeshInstance3D
	for node in container.find_children(part_name, "MeshInstance3D", true, false):
		var mesh_part := node as MeshInstance3D
		if fallback == null:
			fallback = mesh_part
		if mesh_part.is_visible_in_tree():
			return mesh_part

	return fallback

func _enter_tree() -> void:
	add_to_group("race_vehicles")

func _ready() -> void:
	_arm_performance_profile = OS.has_feature("arm64") or OS.has_feature("arm32")
	if _arm_performance_profile:
		if trail_left != null:
			trail_left.emitting = false
			trail_left.visible = false
		if trail_right != null:
			trail_right.emitting = false
			trail_right.visible = false

	headlights.visible = RaceSelection.night_enabled
	if RaceSelection.selected_weather == RaceSelection.WEATHER_RAIN:
		weather_grip = RAIN_GRIP

	var profile := DriverRoster.get_profile(driver_id)
	if not profile.is_empty():
		driver_name = profile["display_name"]
		car_number = profile["car_number"]
		portrait = profile["portrait"]
		car_color = profile["car_color"]

	_patches = get_node_or_null("../../RoadPatches") as RoadPatches
	if _patches != null:
		_add_spray()
	_prepare_sphere()
	_add_place_tag()
	_match_caravan()
	Handling.changed.connect(_match_caravan)

	sphere.car_name = driver_name
	sphere.car_number = car_number

func _physics_process(delta):

	if _finish_coast_distance > 0.0:
		var finish_offset := sphere.global_position - _finish_coast_start
		finish_offset.y = 0.0
		if finish_offset.length() >= _finish_coast_distance:
			_finish_coast_distance = 0.0
			set_driving_enabled(false)

	_read_controls()
	colliding = raycast.is_colliding()
	if colliding:
		normal = raycast.get_collision_normal()
		var gap := (sphere.global_position - raycast.get_collision_point()).dot(normal)
		wheel_load = 1.0 - smoothstep(RIDE_HEIGHT, LIFT_OFF, gap)
		colliding = wheel_load > 0.02
	else:
		wheel_load = 0.0
	_take_off_or_land(delta)
	if _patches != null:
		_wade()

	if driving_enabled:
		_drive(delta)
	else:
		_hold_still()

	vehicle_model.rotate(vehicle_model.global_basis.y.normalized(), angular_speed * delta)
	if colliding:
		var level: Vector3 = vehicle_model.global_basis.y.lerp(normal, 0.25 * wheel_load + 0.02).normalized() if vehicle_model.global_basis.y.dot(normal) > -0.95 else normal
		vehicle_model.global_transform = align_with_y(vehicle_model.global_transform, level)
	elif tumble.length() > 0.001:
		vehicle_model.global_basis = Basis(tumble.normalized(), tumble.length() * delta) * vehicle_model.global_basis.orthonormalized()

	linear_speed = ground_speed / Handling.top_speed
	acceleration = lerpf(acceleration, linear_speed, delta * 3.0)

	vehicle_model.position = sphere.position - Vector3(0, 0.65, 0)
	raycast.position = sphere.position
	_place_tag.position = sphere.position + Vector3(0, 1.9 if _player_label.is_empty() else 2.05, 0)
	if _ring != null:
		_place_ring()

	linear_velocity = (vehicle_model.position - prev_position) / delta
	prev_position = vehicle_model.position

	effect_engine(delta)
	effect_body(delta)
	cow.animate(delta, ground_speed, input.x, clampf(side_slip / 4.0, -1.0, 1.0))
	var drift_intensity := effect_trails()
	if not _arm_performance_profile or Engine.get_physics_frames() % 2 == 0:
		effect_skidmarks(drift_intensity)

func _take_off_or_land(delta: float) -> void:
	_shaken = move_toward(_shaken, 0.0, delta * 1.8)
	var basis: Basis = vehicle_model.global_basis
	if colliding:
		if air_time > 0.12:
			var impact := maxf(0.0, -_last_velocity.dot(normal))
			# A hard landing unsettles the tyres, and landing lopsided throws the nose round.
			_shaken = clampf(impact * 0.07, _shaken, 0.8)
			angular_speed += basis.x.dot(normal) * impact * 0.5
			if vehicle_body != null:
				vehicle_body.position.y -= minf(impact * 0.035, 0.16)
		air_time = 0.0
		return
	if air_time == 0.0 and driving_enabled:
		# The front wheels leave first, so the nose starts to drop; a slide rolls it as well.
		tumble = basis.x * clampf(absf(ground_speed) * 0.07, 0.0, 0.75) - basis.z * clampf(side_slip * 0.2, -1.1, 1.1)
	air_time += delta
	# Leans back towards level, so that a cow seldom lands on its head.
	tumble += basis.y.cross(Vector3.UP) * (1.0 + 5.0 * smoothstep(0.35, 0.9, 1.0 - basis.y.y)) * delta * 5.0
	tumble *= exp(-0.5 * delta)

func _add_spray() -> void:
	_spray = CPUParticles3D.new()
	_spray.emitting = false
	_spray.amount = 36
	_spray.lifetime = 0.55
	_spray.local_coords = false
	_spray.direction = Vector3(0, 1, -0.3)
	_spray.spread = 55.0
	_spray.gravity = Vector3(0, -14, 0)
	_spray.initial_velocity_min = 2.0
	_spray.initial_velocity_max = 5.0
	_spray.scale_amount_min = 0.5
	_spray.scale_amount_max = 1.3
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spray.emission_box_extents = Vector3(0.6, 0.05, 0.8)
	var drop := SphereMesh.new()
	drop.radius = 0.12
	drop.height = 0.24
	drop.radial_segments = 6
	drop.rings = 3
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = paint
	_spray.mesh = drop
	_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vehicle_model.add_child(_spray)
	_splash_sound = impact_sound.duplicate() as AudioStreamPlayer3D
	_splash_sound.stream = preload("res://audio/splash.ogg")
	vehicle_model.add_child(_splash_sound)

## Finds out what the wheels are in, and throws some of it about.
func _wade() -> void:
	var before := wading
	wading = _patches.at(sphere.global_position) if colliding else RoadPatches.NOTHING
	var pace := sphere.linear_velocity.length()
	_spray.emitting = wading != RoadPatches.NOTHING and pace > 2.0
	if wading == RoadPatches.OIL and oil_time <= 0.0 and pace > OIL_PACE and driving_enabled and not _race_finished:
		# It goes round the way it was already turning, or away from the driver's steering.
		_oil_turn = signf(angular_speed) if absf(angular_speed) > 0.3 else (-signf(input.x) if absf(input.x) > 0.1 else 1.0)
		oil_time = OIL_SECONDS
		_oil_pace = pace
		oil_spins += 1
	if wading == RoadPatches.NOTHING or wading == before:
		return
	var muddy := wading != RoadPatches.WATER
	_spray.color = Color(0.03, 0.03, 0.04) if wading == RoadPatches.OIL else Color(0.2, 0.11, 0.05) if muddy else Color(0.82, 0.93, 1.0)
	if pace > 3.0 and not _engine_sound_suppressed:
		_splash_sound.pitch_scale = 0.55 if muddy else 1.0
		_splash_sound.volume_db = remap(clampf(pace, 3.0, 14.0), 3.0, 14.0, -14.0, -4.0)
		_splash_sound.play()

## Two cows meeting off-centre spin each other, on the road or in mid-air.
func _knock(other: Vehicle) -> void:
	var towards := other.sphere.global_position - sphere.global_position
	towards = towards.normalized()
	var closing := _last_velocity - other._last_velocity
	var force := closing.dot(towards)
	if force < 0.8:
		return
	force = minf(force, 9.0)
	_annoy(force, not other._player_label.is_empty())
	other._annoy(force, not _player_label.is_empty())
	struck.emit(force)
	other.struck.emit(force)
	angular_speed = clampf(angular_speed - towards.cross(closing).y * HIT_TWIST, -3.0, 3.0)
	sphere.linear_velocity -= towards * force * HIT_SHOVE
	_shaken = maxf(_shaken, minf(force * 0.08, 0.5))
	if not colliding:
		tumble += Vector3.UP.cross(-towards) * force * 0.15

## Another cow's caravan has swung into this one.
func take_blow(shove: Vector3, twist: float, by: Vehicle) -> void:
	var force := shove.length()
	_annoy(force, not by._player_label.is_empty())
	struck.emit(force)
	sphere.linear_velocity = _last_velocity + shove
	angular_speed = clampf(angular_speed + twist, -4.0, 4.0)
	_shaken = maxf(_shaken, minf(force * 0.1, 0.7))
	if not colliding:
		tumble += Vector3.UP.cross(shove) * 0.15

func _read_controls() -> void:
	if not driving_enabled:
		input = Vector3.ZERO
	elif _finish_coast_distance > 0.0:
		input = Vector3(0, 0, 0.3)
	else:
		var controls := get_control_input()
		input = Vector3(controls.x, 0, controls.y) if oil_time <= 0.0 else Vector3.ZERO

func _hold_still() -> void:
	angular_speed = 0.0
	ground_speed = 0.0
	side_slip = 0.0
	sphere.linear_velocity = Vector3(0, sphere.linear_velocity.y, 0)
	if caravan != null:
		caravan.stop()

func _drive(delta: float) -> void:
	var up: Vector3 = normal if colliding else Vector3.UP
	var forward: Vector3 = vehicle_model.global_basis.z
	forward = (forward - up * forward.dot(up)).normalized()
	var side := up.cross(forward)
	var velocity := sphere.linear_velocity
	ground_speed = velocity.dot(forward)
	side_slip = velocity.dot(side)
	var grip := Handling.grip * weather_grip * wheel_load * (1.0 - _shaken) * (GRASS_GRIP if on_grass else 1.0)
	if wading == RoadPatches.MUD or wading == RoadPatches.WATER:
		grip *= MUD_GRIP if wading == RoadPatches.MUD else WATER_GRIP
	if oil_time > 0.0:
		grip *= OIL_GRIP
	sphere.gravity_scale = Handling.gravity
	_last_velocity = velocity

	if colliding:
		grip = maxf(grip, 0.05)
		var lift := 1.0 - clampf(input.z, 0.0, 1.0)
		var push := _engine_push() * wheel_load
		# The tyres share one amount of grip between driving and cornering.
		push = clampf(push, -grip * 1.2, grip * 1.2)
		var used := clampf(absf(push) / grip, 0.0, 1.0) * POWER_COSTS_GRIP
		# Low gear: enough extra pull to get a cow and its caravan up a ramp from a standstill.
		if input.z > 0.0 and forward.y > 0.05:
			var load_share := 1.0 + (Handling.trailer_weight if caravan != null else 0.0)
			push += input.z * CLIMBING * Handling.gravity * forward.y * load_share
		var sliding := smoothstep(SLIDE_STARTS, SLIDE_FULL, absf(side_slip))
		# A bank leaning into the bend presses the cow on to the road, so the tyres hold better there.
		var leaning := maxf(0.0, -signf(side_slip) * Vector3(up.x, 0, up.z).dot(side))
		var hold := grip * (1.0 + BANK_HOLD * leaning) * sqrt(1.0 - used * used) * lerpf(1.0, Handling.slide_grip, sliding)
		var along := forward
		if push < 0.0 and ground_speed > 0.4:
			# Brakes work against the way the cow travels. Along the nose they would push it out of the bend.
			along = (forward * ground_speed + side * side_slip).normalized()
		velocity -= velocity.normalized() * minf(ENGINE_BRAKING * lift * wheel_load, velocity.length() / delta * 0.5) * delta
		velocity += along * push * delta
		velocity -= forward * ground_speed * (GRASS_DRAG if on_grass else ROLLING_DRAG) * delta
		if wading == RoadPatches.MUD or wading == RoadPatches.WATER:
			velocity -= velocity * (MUD_DRAG if wading == RoadPatches.MUD else WATER_DRAG) * delta
		velocity -= side * clampf(side_slip * TYRE_STIFFNESS, -hold, hold) * delta

		var pace := velocity.length()
		if lift > 0.0 and pace > 0.5 and ground_speed > 0.0:
			# The front wheels bite: they bend the path towards the nose, and keep the speed.
			var bend := velocity.signed_angle_to(forward, up)
			var most := Handling.lift_turn * lift * hold / pace * delta
			velocity = velocity.rotated(up, clampf(bend, -most, most))

		# The nose needs some road speed to swing, and takes a moment to answer.
		var rolling := clampf(absf(ground_speed) / 2.5, 0.0, 1.0) * signf(ground_speed)
		if absf(rolling) < 0.35:
			rolling = 0.35 * input.z if absf(input.z) > 0.05 else CRAWL_STEER # enough to work free of a wall
		if absf(side_slip) > SLIDE_FULL * 0.5 and rolling >= 0.0:
			rolling = 1.0
		# Wheels busy with power let the back end step out, so the nose swings further.
		var step_out := 1.0 + POWER_SWINGS * used * maxf(0.0, input.z)
		var turn := -input.x * Handling.steering * rolling * step_out
		# Off the power the path follows the nose, so without a limit a held key would spin the cow
		# on the spot. It keeps to a circle it can roll round instead.
		var widest := clampf(pace / TIGHTEST_CIRCLE, 1.2, 3.0)
		turn = lerpf(turn, clampf(turn, -widest, widest), lift)
		if ground_speed > 1.0:
			# A heavy cow wants to go nose first: it resists being turned further sideways,
			# and straightens up by itself once the steering is let go.
			var road_speed := Vector2(ground_speed, side_slip).length()
			var slide_angle := atan2(-side_slip, ground_speed)
			if turn * slide_angle > 0.0:
				turn *= 1.0 - smoothstep(SLIDE_ANGLE_EASY, SLIDE_ANGLE_MOST, absf(slide_angle))
			turn -= slide_angle * Handling.stability * smoothstep(1.0, 5.0, road_speed)
		# The further a caravan has swung out, the less the steering can do about it on the power.
		# Lifting off gives the steering back, so that a swing can be caught.
		var bite := Handling.steering_bite * (lerpf(TOWING_BITE, SWUNG_BITE, caravan.fold * (1.0 - lift)) if caravan != null else 1.0)
		angular_speed = lerpf(angular_speed, turn, 1.0 - exp(-bite * wheel_load * (1.0 - _shaken * 0.6) * delta))
	else:
		# Whatever spin it left the ground with carries on, and you can add to it.
		if absf(input.x) > 0.05:
			angular_speed = lerpf(angular_speed, -input.x * Handling.air_turn, 1.0 - exp(-7.0 * delta))
			# The flight bends a little the way the nose is turned, so steering in the air pays off.
			var flat := Vector3(velocity.x, 0, velocity.z)
			var nose := Vector3(forward.x, 0, forward.z).normalized()
			var bend := clampf(flat.signed_angle_to(nose, Vector3.UP), -1.0, 1.0) * AIR_CARVE * delta
			velocity = velocity.rotated(Vector3.UP, bend)
		else:
			angular_speed *= exp(-0.9 * delta)

	if oil_time > 0.0:
		angular_speed = _oil_turn * OIL_SPIN * oil_time / OIL_SECONDS
		oil_time -= delta

	if caravan != null:
		var tug := caravan.pull(velocity, angular_speed, sphere.global_position, forward, up, grip, delta)
		velocity += tug["velocity"]
		angular_speed = clampf(angular_speed + float(tug["twist"]), -9.0, 9.0)
	if oil_time > 0.0:
		# A caravan flung round by the spin must not throw its cow down the road.
		velocity = velocity.limit_length(_oil_pace)
	sphere.linear_velocity = velocity

func _engine_push() -> float:
	if input.z >= 0.0:
		var pace := clampf(ground_speed / Handling.top_speed, 0.0, 1.0)
		return input.z * Handling.power * (1.0 - pace * pace * pace)
	if ground_speed > 0.4:
		return input.z * BRAKING
	return input.z * REVERSE_POWER * clampf(1.0 + ground_speed / REVERSE_SPEED, 0.0, 1.0)

# Override this in player/CPU subclasses to provide steering and throttle.
func get_control_input() -> Vector2:
	return Vector2.ZERO

func effect_body(delta):

	calculated_lean = lerp_angle(calculated_lean, clampf(side_slip * 0.07, -0.3, 0.3), delta * 7)

	# Slightly tilt (and move) body based on acceleration and steering

	if vehicle_body != null:

		vehicle_body.rotation.x = lerp_angle(vehicle_body.rotation.x, -(linear_speed - acceleration) / 2, delta * 10)
		vehicle_body.rotation.z = calculated_lean

		vehicle_body.position = vehicle_body.position.lerp(Vector3(0, 0.2, 0), delta * 5)

# Engine sounds

func effect_engine(delta):
	if _engine_sound_suppressed:
		engine_sound.volume_db = -80.0
		return

	var speed_factor = clamp(abs(linear_speed), 0.0, 1.0)
	var throttle_factor = clamp(abs(input.z), 0.0, 1.0)

	var target_volume = remap(speed_factor + (throttle_factor * 0.5), 0.0, 1.5, -15.0, -5.0)
	engine_sound.volume_db = lerp(engine_sound.volume_db, target_volume, delta * 5.0)

	var target_pitch = remap(speed_factor, 0.0, 1.0, 0.5, 3)
	if throttle_factor > 0.1: target_pitch += 0.2

	engine_sound.pitch_scale = lerp(engine_sound.pitch_scale, target_pitch, delta * 2.0)

func effect_trails() -> float:
	if not raycast.is_colliding():
		# if trail_left != null: trail_left.emitting = false
		# if trail_right != null: trail_right.emitting = false
		screech_sound.volume_db = -80.0
		return 0.0

	var wheelspin := maxf(0.0, input.z) * (1.0 - clampf(ground_speed / 3.0, 0.0, 1.0)) * float(driving_enabled)
	var drift_intensity := maxf(absf(side_slip) / 4.0, wheelspin * 0.6)
	var should_emit := drift_intensity > 0.3

	if trail_left != null: trail_left.emitting = should_emit
	if trail_right != null: trail_right.emitting = should_emit

	var target_volume := -80.0
	if should_emit:
		target_volume = remap(clampf(drift_intensity, 0.2, 1.0), 0.2, 1.0, -6.0, 2.0)

	screech_sound.pitch_scale = lerp(screech_sound.pitch_scale, clamp(abs(linear_speed), 1.0, 3.0), 0.1)
	screech_sound.volume_db = lerp(screech_sound.volume_db, target_volume, 10.0 * get_physics_process_delta_time())
	return drift_intensity

func effect_skidmarks(drift_intensity: float) -> void:
	if not skidmarks_enabled or not driving_enabled or not raycast.is_colliding():
		skidmark_emitter.stop_all()
		return

	var up: Vector3 = vehicle_model.global_basis.y.normalized()
	var right: Vector3 = vehicle_model.global_basis.x.normalized()
	var planar_velocity: Vector3 = sphere.linear_velocity - up * sphere.linear_velocity.dot(up)
	var actual_speed: float = planar_velocity.length()
	var lateral_speed: float = absf(planar_velocity.dot(right))
	var lateral_ratio: float = lateral_speed / maxf(actual_speed, 0.1)
	var moving_fast_enough := absf(linear_speed) >= skidmark_minimum_speed
	var rear_marking := moving_fast_enough and (
		drift_intensity >= rear_skid_threshold or lateral_ratio >= rear_skid_threshold
	)
	var hard_braking := input.z < -0.1 and linear_speed > skidmark_minimum_speed
	var front_marking := rear_marking and (
		hard_braking or lateral_ratio >= severe_lateral_ratio
	)

	_update_wheel_skidmark(0, wheel_fl, front_marking)
	_update_wheel_skidmark(1, wheel_fr, front_marking)
	_update_wheel_skidmark(2, wheel_bl, rear_marking)
	_update_wheel_skidmark(3, wheel_br, rear_marking)

func _update_wheel_skidmark(
	tire_index: int,
	wheel: MeshInstance3D,
	marking: bool
) -> void:
	if not marking or wheel == null:
		skidmark_emitter.stop_tire(tire_index)
		return

	var up: Vector3 = vehicle_model.global_basis.y.normalized()
	var origin: Vector3 = wheel.global_position + up * wheel_ray_start_offset
	var destination: Vector3 = origin - up * wheel_ray_length
	var query := PhysicsRayQueryParameters3D.create(origin, destination, 1)
	query.exclude = [sphere.get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		skidmark_emitter.stop_tire(tire_index)
		return

	skidmark_emitter.add_contact(tire_index, hit.position, hit.normal)

# Align vehicle with normal

func align_with_y(xform, new_y):

	xform.basis.y = new_y
	xform.basis.x = -xform.basis.z.cross(new_y)
	xform.basis = xform.basis.orthonormalized()
	return xform

# Detect collisions and play impact sound

func _on_sphere_body_entered(_body: Node) -> void:
	if _body is VehicleSphere and _body.get_parent() is Vehicle:
		_knock(_body.get_parent())
	elif not _body.has_meta(&"caravan"): # those report their own blows
		# Sideways speed lost at once means a barrier or a bale; a landing only loses falling speed.
		var lost := sphere.linear_velocity - _last_velocity
		var blow := Vector2(lost.x, lost.z).length()
		_annoy(blow, false)
		struck.emit(blow)

	if vehicle_body == null or not driving_enabled or impact_sound.playing:
		return

	var impact_velocity := maxf(linear_velocity.length(), sphere.linear_velocity.length())
	if impact_velocity < 1.0:
		return

	impact_sound.volume_db = clampf(
		remap(impact_velocity, 1.0, 8.0, -10.0, 2.0),
		-10.0,
		2.0
	)
	impact_sound.pitch_scale = remap(clampf(impact_velocity, 1.0, 12.0), 1.0, 12.0, 0.95, 0.65)
	impact_sound.play()
