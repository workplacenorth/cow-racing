class_name CowModel
extends Node3D

## A low-poly cow, built from its breed's colours, standing on a four-wheeled cart like the
## ones in Super Skidmarks. Faces +Z, with its wheels on y = 0. The mesh parts keep the names
## that the car's had, so the rest of the race code finds them in the same way.

const BODY_REST_HEIGHT := 0.2
const DECK_HEIGHT := 0.3
const HIP_HEIGHT := 0.58
const WHEEL_RADIUS := 0.21
const WHEELS := {
	"wheel-front-left": Vector3(0.42, WHEEL_RADIUS, 0.56),
	"wheel-front-right": Vector3(-0.42, WHEEL_RADIUS, 0.56),
	"wheel-back-left": Vector3(0.44, WHEEL_RADIUS, -0.58),
	"wheel-back-right": Vector3(-0.44, WHEEL_RADIUS, -0.58),
}
const LEGS := [Vector2(0.2, 0.42), Vector2(-0.2, 0.42), Vector2(0.2, -0.46), Vector2(-0.2, -0.46)]
const SKIN := Color(0.95, 0.68, 0.66)
const HOOF := Color(0.16, 0.13, 0.12)
const HORN := Color(0.93, 0.87, 0.72)

var _wheels: Array[MeshInstance3D] = []
var _legs: Array[Transform3D] = []
var _leg_mesh: ArrayMesh
var _body: MeshInstance3D
var _head: MeshInstance3D
var _tail: MeshInstance3D
var _idle: float = randf() * 10.0

static func create(breed: Dictionary, blanket: Color, on_wheels: bool = true) -> CowModel:
	var cow := CowModel.new()
	cow._build(breed, blanket, on_wheels)
	return cow

func _build(breed: Dictionary, blanket: Color, on_wheels: bool) -> void:
	var lift := DECK_HEIGHT if on_wheels else 0.0
	_body = _part("body", _build_torso(breed, blanket), self, Vector3(0, BODY_REST_HEIGHT, 0))
	_leg_mesh = _build_leg(breed)
	for spot: Vector2 in LEGS:
		_legs.append(Transform3D(Basis.IDENTITY, Vector3(spot.x, HIP_HEIGHT - BODY_REST_HEIGHT, spot.y)))
	if on_wheels:
		_body.mesh = _standing_on_cart(_body.mesh, blanket)
		for wheel_name: String in WHEELS:
			_wheels.append(_part(wheel_name, _build_wheel(blanket), self, WHEELS[wheel_name]))
	_head = _part("head", _build_head(breed, blanket, on_wheels), _body, Vector3(0, 0.78 + lift, 0.62))
	_tail = _part("tail", _build_tail(breed), _body, Vector3(0, 0.8 + lift, -0.76))

func _standing_on_cart(torso: Mesh, color: Color) -> ArrayMesh:
	var raised := Transform3D(Basis.IDENTITY, Vector3(0, DECK_HEIGHT, 0))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.append_from(torso, 0, raised)
	for leg in _legs:
		surface.append_from(_leg_mesh, 0, raised * leg)
	var low := LowPoly.new()
	var frame := Color(0.15, 0.14, 0.16)
	var deck := DECK_HEIGHT - BODY_REST_HEIGHT - 0.05
	low.box(LowPoly.at(Vector3(0, deck, 0)), Vector3(0.62, 0.1, 1.5), frame)
	low.box(LowPoly.at(Vector3(0, deck, 0.78)), Vector3(0.74, 0.12, 0.1), color)
	low.box(LowPoly.at(Vector3(0, deck, -0.78)), Vector3(0.74, 0.12, 0.1), color)
	surface.append_from(low.commit(), 0, Transform3D.IDENTITY)
	surface.set_material(LowPoly.material())
	return surface.commit()

static func _build_wheel(color: Color) -> ArrayMesh:
	var low := LowPoly.new()
	low.limb(Vector3(-0.09, 0, 0), Vector3(0.09, 0, 0), WHEEL_RADIUS, WHEEL_RADIUS, Color(0.13, 0.12, 0.13), 12)
	for side: float in [-1.0, 1.0]:
		low.limb(Vector3(side * 0.08, 0, 0), Vector3(side * 0.11, 0, 0), 0.11, 0.09, Color(0.85, 0.85, 0.85), 6)
		low.box(LowPoly.at(Vector3(side * 0.11, 0, 0)), Vector3(0.02, 0.2, 0.05), color)
	return low.commit()

