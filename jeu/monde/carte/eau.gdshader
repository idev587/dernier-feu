shader_type spatial;
render_mode cull_disabled, depth_draw_always, specular_schlick_ggx, ambient_light_disabled;
#include "res://monde/ciel/air.gdshaderinc"
#include "res://monde/carte/carte.gdshaderinc"
// L'eau : la mer, le lac et la rivière. On voit le fond quand elle est peu profonde, elle reflète les arbres et le ciel,
// et une fine écume borde les rives. Pour la rivière, UV suit le courant et COLOR.r dit si elle dévale.

global uniform vec3 oeil;
global uniform vec4 nuages_heures;
global uniform vec4 nuages_parts;

uniform int genre = 0;                      // 0 : mer, 1 : lac, 2 : rivière, 3 : marais
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D fond : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D vagues : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ecume : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D carte_0 : filter_linear, repeat_disable;
uniform sampler2D carte_1 : filter_linear, repeat_disable;
uniform sampler2D carte_2 : filter_linear, repeat_disable;

varying vec3 monde;
varying vec3 vue;
varying vec2 aval;                          // sens du courant

float houle(vec2 p, float t) {
	return sin(dot(p, vec2(0.21, 0.13)) + t * 0.9) * 0.10 + sin(dot(p, vec2(-0.11, 0.34)) + t * 1.25) * 0.06 + sin(dot(p, vec2(0.47, -0.38)) + t * 1.7) * 0.030;
}

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (genre == 0) {
		float profond = smoothstep(0.3, 5.0, -hauteur(monde.xz)) * (1.0 - smoothstep(60.0, 220.0, distance(monde.xz, oeil.xz)));
		monde.y += houle(monde.xz, TIME) * mix(0.35, 1.0, profond);
		// de petites vagues montent et redescendent sur la plage
		monde.y += sin(TIME * 0.75 + monde.x * 0.035 + monde.z * 0.028) * 0.055;
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(monde, 1.0)).xyz;
	vue = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	aval = NORMAL.xz;                         // la rivière y range le sens du courant
	NORMAL = vec3(0.0, 1.0, 0.0);
}

// Le ciel tel qu'on le voit dans cette direction : l'air et les vrais nuages.
vec3 ciel(vec3 d) {
	d = normalize(vec3(d.x, max(d.y, 0.012), d.z));
	vec3 c = air(d);
	vec4 n = vec4(0.0);
	vec3 q = d * jusqu_a(2.3, d.y);
	if (nuages_parts.x > 0.0) n += textureLod(carte_0, vers_carte(normalize(vec3(q.x - VENT.x * (nuages_heures.w - nuages_heures.x), q.y, q.z - VENT.y * (nuages_heures.w - nuages_heures.x)))), 0.0) * nuages_parts.x;
	if (nuages_parts.y > 0.0) n += textureLod(carte_1, vers_carte(normalize(vec3(q.x - VENT.x * (nuages_heures.w - nuages_heures.y), q.y, q.z - VENT.y * (nuages_heures.w - nuages_heures.y)))), 0.0) * nuages_parts.y;
	if (nuages_parts.z > 0.0) n += textureLod(carte_2, vers_carte(normalize(vec3(q.x - VENT.x * (nuages_heures.w - nuages_heures.z), q.y, q.z - VENT.y * (nuages_heures.w - nuages_heures.z)))), 0.0) * nuages_parts.z;
	return c * n.a + n.rgb;
}

float bruit_doux(vec2 p) { return sin(p.x + sin(p.y * 1.7)) * 0.5 + sin(p.y * 1.3 + sin(p.x * 0.9)) * 0.5; }

// L'image de l'écran, feuillages compris (ils sont dessinés avant l'eau).
vec3 lis_l_ecran(vec2 uv, float flou, vec3 sinon) {
	return textureLod(ecran, uv, flou).rgb;
}

vec3 relief(vec2 p, float e) { return (texture(vagues, p).xyz * 2.0 - 1.0) * vec3(e, e, 1.0); }

