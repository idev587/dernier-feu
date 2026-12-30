shader_type spatial;
#include "res://monde/carte/carte.gdshaderinc"
// Rocher : photos de pierre projetées sur trois côtés, relief sculpté, arêtes claires, creux sombres, lichen et mousse.
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D masques : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D pierre_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pierre_a_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pierre_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pierre_b_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 teinte : source_color = vec3(0.62, 0.60, 0.56);
uniform vec3 teinte2 : source_color = vec3(0.70, 0.62, 0.50);
uniform vec3 teinte_mousse : source_color = vec3(0.44, 0.55, 0.22);
uniform float strates = 0.0;       // 0 = granit, 1 = pierre en couches
uniform float echelle = 0.85;
uniform float lichen = 0.5;
uniform float varie = 0.0;         // galets : chacun sa couleur
varying vec3 pl;
varying vec3 nl;
varying flat vec2 ici;                  // neige et soleil à cet endroit de l'île

float al(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float br(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(al(i), al(i + vec3(1,0,0)), f.x), mix(al(i + vec3(0,1,0)), al(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(al(i + vec3(0,0,1)), al(i + vec3(1,0,1)), f.x), mix(al(i + vec3(0,1,1)), al(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec3 trois(sampler2D t, vec3 p, vec3 w) { return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z; }
vec3 trois_n(sampler2D t, vec3 p, vec3 w, vec3 n) {
	vec2 a = texture(t, p.zy).rg * 2.0 - 1.0; vec2 b = texture(t, p.xz).rg * 2.0 - 1.0; vec2 c = texture(t, p.xy).rg * 2.0 - 1.0;
	return vec3(0.0, -a.y, a.x) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c.x, -c.y, 0.0) * w.z;
}
void vertex() {
	pl = VERTEX;
	nl = NORMAL;
	ici = textureLod(carte_lumiere, sur_la_carte(MODEL_MATRIX[3].xz), 0.0).ar;
}
void fragment() {
	vec3 nm = vec3(texture(relief, UV).rg * 2.0 - 1.0, 0.0);
	nm.z = sqrt(max(1.0 - dot(nm.xy, nm.xy), 0.0));
	vec3 mq = texture(masques, UV).rgb;
	vec3 nv = normalize(normalize(TANGENT) * nm.x + normalize(BINORMAL) * nm.y + normalize(NORMAL) * nm.z);
	mat3 vers_vue = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
	vec3 no = normalize(transpose(vers_vue) * nv);
	vec3 w = pow(abs(no), vec3(5.0)); w /= w.x + w.y + w.z;
	vec3 p = pl / echelle;
	float g1 = br(pl * 0.9 + 5.0); float g2 = br(pl * 3.7); float g3 = br(pl * 13.0);
	vec3 c = trois(pierre_a, p, w);
	if (strates > 0.0) c = mix(c, trois(pierre_b, p * 0.8, w), strates);
	vec3 t = mix(teinte, teinte2, smoothstep(0.30, 0.75, g1 * 0.6 + g2 * 0.4));
	t = mix(t, mix(vec3(0.33, 0.35, 0.38), mix(vec3(0.74, 0.66, 0.54), vec3(0.62, 0.42, 0.34), step(0.72, COLOR.r)), smoothstep(0.25, 0.6, COLOR.r)), varie) * mix(1.0, mix(0.75, 1.25, COLOR.g), varie);
	c *= t * 1.30;
	c *= mix(0.84, 1.14, g2);
	// arêtes usées plus claires, creux plus sombres
	float ar = (mq.g - 0.5) * 2.0;
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.32, 1.28, 1.20) + 0.045, clamp(ar * 1.5, 0.0, 1.0) * 0.62);
	c *= 1.0 - clamp(-ar * 1.7, 0.0, 1.0) * 0.55;
	// lichen : taches pâles
	float l = smoothstep(0.60, 0.70, br(pl * 5.0 + 9.0) * 0.55 + br(pl * 17.0) * 0.30 + br(pl * 48.0) * 0.15) * lichen;
	c = mix(c, mix(vec3(0.50, 0.52, 0.42), vec3(0.60, 0.50, 0.20), step(0.62, br(pl * 2.3 + 40.0))) * mix(0.75, 1.15, br(pl * 90.0)), l * 0.62);
	// terre au pied
	float pied = 1.0 - smoothstep(0.0, 0.22, pl.y + (g3 - 0.5) * 0.14);
	c *= mix(vec3(1.0), vec3(0.62, 0.55, 0.44), pied * 0.75);
	vec3 dn = trois_n(pierre_a_n, p, w, no);
	if (strates > 0.0) dn = mix(dn, trois_n(pierre_b_n, p * 0.8, w, no), strates);
	float m = smoothstep(0.25, 0.75, mq.b + (g3 - 0.5) * 0.35 * step(0.02, mq.b) * step(mq.b, 0.98));
	vec3 pm = pl * 1.9;
	vec3 mc = trois(mousse, pm, w) * teinte_mousse * mix(0.60, 1.60, br(pl * 15.0) * 0.6 + br(pl * 50.0) * 0.4) * mix(0.85, 1.25, g1);
	vec3 dm = trois_n(mousse_n, pm, w, no);
	no = normalize(no + mix(dn * 0.75, dm * 0.95, m));
	NORMAL = normalize(vers_vue * no);
	float ao = mq.r;
	float blanc = neige_posee(ici.x, no.y, g3 * 0.6 + g2 * 0.4);
	ALBEDO = mix(mix(c, mc, m), BLANC_NEIGE, blanc) * mix(0.62, 1.0, ao) * mix(0.42, 1.0, ici.y);
	BACKLIGHT = mc * m * 0.12 * (1.0 - blanc);
	ROUGHNESS = mix(0.86, 0.98, m);
	SPECULAR = mix(0.30, 0.12, m);
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
}
