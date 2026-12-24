class_name RoadBuilder
extends RefCounted
## Ground, road ribbons, junctions, markings, footpaths, medians, potholes, breakers and signals.

const WHITE := Color(0.88, 0.88, 0.84)
const YELLOW := Color(0.93, 0.70, 0.10)

var c: Node3D
var net: RoadNet
var rng: RandomNumberGenerator
var faces := PackedVector3Array()


func _init(city: Node3D) -> void:
	c = city; net = city.net; rng = city.rng


func build() -> void:
	_ground()
	for e in net.edges:
		if e.zone != "ring":
			_ribbon(e)
			_markings(e)
			if c.has_walk(e):
				_footpaths(e)
			_damage(e)
	_junctions()
	_roundabout()
	c.collide_faces(faces)
	_pothole_mesh()
	_breaker_mesh()
	_signals()


static func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Quad with automatic winding so that it faces `up`.
func q(mb: MeshBuilder, mat: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, up := Vector3.UP) -> void:
	if (p1 - p0).cross(p2 - p0).dot(up) >= 0.0:
		mb.quad(mat, p0, p1, p2, p3, col)
	else:
		mb.quad(mat, p3, p2, p1, p0, col)


func _ground() -> void:
	var s := 26.0
	var mb := MeshBuilder.new()
	var surf := mb.surf("ground")
	var n := 66
	var o := Vector2(-900, -870)
	for j in n + 1:
		for i in n + 1:
			var p := o + Vector2(i, j) * s
			var city_core := Rect2(-170, -205, 470, 410)
			var d := maxf(maxf(city_core.position.x - p.x, p.x - city_core.end.x), maxf(city_core.position.y - p.y, p.y - city_core.end.y))
			var hills := smoothstep(300.0, 560.0, d) * (18.0 + 26.0 * (sin(p.x * 0.011) * cos(p.y * 0.013) + 0.6))
			surf.v.append(Vector3(p.x, -0.05 + maxf(hills, 0.0), p.y))
			surf.n.append(Vector3.UP)
			surf.c.append(Color(clampf(d / 70.0, 0.0, 1.0), 0, 0))
			surf.uv.append(Vector2.ZERO)
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for k: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				surf.i.append(k)
	mb.instance(c, "Ground", false)


func _ribbon(e: RoadNet.Edge) -> void:
	var mat := "road" if e.kind == "asphalt" else "dirt"
	var col := Color(e.damage, e.dust, e.hw / 20.0)
	var y := -0.018 + e.id * 0.0004
	var s0 := e.trim_a - 0.3
	var s1 := e.length - e.trim_b + 0.3
	var n := maxi(1, int((s1 - s0) / 4.0))
	var pp := Vector2.ZERO
	var pl := Vector2.ZERO
	var ps := 0.0
	for i in n + 1:
		var s := lerpf(s0, s1, float(i) / n)
		var p := net.at(e, s)
		var l := RoadNet.left(net.dir(e, s)) * e.hw
		if i > 0:
			var mb: MeshBuilder = c.mb_at(v3(p, 0))
			mb.quad(mat, v3(pp - pl, y), v3(p - l, y), v3(p + l, y), v3(pp + pl, y), col)
			var uv := mb.surf(mat).uv
			var k := uv.size()
			uv[k - 4] = Vector2(-e.hw, ps); uv[k - 3] = Vector2(-e.hw, s)
			uv[k - 2] = Vector2(e.hw, s); uv[k - 1] = Vector2(e.hw, ps)
			mb.surf(mat).uv = uv
		pp = p; pl = l; ps = s


func _junctions() -> void:
	for n: String in net.nodes:
		if n in ["RA", "RB", "RN", "RE", "RS"]:
			continue
		var pts := PackedVector2Array()
		var mat := "dirt"
		var dmg := 0.0
		for e in net.edges:
			for side in 2:
				if (e.a if side == 0 else e.b) != n:
					continue
				var s := e.trim_a if side == 0 else e.length - e.trim_b
				var p := net.at(e, s)
				var l := RoadNet.left(net.dir(e, s)) * e.hw
				pts.append(p + l); pts.append(p - l)
				if e.kind == "asphalt":
					mat = "road"
				dmg = maxf(dmg, e.damage)
		var hull := Geometry2D.convex_hull(pts)
		var ctr := Vector2.ZERO
		for i in hull.size() - 1:
			ctr += hull[i]
		ctr /= hull.size() - 1
		var mb: MeshBuilder = c.mb_at(v3(ctr, 0))
		var y := 0.002
		for i in hull.size() - 1:
			var a := v3(ctr, y)
			var b := v3(hull[i], y)
			var d := v3(hull[i + 1], y)
			if (b - a).cross(d - a).y > 0:
				mb.tri(mat, a, b, d, Color(dmg * 0.6, 0.25, 1.0))
			else:
				mb.tri(mat, a, d, b, Color(dmg * 0.6, 0.25, 1.0))
			c.mark(hull[i].lerp(ctr, 0.4), hull[i].distance_to(ctr) * 0.45, 1 if mat == "road" else 2, c.surface)


