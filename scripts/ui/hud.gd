class_name Hud
extends CanvasLayer
## In-game interface: objective, timer, score, map, gauges, toasts, controls and results.

var game: GameScene
var _root: Control
var _title: Label
var _obj: Label
var _dist: Label
var _time: Label
var _score: Label
var _street: Label
var _count: Label
var _health: ProgressBar
var _toasts: VBoxContainer
var _help: PanelContainer
var _hint: Label
var _help_t := 9.0
var _fps: Label


func setup(g: GameScene) -> void:
	game = g
	layer = 5
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	# mission card, top left
	var card := Ui.panel(16, 0.80)
	card.position = Vector2(26, 24)
	card.custom_minimum_size = Vector2(340, 0)
	_root.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	card.add_child(v)
	_title = Ui.label(g.mission.data.name, 16, Ui.SAFFRON, 600)
	_obj = Ui.label("", 22, Ui.TEXT, 600)
	_dist = Ui.label("", 16, Ui.MUTED)
	v.add_child(_title); v.add_child(_obj); v.add_child(_dist)
	_health = ProgressBar.new()
	_health.custom_minimum_size = Vector2(0, 14)
	_health.show_percentage = false
	_health.add_theme_stylebox_override("background", Ui.box(Color(1, 1, 1, 0.12), 3))
	_health.add_theme_stylebox_override("fill", Ui.box(Color(0.35, 1.0, 0.6), 3))
	_health.visible = g.mission.data.kind == "health"
	v.add_child(_health)
	# timer and score, top right
	var tr := Ui.panel(16, 0.80)
	tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tr.offset_right = -26
	tr.offset_top = 24
	_root.add_child(tr)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	tr.add_child(h)
	for q: String in ["TIME", "SCORE"]:
		var b := VBoxContainer.new()
		b.add_theme_constant_override("separation", -4)
		b.custom_minimum_size.x = 92
		b.add_child(Ui.label(q, 14, Ui.MUTED, 600))
		var l := Ui.label("0", 32, Ui.TEXT, 700)
		b.add_child(l)
		h.add_child(b)
		if q == "TIME":
			_time = l
		else:
			_score = l
	# map, bottom left
	var map := Minimap.new()
	map.game = g
	map.custom_minimum_size = Vector2(250, 210)
	map.size = Vector2(250, 210)
	map.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE)
	map.offset_left = 26; map.offset_right = 276; map.offset_bottom = -54; map.offset_top = -264
	_root.add_child(map)
	_street = Ui.label("", 17, Ui.TEXT, 600)
	_street.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_street.offset_left = 26; _street.offset_top = -48; _street.offset_right = 400; _street.offset_bottom = -20
	_street.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_root.add_child(_street)
	var ga := Gauge.new()
	ga.player = g.player
	ga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ga.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ga.offset_left = -540; ga.offset_top = -260; ga.offset_right = -10; ga.offset_bottom = -4
	_root.add_child(ga)
	_toasts = VBoxContainer.new()
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toasts.offset_left = -300; _toasts.offset_right = 300; _toasts.offset_top = 104
	_root.add_child(_toasts)
	_count = Ui.label("3", 150, Ui.TEXT, 700)
	_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_count.offset_bottom = -160
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_count.add_theme_constant_override("outline_size", 14)
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_count)
	# controls card
	_help = Ui.panel(20, 0.84)
	_help.position = Vector2(26, 160)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 10)
	hv.add_child(Ui.label("CONTROLS", 16, Ui.SAFFRON, 600))
	hv.add_child(Ui.controls_grid(16))
	_help.add_child(hv)
	_root.add_child(_help)
	_hint = Ui.label("TAB  controls", 14, Color(1, 1, 1, 0.65))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.offset_left = 290; _hint.offset_top = -46; _hint.offset_bottom = -22; _hint.offset_right = 460
	_root.add_child(_hint)
	_fps = Ui.label("", 13, Color(1, 1, 1, 0.5))
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.offset_left = -90; _fps.offset_top = 3; _fps.offset_right = -26
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_fps)
	g.mission.toast.connect(toast)
	if g.player is FlyingCar:
		(g.player as FlyingCar).message.connect(func(t: String): toast(t, Ui.CYAN))


