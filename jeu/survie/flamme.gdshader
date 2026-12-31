shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Une flamme : du bruit qui monte, plus fin et plus déchiré vers le haut.
uniform float champ = 0.0;                 // l'angle de vue des bras, pour la torche qu'on tient (0 : dans le monde)
uniform float force = 1.0;
varying float graine;

float alea(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(alea(i), alea(i + vec2(1.0, 0.0)), f.x), mix(alea(i + vec2(0.0, 1.0)), alea(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	graine = COLOR.r * 17.0 + fract(dot(MODEL_MATRIX[3].xz, vec2(3.1, 7.7))) * 9.0;
	if (champ > 0.0 && PROJECTION_MATRIX[3][3] == 0.0) {
		float f = 1.0 / tan(radians(champ) * 0.5);
		PROJECTION_MATRIX[0][0] = PROJECTION_MATRIX[0][0] / abs(PROJECTION_MATRIX[1][1]) * f;
		PROJECTION_MATRIX[1][1] = sign(PROJECTION_MATRIX[1][1]) * f;
	}
	VERTEX.x += sin(TIME * 3.1 + graine) * 0.10 * UV.y * UV.y;
}

void fragment() {
	vec2 p = UV;
	float t = TIME * 1.55 + graine;
	float n = bruit(vec2(p.x * 4.0 + graine, p.y * 3.2 - t * 1.6)) * 0.6 + bruit(vec2(p.x * 9.0, p.y * 7.0 - t * 2.9)) * 0.4;
	float x = abs(p.x - 0.5 + (n - 0.5) * 0.34 * p.y) * 2.0;
	float large = mix(0.80, 0.10, pow(p.y, 0.75)) * smoothstep(-0.05, 0.14, p.y);
	float f = smoothstep(large, large * 0.25, x) * smoothstep(1.0, 0.45, p.y + (n - 0.35) * 0.75);
	vec3 c = mix(vec3(1.0, 0.20, 0.02), vec3(1.0, 0.62, 0.16), smoothstep(0.15, 0.75, f));
	c = mix(c, vec3(1.0, 0.90, 0.55), smoothstep(0.70, 1.0, f) * (1.0 - p.y));
	ALBEDO = c * f * 1.9 * force;
	// vue par la tranche, une carte s'efface
	ALBEDO *= smoothstep(0.05, 0.45, abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW)));
}
