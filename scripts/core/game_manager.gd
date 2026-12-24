extends Node
## Global state: selected vehicle and mission, settings, input map, and the cached city.

const SAVE_PATH := "user://settings.cfg"
const TIMES := ["Day", "Sunset", "Night", "Monsoon"]
const QUALITIES := ["Low", "Medium", "High"]

var vehicle := 0            ## 0 = petrol car, 1 = flying EV
var mission := 0            ## index into Missions.LIST
var time_of_day := 0
var quality := 1
var volume := 0.8
var traffic_count := 26
var fullscreen := true
var best := {}              ## mission index (String) -> best score
var city: Node3D = null     ## built once, then moved between menu and game
var autotest := false
var web := OS.has_feature("web")
var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"   ## simpler renderer, used in browsers
var _scale := 1.0
var _slow_t := 0.0

const KEYS := {
	"accelerate": [KEY_W, KEY_UP], "brake": [KEY_S, KEY_DOWN],
	"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"handbrake": [KEY_SPACE],   # doubles as ascend while flying
	"descend": [KEY_SHIFT], "boost": [KEY_B], "flight": [KEY_F],
	"yaw_left": [KEY_Q], "yaw_right": [KEY_E],
	"camera": [KEY_C], "headlights": [KEY_H], "horn": [KEY_G],
	"reset": [KEY_R], "controls": [KEY_TAB], "pause": [KEY_ESCAPE, KEY_P],
}


func _enter_tree() -> void:
	if web:
		quality = 0
		traffic_count = 16
		fullscreen = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for k: Key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	autotest = OS.get_cmdline_user_args().size() > 0
	load_settings()


func _ready() -> void:
	apply_settings()


func load_settings() -> void:
	var c := ConfigFile.new()
	if autotest or c.load(SAVE_PATH) != OK:
		return
	time_of_day = clampi(int(c.get_value("s", "time", 0)), 0, 3)
	quality = clampi(int(c.get_value("s", "quality", quality)), 0, 2)
	volume = clampf(float(c.get_value("s", "volume", 0.8)), 0.0, 1.0)
	traffic_count = clampi(int(c.get_value("s", "traffic", traffic_count)), 0, 45)
	fullscreen = not web and bool(c.get_value("s", "fullscreen", true))   # browsers only allow it after a click
	best = c.get_value("s", "best", {})


func save_settings() -> void:
	if autotest:
		return
	var c := ConfigFile.new()
	for kv: Array in [["time", time_of_day], ["quality", quality], ["volume", volume],
			["traffic", traffic_count], ["fullscreen", fullscreen], ["best", best]]:
		c.set_value("s", kv[0], kv[1])
	c.save(SAVE_PATH)


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	if not autotest and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen
			else DisplayServer.WINDOW_MODE_WINDOWED)
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	_scale = [0.77, 1.0, 1.0][quality]
	vp.scaling_3d_scale = _scale
	if web:
		_scale = 1.0   # _process raises it on computers that are fast enough
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][quality], true)
	if city:
		city.apply_time()


## Browsers often run on weak built-in graphics, so draw fewer pixels there while the game is slow.
func _process(dt: float) -> void:
	if not web or city == null or dt > 0.5:
		return
	_slow_t += dt
	if _slow_t < 2.0:
		return
	_slow_t = 0.0
	var fps := Engine.get_frames_per_second()
	var vp := get_viewport()
	if fps < 30.0:
		vp.scaling_3d_scale = maxf(vp.scaling_3d_scale - 0.12, 0.5)
	elif fps > 52.0 and vp.scaling_3d_scale < _scale:
		vp.scaling_3d_scale = minf(vp.scaling_3d_scale + 0.04, _scale)


## Moves the cached city under `parent`, building it the first time.
func attach_city(parent: Node, show_progress := false) -> Node3D:
	if city == null:
		city = load("res://scripts/world/city.gd").new()
		city.name = "City"
		parent.add_child(city)
		await city.build(show_progress)
	elif city.get_parent() != parent:
		if city.get_parent():
			city.get_parent().remove_child(city)
		parent.add_child(city)
	parent.move_child(city, 0)
	city.apply_time()
	return city


func change_scene(path: String) -> void:
	get_tree().paused = false
	if city and city.get_parent():
		city.get_parent().remove_child(city)
	get_tree().change_scene_to_file(path)


func record_score(idx: int, score: int) -> bool:
	var k := str(idx)
	if score > int(best.get(k, 0)):
		best[k] = score
		save_settings()
		return true
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(city) and not city.is_inside_tree():
		city.free()
