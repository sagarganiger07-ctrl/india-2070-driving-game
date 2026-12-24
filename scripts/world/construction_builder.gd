class_name ConstructionBuilder
extends RefCounted
## The half-built Lamington Road flyover: drivable ramp, a missing span, bare girders,
## orphan pillars with exposed steel, machines, material heaps, barricades and dust.

const CONC := Color(0.62, 0.60, 0.56)
const RUST := Color(0.42, 0.19, 0.09)
const DECK := 7.6          ## road level on the finished deck
const RAMP0 := 86.0
const RAMP1 := 138.0
const HW := 4.6

var c: Node3D
var mb: MeshBuilder
var rng: RandomNumberGenerator


func _init(city: Node3D) -> void:
	c = city; rng = city.rng


func build() -> void:
	for x in range(76, 246, 2):
		for z in range(-8, 9, 2):
			var i: int = c.cell(Vector2(x, z))
			if c.grid[i] == c.FREE:
				c.grid[i] = c.RESERVED
			if c.surface[i] == 0:
				c.surface[i] = 2
	mb = c.mb_at(Vector3(150, 0, 0))
	# churned gravel under the whole work zone
	mb.quad("dirt", Vector3(74, -0.03, 9.4), Vector3(247, -0.03, 9.4), Vector3(247, -0.03, -9.4), Vector3(74, -0.03, -9.4), Color(1, 1, 1))
	_ramp()
	_deck(RAMP1, 176.0, DECK, true)
	_deck(188.0, 214.0, DECK - 0.5, false)
	_kicker(166.0, 175.4, 1.15)
	for x: float in [139.5, 163.5, 175.0]:
		_pier(x, DECK - 1.45, true)
	for x: float in [189.0, 212.5]:
		_pier(x, DECK - 1.95, true)
	_girders_only(214.0, 230.0)
	_pier(230.5, DECK - 1.95, false)
	_stub_pillar(240.0, 3.4)
	_site()


func _ramp() -> void:
	var n := 13
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var x0 := lerpf(RAMP0, RAMP1, t0)
		var x1 := lerpf(RAMP0, RAMP1, t1)
		var y0 := DECK * smoothstep(-0.12, 1.06, t0) - DECK * smoothstep(-0.12, 1.06, 0.0) * (1.0 - t0)
		var y1 := DECK * smoothstep(-0.12, 1.06, t1) - DECK * smoothstep(-0.12, 1.06, 0.0) * (1.0 - t1)
		if i == n - 1:
			y1 = DECK
		_road_quad(x0, x1, y0, y1)
		for s: float in [-1.0, 1.0]:
			var a := Vector3(x0, -0.05, s * HW)
			var b := Vector3(x1, -0.05, s * HW)
			var p := [a, b, Vector3(x1, y1, s * HW), Vector3(x0, y0, s * HW)]
			if s < 0:
				p = [b, a, p[3], p[2]]
			mb.quad("concrete", p[0], p[1], p[2], p[3], CONC)
			_parapet(x0, x1, y0, y1, s)
			c.collide_faces(PackedVector3Array([a, b, Vector3(x1, y1, s * HW), a, Vector3(x1, y1, s * HW), Vector3(x0, y0, s * HW)]))


func _road_quad(x0: float, x1: float, y0: float, y1: float) -> void:
	var a := Vector3(x0, y0, HW); var b := Vector3(x1, y1, HW)
	var d := Vector3(x1, y1, -HW); var e := Vector3(x0, y0, -HW)
	mb.quad("road", a, b, d, e, Color(0.35, 0.75, 0.4))
	var uv := mb.surf("road").uv
	var k := uv.size()
	uv[k - 4] = Vector2(-HW, x0); uv[k - 3] = Vector2(-HW, x1); uv[k - 2] = Vector2(HW, x1); uv[k - 1] = Vector2(HW, x0)
	mb.surf("road").uv = uv
	c.collide_faces(PackedVector3Array([a, b, d, a, d, e]))


func _parapet(x0: float, x1: float, y0: float, y1: float, s: float) -> void:
	var ln := Vector2(x1 - x0, y1 - y0).length()
	var rot := Basis(Vector3.BACK, atan2(y1 - y0, x1 - x0))
	var ctr := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5 + 0.45, s * (HW + 0.02))
	mb.box("concrete", ctr, Vector3(ln, 0.95, 0.24), CONC * 1.08, rot)
	c.collide_box(Transform3D.IDENTITY, ctr, Vector3(ln, 0.95, 0.24), rot)


