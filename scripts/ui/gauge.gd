class_name Gauge
extends Control
## Speed dial for road use; becomes a flight display with altitude and horizon when airborne.

var player: VehicleBase
var _s := 0.0
var _wait := 0.0


func _process(dt: float) -> void:
	if player:
		_s = lerpf(_s, absf(player.speed) * 3.6, minf(1.0, dt * 12.0))
		_wait -= dt
		if _wait <= 0.0:   # redrawing the dial is slow in browsers, and nobody can read it faster than this
			_wait = 0.05 if Game.compat else 0.0
			queue_redraw()


func _text(p: Vector2, t: String, px: int, col: Color, w := 600) -> void:
	var f := Ui.font(w)
	var s := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	draw_string(f, p + Vector2(-s.x * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _draw() -> void:
	if player == null:
		return
	var c := Vector2(size.x - 130, size.y - 122)
	var r := 104.0
	var ev := player is FlyingCar
	var fly := ev and (player as FlyingCar).flying
	var acc := Ui.CYAN if ev else Ui.SAFFRON
	var a0 := PI * 0.80
	var a1 := PI * 2.20
	var top := 170.0 if fly else 140.0
	draw_circle(c, r + 14, Color(Ui.INK.r, Ui.INK.g, Ui.INK.b, 0.80))
	draw_arc(c, r, a0, a1, 64, Color(1, 1, 1, 0.13), 9.0, true)
	draw_arc(c, r, a0, lerpf(a0, a1, clampf(_s / top, 0.0, 1.0)), 64, acc if _s < 100 or fly else Color(1, 0.3, 0.2), 9.0, true)
	for k in 8:
		var v := top * k / 7.0
		var d := Vector2.from_angle(lerpf(a0, a1, k / 7.0))
		draw_line(c + d * (r - 10), c + d * (r - 17), Color(1, 1, 1, 0.5), 2.0, true)
		_text(c + d * (r - 30) + Vector2(0, 5), str(roundi(v)), 12, Ui.MUTED)
	_text(c + Vector2(0, 14), str(roundi(_s)), 58, Ui.TEXT, 700)
	_text(c + Vector2(0, 34), "km/h", 15, Ui.MUTED)
	_text(c + Vector2(0, 72), player.gear_text(), 27, acc, 700)
	_text(c + Vector2(0, 92), player.mode_text(), 13, Ui.MUTED)
	if ev:
		_ev_panel(Vector2(c.x - r - 40, size.y - 26), player as FlyingCar, fly)


func _ev_panel(br: Vector2, p: FlyingCar, fly: bool) -> void:
	var w := 236.0
	var h := 190.0 if fly else 74.0
	var o := br - Vector2(w, h)
	draw_style_box(Ui.box(Color(Ui.INK.r, Ui.INK.g, Ui.INK.b, 0.80), 8), Rect2(o, Vector2(w, h)))
	var f := Ui.font(600)
	var col := Color(0.35, 1.0, 0.6) if p.battery > 30.0 else (Ui.SAFFRON if p.battery > 12.0 else Color(1, 0.25, 0.2))
	draw_string(f, o + Vector2(16, 27), "BATTERY", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Ui.MUTED)
	draw_string(f, o + Vector2(w - 66, 28), "%d%%" % roundi(p.battery), HORIZONTAL_ALIGNMENT_RIGHT, 50, 20, col)
	for k in 14:
		draw_rect(Rect2(o + Vector2(16 + k * 14.7, 41), Vector2(11, 17)), col if p.battery > k * 100.0 / 14.0 else Color(1, 1, 1, 0.10))
	if not fly:
		return
	var hc := o + Vector2(66, 128)
	var hr := 46.0
	draw_circle(hc, hr, Color(0.10, 0.30, 0.46))
	var fw := -p.global_basis.z
	var pitch := asin(clampf(fw.y, -1, 1))
	var roll := asin(clampf(p.global_basis.x.y, -1, 1))
	var pts := PackedVector2Array()
	var off := clampf(pitch * 80.0, -hr * 0.8, hr * 0.8)
	var half := acos(clampf(off / hr, -1.0, 1.0))
	for k in 25:
		pts.append(hc + Vector2.from_angle(PI * 0.5 + lerpf(-half, half, k / 24.0) + roll) * hr)
	if pts.size() > 2:
		draw_colored_polygon(pts, Color(0.42, 0.27, 0.15))
	draw_arc(hc, hr, 0, TAU, 40, Color(1, 1, 1, 0.3), 2.0, true)
	draw_line(hc - Vector2(20, 0), hc - Vector2(6, 0), Ui.SAFFRON, 3.0)
	draw_line(hc + Vector2(6, 0), hc + Vector2(20, 0), Ui.SAFFRON, 3.0)
	draw_circle(hc, 2.5, Ui.SAFFRON)
	draw_string(f, o + Vector2(130, 100), "ALTITUDE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Ui.MUTED)
	draw_string(f, o + Vector2(130, 126), "%d m" % roundi(maxf(p.altitude(), 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Ui.TEXT)
	draw_string(f, o + Vector2(130, 148), "ABOVE GROUND", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Ui.MUTED)
	draw_string(f, o + Vector2(130, 172), "%d m" % roundi(maxf(p.agl, 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Ui.TEXT)
