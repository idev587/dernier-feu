// Le vent, partagé par les arbres et l'herbe, et la place des yeux du joueur.

global uniform vec3 oeil;

instance uniform vec3 pousse : instance_index(0) = vec3(0.0);     // un coup ou une chute fait plier l'arbre (repère de l'arbre, en mètres au sommet)

const vec2 SENS_DU_VENT = vec2(0.86, 0.51);

// Les rafales traversent le paysage : entre 0,1 (calme) et 1 (fort).
float rafale(vec2 p, float temps) {
	float a = sin(dot(p, SENS_DU_VENT) * 0.11 - temps * 0.75);
	float b = sin(dot(p, vec2(-0.51, 0.86)) * 0.07 + temps * 0.23);
	return 0.55 + 0.45 * a * b;
}

// Déplacement d'un point de l'arbre. Le tronc et les feuilles utilisent la même formule :
// les feuilles restent donc toujours accrochées à leur branche.
vec3 vent_dans_l_arbre(vec3 p, mat4 place, float graine, float temps) {
	float force = rafale(place[3].xz, temps);
	float t = temps + graine * 20.0;

	// tout l'arbre penche un peu
	float haut = max(p.y - 0.6, 0.0);
	float penche = haut * haut * 0.0010 * force * (0.7 + 0.5 * sin(t * 1.15));
	vec3 d = vec3(SENS_DU_VENT.x, 0.0, SENS_DU_VENT.y) * penche;

	// les branches bougent plus que le tronc
	float loin_du_tronc = smoothstep(0.35, 3.2, length(p.xz) + max(p.y - 2.5, 0.0) * 0.25);
	float a = dot(p, vec3(0.90, 0.55, 1.10));
	d += vec3(sin(t * 1.7 + a), 0.7 * sin(t * 2.1 + a * 1.3 + 1.0), cos(t * 1.45 + a * 0.8)) * loin_du_tronc * force * 0.032;

	// du monde vers le modèle
	mat3 m = mat3(place);
	vec3 plie = pousse * (haut * haut * 0.014 + loin_du_tronc * 0.45);
	return (d * m) / max(dot(m[0], m[0]), 0.0001) + plie;
}
