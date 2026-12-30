class_name Nettoie
extends CompositorEffect
## Un calcul de lumière impossible (une division par zéro sur une feuille vue par la tranche) donne parfois un point infini,
## et le halo en fait une grosse tache blanche pendant une image. On remplace ces points par la couleur voisine avant le halo.

const CODE := """#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D image;
layout(push_constant, std430) uniform P { ivec2 taille; ivec2 vide; } p;

bool mauvais(vec4 c) { return any(isnan(c)) || any(isinf(c)) || max(c.r, max(c.g, c.b)) > 30000.0; }

void main() {
	ivec2 q = ivec2(gl_GlobalInvocationID.xy);
	if (q.x >= p.taille.x || q.y >= p.taille.y) return;
	vec4 c = imageLoad(image, q);
	if (!mauvais(c)) return;
	vec4 s = vec4(0.0);
	for (int k = 0; k < 8; k++) {
		ivec2 d = ivec2(((k & 1) == 0 ? 3 : -3) * ((k & 4) == 0 ? 1 : 0) + ((k & 4) == 0 ? 0 : ((k & 2) == 0 ? 5 : -5)), (k & 4) == 0 ? ((k & 2) == 0 ? 3 : -3) : ((k & 1) == 0 ? 1 : -1));
		vec4 v = imageLoad(image, clamp(q + d, ivec2(0), p.taille - 1));
		if (!mauvais(v)) s += vec4(v.rgb, 1.0);
	}
	imageStore(image, q, vec4(s.a > 0.0 ? s.rgb / s.a : vec3(0.05), 1.0));
}
"""

var _rd: RenderingDevice
var _shader: RID
var _passe: RID


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	_rd = RenderingServer.get_rendering_device()
	if _rd:
		RenderingServer.call_on_render_thread(_prepare)


func _prepare() -> void:
	var source := RDShaderSource.new()
	source.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	source.source_compute = CODE
	var spirv := _rd.shader_compile_spirv_from_source(source)
	if spirv.compile_error_compute != "":
		push_warning("Nettoie : " + spirv.compile_error_compute)
		return
	_shader = _rd.shader_create_from_spirv(spirv)
	if _shader.is_valid():
		_passe = _rd.compute_pipeline_create(_shader)


func _render_callback(_type: int, donnees: RenderData) -> void:
	if not _passe.is_valid():
		return
	var tampons := donnees.get_render_scene_buffers() as RenderSceneBuffersRD
	if tampons == null:
		return
	var taille := tampons.get_internal_size()
	if taille.x == 0 or taille.y == 0:
		return
	var u := RDUniform.new()
	u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	u.binding = 0
	u.add_id(tampons.get_color_layer(0))
	var liste := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(liste, _passe)
	_rd.compute_list_bind_uniform_set(liste, UniformSetCacheRD.get_cache(_shader, 0, [u]), 0)
	var constantes := PackedInt32Array([taille.x, taille.y, 0, 0]).to_byte_array()
	_rd.compute_list_set_push_constant(liste, constantes, constantes.size())
	_rd.compute_list_dispatch(liste, (taille.x + 7) / 8, (taille.y + 7) / 8, 1)
	_rd.compute_list_end()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_PREDELETE and _shader.is_valid():
		_rd.free_rid(_shader)                       # la passe part avec lui
