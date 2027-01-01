shader_type spatial;
render_mode cull_disabled;
#include "res://betes/plumage.gdshaderinc"
// Une plume : découpée barbe par barbe dans la planche. COLOR : camail, queue, hasard, duvet.
uniform sampler2D plumes : repeat_disable, filter_linear_mipmap_anisotropic;       // ton, distance au bord, duvet, découpe
uniform sampler2D relief : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float petit = 0.0;                                                         // le poussin : rien que du duvet

void fragment() {
	vec4 p = texture(plumes, UV);
	float t = fract(UV.y * 2.0);
	float loin = clamp(length(fwidth(UV)) * 120.0, 0.0, 1.0);
	ALPHA = p.a * mix(1.0, 1.6, loin);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	vec3 c = couleur_de_plume(COLOR.r, COLOR.g, COLOR.b, t, p.g, p.r);
	vec3 duvet = mix(c, vec3(dot(c, vec3(0.35, 0.5, 0.15))) * vec3(1.15, 1.02, 0.86) + 0.05, 0.55);
	c = mix(c, mix(duvet, c * 1.12, petit), max(COLOR.a, p.b * 0.5 * (1.0 - petit)));
	c *= mix(mix(0.62, 1.0, smoothstep(0.08, 0.55, t)), 1.0, COLOR.g);             // le pied de la plume est caché par les autres
	c *= mix(1.0, 0.60, etat.x);
	c = mix(c, vec3(0.13, 0.09, 0.055), etat.y * 0.45);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = mix(0.85, 0.3, COLOR.a);
	vec3 v = normalize(VIEW);
	float bord = pow(1.0 - clamp(abs(dot(NORMAL, v)), 0.0, 1.0), 3.0);
	ALBEDO = c * mix(1.0, 1.30, bord) + reflets(NORMAL, v, c);
	ROUGHNESS = mix(mix(0.62, 0.42, motif.w), 0.85, COLOR.a) - etat.x * 0.2;
	SPECULAR = mix(0.35, 0.10, COLOR.a);
	METALLIC = etat.w * 0.45;
	BACKLIGHT = c * mix(0.25, 0.55, COLOR.a);
	EMISSION = vec3(0.9, 0.8, 0.5) * etat.z * 0.03;
}