func dash(e: RoadNet.Edge, off: float, s0: float, s1: float, w: float, col: Color) -> void:
	var a := net.at(e, s0) + RoadNet.left(net.dir(e, s0)) * off
	var b := net.at(e, s1) + RoadNet.left(net.dir(e, s1)) * off
	var l := RoadNet.left((b - a).normalized()) * w * 0.5
	q(c.mb_at(v3(a, 0)), "mark", v3(a - l, 0.006), v3(b - l, 0.006), v3(b + l, 0.006), v3(a + l, 0.006), col)


func _markings(e: RoadNet.Edge) -> void:
	if e.kind != "asphalt" or e.zone in ["village", "res"]:
		return
	var s := e.trim_a + 8.0
	var end := e.length - e.trim_b - 8.0
	while s + 3.0 < end:
		if e.hw >= 7.0:
			for o: float in [-4.15, 4.15]:
				dash(e, o, s, s + 3.0, 0.14, WHITE)
			for o: float in [-7.5, 7.5]:
				dash(e, o, s, s + 7.8, 0.13, YELLOW)
		elif e.zone != "site":
			dash(e, 0.0, s, s + 3.0, 0.14, WHITE)
		elif rng.randf() < 0.35:
			dash(e, 0.0, s, s + 2.0, 0.14, WHITE)
		s += 8.0
	for n: String in [e.a, e.b]:
		if not n in RoadNet.SIGNALS:
			continue
		var from_a := n == e.a
		var t := e.trim_a if from_a else e.trim_b
		var x := -e.hw + 0.8
		while x < e.hw - 0.4:
			var a := t + 1.0
			var b := t + 3.8
			dash(e, x, a if from_a else e.length - b, b if from_a else e.length - a, 0.5, WHITE)
			x += 1.05
		# stop line on the incoming (left-hand) half
		if not e.oneway or not from_a:
			var ss := t + 5.0 if from_a else e.length - t - 5.0
			var side := -1.0 if from_a else 1.0
			var p := net.at(e, ss)
			var d := net.dir(e, ss)
			var l := RoadNet.left(d) * side
			var lo := 0.5 if not e.oneway else -e.hw + 0.4
			var p0 := p + l * lo
			var p1 := p + l * (e.hw - 0.4)
			q(c.mb_at(v3(p, 0)), "mark", v3(p0 - d * 0.2, 0.006), v3(p1 - d * 0.2, 0.006), v3(p1 + d * 0.2, 0.006), v3(p0 + d * 0.2, 0.006), WHITE)


## Raised strip along [o0, o1] metres to the left of the centre line.
func strip(e: RoadNet.Edge, o0: float, o1: float, h: float, s0: float, s1: float, mat := "paver", check := true) -> PackedVector2Array:
	var line := PackedVector2Array()
	var n := maxi(1, int((s1 - s0) / 4.0))
	var was := false
	for i in n:
		var a := lerpf(s0, s1, float(i) / n)
		var b := lerpf(s0, s1, float(i + 1) / n)
		var la := RoadNet.left(net.dir(e, a))
		var lb := RoadNet.left(net.dir(e, b))
		var pa := net.at(e, a)
		var pb := net.at(e, b)
		var ok := true
		if check:
			for t: float in [0.0, 0.5, 1.0]:
				var m := pa.lerp(pb, t) + la * (o0 + o1) * 0.5
				if c.surface_at(m) != 0 and _other_road(m, e):
					ok = false
		if ok:
			var a0 := v3(pa + la * o0, h); var a1 := v3(pa + la * o1, h)
			var b0 := v3(pb + lb * o0, h); var b1 := v3(pb + lb * o1, h)
			var dn := Vector3.DOWN * (h + 0.05)
			var mb: MeshBuilder = c.mb_at(a0)
			var out := v3(la, 0) * signf(o1 - o0)
			q(mb, mat, a0, b0, b1, a1, Color.WHITE)
			q(mb, mat, a0 + dn, b0 + dn, b0, a0, Color.WHITE, -out)
			q(mb, mat, a1 + dn, b1 + dn, b1, a1, Color.WHITE, out)
			var d := v3((pb - pa).normalized(), 0)
			q(mb, mat, a0 + dn, a1 + dn, a1, a0, Color.WHITE, -d)
			q(mb, mat, b0 + dn, b1 + dn, b1, b0, Color.WHITE, d)
			# physics: a gentle lip lets wheels climb the kerb
			var r := v3(la, 0) * signf(o1 - o0) * 0.22
			for f: Vector3 in [a0 + r, b0 + r, b1, a0 + r, b1, a1, a0 + dn, b0 + dn, b0 + r, a0 + dn, b0 + r, a0 + r]:
				faces.append(f)
			if not was:
				line.append(pa + la * (o0 + o1) * 0.5)
			line.append(pb + lb * (o0 + o1) * 0.5)
		was = ok
	return line


