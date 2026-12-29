class_name TrackBanking
extends RefCounted

## Banks the flat corner tiles: the road climbs towards the outside of the bend and
## levels out again where the tile meets its neighbours. The scenery mesh and the
## collision shape go through the same height function, so what you see is what you ride.

const CORNERS := ["track-corner", "track-sand-corner"]
const STRAIGHT := "track-straight"
const HUMP := "track-straight-hump"
const HUMP_ITEM := 900 # the same in the summer and the snow library
const CROSSING := "track-crossing"
const CROSSING_ITEM := 901
## Bends whose bank carries on into the next bend round the same middle, on one side or both.
const JOINED_ITEMS := 910
const JOINS_LEFT := 1
const JOINS_NEAR := 2
const HUMP_RISE := 0.85
const HUMP_HALF := 3.5
## The timber is low, but an invisible wall carries on straight up from it, so that no cow
## leaves the track however high it bounces.
const WALL := 9.0
const TIMBER := 1.2 # everything in the source shapes above this belongs to the wall
const RISE := 2.0 # in tile units, at the outer kerb
const PIVOT := Vector2(-5.0, 5.0) # centre of the bend within the tile
const INNER := 0.5
const OUTER := 9.6
const PLANE_OFFSET := 0.07
const MAX_EDGE := 1.1

static func bank(library: MeshLibrary) -> void:
	if library.has_meta(&"banked"):
		return
	library.set_meta(&"banked", true)
	for item in library.get_item_list():
		var title := library.get_item_name(item)
		if title == STRAIGHT:
			_add_hump(library, item)
			_add_crossing(library, item)
		if title.begins_with("track") and title not in CORNERS:
			_raise_walls(library, item)
		if title not in CORNERS:
			continue
		if title == CORNERS[0]:
			for joins: int in [1, 2, 3]:
				var joined := JOINED_ITEMS + joins
				library.create_item(joined)
				library.set_item_name(joined, title)
				_bank_item(library, item, joined, height.bind(joins))
		_bank_item(library, item, item, height)

static func _bank_item(library: MeshLibrary, source: int, target: int, shape: Callable) -> void:
	var shapes := library.get_item_shapes(source).duplicate()
	for index in range(0, shapes.size(), 2):
		if shapes[index] is ConcavePolygonShape3D:
			shapes[index] = _bank_shape(shapes[index], shape, true)
	library.set_item_mesh(target, _bank_mesh(library.get_item_mesh(source), shape))
	library.set_item_shapes(target, shapes)

## Four roads meeting on the flat, with nothing to stop one cow running into another.
static func _add_crossing(library: MeshLibrary, straight: int) -> void:
	library.create_item(CROSSING_ITEM)
	library.set_item_name(CROSSING_ITEM, CROSSING)
	var source := library.get_item_mesh(straight)
	# The road colour is one spot of the shared picture: take it from the middle of a straight.
	var arrays := source.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var spots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var nearest := 0
	for index in points.size():
		if absf(points[index].x) + points[index].y * 20.0 < absf(points[nearest].x) + points[nearest].y * 20.0:
			nearest = index
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	tool.set_uv(spots[nearest])
	for corner: Vector2 in [Vector2(-5, -5), Vector2(5, -5), Vector2(5, 5), Vector2(-5, -5), Vector2(5, 5), Vector2(-5, 5)]:
		tool.add_vertex(Vector3(corner.x, points[nearest].y, corner.y))
	tool.set_material(source.surface_get_material(0))
	library.set_item_mesh(CROSSING_ITEM, tool.commit())

static func _walled(point: Vector3) -> Vector3:
	return Vector3(point.x, WALL if point.y > TIMBER else point.y, point.z)

static func _raise_walls(library: MeshLibrary, item: int) -> void:
	var shapes := library.get_item_shapes(item)
	for index in range(0, shapes.size(), 2):
		var source := shapes[index] as ConcavePolygonShape3D
		if source == null:
			continue
		var faces := source.get_faces()
		for point in faces.size():
			faces[point] = _walled(faces[point])
		var walled := ConcavePolygonShape3D.new()
		walled.backface_collision = true
		walled.set_faces(faces)
		shapes[index] = walled
	library.set_item_shapes(item, shapes)

## A straight with a hump across it, to be laid by hand or by the farm dresser.
static func _add_hump(library: MeshLibrary, straight: int) -> void:
	var item := HUMP_ITEM
	library.create_item(item)
	library.set_item_name(item, HUMP)
	library.set_item_mesh(item, _bank_mesh(library.get_item_mesh(straight), hump))
	var shapes := library.get_item_shapes(straight)
	for index in range(0, shapes.size(), 2):
		if shapes[index] is ConcavePolygonShape3D:
			shapes[index] = _bank_shape(shapes[index], hump)
	library.set_item_shapes(item, shapes)

static func hump(_x: float, z: float) -> float:
	return HUMP_RISE * pow(cos(PI * z / (2.0 * HUMP_HALF)), 2.0) if absf(z) < HUMP_HALF else 0.0

