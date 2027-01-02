class_name Oreilles
extends Node3D
## Ce qu'on entend du monde : l'air, le vent dans les arbres, les oiseaux, l'eau qu'on approche, les grillons la nuit,
## et nos propres pas selon ce qu'on a sous les pieds. Chaque ambiance est un vrai lieu enregistré (voir Sons).

var joueur: Personnage
var vue: Vue
var partie: Partie
var vegetation: Vegetation

var _nappes := {}                       # nom → AudioStreamPlayer (tout autour de nous)
var _sources := {}                      # nom → AudioStreamPlayer3D (posée au bord de l'eau la plus proche)
var _forces := {}                       # nom → force voulue, de 0 à 1
var _rives := PackedVector3Array()      # le bord des lacs et des étangs
var _rivieres := PackedVector3Array()
var _cascade := Vector3.ZERO
var _regarde := 0.0
var _foulee := 0                        # le dernier pas entendu (numéro de demi-foulée)
var _brasse := 0.0
var _oiseau := 3.0
var _bete := 8.0
var _dedans := 0.0
var _abri := false
var pas_entendus: Array[String] = []    # pour les essais : les derniers sols


func installe(monde: Node3D) -> void:
	name = "Oreilles"
	joueur = monde.personnage
	vue = joueur.get_node("Vue")
	partie = monde.partie
	vegetation = monde.vegetation
	for nom: String in ["air_foret", "air_plaine", "air_vent", "air_rafale", "air_nuit", "air_grillons", "air_sous_l_eau"]:
		var s := AudioStreamPlayer.new()
		s.stream = Sons.fichier(nom)
		s.bus = Sons.NATURE
		s.volume_db = -80.0
		add_child(s)
		_nappes[nom] = s
		_forces[nom] = 0.0
	for nom: Array in [["air_mer", 13.0, 150.0], ["air_lac", 5.0, 45.0], ["air_ruisseau", 5.0, 55.0], ["air_cascade", 15.0, 190.0]]:
		var s := AudioStreamPlayer3D.new()
		s.stream = Sons.fichier(nom[0])
		s.bus = Sons.NATURE
		s.unit_size = nom[1]
		s.max_distance = nom[2]
		s.max_db = 0.0
		s.attenuation_filter_db = -14.0
		s.attenuation_filter_cutoff_hz = 6000.0
		s.panning_strength = 0.7
		add_child(s)
		_sources[nom[0]] = s
	for l: Dictionary in [Carte.infos.lac] + (Carte.infos.etangs as Array):
		for p: Array in l.rive:
			_rives.append(Vector3(p[0], l.niveau, p[1]))
	for brin: Array in Carte.infos.riviere:
		for p: Array in brin:
			_rivieres.append(Vector3(p[0], p[2], p[1]))
	var c: Dictionary = Carte.infos.cascade
	_cascade = Vector3(c.place[0] + c.sens[0] * 5.0, c.bas + 1.0, c.place[1] + c.sens[1] * 5.0)
	joueur.saute.connect(func() -> void: Sons.joue_ici(self, "saut"))
	joueur.atterri.connect(_atterri)


func _process(delta: float) -> void:
	var yeux := get_viewport().get_camera_3d().global_position
	_regarde -= delta
	if _regarde <= 0.0:
		_regarde = 0.35
		ecoute(yeux)
	_dedans = move_toward(_dedans, 1.0 if _abri else 0.0, delta * 2.2)
	Sons.murs(_dedans)
	for nom: String in _nappes:
		var s: AudioStreamPlayer = _nappes[nom]
		var f := move_toward(db_to_linear(s.volume_db) if s.playing else 0.0, _forces[nom], delta * (1.6 if nom == "air_sous_l_eau" else 0.28))
		if f > 0.002:
			s.volume_db = linear_to_db(f)
			if not s.playing:
				s.play(randf() * s.stream.get_length() * 0.9)
		elif s.playing:
			s.stop()
	marche()
	nage(delta)
	betes(yeux, delta)


