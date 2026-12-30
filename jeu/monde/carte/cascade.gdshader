shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, shadows_disabled, ambient_light_disabled, unshaded;
#include "res://monde/carte/carte.gdshaderinc"
// La cascade : de longs filets d'eau blanche qui tombent. UV.x : en travers (0 à 1), UV.y : mètres parcourus depuis le haut.
uniform sampler2D ecume : filter_linear_mipmap, repeat_enable;
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable;
uniform sampler2D fond : hint_depth_texture, repeat_disable, filter_nearest;
uniform float hauteur_chute = 17.0;
uniform float decale = 0.0;
varying vec3 monde;

void vertex() {
	float bas = UV.y / hauteur_chute;
	VERTEX += NORMAL * (sin(TIME * 3.1 + UV.x * 9.0 + UV.y * 0.7 + decale) * 0.10 + sin(TIME * 5.3 + UV.x * 17.0 - UV.y) * 0.05) * bas;
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float bas = clamp(UV.y / hauteur_chute, 0.0, 1.0);
	// l'eau accélère en tombant : les filets s'étirent vers le bas
	float chemin = sqrt(max(UV.y, 0.0) + 0.6) * 2.4;
	vec2 u = vec2(UV.x * 1.7 + decale, chemin * 0.42 - TIME * 0.95);
	float f1 = texture(ecume, u * vec2(1.0, 0.36)).r;
	float f2 = texture(ecume, u * vec2(2.3, 0.62) + 0.37 - vec2(0.0, TIME * 0.35)).r;
	float f3 = texture(vagues, vec2(UV.x * 5.0 + decale, chemin * 0.30 - TIME * 0.8)).a;
	float filets = f1 * 0.55 + f2 * 0.45 + (f3 - 0.5) * 0.35;
	float bords = smoothstep(0.0, 0.16, UV.x + (f2 - 0.5) * 0.12) * (1.0 - smoothstep(0.84, 1.0, UV.x + (f1 - 0.5) * 0.12));
	float dense = smoothstep(0.12, 0.62, filets + bas * 0.16);
	vec3 bleu = vec3(0.23, 0.40, 0.44);
	vec3 blanc = vec3(0.86, 0.91, 0.94);
	float lumiere = mix(0.50, 1.0, texture(carte_lumiere, sur_la_carte(monde.xz)).r);
	ALBEDO = mix(bleu, blanc, clamp(dense * 0.85 + bas * 0.25, 0.0, 1.0)) * lumiere;
	float z = texture(fond, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float doux = z <= 0.0 ? 1.0 : clamp((VERTEX.z - v.z / v.w) / 0.35, 0.0, 1.0);
	ALPHA = bords * mix(0.62, 0.97, dense) * doux * smoothstep(0.0, 0.5, UV.y);
}
