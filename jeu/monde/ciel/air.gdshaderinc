// La couleur du ciel bleu et la façon de ranger la voûte du ciel dans une image carrée.
// Distances en kilomètres. Partagé par ciel.gdshader (ce qu'on voit) et nuages.gdshader (qui dessine les cartes).

const float RAYON = 3200.0;                 // la Terre, un peu plus petite que la vraie : les nuages plongent joliment vers l'horizon
const vec2 VENT = vec2(0.0129, 0.0077);     // km par seconde, même direction que le vent dans les arbres
const vec3 HORIZON = vec3(0.490, 0.620, 0.740);

// Le ciel sans nuages. d : où on regarde, s : où est le soleil.
vec3 air(vec3 d, vec3 s) {
	float h = max(d.y, 0.0);
	float mu = dot(d, s);

	vec3 c = vec3(0.020, 0.096, 0.330);                                    // tout en haut : bleu profond
	c = mix(c, vec3(0.078, 0.262, 0.610), exp(-h * 1.7));
	c = mix(c, vec3(0.235, 0.455, 0.750), exp(-h * 4.2));
	c = mix(c, vec3(0.500, 0.640, 0.760), exp(-h * 11.0));                 // en bas : l'air chargé d'humidité, presque blanc
	c *= 0.93 + 0.13 * mu;

	// lumière du soleil diffusée par l'air
	float m = max(mu, 0.0);
	c += vec3(1.0, 0.90, 0.74) * pow(m, 5.0) * 0.08;
	return mix(c, HORIZON, smoothstep(0.030, 0.0, d.y));
}

// L'éblouissement autour du soleil : on le voit dans le ciel, mais il n'éclaire pas la brume (sinon tout blanchit).
vec3 eblouit(vec3 d, vec3 s) {
	float m = max(dot(d, s), 0.0);
	return vec3(1.0, 0.92, 0.78) * (pow(m, 14.0) * 0.26 + pow(m, 110.0) * 0.8 + pow(m, 700.0) * 2.6);
}

// La moitié haute du ciel, dépliée dans un carré : horizon sur les bords, zénith au centre.
vec2 vers_carte(vec3 d) {
	vec2 p = d.xz / (abs(d.x) + abs(d.y) + abs(d.z));
	return vec2(p.x + p.y, p.x - p.y) * 0.5 + 0.5;
}

vec3 depuis_carte(vec2 uv) {
	vec2 t = uv * 2.0 - 1.0;
	vec2 p = vec2(t.x + t.y, t.x - t.y) * 0.5;
	return normalize(vec3(p.x, max(1.0 - abs(p.x) - abs(p.y), 0.0), p.y));
}

// Distance jusqu'à une altitude, en suivant la direction d.
float jusqu_a(float altitude, float montee) {
	float b = RAYON * montee;
	return -b + sqrt(b * b + 2.0 * RAYON * altitude + altitude * altitude);
}
