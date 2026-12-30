// L'arbre tombé perd ses branches : il ne reste que le tronc, avec des moignons cassés.
// À inclure après entaille.gdshaderinc.
//
// reste : 1 = arbre entier, 0 = tronc nu, -1 = plus rien.

uniform vec4 tronc[16];                     // le milieu du tronc de bas en haut : x, y, z, et son rayon
uniform int tronc_points = 0;               // 0 : arbre debout ou souche
uniform float agite = 1.0;                  // 0 : le vent ne le fait plus bouger

const float DENTS_DU_HAUT = 0.16;

// Le point du tronc le plus proche, et le rayon à cet endroit.
vec4 au_milieu(vec3 p) {
	vec4 proche = tronc[0];
	float d = 1e9;
	for (int i = 0; i < tronc_points - 1; i++) {
		vec3 ab = tronc[i + 1].xyz - tronc[i].xyz;
		float t = clamp(dot(p - tronc[i].xyz, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
		vec4 q = mix(tronc[i], tronc[i + 1], t);
		float x = distance(p, q.xyz) - q.w;
		if (x < d) { d = x; proche = q; }
	}
	return proche;
}

// Vrai si ce morceau a disparu.
bool disparu(vec3 p, float reste) {
	float grain = bruit3((p + 3.0) * vec3(26.0, 11.0, 26.0));
	if (tronc_points == 0) {
		float loin = smoothstep(0.10, 2.4, length(p.xz) + max(p.y - 2.0, 0.0) * 0.45);
		return grain * 0.42 + (1.0 - loin) * 0.58 < 1.0 - reste;
	}
	vec4 q = au_milieu(p);
	float moignon = 0.045 + q.w * 0.22 + bruit3((p + 5.0) * vec3(34.0, 34.0, 34.0)) * 0.09;
	float dehors = max(distance(p, q.xyz) - q.w - moignon, p.y - dents_a(p.xz, tronc[tronc_points - 1].y, DENTS_DU_HAUT));
	if (dehors > 0.0) {
		float loin = smoothstep(0.0, 2.2, dehors);
		return grain * 0.42 + (1.0 - loin) * 0.58 < 1.001 - reste;
	}
	return grain < -reste * 1.02 - 0.01;
}
