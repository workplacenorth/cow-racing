class_name FarmDresser
extends RefCounted

## Turns a city circuit into a farm: clears the buildings and parked cars, then lays out
## scenery that never sits on the track or hides it from the track's fixed camera.

const TRACK_CLEARANCE := 5.0
const REACH := 46.0
const GRASS_SHADER: Shader = preload("res://shaders/meadow.gdshader")

var _track: Node3D
var _size := 1.0
var _farm: Node3D
var _random := RandomNumberGenerator.new()
var _path: PackedVector3Array = []
var _camera_position := Vector3.ZERO
var _camera_frustum: Array[Plane] = []
var _ground_y: float = -0.6
var _taken: Array[Vector3] = [] # x, z, radius
var _grid: GridMap
var _ground := Rect2() # where scenery may stand
var _more := 1.0 # how much more of it than on a small track

static func dress(track: Node3D) -> void:
	FarmDresser.new()._dress(track)

func _dress(track: Node3D) -> void:
	_track = track
	_size = EasyTrack.size_of(track)
	_random.seed = hash(track.scene_file_path)
	_grid = track.get_node("GridMap") as GridMap
	_read_layout()
	_bank_corners()
	_clear_city()
	_paint_ground()
	_close_ground()
	_lay_finish_line()
	_plank_supports()

	_farm = Node3D.new()
	_farm.name = "FARM"
	var city := track.get_node("CITY") as Node3D
	city.add_child(_farm)
	_farm.global_transform = Transform3D.IDENTITY # the city may be enlarged, the farm is not

	_sign_crossings()
	RoadPatches.lay(track, EasyTrack.layout_of(track), _road_y(), _ground_y, _taken)
	_scatter([FarmProps.barn()], 5, 3.1, 3.3, [1.0, 1.25])
	_scatter([FarmProps.silo()], 4, 1.1, 4.2, [0.9, 1.15])
	_scatter([FarmProps.windmill()], 2, 1.2, 4.4, [1.0, 1.2])
	_scatter([FarmProps.pond()], 3, 2.6, 0.2, [0.8, 1.2])
	_scatter([FarmProps.crops()], 7, 3.4, 0.5, [0.9, 1.2])
	_scatter([FarmProps.tractor()], 3, 1.3, 1.8, [0.9, 1.0])
	_scatter([FarmProps.tree()], 90, 1.2, 2.9, [0.8, 1.35])
	_scatter([FarmProps.hay_bale(), FarmProps.hay_stack()], 26, 0.8, 1.1, [0.9, 1.2])
	_scatter([
		FarmProps.grazing_cow("daisy"), FarmProps.grazing_cow("bessie"),
		FarmProps.grazing_cow("clementine"), FarmProps.grazing_cow("luna"),
	], 36, 1.0, 1.2, [0.8, 1.0])
	_scatter([FarmProps.fence()], 26, 1.1, 0.7, [1.0, 1.0])
	_scatter([FarmProps.tuft()], 480, 0.0, 0.0, [0.8, 1.6])
	_scatter([FarmProps.flowers()], 280, 0.0, 0.0, [0.9, 1.6])

func _bank_corners() -> void:
	TrackBanking.bank(preload("res://models/Library/mesh-library-snow.tres"))
	var library := _grid.mesh_library
	TrackBanking.bank(library)
	if EasyTrack.layout_of(_track).is_empty():
		_lay_humps()
	else:
		for cell: Vector2i in EasyTrack.layout_of(_track)["humps"]:
			_mark_crest(Vector3i(cell.x, 0, cell.y))
	_grid.mesh_library = null
	_grid.mesh_library = library

## Every second straight gets a hump to fly off, away from the start and the ramps.
func _lay_humps() -> void:
	var seen: Array[Vector3i] = []
	var skip := false
	var start := (_track.get_node("START_GRID") as Node3D).global_position
	for point in _path:
		var cell := _grid.local_to_map(_grid.to_local(point))
		for level: int in [0, -1, 1]:
			cell.y = level
			var item := _grid.get_cell_item(cell)
			if item == GridMap.INVALID_CELL_ITEM or cell in seen:
				continue
			seen.append(cell)
			var middle := _grid.to_global(_grid.map_to_local(cell))
			if _grid.mesh_library.get_item_name(item) != TrackBanking.STRAIGHT or absf(point.y) > 0.3:
				continue
			if Vector2(middle.x - start.x, middle.z - start.z).length() < 10.0:
				continue
			if not skip:
				_grid.set_cell_item(cell, TrackBanking.HUMP_ITEM, _grid.get_cell_item_orientation(cell))
				_mark_crest(cell)
			skip = not skip

