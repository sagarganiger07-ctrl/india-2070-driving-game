class_name MeshBuilder
extends RefCounted
## Batches procedural geometry into one ArrayMesh with one surface per material key.
## Faces are given counter-clockwise as seen from outside.

class Surf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var i := PackedInt32Array()

var surfs := {}
var xf := Transform3D.IDENTITY
## Browser version: parts under a metre go to a second set of smaller blocks (Vector2i cell -> MeshBuilder),
## which are only drawn near the player. Null keeps everything in this mesh.
var small: Variant = null
const SMALL := 1.0
const SMALL_CELL := 40.0


func _small_at(p: Vector3) -> MeshBuilder:
	p = xf * p
	var k := Vector2i(floori(p.x / SMALL_CELL), floori(p.z / SMALL_CELL))
	var d: Dictionary = small
	if not d.has(k):
		d[k] = MeshBuilder.new()
	(d[k] as MeshBuilder).xf = xf
	return d[k]


func surf(mat: String) -> Surf:
	if not surfs.has(mat):
		surfs[mat] = Surf.new()
	return surfs[mat]


func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color,
		uv0 := Vector2.ZERO, uv1 := Vector2.ONE) -> void:
	var s := surf(mat)
	a = xf * a; b = xf * b; c = xf * c; d = xf * d
	var nn := (b - a).cross(c - a).normalized()
	var k := s.v.size()
	s.v.append(a); s.v.append(b); s.v.append(c); s.v.append(d)
	for _j in 4:
		s.n.append(nn); s.c.append(col)
	# a = bottom-left, b = bottom-right, c = top-right, d = top-left (v grows downwards)
	s.uv.append(Vector2(uv0.x, uv1.y)); s.uv.append(uv1)
	s.uv.append(Vector2(uv1.x, uv0.y)); s.uv.append(uv0)
	for j: int in [0, 2, 1, 0, 3, 2]:
		s.i.append(k + j)


func tri(mat: String, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var s := surf(mat)
	a = xf * a; b = xf * b; c = xf * c
	var nn := (b - a).cross(c - a).normalized()
	var k := s.v.size()
	s.v.append(a); s.v.append(b); s.v.append(c)
	for _j in 3:
		s.n.append(nn); s.c.append(col); s.uv.append(Vector2.ZERO)
	s.i.append(k); s.i.append(k + 2); s.i.append(k + 1)


## Box from centre and size; UVs are in metres. `rot` is a local basis.
func box(mat: String, ctr: Vector3, size: Vector3, col: Color, rot := Basis.IDENTITY, bottom := false) -> void:
	if small != null and maxf(size.x, maxf(size.y, size.z)) < SMALL:
		_small_at(ctr).box(mat, ctr, size, col, rot, bottom)
		return
	# The city is mostly boxes, so this writes whole arrays at once instead of calling quad().
	var s := surf(mat)
	var o := xf * ctr
	var b := xf.basis * rot
	var x := b.x * size.x * 0.5
	var y := b.y * size.y * 0.5
	var z := b.z * size.z * 0.5
	var nx := y.cross(z).normalized()
	var ny := z.cross(x).normalized()
	var nz := x.cross(y).normalized()
	var p0 := o - x - y - z
	var p1 := o + x - y - z
	var p2 := o - x + y - z
	var p3 := o + x + y - z
	var p4 := o - x - y + z
	var p5 := o + x - y + z
	var p6 := o - x + y + z
	var p7 := o + x + y + z
	var k := s.v.size()
	s.v.append_array(PackedVector3Array([p4, p5, p7, p6, p1, p0, p2, p3, p5, p1, p3, p7, p0, p4, p6, p2, p6, p7, p3, p2]))
	s.n.append_array(PackedVector3Array([nz, nz, nz, nz, -nz, -nz, -nz, -nz, nx, nx, nx, nx, -nx, -nx, -nx, -nx, ny, ny, ny, ny]))
	var u := Vector2(size.x, size.y)
	var w := Vector2(size.z, size.y)
	var t := Vector2(size.x, size.z)
	var ua := Vector2(0, u.y)
	var ub := Vector2(u.x, 0)
	var wa := Vector2(0, w.y)
	var wb := Vector2(w.x, 0)
	var e := Vector2.ZERO
	s.uv.append_array(PackedVector2Array([ua, u, ub, e, ua, u, ub, e, wa, w, wb, e, wa, w, wb, e, Vector2(0, t.y), t, Vector2(t.x, 0), e]))
	var c := PackedColorArray()
	c.resize(24 if bottom else 20)
	c.fill(col)
	s.c.append_array(c)
	if bottom:
		s.v.append_array(PackedVector3Array([p0, p1, p5, p4]))
		s.n.append_array(PackedVector3Array([-ny, -ny, -ny, -ny]))
		s.uv.append_array(PackedVector2Array([Vector2(0, t.y), t, Vector2(t.x, 0), e]))
	for f in range(k, s.v.size(), 4):
		s.i.append_array(PackedInt32Array([f, f + 2, f + 1, f, f + 3, f + 2]))


func cyl(mat: String, p0: Vector3, p1: Vector3, r0: float, r1: float, segs: int, col: Color, caps := true) -> void:
	if small != null and maxf(p0.distance_to(p1), maxf(r0, r1) * 2.0) < SMALL:
		_small_at(p0).cyl(mat, p0, p1, r0, r1, segs, col, caps)
		return
	var ax := (p1 - p0).normalized()
	var u := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.9 else Vector3.RIGHT).normalized()
	var w := ax.cross(u)
	var s := surf(mat)
	var k := s.v.size()
	var ln := p0.distance_to(p1)
	for j in segs + 1:
		var a := TAU * j / segs
		var d := u * cos(a) + w * sin(a)
		var nn := (xf.basis * d).normalized()
		s.v.append(xf * (p0 + d * r0)); s.v.append(xf * (p1 + d * r1))
		for _q in 2:
			s.n.append(nn); s.c.append(col)
		s.uv.append(Vector2(a * r0, ln)); s.uv.append(Vector2(a * r0, 0))
	for j in segs:
		var b := k + j * 2
		for q: int in [0, 1, 2, 2, 1, 3]:
			s.i.append(b + q)
	if caps:
		for j in segs:
			var a0 := TAU * j / segs
			var a1 := TAU * (j + 1) / segs
			var d0 := u * cos(a0) + w * sin(a0)
			var d1 := u * cos(a1) + w * sin(a1)
			if r1 > 0.001:
				tri(mat, p1, p1 + d0 * r1, p1 + d1 * r1, col)
			if r0 > 0.001:
				tri(mat, p0, p0 + d1 * r0, p0 + d0 * r0, col)


