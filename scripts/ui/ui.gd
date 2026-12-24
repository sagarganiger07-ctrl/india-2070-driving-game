class_name Ui
extends RefCounted
## Shared look: dark glass panels, saffron for action, cyan for guidance.

const SAFFRON := Color(1.0, 0.55, 0.13)
const CYAN := Color(0.26, 0.85, 1.0)
const TITLE_KN := "ಭಾರತ ೨೦೭೦"
const INK := Color(0.030, 0.040, 0.055)
const TEXT := Color(0.95, 0.96, 0.97)
const MUTED := Color(0.64, 0.69, 0.74)

static var _f := {}


static func font(weight := 500, condensed := true) -> Font:
	var k := "%d%s" % [weight, condensed]
	if not _f.has(k) and Game.web:   # no system fonts in a browser: narrow the built-in one
		var v := FontVariation.new()
		v.base_font = ThemeDB.fallback_font
		v.variation_transform = Transform2D(Vector2(0.86, 0), Vector2(0, 1), Vector2.ZERO)
		v.variation_embolden = (weight - 600) / 300.0
		_f[k] = v
	if not _f.has(k):
		var f := SystemFont.new()
		var names := ["Bahnschrift", "Segoe UI", "Nirmala UI", "Noto Sans", "Noto Sans Kannada", "sans-serif"]
		f.font_names = PackedStringArray(names if condensed else ["Nirmala UI", "Noto Sans Kannada", "Segoe UI", "sans-serif"])
		f.font_weight = weight
		_f[k] = f
	return _f[k]


static func label(text: String, size: int, col := TEXT, weight := 500, condensed := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight, condensed))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


## Kannada title `i` (0 = game title, then one per mission); a baked picture in the browser.
static func kannada(i: int, text: String, size: int, col: Color) -> Control:
	if not Game.web:
		return label(text, size, col, 600, false)
	var t := TextureRect.new()
	t.texture = load("res://textures/kn_%d.png" % i)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.modulate = col
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.custom_minimum_size = t.texture.get_size() * (size / (52.0 if i == 0 else 40.0))
	return t


static func box(bg: Color, radius := 6, border := Color.TRANSPARENT, bw := 0, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_content_margin_all(pad)
	return s


static func button(text: String, primary := false, size := 22) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", font(600))
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, size * 2.3)
	var base := SAFFRON if primary else Color(1, 1, 1, 0.06)
	var n := box(base, 5, Color.TRANSPARENT, 0, 0)
	n.content_margin_left = 20
	n.content_margin_right = 20
	var h := n.duplicate()
	h.bg_color = SAFFRON.lightened(0.18) if primary else Color(1, 1, 1, 0.15)
	h.border_color = CYAN
	h.border_width_left = 3
	var p := n.duplicate()
	p.bg_color = base.darkened(0.2)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("focus", h)
	b.add_theme_stylebox_override("pressed", p)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, INK if primary else TEXT)
	b.pressed.connect(func(): Sfx.play("click", -3.0))
	return b


static func panel(pad := 24, alpha := 0.86) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(INK.r, INK.g, INK.b, alpha), 8, Color(1, 1, 1, 0.08), 1, pad))
	return p


static func clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


const CONTROLS := [["W / S", "Accelerate / brake, reverse"], ["A / D", "Steer"], ["SPACE", "Handbrake"], ["C", "Camera"], ["H", "Headlights"], ["G", "Horn (moves cows)"],
	["R", "Reset to road"], ["ESC or P", "Pause"], ["F", "EV: take off / auto-land"], ["SPACE / SHIFT", "EV: climb / descend"], ["A / D,  Q / E", "EV: slide, turn"], ["B", "EV: boost"]]


static func controls_grid(size := 17) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 7)
	for c: Array in CONTROLS:
		g.add_child(label(c[0], size, CYAN, 600))
		g.add_child(label(c[1], size, TEXT))
	return g
