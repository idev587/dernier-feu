shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, skip_vertex_transform, shadows_disabled;      // sinon le carré se fait de l'ombre à lui-même
#include "res://monde/carte/carte.gdshaderinc"
// Un arbre vu de loin : un simple carré qui regarde le joueur, avec les trois photos prises sous l'angle le plus proche.
// INSTANCE_CUSTOM : espèce, debout (1) ou coupé (0), hasard.

global uniform vec3 oeil;

uniform sampler2DArray photos_a : source_color, filter_linear_mipmap, repeat_disable;      // les 14 premières espèces
uniform sampler2DArray photos_b : source_color, filter_linear_mipmap, repeat_disable;      // les suivantes
uniform sampler2DArray pentes : filter_linear_mipmap, repeat_disable;
uniform vec4 formats[28];                    // centre et rayon de chaque espèce
uniform vec2 debut = vec2(48.0, 55.0);       // il apparaît petit à petit entre ces distances
uniform float plus_loin[28];                 // les plus hauts arbres deviennent une photo plus loin que les autres
uniform vec2 fin = vec2(100000.0, 100001.0);

const float COTE = 8.0;

varying vec2 uv1;
varying vec2 uv2;
varying vec2 uv3;
varying flat vec3 poids;
varying flat vec4 infos;                     // espèce, visible, hasard, soleil
varying flat vec2 tourne;
varying flat float neige;
varying float bas;                           // 1 : le pied d'un arbre entouré d'autres arbres
varying flat vec2 case1;
varying flat vec2 case2;
varying flat vec2 case3;

vec3 direction(vec2 c) {
	vec2 e = c / (COTE - 1.0) * 2.0 - 1.0;
	vec2 p = vec2(e.x + e.y, e.x - e.y) * 0.5;
	return normalize(vec3(p.x, 1.0 - abs(p.x) - abs(p.y), p.y));
}

void cadre(vec3 d, out vec3 x, out vec3 y) {
	x = normalize(cross(d.y > 0.999 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0), d));
	y = cross(d, x);
}

vec2 sur_la_photo(vec2 c, vec3 o, vec3 r) {
	vec3 d = direction(c);
	vec3 x;
	vec3 y;
	cadre(d, x, y);
	vec3 p = o - r * dot(o, d) / min(dot(r, d), -0.2);          // là où le regard traverse la photo
	return vec2(dot(p, x), -dot(p, y)) * 0.5 + 0.5;
}

