class_name LandmarkBuilder
extends RefCounted
## One-off places: lake, temple, railway station, EV charge hub, skyport and 2070 holograms.

var c: Node3D
var rng: RandomNumberGenerator


func _init(city: Node3D) -> void:
	c = city; rng = city.rng


func build() -> void:
	_lake()
	_temple()
	_station()
	_ev_hub()
	_skyport()
	_holograms()
	_gantries()


func _reserve(ctr: Vector2, w: float, d: float) -> void:
	c.occupy(Transform3D(Basis.IDENTITY, Vector3(ctr.x, 0, ctr.y)), w, d, c.RESERVED)


func _lake() -> void:
	var o := RoadNet.LAKE
	c.mark(o, RoadNet.LAKE_R + 5.0, c.RESERVED)
	var mb := MeshBuilder.new()
	var n := 48
	var prev_in := Vector3.ZERO
	var prev_out := Vector3.ZERO
	for i in n + 1:
		var a := Vector2.from_angle(TAU * i / n)
		var r := RoadNet.LAKE_R * (1.0 + 0.07 * sin(a.angle() * 3.0) + 0.05 * cos(a.angle() * 5.0))
		var p := Vector3(o.x + a.x * r, 0.03, o.y + a.y * r)
		var b := Vector3(o.x + a.x * (r + 3.0), 0.35, o.y + a.y * (r + 3.0))
		if i > 0:
			mb.tri("water", Vector3(o.x, 0.03, o.y), p, prev_in, Color.WHITE)
			mb.quad("concrete", p, b, prev_out, prev_in, Color(0.55, 0.50, 0.44))
			mb.quad("concrete", b, b + Vector3(a.x, -0.42, a.y), prev_out + (prev_out - prev_in).normalized() * 1.0 + Vector3(0, -0.42, 0), prev_out, Color(0.55, 0.50, 0.44))
		if i < n and i % 3 != 1:
			var wall := Transform3D(Basis(Vector3.UP, -a.angle()), b)
			c.collide_box(wall, Vector3(0, 0.4, 0), Vector3(0.8, 1.2, TAU * r / n * 1.1))
		elif i < n:
			c.collide_box(Transform3D(Basis(Vector3.UP, -a.angle()), b), Vector3(0, 0.4, 0), Vector3(0.8, 1.2, TAU * r / n * 1.1))
		prev_in = p; prev_out = b
	mb.instance(c, "Lake", false)
	# small island shrine
	var m: MeshBuilder = c.mb_at(Vector3(o.x, 0, o.y))
	m.cyl("concrete", Vector3(o.x, -0.1, o.y), Vector3(o.x, 0.7, o.y), 9.0, 7.0, 20, Color(0.45, 0.42, 0.30))
	m.box("plaster", Vector3(o.x, 1.9, o.y), Vector3(3.2, 2.4, 3.2), Color(0.92, 0.72, 0.42))
	m.cyl("plaster", Vector3(o.x, 3.1, o.y), Vector3(o.x, 5.4, o.y), 2.2, 0.1, 8, Color(0.85, 0.42, 0.16))
	c.collide_box(Transform3D.IDENTITY, Vector3(o.x, 1.6, o.y), Vector3(4, 4, 4))
	c.pedhas.append(Vector3(o.x + 5, 2.0, o.y))
	c.pedhas.append(Vector3(o.x, 7.2, o.y))


