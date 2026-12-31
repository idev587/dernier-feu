class_name Meteo
extends Node3D
## La pluie : les nuages s'épaississent, il pleut quelques minutes, un orage gronde parfois, puis le sol sèche.
## Les gouttes et les éclaboussures sont calculées par la carte graphique (averse.gdshader) : elles ne coûtent presque rien.

const BEAU := Vector2(13.0, 24.0) * 60.0      # combien de temps il fait beau, en secondes
const PLUIE := Vector2(3.5, 6.0) * 60.0       # combien de temps il pleut
const MONTEE := 55.0                          # le ciel se couvre

static var il_pleut := false
static var reste := 11.0 * 60.0               # avant le prochain changement
static var orage := false

var journee: Journee
var partie: Partie

var _gouttes: MultiMeshInstance3D
var _bruit: AudioStreamPlayer
var _prochain_eclair := 8.0
var _abri := 0.0


func _ready() -> void:
	name = "Meteo"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_gouttes = MultiMeshInstance3D.new()
	_gouttes.multimesh = essaim()
	_gouttes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gouttes.custom_aabb = AABB(Vector3(-3000, -500, -3000), Vector3(6000, 2000, 6000))
	_gouttes.visible = false
	add_child(_gouttes)
	_bruit = AudioStreamPlayer.new()
	_bruit.stream = Sons.fichier("pluie")
	_bruit.stream.loop = true
	_bruit.volume_db = -60.0
	add_child(_bruit)


## Des rectangles que le shader place lui-même autour de nous : les traits de pluie, puis les éclaboussures.
func essaim() -> MultiMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		s.set_uv(c)
		s.add_vertex(Vector3(c.x - 0.5, c.y, 0))
	var forme := s.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/ciel/averse.gdshader")
	forme.surface_set_material(0, m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = forme
	mm.instance_count = 6400
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	return mm


func _process(delta: float) -> void:
	if not Journee.arrete:
		reste -= delta
		if reste <= 0.0:
			change(not il_pleut)
	var voulu := 1.0 if il_pleut else 0.0
	if Journee.arrete:                                     # essais et photos : on garde ce qui a été réglé
		voulu = Journee.gris
	Journee.gris = move_toward(Journee.gris, voulu, delta / MONTEE)
	var tombe := smoothstep(0.72, 1.0, Journee.gris)
	Journee.pluie = tombe
	Journee.mouille = move_toward(Journee.mouille, 1.0 if tombe > 0.25 else 0.0, delta / (35.0 if tombe > 0.25 else 150.0))

	var yeux := get_viewport().get_camera_3d().global_position
	var froid := Carte.neige(yeux.x, yeux.z)               # dans la neige, il neige : pas de pluie
	var ici := tombe * (1.0 - smoothstep(0.25, 0.6, froid))
	_gouttes.visible = ici > 0.01
	(_gouttes.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("force", ici)
	var dedans := partie != null and partie.batiments.a_l_abri(yeux)
	_abri = move_toward(_abri, 1.0 if dedans else 0.0, delta * 2.5)
	if ici > 0.01 and not _bruit.playing:
		_bruit.play(randf() * 5.0)
	elif ici <= 0.01 and _bruit.playing:
		_bruit.stop()
	_bruit.volume_db = linear_to_db(maxf(ici, 0.001) * lerpf(0.16, 0.055, _abri))
	if orage and tombe > 0.6 and journee:
		_prochain_eclair -= delta
		if _prochain_eclair <= 0.0:
			_prochain_eclair = randf_range(14.0, 42.0)
			eclate()


func eclate() -> void:
	journee.eclair = randf_range(0.45, 0.9)
	await get_tree().create_timer(0.16).timeout
	journee.eclair = maxf(journee.eclair, randf_range(0.2, 0.7))
	await get_tree().create_timer(randf_range(1.2, 4.0)).timeout
	Sons.joue_ici(self, "tonnerre_%d" % randi_range(1, 2), randf_range(-17.0, -12.0), randf_range(0.85, 1.1))


static func change(pluie: bool) -> void:
	il_pleut = pluie
	orage = pluie and randf() < 0.45
	var d := PLUIE if pluie else BEAU
	reste = randf_range(d.x, d.y)


static func recommence() -> void:
	il_pleut = false
	orage = false
	reste = 11.0 * 60.0
	Journee.heure = Journee.DEPART
	Journee.jours = 1
	Journee.gris = 0.0
	Journee.pluie = 0.0
	Journee.mouille = 0.0


static func donnees() -> Dictionary:
	return {"heure": Journee.heure, "jours": Journee.jours, "gris": Journee.gris, "mouille": Journee.mouille, "il_pleut": il_pleut, "orage": orage, "reste": reste}


static func reprend(d: Dictionary) -> void:
	recommence()
	Journee.heure = d.get("heure", Journee.DEPART)
	Journee.jours = d.get("jours", 1)
	Journee.gris = d.get("gris", 0.0)
	Journee.mouille = d.get("mouille", 0.0)
	il_pleut = d.get("il_pleut", false)
	orage = d.get("orage", false)
	reste = d.get("reste", reste)
