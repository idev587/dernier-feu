shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://monde/vent.gdshaderinc"
#include "res://monde/pre.gdshaderinc"
#include "res://monde/carte/carte.gdshaderinc"
// Un brin d'herbe. COLOR.r : 0 au pied, 1 à la pointe. COLOR.g : au hasard pour chaque brin.

uniform float portee = 14.0;           // l'herbe rapetisse avant de disparaître à cette distance
uniform float debut = -1.0;            // l'herbe lointaine ne commence qu'ici

varying vec3 monde;
varying vec3 normale;
varying flat vec3 teinte;
varying flat float ombre;

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	vec3 p = VERTEX;                       // déjà dans le repère du monde
	vec2 uv = sur_la_carte(pied.xz);
	vec4 biome = textureLod(carte_biomes, uv, 0.0);
	vec4 t = textureLod(carte_teintes, uv, 0.0);
	float sol = hauteur(p.xz);             // chaque point suit le sol sous lui : la touffe épouse la pente
	p.y += sol - pied.y;
	pied.y = sol;
	float haut = VERTEX.y - MODEL_MATRIX[3].y;
	float d = distance(oeil.xz, pied.xz);

	float taille = 1.0 - smoothstep(portee * 0.72, portee, d + COLOR.g * portee * 0.12);
	taille *= smoothstep(debut, debut + 4.0, d);
	taille *= 1.0 - smoothstep(0.35, 0.75, terre_nue(pied.xz)) * (1.0 - biome.b);
	// là où l'herbe se fait rare (sable, roche, sous-bois), des touffes manquent et les autres sont plus basses
	float a = alea(floor(pied.xz * 37.0) * 0.173);
	// partout ailleurs dans les prés : un gazon ras et clairsemé, qui laisse voir la terre
	float pre = (1.0 - biome.b) * (1.0 - t.r) * (1.0 - biome.r) * (1.0 - biome.g) * (1.0 - t.g * 0.6) * (1.0 - smoothstep(0.1, 0.4, textureLod(carte_lumiere, uv, 0.0).a)) * (1.0 - smoothstep(0.05, 0.35, textureLod(carte_lieux, uv, 0.0).a));
	float gazon = pre * mix(0.30, 0.80, smoothstep(0.30, 0.66, bruit(pied.xz * 0.11 + 9.0) * 0.6 + bruit(pied.xz * 0.43 + 3.0) * 0.4));
	float dense = max(biome.a * 1.15, gazon);
	taille *= smoothstep(a - 0.10, a + 0.15, dense) * mix(mix(0.30, 0.44, COLOR.g), 1.0, smoothstep(0.25, 0.85, biome.a));
	taille *= smoothstep(0.55, 1.05, pied.y);
	taille *= 1.0 - smoothstep(0.25, 0.60, textureLod(carte_maisons, uv, 0.0).r);
	teinte = couleur_du_biome(pied.xz, t, biome.b);
	float plaque = bruit(pied.xz * 0.021 + 40.0) * 0.6 + bruit(pied.xz * 0.055 + 71.0) * 0.4;
	teinte *= mix(vec3(0.72, 0.80, 0.80), vec3(1.16, 1.08, 0.92), smoothstep(0.25, 0.75, plaque));
	teinte *= mix(vec3(1.0), vec3(1.55, 1.30, 0.72), step(0.86, bruit(pied.xz * 1.3 + 20.0)) * 0.8);      // des touffes toutes jaunes
	ombre = mix(0.56, 1.0, textureLod(carte_lumiere, uv, 0.0).r);

	float f = rafale(pied.xz, TIME);
	float fremit = sin(TIME * 3.1 + pied.x * 1.7 + pied.z * 1.3 + COLOR.g * 5.0) * 0.022;
	vec2 couche = SENS_DU_VENT * (0.03 + 0.10 * f) + vec2(fremit, fremit * 0.6);
	float souple = COLOR.r * COLOR.r;

	p.y = haut * taille + sol;
	p.xz = mix(pied.xz, p.xz, step(0.01, taille)) + couche * souple * taille;
	p.y -= dot(couche, couche) * souple * 1.6;

	monde = p;
	normale = normalize(mat3(VIEW_MATRIX) * (vec3(0.0, 1.0, 0.0) + (p - pied) * 0.8));
	VERTEX = p;
}

void fragment() {
	vec3 c = teinte * ombre;
	NORMAL = normale;
	ALBEDO = c * mix(0.62, 1.62, COLOR.r) * mix(0.86, 1.14, COLOR.g);
	// le dos d'une feuille ne doit pas être dans l'ombre de la feuille elle-même : la lumière la traverse
	LIGHT_VERTEX += (VIEW_MATRIX * vec4(vers_soleil, 0.0)).xyz * 0.10;
	BACKLIGHT = c * COLOR.r * 1.10 * contre_jour((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	ROUGHNESS = 0.62;
	SPECULAR = 0.30 * COLOR.r;
	AO = mix(0.60, 1.0, COLOR.r);
	AO_LIGHT_AFFECT = 0.4;
}
