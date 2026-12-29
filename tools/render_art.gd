extends Node3D

## Renders the portraits, icon and title picture from the in-game cow models:
##   godot --rendering-driver opengl3 res://tools/render_art.tscn

const COWS := ["daisy", "bessie", "angus", "hamish", "clementine", "luna"]
const COLORS := {
	"daisy": Color(0.92, 0.13, 0.13), "bessie": Color(0.12, 0.36, 0.95), "angus": Color(1.0, 0.8, 0.08),
	"hamish": Color(0.05, 0.78, 0.82), "clementine": Color(1.0, 0.3, 0.66), "luna": Color(0.55, 0.22, 0.92),
}

func _ready() -> void:
	for id: String in COWS:
		var image := await _portrait(id, Vector2i(384, 384))
		image.save_png("res://sprites/cows/%s.png" % id)
		if id == "daisy":
			image.resize(128, 128, Image.INTERPOLATE_LANCZOS)
			image.save_png("res://icon.png")
	(await _title_picture()).save_png("res://splash-screen.png")
	get_tree().quit()

func _stage(size: Vector2i, sky: Color) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = sky
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.85, 0.92, 1.0)
	world.environment.ambient_light_energy = 0.4
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	view.add_child(sun)
	return view

func _camera(view: SubViewport, from: Vector3, to: Vector3, fov: float) -> void:
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.fov = fov
	camera.look_at_from_position(from, to)
	camera.current = true

func _shoot(view: SubViewport) -> Image:
	for frame in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	view.queue_free()
	return image

func _portrait(id: String, size: Vector2i) -> Image:
	var view := _stage(size, Color(0.55, 0.8, 0.95))
	var cow := CowModel.create(CowBreeds.get_breed(id), COLORS[id])
	view.add_child(cow)
	cow.rotation_degrees.y = 24
	_camera(view, Vector3(0.36, 1.3, 3.0), Vector3(0.34, 1.05, 0.7), 24)
	return await _shoot(view)

func _title_picture() -> Image:
	var view := _stage(Vector2i(1376, 768), Color(0.5, 0.78, 0.95))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 80)
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.42, 0.68, 0.27)
	plane.material = grass
	ground.mesh = plane
	view.add_child(ground)

	for item: Array in [
		[FarmProps.barn(), Vector3(-7.5, 0, -7), 25.0, 1.5], [FarmProps.silo(), Vector3(-12.5, 0, -8), 0.0, 1.4],
		[FarmProps.windmill(), Vector3(9.5, 0, -9), -15.0, 1.6], [FarmProps.tree(), Vector3(5.5, 0, -10), 0.0, 1.6],
		[FarmProps.tree(), Vector3(13.5, 0, -8), 40.0, 1.5], [FarmProps.tree(), Vector3(0.5, 0, -14), 80.0, 1.7],
		[FarmProps.tree(), Vector3(-16, 0, -9), 10.0, 1.5],
		[FarmProps.hay_bale(), Vector3(6.6, 0, -2.4), 60.0, 1.3], [FarmProps.hay_bale(), Vector3(-6.6, 0, -1.8), 20.0, 1.3],
	]:
		var prop := MeshInstance3D.new()
		prop.mesh = item[0]
		prop.position = item[1]
		prop.rotation_degrees.y = item[2]
		prop.scale = Vector3.ONE * float(item[3])
		view.add_child(prop)

	for index in COWS.size():
		var id: String = COWS[index]
		var cow := CowModel.create(CowBreeds.get_breed(id), COLORS[id])
		view.add_child(cow)
		var spread := float(index) - 2.5
		cow.position = Vector3(spread * 1.32, 0, 3.6 - absf(spread) * 0.3)
		cow.rotation_degrees.y = -spread * 9.0
	_camera(view, Vector3(0, 1.9, 9.2), Vector3(0, 1.75, 0), 38)

	var title := Label.new()
	title.text = "COW RACING"
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = -8
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var look := LabelSettings.new()
	look.font = load("res://fonts/Ezarion-Bold.ttf")
	look.font_size = 80
	look.font_color = Color(1.0, 0.97, 0.88)
	look.outline_size = 26
	look.outline_color = Color(0.36, 0.16, 0.08)
	title.label_settings = look
	view.add_child(title)
	return await _shoot(view)
