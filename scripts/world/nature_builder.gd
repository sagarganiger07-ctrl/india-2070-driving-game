class_name NatureBuilder
extends RefCounted
## Trees, coconut palms, crop fields and grass, all drawn through MultiMeshes.

var c: Node3D
var rng: RandomNumberGenerator


func _init(city: Node3D) -> void:
	c = city; rng = city.rng


func build() -> void:
	_fields()
	var tree: Array[Transform3D] = []
	var palm: Array[Transform3D] = []
	var bush: Array[Transform3D] = []
	var grass: Array[Transform3D] = []
	for e: RoadNet.Edge in c.net.edges:   # shade trees along streets
		if e.zone in ["ring", "site"]:
			continue
		for side: float in [1.0, -1.0]:
			var s := 8.0
			while s < e.length - 6.0:
				var p: Vector2 = c.net.at(e, s) + RoadNet.left(c.net.dir(e, s)) * side * (e.hw + rng.randf_range(4.0, 7.5))
				if rng.randf() < (0.8 if e.zone in ["village", "outer"] else 0.5):
					_try(p, tree if rng.randf() < 0.7 else palm, 1.2)
				s += rng.randf_range(8, 16)
	var tries := 0
	while tries < 3600:
		tries += 1
		var p := Vector2(rng.randf_range(-416, 336), rng.randf_range(-258, 274))
		var rural := p.x < -165 or p.y < -205 or p.y > 232 or p.x > 292 or (p.x > 75 and absf(p.y) > 30)
		if not rural and rng.randf() < 0.45:
			continue
		var r := rng.randf()
		if r < 0.13:
			_try(p, tree, 2.2)
		elif r < 0.20:
			_try(p, palm, 1.5)
		elif r < 0.45:
			_try(p, bush, 1.0, false)
		else:
			_try(p, grass, 0.8, false)
	# outer belt hides the edge of the playable area
	for i in 260:
		var a := TAU * i / 260.0
		var d := Vector2.from_angle(a)
		var p := Vector2(-40, 8) + Vector2(d.x * rng.randf_range(405, 470), d.y * rng.randf_range(292, 350))
		(tree if rng.randf() < 0.75 else palm).append(_xf(p, rng.randf_range(1.0, 1.6)))
	_emit("Trees", _tree_mesh(1), tree, true)
	_emit("Palms", _palm_mesh(), palm, true)
	_emit("Bushes", _bush_mesh(), bush, true, 130.0)
	_emit("Grass", _tuft_mesh(), grass, false, 80.0)
	c.stats["trees"] = tree.size() + palm.size()


func _xf(p: Vector2, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), Vector3(p.x, -0.05, p.y))


func _try(p: Vector2, to: Array[Transform3D], r: float, solid := true) -> void:
	var pose := Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y))
	if not c.is_free(pose, r * 2, r * 2) or c.surface_at(p) != 0:
		return
	to.append(_xf(p, rng.randf_range(0.8, 1.25)))
	if solid:
		c.occupy(pose, r, r, c.WALK)
		c.collide_cyl(Vector3(p.x, 0, p.y), 0.22, 4.0)


