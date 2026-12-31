// La couleur du ciel et la façon de ranger la voûte du ciel dans une image carrée.
// Distances en kilomètres. Partagé par ciel.gdshader (ce qu'on voit), nuages.gdshader (qui dessine les cartes) et l'eau.
// L'heure et le temps qu'il fait viennent de journee.gd.

global uniform vec4 jour;                   // clarté du jour, lueur du soir ou du matin, étoiles, ciel couvert
global uniform vec3 soleil_vrai;            // où est le soleil, même sous l'horizon

const float RAYON = 3200.0;                 // la Terre, un peu plus petite que la vraie : les nuages plongent joliment vers l'horizon
const vec2 VENT = vec2(0.0129, 0.0077);     // km par seconde, même direction que le vent dans les arbres
const vec3 HORIZON = vec3(0.490, 0.620, 0.740);

// Ce qui n'est éclairé par aucune lampe (écume, eau trouble, cascade) suit la clarté du jour.
float clarte_du_jour() { return mix(0.030, 1.0, jour.x) * mix(1.0, 0.72, jour.w); }

// La lueur du soir : orange du côté du soleil, rose et mauve de l'autre.
vec3 lueur(vec3 d, float h) {
	float vers = 0.5 + 0.5 * dot(normalize(d.xz + 0.0001), normalize(soleil_vrai.xz + 0.0001));
	vec3 c = mix(vec3(0.030, 0.062, 0.175), vec3(0.150, 0.150, 0.290), exp(-h * 2.6));
	c = mix(c, mix(vec3(0.330, 0.235, 0.310), vec3(0.900, 0.400, 0.190), vers * vers), exp(-h * 6.5));
	return mix(c, mix(vec3(0.400, 0.290, 0.330), vec3(1.350, 0.560, 0.170), vers * vers * vers), exp(-h * 18.0));
}

vec3 horizon(vec3 d) {
	vec3 c = mix(vec3(0.0125, 0.0205, 0.0430), HORIZON, jour.x);
	c = mix(c, lueur(d, 0.0), jour.y * 0.75);
	return mix(c, vec3(0.42, 0.47, 0.52) * mix(0.035, 1.0, jour.x), jour.w * 0.85);
}

// Le ciel sans nuages. d : où on regarde.
vec3 air(vec3 d) {
	float h = max(d.y, 0.0);
	float mu = dot(d, soleil_vrai);

	vec3 c = vec3(0.020, 0.096, 0.330);                                    // tout en haut : bleu profond
	c = mix(c, vec3(0.078, 0.262, 0.610), exp(-h * 1.7));
	c = mix(c, vec3(0.235, 0.455, 0.750), exp(-h * 4.2));
	c = mix(c, vec3(0.500, 0.640, 0.760), exp(-h * 11.0));                 // en bas : l'air chargé d'humidité, presque blanc
	c *= 0.93 + 0.13 * mu;

	// lumière du soleil diffusée par l'air
	float m = max(mu, 0.0);
	c += vec3(1.0, 0.90, 0.74) * pow(m, 5.0) * 0.08;

	vec3 nuit = mix(vec3(0.0022, 0.0042, 0.0125), vec3(0.0125, 0.0205, 0.0430), exp(-h * 3.6));
	c = mix(nuit, c, jour.x);
	c = mix(c, lueur(d, h), jour.y * 0.85);
	c = mix(c, vec3(0.30, 0.345, 0.390) * mix(0.030, 1.0, jour.x), jour.w * 0.90);
	return mix(c, horizon(d), smoothstep(0.030, 0.0, d.y));
}

// L'éblouissement autour du soleil : on le voit dans le ciel, mais il n'éclaire pas la brume (sinon tout blanchit).
vec3 eblouit(vec3 d) {
	float m = max(dot(d, soleil_vrai), 0.0);
	float leve = smoothstep(-0.10, 0.04, soleil_vrai.y) * (1.0 - jour.w);
	vec3 c = mix(vec3(1.0, 0.42, 0.12), vec3(1.0, 0.92, 0.78), smoothstep(0.02, 0.32, soleil_vrai.y));
	return c * (pow(m, 14.0) * 0.26 + pow(m, 110.0) * 0.8 + pow(m, 700.0) * 2.6) * leve;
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
