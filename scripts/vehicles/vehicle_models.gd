class_name VehicleModels
extends RefCounted
## Procedural vehicles, animals and people. Forward is -Z, origin is at ground level.

const BLACK := Color(0.035, 0.035, 0.04)
const DARK := Color(0.10, 0.10, 0.11)
const RUBBER := Color(0.06, 0.06, 0.065)
const STEEL := Color(0.62, 0.64, 0.66)
const HEAD := Color(1.0, 0.97, 0.86)
const TAIL := Color(0.62, 0.03, 0.03)
const AMBER := Color(0.95, 0.45, 0.05)
const SKIN := Color(0.50, 0.32, 0.21)


static func _ring(z: float, w: float, yb: float, yt: float, crown := 0.03, tuck := 0.90) -> PackedVector3Array:
	var h := yt - yb
	var side := [[tuck, 0.0], [0.965, 0.10], [1.0, 0.38], [0.992, 0.62], [0.965, 0.82], [0.90, 0.94], [0.76, 1.0]]
	var r := PackedVector3Array()
	for p: Array in side:
		r.append(Vector3(-w * p[0], yb + h * p[1], z))
	r.append(Vector3(0, yt + crown, z))
	for i in range(side.size() - 1, -1, -1):
		r.append(Vector3(w * side[i][0], yb + h * side[i][1], z))
	return r


static func wheel(mb: MeshBuilder, c: Vector3, r: float, w: float, alloy := true, fancy := false) -> void:
	var x := Vector3(w * 0.5, 0, 0)
	mb.cyl("rubber", c - x, c + x, r, r, 20, RUBBER)
	for s: float in [-1.0, 1.0]:
		var f := c + x * s * 1.01
		mb.cyl("metal", c, f + Vector3(s * 0.004, 0, 0), r * 0.68, r * 0.68, 18, Color(0.07, 0.07, 0.08))
		mb.cyl("chrome", c, f + Vector3(s * 0.02, 0, 0), r * 0.16, r * 0.13, 10, STEEL)
		var n := 10 if fancy else 5
		for k in n:
			var a := TAU * k / n
			var d := Vector3(0, cos(a), sin(a))
			if alloy:
				mb.box("chrome", f + d * r * 0.38 + Vector3(s * 0.008, 0, 0),
						Vector3(0.018, r * 0.56, r * (0.07 if fancy else 0.17)), STEEL, Basis(Vector3.RIGHT, a))
		mb.cyl("chrome" if alloy else "metal", f, f + Vector3(s * 0.012, 0, 0), r * 0.70, r * 0.66, 18, STEEL if alloy else Color(0.4, 0.4, 0.42), false)
		if fancy:
			mb.cyl("neon", f, f + Vector3(s * 0.016, 0, 0), r * 0.74, r * 0.72, 24, Color(0.1, 0.85, 1.0), false)


static func arch(mb: MeshBuilder, x: float, y: float, z: float, r: float) -> void:
	var s := signf(x)
	mb.cyl("matte", Vector3(x - s * 0.25, y, z), Vector3(x + s * 0.004, y, z), r * 1.17, r * 1.17, 22, Color(0.02, 0.02, 0.02))


