shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Le cercle clair autour de la plante qu'on va cueillir.
uniform float force = 0.0;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float trait = smoothstep(0.80, 0.88, r) * smoothstep(0.99, 0.91, r);
	float dedans = smoothstep(1.0, 0.0, r) * 0.10;
	ALBEDO = vec3(1.0, 0.92, 0.72);
	ALPHA = ((trait * 0.62 + dedans) * force) * 0.62;
}
