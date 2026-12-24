class_name SignAtlas
extends Node
## Renders bilingual Kannada/English sign boards into one texture at start-up,
## using whichever Kannada-capable system font is installed (Nirmala UI on Windows).

const COLS := 4
const ROWS := 9
const CELL := Vector2i(512, 128)

enum S { KIRANA, GIRMIT, PEDHA, MOBILE, MEDICAL, UDUPI, SAREES, ELECTRICAL, CHAI, BOOKS, PUNCTURE,
	JEWEL, BAKERY, COMPUTER, HARDWARE, SALOON, HUBBALLI, WORK, SLOW, MARKET, VILLAGE, FLYOVER, AIR,
	SKYWAY, EV, HORN_OK, BUS, SPEED, POTHOLE, TEMPLE, PLATE, SCHOOL, STATION_WAY, LAKE, BLOW, PLATE2 }
const SHOPS := 16

var image: Image

# Kannada line, English line, background, text colour
const DATA := [
	["ಸಿದ್ಧಾರೂಢ ಕಿರಾಣಿ ಅಂಗಡಿ", "SIDDHAROODHA KIRANA STORES", "b3201c", "ffe04a"],
	["ಗಿರ್ಮಿಟ್ ಮಿರ್ಚಿ ಸೆಂಟರ್", "GIRMIT - MIRCHI CENTRE", "f0b414", "8a1010"],
	["ಧಾರವಾಡ ಪೇಡಾ", "ORIGINAL DHARWAD PEDHA", "5a2412", "ffdf9a"],
	["ಮೊಬೈಲ್ ರಿಪೇರಿ", "SRI GANESH MOBILES - RECHARGE", "1450a8", "ffffff"],
	["ಔಷಧಿ ಅಂಗಡಿ", "MEDICALS  24 x 7", "f4f6f4", "0a8a3c"],
	["ಉಡುಪಿ ಹೋಟೆಲ್", "HOTEL UDUPI - PURE VEG", "0d7a3a", "ffffff"],
	["ಲಕ್ಷ್ಮೀ ಸೀರೆ ಮಂದಿರ", "LAKSHMI SAREE MANDIR", "8c1458", "ffe28a"],
	["ಎಲೆಕ್ಟ್ರಿಕಲ್ಸ್", "ELECTRICALS & MOTORS", "f2f2ea", "b01818"],
	["ಚಹಾ ಅಂಗಡಿ", "CHAI POINT  -  Rs 200 CUTTING", "3a2010", "ffb84a"],
	["ಪುಸ್ತಕ ಮಳಿಗೆ", "BOOK STALL - XEROX", "144a8c", "ffe24a"],
	["ಪಂಕ್ಚರ್ ಅಂಗಡಿ", "TYRE PUNCTURE - AIR", "f0d020", "101010"],
	["ಚಿನ್ನ ಬೆಳ್ಳಿ ಆಭರಣ", "RENUKA JEWELLERS", "4a0c1c", "f4cc60"],
	["ಅಯ್ಯಂಗಾರ್ ಬೇಕರಿ", "IYENGAR BAKERY & SWEETS", "d8501a", "ffffff"],
	["ಕಂಪ್ಯೂಟರ್ ತರಬೇತಿ", "A.I. & COMPUTER CLASSES", "20206a", "8af0ff"],
	["ಸಿಮೆಂಟ್ ಮತ್ತು ಸ್ಟೀಲ್", "CEMENT - STEEL - PAINTS", "5c6066", "ffffff"],
	["ಸಲೂನ್", "NEW STYLE GENTS SALOON", "18181c", "ff5a5a"],
	["ಹುಬ್ಬಳ್ಳಿ   हुब्बल्ली", "HUBBALLI", "f7d117", "101010"],
	["ಕಾಮಗಾರಿ ನಡೆಯುತ್ತಿದೆ", "WORK IN PROGRESS", "f08a10", "101010"],
	["ನಿಧಾನವಾಗಿ ಚಲಿಸಿ", "GO SLOW - DIVERSION AHEAD", "f5c518", "101010"],
	["ಮಾರುಕಟ್ಟೆ", "DURGADBAIL MARKET", "0b6b3a", "ffffff"],
	["ಹಳ್ಳಿ ರಸ್ತೆ", "VILLAGE ROAD", "0b6b3a", "ffffff"],
	["ಫ್ಲೈಓವರ್ ಪೂರ್ಣ: 2031 2045 2070", "FLYOVER READY BY: 2095 (PAKKA)", "1c4e9c", "ffffff"],
	["ಭಾರತ 2070", "INDIA AIR MOBILITY", "00141c", "4af0ff"],
	["ನಮ್ಮ ಸ್ಕೈವೇ", "NAMMA SKYWAY - FLY LOCAL", "140420", "ff6ae0"],
	["ಇ.ವಿ. ಚಾರ್ಜಿಂಗ್", "SOLAR EV CHARGE HUB", "042018", "5affa0"],
	["ಹಾರ್ನ್ ಓಕೆ ಪ್ಲೀಸ್", "HORN  OK  PLEASE", "f2b010", "b01010"],
	["ಹುಬ್ಬಳ್ಳಿ - ಧಾರವಾಡ", "HUBBALLI - DHARWAD  201", "101010", "ffb020"],
	["ವೇಗ ಮಿತಿ", "SPEED LIMIT 50", "f4f4f4", "c01010"],
	["ಗುಂಡಿಗಳಿವೆ ಎಚ್ಚರಿಕೆ", "POTHOLES AHEAD - BEST OF LUCK", "f5c518", "101010"],
	["ಶ್ರೀ ಈಶ್ವರ ದೇವಸ್ಥಾನ", "SHRI ESHWARA TEMPLE", "c84a10", "ffe9a0"],
	["", "KA 63 IN 2070", "f4f4f4", "101010"],
	["ಶಾಲಾ ವಲಯ", "SCHOOL ZONE", "f5c518", "101010"],
	["ರೈಲು ನಿಲ್ದಾಣ", "RAILWAY STATION", "0b6b3a", "ffffff"],
	["ಉಣಕಲ್ ಕೆರೆ", "UNKAL LAKE", "0b6b3a", "ffffff"],
	["ಶಬ್ದ ಮಾಡಿ", "BLOW HORN", "183a8a", "ffe24a"],
	["", "KA 63 EV 0007", "0d7a3a", "ffffff"],
]