## body: "hatch", "sedan" or "suv". Returns wheel centres (FL, FR, RL, RR) and the radius.
static func car(mb: MeshBuilder, col: Color, body := "hatch", wheels := true, plate := SignAtlas.S.PLATE, lamps := true) -> Dictionary:
	var suv := body == "suv"
	var sedan := body == "sedan"
	var ln := 4.25 if suv else (4.35 if sedan else 3.75)
	var w := 0.90 if suv else 0.84
	var r := 0.345 if suv else 0.295
	var belt := 1.02 if suv else 0.90
	var top := 1.66 if suv else (1.47 if sedan else 1.52)
	var yb := 0.27 if suv else 0.21
	var f := -ln * 0.5
	var hood := belt - (0.05 if suv else 0.09)
	var rear := belt + (0.0 if sedan else 0.02)
	var st := [[0.0, 0.80, yb + 0.12, hood - 0.26], [0.02, 0.90, yb + 0.04, hood - 0.14], [0.07, 0.965, yb, hood - 0.06],
		[0.16, 0.99, yb, hood], [0.27, 1.0, yb, belt - 0.015], [0.45, 1.0, yb, belt], [0.70, 1.0, yb, belt + 0.01],
		[0.86, 0.99, yb, rear], [0.95, 0.97, yb + 0.02, rear - 0.02], [0.985, 0.92, yb + 0.06, rear - 0.08], [1.0, 0.84, yb + 0.14, rear - 0.2]]
	var rings := []
	for q: Array in st:
		rings.append(_ring(f + ln * q[0], w * q[1], q[2], q[3]))
	mb.loft("paint", rings, col)
	# greenhouse
	var ws := f + ln * (0.27 if suv else 0.25)
	var rf := f + ln * (0.41 if suv else 0.42)
	var rr := f + ln * (0.93 if suv else (0.70 if sedan else 0.88))
	var re := f + ln * (0.975 if suv else (0.86 if sedan else 0.97))
	var wb := w * 0.93
	var wt := w * 0.74
	var gl := func(z: float, y: float, a: float, b: float) -> PackedVector3Array:
		return PackedVector3Array([Vector3(-a, belt - 0.03, z), Vector3(-lerpf(a, b, 0.55), lerpf(belt, y, 0.55), z), Vector3(-b, y, z),
			Vector3(b, y, z), Vector3(lerpf(a, b, 0.55), lerpf(belt, y, 0.55), z), Vector3(a, belt - 0.03, z)])
	mb.loft("glass", [gl.call(ws, belt, wb, wb * 0.98), gl.call(rf, top - 0.03, wb, wt), gl.call((rf + rr) * 0.5, top, wb, wt), gl.call(rr, top - 0.04, wb, wt), gl.call(re, belt, wb * 0.97, wb * 0.95)], Color.WHITE)
	# roof skin
	var roof := []
	for q: Array in [[rf - 0.05, 0.93, -0.035], [rf + 0.12, 1.0, 0.0], [(rf + rr) * 0.5, 1.02, 0.02], [rr - 0.1, 1.0, 0.0], [rr + 0.05, 0.94, -0.035]]:
		var hw: float = wt * q[1] + 0.02
		var y: float = top + q[2]
		roof.append(PackedVector3Array([Vector3(-hw, y - 0.045, q[0]), Vector3(-hw * 0.93, y + 0.012, q[0]), Vector3(0, y + 0.04, q[0]), Vector3(hw * 0.93, y + 0.012, q[0]), Vector3(hw, y - 0.045, q[0]), Vector3(0, y - 0.05, q[0])]))
	mb.loft("paint", roof, col)
	for s: float in [-1.0, 1.0]:
		var bt := Vector3(s * wb, belt - 0.03, 0)
		var tp := Vector3(s * (wt + 0.005), top - 0.03, 0)
		mb.cyl("paint", bt + Vector3(0, 0, ws), tp + Vector3(0, 0, rf), 0.035, 0.032, 6, col, false)
		var mid := lerpf(rf, rr, 0.44)
		mb.cyl("matte", bt + Vector3(0, 0, mid + 0.02), tp + Vector3(0, 0.01, mid), 0.04, 0.032, 6, BLACK, false)
		if not sedan:
			mb.cyl("paint", bt + Vector3(0, 0, lerpf(rf, rr, 0.86)), tp + Vector3(0, 0, rr - 0.12), 0.05, 0.04, 6, col, false)
		mb.cyl("paint", bt + Vector3(0, 0, re - 0.03), tp + Vector3(0, 0, rr), 0.06, 0.045, 6, col, false)
		# door shuts, handles, mirrors, sills
		for dz: float in [lerpf(ws, rf, 0.55), mid + 0.02, lerpf(rf, rr, 0.93)]:
			mb.box("matte", Vector3(s * (w * 0.996), belt * 0.68, dz), Vector3(0.012, belt * 0.50, 0.012), BLACK)
		for dz: float in [mid - 0.16, lerpf(rf, rr, 0.93) - 0.16]:
			mb.box("chrome", Vector3(s * (w * 0.985), belt - 0.13, dz), Vector3(0.03, 0.022, 0.15), STEEL)
		mb.box("paint", Vector3(s * (w + 0.10), belt + 0.07, lerpf(ws, rf, 0.55)), Vector3(0.18, 0.12, 0.09), col)
		mb.box("chrome", Vector3(s * (w + 0.10), belt + 0.07, lerpf(ws, rf, 0.55) + 0.047), Vector3(0.15, 0.09, 0.004), STEEL)
		mb.box("matte", Vector3(s * w * 0.955, yb + 0.06, 0.0), Vector3(0.1, 0.13 if suv else 0.08, ln * 0.44), DARK)
	if suv:
		for s: float in [-1.0, 1.0]:
			mb.cyl("chrome", Vector3(s * wt * 0.86, top + 0.075, rf + 0.2), Vector3(s * wt * 0.86, top + 0.075, rr - 0.1), 0.018, 0.018, 6, STEEL)
			mb.box("matte", Vector3(s * wt * 0.86, top + 0.045, rf + 0.25), Vector3(0.04, 0.05, 0.06), BLACK)
			mb.box("matte", Vector3(s * wt * 0.86, top + 0.045, rr - 0.15), Vector3(0.04, 0.05, 0.06), BLACK)
	# face
	var fz := f + 0.02
	mb.box("matte", Vector3(0, hood - 0.27, fz + 0.03), Vector3(w * 1.02, 0.17, 0.10), BLACK)
	for k in 3:
		mb.box("chrome", Vector3(0, hood - 0.32 + k * 0.05, fz - 0.022), Vector3(w * 0.98, 0.014, 0.012), STEEL)
	mb.box("matte", Vector3(0, yb + 0.13, fz + 0.05), Vector3(w * 1.55, 0.17, 0.14), DARK)
	mb.box("metal", Vector3(0, yb + 0.07, fz), Vector3(w * 0.9, 0.05, 0.10), Color(0.5, 0.5, 0.52))
	SignAtlas.put(mb, plate, Vector3(0, yb + 0.17, fz - 0.026), 0.44, 0.11, "sign", Basis(Vector3.UP, PI))
	if lamps:
		for s: float in [-1.0, 1.0]:
			mb.box("matte", Vector3(s * w * 0.73, hood - 0.20, f + 0.10), Vector3(0.30, 0.13, 0.16), BLACK, Basis(Vector3.UP, s * -0.22))
			mb.box("glow", Vector3(s * w * 0.73, hood - 0.20, f + 0.055), Vector3(0.24, 0.075, 0.10), HEAD, Basis(Vector3.UP, s * -0.22))
			mb.box("glow", Vector3(s * w * 0.80, rear - 0.20, f + ln - 0.075), Vector3(0.20, 0.15 if sedan else 0.26, 0.12), TAIL, Basis(Vector3.UP, s * 0.2))
			mb.box("glow", Vector3(s * w * 0.74, yb + 0.20, fz - 0.015), Vector3(0.13, 0.05, 0.03), AMBER)
	mb.box("matte", Vector3(0, yb + 0.15, f + ln - 0.02), Vector3(w * 1.6, 0.18, 0.12), DARK)
	SignAtlas.put(mb, plate, Vector3(0, rear - 0.30, f + ln + 0.012), 0.44, 0.11)
	var wx := w - 0.10
	var zf := f + ln * 0.185
	var zr := f + ln * 0.81
	var pts: Array[Vector3] = [Vector3(-wx, r, zf), Vector3(wx, r, zf), Vector3(-wx, r, zr), Vector3(wx, r, zr)]
	for p in pts:
		arch(mb, signf(p.x) * w, r + 0.03, p.z, r)
		if wheels:
			wheel(mb, p, r, 0.20)
	return {"wheels": pts, "radius": r, "size": Vector3(w * 2, top, ln)}


