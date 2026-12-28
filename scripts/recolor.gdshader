// Repaints a creature part in a new colour but keeps the painted detail (scales, spots, shading),
// and can lay a pattern (spots, speckles, tiger stripes, patches) over the body.
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float amount = 1.0;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform bool has_normal = false;
uniform float normal_scale = 1.0;
uniform float roughness = 0.7;
uniform int pat_mode = 0;          // 0 none, 1 spots, 2 speckles, 3 tiger, 4 patches
uniform vec4 pat_col : source_color = vec4(0.3, 0.2, 0.1, 1.0);
uniform float pat_size = 1.0;
uniform float seed = 1.0;
uniform vec4 glow_col : source_color = vec4(0.0);

vec2 h2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p + seed * 0.37) * 43758.5453);
}
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) { s += vn(p) * a; p = p * 2.03 + vec2(3.1, 1.7); a *= 0.5; }
	return s;
}
// distance to the nearest random dot, and that dot's own random value
vec2 cell(vec2 p) {
	vec2 i = floor(p);
	float best = 9.0;
	float val = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 r = h2(c);
			float d = length(p - c - r * 0.8 - 0.1);
			if (d < best) { best = d; val = h1(c + 7.0); }
		}
	}
	return vec2(best, val);
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	vec3 avg = textureLod(albedo_tex, UV, 5.0).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float la = max(dot(avg, vec3(0.3, 0.59, 0.11)), 0.03);
	float shade = clamp(l / la, 0.45, 1.7);
	vec3 col = mix(c, tint.rgb * shade, amount);
	if (pat_mode > 0) {
		vec2 uv = UV / max(pat_size, 0.3);
		float m = 0.0;
		if (pat_mode == 1) {
			vec2 k = cell(uv * 12.0);
			float r = 0.16 + k.y * 0.16;
			m = (1.0 - smoothstep(r - 0.03, r + 0.03, k.x)) * step(0.25, k.y);
		} else if (pat_mode == 2) {
			vec2 k = cell(uv * 38.0);
			float r = 0.12 + k.y * 0.12;
			m = (1.0 - smoothstep(r - 0.04, r + 0.04, k.x)) * step(0.35, k.y);
		} else if (pat_mode == 3) {
			float w = sin((uv.x + fbm(uv * 5.0) * 0.35) * 70.0);
			m = smoothstep(0.35, 0.6, w) * smoothstep(0.25, 0.55, fbm(uv * 9.0 + 3.0) + 0.2);
		} else if (pat_mode == 4) {
			m = smoothstep(0.52, 0.58, fbm(uv * 5.0));
		}
		col = mix(col, pat_col.rgb * shade, m * 0.92);
	}
	ALBEDO = col;
	EMISSION = glow_col.rgb * col * 0.6;
	ROUGHNESS = roughness;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
	}
}
