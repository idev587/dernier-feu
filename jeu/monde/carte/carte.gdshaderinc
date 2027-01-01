// Lire l'île dans un shader : hauteur du sol, biome, lumière. Partagé par le sol, l'herbe, les plantes et l'eau.

global uniform sampler2D carte_hauteurs : filter_linear_mipmap, repeat_disable;
global uniform sampler2D carte_biomes : filter_linear_mipmap, repeat_disable;     // sable, roche, forêt, herbe
global uniform sampler2D carte_teintes : filter_linear_mipmap, repeat_disable;    // séquoias, hautes terres, arbres roux, humide
global uniform sampler2D carte_lumiere : filter_linear_mipmap, repeat_disable;    // soleil, creux, ombre des arbres, neige
global uniform sampler2D carte_lieux : filter_linear_mipmap, repeat_disable;      // marais, volcan, pic rouge, sentiers

global uniform sampler2D carte_maisons : filter_linear, repeat_disable;             // 1 : une construction, rien ne pousse dessous

global uniform sampler2D carte_eau : filter_nearest, repeat_disable;                // le niveau de l'eau, tous les 2 m (-100 : pas d'eau)

vec2 sur_la_carte(vec2 p) { return (p + 1408.5) / 2816.0; }

float hauteur(vec2 p) { return textureLod(carte_hauteurs, sur_la_carte(p), 0.0).r; }
float hauteur_floue(vec2 p, float flou) { return textureLod(carte_hauteurs, sur_la_carte(p), flou).r; }

// Le niveau de l'eau la plus proche, à moins de 6 m. Sert à mouiller les rives.
float niveau_de_l_eau(vec2 p) {
	float n = -100.0;
	for (int i = 0; i < 9; i++) {
		vec2 e = i == 8 ? vec2(0.0) : vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854)) * (i % 2 == 0 ? 5.5 : 3.0);
		n = max(n, textureLod(carte_eau, (p + e + 1408.0) / 2816.0, 0.0).r);
	}
	return n;
}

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
global uniform vec3 vers_soleil;            // vers le soleil, ou vers la lune la nuit (journee.gd)
global uniform vec4 pluie;                  // pluie qui tombe, sol mouillé, éclair, ombres du relief encore justes

// La pluie : tout devient plus sombre et luisant. haut : 1 si ça regarde vers le ciel, m : couleur, r : rugosité.
void sous_la_pluie(inout vec3 m, inout float r, float haut) {
	float k = pluie.y * smoothstep(-0.35, 0.45, haut);
	m *= mix(1.0, 0.66, k);
	r = mix(r, min(r, 0.42), k * 0.85);
}

// Une feuille ne laisse passer la lumière que si on la regarde à contre-jour. regard : du point vers les yeux, dans le monde.
float contre_jour(vec3 regard) { return 0.46 + 0.62 * pow(max(dot(-regard, vers_soleil), 0.0), 4.0); }
const vec3 BLANC_NEIGE = vec3(0.42, 0.480, 0.565);
