extends Node
## Automated play-tests. Run one case per process:  -- --case=<name>
## Cases: world, drive, flow, traffic, m0..m4, soak, roam1..roam4. Prints PASS/FAIL lines; exit code = failures.

var fails := 0
var game: GameScene
var case := "world"
var out_dir := ""
var _line := 2.0
var _probe: PhysicsShapeQueryParameters3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			case = a.trim_prefix("--case=")
		if a.begins_with("--out="):
			out_dir = a.trim_prefix("--out=")
		if a.begins_with("--time="):
			Game.time_of_day = int(a.trim_prefix("--time="))
	_detach.call_deferred()


func _detach() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	process_mode = Node.PROCESS_MODE_ALWAYS
	if case == "world":
		_world()
	elif case == "drive":
		await _drive()
	elif case == "flow":
		await _flow()
	elif case == "traffic":
		await _traffic()
	elif case == "soak":
		await _soak()
	elif case.begins_with("look"):   # one picture of the first mission's start, to compare renderers
		Game.traffic_count = 0
		Game.time_of_day = int(case.substr(4))
		await load_game(0)
		await secs(4.0)
		var tag := "%s_%d" % ["gl" if Game.compat else "fwd", Game.time_of_day]
		get_viewport().get_texture().get_image().save_png("res://build/web_look/look_%s.png" % tag)
	elif case == "webperf":
		await _webperf()
	elif case.begins_with("roam"):
		await _roam()
	elif case.begins_with("m"):
		await _mission(int(case.substr(1)))
	print("RESULT %s failures=%d" % [case, fails])
	get_tree().quit(fails)


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + case + ": " + what)
	if not ok:
		fails += 1


func load_game(idx: int, vehicle := 0) -> void:
	Game.mission = idx
	Game.vehicle = vehicle
	Game.change_scene("res://scenes/city.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	while not (get_tree().current_scene is GameScene and (get_tree().current_scene as GameScene).pause):
		await get_tree().process_frame
	game = get_tree().current_scene as GameScene


func ticks(n: int) -> void:
	for k in n:
		await get_tree().physics_frame


func secs(s: float) -> void:
	await ticks(int(s * 60))


func _world() -> void:
	var city: Node3D = await Game.attach_city(self)
	var net: RoadNet = city.net
	var bad := []
	for n: String in net.nodes:
		var exits := 0
		for e in net.edges:
			exits += int(e.a == n) + int(e.b == n)
		if exits < 2:
			bad.append(n)
	check(bad.is_empty(), "no dead ends %s" % [bad])
	var broken := 0
	for a: String in net.nodes:
		for b: String in net.nodes:
			if a != b and net.astar.get_id_path(net._ids[a], net._ids[b]).is_empty():
				broken += 1
	check(broken == 0, "every junction reaches every other (%d unreachable)" % broken)
	# sweep a car-sized box down every lane looking for static obstacles
	await ticks(3)
	var space: PhysicsDirectSpaceState3D = city.get_world_3d().direct_space_state
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.7, 1.0, 3.6)
	var hits := {}
	for e in net.edges:
		for d: int in ([1] if e.oneway else [1, -1]):
			for li in net.lane_offsets(e).size():
				var ln := net.lane(e, d, li)
				for i in ln.size() - 1:
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = bx
					q.collision_mask = 1
					q.transform = city.pose(ln[i], ln[i] - ln[i + 1], 0.95)
					if not space.intersect_shape(q, 1).is_empty():
						hits["%s %s->%s" % [e.name, e.a, e.b]] = ln[i]
	check(hits.is_empty(), "all lanes clear of static obstacles %s" % [hits])
	check(city.potholes.size() > 150, "%d potholes" % city.potholes.size())
	check(city.stats.buildings > 250, "%d buildings, built in %d ms" % [city.stats.buildings, city.stats.build_ms])
	for m: Dictionary in Missions.LIST:
		if m.kind in ["drive", "health"]:
			for c: Vector3 in m.cps:
				var r: Dictionary = net.nearest(Vector2(c.x, c.z))
				if r.is_empty() or r.dist > 5.0:
					check(false, "%s checkpoint %s is off the road" % [m.name, c])
	var buried := 0
	for p: Vector3 in city.pedhas:
		var q := PhysicsPointQueryParameters3D.new()
		q.position = p + Vector3.UP * 0.5
		if not space.intersect_point(q, 1).is_empty():
			buried += 1
			print("  buried pedha ", p)
	check(buried == 0, "collectibles reachable (%d buried)" % buried)


