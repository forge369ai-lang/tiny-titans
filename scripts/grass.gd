class_name Grass
extends MultiMeshInstance3D
## A field of swaying grass clumps around the player (same idea as the web version).

var mat: ShaderMaterial
var count := 0

static func clump() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var NB := 5
	var SEG := 3
	var n := 0
	for b in NB:
		var a := rng.randf() * TAU
		var r := rng.randf() * 0.12
		var ox := cos(a) * r
		var oz := sin(a) * r
		var h := 0.16 + rng.randf() * 0.22
		var w := 0.022 + rng.randf() * 0.014
		var lean := (rng.randf() * 0.6 + 0.2) * h
		var ld := rng.randf() * TAU
		var px := -sin(ld)
		var pz := cos(ld)
		var s0 := n
		for i in SEG + 1:
			var t := float(i) / SEG
			var y := t * h
			var ww := w * (1.0 - t * 0.92)
			var lx := cos(ld) * lean * t * t
			var lz := sin(ld) * lean * t * t
			for side in [-1.0, 1.0]:
				st.set_uv(Vector2(0, t))
				st.set_normal(Vector3(0, 1, 0))
				st.add_vertex(Vector3(ox + lx + px * ww * side, y, oz + lz + pz * ww * side))
				n += 1
			if i < SEG:
				var k := s0 + i * 2
				for q in [k, k + 1, k + 2, k + 1, k + 3, k + 2]:
					st.add_index(q)
	return st.commit()

## hsl: the world's grass colour; terrain: for the ground height.
func setup(terrain_node, n: int, hsl: Array, r: float, opts := {}) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = clump()
	mm.instance_count = n
	count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for i in n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		mm.set_instance_color(i, _hsl(fposmod(hsl[0] + rng.randf() * 0.06, 1.0), clampf(hsl[1] + rng.randf() * 0.2, 0, 1), clampf(hsl[2] + rng.randf() * 0.16, 0, 1)))
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))
	mat = ShaderMaterial.new()
	mat.shader = preload("res://scripts/grass.gdshader")
	material_override = mat
	# height map at the terrain mesh's own grid points
	var size: float = (terrain_node.radius + 170.0) * 2.0
	var segs := 200
	var img := Image.create(segs + 1, segs + 1, false, Image.FORMAT_RF)
	var step := size / segs
	var half := size / 2.0
	for iz in segs + 1:
		for ix in segs + 1:
			img.set_pixel(ix, iz, Color(terrain_node.height(-half + ix * step, -half + iz * step), 0, 0))
	mat.set_shader_parameter("hmap", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("h_size", size)
	mat.set_shader_parameter("h_segs", float(segs))
	mat.set_shader_parameter("R", r)
	mat.set_shader_parameter("bound", opts.get("bound", 1.0e6))
	mat.set_shader_parameter("inner", opts.get("inner", 0.0))
	mat.set_shader_parameter("lane", opts.get("lane", 0.0))

func set_count(n: int) -> void:
	multimesh.visible_instance_count = clampi(n, 0, count)

func follow(p: Vector3, r: float, s: float, near := 1.0) -> void:
	mat.set_shader_parameter("near_fade", near)
	mat.set_shader_parameter("center", Vector2(p.x, p.z))
	mat.set_shader_parameter("R", r)
	mat.set_shader_parameter("scale", s)

static func _hsl(h: float, s: float, l: float) -> Color:
	var q := l * (1.0 + s) if l < 0.5 else l + s - l * s
	var p := 2.0 * l - q
	return Color(_hue(p, q, h + 1.0 / 3.0), _hue(p, q, h), _hue(p, q, h - 1.0 / 3.0))

static func _hue(p: float, q: float, t: float) -> float:
	t = fposmod(t, 1.0)
	if t < 1.0 / 6.0:
		return p + (q - p) * 6.0 * t
	if t < 0.5:
		return q
	if t < 2.0 / 3.0:
		return p + (q - p) * (2.0 / 3.0 - t) * 6.0
	return p
