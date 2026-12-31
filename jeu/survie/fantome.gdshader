shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;
// La pièce qu'on s'apprête à poser : transparente, avec des contours clairs.
uniform vec3 couleur : source_color = vec3(0.30, 1.0, 0.42);

void fragment() {
	float bord = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5);
	float trame = 0.5 + 0.5 * sin((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y * 26.0 - TIME * 3.0);
	ALBEDO = couleur * (0.55 + 0.45 * bord);
	ALPHA = 0.20 + 0.38 * bord + 0.05 * trame;
}