func _other_road(p: Vector2, e: RoadNet.Edge) -> bool:
	for o in net.edges:
		if o == e:
			continue
		for i in o.pts.size() - 1:
			if absf(o.pts[i].x - p.x) < 14.0 and absf(o.pts[i].y - p.y) < 14.0:
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, o.pts[i], o.pts[i + 1])) < o.hw + 1.3:
					return true
	return false


func _footpaths(e: RoadNet.Edge) -> void:
	var s0 := e.trim_a + 0.5
	var s1 := e.length - e.trim_b - 0.5
	for side: float in [1.0, -1.0]:
		var ln := strip(e, side * e.hw, side * (e.hw + 2.6), 0.13, s0, s1)
		if ln.size() > 3:
			c.walks.append({"pts": ln, "zone": e.zone})
	if e.hw >= 7.0:
		strip(e, -0.45, 0.45, 0.30, s0 + 7.0, s1 - 7.0, "paver", false)


func _damage(e: RoadNet.Edge) -> void:
	var usable := e.length - e.trim_a - e.trim_b - 6.0
	if usable < 6.0:
		return
	if e.zone in ["res", "market", "station"] and e.length > 45.0:
		for f: float in ([0.3, 0.72] if e.length > 85.0 else [0.5]):
			c.add_breaker(net.at(e, e.length * f), net.dir(e, e.length * f), e.hw)
	var n := int(usable * e.damage * 0.13) + 1
	for i in n:
		var s := e.trim_a + 3.0 + rng.randf() * usable
		var p := net.at(e, s) + RoadNet.left(net.dir(e, s)) * rng.randf_range(-0.78, 0.78) * e.hw
		var k := rng.randf() + (0.25 if e.zone in ["site", "village"] else 0.0)
		var r := rng.randf_range(0.42, 0.62)
		var d := rng.randf_range(0.05, 0.08)
		if k > 0.85:
			r = rng.randf_range(1.35, 2.0); d = rng.randf_range(0.13, 0.18)
		elif k > 0.45:
			r = rng.randf_range(0.75, 1.15); d = rng.randf_range(0.09, 0.13)
		if e.hw >= 7.0 and absf((p - net.at(e, s)).length()) < 1.4:
			continue
		var clash := false
		for h: Dictionary in c.potholes:
			if h.pos.distance_to(p) < h.r + r:
				clash = true
		for b: Dictionary in c.breakers:
			if b.pos.distance_to(p) < b.hw + r + 0.5:
				clash = true
		if not clash:
			c.add_pothole(p, r, d, rng.randf() < 0.3)


func _pothole_mesh() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var pl := PlaneMesh.new()
	pl.size = Vector2(2, 2)
	pl.material = Mats.get_mat("pothole")
	mm.mesh = pl
	mm.instance_count = c.potholes.size()
	for i in c.potholes.size():
		var h: Dictionary = c.potholes[i]
		var r: float = h.r
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(r, 1, r)), v3(h.pos, 0.010)))
		var near := net.nearest(h.pos)
		var dirt: bool = not near.is_empty() and near.edge.kind == "dirt"
		mm.set_instance_custom_data(i, Color(h.depth * 1.5, (1.0 if h.water else 0.0) + (2.0 if dirt else 0.0), rng.randf(), r))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = "Potholes"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(mi)