func _emit(nm: String, mesh: Mesh, xs: Array[Transform3D], shadow: bool, vis := 0.0) -> void:
	# split into blocks so that frustum culling and visibility ranges work
	var cells := {}
	for x in xs:
		var k := Vector2i(floori(x.origin.x / 130.0), floori(x.origin.z / 130.0))
		if not cells.has(k):
			cells[k] = []
		cells[k].append(x)
	for k: Vector2i in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = Game.compat   # that renderer draws instances black without colours
		mm.mesh = mesh
		mm.instance_count = cells[k].size()
		var o := Vector3(k.x * 130.0 + 65.0, 0, k.y * 130.0 + 65.0)
		for i in cells[k].size():
			var x: Transform3D = cells[k][i]
			x.origin -= o
			mm.set_instance_transform(i, x)
			if Game.compat:
				mm.set_instance_color(i, Color.WHITE)
			var v := rng.randf_range(0.78, 1.12)
			mm.set_instance_custom_data(i, Color(v * rng.randf_range(0.92, 1.18), v, v * rng.randf_range(0.7, 1.0), 1.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.name = "%s_%d_%d" % [nm, k.x, k.y]
		mi.position = o
		if not shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if vis > 0.0:
			mi.visibility_range_end = vis + 92.0
		c.add_child(mi)


func _card(mb: MeshBuilder, mat: String, p: Vector3, size: float, ctr: Vector3, shade: float) -> void:
	var b := Basis.from_euler(Vector3(rng.randf_range(-1.3, 1.3), rng.randf() * TAU, rng.randf_range(-0.6, 0.6)))
	var x := b.x * size * 0.5
	var y := b.y * size * 0.5
	mb.quad(mat, p - x - y, p + x - y, p + x + y, p - x + y, Color(shade, shade, shade))
	# normals point out of the crown for soft, rounded shading
	var s := mb.surf(mat)
	var n := ((p - ctr).normalized() + Vector3.UP * 0.35).normalized()
	for k in 4:
		s.n[s.n.size() - 1 - k] = n


func _tree_mesh(_v: int) -> ArrayMesh:
	var mb := MeshBuilder.new()
	var bark := Color(0.27, 0.20, 0.14)
	mb.cyl("matte", Vector3.ZERO, Vector3(0.12, 2.4, 0), 0.26, 0.18, 8, bark, false)
	var crowns := [[Vector3(0, 5.2, 0), 2.1], [Vector3(1.7, 4.4, 0.5), 1.5], [Vector3(-1.5, 4.5, -0.8), 1.6], [Vector3(-0.3, 4.3, 1.7), 1.45], [Vector3(0.5, 4.6, -1.7), 1.45]]
	for q: Array in crowns:
		mb.cyl("matte", Vector3(0.12, 2.2, 0), q[0] - Vector3(0, 0.5, 0), 0.13, 0.05, 6, bark, false)
		var r: float = q[1]
		for k in int(r * 13):
			var d := Vector3(rng.randfn(), rng.randfn() * 0.8, rng.randfn()).normalized()
			_card(mb, "leaf", q[0] + d * r * rng.randf_range(0.45, 1.0) * Vector3(1, 0.72, 1), rng.randf_range(1.3, 1.9), Vector3(0, 4.0, 0), 0.62 + 0.42 * clampf(d.y * 0.6 + 0.5, 0, 1))
	return mb.commit()


func _palm_mesh() -> ArrayMesh:
	var mb := MeshBuilder.new()
	var prev := Vector3.ZERO
	for k in 7:
		var t := (k + 1) / 7.0
		var p := Vector3(0.9 * t * t, 7.6 * t, 0)
		mb.cyl("matte", prev, p, 0.20 - 0.05 * k / 7.0, 0.20 - 0.05 * (k + 1) / 7.0, 7, Color(0.42, 0.36, 0.29) * (0.9 if k % 2 else 1.05), false)
		prev = p
	for k in 5:
		var a := TAU * k / 5.0
		mb.ball("matte", prev + Vector3(cos(a) * 0.26, -0.22, sin(a) * 0.26), Vector3(0.15, 0.18, 0.15), Color(0.42, 0.46, 0.14), 6, 4)
	for k in 15:
		var a := TAU * k / 15.0 * 1.62
		var lift := rng.randf_range(-0.1, 0.9)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.62
		var pts := [prev, prev + d * 1.2 + Vector3.UP * (0.45 + lift * 0.6), prev + d * 2.4 + Vector3.UP * (0.25 + lift * 0.7), prev + d * 3.3 + Vector3.UP * (-0.75 + lift * 0.6)]
		for j in 3:
			mb.quad("palm", pts[j] - side, pts[j] + side, pts[j + 1] + side, pts[j + 1] - side, Color.WHITE * rng.randf_range(0.8, 1.05), Vector2(0, 1.0 - (j + 1) / 3.0), Vector2(1, 1.0 - j / 3.0))
			var s := mb.surf("palm")
			for q in 4:
				s.n[s.n.size() - 1 - q] = (Vector3.UP + d * 0.4).normalized()
	return mb.commit()


func _bush_mesh() -> ArrayMesh:
	var mb := MeshBuilder.new()
	for k in 12:
		var d := Vector3(rng.randfn(), absf(rng.randfn()) * 0.6, rng.randfn()).normalized()
		_card(mb, "leaf", Vector3(0, 0.45, 0) + d * 0.5, rng.randf_range(0.8, 1.2), Vector3(0, 0, 0), rng.randf_range(0.7, 1.0))
	return mb.commit()


func _tuft_mesh() -> ArrayMesh:
	var mb := MeshBuilder.new()
	for k in 5:
		var a := TAU * k / 5.0
		var o := Vector3(cos(a), 0, sin(a)) * 0.25
		var tip := o * rng.randf_range(2.0, 3.0) + Vector3(0, rng.randf_range(0.35, 0.6), 0)
		var s := Vector3(-sin(a), 0, cos(a)) * 0.22
		mb.quad("palm", o - s, o + s, tip + s, tip - s, Color(0.75, 0.68, 0.42), Vector2(0, 0.3), Vector2(1, 1))
		for q in 4:
			mb.surf("palm").n[mb.surf("palm").n.size() - 1 - q] = Vector3.UP
	return mb.commit()


func _fields() -> void:
	var crops: Array[Transform3D] = []
	for q: Array in [[Vector2(-300, 70), 56.0, 60.0], [Vector2(-305, 160), 60.0, 74.0], [Vector2(-205, 158), 54.0, 60.0], [Vector2(-200, 55), 46.0, 66.0], [Vector2(-385, 60), 40.0, 90.0], [Vector2(-390, 215), 46.0, 60.0], [Vector2(180, -100), 60.0, 46.0]]:
		var o: Vector2 = q[0]
		var w: float = q[1]
		var d: float = q[2]
		var x := -w * 0.5
		var row := 0
		while x < w * 0.5:
			var z := -d * 0.5
			while z < d * 0.5:
				var p := o + Vector2(x + rng.randf_range(-0.1, 0.1), z)
				var i: int = c.cell(p)
				if i >= 0 and c.grid[i] == c.FREE:
					crops.append(_xf(p, rng.randf_range(0.75, 1.1)))
				z += 1.15
			x += 1.5
			row += 1
		# earthen bund
		var mb: MeshBuilder = c.mb_at(Vector3(o.x, 0, o.y))
		for k in int(w / 3.0):
			for s: float in [-0.5, 0.5]:
				var p := o + Vector2(-w * 0.5 + k * 3.0 + 1.5, d * s)
				if c.is_free(Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y)), 3, 1):
					mb.box("concrete", Vector3(p.x, 0.03, p.y), Vector3(3.0, 0.3, 0.6), Color(0.45, 0.28, 0.17))
	for x in crops:
		var i: int = c.cell(Vector2(x.origin.x, x.origin.z))
		c.grid[i] = c.WALK
	var cm := MeshBuilder.new()
	for k in 3:
		var a := PI * k / 3.0
		var s := Vector3(cos(a), 0, sin(a)) * 0.42
		cm.quad("palm", -s, s, s + Vector3(0, 0.95, 0), -s + Vector3(0, 0.95, 0), Color(0.62, 0.66, 0.42), Vector2(0, 0.15), Vector2(1, 1))
		for q in 4:
			cm.surf("palm").n[cm.surf("palm").n.size() - 1 - q] = Vector3.UP
	_emit("Crops", cm.commit(), crops, false, 120.0)
	c.stats["crops"] = crops.size()
