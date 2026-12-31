shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// Une bulle d'air : presque invisible au milieu, un liseré clair au bord, un petit reflet.
void fragment() {
	float n = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bord = pow(1.0 - n, 2.6);
	float reflet = smoothstep(0.90, 0.97, dot(NORMAL, normalize(vec3(-0.35, 0.65, 0.68))));
	ALBEDO = vec3(0.62, 0.86, 0.92);
	ALPHA = clamp(bord * 0.62 + reflet * 0.75 + 0.03, 0.0, 1.0) * 0.8;
}
