class_name Fx
extends RefCounted
## Particle helpers shared by the world and the vehicles.


static func puff_mesh(col: Color, alpha: float, size := 1.0) -> QuadMesh:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://textures/puff.png")
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	m.disable_receive_shadows = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 1.5
	m.distance_fade_max_distance = 6.0
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = m
	return q


static func dust_process(extent: Vector3, vel: Vector3, smin: float, smax: float) -> ParticleProcessMaterial:
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = extent
	p.direction = vel.normalized()
	p.spread = 35.0
	p.initial_velocity_min = vel.length() * 0.4
	p.initial_velocity_max = vel.length()
	p.gravity = Vector3(0, 0.05, 0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -12.0
	p.angular_velocity_max = 12.0
	p.scale_min = smin
	p.scale_max = smax
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	p.color_ramp = gt
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = c
	p.scale_curve = ct
	return p
