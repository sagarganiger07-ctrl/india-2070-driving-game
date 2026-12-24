class_name BuildingBuilder
extends RefCounted
## Lines every street with Indian shop-houses, homes, flats, village houses and a few 2070 towers.

const PAINTS := [Color(0.93, 0.86, 0.68), Color(0.90, 0.70, 0.52), Color(0.68, 0.82, 0.78), Color(0.92, 0.78, 0.80), Color(0.74, 0.80, 0.90),
	Color(0.94, 0.92, 0.86), Color(0.80, 0.86, 0.62), Color(0.95, 0.80, 0.42), Color(0.82, 0.60, 0.50), Color(0.62, 0.74, 0.84), Color(0.88, 0.62, 0.62), Color(0.78, 0.72, 0.86)]
const SHUTTERS := [Color(0.16, 0.36, 0.56), Color(0.45, 0.47, 0.48), Color(0.14, 0.42, 0.30), Color(0.55, 0.20, 0.14), Color(0.62, 0.55, 0.35)]
const FH := 3.1

var c: Node3D
var mb: MeshBuilder
var rng: RandomNumberGenerator
var sign_i := 0
var count := 0


func _init(city: Node3D) -> void:
	c = city; rng = city.rng


func build() -> void:
	var order: Array = c.net.edges.duplicate()
	var rank := {"main": 0, "market": 1, "station": 2, "res": 3, "outer": 4, "site": 5, "village": 6, "ring": 9}
	order.sort_custom(func(a, b): return rank[a.zone] * 100 + a.id < rank[b.zone] * 100 + b.id)
	for e: RoadNet.Edge in order:
		if e.zone != "ring":
			for side: float in [1.0, -1.0]:
				_line(e, side)
	_infill()
	c.stats["buildings"] = count


func _line(e: RoadNet.Edge, side: float) -> void:
	var s := 4.0
	while s < e.length - 4.0:
		var w := 9.0
		var d := 10.0
		var gap := 0.4
		var set := (3.9 if c.has_walk(e) else 2.0)
		var skip := 0.05
		match e.zone:
			"main": w = rng.randf_range(10, 17); d = rng.randf_range(12, 16); skip = 0.04
			"market": w = rng.randf_range(6.5, 11); d = rng.randf_range(8, 12); gap = 0.1; skip = 0.03
			"station": w = rng.randf_range(8, 13); d = rng.randf_range(9, 13); skip = 0.12
			"res": w = rng.randf_range(8, 12); d = rng.randf_range(8, 11); gap = rng.randf_range(0.8, 2.5); set += 1.6; skip = 0.10
			"outer": w = rng.randf_range(10, 16); d = rng.randf_range(10, 14); gap = rng.randf_range(2, 9); skip = 0.35
			"site": w = rng.randf_range(10, 15); d = rng.randf_range(9, 12); set = 9.0; gap = rng.randf_range(1, 5); skip = 0.15
			"village": w = rng.randf_range(6, 9); d = rng.randf_range(6, 8); gap = rng.randf_range(5, 22); set = rng.randf_range(3, 7); skip = 0.4
		if rng.randf() > skip:
			var p: Vector2 = c.net.at(e, s + w * 0.5)
			var l := RoadNet.left(c.net.dir(e, s + w * 0.5)) * side
			var xf: Transform3D = c.pose(p + l * (e.hw + set + d * 0.5), -l)
			while d > 6.0 and not c.is_free(xf, w, d):
				d -= 1.5
				xf = c.pose(p + l * (e.hw + set + d * 0.5), -l)
			if c.is_free(xf, w, d):
				c.occupy(xf, w, d)
				_make(e.zone, xf, w - 0.1, d)
				s += w + gap
				continue
		s += 3.0