## The 2070 flyer: a low glass-canopy wedge with lift rings where the wheels fold.
static func flyer(mb: MeshBuilder, col: Color) -> Dictionary:
	var ln := 4.6
	var f := -ln * 0.5
	var rings := []
	for q: Array in [[0.0, 0.62, 0.34, 0.46], [0.02, 0.80, 0.28, 0.54], [0.08, 0.94, 0.22, 0.64], [0.2, 1.0, 0.20, 0.76], [0.4, 0.97, 0.20, 0.86],
			[0.6, 0.97, 0.20, 0.90], [0.8, 1.0, 0.21, 0.90], [0.93, 0.96, 0.26, 0.88], [0.985, 0.88, 0.34, 0.84], [1.0, 0.78, 0.42, 0.78]]:
		rings.append(_ring(f + ln * q[0], 0.98 * q[1], q[2], q[3], 0.05))
	mb.loft("evpaint", rings, col)
	var can := []
	for q: Array in [[0.17, 0.70, 0.74], [0.27, 0.73, 1.02], [0.38, 0.72, 1.22], [0.50, 0.70, 1.31], [0.62, 0.67, 1.28], [0.76, 0.60, 1.13], [0.90, 0.50, 0.90]]:
		var w: float = q[1]
		var y: float = q[2]
		var z: float = f + ln * q[0]
		var rr := PackedVector3Array()
		for k in 11:
			var a := PI * k / 10.0
			rr.append(Vector3(-cos(a) * w, 0.70 + (y - 0.70) * pow(sin(a), 0.75), z))
		can.append(rr)
	mb.loft("glass", can, Color.WHITE)
	# canopy spine
	mb.box("evpaint", Vector3(0, 1.315, 0.02), Vector3(0.10, 0.02, 0.62), col)
	# full-width light blades
	mb.box("glow", Vector3(0, 0.525, f + 0.045), Vector3(1.36, 0.022, 0.06), Color(0.85, 0.97, 1.0))
	mb.box("glow", Vector3(0, 0.74, f + ln - 0.035), Vector3(1.44, 0.03, 0.06), Color(1.0, 0.05, 0.08))
	mb.box("matte", Vector3(0, 0.36, f + 0.09), Vector3(1.3, 0.07, 0.14), BLACK)
	mb.box("matte", Vector3(0, 0.40, f + ln - 0.08), Vector3(1.4, 0.16, 0.14), BLACK)
	for k in 5:
		mb.box("metal", Vector3(-0.5 + k * 0.25, 0.36, f + ln), Vector3(0.02, 0.18, 0.18), DARK)
	for s: float in [-1.0, 1.0]:
		mb.box("neon", Vector3(s * 0.955, 0.27, 0.05), Vector3(0.02, 0.02, 2.0), Color(0.1, 0.85, 1.0))
		mb.box("matte", Vector3(s * 0.93, 0.235, 0.05), Vector3(0.14, 0.05, 2.1), BLACK)
		mb.box("evpaint", Vector3(s * 0.80, 0.98, f + ln - 0.30), Vector3(0.04, 0.24, 0.42), col, Basis(Vector3.RIGHT, -0.3))
		mb.box("matte", Vector3(s * 0.96, 0.80, -0.55), Vector3(0.10, 0.03, 0.05), BLACK)
	mb.box("evpaint", Vector3(0, 1.08, f + ln - 0.26), Vector3(1.66, 0.03, 0.24), col, Basis(Vector3.RIGHT, 0.12))
	SignAtlas.put(mb, SignAtlas.S.PLATE2, Vector3(0, 0.58, f + ln + 0.004), 0.42, 0.10)
	var pts: Array[Vector3] = [Vector3(-0.86, 0.36, -1.42), Vector3(0.86, 0.36, -1.42), Vector3(-0.86, 0.36, 1.42), Vector3(0.86, 0.36, 1.42)]
	for p in pts:
		arch(mb, signf(p.x) * 0.975, 0.38, p.z, 0.36)
	return {"wheels": pts, "radius": 0.36, "size": Vector3(1.96, 1.33, ln)}


