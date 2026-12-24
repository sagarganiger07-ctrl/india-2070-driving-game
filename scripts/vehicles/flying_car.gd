class_name FlyingCar
extends VehicleBase
## "Vayu EV": drives like a car, then folds its wheels into lift rings and flies.

signal flight_changed(on: bool)
signal message(text: String)

const CEILING := 105.0

var color := Color(0.80, 0.84, 0.88)
var flying := false
var landing := false
var flight_allowed := true
var battery := 100.0
var boosting := false
var fold := 0.0
var agl := 0.0

var _yaw := 0.0
var _hover: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _thrust: Array[GPUParticles3D] = []
var _belly: OmniLight3D
var _warned := false
var _t := 0.0
var _hold_y := 0.0


func _ready() -> void:
	engine_force = 8600.0
	power = 150000.0
	top_speed = 44.0
	grip = 1.28
	com_height = 0.30
	super()
	_hover = Sfx.loop("hover", self)
	_wind = Sfx.loop("wind", self)


func _build() -> void:
	var mb := MeshBuilder.new()
	var info := VehicleModels.flyer(mb, color)
	dims = info.size
	radius = info.radius
	mb.instance(_visual, "Body")
	var wm := MeshBuilder.new()
	VehicleModels.wheel(wm, Vector3.ZERO, radius, 0.20, true, true)
	var mesh := wm.commit()
	for p: Vector3 in info.wheels:
		add_wheel(p, p.z < 0.0, mesh)
		var g := GPUParticles3D.new()
		g.amount = 22
		g.lifetime = 0.5
		g.position = Vector3(p.x, 0.2, p.z)
		g.emitting = false
		var pm := Fx.dust_process(Vector3(0.2, 0.0, 0.2), Vector3(0, -4.5, 0), 0.25, 0.7)
		pm.spread = 9.0
		g.process_material = pm
		var q := Fx.puff_mesh(Color(0.25, 0.85, 1.0), 0.35)
		(q.material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		(q.material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		g.draw_pass_1 = q
		add_child(g)
		_thrust.append(g)
	add_shape(Vector3(0, 0.58, 0), Vector3(1.88, 0.56, 4.5))
	add_shape(Vector3(0, 1.02, 0.1), Vector3(1.3, 0.5, 2.6))
	var hb := MeshBuilder.new()
	var bb := MeshBuilder.new()
	hb.box("glow", Vector3(0, 0.525, -2.262), Vector3(1.40, 0.035, 0.08), Color(1, 1, 1))
	bb.box("glow", Vector3(0, 0.74, 2.275), Vector3(1.48, 0.055, 0.08), Color(1.0, 0.12, 0.10))
	add_lamps([Vector3(-0.6, 0.55, -2.3), Vector3(0.6, 0.55, -2.3)], bb, hb)
	_belly = OmniLight3D.new()
	_belly.position = Vector3(0, -0.1, 0)
	_belly.light_color = Color(0.2, 0.8, 1.0)
	_belly.omni_range = 7.0
	_belly.light_energy = 0.0
	add_child(_belly)


func _engine_sound() -> String:
	return "ev"


func _unhandled_input(ev: InputEvent) -> void:
	super(ev)
	if controls_on and ai.is_empty() and ev.is_action_pressed("flight"):
		toggle_flight()


func toggle_flight() -> void:
	if flying:
		landing = not landing
		message.emit("AUTO-LANDING" if landing else "LANDING CANCELLED")
		return
	if not flight_allowed:
		message.emit("NO-FLY MISSION - WHEELS ONLY")
		return
	if battery < 5.0:
		message.emit("BATTERY TOO LOW - FIND A CHARGE PAD")
		return
	flying = true
	landing = false
	gravity_scale = 0.0
	_yaw = global_rotation.y
	_hold_y = global_position.y + 4.0
	message.emit("FLIGHT MODE")
	flight_changed.emit(true)


func _land() -> void:
	flying = false
	landing = false
	gravity_scale = 1.0
	_crash_cd = 0.6
	flight_changed.emit(false)


func place(xf: Transform3D) -> void:
	if flying:
		_land()
	super(xf)


func _drive(dt: float) -> void:
	_t += dt
	var on_pad := false
	for p: Vector3 in city.charge_pads:
		if global_position.distance_to(p) < 5.0:
			on_pad = true
	if not flying:
		battery = minf(100.0, battery + dt * (14.0 if on_pad else 1.1))
		super(dt)
		return
	_fly(dt)


func _fly(dt: float) -> void:
	grounded = 0
	braking = false
	_slide = 0.0
	var fwd := 0.0
	var side := 0.0
	var lift := 0.0
	var turn := 0.0
	boosting = false
	if not ai.is_empty():
		fwd = ai.get("throttle", 0.0) - ai.get("brake", 0.0)
		turn = ai.get("steer", 0.0); lift = ai.get("lift", 0.0); side = ai.get("side", 0.0); boosting = ai.get("boost", false)
	elif controls_on:
		fwd = Input.get_axis("brake", "accelerate")
		side = Input.get_axis("left", "right")
		lift = Input.get_axis("descend", "handbrake")
		turn = Input.get_axis("yaw_right", "yaw_left")
		boosting = Input.is_action_pressed("boost") and fwd > 0.1
	battery = maxf(0.0, battery - dt * (0.42 + absf(fwd) * 0.25 + (1.9 if boosting else 0.0)))
	if battery < 20.0 and not _warned:
		_warned = true
		message.emit("LOW BATTERY - LAND ON A CHARGE PAD")
	elif battery > 30.0:
		_warned = false
	if battery <= 0.0 and not landing:
		landing = true
		message.emit("BATTERY EMPTY - EMERGENCY LANDING")
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * 0.4
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 160.0, 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	agl = from.y - 0.4 - hit.position.y if not hit.is_empty() else global_position.y
	# A/D strafes and gently turns the nose, so flying feels like driving in the air
	_yaw += (turn * 1.5 - side * 0.75 * clampf(absf(speed) / 10.0, 0.25, 1.0)) * dt
	var top := 46.0 if boosting else 25.0
	var b := Basis(Vector3.UP, _yaw)
	var tv := -b.z * fwd * (top if fwd > 0 else 11.0) + b.x * side * 11.0
	var vy := lift * 10.0
	if absf(lift) > 0.05:
		_hold_y = global_position.y + vy * 0.25
	elif not landing:
		vy = clampf((_hold_y + sin(_t * 1.7) * 0.12 - global_position.y) * 2.2, -6.0, 6.0)
	if landing:
		tv *= 0.15 if battery > 0.0 else 0.4
		vy = -clampf(agl * 0.9, 0.9, 9.0)
	elif agl < 1.3 and lift > -0.1 and vy < 1.5:
		vy = 1.8
		_hold_y = maxf(_hold_y, global_position.y + 1.2)
	if global_position.y > CEILING:
		vy = minf(vy, -2.0)
		_hold_y = CEILING - 3.0
	tv.y = vy
	var rate := 1.0 - exp(-dt * (2.0 if boosting else 2.6))
	linear_velocity = linear_velocity.lerp(tv, rate)
	speed = linear_velocity.dot(-b.z)
	var lv := b.inverse() * linear_velocity
	var want := b * Basis.from_euler(Vector3(clampf(lv.z * 0.0075 + (fwd * -0.05), -0.3, 0.24), 0, clampf(-lv.x * 0.022 + turn * absf(speed) * 0.011, -0.45, 0.45)))
	var dq := (want * global_basis.inverse()).get_rotation_quaternion()
	if dq.w < 0.0:
		dq = -dq
	angular_velocity = Vector3(dq.x, dq.y, dq.z) * 2.0 * 7.0
	if (landing or lift < -0.1) and agl < 0.35 and linear_velocity.length() < 16.0:
		_land()


func _process(dt: float) -> void:
	super(dt)
	fold = move_toward(fold, 1.0 if flying else 0.0, dt * 1.8)
	var e := smoothstep(0.0, 1.0, fold)
	if e > 0.0:
		for w in wheels:
			var pv: Node3D = w.pivot
			var s := signf(w.pos.x)
			pv.rotation = Vector3(0, pv.rotation.y * (1.0 - e), s * e * PI * 0.5)
			pv.position = (w.pos as Vector3).lerp(w.pos + Vector3(s * 0.12, -0.14, 0), e)
			(w.spin as Node3D).rotate_x(dt * 24.0 * e)
	for g in _thrust:
		g.emitting = flying
	_belly.light_energy = e * 2.4


func _audio(dt: float) -> void:
	if flying:
		_engine.volume_db = -80.0
		_skid.volume_db = -80.0
		_hover.pitch_scale = lerpf(_hover.pitch_scale, 0.85 + absf(speed) * 0.012 + (0.25 if boosting else 0.0), minf(1.0, dt * 4.0))
		_hover.volume_db = linear_to_db(0.30)
	else:
		_engine.pitch_scale = clampf(0.4 + absf(speed) * 0.055, 0.4, 2.4)
		_engine.volume_db = linear_to_db(0.02 + clampf(absf(speed) * 0.012, 0.0, 0.16) + absf(throttle) * 0.05)
		_skid_amt = lerpf(_skid_amt, _slide if grounded > 0 else 0.0, minf(1.0, dt * 9.0))
		_skid.volume_db = linear_to_db(maxf(_skid_amt * 0.22, 0.0001))
		_hover.volume_db = linear_to_db(maxf(fold * 0.2, 0.0001))
	_wind.volume_db = linear_to_db(clampf((linear_velocity.length() - 12.0) * 0.012, 0.0001, 0.45))


func gear() -> int:
	return -1 if speed < -0.5 else (0 if absf(speed) < 0.4 and absf(throttle) < 0.05 else 1)


func gear_text() -> String:
	if flying:
		return "BOOST" if boosting else ("LAND" if landing else "HOVER" if absf(speed) < 2.0 else "FLY")
	var g := gear()
	return "R" if g < 0 else ("P" if g == 0 else "D")


func mode_text() -> String:
	return "FLIGHT" if flying else "ROAD"


func battery_level() -> float:
	return battery
