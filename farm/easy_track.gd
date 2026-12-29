class_name EasyTrack
extends RefCounted

## Reshapes a track before it wakes up: a plainer layout, a wider road and gentler bends.
## The cows keep their size, so making the whole track larger is what makes the road wider.

const LAYOUTS := {
	"paris": {
		"size": 1.4,
		# The road in driving order, from the tile with the starting grid. A tile named twice is
		# a level crossing: the first time through, the road goes on into a small loop.
		"road": [
			Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 2), Vector2i(-1, 2),
			Vector2i(-2, 2), Vector2i(-2, 1), Vector2i(-2, 0), Vector2i(-2, -1), Vector2i(-3, -1),
			Vector2i(-3, 0), Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(0, -1),
			Vector2i(0, -2), Vector2i(0, -3), Vector2i(-1, -3), Vector2i(-2, -3), Vector2i(-3, -3),
			Vector2i(-3, -4), Vector2i(-2, -4), Vector2i(-1, -4), Vector2i(0, -4), Vector2i(1, -4),
			Vector2i(1, -3), Vector2i(1, -2), Vector2i(1, -1),
		],
		# Starting places in metres: two staggered columns with room to see every cow.
		"grid": [
			Vector2(13.6, 12.6), Vector2(17.8, 10.6), Vector2(13.6, 7.6),
			Vector2(17.8, 5.6), Vector2(13.6, 2.6), Vector2(17.8, 0.6),
		],
		"humps": [Vector2i(-1, -4), Vector2i(1, -2)],
	},
	# More than three times as long, with three level crossings, a ford and mud.
	"milkyway": {
		"size": 1.4,
		"big": true, # the ground, the overview and the scenery follow the road, however far it goes
		"road": [
			Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3), Vector2i(1, 4), Vector2i(0, 4),
			Vector2i(-1, 4), Vector2i(-2, 4), Vector2i(-3, 4), Vector2i(-3, 3), Vector2i(-3, 2), Vector2i(-2, 2),
			Vector2i(-1, 2), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2),
			Vector2i(4, 3), Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4), Vector2i(6, 3), Vector2i(6, 2),
			Vector2i(6, 1), Vector2i(6, 0), Vector2i(5, 0), Vector2i(4, 0), Vector2i(3, 0), Vector2i(3, -1),
			Vector2i(3, -2), Vector2i(4, -2), Vector2i(5, -2), Vector2i(6, -2), Vector2i(7, -2), Vector2i(7, -3),
			Vector2i(7, -4), Vector2i(6, -4), Vector2i(5, -4), Vector2i(5, -3), Vector2i(5, -2), Vector2i(5, -1),
			Vector2i(6, -1), Vector2i(7, -1), Vector2i(8, -1), Vector2i(8, -2), Vector2i(8, -3), Vector2i(8, -4),
			Vector2i(8, -5), Vector2i(8, -6), Vector2i(7, -6), Vector2i(6, -6), Vector2i(5, -6), Vector2i(4, -6),
			Vector2i(3, -6), Vector2i(2, -6), Vector2i(1, -6), Vector2i(0, -6), Vector2i(-1, -6), Vector2i(-2, -6),
			Vector2i(-3, -6), Vector2i(-4, -6), Vector2i(-4, -5), Vector2i(-4, -4), Vector2i(-4, -3), Vector2i(-4, -2),
			Vector2i(-3, -2), Vector2i(-2, -2), Vector2i(-2, -3), Vector2i(-2, -4), Vector2i(-3, -4), Vector2i(-4, -4),
			Vector2i(-5, -4), Vector2i(-6, -4), Vector2i(-6, -3), Vector2i(-6, -2), Vector2i(-6, -1), Vector2i(-6, 0),
			Vector2i(-5, 0), Vector2i(-4, 0), Vector2i(-3, 0), Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(-1, -1),
			Vector2i(-1, -2), Vector2i(-1, -3), Vector2i(-1, -4), Vector2i(0, -4), Vector2i(1, -4), Vector2i(1, -3),
			Vector2i(1, -2), Vector2i(1, -1),
		],
		"grid": [
			Vector2(13.6, 12.6), Vector2(17.8, 10.6), Vector2(13.6, 7.6),
			Vector2(17.8, 5.6), Vector2(13.6, 2.6), Vector2(17.8, 0.6),
		],
		"humps": [Vector2i(8, -4), Vector2i(0, -6)],
		# Mud: which road tile, counted from 0, and how many metres off the middle. Straights only,
		# and never so near the middle that there is no clean way round.
		"mud": [
			Vector2(6, 2.0), Vector2(12, -2.0), Vector2(23, 2.0), Vector2(35, -2.0), Vector2(43, 2.0),
			Vector2(59, -2.0), Vector2(75, 2.0), Vector2(76, -2.0), Vector2(80, 2.0), Vector2(85, -2.0),
		],
		# A stream crosses the road at this tile and runs into a pond this many metres further on.
		"fords": [{"at": 54, "flows": 1.0, "upstream": 240.0, "pond": 21.0, "pond_size": 8.0}],
	},
}
const SCALED := ["Plane", "GridMap", "START_GRID", "CITY"]
const WALL := 4.2 # tile units from the middle of the road to the edge the computer cows see
const PIECES := 8