static func auto(mb: MeshBuilder, driver := true) -> void:
	var yel := Color(0.93, 0.68, 0.05)
	var grn := Color(0.05, 0.05, 0.055)
	# tub
	mb.loft("paint", [_ring(-1.28, 0.16, 0.42, 0.78, 0.02), _ring(-1.12, 0.34, 0.32, 0.98, 0.02), _ring(-0.85, 0.52, 0.28, 1.02, 0.02),
		_ring(-0.62, 0.60, 0.26, 0.50, 0.0), _ring(-0.1, 0.63, 0.26, 0.48, 0.0), _ring(0.25, 0.66, 0.28, 0.62, 0.0), _ring(0.5, 0.68, 0.30, 1.0, 0.0),
		_ring(1.12, 0.67, 0.34, 1.04, 0.0), _ring(1.30, 0.60, 0.44, 0.98, 0.0)], yel)
	# canopy
	var roof := []
	for q: Array in [[-0.80, 0.50, 1.62], [-0.55, 0.58, 1.72], [0.2, 0.66, 1.77], [1.0, 0.66, 1.73], [1.27, 0.60, 1.58]]:
		roof.append(PackedVector3Array([Vector3(-q[1], q[2] - 0.13, q[0]), Vector3(-q[1] * 0.92, q[2] - 0.02, q[0]), Vector3(0, q[2] + 0.03, q[0]), Vector3(q[1] * 0.92, q[2] - 0.02, q[0]), Vector3(q[1], q[2] - 0.13, q[0]), Vector3(0, q[2] - 0.12, q[0])]))
	mb.loft("matte", roof, grn)
	mb.box("matte", Vector3(0, 1.32, 1.24), Vector3(1.24, 0.62, 0.05), grn, Basis(Vector3.RIGHT, 0.06))
	mb.box("glass", Vector3(0, 1.34, 1.275), Vector3(0.6, 0.24, 0.01), Color.WHITE, Basis(Vector3.RIGHT, 0.06))
	mb.quad("glass", Vector3(0.48, 1.0, -0.93), Vector3(-0.48, 1.0, -0.93), Vector3(-0.47, 1.58, -0.77), Vector3(0.47, 1.58, -0.77), Color.WHITE)
	for s: float in [-1.0, 1.0]:
		mb.cyl("metal", Vector3(s * 0.51, 0.98, -0.92), Vector3(s * 0.52, 1.60, -0.74), 0.022, 0.022, 6, grn)
		mb.cyl("metal", Vector3(s * 0.63, 0.5, 0.22), Vector3(s * 0.62, 1.66, 0.25), 0.02, 0.02, 6, grn)
		mb.cyl("matte", Vector3(s * 0.56, 0.25, 0.86), Vector3(s * 0.68, 0.25, 0.86), 0.24, 0.24, 14, RUBBER)
		mb.cyl("metal", Vector3(s * 0.6, 0.25, 0.86), Vector3(s * 0.69, 0.25, 0.86), 0.12, 0.10, 10, Color(0.5, 0.5, 0.5))
		mb.box("glow", Vector3(s * 0.52, 0.72, 1.27), Vector3(0.12, 0.10, 0.05), TAIL)
		mb.cyl("metal", Vector3(s * 0.52, 1.12, -0.90), Vector3(s * 0.68, 1.16, -0.94), 0.01, 0.01, 4, grn)
		mb.box("matte", Vector3(s * 0.70, 1.18, -0.94), Vector3(0.10, 0.13, 0.02), grn)
		mb.box("matte", Vector3(s * 0.695, 0.72, 0.8), Vector3(0.012, 0.10, 0.85), Color(0.06, 0.32, 0.12))
	mb.cyl("matte", Vector3(-0.06, 0.24, -1.10), Vector3(0.06, 0.24, -1.10), 0.235, 0.235, 14, RUBBER)
	mb.box("paint", Vector3(0, 0.50, -1.12), Vector3(0.20, 0.06, 0.50), yel)
	mb.cyl("chrome", Vector3(0, 0.80, -1.20), Vector3(0, 0.80, -1.29), 0.10, 0.11, 12, STEEL)
	mb.cyl("glow", Vector3(0, 0.80, -1.28), Vector3(0, 0.80, -1.30), 0.09, 0.09, 12, HEAD)
	mb.box("matte", Vector3(0, 0.62, 0.78), Vector3(1.16, 0.18, 0.5), Color(0.35, 0.05, 0.06))
	mb.box("matte", Vector3(0, 0.70, -0.20), Vector3(0.44, 0.14, 0.38), Color(0.05, 0.05, 0.05))
	SignAtlas.put(mb, SignAtlas.S.PLATE, Vector3(0, 0.56, 1.315), 0.36, 0.09)
	if driver:
		seated(mb, Vector3(0, 0.76, -0.16), Color(0.58, 0.46, 0.30), Color(0.55, 0.43, 0.28))


static func seated(mb: MeshBuilder, p: Vector3, shirt: Color, pants: Color, helmet := false, reach := 0.42) -> void:
	mb.cyl("matte", p, p + Vector3(0, 0.50, -0.05), 0.15, 0.18, 8, shirt)
	mb.ball("matte", p + Vector3(0, 0.71, -0.08), Vector3(0.095, 0.12, 0.11), SKIN, 8, 6)
	if helmet:
		mb.ball("paint", p + Vector3(0, 0.735, -0.075), Vector3(0.135, 0.135, 0.15), Color(0.12, 0.12, 0.14), 10, 6)
		mb.box("glass", p + Vector3(0, 0.72, -0.205), Vector3(0.17, 0.07, 0.03), Color.WHITE)
	else:
		mb.ball("matte", p + Vector3(0, 0.76, -0.06), Vector3(0.105, 0.09, 0.115), Color(0.02, 0.015, 0.015), 8, 6)
	for s: float in [-1.0, 1.0]:
		mb.cyl("matte", p + Vector3(s * 0.18, 0.44, -0.04), p + Vector3(s * 0.24, 0.24, -0.22), 0.05, 0.045, 6, shirt)
		mb.cyl("matte", p + Vector3(s * 0.24, 0.24, -0.22), p + Vector3(s * 0.22, 0.26, -reach), 0.04, 0.035, 6, SKIN)
		mb.cyl("matte", p + Vector3(s * 0.09, 0.04, -0.02), p + Vector3(s * 0.15, 0.02, -0.40), 0.08, 0.065, 6, pants)
		mb.cyl("matte", p + Vector3(s * 0.15, 0.02, -0.40), p + Vector3(s * 0.15, -0.38, -0.30), 0.06, 0.045, 6, pants)


