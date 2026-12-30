// Les couleurs du pré, partagées par le sol et par l'herbe : au loin, on ne voit pas où l'herbe s'arrête.

float alea(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(alea(i), alea(i + vec2(1.0, 0.0)), f.x);
	float b = mix(alea(i + vec2(0.0, 1.0)), alea(i + vec2(1.0, 1.0)), f.x);
	return mix(a, b, f.y);
}

float taches(vec2 p) {
	return bruit(p) * 0.55 + bruit(p * 2.3 + 7.1) * 0.28 + bruit(p * 5.1 + 3.7) * 0.17;
}

vec3 couleur_du_pre(vec2 p) {
	float z = bruit(p * 0.35) * 0.6 + bruit(p * 1.7) * 0.4;
	vec3 c = mix(vec3(0.056, 0.108, 0.022), vec3(0.136, 0.182, 0.044), z);
	return c * mix(0.88, 1.12, bruit(p * 0.06 + 30.0));
}

// 1 = de la terre se voit, 0 = herbe partout
float terre_nue(vec2 p) {
	return smoothstep(0.66, 0.80, taches(p * 0.22 + 60.0) * 0.75 + taches(p * 1.4) * 0.25);
}

// L'herbe change selon le biome. t : sec, rose, automne, humide · foret : 0 à 1
vec3 couleur_du_biome(vec2 p, vec4 t, float foret) {
	vec3 c = couleur_du_pre(p);
	float n = bruit(p * 0.09 + 11.0) * 0.6 + bruit(p * 0.41 + 5.0) * 0.4;
	c = mix(c, c * vec3(0.72, 0.86, 0.80), foret * 0.75);
	c = mix(c, mix(vec3(0.225, 0.180, 0.052), vec3(0.330, 0.255, 0.085), n), t.r * (0.72 + 0.28 * n));
	c = mix(c, c * vec3(1.02, 1.12, 1.00), t.g * 0.8);
	c = mix(c, mix(vec3(0.165, 0.150, 0.030), vec3(0.235, 0.150, 0.030), n), t.b * (0.25 + 0.40 * n));
	return c;
}
