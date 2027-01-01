class_name Foyer
extends Node3D
## Des flammes : le feu de camp et la torche. Lumière qui vacille, étincelles et un peu de fumée.

const PAR_PLANCHE := 90.0               # secondes de feu par planche

var bois := 240.0                       # secondes de feu qui restent (INF pour une torche)
var gros := 1.0
var clarte := -1.0                      # force de la lumière, si elle ne suit pas la taille de la flamme (lanterne)
var devant := Vector3.ZERO              # la lumière est posée ailleurs que dans la flamme (four)
var a_l_abri := false                   # une torche ne craint pas la pluie
var noye := false                       # sous la pluie, sans toit : il s'éteint et garde son bois
var _regarde := 0.0

var _lumiere: OmniLight3D
var _flammes: MeshInstance3D
var _etincelles: GPUParticles3D
var _fumee: GPUParticles3D
var _son: AudioStreamPlayer3D
var _force := 0.0
var _t := randf() * 10.0

static var _matiere: ShaderMaterial
static var _forme: ArrayMesh


func _ready() -> void:
	_flammes = MeshInstance3D.new()
	_flammes.mesh = forme()
	_flammes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flammes.scale = Vector3(0.55, 0.85, 0.55) * gros
	_flammes.visibility_range_end = 260.0
	add_child(_flammes)

	_lumiere = OmniLight3D.new()
	_lumiere.light_color = Color(1.0, 0.66, 0.36)
	_lumiere.omni_range = 15.0 * lerpf(0.75, 1.0, gros if clarte < 0.0 else clarte)
	_lumiere.omni_attenuation = 1.3
	_lumiere.position = Vector3.UP * 0.55 * gros + devant
	_lumiere.distance_fade_enabled = true
	_lumiere.distance_fade_begin = 60.0
	add_child(_lumiere)

	_etincelles = Effets.grains(self, global_position, 14 if gros > 0.8 else 5, 1.6, etincelle())
	_etincelles.finished.disconnect(_etincelles.queue_free)
	_etincelles.one_shot = false
	_etincelles.explosiveness = 0.0
	Effets.regle(_etincelles, {"boite": Vector3(0.16, 0.05, 0.16) * gros, "direction": Vector3.UP, "ouverture": 0.35, "vitesse": Vector2(0.5, 1.4), "taille": Vector2(0.4, 1.0), "gravite": -0.6, "frein": 0.9, "rebond": 0.0, "epaisseur": -100.0})
	if gros > 0.8:
		_fumee = Effets.nuage(self, global_position + Vector3.UP * 0.6, 12, 4.5, Vector2(0.25, 0.5), 3.2, Vector3(0.10, 0.05, 0.10), Vector3.UP, Vector2(0.5, 0.9), Color(0.34, 0.33, 0.33, 0.10))
		_fumee.finished.disconnect(_fumee.queue_free)
		_fumee.one_shot = false
		_fumee.explosiveness = 0.0
		_fumee.process_material.set_shader_parameter("gravite", -0.35)
		_son = AudioStreamPlayer3D.new()
		_son.stream = Sons.fichier("feu")
		_son.volume_db = 0.0
		_son.max_db = 0.0
		_son.unit_size = 4.0
		_son.max_distance = 26.0
		add_child(_son)
		_son.play(randf() * 20.0)


func brule() -> bool:
	return bois > 0.0 and not noye


func _process(delta: float) -> void:
	_regarde -= delta
	if not a_l_abri and _regarde <= 0.0:
		_regarde = 2.0
		var p := get_parent() as Piece
		noye = Journee.pluie > 0.45 and p != null and p.partie != null and not p.partie.batiments.a_l_abri(global_position + Vector3.UP * 0.8)
	if not noye:
		bois = maxf(bois - delta, 0.0)
	_t += delta
	_force = move_toward(_force, 1.0 if brule() else 0.0, delta * 0.8)
	var faible := lerpf(0.55, 1.0, smoothstep(0.0, 40.0, bois))         # il baisse avant de s'éteindre
	visible = _force > 0.01
	_flammes.scale = Vector3(0.55, 0.85 * faible, 0.55) * gros * maxf(_force, 0.02)
	_lumiere.light_energy = _force * faible * (gros if clarte < 0.0 else clarte) * lerpf(2.6, 1.0, Journee.lumieres().jour) * (2.3 + 0.35 * sin(_t * 11.0) + 0.30 * sin(_t * 17.3 + 1.0) + 0.2 * sin(_t * 5.1))
	_etincelles.emitting = brule() and gros > 0.2
	if _fumee:
		_fumee.emitting = brule()
		_son.stream_paused = not brule()


## Trois rectangles croisés, animés par flamme.gdshader.
static func forme() -> ArrayMesh:
	if _forme == null:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 3:
			var x := Vector3(cos(k * PI / 3.0), 0, sin(k * PI / 3.0)) * 0.5
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				s.set_uv(c)
				s.set_color(Color(k / 3.0, 0, 0))
				s.set_normal(Vector3.UP)
				s.add_vertex(x * (c.x * 2.0 - 1.0) + Vector3.UP * c.y)
		_forme = s.commit()
		_matiere = ShaderMaterial.new()
		_matiere.shader = preload("res://survie/flamme.gdshader")
		_matiere.render_priority = 8                 # après l'eau : sinon une rivière derrière la flamme l'efface
		_forme.surface_set_material(0, _matiere)
	return _forme


static func etincelle() -> Mesh:
	var b := QuadMesh.new()
	b.size = Vector2(0.012, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.62, 0.22)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.45, 0.10)
	m.emission_energy_multiplier = 4.0
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	b.material = m
	return b
