class_name PlayerCar
extends VehicleBase
## "Malnad 4x": an original compact Indian SUV.

var color := Color(0.015, 0.17, 0.22)


func _build() -> void:
	var mb := MeshBuilder.new()
	var info := VehicleModels.car(mb, color, "suv", false)
	dims = info.size
	radius = info.radius
	# carrier with a lashed jerry can and tarp, because road trips
	mb.box("matte", Vector3(0, dims.y + 0.17, 0.35), Vector3(0.9, 0.16, 0.9), Color(0.13, 0.22, 0.34))
	mb.box("paint", Vector3(-0.38, dims.y + 0.22, -0.32), Vector3(0.18, 0.26, 0.34), Color(0.12, 0.30, 0.14))
	# marigold string on the grille
	for k in 13:
		var x := -0.42 + k * 0.07
		mb.ball("matte", Vector3(x, 0.76 - 0.07 * cos(x * 3.2), -dims.z * 0.5 - 0.02), Vector3.ONE * 0.034, Color(0.98, 0.55, 0.03) if k % 2 else Color(0.98, 0.78, 0.05), 6, 4)
	# tailgate: lamp lenses, spoiler, shut line, badge, wiper, reflectors
	var back := dims.z * 0.5
	for s: float in [-1.0, 1.0]:
		mb.box("matte", Vector3(s * 0.72, 0.84, back - 0.085), Vector3(0.25, 0.32, 0.12), Color(0.03, 0.03, 0.03), Basis(Vector3.UP, s * 0.2))
		mb.box("paint", Vector3(s * 0.72, 0.84, back - 0.072), Vector3(0.205, 0.265, 0.12), Color(0.42, 0.012, 0.01), Basis(Vector3.UP, s * 0.2))
		mb.box("paint", Vector3(s * 0.72, 0.755, back - 0.069), Vector3(0.20, 0.05, 0.12), Color(0.85, 0.42, 0.05), Basis(Vector3.UP, s * 0.2))
		mb.box("paint", Vector3(s * 0.55, 0.40, back + 0.04), Vector3(0.16, 0.04, 0.02), Color(0.5, 0.01, 0.01))
		mb.box("matte", Vector3(s * 0.57, 0.70, back - 0.005), Vector3(0.012, 0.46, 0.02), Color(0.02, 0.02, 0.02))
	mb.box("chrome", Vector3(0, 0.90, back + 0.008), Vector3(0.95, 0.022, 0.02), Color(0.8, 0.8, 0.82))
	mb.box("matte", Vector3(0, 0.955, back - 0.01), Vector3(1.15, 0.012, 0.02), Color(0.02, 0.02, 0.02))
	mb.box("paint", Vector3(0, dims.y - 0.02, back - 0.14), Vector3(1.22, 0.05, 0.26), color, Basis(Vector3.RIGHT, 0.12))
	mb.box("paint", Vector3(0, dims.y - 0.045, back - 0.02), Vector3(0.34, 0.025, 0.03), Color(0.45, 0.01, 0.01))
	mb.box("matte", Vector3(0.18, 1.10, back - 0.02), Vector3(0.46, 0.018, 0.018), Color(0.02, 0.02, 0.02), Basis(Vector3.BACK, 0.35))
	mb.box("metal", Vector3(0, 0.30, back + 0.03), Vector3(0.7, 0.06, 0.05), Color(0.6, 0.6, 0.62))
	mb.instance(_visual, "Body")
	var wm := MeshBuilder.new()
	VehicleModels.wheel(wm, Vector3.ZERO, radius, 0.22)
	var mesh := wm.commit()
	for p: Vector3 in info.wheels:
		add_wheel(p, p.z < 0.0, mesh)
	add_shape(Vector3(0, 0.68, 0), Vector3(dims.x - 0.06, 0.70, dims.z - 0.1))
	add_shape(Vector3(0, 1.32, 0.25), Vector3(dims.x * 0.78, 0.62, dims.z * 0.62))
	var hb := MeshBuilder.new()
	var bb := MeshBuilder.new()
	for s: float in [-1.0, 1.0]:
		hb.box("glow", Vector3(s * 0.657, 0.77, -dims.z * 0.5 + 0.045), Vector3(0.25, 0.085, 0.11), Color(1, 1, 0.95), Basis(Vector3.UP, s * -0.22))
		bb.box("glow", Vector3(s * 0.72, 0.84, dims.z * 0.5 - 0.065), Vector3(0.21, 0.27, 0.12), Color(1.0, 0.06, 0.04), Basis(Vector3.UP, s * 0.2))
	add_lamps([Vector3(-0.62, 0.8, -2.2), Vector3(0.62, 0.8, -2.2)], bb, hb)
