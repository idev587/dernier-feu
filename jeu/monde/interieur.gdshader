shader_type spatial;
render_mode cull_front;
#include "res://monde/vent.gdshaderinc"
#include "res://monde/entaille.gdshaderinc"
#include "res://monde/tronc.gdshaderinc"
// Le dedans du bois, visible là où une branche s'est cassée. Dessiné par-dessus l'écorce de l'arbre tombé.

instance uniform float graine : instance_index(6) = 0.0;
instance uniform float reste : instance_index(7) = 1.0;
varying vec3 brut;

void vertex() {
	brut = VERTEX;
	VERTEX -= normalize(vec3(NORMAL.x, NORMAL.y * 0.3, NORMAL.z) + 0.0001) * entaille(brut);
	VERTEX += vent_dans_l_arbre(brut, MODEL_MATRIX, graine, TIME) * agite;
}

void fragment() {
	if (coupe.y != 0.0 && (brut.y - dents(brut.xz)) * coupe.y < 0.0) discard;
	if (disparu(brut, reste)) discard;
	vec4 q = au_milieu(brut);
	vec3 dehors = brut - q.xyz + vec3(0.0001);
	ALBEDO = bois_frais(brut * vec3(1.0, 0.5, 1.0), 0.25) * 0.92;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(dehors), 0.0)).xyz);     // comme un bout de branche plein
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	AO = 0.72;
	AO_LIGHT_AFFECT = 0.35;
}
