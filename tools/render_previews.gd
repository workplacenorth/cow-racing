extends Node

## Renders the pictures on the track selector. Run it again after changing a track's layout:
##   godot --rendering-driver opengl3 res://tools/render_previews.tscn

const TRACKS := ["paris", "milkyway", "marseille", "limoges", "lyon"]

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://sprites/tracks")
	for id: String in TRACKS:
		var view := SubViewport.new()
		view.own_world_3d = true
		view.size = Vector2i(640, 360)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(view)
		var track := (load("res://scenes/tracks/%s.tscn" % id) as PackedScene).instantiate()
		track.set_meta(&"menu_preview", true)
		track.process_mode = Node.PROCESS_MODE_DISABLED
		(track.get_node("UI") as CanvasLayer).hide()
		track.get_node("PATH/WaypointGenerator").set("show_debug_lines", false)
		view.add_child(track)
		for frame in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_jpg("res://sprites/tracks/%s.jpg" % id, 0.9)
		view.queue_free()
		await get_tree().process_frame
	get_tree().quit()
