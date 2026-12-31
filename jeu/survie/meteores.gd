class_name Meteores
extends Node3D
## Certaines nuits, une étoile tombe : on la voit traverser le ciel, le sol tremble, et une colonne bleue montre où elle est.
## La météorite se casse à la pioche en fer et donne du métal d'étoile. Elle refroidit et disparaît au bout d'un jour et demi.

const VOL := 5.5                        # secondes de traversée du ciel
const RESTE := 22.0 * 60.0              # temps avant qu'elle s'éteigne
const ENTRE := Vector2(9.0, 16.0) * 60.0
const BLEU := Color(0.42, 0.74, 1.0)

var partie: Partie
var prochaine := 7.0 * 60.0             # de nuit seulement
var place := Vector3.INF
var fin := 0.0                          # à quelle heure de jeu elle s'éteint
var pierre: Gisement = null

var _vol := -1.0
var _depart := Vector3.ZERO
var _boule: MeshInstance3D
var _lumiere: OmniLight3D
var _trainee: GPUParticles3D
var _colonne: MeshInstance3D
var _vue := false


func _ready() -> void:
	name = "Meteores"
	_boule = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(3.2, 4.4, 6.0)
	m.disable_fog = true
	s.material = m
	_boule.mesh = s
	_boule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boule.visible = false
	add_child(_boule)
	_trainee = Effets.grains(_boule, Vector3.ZERO, 120, 1.6, braise())
	_trainee.finished.disconnect(_trainee.queue_free)
	_trainee.one_shot = false
	_trainee.explosiveness = 0.0
	_trainee.local_coords = false
	_trainee.emitting = false
	_trainee.visibility_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	Effets.regle(_trainee, {"boite": Vector3.ONE * 0.7, "direction": Vector3.UP, "ouverture": 1.0, "vitesse": Vector2(0.5, 4.0), "taille": Vector2(0.6, 2.2), "gravite": 0.4, "frein": 0.6, "rebond": 0.0, "epaisseur": -500.0})
	_lumiere = OmniLight3D.new()
	_lumiere.light_color = BLEU
	_lumiere.omni_range = 24.0
	_lumiere.omni_attenuation = 1.2
	_lumiere.visible = false
	add_child(_lumiere)
	_colonne = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.2
	c.bottom_radius = 1.2
	c.height = 400.0
	c.radial_segments = 20
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var mc := ShaderMaterial.new()
	mc.shader = preload("res://survie/colonne.gdshader")
	mc.set_shader_parameter("couleur", BLEU)
	mc.render_priority = 9
	c.material = mc
	_colonne.mesh = c
	_colonne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_colonne.visible = false
	add_child(_colonne)


static func braise() -> Mesh:
	var q := SphereMesh.new()
	q.radius = 0.28
	q.height = 0.56
	q.radial_segments = 8
	q.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.7, 1.2, 2.0, 0.8)
	m.disable_fog = true
	q.material = m
	return q


func _process(delta: float) -> void:
	if _vol >= 0.0:
		vole(delta)
	elif pierre != null:
		var reste := fin - Partie.temps
		var bat := 0.75 + 0.25 * sin(Partie.temps * 2.2)
		_lumiere.light_energy = 9.0 * bat * smoothstep(0.0, 60.0, reste) * lerpf(1.6, 0.8, Journee.lumieres().jour)
		(_colonne.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("force", smoothstep(9.0, 30.0, partie.joueur.global_position.distance_to(place)) * lerpf(3.2, 1.2, Journee.lumieres().jour))
		if not _vue and partie.joueur.global_position.distance_to(place) < 12.0:
			_vue = true
			partie.a_fait("meteorite")
			partie.tableau.annonce("Météorite", "Du métal d'étoile  ·  il faut une pioche en fer")
			Sons.joue_ici(self, "trouvaille", -9.0, 0.8)
		if reste <= 0.0 or pierre.reste <= 0:
			enleve()
	elif Journee.nuit():
		prochaine -= delta
		if prochaine <= 0.0:
			tombe()


## Une étoile se détache du ciel. ou : pour les essais.
func tombe(ou := Vector3.INF) -> void:
	prochaine = randf_range(ENTRE.x, ENTRE.y)
	enleve()
	place = ou if ou != Vector3.INF else partie.largage.trouve_une_place()
	if place == Vector3.INF:
		prochaine = 20.0
		return
	# Elle arrive de derrière l'endroit où elle va tomber : en regardant par là, on la voit traverser tout le ciel.
	var vers := place - partie.joueur.global_position
	vers = Vector3(vers.x, 0, vers.z).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))
	_depart = place + vers * 420.0 + Vector3.UP * 520.0
	_vol = 0.0
	_boule.position = _depart
	_boule.visible = true
	_boule.reset_physics_interpolation()
	_trainee.restart()
	_trainee.emitting = true
	partie.tableau.dit("Une étoile filante ! Regarde vers %s" % cap(vers))
	Sons.joue_ici(self, "meteore", -10.0)


