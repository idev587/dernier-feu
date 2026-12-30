shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://monde/carte/carte.gdshaderinc"
#include "res://monde/pre.gdshaderinc"
#include "res://monde/carte/sols.gdshaderinc"
#include "res://monde/carte/matieres.gdshaderinc"
#include "res://monde/carte/lumiere_du_relief.gdshaderinc"
// Les pierres géantes : la même roche que les falaises autour, avec de la mousse sur les replats, des coulures sombres
// et un pied qui se fond dans le sol. UV.x : le creux (0 : au fond d'une fissure, 1 : à découvert).

global uniform vec3 oeil;

varying vec3 monde;
varying vec3 nm;
varying flat vec4 lieu;                     // marais, volcan, pic rouge, sentier
varying flat vec4 autour;                   // séquoias, neige, soleil, forêt
varying float pied;                         // hauteur au-dessus du sol

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	vec2 uv = sur_la_carte(c.xz);
	lieu = textureLod(carte_lieux, uv, 1.0);
	vec4 l = textureLod(carte_lumiere, uv, 1.0);
	autour = vec4(textureLod(carte_teintes, uv, 1.0).r, l.a, l.r, textureLod(carte_biomes, uv, 1.0).b);
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	pied = monde.y - hauteur(monde.xz);
}

void fragment() {
	vec3 N = normalize(nm);
	float loin = distance(monde, oeil);
	float n1 = bruit(monde.xz * 0.21 + 3.0);
	float n2 = bruit(monde.xz * 0.9 + monde.y * 0.7);
	float choix = bruit(monde.xz * 0.55 + 90.0);
	Matiere m = roche_d_ici(monde, N, loin, lieu, autour.x, n1);
	m.n.xy *= 1.6;

	// la pluie a laissé des traînées sombres sur les côtés ; le dessus est plus clair
	float trainee = bruit(vec2(monde.x * 0.9 + monde.z * 0.8, monde.y * 0.11)) * 0.6 + bruit(vec2(monde.x * 2.7 - monde.z * 2.3, monde.y * 0.25)) * 0.4;
	m.c *= mix(1.0, 0.52, smoothstep(0.44, 0.74, trainee) * (1.0 - smoothstep(0.35, 0.85, N.y)));
	m.c *= mix(1.0, 1.18, smoothstep(0.35, 0.9, N.y));

	// mousse et terre sur les replats, là où il ne fait ni trop froid ni trop sec
	float replat = smoothstep(0.62, 0.86, N.y + (n2 - 0.5) * 0.35 + (m.h - 0.5) * 0.25) * (1.0 - max(lieu.g, autour.x));
	if (replat > 0.01) {
		Matiere a = lis(S_MOUSSE, monde.xz, loin, choix);
		a.c = a.c / SOL_MOYENNE[S_MOUSSE] * couleur_du_biome(monde.xz, vec4(autour.x, 0.0, 0.0, 0.0), autour.w) * mix(0.80, 1.05, n1);
		m = mele(m, a, replat * mix(0.95, 0.55, lieu.b), 0.2);
	}
	// le bas prend la couleur du sol
	float bas = 1.0 - smoothstep(0.1, 1.5, pied + (n2 - 0.5) * 0.9);
	m.c *= mix(1.0, 0.55, bas);

	float neige = neige_posee(autour.y, N.y, n2 * 0.7 + m.h * 0.3);
	m.c = mix(m.c, BLANC_NEIGE * mix(0.92, 1.05, n1), neige);
	m.r = mix(m.r, 0.62, neige);

	au_soleil = mix(0.15, 1.0, autour.z);
	ALBEDO = m.c * mix(0.70, 1.0, UV.x);
	vec3 nt = normalize(vec3(m.n.xy * mix(1.25, 0.8, smoothstep(60.0, 600.0, loin)) * (1.0 - neige * 0.7), 1.0));
	vec3 A = abs(N.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 T = normalize(cross(A, N));
	vec3 B = cross(N, T);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(T * nt.x + B * nt.y + N * nt.z), 0.0)).xyz);
	ROUGHNESS = clamp(m.r, 0.0, 1.0);
	SPECULAR = 0.22;
	AO = mix(0.42, 1.0, UV.x) * mix(0.7, 1.0, m.o);
	AO_LIGHT_AFFECT = 0.25;
}
