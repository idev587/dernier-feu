shader_type spatial;
render_mode cull_back;
// La peau d'un raptor. Les images donnent les écailles, l'ombre, les raies et le ventre ; les couleurs viennent de chaque bête.
uniform sampler2D relief : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D peau : repeat_disable, filter_linear_mipmap_anisotropic;         // ton de chaque écaille, gueule, ombre
uniform sampler2D dessin : repeat_disable, filter_linear_mipmap_anisotropic;       // raies, ventre clair, corne
instance uniform vec4 robe : source_color, instance_index(0) = vec4(0.10, 0.11, 0.06, 1.0);             // le dos
instance uniform vec4 fond : source_color, instance_index(1) = vec4(0.45, 0.38, 0.25, 1.0);             // le ventre
instance uniform vec4 motif : instance_index(2) = vec4(1.0, 0.0, 0.3, 0.0);       // force des raies, doré, hasard
instance uniform vec4 etat : instance_index(3) = vec4(0.0);                       // mouillé, sale, visé, blessé
instance uniform vec4 raie : source_color, instance_index(4) = vec4(0.02, 0.024, 0.018, 1.0);

void fragment() {
	vec4 p = texture(peau, UV);
	vec4 d = texture(dessin, UV);
	float ton = p.r - 0.5;
	vec3 ventre = fond.rgb * vec3(0.60, 0.56, 0.50);
	vec3 c = mix(robe.rgb * 0.80, ventre, smoothstep(0.35, 1.05, d.g + ton * 0.45));
	c = mix(c, raie.rgb, smoothstep(0.25, 0.75, d.r + ton * 0.55) * motif.x * mix(1.0, 0.45, d.g));
	c *= 1.0 + ton * 1.45;                                                          // chaque écaille a sa nuance
	c = mix(c, c * vec3(1.16, 1.04, 0.84), smoothstep(0.55, 0.9, p.r) * 0.6);
	vec3 corne = mix(vec3(0.050, 0.042, 0.036), vec3(0.23, 0.19, 0.14), smoothstep(0.30, 0.80, p.r));
	c = mix(c, corne, d.b);
	float dedans = smoothstep(0.55, 0.95, p.g);
	c = mix(c, c * 0.45, smoothstep(0.10, 0.50, p.g) * (1.0 - dedans));             // les lèvres, plus sombres
	c = mix(c, vec3(0.30, 0.055, 0.050) * (0.75 + ton), dedans);
	c *= mix(0.40, 1.0, p.b);
	c = mix(c, vec3(0.16, 0.010, 0.008), etat.w * smoothstep(0.62, 0.40, p.r + d.g * 0.2) * 0.85);
	c *= mix(1.0, 0.66, etat.x);
	ALBEDO = c;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.35;
	float haut = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	ALBEDO += vec3(0.010, 0.011, 0.012) * haut * (1.0 - dedans);
	ROUGHNESS = mix(mix(mix(0.58, 0.74, p.r), 0.34, d.b), 0.16, dedans) - etat.x * 0.22 - motif.y * 0.20;
	METALLIC = motif.y * 0.45 * (1.0 - dedans);
	SPECULAR = mix(0.42, 0.55, d.b);
	AO = mix(0.50, 1.0, p.b);
	AO_LIGHT_AFFECT = 0.25;
}
