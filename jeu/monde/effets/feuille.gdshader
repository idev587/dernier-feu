shader_type spatial;
render_mode cull_disabled;
// Une feuille (ou un pétale) qui vole. L'image contient les 8 espèces : 4 colonnes, 2 rangées.
uniform sampler2D images : source_color, filter_linear_mipmap;
uniform int espece = 0;
void vertex() {
	UV = (UV + vec2(float(espece % 4), float(espece / 4))) * vec2(0.25, 0.5);
	VERTEX.y += VERTEX.x * VERTEX.x * 4.0;             // légèrement creusée
}
void fragment() {
	vec4 c = texture(images, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALBEDO = c.rgb * COLOR.r * 1.15;
	BACKLIGHT = c.rgb * 0.5;
	ROUGHNESS = 0.65;
	SPECULAR = 0.25;
}
