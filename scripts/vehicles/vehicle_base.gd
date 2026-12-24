class_name VehicleBase
extends RigidBody3D
## Four-ray suspension car on a rigid body, tuned for stable, forgiving driving.
## Potholes and speed breakers are analytic height offsets, so they shake but never trap the car.

signal pothole_hit(severity: float, water: bool)
signal pothole_dodged
signal crashed(force: float, other: Node)
signal honked
signal was_reset

const RAY_UP := 0.35
const REST := 0.10

var engine_force := 6800.0
var power := 88000.0
var top_speed := 36.0        ## m/s
var grip := 1.18
var steer_max := 0.60
var com_height := 0.34

var city: Node3D
var ai := {}                 ## test/autopilot input override: throttle, steer, brake, hand
var controls_on := true
var throttle := 0.0
var steer := 0.0
var braking := false
var handbrake := false
var speed := 0.0             ## signed forward speed, m/s
var grounded := 0
var airtime := 0.0
var lights_on := false
var shake := 0.0
var wheels: Array[Dictionary] = []
var radius := 0.345
var dims := Vector3(1.8, 1.6, 4.2)

var _visual: Node3D
var _head: Array[SpotLight3D] = []
var _head_glow: MeshInstance3D
var _brake_glow: MeshInstance3D
var _tail_glow: MeshInstance3D
var _dust: Array[GPUParticles3D] = []
var _splash: GPUParticles3D
var _engine: AudioStreamPlayer
var _skid: AudioStreamPlayer
var _skid_amt := 0.0
var _prev_v := Vector3.ZERO
var _crash_cd := 0.0
var _flip := 0.0
var _near := {}
var _hole_cd := 0.0
var _rpm := 0.0
var _slide := 0.0


func setup(c: Node3D) -> void:
	city = c


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2
	mass = 1150.0
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, com_height, 0)
	angular_damp = 0.8
	var pm := PhysicsMaterial.new()
	pm.friction = 0.15
	pm.bounce = 0.05
	physics_material_override = pm
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_build()
	_effects()


## Overridden: creates meshes, collision shapes and wheel entries.
func _build() -> void:
	pass


