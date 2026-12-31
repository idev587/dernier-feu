shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, shadows_disabled, ambient_light_disabled, unshaded;
#include "res://monde/carte/carte.gdshaderinc"
#include "res://monde/ciel/air.gdshaderinc"
// La cascade : des milliers de filets d'eau qui se séparent en tombant, avec des trous entre eux.
// UV.x : en travers (0 à 1), UV.y : mètres parcourus depuis le haut.
uniform sampler2D ecume : filter_linear_mipmap, repeat_enable;
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable;
uniform sampler2D fond : hint_depth_texture, repeat_disable, filter_nearest;
uniform float hauteur_chute = 17.0;
uniform float decale = 0.0;
varying vec3 monde;

float des(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(des(i), des(i + vec2(1.0, 0.0)), f.x), mix(des(i + vec2(0.0, 1.0)), des(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	float bas = UV.y / hauteur_chute;
	VERTEX += NORMAL * (sin(TIME * 3.1 + UV.x * 9.0 + UV.y * 0.7 + decale) * 0.10 + sin(TIME * 5.3 + UV.x * 17.0 - UV.y) * 0.05) * bas;
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float bas = clamp(UV.y / hauteur_chute, 0.0, 1.0);
	// l'eau accélère en tombant : les filets s'étirent vers le bas
	float t = sqrt(max(UV.y, 0.0) + 0.5) * 2.2 - TIME * 2.6;
	float x = UV.x + decale * 3.0 + (bruit(vec2(UV.x * 5.0 + decale * 9.0, t * 0.16)) - 0.5) * 0.10 * bas;
	float gros = bruit(vec2(x * 9.0, t * 0.22));
	float moyen = bruit(vec2(x * 27.0 + 7.0, t * 0.50));
	float fin = bruit(vec2(x * 74.0 + 3.0, t * 1.05));
	float brin = bruit(vec2(x * 190.0, t * 1.9));
	float filets = gros * 0.36 + moyen * 0.30 + fin * 0.22 + brin * 0.12;
	float bord = min(UV.x, 1.0 - UV.x) * 2.0 + (moyen - 0.5) * 0.34 + (fin - 0.5) * 0.18;
	float dense = smoothstep(0.34, 0.66, filets) ;
	float pale = smoothstep(0.42, 0.74, moyen * 0.45 + fin * 0.35 + brin * 0.20 + bas * 0.10);
	float soleil_ici = textureLod(carte_lumiere, sur_la_carte(monde.xz), 2.0).r;
	vec3 lumiere = mix(vec3(0.34, 0.40, 0.48), vec3(1.0, 0.97, 0.90), soleil_ici) * clarte_du_jour();
	ALBEDO = mix(vec3(0.20, 0.30, 0.33), vec3(0.80, 0.85, 0.87), pale) * lumiere;
	float z = texture(fond, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float doux = z <= 0.0 ? 1.0 : clamp((VERTEX.z - v.z / v.w) / 0.5, 0.0, 1.0);
	ALPHA = smoothstep(0.04, 0.34, bord) * mix(0.30, 0.90, dense) * mix(1.0, 0.86, bas) * doux * smoothstep(0.0, 0.5, UV.y);
}