## Second-row houses fill the blocks behind the street fronts.
func _infill() -> void:
	for gx in range(-165, 66, 7):
		for gz in range(-205, 206, 7):
			if rng.randf() < 0.22:
				continue
			var p := Vector2(gx, gz) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
			var near: Dictionary = c.net.nearest(p, 4)
			if near.is_empty():
				continue
			var face: Vector2 = (near.pos - p).normalized()
			face = Vector2(signf(face.x), 0) if absf(face.x) > absf(face.y) else Vector2(0, signf(face.y))
			var w := rng.randf_range(8, 12)
			var d := rng.randf_range(8, 11)
			var xf: Transform3D = c.pose(p, face)
			if c.is_free(xf, w + 1.5, d + 1.5):
				c.occupy(xf, w, d)
				_make("res", xf, w, d)


func _make(zone: String, xf: Transform3D, w: float, d: float) -> void:
	count += 1
	mb = c.mb_at(xf.origin)
	mb.xf = xf
	var floors := 2
	match zone:
		"main": floors = rng.randi_range(3, 5)
		"market": floors = rng.randi_range(1, 3)
		"res": floors = rng.randi_range(1, 3) if rng.randf() < 0.75 else rng.randi_range(4, 5)
		"outer", "station", "site": floors = rng.randi_range(1, 4)
	if zone == "village":
		_village(w, d)
	elif zone == "main" and w > 13.0 and rng.randf() < 0.45:
		_tower(w, d, rng.randi_range(6, 10))
	else:
		_house(w, d, floors, zone in ["main", "market", "station"] or (zone in ["outer", "site"] and rng.randf() < 0.55), zone)
	mb.xf = Transform3D.IDENTITY


func col() -> Color:
	var p: Color = PAINTS[rng.randi() % PAINTS.size()]
	var g := p.get_luminance()
	return p.lerp(Color(g, g * 0.97, g * 0.90), rng.randf_range(0.15, 0.6)) * rng.randf_range(0.74, 0.92)


func _win(x: float, y: float, z: float, w: float, h: float, side := 0.0, chajja := true) -> void:
	var id := Color(rng.randf(), rng.randf(), rng.randf(), 1.0)
	var o := Basis(Vector3.UP, side * PI / 2)
	var p := Vector3(x, y, z)
	mb.box("window", p, Vector3(w, h, 0.10), id, o)
	mb.box("plaster", p + Vector3(0, -h * 0.5 - 0.05, 0), Vector3(w + 0.2, 0.09, 0.26), Color(0.9, 0.88, 0.82), o)
	if chajja:
		mb.box("plaster", p + Vector3(0, h * 0.5 + 0.16, 0) + o * Vector3(0, 0, 0.26), Vector3(w + 0.4, 0.08, 0.56), Color(0.88, 0.85, 0.78), o, true)


