class_name GameScene
extends Node3D
## Wires the city, the chosen vehicle, traffic, pedestrians, mission and interface together.

var city: Node3D
var player: VehicleBase
var camera: CameraController
var traffic: TrafficManager
var people: Pedestrians
var mission: MissionManager
var hud: Hud
var pause: PauseMenu
var _rain: GPUParticles3D


func _ready() -> void:
	city = await Game.attach_city(self)
	var data: Dictionary = Missions.LIST[Game.mission]
	var v: int = data.vehicle if data.vehicle >= 0 else Game.vehicle
	player = load("res://scenes/flying_car.tscn" if v == 1 else "res://scenes/player_car.tscn").instantiate()
	player.setup(city)
	add_child(player)
	traffic = TrafficManager.new()
	mission = MissionManager.new()
	people = Pedestrians.new()
	add_child(traffic)
	add_child(people)
	add_child(mission)
	# the mission places the car first so that traffic spawns clear of it
	player.place(city.pose(data.start, -data.face, 0.1))
	traffic.setup(city, player, Game.traffic_count)
	people.setup(city, player, 70)
	mission.setup(city, player, traffic, Game.mission)
	camera = CameraController.new()
	add_child(camera)
	camera.follow(player)
	hud = load("res://scenes/hud.tscn").instantiate()
	add_child(hud)
	hud.setup(self)
	pause = load("res://scenes/pause_menu.tscn").instantiate()
	add_child(pause)
	pause.restart.connect(restart)
	pause.quit_to_menu.connect(func(): Game.change_scene("res://scenes/main_menu.tscn"))
	mission.finished.connect(_on_finished)
	Sfx.loop("city", self, -19.0 if Game.time_of_day != 2 else -26.0)
	if Game.time_of_day < 2:
		Sfx.loop("birds", self, -20.0)
	for p: Vector3 in city.jcbs:
		var a := AudioStreamPlayer3D.new()
		a.stream = Sfx.stream("jcb")
		a.position = p + Vector3.UP
		a.unit_size = 7.0
		a.volume_db = -8.0
		a.max_distance = 90.0
		add_child(a)
		a.play()
	if Game.time_of_day == 3:
		_make_rain()
	_capture(true)


func _capture(on: bool) -> void:
	if not Game.autotest and not Game.web:   # in a browser, drag to look around instead
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _make_rain() -> void:
	Sfx.loop("rain", self, -13.0)
	_rain = GPUParticles3D.new()
	_rain.amount = 2600
	_rain.lifetime = 0.75
	_rain.local_coords = false
	_rain.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	var p := ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(17, 1, 17)
	p.direction = Vector3(0.08, -1, 0)
	p.spread = 1.0
	p.initial_velocity_min = 17.0
	p.initial_velocity_max = 21.0
	_rain.process_material = p
	var q := QuadMesh.new()
	q.size = Vector2(0.008, 0.55)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.78, 0.85, 0.92, 0.26)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 2.0
	m.distance_fade_max_distance = 7.0
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	_rain.draw_pass_1 = q
	add_child(_rain)


func _process(_dt: float) -> void:
	if _rain:
		_rain.global_position = camera.global_position + player.linear_velocity * 0.3 + Vector3.UP * 9.0


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("pause") and not mission.over:
		pause.open()
		_capture(false)
		get_viewport().set_input_as_handled()


func _on_finished(r: Dictionary) -> void:
	r["best"] = Game.record_score(Game.mission, r.score) if r.win else false
	await get_tree().create_timer(1.1).timeout
	_capture(false)
	hud.show_result(r)


func restart() -> void:
	Game.change_scene("res://scenes/city.tscn")


func next_mission() -> void:
	Game.mission = (Game.mission + 1) % Missions.LIST.size()
	restart()