# ---------------------------------------------------------------- l'air autour de nous
## Trois fois par seconde : où sommes-nous, quelle heure est-il, et où est l'eau la plus proche ?
func ecoute(yeux: Vector3) -> void:
	var x := yeux.x
	var z := yeux.z
	var sous := yeux.y < Carte.eau(x, z) - 0.04
	_abri = partie != null and partie.batiments.a_l_abri(yeux)
	var jour: float = Journee.lumieres().jour
	var pluie := Journee.pluie
	var froid := smoothstep(0.25, 0.65, Carte.neige(x, z))
	var bois := clampf(maxf(Carte.sous_bois(x, z), Carte.sous_les_arbres(x, z) * 0.8), 0.0, 1.0)
	var haut := smoothstep(70.0, 210.0, yeux.y) * (1.0 - bois * 0.5)
	var air := 0.0 if sous else 1.0
	var calme := (1.0 - 0.85 * pluie) * (1.0 - froid) * air          # sous la pluie et dans la neige, les bêtes se taisent
	_forces.air_foret = jour * calme * lerpf(0.10, 0.95, bois)
	_forces.air_plaine = jour * calme * lerpf(0.85, 0.20, bois) * (1.0 - haut)
	_forces.air_nuit = (1.0 - jour) * calme * 0.9
	_forces.air_grillons = (1.0 - jour) * calme * lerpf(0.55, 0.15, bois)
	_forces.air_vent = air * clampf(0.20 + 0.30 * bois + 0.55 * haut + 0.30 * froid + 0.45 * Journee.gris, 0.0, 1.0)
	_forces.air_rafale = air * clampf(0.75 * haut + 0.55 * froid + 0.25 * pluie, 0.0, 1.0)
	_forces.air_sous_l_eau = 1.0 if sous else 0.0

	pose_la_source("air_lac", proche(_rives, yeux), yeux)
	pose_la_source("air_ruisseau", proche(_rivieres, yeux), yeux)
	pose_la_source("air_cascade", _cascade, yeux)
	pose_la_source("air_mer", la_mer(yeux), yeux)


func pose_la_source(nom: String, place: Vector3, yeux: Vector3) -> void:
	var s: AudioStreamPlayer3D = _sources[nom]
	if place == Vector3.INF or place.distance_to(yeux) > s.max_distance:
		if s.playing:
			s.stop()
		return
	s.global_position = place if not s.playing else s.global_position.lerp(place, 0.45)          # la rive glisse avec nous, sans sauter
	if not s.playing:
		s.play(randf() * s.stream.get_length() * 0.9)


func proche(points: PackedVector3Array, yeux: Vector3) -> Vector3:
	var mieux := Vector3.INF
	var d := 1e12
	for p in points:
		var e := (p.x - yeux.x) * (p.x - yeux.x) + (p.z - yeux.z) * (p.z - yeux.z)
		if e < d:
			d = e
			mieux = p
	return mieux


## Le bord de la mer le plus proche : on regarde dans seize directions, de plus en plus loin.
func la_mer(yeux: Vector3) -> Vector3:
	for r: float in [3.0, 9.0, 18.0, 32.0, 52.0, 80.0, 115.0, 150.0]:
		for k in 16:
			var x := yeux.x + cos(TAU * k / 16.0) * r
			var z := yeux.z + sin(TAU * k / 16.0) * r
			if absf(x) > Carte.MOITIE - 4 or absf(z) > Carte.MOITIE - 4 or Carte.hauteur(x, z) < -0.15 and Carte.eau(x, z) < 0.3:
				return Vector3(x, 0.3, z)
	return Vector3.INF


# ---------------------------------------------------------------- nos pas
## Un pas à chaque fois que le pied se pose : c'est la même foulée que le balancement des yeux.
func marche() -> void:
	var n := floori(vue.phase / PI)
	if n == _foulee:
		return
	_foulee = n
	if not joueur.au_sol or joueur.nage or joueur.vol or joueur.en_glissade or joueur.assis or joueur.hisse < 1.0 or vue.pas < 0.35 or joueur.vitesse_au_sol() < 0.7:
		return
	pose_le_pied(-9.0 if joueur.baisse else lerpf(0.0, 3.5, vue.course))


func pose_le_pied(force: float) -> void:
	var sol := le_sol()
	pas_entendus.append(sol)
	if pas_entendus.size() > 12:
		pas_entendus.pop_front()
	if joueur.monture != null:                 # les pattes du raptor : plus lourdes
		Sons.joue_ici(self, "pas_" + sol, force + 3.0, 0.72)
		return
	Sons.joue_ici(self, "pas_" + sol, force, lerpf(1.0, 0.95, vue.course))


