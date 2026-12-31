shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// La boule de feu d'une explosion : toujours face à nous, blanche au milieu, orange et déchirée au bord.
uniform float force = 1.0;

void vertex() {
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * e, INV_VIEW_MATRIX[1] * e, INV_VIEW_MATRIX[2] * e, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float a = atan(p.y, p.x);
	float l = length(p) * (1.0 + 0.10 * sin(a * 7.0 + 1.3) + 0.07 * sin(a * 13.0) + 0.05 * sin(a * 23.0 + 2.0));
	float f = exp(-l * l * 5.5) * smoothstep(1.0, 0.7, l);
	ALBEDO = (mix(vec3(1.0, 0.30, 0.06), vec3(1.0, 0.82, 0.52), smoothstep(0.25, 0.85, f * force)) * f * 5.0) * force;
}
