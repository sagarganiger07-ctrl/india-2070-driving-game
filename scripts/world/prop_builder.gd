class_name PropBuilder
extends RefCounted
## Street furniture: lights, poles and wires, market stalls, parked vehicles, cows' resting spots, chai carts.

var c: Node3D
var rng: RandomNumberGenerator


func _init(city: Node3D) -> void:
	c = city; rng = city.rng


func build() -> void:
	for e: RoadNet.Edge in c.net.edges:
		if e.zone == "main" or e.zone == "site" or e.zone == "outer":
			_streetlights(e)
		if e.zone in ["res", "market", "station", "village"]:
			_poles(e)
		if e.zone in ["res", "market", "station", "main"]:
			_kerbside(e)
	_school()
	# collectible sweets at ground level
	for q: Vector2 in [Vector2(-120, -190), Vector2(-88, -150), Vector2(18, -176), Vector2(-355, 100), Vector2(-255, 160), Vector2(-90, 52), Vector2(38, 176), Vector2(270, -60)]:
		c.pedhas.append(Vector3(q.x, 1.3, q.y))
	c.pedhas.append(c.skyport + Vector3(0, 1.4, 9))


func _streetlights(e: RoadNet.Edge) -> void:
	var s := e.trim_a + 9.0
	var k := 0
	while s < e.length - e.trim_b - 6.0:
		var d: Vector2 = c.net.dir(e, s)
		var med := e.hw >= 7.0
		var side := 1.0 if e.zone != "site" else 1.0
		var p: Vector2 = c.net.at(e, s) + (Vector2.ZERO if med else RoadNet.left(d) * side * (e.hw + 0.9))
		var xf: Transform3D = c.pose(p, RoadNet.left(d) * (1.0 if med else -side))
		var mb: MeshBuilder = c.mb_at(xf.origin)
		mb.xf = xf
		var st := Color(0.60, 0.62, 0.64)
		mb.cyl("metal", Vector3.ZERO, Vector3(0, 8.0, 0), 0.11, 0.06, 8, st)
		for q: float in ([1.0, -1.0] if med else [1.0]):
			mb.cyl("metal", Vector3(0, 7.8, 0), Vector3(0, 8.5, q * 2.2), 0.045, 0.04, 6, st)
			mb.box("metal", Vector3(0, 8.52, q * 2.5), Vector3(0.24, 0.09, 0.8), st)
			mb.box("neon", Vector3(0, 8.46, q * 2.5), Vector3(0.2, 0.04, 0.7), Color(1.0, 0.86, 0.62), Basis.IDENTITY, true)
			mb.box("glass", Vector3(0, 8.62, q * 2.5), Vector3(0.5, 0.03, 0.9), Color.WHITE)
		c.collide_cyl(xf.origin, 0.13, 8.0)
		if k % 2 == 0:
			var l := SpotLight3D.new()
			l.position = xf * Vector3(0, 8.4, 1.0)
			l.rotation_degrees = Vector3(-90, 0, 0)
			l.spot_range = 17.0
			l.spot_angle = 64.0
			l.light_energy = 5.0
			l.light_color = Color(1.0, 0.80, 0.52)
			l.distance_fade_enabled = true
			l.distance_fade_begin = 130.0
			l.distance_fade_length = 30.0
			c.night_light(l)
		mb.xf = Transform3D.IDENTITY
		k += 1
		s += 27.0