func _deck(x0: float, x1: float, y: float, parapet: bool) -> void:
	var step := 6.0
	var x := x0
	while x < x1 - 0.1:
		var xe := minf(x + step, x1)
		_road_quad(x, xe, y, y)
		if parapet or x < x0 + 11.0:
			for s: float in [-1.0, 1.0]:
				_parapet(x, xe, y, y, s)
		else:   # starter bars where the parapet has not been cast yet
			for s: float in [-1.0, 1.0]:
				for k in 10:
					rebar(Vector3(x + k * 0.6, y, s * (HW - 0.1)), Vector3(rng.randf_range(-0.06, 0.06), 0.85, rng.randf_range(-0.06, 0.06)))
		x = xe
	var ln := x1 - x0
	mb.box("concrete", Vector3((x0 + x1) * 0.5, y - 0.16, 0), Vector3(ln, 0.28, HW * 2 + 0.5), CONC, Basis.IDENTITY, true)
	for z: float in [-3.0, -1.0, 1.0, 3.0]:
		mb.box("concrete", Vector3((x0 + x1) * 0.5, y - 0.85, z), Vector3(ln, 1.1, 0.42), CONC * 0.92, Basis.IDENTITY, true)
	c.collide_box(Transform3D.IDENTITY, Vector3((x0 + x1) * 0.5, y - 0.75, 0), Vector3(ln - 0.1, 1.40, HW * 2 + 0.4))
	# torn ends with bars reaching into the gap
	for end: float in [x0, x1]:
		if is_equal_approx(end, RAMP1):
			continue
		var d := -1.0 if end == x0 else 1.0
		for k in 22:
			rebar(Vector3(end, y - 0.08 - (k % 2) * 0.16, -HW + 0.2 + k * 0.42), Vector3(d * rng.randf_range(0.7, 1.5), rng.randf_range(-0.35, 0.25), rng.randf_range(-0.12, 0.12)))


## Steel plates somebody left at the edge. Nobody admits to stacking them like a stunt ramp.
func _kicker(x0: float, x1: float, h: float) -> void:
	var w := 2.4
	var a := Vector3(x0, DECK + 0.01, w); var b := Vector3(x1, DECK + h, w)
	var d := Vector3(x1, DECK + h, -w); var e := Vector3(x0, DECK + 0.01, -w)
	c.collide_faces(PackedVector3Array([a, b, d, a, d, e]))
	var n := 8
	for i in n:
		var p := a.lerp(b, float(i) / n); var q := a.lerp(b, float(i + 1) / n)
		var r := e.lerp(d, float(i + 1) / n); var s := e.lerp(d, float(i) / n)
		mb.quad("matte", p, q, r, s, Color(0.95, 0.62, 0.04) if i % 2 else Color(0.06, 0.06, 0.06))
	for s: float in [-1.0, 1.0]:
		var p := Vector3(x0, DECK, s * w); var q := Vector3(x1, DECK, s * w); var r := Vector3(x1, DECK + h, s * w)
		if s > 0:
			mb.tri("metal", p, q, r, RUST)
		else:
			mb.tri("metal", p, r, q, RUST)
	mb.quad("metal", Vector3(x1, DECK, w), Vector3(x1, DECK, -w), d, b, RUST)


func rebar(p: Vector3, d: Vector3) -> void:
	mb.cyl("metal", p, p + d, 0.022, 0.022, 4, RUST, false)


