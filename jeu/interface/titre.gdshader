shader_type canvas_item;
// Les lettres du titre : claires en haut, rougeoyantes en bas, avec la chaleur qui bouge un peu.
uniform float taille = 100.0;
varying vec2 p;

float al(vec2 q) { q = fract(q * vec2(123.34, 345.45)); q += dot(q, q + 34.345); return fract(q.x * q.y); }
float br(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(al(i), al(i + vec2(1.0, 0.0)), f.x), mix(al(i + vec2(0.0, 1.0)), al(i + vec2(1.0)), f.x), f.y);
}

void vertex() { p = VERTEX / taille; }

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	// les lettres vont d'environ 0,35 (haut) à 1,1 (pied) fois la taille de la police
	float bas = smoothstep(0.55, 1.12, p.y + (br(vec2(p.x * 3.0, p.y * 4.0 - TIME * 0.35)) - 0.5) * 0.34);
	vec3 feu = mix(vec3(1.0, 0.93, 0.82), vec3(1.0, 0.56, 0.17), smoothstep(0.05, 0.65, bas));
	feu = mix(feu, vec3(0.86, 0.20, 0.05), smoothstep(0.62, 1.0, bas));
	float clair = step(0.5, COLOR.r + COLOR.g);          // l'ombre portée reste noire
	COLOR = vec4(mix(c.rgb, feu, clair), c.a);
}
