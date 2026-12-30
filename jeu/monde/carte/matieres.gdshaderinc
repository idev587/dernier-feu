// Les photos de sols et de roche, et la façon de les poser : à plat, sur trois côtés, ou l'une par-dessus l'autre.
// Partagé par le sol de l'île et par les pierres géantes (arches, dalles, affleurements) : elles semblent sorties du même sol.
uniform sampler2DArray couleurs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;     // photos de sols, voir sols.gdshaderinc
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;                     // pente x, pente y, rugosité, creux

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

// La couleur de la roche change avec l'endroit : sombre sur le volcan, rousse au pic rouge et sous les séquoias.
// ou_ : marais, volcan, pic rouge, sentier
Matiere roche_d_ici(vec3 q, vec3 N, float loin, vec4 ou_, float sequoia, float n1) {
	float couches = bruit(vec2(q.y * 0.32 + bruit(q.xz * 0.05) * 5.0, n1 * 2.0));
	Matiere a;
	if (max(sequoia, ou_.b * 0.9 + (n1 - 0.5) * 0.5) > 0.5) {
		a = paroi(S_FALAISE, q, N, loin);
		a.c *= mix(vec3(1.10, 1.06, 1.0), vec3(0.92, 0.86, 0.80), ou_.b);
	} else {
		a = paroi(S_ROCHE, q, N, loin);
		a.c = mix(a.c, vec3(dot(a.c, vec3(0.33))) * vec3(1.0, 0.98, 0.94), 0.72) * mix(0.82, 1.30, couches);
		a.c *= mix(vec3(1.18), vec3(0.86, 0.77, 0.74), ou_.g);
		a.c *= mix(vec3(1.0), vec3(1.10, 0.84, 0.68), ou_.b);
	}
	return a;
}

// Dans la neige, les parois basses sont de la glace.
Matiere glace(vec3 q, vec3 N, float loin) {
	Matiere a = paroi(S_ROCHE, q * 0.55, N, loin);
	float g = dot(a.c, vec3(0.33)) / 0.20;
	float b = bruit(vec2(q.y * 0.55 + bruit(q.xz * 0.08) * 3.0, 4.0));
	a.c = mix(vec3(0.30, 0.52, 0.64), vec3(0.66, 0.82, 0.90), clamp(b * 0.75 + g * 0.25, 0.0, 1.0));
	a.n.xy *= 0.55;
	a.r = mix(0.22, 0.42, b);
	return a;
}
