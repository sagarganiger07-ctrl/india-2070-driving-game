class_name RoadNet
extends RefCounted
## The connected city road graph. Coordinates are Vector2(x, z) in metres; north is -z.
## Traffic drives on the LEFT. Every node has at least two ways out, so there are no dead ends.

class Edge:
	var id := 0
	var a := ""
	var b := ""
	var pts := PackedVector2Array()   ## centre line, about 4 m spacing
	var cum := PackedFloat32Array()   ## distance along at each point
	var length := 0.0
	var hw := 4.0                     ## half width
	var kind := "asphalt"             ## asphalt | dirt
	var zone := "res"                 ## main | res | market | village | outer | station | site | ring
	var oneway := false
	var damage := 0.3
	var dust := 0.1
	var name := ""
	var trim_a := 0.0
	var trim_b := 0.0

const LAKE := Vector2(-325, -125)
const LAKE_R := 58.0
const RING := Vector2(270, 0)
const RING_R := 16.0
const SIGNALS := ["J1", "J2", "J3"]

var nodes := {}
var edges: Array[Edge] = []
var out := {}      ## node -> Array of [edge, dir]
var astar := AStar2D.new()
var _ids := {}
var _bucket := {}  ## Vector2i(16 m cell) -> Array of [edge, point index]


