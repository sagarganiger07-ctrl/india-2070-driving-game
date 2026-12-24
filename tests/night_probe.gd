extends Node
## Renders one night view with and without headlights and prints light facts.
func _ready() -> void:
	Game.time_of_day = 2
	Game.mission = 5
	_go.call_deferred()
func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	Game.change_scene("res://scenes/city.tscn")
	for k in 60:
		await tree.process_frame
	var g: GameScene = tree.current_scene
	var n := 0
	for l in g.city._night_lights:
		n += int(l is Light3D and l.is_visible_in_tree())
	print("PROBE night lights ", n, " head ", g.player._head.size(), " vis ", g.player._head[0].is_visible_in_tree(), " at ", g.player._head[0].global_position, " dir ", -g.player._head[0].global_basis.z, " car ", g.player.global_position, " cull ", g.player._head[0].light_cull_mask)
	for on: bool in [true, false]:
		g.player.set_lights(on)
		for k in 20:
			await tree.process_frame
		get_viewport().get_texture().get_image().save_png("res://build/play/night_%s.png" % on)
	tree.quit()
