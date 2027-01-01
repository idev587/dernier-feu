shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://monde/vent.gdshaderinc"
#include "res://monde/carte/carte.gdshaderinc"
#include "res://monde/pre.gdshaderinc"
// Une feuille morte par terre. Elle ne se montre que là où des arbres ont pu la laisser tomber.
uniform sampler2D couleur : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float portee = 30.0;
varying flat vec3 teinte;

void vertex() {
	vec3 pied = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xyz;
	vec2 uv = sur_la_carte(pied.xz);
	vec4 b = textureLod(carte_biomes, uv, 0.0);          // sable, roche, forêt, herbe
	vec4 t = textureLod(carte_teintes, uv, 0.0);         // séquoias, hautes terres, arbres roux, humide
	vec4 l = textureLod(carte_lumiere, uv, 0.0);         // soleil, creux, ombre des arbres, neige
	vec4 o = textureLod(carte_lieux, uv, 0.0);           // marais, volcan, pic rouge, sentiers
	float sol = hauteur(pied.xz);

	// combien il y en a ici : beaucoup sous les arbres, quelques-unes que le vent a poussées plus loin
	float n = bruit(pied.xz * 0.32 + 12.0) * 0.6 + bruit(pied.xz * 0.09 + 3.0) * 0.4;
	float combien = max(max(l.b * 0.95, b.b * 0.75), t.b * 0.9) * smoothstep(0.22, 0.62, n) + 0.035;
	combien *= (1.0 - b.r * 0.85) * (1.0 - b.g) * (1.0 - t.r * 0.8) * (1.0 - o.g) * (1.0 - 0.7 * o.a);
	combien *= 1.0 - smoothstep(0.25, 0.5, l.a);
	combien *= 1.0 - smoothstep(0.1, 0.5, textureLod(carte_maisons, uv, 0.0).r);
	combien *= smoothstep(0.0, 0.10, sol - niveau_de_l_eau(pied.xz)) * step(0.5, sol);
	combien *= smoothstep(0.80, 0.90, normale_du_sol(pied.xz, 1.0).y);

	float d = distance(oeil.xz, pied.xz);
	float taille = step(COLOR.r, combien) * (1.0 - smoothstep(portee * (0.45 + 0.50 * COLOR.g), portee * (0.50 + 0.50 * COLOR.g), d));
	taille *= mix(1.0, 1.35, smoothstep(6.0, 20.0, d));

	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 e = p - vec3(pied.x, MODEL_MATRIX[3].y, pied.z);
	p = vec3(pied.x, 0.0, pied.z) + e * taille;
	p.y = hauteur(p.xz) + e.y * taille + (1.0 - step(0.001, taille)) * -2.0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;

	// rousses sous les arbres roux, brunes et sombres dans la jungle
	teinte = mix(vec3(0.62, 0.56, 0.50), vec3(0.46, 0.40, 0.34), b.b);
	teinte = mix(teinte, vec3(1.00, 0.70, 0.44), t.b);
	teinte *= mix(0.55, 1.25, COLOR.g) * mix(0.56, 1.0, l.r);
}

void fragment() {
	vec4 c = texture(couleur, UV);
	ALPHA = clamp(c.a * (1.0 + max(textureQueryLod(couleur, UV).x, 0.0) * 0.20), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALBEDO = c.rgb * teinte;
	float r = 0.72;
	vec3 n = NORMAL * (FRONT_FACING ? 1.0 : -1.0);
	vec3 haut = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(n * sign(dot(n, haut) + 0.001) + haut * 0.35);
	LIGHT_VERTEX += (VIEW_MATRIX * vec4(vers_soleil, 0.0)).xyz * 0.05;
	sous_la_pluie(ALBEDO, r, 1.0);
	ROUGHNESS = r;
	SPECULAR = 0.30;
	AO = 0.85;
	AO_LIGHT_AFFECT = 0.3;
}
