class_name RoadPatches
extends Node3D

## Things lying on the road: sticky mud and slippery oil to steer round, a ford that everyone splashes
## through, and painted arrows that show the way over a level crossing.
## Where they are comes from the track's layout in easy_track.gd.

enum { NOTHING, MUD, WATER, OIL }

const MUD_ACROSS := 1.9 # half the width of a patch, in metres
const MUD_ALONG := 2.9
const OIL_ACROSS := 1.5
const OIL_ALONG := 2.0
const FORD_HALF := 4.0 # half the length of road under water
const ROAD_HALF := 4.6
const MUD_SHADER: Shader = preload("res://shaders/mud.gdshader")
const OIL_SHADER: Shader = preload("res://shaders/oil.gdshader")
const ARROW_SHADER: Shader = preload("res://shaders/road_arrow.gdshader")
const WATER_SHADER: Shader = preload("res://shaders/stream.gdshader")

## Each is {"middle", "along", "side"}, in world space. `side` points the way the lanes count.
var muds: Array[Dictionary] = []
var oils: Array[Dictionary] = []
var fords: Array[Dictionary] = []

## `taken` gets the spots where no scenery may stand, as x, z and radius.
static func lay(track: Node3D, layout: Dictionary, road_y: float, ground_y: float, taken: Array[Vector3]) -> void:
	if layout.is_empty():
		return
	var patches := RoadPatches.new()
	patches.name = "RoadPatches"
	track.add_child(patches)
	patches._paint_arrows(track, layout["road"], road_y)
	# Practice is for trying out the settings, so nothing there throws the cow about.
	for entry: Vector2 in ([] if RaceSelection.practice else layout.get("oil", [])):
		var spot := _spot(track, layout["road"], int(entry.x), road_y)
		spot["middle"] += spot["side"] * entry.y
		patches.oils.append(spot)
		patches._sheet(OIL_SHADER, spot["middle"] + Vector3.UP * 0.055, spot["along"], Vector2(OIL_ACROSS, OIL_ALONG) * 2.5)
	for entry: Vector2 in layout.get("mud", []):
		var spot := _spot(track, layout["road"], int(entry.x), road_y)
		spot["middle"] += spot["side"] * entry.y
		patches.muds.append(spot)
		patches._sheet(MUD_SHADER, spot["middle"] + Vector3.UP * 0.05, spot["along"], Vector2(MUD_ACROSS, MUD_ALONG) * 2.5)
	for entry: Dictionary in layout.get("fords", []):
		var spot := _spot(track, layout["road"], entry["at"], road_y)
		patches.fords.append(spot)
		patches._add_stream(spot, entry, road_y, ground_y, taken)

## What lies under a cow at this spot. The caller checks that its wheels are down.
func at(spot: Vector3) -> int:
	for oil in oils:
		var away: Vector3 = spot - oil["middle"]
		if Vector2(away.dot(oil["side"]) / OIL_ACROSS, away.dot(oil["along"]) / OIL_ALONG).length() < 1.0:
			return OIL
	for mud in muds:
		var away: Vector3 = spot - mud["middle"]
		if Vector2(away.dot(mud["side"]) / MUD_ACROSS, away.dot(mud["along"]) / MUD_ALONG).length() < 1.0:
			return MUD
	for ford in fords:
		var away: Vector3 = spot - ford["middle"]
		if absf(away.dot(ford["along"])) < FORD_HALF and absf(away.dot(ford["side"])) < ROAD_HALF + 1.0:
			return WATER
	return NOTHING

