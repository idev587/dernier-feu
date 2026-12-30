shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, alpha_to_coverage;
#include "res://monde/vent.gdshaderinc"
#include "res://monde/carte/carte.gdshaderinc"
// Une plante scannée, vue de près. Au-delà de quelques mètres, elle laisse la place à sa photo (cartes.gdshader).
uniform sampler2D couleur : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float hauteur_plante = 0.5;
uniform float souple = 1.0;
uniform float debut = -1.0;
uniform vec2 fin = vec2(17.0, 22.0);
varying flat vec3 ici;
varying float haut;

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	float a = INSTANCE_CUSTOM.y;
	ici = vec3(textureLod(carte_lumiere, sur_la_carte(pied.xz), 0.0).ar, fract(a * 13.7));
	haut = clamp(VERTEX.y / hauteur_plante, 0.0, 1.0);
	float d = distance(oeil.xz, pied.xz) + a * 2.0;
	float f = rafale(pied.xz, TIME);
	vec3 v = vec3(SENS_DU_VENT.x, 0.0, SENS_DU_VENT.y) * (0.02 + 0.07 * f) + vec3(sin(TIME * 2.7 + a * 40.0), 0.0, cos(TIME * 2.2 + a * 31.0)) * 0.016;
	v += NORMAL * sin(TIME * 5.0 + VERTEX.x * 9.0 + a * 60.0) * 0.004;
	VERTEX += (transpose(mat3(MODEL_MATRIX)) * v) * haut * haut * hauteur_plante * souple * 1.6;
	VERTEX *= step(debut, d) * (1.0 - smoothstep(fin.x, fin.y, d));
}

void fragment() {
	vec4 c = texture(couleur, UV);
	c.a *= 1.0 + max(textureQueryLod(couleur, UV).x, 0.0) * 0.12;
	ALPHA = clamp(c.a, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(couleur, 0));
	vec3 r = texture(relief, UV).rgb;
	float ao = mix(0.52, 1.0, smoothstep(0.0, 0.55, haut));
	vec3 vert = c.rgb * teinte * mix(0.84, 1.16, ici.z);
	vert = mix(vert, BLANC_NEIGE, neige_posee(ici.x * 0.75, haut * 0.6 + 0.2, ici.z) * 0.8) * mix(0.56, 1.0, ici.y);
	ALBEDO = vert * ao * 0.92;
	NORMAL_MAP = vec3(r.rg, 1.0);
	// les feuilles sont éclairées un peu comme le sol qui les porte : pas de feuilles toutes noires
	NORMAL = normalize(NORMAL * (FRONT_FACING ? 1.0 : 1.0) + (VIEW_MATRIX * vec4(0.0, 0.60, 0.0, 0.0)).xyz);
	// le dos d'une feuille ne doit pas être dans l'ombre de la feuille elle-même : la lumière la traverse
	LIGHT_VERTEX += (VIEW_MATRIX * vec4(VERS_LE_SOLEIL, 0.0)).xyz * 0.10;
	BACKLIGHT = vert * vec3(1.15, 1.10, 0.45) * 0.95 * ao * (0.10 + contre_jour((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz));
	ROUGHNESS = clamp(r.b * 0.88, 0.40, 0.92);
	SPECULAR = 0.32 * ao;
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
}