func add_shape(ctr: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = ctr
	add_child(cs)


func add_wheel(p: Vector3, front: bool, mesh: Mesh) -> void:
	var pivot := Node3D.new()
	var spin := MeshInstance3D.new()
	spin.mesh = mesh
	pivot.add_child(spin)
	pivot.position = p
	_visual.add_child(pivot)
	wheels.append({"pos": p, "front": front, "pivot": pivot, "spin": spin, "y": p.y, "hit": false, "surf": 1, "hole": -1, "point": Vector3.ZERO})


func add_lamps(heads: Array[Vector3], brake_mb: MeshBuilder, head_mb: MeshBuilder) -> void:
	_head_glow = head_mb.instance(_visual, "HeadGlow", false)
	_brake_glow = brake_mb.instance(_visual, "BrakeGlow", false)
	_brake_glow.visible = false
	_tail_glow = MeshInstance3D.new()
	_tail_glow.mesh = _brake_glow.mesh
	_tail_glow.scale = Vector3(0.995, 0.995, 0.999)
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.albedo_color = Color(0.62, 0.015, 0.01)
	_tail_glow.material_override = tm
	_visual.add_child(_tail_glow)
	for h in heads:
		var l := SpotLight3D.new()
		l.position = h
		l.rotation_degrees = Vector3(-3.5, 0, 0)
		l.spot_range = 60.0
		l.spot_angle = 36.0
		l.spot_attenuation = 0.8
		l.light_energy = 75.0
		l.light_color = Color(1.0, 0.95, 0.85)
		l.shadow_enabled = h.x > 0.0 and Game.quality > 1
		_visual.add_child(l)
		_head.append(l)
	set_lights(Game.time_of_day >= 2)


func set_lights(on: bool) -> void:
	lights_on = on
	for l in _head:
		l.visible = on
	if _head_glow:
		_head_glow.visible = on
		_tail_glow.visible = on


func _effects() -> void:
	for x: float in [-0.7, 0.7]:
		var g := GPUParticles3D.new()
		g.amount = 40
		g.lifetime = 1.7
		g.position = Vector3(x, 0.25, dims.z * 0.38)
		g.emitting = false
		g.local_coords = false
		g.process_material = Fx.dust_process(Vector3(0.25, 0.1, 0.2), Vector3(0, 0.9, 1.2), 0.9, 2.6)
		g.draw_pass_1 = Fx.puff_mesh(Color(0.70, 0.53, 0.35), 0.28)
		g.visibility_aabb = AABB(Vector3(-30, -4, -30), Vector3(60, 16, 60))
		add_child(g)
		_dust.append(g)
	_splash = GPUParticles3D.new()
	_splash.amount = 60
	_splash.lifetime = 0.8
	_splash.one_shot = true
	_splash.explosiveness = 0.95
	_splash.emitting = false
	_splash.local_coords = false
	var p := Fx.dust_process(Vector3(0.6, 0.05, 0.4), Vector3(0, 4.2, 0), 0.10, 0.42)
	p.gravity = Vector3(0, -9.8, 0)
	p.spread = 62.0
	_splash.process_material = p
	_splash.draw_pass_1 = Fx.puff_mesh(Color(0.62, 0.55, 0.45), 0.85)
	add_child(_splash)
	_engine = Sfx.loop(_engine_sound(), self)
	_skid = Sfx.loop("skid", self)


func _engine_sound() -> String:
	return "engine"


func place(xf: Transform3D) -> void:
	global_transform = xf
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_v = Vector3.ZERO
	_crash_cd = 1.0
	_near.clear()
	reset_physics_interpolation()


## Puts the car upright on the nearest road, in the left lane.
func rescue() -> void:
	var p := Vector2(global_position.x, global_position.z)
	var r: Dictionary = city.net.nearest(p, 6)
	if r.is_empty():
		r = {"pos": Vector2(-120, 0), "dir": Vector2(1, 0), "edge": city.net.edges[0]}
	var d: Vector2 = r.dir
	var f := Vector2(-global_basis.z.x, -global_basis.z.z)
	if not r.edge.oneway and f.dot(d) < 0.0:
		d = -d
	# look for a spot with open road ahead, nearest first
	var q: Vector2 = r.pos + RoadNet.left(d) * (r.edge.hw * 0.45)
	for k in 27:
		var along := ceilf(k / 3.0) * 3.0
		var at: Vector2 = r.pos + d * along
		var near: Dictionary = city.net.nearest(at, 2)
		if near.is_empty():
			break
		var nd: Vector2 = near.dir if near.dir.dot(d) > 0.0 else -near.dir
		var cand: Vector2 = near.pos + RoadNet.left(nd) * (near.edge.hw * [0.45, 0.25, 0.62][k % 3])
		if _spot_free(cand, nd):
			q = cand
			d = nd
			break
	place(city.pose(q, -d, 0.15))
	was_reset.emit()


func _spot_free(p: Vector2, d: Vector2) -> bool:
	var sq := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(dims.x + 0.3, 1.0, dims.z + 6.0)
	sq.shape = b
	sq.collision_mask = 3
	sq.exclude = [get_rid()]
	sq.transform = city.pose(p + d * 3.0, -d, 0.95)
	return get_world_3d().direct_space_state.intersect_shape(sq, 1).is_empty()


func honk() -> void:
	Sfx.play("horn", -4.0)
	honked.emit()


func forward() -> Vector3:
	return -global_basis.z


func _read_input(dt: float) -> void:
	var t := 0.0
	var s := 0.0
	var b := 0.0
	handbrake = false
	if not ai.is_empty():
		t = ai.get("throttle", 0.0); b = ai.get("brake", 0.0); s = ai.get("steer", 0.0); handbrake = ai.get("hand", false)
	elif controls_on:
		t = Input.get_action_strength("accelerate")
		b = Input.get_action_strength("brake")
		s = Input.get_axis("right", "left")
		handbrake = Input.is_action_pressed("handbrake")
	else:
		b = 1.0 if speed > 0.4 else 0.0
	throttle = t - b
	var rate := 3.4 if absf(s) > 0.01 else 5.5
	steer = move_toward(steer, s, dt * rate)


func _unhandled_input(ev: InputEvent) -> void:
	if not controls_on or not ai.is_empty():
		return
	if ev.is_action_pressed("headlights"):
		set_lights(not lights_on)
		Sfx.play("click", -6.0)
	elif ev.is_action_pressed("horn"):
		honk()
	elif ev.is_action_pressed("reset"):
		rescue()


func _physics_process(dt: float) -> void:
	_read_input(dt)
	speed = linear_velocity.dot(forward())
	_drive(dt)
	_after(dt)


func _drive(dt: float) -> void:
	var space := get_world_3d().direct_space_state
	var up := global_basis.y
	var com := global_transform * center_of_mass
	var m4 := mass * 0.25
	var k := m4 * 9.8 / REST
	var damp := 2.0 * 0.5 * sqrt(k * m4)
	var length := RAY_UP + REST + radius
	var kmh := absf(speed) * 3.6
	var angle := steer * steer_max / (1.0 + kmh * 0.026)
	var drive := 0.0
	braking = false
	if throttle > 0.05:
		if speed < -0.8:
			braking = true
		elif speed < top_speed:
			drive = throttle * minf(engine_force, power / maxf(speed, 3.0))
	elif throttle < -0.05:
		if speed > 0.8:
			braking = true
		elif speed > -8.0:
			drive = throttle * engine_force * 0.55
	grounded = 0
	_slide = 0.0
	for w in wheels:
		var from: Vector3 = global_transform * (w.pos + Vector3.UP * RAY_UP)
		var q := PhysicsRayQueryParameters3D.create(from, from - up * (length + 0.25), 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		w.hit = false
		if hit.is_empty() or hit.normal.y < 0.3:
			w.y = lerpf(w.y, w.pos.y - REST, minf(1.0, dt * 10.0))
			continue
		var d: float = from.distance_to(hit.position)
		var gp := Vector2(hit.position.x, hit.position.z)
		var low: bool = hit.position.y < 0.05
		if low:
			d -= city.bump_at(gp)
			_check_hole(w, gp)
		w.surf = city.surface_at(gp) if low else 1
		var comp: float = length - d
		if comp <= 0.0:
			w.y = lerpf(w.y, w.pos.y - REST, minf(1.0, dt * 14.0))
			continue
		w.hit = true
		grounded += 1
		w.y = lerpf(w.y, clampf(w.pos.y + RAY_UP + radius - d, w.pos.y - REST, w.pos.y + 0.13), minf(1.0, dt * 28.0))
		w.point = hit.position
		var v := linear_velocity + angular_velocity.cross(hit.position - com)
		var n: Vector3 = hit.normal
		var load: float = k * comp - damp * v.dot(up)
		if comp > 0.24:
			load += (comp - 0.24) * k * 4.0
		load = clampf(load, 0.0, m4 * 9.8 * 5.5)
		apply_force(up * load, hit.position - global_position)
		# tyre forces
		var wb := global_basis
		if w.front:
			wb = global_basis.rotated(up, angle)
		var f := (-wb.z).slide(n).normalized()
		var r := wb.x.slide(n).normalized()
		var mu := grip * (1.0 if w.surf == 1 else 0.80) * (0.82 if Game.time_of_day == 3 else 1.0)
		if handbrake and not w.front:
			mu *= 0.48
		var vl := v.dot(r)
		var vf := v.dot(f)
		var fy := -vl * m4 / dt * 0.28
		var fx := drive * 0.25
		if braking:
			fx = -signf(vf) * minf(absf(vf) * m4 / dt * 0.5, m4 * 9.2)
		elif handbrake and not w.front:
			fx = -signf(vf) * minf(absf(vf) * m4 / dt * 0.5, m4 * 9.0)
		elif absf(drive) < 1.0:
			fx = -signf(vf) * minf(absf(vf) * m4 / dt * 0.4, m4 * (0.75 if absf(vf) > 0.7 else 3.0))
		var cap := mu * maxf(load, m4 * 2.0)
		var ff := Vector2(fx, fy)
		if ff.length() > cap:
			_slide = maxf(_slide, clampf((ff.length() / cap - 1.0) * 0.5, 0.0, 1.0) * clampf(v.length() / 7.0, 0.0, 1.0))
			ff = ff.normalized() * cap
		# act part-way up to the centre of mass: less body roll, no flips
		var ap: Vector3 = hit.position.lerp(hit.position + up * com_height, 0.62)
		apply_force(f * ff.x + r * ff.y, ap - global_position)
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.62)
	if grounded == 0:
		airtime += dt
		var fix := up.cross(Vector3.UP)
		apply_torque(fix * mass * 7.0 - angular_velocity * mass * 0.9)
	else:
		airtime = 0.0
	# steering assist keeps the nose where the player points
	if grounded > 2 and absf(speed) > 1.0:
		var want := angle * speed / (dims.z * 0.62)
		want = clampf(want, -1.9, 1.9)
		var have := angular_velocity.dot(up)
		apply_torque(up * (want - have) * mass * (3.2 if not handbrake else 1.0))


func _check_hole(w: Dictionary, p: Vector2) -> void:
	var h: Dictionary = city.pothole_at(p)
	if h.is_empty():
		w.hole = -1
		return
	if w.hole == h.id:
		return
	w.hole = h.id
	_near[h.id] = -1.0
	if absf(speed) < 2.0:
		return
	var sev := clampf(h.depth / 0.16 * (0.35 + absf(speed) / 22.0), 0.1, 1.0)
	shake = maxf(shake, sev)
	apply_impulse(Vector3.DOWN * mass * sev * 0.25, global_basis * w.pos)
	if _hole_cd <= 0.0:
		_hole_cd = 0.35
		var wet: bool = h.water or Game.time_of_day == 3
		Sfx.play("thud", linear_to_db(0.3 + sev * 0.8), randf_range(0.9, 1.1))
		if wet:
			Sfx.play("splash", linear_to_db(0.25 + sev * 0.6), randf_range(0.9, 1.15))
			_splash.position = w.pos - Vector3(0, w.pos.y - 0.1, 0)
			_splash.restart()
		pothole_hit.emit(sev, wet)


func _after(dt: float) -> void:
	_hole_cd -= dt
	_crash_cd -= dt
	shake = move_toward(shake, 0.0, dt * 2.6)
	var dv := (_prev_v - linear_velocity).length()
	if _crash_cd <= 0.0 and get_contact_count() > 0 and dv > 2.0:
		_crash_cd = 0.7
		var o: Node = null
		for b in get_colliding_bodies():
			o = b
		shake = maxf(shake, clampf(dv / 9.0, 0.2, 1.0))
		Sfx.play("crash", linear_to_db(clampf(dv / 9.0, 0.15, 1.0)), randf_range(0.85, 1.15))
		crashed.emit(dv, o)
	_prev_v = linear_velocity
	if global_basis.y.y < 0.35 or global_position.y < -3.0:
		_flip += dt
		if _flip > 2.2 or global_position.y < -3.0:
			_flip = 0.0
			rescue()
	else:
		_flip = 0.0
	_track_dodges()
	var dusty := 0.0
	for w in wheels:
		if w.hit and w.surf != 1 and not w.front:
			dusty = 1.0
	if Game.time_of_day != 3 and dusty == 0.0 and grounded > 0:
		var r: Dictionary = city.net.nearest(Vector2(global_position.x, global_position.z), 1)
		if not r.is_empty() and r.edge.zone == "site":
			dusty = 0.7
	if Game.time_of_day == 3:
		dusty = 0.0
	for g in _dust:
		g.emitting = dusty > 0.0 and absf(speed) > 2.5
		g.amount_ratio = clampf(absf(speed) / 13.0, 0.15, 1.0) * maxf(dusty, 0.1)


## A pothole that passes under or beside the car without a wheel in it counts as dodged.
func _track_dodges() -> void:
	if speed < 5.0 or grounded < 3:
		return
	var me := Vector2(global_position.x, global_position.z)
	var f := Vector2(forward().x, forward().z)
	for h: Dictionary in city.holes_near(me + f * 5.0):
		if h.has("depth") and not _near.has(h.id):
			var v: Vector2 = h.pos - me
			if v.dot(f) > 1.0 and v.dot(f) < 8.0 and absf(v.cross(f)) < 1.9 + h.r * 0.5 and h.r > 0.55:
				_near[h.id] = 1.0
	for id: int in _near.keys():
		if _near[id] > 0.0:
			var v: Vector2 = city.potholes[id].pos - me
			if v.dot(f) < -3.0:
				_near[id] = -1.0
				if v.length() < 9.0:
					pothole_dodged.emit()
	if _near.size() > 60:
		_near.clear()


func _process(dt: float) -> void:
	var angle := steer * steer_max / (1.0 + absf(speed) * 3.6 * 0.012)
	for w in wheels:
		var pv: Node3D = w.pivot
		pv.position.y = w.y
		pv.rotation.y = angle if w.front else 0.0
		(w.spin as Node3D).rotate_x(-speed / radius * dt)
	if _brake_glow:
		_brake_glow.visible = braking or handbrake
	_audio(dt)


func _audio(dt: float) -> void:
	var gears := [0.0, 6.0, 12.0, 19.0, 27.0, 40.0]
	var g := gear()
	var lo: float = gears[g - 1] if g > 0 else 0.0
	var hi: float = gears[g] if g > 0 else 8.0
	var rev := clampf((absf(speed) - lo) / (hi - lo), 0.0, 1.0)
	_rpm = lerpf(_rpm, 0.18 + rev * 0.6 + absf(throttle) * 0.25, minf(1.0, dt * 7.0))
	_engine.pitch_scale = 0.55 + _rpm * 1.35
	_engine.volume_db = linear_to_db(0.10 + absf(throttle) * 0.13 + _rpm * 0.08)
	_skid_amt = lerpf(_skid_amt, _slide if grounded > 0 else 0.0, minf(1.0, dt * 9.0))
	_skid.volume_db = linear_to_db(maxf(_skid_amt * 0.22, 0.0001))


func gear() -> int:
	if speed < -0.5:
		return -1
	var s := absf(speed)
	if s < 0.4 and absf(throttle) < 0.05:
		return 0
	return 1 if s < 6 else (2 if s < 12 else (3 if s < 19 else (4 if s < 27 else 5)))


func gear_text() -> String:
	var g := gear()
	return "R" if g < 0 else ("N" if g == 0 else str(g))


func mode_text() -> String:
	return "DRIVE"


func battery_level() -> float:
	return -1.0


func altitude() -> float:
	return global_position.y
