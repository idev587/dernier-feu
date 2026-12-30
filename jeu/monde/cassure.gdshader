shader_type spatial;
render_mode cull_disabled;
#include "res://monde/vent.gdshaderinc"
#include "res://monde/entaille.gdshaderinc"
// Le bout cassé du tronc : un disque de bois hérissé de dents, le même en haut de la souche et au pied du tronc tombé.
// UV.x : 0 au centre, 1 au bord.

instance uniform float graine : instance_index(6) = 0.0;
instance uniform float agite : instance_index(8) = 1.0;
instance uniform float reste : instance_index(7) = 1.0;
varying vec3 brut;
varying float bord;

void vertex() {
	bord = UV.x;
	vec3 p = VERTEX;
	p.y = dents(p.xz);
	p -= vec3(NORMAL.x, 0.0, NORMAL.z) * entaille(p) * bord * bord;       // NORMAL : vers l'extérieur du tronc
	brut = p;
	VERTEX = p + vent_dans_l_arbre(p, MODEL_MATRIX, graine, TIME) * agite;
	NORMAL = vec3(0.0, coupe.y < 0.0 ? 1.0 : -1.0, 0.0);
}

void fragment() {
	if (reste < 1.0 && bruit3(brut * vec3(26.0, 11.0, 26.0)) * 0.42 + 0.58 < 1.0 - reste) discard;
	float h = (dents(brut.xz) - coupe.x) / max(coupe.z, 0.001);
	vec3 c = bois_frais(brut * vec3(0.8, 0.4, 0.8), 0.15);
	c *= mix(0.42, 1.18, smoothstep(-0.7, 0.8, h));
	c = mix(c, vec3(0.30, 0.17, 0.09), smoothstep(0.90, 1.0, bord) * 0.6);
	ALBEDO = c;
	vec3 face = cross(dFdx(VERTEX), dFdy(VERTEX));
	float taille = length(face);
	if (taille > 1e-12) NORMAL = face / taille;
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	AO = mix(0.45, 1.0, smoothstep(-0.7, 0.3, h));
}
