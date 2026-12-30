shader_type sky;
#include "res://monde/ciel/air.gdshaderinc"
// Le ciel qu'on voit : l'air bleu, le soleil, et deux cartes de nuages qui se fondent l'une dans l'autre.
// Les cartes sont dessinées par nuages.gd. Entre deux cartes, le vent fait glisser les nuages en continu.

uniform sampler2D carte_0 : filter_linear, repeat_disable;
uniform sampler2D carte_1 : filter_linear, repeat_disable;
uniform sampler2D carte_2 : filter_linear, repeat_disable;
uniform vec3 terre : source_color = vec3(0.24, 0.23, 0.17);

global uniform vec4 nuages_heures;          // heure de chacune des trois cartes, puis l'heure qu'il est
global uniform vec4 nuages_parts;           // combien on voit de chaque carte

// Où regarder dans une carte dessinée à une autre heure : le nuage a avancé depuis.
vec2 place(vec3 d, float heure) {
	vec3 p = d * jusqu_a(2.3, d.y);
	p.xz -= VENT * (nuages_heures.w - heure);
	return vers_carte(normalize(p));
}

void sky() {
	vec3 d = normalize(vec3(EYEDIR.x, max(EYEDIR.y, 0.0005), EYEDIR.z));
	vec3 soleil = LIGHT0_DIRECTION;
	vec3 c = air(d, soleil);

	float s = dot(d, soleil);
	if (!AT_CUBEMAP_PASS) {
		c += eblouit(d, soleil);
		c += vec3(1.0, 0.93, 0.80) * smoothstep(0.99984, 0.99994, s) * 22.0;
	}

	vec4 n = vec4(0.0);
	if (nuages_parts.x > 0.0) n += texture(carte_0, place(d, nuages_heures.x)) * nuages_parts.x;
	if (nuages_parts.y > 0.0) n += texture(carte_1, place(d, nuages_heures.y)) * nuages_parts.y;
	if (nuages_parts.z > 0.0) n += texture(carte_2, place(d, nuages_heures.z)) * nuages_parts.z;
	c = c * n.a + n.rgb;
	c = mix(c, HORIZON * 1.05, exp(-d.y * 26.0) * 0.62);        // les nuages aussi se noient dans la brume, tout en bas

	if (AT_CUBEMAP_PASS) {
		c = mix(c, terre, smoothstep(0.0, -0.12, EYEDIR.y));
	}
	COLOR = c;
}
