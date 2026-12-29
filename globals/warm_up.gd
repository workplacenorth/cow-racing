extends Node

## In the browser the game starts behind the start page, before anyone clicks. This gets the first
## track ready there: every kind of surface is drawn once, one a frame, because the graphics
## driver stops everything while it prepares a new one. The page shows how far it has got.
## The page's half is in web/index.html (window.cowRacing).

signal opened

const TRACK := "res://scenes/tracks/paris.tscn"
const COW: PackedScene = preload("res://scenes/player_car.tscn")

## False while the start page still covers the game.
var is_open := true

var _page: JavaScriptObject
var _on_open: JavaScriptObject
var _kept: Array[Resource] = [] # what is let go would have to be prepared again

func _ready() -> void:
	if not OS.has_feature("web"):
		return
	_page = JavaScriptBridge.get_interface("cowRacing")
	if _page == null:
		return
	is_open = false
	_on_open = JavaScriptBridge.create_callback(_open)
	_page.opened = _on_open
	_get_ready.call_deferred()

func _open(_arguments: Array) -> void:
	if is_open:
		return
	is_open = true
	RenderingServer.render_loop_enabled = true
	opened.emit()

func _get_ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_page.progress(0.05)
	var scene := load(TRACK) as PackedScene
	_kept.append(scene)
	await get_tree().process_frame

	var view := SubViewport.new()
	view.size = Vector2i(640, 360)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var track := scene.instantiate() as Node3D
	track.set_meta(&"menu_preview", true)
	track.process_mode = Node.PROCESS_MODE_DISABLED
	(track.get_node("UI") as CanvasLayer).hide()
	track.get_node("PATH/WaypointGenerator").set("show_debug_lines", false)
	track.hide()
	view.add_child(track)
	_page.progress(0.2)
	await get_tree().process_frame

	var cow := COW.instantiate() as PlayerCar
	cow.driver_id = RaceSelection.selected_driver_id
	cow.transform = (track.get_node("START_GRID/GridSlot2") as Node3D).global_transform
	track.add_child(cow)
	cow.mark_as_player("YOU")
	cow.set_start_highlight(true)

	var camera := track.get_node("View/Camera") as Camera3D
	var samples := _samples(track)
	var in_front := camera.global_transform * Vector3(0, 0, -20)
	for index in samples.size():
		var sample := samples[index]
		view.add_child(sample)
		var box := sample.get_aabb()
		var size := 4.0 / maxf(box.get_longest_axis_size(), 0.01)
		sample.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * size), in_front - box.get_center() * size)
		await get_tree().process_frame
		_page.progress(0.25 + 0.65 * (index + 1) / samples.size())
		sample.queue_free()

	track.show()
	for frame in 3:
		await get_tree().process_frame
	view.queue_free()
	await get_tree().process_frame
	_page.progress(1.0)
	# Nothing to draw until the start page goes.
	if not is_open:
		RenderingServer.render_loop_enabled = false

## One of each surface on the track, drawn in the same way as the track draws it.
func _samples(track: Node3D) -> Array[GeometryInstance3D]:
	var samples: Array[GeometryInstance3D] = []
	var seen := {}
	for node in track.find_children("*", "GeometryInstance3D", true, false):
		var original := node as GeometryInstance3D
		var sample: GeometryInstance3D
		var mesh: Mesh
		if original is MeshInstance3D:
			mesh = original.mesh
			if mesh == null:
				continue
			sample = MeshInstance3D.new()
			sample.mesh = mesh
			for surface in mesh.get_surface_count():
				sample.set_surface_override_material(surface, original.get_surface_override_material(surface))
		elif original is MultiMeshInstance3D:
			mesh = original.multimesh.mesh
			sample = _one_of_many(mesh, original.multimesh.use_colors, original.multimesh.use_custom_data)
		elif original is CPUParticles3D:
			mesh = original.mesh
			sample = _one_of_many(mesh, true, true)
		elif original is Label3D:
			samples.append(original.duplicate() as Label3D)
			continue
		else:
			continue
		sample.material_override = original.material_override
		sample.material_overlay = original.material_overlay
		sample.cast_shadow = original.cast_shadow
		_add_if_new(samples, seen, sample, mesh)

	var library := (track.get_node("GridMap") as GridMap).mesh_library
	var used := (track.get_node("GridMap") as GridMap).get_used_cells()
	for cell in used:
		var tile := library.get_item_mesh((track.get_node("GridMap") as GridMap).get_cell_item(cell))
		if tile != null:
			_add_if_new(samples, seen, _one_of_many(tile, false, false), tile)
	return samples

func _add_if_new(samples: Array[GeometryInstance3D], seen: Dictionary, sample: GeometryInstance3D, mesh: Mesh) -> void:
	var kind := [sample.get_class(), sample.material_override, sample.material_overlay, sample.cast_shadow]
	for surface in mesh.get_surface_count():
		var material: Material = mesh.surface_get_material(surface)
		if sample is MeshInstance3D:
			material = (sample as MeshInstance3D).get_active_material(surface)
		kind.append(material)
		if mesh is ArrayMesh:
			kind.append((mesh as ArrayMesh).surface_get_format(surface))
		_keep(material)
	if seen.has(kind):
		sample.free()
		return
	seen[kind] = true
	_keep(sample.material_override)
	_keep(sample.material_overlay)
	_keep(mesh)
	samples.append(sample)

func _keep(resource: Resource) -> void:
	if resource != null and resource not in _kept:
		_kept.append(resource)

func _one_of_many(mesh: Mesh, colors: bool, custom_data: bool) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = colors
	many.use_custom_data = custom_data
	many.mesh = mesh
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	if colors:
		many.set_instance_color(0, Color.WHITE)
	var sample := MultiMeshInstance3D.new()
	sample.multimesh = many
	return sample
