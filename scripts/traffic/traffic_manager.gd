class_name TrafficManager
extends Node3D
## Left-hand traffic, signal phases, stubborn cows and the 2070 sky lanes.

signal cow_moved
signal near_miss

const KINDS := {   # half length, width, height, top speed, spawn weight
	"hatch": [1.9, 1.66, 1.5, 11.0, 16], "sedan": [2.2, 1.7, 1.45, 12.0, 11], "suv": [2.15, 1.8, 1.65, 11.5, 8],
	"scooter": [0.9, 0.7, 1.6, 9.0, 20], "bike": [1.0, 0.7, 1.6, 11.0, 18], "auto": [1.35, 1.35, 1.75, 8.0, 20],
	"bus": [5.1, 2.45, 2.9, 9.0, 4], "truck": [3.6, 2.4, 2.6, 8.5, 6]}
const GREEN := 11.0
const AMBER := 2.5

var city: Node3D
var player: VehicleBase
var list: Array[TrafficVehicle] = []
var cows: Array[Dictionary] = []
var pods: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var clock := 0.0
var _tick := 0
var _meshes := {}
var _miss_cd := 0.0


func setup(c: Node3D, p: VehicleBase, count: int) -> void:
	city = c
	player = p
	rng.randomize()
	if Game.autotest:
		rng.seed = 7
	for i in count:
		_spawn(i)
	_cows()
	_sky_lanes()
	player.honked.connect(_on_honk)


func _mesh(kind: String, variant: int) -> ArrayMesh:
	var key := "%s%d" % [kind, variant]
	if not _meshes.has(key):
		var mb := MeshBuilder.new()
		var cols := [Color(0.86, 0.86, 0.86), Color(0.55, 0.05, 0.05), Color(0.14, 0.20, 0.38), Color(0.42, 0.43, 0.45), Color(0.05, 0.05, 0.06), Color(0.62, 0.34, 0.08)]
		var shirts := [Color(0.75, 0.75, 0.72), Color(0.18, 0.32, 0.55), Color(0.55, 0.16, 0.14), Color(0.20, 0.40, 0.26), Color(0.75, 0.55, 0.15), Color(0.3, 0.3, 0.33)]
		match kind:
			"hatch", "sedan", "suv": VehicleModels.car(mb, cols[variant], kind)
			"scooter": VehicleModels.scooter(mb, cols[(variant + 2) % 6], true, shirts[variant])
			"bike": VehicleModels.motorcycle(mb, cols[(variant + 1) % 6], true, shirts[variant])
			"auto": VehicleModels.auto(mb)
			"bus": VehicleModels.bus(mb)
			"truck": VehicleModels.truck(mb, variant % 2 == 1, [Color(0.86, 0.42, 0.05), Color(0.1, 0.35, 0.6), Color(0.65, 0.12, 0.08)][variant % 3])
		_meshes[key] = mb.commit()
	return _meshes[key]


func _pick_kind() -> String:
	var total := 0
	for k: String in KINDS:
		total += KINDS[k][4]
	var r := rng.randi() % total
	for k: String in KINDS:
		r -= KINDS[k][4]
		if r < 0:
			return k
	return "hatch"


func _spawn(i: int) -> void:
	var t := TrafficVehicle.new()
	t.kind = _pick_kind() if i > 5 else ["bus", "auto", "scooter", "truck", "hatch", "bike"][i]
	var d: Array = KINDS[t.kind]
	t.half = d[0]
	t.width = d[1]
	t.vmax = d[3] * rng.randf_range(0.85, 1.1)
	t.sync_to_physics = false
	t.collision_layer = 2
	t.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(d[1], d[2] - 0.25, d[0] * 2.0)
	cs.shape = b
	cs.position.y = d[2] * 0.5 + 0.12
	t.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(t.kind, rng.randi() % 6)
	mi.visibility_range_end = 280.0
	t.add_child(mi)
	add_child(t)
	list.append(t)
	_respawn(t)