func _temple() -> void:
	var p := Vector2(-183, -152)
	_reserve(p, 40, 46)
	var mb: MeshBuilder = c.mb_at(Vector3(p.x, 0, p.y))
	mb.xf = c.pose(p, Vector2(1, 0))
	var stone := Color(0.70, 0.56, 0.42)
	mb.box("paver", Vector3(0, 0.05, 0), Vector3(38, 0.12, 34), Color.WHITE)
	# compound wall in red and white stripes
	for q: Array in [[Vector3(-19, 0, 0), Vector3(0.35, 2, 34)], [Vector3(19, 0, 0), Vector3(0.35, 2, 34)], [Vector3(0, 0, -17), Vector3(38, 2, 0.35)],
			[Vector3(-11.6, 0, 17), Vector3(15, 2, 0.35)], [Vector3(11.6, 0, 17), Vector3(15, 2, 0.35)]]:
		var s: Vector3 = q[1]
		var along := maxf(s.x, s.z)
		var k := 0
		while k * 1.0 < along:
			var o := -along * 0.5 + k + 0.5
			mb.box("plaster", q[0] + Vector3(o if s.x > 1 else 0.0, 1.0, o if s.z > 1 else 0.0), Vector3(1.0 if s.x > 1 else 0.35, 2, 1.0 if s.z > 1 else 0.35),
					Color(0.70, 0.13, 0.08) if k % 2 == 0 else Color(0.93, 0.90, 0.84))
			k += 1
		c.collide_box(mb.xf, q[0] + Vector3(0, 1, 0), s)
	# gopuram over the gate
	for s: float in [-1.0, 1.0]:
		mb.box("concrete", Vector3(s * 3.2, 2.4, 17), Vector3(2.4, 4.8, 3.6), stone)
		c.collide_box(mb.xf, Vector3(s * 3.2, 2.4, 17), Vector3(2.4, 4.8, 3.6))
	var cols := [Color(0.93, 0.62, 0.20), Color(0.24, 0.55, 0.60), Color(0.88, 0.36, 0.28), Color(0.95, 0.78, 0.36), Color(0.34, 0.58, 0.34)]
	for t in 5:
		var w := 8.8 - t * 1.25
		var y := 5.6 + t * 1.75
		mb.box("plaster", Vector3(0, y, 17), Vector3(w, 1.7, 3.8 - t * 0.42), cols[t], Basis.IDENTITY, t == 0)
		mb.box("plaster", Vector3(0, y + 0.85, 17), Vector3(w + 0.35, 0.18, 4.1 - t * 0.42), Color(0.95, 0.9, 0.78))
		for k in 7 - t:
			var x := (k - (6 - t) * 0.5) * (w / (7 - t))
			mb.box("plaster", Vector3(x, y - 0.1, 17 + 1.95 - t * 0.21), Vector3(0.5, 1.0, 0.22), cols[(t + k + 1) % 5])
			mb.ball("plaster", Vector3(x, y + 0.48, 17 + 2.0 - t * 0.21), Vector3(0.2, 0.22, 0.16), Color(0.95, 0.80, 0.52), 6, 4)
	mb.cyl("plaster", Vector3(-1.9, 14.6, 17), Vector3(1.9, 14.6, 17), 0.9, 0.9, 14, Color(0.93, 0.62, 0.20))
	for k in 5:
		mb.cyl("chrome", Vector3(-1.5 + k * 0.75, 15.4, 17), Vector3(-1.5 + k * 0.75, 16.3, 17), 0.16, 0.02, 8, Color(0.95, 0.72, 0.2))
	SignAtlas.put(mb, SignAtlas.S.TEMPLE, Vector3(0, 4.55, 18.95), 5.4, 0.9)
	mb.box("plaster", Vector3(0, 4.55, 18.85), Vector3(5.6, 1.0, 0.12), Color(0.95, 0.9, 0.78), Basis.IDENTITY, true)
	# Chalukya-style shrine with pillared hall
	mb.box("concrete", Vector3(0, 0.6, -3), Vector3(13, 1.1, 21), stone * 0.9)
	mb.box("concrete", Vector3(0, 3.1, -9), Vector3(8, 4.0, 8), stone)
	for x: float in [-5, -1.8, 1.8, 5]:
		for z: float in [-2.5, 1.5, 6]:
			mb.cyl("concrete", Vector3(x, 1.1, z), Vector3(x, 4.2, z), 0.34, 0.28, 10, stone)
			mb.box("concrete", Vector3(x, 4.2, z), Vector3(0.95, 0.35, 0.95), stone)
	mb.box("concrete", Vector3(0, 4.65, 1.6), Vector3(12.6, 0.6, 11.4), stone * 1.05, Basis.IDENTITY, true)
	for t in 6:
		mb.box("concrete", Vector3(0, 5.6 + t * 1.05, -9), Vector3(7.4 - t * 1.05, 1.0, 7.4 - t * 1.05), stone * (1.0 + 0.05 * (t % 2)))
	mb.ball("concrete", Vector3(0, 11.9, -9), Vector3(1.1, 0.8, 1.1), stone)
	mb.cyl("chrome", Vector3(0, 12.5, -9), Vector3(0, 13.7, -9), 0.3, 0.02, 8, Color(0.95, 0.72, 0.2))
	mb.cyl("chrome", Vector3(0, 0, 11.5), Vector3(0, 8, 11.5), 0.16, 0.10, 8, Color(0.85, 0.62, 0.2))
	c.collide_box(mb.xf, Vector3(0, 3.5, -3), Vector3(13, 7, 21))
	c.collide_box(mb.xf, Vector3(0, 9.6, 17), Vector3(7, 9.6, 3.4))
	mb.xf = Transform3D.IDENTITY


