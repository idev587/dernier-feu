shader_type canvas_item;
render_mode unshaded;
// Rend l'image plus nette, et assombrit doucement les coins comme un objectif de caméra.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_nearest;
uniform float nettete = 0.55;
uniform float coins = 0.42;
uniform float sous_l_eau = 0.0;           // 1 : la caméra est sous la surface, l'image ondule et vire au bleu-vert

void fragment() {
	vec2 e = SCREEN_PIXEL_SIZE;
	vec2 ici = SCREEN_UV;
	if (sous_l_eau > 0.0) {
		vec2 bord = smoothstep(0.0, 0.04, ici) * smoothstep(1.0, 0.96, ici);
		ici += vec2(sin(ici.y * 17.0 + TIME * 1.5), cos(ici.x * 13.0 + TIME * 1.2)) * 0.0028 * sous_l_eau * bord.x * bord.y;
	}
	vec3 c = texture(ecran, ici).rgb;
	vec3 a = texture(ecran, ici + vec2(e.x, 0.0)).rgb;
	vec3 b = texture(ecran, ici - vec2(e.x, 0.0)).rgb;
	vec3 d = texture(ecran, ici + vec2(0.0, e.y)).rgb;
	vec3 f = texture(ecran, ici - vec2(0.0, e.y)).rgb;
	// on ne dépasse jamais le plus clair ni le plus sombre des voisins de beaucoup : pas de liseré blanc
	vec3 bas = min(c, min(min(a, b), min(d, f)));
	vec3 haut = max(c, max(max(a, b), max(d, f)));
	vec3 net = c + (c - (a + b + d + f) * 0.25) * nettete;
	c = clamp(net, bas - 0.035, haut + 0.035);
	if (sous_l_eau > 0.0) {
		float l = dot(c, vec3(0.30, 0.55, 0.15));
		c = mix(c, mix(vec3(l), c, 0.72) * vec3(0.66, 1.02, 1.10), sous_l_eau);
	}
	vec2 v = (SCREEN_UV - 0.5) * vec2(1.0, 0.86);
	c *= 1.0 - coins * smoothstep(0.30, 0.78, length(v));
	COLOR = vec4(c, 1.0);
}
