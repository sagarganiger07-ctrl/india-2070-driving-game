class_name Mats
extends RefCounted
## Shared materials, created on demand. Vertex colours carry the tint (sRGB).

static var cache := {}


static func shader_mat(path: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % path)
	m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


static func std(rough: float, metal: float, col := Color.WHITE, vertex := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.vertex_color_use_as_albedo = vertex
	m.vertex_color_is_srgb = true
	return m


static func get_mat(key: String) -> Material:
	if not cache.has(key):
		cache[key] = _make(key)
	return cache[key]


static func _make(key: String) -> Material:
	match key:
		"plaster": return shader_mat("wall", {"grime": 0.75, "grain": 0.10})
		"concrete": return shader_mat("wall", {"grime": 0.9, "grain": 0.28, "forms": 1.0})
		"road": return shader_mat("road")
		"dirt": return shader_mat("dirt_road")
		"ground": return shader_mat("ground")
		"mark": return shader_mat("marking")
		"paver": return shader_mat("paver")
		"shutter": return shader_mat("shutter")
		"window": return shader_mat("window")
		"water": return shader_mat("water")
		"pothole": return shader_mat("pothole")
		"leaf": return shader_mat("foliage", {"tex": load("res://textures/leaf.png")})
		"palm": return shader_mat("foliage", {"tex": load("res://textures/palm.png")})
		"person": return shader_mat("person")
		"glass":
			return std(0.06, 0.5, Color(0.05, 0.07, 0.09), false)
		"chrome": return std(0.18, 0.95)
		"metal": return std(0.45, 0.55)
		"matte": return std(0.92, 0.0)
		"rubber": return std(0.85, 0.0)
		"paint":
			var m := std(0.32, 0.25)
			m.clearcoat_enabled = true
			m.clearcoat = 0.8
			m.clearcoat_roughness = 0.08
			return m
		"evpaint":
			var m := std(0.2, 0.75)
			m.clearcoat_enabled = true
			m.clearcoat = 1.0
			m.clearcoat_roughness = 0.04
			return m
		"glow":  # always lit
			var m := std(1.0, 0.0)
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			return m
		"neon": return shader_mat("neon")
		"sign": return shader_mat("sign")
		"holo": return shader_mat("holo")
	push_error("Unknown material: " + key)
	return std(1.0, 0.0)
