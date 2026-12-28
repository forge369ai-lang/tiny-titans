## Puts every creature side by side at the same game size and saves a picture (/tmp/tt_lineup.png).
extends SceneTree

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.75, 0.85, 0.9)
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	root.add_child(sun)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	floor.mesh = pm
	root.add_child(floor)
	var x := 0.0
	var i := 0
	for sp in Data.ORDER:
		var c := Creature.new()
		root.add_child(c)
		c.build(sp)
		c.set_game_size(1.0)
		c.position = Vector3((i % 10) * 1.25 - 5.6, 0, -(i / 10) * 2.2)
		c.rotation.y = PI * 0.5
		var lb := Label3D.new()
		lb.text = sp
		lb.font_size = 14
		lb.position = c.position + Vector3(0, 0.01, 0.55)
		lb.rotation_degrees.x = -60
		root.add_child(lb)
		i += 1
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 4.2, 4.5), Vector3(0, 0, -1.4))
	cam.fov = 60
	for f in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png("/tmp/tt_lineup.png")
	quit()