static func font(weight := 700) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Nirmala UI", "Noto Sans Kannada", "Tunga", "Segoe UI", "sans-serif"])
	f.font_weight = weight
	return f


static func rect(i: int) -> Rect2:
	var m := 0.002
	return Rect2(float(i % COLS) / COLS + m, float(i / COLS) / ROWS + m, 1.0 / COLS - 2 * m, 1.0 / ROWS - 2 * m)


## Adds a sign quad facing local +Z, centred on `ctr`.
static func put(mb: MeshBuilder, i: int, ctr: Vector3, w: float, h: float, mat := "sign", rot := Basis.IDENTITY) -> void:
	var r := rect(i)
	var x := rot * Vector3(w * 0.5, 0, 0)
	var y := rot * Vector3(0, h * 0.5, 0)
	mb.quad(mat, ctr - x - y, ctr + x - y, ctr + x + y, ctr - x + y, Color.WHITE, r.position, r.end)


func render() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if Game.web:
		_use(load("res://textures/signs.png"))
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL.x * COLS, CELL.y * ROWS)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.disable_3d = true
	add_child(vp)
	var f := font()
	for i in DATA.size():
		var d: Array = DATA[i]
		var bg := ColorRect.new()
		bg.color = Color(d[2])
		bg.position = Vector2(i % COLS, i / COLS) * Vector2(CELL)
		bg.size = CELL
		vp.add_child(bg)
		var rim := ReferenceRect.new()
		rim.editor_only = false
		rim.border_color = Color(d[3])
		rim.border_width = 3.0
		rim.position = Vector2(7, 7)
		rim.size = Vector2(CELL) - Vector2(14, 14)
		bg.add_child(rim)
		var single: bool = d[0] == ""
		if not single:
			_label(bg, d[0], f, Color(d[3]), 8, 66, 46)
		_label(bg, d[1], f, Color(d[3]), 14 if single else 72, 100 if single else 46, 66 if single else 27)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	image = vp.get_texture().get_image()
	image.generate_mipmaps()
	_use(ImageTexture.create_from_image(image))
	vp.queue_free()


func _use(tex: Texture2D) -> void:
	(Mats.get_mat("sign") as ShaderMaterial).set_shader_parameter("atlas", tex)
	(Mats.get_mat("holo") as ShaderMaterial).set_shader_parameter("atlas", tex)


func _label(p: Control, text: String, f: Font, col: Color, y: float, h: float, size: int) -> void:
	while size > 14 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > CELL.x - 34:
		size -= 1
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(CELL.x, h)
	p.add_child(l)
