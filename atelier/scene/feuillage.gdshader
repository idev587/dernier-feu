shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, alpha_to_coverage;
// Feuillage : rameaux découpés, lumière qui traverse, intérieur de l'arbre plus sombre.
uniform sampler2D couleur : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 teinte : source_color = vec3(1.0);
uniform vec3 teinte2 : source_color = vec3(1.0);
uniform float eclat = 1.0;
uniform float traverse = 0.45;
uniform float seuil = 0.40;
uniform float lustre = 0.30;
varying vec3 nv;
varying vec3 tv;
varying vec3 bv;
void vertex() {
	nv = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tv = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
	bv = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);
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
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(couleur, 0));
	vec3 n = texture(relief, UV).rgb * 2.0 - 1.0;
	NORMAL = normalize(nv * (0.35 + n.z) + tv * n.x * 0.85 - bv * n.y * 0.85);
	float var = COLOR.g;
	vec3 t = mix(teinte, teinte2, var);
	vec3 alb = c.rgb * t * mix(0.88, 1.12, fract(var * 7.31)) * eclat;
	float ao = COLOR.r;
	ALBEDO = alb * mix(0.50, 1.0, ao);
	BACKLIGHT = alb * vec3(1.15, 1.25, 0.55) * traverse * ao;
	ROUGHNESS = 0.62;
	SPECULAR = lustre * ao;
	AO = ao;
	AO_LIGHT_AFFECT = 0.55;
}
