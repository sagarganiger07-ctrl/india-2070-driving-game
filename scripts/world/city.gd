extends Node3D
## Builds and owns the whole static city, and answers surface queries for vehicles.

const CELL := 2.0
const GX := 400
const GZ := 300
const ORIGIN := Vector2(-440, -290)
const BOUNDS := Rect2(-420, -262, 760, 540)
enum { FREE, ROAD, RESERVED, BUILT, WALK }

var net := RoadNet.new()
var grid := PackedByteArray()          ## occupancy for placement
var surface := PackedByteArray()       ## 0 soil, 1 asphalt, 2 dirt/gravel
var rng := RandomNumberGenerator.new()
var body: StaticBody3D
var chunks := {}
var _small := {}   ## small parts for the browser version, see MeshBuilder.small
var potholes: Array[Dictionary] = []   ## {pos, r, depth, water}
var breakers: Array[Dictionary] = []   ## {pos, dir, hw}
var pedhas: Array[Vector3] = []        ## collectible positions
var walks: Array[Dictionary] = []      ## footpath lines for pedestrians
var workers: Array[Vector3] = []
var charge_pads: Array[Vector3] = []
var skyport := Vector3.ZERO
var jcbs: Array[Vector3] = []
var signals: Array[Dictionary] = []    ## {node, group, stop, lamps:[red, amber, green]}
var stats := {}
var _hole_cells := {}
var _sun: DirectionalLight3D
var _env: Environment
var _sky: ShaderMaterial
var _night_lights: Array[Light3D] = []
var _dust: Array[GPUParticles3D] = []


func build(show_progress := false) -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 580020   # Hubballi PIN code
	grid.resize(GX * GZ)
	surface.resize(GX * GZ)
	body = StaticBody3D.new()
	body.name = "Colliders"
	body.collision_layer = 1
	body.collision_mask = 0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.4
	body.physics_material_override = pm
	add_child(body)
	var floor_shape := WorldBoundaryShape3D.new()
	_shape(floor_shape, Transform3D.IDENTITY)
	# soft edge of the world: tall invisible walls
	var o := BOUNDS.get_center()
	for q: Array in [[Vector3(BOUNDS.position.x - 2, 100, o.y), Vector3(4, 300, 560)], [Vector3(BOUNDS.end.x + 2, 100, o.y), Vector3(4, 300, 560)],
			[Vector3(o.x, 100, BOUNDS.position.y - 2), Vector3(780, 300, 4)], [Vector3(o.x, 100, BOUNDS.end.y + 2), Vector3(780, 300, 4)]]:
		collide_box(Transform3D.IDENTITY, q[0], q[1])
	for e in net.edges:
		for p in e.pts:
			mark(p, e.hw + (1.7 if has_walk(e) else 0.4), ROAD)
			mark(p, e.hw, 1 if e.kind == "asphalt" else 2, surface)
	if show_progress:
		await _progress("Laying roads and digging potholes")
	RoadBuilder.new(self).build()
	if show_progress:
		await _progress("Not finishing the flyover")
	ConstructionBuilder.new(self).build()
	if show_progress:
		await _progress("Raising landmarks")
	LandmarkBuilder.new(self).build()
	if show_progress:
		await _progress("Putting up 487 buildings")
	BuildingBuilder.new(self).build()
	if show_progress:
		await _progress("Opening shops and hanging wires")
	PropBuilder.new(self).build()
	if show_progress:
		await _progress("Planting trees and crops")
	NatureBuilder.new(self).build()
	if show_progress:
		await _progress("Turning on the lights")
		while int(JavaScriptBridge.eval("window.warm ? window.warm.left : 0")) > 0:   # graphics programs still compiling
			await get_tree().process_frame
	for c: Vector2i in chunks:
		chunks[c].instance(self, "Chunk_%d_%d" % [c.x, c.y])
	chunks.clear()
	for c: Vector2i in _small:
		(_small[c] as MeshBuilder).instance(self, "Small_%d_%d" % [c.x, c.y], false).visibility_range_end = 80.0
	_small.clear()
	_environment()
	var atlas := SignAtlas.new()
	add_child(atlas)
	atlas.render()
	stats["build_ms"] = Time.get_ticks_msec() - t0


## Tells the web page what is being built, and lets it draw that before the next long step.
func _progress(text: String) -> void:
	JavaScriptBridge.eval("window.gameProgress && gameProgress('%s')" % text)
	for k in 2:
		await get_tree().process_frame


func has_walk(e: RoadNet.Edge) -> bool:
	return e.zone in ["main", "market", "station", "outer"] and e.kind == "asphalt"


func mb_at(p: Vector3) -> MeshBuilder:
	var c := Vector2i(floori(p.x / 110.0), floori(p.z / 110.0))
	if not chunks.has(c):
		chunks[c] = MeshBuilder.new()
		if Game.compat:
			chunks[c].small = _small
	return chunks[c]


