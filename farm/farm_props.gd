class_name FarmProps
extends RefCounted

## Farmyard scenery. Every mesh stands on y = 0 and is built once.

const RED := Color(0.72, 0.17, 0.13)
const TRIM := Color(0.96, 0.93, 0.86)
const ROOF := Color(0.36, 0.33, 0.36)
const WOOD := Color(0.5, 0.33, 0.2)
const STRAW := Color(0.92, 0.73, 0.32)
const STEEL := Color(0.75, 0.79, 0.82)

static var _cache: Dictionary = {}

static func _once(key: String, build: Callable) -> ArrayMesh:
	if not _cache.has(key):
		var low := LowPoly.new()
		build.call(low)
		_cache[key] = low.commit()
	return _cache[key]

static func barn() -> ArrayMesh:
	return _once("barn", func(low: LowPoly) -> void:
		var here := Transform3D.IDENTITY
		var wall := [Vector2(-1.7, 0), Vector2(1.7, 0), Vector2(1.7, 1.7), Vector2(1.15, 2.6), Vector2(0, 3.1), Vector2(-1.15, 2.6), Vector2(-1.7, 1.7)]
		low.prism(here, wall, 4.4, RED, RED)
		for side: float in [-1.0, 1.0]:
			for slope: Array in [[Vector2(1.95, 1.55), Vector2(1.2, 2.72)], [Vector2(1.2, 2.72), Vector2(0, 3.26)]]:
				var a: Vector2 = slope[0]
				var b: Vector2 = slope[1]
				var out := Vector2(b.y - a.y, a.x - b.x).normalized() * 0.12
				low.prism(here, [
					Vector2(a.x * side, a.y), Vector2(b.x * side, b.y),
					Vector2((b.x - out.x * 0.2) * side, b.y - 0.14), Vector2((a.x - 0.12) * side, a.y - 0.1),
				], 4.9, ROOF, TRIM)
		for front: float in [-1.0, 1.0]:
			var z := 2.22 * front
			low.box(LowPoly.at(Vector3(0, 0.75, z)), Vector3(1.6, 1.5, 0.06), TRIM)
			low.box(LowPoly.at(Vector3(0, 0.72, z + 0.02 * front)), Vector3(1.4, 1.34, 0.06), RED.darkened(0.15))
			for tilt: float in [-43.0, 43.0]:
				low.box(LowPoly.at(Vector3(0, 0.72, z + 0.05 * front), Vector3(0, 0, tilt)), Vector3(1.86, 0.1, 0.05), TRIM)
			low.box(LowPoly.at(Vector3(0, 2.15, z)), Vector3(0.7, 0.6, 0.06), TRIM)
			low.box(LowPoly.at(Vector3(0, 2.15, z + 0.02 * front)), Vector3(0.52, 0.44, 0.06), Color(0.2, 0.14, 0.12))
	)

static func silo() -> ArrayMesh:
	return _once("silo", func(low: LowPoly) -> void:
		for band in 5:
			low.limb(Vector3(0, band * 0.7, 0), Vector3(0, band * 0.7 + 0.7, 0), 0.8, 0.8, STEEL.darkened(0.08 * (band % 2)), 14)
		low.blob(LowPoly.at(Vector3(0, 3.5, 0)), Vector3(0.84, 0.6, 0.84), RED, 1.0, 14, 8)
	)

static func windmill() -> ArrayMesh:
	return _once("windmill", func(low: LowPoly) -> void:
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				low.limb(Vector3(x * 0.55, 0, z * 0.55), Vector3(x * 0.12, 3.4, z * 0.12), 0.05, 0.04, WOOD, 4)
		for level: float in [0.9, 1.8, 2.6]:
			var reach := lerpf(0.55, 0.12, level / 3.4)
			for side: float in [-1.0, 1.0]:
				low.box(LowPoly.at(Vector3(0, level, side * reach)), Vector3(reach * 2.0, 0.06, 0.05), WOOD)
				low.box(LowPoly.at(Vector3(side * reach, level, 0)), Vector3(0.05, 0.06, reach * 2.0), WOOD)
		for blade in 10:
			var spin := LowPoly.at(Vector3(0, 3.5, 0.3), Vector3(0, 0, blade * 36.0))
			low.box(spin * LowPoly.at(Vector3(0, 0.55, 0), Vector3(0, 28, 0)), Vector3(0.24, 0.85, 0.03), STEEL if blade % 2 == 0 else RED)
		low.blob(LowPoly.at(Vector3(0, 3.5, 0.3)), Vector3(0.14, 0.14, 0.1), ROOF, 1.0, 8, 5)
		low.box(LowPoly.at(Vector3(0, 3.5, -0.5)), Vector3(0.04, 0.45, 0.6), RED)
	)

