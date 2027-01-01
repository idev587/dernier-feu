class_name Artifice
extends Node3D
## Une fusée : elle monte en sifflant, puis s'ouvre en une grande fleur d'étincelles qui éclaire l'île.
## Celle de détresse monte plus haut et reste longtemps allumée : un colis arrive tout près.

const COULEURS := [Color(1.0, 0.28, 0.16), Color(0.30, 0.62, 1.0), Color(1.0, 0.74, 0.26), Color(0.36, 1.0, 0.48), Color(0.88, 0.40, 1.0), Color(1.0, 0.95, 0.86)]

var partie: Partie
var detresse := false

var _t := 0.0
var _monte := 1.9                       # secondes avant qu'elle éclate
var _vitesse := Vector3.ZERO
var _couleur := Color.WHITE
var _tete: MeshInstance3D
var _trainee: GPUParticles3D
var _lumiere: OmniLight3D
var _eclatee := false
var _force := 0.0

static var _formes := {}


static func lance(partie_: Partie, place: Vector3, detresse_ := false) -> Artifice:
	var a := Artifice.new()
	a.partie = partie_
	a.detresse = detresse_
	a.position = place
	partie_.monde.add_child(a)
	return a


func _ready() -> void:
	_couleur = Color(1.0, 0.16, 0.08) if detresse else COULEURS.pick_random()
	_monte = 2.6 if detresse else randf_range(1.6, 2.2)
	_vitesse = Vector3(randf_range(-2.5, 2.5), 46.0 if detresse else randf_range(36.0, 44.0), randf_range(-2.5, 2.5))
	_tete = MeshInstance3D.new()
	_tete.mesh = grain(_couleur, 0.5)
	_tete.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tete)
	_trainee = gerbe(160, 0.9, Color(1.0, 0.72, 0.36), 0.16)
	_trainee.one_shot = false
	_trainee.explosiveness = 0.0
	Effets.regle(_trainee, {"boite": Vector3.ONE * 0.05, "direction": Vector3.DOWN, "ouverture": 0.35, "vitesse": Vector2(2.0, 7.0), "taille": Vector2(0.4, 1.3), "gravite": 5.0, "frein": 1.2, "rebond": 0.0, "epaisseur": -900.0})
	_lumiere = OmniLight3D.new()
	_lumiere.light_color = _couleur
	_lumiere.omni_range = 20.0
	_lumiere.omni_attenuation = 1.0
	add_child(_lumiere)
	Sons.joue(self, "fusee", global_position, 0.0, 1.0, 26.0)
	Effets.nuage(partie.monde, global_position, 10, 1.6, Vector2(0.3, 0.6), 2.0, Vector3.ONE * 0.2, Vector3.UP, Vector2(0.3, 1.2), Color(0.66, 0.65, 0.64, 0.25))


func _process(delta: float) -> void:
	_t += delta
	if not _eclatee:
		_vitesse.y -= 13.0 * delta
		position += _vitesse * delta
		_lumiere.light_energy = 5.0 + sin(_t * 60.0)
		if _t >= _monte:
			eclate()
		return
	if detresse:                            # elle redescend très doucement, suspendue à sa lueur
		position += Vector3(0.6, -1.6, 0.3) * delta
		_force = clampf((20.0 - _t) / 4.0, 0.0, 1.0) * (0.85 + 0.15 * sin(_t * 13.0))
		_tete.scale = Vector3.ONE * (2.0 + _force * 5.0)
	else:
		_force = maxf(_force - delta * 0.9, 0.0)
	_lumiere.light_energy = _force * (14.0 if detresse else 60.0)
	if _t > (21.0 if detresse else 9.0):
		queue_free()


func eclate() -> void:
	_eclatee = true
	_force = 1.0
	_trainee.emitting = false
	_lumiere.omni_range = 150.0 if detresse else 120.0
	Sons.joue(self, "artifice", global_position, 0.0 if not detresse else -5.0, 1.0, 130.0)
	if detresse:
		partie.largage.envoie()
		partie.tableau.dit("Ta fusée a été vue : un colis arrive")
		return
	_tete.visible = false
	var autre: Color = COULEURS.pick_random()
	match randi() % 4:
		0:                                  # une grande boule, et une plus petite dedans
			fleur(230, 3.0, _couleur, Vector2(56.0, 62.0), 6.0)
			fleur(90, 2.4, autre, Vector2(25.0, 29.0), 5.0)
		1:                                  # un saule : des branches d'or qui retombent
			fleur(210, 4.8, Color(1.0, 0.70, 0.30), Vector2(30.0, 52.0), 13.0)
		2:                                  # deux couronnes
			fleur(150, 2.7, _couleur, Vector2(60.0, 62.0), 5.0, 0.10)
			fleur(100, 2.4, autre, Vector2(34.0, 36.0), 5.0, 0.10)
		_:                                  # une boule, puis des petits éclats qui crépitent
			fleur(170, 2.6, _couleur, Vector2(44.0, 56.0), 6.0)
			await get_tree().create_timer(0.8).timeout
			fleur(150, 1.7, Color(1.0, 0.96, 0.88), Vector2(40.0, 78.0), 4.0)


const TRAINE := 6                       # grains qui se suivent dans chaque branche

## Des branches de lumière qui partent de tous les côtés. plat : une couronne au lieu d'une boule.
## Chaque branche est une file de grains : même direction (même hasard), de moins en moins vite et de plus en plus petits.
func fleur(combien: int, duree: float, couleur: Color, vitesse: Vector2, poids: float, plat := 1.0) -> void:
	var hasard := randi()
	for k in TRAINE:
		var part := 1.0 - 0.055 * k
		var g := gerbe(combien, duree * (1.0 - 0.07 * k), couleur, 0.95)
		g.one_shot = true
		g.explosiveness = 1.0
		g.use_fixed_seed = true
		g.seed = hasard
		Effets.regle(g, {"boite": Vector3.ONE * 0.1, "plat": plat, "direction": Vector3.UP, "ouverture": 1.0, "vitesse": vitesse * part, "taille": Vector2(0.75, 1.2) * (1.0 - 0.11 * k), "gravite": poids, "frein": 1.5, "rebond": 0.0, "epaisseur": -900.0, "fondu": 0.45})
		g.restart(true)


func gerbe(combien: int, duree: float, couleur: Color, taille: float) -> GPUParticles3D:
	var g := Effets.grains(self, global_position, combien, duree, grain(couleur, taille))
	g.finished.disconnect(g.queue_free)
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3.ONE * -160.0, Vector3.ONE * 320.0)
	return g


## Un point de lumière, toujours tourné vers nous.
static func grain(couleur: Color, taille: float) -> Mesh:
	var cle := "%s %.2f" % [couleur, taille]
	if not _formes.has(cle):
		var q := QuadMesh.new()
		q.size = Vector2.ONE * taille
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(couleur.r * 5.0, couleur.g * 5.0, couleur.b * 5.0)
		m.albedo_texture = halo()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.disable_fog = true
		q.material = m
		_formes[cle] = q
	return _formes[cle]


static func halo() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.25, Color(1, 1, 1, 0.65))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	return t
