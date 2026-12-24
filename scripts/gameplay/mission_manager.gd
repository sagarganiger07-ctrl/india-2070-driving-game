class_name MissionManager
extends Node3D
## Runs one mission: checkpoints, timer, score events, GPS guidance, collectibles and results.

signal toast(text: String, color: Color)
signal finished(result: Dictionary)
signal objective_changed

const GOOD := Color(0.45, 1.0, 0.62)
const BAD := Color(1.0, 0.42, 0.34)
const INFO := Color(0.35, 0.86, 1.0)
const GOLD := Color(1.0, 0.75, 0.25)

var city: Node3D
var player: VehicleBase
var traffic: TrafficManager
var data: Dictionary
var index := 0
var elapsed := 0.0
var limit := 0.0
var score := 0
var health := 100.0
var running := false
var countdown := 3.0
var over := false
var route := PackedVector2Array()
var counts := {"holes": 0, "dodged": 0, "crashes": 0, "challans": 0, "pedhas": 0, "cows": 0, "misses": 0}
var pedha_total := 0
var streak := 0

var _marker: Node3D
var _ring: Node3D
var _next_ring: Node3D
var _arrows: MultiMesh
var _pedhas: Array[Node3D] = []
var _route_t := 0.0
var _light_cd := 0.0
var _last_sig := {}
var _on_deck := 0.0
var _deck_x := 0.0
var _beep := 4
var _t := 0.0
var _hole_t := -9.0


func setup(c: Node3D, p: VehicleBase, t: TrafficManager, idx: int) -> void:
	city = c
	player = p
	traffic = t
	data = Missions.LIST[idx]
	var s: Vector2 = data.start
	var f: Vector2 = data.face
	var near: Dictionary = city.net.nearest(s)
	if data.kind != "fly" and not near.is_empty():
		s = near.pos + RoadNet.left(f) * near.edge.hw * 0.42
	player.place(city.pose(s, -f, 0.1))
	player.controls_on = false
	if player is FlyingCar:
		(player as FlyingCar).flight_allowed = data.kind in ["fly", "free"]
	limit = _time_limit(s)
	_visuals()
	_refresh_route()
	player.pothole_hit.connect(_on_hole)
	player.pothole_dodged.connect(_on_dodge)
	player.crashed.connect(_on_crash)
	traffic.cow_moved.connect(func(): counts.cows += 1; add(30, "GAU MATA GIVES WAY", GOOD))
	traffic.near_miss.connect(func(): counts.misses += 1; add(25, "JUST MISS, BOSS!", INFO))


func _time_limit(s: Vector2) -> float:
	if data.cps.is_empty():
		return 0.0
	var total := 0.0
	var a := s
	var ah := 0.0
	for q: Vector3 in data.cps:
		var b := Vector2(q.x, q.z)
		if data.kind == "fly":
			total += Vector3(a.x, ah, a.y).distance_to(q)
			ah = q.y
		else:
			var c := RoadNet.cumulative(city.net.route(a, b))
			total += c[-1]
		a = b
	return ceilf(total / float(data.pace) + 24.0)


func _visuals() -> void:
	_marker = Node3D.new()
	var mb := MeshBuilder.new()
	mb.cyl("glow", Vector3.ZERO, Vector3(0, 26, 0), 0.9, 0.9, 20, Color.WHITE, false)
	mb.cyl("glow", Vector3(0, 0.05, 0), Vector3(0, 1.1, 0), 4.2, 4.2, 36, Color.WHITE, false)
	var m := mb.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.1, 0.75, 1.0, 0.30)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.add_child(mi)
	_marker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_marker)
	_ring = _make_ring(Color(1.0, 0.62, 0.12), 1.0)
	_next_ring = _make_ring(Color(0.2, 0.8, 1.0), 0.35)
	# chevrons painted on the road by the GPS
	var am := MeshBuilder.new()
	for s: float in [-1.0, 1.0]:
		var p0 := Vector3(0, 0, -0.55)
		var p1 := Vector3(s * 0.85, 0, 0.35)
		var p2 := Vector3(s * 0.85, 0, 0.80)
		var p3 := Vector3(0, 0, -0.10)
		if s > 0:
			am.quad("neon", p0, p3, p2, p1, Color(0.12, 0.85, 1.0))
		else:
			am.quad("neon", p0, p1, p2, p3, Color(0.12, 0.85, 1.0))
	_arrows = MultiMesh.new()
	_arrows.transform_format = MultiMesh.TRANSFORM_3D
	_arrows.mesh = am.commit()
	_arrows.instance_count = 16
	_arrows.visible_instance_count = 0
	_arrows.custom_aabb = AABB(Vector3(-450, -2, -300), Vector3(850, 10, 620))
	var ai := MultiMeshInstance3D.new()
	ai.multimesh = _arrows
	ai.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ai.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(ai)
	# Dharwad pedhas
	var pm := MeshBuilder.new()
	for k in 5:
		var a := TAU * k / 5.0
		pm.ball("matte", Vector3(cos(a) * 0.3, 0.1, sin(a) * 0.3), Vector3(0.2, 0.13, 0.2), Color(0.45, 0.24, 0.10), 10, 6)
	pm.ball("matte", Vector3(0, 0.3, 0), Vector3(0.2, 0.13, 0.2), Color(0.52, 0.29, 0.13), 10, 6)
	pm.cyl("chrome", Vector3(0, -0.06, 0), Vector3(0, 0.0, 0), 0.5, 0.62, 20, Color(0.95, 0.75, 0.3))
	pm.cyl("neon", Vector3(0, -0.09, 0), Vector3(0, -0.05, 0), 0.66, 0.66, 24, Color(1.0, 0.65, 0.1), false)
	var mesh := pm.commit()
	for q: Vector3 in city.pedhas:
		var n := MeshInstance3D.new()
		n.mesh = mesh
		n.position = q
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(n)
		_pedhas.append(n)
	pedha_total = _pedhas.size()
	_place_marker()


