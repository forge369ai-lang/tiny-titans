extends Control
## The round radar in the top right: green dots are food, gold are your size, red are bigger.

var g: Node = null
var _t := 0.0

func _process(dt: float) -> void:
	_t += dt
	if _t > 0.1 and visible:
		_t = 0.0
		queue_redraw()

func _draw() -> void:
	if g == null or g.player == null:
		return
	var R := size.x * 0.5 - 3.0
	var c := size * 0.5
	draw_circle(c, R, Color(0.04, 0.1, 0.06, 0.72))
	draw_arc(c, R, 0, TAU, 48, Color(0.72, 0.95, 0.3, 0.35), 2.0, true)
	draw_arc(c, R * 0.5, 0, TAU, 32, Color(1, 1, 1, 0.08), 1.0, true)
	var p: Vector3 = g.player.position
	var s: float = g.psize
	var rng: float = 30.0 + s * 6.0
	var y: float = g.cam_yaw
	var sn := sin(y)
	var cs := cos(y)
	var list: Array = g.mobs.duplicate()
	if g.boss and is_instance_valid(g.boss):
		list.append(g.boss)
	for m in list:
		if not is_instance_valid(m) or not m.alive or not m.visible:
			continue
		var dx: float = m.position.x - p.x
		var dz: float = m.position.z - p.z
		var d := maxf(0.001, sqrt(dx * dx + dz * dz))
		var k := d / rng
		if k > 1.0 and not m.is_boss:
			continue
		k = minf(k, 1.0)
		var f := (dx * sn + dz * cs) / d * k * R
		var r := (-dx * cs + dz * sn) / d * k * R
		var col := Color("7cff6a")
		if m.is_boss or m.size > s * 1.25:
			col = Color("ff4a3a")
		elif m.size >= s * 0.8:
			col = Color("ffc83a")
		var rad := clampf(2.0 + m.size / s * 2.0, 2.0, 7.0)
		draw_circle(c + Vector2(r, -f), rad, col)
	if g.porb and is_instance_valid(g.porb):
		var o: Vector3 = g.porb.position
		var dx2 := o.x - p.x
		var dz2 := o.z - p.z
		var d2 := maxf(0.001, sqrt(dx2 * dx2 + dz2 * dz2))
		var k2 := minf(1.0, d2 / rng)
		var q := c + Vector2((-dx2 * cs + dz2 * sn) / d2 * k2 * R, -(dx2 * sn + dz2 * cs) / d2 * k2 * R)
		var pu := 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.25
		var pts := PackedVector2Array([q + Vector2(0, -7 * pu), q + Vector2(6 * pu, 0), q + Vector2(0, 7 * pu), q + Vector2(-6 * pu, 0)])
		draw_colored_polygon(pts, Color("c08aff"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(4.5, 5), c + Vector2(-4.5, 5)]), Color.WHITE)
