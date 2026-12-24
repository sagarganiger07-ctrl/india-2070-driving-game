class_name PauseMenu
extends CanvasLayer
## Resume, restart, settings or leave.

signal restart
signal quit_to_menu

var _root: Control
var _settings: SettingsPanel
var _main: PanelContainer
var _first: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(cc)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	cc.add_child(h)
	_main = Ui.panel(30, 0.94)
	_main.custom_minimum_size.x = 340
	h.add_child(_main)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_main.add_child(v)
	v.add_child(Ui.label("PAUSED", 36, Ui.SAFFRON, 700))
	_first = Ui.button("RESUME", true)
	_first.pressed.connect(close)
	v.add_child(_first)
	var r := Ui.button("RESTART")
	r.pressed.connect(func(): get_tree().paused = false; restart.emit())
	v.add_child(r)
	var s := Ui.button("SETTINGS")
	s.pressed.connect(func(): _settings.visible = not _settings.visible)
	v.add_child(s)
	var m := Ui.button("MAIN MENU")
	m.pressed.connect(func(): get_tree().paused = false; quit_to_menu.emit())
	v.add_child(m)
	_settings = SettingsPanel.new()
	_settings.visible = false
	h.add_child(_settings)


func open() -> void:
	visible = true
	get_tree().paused = true
	_first.grab_focus()


func close() -> void:
	visible = false
	Game.save_settings()
	get_tree().paused = false
	if not Game.autotest and not Game.web:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(ev: InputEvent) -> void:
	if visible and ev.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