func _make_ring(col: Color, e: float) -> Node3D:
	var t := TorusMesh.new()
	t.inner_radius = 4.6
	t.outer_radius = 5.1
	t.rings = 48
	t.ring_segments = 8
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r * (1.0 + e), col.g * (1.0 + e), col.b * (1.0 + e), e)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.material_override = m
	mi.rotation.x = PI / 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := Node3D.new()
	n.add_child(mi)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.visible = false
	add_child(n)
	return n


func target() -> Vector3:
	return data.cps[index] if index < data.cps.size() else Vector3.INF


func is_last() -> bool:
	return index == data.cps.size() - 1


func _place_marker() -> void:
	var fly: bool = data.kind == "fly"
	var has: bool = index < data.cps.size()
	_marker.visible = has and (not fly or is_last())
	_ring.visible = has and fly and not is_last()
	_next_ring.visible = fly and index + 1 < data.cps.size() - 1
	if not has:
		return
	var p := target()
	_marker.position = p
	_ring.position = p
	if fly and not is_last():
		var prev: Vector3 = data.cps[index - 1] if index > 0 else Vector3(data.start.x, p.y, data.start.y)
		var nxt: Vector3 = data.cps[index + 1]
		var d := (nxt - prev) * Vector3(1, 0, 1)
		_ring.rotation.y = atan2(d.x, d.z)
		if _next_ring.visible:
			var n2: Vector3 = data.cps[index + 2]
			var d2 := (n2 - p) * Vector3(1, 0, 1)
			_next_ring.position = nxt
			_next_ring.rotation.y = atan2(d2.x, d2.z)
	objective_changed.emit()


func objective() -> String:
	if over:
		return "Mission over"
	if data.kind == "free":
		return "Explore the city  -  Pedhas %d / %d" % [counts.pedhas, pedha_total]
	if data.kind == "fly":
		if player is FlyingCar and not (player as FlyingCar).flying and index < data.cps.size():
			return "Press F to take off"
		return "Land on the Skyport pad (press F above it)" if is_last() else "Fly through ring %d / %d" % [index + 1, data.cps.size() - 1]
	return "Reach the destination" if is_last() else "Checkpoint %d / %d" % [index + 1, data.cps.size()]


func distance_left() -> float:
	if index >= data.cps.size():
		return 0.0
	if data.kind == "fly":
		return player.global_position.distance_to(target())
	return RoadNet.cumulative(route)[-1] if route.size() > 1 else 0.0


func add(n: int, why: String, col: Color) -> void:
	if over or not running:
		return
	score = maxi(0, score + n)
	toast.emit("%s  %s%d" % [why, "+" if n >= 0 else "-", absi(n)], col)


func _on_hole(sev: float, _wet: bool) -> void:
	counts.holes += 1
	streak = 0
	if not running or over:
		return
	if data.kind == "health":
		var dmg := 4.0 + sev * 9.0
		health = maxf(0.0, health - dmg)
		toast.emit("SUSPENSION -%d%%" % roundi(dmg), BAD)
		if health <= 0.0:
			_end(false, "SUSPENSION GONE")
	elif elapsed - _hole_t > 1.0:
		_hole_t = elapsed
		add(-10, "POTHOLE", BAD)


func _on_dodge() -> void:
	counts.dodged += 1
	streak += 1
	add(10 * mini(streak, 5), "DODGED" if streak < 2 else "DODGED x%d" % mini(streak, 5), GOOD)


func _on_crash(force: float, other: Node) -> void:
	counts.crashes += 1
	streak = 0
	traffic.hit(other)
	add(-clampi(int(force * 6.0), 15, 80), "BUMPED TRAFFIC" if other is TrafficVehicle else "CRASH", BAD)


