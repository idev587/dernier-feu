// Ce que les coups font au tronc : des creux dans le bois, puis la cassure en dents.
// Partagé par l'écorce, la souche et le bout cassé, pour que tout s'emboîte.

instance uniform vec4 coup_1 : instance_index(1) = vec4(0.0);      // xyz : où (repère de l'arbre), w : profondeur en mètres
instance uniform vec4 coup_2 : instance_index(2) = vec4(0.0);
instance uniform vec4 coup_3 : instance_index(3) = vec4(0.0);
instance uniform vec4 coup_4 : instance_index(4) = vec4(0.0);
instance uniform vec4 coupe : instance_index(5) = vec4(0.0);       // x : hauteur, y : 1 garde le haut, -1 garde le bas, 0 entier, z : taille des dents

float hasard3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float bruit3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hasard3(i), hasard3(i + vec3(1, 0, 0)), f.x), mix(hasard3(i + vec3(0, 1, 0)), hasard3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hasard3(i + vec3(0, 0, 1)), hasard3(i + vec3(1, 0, 1)), f.x), mix(hasard3(i + vec3(0, 1, 1)), hasard3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float creux(vec3 p, vec4 c, float bord) {
	if (c.w <= 0.0) return 0.0;
	float rayon = 0.055 + c.w * 1.05;
	float d = length((p - c.xyz) * vec3(1.0, 0.62, 1.0)) / rayon + bord;
	return c.w * (1.0 - smoothstep(0.30, 1.0, d));
}

// Profondeur du creux en un point du tronc (repère de l'arbre), en mètres.
float entaille(vec3 p) {
	if (coup_1.w <= 0.0) return 0.0;
	vec3 q = p + 5.0;
	float bord = (bruit3(q * vec3(30.0, 8.0, 30.0)) - 0.5) * 0.62 + (bruit3(q * vec3(85.0, 14.0, 85.0)) - 0.5) * 0.36;
	return max(max(creux(p, coup_1, bord), creux(p, coup_2, bord)), max(creux(p, coup_3, bord), creux(p, coup_4, bord)));
}

// Hauteur de la cassure : des dents de bois arraché, plus longues par endroits.
float dents_a(vec2 p, float hauteur, float taille) {
	vec3 q = vec3(p + 3.0, hauteur);
	float a = bruit3(q * vec3(17.0, 17.0, 1.0));
	float b = bruit3(q * vec3(48.0, 48.0, 1.0) + 9.0);
	return hauteur + taille * (a * a * 2.1 + b * 0.55 - 0.75);
}

float dents(vec2 p) { return dents_a(p, coupe.x, coupe.z); }

// Fibres arrachées : 0 dans une fente, 1 sur une crête. Elles suivent le tronc.
float fibres(vec3 p) {
	vec3 q = p + 7.0;
	float ondule = bruit3(q * vec3(14.0, 6.0, 14.0)) * 0.035;                 // elles ne sont pas toutes droites
	q.xz += ondule;
	float a = 1.0 - abs(bruit3(q * vec3(75.0, 3.4, 75.0)) * 2.0 - 1.0);
	float b = 1.0 - abs(bruit3(q * vec3(210.0, 7.0, 210.0)) * 2.0 - 1.0);
	float c = bruit3(q * vec3(520.0, 16.0, 520.0));
	return clamp((1.0 - a * a * a) * 0.50 + (1.0 - b * b) * 0.30 + c * 0.20, 0.0, 1.0);
}

// Bois frais : clair sur les crêtes, sombre dans les fentes. prof : 0 en surface, 1 au fond.
vec3 bois_frais(vec3 p, float prof) {
	float f = fibres(p);
	float large = bruit3((p + 2.0) * vec3(26.0, 2.6, 26.0));
	vec3 c = mix(vec3(0.68, 0.455, 0.235), vec3(0.47, 0.265, 0.115), smoothstep(0.25, 1.0, prof));
	c = mix(c * vec3(0.26, 0.20, 0.15), c, smoothstep(0.10, 0.62, f));
	return c * mix(0.80, 1.18, large) * mix(0.92, 1.22, smoothstep(0.7, 1.0, f));
}
