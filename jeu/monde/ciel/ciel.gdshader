shader_type sky;
#include "res://monde/ciel/air.gdshaderinc"
// Le ciel qu'on voit : l'air bleu, le soleil, et deux cartes de nuages qui se fondent l'une dans l'autre.
// Les cartes sont dessinées par nuages.gd. Entre deux cartes, le vent fait glisser les nuages en continu.

uniform sampler2D carte_0 : filter_linear, repeat_disable;
uniform sampler2D carte_1 : filter_linear, repeat_disable;
uniform sampler2D carte_2 : filter_linear, repeat_disable;
uniform vec3 terre : source_color = vec3(0.24, 0.23, 0.17);

uniform float reveil = 0.0;                 // changer ce nombre refait les reflets du ciel sur les choses (journee.gd)

global uniform vec3 lune;
global uniform vec4 pluie;
global uniform vec4 nuages_heures;          // heure de chacune des trois cartes, puis l'heure qu'il est
global uniform vec4 nuages_parts;           // combien on voit de chaque carte

// Où regarder dans une carte dessinée à une autre heure : le nuage a avancé depuis.
vec2 place(vec3 d, float heure) {
	vec3 p = d * jusqu_a(2.3, d.y);
	p.xz -= VENT * (nuages_heures.w - heure);
	return vers_carte(normalize(p));
}

float hasard(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float doux(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1.0, 0.0)), f.x), mix(hasard(i + vec2(0.0, 1.0)), hasard(i + vec2(1.0)), f.x), f.y);
}

// Une étoile par case, quand le hasard le veut. finesse : nombre de cases en travers du ciel.
vec3 etoiles(vec2 uv, float finesse, float part, float grosse) {
	vec2 q = uv * finesse;
	vec2 i = floor(q);
	float a = hasard(i);
	if (a > part) return vec3(0.0);
	vec2 c = vec2(0.25) + 0.5 * vec2(hasard(i + 13.7), hasard(i + 41.3));
	float r = length(fract(q) - c);
	float eclat = pow(hasard(i + 7.1), 3.0) * 0.9 + 0.12;
	eclat *= 0.80 + 0.20 * sin(nuages_heures.w * (2.0 + 5.0 * hasard(i + 3.3)) + a * 900.0);
	return mix(vec3(0.72, 0.82, 1.0), vec3(1.0, 0.86, 0.68), hasard(i + 23.9)) * eclat * smoothstep(grosse, 0.0, r);
}

// La nuit : des milliers d'étoiles, un voile de Voie lactée, et la lune avec ses mers grises.
vec3 ciel_de_nuit(vec3 d) {
	vec3 axe = normalize(vec3(0.32, 0.78, -0.54));
	float t = nuages_heures.w * 0.0007;
	vec3 r = d * cos(t) + cross(axe, d) * sin(t) + axe * dot(axe, d) * (1.0 - cos(t));
	vec2 uv = vers_carte(vec3(r.x, abs(r.y), r.z)) + step(r.y, 0.0) * 3.0;
	float bande = exp(-pow(dot(r, normalize(vec3(0.62, 0.35, 0.70))) * 3.1, 2.0));
	float voile = doux(uv * 9.0) * 0.5 + doux(uv * 23.0 + 5.0) * 0.3 + doux(uv * 61.0 + 9.0) * 0.2;
	vec3 c = etoiles(uv, 210.0, 0.085, 0.115) * 1.9 + etoiles(uv + 7.0, 430.0, 0.08 + 0.30 * bande * voile, 0.20) * 0.50;
	c += vec3(0.0105, 0.0125, 0.0200) * bande * smoothstep(0.25, 0.80, voile);
	return c * smoothstep(0.0, 0.22, d.y);
}

vec3 la_lune(vec3 d) {
	float s = dot(d, lune);
	if (s < 0.9) return vec3(0.0);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), lune));
	vec3 y = cross(lune, x);
	vec2 p = vec2(dot(d, x), dot(d, y)) / 0.0185;
	float r = length(p);
	float disque = smoothstep(1.0, 0.94, r);
	float mers = doux(p * 1.7 + 3.0) * 0.6 + doux(p * 4.1 + 8.0) * 0.4;
	vec3 c = vec3(0.93, 0.95, 1.0) * mix(1.0, 0.52, smoothstep(0.42, 0.68, mers)) * (0.90 + 0.10 * doux(p * 13.0)) * sqrt(max(1.0 - r * r * 0.55, 0.0));
	return c * disque * 1.7 + vec3(0.42, 0.55, 0.85) * (exp(-max(r - 0.9, 0.0) * 0.55) * 0.050 + exp(-r * 0.12) * 0.020);
}

void sky() {
	vec3 d = normalize(vec3(EYEDIR.x, max(EYEDIR.y, 0.0005), EYEDIR.z));
	vec3 c = air(d);
	c = mix(vec3(dot(c, vec3(0.22, 0.56, 0.22))), c, mix(0.84, 1.0, smoothstep(0.25, 0.04, soleil_vrai.y)));   // un bleu de vrai ciel ; l'aube et le couchant gardent leurs couleurs

	if (!AT_CUBEMAP_PASS) {
		c += eblouit(d);
		c += mix(vec3(1.0, 0.40, 0.10), vec3(1.0, 0.93, 0.80), smoothstep(0.03, 0.30, soleil_vrai.y)) * smoothstep(0.99984, 0.99994, dot(d, soleil_vrai)) * mix(7.0, 22.0, smoothstep(0.03, 0.30, soleil_vrai.y)) * smoothstep(-0.015, 0.0, EYEDIR.y);
		if (jour.z > 0.0) c += (ciel_de_nuit(d) + la_lune(d)) * jour.z;
	}

	vec4 n = vec4(0.0);
	if (nuages_parts.x > 0.0) n += texture(carte_0, place(d, nuages_heures.x)) * nuages_parts.x;
	if (nuages_parts.y > 0.0) n += texture(carte_1, place(d, nuages_heures.y)) * nuages_parts.y;
	if (nuages_parts.z > 0.0) n += texture(carte_2, place(d, nuages_heures.z)) * nuages_parts.z;
	c = c * n.a + n.rgb;
	c += vec3(0.75, 0.85, 1.0) * pluie.z * (0.25 + 0.75 * n.a) * 0.9;                       // un éclair illumine les nuages
	c = mix(c, horizon(d) * 1.05, exp(-d.y * 26.0) * 0.62);        // les nuages aussi se noient dans la brume, tout en bas

	if (AT_CUBEMAP_PASS) {
		c = mix(c, terre * clarte_du_jour(), smoothstep(0.0, -0.12, EYEDIR.y)) + reveil * 0.0000001;
	}
	COLOR = c;
}
