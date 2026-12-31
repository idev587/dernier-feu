shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Le point faible : un petit éclat doré qui respire, avec un anneau qui se referme. On y vise pour un gros coup.

global uniform vec4 jour;
instance uniform float ne = 0.0;            // 0 : il apparaît, 1 : il est là
instance uniform float eclate = 0.0;        // 0 : intact, 1 : on vient de le frapper

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float l = length(p);
	float bat = 0.5 + 0.5 * sin(TIME * 5.2);
	// une étoile à quatre branches, fine
	float a = max(exp(-abs(p.x) * 34.0) * exp(-abs(p.y) * 3.6), exp(-abs(p.y) * 34.0) * exp(-abs(p.x) * 3.6));
	float coeur = exp(-l * l * 46.0);
	float rayon = mix(0.92, mix(0.40, 0.46, bat), smoothstep(0.0, 1.0, ne));
	float anneau = exp(-pow((l - rayon) * 26.0, 2.0));
	float halo = exp(-l * l * 5.0) * 0.16;
	float onde = exp(-pow((l - eclate * 1.05) * 11.0, 2.0)) * (1.0 - eclate) * step(0.001, eclate);
	float la = smoothstep(0.0, 0.5, ne) * (1.0 - smoothstep(0.0, 0.35, eclate));
	float f = (a * 0.85 + coeur * 1.3 + anneau * 0.75 + halo) * la + onde * 2.4;
	f *= smoothstep(1.0, 0.8, l);
	vec3 or_ = mix(vec3(1.0, 0.62, 0.20), vec3(1.0, 0.86, 0.55), clamp(coeur + a * 0.4 + eclate, 0.0, 1.0));
	ALBEDO = or_ * f * mix(0.45, 1.45, jour.x);
}