static func scooter(mb: MeshBuilder, col: Color, rider := true, shirt := Color(0.2, 0.35, 0.6)) -> void:
	for z: float in [-0.62, 0.56]:
		mb.cyl("rubber", Vector3(-0.05, 0.22, z), Vector3(0.05, 0.22, z), 0.22, 0.22, 14, RUBBER)
		mb.cyl("metal", Vector3(-0.055, 0.22, z), Vector3(0.055, 0.22, z), 0.12, 0.12, 10, Color(0.4, 0.4, 0.42))
	mb.box("paint", Vector3(0, 0.62, -0.44), Vector3(0.36, 0.62, 0.05), col, Basis(Vector3.RIGHT, 0.18))
	mb.box("paint", Vector3(0, 0.44, -0.62), Vector3(0.13, 0.09, 0.36), col)
	mb.box("matte", Vector3(0, 0.29, -0.16), Vector3(0.30, 0.05, 0.56), DARK)
	mb.loft("paint", [_ring(0.02, 0.12, 0.30, 0.66, 0.0), _ring(0.18, 0.18, 0.28, 0.74, 0.0), _ring(0.5, 0.19, 0.34, 0.78, 0.0), _ring(0.84, 0.10, 0.50, 0.76, 0.0)], col)
	mb.box("matte", Vector3(0, 0.80, 0.36), Vector3(0.26, 0.08, 0.72), BLACK)
	mb.cyl("chrome", Vector3(0, 0.4, -0.58), Vector3(0, 0.98, -0.42), 0.022, 0.022, 6, STEEL)
	mb.box("paint", Vector3(0, 0.98, -0.44), Vector3(0.24, 0.13, 0.14), col)
	mb.box("glow", Vector3(0, 0.98, -0.515), Vector3(0.13, 0.08, 0.02), HEAD)
	mb.cyl("matte", Vector3(-0.33, 1.02, -0.36), Vector3(0.33, 1.02, -0.36), 0.018, 0.018, 6, BLACK)
	mb.box("glow", Vector3(0, 0.66, 0.86), Vector3(0.14, 0.07, 0.03), TAIL)
	if rider:
		seated(mb, Vector3(0, 0.84, 0.22), shirt, Color(0.12, 0.13, 0.18), true, 0.52)


static func motorcycle(mb: MeshBuilder, col: Color, rider := true, shirt := Color(0.6, 0.2, 0.15)) -> void:
	for z: float in [-0.68, 0.64]:
		mb.cyl("rubber", Vector3(-0.05, 0.30, z), Vector3(0.05, 0.30, z), 0.30, 0.30, 16, RUBBER)
		mb.cyl("metal", Vector3(-0.055, 0.30, z), Vector3(0.055, 0.30, z), 0.23, 0.23, 14, Color(0.25, 0.25, 0.27))
	for s: float in [-1.0, 1.0]:
		mb.cyl("chrome", Vector3(s * 0.08, 0.30, -0.68), Vector3(s * 0.08, 0.92, -0.44), 0.022, 0.022, 6, STEEL)
		mb.cyl("metal", Vector3(s * 0.09, 0.32, 0.64), Vector3(s * 0.09, 0.42, 0.05), 0.025, 0.025, 6, DARK)
	mb.box("metal", Vector3(0, 0.42, -0.06), Vector3(0.24, 0.32, 0.36), Color(0.35, 0.35, 0.37))
	mb.loft("paint", [_ring(-0.42, 0.09, 0.70, 0.88, 0.01), _ring(-0.26, 0.15, 0.64, 0.98, 0.02), _ring(-0.02, 0.13, 0.66, 0.92, 0.0), _ring(0.1, 0.09, 0.70, 0.84, 0.0)], col)
	mb.box("matte", Vector3(0, 0.83, 0.38), Vector3(0.24, 0.09, 0.66), BLACK)
	mb.box("paint", Vector3(0, 0.70, 0.52), Vector3(0.20, 0.14, 0.42), col)
	mb.cyl("chrome", Vector3(0.15, 0.30, 0.0), Vector3(0.17, 0.36, 0.78), 0.035, 0.05, 8, STEEL)
	mb.cyl("chrome", Vector3(0, 0.90, -0.48), Vector3(0, 0.90, -0.60), 0.09, 0.10, 10, STEEL)
	mb.cyl("glow", Vector3(0, 0.90, -0.595), Vector3(0, 0.90, -0.61), 0.085, 0.085, 10, HEAD)
	mb.cyl("matte", Vector3(-0.34, 1.03, -0.36), Vector3(0.34, 1.03, -0.36), 0.018, 0.018, 6, BLACK)
	mb.box("glow", Vector3(0, 0.76, 0.76), Vector3(0.14, 0.07, 0.03), TAIL)
	if rider:
		seated(mb, Vector3(0, 0.87, 0.18), shirt, Color(0.10, 0.12, 0.2), true, 0.50)