## Smooth-shaded skin over rings of equal point count. Rings run front to back,
## points counter-clockwise when seen from the front (first ring).
func loft(mat: String, rings: Array, col: Color, cap_start := true, cap_end := true) -> void:
	var s := surf(mat)
	var k := s.v.size()
	var m: int = rings[0].size()
	var cnt := rings.size()
	for r in cnt:
		var ring: PackedVector3Array = rings[r]
		var r0: PackedVector3Array = rings[maxi(r - 1, 0)]
		var r1: PackedVector3Array = rings[mini(r + 1, cnt - 1)]
		for j in m:
			var tu := ring[(j + 1) % m] - ring[(j - 1 + m) % m]
			var tv := r1[j] - r0[j]
			var nn := tv.cross(tu)
			nn = (xf.basis * nn).normalized() if nn.length_squared() > 1e-9 else Vector3.UP
			s.v.append(xf * ring[j]); s.n.append(nn); s.c.append(col)
			s.uv.append(Vector2(float(j) / m, float(r) / cnt))
	for r in cnt - 1:
		for j in m:
			var a := k + r * m + j
			var b := k + r * m + (j + 1) % m
			var c := a + m
			var d := b + m
			for q: int in [a, b, c, b, d, c]:
				s.i.append(q)
	if cap_start:
		_cap(mat, rings[0], col, false)
	if cap_end:
		_cap(mat, rings[cnt - 1], col, true)


func _cap(mat: String, ring: PackedVector3Array, col: Color, flip: bool) -> void:
	var c := Vector3.ZERO
	for p in ring:
		c += p
	c /= ring.size()
	for j in ring.size():
		var a := ring[j]
		var b := ring[(j + 1) % ring.size()]
		if flip:
			tri(mat, c, b, a, col)
		else:
			tri(mat, c, a, b, col)


func ball(mat: String, ctr: Vector3, r: Vector3, col: Color, segs := 10, rows := 6) -> void:
	if small != null and maxf(r.x, maxf(r.y, r.z)) * 2.0 < SMALL:
		_small_at(ctr).ball(mat, ctr, r, col, segs, rows)
		return
	var s := surf(mat)
	var k := s.v.size()
	for i in rows + 1:
		var ph := PI * i / rows
		for j in segs + 1:
			var th := TAU * j / segs
			var d := Vector3(sin(ph) * cos(th), cos(ph), sin(ph) * sin(th))
			s.v.append(xf * (ctr + d * r)); s.n.append((xf.basis * (d / r)).normalized())
			s.c.append(col); s.uv.append(Vector2(float(j) / segs, float(i) / rows))
	for i in rows:
		for j in segs:
			var a := k + i * (segs + 1) + j
			var b := a + segs + 1
			for q: int in [a, b, a + 1, b, b + 1, a + 1]:
				s.i.append(q)


## Sagging cable drawn as a thin three-sided tube.
func wire(a: Vector3, b: Vector3, sag: float, r := 0.018, steps := 6) -> void:
	var prev := a
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var p := a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		cyl("matte", prev, p, r, r, 3, Color(0.05, 0.05, 0.05), false)
		prev = p


func is_empty() -> bool:
	return surfs.is_empty()


func commit(tint := Color.WHITE) -> ArrayMesh:
	var m := ArrayMesh.new()
	for key: String in surfs:
		var s: Surf = surfs[key]
		if s.i.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s.v
		arr[Mesh.ARRAY_NORMAL] = s.n
		arr[Mesh.ARRAY_COLOR] = s.c
		arr[Mesh.ARRAY_TEX_UV] = s.uv
		arr[Mesh.ARRAY_INDEX] = s.i
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, Mats.get_mat(key))
	return m


func instance(parent: Node, name := "Mesh", shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = commit()
	mi.name = name
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
