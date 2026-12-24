class_name CameraController
extends Camera3D
## Chase camera with three views, mouse orbit, wall avoidance and shake.

const VIEWS := ["CHASE", "FAR", "BONNET"]

var target: VehicleBase
var view := 0
var _yaw := 0.0
var _pos := Vector3.ZERO
var _look := Vector3.ZERO
var _orbit := Vector2.ZERO
var _orbit_t := 0.0
var _noise := FastNoiseLite.new()
var _t := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	near = 0.08
	far = 1400.0
	fov = 68.0
	_noise.frequency = 1.0
	current = true


func follow(v: VehicleBase) -> void:
	target = v
	v.was_reset.connect(snap)
	snap()


func snap() -> void:
	if target == null:
		return
	_yaw = target.global_rotation.y
	_orbit = Vector2.ZERO
	_pos = target.global_position + Basis(Vector3.UP, _yaw) * Vector3(0, 2.4, 6.2)
	_look = target.global_position + Vector3.UP


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("camera"):
		view = (view + 1) % VIEWS.size()
		Sfx.play("click", -8.0)
	elif ev is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			or (Game.web and (ev as InputEventMouseMotion).button_mask != 0)):
		_orbit += (ev as InputEventMouseMotion).relative * 0.0032
		_orbit.y = clampf(_orbit.y, -0.5, 0.9)
		_orbit_t = 1.4


func _process(dt: float) -> void:
	if target == null:
		return
	_t += dt
	var xf := target.get_global_transform_interpolated()
	var sp := target.linear_velocity.length()
	_orbit_t -= dt
	if _orbit_t <= 0.0:
		_orbit = _orbit.lerp(Vector2.ZERO, minf(1.0, dt * 2.5))
	var fly := target is FlyingCar and (target as FlyingCar).flying
	var boost := target is FlyingCar and (target as FlyingCar).boosting
	fov = lerpf(fov, 66.0 + clampf(sp * 0.42, 0.0, 15.0) + (7.0 if boost else 0.0), minf(1.0, dt * 3.0))
	var jitter := Vector3(_noise.get_noise_1d(_t * 26.0), _noise.get_noise_1d(_t * 26.0 + 500.0), 0.0) * target.shake
	if view == 2:
		var eye := Vector3(0, 1.36, -0.62) if not target is FlyingCar else Vector3(0, 1.12, -0.95)
		global_transform = Transform3D(xf.basis.orthonormalized() * Basis(Vector3.UP, -_orbit.x) * Basis(Vector3.RIGHT, -_orbit.y * 0.6), xf * eye + jitter * 0.10)
		return
	var dist := 5.4 if view == 0 else 9.5
	var high := 1.75 if view == 0 else 3.6
	if fly:
		dist += 1.6
		high += 0.5
	var fw := -xf.basis.z
	var heading := atan2(-fw.x, -fw.z)
	if not fly and target.speed > 4.0:   # look slightly into the slide
		var v := target.linear_velocity
		heading = lerp_angle(heading, atan2(-v.x, -v.z), 0.35)
	_yaw = lerp_angle(_yaw, heading, 1.0 - exp(-dt * (3.4 if fly else 5.2)))
	var b := Basis(Vector3.UP, _yaw - _orbit.x) * Basis(Vector3.RIGHT, -_orbit.y)
	var focus := xf.origin + Vector3.UP * 1.05
	var want := focus + b * Vector3(0, high - 0.75, dist + clampf(sp * 0.035, 0.0, 1.4))
	# keep the lens out of walls
	var q := PhysicsRayQueryParameters3D.create(focus, want, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = focus + (hit.position - focus) * 0.88
	want.y = maxf(want.y, 0.35)
	_pos = want
	_look = _look.lerp(focus - Basis(Vector3.UP, _yaw).z * 1.8, 1.0) + jitter * 0.12
	global_position = _pos + jitter * 0.22
	look_at(_look, Vector3.UP)