func _poles(e: RoadNet.Edge) -> void:
	var s := e.trim_a + 3.0
	var prev: Variant = null
	var k := 0
	while s < e.length - e.trim_b:
		var d: Vector2 = c.net.dir(e, s)
		var p: Vector2 = c.net.at(e, s) + RoadNet.left(d) * (e.hw + 0.75)
		if RoadBuilder.new(c)._other_road(p, e):
			s += 6.0
			prev = null
			continue
		var xf: Transform3D = c.pose(p, -RoadNet.left(d))
		xf.basis = xf.basis * Basis(Vector3.BACK, rng.randf_range(-0.035, 0.035))
		var mb: MeshBuilder = c.mb_at(xf.origin)
		mb.xf = xf
		mb.box("concrete", Vector3(0, 3.9, 0), Vector3(0.24, 7.8, 0.30), Color(0.66, 0.64, 0.60))
		mb.box("metal", Vector3(0, 7.3, 0), Vector3(0.08, 0.09, 1.7), Color(0.42, 0.40, 0.38))
		mb.box("metal", Vector3(0, 6.7, 0), Vector3(0.08, 0.09, 1.3), Color(0.42, 0.40, 0.38))
		var ends := []
		for q: Vector3 in [Vector3(0, 7.45, -0.75), Vector3(0, 7.45, 0.0), Vector3(0, 7.45, 0.75), Vector3(0, 6.8, -0.5), Vector3(0, 6.8, 0.5), Vector3(0, 5.9, 0.16)]:
			mb.cyl("chrome", q - Vector3(0, 0.12, 0), q, 0.04, 0.03, 6, Color(0.85, 0.85, 0.8))
			ends.append(xf * q)
		if k % 3 == 1:   # pole-mounted street lamp
			mb.cyl("metal", Vector3(0, 6.2, 0.1), Vector3(0, 6.6, 1.5), 0.03, 0.03, 5, Color(0.5, 0.5, 0.5))
			mb.box("neon", Vector3(0, 6.55, 1.6), Vector3(0.16, 0.08, 0.5), Color(0.95, 0.95, 1.0), Basis.IDENTITY, true)
			if e.zone != "village":
				var l := OmniLight3D.new()
				l.position = xf * Vector3(0, 6.2, 1.8)
				l.omni_range = 13.0
				l.light_energy = 2.2
				l.light_color = Color(0.92, 0.95, 1.0)
				l.distance_fade_enabled = true
				l.distance_fade_begin = 90.0
				l.distance_fade_length = 25.0
				c.night_light(l)
		if k % 5 == 3 and e.zone != "village":   # transformer
			mb.box("metal", Vector3(0, 4.6, -0.55), Vector3(0.9, 1.1, 0.7), Color(0.42, 0.46, 0.44), Basis.IDENTITY, true)
			for j in 5:
				mb.box("metal", Vector3(-0.36 + j * 0.18, 4.6, -0.15), Vector3(0.04, 0.9, 0.16), Color(0.36, 0.40, 0.38))
		# the legendary cable tangle
		if e.zone != "village":
			for j in 5:
				mb.cyl("matte", Vector3(rng.randf_range(-0.2, 0.2), 5.6 + rng.randf() * 0.5, 0.2), Vector3(rng.randf_range(-0.3, 0.3), 5.5 + rng.randf() * 0.6, 0.24), 0.02, 0.02, 3, Color(0.04, 0.04, 0.04), false)
			mb.cyl("matte", Vector3(0, 5.75, 0.17), Vector3(0, 5.75, 0.21), 0.3, 0.3, 10, Color(0.05, 0.05, 0.05), false)
		mb.xf = Transform3D.IDENTITY
		c.collide_cyl(xf.origin, 0.17, 7.5)
		if prev != null and prev[0].distance_to(ends[0]) < 40.0:
			for j in ends.size():
				mb.wire(prev[j], ends[j], rng.randf_range(0.45, 0.95), 0.014 if j < 5 else 0.03)
		prev = ends
		k += 1
		s += 28.0


func _spot(e: RoadNet.Edge, s: float, side: float, off: float, w: float, d: float, along := false) -> Variant:
	var dd: Vector2 = c.net.dir(e, s)
	var l := RoadNet.left(dd) * side
	var p: Vector2 = c.net.at(e, s) + l * off
	if s < e.trim_a + 5.0 or s > e.length - e.trim_b - 5.0:
		return null
	for b: Dictionary in c.breakers:
		if b.pos.distance_to(p) < 6.0:
			return null
	var xf: Transform3D = c.pose(p, dd if along else -l)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			var q := xf * Vector3(x * w, 0, z * d)
			var g: int = c.grid[c.cell(Vector2(q.x, q.z))]
			if g == c.BUILT or g == c.WALK or g == c.RESERVED:
				return null
	return xf