static func layout_of(track: Node) -> Dictionary:
	return LAYOUTS.get(track.scene_file_path.get_file().get_basename(), {})

static func size_of(track: Node) -> float:
	return layout_of(track).get("size", 1.0)

## Called while the track enters the tree, before its parts have started.
static func shape(track: Node3D) -> void:
	var layout := layout_of(track)
	if layout.is_empty():
		return
	var size: float = layout["size"]
	var grid := track.get_node("GridMap") as GridMap
	var road: Array = layout["road"]
	var ground_y := (track.get_node("PATH/TrackPath") as Path3D).curve.get_point_position(0).y
	_lay_road(grid, road, layout["humps"])
	for part: String in SCALED:
		_enlarge(track.get_node(part), size)
	# The road ground has to reach under every tile, however far the layout spreads.
	(track.get_node("Plane") as Node3D).scale *= Vector3(4.0, 1.0, 4.0) if layout.has("big") else Vector3(1.6, 1.0, 1.6)
	var start := track.get_node("START_GRID") as Node3D
	for index in layout["grid"].size():
		var place: Vector2 = layout["grid"][index]
		(start.get_node("GridSlot%d" % (index + 1)) as Node3D).position = start.transform.affine_inverse() * Vector3(place.x, 0, place.y)
	for leftover: String in ["RampSupport", "RampWalls"]:
		var node := track.get_node_or_null(leftover)
		if node != null:
			track.remove_child(node)
			node.queue_free()
	for part: String in ["View", "View/Camera"]:
		(track.get_node(part) as Node3D).position *= size
	var lines := {"TrackPath": 0.0, "InteriorWall": -WALL, "ExteriorWall": WALL}
	for title: String in lines:
		(track.get_node("PATH/" + title) as Path3D).curve = _trace(grid, road, lines[title], ground_y * size)
	if layout.has("big"):
		_see_it_all(track)
	_clear_lamps(track, size)

## Moves the overview camera back along its own line of sight until the whole road fits.
static func _see_it_all(track: Node3D) -> void:
	var view := track.get_node("View") as Node3D
	var camera := view.get_node("Camera") as Camera3D
	var points := (track.get_node("PATH/TrackPath") as Path3D).curve.get_baked_points()
	var facing := (view.transform * camera.transform).basis.orthonormalized()
	var bounds := AABB(facing.inverse() * points[0], Vector3.ZERO)
	for point in points:
		bounds = bounds.expand(facing.inverse() * point)
	var tall := tan(deg_to_rad(camera.fov * 0.5)) * 0.9
	var wide := tall * 16.0 / 9.0
	var middle := bounds.get_center()
	var away := 0.0
	for attempt in 6:
		away = 0.0
		for point in points:
			var seen := facing.inverse() * point - middle
			away = maxf(away, seen.z + maxf(absf(seen.x) / wide, absf(seen.y) / tall))
		# What is nearer looks larger, so shift until the picture itself is centred.
		var picture := Rect2()
		for index in points.size():
			var seen := facing.inverse() * points[index] - middle
			var dot := Vector2(seen.x, seen.y) / (away - seen.z)
			picture = Rect2(dot, Vector2.ZERO) if index == 0 else picture.expand(dot)
		middle += Vector3(picture.get_center().x, picture.get_center().y, 0) * away
	camera.transform = view.transform.affine_inverse() * Transform3D(facing, facing * (middle + Vector3(0, 0, away)))