func cell(p: Vector2) -> int:
	var c := Vector2i(((p - ORIGIN) / CELL).floor())
	return -1 if c.x < 0 or c.y < 0 or c.x >= GX or c.y >= GZ else c.y * GX + c.x


func mark(p: Vector2, r: float, v: int, to := grid) -> void:
	var n := ceili(r / CELL)
	for x in range(-n, n + 1):
		for y in range(-n, n + 1):
			var q := p + Vector2(x, y) * CELL
			var i := cell(q)
			if i >= 0:
				var cc := ORIGIN + (Vector2(i % GX, i / GX) + Vector2(0.5, 0.5)) * CELL
				if cc.distance_to(p) <= r + 0.7:
					to[i] = v


func _sweep(xf: Transform3D, w: float, d: float, v: int) -> bool:
	var nx := maxi(1, ceili(w / 1.5))
	var nz := maxi(1, ceili(d / 1.5))
	for i in nx + 1:
		for j in nz + 1:
			var q := xf * Vector3((float(i) / nx - 0.5) * w, 0, (float(j) / nz - 0.5) * d)
			var c := cell(Vector2(q.x, q.z))
			if c < 0:
				return false
			if v < 0:
				if grid[c] != FREE:
					return false
			else:
				grid[c] = v
	return true


func is_free(xf: Transform3D, w: float, d: float) -> bool:
	return _sweep(xf, w, d, -1)


func occupy(xf: Transform3D, w: float, d: float, v := BUILT) -> void:
	_sweep(xf, w, d, v)


## Ground pose whose local +Z looks along `face`.
static func pose(p: Vector2, face: Vector2, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(face.x, face.y)), Vector3(p.x, y, p.y))


func _shape(s: Shape3D, xf: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = s
	cs.transform = xf
	body.add_child(cs)


func collide_box(xf: Transform3D, ctr: Vector3, size: Vector3, rot := Basis.IDENTITY) -> void:
	var b := BoxShape3D.new()
	b.size = size
	_shape(b, xf * Transform3D(rot, ctr))


func collide_cyl(p: Vector3, r: float, h: float) -> void:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	_shape(c, Transform3D(Basis.IDENTITY, p + Vector3.UP * h * 0.5))


func collide_faces(f: PackedVector3Array) -> void:
	if f.is_empty():
		return
	var c := ConcavePolygonShape3D.new()
	c.backface_collision = true
	c.set_faces(f)
	_shape(c, Transform3D.IDENTITY)


func add_pothole(p: Vector2, r: float, depth: float, water: bool) -> void:
	var h := {"pos": p, "r": r, "depth": depth, "water": water, "id": potholes.size()}
	potholes.append(h)
	_cell_add(p, r, h)


func add_breaker(p: Vector2, d: Vector2, hw: float) -> void:
	var b := {"pos": p, "dir": d, "hw": hw}
	breakers.append(b)
	_cell_add(p, hw + 1.0, b)


func _cell_add(p: Vector2, r: float, it: Dictionary) -> void:
	var a := Vector2i(((p - Vector2(r, r)) / 8.0).floor())
	var z := Vector2i(((p + Vector2(r, r)) / 8.0).floor())
	for x in range(a.x, z.x + 1):
		for y in range(a.y, z.y + 1):
			var k := Vector2i(x, y)
			if not _hole_cells.has(k):
				_hole_cells[k] = []
			_hole_cells[k].append(it)


## Height offset that potholes (negative) and speed breakers (positive) add under a wheel.
func bump_at(p: Vector2) -> float:
	var y := 0.0
	for it: Dictionary in _hole_cells.get(Vector2i((p / 8.0).floor()), []):
		var v: Vector2 = p - it.pos
		if it.has("depth"):
			var t: float = v.length() / it.r
			if t < 0.85:
				y -= it.depth * (1.0 - smoothstep(0.35, 0.85, t))
		else:
			var along := absf(v.dot(it.dir))
			if along < 0.9 and absf(v.cross(it.dir)) < it.hw:
				y += 0.10 * (0.5 + 0.5 * cos(PI * along / 0.9))
	return y


func pothole_at(p: Vector2) -> Dictionary:
	for it: Dictionary in _hole_cells.get(Vector2i((p / 8.0).floor()), []):
		if it.has("depth") and p.distance_to(it.pos) < it.r * 0.75:
			return it
	return {}


func holes_near(p: Vector2) -> Array:
	return _hole_cells.get(Vector2i((p / 8.0).floor()), [])


## 0 soil, 1 asphalt, 2 dirt road or gravel.
func surface_at(p: Vector2) -> int:
	var i := cell(p)
	return surface[i] if i >= 0 else 0


func night_light(l: Light3D, parent: Node = null) -> void:
	l.light_energy *= 3.0
	l.visible = false
	(parent if parent else self).add_child(l)
	_night_lights.append(l)


func dust_cloud(p: Vector3, amount: int, extent: Vector3, scale := 1.0) -> void:
	var g := GPUParticles3D.new()
	g.amount = amount
	g.lifetime = 7.0
	g.preprocess = 7.0
	g.position = p
	g.visibility_aabb = AABB(Vector3(-extent.x - 14, -2, -extent.z - 14), Vector3(extent.x * 2 + 28, 16, extent.z * 2 + 28))
	g.process_material = Fx.dust_process(extent, Vector3(1.2, 0.35, 0.5), scale * 2.2, scale * 5.0)
	g.draw_pass_1 = Fx.puff_mesh(Color(0.72, 0.56, 0.38), 0.13)
	add_child(g)
	_dust.append(g)


func _environment() -> void:
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_max_distance = 130.0
	_sun.directional_shadow_blend_splits = true
	_sun.shadow_bias = 0.04
	_sun.shadow_normal_bias = 1.2
	_sun.light_angular_distance = 0.5
	add_child(_sun)
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_sky = Mats.shader_mat("sky")
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.ssao_radius = 1.6
	_env.ssao_intensity = 2.2
	_env.glow_enabled = true
	_env.glow_intensity = 0.5
	_env.glow_bloom = 0.03
	_env.glow_hdr_threshold = 1.1
	_env.fog_enabled = true
	_env.fog_aerial_perspective = 0.35
	_env.fog_sky_affect = 0.0
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.08
	_env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)


