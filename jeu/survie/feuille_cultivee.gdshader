shader_type spatial;
render_mode cull_disabled;
// Les plantes cultivées. La couleur des sommets est celle du plant mûr ; un jeune plant est plus vert. UV.y : 0 au pied, 1 au bout.
uniform float champ = 0.0;
uniform vec3 jeune : source_color = vec3(0.34, 0.50, 0.16);
instance uniform float verdeur : instance_index(2) = 0.0;        // 0 : mûr, 1 : tout vert
instance uniform float soif : instance_index(3) = 0.0;           // 1 : la plante jaunit et pend, elle manque d'eau
varying float haut;
varying float hasard;

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	hasard = fract(dot(pied.xz, vec2(3.7, 9.1)));
	haut = VERTEX.y;
	if (champ > 0.0 && PROJECTION_MATRIX[3][3] == 0.0) {
		float f = 1.0 / tan(radians(champ) * 0.5);
		PROJECTION_MATRIX[0][0] = PROJECTION_MATRIX[0][0] / abs(PROJECTION_MATRIX[1][1]) * f;
		PROJECTION_MATRIX[1][1] = sign(PROJECTION_MATRIX[1][1]) * f;
	} else {
		float t = TIME * 1.7 + pied.x * 0.35 + pied.z * 0.22;
		float force = haut * haut * 0.030 + 0.006 * haut;
		VERTEX.x += (sin(t) + 0.45 * sin(t * 2.3 + hasard * 6.0)) * force;
		VERTEX.z += cos(t * 0.8 + hasard * 6.0) * force * 0.7;
		VERTEX.y -= soif * haut * haut * 0.12;
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	float clair = dot(c, vec3(0.3, 0.6, 0.1));
	vec3 vert = jeune * (0.35 + clair * 1.6) * 0.62;
	c = mix(c, vert, verdeur);
	c = mix(c, vec3(0.42, 0.33, 0.12) * (0.4 + clair * 1.5), soif * 0.65);
	c *= mix(0.80, 1.12, hasard) * mix(0.72, 1.06, smoothstep(0.0, 0.35, haut));
	c *= 1.0 - 0.16 * smoothstep(0.10, 0.0, abs(UV.x - 0.5));          // la nervure
	ALBEDO = c;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * 0.55);
	BACKLIGHT = c * vec3(0.85, 0.95, 0.45);
	ROUGHNESS = 0.62;
	SPECULAR = 0.25;
}