func _pier(x: float, top: float, cap: bool) -> void:
	mb.cyl("concrete", Vector3(x, -0.05, 0), Vector3(x, top - 1.2, 0), 1.0, 1.0, 20, CONC, false)
	mb.box("concrete", Vector3(x, 0.35, 0), Vector3(3.2, 0.8, 3.2), CONC * 0.85)
	var h := [Vector3(0, -1.6, 1.0), Vector3(0, -0.6, 3.9), Vector3(0, 0, 3.9), Vector3(0, 0, -3.9), Vector3(0, -0.6, -3.9), Vector3(0, -1.6, -1.0)]
	for s: float in [-1.0, 1.0]:
		for k in range(1, 5):
			var a: Vector3 = Vector3(x + s * 0.95, top, 0) + h[0]
			var b: Vector3 = Vector3(x + s * 0.95, top, 0) + h[k]
			var d: Vector3 = Vector3(x + s * 0.95, top, 0) + h[k + 1]
			if (b - a).cross(d - a).x * s > 0:
				mb.tri("concrete", a, b, d, CONC)
			else:
				mb.tri("concrete", a, d, b, CONC)
	for k in 6:
		var a: Vector3 = h[k]
		var b: Vector3 = h[(k + 1) % 6]
		mb.quad("concrete", Vector3(x + 0.95, top, 0) + a, Vector3(x - 0.95, top, 0) + a, Vector3(x - 0.95, top, 0) + b, Vector3(x + 0.95, top, 0) + b, CONC)
	if not cap:
		for k in 16:
			rebar(Vector3(x - 0.7 + (k % 2) * 1.4, top, -3.5 + (k / 2) * 1.0), Vector3(rng.randf_range(-0.1, 0.1), 1.3, rng.randf_range(-0.1, 0.1)))
	c.collide_cyl(Vector3(x, 0, 0), 1.05, top)
	c.collide_box(Transform3D.IDENTITY, Vector3(x, 0.35, 0), Vector3(3.2, 0.8, 3.2))
	c.collide_box(Transform3D.IDENTITY, Vector3(x, top - 0.5, 0), Vector3(1.9, 1.0, 7.8))


func _girders_only(x0: float, x1: float) -> void:
	for z: float in [-3.0, 1.0]:
		mb.box("concrete", Vector3((x0 + x1) * 0.5, DECK - 1.35, z), Vector3(x1 - x0, 1.1, 0.42), CONC * 0.95, Basis.IDENTITY, true)
		c.collide_box(Transform3D.IDENTITY, Vector3((x0 + x1) * 0.5, DECK - 1.35, z), Vector3(x1 - x0, 1.1, 0.42))
		for k in 24:
			rebar(Vector3(x0 + 0.4 + k * 0.66, DECK - 0.8, z), Vector3(0, 0.42, 0))
	# timber and steel staging under the unfinished span
	for x in range(int(x0) + 1, int(x1), 3):
		for z: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
			mb.cyl("metal", Vector3(x, 0, z), Vector3(x, DECK - 1.95, z), 0.035, 0.035, 5, Color(0.45, 0.30, 0.16), false)
		for y: float in [1.6, 3.4, 5.2]:
			mb.cyl("metal", Vector3(x, y, -4), Vector3(x, y, 4), 0.028, 0.028, 4, Color(0.45, 0.30, 0.16), false)
			mb.cyl("metal", Vector3(x, y, -4), Vector3(minf(x + 3, x1), y, -4), 0.028, 0.028, 4, Color(0.45, 0.30, 0.16), false)
			mb.cyl("metal", Vector3(x, y, 4), Vector3(minf(x + 3, x1), y, 4), 0.028, 0.028, 4, Color(0.45, 0.30, 0.16), false)
	c.collide_box(Transform3D.IDENTITY, Vector3((x0 + x1) * 0.5, 2.8, 0), Vector3(x1 - x0 - 1.0, 5.6, 8.2))


func _stub_pillar(x: float, h: float) -> void:
	mb.box("concrete", Vector3(x, 0.35, 0), Vector3(3.2, 0.8, 3.2), CONC * 0.85)
	mb.cyl("concrete", Vector3(x, 0.3, 0), Vector3(x, h, 0), 1.0, 1.0, 20, CONC)
	for k in 18:
		var a := TAU * k / 18.0
		var p := Vector3(x + cos(a) * 0.85, h, sin(a) * 0.85)
		rebar(p, Vector3(cos(a) * 0.15 + rng.randf_range(-0.1, 0.1), rng.randf_range(2.2, 2.9), sin(a) * 0.15))
	for y in 3:
		for k in 12:
			var a := Vector2.from_angle(TAU * k / 12.0) * 0.92
			var b := Vector2.from_angle(TAU * (k + 1) / 12.0) * 0.92
			mb.cyl("metal", Vector3(x + a.x, h + 0.5 + y * 0.6, a.y), Vector3(x + b.x, h + 0.5 + y * 0.6, b.y), 0.016, 0.016, 4, RUST, false)
	c.collide_cyl(Vector3(x, 0, 0), 1.6, h + 1.5)


