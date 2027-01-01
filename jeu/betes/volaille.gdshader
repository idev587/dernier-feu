shader_type spatial;
#include "res://betes/plumage.gdshaderinc"
// Le corps sous les plumes : la crête, le bec, les pattes en écailles ; de loin, le dessin des plumes suffit.
uniform sampler2D peau : repeat_disable, filter_linear_mipmap_anisotropic;         // ton, peau nue, corne (pattes et bec), où on est le long de la plume
uniform sampler2D relief : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec3 rouge : source_color = vec3(0.56, 0.050, 0.035);
uniform vec3 patte : source_color = vec3(0.66, 0.42, 0.13);
uniform vec3 bec : source_color = vec3(0.52, 0.33, 0.13);
uniform float petit = 0.0;

void fragment() {
	vec4 p = texture(peau, UV);
	float ton = p.r;
	float tete = step(0.5, COLOR.b);                                                // en haut la corne est un bec, en bas des écailles
	float corne = p.b * tete;
	vec3 c = couleur_de_plume(COLOR.r, COLOR.g, 0.5, p.a, 1.0, mix(ton, 0.5, petit)) * mix(0.72, 0.95, petit);
	float nue = max(p.g, p.b);
	c = mix(c, rouge * (0.72 + ton * 0.65), p.g * (1.0 - corne));
	c = mix(c, patte * (0.55 + ton * 1.0), p.b * (1.0 - tete));
	c = mix(c, bec * (0.75 + ton * 0.5), corne);
	c *= mix(mix(0.45, 0.85, petit), 1.0, COLOR.a);
	c *= mix(1.0, 0.7, etat.x);
	ALBEDO = c;
	NORMAL_MAP = texture(relief, UV).rgb;
	ROUGHNESS = mix(0.75, mix(0.48, 0.55, p.b), nue) - corne * 0.12;
	SPECULAR = mix(0.25, 0.45, nue);
	SSS_STRENGTH = 0.0;
	BACKLIGHT = c * p.g * (1.0 - corne) * 0.55;
	EMISSION = vec3(0.9, 0.8, 0.5) * etat.z * 0.03;
}
