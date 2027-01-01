shader_type spatial;
// L'œil d'une bête : l'iris, la pupille couchée (la vache) ou ronde (la poule), et le reflet humide.
uniform vec3 iris : source_color = vec3(0.060, 0.030, 0.015);
uniform vec3 blanc : source_color = vec3(0.16, 0.10, 0.08);
uniform vec2 pupille = vec2(0.20, 0.105);
uniform float rayon = 0.33;                 // l'iris sur l'image (0,5 : tout l'œil)
instance uniform float ferme : instance_index(5) = 0.0;

void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p);
	float fibre = 0.5 + 0.5 * sin(atan(p.y, p.x) * 46.0 + sin(r * 60.0) * 1.5);
	vec3 c = mix(iris * mix(0.7, 1.6, fibre * smoothstep(0.06, rayon, r)), blanc, smoothstep(rayon - 0.02, rayon + 0.02, r));
	c *= mix(1.0, 0.30, smoothstep(rayon - 0.07, rayon, r) * (1.0 - smoothstep(rayon, rayon + 0.04, r)));
	c = mix(vec3(0.004), c, smoothstep(0.85, 1.1, length(p / pupille)));
	ALBEDO = c * 0.9;
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.03;
}
