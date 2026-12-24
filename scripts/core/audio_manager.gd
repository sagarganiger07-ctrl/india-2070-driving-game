extends Node
## Loads generated WAVs and plays 2D one-shots, 3D one-shots and loops.

const LOOPS := ["engine", "ev", "hover", "wind", "skid", "rain", "city", "birds", "jcb"]
var _streams := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func stream(id: String) -> AudioStreamWAV:
	if not _streams.has(id):
		var s: AudioStreamWAV = load("res://audio/%s.wav" % id)
		if id in LOOPS:
			s = s.duplicate()
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
		_streams[id] = s
	return _streams[id]


func play(id: String, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream(id)
	p.volume_db = db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func play_at(id: String, parent: Node3D, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(id)
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 8.0
	p.max_distance = 120.0
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func loop(id: String, parent: Node, db := -80.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream(id)
	p.volume_db = db
	parent.add_child(p)
	p.play()
	return p
