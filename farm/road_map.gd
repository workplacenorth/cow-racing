class_name RoadMap
extends RefCounted

## Answers whether a spot is on the road or out on the grass.

const HALF_ROAD := 4.75 # tile units, to the outside of the barrier
const NEAR_LINE := 3.2

var _grid: GridMap
var _line: PackedVector3Array

func _init(grid: GridMap, line: PackedVector3Array) -> void:
	_grid = grid
	_line = line

func is_road(spot: Vector3) -> bool:
	var local := _grid.to_local(spot)
	var cell := _grid.local_to_map(local)
	for level: int in [0, -1, 1]:
		var here := Vector3i(cell.x, level, cell.z)
		var item := _grid.get_cell_item(here)
		if item == GridMap.INVALID_CELL_ITEM:
			continue
		var title := _grid.mesh_library.get_item_name(item)
		if not title.begins_with("track"):
			continue
		var inside := _grid.get_cell_item_basis(here).inverse() * (local - _grid.map_to_local(here))
		if title == TrackBanking.CROSSING:
			return true
		if title in TrackBanking.CORNERS:
			var reach := (Vector2(inside.x, inside.z) - TrackBanking.PIVOT).length()
			return reach > TrackBanking.INNER and reach < TrackBanking.OUTER
		return absf(inside.x) < HALF_ROAD
	# Crossings and the finish straight are not tiles.
	var flat := Vector2(spot.x, spot.z)
	for index in _line.size():
		if flat.distance_to(Vector2(_line[index].x, _line[index].z)) < NEAR_LINE:
			return true
	return false
