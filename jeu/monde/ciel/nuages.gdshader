shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://monde/ciel/air.gdshaderinc"
// Dessine une carte du ciel : de vrais nuages en volume, traversés pas à pas, éclairés par le soleil.
// Résultat : rgb = lumière des nuages, a = ce qui passe à travers (1 : ciel dégagé).

uniform sampler3D formes : repeat_enable, filter_linear_mipmap;
uniform sampler3D details : repeat_enable, filter_linear_mipmap;
uniform vec3 soleil = vec3(0.0, 1.0, 0.0);
uniform float temps = 0.0;                  // secondes
uniform float cote = 2048.0;                // taille de la carte en pixels
uniform vec3 directe = vec3(1.0, 0.955, 0.885);   // la lumière du soleil ou de la lune sur les nuages
uniform vec3 fond = vec3(1.0);                    // la clarté du ciel dedans
uniform float couverture = 0.50;            // 0 : ciel bleu, 1 : ciel couvert

const float BAS = 1.45;                     // altitude du dessous des nuages (km)
const float HAUT = 4.30;                    // sommet des plus gros
const float DENSITE = 34.0;                 // combien la lumière est arrêtée, par km

float etire(float x, float a, float b) { return clamp((x - a) / (b - a), 0.0, 1.0); }

// Où il y a des nuages : de grandes zones, avec des trous de ciel bleu entre elles.
float meteo(vec2 p) {
	float grand = textureLod(formes, vec3(p.x / 58.0, 0.31, p.y / 58.0), 1.0).r;
	float moyen = textureLod(formes, vec3(p.y / 21.0, 0.77, p.x / 21.0), 2.0).r;
	return clamp((grand * 0.42 + moyen * 0.58 - (0.98 - couverture)) * 4.2, 0.0, 1.0);
}

// Matière du nuage en un point. p : position (km), alt : altitude (km), m : météo à cet endroit, flou : niveau de détail.
float matiere(vec3 p, float alt, float m, float flou, bool fin) {
	float gros = 0.75 + (HAUT - BAS - 0.75) * m * m;                       // les petites zones donnent de petits nuages
	float h = (alt - BAS) / gros;
	if (h <= 0.0 || h >= 1.0) return 0.0;

	// Dessous plat, ventre large, sommet arrondi.
	float profil = smoothstep(0.0, 0.055, h) * mix(1.0, 0.34, smoothstep(0.12, 0.95, h)) * (1.0 - smoothstep(0.80, 1.0, h));
	vec3 q = vec3(p.x, alt - temps * 0.0011, p.z);
	float s = textureLod(formes, q / vec3(6.6, 5.4, 6.6), flou).r;
	float d = etire(s, 1.0 - (0.16 + 0.62 * m) * profil, 1.0) * 1.25;
	if (d <= 0.0 || !fin) return min(d, 1.0);

	// Les bords bourgeonnent comme un chou-fleur en haut, et s'effilochent en bas.
	float f = textureLod(details, (q + vec3(0.0, -temps * 0.0016, 0.0)) / 1.25, flou).r;
	float g = textureLod(details, q.zxy / 0.40, flou).r;
	float k = textureLod(details, q.yzx / 0.145, flou + 0.5).r;
	f = f * 0.52 + g * 0.32 + k * 0.16;
	f = mix(1.0 - f, f, smoothstep(0.03, 0.20, h));
	return clamp(etire(d, (1.0 - f) * 0.74 * (1.0 - d * 0.55) + 0.035, 1.0) * 1.65, 0.0, 1.0);
}

float phase(float mu, float g) {
	return (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * mu, 1.5) * 0.25;
}

