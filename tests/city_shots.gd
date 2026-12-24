extends Node
## Dev tool: renders the static city from fixed viewpoints.  -- --shots=<dir>


func _ready() -> void:
	var dir := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			dir = a.trim_prefix("--out=")
		if a.begins_with("--time="):
			Game.time_of_day = int(a.trim_prefix("--time="))
	var city: Node3D = await Game.attach_city(self)
	print("STATS ", city.stats, " potholes=", city.potholes.size(), " shapes=", city.body.get_child_count())
	var cam := Camera3D.new()
	cam.fov = 65
	cam.far = 1500
	add_child(cam)
	cam.current = true
	var views := {
		"main": [Vector3(-52, 2.6, -4), Vector3(0, 3.5, -2)], "market": [Vector3(-128, 2.4, 98.5), Vector3(-60, 2.6, 101)],
		"res": [Vector3(-140, 2.6, -110), Vector3(-60, 2.0, -112)], "flyover": [Vector3(66, 4, -6), Vector3(150, 5, 2)],
		"site": [Vector3(178, 3.2, -15), Vector3(206, 4.0, 2)], "village": [Vector3(-318, 3, 28), Vector3(-352, 1.5, 90)],
		"station": [Vector3(-80, 3, 187), Vector3(-88, 6, 212)], "temple": [Vector3(-153, 4, -145), Vector3(-185, 6, -153)],
		"aerial": [Vector3(-60, 120, 240), Vector3(0, 0, -10)], "pothole": [Vector3(100, 1.5, -14), Vector3(112, 0, -14)],
		"evhub": [Vector3(-14, 5, 12), Vector3(20, 3, -30)], "aerial2": [Vector3(300, 70, 110), Vector3(120, 0, -20)],
	}
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for k in 8:
		await get_tree().process_frame
	for n: String in views:
		if only != "" and not n in only.split(","):
			continue
		cam.look_at_from_position(views[n][0], views[n][1])
		for k in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
		print("SHOT ", n, " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " vram=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576)
	get_tree().quit()