func _station() -> void:
	var p := Vector2(-88, 211)
	_reserve(p, 88, 30)
	var mb: MeshBuilder = c.mb_at(Vector3(p.x, 0, p.y))
	mb.xf = c.pose(p, Vector2(0, -1))
	var red := Color(0.66, 0.27, 0.18)
	var cream := Color(0.92, 0.84, 0.68)
	mb.box("plaster", Vector3(0, 4.0, -4), Vector3(64, 8, 12), red)
	c.collide_box(mb.xf, Vector3(0, 4, -4), Vector3(64, 8, 12))
	mb.box("plaster", Vector3(0, 8.2, -4), Vector3(65, 0.5, 13), cream)
	for k in 13:
		var x := -30.0 + k * 5.0
		mb.box("plaster", Vector3(x, 4.0, 2.1), Vector3(0.6, 8, 0.4), cream)
		if k < 12:
			mb.box("matte", Vector3(x + 2.5, 2.0, 2.02), Vector3(2.8, 4.0, 0.06), Color(0.04, 0.035, 0.03))
			mb.box("window", Vector3(x + 2.5, 6.1, 2.05), Vector3(2.4, 1.8, 0.06), Color(rng.randf(), rng.randf(), rng.randf(), 1.0))
			mb.cyl("matte", Vector3(x + 2.5, 3.9, 1.9), Vector3(x + 2.5, 3.9, 2.05), 1.4, 1.4, 20, Color(0.04, 0.035, 0.03))
			for a in 9:
				var an := PI * a / 8.0
				mb.box("plaster", Vector3(x + 2.5 + cos(an) * 1.55, 3.9 + sin(an) * 1.55, 2.08), Vector3(0.3, 0.66, 0.2), cream, Basis(Vector3.BACK, an))
	for s: float in [-1.0, 1.0]:
		mb.box("plaster", Vector3(s * 13, 6.5, -3), Vector3(6, 13, 9), red)
		mb.box("plaster", Vector3(s * 13, 13.2, -3), Vector3(6.6, 0.5, 9.6), cream)
		mb.cyl("plaster", Vector3(s * 13, 13.4, -3), Vector3(s * 13, 16, -3), 3.0, 0.2, 8, cream)
		mb.cyl("plaster", Vector3(s * 13, 10.6, 1.4), Vector3(s * 13, 10.6, 1.7), 1.3, 1.3, 20, Color(0.95, 0.94, 0.9))
		mb.box("matte", Vector3(s * 13, 10.95, 1.72), Vector3(0.08, 0.8, 0.02), Color.BLACK)
		mb.box("matte", Vector3(s * 13 + 0.25, 10.6, 1.72), Vector3(0.6, 0.08, 0.02), Color.BLACK)
	mb.box("concrete", Vector3(0, 4.7, 4.6), Vector3(30, 0.3, 5.4), cream, Basis.IDENTITY, true)
	for k in 6:
		mb.cyl("plaster", Vector3(-14 + k * 5.6, 0, 6.8), Vector3(-14 + k * 5.6, 4.6, 6.8), 0.28, 0.24, 10, cream)
		c.collide_cyl(mb.xf * Vector3(-14 + k * 5.6, 0, 6.8), 0.3, 4.6)
	mb.box("metal", Vector3(0, 10.3, 2.6), Vector3(19, 3.2, 0.2), Color(0.3, 0.3, 0.3))
	SignAtlas.put(mb, SignAtlas.S.HUBBALLI, Vector3(0, 10.3, 2.74), 18.6, 2.9)
	# track and a parked train behind
	for z: float in [-13.5, -12.0]:
		mb.box("metal", Vector3(0, 0.12, z), Vector3(86, 0.16, 0.08), Color(0.4, 0.36, 0.33))
	for k in 60:
		mb.box("concrete", Vector3(-42 + k * 1.42, 0.02, -12.75), Vector3(0.26, 0.12, 2.5), Color(0.5, 0.48, 0.45))
	for k in 4:
		var x := -31.0 + k * 21.0
		mb.box("paint", Vector3(x, 2.1, -12.75), Vector3(20.4, 2.7, 2.9), Color(0.10, 0.20, 0.48), Basis.IDENTITY, true)
		mb.box("paint", Vector3(x, 3.6, -12.75), Vector3(20.4, 0.4, 2.6), Color(0.6, 0.62, 0.64))
		mb.box("window", Vector3(x, 2.5, -11.27), Vector3(18, 0.8, 0.04), Color(0.2 * k, 0.4, 0.9, 1.0))
	c.collide_box(mb.xf, Vector3(0, 2, -12.75), Vector3(86, 4, 3))
	mb.xf = Transform3D.IDENTITY
	c.pedhas.append(Vector3(p.x, 9.6, p.y + 4))