static func bus(mb: MeshBuilder) -> void:
	var red := Color(0.68, 0.07, 0.06)
	var cream := Color(0.90, 0.86, 0.74)
	var L := 10.2
	mb.box("paint", Vector3(0, 0.95, 0), Vector3(2.44, 1.0, L), red, Basis.IDENTITY, true)
	mb.box("paint", Vector3(0, 1.52, 0), Vector3(2.45, 0.16, L + 0.01), cream)
	mb.box("glass", Vector3(0, 2.05, 0), Vector3(2.38, 0.92, L - 0.06), Color.WHITE)
	mb.box("paint", Vector3(0, 2.68, 0), Vector3(2.44, 0.36, L), cream)
	mb.box("paint", Vector3(0, 2.90, 0), Vector3(2.2, 0.10, L - 0.4), cream)
	for k in 9:
		var z := -L * 0.5 + 0.06 + k * (L - 0.12) / 8.0
		for s: float in [-1.0, 1.0]:
			mb.box("paint", Vector3(s * 1.2, 2.05, z), Vector3(0.05, 0.95, 0.11), red)
			if k < 8:
				mb.box("metal", Vector3(s * 1.205, 1.86, z + (L - 0.12) / 16.0), Vector3(0.02, 0.025, 1.2), STEEL)
	SignAtlas.put(mb, SignAtlas.S.BUS, Vector3(0, 2.68, -L * 0.5 - 0.012), 1.7, 0.34, "sign", Basis(Vector3.UP, PI))
	SignAtlas.put(mb, SignAtlas.S.BUS, Vector3(0, 2.68, L * 0.5 + 0.012), 1.7, 0.34)
	SignAtlas.put(mb, SignAtlas.S.PLATE, Vector3(0, 0.62, L * 0.5 + 0.012), 0.6, 0.15)
	mb.box("matte", Vector3(0, 0.56, -L * 0.5 - 0.02), Vector3(2.46, 0.26, 0.16), DARK)
	mb.box("matte", Vector3(-1.225, 1.5, -3.9), Vector3(0.02, 1.9, 0.95), Color(0.08, 0.08, 0.09))
	for s: float in [-1.0, 1.0]:
		mb.box("glow", Vector3(s * 0.92, 0.92, -L * 0.5 - 0.02), Vector3(0.32, 0.20, 0.05), HEAD)
		mb.box("glow", Vector3(s * 0.98, 1.05, L * 0.5 + 0.02), Vector3(0.22, 0.30, 0.04), TAIL)
		for z: float in [-3.1, 2.9]:
			arch(mb, s * 1.222, 0.50, z, 0.50)
			wheel(mb, Vector3(s * 1.08, 0.5, z), 0.5, 0.30, false)
		mb.box("matte", Vector3(s * 1.42, 2.2, -L * 0.5 - 0.1), Vector3(0.18, 0.38, 0.05), BLACK)


static func truck(mb: MeshBuilder, tipper := false, cab_col := Color(0.86, 0.42, 0.05)) -> void:
	var L := 7.2
	var f := -L * 0.5
	mb.box("metal", Vector3(0, 0.78, 0.2), Vector3(0.9, 0.22, L - 0.6), DARK, Basis.IDENTITY, true)
	mb.box("paint", Vector3(0, 1.28, f + 0.95), Vector3(2.3, 0.95, 1.8), cab_col, Basis.IDENTITY, true)
	mb.box("glass", Vector3(0, 2.05, f + 1.0), Vector3(2.16, 0.68, 1.6), Color.WHITE)
	mb.box("paint", Vector3(0, 2.50, f + 1.0), Vector3(2.3, 0.26, 1.85), cab_col)
	mb.box("paint", Vector3(0, 2.05, f + 1.80), Vector3(2.28, 0.8, 0.12), cab_col)
	mb.box("matte", Vector3(0, 1.22, f + 0.03), Vector3(1.5, 0.42, 0.06), BLACK)
	for k in 4:
		mb.box("chrome", Vector3(0, 1.08 + k * 0.095, f - 0.005), Vector3(1.45, 0.025, 0.02), STEEL)
	mb.box("paint", Vector3(0, 0.72, f - 0.05), Vector3(2.36, 0.26, 0.18), Color(0.92, 0.75, 0.08))
	SignAtlas.put(mb, SignAtlas.S.HUBBALLI, Vector3(0, 2.50, f + 0.06), 1.5, 0.22, "sign", Basis(Vector3.UP, PI))
	var bed := Color(0.88, 0.62, 0.08) if tipper else Color(0.55, 0.20, 0.10)
	var z0 := f + 2.05
	var bl := L - 2.1
	mb.box("paint", Vector3(0, 1.05, z0 + bl * 0.5), Vector3(2.4, 0.12, bl), bed, Basis.IDENTITY, true)
	for s: float in [-1.0, 1.0]:
		mb.box("paint", Vector3(s * 1.17, 1.70, z0 + bl * 0.5), Vector3(0.08, 1.2, bl), bed)
		for k in 6:
			mb.box("paint", Vector3(s * 1.22, 1.70, z0 + 0.1 + k * (bl - 0.2) / 5.0), Vector3(0.06, 1.2, 0.09), Color(0.05, 0.25, 0.5) if not tipper else bed * 0.8)
		if not tipper:
			for k in 10:   # painted lorry-art diamonds
				mb.box("paint", Vector3(s * 1.225, 1.70, z0 + 0.5 + k * (bl - 1.0) / 9.0), Vector3(0.012, 0.22, 0.22),
						[Color(0.95, 0.8, 0.1), Color(0.1, 0.55, 0.3), Color(0.85, 0.1, 0.3)][k % 3], Basis(Vector3.RIGHT, PI / 4))
		mb.box("glow", Vector3(s * 0.88, 1.06, f - 0.01), Vector3(0.26, 0.20, 0.05), HEAD)
		mb.box("glow", Vector3(s * 0.95, 0.90, L * 0.5 + 0.02), Vector3(0.24, 0.13, 0.05), TAIL)
		mb.box("matte", Vector3(s * 1.32, 1.95, f + 0.15), Vector3(0.16, 0.36, 0.05), BLACK)
		for z: float in [f + 1.0, 1.35, 2.45]:
			wheel(mb, Vector3(s * 0.98, 0.5, z), 0.5, 0.30 if z < 0 else 0.46, false)
	mb.box("paint", Vector3(0, 1.70, z0 + 0.04), Vector3(2.4, 1.2, 0.08), bed)
	mb.box("paint", Vector3(0, 1.62, L * 0.5 - 0.02), Vector3(2.4, 1.04, 0.08), bed)
	SignAtlas.put(mb, SignAtlas.S.HORN_OK, Vector3(0, 1.62, L * 0.5 + 0.03), 2.1, 0.55)
	if tipper:
		mound(mb, Vector3(0, 1.9, z0 + bl * 0.5), Vector3(1.1, 0.75, bl * 0.48), Color(0.62, 0.47, 0.30))
	else:
		for k in 8:
			mb.ball("matte", Vector3(-0.55 + (k % 2) * 1.1, 2.15, z0 + 0.7 + (k / 2) * 1.15), Vector3(0.56, 0.42, 0.62), Color(0.72, 0.62, 0.42), 8, 5)


