shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://monde/ciel/air.gdshaderinc"
// La colonne de lumière d'un colis : des voiles qui montent, plus pâles de près et en plein jour.
uniform vec3 couleur : source_color = vec3(1.0);
uniform float force = 1.0;
varying float loin;

void vertex() {
	// de loin, la colonne grossit un peu : on la voit toujours
	vec3 centre = MODEL_MATRIX[3].xyz;
	float d = distance(centre.xz, CAMERA_POSITION_WORLD.xz);
	VERTEX.xz *= clamp(d / 130.0, 0.55, 5.0);
	loin = d;
}

void fragment() {
	float bord = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float y = (1.0 - UV.y) * 400.0;
	float voile = 0.72 + 0.28 * sin(y * 0.10 - TIME * 2.6 + sin(UV.x * 12.566) * 1.5) * sin(y * 0.037 - TIME * 1.1);
	float haut = smoothstep(400.0, 120.0, y);
	ALBEDO = couleur * force * bord * voile * haut * mix(0.10, 0.34, clamp(jour.x, 0.0, 1.0)) * mix(0.35, 1.0, smoothstep(3.0, 40.0, loin));
}
