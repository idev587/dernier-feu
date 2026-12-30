shader_type spatial;
render_mode blend_add, cull_disabled, depth_draw_never, ambient_light_disabled, specular_disabled, fog_disabled;
// Un grain de pollen : on ne le voit que là où le soleil passe, comme la poussière dans un rayon de lumière.
varying flat float proche;

void vertex() {
	float g = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * g, INV_VIEW_MATRIX[1] * g, INV_VIEW_MATRIX[2] * g, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	float d = -(MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).z;
	proche = smoothstep(0.5, 1.6, d) * (1.0 - smoothstep(8.0, 13.0, d));
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(1.0, 0.92, 0.72);
	ALPHA = (1.0 - smoothstep(0.25, 1.0, r)) * COLOR.a * proche * 0.55;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * 0.22;
}
