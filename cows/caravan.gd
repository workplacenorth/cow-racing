class_name Caravan
extends Node3D

## A caravan on a tow bar. It has its own weight and grip, and pulls on the hitch. When it swings
## wide the tow bar comes up against the cow, and its weight drags the cow's back end round with it.

const RADIUS := 0.5
const SIZE := 1.2
## The front and the back of the caravan are as solid as its middle.
const ENDS := 0.45
const HITCH := 0.95 # behind the middle of the cow
const BAR := 1.6 # hitch to axle
const GRIP_SHARE := 0.6
const COW_TURNING_INERTIA := 0.55
## Hitting another cow: the speed it gives them for each metre a second of the blow, the most that
## can be, how much it spins them, and the least time between two blows from one caravan.
const BLOW_SHOVE := 1.15
const BLOW_MOST := 9.0
const BLOW_TWIST := 0.35
const BLOW_PAUSE := 0.35
## The hardest a caravan can turn a cow, in radians a second gained each second.
const TWIST_MOST := 16.0
## When the cow slows, the caravan shoves it from behind. Only this share of that twists the cow,
## or lifting off would fold the two up every time.
const SHOVE_TWIST := 0.3
## How far the tow bar can fold against the cow, in radians, and where it starts to bind.
const FOLD_MOST := 1.15
const FOLD_BINDS := 0.35
## How fast a swinging caravan takes the cow round with it, per second, with the bar loose and binding.
const DRAG_LOOSE := 2.0
const DRAG_BINDING := 14.0

var body: RigidBody3D
var _model: Node3D
var _towed_by: Vehicle
var _ends: Array[CollisionShape3D] = []
## Its speed before the physics step, since the bump has already changed it when a hit is reported.
var _last_velocity := Vector3.ZERO
var _pause := 0.0
var hits := 0
var _up := Vector3.UP
## 0 with the caravan straight behind, 1 with the tow bar folded as far as it goes.
var fold := 0.0

static func attach(vehicle: Vehicle, sphere: RigidBody3D, heading: Vector3, color: Color) -> Caravan:
	var caravan := Caravan.new()
	caravan.name = "Caravan"
	caravan._towed_by = vehicle
	vehicle.add_child(caravan)
	caravan.top_level = true
	caravan.global_transform = Transform3D.IDENTITY
	caravan._setup(sphere, heading, color)
	return caravan

func _setup(sphere: RigidBody3D, heading: Vector3, color: Color) -> void:
	body = RigidBody3D.new()
	body.collision_layer = sphere.collision_layer
	body.collision_mask = sphere.collision_mask
	body.gravity_scale = sphere.gravity_scale
	body.mass = sphere.mass * 0.5
	body.lock_rotation = true
	body.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	body.linear_damp = 0.0
	body.continuous_cd = true
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0.0
	body.physics_material_override.bounce = 0.2
	var ball := SphereShape3D.new()
	ball.radius = RADIUS
	for part in 3:
		var shape := CollisionShape3D.new()
		shape.shape = ball
		body.add_child(shape)
		if part > 0:
			_ends.append(shape)
	body.contact_monitor = true
	body.max_contacts_reported = 6
	body.set_meta(&"caravan", self)
	body.body_entered.connect(_on_hit)
	add_child(body)
	body.global_position = sphere.global_position - heading * (HITCH + BAR)
	body.add_collision_exception_with(sphere)

	_model = Node3D.new()
	add_child(_model)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _build(color)
	mesh.scale = Vector3.ONE * SIZE
	_model.add_child(mesh)
	_place(heading)

static func _build(color: Color) -> ArrayMesh:
	var low := LowPoly.new()
	var cream := Color(0.96, 0.93, 0.84)
	var glass := Color(0.35, 0.6, 0.75)
	var black := Color(0.13, 0.12, 0.13)
	var shell := [
		Vector2(-0.68, 0.28), Vector2(0.62, 0.28), Vector2(0.74, 0.55), Vector2(0.6, 1.12),
		Vector2(0.42, 1.24), Vector2(-0.5, 1.24), Vector2(-0.7, 1.1), Vector2(-0.76, 0.6),
	]
	var turned := LowPoly.at(Vector3.ZERO, Vector3(0, -90, 0))
	low.prism(turned, shell, 0.86, cream, cream)
	low.box(LowPoly.at(Vector3(0, 0.52, -0.01)), Vector3(0.9, 0.14, 1.48), color)
	low.box(LowPoly.at(Vector3(0, 1.26, -0.05)), Vector3(0.34, 0.06, 0.4), color)
	for side: float in [-1.0, 1.0]:
		low.box(LowPoly.at(Vector3(side * 0.43, 0.86, -0.32)), Vector3(0.03, 0.28, 0.42), glass)
		low.box(LowPoly.at(Vector3(side * 0.43, 0.86, 0.28)), Vector3(0.03, 0.28, 0.3), glass)
		low.limb(Vector3(side * 0.4, 0.22, 0), Vector3(side * 0.54, 0.22, 0), 0.22, 0.22, black, 12)
		low.limb(Vector3(side * 0.53, 0.22, 0), Vector3(side * 0.56, 0.22, 0), 0.1, 0.1, cream, 8)
	low.box(LowPoly.at(Vector3(0, 0.3, 1.0)), Vector3(0.07, 0.07, 0.75), black)
	return low.commit()

