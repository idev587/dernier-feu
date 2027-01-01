shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://monde/carte/carte.gdshaderinc"
#include "res://monde/pre.gdshaderinc"
#include "res://monde/carte/sols.gdshaderinc"
#include "res://monde/carte/matieres.gdshaderinc"
#include "res://monde/carte/lumiere_du_relief.gdshaderinc"
// Le sol de toute l'île. La grille suit le joueur, fine près de lui et de plus en plus large au loin.
// UV.x : taille des mailles à cet endroit, en mètres.

global uniform vec3 oeil;

uniform sampler2D ecume : filter_linear_mipmap, repeat_enable;

varying vec3 monde;
varying float niveau_eau;                   // le niveau de l'eau la plus proche
uniform float profondeur = 1.0;             // 0 : sans le relief en profondeur (réglages allégés)

// Le relief des photos de sol, à l'endroit p : 0 au creux, 1 en haut.
float creux_du_sol(int e, vec2 p, float m, vec2 dx, vec2 dy) {
	float t1 = SOL_METRES[e];
	float h = textureGrad(couleurs, vec3(p / t1, float(e)), dx / t1, dy / t1).a;
	float k = smoothstep(0.52, 0.66, m) * 0.85;
	if (k > 0.01) {
		mat2 r = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819));
		h = mix(h, textureGrad(couleurs, vec3(r * p / (t1 * 2.1) + 0.37, float(e)), r * dx / (t1 * 2.1), r * dy / (t1 * 2.1)).a, k);
	}
	return h;
}

// Tout près, on suit le regard jusqu'au fond des creux : les cailloux et la mousse ont une vraie épaisseur.
vec2 enfonce(vec2 p, vec3 regard, float loin, float m, int e, float epais) {
	epais *= 1.0 - smoothstep(6.0, 13.0, loin);
	if (epais <= 0.001) return p;
	vec2 pas = regard.xz / max(-regard.y, 0.28) * epais;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	const int N = 9;
	float h0 = 1.0;
	float z0 = 1.0;
	float z = 1.0;
	for (int i = 0; i < N; i++) {
		z -= 1.0 / float(N);
		float h = creux_du_sol(e, p + pas * (1.0 - z), m, dx, dy);
		if (h >= z) {
			float a = h - z;
			float b = z0 - h0;
			return p + pas * (1.0 - mix(z, z0, a / max(a + b, 0.0001)));
		}
		h0 = h;
		z0 = z;
	}
	return p + pas;
}

