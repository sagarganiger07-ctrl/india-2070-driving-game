class_name Pedestrians
extends Node3D
## Lightweight crowds: one MultiMesh per body type, legs animated in the shader.

const KINDS := 4

var city: Node3D
var player: VehicleBase
var people: Array[Dictionary] = []
var _mm: Array[MultiMesh] = []
var _rng := RandomNumberGenerator.new()


func setup(c: Node3D, p: VehicleBase, count: int) -> void:
	city = c
	player = p
	_rng.seed = 63
	var market := []
	var other := []
	for w: Dictionary in city.walks:
		(market if w.zone in ["market", "station"] else other).append(w)
	for i in count:
		var pool: Array = market if _rng.randf() < 0.68 and not market.is_empty() else other
		var w: Dictionary = pool[_rng.randi() % pool.size()]
		var cum := RoadNet.cumulative(w.pts)
		people.append({"kind": [0, 1, 0, 3, 1][_rng.randi() % 5], "pts": w.pts, "cum": cum, "s": _rng.randf() * cum[-1], "d": 1.0 if _rng.randf() < 0.5 else -1.0,
			"v": _rng.randf_range(0.95, 1.4), "lat": _rng.randf_range(-0.75, 0.75), "dodge": 0.0, "y": 0.13})
	# shoppers and residents who just stand around, as one does
	for i in int(count * 0.35):
		var w: Dictionary = market[_rng.randi() % market.size()]
		var cum := RoadNet.cumulative(w.pts)
		var s := _rng.randf() * cum[-1]
		people.append({"kind": _rng.randi() % 2, "pos": RoadNet.sample(w.pts, cum, s) + Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.8, 0.8)), "yaw": _rng.randf() * TAU, "y": 0.13, "dodge": 0.0})
	for w: Vector3 in city.workers:
		people.append({"kind": 2, "pos": Vector2(w.x, w.z), "yaw": _rng.randf() * TAU, "y": w.y, "dodge": 0.0})
	var n := [0, 0, 0, 0]
	for q in people:
		q.i = n[q.kind]
		n[q.kind] += 1
	for k in KINDS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = Game.compat   # that renderer draws instances black without colours
		mm.mesh = VehicleModels.person(k)
		mm.instance_count = n[k]
		mm.custom_aabb = AABB(Vector3(-450, -1, -300), Vector3(850, 20, 620))
		_mm.append(mm)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(mi)
	for q in people:
		var c2 := Color.from_hsv(_rng.randf(), _rng.randf_range(0.35, 0.85), _rng.randf_range(0.45, 0.9)) if q.kind != 3 else Color(0.88, 0.87, 0.82)
		if Game.compat:
			_mm[q.kind].set_instance_color(q.i, Color.WHITE)
		q.look = Color(c2.r, c2.g, c2.b, _rng.randf() if q.has("pts") else 2.0 + _rng.randf())
		_mm[q.kind].set_instance_custom_data(q.i, q.look)


func _process(dt: float) -> void:
	var pp := Vector2(player.global_position.x, player.global_position.z)
	var low := player.global_position.y < 3.0
	var near := [0, 0, 0, 0]
	for q in people:
		var p: Vector2
		var yaw: float
		if q.has("pts"):
			q.s += q.v * q.d * dt
			if q.s <= 0.0 or q.s >= q.cum[-1]:
				q.d = -q.d
				q.s = clampf(q.s, 0.0, q.cum[-1])
			p = RoadNet.sample(q.pts, q.cum, q.s)
			var f: Vector2 = RoadNet.dir_at(q.pts, q.cum, q.s) * q.d
			p += RoadNet.left(f) * q.lat
			yaw = atan2(-f.x, -f.y)
		else:
			p = q.pos
			yaw = q.yaw
		# people always jump clear of the car
		if low and q.y < 3.0:
			var r: Vector2 = p - pp
			var need: float = clampf(3.0 - r.length(), 0.0, 3.0)
			q.dodge = move_toward(q.dodge, need, dt * 9.0)
			if q.dodge > 0.0:
				p += (r.normalized() if r.length() > 0.05 else Vector2.RIGHT) * q.dodge
		if Game.compat:   # browser version: only draw the people nearby
			if p.distance_squared_to(pp) > 110.0 * 110.0:
				continue
			q.i = near[q.kind]
			near[q.kind] += 1
			_mm[q.kind].set_instance_custom_data(q.i, q.look)
		_mm[q.kind].set_instance_transform(q.i, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, q.y, p.y)))
	if Game.compat:
		for k in KINDS:
			_mm[k].visible_instance_count = near[k]
