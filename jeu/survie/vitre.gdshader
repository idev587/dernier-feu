shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Une vitre : presque invisible de face, elle se voit de biais, avec les reflets du ciel. L'opacité est écrite dans les sommets.
uniform vec3 teinte : source_color = vec3(1.0);
uniform float champ = 0.0;
instance uniform vec4 voile : source_color, instance_index(0) = vec4(0.0);

void vertex() {
	if (champ > 0.0 && PROJECTION_MATRIX[3][3] == 0.0) {
		float f = 1.0 / tan(radians(champ) * 0.5);
		PROJECTION_MATRIX[0][0] = PROJECTION_MATRIX[0][0] / abs(PROJECTION_MATRIX[1][1]) * f;
		PROJECTION_MATRIX[1][1] = sign(PROJECTION_MATRIX[1][1]) * f;
	}
}

void fragment() {
	float bord = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = mix(COLOR.rgb * teinte * 0.55, voile.rgb, voile.a);
	ALPHA = clamp(COLOR.a + bord * 0.45 + voile.a * 0.4, 0.0, 1.0);
	ROUGHNESS = 0.05;
	SPECULAR = 0.65;
}