func _ok(e: RoadNet.Edge, t: TrafficVehicle) -> bool:
	if e.zone == "site" and e.kind == "dirt":
		return false
	if t.kind in ["bus", "truck"]:
		return e.hw >= 4.3
	if e.zone == "village":
		return t.kind in ["scooter", "bike", "auto"]
	return true


func _respawn(t: TrafficVehicle) -> void:
	for attempt in 40:
		var e: RoadNet.Edge = city.net.edges[rng.randi() % city.net.edges.size()]
		if e.zone == "ring" or not _ok(e, t) or e.length < 40.0:
			continue
		t.edge = e
		t.dir = 1 if e.oneway else (1 if rng.randf() < 0.5 else -1)
		var off: Array = city.net.lane_offsets(e)
		t.set_path(city.net.lane(e, t.dir, rng.randi() % off.size()))
		t.s = rng.randf_range(0.1, 0.8) * t.cum[-1]
		t.advance(0.0)
		if player and t.pos2.distance_to(_p2(player)) < 38.0:
			continue
		var clear := true
		for o in list:
			if o != t and o.pos2.distance_to(t.pos2) < o.half + t.half + 5.0:
				clear = false
		if clear:
			break
	t.v = 0.0
	t.stuck = 0.0
	t.halt = 0.0
	t.reset_physics_interpolation()


static func _p2(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x, n.global_position.z)


## 0 green, 1 amber, 2 red for a signal group (0 = east-west, 1 = north-south).
func phase(group: int) -> int:
	var c := fmod(clock, (GREEN + AMBER) * 2.0)
	var mine := c - (GREEN + AMBER) * group
	if mine >= 0.0 and mine < GREEN:
		return 0
	return 1 if mine >= GREEN and mine < GREEN + AMBER else 2


func signal_for(e: RoadNet.Edge, d: int) -> int:
	for sg: Dictionary in city.signals:
		if sg.edge == e and sg.dir == d:
			return phase(sg.group)
	return -1


func _physics_process(dt: float) -> void:
	clock += dt
	_tick += 1
	_miss_cd -= dt
	for sg: Dictionary in city.signals:
		var ph := phase(sg.group)
		sg.lamps[0].visible = ph == 2
		sg.lamps[1].visible = ph == 1
		sg.lamps[2].visible = ph == 0
	var pp := _p2(player)
	var low := player.global_position.y < 3.0
	for i in list.size():
		var t := list[i]
		if (i + _tick) % 4 == 0:
			_decide(t, dt * 4.0, pp, low)
		t.advance(dt)
		if t.remaining() < 0.4:
			_next(t)
	_update_cows(dt, pp, low)
	for p in pods:
		p.t += dt * p.w
		var a: float = p.t
		var n: Node3D = p.node
		var q := Vector3(p.c.x + cos(a) * p.rx, p.y + sin(a * 2.0) * 2.0, p.c.z + sin(a) * p.rz)
		var ahead := Vector3(p.c.x + cos(a + 0.03) * p.rx, q.y, p.c.z + sin(a + 0.03) * p.rz)
		n.look_at_from_position(q, ahead)


