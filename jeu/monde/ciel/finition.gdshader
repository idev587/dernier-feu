shader_type canvas_item;
render_mode unshaded;
// Rend l'image plus nette, et assombrit doucement les coins comme un objectif de caméra.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_nearest;
uniform float nettete = 0.55;
uniform float coins = 0.42;

void fragment() {
	vec2 e = SCREEN_PIXEL_SIZE;
	vec3 c = texture(ecran, SCREEN_UV).rgb;
	vec3 a = texture(ecran, SCREEN_UV + vec2(e.x, 0.0)).rgb;
	vec3 b = texture(ecran, SCREEN_UV - vec2(e.x, 0.0)).rgb;
	vec3 d = texture(ecran, SCREEN_UV + vec2(0.0, e.y)).rgb;
	vec3 f = texture(ecran, SCREEN_UV - vec2(0.0, e.y)).rgb;
	// on ne dépasse jamais le plus clair ni le plus sombre des voisins de beaucoup : pas de liseré blanc
	vec3 bas = min(c, min(min(a, b), min(d, f)));
	vec3 haut = max(c, max(max(a, b), max(d, f)));
	vec3 net = c + (c - (a + b + d + f) * 0.25) * nettete;
	c = clamp(net, bas - 0.035, haut + 0.035);
	vec2 v = (SCREEN_UV - 0.5) * vec2(1.0, 0.86);
	c *= 1.0 - coins * smoothstep(0.30, 0.78, length(v));
	COLOR = vec4(c, 1.0);
}