func _drive() -> void:
	Game.traffic_count = 0
	await load_game(5)
	var p := game.player
	await secs(3.3)
	check(p.controls_on, "controls unlock after countdown")
	check(absf(p.global_position.y) < 0.3 and p.grounded == 4, "car settles on four wheels (y=%.3f)" % p.global_position.y)
	# long straight, west on the main road
	p.place(game.city.pose(Vector2(-240, -5.0), Vector2(-1, 0), 0.1))
	p.ai = {"throttle": 1.0}
	var t := 0.0
	while p.speed < 60.0 / 3.6 and t < 12.0:
		await ticks(1)
		t += 1.0 / 60.0
	check(t < 7.0, "0-60 km/h in %.1f s" % t)
	var x0 := p.global_position.x
	p.ai = {"brake": 1.0}
	t = 0.0
	while p.speed > 0.6 and t < 8.0:
		await ticks(1)
		t += 1.0 / 60.0
	check(p.global_position.x - x0 < 32.0, "stops from 60 in %.1f m" % (p.global_position.x - x0))
	await secs(2.0)
	check(p.speed < -2.0 and p.speed > -9.5, "reverse works (%.1f m/s)" % p.speed)
	p.ai = {"brake": 0.0}
	p.place(game.city.pose(Vector2(-230, -5.0), Vector2(-1, 0), 0.1))
	p.ai = {"throttle": 0.35, "steer": 1.0}
	var y0 := p.global_rotation.y
	await secs(1.6)
	check(angle_difference(y0, p.global_rotation.y) > 0.12, "A steers left (%.2f rad)" % angle_difference(y0, p.global_rotation.y))
	# full-speed slalom must not roll the car
	p.place(game.city.pose(Vector2(-245, -4.0), Vector2(-1, 0), 0.1))
	var up := 1.0
	for k in 300:
		p.ai = {"throttle": 1.0, "steer": 1.0 if (k / 40) % 2 == 0 else -1.0, "hand": k > 220}
		await ticks(1)
		up = minf(up, p.global_basis.y.y)
	check(up > 0.75, "no roll-over in slalom with handbrake (min up %.2f)" % up)
	# wall impact
	var hit := [0.0]
	p.crashed.connect(func(f: float, _o: Node): hit[0] = f)
	p.place(Transform3D(Basis(Vector3.UP, 0), Vector3(-88, 0.1, 186)))
	p.rotation.y = PI
	p.ai = {"throttle": 1.0}
	await secs(3.5)
	check(hit[0] > 3.0 and p.global_position.z < 208.0, "building stops the car (impact %.1f, z=%.1f)" % [hit[0], p.global_position.z])
	# pothole shakes but never traps
	var big: Dictionary = {}
	for h: Dictionary in game.city.potholes:
		var clear := true
		for c in game.traffic.cows:
			clear = clear and c.pos.distance_to(h.pos) > 24.0
		if clear and (big.is_empty() or h.r > big.r):
			big = h
	var holes := [0]
	p.pothole_hit.connect(func(_s: float, _w: bool): holes[0] += 1)
	var nr: Dictionary = game.city.net.nearest(big.pos)
	p.place(game.city.pose(big.pos - nr.dir * 14.0 + RoadNet.left(nr.dir) * 0.8, -nr.dir, 0.1))
	p.ai = {"throttle": 0.6}
	for k in 7:
		await secs(0.5)
		print("  hole run ", p.global_position, " v ", p.speed, " hole ", big.pos, " r ", big.r)
	check(holes[0] > 0, "pothole detected (%d wheel events)" % holes[0])
	check(p.global_position.distance_to(Vector3(big.pos.x, 0, big.pos.y)) > 2.0, "pothole does not trap the car")
	# sit in the hole and drive out
	p.place(game.city.pose(big.pos, -nr.dir, 0.1))
	p.ai = {"throttle": 0.0}
	await secs(1.0)
	p.ai = {"throttle": 0.7}
	await secs(2.0)
	check(p.speed > 3.0, "drives out of the biggest pothole")
	# flyover ramp, gap jump
	p.place(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(66, 0.1, 0.9)))
	p.ai = {"throttle": 1.0}
	var top := 0.0
	var landed := false
	for k in 700:
		var z := p.global_position.z
		var yaw := angle_difference(-PI / 2, p.global_rotation.y)
		p.ai = {"throttle": 1.0, "steer": clampf((z - 0.0) * 0.12 - yaw * 1.6, -1, 1)}
		await ticks(1)
		top = maxf(top, p.global_position.y)
		if p.global_position.x > 189.0 and p.global_position.y > 6.0 and p.grounded > 1:
			landed = true
			break
	check(top > 7.0, "ramp climbs to the deck (%.1f m)" % top)
	check(landed, "gap jump lands on the far deck (x=%.0f, %.0f km/h)" % [p.global_position.x, p.speed * 3.6])
	p.ai = {"brake": 1.0}
	# rescue from upside down
	p.place(Transform3D(Basis(Vector3.BACK, PI), Vector3(-120, 1.8, -5)))
	p.ai = {"throttle": 0.0}
	await secs(4.0)
	check(p.global_basis.y.y > 0.9, "auto-rights after a roll")
	# cows and horn
	Game.traffic_count = 6


