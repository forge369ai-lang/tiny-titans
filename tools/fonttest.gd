extends SceneTree
func _init():
	_go.call_deferred()
func _go():
	var c := ColorRect.new()
	c.color = Color(0.1,0.2,0.15)
	c.size = Vector2(900, 300)
	get_root().add_child(c)
	var f: FontFile = load("res://assets/fonts/nunito900.woff2")
	var e: FontFile = load("res://assets/fonts/emoji.woff2")
	f.fallbacks = [e]
	var l := Label.new()
	l.text = "A⤴️B⤴C🫥D🛡️E🛡F👁️G👁H🪂I🕸️J🕸K🕳️L🕳M🧗N🦉O🦘"
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", 40)
	l.position = Vector2(20, 20)
	get_root().add_child(l)
	var b: FontFile = load("res://assets/fonts/bungee.woff2")
	var l2 := Label.new()
	l2.text = "🔒 🎒 🎁 🏆 🎨 ⚙️ ⚙ ⭐ ☆ 🥚 🪶 💎 🔰 🍃 🧶"
	l2.add_theme_font_override("font", b)
	l2.add_theme_font_size_override("font_size", 60)
	l2.position = Vector2(20, 120)
	get_root().add_child(l2)
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png("/tmp/tt_font.png")
	quit()
