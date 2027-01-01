shader_type particles;
#include "res://monde/carte/carte.gdshaderinc"
// Éclats de bois, feuilles et poussière. Chaque grain part, freine, tourne, et se pose sur le sol.

uniform vec3 boite = vec3(0.05);        // demi-taille de la zone de départ
uniform vec3 direction = vec3(0.0, 1.0, 0.0);
uniform float plat = 1.0;               // feux d'artifice : 0, une couronne au lieu d'une boule
uniform float ouverture = 0.7;          // 0 : tout droit, 1 : dans tous les sens
uniform vec2 vitesse = vec2(1.0, 3.0);
uniform vec2 taille = vec2(0.6, 1.3);
uniform float gravite = 9.8;
uniform float frein = 0.6;
uniform float flotte = 0.0;             // feuilles : elles planent en zigzag
uniform float tourne = 9.0;
uniform float rebond = 0.25;
uniform float epaisseur = 0.012;        // hauteur au-dessus du sol une fois posé
uniform float grossit = 0.0;            // poussière : le nuage s'étale
uniform float fondu = 0.75;             // moment de la vie où le grain commence à disparaître
uniform bool nuage = false;

float h(uint n) {
	n = (n << 13U) ^ n;
	n = n * (n * n * 15731U + 789221U) + 1376312589U;
	return float(n & uint(0x7fffffff)) / float(0x7fffffff);
}

mat3 autour(vec3 axe, float a) {
	float c = cos(a);
	float s = sin(a);
	float t = 1.0 - c;
	return mat3(
		vec3(t * axe.x * axe.x + c, t * axe.x * axe.y + s * axe.z, t * axe.x * axe.z - s * axe.y),
		vec3(t * axe.x * axe.y - s * axe.z, t * axe.y * axe.y + c, t * axe.y * axe.z + s * axe.x),
		vec3(t * axe.x * axe.z + s * axe.y, t * axe.y * axe.z - s * axe.x, t * axe.z * axe.z + c));
}

void start() {
	uint n = NUMBER * 7U + RANDOM_SEED;
	vec3 a = vec3(h(n), h(n + 1U), h(n + 2U)) * 2.0 - 1.0;
	vec3 b = normalize(vec3(h(n + 3U), h(n + 4U), h(n + 5U)) * 2.0 - 1.0 + 0.001);
	b = plat < 1.0 ? normalize(vec3(b.x, b.y * plat, b.z)) : b;
	float g = mix(taille.x, taille.y, h(n + 6U));
	mat3 r = nuage ? mat3(1.0) : autour(b, h(n + 7U) * 6.28);
	TRANSFORM = mat4(vec4(r[0] * g, 0.0), vec4(r[1] * g, 0.0), vec4(r[2] * g, 0.0), vec4((EMISSION_TRANSFORM * vec4(a * boite, 1.0)).xyz, 1.0));
	VELOCITY = normalize(mix(normalize(direction), b, ouverture)) * mix(vitesse.x, vitesse.y, h(n + 8U));
	CUSTOM = vec4(h(n + 9U), 0.0, g, h(n + 10U));      // hasard, âge, taille, image
	COLOR = vec4(mix(0.78, 1.18, h(n + 11U)), mix(0.86, 1.10, h(n + 12U)), 1.0, 0.0);
}

void process() {
	CUSTOM.y += DELTA;
	float vie = clamp(CUSTOM.y / LIFETIME, 0.0, 1.0);

	VELOCITY.y -= gravite * DELTA;
	VELOCITY *= exp(-frein * DELTA);
	if (flotte > 0.0) {
		float p = CUSTOM.x * 40.0;
		VELOCITY.x += (sin(CUSTOM.y * 3.1 + p) + 0.5) * flotte * DELTA;
		VELOCITY.z += cos(CUSTOM.y * 2.6 + p * 1.7) * flotte * DELTA;
	}

	float sol = nuage ? 0.0 : hauteur(TRANSFORM[3].xz) + epaisseur;
	bool pose = !nuage && TRANSFORM[3].y <= sol + 0.002 && VELOCITY.y < 0.0;
	if (pose) {
		TRANSFORM[3].y = sol;
		VELOCITY.y = VELOCITY.y < -0.8 ? -VELOCITY.y * rebond : 0.0;
		VELOCITY.xz *= 0.55;
	}
	if (!nuage) {
		float w = tourne * (CUSTOM.x - 0.3) * (pose && VELOCITY.y == 0.0 ? 0.0 : 1.0);
		vec3 axe = normalize(vec3(CUSTOM.x - 0.5, CUSTOM.w - 0.5, 0.31));
		mat3 r = autour(axe, w * DELTA) * mat3(TRANSFORM[0].xyz, TRANSFORM[1].xyz, TRANSFORM[2].xyz);
		float g = CUSTOM.z * (1.0 - smoothstep(fondu, 1.0, vie));
		TRANSFORM[0].xyz = normalize(r[0]) * max(g, 0.0001);
		TRANSFORM[1].xyz = normalize(r[1]) * max(g, 0.0001);
		TRANSFORM[2].xyz = normalize(r[2]) * max(g, 0.0001);
		COLOR.a = 1.0;
	} else {
		float g = CUSTOM.z * (1.0 + grossit * sqrt(vie));
		TRANSFORM[0].xyz = vec3(g, 0.0, 0.0);
		TRANSFORM[1].xyz = vec3(0.0, g, 0.0);
		TRANSFORM[2].xyz = vec3(0.0, 0.0, g);
		COLOR.a = smoothstep(0.0, 0.06, vie) * pow(clamp(1.0 - vie, 0.0, 1.0), 1.6);
	}
}