static func height(x: float, z: float, joins: int = 0) -> float:
	var arm := Vector2(x, z) - PIVOT
	var angle := rad_to_deg(atan2(-arm.y, arm.x))
	var near := 1.0 if joins & JOINS_NEAR else smoothstep(0.0, 45.0, angle)
	var left := 1.0 if joins & JOINS_LEFT else smoothstep(0.0, 45.0, 90.0 - angle)
	var ends := near * left
	var across := clampf((arm.length() - INNER) / (OUTER - INNER), 0.0, 1.0)
	var rise := RISE * pow(across, 1.5) * ends
	if arm.length() > OUTER:
		rise *= clampf(minf(5.0 - x, z + 5.0) / 0.7, 0.0, 1.0)
	return rise

static func _raise(point: Vector3, shape: Callable) -> Vector3:
	return point + Vector3(0, shape.call(point.x, point.z), 0)

static func _bank_mesh(source: Mesh, shape: Callable = height) -> ArrayMesh:
	var result := ArrayMesh.new()
	for surface in source.get_surface_count():
		var data := MeshDataTool.new()
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.surface_get_arrays(surface))
		data.create_from_surface(plain, 0)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for face in data.get_face_count():
			var corners: Array = []
			for corner in 3:
				var vertex := data.get_face_vertex(face, corner)
				corners.append([data.get_vertex(vertex), data.get_vertex_normal(vertex), data.get_vertex_uv(vertex)])
			for triangle: Array in _split(corners):
				for corner: Array in triangle:
					var point: Vector3 = corner[0]
					var normal: Vector3 = corner[1]
					var slope_x := (float(shape.call(point.x + 0.05, point.z)) - float(shape.call(point.x - 0.05, point.z))) / 0.1
					var slope_z := (float(shape.call(point.x, point.z + 0.05)) - float(shape.call(point.x, point.z - 0.05))) / 0.1
					tool.set_normal(Vector3(normal.x - normal.y * slope_x, normal.y, normal.z - normal.y * slope_z).normalized())
					tool.set_uv(corner[2])
					tool.add_vertex(_raise(point, shape))
		tool.index()
		tool.set_material(source.surface_get_material(surface))
		tool.commit(result)
	return result

static func _bank_shape(source: ConcavePolygonShape3D, shape: Callable, bend := false) -> ConcavePolygonShape3D:
	var faces := source.get_faces()
	var banked := PackedVector3Array()
	for index in range(0, faces.size(), 3):
		for triangle: Array in _split([[faces[index]], [faces[index + 1]], [faces[index + 2]]]):
			for corner: Array in triangle:
				banked.append(_raise(_walled(corner[0]), shape))
	if bend:
		_add_road(banked, shape)
	else:
		_add_straight_road(banked)
	var result := ConcavePolygonShape3D.new()
	result.backface_collision = true
	result.set_faces(banked)
	return result

## The original tiles have walls but no floor: the cars ran on one flat plane under the whole
## track. A bank needs a surface of its own, flush with that plane at both ends.
static func _add_road(faces: PackedVector3Array, shape: Callable) -> void:
	const AROUND := 24
	const ACROSS := 14
	var grid: Array[Vector3] = []
	for turn in AROUND + 1:
		for step in ACROSS + 1:
			var angle := deg_to_rad(90.0 * turn / AROUND)
			var reach := lerpf(INNER * 0.6, OUTER + 0.3, float(step) / ACROSS)
			var x := PIVOT.x + cos(angle) * reach
			var z := PIVOT.y - sin(angle) * reach
			grid.append(Vector3(x, float(shape.call(x, z)) + PLANE_OFFSET, z))
	for turn in AROUND:
		for step in ACROSS:
			var a := grid[turn * (ACROSS + 1) + step]
			var b := grid[turn * (ACROSS + 1) + step + 1]
			var c := grid[(turn + 1) * (ACROSS + 1) + step + 1]
			var d := grid[(turn + 1) * (ACROSS + 1) + step]
			for point: Vector3 in [a, c, b, a, d, c]:
				faces.append(point)

static func _add_straight_road(faces: PackedVector3Array) -> void:
	const STEPS := 28
	for step in STEPS:
		var near := lerpf(-5.0, 5.0, float(step) / STEPS)
		var far := lerpf(-5.0, 5.0, float(step + 1) / STEPS)
		var a := Vector3(-5, hump(0, near) + PLANE_OFFSET, near)
		var b := Vector3(5, a.y, near)
		var c := Vector3(5, hump(0, far) + PLANE_OFFSET, far)
		var d := Vector3(-5, c.y, far)
		for point: Vector3 in [a, b, c, a, c, d]:
			faces.append(point)

## Halves the longest edge until the triangle is small enough to follow the curve.
## Neighbours share edges, so they split them at the same points and stay joined.
static func _split(corners: Array) -> Array:
	var finished: Array = []
	var waiting: Array = [corners]
	while not waiting.is_empty():
		var triangle: Array = waiting.pop_back()
		var longest := 0
		var length := 0.0
		for edge in 3:
			var a: Vector3 = triangle[edge][0]
			var b: Vector3 = triangle[(edge + 1) % 3][0]
			var flat := Vector2(a.x - b.x, a.z - b.z).length()
			if flat > length:
				length = flat
				longest = edge
		if length <= MAX_EDGE:
			finished.append(triangle)
			continue
		var first: Array = triangle[longest]
		var second: Array = triangle[(longest + 1) % 3]
		var third: Array = triangle[(longest + 2) % 3]
		var middle: Array = []
		for part in first.size():
			middle.append((first[part] + second[part]) * 0.5)
		waiting.append([first, middle, third])
		waiting.append([middle, second, third])
	return finished
