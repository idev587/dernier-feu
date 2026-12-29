shader_type spatial;
// Le sol : de la mousse et de la terre photographiées, mélangées pour que ça ne se répète pas à l'œil.

uniform sampler2D mousse_couleur : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mousse_relief : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terre_couleur : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terre_relief : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 monde;

float alea(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(alea(i), alea(i + vec2(1.0, 0.0)), f.x);
	float b = mix(alea(i + vec2(0.0, 1.0)), alea(i + vec2(1.0, 1.0)), f.x);
	return mix(a, b, f.y);
}

float taches(vec2 p) {
	return bruit(p) * 0.55 + bruit(p * 2.3 + 7.1) * 0.28 + bruit(p * 5.1 + 3.7) * 0.17;
}

// Lit une texture deux fois (tournée et décalée) et mélange : les répétitions disparaissent.
void lis(sampler2D couleur, sampler2D relief, vec2 p, float m, out vec4 c, out vec3 n, out float r) {
	mat2 t = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819));
	vec2 q = t * p * 0.83 + 0.37;
	vec4 c1 = texture(couleur, p);
	vec4 c2 = texture(couleur, q);
	vec4 r1 = texture(relief, p);
	vec4 r2 = texture(relief, q);
	float k = smoothstep(0.35, 0.65, m + (c2.a - c1.a) * 0.35);
	vec3 n1 = r1.xyz * 2.0 - 1.0;
	vec3 n2 = r2.xyz * 2.0 - 1.0;
	n2.xy = vec2(dot(n2.xy, vec2(0.819, -0.574)), dot(n2.xy, vec2(0.574, 0.819)));
	c = mix(c1, c2, k);
	n = mix(n1, n2, k);
	r = mix(r1.a, r2.a, k);
}

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = monde.xz;
	float loin = length(monde - CAMERA_POSITION_WORLD);

	float grand = taches(p * 0.045);
	float moyen = taches(p * 0.31 + 40.0);
	float choix = bruit(p * 0.55 + 90.0);

	vec4 c1;
	vec3 n1;
	float r1;
	lis(mousse_couleur, mousse_relief, p / 2.6, choix, c1, n1, r1);
	vec4 c2;
	vec3 n2;
	float r2;
	lis(terre_couleur, terre_relief, p / 1.9, choix, c2, n2, r2);

	// La mousse est un peu trop verte sur la photo : on la calme.
	vec3 vert = c1.rgb;
	float gris = dot(vert, vec3(0.30, 0.59, 0.11));
	vert = mix(vec3(gris), vert, 0.72) * vec3(0.74, 0.73, 0.70);
	vert *= mix(vec3(1.10, 1.02, 0.86), vec3(0.86, 0.95, 0.92), taches(p * 0.12 + 11.0));
	vec3 brun = c2.rgb * vec3(1.00, 0.97, 0.86);

	float terre = smoothstep(0.44, 0.74, grand * 0.52 + moyen * 0.40 + taches(p * 1.9 + 5.0) * 0.20 - 0.04);
	float m = smoothstep(0.25, 0.75, terre + (c2.a - c1.a) * 0.55);

	ALBEDO = mix(vert, brun, m) * (0.66 + 0.30 * grand);
	vec3 n = normalize(mix(n1, n2, m));
	n.xy *= mix(1.0, 0.45, smoothstep(4.0, 30.0, loin));
	NORMAL_MAP = vec3(n.xy * vec2(1.0, 1.0) * 0.5 + 0.5, 1.0);
	ROUGHNESS = clamp(mix(r1, r2, m) * 0.35 + 0.62, 0.0, 1.0);
	SPECULAR = 0.35;
	AO = mix(1.0, clamp(0.55 + mix(c1.a, c2.a, m) * 0.6, 0.0, 1.0), 0.8);
	AO_LIGHT_AFFECT = 0.25;
}