func _init() -> void:
	nodes = {
		"W": Vector2(-260, 0), "J1": Vector2(-150, 0), "T": Vector2(-90, 0), "J2": Vector2(-30, 0),
		"J3": Vector2(60, 0), "EB": Vector2(152, -14), "WB": Vector2(152, 14),
		"RA": RING + Vector2.from_angle(PI * 1.22) * RING_R, "RB": RING + Vector2.from_angle(PI * 0.78) * RING_R, "RN": RING + Vector2(0, -RING_R),
		"RE": RING + Vector2(RING_R, 0), "RS": RING + Vector2(0, RING_R),
		"R1": Vector2(-150, -110), "R12": Vector2(-90, -110), "R2": Vector2(-30, -110), "R3": Vector2(60, -110),
		"R4": Vector2(-150, -190), "R45": Vector2(-90, -190), "R5": Vector2(-30, -190),
		"M1": Vector2(-150, 100), "MT": Vector2(-90, 100), "M2": Vector2(-30, 100), "M3": Vector2(60, 100),
		"S1": Vector2(-150, 190), "S2": Vector2(-30, 190),
		"V2": Vector2(-350, 180), "V3": Vector2(-240, 110), "V4": Vector2(-245, 215),
	}
	# name, a, b, via points, half width, zone, damage, dust
	_road("Lamington Road", "W", "J1", [], 8.0, "main", 0.30, 0.15)
	_road("Lamington Road", "J1", "T", [], 8.0, "main", 0.22, 0.10)
	_road("Lamington Road", "T", "J2", [], 8.0, "main", 0.25, 0.10)
	_road("Lamington Road", "J2", "J3", [], 8.0, "main", 0.45, 0.25)
	_road("Flyover Diversion", "J3", "EB", [Vector2(88, -13), Vector2(110, -14)], 4.4, "site", 0.95, 0.5, true)
	_road("Flyover Diversion", "EB", "RA", [Vector2(205, -14), Vector2(238, -14)], 4.4, "site", 1.0, 0.6, true)
	_road("Flyover Diversion", "RB", "WB", [Vector2(238, 14), Vector2(205, 14)], 4.4, "site", 0.9, 0.55, true)
	_road("Flyover Diversion", "WB", "J3", [Vector2(110, 14), Vector2(88, 13)], 4.4, "site", 0.95, 0.5, true)
	_road("Site Crossover", "EB", "WB", [], 3.6, "site", 1.0, 1.0, false, "dirt")
	for q: Array in [["RB", "RA", PI * 0.78, PI * 1.22], ["RA", "RN", PI * 1.22, PI * 1.5], ["RN", "RE", PI * 1.5, TAU], ["RE", "RS", 0.0, PI * 0.5], ["RS", "RB", PI * 0.5, PI * 0.78]]:
		var via := []
		for k in range(1, 4):
			via.append(RING + Vector2.from_angle(lerpf(q[2], q[3], k / 4.0)) * RING_R)
		_road("Channamma Circle", q[0], q[1], via, 5.0, "ring", 0.3, 0.3, true)
	_road("North Ring Road", "RN", "R3", [Vector2(270, -65), Vector2(232, -125), Vector2(150, -150), Vector2(95, -132)], 5.0, "outer", 0.45, 0.3)
	_road("South Ring Road", "RS", "M3", [Vector2(270, 60), Vector2(232, 108), Vector2(150, 122), Vector2(100, 108)], 5.0, "outer", 0.4, 0.3)
	_road("Vidyanagar 1st Main", "R1", "R12", [], 3.6, "res", 0.6, 0.3)
	_road("Vidyanagar 1st Main", "R12", "R2", [], 3.6, "res", 0.6, 0.3)
	_road("Vidyanagar 1st Main", "R2", "R3", [Vector2(15, -114)], 3.6, "res", 0.7, 0.35)
	_road("Vidyanagar 2nd Main", "R4", "R45", [], 3.3, "res", 0.75, 0.4)
	_road("Vidyanagar 2nd Main", "R45", "R5", [], 3.3, "res", 0.75, 0.4)
	_road("Lake View Road", "R5", "R3", [Vector2(15, -188), Vector2(50, -165)], 3.3, "res", 0.8, 0.45)
	_road("3rd Cross", "J1", "R1", [], 4.0, "res", 0.5, 0.25)
	_road("5th Cross", "J2", "R2", [], 4.0, "res", 0.55, 0.25)
	_road("7th Cross", "J3", "R3", [], 4.0, "res", 0.6, 0.35)
	_road("Temple Street", "R1", "R4", [], 3.3, "res", 0.7, 0.4)
	_road("Gokul Lane", "R12", "R45", [Vector2(-86, -150)], 2.9, "res", 0.85, 0.5)
	_road("8th Cross", "R2", "R5", [], 3.3, "res", 0.7, 0.4)
	_road("Durgadbail Market Road", "M1", "MT", [], 4.6, "market", 0.55, 0.3)
	_road("Durgadbail Market Road", "MT", "M2", [], 4.6, "market", 0.6, 0.35)
	_road("Durgadbail Market Road", "M2", "M3", [], 4.6, "market", 0.55, 0.35)
	_road("Broadway Lane", "T", "MT", [Vector2(-88, 50)], 3.4, "market", 0.6, 0.35)
	_road("Old Market Road", "J1", "M1", [], 4.2, "market", 0.5, 0.3)
	_road("Koppikar Road", "J2", "M2", [], 4.6, "market", 0.4, 0.25)
	_road("Mill Road", "J3", "M3", [], 4.2, "market", 0.5, 0.35)
	_road("Station Road", "S1", "S2", [], 5.0, "station", 0.4, 0.25)
	_road("Station Road", "S2", "M3", [Vector2(20, 185), Vector2(56, 150)], 4.4, "station", 0.5, 0.3)
	_road("Godown Road", "M1", "S1", [], 3.8, "market", 0.65, 0.4)
	_road("Clock Lane", "M2", "S2", [], 3.8, "market", 0.55, 0.35)
	_road("Unkal Lake Road", "W", "R1", [Vector2(-243, -45), Vector2(-212, -88)], 4.0, "outer", 0.5, 0.35)
	_road("Village Road", "W", "V2", [Vector2(-310, 22), Vector2(-352, 80), Vector2(-360, 135)], 3.2, "village", 1.0, 1.0, false, "dirt")
	_road("Village Road", "V2", "V4", [Vector2(-325, 212), Vector2(-285, 222)], 3.2, "village", 1.0, 1.0, false, "dirt")
	_road("Village Road", "V4", "S1", [Vector2(-200, 200)], 3.4, "village", 1.0, 0.9)
	_road("Farm Track", "W", "V3", [Vector2(-252, 45), Vector2(-232, 75)], 3.0, "village", 1.0, 1.0, false, "dirt")
	_road("Farm Track", "V3", "M1", [Vector2(-195, 108)], 3.2, "village", 1.0, 0.9)
	_road("Farm Track", "V3", "V4", [Vector2(-256, 160)], 3.0, "village", 1.0, 1.0, false, "dirt")
	_finish()


