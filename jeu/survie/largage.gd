class_name Largage
extends Node3D
## Les colis qui tombent du ciel : une colonne de lumière se voit de loin, une caisse descend doucement, on l'ouvre avec E.
## Plus on a de niveaux, plus les colis rares sont fréquents.

const ENTRE := Vector2(7.0, 12.0) * 60.0
const RESTE := 12.0 * 60.0
const CHUTE := 26.0                     # secondes pour descendre
const HAUT := 170.0

# nom, couleur, combien de lots, multiplicateur
const RARETES := [
	["Colis", Color(0.92, 0.95, 1.0), 4, 1.0],
	["Beau colis", Color(0.35, 1.0, 0.45), 5, 1.6],
	["Colis rare", Color(0.30, 0.60, 1.0), 6, 2.4],
	["Colis doré", Color(1.0, 0.72, 0.22), 8, 3.6],
]
# [objet, combien au moins, au plus, rareté minimale, poids]
const LOTS := [
	["planche", 30, 60, 0, 3.0], ["fibre", 30, 60, 0, 3.0], ["pierre", 20, 40, 0, 3.0], ["silex", 8, 16, 0, 2.0],
	["graine_ble", 4, 9, 0, 1.0], ["graine_mais", 3, 7, 0, 1.0], ["graine_carotte", 4, 9, 0, 1.0], ["graine_patate", 3, 7, 0, 1.0],
	["pain", 2, 5, 0, 1.5], ["banane", 6, 12, 0, 1.0], ["flambeau", 1, 1, 0, 1.0], ["compost", 3, 8, 0, 0.8],
	["minerai", 8, 18, 1, 2.0], ["lingot", 3, 7, 1, 2.2], ["soupe", 2, 4, 1, 1.2], ["compote", 1, 3, 1, 1.0], ["tisane", 1, 3, 1, 1.0],
	["resine", 2, 5, 0, 1.0], ["baie_noire", 8, 16, 0, 0.8], ["narcotique", 2, 4, 1, 0.9], ["corde", 4, 9, 0, 1.3], ["tissu", 4, 9, 1, 1.3], ["verre", 4, 10, 1, 1.0], ["brique", 15, 30, 1, 1.0], ["clou", 15, 40, 1, 0.8], ["graine_oignon", 3, 8, 0, 0.9], ["graine_melon", 2, 5, 0, 0.9], ["feu_artifice", 2, 5, 0, 0.9], ["acier", 3, 8, 2, 1.3], ["gateau", 1, 2, 2, 0.8], ["confiture", 2, 4, 1, 0.8], ["fusee_detresse", 1, 1, 3, 0.9], ["baume", 1, 3, 1, 1.2], ["cristal", 2, 5, 1, 1.1], ["vieux_plan", 1, 1, 1, 1.3], ["poudre_noire", 6, 12, 2, 0.9], ["etoile", 2, 4, 3, 1.2], ["perle", 1, 2, 2, 0.8],
	["branchage", 30, 60, 0, 2.0], ["fleche", 15, 30, 0, 1.6], ["viande_sechee", 3, 6, 0, 1.0], ["bolas", 2, 4, 0, 0.9], ["fleche_narco", 6, 14, 1, 1.3], ["fleche_fer", 10, 20, 1, 1.2], ["croquette", 2, 4, 1, 1.0], ["cuir", 5, 12, 1, 1.0], ["griffe", 2, 5, 2, 0.9],
	["arbalete", 1, 1, 2, 0.7], ["epee", 1, 1, 2, 0.8], ["selle", 1, 1, 2, 0.5], ["plastron_fer", 1, 1, 2, 0.6], ["casque_fer", 1, 1, 2, 0.6],
	["ragout", 2, 4, 2, 1.4], ["tarte", 1, 3, 2, 1.4], ["hache_fer", 1, 1, 2, 0.9], ["pioche_fer", 1, 1, 2, 0.9], ["arrosoir", 1, 1, 2, 0.5],
]

var partie: Partie
var reste := 4.0 * 60.0                 # avant le prochain colis
var caisse: Piece = null
var rarete := 0
var place := Vector3.ZERO

var _colonne: MeshInstance3D
var _lumiere: OmniLight3D
var _descend := 0.0
var _duree := 0.0
var _force := 0.0


func _ready() -> void:
	name = "Largage"
	_colonne = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.5
	c.bottom_radius = 1.5
	c.height = 400.0
	c.radial_segments = 24
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var m := ShaderMaterial.new()
	m.shader = preload("res://survie/colonne.gdshader")
	m.render_priority = 9
	c.material = m
	_colonne.mesh = c
	_colonne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_colonne.visible = false
	add_child(_colonne)
	_lumiere = OmniLight3D.new()
	_lumiere.omni_range = 14.0
	_lumiere.visible = false
	add_child(_lumiere)


