shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://monde/ciel/air.gdshaderinc"
#include "res://monde/carte/carte.gdshaderinc"
// La pluie autour des yeux. Chaque goutte a une place fixe dans le monde, qui se répète de boîte en boîte :
// on peut courir ou voler, elles ne nous suivent pas. Les dernières sont les éclaboussures par terre.
global uniform vec3 oeil;
uniform float force = 0.0;
const int GOUTTES = 5200;
const vec3 BOITE = vec3(30.0, 18.0, 30.0);
varying flat vec3 v;                        // opacité, éclaboussure (1) ou goutte (0), âge

float des(float n) { return fract(sin(n * 78.233 + 3.7) * 43758.5453); }

void vertex() {
	float n = float(INSTANCE_ID);
	vec3 h = vec3(des(n), des(n + 7000.0), des(n + 15000.0));
	float seuil = des(n + 23000.0);
	v = vec3(0.0);
	vec3 p;
	vec3 haut;
	float large;
	float longue;
	if (INSTANCE_ID < GOUTTES) {
		vec3 chute = vec3(1.7, -11.5, 1.0) * (0.85 + 0.3 * h.y);
		p = h * BOITE + chute * TIME;
		p = mod(p - oeil + BOITE * 0.5, BOITE) - BOITE * 0.5 + oeil;
		float d = distance(p, oeil);
		haut = -normalize(chute);
		large = max(0.0034, d * 0.00095);
		longue = 0.42 + 0.25 * h.x;
		v.x = 0.30 * smoothstep(0.7, 2.2, d) * (1.0 - smoothstep(11.0, 15.0, d));
		if (p.y < hauteur(p.xz)) v.x = 0.0;
	} else {
		float t = TIME * (1.7 + h.z) + h.x * 9.0;
		float tour = floor(t);
		vec2 q = vec2(des(n + tour * 3.1), des(n * 1.7 + tour * 5.3)) * 20.0;
		q = mod(q - oeil.xz + 10.0, 20.0) - 10.0 + oeil.xz;
		p = vec3(q.x, hauteur(q) + 0.005, q.y);
		haut = vec3(0.0, 1.0, 0.0);
		large = 0.085 + 0.05 * h.y;
		longue = large * 0.75;
		v.x = 0.50 * (1.0 - smoothstep(5.0, 10.0, distance(p, oeil)));
		v.y = 1.0;
		v.z = fract(t);
	}
	if (seuil > force || textureLod(carte_maisons, sur_la_carte(p.xz), 0.0).r > 0.4) v.x = 0.0;
	vec3 cote = cross(haut, p - oeil);
	cote = length(cote) > 0.001 ? normalize(cote) : vec3(1.0, 0.0, 0.0);
	vec3 q = v.x > 0.0 ? p + cote * VERTEX.x * large + haut * VERTEX.y * longue : vec3(0.0, -5000.0, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(q, 1.0)).xyz;
}

void fragment() {
	float a;
	if (v.y < 0.5) {
		a = (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y);
	} else {
		// une petite couronne de gouttelettes qui saute et retombe
		vec2 q = vec2(UV.x * 2.0 - 1.0, UV.y);
		float r = 0.25 + 0.70 * v.z;
		float arc = 4.0 * v.z * (1.0 - v.z) * 0.85;
		a = 0.0;
		for (int i = 0; i < 5; i++) {
			float x = (float(i) - 2.0) * 0.5;
			vec2 g = vec2(x * r, arc * (1.0 - 0.35 * abs(x)));
			a += smoothstep(0.11, 0.03, length((q - g) * vec2(1.0, 1.25)));
		}
		a = min(a, 1.0) * (1.0 - v.z);
	}
	ALBEDO = vec3(0.62, 0.70, 0.78) * max(clarte_du_jour(), 0.055) * (1.0 + pluie.z * 4.0);
	ALPHA = a * v.x;
}