## « le nord-est » : pour dire de quel côté regarder.
static func cap(vers: Vector3) -> String:
	return ["le nord", "le nord-est", "l'est", "le sud-est", "le sud", "le sud-ouest", "l'ouest", "le nord-ouest"][posmod(roundi(atan2(vers.x, -vers.z) / (PI / 4.0)), 8)]


func vole(delta: float) -> void:
	_vol += delta / VOL
	_boule.position = _depart.lerp(place, _vol * _vol * 0.35 + _vol * 0.65)
	_boule.scale = Vector3.ONE * lerpf(2.6, 1.3, _vol)
	if _vol >= 1.0:
		_vol = -1.0
		_boule.visible = false
		_trainee.emitting = false
		atterrit()
		var loin := partie.joueur.global_position.distance_to(place)
		var vue := partie.joueur.get_node("Vue") as Vue
		vue.tremble(clampf(60.0 / maxf(loin, 20.0), 0.12, 1.0))
		Sons.joue_ici(self, "explosion", lerpf(-8.0, -20.0, clampf(loin / 350.0, 0.0, 1.0)), 0.75)
		Effets.nuage(partie.monde, place + Vector3.UP * 0.5, 40, 6.0, Vector2(1.2, 2.6), 3.2, Vector3(2.0, 0.3, 2.0), Vector3.UP, Vector2(1.0, 5.0), Color(0.45, 0.44, 0.46, 0.30))
		Effets.etincelles(partie.monde, place + Vector3.UP, Vector3.UP, 60, BLEU)
		partie.monde.journee.eclair = 0.35
		partie.tableau.dit("Elle est tombée à %d m : suis la lumière bleue" % [roundi(loin / 10.0) * 10])


func atterrit(reste := 8, duree := RESTE) -> void:
	fin = Partie.temps + duree
	_vue = false
	pierre = Gisement.new()
	pierre.etoile = true
	pierre.solide = 14
	pierre.taille = 1.45
	pierre.reste = 14 if reste == 8 else reste
	var n := Carte.normale(place.x, place.z).lerp(Vector3.UP, 0.3).normalized()
	var x := n.cross(Vector3.BACK).normalized()
	pierre.transform = Transform3D(Basis(x, n, x.cross(n)), place - n * 0.30)
	add_child(pierre)
	partie.vegetation.flore.batit(place, 2.4)
	_lumiere.position = place + Vector3.UP * 3.0
	_lumiere.visible = true
	_colonne.position = place + Vector3.UP * 199.0
	_colonne.visible = true


func enleve() -> void:
	if pierre:
		pierre.queue_free()
		partie.vegetation.flore.debatit(place)
	pierre = null
	place = Vector3.INF
	_lumiere.visible = false
	_colonne.visible = false


func repere() -> Array:
	return ["etoile", place, BLEU] if pierre != null else []


func donnees() -> Dictionary:
	return {"prochaine": prochaine, "place": place, "reste": pierre.reste, "duree": fin - Partie.temps, "vue": _vue} if pierre != null else {"prochaine": prochaine}


func reprend(d: Dictionary) -> void:
	prochaine = d.get("prochaine", prochaine)
	if d.has("place"):
		place = d.place
		atterrit(d.reste if d.reste != 8 else 9, d.duree)
		_vue = d.vue