func _ev_hub() -> void:
	var p := Vector2(15, -31)
	_reserve(p, 38, 36)
	var mb: MeshBuilder = c.mb_at(Vector3(p.x, 0, p.y))
	mb.xf = c.pose(p, Vector2(0, 1))
	mb.box("concrete", Vector3(0, 0.0, 0), Vector3(36, 0.08, 34), Color(0.50, 0.52, 0.54))
	for q: Vector3 in [Vector3(-11, 0, -8), Vector3(11, 0, -8)]:
		mb.cyl("chrome", q, q + Vector3(0, 5.4, 0), 0.28, 0.18, 12, Color(0.85, 0.88, 0.9))
		c.collide_cyl(mb.xf * q, 0.35, 5.4)
	mb.box("evpaint", Vector3(0, 5.5, -7), Vector3(32, 0.25, 11), Color(0.92, 0.94, 0.96), Basis(Vector3.RIGHT, 0.09), true)
	for i in 10:
		for j in 3:
			mb.box("glass", Vector3(-14.2 + i * 3.15, 5.72 - (j - 1) * 0.30, -7 + (j - 1) * 3.4), Vector3(3.0, 0.05, 3.2), Color.WHITE, Basis(Vector3.RIGHT, 0.09))
	mb.box("neon", Vector3(0, 5.05, -1.5), Vector3(32, 0.10, 0.08), Color(0.2, 1.0, 0.55))
	c.collide_box(mb.xf, Vector3(0, 5.5, -7), Vector3(32, 0.6, 11))
	for k in 5:
		var q := Vector3(-12.0 + k * 6.0, 0, -11.2)
		mb.box("evpaint", q + Vector3(0, 0.9, 0), Vector3(0.6, 1.8, 0.4), Color(0.92, 0.94, 0.96))
		mb.box("glow", q + Vector3(0, 1.4, 0.21), Vector3(0.4, 0.45, 0.02), Color(0.3, 1.0, 0.65))
		c.collide_box(mb.xf, q + Vector3(0, 0.9, 0), Vector3(0.6, 1.8, 0.4))
		mb.quad("mark", q + Vector3(-1.5, 0.06, 7), q + Vector3(-1.38, 0.06, 7), q + Vector3(-1.38, 0.06, 1), q + Vector3(-1.5, 0.06, 1), Color(0.3, 1.0, 0.6))
	for s: float in [-1.0, 1.0]:   # glowing landing pads
		var q := Vector3(s * 9, 0.045, 7.5)
		mb.cyl("matte", q - Vector3(0, 0.03, 0), q + Vector3(0, 0.02, 0), 4.6, 4.6, 36, Color(0.10, 0.12, 0.14))
		mb.cyl("neon", q, q + Vector3(0, 0.035, 0), 4.6, 4.6, 36, Color(0.1, 0.9, 1.0), false)
		for k in 24:
			var a := TAU * k / 24.0
			mb.box("neon", q + Vector3(cos(a) * 4.1, 0.03, sin(a) * 4.1), Vector3(0.6, 0.02, 0.14), Color(0.1, 0.9, 1.0), Basis(Vector3.UP, -a + PI / 2))
		mb.box("mark", q + Vector3(-0.9, 0.03, 0), Vector3(0.4, 0.02, 3), Color.WHITE)
		mb.box("mark", q + Vector3(0.9, 0.03, 0), Vector3(0.4, 0.02, 3), Color.WHITE)
		mb.box("mark", q + Vector3(0, 0.03, 0), Vector3(1.6, 0.02, 0.4), Color.WHITE)
		c.charge_pads.append(mb.xf * q)
	mb.box("metal", Vector3(-16.4, 3.6, 14.5), Vector3(0.24, 7.2, 0.24), Color(0.8, 0.82, 0.85))
	mb.box("evpaint", Vector3(-14.0, 6.2, 14.5), Vector3(5.4, 1.6, 0.16), Color(0.05, 0.08, 0.07), Basis.IDENTITY, true)
	SignAtlas.put(mb, SignAtlas.S.EV, Vector3(-14.0, 6.2, 14.6), 5.2, 1.4)
	SignAtlas.put(mb, SignAtlas.S.EV, Vector3(-14.0, 6.2, 14.4), 5.2, 1.4, "sign", Basis(Vector3.UP, PI))
	c.collide_cyl(mb.xf * Vector3(-16.4, 0, 14.5), 0.2, 6)
	mb.xf = Transform3D.IDENTITY


