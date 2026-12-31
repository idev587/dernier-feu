shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://monde/ciel/air.gdshaderinc"
// La lueur du dernier feu, vue de loin : elle garde une taille lisible, même à deux kilomètres.
uniform float force = 1.0;
varying float d;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	d = distance(c, CAMERA_POSITION_WORLD);
	float g = 7.0 + d * 0.055;
	c.y += 28.0 * smoothstep(90.0, 260.0, d);        // de loin, elle dépasse du bord du cratère
	VERTEX = VERTEX * g;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(c, 1.0));
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = exp(-r * r * 5.5) * 0.5 + exp(-r * r * 60.0) * 1.6 * smoothstep(60.0, 300.0, d);
	ALBEDO = vec3(1.0, 0.46, 0.14) * a * (1.0 - smoothstep(0.85, 1.0, r)) * force * mix(0.55, 0.16, jour.x) * smoothstep(12.0, 60.0, d);
}
