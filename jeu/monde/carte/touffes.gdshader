shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, alpha_to_coverage, world_vertex_coords;
#include "res://monde/vent.gdshaderinc"
#include "res://monde/pre.gdshaderinc"
#include "res://monde/carte/carte.gdshaderinc"
// Fleurs, hautes herbes et fougères : posées par la carte graphique là où le biome s'y prête.

uniform int genre = 0;                 // 0 : fleurs, 1 : hautes herbes, 2 : fougères
uniform float portee = 40.0;
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 teinte : source_color = vec3(1.0);
uniform vec3 teinte2 : source_color = vec3(1.0);

varying flat vec3 ton;
varying float haut;

float combien(vec2 p, vec4 b, vec4 t) {
	float plaques = bruit(p * 0.045 + float(genre) * 17.0) * 0.65 + bruit(p * 0.17 + 9.0) * 0.35;
	if (genre == 0) return smoothstep(0.50, 0.72, plaques + t.g * 0.18) * (0.55 + 0.45 * t.g) * (1.0 - t.r) * (1.0 - b.b * 0.75) * smoothstep(0.55, 0.85, b.a);
	if (genre == 1) return max(smoothstep(0.35, 0.65, plaques) * t.r, smoothstep(0.62, 0.74, plaques) * 0.45 * (1.0 - b.b)) * smoothstep(0.45, 0.80, b.a);
	return max(b.b * smoothstep(0.30, 0.60, plaques), t.b * 0.35 * smoothstep(0.45, 0.65, plaques)) * (1.0 - b.r) * (1.0 - b.g * 0.8);
}

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	vec2 uv = sur_la_carte(pied.xz);
	vec4 b = textureLod(carte_biomes, uv, 0.0);
	vec4 t = textureLod(carte_teintes, uv, 0.0);
	float sol = hauteur(pied.xz);
	float a = alea(floor(pied.xz * 31.0) * 0.211);
	float d = distance(oeil.xz, pied.xz);
	float taille = step(a, combien(pied.xz, b, t)) * step(0.9, sol) * (1.0 - smoothstep(portee * 0.70, portee, d + a * 5.0));

	vec3 p = (VERTEX - pied) * taille;
	haut = clamp(p.y / 0.5, 0.0, 1.0);
	float f = rafale(pied.xz, TIME);
	p.xz += (SENS_DU_VENT * (0.02 + 0.10 * f) + sin(TIME * 2.6 + pied.x * 1.7 + pied.z) * 0.025) * haut * haut * (genre == 2 ? 0.5 : 1.0);
	p.y += sol;
	p.xz += pied.xz;
	// on suit la pente sous chaque plante
	p.y += (hauteur(p.xz) - sol) * step(0.001, taille);
	VERTEX = p;
	ton = mix(teinte, teinte2, fract(a * 13.7)) * mix(0.42, 1.0, textureLod(carte_lumiere, uv, 0.0).r);
	if (genre == 2) ton *= mix(vec3(0.72, 0.80, 0.66), vec3(1.45, 0.72, 0.36), t.b * step(0.45, fract(a * 29.0)));      // des fougères rousses en automne
	if (genre == 1) ton *= mix(vec3(0.44, 0.74, 0.46), vec3(0.95, 0.90, 0.78), t.r);
}

void fragment() {
	vec4 c = texture(couleur, UV);
	c.a *= 1.0 + max(textureQueryLod(couleur, UV).x, 0.0) * 0.12;
	ALPHA = clamp(c.a, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.40;
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(couleur, 0));
	vec3 n = vec3(texture(relief, UV).rg * 2.0 - 1.0, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(vec3(0.0, 1.0, 0.0), 0.0)).xyz + (TANGENT * n.x - BINORMAL * n.y) * 0.5);
	float ao = mix(0.50, 1.0, haut);
	ALBEDO = c.rgb * ton * ao;
	BACKLIGHT = ALBEDO * vec3(1.1, 1.2, 0.6) * 0.5;
	ROUGHNESS = 0.70;
	SPECULAR = 0.15;
	AO = ao;
	AO_LIGHT_AFFECT = 0.4;
}
