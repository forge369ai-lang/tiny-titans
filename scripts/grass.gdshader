shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

// Grass that always surrounds the player. Each clump keeps its place in the world
// and wraps round when it falls behind, all on the GPU.
uniform vec2 center = vec2(0.0);
uniform float R = 16.0;          // patch radius
uniform float scale = 1.0;       // grows with the creature
uniform float bound = 1000.0;    // no grass past here (world edge)
uniform float inner = 0.0;       // no grass inside here (arena middle)
uniform float lane = 0.0;        // runner: no grass where |x| < lane
uniform sampler2D hmap : filter_linear, repeat_disable;
uniform float h_size = 1000.0;   // the area the height map covers
uniform float h_segs = 200.0;
uniform float wind = 0.5;
uniform float near_fade = 1.0;   // blades this close to the camera shrink away (no giant blades in your face)

varying float tipv;

void vertex() {
	float T = R * 2.0;
	vec2 off = INSTANCE_CUSTOM.xy * T;
	vec2 p = center + mod(off - center, vec2(T)) - R;
	float sc = (0.6 + INSTANCE_CUSTOM.z * 0.8) * scale;
	float gd = length(p - center) / R;
	sc *= 1.0 - smoothstep(0.72, 1.0, gd);
	float d0 = length(p);
	sc *= step(d0, bound) * step(inner, d0) * step(lane, abs(p.x));
	float cd = length(p - CAMERA_POSITION_WORLD.xz);
	sc *= smoothstep(near_fade * 0.5, near_fade, cd);
	float a = INSTANCE_CUSTOM.w * 6.2832;
	float ca = cos(a);
	float sa = sin(a);
	vec3 v = VERTEX;
	v = vec3(v.x * ca - v.z * sa, v.y, v.x * sa + v.z * ca);
	v *= vec3(sc, sc * (0.8 + 0.4 * INSTANCE_CUSTOM.z), sc);
	float hh = max(0.0, VERTEX.y);
	float sw = sin(TIME * 1.6 + p.x * 0.45 + p.y * 0.31) * 0.6 + sin(TIME * 2.7 + p.x * 1.3 - p.y * 0.7) * 0.25 + sin(TIME * 0.6 + p.y * 0.09) * 0.4;
	v.x += sw * hh * hh * wind * sc * 2.0;
	v.z += sw * hh * hh * wind * 0.55 * sc * 2.0;
	vec2 uv = ((p + h_size * 0.5) / h_size * h_segs + 0.5) / (h_segs + 1.0);
	float y = texture(hmap, uv).r - 0.03;
	vec3 wp = vec3(p.x, y, p.y) + v;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	NORMAL = normalize(vec3(NORMAL.x * 0.3, 1.0, NORMAL.z * 0.3));
	tipv = UV.y;
}

void fragment() {
	vec3 base = vec3(0.184, 0.29, 0.11);
	vec3 tip = vec3(0.725, 0.78, 0.416);
	vec3 c = mix(base, tip, pow(tipv, 0.8)) * COLOR.rgb * 1.15;
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
