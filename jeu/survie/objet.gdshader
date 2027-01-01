shader_type spatial;
render_mode cull_back;
// Bois, écorce, pierre, corde, terre : la photo, son relief, et l'usure écrite dans la couleur des sommets.
// Le même shader sert aux pièces de la maison et aux outils tenus dans la main (champ : l'angle de vue des bras, 0 sinon).
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;       // pente x, pente y, rugosité
uniform float champ = 0.0;
uniform vec3 teinte : source_color = vec3(1.0);
uniform float metal = 0.0;
uniform float lisse = 0.42;                                                       // jusqu'où ça peut briller (un miroir : 0.12)
uniform float lueur = 0.0;                                                        // le métal d'étoile : ses veines bleues brillent
instance uniform vec4 voile : source_color, instance_index(0) = vec4(0.0);       // teinte par-dessus (pièce qu'on vise pour la démonter)
instance uniform float mouille : instance_index(1) = 0.0;                         // la terre arrosée est plus sombre et brille un peu

void vertex() {
	if (champ > 0.0 && PROJECTION_MATRIX[3][3] == 0.0) {
		float f = 1.0 / tan(radians(champ) * 0.5);
		PROJECTION_MATRIX[0][0] = PROJECTION_MATRIX[0][0] / abs(PROJECTION_MATRIX[1][1]) * f;
		PROJECTION_MATRIX[1][1] = sign(PROJECTION_MATRIX[1][1]) * f;
	}
}

void fragment() {
	vec3 r = texture(relief, UV).rgb;
	vec3 c = texture(couleur, UV).rgb * COLOR.rgb * teinte;
	c *= mix(1.0, 0.46, mouille);
	ALBEDO = mix(c, voile.rgb, voile.a);
	EMISSION = voile.rgb * voile.a * 0.25 + c * smoothstep(0.10, 0.42, c.b - c.r) * lueur;
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.15;
	ROUGHNESS = mix(clamp(r.b * 0.95, lisse, 1.0), 0.38, mouille);
	SPECULAR = 0.32;
	METALLIC = metal * (1.0 - smoothstep(0.62, 0.85, r.b));      // la rouille ne brille pas
}