static func mound(mb: MeshBuilder, c: Vector3, r: Vector3, col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c)
	var prev := []
	for i in 5:
		var t := i / 4.0
		var ring := []
		for k in 14:
			var a := TAU * k / 14.0
			var j := rng.randf_range(0.86, 1.12)
			ring.append(c + Vector3(cos(a) * r.x * (1.0 - t) * j, r.y * pow(t, 0.85), sin(a) * r.z * (1.0 - t) * j))
		if i > 0:
			for k in 14:
				var n := (k + 1) % 14
				mb.quad("concrete", prev[n], prev[k], ring[k], ring[n], col)
		prev = ring


static func excavator(mb: MeshBuilder) -> void:
	var y := Color(0.95, 0.66, 0.04)
	for s: float in [-1.0, 1.0]:
		for q: Array in [[-1.15, 0.50, 0.36], [1.05, 0.72, 0.42]]:
			mb.cyl("rubber", Vector3(s * 0.75, q[1], q[0]), Vector3(s * (0.75 + q[2]), q[1], q[0]), q[1], q[1], 18, RUBBER)
			mb.cyl("paint", Vector3(s * 0.8, q[1], q[0]), Vector3(s * (0.77 + q[2]), q[1], q[0]), q[1] * 0.5, q[1] * 0.45, 12, y)
	mb.box("paint", Vector3(0, 1.0, -0.5), Vector3(1.2, 0.6, 2.4), y, Basis.IDENTITY, true)
	mb.box("paint", Vector3(0, 1.35, -1.05), Vector3(1.05, 0.5, 1.3), y)
	mb.box("matte", Vector3(0, 1.3, -1.72), Vector3(0.9, 0.5, 0.05), BLACK)
	mb.box("glass", Vector3(0, 2.05, 0.45), Vector3(1.36, 1.05, 1.35), Color.WHITE)
	mb.box("paint", Vector3(0, 2.66, 0.45), Vector3(1.55, 0.14, 1.6), y)
	for a: float in [-0.68, 0.68]:
		for b: float in [-0.22, 1.12]:
			mb.box("paint", Vector3(a, 2.05, b), Vector3(0.08, 1.1, 0.08), y)
	mb.cyl("glow", Vector3(0.4, 2.73, 0.45), Vector3(0.4, 2.92, 0.45), 0.08, 0.07, 8, AMBER)
	# front loader
	for s: float in [-1.0, 1.0]:
		mb.cyl("paint", Vector3(s * 0.66, 1.5, -0.3), Vector3(s * 0.66, 0.62, -2.3), 0.09, 0.09, 6, y)
	mb.box("metal", Vector3(0, 0.52, -2.62), Vector3(2.2, 0.75, 0.06), Color(0.32, 0.28, 0.22), Basis(Vector3.RIGHT, -0.15))
	mb.box("metal", Vector3(0, 0.18, -2.95), Vector3(2.2, 0.06, 0.72), Color(0.32, 0.28, 0.22))
	for s: float in [-1.0, 1.0]:
		mb.box("metal", Vector3(s * 1.08, 0.45, -2.9), Vector3(0.05, 0.6, 0.6), Color(0.32, 0.28, 0.22))
	# backhoe boom
	mb.box("paint", Vector3(0, 0.95, 1.6), Vector3(0.6, 0.6, 0.5), y)
	mb.cyl("paint", Vector3(0, 1.1, 1.8), Vector3(0, 3.5, 2.9), 0.16, 0.13, 6, y)
	mb.cyl("paint", Vector3(0, 3.6, 2.8), Vector3(0, 1.9, 4.6), 0.13, 0.10, 6, y)
	mb.cyl("chrome", Vector3(0, 1.9, 2.0), Vector3(0, 3.0, 2.85), 0.05, 0.05, 6, STEEL)
	mb.box("metal", Vector3(0, 1.5, 4.55), Vector3(0.6, 0.65, 0.5), Color(0.32, 0.28, 0.22), Basis(Vector3.RIGHT, 0.5))
	for k in 4:
		mb.box("metal", Vector3(-0.24 + k * 0.16, 1.14, 4.4), Vector3(0.05, 0.2, 0.06), STEEL)
	seated(mb, Vector3(0, 1.62, 0.7), Color(0.9, 0.45, 0.05), Color(0.2, 0.2, 0.25))