func _roof_clutter(w: float, d: float, y: float, paint: Color, solar: float) -> void:
	for q: Array in [[Vector3(0, y + 0.42, d * 0.5 - 0.07), Vector3(w, 0.84, 0.14)], [Vector3(0, y + 0.42, -d * 0.5 + 0.07), Vector3(w, 0.84, 0.14)],
			[Vector3(w * 0.5 - 0.07, y + 0.42, 0), Vector3(0.14, 0.84, d)], [Vector3(-w * 0.5 + 0.07, y + 0.42, 0), Vector3(0.14, 0.84, d)]]:
		mb.box("plaster", q[0], q[1], paint * 0.96)
	var sx := 1.0 if rng.randf() < 0.5 else -1.0
	mb.box("plaster", Vector3(sx * (w * 0.5 - 1.7), y + 1.2, -d * 0.5 + 1.9), Vector3(2.8, 2.4, 3.0), paint)
	mb.box("plaster", Vector3(sx * (w * 0.5 - 1.7), y + 2.46, -d * 0.5 + 2.0), Vector3(3.2, 0.12, 3.5), Color(0.8, 0.78, 0.72))
	# black Sintex-style water tank
	var t := Vector3(sx * (w * 0.5 - 1.7), y + 2.5, -d * 0.5 + 1.9)
	mb.cyl("matte", t, t + Vector3(0, 1.05, 0), 0.62, 0.62, 12, Color(0.05, 0.05, 0.055), false)
	mb.cyl("matte", t + Vector3(0, 1.05, 0), t + Vector3(0, 1.32, 0), 0.62, 0.2, 12, Color(0.06, 0.06, 0.065))
	if rng.randf() < solar and w > 7:
		for k in int(w / 3.2):
			mb.box("glass", Vector3(-w * 0.5 + 1.8 + k * 2.2, y + 0.75, d * 0.18), Vector3(2.0, 0.06, 2.4), Color.WHITE, Basis(Vector3.RIGHT, 0.42), true)
			mb.box("metal", Vector3(-w * 0.5 + 1.8 + k * 2.2, y + 0.5, d * 0.18 - 0.7), Vector3(0.06, 1.0, 0.06), VehicleModels.STEEL)
	if rng.randf() < 0.4:   # starter bars for the floor that will be added "next year"
		for k in 4:
			var p := Vector3((-1.0 if k % 2 else 1.0) * (w * 0.5 - 0.3), y + 0.8, (-1.0 if k < 2 else 1.0) * (d * 0.5 - 0.3))
			for j in 4:
				mb.cyl("metal", p + Vector3((j % 2) * 0.14, 0, (j / 2) * 0.14), p + Vector3((j % 2) * 0.18, rng.randf_range(0.7, 1.2), (j / 2) * 0.17), 0.014, 0.014, 3, Color(0.42, 0.2, 0.1), false)
	if rng.randf() < 0.5:   # washing line
		var a := Vector3(-w * 0.4, y + 1.9, d * 0.28)
		var b := Vector3(w * 0.4, y + 1.9, d * 0.28)
		mb.cyl("metal", a - Vector3(0, 1.9, 0), a, 0.025, 0.025, 4, VehicleModels.STEEL)
		mb.cyl("metal", b - Vector3(0, 1.9, 0), b, 0.025, 0.025, 4, VehicleModels.STEEL)
		for k in int(w * 0.7):
			mb.box("matte", Vector3(-w * 0.36 + k * 1.05, y + 1.45, d * 0.28), Vector3(0.7, 0.85, 0.02), Color.from_hsv(rng.randf(), rng.randf_range(0.3, 0.8), 0.85))