func _skyport() -> void:
	var p := Vector2(118, -78)
	_reserve(p, 34, 34)
	var mb: MeshBuilder = c.mb_at(Vector3(p.x, 0, p.y))
	mb.xf = Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y))
	var h := 30.0
	for f in 9:
		var y := f * 3.3
		var w := 20.0 - absf(f - 4.0) * 0.7
		mb.cyl("glass", Vector3(0, y, 0), Vector3(0, y + 2.9, 0), w * 0.5, w * 0.5, 28, Color.WHITE, false)
		mb.cyl("evpaint", Vector3(0, y + 2.85, 0), Vector3(0, y + 3.3, 0), w * 0.5 + 0.7, w * 0.5 + 0.7, 28, Color(0.90, 0.92, 0.94))
		mb.cyl("neon", Vector3(0, y + 3.02, 0), Vector3(0, y + 3.10, 0), w * 0.5 + 0.73, w * 0.5 + 0.73, 28, Color(0.15, 0.8, 1.0) if f % 2 else Color(1.0, 0.45, 0.1), false)
	mb.cyl("concrete", Vector3(0, h - 0.6, 0), Vector3(0, h, 0), 13.0, 14.0, 36, Color(0.32, 0.34, 0.37))
	mb.cyl("neon", Vector3(0, h - 0.1, 0), Vector3(0, h + 0.04, 0), 14.02, 14.02, 36, Color(0.1, 0.9, 1.0), false)
	for r: float in [5.0, 9.0]:
		for k in 40:
			var a := TAU * k / 40.0
			mb.box("mark", Vector3(cos(a) * r, h + 0.012, sin(a) * r), Vector3(r * 0.157, 0.01, 0.22), Color(1, 0.8, 0.1), Basis(Vector3.UP, -a + PI / 2))
	mb.box("mark", Vector3(-1.3, h + 0.012, 0), Vector3(0.6, 0.01, 4), Color.WHITE)
	mb.box("mark", Vector3(1.3, h + 0.012, 0), Vector3(0.6, 0.01, 4), Color.WHITE)
	mb.box("mark", Vector3(0, h + 0.012, 0), Vector3(2.4, 0.01, 0.6), Color.WHITE)
	c.collide_cyl(mb.xf.origin, 10.6, h - 0.5)
	c.collide_cyl(mb.xf.origin + Vector3(0, h - 0.6, 0), 14.0, 0.6)
	for k in 4:
		SignAtlas.put(mb, SignAtlas.S.SKYWAY if k % 2 else SignAtlas.S.AIR, Basis(Vector3.UP, k * PI / 2) * Vector3(0, 25.2, 10.6), 9.0, 2.2, "holo", Basis(Vector3.UP, k * PI / 2))
	c.skyport = mb.xf.origin + Vector3(0, h, 0)
	mb.xf = Transform3D.IDENTITY