// Le tapis d'algues du marais : de grandes plaques, trouées, faites de milliers de petites feuilles rondes.
float des(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float doux_(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(des(i), des(i + vec2(1.0, 0.0)), f.x), mix(des(i + vec2(0.0, 1.0)), des(i + vec2(1.0)), f.x), f.y);
}
// renvoie : la plaque (0 à 1), le hasard de la feuille, sa hauteur
vec3 algues(vec2 p, float creux, float loin) {
	float plaque = doux_(p * 0.045 + 3.0) * 0.55 + doux_(p * 0.17 + 20.0) * 0.30 + doux_(p * 0.62) * 0.15;
	plaque += 0.10 * (1.0 - smoothstep(0.1, 0.7, creux));
	// le fond du tapis : une mousse fine et continue, effilochée sur les bords
	float fin_ = doux_(p * 5.3) * 0.5 + doux_(p * 13.7 + 4.0) * 0.5;
	float tapis = smoothstep(0.50, 0.58, plaque + (fin_ - 0.5) * 0.16);
	vec3 r = vec3(tapis * 0.94, fin_ * 0.75, 0.35 + fin_ * 0.55);
	// par-dessus, et tout autour, de petites feuilles rondes posées au hasard
	// (les deux premières tailles : des lentilles d'eau minuscules, qui font tout le tapis)
	for (int k = 0; k < 5; k++) {
		float t = k == 0 ? 0.017 : k == 1 ? 0.026 : k == 2 ? 0.045 : k == 3 ? 0.070 : 0.115;
		if (k < 2 && loin > 9.0) continue;
		float an = float(k) * 1.1 + 0.4;
		vec2 pk = p;
		if (k < 2) pk += vec2(doux_(p * 9.0 + 5.0), doux_(p * 9.0 + 41.0)) * 0.11 + vec2(doux_(p * 31.0), doux_(p * 31.0 + 7.0)) * 0.03;      // sinon on voit qu'elles sont rangées
		vec2 q = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * pk / t + float(k) * 17.0;
		vec2 i = floor(q);
		vec2 c = fract(q) - 0.5 - (vec2(des(i + 5.3), des(i.yx + 91.7)) - 0.5) * 0.62;
		float la = step(des(i + 1.7), smoothstep(0.40, 0.60, plaque) * (k < 2 ? 0.80 : k == 4 ? 0.10 : 0.26));
		float f = la * (1.0 - smoothstep(0.17 + 0.15 * des(i + 3.1), 0.24 + 0.15 * des(i + 3.1), length(c)));
		float fente = smoothstep(0.02, 0.05, abs(c.x * cos(des(i + 6.1) * 6.3) + c.y * sin(des(i + 6.1) * 6.3)) + step(0.0, c.x * sin(des(i + 6.1) * 6.3) - c.y * cos(des(i + 6.1) * 6.3)));
		if (k > 1) f *= fente;
		if (f > 0.3) r = vec3(max(f, r.x), des(i + 2.0), (0.70 + 0.42 * des(i + 8.0)) * (1.08 - 1.5 * dot(c, c) * 2.2));
	}
	return mix(r, vec3(smoothstep(0.46, 0.60, plaque) * 0.9, 0.5, 0.7), smoothstep(9.0, 28.0, loin));
}

float recul(sampler2D f, vec2 uv, mat4 inverse_projection) {
	float z = textureLod(f, uv, 0.0).r;
	vec4 v = inverse_projection * vec4(uv * 2.0 - 1.0, z, 1.0);
	return v.z / v.w;
}