void vertex() {
	int e = int(INSTANCE_CUSTOM.x + 0.5);
	vec4 f = formats[e];
	float taille = length(MODEL_MATRIX[0].xyz);
	vec2 angle = MODEL_MATRIX[0].xz / taille;                  // cosinus et sinus de la rotation
	vec3 pied = MODEL_MATRIX[3].xyz;
	vec3 centre = (MODEL_MATRIX * vec4(f.xyz, 1.0)).xyz;
	float rayon = f.w * taille;

	float loin = distance(oeil, pied);
	float v = smoothstep(debut.x * plus_loin[e], debut.y * plus_loin[e], loin) * (1.0 - smoothstep(fin.x, fin.y, loin));
	vec3 vers = IN_SHADOW_PASS ? vers_soleil : normalize(oeil - centre);
	vec3 x;
	vec3 y;
	cadre(vers, x, y);
	vec3 point = centre + (x * VERTEX.x + y * VERTEX.y) * rayon;
	if (v <= 0.0 || INSTANCE_CUSTOM.y < 0.5) point = vec3(0.0, -500.0, 0.0);

	// tout ramener dans le repère de l'arbre
	mat3 vers_arbre = transpose(mat3(MODEL_MATRIX)) / (taille * taille);
	vec3 o = vers_arbre * (point - centre) / f.w;
	vec3 r = normalize(vers_arbre * (IN_SHADOW_PASS ? -vers_soleil : point - oeil));
	vec3 d = normalize(vers_arbre * vers);
	d = normalize(vec3(d.x, max(d.y, 0.0), d.z));
	vec2 p = d.xz / (abs(d.x) + d.y + abs(d.z));
	vec2 g = clamp((vec2(p.x + p.y, p.x - p.y) * 0.5 + 0.5) * (COTE - 1.0), 0.0, COTE - 1.0);
	vec2 c = min(floor(g), COTE - 2.0);
	vec2 k = g - c;
	case1 = c;
	case2 = c + (k.x > k.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
	case3 = c + 1.0;
	poids = vec3(min(1.0 - k.x, 1.0 - k.y), abs(k.x - k.y), min(k.x, k.y));
	poids = pow(max(poids, vec3(0.0)), vec3(2.6));             // la photo la plus proche domine : moins de flou
	poids /= poids.x + poids.y + poids.z;
	uv1 = sur_la_photo(case1, o, r);
	uv2 = sur_la_photo(case2, o, r);
	uv3 = sur_la_photo(case3, o, r);

	vec4 l = textureLod(carte_lumiere, sur_la_carte(pied.xz), 0.0);
	infos = vec4(float(e), v, INSTANCE_CUSTOM.z, l.r);
	neige = l.a;
	bas = (1.0 - smoothstep(0.24, 0.62, (point.y - pied.y) / (2.0 * rayon))) * smoothstep(0.15, 0.75, l.b);
	tourne = angle;
	VERTEX = (VIEW_MATRIX * vec4(point, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(vers, 0.0)).xyz;
}

vec4 photo(vec3 p) { return p.z < 13.5 ? texture(photos_a, p, -0.6) : texture(photos_b, vec3(p.xy, p.z - 14.0), -0.6); }

vec3 place(vec2 uv, vec2 c) { return vec3((clamp(uv, 0.004, 0.996) + c) / COTE, infos.x); }

void fragment() {
	// il apparaît grain par grain, pendant que le vrai arbre s'efface
	float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (grain >= infos.y) discard;

	vec3 a = place(uv1, case1);
	vec3 b = place(uv2, case2);
	vec3 c = place(uv3, case3);
	vec4 f1 = photo(a);
	vec4 f2 = photo(b);
	vec4 f3 = photo(c);
	vec3 w = vec3(f1.a, f2.a, f3.a) * poids;
	float plein = w.x + w.y + w.z;
	float lod = textureQueryLod(photos_a, a.xy).x;
	float alpha = plein * (1.0 + clamp(lod - 1.0, 0.0, 6.0) * 0.10);
	ALPHA = clamp(alpha, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	w /= max(plein, 0.001);

	vec3 couleur = f1.rgb * w.x + f2.rgb * w.y + f3.rgb * w.z;
	vec4 n4 = texture(pentes, a) * w.x + texture(pentes, b) * w.y + texture(pentes, c) * w.z;
	vec3 n = n4.xyz * 2.0 - 1.0;
	n = vec3(tourne.x * n.x - tourne.y * n.z, n.y, tourne.y * n.x + tourne.x * n.z);
	float creux = n4.a;

	float ombre = mix(0.50, 1.0, infos.w);
	couleur *= mix(vec3(0.90, 0.92, 0.94), vec3(1.10, 1.06, 0.98), infos.z) * ombre;
	couleur *= mix(1.0, 0.40, bas);
	float blanc = neige_posee(neige * 0.74, n.y * 0.75 + 0.20, fract(infos.z * 7.0) * 0.3 + creux * 0.6) * 0.86;
	couleur = mix(couleur, BLANC_NEIGE * ombre, blanc);
	// au loin, une forêt est plus sombre qu'un arbre seul : les couronnes se font de l'ombre entre elles
	float masse = smoothstep(90.0, 380.0, -VERTEX.z) * (1.0 - blanc);
	couleur *= mix(vec3(1.0), vec3(0.60, 0.70, 0.74), masse);
	ALBEDO = couleur * mix(0.38, 0.86, smoothstep(0.1, 0.95, creux));
	BACKLIGHT = couleur * vec3(1.15, 1.10, 0.42) * 0.55 * creux * (1.0 - 0.6 * masse) * contre_jour((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 nv = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	NORMAL = dot(nv, nv) > 0.01 ? normalize(nv) : vec3(0.0, 0.0, 1.0);
	ROUGHNESS = 0.72;
	SPECULAR = 0.10 * creux;
	AO = mix(0.25, 1.0, creux);
	AO_LIGHT_AFFECT = 0.70;
}
