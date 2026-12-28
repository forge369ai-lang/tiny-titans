## The ground: a big rolling meadow with a raised rim, plus the height lookup everything walks on.
class_name Terrain
extends MeshInstance3D

var radius := 360.0
var noise := FastNoiseLite.new()

func _init(r: float = 360.0) -> void:
	radius = r
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = 7
	noise.frequency = 0.0045
	noise.fractal_octaves = 3

var calm := 1.0   # arenas use a flatter floor

func height(x: float, z: float) -> float:
	var h := noise.get_noise_2d(x, z) * 7.0 * calm
	var d := Vector2(x, z).length()
	# gentle bowl near the middle so the start area is flat, hills further out, a rim at the edge
	h *= clampf(d / 40.0, 0.25, 1.0)
	# a rim of hills past the edge, so the world feels closed in instead of ending
	h += smoothstep(radius - 25.0, radius + 110.0, d) * 70.0
	if d > radius:
		h += noise.get_noise_2d(x * 2.3 + 50.0, z * 2.3) * minf(1.0, (d - radius) / 60.0) * 18.0
	return h

func build(tex: Texture2D, tint := Color(0.62, 0.72, 0.52)) -> void:
	var size := (radius + 170.0) * 2.0
	var segs := 200
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := size / segs
	var half := size / 2.0
	for iz in segs + 1:
		for ix in segs + 1:
			var x := -half + ix * step
			var z := -half + iz * step
			var y := height(x, z)
			var shade := 0.85 + noise.get_noise_2d(x * 3.1 + 100.0, z * 3.1) * 0.25
			st.set_color(Color(shade, shade * 1.02, shade * 0.95))
			st.set_uv(Vector2(x, z) / 9.0)
			st.add_vertex(Vector3(x, y, z))
	for iz in segs:
		for ix in segs:
			var a := iz * (segs + 1) + ix
			var b := a + 1
			var c := a + segs + 1
			var d := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	st.generate_normals()
	mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = tint
	mat.roughness = 0.95
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