static func tree() -> ArrayMesh:
	return _once("tree", func(low: LowPoly) -> void:
		low.limb(Vector3.ZERO, Vector3(0, 1.1, 0), 0.2, 0.14, WOOD, 7)
		var leaf := func(p: Vector3) -> Color:
			return Color(0.2, 0.46, 0.17).lerp(Color(0.47, 0.72, 0.26), clampf(p.y * 0.5 + 0.5, 0.0, 1.0))
		low.blob(LowPoly.at(Vector3(0, 1.75, 0)), Vector3(0.95, 0.85, 0.95), leaf, 1.0, 9, 6)
		low.blob(LowPoly.at(Vector3(0.45, 1.45, 0.35)), Vector3(0.6, 0.55, 0.6), leaf, 1.0, 8, 5)
		low.blob(LowPoly.at(Vector3(-0.4, 2.3, -0.1)), Vector3(0.6, 0.55, 0.6), leaf, 1.0, 8, 5)
	)

static func hay_bale() -> ArrayMesh:
	return _once("hay_bale", func(low: LowPoly) -> void:
		low.limb(Vector3(-0.45, 0.5, 0), Vector3(0.45, 0.5, 0), 0.5, 0.5, STRAW, 14)
		for side: float in [-1.0, 1.0]:
			low.limb(Vector3(side * 0.44, 0.5, 0), Vector3(side * 0.47, 0.5, 0), 0.36, 0.36, STRAW.darkened(0.16), 12)
			low.limb(Vector3(side * 0.46, 0.5, 0), Vector3(side * 0.49, 0.5, 0), 0.18, 0.18, STRAW, 10)
	)

static func hay_stack() -> ArrayMesh:
	return _once("hay_stack", func(low: LowPoly) -> void:
		for block: Array in [[-0.52, 0.0, 0], [0.52, 0.0, 1], [0.0, 0.55, 2]]:
			var center := Vector3(block[0], float(block[1]) + 0.27, 0)
			low.box(LowPoly.at(center), Vector3(1.0, 0.52, 0.8), STRAW.darkened(0.07 * int(block[2])))
			for band: float in [-0.25, 0.25]:
				low.box(LowPoly.at(center + Vector3(band, 0, 0)), Vector3(0.05, 0.54, 0.82), Color(0.78, 0.35, 0.2))
	)

static func tractor() -> ArrayMesh:
	return _once("tractor", func(low: LowPoly) -> void:
		var paint := Color(0.13, 0.5, 0.22)
		var rubber := Color(0.14, 0.14, 0.15)
		low.box(LowPoly.at(Vector3(0, 0.75, 0.45)), Vector3(0.62, 0.55, 1.2), paint)
		low.box(LowPoly.at(Vector3(0, 0.75, -0.45)), Vector3(0.8, 0.4, 0.8), paint.darkened(0.15))
		low.box(LowPoly.at(Vector3(0, 1.7, -0.4)), Vector3(0.95, 0.08, 1.0), paint)
		for x: float in [-0.4, 0.4]:
			for z: float in [-0.8, 0.0]:
				low.box(LowPoly.at(Vector3(x, 1.3, z)), Vector3(0.06, 0.8, 0.06), rubber)
			low.limb(Vector3(x * 1.1, 0.6, -0.5), Vector3(x * 1.9, 0.6, -0.5), 0.6, 0.6, rubber, 14)
			low.limb(Vector3(x * 1.88, 0.6, -0.5), Vector3(x * 1.95, 0.6, -0.5), 0.32, 0.32, Color(0.95, 0.8, 0.15), 12)
			low.limb(Vector3(x * 0.9, 0.35, 0.8), Vector3(x * 1.5, 0.35, 0.8), 0.35, 0.35, rubber, 12)
			low.limb(Vector3(x * 1.48, 0.35, 0.8), Vector3(x * 1.55, 0.35, 0.8), 0.18, 0.18, Color(0.95, 0.8, 0.15), 10)
		low.limb(Vector3(0.16, 1.0, 0.7), Vector3(0.16, 1.55, 0.7), 0.05, 0.05, rubber, 6)
	)

