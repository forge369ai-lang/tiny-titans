// A rounded card with a soft two-colour gradient and an optional border, for menu cards.
shader_type canvas_item;
uniform vec4 c1 : source_color = vec4(0.2, 0.4, 0.25, 1.0);
uniform vec4 c2 : source_color = vec4(0.05, 0.12, 0.08, 1.0);
uniform vec4 edge : source_color = vec4(1.0, 1.0, 1.0, 0.12);
uniform float edge_w = 2.0;
uniform float radius = 24.0;
uniform vec2 size = vec2(200.0, 100.0);
uniform float angle = 0.6;     // direction of the gradient
uniform vec4 glow : source_color = vec4(1.0, 1.0, 1.0, 0.0);   // soft light in the top-left corner

float rbox(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * size;
	float d = rbox(p - size * 0.5, size * 0.5, radius);
	float a = 1.0 - smoothstep(-1.0, 0.5, d);
	vec2 dir = vec2(cos(angle), sin(angle));
	float t = clamp(dot(UV - 0.5, dir) + 0.5, 0.0, 1.0);
	vec4 c = mix(c1, c2, t);
	float g = 1.0 - smoothstep(0.0, 0.75, length(UV - vec2(0.15, 0.1)));
	c.rgb += glow.rgb * glow.a * g;
	float e = 1.0 - smoothstep(edge_w - 0.5, edge_w + 0.5, -d);
	c = mix(c, vec4(edge.rgb, 1.0), edge.a * e);
	COLOR = vec4(c.rgb, c.a * a);
}
