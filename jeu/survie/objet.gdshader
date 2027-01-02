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
instance uniform float vieux : instance_index(7) = 0.0;                           // les ruines : le bois grisaille, la mousse prend le dessus
instance uniform float mouille : instance_index(1) = 0.0;                         // la terre arrosée est plus sombre et brille un peu

varying vec3 ou;
varying vec3 vers_ou;

float hasard3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float nuage3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hasard3(i), hasard3(i + vec3(1, 0, 0)), f.x), mix(hasard3(i + vec3(0, 1, 0)), hasard3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hasard3(i + vec3(0, 0, 1)), hasard3(i + vec3(1, 0, 1)), f.x), mix(hasard3(i + vec3(0, 1, 1)), hasard3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	if (vieux > 0.0) {
		ou = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vers_ou = normalize(mat3(MODEL_MATRIX) * NORMAL);
	}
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
	float mousse = 0.0;
	if (vieux > 0.0) {
		float gros = nuage3(ou * 0.85); float fin = nuage3(ou * 5.2); float grain = nuage3(ou * 41.0);
		c = pow(c, vec3(mix(1.0, 0.70, vieux)));                                            // la pierre et le bois blanchissent
		float gris = dot(c, vec3(0.33));
		c = mix(c, vec3(gris) * vec3(1.16, 1.13, 1.04), 0.55 * vieux);                       // des années de soleil et de pluie
		c *= 1.0 - 0.34 * vieux * smoothstep(0.45, 0.85, nuage3(vec3(ou.x * 3.0, ou.y * 0.35, ou.z * 3.0)));      // coulures
		mousse = smoothstep(0.62, 0.95, gros * 0.55 + fin * 0.35 + grain * 0.12 + clamp(vers_ou.y, 0.0, 1.0) * 0.42 + (vieux - 0.8) * 0.5);
		c = mix(c, mix(vec3(0.030, 0.042, 0.012), vec3(0.105, 0.125, 0.032), fin * 0.6 + grain * 0.5), mousse * 0.92);
	}
	ALBEDO = mix(c, voile.rgb, voile.a);
	EMISSION = voile.rgb * voile.a * 0.25 + c * smoothstep(0.10, 0.42, c.b - c.r) * lueur;
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.15;
	ROUGHNESS = mix(mix(clamp(r.b * 0.95, lisse, 1.0), 0.38, mouille), 1.0, mousse);
	SPECULAR = 0.32;
	METALLIC = metal * (1.0 - smoothstep(0.62, 0.85, r.b));      // la rouille ne brille pas
}