func _road(nm: String, a: String, b: String, via: Array, hw: float, zone: String, damage: float,
		dust: float, oneway := false, kind := "asphalt") -> void:
	var e := Edge.new()
	e.id = edges.size()
	e.name = nm; e.a = a; e.b = b; e.hw = hw; e.zone = zone
	e.damage = damage; e.dust = dust; e.oneway = oneway; e.kind = kind
	var ctl: Array[Vector2] = [nodes[a]]
	for v: Vector2 in via:
		ctl.append(v)
	ctl.append(nodes[b])
	var fine := PackedVector2Array()
	for i in ctl.size() - 1:
		var p0 := ctl[i - 1] if i > 0 else ctl[0] * 2.0 - ctl[1]
		var p3 := ctl[i + 2] if i + 2 < ctl.size() else ctl[i + 1] * 2.0 - ctl[i]
		for k in 24:
			fine.append(ctl[i].cubic_interpolate(ctl[i + 1], p0, p3, k / 24.0))
	fine.append(ctl[-1])
	e.pts = resample(fine, 4.0)
	e.cum = cumulative(e.pts)
	e.length = e.cum[-1]
	edges.append(e)


static func cumulative(p: PackedVector2Array) -> PackedFloat32Array:
	var c := PackedFloat32Array([0.0])
	for i in range(1, p.size()):
		c.append(c[i - 1] + p[i].distance_to(p[i - 1]))
	return c


static func resample(p: PackedVector2Array, step: float) -> PackedVector2Array:
	var c := cumulative(p)
	var total := c[-1]
	var n := maxi(1, roundi(total / step))
	var r := PackedVector2Array()
	for i in n + 1:
		r.append(sample(p, c, total * i / n))
	return r


static func sample(p: PackedVector2Array, c: PackedFloat32Array, s: float) -> Vector2:
	if s <= 0.0:
		return p[0]
	if s >= c[-1]:
		return p[-1]
	var i := maxi(1, c.bsearch(s))
	var span := c[i] - c[i - 1]
	return p[i - 1].lerp(p[i], (s - c[i - 1]) / span if span > 0.0 else 0.0)


static func dir_at(p: PackedVector2Array, c: PackedFloat32Array, s: float) -> Vector2:
	return (sample(p, c, s + 1.0) - sample(p, c, s - 1.0)).normalized()


static func left(d: Vector2) -> Vector2:
	return Vector2(d.y, -d.x)


func at(e: Edge, s: float) -> Vector2:
	return sample(e.pts, e.cum, s)


func dir(e: Edge, s: float) -> Vector2:
	return dir_at(e.pts, e.cum, s)


func _finish() -> void:
	for n: String in nodes:
		out[n] = []
		_ids[n] = _ids.size()
		astar.add_point(_ids[n], nodes[n])
	var widest := {}
	var degree := {}
	for e in edges:
		for n: String in [e.a, e.b]:
			widest[n] = maxf(widest.get(n, 0.0), e.hw)
			degree[n] = int(degree.get(n, 0)) + 1
	for e in edges:
		out[e.a].append([e, 1])
		astar.connect_points(_ids[e.a], _ids[e.b], not e.oneway)
		if not e.oneway:
			out[e.b].append([e, -1])
		e.trim_a = _trim(e, e.a, widest)
		e.trim_b = _trim(e, e.b, widest)
		for i in e.pts.size():
			var c := Vector2i((e.pts[i] / 16.0).floor())
			if not _bucket.has(c):
				_bucket[c] = []
			_bucket[c].append([e, i])


func _trim(e: Edge, n: String, widest: Dictionary) -> float:
	if e.zone == "ring":
		return 0.0
	if n in ["RA", "RB", "RN", "RE", "RS"]:
		return 5.0
	if n == "J3" and e.zone == "site":
		return 14.0
	return float(widest[n]) + 2.5


