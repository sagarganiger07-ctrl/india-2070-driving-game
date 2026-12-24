extends Node
## Real frame times with vsync off at busy places; --time=<0-3> --quality=<0-2>
var q := 1
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--time="): Game.time_of_day = int(a.trim_prefix("--time="))
		if a.begins_with("--quality="): q = int(a.trim_prefix("--quality="))
	_go.call_deferred()
func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Game.quality = q
	Game.apply_settings()
	Game.mission = 5
	Game.vehicle = 1
	Game.change_scene("res://scenes/city.tscn")
	await tree.create_timer(6.0).timeout
	var g: GameScene = tree.current_scene
	for s: Array in [["market", Vector3(-140, 0.1, 98), -PI / 2], ["main road", Vector3(-140, 0.1, -3), -PI / 2], ["residential", Vector3(-30, 0.1, -60), 0.0], ["flyover", Vector3(75, 0.1, -13), -PI / 2], ["village", Vector3(-256, 0.1, 160), PI * 0.5], ["sky view", Vector3(-20, 30, 120), 0.0]]:
		if s[1].y > 5.0:
			g.player.flying = true
		g.player.place(Transform3D(Basis(Vector3.UP, s[2]), s[1]))
		g.player.ai = {"throttle": 0.0}
		await tree.create_timer(1.0).timeout
		var ms: Array[float] = []
		var t0 := Time.get_ticks_usec()
		var last := t0
		while Time.get_ticks_usec() - t0 < 3000000:
			await tree.process_frame
			var n := Time.get_ticks_usec()
			ms.append((n - last) / 1000.0)
			last = n
		ms.sort()
		print("PERF t%d q%d %-12s avg %5.1f fps  1%%-low %5.1f fps  draws %d  vram %d MB" % [Game.time_of_day, q, s[0], ms.size() / 3.0, 1000.0 / ms[int(ms.size() * 0.99)], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	tree.quit()
