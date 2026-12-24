extends Node
## Captures every menu page plus the pause screen.
func _ready() -> void:
	_go.call_deferred()
func shot(n: String) -> void:
	for k in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/play/ui_%s.png" % n)
func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.change_scene("res://scenes/main_menu.tscn")
	await tree.create_timer(6.0).timeout
	var m := tree.current_scene
	await shot("home")
	Game.best = {"0": 1480}
	for id: String in ["missions", "vehicles", "settings"]:
		m._show(id)
		await shot(id)
	Game.vehicle = 1
	m._pages.vehicles.queue_free()
	m._pages.erase("vehicles")
	m._show("vehicles")
	await shot("ev")
	Game.mission = 5
	Game.change_scene("res://scenes/city.tscn")
	await tree.create_timer(6.0).timeout
	tree.current_scene.pause.open()
	tree.current_scene.pause._settings.visible = true
	await shot("pause")
	tree.quit()
