shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, alpha_to_coverage;
#include "res://monde/vent.gdshaderinc"
#include "res://monde/carte/carte.gdshaderinc"
// Les mêmes plantes vues d'un peu plus loin : deux photos croisées, de face et de côté. UV2.x : 0 face, 1 côté.
uniform sampler2D photos : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec4 cadres[64];                     // largeur, hauteur, bas de chaque photo, en mètres
uniform vec2 grille = vec2(10.0, 10.0);
uniform vec2 debut = vec2(9.0, 12.5);
uniform vec2 fin = vec2(58.0, 72.0);            // pour les plus hautes ; les petites plantes disparaissent avant
varying flat vec3 ici;
varying float haut;
varying vec2 place;

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	int n = int(INSTANCE_CUSTOM.x + 0.5);
	float a = INSTANCE_CUSTOM.y;
	vec4 k = cadres[n];
	haut = 1.0 - UV.y;
	float case_ = float(n) * 2.0 + UV2.x;
	place = (vec2(mod(case_, grille.x), floor(case_ / grille.x)) + mix(vec2(0.01), vec2(0.99), UV)) / grille;
	VERTEX = vec3(VERTEX.x * k.x, k.z + haut * k.y, VERTEX.z * k.x);
	float d = distance(oeil.xz, pied.xz) + a * 2.0;
	float f = rafale(pied.xz, TIME);
	VERTEX += transpose(mat3(MODEL_MATRIX)) * (vec3(SENS_DU_VENT.x, 0.0, SENS_DU_VENT.y) * (0.02 + 0.08 * f) + vec3(sin(TIME * 2.7 + a * 40.0), 0.0, cos(TIME * 2.2 + a * 31.0)) * 0.016) * haut * haut * k.y * 1.4;
	float loin = d / mix(0.42, 1.0, clamp(k.y * length(MODEL_MATRIX[1].xyz) / 0.75, 0.0, 1.0)) + a * 12.0;
	VERTEX *= smoothstep(debut.x, debut.y, d) * (1.0 - smoothstep(fin.x, fin.y, loin));
	NORMAL = vec3(0.0, 1.0, 0.0);
	ici = vec3(textureLod(carte_lumiere, sur_la_carte(pied.xz), 0.0).ar, a);
}

void fragment() {
	vec4 c = texture(photos, place);
	c.a *= 1.0 + max(textureQueryLod(photos, place).x, 0.0) * 0.22;
	ALPHA = clamp(c.a, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = place * vec2(textureSize(photos, 0));
	float ao = mix(0.45, 1.0, smoothstep(0.0, 0.6, haut));
	vec3 vert = c.rgb * mix(0.84, 1.16, ici.z);
	vert = mix(vert, BLANC_NEIGE, neige_posee(ici.x * 0.75, haut * 0.6 + 0.2, ici.z) * 0.8) * mix(0.56, 1.0, ici.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);      // éclairées comme le sol, des deux côtés
	ALBEDO = vert * ao;
	// le dos d'une feuille ne doit pas être dans l'ombre de la feuille elle-même : la lumière la traverse
	LIGHT_VERTEX += (VIEW_MATRIX * vec4(VERS_LE_SOLEIL, 0.0)).xyz * 0.14;
	BACKLIGHT = vert * vec3(1.15, 1.10, 0.45) * 0.80 * ao * (0.10 + contre_jour((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz));
	ROUGHNESS = 0.75;
	SPECULAR = 0.12;
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
}
