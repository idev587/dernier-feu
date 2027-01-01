shader_type spatial;
render_mode cull_disabled;
// Le toupet de la queue et du front : des mèches découpées dans des rubans.
uniform sampler2D meche : repeat_disable, filter_linear_mipmap_anisotropic;
instance uniform vec4 robe : source_color, instance_index(0) = vec4(0.045, 0.035, 0.030, 1.0);          // la queue
instance uniform vec4 fond : source_color, instance_index(1) = vec4(0.045, 0.035, 0.030, 1.0);          // le front

void fragment() {
	vec4 m = texture(meche, UV);
	ALPHA = m.a * 1.3;
	ALPHA_SCISSOR_THRESHOLD = 0.32;
	vec3 c = mix(fond.rgb, robe.rgb, COLOR.r);
	ALBEDO = c * mix(0.55, 1.5, m.r) * mix(0.6, 1.1, UV.y);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = 0.62;
	SPECULAR = 0.3;
	BACKLIGHT = c * 0.4;
}