func barricade(p: Vector3, yaw: float, board := -1) -> void:
	mb.xf = Transform3D(Basis(Vector3.UP, yaw), p)
	for s: float in [-0.85, 0.85]:
		mb.cyl("metal", Vector3(s, 0, 0.32), Vector3(s, 1.1, 0), 0.025, 0.025, 5, Color(0.7, 0.7, 0.7))
		mb.cyl("metal", Vector3(s, 0, -0.32), Vector3(s, 1.1, 0), 0.025, 0.025, 5, Color(0.7, 0.7, 0.7))
	for y: float in [0.55, 0.95]:
		for k in 6:
			mb.box("paint", Vector3(-0.92 + k * 0.37, y, 0), Vector3(0.36, 0.22, 0.04), Color(0.85, 0.08, 0.05) if k % 2 == 0 else Color(0.92, 0.92, 0.90), Basis.IDENTITY, true)
	mb.cyl("neon", Vector3(0, 1.08, 0), Vector3(0, 1.22, 0), 0.06, 0.05, 8, Color(1.0, 0.45, 0.02))
	if board >= 0:
		SignAtlas.put(mb, board, Vector3(0, 1.62, 0.03), 2.2, 0.62)
		mb.box("metal", Vector3(0, 1.62, 0.0), Vector3(2.24, 0.66, 0.03), Color(0.5, 0.5, 0.5))
		for s: float in [-0.85, 0.85]:
			mb.cyl("metal", Vector3(s, 1.0, 0), Vector3(s, 1.95, -0.02), 0.025, 0.025, 5, Color(0.7, 0.7, 0.7))
	c.collide_box(mb.xf, Vector3(0, 0.6, 0), Vector3(1.9, 1.2, 0.3))
	mb.xf = Transform3D.IDENTITY


func cone(p: Vector3) -> void:
	mb.box("rubber", p + Vector3(0, 0.02, 0), Vector3(0.36, 0.05, 0.36), Color(0.05, 0.05, 0.05))
	mb.cyl("matte", p, p + Vector3(0, 0.68, 0), 0.15, 0.03, 10, Color(0.95, 0.28, 0.04))
	mb.cyl("matte", p + Vector3(0, 0.3, 0), p + Vector3(0, 0.44, 0), 0.097, 0.075, 10, Color(0.95, 0.95, 0.92), false)