func _decide(t: TrafficVehicle, dt: float, pp: Vector2, low: bool) -> void:
	var tv := t.vmax
	if t.edge.zone in ["res", "market"]:
		tv = minf(tv, 6.8)
	elif t.edge.zone in ["site", "village"] or t.edge.kind == "dirt":
		tv = minf(tv, 5.6)
	var rem := t.remaining()
	if rem < 15.0:
		tv = minf(tv, 5.0)
		var sg := signal_for(t.edge, t.dir)
		if sg > 0 and rem > 3.5 + t.half - 1.0:
			var stop := rem - 5.0 - t.half
			tv = minf(tv, 0.0 if stop < 0.5 else sqrt(2.0 * 3.0 * stop))
	if t.s < 9.0:
		tv = minf(tv, 5.5)
	var block := INF
	t.by_player = false
	if low:
		block = _gap(t, pp, Vector2(-player.global_basis.z.x, -player.global_basis.z.z), player.dims.z * 0.5, player.dims.x)
		t.by_player = block < 9.0
		if _miss_cd <= 0.0 and player.speed > 11.0 and t.pos2.distance_to(pp) < t.half + 1.9 and absf((pp - t.pos2).cross(t.fwd2)) > t.width * 0.5 + 0.75:
			_miss_cd = 2.0
			near_miss.emit()
	t.by_cow = -1
	t.queued = false
	for ci in cows.size():
		var cg := _gap(t, cows[ci].pos, cows[ci].f, 1.0, 1.3)
		if cg < block:
			block = cg
			t.by_cow = ci
			t.by_player = false
	if t.ghost <= 0.0:
		for o in list:
			if o != t and absf(o.pos2.x - t.pos2.x) < 26.0 and absf(o.pos2.y - t.pos2.y) < 26.0:
				var g := _gap(t, o.pos2, o.fwd2, o.half, o.width)
				if g < block:
					block = g
					t.by_player = false
					t.by_cow = -1
					t.queued = o.fwd2.dot(t.fwd2) > 0.6
	if block < 26.0:
		tv = minf(tv, sqrt(2.0 * 3.2 * maxf(block - 1.6, 0.0)))
	t.want = tv if tv > 0.35 else 0.0
	if t.v < 0.3 and block < 4.0:
		t.stuck += dt
		if t.stuck > 2.0 and t.honk_cd <= 0.0 and t.pos2.distance_to(pp) < 60.0:
			t.honk_cd = rng.randf_range(2.5, 6.0)
			_horn(t)
		if t.by_cow >= 0 and t.stuck > 7.0:
			cows[t.by_cow].go = true
			cows[t.by_cow].t = 25.0
		if t.stuck > (22.0 if t.queued else 5.0) and not t.by_player and t.by_cow < 0:
			t.ghost = 3.0
			t.stuck = 0.0
		elif t.stuck > 25.0 and t.pos2.distance_to(pp) > 70.0:
			_respawn(t)
	else:
		t.stuck = 0.0
		if t.honk_cd < -9.0 and rng.randf() < 0.01 and t.pos2.distance_to(pp) < 55.0:
			t.honk_cd = 5.0
			_horn(t)


func _horn(t: TrafficVehicle) -> void:
	var id := "horn_auto" if t.kind == "auto" else ("horn_truck" if t.kind in ["bus", "truck"] else "horn")
	Sfx.play_at(id, t, -5.0, 1.25 if t.kind in ["scooter", "bike"] else rng.randf_range(0.92, 1.08))


## Free distance ahead of `t` before it would touch the given body; INF when out of its way.
func _gap(t: TrafficVehicle, p: Vector2, f: Vector2, hl: float, w: float) -> float:
	var r := p - t.pos2
	var ahead := r.dot(t.fwd2)
	if ahead <= 0.3 or ahead > 28.0:
		return INF
	var al := absf(f.dot(t.fwd2))
	var hx := lerpf(w * 0.5, hl, al)
	var hy := lerpf(hl, w * 0.5, al)
	if absf(r.cross(t.fwd2)) > t.width * 0.5 + hy + 0.3:
		return INF
	return maxf(0.0, ahead - t.half - hx)


func _next(t: TrafficVehicle) -> void:
	var node := t.edge.b if t.dir > 0 else t.edge.a
	var opts := []
	for o: Array in city.net.out[node]:
		if o[0] != t.edge and _ok(o[0], t):
			opts.append(o)
	if opts.is_empty():
		_respawn(t)
		return
	var end := t.path[-1]
	var d0 := (t.path[-1] - t.path[-2]).normalized()
	var pick: Array = opts[rng.randi() % opts.size()]
	var e: RoadNet.Edge = pick[0]
	var lanes: Array = city.net.lane_offsets(e)
	var ln: PackedVector2Array = city.net.lane(e, pick[1], rng.randi() % lanes.size())
	var d1 := (ln[1] - ln[0]).normalized()
	var h := end.distance_to(ln[0]) * 0.42
	var curve := PackedVector2Array()
	for k in 9:
		curve.append(end.bezier_interpolate(end + d0 * h, ln[0] - d1 * h, ln[0], k / 9.0))
	curve.append_array(ln)
	t.edge = e
	t.dir = pick[1]
	t.set_path(curve)


