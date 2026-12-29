class_name TrackWaypoint
extends RefCounted

var index: int
var distance: float
var center: Vector3
var forward: Vector3
var left_edge: Vector3
var right_edge: Vector3
var left_valid: bool
var right_valid: bool
## The part of the road, from -1 to 1, that is free of mud.
var lane_least := -1.0
var lane_most := 1.0

func is_valid() -> bool:
	return left_valid and right_valid

func get_lane_point(lane_offset: float) -> Vector3:
	lane_offset = clampf(lane_offset, lane_least, lane_most)
	var weight := clampf((lane_offset + 1.0) * 0.5, 0.0, 1.0)
	return left_edge.lerp(right_edge, weight)
