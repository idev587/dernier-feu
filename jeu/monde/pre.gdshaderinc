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
	vec3 c = mix(vec3(0.048, 0.120, 0.022), vec3(0.130, 0.205, 0.040), z);
	return c * mix(0.88, 1.12, bruit(p * 0.06 + 30.0));
}

// 1 = de la terre se voit, 0 = herbe partout
float terre_nue(vec2 p) {
	return smoothstep(0.66, 0.80, taches(p * 0.22 + 60.0) * 0.75 + taches(p * 1.4) * 0.25);
}