void fragment() {
	float loin = -VERTEX.z;
	vec2 p = monde.xz;
	vec3 n;
	float brassee = 0.0;
	if (genre == 2) {
		// le courant : deux lectures décalées dans le temps qui se relaient, l'eau semble couler sans fin
		float v = mix(0.55, 1.9, COLOR.r);
		float t1 = fract(TIME * 0.35);
		float t2 = fract(TIME * 0.35 + 0.5);
		float k = abs(t1 * 2.0 - 1.0);
		vec2 u = vec2(UV.x, UV.y);
		vec3 a = relief(u * vec2(0.42, 0.26) - vec2(0.0, t1 * v * 0.75), 0.5) + relief(u * vec2(1.05, 0.72) - vec2(0.0, t1 * v * 2.0) + 0.3, 0.35);
		vec3 b = relief(u * vec2(0.42, 0.26) - vec2(0.0, t2 * v * 0.75) + 0.47, 0.5) + relief(u * vec2(1.05, 0.72) - vec2(0.0, t2 * v * 2.0) + 0.81, 0.35);
		n = mix(a, b, k) * vec3(mix(0.7, 1.7, COLOR.r), mix(0.7, 1.7, COLOR.r), 1.0);
		n = vec3(aval.y * n.x + aval.x * n.y, -aval.x * n.x + aval.y * n.y, n.z);      // du sens du courant au monde
		float m1 = texture(ecume, u * vec2(0.30, 0.20) - vec2(0.0, t1 * v * 0.55)).r * 0.55 + texture(ecume, u.yx * vec2(0.11, 0.09) + vec2(t1 * v * 0.25, 0.2)).r * 0.65;
		float m2 = texture(ecume, u * vec2(0.30, 0.20) - vec2(0.0, t2 * v * 0.55) + 0.37).r * 0.55 + texture(ecume, u.yx * vec2(0.11, 0.09) + vec2(t2 * v * 0.25, 0.7)).r * 0.65;
		float tache = bruit_doux(p * 0.55 + TIME * 0.2) * 0.5 + 0.5;
		brassee = COLOR.r * mix(m1, m2, k) * mix(0.45, 1.15, tache);
	} else {
		float grand = genre == 0 ? 1.0 : genre == 3 ? 0.14 : 0.42;
		n = relief(p / 23.0 + TIME * vec2(0.012, 0.008), 0.32 * grand) + relief(p / 9.0 - TIME * vec2(0.014, -0.019), 0.30 * grand) + relief(p / 3.1 + TIME * vec2(0.036, 0.024), 0.24 * grand) + relief(p.yx / 1.3 - TIME * vec2(0.05, 0.07), 0.12);
	}
	if (pluie.x > 0.01 && loin < 45.0) {            // la pluie : des ronds qui s'agrandissent
		vec2 r = vec2(0.0);
		for (int k = 0; k < 3; k++) {
			vec2 g = p * (1.5 + float(k) * 0.55) + float(k) * 19.0;
			vec2 i = floor(g);
			float h0 = des(i + 0.7);
			float t = fract(TIME * (0.9 + 0.5 * h0) + h0);
			vec2 e = fract(g) - 0.5 - (vec2(des(i + 3.1), des(i + 8.3)) - 0.5) * 0.5;
			float l = length(e);
			float o = sin((l - t * 0.42) * 62.0) * smoothstep(0.09, 0.0, abs(l - t * 0.42)) * (1.0 - t) * step(h0, pluie.x * 0.9 + 0.1);
			r += e / max(l, 0.02) * o;
		}
		n.xy += r * 0.55 * (1.0 - smoothstep(18.0, 45.0, loin));
	}
	float calme = mix(1.0, 0.30, smoothstep(30.0, 500.0, loin));
	vec3 N = normalize(vec3(n.x * calme, n.z, n.y * calme));

	// ce qu'il y a sous l'eau
	vec3 V = normalize(vue);
	float zf = recul(fond, SCREEN_UV, INV_PROJECTION_MATRIX);
	float epais = max(VERTEX.z - zf, 0.0) / max(-V.z, 0.05);
	vec2 tord = (VIEW_MATRIX * vec4(N.x, 0.0, N.z, 0.0)).xy * 0.055 * clamp(epais * 0.8, 0.0, 1.0) / (1.0 + loin * 0.05);
	vec2 uv = SCREEN_UV + tord;
	float z2 = recul(fond, uv, INV_PROJECTION_MATRIX);
	if (z2 > VERTEX.z) { uv = SCREEN_UV; z2 = zf; }                 // ce point est devant l'eau : on ne le tord pas
	epais = max(VERTEX.z - z2, 0.0) / max(-V.z, 0.05);
	vec3 boit = genre == 0 ? vec3(0.34, 0.095, 0.075) : vec3(0.34, 0.150, 0.160);
	vec3 teinte = genre == 0 ? vec3(0.008, 0.070, 0.105) : vec3(0.020, 0.062, 0.060);
	if (genre == 3) {                              // une eau brune et trouble
		boit = vec3(0.95, 1.05, 1.75);
		teinte = vec3(0.040, 0.044, 0.016);
	}
	float clarte = clarte_du_jour();
	vec3 sous = lis_l_ecran(uv, clamp(epais * 0.22, 0.0, 2.5), teinte);
	vec3 passe = exp(-epais * boit * 1.55);
	vec3 dedans = sous * passe + teinte * clarte * (1.0 - passe) * 1.15;

	// ce qu'elle reflète : d'abord ce qui est à l'écran (rives, arbres, montagne), sinon le ciel
	vec3 Vm = normalize(monde - oeil);
	vec3 Nr = normalize(vec3(N.x * 0.55, 1.0, N.z * 0.55));
	vec3 R = reflect(Vm, Nr);
	R.y = abs(R.y);
	vec3 reflet = ciel(R);
	vec3 rv = (VIEW_MATRIX * vec4(R, 0.0)).xyz;
	vec3 q = vue;
	float pas = 0.25 + loin * 0.035;
	for (int i = 0; i < 26; i++) {
		q += rv * pas;
		pas *= 1.17;
		vec4 e = PROJECTION_MATRIX * vec4(q, 1.0);
		vec2 s = e.xy / e.w * 0.5 + 0.5;
		if (e.w <= 0.0 || s.x < 0.0 || s.x > 1.0 || s.y < 0.0 || s.y > 1.0) break;
		float zs = recul(fond, s, INV_PROJECTION_MATRIX);
		if (zs > q.z && zs < -0.5) {
			// touché : on revient en arrière par moitiés pour trouver l'endroit exact (sinon le reflet est en escalier)
			vec3 a = q - rv * pas / 1.17;
			vec3 b = q;
			for (int j = 0; j < 5; j++) {
				vec3 m = (a + b) * 0.5;
				vec4 em = PROJECTION_MATRIX * vec4(m, 1.0);
				vec2 sm = em.xy / em.w * 0.5 + 0.5;
				if (recul(fond, sm, INV_PROJECTION_MATRIX) > m.z) { b = m; s = sm; } else { a = m; }
			}
			if (zs - q.z < pas * 2.2 + 1.5) {
				vec2 m = smoothstep(vec2(0.0), vec2(0.10), s) * (1.0 - smoothstep(vec2(0.90), vec2(1.0), s));
				reflet = mix(reflet, lis_l_ecran(s, 1.5, vec3(0.040, 0.055, 0.016)), m.x * m.y);
			}
			break;
		}
	}
	float face = max(dot(-Vm, Nr), 0.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - face, 5.0);
	fresnel = min(fresnel, 0.82);

	// l'écume : une dentelle le long des rives, et dans les endroits où ça dévale
	float creux = max(monde.y - (genre == 0 ? hauteur(p) : monde.y - epais * abs(Vm.y)), 0.0);
	float dentelle = texture(ecume, p / 3.6 + TIME * vec2(0.010, 0.006)).r * 0.6 + texture(ecume, p / 1.7 - TIME * vec2(0.012, 0.009)).r * 0.5;
	float bord = 1.0 - smoothstep(0.0, genre == 0 ? 0.42 : 0.10, creux);
	float vague = genre == 0 ? 0.5 + 0.5 * sin(creux * 5.5 - TIME * 1.1 + bruit_doux(p * 0.08) * 6.0) : 0.0;
	float blanc = genre == 0 ? bord * smoothstep(0.30, 0.75, dentelle + bord * 0.30) * 0.60 + (1.0 - smoothstep(0.3, 1.5, creux)) * smoothstep(0.80, 1.0, vague) * smoothstep(0.35, 0.8, dentelle) * 0.55 : bord * dentelle * 0.35;
	blanc = clamp(blanc + smoothstep(0.22, 0.85, brassee) * 0.72, 0.0, 1.0) * (1.0 - smoothstep(120.0, 400.0, loin));

	float ombre = mix(0.45, 1.0, texture(carte_lumiere, sur_la_carte(p)).r);
	EMISSION = mix(mix(dedans, reflet, fresnel), vec3(0.58, 0.62, 0.64) * ombre * clarte, blanc);
	// tout au bord, l'eau devient transparente : pas de ligne dure sur le sable
	EMISSION = mix(lis_l_ecran(SCREEN_UV, 0.0, teinte), EMISSION, smoothstep(0.0, 0.10, epais));
	ALBEDO = vec3(0.0);
	METALLIC = 0.0;
	ROUGHNESS = mix(0.17, 0.28, smoothstep(20.0, 400.0, loin));      // plus lisse, un seul reflet du soleil peut devenir infini (point noir)
	SPECULAR = 0.42 * (1.0 - blanc) * ombre * smoothstep(0.02, 0.16, epais);
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	if (genre == 3 && epais > 0.02) {
		vec3 al = algues(p, creux, loin);
		vec3 vert = mix(vec3(0.048, 0.082, 0.012), vec3(0.128, 0.150, 0.024), al.y) * mix(0.45, 1.12, al.z);
		vert = mix(vert, vec3(0.150, 0.088, 0.022), step(0.955, al.y) * 0.7);          // quelques feuilles rousses
		float al_ = al.x * smoothstep(0.02, 0.06, epais);
		ALBEDO = vert * al_;
		EMISSION = mix(EMISSION, vert * vec3(0.30, 0.34, 0.36) * ombre * clarte, al_);
		ROUGHNESS = mix(ROUGHNESS, 0.62, al_);
		SPECULAR = mix(SPECULAR, 0.25, al_);
		NORMAL = normalize((VIEW_MATRIX * vec4(mix(N, vec3(0.0, 1.0, 0.0), al_), 0.0)).xyz);
	}
	if (oeil.y < monde.y - 0.02) {
		// vue d'en dessous
		EMISSION = sous * 0.75 + teinte * clarte * 0.4;
		SPECULAR = 0.0;
	}
}
