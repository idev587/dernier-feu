shader_type canvas_item;
// La carte de l'île : ce qu'on n'a pas encore vu est caché sous une brume de papier sombre.
uniform sampler2D vu : filter_linear, repeat_disable;
uniform float zoom = 1.0;
uniform vec2 centre = vec2(0.5);

float alea(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(alea(i), alea(i + vec2(1.0, 0.0)), f.x), mix(alea(i + vec2(0.0, 1.0)), alea(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 u = (UV - 0.5) / zoom + centre;
	vec3 c = texture(TEXTURE, u).rgb;
	float n = bruit(u * 34.0) * 0.55 + bruit(u * 90.0) * 0.30 + bruit(u * 240.0) * 0.15;
	float d = smoothstep(0.34, 0.58, texture(vu, u).r + (n - 0.5) * 0.42);
	vec3 brume = mix(vec3(0.105, 0.125, 0.135), vec3(0.175, 0.195, 0.200), bruit(u * 9.0) * 0.6 + n * 0.4);
	// un quadrillage très léger, comme sur un vieux papier de marin
	vec2 g = abs(fract(u * 11.0) - 0.5);
	brume += 0.022 * smoothstep(0.492, 0.5, max(g.x, g.y));
	c = mix(brume, c, d);
	c = mix(c, vec3(0.06, 0.07, 0.07), (1.0 - abs(d * 2.0 - 1.0)) * 0.35);
	// coins ronds et bord assombri
	vec2 q = abs(UV - 0.5) * 2.0;
	float coin = length(max(q - 0.965, 0.0)) - 0.035;
	c *= 1.0 - 0.35 * smoothstep(0.86, 1.0, max(q.x, q.y));
	COLOR = vec4(c, 1.0 - smoothstep(-0.002, 0.002, coin));
}
