shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
#include "res://monde/vent.gdshaderinc"
#include "res://monde/pre.gdshaderinc"
// Un brin d'herbe. COLOR.r : 0 au pied, 1 à la pointe. COLOR.g : au hasard pour chaque brin.

uniform float portee = 14.0;           // l'herbe rapetisse avant de disparaître à cette distance
uniform float debut = -1.0;            // l'herbe lointaine ne commence qu'ici

varying vec3 monde;
varying vec3 normale;

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	vec3 p = VERTEX;                       // déjà dans le repère du monde
	float d = distance(oeil.xz, pied.xz);

	float taille = 1.0 - smoothstep(portee * 0.72, portee, d + COLOR.g * portee * 0.12);
	taille *= smoothstep(debut, debut + 4.0, d);
	taille *= 1.0 - smoothstep(0.35, 0.75, terre_nue(pied.xz));

	float f = rafale(pied.xz, TIME);
	float fremit = sin(TIME * 3.1 + pied.x * 1.7 + pied.z * 1.3 + COLOR.g * 5.0) * 0.022;
	vec2 couche = SENS_DU_VENT * (0.03 + 0.10 * f) + vec2(fremit, fremit * 0.6);
	float souple = COLOR.r * COLOR.r;

	p.y = (p.y - pied.y) * taille + pied.y;
	p.xz = mix(pied.xz, p.xz, step(0.01, taille)) + couche * souple * taille;
	p.y -= dot(couche, couche) * souple * 1.6;

	monde = p;
	normale = normalize(mat3(VIEW_MATRIX) * (vec3(0.0, 1.0, 0.0) + (p - pied) * 0.8));
	VERTEX = p;
}

void fragment() {
	vec3 c = couleur_du_pre(monde.xz);
	NORMAL = normale;
	ALBEDO = c * mix(0.62, 1.62, COLOR.r) * mix(0.86, 1.14, COLOR.g);
	BACKLIGHT = c * COLOR.r * 0.80;
	ROUGHNESS = 0.82;
	SPECULAR = 0.14;
	AO = mix(0.60, 1.0, COLOR.r);
	AO_LIGHT_AFFECT = 0.4;
}
