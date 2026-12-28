// Repaints a creature part in a new colour but keeps the painted detail (scales, spots, shading).
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float amount = 1.0;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform bool has_normal = false;
uniform float normal_scale = 1.0;
uniform float roughness = 0.7;

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	vec3 avg = textureLod(albedo_tex, UV, 5.0).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float la = max(dot(avg, vec3(0.3, 0.59, 0.11)), 0.03);
	vec3 rc = tint.rgb * clamp(l / la, 0.45, 1.7);
	ALBEDO = mix(c, rc, amount);
	ROUGHNESS = roughness;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
	}
}