func _breaker_mesh() -> void:
	for b: Dictionary in c.breakers:
		var d: Vector2 = b.dir
		var l := RoadNet.left(d)
		var mb: MeshBuilder = c.mb_at(v3(b.pos, 0))
		var x: float = -b.hw + 0.25
		var k := 0
		while x < b.hw - 0.3:
			var col := Color(0.90, 0.68, 0.10) if k % 2 == 0 else Color(0.07, 0.07, 0.07)
			for i in 6:
				var a := -0.9 + i * 0.3
				var z := a + 0.3
				var ya := 0.10 * (0.5 + 0.5 * cos(PI * a / 0.9))
				var yz := 0.10 * (0.5 + 0.5 * cos(PI * z / 0.9))
				q(mb, "mark" if k % 2 == 0 else "concrete", v3(b.pos + l * x + d * a, ya + 0.004), v3(b.pos + l * (x + 0.5) + d * a, ya + 0.004), v3(b.pos + l * (x + 0.5) + d * z, yz + 0.004), v3(b.pos + l * x + d * z, yz + 0.004), col)
				if k % 2 == 0:
					q(mb, "concrete", v3(b.pos + l * x + d * a, ya), v3(b.pos + l * (x + 0.5) + d * a, ya), v3(b.pos + l * (x + 0.5) + d * z, yz), v3(b.pos + l * x + d * z, yz), Color(0.1, 0.1, 0.1))
			x += 0.5
			k += 1


func _roundabout() -> void:
	var o := RoadNet.RING
	var mb: MeshBuilder = c.mb_at(v3(o, 0))
	var R := RoadNet.RING_R + 5.0
	var ri := RoadNet.RING_R - 5.0
	var n := 40
	c.mark(o, R, c.ROAD)
	c.mark(o, R, 1, c.surface)
	for i in n:
		var a := Vector2.from_angle(TAU * i / n)
		var b := Vector2.from_angle(TAU * (i + 1) / n)
		q(mb, "road", v3(o + a * ri, 0.001), v3(o + b * ri, 0.001), v3(o + b * R, 0.001), v3(o + a * R, 0.001), Color(0.3, 0.3, 1.0))
		q(mb, "mark", v3(o + a * (R - 0.6), 0.006), v3(o + b * (R - 0.6), 0.006), v3(o + b * (R - 0.45), 0.006), v3(o + a * (R - 0.45), 0.006), YELLOW)
		q(mb, "paver", v3(o + a * ri, -0.05), v3(o + b * ri, -0.05), v3(o + b * ri, 0.32), v3(o + a * ri, 0.32), Color.WHITE, v3(a, 0))
		q(mb, "paver", v3(o + a * ri, 0.32), v3(o + b * ri, 0.32), v3(o + b * (ri - 1.2), 0.32), v3(o + a * (ri - 1.2), 0.32), Color.WHITE)
		if i % 2 == 0:
			mb.tri("ground", v3(o, 0.31), v3(o + Vector2.from_angle(TAU * (i + 2) / n) * (ri - 1.2), 0.31), v3(o + a * (ri - 1.2), 0.31), Color(1, 0, 0))
	c.collide_cyl(v3(o, 0), ri, 0.32)
	# Kittur Chennamma-inspired plinth with a stylised horse and rider
	mb.cyl("concrete", v3(o, 0.3), v3(o, 1.2), 4.2, 4.0, 24, Color(0.72, 0.66, 0.58))
	mb.box("concrete", v3(o, 2.6), Vector3(2.2, 2.8, 3.6), Color(0.62, 0.42, 0.34))
	mb.box("concrete", v3(o, 4.1), Vector3(2.6, 0.25, 4.0), Color(0.75, 0.68, 0.58))
	c.collide_box(Transform3D.IDENTITY, v3(o, 2.0), Vector3(6.4, 4.0, 6.4))
	var br := Color(0.34, 0.24, 0.13)
	var old := mb.xf
	mb.xf = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 1.5), v3(o, 4.2))
	mb.loft("metal", [VehicleModels._ring(-0.75, 0.20, 0.92, 1.40), VehicleModels._ring(-0.4, 0.28, 0.80, 1.46), VehicleModels._ring(0.3, 0.26, 0.86, 1.42), VehicleModels._ring(0.8, 0.22, 0.88, 1.44), VehicleModels._ring(0.95, 0.1, 1.0, 1.35)], br)
	mb.cyl("metal", Vector3(0, 1.3, -0.65), Vector3(0, 2.0, -1.12), 0.20, 0.12, 8, br)
	mb.cyl("metal", Vector3(0, 2.02, -1.02), Vector3(0, 1.82, -1.52), 0.13, 0.08, 8, br)
	for s: float in [-1.0, 1.0]:
		mb.cyl("metal", Vector3(s * 0.15, 0.95, 0.7), Vector3(s * 0.15, 0.0, 0.75), 0.09, 0.05, 6, br)
	mb.cyl("metal", Vector3(0.15, 0.95, -0.6), Vector3(0.15, 0.0, -0.6), 0.08, 0.05, 6, br)
	mb.cyl("metal", Vector3(-0.15, 0.95, -0.6), Vector3(-0.15, 0.75, -1.1), 0.08, 0.06, 6, br)
	mb.cyl("metal", Vector3(-0.15, 0.75, -1.1), Vector3(-0.15, 0.4, -0.95), 0.06, 0.05, 6, br)
	mb.cyl("metal", Vector3(0, 1.4, 0), Vector3(0, 2.05, 0), 0.2, 0.18, 8, br)
	mb.ball("metal", Vector3(0, 2.28, 0), Vector3(0.12, 0.15, 0.13), br)
	mb.cyl("metal", Vector3(0.15, 1.95, 0), Vector3(0.35, 2.3, -0.35), 0.06, 0.05, 6, br)
	mb.cyl("metal", Vector3(0.35, 2.2, -0.35), Vector3(0.42, 3.1, -0.6), 0.02, 0.01, 5, br)
	mb.xf = old


