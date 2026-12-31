shader_type spatial;
// Verre, cristal, nacre, résine : lisse et brillant. La couleur et la lueur (canal alpha) sont écrites dans les sommets.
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
	vec3 c = COLOR.rgb * teinte;
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = c;
	ROUGHNESS = 0.14;
	SPECULAR = 0.62;
	EMISSION = c * COLOR.a * (1.0 + bord * 1.4);
	BACKLIGHT = c * 0.35;
}
