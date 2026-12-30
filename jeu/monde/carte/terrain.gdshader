shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://monde/carte/carte.gdshaderinc"
#include "res://monde/pre.gdshaderinc"
#include "res://monde/carte/sols.gdshaderinc"
// Le sol de toute l'île. La grille suit le joueur, fine près de lui et de plus en plus large au loin.
// UV.x : taille des mailles à cet endroit, en mètres.

global uniform vec3 oeil;

uniform sampler2DArray couleurs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;     // photos de sols, voir sols.gdshaderinc
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;                     // pente x, pente y, rugosité, creux
uniform sampler2D ecume : filter_linear_mipmap, repeat_enable;

varying vec3 monde;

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
	VERTEX = monde - centre;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

struct Matiere { vec3 c; vec3 n; float h; float r; float o; };       // couleur, pente, hauteur, rugosité, creux

// Les mêmes photos servent de près et de loin : à 2 m par carreau devant les pieds, puis de plus en plus grandes.
// Le sol garde ainsi du détail jusqu'à l'horizon, et on ne voit pas de carrelage.
Matiere lis(int e, vec2 p, float loin, float m) {
	float etape = clamp(log2(max(loin, 1.0) / 9.0) / 2.1, 0.0, 2.999);
	float bas = floor(etape);
	float k = smoothstep(0.25, 0.75, etape - bas + (m - 0.5) * 0.5);
	k = max(k, smoothstep(0.52, 0.66, m) * (1.0 - step(0.5, bas)) * 0.85);      // tout près aussi, deux tailles mélangées
	float t1 = SOL_METRES[e] * pow(4.3, bas);
	vec2 u1 = p / t1;
	vec2 u2 = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819)) * p / (t1 * (bas < 0.5 ? 2.1 : 4.3)) + 0.37;
	vec4 c1 = texture(couleurs, vec3(u1, float(e)));
	vec4 r1 = texture(reliefs, vec3(u1, float(e)));
	vec4 c2 = texture(couleurs, vec3(u2, float(e)));
	vec4 r2 = texture(reliefs, vec3(u2, float(e)));
	vec2 n1 = r1.xy * 2.0 - 1.0;
	vec2 n2 = r2.xy * 2.0 - 1.0;
	n2 = vec2(dot(n2, vec2(0.819, -0.574)), dot(n2, vec2(0.574, 0.819)));
	return Matiere(mix(c1.rgb, c2.rgb, k), vec3(mix(n1, n2, k), 1.0), mix(c1.a, c2.a, k), mix(r1.b, r2.b, k), mix(r1.a, r2.a, k));
}

// La roche des parois : projetée sur trois côtés, pour ne jamais être étirée.
Matiere paroi(int e, vec3 q, vec3 N, float loin) {
	float etape = clamp(log2(max(loin, 1.0) / 22.0) / 2.0, 0.0, 1.999);
	float bas = floor(etape);
	float k = smoothstep(0.2, 0.8, etape - bas);
	vec3 w = pow(abs(N), vec3(6.0));
	w /= w.x + w.y + w.z;
	Matiere a = Matiere(vec3(0.0), vec3(0.0, 0.0, 1.0), 0.0, 0.0, 0.0);
	for (int i = 0; i < 2; i++) {
		vec3 u = q / (SOL_METRES[e] * pow(4.0, bas + float(i))) + float(i) * 0.31;
		float f = i == 0 ? 1.0 - k : k;
		if (f < 0.01) continue;
		vec4 c = vec4(0.0);
		vec4 r = vec4(0.0);
		if (w.x > 0.02) { c += texture(couleurs, vec3(u.z, -u.y, float(e))) * w.x; r += texture(reliefs, vec3(u.z, -u.y, float(e))) * w.x; }
		if (w.y > 0.02) { c += texture(couleurs, vec3(u.xz, float(e))) * w.y; r += texture(reliefs, vec3(u.xz, float(e))) * w.y; }
		if (w.z > 0.02) { c += texture(couleurs, vec3(u.x, -u.y, float(e))) * w.z; r += texture(reliefs, vec3(u.x, -u.y, float(e))) * w.z; }
		float s = 1.0 / max(w.x * step(0.02, w.x) + w.y * step(0.02, w.y) + w.z * step(0.02, w.z), 0.01);
		a.c += c.rgb * s * f;
		a.h += c.a * s * f;
		a.n.xy += (r.xy * s * 2.0 - 1.0) * f;
		a.r += r.b * s * f;
		a.o += r.a * s * f;
	}
	return a;
}

Matiere mele(Matiere a, Matiere b, float m, float net) {
	// la matière la plus haute passe devant : les cailloux dépassent du sable
	float k = smoothstep(0.5 - net, 0.5 + net, m + (b.h - a.h) * 0.45 * step(0.01, m) * step(m, 0.99));
	return Matiere(mix(a.c, b.c, k), mix(a.n, b.n, k), mix(a.h, b.h, k), mix(a.r, b.r, k), mix(a.o, b.o, k));
}

