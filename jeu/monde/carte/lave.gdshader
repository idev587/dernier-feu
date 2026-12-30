shader_type spatial;
render_mode diffuse_burley;
// Le lac de lave : une croûte noire qui dérive lentement, et le feu dans ses fissures.
global uniform vec3 oeil;
varying vec3 monde;

float des(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(des(i), des(i + vec2(1.0, 0.0)), f.x), mix(des(i + vec2(0.0, 1.0)), des(i + vec2(1.0)), f.x), f.y);
}
// distance au bord de la plaque la plus proche
float fissure(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 8.0;
	float b = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(des(i + g), des(i + g + 31.0));
		float d = length(g + 0.5 + 0.38 * sin(t + 6.283 * o) - f);
		if (d < a) { b = a; a = d; } else if (d < b) b = d;
	}
	return b - a;
}

void vertex() { monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = monde.xz + vec2(TIME * 0.10, TIME * 0.06);
	p += (vec2(bruit(p * 0.35), bruit(p * 0.35 + 9.0)) - 0.5) * 3.2;
	float f = min(fissure(p * 0.17, TIME * 0.05), fissure(p * 0.55, TIME * 0.09) * 1.3);
	float bouillon = smoothstep(0.66, 0.90, bruit(p * 0.16 - TIME * 0.03));       // par endroits la croûte a fondu
	float feu = max(1.0 - smoothstep(0.0, 0.13, f), bouillon * (0.6 + 0.4 * bruit(p * 1.8 + TIME * 0.4)));
	feu *= 0.75 + 0.35 * bruit(p * 0.8 - TIME * 0.25);
	vec3 c = mix(vec3(0.60, 0.030, 0.0), vec3(1.0, 0.27, 0.02), smoothstep(0.45, 1.05, feu));
	ALBEDO = vec3(0.028, 0.022, 0.020) * mix(0.6, 1.5, bruit(p * 3.0));
	EMISSION = c * feu * feu * 4.2;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