func toast(text: String, col: Color) -> void:
	while _toasts.get_child_count() > 3:
		var o := _toasts.get_child(0)
		_toasts.remove_child(o)
		o.queue_free()
	var l := Ui.label(text, 27, col, 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 8)
	_toasts.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("controls"):
		_help.visible = not _help.visible
		_help_t = INF if _help.visible else 0.0


func _process(dt: float) -> void:
	if game == null:
		return
	var m := game.mission
	_help_t -= dt
	if _help_t <= 0.0 and _help.visible:
		_help.visible = false
	_obj.text = m.objective()
	var d := m.distance_left()
	_dist.text = "%d m to go" % roundi(d) if d > 0.0 else m.data.kn
	var t: float = m.limit - m.elapsed if m.limit > 0.0 else m.elapsed
	_time.text = Ui.clock(ceilf(maxf(t, 0.0)) if m.limit > 0.0 else t)
	var tc := Color(1, 0.35, 0.28) if m.limit > 0.0 and t < 15.0 else Ui.TEXT
	if _time.get_theme_color("font_color") != tc:
		_time.add_theme_color_override("font_color", tc)
	_score.text = str(m.score)
	_health.value = m.health
	var hc := Color(1, 0.3, 0.2).lerp(Color(0.35, 1.0, 0.6), m.health / 100.0)
	var fill := _health.get_theme_stylebox("fill") as StyleBoxFlat
	if fill.bg_color != hc:
		fill.bg_color = hc
	_count.visible = m.countdown > 0.0
	_count.text = str(ceili(m.countdown))
	_fps.text = "%d fps" % Engine.get_frames_per_second()
	var p := game.player.global_position
	var r: Dictionary = game.city.net.nearest(Vector2(p.x, p.z), 2)
	_street.text = "Hubballi Skyway" if p.y > 12.0 else (r.edge.name if not r.is_empty() and r.dist < r.edge.hw + 5.0 else "Off road")


func show_result(r: Dictionary) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(cc)
	var p := Ui.panel(34, 0.95)
	p.custom_minimum_size.x = 520
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(Ui.label(r.title, 40, Ui.SAFFRON if r.win else Color(1, 0.4, 0.33), 700))
	v.add_child(Ui.label(game.mission.data.name, 19, Ui.MUTED))
	if r.win:
		var st := StarRow.new()
		st.n = r.stars
		v.add_child(st)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 60)
	g.add_theme_constant_override("v_separation", 6)
	var c: Dictionary = r.counts
	for q: Array in [["Final score", str(r.score) + ("   new best" if r.best else "")], ["Time taken", Ui.clock(r.time)], ["Time bonus", "+%d" % r.bonus], ["Potholes hit / dodged", "%d / %d" % [c.holes, c.dodged]], ["Crashes", str(c.crashes)], ["Challans", str(c.challans)], ["Pedhas found", "%d / %d" % [c.pedhas, game.mission.pedha_total]]]:
		g.add_child(Ui.label(q[0], 19, Ui.MUTED))
		g.add_child(Ui.label(q[1], 19, Ui.TEXT, 600))
	v.add_child(g)
	var sp := Control.new()
	sp.custom_minimum_size.y = 6
	v.add_child(sp)
	var re := Ui.button("REPLAY", not r.win)
	re.pressed.connect(game.restart)
	if r.win:
		var nx := Ui.button("NEXT MISSION", true)
		nx.pressed.connect(game.next_mission)
		v.add_child(nx)
		nx.grab_focus.call_deferred()
	else:
		re.grab_focus.call_deferred()
	v.add_child(re)
	var mm := Ui.button("MAIN MENU")
	mm.pressed.connect(func(): Game.change_scene("res://scenes/main_menu.tscn"))
	v.add_child(mm)


class StarRow extends Control:
	var n := 0
	func _ready() -> void:
		custom_minimum_size = Vector2(170, 50)
	func _draw() -> void:
		for k in 3:
			var c := Vector2(26 + k * 56, 25)
			var pts := PackedVector2Array()
			for j in 10:
				pts.append(c + Vector2.from_angle(-PI / 2 + TAU * j / 10.0) * (24.0 if j % 2 == 0 else 10.5))
			draw_colored_polygon(pts, Color(1.0, 0.72, 0.2) if k < n else Color(1, 1, 1, 0.13))
