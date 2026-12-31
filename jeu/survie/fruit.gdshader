shader_type spatial;
// Fruits, baies, graines : une peau lisse, un peu de lumière qui traverse.
uniform vec3 teinte : source_color = vec3(1.0);
uniform float champ = 0.0;

void vertex() {
	if (champ > 0.0 && PROJECTION_MATRIX[3][3] == 0.0) {
		float f = 1.0 / tan(radians(champ) * 0.5);
		PROJECTION_MATRIX[0][0] = PROJECTION_MATRIX[0][0] / abs(PROJECTION_MATRIX[1][1]) * f;
		PROJECTION_MATRIX[1][1] = sign(PROJECTION_MATRIX[1][1]) * f;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * teinte;
	ROUGHNESS = 0.36;
	SPECULAR = 0.45;
	BACKLIGHT = ALBEDO * 0.25;
}