void fragment() {
	vec2 p = monde.xz;
	float loin = distance(monde, oeil);
	vec2 uv = sur_la_carte(p);
	vec4 b = texture(carte_biomes, uv);
	vec4 t = texture(carte_teintes, uv);
	vec4 l = texture(carte_lumiere, uv);
	vec3 N = normale_du_sol(p, max(1.0, loin * 0.0022));
	float choix = bruit(p * 0.55 + 90.0);
	float n1 = bruit(p * 0.21 + 3.0);
	float n2 = bruit(p * 0.047 + 60.0) * 0.65 + bruit(p * 0.13 + 15.0) * 0.35;
	float pente = 1.0 - N.y;
	float plaque = bruit(p * 0.021 + 40.0) * 0.6 + bruit(p * 0.055 + 71.0) * 0.4;
	vec3 nuance = mix(vec3(0.72, 0.80, 0.80), vec3(1.16, 1.08, 0.92), smoothstep(0.25, 0.75, plaque));

	// le sol des plaines : une mousse rase et olive, usée par endroits jusqu'à la terre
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
	float terre = max(terre_nue(p) * (1.0 - b.b * 0.7), smoothstep(0.045, 0.11, pente + (n1 - 0.5) * 0.07) * 0.9);
	terre = max(terre, t.g * smoothstep(0.42, 0.68, n2 * 0.6 + choix * 0.4) * 0.95);
	if (terre > 0.01) {
		Matiere a = lis(S_TERRE, p, loin, choix);
		a.c *= mix(vec3(0.92, 0.86, 0.76), vec3(1.10, 0.74, 0.50), t.r);
		m = mele(m, a, terre, 0.22);
	}

	float mer = 1.0 - smoothstep(0.35, 1.25, monde.y + (n1 - 0.5) * 0.4);
	float sable = max(b.r, 1.0 - smoothstep(-0.5, 1.5, monde.y));
	if (sable > 0.01) {
		Matiere a = lis(S_SABLE, p.yx, loin, choix * 0.6);
		a.c *= vec3(0.63, 0.66, 0.65) * mix(0.88, 1.08, plaque);
		// des rides laissées par l'eau et le vent
		float ride = sin(dot(p, vec2(2.9, 1.7)) + bruit(p * 0.45) * 7.0) * smoothstep(0.35, 0.65, bruit(p * 0.11 + 8.0)) * (1.0 - smoothstep(12.0, 45.0, loin));
		a.n.xy += vec2(0.86, 0.50) * ride * 0.16;
		a.h += ride * 0.06;
		m = mele(m, a, sable, 0.20);
	}
	if (t.a > 0.01) {
		Matiere a = lis(S_GALETS, p, loin, choix);
		m = mele(m, a, smoothstep(0.55, 0.85, t.a * 0.62 + n1 * 0.42 + n2 * 0.20 - 0.10), 0.18);
	}

	// la roche : blocs moussus sur les pentes, puis la paroi nue quand c'est trop raide
	float moussue = smoothstep(0.10, 0.17, pente + (n2 - 0.5) * 0.10) * (1.0 - sable * 0.9) * (1.0 - t.r);
	moussue = max(moussue, t.g * smoothstep(0.58, 0.74, n1 * 0.55 + n2 * 0.45) * (1.0 - sable));
	if (moussue > 0.01) {
		Matiere a = lis(S_ROCHE_MOUSSUE, p, loin, n1);
		a.c = mix(vec3(dot(a.c, vec3(0.33))), a.c, 0.72) * vec3(0.74, 0.78, 0.86);
		m = mele(m, a, moussue, 0.20);
	}
	float roche = max(b.g, smoothstep(0.19, 0.30, pente + (n1 - 0.5) * 0.10)) * (1.0 - sable * 0.9);
	if (roche > 0.01) {
		float hauteur_couche = monde.y * 0.32 + bruit(p * 0.05) * 5.0;
		float couches = bruit(vec2(hauteur_couche, n1 * 2.0));
		Matiere a;
		if (t.r > 0.5) {
			a = paroi(S_FALAISE, monde, N, loin);
			a.c *= vec3(1.10, 1.06, 1.0);
		} else {
			a = paroi(S_ROCHE, monde, N, loin);
			a.c = mix(a.c, vec3(dot(a.c, vec3(0.33))) * vec3(1.0, 0.98, 0.94), 0.72) * mix(0.82, 1.30, couches);
			// de la mousse sur les replats
			a.c = mix(a.c, vert * 0.85, smoothstep(0.60, 0.85, N.y + (a.h - 0.5) * 0.5) * 0.65 * (1.0 - smoothstep(90.0, 150.0, monde.y)));
		}
		a.n.xy *= 1.5;
		m = mele(m, a, roche, 0.16);
	}

	// la neige : elle couvre tout, sauf les parois trop raides
	float neige = neige_posee(l.a, N.y * 1.25 - 0.25, n1 * 0.7 + m.h * 0.3);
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
	m.r = mix(m.r, 0.42, mouille * 0.8);
	if (monde.y < 0.0 && loin < 90.0) {
		float ca = texture(ecume, p / 5.0 + TIME * vec2(0.013, 0.009)).g * texture(ecume, p / 6.3 - TIME * vec2(0.011, 0.014)).g;
		m.c *= 1.0 + ca * 3.0 * smoothstep(-7.0, -0.8, monde.y) * (1.0 - smoothstep(-0.3, 0.0, monde.y));
	}

	// lumière cuite : l'ombre du relief partout, celle des arbres là où les vraies ombres s'arrêtent
	float ombre = mix(0.42, 1.0, l.r) * mix(1.0, mix(1.0, 0.46, l.b), smoothstep(62.0, 88.0, loin));
	ALBEDO = m.c * ombre * mix(1.0, 0.80, smoothstep(0.0, 1.0, l.b) * smoothstep(62.0, 88.0, loin));

	vec3 nt = normalize(vec3(m.n.xy * mix(1.25, 0.8, smoothstep(60.0, 600.0, loin)), 1.0));
	vec3 T = normalize(vec3(1.0, 0.0, 0.0) - N * N.x);
	vec3 B = cross(T, N);
	vec3 n = normalize(T * nt.x + B * -nt.y + N * nt.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = clamp(m.r, 0.0, 1.0);
	SPECULAR = 0.20;
	AO = l.g * m.o * mix(1.0, clamp(0.55 + m.h * 0.6, 0.0, 1.0), 0.6);
	AO_LIGHT_AFFECT = 0.25;
}