func _kerbside(e: RoadNet.Edge) -> void:
	for side: float in [1.0, -1.0]:
		var s := e.trim_a + 6.0
		while s < e.length - e.trim_b - 5.0:
			var roll := rng.randf()
			var walk: bool = c.has_walk(e)
			var off := e.hw + (1.7 if walk else 0.9)
			if e.zone == "market" or e.zone == "station":
				if roll < 0.34:
					var xf: Variant = _spot(e, s, side, off, 2.2, 1.0)
					if xf != null:
						_stall(xf, 0.13)
					s += 3.4
				elif roll < 0.72:
					_two_wheelers(e, s, side, off, rng.randi_range(2, 4))
					s += 5.0
				elif roll < 0.80 and e.hw > 4.4:
					var xf: Variant = _spot(e, s, side, e.hw - 0.75, 1.3, 2.6, true)
					if xf != null:
						_parked(xf, "auto")
					s += 4.5
				else:
					s += 3.0
			elif e.zone == "res":
				if roll < 0.24:
					_two_wheelers(e, s, side, off, rng.randi_range(1, 3))
				elif roll < 0.31 and e.hw > 3.2:
					var xf: Variant = _spot(e, s, side, e.hw + 0.35, 1.7, 4.0, true)
					if xf != null:
						_parked(xf, "car")
						s += 3.0
				elif roll < 0.36:
					var xf: Variant = _spot(e, s, side, off, 2.0, 1.0)
					if xf != null:
						_stall(xf, 0.0)
				s += 5.5
			else:
				if roll < 0.30:
					_two_wheelers(e, s, side, off, rng.randi_range(2, 5))
				elif roll < 0.42:
					var xf: Variant = _spot(e, s, side, off, 2.0, 1.0)
					if xf != null:
						_stall(xf, 0.13)
				s += 7.0


func _two_wheelers(e: RoadNet.Edge, s: float, side: float, off: float, n: int) -> void:
	for k in n:
		var xf: Variant = _spot(e, s + k * 0.85, side, off, 0.7, 1.8)
		if xf == null:
			return
		var mb: MeshBuilder = c.mb_at(xf.origin)
		var y := 0.13 if c.has_walk(e) else 0.0
		mb.xf = xf * Transform3D(Basis(Vector3.UP, 0.35 + rng.randf_range(-0.1, 0.1)) * Basis(Vector3.BACK, 0.13), Vector3(0, y, 0))
		var col := Color.from_hsv(rng.randf(), rng.randf_range(0.2, 0.9), rng.randf_range(0.25, 0.9))
		if rng.randf() < 0.5:
			VehicleModels.scooter(mb, col, false)
		else:
			VehicleModels.motorcycle(mb, col, false)
		mb.xf = Transform3D.IDENTITY
		c.collide_box(xf, Vector3(0, 0.6, 0), Vector3(0.8, 1.1, 1.7))


func _parked(xf: Transform3D, kind: String) -> void:
	var mb: MeshBuilder = c.mb_at(xf.origin)
	mb.xf = xf * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	if kind == "auto":
		VehicleModels.auto(mb, rng.randf() < 0.5)
		c.collide_box(xf, Vector3(0, 0.9, 0), Vector3(1.4, 1.7, 2.6))
	else:
		VehicleModels.car(mb, [Color(0.85, 0.85, 0.85), Color(0.5, 0.06, 0.05), Color(0.12, 0.18, 0.35), Color(0.35, 0.36, 0.38)][rng.randi() % 4], ["hatch", "sedan", "suv"][rng.randi() % 3])
		c.collide_box(xf, Vector3(0, 0.75, 0), Vector3(1.7, 1.4, 3.9))
	mb.xf = Transform3D.IDENTITY