func apply_time() -> void:
	# sun angles, sun colour, energy, zenith, horizon, ambient, fog colour, fog density, night, wet, cloud cover
	var t: Array = [
		[Vector3(-48, -38, 0), Color(1.0, 0.92, 0.80), 1.35, Color(0.12, 0.27, 0.56), Color(0.62, 0.70, 0.76), 0.72, Color(0.62, 0.66, 0.69), 0.0009, 0.0, 0.0, 0.42],
		[Vector3(-9, 62, 0), Color(1.0, 0.74, 0.50), 1.25, Color(0.20, 0.27, 0.46), Color(0.86, 0.64, 0.50), 0.85, Color(0.78, 0.62, 0.53), 0.0014, 0.45, 0.0, 0.50],
		[Vector3(-52, 40, 0), Color(0.55, 0.66, 1.0), 0.42, Color(0.045, 0.06, 0.13), Color(0.17, 0.17, 0.24), 2.2, Color(0.045, 0.05, 0.075), 0.0014, 1.0, 0.0, 0.40],
		[Vector3(-55, -20, 0), Color(0.80, 0.86, 0.95), 0.38, Color(0.24, 0.28, 0.33), Color(0.46, 0.50, 0.53), 1.0, Color(0.44, 0.48, 0.51), 0.0042, 0.35, 1.0, 1.0],
	][Game.time_of_day]
	_sun.rotation_degrees = t[0]
	_sun.light_color = t[1]
	_sun.light_energy = t[2]
	_sky.set_shader_parameter("zenith", t[3])
	_sky.set_shader_parameter("horizon", t[4])
	_sky.set_shader_parameter("sun_col", t[1])
	_sky.set_shader_parameter("sun_dir", _sun.basis.z)
	_sky.set_shader_parameter("cover", t[10])
	_sky.set_shader_parameter("stars", 1.0 if Game.time_of_day == 2 else 0.0)
	_env.ambient_light_energy = t[5]
	if Game.compat:   # this renderer has no usable sky light here, so set an even ambient by hand
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		var amb := (t[3] as Color).lerp(t[4], 0.7).srgb_to_linear()
		var g := amb.get_luminance()
		_env.ambient_light_color = amb.lerp(Color(g, g, g), 0.7).linear_to_srgb()
		_env.ambient_light_energy = [3.1, 2.3, 6.4, 2.9][Game.time_of_day]
		_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC   # softer contrast, closest to the Windows picture
		_env.tonemap_exposure = [1.0, 1.4, 1.4, 1.1][Game.time_of_day]
		_sun.light_energy *= 0.75
		_env.adjustment_enabled = false
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if Game.quality > 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sun.directional_shadow_max_distance = 130.0 if Game.quality > 0 else 75.0
	_env.fog_light_color = t[6]
	_env.fog_density = t[7]
	_env.fog_sun_scatter = 0.12 if Game.time_of_day < 2 else 0.0
	_env.ssao_enabled = Game.quality > 0
	_env.glow_enabled = Game.quality > 0
	RenderingServer.global_shader_parameter_set("night", t[8])
	RenderingServer.global_shader_parameter_set("wetness", t[9])
	for l in _night_lights:
		l.visible = t[8] > 0.4
	for d in _dust:
		d.emitting = Game.time_of_day != 3
		d.visible = Game.time_of_day != 3