## Tells the computer cows which side of the road is clean, from a little before each patch.
func mark_clean_lanes(waypoints: Array[TrackWaypoint]) -> void:
	for mud: Dictionary in muds + oils:
		for waypoint in waypoints:
			var away: Vector3 = waypoint.center - mud["middle"]
			if absf(away.dot(mud["side"])) > ROAD_HALF or waypoint.forward.dot(mud["along"]) < 0.7:
				continue
			var along := away.dot(mud["along"])
			var near := minf(smoothstep(-MUD_ALONG - 14.0, -MUD_ALONG - 4.0, along), 1.0 - smoothstep(MUD_ALONG + 7.0, MUD_ALONG + 14.0, along))
			if near <= 0.0:
				continue
			var half := waypoint.left_edge.distance_to(waypoint.right_edge) * 0.5
			var across: float = -away.dot(mud["side"])
			if across > 0.0:
				waypoint.lane_most = minf(waypoint.lane_most, lerpf(1.0, (across - MUD_ACROSS - 1.1) / half, near))
			else:
				waypoint.lane_least = maxf(waypoint.lane_least, lerpf(-1.0, (across + MUD_ACROSS + 1.1) / half, near))

## Arrows on the road before each crossing, and one after it, for each of the two ways through.
func _paint_arrows(track: Node3D, road: Array, road_y: float) -> void:
	for index in road.size():
		if road.count(road[index]) < 2:
			continue
		var spot := _spot(track, road, index, road_y)
		var along: Vector3 = spot["along"]
		# A bend is banked right up to the crossing, so there the arrow goes on the flat of the crossing.
		var places: Array[float] = []
		places.append_array([-6.4, -8.2, -10.0] if _is_straight(road, index - 1) else [-4.3])
		places.append(6.4 if _is_straight(road, index + 1) else 4.3)
		for place in places:
			_sheet(ARROW_SHADER, spot["middle"] + along * place + Vector3.UP * 0.045, along, Vector2(3.4, 2.0))

static func _is_straight(road: Array, index: int) -> bool:
	var here: Vector2i = road[posmod(index, road.size())]
	return road[posmod(index + 1, road.size())] - here == here - road[posmod(index - 1, road.size())]

static func _spot(track: Node3D, road: Array, index: int, road_y: float) -> Dictionary:
	var grid := track.get_node("GridMap") as GridMap
	var here: Vector2i = road[index]
	var on: Vector2i = road[(index + 1) % road.size()] - here
	var middle := grid.to_global(grid.map_to_local(Vector3i(here.x, 0, here.y)))
	middle.y = road_y
	var along := Vector3(on.x, 0, on.y)
	return {"middle": middle, "along": along, "side": Vector3.UP.cross(along)}

func _add_stream(spot: Dictionary, entry: Dictionary, road_y: float, ground_y: float, taken: Array[Vector3]) -> void:
	var middle: Vector3 = spot["middle"]
	var flow: Vector3 = spot["side"] * entry["flows"] # downstream, towards the pond
	var up: float = entry["upstream"]
	var down: float = entry["pond"]
	# Over the road the water lies on it; beside the road it lies on the grass.
	_sheet(WATER_SHADER, middle + Vector3.UP * 0.05, flow, Vector2(FORD_HALF * 2.5, ROAD_HALF * 2.0 + 0.6))
	var beside := Vector3(0, ground_y - road_y + 0.04, 0)
	_sheet(WATER_SHADER, middle + beside - flow * up * 0.5, flow, Vector2(FORD_HALF * 2.5, up))
	var lower := _sheet(WATER_SHADER, middle + beside + flow * down * 0.5, flow, Vector2(FORD_HALF * 2.5, down))
	var pond := middle + beside + flow * down
	pond.y -= 0.01
	var size: float = entry["pond_size"]
	lower.set_shader_parameter("pond", Vector3(pond.x, pond.z, size * 0.95))
	_sheet(WATER_SHADER, pond, flow, Vector2.ONE * size * 2.5).set_shader_parameter("round", true)
	taken.append(Vector3(pond.x, pond.z, size + 1.0))
	for step in range(int(-up), int(down), 3):
		var wet := middle + flow * float(step)
		taken.append(Vector3(wet.x, wet.z, FORD_HALF + 1.0))

## A flat sheet whose shader cuts it to shape: a fifth of it on each side is spare for the ragged edge.
func _sheet(shader: Shader, middle: Vector3, along: Vector3, size: Vector2) -> ShaderMaterial:
	var sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	sheet.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("size", size)
	sheet.material_override = paint
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	sheet.global_transform = Transform3D(Basis(Vector3.UP.cross(along), Vector3.UP, along), middle)
	return paint