float loin_des_yeux(vec2 p) { return distance(p, oeil.xz); }

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec2 p = VERTEX.xz + centre.xz;
	float s = UV.x;

	// Au bord de chaque anneau, la grille se transforme doucement en celle de l'anneau suivant : ni trou, ni saut.
	vec2 d = abs(p - oeil.xz);
	float k = clamp((max(d.x, d.y) / s - 70.0) / 8.0, 0.0, 1.0);
	p -= mod(p, 2.0 * s) * k;

	float h = hauteur_floue(p, max(log2(s) + k - 1.0, 0.0));
	monde = vec3(p.x, h, p.y);
	niveau_eau = loin_des_yeux(p) < 160.0 ? niveau_de_l_eau(p) : -100.0;
	VERTEX = monde - centre;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec2 p = monde.xz;
	float loin = distance(monde, oeil);
	vec2 uv = sur_la_carte(p);
	vec4 b = texture(carte_biomes, uv);
	vec4 t = texture(carte_teintes, uv);
	vec4 l = texture(carte_lumiere, uv);
	vec4 ou_ = texture(carte_lieux, uv);       // marais, volcan, pic rouge, sentier
	vec3 N = normale_du_sol(p, max(1.0, loin * 0.0022));
	float choix = bruit(p * 0.55 + 90.0);
	float n1 = bruit(p * 0.21 + 3.0);
	float n2 = bruit(p * 0.047 + 60.0) * 0.65 + bruit(p * 0.13 + 15.0) * 0.35;
	float pente = 1.0 - N.y;
	float plaque = bruit(p * 0.021 + 40.0) * 0.6 + bruit(p * 0.055 + 71.0) * 0.4;
	vec3 nuance = mix(vec3(0.72, 0.80, 0.80), vec3(1.16, 1.08, 0.92), smoothstep(0.25, 0.75, plaque));

	// le sol des plaines : une mousse rase et olive, usée par endroits jusqu'à la terre
	if (profondeur > 0.0 && loin < 13.0) {        // quelle matière domine ici : c'est son relief qu'on suit
		int e = b.b > 0.45 ? S_FEUILLES : t.r > 0.45 ? S_SEQUOIA : S_MOUSSE;
		float epais = 0.050;
		if (b.b < 0.45 && t.r < 0.45 && smoothstep(0.30, 0.56, n2 * 0.70 + choix * 0.30) > 0.5) e = S_PRE;
		if (t.a * 0.62 + n1 * 0.42 + n2 * 0.20 - 0.10 > 0.70) { e = S_GALETS; epais = 0.075; }
		else if (max(b.r, 1.0 - smoothstep(-0.5, 1.5, monde.y)) > 0.5) epais = 0.0;
		p = enfonce(p, normalize(monde - oeil), loin, e == S_PRE ? n1 : choix, e, epais * profondeur * smoothstep(0.75, 0.93, N.y));
	}

	vec3 vert = couleur_du_biome(p, t, b.b) * nuance * mix(0.80, 0.92, smoothstep(5.0, 40.0, loin));
	Matiere m = lis(S_MOUSSE, p, loin, choix);
	m.c = mix(vec3(dot(m.c, vec3(0.30, 0.55, 0.15))), m.c, 0.78);
	m.c = mix(m.c * vec3(0.36, 0.38, 0.34), vert * m.c / SOL_MOYENNE[S_MOUSSE], 0.55);
	float use = smoothstep(0.30, 0.56, n2 * 0.70 + choix * 0.30);
	if (use > 0.01) {
		Matiere a = lis(S_PRE, p, loin, n1);
		a.c = mix(a.c * vec3(0.52, 0.47, 0.43), vert * a.c / SOL_MOYENNE[S_PRE], 0.40);
		m = mele(m, a, use * 0.92, 0.24);
	}

	// la jungle : une terre sombre, des feuilles mortes, et un tapis de petites feuilles par taches
	if (b.b > 0.01) {
		Matiere a = lis(S_FEUILLES, p, loin, choix);
		a.c *= vec3(0.78, 0.72, 0.60);
		Matiere d = lis(S_SOUS_BOIS, p, loin, n1);
		d.c *= vec3(0.92, 0.98, 0.86);
		a = mele(a, d, smoothstep(0.34, 0.62, n2 * 0.6 + n1 * 0.4), 0.22);
		m = mele(m, a, smoothstep(0.12, 0.55, b.b * 0.8 + l.b * 0.25), 0.25);
	}
	// sous les séquoias : un sol rouge, fait d'aiguilles et de morceaux d'écorce
	if (t.r > 0.01) {
		Matiere a = lis(S_SEQUOIA, p, loin, choix);
		a.c *= vec3(1.42, 1.22, 1.02);
		Matiere d = lis(S_SOUS_BOIS, p, loin, n1);
		a = mele(a, d, smoothstep(0.52, 0.74, n2 * 0.7 + choix * 0.3), 0.22);
		m = mele(m, a, smoothstep(0.15, 0.60, t.r), 0.25);
	}
	// sous les arbres roux
	if (t.b > 0.01) {
		Matiere a = lis(S_FEUILLES, p, loin, choix);
		a.c *= vec3(1.60, 1.02, 0.50);
		m = mele(m, a, t.b * smoothstep(0.20, 0.60, l.b * 0.45 + n1 * 0.50 + choix * 0.15), 0.25);
	}

	// terre et cailloux : par taches, dans les hautes terres, et quand ça commence à monter
	float terre = max(terre_nue(p) * (1.0 - b.b * 0.7), smoothstep(0.075, 0.16, pente + (n1 - 0.5) * 0.09) * 0.8 * smoothstep(0.30, 0.62, n2 * 0.6 + choix * 0.4));
	terre = max(terre, t.g * smoothstep(0.42, 0.68, n2 * 0.6 + choix * 0.4) * 0.95);
	if (terre > 0.01) {
		Matiere a = lis(S_TERRE, p, loin, choix);
		a.c *= mix(vec3(0.92, 0.86, 0.76), vec3(1.10, 0.74, 0.50), t.r);
		m = mele(m, a, terre, 0.22);
	}

	if (ou_.g > 0.01) {                            // les pentes du volcan : de la cendre et des cailloux noirs
		Matiere a = lis(S_GALETS, p, loin, choix);
		a.c = mix(vec3(dot(a.c, vec3(0.33))), a.c, 0.4) * mix(vec3(0.50, 0.44, 0.42), vec3(0.72, 0.60, 0.54), n2);
		m = mele(m, a, ou_.g * smoothstep(0.30, 0.62, n2 * 0.5 + n1 * 0.3 + ou_.g * 0.35), 0.22);
	}
	if (ou_.r > 0.01) {                            // le marais : de la vase brune, et de la mousse très verte là où c'est sec
		Matiere a = lis(S_SOUS_BOIS, p, loin, n1);
		a.c *= vec3(0.62, 0.52, 0.38);
		Matiere d = lis(S_MOUSSE, p, loin, choix);
		d.c = d.c / SOL_MOYENNE[S_MOUSSE] * mix(vec3(0.085, 0.120, 0.020), vec3(0.150, 0.165, 0.028), n2);
		a = mele(a, d, smoothstep(0.40, 0.62, n2 * 0.6 + n1 * 0.4) * smoothstep(1.35, 1.75, monde.y), 0.2);
		a.r = mix(0.38, a.r, smoothstep(1.35, 1.95, monde.y));
		m = mele(m, a, smoothstep(0.1, 0.6, ou_.r), 0.25);
	}
	if (ou_.a > 0.01) {                            // les sentiers de terre battue
		Matiere a = lis(S_TERRE, p, loin, n1);
		a.c = mix(vec3(dot(a.c, vec3(0.33))), a.c, 0.75) * mix(mix(vec3(1.62, 1.36, 1.04), vec3(1.25, 0.90, 0.68), t.r), vec3(0.95, 0.84, 0.78), ou_.g);
		m = mele(m, a, (1.0 - 0.65 * ou_.g * smoothstep(120.0, 400.0, loin)) * smoothstep(0.18, 0.72, ou_.a * 0.9 + (choix - 0.5) * 0.35 + (n1 - 0.5) * 0.20), 0.22);
	}

	float mer = 1.0 - smoothstep(0.35, 1.25, monde.y + (n1 - 0.5) * 0.4);
	float sable = max(b.r, 1.0 - smoothstep(-0.5, 1.5, monde.y));
	if (sable > 0.01) {
		Matiere a = lis(S_SABLE, p.yx, loin, choix * 0.6);
		a.c = mix(vec3(dot(a.c, vec3(0.33))), a.c, 0.45) * vec3(0.43, 0.415, 0.375) * mix(0.70, 1.15, plaque) * mix(0.72, 1.12, smoothstep(0.25, 0.75, n2));
		a.n.xy *= 1.5;
		a.r = max(a.r, 0.90);
		// des rides laissées par l'eau et le vent
		float ride = sin(dot(p, vec2(2.9, 1.7)) + bruit(p * 0.45) * 7.0) * smoothstep(0.35, 0.65, bruit(p * 0.11 + 8.0)) * (1.0 - smoothstep(12.0, 45.0, loin));
		a.n.xy += vec2(0.86, 0.50) * ride * 0.16;
		a.h += ride * 0.06;
		m = mele(m, a, sable, 0.20);
	}
	t.a *= 1.0 - smoothstep(0.1, 0.5, ou_.r);      // pas de galets au fond du marais
	if (t.a > 0.01) {
		Matiere a = lis(S_GALETS, p, loin, choix);
		m = mele(m, a, smoothstep(0.55, 0.85, t.a * 0.62 + n1 * 0.42 + n2 * 0.20 - 0.10), 0.18);
	}

	// la roche : blocs moussus sur les pentes, puis la paroi nue quand c'est trop raide
	float moussue = smoothstep(0.115, 0.19, pente + (n2 - 0.5) * 0.10) * (1.0 - sable * 0.9) * (1.0 - t.r) * (1.0 - ou_.g) * (1.0 - ou_.a);
	moussue = max(moussue, t.g * smoothstep(0.58, 0.74, n1 * 0.55 + n2 * 0.45) * (1.0 - sable));
	if (moussue > 0.01) {
		Matiere a = lis(S_ROCHE_MOUSSUE, p, loin, n1);
		a.c = mix(vec3(dot(a.c, vec3(0.33))), a.c, 0.72) * vec3(0.74, 0.78, 0.86);
		m = mele(m, a, moussue, 0.20);
	}
	float roche = max(b.g, smoothstep(0.19, 0.30, pente + (n1 - 0.5) * 0.10)) * (1.0 - sable * 0.9) * (1.0 - smoothstep(0.35, 0.8, ou_.a));
	if (roche > 0.01) {
		Matiere a = roche_d_ici(monde, N, loin, ou_, t.r, n1);
		// de la mousse sur les replats
		a.c = mix(a.c, vert * 0.85, smoothstep(0.60, 0.85, N.y + (a.h - 0.5) * 0.5) * 0.65 * (1.0 - smoothstep(90.0, 150.0, monde.y)) * (1.0 - max(ou_.g, ou_.b)) * (1.0 - t.r));
		float gele = smoothstep(0.35, 0.60, l.a) * (1.0 - smoothstep(66.0, 84.0, monde.y + (n1 - 0.5) * 16.0));
		if (gele > 0.01) a = mele(a, glace(monde, N, loin), gele, 0.3);
		a.n.xy *= 1.5;
		m = mele(m, a, roche, 0.16);
	}

	// la neige : elle couvre tout, sauf les parois trop raides
	float neige = neige_posee(l.a, N.y * 1.25 - 0.25, n1 * 0.7 + m.h * 0.3);
	neige *= 1.0 - 0.55 * smoothstep(0.4, 0.8, ou_.a);
	if (neige > 0.01) {
		Matiere a = lis(S_NEIGE, p, loin, choix);
		a.c = BLANC_NEIGE * mix(vec3(1.0), a.c / SOL_MOYENNE[S_NEIGE], 0.55) * mix(0.90, 1.06, n2);
		a.n.xy *= 1.3;
		// de petits cristaux qui brillent près des yeux
		a.r = 0.62 - 0.34 * step(0.985, alea(floor(p * 60.0) * 0.37)) * (1.0 - smoothstep(6.0, 22.0, loin));
		m = Matiere(mix(m.c, a.c, neige), mix(m.n, a.n, neige), mix(m.h, a.h, neige), mix(m.r, a.r, neige), mix(m.o, a.o, neige));
	}

	// au loin, on ne distingue plus les brins : des touffes sombres et claires donnent encore du grain au pré
	float grain_loin = smoothstep(30.0, 90.0, loin) * (1.0 - neige) * (1.0 - sable) * (1.0 - roche);
	if (grain_loin > 0.01) {
		float g1 = bruit(p * 0.62 + 7.0) * (1.0 - smoothstep(220.0, 420.0, loin)) + 0.5 * smoothstep(220.0, 420.0, loin);
		float g2 = bruit(p * 0.23 + 31.0) * (1.0 - smoothstep(600.0, 1100.0, loin)) + 0.5 * smoothstep(600.0, 1100.0, loin);
		float g3 = bruit(p * 0.075 + 54.0);
		float g = g1 * 0.42 + g2 * 0.36 + g3 * 0.22;
		m.c *= mix(1.0, mix(0.62, 1.34, smoothstep(0.24, 0.76, g)), grain_loin * 0.75);
	}

	// au bord de l'eau : sombre et luisant ; au fond : les reflets qui dansent
	float mouille = max(mer, t.a * 0.55);
	m.c *= mix(1.0, 0.62, mouille);
	m.r = mix(m.r, 0.50, mouille * 0.7);
	if (monde.y < 0.0 && loin < 90.0) {
		float ca = texture(ecume, p / 5.0 + TIME * vec2(0.013, 0.009)).g * texture(ecume, p / 6.3 - TIME * vec2(0.011, 0.014)).g;
		m.c *= 1.0 + ca * 3.0 * smoothstep(-7.0, -0.8, monde.y) * (1.0 - smoothstep(-0.3, 0.0, monde.y));
	}

	// la rive : une bande de terre et de sable mouillés, bien plus sombre, que le clapotis vient de lécher
	float au_dessus = monde.y - niveau_eau;
	if (au_dessus > -0.3 && au_dessus < 1.0) {
		float leche = sin(TIME * 0.8 + p.x * 0.35 + p.y * 0.28) * 0.018;
		float trempe = 1.0 - smoothstep(0.03, 0.34, au_dessus + leche + (n1 - 0.5) * 0.22 + (choix - 0.5) * 0.08);
		float luit = 1.0 - smoothstep(0.0, 0.13, au_dessus + leche + (n1 - 0.5) * 0.06);
		m.c *= mix(1.0, 0.50, trempe);
		m.r = mix(m.r, mix(0.42, 0.20, luit), trempe);
		m.n.xy *= mix(1.0, 0.55, luit);
	}

	// après la pluie : la terre sombre et luisante, des flaques dans les creux du plat
	if (pluie.y > 0.01) {
		float sec = max(neige, float(monde.y < 0.3));
		sous_la_pluie(m.c, m.r, 1.0 - sec);
		float creux = smoothstep(0.985, 0.997, N.y) * smoothstep(0.60, 0.74, bruit(p * 0.34 + 12.0) * 0.72 + bruit(p * 1.3 + 4.0) * 0.28 + (0.5 - m.h) * 0.12) * (1.0 - l.b * 0.5);
		float flaque = creux * smoothstep(0.35, 0.95, pluie.y) * (1.0 - sec) * (1.0 - smoothstep(40.0, 90.0, loin));
		m.c = mix(m.c, m.c * 0.42, flaque);
		m.r = mix(m.r, 0.09, flaque);
		m.n = mix(m.n, vec3(0.0, 0.0, 1.0), flaque);
	}

	// lumière cuite : l'ombre du relief partout, celle des arbres là où les vraies ombres s'arrêtent
	au_soleil = l.r * mix(1.0, mix(1.0, 0.22, l.b), smoothstep(62.0, 88.0, loin));
	ALBEDO = m.c * mix(1.0, 0.80, smoothstep(0.0, 1.0, l.b) * smoothstep(62.0, 88.0, loin));

	vec3 nt = normalize(vec3(m.n.xy * mix(1.25, 0.8, smoothstep(60.0, 600.0, loin)), 1.0));
	vec3 T = normalize(vec3(1.0, 0.0, 0.0) - N * N.x);
	vec3 B = cross(T, N);
	vec3 n = normalize(T * nt.x + B * -nt.y + N * nt.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = clamp(m.r, 0.0, 1.0);
	SPECULAR = 0.26;
	AO = l.g * m.o * mix(1.0, clamp(0.55 + m.h * 0.6, 0.0, 1.0), 0.6);
	AO_LIGHT_AFFECT = 0.25;
}