func _signals() -> void:
	for n: String in RoadNet.SIGNALS:
		for e in net.edges:
			for side in 2:
				if (e.b if side == 0 else e.a) != n or (e.oneway and side == 1):
					continue
				var dn := 1.0 if side == 0 else -1.0
				var s := e.length - e.trim_b - 2.0 if side == 0 else e.trim_a + 2.0
				var d := net.dir(e, s) * dn
				var base := net.at(e, s) + RoadNet.left(d) * (e.hw + 0.7)
				var xf: Transform3D = c.pose(base, -d)   # +Z faces the approaching driver
				var mb: MeshBuilder = c.mb_at(xf.origin)
				mb.xf = xf
				mb.cyl("metal", Vector3.ZERO, Vector3(0, 5.8, 0), 0.10, 0.07, 8, Color(0.55, 0.57, 0.58))
				# local +X is the driver's right, which is over the road
				mb.cyl("metal", Vector3(0, 5.6, 0), Vector3(3.2, 5.8, 0), 0.06, 0.045, 6, Color(0.55, 0.57, 0.58))
				var lamps := []
				for h: Vector3 in [Vector3(0, 3.1, 0.18), Vector3(3.1, 5.2, 0.12)]:
					mb.box("matte", h, Vector3(0.36, 1.05, 0.24), Color(0.04, 0.04, 0.04))
					for k in 3:
						mb.cyl("matte", h + Vector3(0, 0.33 - k * 0.33, 0.12), h + Vector3(0, 0.33 - k * 0.33, 0.24), 0.135, 0.145, 10, Color(0.03, 0.03, 0.03), false)
						mb.cyl("matte", h + Vector3(0, 0.33 - k * 0.33, 0.11), h + Vector3(0, 0.33 - k * 0.33, 0.125), 0.12, 0.12, 10, [Color(0.2, 0.02, 0.02), Color(0.2, 0.12, 0.01), Color(0.01, 0.15, 0.06)][k])
				mb.xf = Transform3D.IDENTITY
				for k in 3:
					var lm := MeshBuilder.new()
					for h: Vector3 in [Vector3(0, 3.1, 0.18), Vector3(3.1, 5.2, 0.12)]:
						lm.cyl("glow", h + Vector3(0, 0.33 - k * 0.33, 0.12), h + Vector3(0, 0.33 - k * 0.33, 0.14), 0.12, 0.12, 12, [Color(1, 0.08, 0.05), Color(1, 0.65, 0.05), Color(0.1, 1, 0.45)][k])
					var mi := lm.instance(c, "Lamp", false)
					mi.transform = xf
					mi.visible = false
					lamps.append(mi)
				c.collide_cyl(xf.origin, 0.12, 5.0)
				c.signals.append({"node": n, "edge": e, "dir": int(dn), "group": 0 if absf(d.x) > absf(d.y) else 1, "lamps": lamps, "pos": net.at(e, s), "d": d})
