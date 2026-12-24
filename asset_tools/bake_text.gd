extends Node
## Browsers cannot reach Windows fonts, so the Kannada signs and titles are baked to images here.
## Run: Godot --path . --windowed res://asset_tools/bake_text.tscn -- --bake


func _ready() -> void:
	var atlas := SignAtlas.new()
	add_child(atlas)
	await atlas.render()
	atlas.image.save_png("res://textures/signs.png")
	var lines := [Ui.TITLE_KN]
	for m: Dictionary in Missions.LIST:
		lines.append(m.kn)
	for i in lines.size():
		var size := 52 if i == 0 else 40
		var f := Ui.font(600, false)
		var vp := SubViewport.new()
		vp.transparent_bg = true
		vp.size = Vector2i(f.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size) + Vector2(4, 0))
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var l := Ui.label(lines[i], size, Color.WHITE, 600, false)
		vp.add_child(l)
		for k in 3:
			await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://textures/kn_%d.png" % i)
	get_tree().quit()