func _process(delta: float) -> void:
	if not is_instance_valid(caisse):
		caisse = null
		_force = move_toward(_force, 0.0, delta * 0.8)
		reste -= delta
		if reste <= 0.0 and partie.vie.vivant:
			envoie()
	else:
		_force = move_toward(_force, 1.0, delta * 0.5)
		if _descend < 1.0:
			_descend = minf(_descend + delta / CHUTE, 1.0)
			var e := 1.0 - pow(1.0 - _descend, 1.6)                      # elle ralentit en arrivant
			caisse.position = place + Vector3.UP * HAUT * (1.0 - e)
			caisse.rotation.y += delta * 0.5 * (1.0 - _descend)
			if _descend >= 1.0:
				caisse.position = place
				Effets.poussiere_de_pose(partie.monde, place + Vector3.UP * 0.1, 2.0)
				Sons.joue(self, "pose", place, 4.0, 0.85, 20.0)
		_duree += delta
		if _duree > RESTE and not partie.fenetre.regarde(caisse):
			retire()
	_colonne.visible = _force > 0.01
	_lumiere.visible = _colonne.visible
	if _colonne.visible:
		(_colonne.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("force", _force)
		_lumiere.light_energy = _force * 2.0


func envoie(quelle := -1, ou := Vector3.INF) -> void:
	retire()
	reste = randf_range(ENTRE.x, ENTRE.y)
	place = ou if ou != Vector3.INF else trouve_une_place()
	if place == Vector3.INF:
		reste = 30.0
		return
	rarete = quelle if quelle >= 0 else tire()
	var r: Array = RARETES[rarete]
	caisse = Piece.cree("caisse", partie)
	caisse.sac = Sac.new(12)
	remplis(caisse.sac)
	caisse.position = place + Vector3.UP * HAUT
	partie.batiments.libres.append(caisse)
	partie.batiments.add_child(caisse)
	_descend = 0.0
	_duree = 0.0
	_colonne.position = place + Vector3.UP * 199.0
	_lumiere.position = place + Vector3.UP * 2.0
	_lumiere.light_color = r[1]
	(_colonne.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("couleur", r[1])
	var d := place - partie.joueur.global_position
	partie.tableau.dit("%s tombe du ciel, à %d m : suis la lumière" % [r[0], roundi(Vector2(d.x, d.z).length() / 10.0) * 10])


## Un endroit plat et sec, pas trop loin, et pas sur une maison.
func trouve_une_place() -> Vector3:
	Fluidite.fait("colis")
	var p := partie.joueur.global_position
	for k in 120:
		var a := randf() * TAU
		var d := randf_range(110.0, 330.0)
		var x := p.x + cos(a) * d
		var z := p.z + sin(a) * d
		if absf(x) > Carte.MOITIE - 60 or absf(z) > Carte.MOITIE - 60:
			continue
		var y := Carte.hauteur(x, z)
		var ici := Vector3(x, y, z)
		if y < 1.2 or Carte.eau(x, z) > y - 0.3 or Carte.normale(x, z).y < 0.95 or Carte.sous_les_arbres(x, z) > 0.55 or partie.cause_perdue(ici):
			continue
		if partie.vegetation.arbre_pres(ici, 3.0) != null or not partie.vegetation.scans.autour(ici, 3.0).is_empty() or not partie.batiments.pieces_autour(ici, 9.0).is_empty():
			continue
		if partie.batiments.groupes.any(func(g: Batiments.Groupe) -> bool: return g.base.origin.distance_to(ici) < 22.0):
			continue
		return ici
	return Vector3.INF


func tire() -> int:
	var chance := randf() + minf(partie.progres.niveau, 30) * 0.012
	return 3 if chance > 1.12 else 2 if chance > 0.93 else 1 if chance > 0.62 else 0


func remplis(sac: Sac) -> void:
	var r: Array = RARETES[rarete]
	var possibles := LOTS.filter(func(l: Array) -> bool: return l[3] <= rarete)
	for k: int in r[2]:
		var total := 0.0
		for l: Array in possibles:
			total += l[4] * (1.0 + l[3] * 0.8)
		var t := randf() * total
		for l: Array in possibles:
			t -= l[4] * (1.0 + l[3] * 0.8)
			if t <= 0.0:
				sac.ajoute(l[0], 1 if Objets.genre(l[0]) == Objets.Genre.OUTIL else maxi(roundi(randi_range(l[1], l[2]) * r[3] * (1.0 if l[3] == 0 else 0.6)), 1))
				possibles.erase(l)                       # jamais deux fois la même chose
				break


func ouvert(p: Piece) -> void:
	if not p.has_meta("ouvert"):
		p.set_meta("ouvert", true)
		partie.progres.gagne(60.0 * rarete)
		partie.a_fait("balise")


func retire() -> void:
	if is_instance_valid(caisse):
		partie.batiments.enleve(caisse)
	caisse = null


func repere() -> Array:
	return ["colis", place, RARETES[rarete][1]] if is_instance_valid(caisse) else []
