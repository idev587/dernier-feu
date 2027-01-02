shader_type spatial;
#include "res://monde/vent.gdshaderinc"
#include "res://monde/entaille.gdshaderinc"
#include "res://monde/tronc.gdshaderinc"
#include "res://monde/carte/carte.gdshaderinc"
// Écorce : photo + relief, mousse qui pousse au pied, sur le dessus et du côté à l'ombre.
uniform sampler2D couleur : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse_relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float force_mousse = 0.5;
uniform float haut_mousse = 2.5;
uniform vec3 teinte_mousse : source_color = vec3(0.40, 0.50, 0.22);
uniform vec3 bois_nu : source_color = vec3(0.62, 0.47, 0.32);
instance uniform float graine : instance_index(6) = 0.0;   // chaque arbre a ses propres taches
instance uniform float reste : instance_index(7) = 1.0;    // voir tronc.gdshaderinc
varying vec3 pos;
varying vec3 nor;
varying flat vec3 ici;                  // neige, soleil, et ombre des voisins à cet endroit de l'île
varying vec3 brut;                     // position d'origine dans le repère de l'arbre

float al(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float br(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(al(i), al(i + vec3(1,0,0)), f.x), mix(al(i + vec3(0,1,0)), al(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(al(i + vec3(0,0,1)), al(i + vec3(1,0,1)), f.x), mix(al(i + vec3(0,1,1)), al(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	// Tout est calculé dans le repère de l'arbre : l'écorce suivra le tronc quand il tombera.
	pos = VERTEX + vec3(graine * 37.0, 0.0, graine * 53.0);
	nor = NORMAL;
	brut = VERTEX;
	ici = textureLod(carte_lumiere, sur_la_carte(MODEL_MATRIX[3].xz), 0.0).arb;
	ici.z = smoothstep(0.15, 0.75, ici.z) * smoothstep(30.0, 75.0, distance(oeil, MODEL_MATRIX[3].xyz));      // plus loin que les vraies ombres
	VERTEX -= normalize(vec3(NORMAL.x, NORMAL.y * 0.3, NORMAL.z) + 0.0001) * entaille(brut);
	VERTEX += vent_dans_l_arbre(brut, MODEL_MATRIX, graine, TIME) * agite;
}

void fragment() {
	if (coupe.y != 0.0 && (brut.y - dents(brut.xz)) * coupe.y < 0.0) discard;
	if (reste < 1.0 && disparu(brut, reste)) discard;
	vec3 c = texture(couleur, UV).rgb;
	vec3 n = texture(relief, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	// Sur les grosses racines, l'image de l'écorce est étirée : là où elle l'est vraiment, on la pose à plat par les trois côtés.
	if (brut.y < 3.2) {
		vec3 px = dFdx(pos); vec3 py = dFdy(pos); vec2 ux = dFdx(UV); vec2 uy = dFdy(UV);
		float lu = length(px * uy.y - py * ux.y);
		float lv = length(py * ux.x - px * uy.x);
		float etire = smoothstep(1.7, 2.9, max(lu, lv) / max(min(lu, lv), 1e-9)) * (1.0 - smoothstep(2.4, 3.2, brut.y));
		if (etire > 0.01) {
			vec3 pw = pow(abs(nor), vec3(5.0)); pw /= pw.x + pw.y + pw.z;
			vec3 e = pos * 1.15; vec3 ex = px * 1.15; vec3 ey = py * 1.15;
			vec3 c3 = textureGrad(couleur, e.zy, ex.zy, ey.zy).rgb * pw.x + textureGrad(couleur, e.xz, ex.xz, ey.xz).rgb * pw.y + textureGrad(couleur, e.xy, ex.xy, ey.xy).rgb * pw.z;
			vec3 n3 = textureGrad(relief, e.zy, ex.zy, ey.zy).rgb * pw.x + textureGrad(relief, e.xz, ex.xz, ey.xz).rgb * pw.y + textureGrad(relief, e.xy, ex.xy, ey.xy).rgb * pw.z;
			vec3 o3 = textureGrad(orm, e.zy, ex.zy, ey.zy).rgb * pw.x + textureGrad(orm, e.xz, ex.xz, ey.xz).rgb * pw.y + textureGrad(orm, e.xy, ex.xy, ey.xy).rgb * pw.z;
			c = mix(c, c3, etire); n = mix(n, n3, etire); o = mix(o, o3, etire);
		}
	}
	float grand = br(pos * vec3(1.6, 0.5, 1.6)) * 0.6 + br(pos * vec3(5.0, 1.7, 5.0)) * 0.4;
	c *= mix(0.72, 1.28, grand) * 1.30;
	float cassure = COLOR.g;
	c = mix(c, bois_nu * mix(0.7, 1.15, br(pos * vec3(60.0, 6.0, 60.0))), cassure);
	// mousse
	float b = br(pos * 3.2) * 0.55 + br(pos * 9.0) * 0.30 + br(pos * 27.0) * 0.15;
	vec3 nm = normalize(nor);
	float bas = 1.0 - smoothstep(haut_mousse * 0.15, haut_mousse, pos.y);
	float dessus = smoothstep(0.15, 0.85, nm.y);
	float nord = 0.5 + 0.5 * dot(normalize(nm.xz + 0.0001), vec2(-0.55, 0.83));
	float m = bas * (0.55 + 0.55 * nord) + dessus * 0.75 * (1.0 - smoothstep(haut_mousse, haut_mousse * 4.0, pos.y)) + nord * 0.12;
	m = smoothstep(0.52, 0.74, m * force_mousse * 1.35 + (b - 0.5) * 0.95 - (1.0 - o.b) * 0.10) * (1.0 - cassure);
	vec3 w = pow(abs(nor), vec3(4.0)); w /= w.x + w.y + w.z;
	vec3 q = pos * 1.5;
	vec3 mc = texture(mousse, q.zy).rgb * w.x + texture(mousse, q.xz).rgb * w.y + texture(mousse, q.xy).rgb * w.z;
	mc = mc * teinte_mousse * mix(0.55, 1.6, br(pos * 14.0) * 0.6 + br(pos * 45.0) * 0.4);
	float ao = COLOR.r * mix(0.55, 1.0, o.b);
	ALBEDO = mix(c, mc, m * 0.96) * mix(1.0, COLOR.r, 0.35) * mix(1.0, 0.45, ici.z * (1.0 - smoothstep(3.0, 9.0, brut.y)));
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), m * 0.55);
	NORMAL_MAP_DEPTH = 1.25;
	ROUGHNESS = mix(clamp(o.g * 1.0, 0.55, 1.0), 0.97, m);
	SPECULAR = mix(0.32, 0.18, m);
	AO = mix(0.42, 1.0, ao);
	AO_LIGHT_AFFECT = 0.30;
	// neige sur le dessus des branches, et un peu du côté du vent
	float blanc = ici.x > 0.0 ? neige_posee(ici.x, nm.y * 0.75 + nord * 0.30, b) : 0.0;
	ALBEDO = mix(ALBEDO, BLANC_NEIGE, blanc) * mix(0.56, 1.0, ici.y);
	ROUGHNESS = mix(ROUGHNESS, 0.75, blanc);

	// Là où on a frappé : l'écorce est arrachée, le bois apparaît et se creuse.
	float h = entaille(brut);
	float haut = coupe.y != 0.0 ? 1.0 - smoothstep(0.004, 0.030, (brut.y - dents(brut.xz)) * coupe.y + (bruit3(brut * 70.0) - 0.5) * 0.03) : 0.0;
	if (h > 0.0 || haut > 0.0) {
		float nu = max(smoothstep(0.0035, 0.0075, h), haut);
		float lisere = smoothstep(0.0008, 0.0035, h) * (1.0 - smoothstep(0.006, 0.014, h));   // sous-écorce rousse au bord
		vec3 bois = bois_frais(brut, h / 0.17);
		bois = mix(bois, vec3(0.27, 0.115, 0.055), lisere * 0.75);
		ALBEDO = mix(ALBEDO, bois, nu);

		// Le relief du creux, calculé au pixel près : la lumière montre la profondeur.
		float haut_relief = -h * 0.85 + (fibres(brut) * 0.0075 + bruit3((brut + 4.0) * vec3(38.0, 7.0, 38.0)) * 0.014) * smoothstep(0.003, 0.014, h);
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 pente = sign(det) * (dFdx(haut_relief) * r1 + dFdy(haut_relief) * r2);
		vec3 creusee = abs(det) * NORMAL - pente;
		float taille = length(creusee);
		if (taille > 1e-12) {                       // sinon : triangle vu par la tranche, rien à calculer
			vec3 melange = mix(NORMAL, creusee / taille, nu);
			if (dot(melange, melange) > 1e-4) NORMAL = normalize(melange);
		}
		NORMAL_MAP = mix(NORMAL_MAP, vec3(0.5, 0.5, 1.0), nu);
		ROUGHNESS = mix(ROUGHNESS, 0.78, nu);
		AO = mix(AO, (1.0 - smoothstep(0.02, 0.15, h) * 0.42) * mix(0.55, 1.0, smoothstep(0.1, 0.6, fibres(brut))), nu);
		AO_LIGHT_AFFECT = mix(0.30, 0.55, nu);
	}
}
