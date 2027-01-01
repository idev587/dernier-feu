shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://monde/vent.gdshaderinc"
#include "res://monde/carte/carte.gdshaderinc"
// Feuillage : rameaux découpés, lumière qui traverse, intérieur de l'arbre plus sombre.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 teinte : source_color = vec3(1.0);
uniform vec3 teinte2 : source_color = vec3(1.0);
uniform float eclat = 1.0;
uniform float traverse = 0.45;
uniform float seuil = 0.40;
uniform float lustre = 0.26;
uniform float souple = 0.0;            // saule : les longs fils se balancent
uniform float attache = 1.0;           // 0 = petite plante posée par terre, pas un arbre
uniform vec4 distances = vec4(-2.0, -1.0, 1000.0, 1001.0);   // apparaît entre x et y, disparaît entre z et w
instance uniform float graine : instance_index(6) = 0.0;
instance uniform float reste : instance_index(7) = 1.0;    // un arbre abattu perd ses rameaux un par un : 1 = tous, 0 = aucun
varying vec3 nv;
varying vec3 tv;
varying vec3 bv;
varying float masse;                     // les rameaux se groupent en boules : certaines dans la lumière, d'autres en retrait
varying flat vec2 ici;                  // neige et soleil à cet endroit de l'île
void vertex() {
	ici = textureLod(carte_lumiere, sur_la_carte(MODEL_MATRIX[3].xz), 0.0).ar;
	float var = COLOR.g;
	float bout = COLOR.b;                  // 0 à l'attache du rameau, 1 à sa pointe
	float force = rafale(MODEL_MATRIX[3].xz, TIME);

	nv = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tv = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
	bv = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);

	vec3 o = VERTEX * 1.15 + graine * 31.0;
	masse = 0.5 + 0.5 * sin(o.x * 1.25 + sin(o.y * 1.9) * 1.3) * sin(o.z * 1.35 + sin(o.x * 0.8 + o.y * 1.1) * 1.2);
	vec3 p = VERTEX;
	p += vent_dans_l_arbre(VERTEX, MODEL_MATRIX, graine, TIME) * attache;
	p += pousse * bout * 0.35;
	p += NORMAL * sin(TIME * (3.5 + 3.0 * var) + var * 50.0 + bout * 2.0) * 0.020 * bout * (0.3 + force);
	float balance = sin(TIME * 1.25 + var * 6.0 + VERTEX.y * 1.1) * 0.6 + force;
	p += vec3(balance, 0.0, sin(TIME * 0.9 + var * 9.0) * 0.6) * souple * bout * bout;

	// Passage d'une version à l'autre : les rameaux s'échangent un par un, on ne voit pas de saut.
	float d = distance(oeil, (MODEL_MATRIX * vec4(0.0, 4.0 * attache, 0.0, 1.0)).xyz);
	float la = smoothstep(distances.x, distances.y, d) * (1.0 - smoothstep(distances.z, distances.w, d));
	if (min(la, reste * 1.02) <= var * 0.98 + 0.01) p = vec3(0.0);
	VERTEX = p;
}

void fragment() {
	vec4 c = texture(couleur, UV);
	float lod = textureQueryLod(couleur, UV).x;
	c.a *= 1.0 + max(lod, 0.0) * 0.10;
	// une carte vue par la tranche disparaît doucement au lieu de faire un trait
	vec3 geo = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float face = abs(dot(geo, normalize(VERTEX)));
	c.a *= smoothstep(0.04, 0.22, face);
	ALPHA = clamp(c.a, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = seuil;
	vec3 n = vec3(texture(relief, UV).rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	NORMAL = normalize(nv * (0.35 + n.z) + tv * n.x * 0.85 - bv * n.y * 0.85);
	float var = fract(COLOR.g + graine * 0.37);
	vec3 t = mix(teinte, teinte2, var);
	vec3 alb = c.rgb * t * mix(0.88, 1.12, fract(var * 7.31)) * eclat;
	alb *= mix(vec3(0.66, 0.78, 0.80), vec3(1.26, 1.18, 1.04), masse);
	float ao = COLOR.r;
	// en zone froide, la neige se dépose sur les rameaux
	float haut = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	alb = mix(alb, BLANC_NEIGE, neige_posee(ici.x * 0.74, haut * 0.75 + 0.20, fract(var * 3.7)) * 0.88) * mix(0.56, 1.0, ici.y);
	ALBEDO = alb * mix(0.56, 0.92, ao);
	// le dos d'une feuille ne doit pas être dans l'ombre de la feuille elle-même : la lumière la traverse
	LIGHT_VERTEX += (VIEW_MATRIX * vec4(vers_soleil, 0.0)).xyz * 0.28;
	BACKLIGHT = alb * vec3(1.15, 1.10, 0.42) * traverse * 1.7 * ao * contre_jour((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	ROUGHNESS = 0.66;
	SPECULAR = lustre * 0.55 * ao;                 // une palme en plein soleil brille, elle ne devient pas blanche
	AO = mix(0.34, 1.0, ao);
	AO_LIGHT_AFFECT = 0.70;
}
