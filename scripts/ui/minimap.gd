class_name Minimap
extends Control
## Heading-up street map with the GPS route, traffic and target.

const SCALE := 1.15

var game: GameScene


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.075, 0.09, 0.88))
	var p := game.player.global_position
	var yaw: float = game.camera._yaw
	var zoom := SCALE * (0.72 if game.player.global_position.y > 8.0 else 1.0)
	var c := size * Vector2(0.5, 0.64)
	var tr := Transform2D(yaw, Vector2(zoom, zoom), 0.0, c) * Transform2D(0.0, -Vector2(p.x, p.z))
	draw_set_transform_matrix(tr)
	draw_circle(RoadNet.LAKE, RoadNet.LAKE_R, Color(0.10, 0.28, 0.36))
	for e: RoadNet.Edge in game.city.net.edges:
		draw_polyline(e.pts, Color(0.33, 0.38, 0.42) if e.kind == "asphalt" else Color(0.42, 0.29, 0.18), e.hw * 2.0)
	draw_line(Vector2(86, 0), Vector2(176, 0), Color(0.6, 0.6, 0.58), 7.0)
	draw_line(Vector2(188, 0), Vector2(214, 0), Color(0.6, 0.6, 0.58), 7.0)
	if game.mission.route.size() > 1:
		draw_polyline(game.mission.route, Ui.CYAN, 4.5)
	for t in game.traffic.list:
		draw_circle(t.pos2, 2.1, Color(0.85, 0.85, 0.8, 0.8))
	for q in game.traffic.cows:
		draw_circle(q.pos, 2.0, Color(1, 1, 1))
	if Game.mission == 5:
		for n in game.mission._pedhas:
			if n.visible:
				draw_circle(Vector2(n.position.x, n.position.z), 3.0, Color(1.0, 0.7, 0.2))
	for q: Vector3 in game.city.charge_pads:
		draw_circle(Vector2(q.x, q.z), 3.6, Color(0.2, 1.0, 0.55))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var tg := game.mission.target()
	if tg != Vector3.INF:
		var m := tr * Vector2(tg.x, tg.z)
		var r := Rect2(Vector2(10, 10), size - Vector2(20, 20))
		m = m.clamp(r.position, r.end)
		draw_circle(m, 8.0, Ui.INK)
		draw_circle(m, 6.0, Ui.SAFFRON)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11), c + Vector2(8, 8), c + Vector2(0, 4), c + Vector2(-8, 8)]), Color.WHITE)
	var north := Vector2(0, -1).rotated(yaw)
	var np := Vector2(size.x - 20, 20)
	draw_line(np - north * 8, np + north * 8, Color(1, 1, 1, 0.7), 2.0)
	draw_circle(np + north * 9, 3.0, Ui.SAFFRON)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.12), false, 2.0)