## Called by the cow each physics step. Returns the push the cow feels, and its twist.
func pull(cow_velocity: Vector3, twist: float, sphere: Vector3, heading: Vector3, up: Vector3, grip: float, delta: float) -> Dictionary:
	var arm := -heading * HITCH
	body.gravity_scale = Handling.gravity
	body.mass = _towed_by.sphere.mass * Handling.trailer_weight
	var hitch := sphere + arm
	var bar := hitch - body.global_position
	var reach := bar.length()
	if reach < 0.05 or reach > 6.0:
		# Something odd happened, such as a fall off a bridge: put it back behind the cow.
		follow(sphere, heading)
		body.linear_velocity = cow_velocity
		return {"velocity": Vector3.ZERO, "twist": 0.0}
	bar /= reach

	var weight := Handling.trailer_weight
	var velocity := body.linear_velocity
	var side := up.cross(bar).normalized()
	if _find_ground():
		var slip := velocity.dot(side)
		velocity -= side * clampf(slip * 12.0, -grip * GRIP_SHARE, grip * GRIP_SHARE) * delta
		velocity -= bar * velocity.dot(bar) * 0.15 * delta

	var hitch_velocity := cow_velocity + up.cross(arm) * twist
	var lever := arm.cross(-bar).dot(up)
	var closing := (hitch_velocity - velocity).dot(bar) + (reach - BAR) * 0.2 / delta
	var tug := closing / (1.0 + 1.0 / weight + lever * lever / COW_TURNING_INERTIA)
	velocity += bar * tug / weight
	var push := -bar * tug
	var turning := lever * tug / COW_TURNING_INERTIA
	if tug < 0.0:
		turning *= SHOVE_TWIST

	# The swing itself: the bar turns against the cow, and whichever has more swing takes the other along.
	var angle := heading.signed_angle_to(bar, up)
	fold = clampf(absf(angle) / FOLD_MOST, 0.0, 1.0)
	hitch_velocity = cow_velocity + push + up.cross(arm) * (twist + turning)
	var gap := (hitch_velocity - velocity).dot(side) / BAR - (twist + turning)
	var opening := gap * angle > 0.0
	var share := 1.0 - exp(-lerpf(DRAG_LOOSE, DRAG_BINDING, smoothstep(FOLD_BINDS, FOLD_MOST, absf(angle)) * float(opening)) * delta)
	if absf(angle) > FOLD_MOST:
		gap += (absf(angle) - FOLD_MOST) * signf(angle) * 8.0
		share = 1.0 if gap * angle > 0.0 else 0.0
	var swing := weight * BAR * BAR
	var turn := gap * share / (1.0 / swing + 1.0 / COW_TURNING_INERTIA)
	velocity += side * turn / swing * BAR
	push -= side * turn / swing * BAR * weight
	body.linear_velocity = velocity
	_last_velocity = velocity
	_pause -= delta
	_place(bar)
	return {"velocity": push, "twist": clampf(turning + turn / COW_TURNING_INERTIA, -TWIST_MOST * delta, TWIST_MOST * delta)}

func follow(sphere: Vector3, heading: Vector3) -> void:
	body.global_position = sphere - heading * (HITCH + BAR)
	body.linear_velocity = Vector3.ZERO
	fold = 0.0
	_place(heading)

func stop() -> void:
	body.linear_velocity = Vector3(0, body.linear_velocity.y, 0)

func _find_ground() -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		body.global_position, body.global_position + Vector3.DOWN * (RADIUS + 0.15), 1
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	_up = _up.lerp(hit.normal, 0.25).normalized()
	return true

func _place(heading: Vector3) -> void:
	var side := _up.cross(heading).normalized()
	for end in _ends.size():
		# A little higher than the middle, so that they clear the top of a hump.
		_ends[end].position = heading * (ENDS if end == 0 else -ENDS) + _up * 0.12
	_model.global_transform = Transform3D(
		Basis(side, _up, side.cross(_up)), body.global_position - Vector3(0, RADIUS, 0)
	)

## A swinging caravan is a weapon: it knocks another cow off its line, and turns it.
func _on_hit(other: Node) -> void:
	if not other is VehicleSphere or not other.get_parent() is Vehicle or _pause > 0.0:
		return
	var victim := other.get_parent() as Vehicle
	if victim == _towed_by or not _towed_by.driving_enabled:
		return
	var towards := victim.sphere.global_position - body.global_position
	towards.y = 0.0
	towards = towards.normalized()
	var closing := _last_velocity - victim._last_velocity
	var force := closing.dot(towards)
	if force < 0.8:
		return
	_pause = BLOW_PAUSE
	# A heavier caravan hits harder.
	var heft := clampf(Handling.trailer_weight / Handling.SETTINGS["trailer_weight"][0], 0.5, 1.5)
	hits += 1
	victim.take_blow(towards * minf(force * BLOW_SHOVE * heft, BLOW_MOST), -towards.cross(closing).y * BLOW_TWIST, _towed_by)