func _part(part_name: String, mesh: Mesh, parent: Node3D, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.position = at
	parent.add_child(part)
	return part

static func _coat(breed: Dictionary, seed_offset: float = 0.0) -> Callable:
	var base: Color = breed["coat"]
	var mark: Color = breed["markings"]
	match str(breed["pattern"]):
		"patches":
			var noise := FastNoiseLite.new()
			noise.seed = int(breed.get("seed", 1))
			noise.frequency = 0.85
			return func(p: Vector3) -> Color:
				return mark if noise.get_noise_3d(p.x + seed_offset, p.y, p.z * 1.5) > 0.04 else base
		"belt":
			return func(p: Vector3) -> Color: return mark if absf(p.z + 0.05) < 0.34 else base
		"underside":
			return func(p: Vector3) -> Color: return mark if p.y < -0.45 or p.z > 0.93 else base
	return func(_p: Vector3) -> Color: return base

static func _build_torso(breed: Dictionary, blanket: Color) -> ArrayMesh:
	var low := LowPoly.new()
	var coat := _coat(breed)
	var shaggy: bool = breed.get("shaggy", false)
	var center := LowPoly.at(Vector3(0, 0.58, -0.05))
	var radii := Vector3(0.37, 0.34, 0.74)
	low.blob(center, radii, coat, 0.72, 16, 12)
	low.limb(Vector3(0, 0.62, 0.45), Vector3(0, 0.82, 0.74), 0.27, 0.19, breed["coat"], 9)
	low.blob(LowPoly.at(Vector3(0, 0.26, -0.42)), Vector3(0.17, 0.12, 0.17), SKIN, 0.9, 8, 5)
	if blanket.a > 0.0:
		# A racing blanket: the top of a slightly larger torso, with a pale hem.
		var hem := blanket.lerp(Color.WHITE, 0.75)
		low.blob(center, radii * Vector3(1.09, 1.1, 1.02), func(p: Vector3) -> Color:
			if p.y < -0.1 or absf(p.z + 0.02) > 0.62:
				return Color(0, 0, 0, 0)
			return hem if p.y < 0.2 else blanket
		, 0.72, 16, 12)
	if shaggy:
		for index in 22:
			var side := -1.0 if index % 2 == 0 else 1.0
			var z := -0.7 + 1.3 * float(index) / 22.0
			low.limb(
				Vector3(side * 0.33, 0.5, z), Vector3(side * 0.37, 0.14, z - 0.05), 0.08, 0.015,
				(breed["coat"] as Color).darkened(0.12 * (index % 3)), 4
			)
	return low.commit()

static func _build_head(breed: Dictionary, blanket: Color, with_goggles: bool) -> ArrayMesh:
	var low := LowPoly.new()
	var face: Color = breed["face"]
	var skull := LowPoly.at(Vector3(0, 0.1, 0.2), Vector3(22, 0, 0))
	low.blob(skull, Vector3(0.2, 0.2, 0.27), face, 0.75, 12, 8)
	if breed.has("blaze"):
		low.blob(skull, Vector3(0.205, 0.206, 0.276), func(p: Vector3) -> Color:
			return breed["blaze"] if absf(p.x) < 0.3 and p.y > 0.0 else Color(0, 0, 0, 0)
		, 0.75, 12, 8)
	var muzzle := Vector3(0, -0.03, 0.45)
	low.blob(LowPoly.at(muzzle, Vector3(12, 0, 0)), Vector3(0.17, 0.125, 0.13), breed["muzzle"], 0.75, 10, 7)
	for side: float in [-1.0, 1.0]:
		low.blob(
			LowPoly.at(muzzle + Vector3(side * 0.075, 0.03, 0.118)),
			Vector3(0.03, 0.026, 0.02), Color(0.2, 0.1, 0.12), 1.0, 6, 4
		)
		low.blob(
			LowPoly.at(Vector3(side * 0.29, 0.17, 0.08), Vector3(0, 0, side * -18)),
			Vector3(0.14, 0.065, 0.05), breed["ears"], 0.9, 8, 5
		)
		var horn: float = breed.get("horns", 0.12)
		if horn > 0.0:
			var root := Vector3(side * 0.12, 0.26, 0.08)
			var bend := root + Vector3(side * horn, horn * 0.35, 0.02)
			low.limb(root, bend, 0.045, 0.034, HORN, 6)
			low.limb(bend, bend + Vector3(side * horn * 0.25, horn * 0.75, 0.03), 0.034, 0.008, HORN, 6)
		if with_goggles:
			var lens := LowPoly.at(Vector3(side * 0.1, 0.19, 0.375), Vector3(-12, side * 24, 0))
			low.blob(lens, Vector3(0.095, 0.08, 0.055), blanket.darkened(0.15), 0.7, 10, 6)
			low.blob(lens.translated_local(Vector3(0, 0, 0.03)), Vector3(0.07, 0.056, 0.045), Color(0.75, 0.93, 1.0), 0.8, 10, 6)
			low.blob(lens.translated_local(Vector3(-side * 0.012, -0.004, 0.066)), Vector3(0.028, 0.032, 0.016), Color(0.06, 0.05, 0.07), 1.0, 8, 5)
		else:
			low.blob(LowPoly.at(Vector3(side * 0.15, 0.17, 0.34)), Vector3(0.03, 0.035, 0.03), Color(0.06, 0.05, 0.07), 1.0, 6, 4)
	if with_goggles:
		low.blob(skull, Vector3(0.212, 0.214, 0.283), func(p: Vector3) -> Color:
			return blanket if absf(p.z - 0.12) < 0.13 else Color(0, 0, 0, 0)
		, 0.75, 14, 12)
	if breed.get("shaggy", false):
		for index in 7:
			var x := -0.15 + 0.05 * index
			low.limb(
				Vector3(x * 0.8, 0.31, 0.2), Vector3(x * 1.15, 0.2 + 0.02 * (index % 2), 0.46), 0.05, 0.016,
				(breed["coat"] as Color).lightened(0.07 * (index % 3)), 4
			)
	return low.commit()

static func _build_leg(breed: Dictionary) -> ArrayMesh:
	var low := LowPoly.new()
	var leg: Color = breed["legs"]
	low.limb(Vector3(0, 0.05, 0), Vector3(0, -0.26, 0), 0.125, 0.08, breed["coat"], 7)
	low.limb(Vector3(0, -0.24, 0), Vector3(0, -0.48, 0), 0.08, 0.07, leg, 7)
	low.limb(Vector3(0, -0.47, 0.0), Vector3(0, -HIP_HEIGHT, 0.02), 0.08, 0.1, HOOF, 7)
	return low.commit()

static func _build_tail(breed: Dictionary) -> ArrayMesh:
	var low := LowPoly.new()
	low.limb(Vector3.ZERO, Vector3(0, -0.3, -0.12), 0.04, 0.025, breed["coat"], 5)
	low.blob(LowPoly.at(Vector3(0, -0.38, -0.14)), Vector3(0.05, 0.11, 0.05), breed["tail"], 1.0, 6, 5)
	return low.commit()

## `speed` is along the ground, `lean` runs from -1 to 1 and tips the cow out of the bend.
func animate(delta: float, speed: float, steering: float, lean: float) -> void:
	_idle += delta
	var turn := 1.0 - exp(-delta * 14.0)
	for index in _wheels.size():
		var wheel := _wheels[index]
		wheel.rotation.x = wrapf(wheel.rotation.x + speed * delta / WHEEL_RADIUS, -PI, PI)
		if index < 2:
			wheel.rotation.y = lerp_angle(wheel.rotation.y, -steering * 0.55, turn)
	var pace := clampf(absf(speed) / 9.0, 0.0, 1.0)
	# The head looks into the bend while the weight goes the other way.
	_head.rotation.y = lerpf(_head.rotation.y, -steering * 0.5 + sin(_idle * 0.7) * 0.25 * (1.0 - pace), turn)
	_head.rotation.z = lerpf(_head.rotation.z, lean * 0.4, turn)
	_head.rotation.x = sin(_idle * 9.0) * 0.05 * pace + sin(_idle * 1.3) * 0.07 * (1.0 - pace)
	_tail.rotation.x = lerpf(_tail.rotation.x, 1.2 * pace, turn)
	_tail.rotation.z = sin(_idle * 3.1) * 0.35 + lean * 0.8

func graze() -> void:
	_head.position = Vector3(0, 0.38, 0.78)
	_head.rotation.x = 0.75

func turn_head(yaw: float) -> void:
	_head.rotation.y = yaw

## Flattens the cow into one mesh, for the scenery herds.
func bake() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.append_from(_body.mesh, 0, _body.transform)
	surface.append_from(_head.mesh, 0, _body.transform * _head.transform)
	surface.append_from(_tail.mesh, 0, _body.transform * _tail.transform)
	for leg in _legs:
		surface.append_from(_leg_mesh, 0, _body.transform * leg)
	surface.set_material(LowPoly.material())
	return surface.commit()