static func _enlarge(node: Node3D, size: float) -> void:
	node.transform = Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO) * node.transform

static func _lay_road(grid: GridMap, road: Array, humps: Array) -> void:
	var library := grid.mesh_library
	TrackBanking.bank(library)
	var straight := library.find_item_by_name(TrackBanking.STRAIGHT)
	var corner := library.find_item_by_name(TrackBanking.CORNERS[0])
	for cell in grid.get_used_cells():
		if library.get_item_name(grid.get_cell_item(cell)).begins_with("track"):
			grid.set_cell_item(cell, GridMap.INVALID_CELL_ITEM)
	for index in road.size():
		var here: Vector2i = road[index]
		var back: Vector2i = road[index - 1] - here
		var on: Vector2i = road[(index + 1) % road.size()] - here
		var item := straight
		var turn := 0.0 if on.x == 0 else 90.0
		if road.count(here) > 1:
			item = TrackBanking.CROSSING_ITEM
		elif back != -on:
			item = corner
			# The corner tile bends round its (-1, +1) side.
			var middle := back + on
			turn = {Vector2i(-1, 1): 0.0, Vector2i(1, 1): 90.0, Vector2i(1, -1): 180.0, Vector2i(-1, -1): 270.0}[middle]
			# Bends round the same middle run on into each other, and so does their bank.
			var inward := Basis(Vector3.UP, deg_to_rad(turn)).inverse()
			var joins := 0
			for step: int in [-1, 1]:
				if _middle_of_bend(road, index + step) == _middle_of_bend(road, index):
					var next: Vector2i = road[posmod(index + step, road.size())] - here
					joins |= TrackBanking.JOINS_LEFT if (inward * Vector3(next.x, 0, next.y)).x < -0.5 else TrackBanking.JOINS_NEAR
			if joins > 0:
				item = TrackBanking.JOINED_ITEMS + joins
		elif here in humps:
			item = TrackBanking.HUMP_ITEM
		var basis := Basis(Vector3.UP, deg_to_rad(turn))
		grid.set_cell_item(Vector3i(here.x, 0, here.y), item, grid.get_orthogonal_index_from_basis(basis))

static func _middle_of_bend(road: Array, index: int) -> Vector2:
	var here: Vector2i = road[posmod(index, road.size())]
	var back: Vector2i = road[posmod(index - 1, road.size())] - here
	var on: Vector2i = road[posmod(index + 1, road.size())] - here
	return Vector2(INF, index) if back == -on else Vector2(here) + Vector2(back + on) * 0.5

## Follows the road at a steady distance beside its middle line.
static func _trace(grid: GridMap, road: Array, beside: float, y: float) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 0.4
	for index in road.size():
		var here: Vector2i = road[index]
		var back := Vector2(road[index - 1] - here)
		var on := Vector2(road[(index + 1) % road.size()] - here)
		var middle := grid.map_to_local(Vector3i(here.x, 0, here.y))
		for piece in PIECES:
			var share := float(piece) / PIECES
			var spot: Vector2
			var outward: Vector2
			if back == -on:
				spot = on * (share * 10.0 - 5.0)
				outward = Vector2(on.y, -on.x)
			else:
				var pivot := (back + on) * 5.0
				var arm := (-on).slerp(-back, share)
				spot = pivot + arm * 5.0
				outward = arm if back.cross(on) < 0.0 else -arm
			spot += outward * beside
			var placed := grid.transform * (middle + Vector3(spot.x, 0, spot.y) * (grid.cell_size.x / 10.0))
			curve.add_point(Vector3(placed.x, y, placed.z))
	curve.closed = true
	return curve

## Lamps belonged to the old kerbs; keep only those that still stand beside the road.
static func _clear_lamps(track: Node3D, size: float) -> void:
	var lamps := track.get_node_or_null("CITY/LIGHTS")
	if lamps == null:
		return
	var city := track.get_node("CITY") as Node3D
	var line := (track.get_node("PATH/TrackPath") as Path3D).curve
	for lamp in lamps.get_children():
		if not lamp is Node3D:
			continue
		var spot: Vector3 = city.transform * (lamps as Node3D).transform * (lamp as Node3D).position
		var gap := spot.distance_to(line.get_closest_point(spot))
		if gap < 3.4 * size or gap > 5.5 * size:
			lamps.remove_child(lamp)
			lamp.queue_free()
