shader_type spatial;
uniform sampler2D mousse : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mousse_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terre_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
float al(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float br(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(al(i), al(i + vec2(1,0)), f.x), mix(al(i + vec2(0,1)), al(i + vec2(1,1)), f.x), f.y); }
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = pos.xz;
	float b = br(p * 0.35) * 0.5 + br(p * 1.3) * 0.3 + br(p * 5.0) * 0.2;
	float m = smoothstep(0.12, 0.42, b);
	vec3 a = texture(terre, p * 0.42).rgb * vec3(0.74, 0.66, 0.54);
	vec3 c = texture(mousse, p * 0.55).rgb * vec3(0.32, 0.44, 0.24);
	ALBEDO = mix(a, c, m) * vec3(0.92, 1.0, 0.9) * mix(0.75, 1.15, br(p * 0.12));
	NORMAL_MAP = mix(texture(terre_n, p * 0.42).rgb, texture(mousse_n, p * 0.55).rgb, m);
	ROUGHNESS = 0.96; SPECULAR = 0.2;
}