func hit(body: Node) -> void:
	if body is TrafficVehicle:
		var t := body as TrafficVehicle
		t.v = 0.0
		t.halt = 3.0
		_horn(t)


func _cows() -> void:
	var mesh_a := MeshBuilder.new()
	VehicleModels.cow(mesh_a)
	var mesh_b := MeshBuilder.new()
	VehicleModels.cow(mesh_b, Color(0.42, 0.26, 0.16))
	var ms := [mesh_a.commit(), mesh_b.commit()]
	var k := 0
	for q: Array in [[Vector2(-60, 98.5), 1.2], [Vector2(-150, -62), 0.4], [Vector2(-110, 3), 2.0], [Vector2(-310, 23), 0.8], [Vector2(10, 101.5), 1.5], [Vector2(-31, -146), 0.2], [Vector2(196, 13), 1.0]]:
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		b.collision_layer = 2
		b.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.7, 1.4, 2.2)
		cs.shape = bx
		cs.position.y = 0.75
		b.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.mesh = ms[k % 2]
		b.add_child(mi)
		add_child(b)
		var r: Dictionary = city.net.nearest(q[0])
		var l := RoadNet.left(r.dir)
		var sd := signf((q[0] - r.pos).dot(l))
		if sd == 0.0:
			sd = 1.0
		cows.append({"node": b, "pos": q[0], "home": q[0], "away": r.pos + l * sd * (r.edge.hw + 1.3), "go": false, "t": 0.0, "f": Vector2.from_angle(q[1]), "cool": 0.0})
		k += 1


func _update_cows(dt: float, pp: Vector2, low: bool) -> void:
	for c in cows:
		c.t -= dt
		c.cool -= dt
		var to: Vector2 = c.away if c.go else c.home
		if c.go and c.t <= 0.0 and c.pos.distance_to(pp) > 30.0 and _lane_free(c.home):
			c.go = false
		var d: Vector2 = to - c.pos
		var moving: bool = d.length() > 0.15 and (c.go or not low or c.pos.distance_to(pp) > 10.0)
		if moving:
			c.pos += d.normalized() * dt * 1.5
			c.f = c.f.slerp(d.normalized(), minf(1.0, dt * 3.0)).normalized()
		var bob := absf(sin(clock * 5.0)) * 0.03 if moving else 0.0
		(c.node as Node3D).global_transform = Transform3D(Basis(Vector3.UP, atan2(-c.f.x, -c.f.y)), Vector3(c.pos.x, bob, c.pos.y))


func _lane_free(p: Vector2) -> bool:
	for t in list:
		if t.pos2.distance_to(p) < 14.0:
			return false
	return true


## Horn OK Please: cows amble off and slow traffic gets a move on.
func _on_honk() -> void:
	var pp := _p2(player)
	for c in cows:
		if c.pos.distance_to(pp) < 17.0:
			if not c.go and c.cool <= 0.0:
				c.cool = 40.0
				cow_moved.emit()
			c.go = true
			c.t = 14.0


func _sky_lanes() -> void:
	var ms := []
	for col: Color in [Color(0.75, 0.78, 0.82), Color(0.85, 0.35, 0.08), Color(0.08, 0.35, 0.55)]:
		var mb := MeshBuilder.new()
		VehicleModels.flyer(mb, col)
		mb.box("neon", Vector3(0, 0.45, 3.6), Vector3(0.9, 0.03, 2.4), Color(0.1, 0.7, 1.0), Basis.IDENTITY, true)
		ms.append(mb.commit())
	for i in 9:
		var mi := MeshInstance3D.new()
		mi.mesh = ms[i % 3]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var lane := i % 3
		pods.append({"node": mi, "t": TAU * i / 9.0, "w": [0.075, -0.06, 0.05][lane], "c": Vector3(-20, 0, 0), "rx": [130.0, 190.0, 240.0][lane], "rz": [70.0, 110.0, 160.0][lane], "y": [46.0, 58.0, 72.0][lane]})
