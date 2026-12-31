shader_type spatial;
render_mode cull_disabled;                  // les pans de falaise n'ont qu'une face scannée : de dos, on voit la même roche
#include "res://monde/carte/carte.gdshaderinc"
// Rochers, falaises et bois mort scannés : la photo fait presque tout. On ajoute la neige, l'ombre de la montagne,
// une nuance propre à chaque objet, et du grain de près quand le rocher est agrandi.
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;       // pente x, pente y, rugosité
uniform vec3 teinte : source_color = vec3(1.0);
uniform float coulures = 0.0;               // des traînées sombres et un pied presque noir, comme sur les rochers au bord de l'eau
uniform float pose = 0.0;                   // petit objet posé par terre : son pied est dans l'ombre (hauteur en mètres)
uniform float mousse = 0.0;                 // un voile de mousse sur le dessus
uniform float debut = -1.0;                 // pour les cailloux et les branches : entre quelles distances on les montre
uniform vec2 fin = vec2(100000.0, 100001.0);
global uniform vec3 oeil;
varying flat vec3 ici;                      // neige, soleil, hasard
varying vec3 nm;
varying float haut_du_pied;                 // hauteur au-dessus du sol, en mètres

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1.0, 0.0), vec2(12.9, 78.2)), dot(i + vec2(0.0, 1.0), vec2(12.9, 78.2)), dot(i + vec2(1.0), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(a.x, a.y, f.x), mix(a.z, a.w, f.x), f.y);
}

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	ici = vec3(textureLod(carte_lumiere, sur_la_carte(pied.xz), 0.0).ar, fract(dot(pied.xz, vec2(0.137, 0.291))));
	nm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (fin.x < 9999.0) {
		float d = distance(oeil.xz, pied.xz) + ici.z * 2.0;
		VERTEX *= step(debut, d) * (1.0 - smoothstep(fin.x, fin.y, d));
	}
	vec3 q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	haut_du_pied = q.y - hauteur(q.xz);
}

void fragment() {
	vec3 c = texture(couleur, UV).rgb * teinte * mix(0.86, 1.14, ici.z);
	vec3 r = texture(relief, UV).rgb;
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = grain(p.xz * 2.3 + p.y * 1.7) * 0.6 + grain(p.xz * 7.1 - p.y * 3.0) * 0.4;
	float haut = normalize(nm).y;
	c *= mix(0.90, 1.08, n);
	if (coulures > 0.0) {
		// l'eau de pluie a noirci les creux et les côtés ; le dessus, lavé par le soleil, reste clair
		float trainee = grain(vec2(p.x * 1.1 + p.z * 0.9, p.y * 0.16) + ici.z * 30.0) * 0.6 + grain(vec2(p.x * 3.3 - p.z * 2.9, p.y * 0.35)) * 0.4;
		float sombre = smoothstep(0.42, 0.72, trainee) * (1.0 - smoothstep(0.55, 0.92, haut)) * 0.62;
		sombre = max(sombre, 1.0 - smoothstep(0.02, 0.55, haut_du_pied + (n - 0.5) * 0.5));
		c *= mix(1.0, 0.30, sombre * coulures);
		c *= mix(1.0, 1.22, smoothstep(0.55, 0.95, haut) * coulures);
	}
	if (pose > 0.0) c *= mix(0.42, 1.0, smoothstep(0.0, pose, haut_du_pied + 0.01));
	float m = mousse * smoothstep(0.45, 0.80, haut * 0.7 + n * 0.5);
	c = mix(c, vec3(0.085, 0.120, 0.030) * mix(0.7, 1.4, n), m);
	float blanc = neige_posee(ici.x, haut, n);
	ALBEDO = mix(c, BLANC_NEIGE, blanc) * mix(0.56, 1.0, ici.y);
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = mix(1.45, 0.5, blanc);
	ROUGHNESS = mix(clamp(r.b * 0.88, 0.40, 1.0), 0.75, blanc);
	SPECULAR = 0.36;
	sous_la_pluie(ALBEDO, ROUGHNESS, haut - blanc);
}