## Crossed boards on the grass at every free corner of a level crossing.
func _sign_crossings() -> void:
	for cell in _grid.get_used_cells_by_item(TrackBanking.CROSSING_ITEM):
		for corner: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
			if _grid.get_cell_item(cell + Vector3i(corner.x, 0, corner.y)) != GridMap.INVALID_CELL_ITEM:
				continue
			var spot := _grid.to_global(_grid.map_to_local(cell) + Vector3(corner.x, 0, corner.y) * 6.4)
			spot.y = _ground_y
			var board := MeshInstance3D.new()
			board.mesh = FarmProps.crossing_sign()
			_farm.add_child(board)
			board.global_position = spot
			var towards := Vector2(_camera_position.x - spot.x, _camera_position.z - spot.z)
			board.rotation.y = atan2(towards.x, towards.y)
			_taken.append(Vector3(spot.x, spot.z, 0.8))

## Chalk dashes along the top, so the jump can be seen coming.
func _mark_crest(cell: Vector3i) -> void:
	var chalk := StandardMaterial3D.new()
	chalk.albedo_color = Color(0.98, 0.95, 0.86)
	for dash in range(-3, 4):
		var mark := MeshInstance3D.new()
		mark.mesh = BoxMesh.new()
		(mark.mesh as BoxMesh).size = Vector3(0.75, 0.05, 0.5)
		mark.material_override = chalk
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_grid.add_child(mark)
		mark.transform = Transform3D(_grid.get_cell_item_basis(cell), _grid.map_to_local(cell)) \
			* Transform3D(Basis.IDENTITY, Vector3(dash * 1.15, TrackBanking.HUMP_RISE + 0.08, 0))

## The original ground ended with the city, so a cow that flew out dropped off the world.
func _close_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Meadow"
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	ground.position.y = _ground_y - 0.03
	_track.add_child(ground)

func _clear_city() -> void:
	var city := _track.get_node("CITY")
	for child in city.get_children():
		# The start lights stay, and so do walls that the racers can hit.
		if child is RaceTrafficLight or child.name == "LIGHTS" or child.name == "WALLS":
			continue
		city.remove_child(child)
		child.queue_free()
	for child in _track.get_children():
		if child.name.begins_with("dumpster"):
			_track.remove_child(child)
			child.queue_free()

func _read_layout() -> void:
	var line := _track.get_node("PATH/TrackPath") as Path3D
	var big := EasyTrack.layout_of(_track).has("big")
	var points := line.curve.get_baked_points()
	_ground = Rect2(Vector2.ONE * -REACH * _size, Vector2.ONE * 2.0 * REACH * _size)
	if big:
		_ground = Rect2(points[0].x, points[0].z, 0, 0)
	for index in range(0, points.size(), 3 if big else 1):
		var point := line.global_transform * points[index]
		_path.append(point)
		_ground = _ground.expand(Vector2(point.x, point.z))
	if big:
		_ground = _ground.grow(20.0)
		_more = _ground.get_area() / pow(2.0 * REACH * _size, 2.0)
	var camera := _track.get_node("View/Camera") as Camera3D
	_camera_position = camera.global_position
	_camera_frustum = camera.get_frustum()
	var ground := _track.get_node("Plane/MeshInstance3D") as MeshInstance3D
	_ground_y = (ground.global_transform * ground.get_aabb()).end.y

## The road surface, as the straight tiles draw it.
func _road_y() -> float:
	var straight := _grid.mesh_library.get_item_mesh(_grid.mesh_library.find_item_by_name(TrackBanking.STRAIGHT))
	var points: PackedVector3Array = straight.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var nearest := points[0]
	for point in points:
		if absf(point.x) + point.y * 20.0 < absf(nearest.x) + nearest.y * 20.0:
			nearest = point
	return _grid.to_global(_grid.map_to_local(Vector3i.ZERO) + Vector3(0, nearest.y, 0)).y

func _paint_ground() -> void:
	var meadow := ShaderMaterial.new()
	meadow.shader = GRASS_SHADER
	(_track.get_node("Plane/MeshInstance3D") as MeshInstance3D).material_override = meadow
	# The original ground stops at the city's edge; carry the meadow on to the horizon.
	var fields := MeshInstance3D.new()
	fields.name = "Fields"
	fields.mesh = PlaneMesh.new()
	(fields.mesh as PlaneMesh).size = Vector2(600, 600)
	fields.material_override = meadow
	fields.position.y = _ground_y - 0.03
	fields.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_track.add_child(fields)