func _stall(xf: Transform3D, y: float) -> void:
	var mb: MeshBuilder = c.mb_at(xf.origin)
	mb.xf = xf * Transform3D(Basis.IDENTITY, Vector3(0, y, 0))
	var wood := Color(0.42, 0.27, 0.15)
	var chai := rng.randf() < 0.25
	mb.box("matte", Vector3(0, 0.82, 0), Vector3(2.0, 0.08, 1.0), wood, Basis.IDENTITY, true)
	mb.box("matte", Vector3(0, 0.62, 0), Vector3(1.9, 0.3, 0.9), Color.from_hsv(rng.randf(), 0.6, 0.6))
	for s: float in [-0.7, 0.7]:
		mb.cyl("matte", Vector3(s - 0.03, 0.3, 0.46), Vector3(s + 0.03, 0.3, 0.46), 0.3, 0.3, 14, Color(0.12, 0.10, 0.09))
		mb.cyl("matte", Vector3(s - 0.03, 0.3, -0.46), Vector3(s + 0.03, 0.3, -0.46), 0.3, 0.3, 14, Color(0.12, 0.10, 0.09))
	for a: float in [-0.95, 0.95]:
		for b: float in [-0.45, 0.45]:
			mb.cyl("matte", Vector3(a, 0.8, b), Vector3(a, 2.15, b), 0.022, 0.022, 4, wood, false)
	var tarp := Color.from_hsv([0.6, 0.0, 0.12, 0.35, 0.08][rng.randi() % 5], 0.8, 0.72)
	mb.quad("matte", Vector3(-1.25, 2.05, 0.9), Vector3(1.25, 2.05, 0.9), Vector3(1.25, 2.32, 0), Vector3(-1.25, 2.32, 0), tarp)
	mb.quad("matte", Vector3(-1.25, 2.32, 0), Vector3(1.25, 2.32, 0), Vector3(1.25, 2.05, -0.8), Vector3(-1.25, 2.05, -0.8), tarp * 0.9)
	mb.quad("matte", Vector3(1.25, 2.04, 0.9), Vector3(-1.25, 2.04, 0.9), Vector3(-1.25, 2.04, -0.8), Vector3(1.25, 2.04, -0.8), tarp * 0.5)
	if chai:
		SignAtlas.put(mb, SignAtlas.S.CHAI if rng.randf() < 0.6 else SignAtlas.S.GIRMIT, Vector3(0, 0.62, 0.47), 1.8, 0.3)
		for k in 2:
			mb.cyl("chrome", Vector3(-0.5 + k * 0.5, 0.86, 0), Vector3(-0.5 + k * 0.5, 1.12, 0), 0.17, 0.19, 12, VehicleModels.STEEL)
		for k in 6:
			mb.cyl("glass", Vector3(0.35 + (k % 3) * 0.12, 0.86, 0.1 * (k / 3)), Vector3(0.35 + (k % 3) * 0.12, 0.96, 0.1 * (k / 3)), 0.03, 0.035, 6, Color.WHITE)
	else:
		var veg := [Color(0.80, 0.10, 0.06), Color(0.95, 0.55, 0.08), Color(0.22, 0.45, 0.10), Color(0.38, 0.10, 0.30), Color(0.92, 0.82, 0.20), Color(0.62, 0.36, 0.22)]
		for i in 5:
			var cl: Color = veg[rng.randi() % veg.size()]
			for j in 11:
				var lay := 0 if j < 7 else 1
				mb.ball("matte", Vector3(-0.78 + i * 0.39 + rng.randf_range(-0.12, 0.12), 0.92 + lay * 0.10, rng.randf_range(-0.36, 0.36) * (1.0 - lay * 0.5)), Vector3.ONE * rng.randf_range(0.065, 0.085), cl * rng.randf_range(0.8, 1.1), 6, 4)
	mb.xf = Transform3D.IDENTITY
	c.collide_box(xf, Vector3(0, 0.6, 0), Vector3(2.0, 1.2, 1.0))
	c.stats["stalls"] = int(c.stats.get("stalls", 0)) + 1


func _school() -> void:
	for q: Array in [[Vector2(-126, -105.2), Vector2(-1, 0), SignAtlas.S.SCHOOL], [Vector2(-268, 9), Vector2(1, 0), SignAtlas.S.VILLAGE], [Vector2(-140, 6), Vector2(1, 0), SignAtlas.S.SPEED], [Vector2(-238, -62), Vector2(0.5, 1), SignAtlas.S.LAKE]]:
		var p := Vector2(q[0])
		var xf: Transform3D = c.pose(p, q[1])
		var mb: MeshBuilder = c.mb_at(xf.origin)
		mb.xf = xf
		for s: float in [-0.8, 0.8]:
			mb.cyl("metal", Vector3(s, 0, 0), Vector3(s, 2.7, 0), 0.04, 0.04, 6, Color(0.6, 0.6, 0.6))
		mb.box("metal", Vector3(0, 2.35, 0.03), Vector3(2.5, 0.68, 0.03), Color(0.5, 0.5, 0.5), Basis.IDENTITY, true)
		SignAtlas.put(mb, q[2], Vector3(0, 2.35, 0.05), 2.4, 0.62)
		mb.xf = Transform3D.IDENTITY
