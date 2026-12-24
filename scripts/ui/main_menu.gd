extends Node3D
## Title screen over a slow drone shot of the real, live city.

const SHOTS := [[Vector3(-12, 7, 12), Vector3(60, 9, -4), Vector3(150, 6, 0)], [Vector3(60, 24, 46), Vector3(150, 20, 40), Vector3(178, 5, 0)], [Vector3(-140, 5, 99), Vector3(-60, 6, 100), Vector3(20, 3, 102)], [Vector3(-330, 16, 10), Vector3(-280, 13, 60), Vector3(-350, 2, 120)]]

var _cam: Camera3D
var _t := 0.0
var _side: VBoxContainer
var _content: Control
var _loading: ColorRect
var _pages := {}
var _preview: Node3D
var _play: Button


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(root)
	_loading = ColorRect.new()
	_loading.color = Ui.INK
	_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	var ll := Ui.label("Building Hubballi, 2070 ...", 28, Ui.TEXT, 600)
	ll.set_anchors_preset(Control.PRESET_FULL_RECT)
	ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ll.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading.add_child(ll)
	if Game.city == null:
		root.add_child(_loading)
		await get_tree().process_frame
		await get_tree().process_frame
	await Game.attach_city(self, Game.web)
	_cam = Camera3D.new()
	_cam.fov = 58
	_cam.far = 1400
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam)
	_cam.current = true
	_build(root)
	Sfx.loop("city", self, -22.0)
	if _loading.get_parent():
		root.move_child(_loading, -1)
		for k in 10:
			await get_tree().process_frame
			if not is_inside_tree():   # already left the menu
				return
		if Game.web:
			JavaScriptBridge.eval("window.gameReady && gameReady()")
		var tw := create_tween()
		tw.tween_property(_loading, "modulate:a", 0.0, 0.5)
		tw.tween_callback(_loading.queue_free)
	else:
		_loading.free()


func _build(root: Control) -> void:
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(Ui.INK.r, Ui.INK.g, Ui.INK.b, 0.95), Color(Ui.INK.r, Ui.INK.g, Ui.INK.b, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	shade.texture = gt
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 860
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	_side = VBoxContainer.new()
	_side.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_side.offset_left = 76
	_side.offset_right = 436
	_side.offset_top = 70
	_side.offset_bottom = -50
	_side.add_theme_constant_override("separation", 10)
	root.add_child(_side)
	_side.add_child(Ui.kannada(0, Ui.TITLE_KN, 26, Ui.CYAN))
	var t := Ui.label("INDIA 2070", 84, Ui.TEXT, 700)
	t.add_theme_constant_override("line_spacing", -10)
	_side.add_child(t)
	_side.add_child(Ui.label("The cars fly. The flyover is still under construction.", 19, Ui.MUTED))
	var sp := Control.new()
	sp.custom_minimum_size.y = 26
	_side.add_child(sp)
	_play = Ui.button("PLAY", true, 26)
	_play.pressed.connect(func(): _show("missions"))
	_side.add_child(_play)
	for q: Array in [["VEHICLE SELECT", "vehicles"], ["SETTINGS", "settings"], ["CONTROLS", "controls"]]:
		var b := Ui.button(q[0])
		b.pressed.connect(func(): _show(q[1]))
		_side.add_child(b)
	var ex := Ui.button("EXIT")
	ex.pressed.connect(func(): get_tree().quit())
	ex.visible = not Game.web   # a browser tab is closed, not exited
	_side.add_child(ex)
	_content = Control.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_content.offset_left = 520
	_content.offset_top = 70
	_content.offset_right = -60
	_content.offset_bottom = -50
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_content)
	_play.grab_focus.call_deferred()


func _show(id: String) -> void:
	var was: bool = _pages.has(id) and _pages[id].visible
	for k: String in _pages:
		_pages[k].visible = false
	if was:
		return
	if _pages.has(id) and id != "missions":
		_pages[id].visible = true
		return
	if _pages.has(id):
		_pages[id].queue_free()
	var p: Control
	match id:
		"missions": p = _missions()
		"vehicles": p = _vehicles()
		"settings": p = SettingsPanel.new()
		"controls":
			p = Ui.panel(30, 0.92)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 14)
			v.add_child(Ui.label("CONTROLS", 26, Ui.SAFFRON, 700))
			v.add_child(Ui.controls_grid(19))
			p.add_child(v)
	_pages[id] = p
	_content.add_child(p)


