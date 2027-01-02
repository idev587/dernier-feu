shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;
// Le passage d'un portail : un voile de lumière qui tourne lentement sur lui-même.
uniform float force = 1.0;

float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + (1.0 - r) * 3.2 - TIME * 0.35;
	vec2 q = vec2(cos(a), sin(a)) * r * 3.0;
	float n = bruit(q + TIME * 0.20) * 0.6 + bruit(q * 2.7 - TIME * 0.35) * 0.3 + bruit(q * 6.0 + 9.0) * 0.1;
	float bord = smoothstep(0.55, 1.0, r);
	ALBEDO = mix(vec3(0.05, 0.16, 0.34), vec3(0.45, 0.85, 1.35), n * 0.8 + bord * 0.5) * force;
	ALPHA = (0.42 + 0.45 * n + 0.3 * bord) * (1.0 - smoothstep(0.97, 1.0, r)) * clamp(force, 0.0, 1.0);
}
