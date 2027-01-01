shader_type spatial;
render_mode cull_back;
// La peau d'une bête à poil. Les images donnent le poil, la peau nue, la corne et l'ombre des plis ; la couleur et les taches
// viennent de chaque bête (hérédité) : avec les mêmes images, aucune vache ne ressemble à une autre.
uniform sampler2D relief : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D poil : repeat_disable, filter_linear_mipmap_anisotropic;         // ton du poil, peau nue, ombre
uniform sampler2D taches : repeat_disable, filter_linear_mipmap_anisotropic;       // ce qui blanchit d'abord, nuage 1, nuage 2, corne
instance uniform vec4 robe : source_color, instance_index(0) = vec4(0.045, 0.035, 0.030, 1.0);          // la couleur du poil
instance uniform vec4 fond : source_color, instance_index(1) = vec4(0.80, 0.77, 0.71, 1.0);             // la couleur du blanc
instance uniform vec4 motif : instance_index(2) = vec4(0.5, 1.0, 0.3, 0.0);       // part de couleur, blanc des pattes et de la face, hasard, or
instance uniform vec4 etat : instance_index(3) = vec4(0.0);                       // mouillé, sale, visé, petit
instance uniform vec4 nu_ : source_color, instance_index(4) = vec4(0.72, 0.52, 0.46, 0.5);              // la peau nue ; 4e : de tout rose (0) à tout sombre (1)
varying vec3 repos;

void vertex() {
	repos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 p = texture(poil, UV);
	vec4 t = texture(taches, UV);
	float ton = p.r - 0.5;
	// les taches : un des deux nuages selon la bête, au bord effrangé par les poils
	float n = mix(t.g, t.b, smoothstep(0.35, 0.65, motif.z));
	n = mix(n, 1.0 - n, step(0.5, fract(motif.z * 7.3)));
	n += (t.g - t.b) * (fract(motif.z * 23.7) - 0.5) * 0.7;
	float couleur = smoothstep(-0.022, 0.022, motif.x * 1.5 - 0.25 - n - t.r * motif.y + ton * 0.07);
	vec3 c = mix(fond.rgb, robe.rgb, couleur);
	c *= 1.0 + ton * mix(0.55, 1.15, couleur);                                    // le blanc montre moins ses poils
	c *= mix(0.80, 1.14, t.g) * mix(1.0, mix(0.72, 1.0, t.r), couleur * 0.5);      // le soleil et l'usure : jamais une couleur toute plate
	// la peau nue : rose ou sombre selon la bête, marbrée sur le mufle, toujours rose au pis
	float sombre = (1.0 - smoothstep(0.84, 0.95, t.r)) * smoothstep(-0.10, 0.10, nu_.a * 1.3 - 0.15 - t.r);
	vec3 peau = mix(nu_.rgb, vec3(0.040, 0.034, 0.033), sombre) * (0.88 + ton * 0.7);
	c = mix(c, peau, p.g);
	c = mix(c, mix(vec3(0.34, 0.27, 0.19), vec3(0.055, 0.045, 0.038), smoothstep(0.5, 0.2, dot(fond.rgb, vec3(0.33)) * (1.0 - couleur) + 0.1)) * (0.8 + ton * 0.9), t.a);
	float ombre = p.b;
	c *= mix(0.42, 1.0, ombre);
	// la terre monte sur les pattes et le ventre
	float boue = etat.y * smoothstep(0.15, 0.75, t.r + ton * 0.3) * (1.0 - p.g);
	c = mix(c, vec3(0.125, 0.085, 0.050) * (0.85 + ton), boue * 0.75);
	c *= mix(1.0, 0.62, etat.x * (1.0 - t.a));
	vec3 vers = normalize(VIEW);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.25;
	float bord = pow(1.0 - clamp(dot(NORMAL, vers), 0.0, 1.0), 3.0) * (1.0 - p.g) * (1.0 - t.a);
	float dessus = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0) * couleur * (1.0 - p.g) * (1.0 - t.a);      // le poil du dos prend la lumière du ciel : le noir garde son volume
	ALBEDO = mix(c, c * 1.25 + 0.035, bord) + vec3(0.012, 0.012, 0.013) * dessus * (0.7 + ton);
	float or_ = motif.w * couleur;
	ROUGHNESS = mix(mix(mix(0.66, 0.50, p.g), 0.46, t.a), 0.34, etat.x * 0.8) - or_ * 0.28;
	METALLIC = or_ * 0.35;
	SPECULAR = mix(0.38, 0.45, p.g) * mix(0.5, 1.0, ombre);
	AO = mix(0.55, 1.0, ombre);
	AO_LIGHT_AFFECT = 0.25;
	BACKLIGHT = c * 0.035 * (1.0 - t.a);
	EMISSION = vec3(0.9, 0.8, 0.5) * etat.z * 0.03;
}