void fragment() {
	vec3 d = depuis_carte(FRAGCOORD.xy / cote);
	float mu = dot(d, soleil);

	float t0 = jusqu_a(BAS, d.y);
	float t1 = min(jusqu_a(HAUT, d.y), t0 + 17.0);
	vec3 lumiere = vec3(0.0);
	float reste = 1.0;
	float loin = 0.0;
	float poids = 0.0;

	if (t0 < 95.0) {
		int pas_max = int(mix(190.0, 130.0, smoothstep(0.05, 0.6, d.y)));
		float pas = (t1 - t0) / float(pas_max);
		float flou = clamp(log2(t0 * 0.0011 * 128.0 / 4.9 + 0.0001), 0.0, 4.0);
		float hasard = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		float t = t0 + pas * (0.35 + 0.3 * hasard);
		vec2 glisse = VENT * temps;

		// trois lobes : la lumière rebondit plusieurs fois dans le nuage
		float p1 = mix(phase(mu, 0.72), phase(mu, -0.18), 0.42);
		float p2 = mix(phase(mu, 0.40), phase(mu, -0.10), 0.45);
		float p3 = phase(mu, 0.12);

		for (int i = 0; i < pas_max && t < t1; i++) {
			vec3 p = d * t;
			float alt = length(vec3(p.x, p.y + RAYON, p.z)) - RAYON;
			p.xz -= glisse;
			float m = meteo(p.xz);
			if (m <= 0.02) { t += pas * 2.5; continue; }                       // ciel bleu : on avance plus vite
			float n = matiere(p, alt, m, flou, true);
			if (n > 0.0) {
				// combien de nuage entre ce point et le soleil
				float epais = 0.0;
				float l = 0.045;
				float avant = 0.0;
				for (int k = 0; k < 6; k++) {
					float milieu = avant + l * 0.5;
					vec3 v = p + soleil * milieu;
					epais += matiere(v, alt + soleil.y * milieu, k < 3 ? m : meteo(v.xz), flou + float(k) * 0.4, k < 3) * l;
					avant += l;
					l *= 1.75;
				}
				epais *= DENSITE;
				float direct = exp(-epais) * p1 * 2.0 + exp(-epais * 0.26) * p2 * 2.1 + exp(-epais * 0.065) * p3 * 1.15;
				float h = clamp((alt - BAS) / 2.2, 0.0, 1.0);
				float poudre = 1.0 - 0.62 * exp(-n * 6.0);                 // les creux entre les boules sont plus sombres

				vec3 c = directe * direct * 1.42 * mix(poudre, 1.0, 0.35 + 0.65 * max(mu, 0.0));
				c += mix(vec3(0.115, 0.160, 0.225), vec3(0.200, 0.295, 0.475), sqrt(h)) * 0.98 * fond;   // l'herbe éclaire dessous, le ciel dessus

				float passe = exp(-n * DENSITE * pas);
				lumiere += c * (1.0 - passe) * reste;
				loin += t * (1.0 - passe) * reste;
				poids += (1.0 - passe) * reste;
				reste *= passe;
				if (reste < 0.012) { reste = 0.0; break; }
			}
			t += pas;
		}
	}

	// L'air bleuit et pâlit ce qui est loin.
	if (poids > 0.0) {
		float voile = 1.0 - exp(-pow(loin / poids / 46.0, 1.35));
		lumiere = mix(lumiere, air(d) * (1.0 - reste), voile);
	}

	// Très haut, de fins voiles de glace étirés par le vent.
	float tc = jusqu_a(8.5, d.y);
	vec2 c = (d.xz * tc - VENT * temps * 1.0) * mat2(vec2(0.86, -0.51), vec2(0.51, 0.86));
	float ou = textureLod(formes, vec3(c / 74.0, 0.12), 0.0).r;
	vec2 tord = vec2(textureLod(formes, vec3(c / 120.0, 0.45), 3.0).r, textureLod(formes, vec3(c / 120.0, 0.83), 3.0).r) - 0.47;
	vec2 e = c + tord * 6.0;
	float fil = textureLod(formes, vec3(e.x / 90.0, e.y / 21.0, 0.62), 1.0).r * 0.50
		+ textureLod(formes, vec3(e.x / 55.0, e.y / 7.0, 0.21), 0.5).r * 0.27
		+ textureLod(formes, vec3(e.x / 34.0, e.y / 2.6, 0.91), 0.0).r * 0.15
		+ textureLod(formes, vec3(e.x / 17.0, e.y / 0.9, 0.35), 0.0).r * 0.08;
	float glace = smoothstep(0.40, 0.72, fil) * smoothstep(0.42, 0.74, ou) * smoothstep(0.05, 0.30, d.y) * 0.44;
	vec3 blanc = vec3(0.96, 0.98, 1.0) * (0.92 + 0.9 * pow(max(mu, 0.0), 6.0)) * directe;
	lumiere += blanc * glace * reste;
	reste *= 1.0 - glace;

	COLOR = vec4(lumiere, reste);
}
