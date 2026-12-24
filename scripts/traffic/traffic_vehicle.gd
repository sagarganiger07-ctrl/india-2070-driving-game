class_name TrafficVehicle
extends AnimatableBody3D
## One lane-following traffic vehicle. Decisions are made by TrafficManager.

var kind := "car"
var half := 2.0            ## half length
var width := 1.7
var vmax := 10.0
var path := PackedVector2Array()
var cum := PackedFloat32Array()
var s := 0.0
var v := 0.0
var want := 0.0            ## speed chosen by the last decision
var edge: RoadNet.Edge
var dir := 1
var halt := 0.0            ## seconds left standing still after a knock
var stuck := 0.0
var ghost := 0.0           ## seconds left ignoring other traffic, breaks deadlocks
var honk_cd := 0.0
var by_player := false
var by_cow := -1
var queued := false        ## the blocker is heading the same way
var pos2 := Vector2.ZERO
var fwd2 := Vector2.RIGHT


func set_path(p: PackedVector2Array) -> void:
	path = p
	cum = RoadNet.cumulative(p)
	s = 0.0


func remaining() -> float:
	return cum[-1] - s


func advance(dt: float) -> void:
	v = move_toward(v, 0.0 if halt > 0.0 else want, dt * (2.8 if want > v else 7.5))
	s += v * dt
	halt -= dt
	ghost -= dt
	honk_cd -= dt
	pos2 = RoadNet.sample(path, cum, s)
	var a := RoadNet.sample(path, cum, s - half * 0.55)
	var b := RoadNet.sample(path, cum, s + half * 0.55)
	if a.distance_squared_to(b) > 0.01:
		fwd2 = (b - a).normalized()
	global_transform = Transform3D(Basis(Vector3.UP, atan2(-fwd2.x, -fwd2.y)), Vector3(pos2.x, 0.0, pos2.y))
