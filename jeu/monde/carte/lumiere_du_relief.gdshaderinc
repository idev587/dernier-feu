// L'ombre des montagnes est calculée d'avance (carte_lumiere). Elle retire le soleil, mais laisse la clarté du ciel :
// un versant à l'ombre reste lisible, il n'est jamais tout noir.
varying float au_soleil;                    // 0 : dans l'ombre du relief, 1 : en plein soleil

void light() {
	float nl = dot(NORMAL, LIGHT);
	float s = LIGHT_IS_DIRECTIONAL && LIGHT_COLOR.r > LIGHT_COLOR.b ? mix(1.0, au_soleil, smoothstep(0.45, 1.3, LIGHT_COLOR.r) * mix(0.35, 1.0, pluie.w)) : 1.0;      // seulement le soleil, pas la clarté du ciel
	vec3 recu = LIGHT_COLOR * ATTENUATION * s;
	DIFFUSE_LIGHT += recu * clamp(nl, 0.0, 1.0) / PI;
	// un reflet discret, comme sur une pierre ou une terre un peu humide
	vec3 h = normalize(VIEW + LIGHT);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float nv = clamp(dot(NORMAL, VIEW), 0.001, 1.0);
	float a = max(ROUGHNESS * ROUGHNESS, 0.02);
	float d = nh * nh * (a * a - 1.0) + 1.0;
	float D = a * a / (PI * d * d);
	float n = clamp(nl, 0.0, 1.0);
	float V = 0.25 / max(mix(n * nv * 2.0, n + nv, a) * 0.5, 0.02);
	float F = 0.04 + 0.22 * pow(1.0 - clamp(dot(h, LIGHT), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += recu * min(D * V * F * n, 1.6) * SPECULAR_AMOUNT * 0.45;
}