func _missions() -> Control:
	var p := Ui.panel(26, 0.90)
	p.custom_minimum_size.x = 700 if Game.web else 660   # the browser font is wider
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(Ui.label("CHOOSE A MISSION", 26, Ui.SAFFRON, 700))
	for i in Missions.LIST.size():
		var m: Dictionary = Missions.LIST[i]
		var b := Ui.button("", false, 22)
		b.custom_minimum_size = Vector2(0, 88)
		var box := VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 20; box.offset_top = 9; box.offset_right = -20
		box.add_theme_constant_override("separation", 1)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", 14)
		h.add_child(Ui.label(m.name, 22, Ui.TEXT, 700))
		h.add_child(Ui.kannada(i + 1, m.kn, 16, Ui.CYAN))
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(gap)
		if Game.best.has(str(i)):
			h.add_child(Ui.label("best %d" % Game.best[str(i)], 16, Ui.SAFFRON, 600))
		box.add_child(h)
		var br := Ui.label(m.brief + ("  Uses the flying EV." if m.vehicle == 1 else ""), 16, Ui.MUTED)
		box.add_child(br)
		b.add_child(box)
		b.pressed.connect(func(): start(i))
		v.add_child(b)
		if i == 0:
			b.grab_focus.call_deferred()
	return p


func start(i: int) -> void:
	Game.mission = i
	Game.change_scene("res://scenes/city.tscn")


func _vehicles() -> Control:
	var p := Ui.panel(26, 0.92)
	p.custom_minimum_size = Vector2(720, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(Ui.label("VEHICLE SELECT", 26, Ui.SAFFRON, 700))
	var sc := SubViewportContainer.new()
	sc.stretch = true
	sc.custom_minimum_size = Vector2(668, 380)
	v.add_child(sc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sc.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.07, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.6, 0.7)
	env.ambient_light_energy = 0.6
	var pano := ProceduralSkyMaterial.new()
	pano.sky_top_color = Color(0.5, 0.6, 0.7)
	pano.sky_horizon_color = Color(0.9, 0.85, 0.8)
	pano.ground_bottom_color = Color(0.05, 0.05, 0.06)
	env.sky = Sky.new()
	env.sky.sky_material = pano
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.8
	sun.shadow_enabled = true
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 34
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.5, 8.6), Vector3(0, 0.65, 0))
	_preview = Node3D.new()
	vp.add_child(_preview)
	var name_l := Ui.label("", 28, Ui.TEXT, 700)
	var desc := Ui.label("", 17, Ui.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name_l)
	v.add_child(desc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	var tabs: Array[Button] = []
	var pick := func(i: int) -> void:
		Game.vehicle = i
		for j in tabs.size():
			(tabs[j].get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Ui.SAFFRON if j == i else Color(1, 1, 1, 0.06)
			(tabs[j].get_theme_stylebox("hover") as StyleBoxFlat).bg_color = Ui.SAFFRON.lightened(0.18) if j == i else Color(1, 1, 1, 0.15)
			for c: String in ["font_color", "font_hover_color", "font_focus_color"]:
				tabs[j].add_theme_color_override(c, Ui.INK if j == i else Ui.TEXT)
		for c in _preview.get_children():
			c.queue_free()
		var mb := MeshBuilder.new()
		mb.cyl("matte", Vector3(0, -0.12, 0), Vector3(0, -0.02, 0), 3.3, 3.2, 48, Color(0.10, 0.12, 0.14))
		mb.cyl("neon", Vector3(0, -0.03, 0), Vector3(0, 0.0, 0), 3.22, 3.22, 48, Ui.CYAN if i == 1 else Ui.SAFFRON, false)
		if i == 0:
			VehicleModels.car(mb, Color(0.015, 0.17, 0.22), "suv")
		else:
			var info := VehicleModels.flyer(mb, Color(0.80, 0.84, 0.88))
			for w: Vector3 in info.wheels:
				VehicleModels.wheel(mb, w, info.radius, 0.20, true, true)
		mb.instance(_preview)
		name_l.text = ["Malnad 4x", "Vayu EV"][i]
		desc.text = ["Petrol SUV with long-travel suspension. Soaks up potholes and shrugs off village roads.", "Electric coupe that folds its wheels into lift rings and flies. Watch the battery. Flight works in Namma Skyway and Free Roam."][i]
	for i in 2:
		var b := Ui.button(["MALNAD 4x", "VAYU EV"][i], false, 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(func(): pick.call(i))
		h.add_child(b)
		tabs.append(b)
	pick.call(Game.vehicle)
	return p


func _process(dt: float) -> void:
	if _cam == null:
		return
	_t += dt
	var leg := 16.0
	var s: Array = SHOTS[int(_t / leg) % SHOTS.size()]
	var k := fmod(_t, leg) / leg
	_cam.look_at_from_position((s[0] as Vector3).lerp(s[1], smoothstep(-0.2, 1.2, k)), s[2])
	if is_instance_valid(_preview):
		_preview.rotation.y = _t * 0.45 + 2.4


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("pause"):
		for k: String in _pages:
			_pages[k].visible = false
		_play.grab_focus()
