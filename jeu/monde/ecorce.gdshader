shader_type spatial;
#include "res://monde/vent.gdshaderinc"
// Écorce : photo + relief, mousse qui pousse au pied, sur le dessus et du côté à l'ombre.
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float force_mousse = 0.5;
uniform float haut_mousse = 2.5;
uniform vec3 teinte_mousse : source_color = vec3(0.40, 0.50, 0.22);
uniform vec3 bois_nu : source_color = vec3(0.62, 0.47, 0.32);
instance uniform float graine = 0.0;   // chaque arbre a ses propres taches
varying vec3 pos;
varying vec3 nor;

float al(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float br(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(al(i), al(i + vec3(1,0,0)), f.x), mix(al(i + vec3(0,1,0)), al(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(al(i + vec3(0,0,1)), al(i + vec3(1,0,1)), f.x), mix(al(i + vec3(0,1,1)), al(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	// Tout est calculé dans le repère de l'arbre : l'écorce suivra le tronc quand il tombera.
	pos = VERTEX + vec3(graine * 37.0, 0.0, graine * 53.0);
	nor = NORMAL;
	VERTEX += vent_dans_l_arbre(VERTEX, MODEL_MATRIX, graine, TIME);
}

void fragment() {
	vec3 c = texture(couleur, UV).rgb;
	vec3 n = texture(relief, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	float grand = br(pos * vec3(1.6, 0.5, 1.6)) * 0.6 + br(pos * vec3(5.0, 1.7, 5.0)) * 0.4;
	c *= mix(0.72, 1.28, grand) * 1.30;
	float cassure = COLOR.g;
	c = mix(c, bois_nu * mix(0.7, 1.15, br(pos * vec3(60.0, 6.0, 60.0))), cassure);
	// mousse
	float b = br(pos * 3.2) * 0.55 + br(pos * 9.0) * 0.30 + br(pos * 27.0) * 0.15;
	vec3 nm = normalize(nor);
	float bas = 1.0 - smoothstep(haut_mousse * 0.15, haut_mousse, pos.y);
	float dessus = smoothstep(0.15, 0.85, nm.y);
	float nord = 0.5 + 0.5 * dot(normalize(nm.xz + 0.0001), vec2(-0.55, 0.83));
	float m = bas * (0.55 + 0.55 * nord) + dessus * 0.75 * (1.0 - smoothstep(haut_mousse, haut_mousse * 4.0, pos.y)) + nord * 0.12;
	m = smoothstep(0.52, 0.74, m * force_mousse * 1.35 + (b - 0.5) * 0.95 - (1.0 - o.b) * 0.10) * (1.0 - cassure);
	vec3 w = pow(abs(nor), vec3(4.0)); w /= w.x + w.y + w.z;
	vec3 q = pos * 1.5;
	vec3 mc = texture(mousse, q.zy).rgb * w.x + texture(mousse, q.xz).rgb * w.y + texture(mousse, q.xy).rgb * w.z;
	mc = mc * teinte_mousse * mix(0.55, 1.6, br(pos * 14.0) * 0.6 + br(pos * 45.0) * 0.4);
	float ao = COLOR.r * mix(0.55, 1.0, o.b);
	ALBEDO = mix(c, mc, m * 0.96) * mix(1.0, COLOR.r, 0.35);
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), m * 0.55);
	NORMAL_MAP_DEPTH = 1.25;
	ROUGHNESS = mix(clamp(o.g * 1.0, 0.55, 1.0), 0.97, m);
	SPECULAR = mix(0.32, 0.18, m);
	AO = ao;
	AO_LIGHT_AFFECT = 0.30;
}
