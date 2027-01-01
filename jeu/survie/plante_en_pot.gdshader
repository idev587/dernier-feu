shader_type spatial;
render_mode cull_disabled;
// Les feuilles d'une plante en pot : la photo est découpée autour de chaque feuille, et la lumière passe un peu au travers.
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 teinte : source_color = vec3(1.0);
instance uniform vec4 voile : source_color, instance_index(0) = vec4(0.0);

void fragment() {
	vec4 c = texture(couleur, UV);
	vec3 r = texture(relief, UV).rgb;
	ALBEDO = mix(c.rgb * teinte, voile.rgb, voile.a);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	NORMAL_MAP = vec3(r.rg, 1.0);
	ROUGHNESS = clamp(r.b, 0.35, 1.0);
	SPECULAR = 0.3;
	BACKLIGHT = c.rgb * 0.45;
}