func _lay_finish_line() -> void:
	for crossing in _track.find_children("road_straight_crossing*", "Node3D", true, false):
		for node in crossing.find_children("*", "MeshInstance3D", true, false):
			var road := node as MeshInstance3D
			var checks := ShaderMaterial.new()
			checks.shader = preload("res://shaders/finish_line.gdshader")
			var bounds := road.get_aabb()
			checks.set_shader_parameter("origin", bounds.position)
			checks.set_shader_parameter("extent", bounds.size)
			road.material_override = checks

func _plank_supports() -> void:
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.45, 0.29, 0.16)
	timber.roughness = 0.95
	for part: String in ["RampSupport", "JumpRampWall"]:
		for support in _track.find_children(part, "StaticBody3D", true, false):
			for mesh in support.find_children("*", "MeshInstance3D", true, false):
				(mesh as MeshInstance3D).material_override = timber

func _scatter(meshes: Array, count: int, radius: float, height: float, scales: Array) -> void:
	var placed: Array[Array] = []
	for mesh in meshes:
		placed.append([])
	count = roundi(count * _more)
	var remaining := count
	for attempt in count * 14:
		if remaining == 0:
			break
		var size := _random.randf_range(scales[0], scales[1])
		var spot := Vector3(_random.randf_range(_ground.position.x, _ground.end.x), _ground_y, _random.randf_range(_ground.position.y, _ground.end.y))
		if not _is_free(spot, radius * size, height * size):
			continue
		remaining -= 1
		if radius > 0.0:
			_taken.append(Vector3(spot.x, spot.z, radius * size))
		var turn := Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size)
		placed[_random.randi() % meshes.size()].append(Transform3D(turn, spot))

	for index in meshes.size():
		if placed[index].is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = meshes[index]
		many.instance_count = placed[index].size()
		for item in placed[index].size():
			many.set_instance_transform(item, placed[index][item])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		if radius == 0.0:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_farm.add_child(node)
		if radius > 0.9 and height > 1.0:
			_make_solid(placed[index], radius, height)

func _make_solid(places: Array, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	for place: Transform3D in places:
		var shape := CollisionShape3D.new()
		var post := CylinderShape3D.new()
		post.radius = radius * place.basis.get_scale().x * 0.7
		post.height = height
		shape.shape = post
		shape.position = place.origin + Vector3.UP * height * 0.5
		body.add_child(shape)
	_farm.add_child(body)

func _is_free(spot: Vector3, radius: float, height: float) -> bool:
	for plane in _camera_frustum:
		if plane.distance_to(spot) > radius + height:
			return false
	for other in _taken:
		if Vector2(other.x, other.y).distance_to(Vector2(spot.x, spot.z)) < other.z + radius:
			return false
	if _touches_grid(spot, radius):
		return false
	for point in _path:
		var flat := Vector2(point.x - spot.x, point.z - spot.z)
		if flat.length() < TRACK_CLEARANCE * _size + radius:
			return false
		if height > 0.0 and _hides(point, spot, radius, height):
			return false
	return true

func _touches_grid(spot: Vector3, radius: float) -> bool:
	for offset: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var probe := _grid.to_local(spot + Vector3(offset.x, 0, offset.y) * radius)
		var cell := _grid.local_to_map(probe)
		for level in range(-1, 2):
			if _grid.get_cell_item(Vector3i(cell.x, level, cell.z)) != GridMap.INVALID_CELL_ITEM:
				return true
	return false

## Whether a prop stands between the camera and any part of the road around `point`.
func _hides(point: Vector3, spot: Vector3, radius: float, height: float) -> bool:
	var sight := _camera_position - point
	var flat := Vector2(sight.x, sight.z)
	var along := Vector2(spot.x - point.x, spot.z - point.z).dot(flat) / flat.length_squared()
	if along <= 0.0 or along >= 1.0:
		return false
	var passing := point + sight * along
	# The road is about three metres wide on each side of its centre line.
	if Vector2(passing.x - spot.x, passing.z - spot.z).length() > radius + 1.0:
		return false
	return passing.y - 3.0 * sight.y / flat.length() < spot.y + height