func _flow() -> void:
	Game.change_scene("res://scenes/main_menu.tscn")
	await ticks(20)
	var menu := get_tree().current_scene
	check(menu != null and menu._play != null, "main menu opens")
	for id: String in ["missions", "vehicles", "settings", "controls"]:
		menu._show(id)
		await ticks(2)
		check(menu._pages[id].visible, "menu page '%s' opens" % id)
	menu.start(0)
	await ticks(5)
	game = get_tree().current_scene as GameScene
	check(game != null and game.player is PlayerCar, "PLAY starts mission 1 with the car")
	await secs(3.4)
	# real key events rather than the autopilot
	_key(KEY_W, true)
	await secs(2.0)
	check(game.player.speed > 3.0, "W key accelerates (%.1f m/s)" % game.player.speed)
	_key(KEY_W, false)
	_key(KEY_S, true)
	await secs(1.6)
	_key(KEY_S, false)
	check(game.player.speed < 2.0, "S key brakes")
	var was: bool = game.player.lights_on
	_tap(KEY_H)
	await ticks(3)
	check(game.player.lights_on != was, "H toggles headlights")
	_tap(KEY_C)
	await ticks(3)
	check(game.camera.view == 1, "C changes camera")
	var cam_ok := true
	for k in 3:
		await ticks(20)
		cam_ok = cam_ok and game.camera.global_position.distance_to(game.player.global_position) < 18.0
		_tap(KEY_C)
	check(cam_ok, "camera follows in every view")
	var honk := [0]
	game.player.honked.connect(func(): honk[0] += 1)
	_tap(KEY_G)
	await ticks(3)
	check(honk[0] == 1, "G sounds the horn")
	_tap(KEY_ESCAPE)
	await ticks(3)
	check(get_tree().paused and game.pause.visible, "ESC pauses")
	var e0 := game.mission.elapsed
	await ticks(30)
	check(is_equal_approx(e0, game.mission.elapsed), "timer stops while paused")
	_tap(KEY_ESCAPE)
	await ticks(3)
	check(not get_tree().paused, "ESC resumes")
	var id0 := game.get_instance_id()
	game.pause.restart.emit()
	await ticks(6)
	game = get_tree().current_scene as GameScene
	check(game != null and game.get_instance_id() != id0 and game.mission.index == 0 and game.mission.elapsed == 0.0, "restart gives a fresh mission")
	await secs(3.2)
	game.mission.elapsed = game.mission.limit - 0.05
	await secs(1.6)
	check(game.mission.over, "time-out fails the mission")
	check(_find_button(game.hud, "REPLAY") != null, "result screen offers REPLAY")
	_find_button(game.hud, "REPLAY").pressed.emit()
	await ticks(6)
	game = get_tree().current_scene as GameScene
	check(game != null and not game.mission.over, "REPLAY restarts")
	Game.change_scene("res://scenes/main_menu.tscn")
	await ticks(6)
	check(get_tree().current_scene.name == "MainMenu", "back to main menu")
	# EV: ground missions refuse flight, free roam allows it
	await load_game(0, 1)
	await secs(3.3)
	_tap(KEY_F)
	await ticks(5)
	check(game.player is FlyingCar and not (game.player as FlyingCar).flying, "flight blocked on ground missions")
	await load_game(5, 1)
	await secs(3.3)
	var ev := game.player as FlyingCar
	_tap(KEY_F)
	await secs(3.0)
	check(ev.flying and ev.global_position.y > 3.0, "F takes off (%.1f m)" % ev.global_position.y)
	var hy := ev.global_position.y
	await secs(2.0)
	check(absf(ev.global_position.y - hy) < 0.8, "hover holds height")
	_key(KEY_SPACE, true)
	await secs(3.0)
	_key(KEY_SPACE, false)
	check(ev.global_position.y > hy + 15.0, "SPACE ascends (%.0f m)" % ev.global_position.y)
	var p0 := ev.global_position
	_key(KEY_W, true)
	await secs(2.0)
	var v1 := ev.speed
	_key(KEY_B, true)
	await secs(2.0)
	check(ev.speed > v1 + 8.0, "B boosts (%.0f to %.0f km/h)" % [v1 * 3.6, ev.speed * 3.6])
	_key(KEY_B, false)
	_key(KEY_W, false)
	check(ev.global_position.distance_to(p0) > 40.0, "W flies forward")
	await secs(2.5)
	var b := ev.global_basis
	p0 = ev.global_position
	_key(KEY_D, true)
	await secs(1.2)
	_key(KEY_D, false)
	check((ev.global_position - p0).dot(b.x) > 3.0, "D slides right")
	check(ev.battery < 99.0, "battery drains in flight (%.0f%%)" % ev.battery)
	hy = ev.global_position.y
	_key(KEY_SHIFT, true)
	await secs(1.0)
	_key(KEY_SHIFT, false)
	check(ev.global_position.y < hy - 5.0, "SHIFT descends")
	_tap(KEY_F)
	var t := 0.0
	while ev.flying and t < 30.0:
		await ticks(1)
		t += 1.0 / 60.0
	await secs(1.0)
	check(not ev.flying and ev.global_basis.y.y > 0.8, "auto-landing completes in %.0f s" % t)