## Ce qu'on a sous les pieds.
func le_sol() -> String:
	var p := joueur.global_position
	if joueur.profondeur > 0.07:
		return "eau"
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.35, p + Vector3.DOWN * 0.35, 1, [joueur.get_rid()])
	var v := get_world_3d().direct_space_state.intersect_ray(q)
	if not v.is_empty():
		if v.collider is Piece:
			return "pierre" if (v.collider as Piece).est_en_pierre() else "terre" if (v.collider as Piece).quoi in ["parcelle", "compost"] else "bois"
		if v.collider is Arbre:
			return "bois"
		var roc: Scans.Roc = vegetation.scans.roc(v.rid) if vegetation.scans else null
		if roc != null:
			return "bois" if roc.est_en_bois() else "pierre"
	if Carte.neige(p.x, p.z) > 0.5:
		return "neige"
	if Carte.sable(p.x, p.z) > 0.55:
		return "sable"
	if Carte.normale(p.x, p.z).y < 0.80:
		return "pierre"
	if Carte.lieu(p.x, p.z, 3) > 0.45 or Carte.lieu(p.x, p.z, 1) > 0.5:          # un sentier, les flancs du volcan
		return "terre"
	return "feuilles" if maxf(Carte.sous_bois(p.x, p.z), Carte.sous_les_arbres(p.x, p.z)) > 0.55 else "herbe"


func _atterri(vitesse: float) -> void:
	if vitesse < 2.5 or joueur.nage:
		return
	pose_le_pied(2.0)
	if vitesse > 4.5:
		Sons.joue_ici(self, "retombe", clampf(remap(vitesse, 4.5, 13.0, -7.0, 4.0), -7.0, 4.0))


func nage(delta: float) -> void:
	if not joueur.nage or joueur.velocity.length() < 0.9:
		_brasse = minf(_brasse, 0.25)
		return
	_brasse -= delta * clampf(joueur.velocity.length() / 3.0, 0.5, 1.5)
	if _brasse <= 0.0:
		_brasse = randf_range(0.85, 1.05)
		Sons.joue_ici(self, "nage", -4.0 if joueur.plonge else 0.0)


# ---------------------------------------------------------------- les bêtes qu'on ne voit pas
## Un oiseau dans un arbre proche, un corbeau au loin, une grenouille au bord de l'eau : chacun chante depuis un vrai endroit.
func betes(yeux: Vector3, delta: float) -> void:
	_oiseau -= delta
	_bete -= delta
	var jour: float = Journee.lumieres().jour if _oiseau <= 0.0 or _bete <= 0.0 else 0.0
	var froid := Carte.neige(yeux.x, yeux.z) > 0.4
	if _oiseau <= 0.0:
		_oiseau = randf_range(4.0, 11.0)
		if jour > 0.5 and not froid and Journee.pluie < 0.3 and not _abri:
			var a := un_arbre(yeux)
			if a != Vector3.INF:
				Sons.joue(self, "oiseau", a, -7.0, randf_range(0.90, 1.08), 11.0, Sons.NATURE)
	if _bete <= 0.0:
		_bete = randf_range(9.0, 24.0)
		var autour := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		if froid or yeux.y > 150.0:
			if jour > 0.4:
				Sons.joue(self, "corbeau", yeux + autour * randf_range(35.0, 60.0) + Vector3.UP * 14.0, 0.0, 1.0, 16.0, Sons.NATURE)
		elif jour < 0.35:
			var eau := proche(_rives, yeux)
			if eau != Vector3.INF and eau.distance_to(yeux) < 40.0 or Carte.lieu(yeux.x, yeux.z, 0) > 0.4:
				Sons.joue(self, "grenouille", yeux + autour * randf_range(7.0, 18.0) + Vector3.DOWN * 1.4, 0.0, randf_range(0.9, 1.1), 8.0, Sons.NATURE)
		elif Journee.pluie < 0.2 and Carte.sous_bois(yeux.x, yeux.z) < 0.5:
			Sons.joue(self, "sauterelle", yeux + autour * randf_range(3.0, 9.0) + Vector3.DOWN * 1.5, 0.0, randf_range(0.9, 1.05), 4.0, Sons.NATURE)


func un_arbre(yeux: Vector3) -> Vector3:
	var choix: Array[Vector3] = []
	for p: Vegetation.Plant in vegetation._presents:
		var d := p.place.distance_to(yeux)
		if d > 7.0 and d < 42.0:
			choix.append(p.place + Vector3.UP * 8.0 * p.taille)
	return choix.pick_random() if not choix.is_empty() else Vector3.INF
