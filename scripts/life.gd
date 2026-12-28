class_name Life
extends Node3D
## Little bits of life around the player: butterflies and floating light motes (like the web version).

var flies: Array = []      # [node, wing_l, wing_r, phase, centre_offset, radius, speed, height]
var motes: GPUParticles3D
var rng := RandomNumberGenerator.new()
var terrain_node = null

func setup(t, n_flies: int, cols: Array) -> void:
	terrain_node = t
	rng.seed = 99
	var wing := QuadMesh.new()
	wing.size = Vector2(0.12, 0.1)
	wing.center_offset = Vector3(0.06, 0, 0)
	for i in n_flies:
		var root := Node3D.new()
		add_child(root)
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[i % cols.size()]
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var wl := MeshInstance3D.new()
		wl.mesh = wing
		wl.material_override = m
		wl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var wr := wl.duplicate()
		wr.scale = Vector3(-1, 1, 1)
		root.add_child(wl)
		root.add_child(wr)
		flies.append([root, wl, wr, rng.randf() * TAU, Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 10)), rng.randf_range(2.0, 5.0), rng.randf_range(0.3, 0.6) * (1 if rng.randf() < 0.5 else -1), rng.randf_range(0.5, 1.4)])
	# motes: soft glowing dots drifting in the air
	motes = GPUParticles3D.new()
	motes.amount = 40
	motes.lifetime = 6.0
	motes.preprocess = 6.0
	motes.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14, 2.5, 14)
	pm.gravity = Vector3(0, 0.05, 0)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.25
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	var cr := Curve.new()
	cr.add_point(Vector2(0, 0))
	cr.add_point(Vector2(0.2, 1))
	cr.add_point(Vector2(0.8, 1))
	cr.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = cr
	pm.scale_curve = ct
	motes.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 0.75, 1))
	gr.set_color(1, Color(1, 1, 0.6, 0))
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	qm.albedo_texture = gt
	q.material = qm
	motes.draw_pass_1 = q
	motes.visibility_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 10, 40))
	add_child(motes)

func follow(p: Vector3, s: float, t: float) -> void:
	var k := clampf(0.6 + s * 0.12, 0.6, 3.0)
	motes.global_position = p + Vector3(0, 1.5 * k, 0)
	motes.scale = Vector3.ONE * k
	for f in flies:
		var root: Node3D = f[0]
		var c: Vector2 = f[4] * k
		var a: float = f[3] + t * f[6]
		var r: float = f[5] * k
		var x := p.x + c.x + cos(a) * r
		var z := p.z + c.y + sin(a * 1.3) * r
		var y: float = (terrain_node.height(x, z) if terrain_node else 0.0) + f[7] * k + sin(t * 2.0 + f[3]) * 0.2 * k
		var np := Vector3(x, y, z)
		var dir := np - root.global_position
		root.global_position = np
		if dir.length() > 0.001:
			root.rotation.y = atan2(dir.x, dir.z)
		root.scale = Vector3.ONE * k
		var flap := sin(t * 18.0 + f[3]) * 1.1
		(f[1] as Node3D).rotation = Vector3(0, 0, flap)
		(f[2] as Node3D).rotation = Vector3(0, 0, -flap)