## Many scene changes: memory, nodes and orphans must level off.
func _soak() -> void:
	var base := {}
	for k in 16:
		await load_game(k % 6, k % 2)
		await secs(3.5)
		game.player.ai = {"throttle": 1.0}
		await secs(2.0)
		Game.change_scene("res://scenes/main_menu.tscn")
		await ticks(8)
		var now := {"mem": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, "nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
		if k == 5:
			base = now
		if k % 5 == 0:
			print("  cycle ", k, " ", now)
		if k == 15:
			check(now.mem - base.mem < 6.0, "memory steady over 10 more reloads (%.1f to %.1f MB)" % [base.mem, now.mem])
			check(now.nodes <= base.nodes + 5 and now.orphans <= base.orphans + 2, "no node leaks (%d to %d)" % [base.nodes, now.nodes])


## 150 simulated seconds of free roam, bot driving between random junctions.
func _roam() -> void:
	Game.traffic_count = 26
	await load_game(5)
	var p := game.player
	await secs(3.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(case.substr(4)) * 97 + 11
	var keys: Array = game.city.net.nodes.keys()
	var goal := Vector2.ZERO
	var left := 0.0
	var reached := 0
	var rescues := 0
	var stuck := 0.0
	var fell := 0
	for k in 150 * 60:
		await ticks(1)
		left -= 1.0 / 60.0
		var me := Vector2(p.global_position.x, p.global_position.z)
		if left <= 0.0 or me.distance_to(goal) < 9.0:
			reached += int(me.distance_to(goal) < 9.0)
			goal = game.city.net.nodes[keys[rng.randi() % keys.size()]]
			left = 90.0
		if k % 12 == 0:
			game.mission.route = game.city.net.route(me, goal)
		_driver(p)
		stuck = stuck + 1.0 / 60.0 if absf(p.speed) < 0.7 else 0.0
		if stuck > 9.0:
			stuck = 0.0
			rescues += 1
			print("  rescue at ", p.global_position, " near ", _around(p))
			p.rescue()
		if p.global_position.y < -1.0 or not p.global_position.is_finite():
			fell += 1
	check(fell == 0, "never falls through the world")
	check(reached >= 2 and rescues < 8, "150 s of driving: %d destinations, %d resets, %s" % [reached, rescues, game.mission.counts])


func _find_button(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text:
		return n
	for c in n.get_children():
		var r := _find_button(c, text)
		if r:
			return r
	return null


func _key(k: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)


func _tap(k: Key) -> void:
	_key(k, true)
	_key.call_deferred(k, false)


func _traffic() -> void:
	Game.traffic_count = 30
	await load_game(5)
	var p := game.player
	await secs(3.2)
	p.ai = {"throttle": 0.0}
	p.place(game.city.pose(Vector2(15, -20), Vector2(0, 1), 0.1))
	var moved := {}
	var wrong := 0
	var overlap := 0
	var red := 0
	var samples := 0
	var dist := 0.0
	for k in 90 * 60:
		await ticks(1)
		if k % 30 != 0:
			continue
		for t in game.traffic.list:
			samples += 1
			dist += t.v * 0.5
			moved[t] = moved.get(t, 0.0) + t.v * 0.5
			var r: Dictionary = game.city.net.nearest(t.pos2)
			if r.dist > r.edge.hw + 1.0:
				wrong += 1
			for o in game.traffic.list:
				if o != t and o.pos2.distance_to(t.pos2) < (o.width + t.width) * 0.4:
					overlap += 1
	var slow := 0
	for t: TrafficVehicle in moved:
		if moved[t] < 90.0:
			slow += 1
			print("  slow: ", t.kind, " ", t.edge.name, " ", t.pos2, " moved ", moved[t])
	check(slow <= 3, "traffic keeps flowing for 90 s (%d of 30 slow, mean %.1f m/s)" % [slow, dist / samples * 2.0])
	check(wrong < samples * 0.01, "vehicles stay on roads (%d / %d samples off)" % [wrong, samples])
	check(overlap < samples * 0.012, "vehicles rarely overlap (%d / %d)" % [overlap, samples])
	# left-hand rule
	var left := 0
	var n := 0
	for t in game.traffic.list:
		var r: Dictionary = game.city.net.nearest(t.pos2)
		if r.edge == t.edge and not r.edge.oneway and t.remaining() > 6.0 and t.s > 22.0:
			n += 1
			left += int((t.pos2 - r.pos).dot(RoadNet.left(t.fwd2)) > 0.0)
	check(left == n, "left-hand traffic (%d / %d)" % [left, n])
	# cow gives way to the horn
	var cow: Dictionary = game.traffic.cows[0]
	for c in game.traffic.cows:
		if not c.go and c.pos.distance_to(c.home) < 0.5:
			cow = c
	p.place(game.city.pose(cow.pos + Vector2(-9, 0), Vector2(-1, 0), 0.1))
	var c0: Vector2 = cow.pos
	p.honk()
	await secs(4.0)
	check(cow.pos.distance_to(c0) > 1.5, "honking moves the cow")


## Drives or flies a whole mission through the real input path of the vehicle.
func _mission(idx: int) -> void:
	Game.traffic_count = 22
	await load_game(idx)
	var p := game.player
	var res := [{}]
	game.mission.finished.connect(func(r: Dictionary): res[0] = r)
	p.ai = {"throttle": 0.0}
	var stuck := 0.0
	var rescues := 0
	var t := 0.0
	var shots := 0
	while res[0].is_empty() and t < 400.0:
		await ticks(1)
		t += 1.0 / 60.0
		if game.mission.countdown > 0.0:
			continue
		if p is FlyingCar:
			_pilot(p as FlyingCar)
		else:
			_driver(p)
		if absf(p.speed) < 0.7:
			stuck += 1.0 / 60.0
			if stuck > 9.0:
				rescues += 1
				print("  rescue at ", p.global_position, " cp ", game.mission.index, " near ", _around(p))
				stuck = 0.0
				p.rescue()
		else:
			stuck = 0.0
		if out_dir != "" and t > shots * 9.0 + 5.0:
			shots += 1
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out_dir, case, shots])
	var r: Dictionary = res[0]
	check(not r.is_empty() and r.win, "%s completed: %s" % [Missions.LIST[idx].name, r])
	check(rescues <= 2, "limit %d s, %d rescues" % [game.mission.limit, rescues])
	if out_dir != "":
		await secs(1.8)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_end.png" % [out_dir, case])


func _around(p: VehicleBase) -> Array:
	var out := []
	for t in game.traffic.list:
		if t.pos2.distance_to(Vector2(p.global_position.x, p.global_position.z)) < 14.0:
			out.append([t.kind, t.pos2, t.v, t.want, t.stuck, t.by_player, t.by_cow])
	for c in game.traffic.cows:
		if c.pos.distance_to(Vector2(p.global_position.x, p.global_position.z)) < 14.0:
			out.append(["cow", c.pos])
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(2.4, 1.0, 6.0)
	q.shape = b
	q.collision_mask = 3
	q.transform = p.global_transform.translated_local(Vector3(0, 0.9, -1.0))
	q.exclude = [p.get_rid()]
	for h: Dictionary in p.get_world_3d().direct_space_state.intersect_shape(q, 4):
		var o: Node3D = h.collider.shape_owner_get_owner(h.collider.shape_find_owner(h.shape))
		out.append([h.collider.name, o.global_position, (o as CollisionShape3D).shape])
	return out


func _driver(p: VehicleBase) -> void:
	var rt := game.mission.route
	if rt.size() < 2:
		p.ai = {"throttle": 0.3}
		return
	var cum := RoadNet.cumulative(rt)
	var me := Vector2(p.global_position.x, p.global_position.z)
	# nearest point on the cached route
	var s0 := 0.0
	var bd := INF
	for i in mini(rt.size(), 14):
		var d := rt[i].distance_to(me)
		if d < bd:
			bd = d
			s0 = cum[i]
	var look := s0 + 5.0 + absf(p.speed) * 0.65
	var a := RoadNet.sample(rt, cum, look)
	var d1 := RoadNet.dir_at(rt, cum, minf(look, cum[-1] - 1.0))
	var e: RoadNet.Edge = game.city.net.nearest(me).edge
	# like a real driver: pick the line through the potholes with the least pain
	if _probe == null:
		_probe = PhysicsShapeQueryParameters3D.new()
		var pb := BoxShape3D.new()
		pb.size = Vector3(2.0, 1.0, 3.5)
		_probe.shape = pb
		_probe.collision_mask = 1
	var home := minf(e.hw * 0.42, 2.4)
	var best := INF
	var off := home
	for k in 11:
		var o := lerpf(0.8, maxf(1.2, e.hw - 1.4), k / 10.0)
		var cost := absf(o - home) * 0.25 + absf(o - _line) * 0.5
		for q in 9:
			var sq := s0 + 3.0 + q * 1.4
			if sq < cum[-1] - 0.5:
				var dq := RoadNet.dir_at(rt, cum, sq)
				var pq := RoadNet.sample(rt, cum, sq) + RoadNet.left(dq) * o
				for h: Dictionary in game.city.holes_near(pq):
					if h.has("depth"):
						for wx: float in [-0.75, 0.75]:
							if h.pos.distance_to(pq + RoadNet.left(dq) * wx) < h.r + 0.1:
								cost += 1.0
		for q in 4:
			var sq := s0 + 5.0 + q * 3.5
			if sq < cum[-1] - 0.5:
				var dq := RoadNet.dir_at(rt, cum, sq)
				_probe.transform = game.city.pose(RoadNet.sample(rt, cum, sq) + RoadNet.left(dq) * o, -dq, 0.95)
				if not p.get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty():
					cost += 8.0
		if cost < best:
			best = cost
			off = o
	_line = off
	a += RoadNet.left(d1) * off
	var l3 := p.global_transform.affine_inverse() * Vector3(a.x, p.global_position.y, a.y)
	var ang := atan2(-l3.x, -l3.z)
	var bend := absf(angle_difference(RoadNet.dir_at(rt, cum, s0 + 2.0).angle(), RoadNet.dir_at(rt, cum, minf(s0 + 14.0 + p.speed, cum[-1] - 1.0)).angle()))
	var want := clampf(12.5 - bend * 7.0 - absf(ang) * 6.0, 3.6, 12.5)
	var f := Vector2(p.forward().x, p.forward().z)
	for t in game.traffic.list:
		var v := t.pos2 - me
		if v.dot(f) > 0.0 and v.dot(f) < 6.0 + t.half + p.speed * 0.9 and absf(v.cross(f)) < 1.5 + t.width * 0.5:
			want = minf(want, maxf(0.0, t.v if v.dot(f) > 5.0 + t.half else 0.0))
	for c in game.traffic.cows:
		var v: Vector2 = c.pos - me
		if v.dot(f) > 0.0 and v.dot(f) < 14.0 and absf(v.cross(f)) < 1.8:
			want = minf(want, 0.0 if v.length() < 6.0 else 3.0)
			if not c.go:
				p.honk()
	var err := want - p.speed
	p.ai = {"throttle": clampf(err * 0.5, 0.0, 1.0), "brake": clampf(-err * 0.35 - 0.1, 0.0, 1.0) if p.speed > 0.5 else 0.0, "steer": clampf(ang * 2.3, -1.0, 1.0)}


func _pilot(p: FlyingCar) -> void:
	if not p.flying:
		p.ai = {"throttle": 0.0}
		if game.mission.index < Missions.LIST[4].cps.size():
			p.toggle_flight()
		return
	var tg := game.mission.target()
	var last := game.mission.is_last()
	if last:
		tg.y += 6.0
	var v := tg - p.global_position
	var flat := Vector2(v.x, v.z).length()
	var ang := angle_difference(p.global_rotation.y, atan2(-v.x, -v.z))
	if last and flat < 5.0:
		p.ai = {"throttle": 0.0}
		if not p.landing and p.linear_velocity.length() < 6.0:
			p.toggle_flight()
		return
	p.ai = {"throttle": clampf(flat / 22.0, 0.15, 1.0) * clampf(1.0 - absf(ang) * 0.9, 0.05, 1.0), "steer": clampf(ang * 2.0, -1, 1), "lift": clampf(v.y * 0.35, -1, 1)}


## Frame rate of the opening view with one setting changed at a time (browser version).
func _webperf() -> void:
	Game.traffic_count = 16
	await load_game(0)
	await secs(6.0)
	var vp := get_viewport()
	var sun: DirectionalLight3D = Game.city._sun
	var env: Environment = Game.city._env
	print("INFO window ", DisplayServer.window_get_size(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var hud: Array[CanvasItem] = []
	for l in get_tree().root.find_children("*", "CanvasLayer", true, false):
		for c in l.get_children():
			if c is CanvasItem and (c as CanvasItem).visible:
				hud.append(c)
	var sky: Sky = env.sky
	for v: String in ["base", "nosky", "nohud", "no3d", "noshadow", "nocity", "s0.5", "base"]:
		vp.scaling_3d_scale = 0.5 if v == "s0.5" else 1.0
		vp.msaa_3d = Viewport.MSAA_DISABLED
		sun.shadow_enabled = v != "noshadow"
		env.background_mode = Environment.BG_COLOR if v == "nosky" else Environment.BG_SKY
		env.sky = null if v == "nosky" else sky
		vp.disable_3d = v == "no3d"
		Game.city.visible = v != "nocity"
		for c in hud:
			c.visible = v != "nohud"
		for k in 12:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var n := 0
		while Time.get_ticks_usec() - t0 < 3000000:
			await get_tree().process_frame
			n += 1
		print("INFO %s fps %.1f" % [v, n / 3.0])