func _physics_process(dt: float) -> void:
	if over:
		return
	if countdown > 0.0:
		countdown -= dt
		if ceili(countdown) < _beep and countdown > 0.0:
			_beep = ceili(countdown)
			Sfx.play("click", 2.0, 0.8)
		if countdown <= 0.0:
			running = true
			player.controls_on = true
			Sfx.play("checkpoint", -4.0)
			toast.emit("CHALO!", GOLD)
		return
	elapsed += dt
	if limit > 0.0 and elapsed >= limit:
		_end(false, "TIME UP")
		return
	_checkpoints()
	_challan(dt)
	_stunt(dt)
	for n in _pedhas:
		if n.visible and n.position.distance_to(player.global_position + Vector3.UP * 0.8) < 2.9:
			n.visible = false
			counts.pedhas += 1
			Sfx.play("coin")
			add(100, "DHARWAD PEDHA", GOLD)
			if data.kind == "free" and counts.pedhas == pedha_total:
				_end(true, "ALL PEDHAS FOUND")


func _checkpoints() -> void:
	if index >= data.cps.size():
		return
	var d := player.global_position - target()
	var ok := false
	if data.kind == "fly":
		if is_last():
			ok = Vector2(d.x, d.z).length() < 11.0 and absf(d.y) < 2.0 and not (player as FlyingCar).flying
		else:
			ok = (d + Vector3.UP * 0.7).length() < 6.2
	else:
		ok = Vector2(d.x, d.z).length() < 6.5 and absf(d.y) < 4.0
	if not ok:
		return
	index += 1
	if index >= data.cps.size():
		score += 500
		_end(true, "MISSION COMPLETE")
	else:
		Sfx.play("checkpoint")
		add(150, "CHECKPOINT", INFO)
		_place_marker()
		_refresh_route()


## Jumping a red light earns a fine, exactly like real life (sometimes).
func _challan(dt: float) -> void:
	_light_cd -= dt
	if player.global_position.y > 3.0:
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	for sg: Dictionary in city.signals:
		var r: Vector2 = p - (sg.pos - sg.d * 3.0)
		var along: float = r.dot(sg.d)
		var id: int = hash([sg.node, sg.edge.id, sg.dir])
		var was: float = _last_sig.get(id, 1.0)
		_last_sig[id] = along
		if was < 0.0 and along >= 0.0 and along < 3.0 and player.speed > 3.0 and _light_cd <= 0.0:
			var l: float = r.dot(RoadNet.left(sg.d))
			if l > -0.3 and l < sg.edge.hw + 0.5 and traffic.phase(sg.group) == 2:
				_light_cd = 4.0
				counts.challans += 1
				Sfx.play("fail", -10.0, 1.6)
				add(-50, "RED LIGHT CHALLAN", BAD)


func _stunt(dt: float) -> void:
	var p := player.global_position
	if player is FlyingCar and (player as FlyingCar).flying:
		_on_deck = 0.0
		return
	if absf(p.z) < 4.6 and p.y > 6.3 and player.grounded > 1:
		if _on_deck > 0.0 and _deck_x < 177.0 and p.x > 188.0:
			Sfx.play("success", -4.0)
			add(500, "FLYOVER GAP JUMP!", GOLD)
		_on_deck = 3.0
		_deck_x = p.x
	else:
		_on_deck -= dt


func _refresh_route() -> void:
	if index >= data.cps.size() or data.kind == "fly":
		route = PackedVector2Array()
		return
	var p := player.global_position
	var q := target()
	route = city.net.route(Vector2(p.x, p.z), Vector2(q.x, q.z))


func _process(dt: float) -> void:
	_t += dt
	_route_t -= dt
	if _route_t <= 0.0:
		_route_t = 0.35
		_refresh_route()
	for i in _pedhas.size():
		_pedhas[i].rotation.y = _t * 1.6
		_pedhas[i].position.y = city.pedhas[i].y + sin(_t * 2.0 + i) * 0.14
	_ring.scale = Vector3.ONE * (1.0 + 0.04 * sin(_t * 5.0))
	if route.size() < 2:
		_arrows.visible_instance_count = 0
		return
	var cum := RoadNet.cumulative(route)
	var n := 0
	var s := 9.0 + fmod(_t * 5.0, 7.0)
	while s < cum[-1] and n < _arrows.instance_count:
		var a := RoadNet.sample(route, cum, s)
		var d := RoadNet.dir_at(route, cum, s)
		a += RoadNet.left(d) * 1.9
		_arrows.set_instance_transform(n, Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), Vector3(a.x, 0.07, a.y)))
		n += 1
		s += 7.0
	_arrows.visible_instance_count = n


func _end(win: bool, title: String) -> void:
	if over:
		return
	over = true
	running = false
	player.controls_on = false
	var time_bonus := 0
	if win and limit > 0.0:
		time_bonus = int(limit - elapsed) * 10
		score += time_bonus
	if win and data.kind == "health":
		score += int(health) * 5
	_marker.visible = false
	_ring.visible = false
	_next_ring.visible = false
	route = PackedVector2Array()
	Sfx.play("success" if win else "fail")
	var stars := 0
	if win:
		stars = 1 + int(limit <= 0.0 or elapsed < limit * 0.72) + int(counts.crashes <= 1 and counts.challans == 0)
	finished.emit({"win": win, "title": title, "score": score, "time": elapsed, "bonus": time_bonus, "stars": stars, "counts": counts})
