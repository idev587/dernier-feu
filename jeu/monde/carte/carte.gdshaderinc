// Lire l'île dans un shader : hauteur du sol, biome, lumière. Partagé par le sol, l'herbe, les plantes et l'eau.

global uniform sampler2D carte_hauteurs : filter_linear_mipmap, repeat_disable;
global uniform sampler2D carte_biomes : filter_linear_mipmap, repeat_disable;     // sable, roche, forêt, herbe
global uniform sampler2D carte_teintes : filter_linear_mipmap, repeat_disable;    // séquoias, hautes terres, arbres roux, humide
global uniform sampler2D carte_lumiere : filter_linear_mipmap, repeat_disable;    // soleil, creux, ombre des arbres, neige

vec2 sur_la_carte(vec2 p) { return (p + 1408.5) / 2816.0; }

float hauteur(vec2 p) { return textureLod(carte_hauteurs, sur_la_carte(p), 0.0).r; }
float hauteur_floue(vec2 p, float flou) { return textureLod(carte_hauteurs, sur_la_carte(p), flou).r; }

// Vers où pointe le sol. e : à quelle finesse on regarde, en mètres.
vec3 normale_du_sol(vec2 p, float e) {
	float f = max(log2(e), 0.0);
	return normalize(vec3(
		hauteur_floue(p - vec2(e, 0.0), f) - hauteur_floue(p + vec2(e, 0.0), f),
		2.0 * e,
		hauteur_floue(p - vec2(0.0, e), f) - hauteur_floue(p + vec2(0.0, e), f)));
}

// La neige se pose sur ce qui regarde vers le haut. haut : la pente (1 = à plat), n : un bruit entre 0 et 1.
float neige_posee(float neige, float haut, float n) { return smoothstep(0.42, 0.62, neige * (0.32 + 0.88 * smoothstep(0.15, 0.75, haut)) + (n - 0.5) * 0.35); }
const vec3 BLANC_NEIGE = vec3(0.42, 0.480, 0.565);