static func pond() -> ArrayMesh:
	return _once("pond", func(low: LowPoly) -> void:
		low.blob(LowPoly.at(Vector3.ZERO), Vector3(2.3, 0.07, 1.7), Color(0.66, 0.56, 0.36), 1.0, 16, 4)
		low.blob(LowPoly.at(Vector3(0, 0.02, 0)), Vector3(2.0, 0.07, 1.42), Color(0.3, 0.63, 0.82), 1.0, 16, 4)
	)

static func crops() -> ArrayMesh:
	return _once("crops", func(low: LowPoly) -> void:
		low.box(LowPoly.at(Vector3(0, 0.02, 0)), Vector3(5.0, 0.05, 4.4), Color(0.47, 0.32, 0.19))
		for row in 6:
			low.blob(
				LowPoly.at(Vector3(-2.05 + row * 0.82, 0.1, 0)), Vector3(0.24, 0.32, 2.05),
				Color(0.88, 0.76, 0.28) if row % 2 == 0 else Color(0.8, 0.66, 0.22), 0.6, 6, 8
			)
	)

static func fence() -> ArrayMesh:
	return _once("fence", func(low: LowPoly) -> void:
		for x: float in [-1.0, 0.0, 1.0]:
			low.box(LowPoly.at(Vector3(x, 0.32, 0)), Vector3(0.1, 0.64, 0.1), WOOD)
		for y: float in [0.25, 0.48]:
			low.box(LowPoly.at(Vector3(0, y, 0)), Vector3(2.1, 0.08, 0.05), WOOD.lightened(0.18))
	)

static func crossing_sign() -> ArrayMesh:
	return _once("crossing_sign", func(low: LowPoly) -> void:
		var white := Color(0.97, 0.96, 0.92)
		var red := Color(0.82, 0.13, 0.1)
		low.limb(Vector3.ZERO, Vector3(0, 2.0, 0), 0.08, 0.08, white, 6)
		for tilt: float in [-35.0, 35.0]:
			var board := LowPoly.at(Vector3(0, 2.0, 0.1), Vector3(0, 0, tilt))
			low.box(board, Vector3(1.9, 0.3, 0.06), white)
			for end: float in [-0.75, 0.75]:
				low.box(board * LowPoly.at(Vector3(end, 0, 0.01)), Vector3(0.4, 0.31, 0.07), red)
	)

static func tuft() -> ArrayMesh:
	return _once("tuft", func(low: LowPoly) -> void:
		for blade in 5:
			var lean := Vector3(cos(blade * TAU / 5.0), 0, sin(blade * TAU / 5.0))
			low.limb(lean * 0.05, lean * 0.18 + Vector3(0, 0.3, 0), 0.05, 0.006, Color(0.3, 0.58, 0.2).lightened(0.06 * (blade % 3)), 3)
	)

static func flowers() -> ArrayMesh:
	return _once("flowers", func(low: LowPoly) -> void:
		for index in 5:
			var spot := Vector3(cos(index * 2.4), 0, sin(index * 2.4)) * 0.13 * sqrt(index + 1.0)
			low.limb(spot, spot + Vector3(0, 0.16, 0), 0.015, 0.012, Color(0.3, 0.55, 0.2), 3)
			var petal := Color.WHITE if index % 2 == 0 else Color(1.0, 0.82, 0.2)
			low.blob(LowPoly.at(spot + Vector3(0, 0.18, 0)), Vector3(0.085, 0.035, 0.085), petal, 1.0, 6, 4)
	)

static func grazing_cow(breed_id: String) -> ArrayMesh:
	var key := "cow_" + breed_id
	if not _cache.has(key):
		var cow := CowModel.create(CowBreeds.get_breed(breed_id), Color(0, 0, 0, 0), false)
		cow.graze()
		_cache[key] = cow.bake()
		cow.free()
	return _cache[key]