## Closest road to p: {edge, s, dist, pos, dir}; empty when none is within about 32 m.
func nearest(p: Vector2, reach := 2) -> Dictionary:
	var best := {}
	var bd := INF
	var c := Vector2i((p / 16.0).floor())
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			for it: Array in _bucket.get(c + Vector2i(x, y), []):
				var e: Edge = it[0]
				var i: int = it[1]
				if i + 1 >= e.pts.size():
					continue
				var q := Geometry2D.get_closest_point_to_segment(p, e.pts[i], e.pts[i + 1])
				var d := p.distance_to(q)
				if d < bd:
					bd = d
					best = {"edge": e, "s": e.cum[i] + q.distance_to(e.pts[i]), "dist": d, "pos": q}
	if not best.is_empty():
		best.dir = dir(best.edge, best.s)
	return best


## Road-following route between two world points, honouring one-way streets.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var r := PackedVector2Array()
	var f := nearest(from, 4)
	var g := nearest(to, 4)
	if f.is_empty() or g.is_empty():
		return PackedVector2Array([from, to])
	var fe: Edge = f.edge
	var ge: Edge = g.edge
	if fe == ge and (not fe.oneway or g.s >= f.s):
		return _slice(fe, f.s, g.s)
	var best := INF
	var bp := PackedInt64Array()
	var starts := [[fe.b, fe.length - f.s, fe.length]]
	if not fe.oneway:
		starts.append([fe.a, f.s, 0.0])
	var ends := [[ge.a, g.s, 0.0]]
	if not ge.oneway:
		ends.append([ge.b, ge.length - g.s, ge.length])
	var bs := []
	var be := []
	for s: Array in starts:
		for t: Array in ends:
			var ids := astar.get_id_path(_ids[s[0]], _ids[t[0]])
			if ids.is_empty():
				continue
			var cost: float = s[1] + t[1]
			for i in ids.size() - 1:
				cost += edge_between(ids[i], ids[i + 1]).length
			if cost < best:
				best = cost; bp = ids; bs = s; be = t
	if bs.is_empty():
		return PackedVector2Array([from, to])
	r = _slice(fe, f.s, bs[2])
	for i in bp.size() - 1:
		var e := edge_between(bp[i], bp[i + 1])
		var fwd: bool = _ids[e.a] == bp[i]
		r.append_array(_slice(e, 0.0 if fwd else e.length, e.length if fwd else 0.0))
	r.append_array(_slice(ge, be[2], g.s))
	return r


func edge_between(i: int, j: int) -> Edge:
	var best: Edge = null
	for e in edges:
		if (_ids[e.a] == i and _ids[e.b] == j) or (not e.oneway and _ids[e.b] == i and _ids[e.a] == j):
			if best == null or e.length < best.length:
				best = e
	return best


func _slice(e: Edge, s0: float, s1: float) -> PackedVector2Array:
	var r := PackedVector2Array([at(e, s0)])
	var n := maxi(1, int(absf(s1 - s0) / 4.0))
	for i in range(1, n + 1):
		r.append(at(e, lerpf(s0, s1, float(i) / n)))
	return r


func lane_offsets(e: Edge) -> Array:
	if e.zone == "ring":
		return [0.0]
	if e.oneway:
		return [e.hw * 0.42, -e.hw * 0.42]
	if e.hw >= 7.0:
		return [2.6, 5.7]
	return [e.hw * 0.48]


## Drivable lane line for traffic (already trimmed back from the junctions).
func lane(e: Edge, d: int, idx: int) -> PackedVector2Array:
	var off: float = lane_offsets(e)[idx]
	var r := PackedVector2Array()
	var s0 := e.trim_a
	var s1 := e.length - e.trim_b
	var n := maxi(1, int((s1 - s0) / 4.0))
	for i in n + 1:
		var s := lerpf(s0, s1, float(i) / n)
		if d < 0:
			s = s0 + s1 - s
		var t := dir(e, s) * d
		r.append(at(e, s) + left(t) * off)
	return r