func _site() -> void:
	var S := SignAtlas.S
	# ramp mouth: closed on paper, open in practice
	barricade(Vector3(82.5, 0, -3.4), -PI / 2, S.WORK)
	barricade(Vector3(82.5, 0, 3.4), -PI / 2)
	barricade(Vector3(72.0, 0, -1.4), -PI / 2, S.SLOW)
	# the big project board everyone laughs at
	mb.xf = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(78.5, 0, 6.6))
	for s: float in [-2.4, 2.4]:
		mb.cyl("metal", Vector3(s, 0, 0), Vector3(s, 4.6, 0), 0.07, 0.07, 6, Color(0.5, 0.5, 0.52))
	mb.box("metal", Vector3(0, 3.6, 0.05), Vector3(6.2, 1.75, 0.06), Color(0.4, 0.4, 0.42), Basis.IDENTITY, true)
	SignAtlas.put(mb, S.FLYOVER, Vector3(0, 3.6, 0.09), 6.0, 1.6)
	mb.xf = Transform3D.IDENTITY
	c.collide_box(Transform3D.IDENTITY, Vector3(78.5, 2.0, 6.6), Vector3(0.4, 4, 5.4))
	# plastic barriers and cones along both diversions
	for x in range(92, 246, 6):
		if absf(x - 152.0) < 8.0:
			continue
		for s: float in [-1.0, 1.0]:
			var z := s * (8.9 if x < 226 else 8.9)
			if x % 12 == 8:
				mb.box("paint", Vector3(x, 0.42, z), Vector3(1.9, 0.84, 0.34), Color(0.88, 0.25, 0.04) if (x / 6) % 2 == 0 else Color(0.9, 0.9, 0.88))
				mb.box("paint", Vector3(x, 0.10, z), Vector3(2.0, 0.2, 0.6), Color(0.88, 0.25, 0.04))
				c.collide_box(Transform3D.IDENTITY, Vector3(x, 0.42, z), Vector3(1.9, 0.84, 0.4))
			else:
				cone(Vector3(x, 0, z + rng.randf_range(-0.2, 0.2)))
	barricade(Vector3(118, 0, -19.4), PI * 0.5, S.POTHOLE)
	barricade(Vector3(200, 0, 19.4), PI * 0.5, S.POTHOLE)
	# heaps of sand, gravel and murram
	for q: Array in [[Vector3(146, 0, -6.6), Vector3(3.0, 1.8, 2.0), Color(0.78, 0.62, 0.40)], [Vector3(182, 0, 2.5), Vector3(4.2, 2.6, 3.4), Color(0.80, 0.64, 0.42)],
			[Vector3(183, 0, -5.0), Vector3(2.8, 1.7, 2.6), Color(0.48, 0.47, 0.46)], [Vector3(201, 0, -6.2), Vector3(3.4, 1.9, 2.2), Color(0.50, 0.24, 0.13)],
			[Vector3(130, 0, 22.5), Vector3(4.0, 2.2, 3.2), Color(0.48, 0.47, 0.46)], [Vector3(178, 0, -23.5), Vector3(4.5, 2.4, 3.4), Color(0.50, 0.24, 0.13)]]:
		if c.is_free(Transform3D(Basis.IDENTITY, q[0]), 3, 3) or absf(q[0].z) < 10:
			VehicleModels.mound(mb, q[0], q[1], q[2])
			c.collide_box(Transform3D.IDENTITY, q[0] + Vector3(0, q[1].y * 0.35, 0), Vector3(q[1].x * 1.2, q[1].y * 0.7, q[1].z * 1.2))
	# rebar bundles, pipes, cement bags, precast girders on the ground
	for k in 14:
		mb.cyl("metal", Vector3(193, 0.08 + (k / 5) * 0.09, 4.6 + (k % 5) * 0.12), Vector3(204, 0.08 + (k / 5) * 0.09, 4.8 + (k % 5) * 0.12), 0.035, 0.035, 5, RUST)
	for k in 5:
		var y := 0.55 if k < 3 else 1.5
		var z := -5.8 + (k % 3) * 1.12 + (0.56 if k >= 3 else 0.0)
		mb.cyl("concrete", Vector3(216, y, z), Vector3(219.4, y, z), 0.55, 0.55, 16, CONC, false)
		mb.cyl("matte", Vector3(216.05, y, z), Vector3(219.35, y, z), 0.42, 0.42, 14, Color(0.05, 0.05, 0.05))
	c.collide_box(Transform3D.IDENTITY, Vector3(217.7, 0.9, -4.7), Vector3(3.4, 1.8, 3.4))
	for k in 18:
		mb.box("matte", Vector3(168 + (k % 6) * 0.62, 0.1 + (k / 6) * 0.19, -5.4 + rng.randf_range(-0.05, 0.05)), Vector3(0.58, 0.18, 0.4), Color(0.70, 0.68, 0.60))
	mb.box("concrete", Vector3(222, 0.6, -13.0 - 11.5), Vector3(20, 1.1, 0.5), CONC * 0.95)
	c.collide_box(Transform3D.IDENTITY, Vector3(222, 0.6, -24.5), Vector3(20, 1.1, 0.5))
	# machines
	for q: Array in [[Vector3(182, 0, 7.4), 0.3], [Vector3(206, 0, -3.0), 2.4]]:
		mb.xf = Transform3D(Basis(Vector3.UP, q[1]), q[0])
		VehicleModels.excavator(mb)
		c.collide_box(mb.xf, Vector3(0, 1.4, 0), Vector3(2.3, 2.8, 5.6))
		c.jcbs.append(q[0])
	mb.xf = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(197, 0, 1.0))
	VehicleModels.truck(mb, true, Color(0.9, 0.55, 0.05))
	c.collide_box(mb.xf, Vector3(0, 1.4, 0), Vector3(2.4, 2.8, 7.2))
	mb.xf = Transform3D(Basis(Vector3.UP, PI / 2 + 0.1), Vector3(123, 0, 26.5))
	VehicleModels.truck(mb, true, Color(0.12, 0.3, 0.6))
	c.collide_box(mb.xf, Vector3(0, 1.4, 0), Vector3(2.4, 2.8, 7.2))
	# tower crane
	var k0 := Vector3(222, 0, 26)
	mb.xf = Transform3D(Basis.IDENTITY, k0)
	var y := Color(0.93, 0.62, 0.05)
	for sx: float in [-0.7, 0.7]:
		for sz: float in [-0.7, 0.7]:
			mb.cyl("paint", Vector3(sx, 0, sz), Vector3(sx, 30, sz), 0.08, 0.08, 4, y, false)
	for h in 15:
		var a := h * 2.0
		mb.cyl("paint", Vector3(-0.7, a, -0.7), Vector3(0.7, a + 2, -0.7), 0.04, 0.04, 4, y, false)
		mb.cyl("paint", Vector3(-0.7, a, 0.7), Vector3(0.7, a + 2, 0.7), 0.04, 0.04, 4, y, false)
		mb.cyl("paint", Vector3(-0.7, a, 0.7), Vector3(-0.7, a + 2, -0.7), 0.04, 0.04, 4, y, false)
		mb.cyl("paint", Vector3(0.7, a, -0.7), Vector3(0.7, a + 2, 0.7), 0.04, 0.04, 4, y, false)
	mb.box("paint", Vector3(0, 30.6, 0), Vector3(1.8, 1.2, 1.8), y)
	var jib := Vector3(-0.35, 0, -0.94).normalized()
	for o: float in [-0.5, 0.5]:
		mb.cyl("paint", Vector3(o, 31, 0) - jib * 10, Vector3(o, 31, 0) + jib * 34, 0.07, 0.07, 4, y, false)
	mb.cyl("paint", Vector3(0, 32.2, 0), Vector3(0, 31.6, 0) + jib * 34, 0.07, 0.07, 4, y, false)
	for h in 17:
		mb.cyl("paint", Vector3(-0.5, 31, 0) + jib * h * 2, Vector3(0, 32.15, 0) + jib * (h * 2 + 1), 0.03, 0.03, 4, y, false)
		mb.cyl("paint", Vector3(0.5, 31, 0) + jib * (h * 2 + 2), Vector3(0, 32.15, 0) + jib * (h * 2 + 1), 0.03, 0.03, 4, y, false)
	mb.cyl("paint", Vector3(0, 31, 0), Vector3(0, 36, 0), 0.12, 0.05, 4, y, false)
	mb.wire(Vector3(0, 36, 0), Vector3(0, 32, 0) + jib * 26, 0.1, 0.03)
	mb.wire(Vector3(0, 36, 0), Vector3(0, 31.2, 0) - jib * 9, 0.1, 0.03)
	mb.box("concrete", Vector3(0, 30.4, 0) - jib * 9, Vector3(1.6, 1.8, 1.6), CONC)
	mb.cyl("matte", Vector3(0, 31, 0) + jib * 24, Vector3(0, 13, 0) + jib * 24, 0.03, 0.03, 4, Color(0.05, 0.05, 0.05), false)
	mb.box("concrete", Vector3(0, 12.4, 0) + jib * 24, Vector3(3.0, 0.5, 1.2), CONC, Basis.IDENTITY, true)
	mb.xf = Transform3D.IDENTITY
	c.collide_box(Transform3D.IDENTITY, k0 + Vector3(0, 15, 0), Vector3(1.8, 30, 1.8))
	c.collide_box(Transform3D(Basis(Vector3.UP, atan2(jib.x, jib.z)), k0), Vector3(0, 31.6, 12), Vector3(1.2, 1.6, 44))
	# site office
	mb.box("shutter", Vector3(108, 1.35, 24.5), Vector3(7, 2.7, 2.8), Color(0.16, 0.34, 0.58))
	mb.box("window", Vector3(108, 1.6, 23.08), Vector3(1.6, 0.9, 0.04), Color(0.3, 0.6, 0.2, 1.0))
	c.collide_box(Transform3D.IDENTITY, Vector3(108, 1.35, 24.5), Vector3(7, 2.7, 2.8))
	for w: Vector3 in [Vector3(143, 0, -7), Vector3(159, 0, 7), Vector3(170, 0, -7.2), Vector3(186, 0, -7.6), Vector3(193, 0, 6.6), Vector3(209, 0, 5.8), Vector3(234, 0, 5), Vector3(236, 0, -4), Vector3(112, 0, 22), Vector3(133, 0, -7.3), Vector3(146, DECK, 2.0), Vector3(172, DECK, -2.5)]:
		c.workers.append(w)
	c.dust_cloud(Vector3(182, 1.0, 3), 34, Vector3(12, 0.8, 5), 1.0)
	c.dust_cloud(Vector3(206, 1.0, -2), 26, Vector3(9, 0.8, 5), 0.9)
	c.dust_cloud(Vector3(150, 0.8, 0), 26, Vector3(16, 0.6, 14), 0.9)
	c.dust_cloud(Vector3(104, 0.8, 0), 18, Vector3(16, 0.5, 16), 0.8)
	c.pedhas.append(Vector3(170, DECK + 1.2, 0))
	c.pedhas.append(Vector3(204, DECK + 0.7, 0))
	c.pedhas.append(k0 + Vector3(0, 38, 0))
