shader_type spatial;
// Bois scié : planches et éclats. Les fibres suivent la longueur (x).
varying vec3 p;
varying vec3 nor;
varying float graine;
uniform float clair = 1.0;
uniform bool evite_les_yeux = false;     // un éclat collé à la caméra boucherait la vue : il rétrécit en approchant
global uniform vec3 oeil;

float al(vec3 q) { q = fract(q * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.x + q.y) * q.z); }
float br(vec3 q) {
	vec3 i = floor(q); vec3 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(al(i), al(i + vec3(1,0,0)), f.x), mix(al(i + vec3(0,1,0)), al(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(al(i + vec3(0,0,1)), al(i + vec3(1,0,1)), f.x), mix(al(i + vec3(0,1,1)), al(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	p = VERTEX;
	nor = NORMAL;
	if (evite_les_yeux) VERTEX *= smoothstep(0.32, 0.75, distance(MODEL_MATRIX[3].xyz, oeil));
	graine = fract(COLOR.r * 7.7 + float(INSTANCE_ID) * 0.37 + MODEL_MATRIX[3].x * 0.0);
}

void fragment() {
	vec3 q = p + vec3(graine * 13.0 + 3.0, graine * 5.0 + 1.0, graine * 9.0 + 2.0);

	// Un nœud de temps en temps : les veines le contournent.
	vec2 n = vec2(fract(q.x * 6.0) - 0.5, (p.z + 0.010) * 26.0);
	float noeud = exp(-dot(n, n) * 34.0) * step(0.45, al(floor(vec3(q.x * 6.0, 1.0, 2.0))));

	// Cernes : le centre de l'arbre est un peu sous la planche.
	float r = length(vec2(q.z - 2.0 + (br(vec3(q.x * 9.0, 0.0, 3.0)) - 0.5) * 0.010 + noeud * 0.006, p.y + 0.030));
	float cernes = fract(r * 210.0 + br(vec3(q.x * 16.0, q.y * 60.0, q.z * 60.0)) * 1.1);
	cernes = smoothstep(0.0, 0.75, cernes) * (1.0 - smoothstep(0.90, 1.0, cernes));
	float fibre = br(vec3(q.x * 26.0, q.y * 900.0, q.z * 900.0)) * 0.6 + br(vec3(q.x * 60.0, q.y * 1900.0, q.z * 1900.0)) * 0.4;

	vec3 c = mix(vec3(0.62, 0.385, 0.185), vec3(0.40, 0.205, 0.080), cernes * 0.75);
	c *= mix(0.74, 1.20, fibre);
	c = mix(c, vec3(0.16, 0.070, 0.028), noeud * 0.85);
	c = mix(c, c * vec3(0.72, 0.66, 0.60), smoothstep(0.7, 0.95, abs(nor.x)));          // bouts coupés, plus sombres
	ALBEDO = c * mix(0.88, 1.12, graine) * clair * (0.88 + 0.24 * br(q * vec3(9.0, 30.0, 30.0)));
	ROUGHNESS = mix(0.62, 0.82, fibre);
	SPECULAR = 0.3;
}