func _holograms() -> void:
	for q: Array in [[Vector3(-42, 17, 14), PI * 0.5, SignAtlas.S.AIR], [Vector3(72, 15, -20), -PI * 0.5, SignAtlas.S.SKYWAY], [Vector3(-160, 16, 13), PI * 0.5, SignAtlas.S.SKYWAY], [Vector3(-22, 15, 112), 0.0, SignAtlas.S.AIR]]:
		var mb: MeshBuilder = c.mb_at(q[0])
		var b := Basis(Vector3.UP, q[1])
		SignAtlas.put(mb, q[2], q[0], 13, 3.4, "holo", b)
		SignAtlas.put(mb, q[2], q[0], 13, 3.4, "holo", b * Basis(Vector3.UP, PI))


func _gantries() -> void:
	var S := SignAtlas.S
	# position on the main road, travel direction, boards
	for g: Array in [[Vector2(-55, 0), Vector2(1, 0), [S.FLYOVER, S.MARKET]], [Vector2(-175, 0), Vector2(1, 0), [S.TEMPLE, S.MARKET]], [Vector2(-128, 0), Vector2(-1, 0), [S.VILLAGE, S.STATION_WAY]], [Vector2(35, 0), Vector2(-1, 0), [S.MARKET, S.LAKE]]]:
		var mb: MeshBuilder = c.mb_at(Vector3(g[0].x, 0, 0))
		mb.xf = c.pose(g[0], -g[1])
		for s: float in [-9.3, 9.3]:
			mb.cyl("metal", Vector3(s, 0, 0), Vector3(s, 7.6, 0), 0.16, 0.13, 10, Color(0.62, 0.64, 0.66))
			c.collide_cyl(mb.xf * Vector3(s, 0, 0), 0.2, 7.0)
		for y: float in [6.4, 7.5]:
			mb.cyl("metal", Vector3(-9.3, y, 0), Vector3(9.3, y, 0), 0.07, 0.07, 6, Color(0.62, 0.64, 0.66))
		for k in 12:
			mb.cyl("metal", Vector3(-9.3 + k * 1.55, 6.4 + (k % 2) * 1.1, 0), Vector3(-7.75 + k * 1.55, 7.5 - (k % 2) * 1.1, 0), 0.035, 0.035, 4, Color(0.62, 0.64, 0.66))
		# the driver's left lanes are at local -X
		for k in 2:
			var x := -6.6 + k * 5.0
			mb.box("metal", Vector3(x, 6.95, 0.12), Vector3(4.7, 1.3, 0.05), Color(0.4, 0.4, 0.4), Basis.IDENTITY, true)
			SignAtlas.put(mb, g[2][k], Vector3(x, 6.95, 0.16), 4.6, 1.2)
		mb.xf = Transform3D.IDENTITY