static func cow(mb: MeshBuilder, col := Color(0.86, 0.82, 0.76)) -> void:
	var body := []
	for q: Array in [[-0.80, 0.16, 0.92, 1.26], [-0.62, 0.24, 0.72, 1.36], [-0.38, 0.29, 0.62, 1.52], [0.0, 0.32, 0.58, 1.34], [0.45, 0.31, 0.62, 1.34], [0.74, 0.24, 0.74, 1.36], [0.88, 0.12, 0.94, 1.28]]:
		body.append(_ring(q[0], q[1], q[2], q[3], 0.02, 0.7))
	mb.loft("matte", body, col)
	mb.loft("matte", [_ring(-1.42, 0.075, 1.12, 1.27, 0.0), _ring(-1.28, 0.11, 1.12, 1.40, 0.0), _ring(-1.08, 0.13, 1.14, 1.50, 0.0), _ring(-0.72, 0.17, 0.90, 1.42, 0.0)], col)
	mb.box("matte", Vector3(0, 1.18, -1.42), Vector3(0.13, 0.10, 0.04), Color(0.2, 0.14, 0.12))
	for s: float in [-1.0, 1.0]:
		mb.cyl("matte", Vector3(s * 0.08, 1.47, -1.14), Vector3(s * 0.20, 1.76, -1.10), 0.035, 0.008, 6, Color(0.15, 0.12, 0.10))
		mb.box("matte", Vector3(s * 0.22, 1.38, -1.10), Vector3(0.20, 0.09, 0.03), col, Basis(Vector3.BACK, -s * 0.4))
		mb.ball("matte", Vector3(s * 0.105, 1.36, -1.24), Vector3(0.02, 0.025, 0.025), BLACK, 6, 4)
		for z: float in [-0.55, 0.62]:
			mb.cyl("matte", Vector3(s * 0.19, 0.78, z), Vector3(s * 0.17, 0.08, z), 0.085, 0.05, 7, col)
			mb.cyl("matte", Vector3(s * 0.17, 0.09, z), Vector3(s * 0.17, 0.0, z), 0.06, 0.065, 7, BLACK)
	mb.cyl("matte", Vector3(0, 1.28, 0.86), Vector3(0, 0.55, 1.0), 0.025, 0.018, 5, col)
	mb.ball("matte", Vector3(0, 0.50, 1.0), Vector3(0.045, 0.10, 0.045), BLACK, 6, 4)


## kind: 0 man, 1 woman in saree, 2 construction worker, 3 man in white shirt and lungi.
static func person(kind: int) -> ArrayMesh:
	var mb := MeshBuilder.new()
	var m := "person"
	var limb := func(c: Color, a: float) -> Color: return Color(c.r, c.g, c.b, a)
	var pants := Color(0.16, 0.17, 0.24) if kind != 2 else Color(0.25, 0.27, 0.34)
	for q: Array in [[-1.0, 0.75], [1.0, 0.65]]:
		var s: float = q[0]
		var a: float = q[1]
		if kind != 1:
			mb.cyl(m, Vector3(s * 0.09, 0.88, 0), Vector3(s * 0.09, 0.47, 0), 0.085, 0.065, 7, limb.call(pants, a))
			mb.cyl(m, Vector3(s * 0.09, 0.47, 0), Vector3(s * 0.09, 0.07, 0), 0.06, 0.048, 7, limb.call(pants if kind != 3 else SKIN, a))
		mb.box(m, Vector3(s * 0.09, 0.035, -0.04), Vector3(0.09, 0.07, 0.24), limb.call(Color(0.10, 0.07, 0.05), a))
		var arm := 0.55 if s < 0 else 0.45
		mb.cyl(m, Vector3(s * 0.205, 1.40, 0), Vector3(s * 0.235, 1.12, 0), 0.05, 0.043, 6, Color(1, 1, 1, arm))
		mb.cyl(m, Vector3(s * 0.235, 1.12, 0), Vector3(s * 0.235, 0.86, -0.05), 0.037, 0.03, 6, Color(SKIN.r, SKIN.g, SKIN.b, 1.0))
	if kind == 1 or kind == 3:
		mb.cyl(m, Vector3(0, 1.0, 0), Vector3(0, 0.06 if kind == 1 else 0.42, 0), 0.16, 0.23 if kind == 1 else 0.20, 12, Color(1, 1, 1, 0.9) if kind == 1 else Color(0.85, 0.83, 0.76, 1.0))
	mb.cyl(m, Vector3(0, 0.88, 0), Vector3(0, 1.20, 0), 0.145, 0.155, 10, Color(1, 1, 1, 0.9))
	mb.cyl(m, Vector3(0, 1.20, 0), Vector3(0, 1.45, 0), 0.155, 0.185, 10, Color(1, 1, 1, 0.9))
	mb.ball(m, Vector3(0, 1.45, 0), Vector3(0.19, 0.07, 0.11), Color(1, 1, 1, 0.9), 10, 5)
	if kind == 1:
		mb.box(m, Vector3(-0.02, 1.22, -0.12), Vector3(0.12, 0.62, 0.10), Color(1.0, 0.85, 0.45, 1.0), Basis(Vector3.BACK, 0.6))
	if kind == 2:
		mb.cyl(m, Vector3(0, 0.98, 0), Vector3(0, 1.44, 0), 0.178, 0.198, 10, Color(0.95, 0.42, 0.05, 1.0))
		mb.cyl(m, Vector3(0, 1.10, 0), Vector3(0, 1.16, 0), 0.186, 0.188, 10, Color(0.9, 0.95, 0.4, 1.0))
	mb.cyl(m, Vector3(0, 1.45, 0), Vector3(0, 1.56, 0), 0.05, 0.05, 7, SKIN)
	mb.ball(m, Vector3(0, 1.645, -0.01), Vector3(0.085, 0.115, 0.098), SKIN, 10, 7)
	mb.box(m, Vector3(0, 1.635, -0.108), Vector3(0.022, 0.035, 0.02), SKIN)
	if kind == 2:
		mb.ball(m, Vector3(0, 1.69, 0), Vector3(0.115, 0.10, 0.13), Color(0.95, 0.80, 0.08), 10, 6)
		mb.box(m, Vector3(0, 1.685, -0.10), Vector3(0.18, 0.015, 0.12), Color(0.95, 0.80, 0.08))
	else:
		mb.ball(m, Vector3(0, 1.69, 0.015), Vector3(0.094, 0.092, 0.10), Color(0.025, 0.02, 0.02), 10, 6)
		if kind == 1:
			mb.ball(m, Vector3(0, 1.62, 0.10), Vector3(0.05, 0.055, 0.045), Color(0.025, 0.02, 0.02), 7, 5)
	return mb.commit()
