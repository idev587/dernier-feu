class_name Flambeau
extends Node3D
## Le feu au bout de la torche qu'on tient : une flamme, et une lumière chaude qui vacille autour de nous. Sert aussi à la lampe tempête.

const PORTEE := 22.0

var lampe := false                      # une petite flamme derrière son verre, mais une belle lumière, bien calme

var _flamme: MeshInstance3D
var _lumiere: OmniLight3D
var _pour_les_bras: OmniLight3D         # les mains sont tout près du feu : elles ont leur propre lumière, plus douce
var _t := randf() * 10.0
var _force := 0.0
var _recul := 0.0
var _dedans := 0.0                     # dans une maison, les murs renvoient la lumière : il en faut moins
var _regarde := 0.0
var _toit := false


func _ready() -> void:
	name = "Flambeau"
	position = Vector3(0.003, 0.335, 0) if not lampe else Vector3(0.0, 0.115, 0.0)
	_flamme = MeshInstance3D.new()
	_flamme.mesh = Foyer.forme()
	_flamme.layers = 2
	_flamme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flamme.extra_cull_margin = 2.0
	var m := Foyer._matiere.duplicate() as ShaderMaterial
	m.set_shader_parameter("champ", Bras.CHAMP_DES_BRAS)
	m.set_shader_parameter("force", 0.85)
	m.render_priority = 20
	_flamme.material_override = m
	add_child(_flamme)
	_lumiere = OmniLight3D.new()
	_lumiere.light_color = Color(1.0, 0.72, 0.44)
	_lumiere.omni_range = PORTEE * (1.35 if lampe else 1.0)
	_lumiere.omni_attenuation = 1.0
	_lumiere.light_specular = 0.35
	_lumiere.top_level = true
	_lumiere.light_cull_mask = 1
	add_child(_lumiere)
	_pour_les_bras = OmniLight3D.new()
	_pour_les_bras.light_color = Color(1.0, 0.62, 0.32)
	_pour_les_bras.omni_range = 1.6
	_pour_les_bras.light_cull_mask = 2
	_pour_les_bras.top_level = true
	add_child(_pour_les_bras)


func _process(delta: float) -> void:
	_t += delta
	var montre := is_visible_in_tree()
	_force = move_toward(_force, 1.0 if montre else 0.0, delta * 3.0)
	_lumiere.visible = _force > 0.01
	_pour_les_bras.visible = _lumiere.visible
	_flamme.visible = montre
	if not _lumiere.visible:
		return
	var camera := get_viewport().get_camera_3d()
	_flamme.global_basis = Basis.from_scale(Vector3(0.115, 0.215, 0.115) if not lampe else Vector3(0.022, 0.052, 0.022))        # la flamme monte toujours droit vers le ciel
	# la lumière part d'un peu plus haut que la main : le sol devant nous est éclairé, pas seulement le bras
	# contre un mur, elle recule : sinon il serait tout blanc
	var devant: float = (camera.get_parent() as Vue).frappe.devant if camera.get_parent() is Vue else 9.0
	_regarde -= delta
	if _regarde <= 0.0 and camera.get_parent() is Vue:
		_regarde = 0.5
		var partie: Partie = (camera.get_parent() as Vue).frappe.partie
		_toit = partie != null and partie.batiments.a_l_abri(camera.global_position)
	_dedans = move_toward(_dedans, 1.0 if _toit else 0.0, delta * 2.0)
	_recul = move_toward(_recul, 1.0 if devant < 1.2 else 0.0, delta * 4.0)
	_lumiere.global_position = camera.global_position + camera.global_basis * Vector3(0.30, 0.30, lerpf(-0.95, 0.10, _recul))
	var vacille := 1.0 + 0.08 * sin(_t * 11.0) + 0.07 * sin(_t * 17.3 + 1.0) + 0.06 * sin(_t * 5.1)
	if lampe:
		vacille = lerpf(1.0, vacille, 0.25) * 0.85
	_lumiere.light_energy = lerpf(1.0, 0.45, _dedans) * _force * lerpf(8.5, 5.0, _recul) * vacille * lerpf(1.0, 0.25, Journee.lumieres().jour)
	_pour_les_bras.global_position = global_position + camera.global_basis * Vector3(-0.05, 0.10, 0.10)
	_pour_les_bras.light_energy = _force * (0.20 if lampe else 0.55) * vacille * lerpf(1.0, 0.4, Journee.lumieres().jour)