func _house(w: float, d: float, floors: int, shops: bool, zone: String) -> void:
	var paint := col()
	var trim := Color(0.93, 0.91, 0.85) if rng.randf() < 0.6 else paint.darkened(0.35)
	var g := 3.4 if shops else FH
	var h := g + (floors - 1) * FH
	mb.box("plaster", Vector3(0, h * 0.5, 0), Vector3(w, h, d), paint)
	c.collide_box(mb.xf, Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	var z := d * 0.5
	if shops:
		_shops(w, z, g, zone)
	else:
		_ground_home(w, z, trim)
	var n := maxi(1, int(w / 3.2))
	var step := w / n
	var bal := rng.randf() < 0.65
	for f in range(1, floors):
		var y := g + (f - 1) * FH
		mb.box("plaster", Vector3(0, y, 0), Vector3(w + 0.18, 0.2, d + 0.18), trim)
		for k in n:
			var x := -w * 0.5 + step * (k + 0.5)
			var is_bal := bal and (k + f) % 2 == 0
			if is_bal:
				mb.box("window", Vector3(x, y + 1.25, z), Vector3(1.1, 2.2, 0.08), Color(rng.randf(), rng.randf(), rng.randf(), 0.4))
				mb.box("plaster", Vector3(x, y + 0.06, z + 0.62), Vector3(step * 0.92, 0.14, 1.25), trim, Basis.IDENTITY, true)
				if rng.randf() < 0.5:
					for j in int(step * 0.92 / 0.16):
						mb.box("metal", Vector3(x - step * 0.46 + 0.08 + j * 0.16, y + 0.58, z + 1.2), Vector3(0.025, 0.9, 0.025), Color(0.15, 0.16, 0.18))
					mb.box("metal", Vector3(x, y + 1.04, z + 1.2), Vector3(step * 0.92, 0.05, 0.05), Color(0.15, 0.16, 0.18))
				else:
					mb.box("plaster", Vector3(x, y + 0.55, z + 1.19), Vector3(step * 0.92, 0.85, 0.09), paint.lightened(0.15))
				for s: float in [-1.0, 1.0]:
					mb.box("plaster", Vector3(x + s * step * 0.45, y + 0.55, z + 0.62), Vector3(0.07, 0.85, 1.2), paint.lightened(0.15))
			else:
				_win(x, y + 1.65, z, minf(1.5, step * 0.55), 1.3)
				if rng.randf() < 0.28:   # AC outdoor unit
					mb.box("plaster", Vector3(x + 0.2, y + 0.55, z + 0.2), Vector3(0.8, 0.52, 0.34), Color(0.88, 0.88, 0.86), Basis.IDENTITY, true)
					mb.cyl("matte", Vector3(x + 0.08, y + 0.55, z + 0.36), Vector3(x + 0.08, y + 0.55, z + 0.385), 0.2, 0.2, 12, Color(0.12, 0.12, 0.12))
		for s: float in [-1.0, 1.0]:
			for k in int(d / 4.5):
				_win(s * w * 0.5, y + 1.65, -d * 0.5 + 2.4 + k * 4.0, 1.1, 1.2, s, false)
	mb.box("plaster", Vector3(0, h + 0.06, 0), Vector3(w + 0.5, 0.16, d + 0.5), trim, Basis.IDENTITY, true)
	mb.cyl("matte", Vector3(w * 0.5 - 0.35, 0, z + 0.07), Vector3(w * 0.5 - 0.35, h, z + 0.07), 0.055, 0.055, 6, Color(0.42, 0.40, 0.36), false)
	_roof_clutter(w, d, h + 0.12, paint, 0.55)


func _shops(w: float, z: float, g: float, zone: String) -> void:
	var n := maxi(1, int(w / 3.7))
	var step := w / n
	for k in n:
		var x := -w * 0.5 + step * (k + 0.5)
		var sw := step - 0.5
		if rng.randf() < 0.68:
			mb.box("matte", Vector3(x, 1.3, z + 0.02), Vector3(sw, 2.5, 0.06), Color(0.075, 0.06, 0.05))
			mb.box("glow", Vector3(x, 2.42, z + 0.07), Vector3(sw * 0.5, 0.05, 0.05), Color(1.0, 0.96, 0.86))
			var hue := rng.randf()
			for r in 3:   # stocked shelves
				mb.box("matte", Vector3(x, 0.62 + r * 0.6, z + 0.10), Vector3(sw * 0.94, 0.04, 0.14), Color(0.42, 0.28, 0.16))
				var gx := -sw * 0.45
				while gx < sw * 0.42:
					var gw := rng.randf_range(0.10, 0.28)
					mb.box("matte", Vector3(x + gx + gw * 0.5, 0.80 + r * 0.6, z + 0.12), Vector3(gw * 0.9, rng.randf_range(0.2, 0.42), 0.12), Color.from_hsv(fposmod(hue + rng.randf_range(-0.18, 0.18), 1.0), rng.randf_range(0.45, 0.9), rng.randf_range(0.5, 0.95)))
					gx += gw
			mb.box("plaster", Vector3(x, 0.45, z + 0.42), Vector3(sw * 0.7, 0.9, 0.45), Color(0.55, 0.36, 0.22))
		else:
			mb.box("shutter", Vector3(x, 1.35, z + 0.03), Vector3(sw, 2.6, 0.07), SHUTTERS[rng.randi() % SHUTTERS.size()])
		var sg := sign_i % SignAtlas.SHOPS
		sign_i += 7
		mb.box("metal", Vector3(x, g - 0.38, z + 0.16), Vector3(sw + 0.3, 0.86, 0.12), Color(0.25, 0.25, 0.26), Basis.IDENTITY, true)
		SignAtlas.put(mb, sg, Vector3(x, g - 0.38, z + 0.225), sw + 0.24, 0.80)
		if rng.randf() < (0.8 if zone == "market" else 0.45):
			var cc := Color.from_hsv(rng.randf(), 0.75, 0.75)
			var m := int(sw / 0.4)
			for j in m:
				var x0 := x - sw * 0.5 + j * sw / m
				var x1 := x0 + sw / m
				var cl := cc if j % 2 == 0 else Color(0.93, 0.92, 0.86)
				mb.quad("matte", Vector3(x0, 2.25, z + 1.5), Vector3(x1, 2.25, z + 1.5), Vector3(x1, 2.62, z + 0.1), Vector3(x0, 2.62, z + 0.1), cl)
				mb.quad("matte", Vector3(x1, 2.24, z + 1.5), Vector3(x0, 2.24, z + 1.5), Vector3(x0, 2.61, z + 0.1), Vector3(x1, 2.61, z + 0.1), cl * 0.7)
				mb.quad("matte", Vector3(x0, 2.10, z + 1.5), Vector3(x1, 2.10, z + 1.5), Vector3(x1, 2.25, z + 1.5), Vector3(x0, 2.25, z + 1.5), cl)
		if rng.randf() < 0.22:   # projecting neon sign, a hint of 2070
			# double-sided board on a bracket over the footpath
			var bc := Vector3(x + sw * 0.5, g + 0.62, z + 0.98)
			var pick := rng.randi() % SignAtlas.SHOPS
			mb.box("metal", bc, Vector3(0.07, 0.56, 1.72), Color(0.12, 0.12, 0.13), Basis.IDENTITY, true)
			for sd: float in [-1.0, 1.0]:
				SignAtlas.put(mb, pick, bc + Vector3(sd * 0.041, 0, 0), 1.62, 0.46, "sign", Basis(Vector3.UP, sd * PI * 0.5))
	mb.box("concrete", Vector3(0, 0.07, z + 0.5), Vector3(w, 0.16, 1.1), Color(0.6, 0.58, 0.54))


func _ground_home(w: float, z: float, trim: Color) -> void:
	var dx := rng.randf_range(-0.2, 0.2) * w
	mb.box("matte", Vector3(dx, 1.1, z + 0.02), Vector3(1.1, 2.2, 0.08), Color(0.32, 0.17, 0.08))
	mb.box("plaster", Vector3(dx, 2.55, z + 0.7), Vector3(2.6, 0.12, 1.5), trim, Basis.IDENTITY, true)
	for s: float in [-1.0, 1.0]:
		mb.cyl("plaster", Vector3(dx + s * 1.15, 0, z + 1.3), Vector3(dx + s * 1.15, 2.5, z + 1.3), 0.09, 0.09, 8, trim)
		if absf(dx + s * w * 0.32) < w * 0.5 - 0.9 and absf(s * w * 0.32) > 1.2:
			_win(dx + s * w * 0.32, 1.55, z, 1.3, 1.2)
	# rangoli at the doorstep
	for k in 8:
		var a := TAU * k / 8.0
		mb.box("mark", Vector3(dx + cos(a) * 0.35, 0.012, z + 1.9 + sin(a) * 0.35), Vector3(0.34, 0.004, 0.05), Color(1, 1, 1) if k % 2 else Color(0.9, 0.3, 0.5), Basis(Vector3.UP, -a))
	# compound wall
	var wc := col()
	for q: Array in [[-w * 0.5, dx - 1.5], [dx + 1.5, w * 0.5]]:
		var ln: float = q[1] - q[0]
		if ln > 0.8:
			mb.box("plaster", Vector3((q[0] + q[1]) * 0.5, 0.55, z + 2.3), Vector3(ln, 1.1, 0.16), wc)
			c.collide_box(mb.xf, Vector3((q[0] + q[1]) * 0.5, 0.55, z + 2.3), Vector3(ln, 1.1, 0.2))
	for s: float in [-1.5, 1.5]:
		mb.box("plaster", Vector3(dx + s, 0.75, z + 2.3), Vector3(0.32, 1.5, 0.32), wc.darkened(0.15))
	if rng.randf() < 0.5:   # tulsi planter
		mb.box("plaster", Vector3(dx + 2.4, 0.4, z + 1.2), Vector3(0.5, 0.8, 0.5), Color(0.85, 0.35, 0.18))
		mb.ball("matte", Vector3(dx + 2.4, 1.05, z + 1.2), Vector3(0.28, 0.35, 0.28), Color(0.14, 0.30, 0.10), 8, 5)


func _village(w: float, d: float) -> void:
	var paint: Color = [Color(0.86, 0.72, 0.52), Color(0.62, 0.76, 0.80), Color(0.90, 0.86, 0.76), Color(0.80, 0.50, 0.34)][rng.randi() % 4]
	var h := 2.7
	mb.box("plaster", Vector3(0, h * 0.5, 0), Vector3(w, h, d), paint)
	mb.box("plaster", Vector3(0, 0.4, 0), Vector3(w + 0.04, 0.8, d + 0.04), Color(0.45, 0.16, 0.10))
	c.collide_box(mb.xf, Vector3(0, 1.8, 0), Vector3(w, 3.6, d))
	# Mangalore-tiled gable
	var tile := Color(0.60, 0.24, 0.13).lerp(Color(0.40, 0.18, 0.12), rng.randf())
	var rh := d * 0.32
	var o := 0.7
	for s: float in [-1.0, 1.0]:
		for k in 7:
			var t0 := k / 7.0
			var t1 := (k + 1) / 7.0
			var z0 := (d * 0.5 + o) * (1 - t0) * s
			var z1 := (d * 0.5 + o) * (1 - t1) * s
			var y0 := h - 0.25 + (rh + 0.25) * t0 
			var y1 := h - 0.25 + (rh + 0.25) * t1
			var a := Vector3(-w * 0.5 - o, y0, z0)
			var b := Vector3(w * 0.5 + o, y0, z0)
			var e := Vector3(w * 0.5 + o, y1, z1)
			var f := Vector3(-w * 0.5 - o, y1, z1)
			if s > 0:
				mb.quad("plaster", a, b, e, f, tile * (0.9 + 0.12 * (k % 2)))
				mb.quad("matte", b - Vector3(0, 0.06, 0), a - Vector3(0, 0.06, 0), f - Vector3(0, 0.06, 0), e - Vector3(0, 0.06, 0), tile * 0.4)
			else:
				mb.quad("plaster", b, a, f, e, tile * (0.9 + 0.12 * (k % 2)))
				mb.quad("matte", a - Vector3(0, 0.06, 0), b - Vector3(0, 0.06, 0), e - Vector3(0, 0.06, 0), f - Vector3(0, 0.06, 0), tile * 0.4)
	mb.tri("plaster", Vector3(w * 0.5, h, d * 0.5), Vector3(w * 0.5, h, -d * 0.5), Vector3(w * 0.5, h + rh, 0), paint)
	mb.tri("plaster", Vector3(-w * 0.5, h, -d * 0.5), Vector3(-w * 0.5, h, d * 0.5), Vector3(-w * 0.5, h + rh, 0), paint)
	var z := d * 0.5
	mb.box("matte", Vector3(0, 1.0, z + 0.02), Vector3(1.0, 2.0, 0.08), Color(0.12, 0.28, 0.42))
	for s: float in [-1.0, 1.0]:
		_win(s * w * 0.3, 1.5, z, 0.8, 0.8, 0.0, false)
	mb.box("concrete", Vector3(0, 0.16, z + 0.7), Vector3(w, 0.34, 1.4), Color(0.55, 0.45, 0.36))
	# haystack
	if rng.randf() < 0.55:
		mb.cyl("matte", Vector3(w * 0.5 + 2.6, 0, 0), Vector3(w * 0.5 + 2.6, 1.6, 0), 1.3, 1.45, 12, Color(0.76, 0.62, 0.30), false)
		mb.cyl("matte", Vector3(w * 0.5 + 2.6, 1.6, 0), Vector3(w * 0.5 + 2.6, 2.9, 0), 1.45, 0.05, 12, Color(0.80, 0.66, 0.34))


func _tower(w: float, d: float, floors: int) -> void:
	var fh := 3.4
	var h := floors * fh
	var acc: Color = [Color(0.1, 0.85, 1.0), Color(1.0, 0.5, 0.1), Color(0.75, 0.3, 1.0), Color(0.2, 1.0, 0.55)][rng.randi() % 4]
	mb.box("plaster", Vector3(0, h * 0.5, 0), Vector3(w, h, d), Color(0.86, 0.87, 0.88))
	c.collide_box(mb.xf, Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	_shops(w, d * 0.5, fh, "main")
	for f in range(1, floors):
		var y := f * fh
		for q: Array in [[Vector3(0, y + 1.85, d * 0.5), Vector3(w - 1.0, 2.5, 0.12), 0.0], [Vector3(w * 0.5, y + 1.85, 0), Vector3(d - 1.4, 2.5, 0.12), 1.0], [Vector3(-w * 0.5, y + 1.85, 0), Vector3(d - 1.4, 2.5, 0.12), -1.0]]:
			var o := Basis(Vector3.UP, q[2] * PI / 2)
			var n := int(q[1].x / 2.4)
			for k in n:
				var pw: float = q[1].x / n
				mb.box("window", q[0] + o * Vector3(-q[1].x * 0.5 + pw * (k + 0.5), 0, 0), Vector3(pw - 0.12, 2.5, 0.12), Color(rng.randf(), rng.randf(), rng.randf(), 0.4), o)
		mb.box("evpaint", Vector3(0, y + 0.3, 0), Vector3(w + 0.7, 0.34, d + 0.7), Color(0.93, 0.94, 0.95), Basis.IDENTITY, true)
		if f % 2 == 0:   # hanging gardens
			for k in int(w / 1.5):
				mb.ball("matte", Vector3(-w * 0.5 + 0.8 + k * 1.5, y + 0.62, d * 0.5 + 0.18), Vector3(0.7, rng.randf_range(0.25, 0.5), 0.3), Color(0.13, rng.randf_range(0.26, 0.38), 0.10), 7, 4)
	for s: float in [-1.0, 1.0]:
		mb.box("neon", Vector3(s * (w * 0.5 + 0.02), h * 0.5 + 1.6, d * 0.5 + 0.06), Vector3(0.12, h - 3.6, 0.12), acc)
	mb.box("neon", Vector3(0, h + 0.1, d * 0.5 + 0.3), Vector3(w + 0.6, 0.14, 0.10), acc)
	mb.box("evpaint", Vector3(0, h, 0), Vector3(w + 0.8, 0.3, d + 0.8), Color(0.93, 0.94, 0.95), Basis.IDENTITY, true)
	_roof_clutter(w, d, h + 0.15, Color(0.86, 0.87, 0.88), 1.0)
	mb.cyl("metal", Vector3(0, h, 0), Vector3(0, h + 7, 0), 0.10, 0.03, 6, VehicleModels.STEEL)
	mb.ball("glow", Vector3(0, h + 7, 0), Vector3.ONE * 0.16, Color(1, 0.1, 0.1), 8, 5)
