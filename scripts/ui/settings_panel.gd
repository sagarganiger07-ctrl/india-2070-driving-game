class_name SettingsPanel
extends PanelContainer
## Time of day, quality, volume, traffic and window mode.


func _ready() -> void:
	add_theme_stylebox_override("panel", Ui.box(Color(Ui.INK.r, Ui.INK.g, Ui.INK.b, 0.94), 8, Color(1, 1, 1, 0.08), 1, 30))
	custom_minimum_size.x = 460
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	v.add_child(Ui.label("SETTINGS", 26, Ui.SAFFRON, 700))
	_choice(v, "Time and weather", Game.TIMES, Game.time_of_day, func(i: int): Game.time_of_day = i)
	_choice(v, "Graphics quality", Game.QUALITIES, Game.quality, func(i: int): Game.quality = i)
	_choice(v, "Display", ["Fullscreen", "Window"], 0 if Game.fullscreen else 1, func(i: int): Game.fullscreen = i == 0)
	_slider(v, "Volume", Game.volume, 0.0, 1.0, 0.05, func(x: float): Game.volume = x)
	_slider(v, "Traffic (applies on restart)", Game.traffic_count, 0, 45, 1, func(x: float): Game.traffic_count = int(x))


func _choice(v: VBoxContainer, title: String, opts: Array, cur: int, fn: Callable) -> void:
	v.add_child(Ui.label(title, 17, Ui.MUTED))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	var bs: Array[Button] = []
	for i in opts.size():
		var b := Ui.button(opts[i], i == cur, 16)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
		bs.append(b)
		b.pressed.connect(func():
			fn.call(i)
			Game.apply_settings()
			Game.save_settings()
			for j in bs.size():
				var on: bool = j == i
				(bs[j].get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Ui.SAFFRON if on else Color(1, 1, 1, 0.06)
				for c: String in ["font_color", "font_hover_color", "font_focus_color"]:
					bs[j].add_theme_color_override(c, Ui.INK if on else Ui.TEXT)
				for st: String in ["hover", "focus"]:
					(bs[j].get_theme_stylebox(st) as StyleBoxFlat).bg_color = Ui.SAFFRON.lightened(0.18) if on else Color(1, 1, 1, 0.15))


func _slider(v: VBoxContainer, title: String, val: float, lo: float, hi: float, step: float, fn: Callable) -> void:
	v.add_child(Ui.label(title, 17, Ui.MUTED))
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = val
	s.custom_minimum_size.y = 26
	s.add_theme_stylebox_override("slider", Ui.box(Color(1, 1, 1, 0.14), 3, Color.TRANSPARENT, 0, 3))
	s.add_theme_stylebox_override("grabber_area", Ui.box(Ui.SAFFRON, 3, Color.TRANSPARENT, 0, 3))
	s.add_theme_stylebox_override("grabber_area_highlight", Ui.box(Ui.SAFFRON, 3, Color.TRANSPARENT, 0, 3))
	s.value_changed.connect(func(x: float):
		fn.call(x)
		Game.apply_settings())
	s.drag_ended.connect(func(_c: bool): Game.save_settings())
	v.add_child(s)
