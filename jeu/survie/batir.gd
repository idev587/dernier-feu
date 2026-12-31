class_name Batir
extends Node3D
## Le mode construction (touche B) : la pièce choisie apparaît en transparence là où on regarde. Verte : on peut ; rouge : non.
## Clic : poser. R : tourner. Molette ou 1 à 9 : changer de pièce. X gardé enfoncé : démonter.

const DUREE_DEMONTER := 0.8

signal change                           # la pièce choisie, son sens ou son refus ont changé

var ouvert := false
var choisie := 0                        # dans Pieces.ORDRE
var graine := ""                        # on plante cette graine d'arbre, au lieu de construire
var tours := 0
var choix: Batiments.Choix = null
var demonte := 0.0                      # de 0 à 1 pendant qu'on garde X

var partie: Partie

var _fantome: MeshInstance3D
var _montre := ""
var _visee: Piece = null
var _attente := 0.0

static var _bon: ShaderMaterial
static var _mauvais: ShaderMaterial

@onready var vue: Vue = get_parent()


func _ready() -> void:
	top_level = true
	_fantome = MeshInstance3D.new()
	_fantome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fantome.visible = false
	add_child(_fantome)
	_bon = ShaderMaterial.new()
	_bon.shader = preload("res://survie/fantome.gdshader")
	_mauvais = _bon.duplicate()
	_mauvais.set_shader_parameter("couleur", Color(1.0, 0.16, 0.08))
	vue.frappe.clic.connect(pose)


func quoi() -> String:
	return "jeune" if graine != "" else Pieces.ORDRE[choisie]


func ouvre(oui: bool, graine_ := "") -> void:
	ouvert = oui
	graine = graine_
	vue.frappe.construit = oui
	tours = 0
	_fantome.visible = false
	vise(null)
	change.emit()


func choisit(i: int) -> void:
	choisie = posmod(i, Pieces.ORDRE.size())
	graine = ""
	tours = 0
	Sons.joue_ici(self, "clic", -20.0)
	change.emit()


func _unhandled_input(e: InputEvent) -> void:
	if partie == null or partie.joueur.fige or not Touches.en_jeu():
		return
	if e.is_action_pressed("construire"):
		ouvre(not ouvert)
	elif not ouvert:
		return
	elif e.is_action_pressed("annuler"):
		ouvre(false)
	elif e.is_action_pressed("tourner"):
		tours += 1
		Sons.joue_ici(self, "clic", -20.0, 1.2)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and graine == "":
		choisit(choisie + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
	else:
		for i in 9:
			if e.is_action_pressed("barre_%d" % (i + 1)):
				choisit(i)


func _process(delta: float) -> void:
	_attente -= delta
	if partie == null:
		return
	regarde_ce_qu_on_demonte(delta)
	if not ouvert or partie.joueur.fige:
		_fantome.visible = false
		choix = null
		return

	var yeux := vue.camera.global_position
	choix = partie.batiments.cherche(quoi(), yeux, -vue.camera.global_basis.z, tours, vue.lacet)
	if choix.refus == "" and graine == "" and not partie.inventaire.sac.a_tout(Pieces.FICHES[quoi()].cout):
		choix.refus = "Il manque des matériaux"
	montre()


func montre() -> void:
	# Une pièce de maison qui n'a aucune place en vue : rien à montrer, l'aide dit quoi viser.
	if choix.groupe == null and not quoi() in ["fondation", "barriere"] and not Pieces.est_libre(quoi()):
		_fantome.visible = false
		return
	var nom := quoi() if not (quoi() == "pignon" and choix.mirroir) else "pignon_b"
	if nom != _montre:
		_montre = nom
		_fantome.mesh = Modeles.forme(nom) if nom != "jeune" else pousse()
	_fantome.visible = true
	_fantome.global_transform = choix.place
	var m := _bon if choix.refus == "" else _mauvais
	for i in _fantome.mesh.get_surface_count():
		_fantome.set_surface_override_material(i, m)


## Le fantôme d'un arbre à planter : une petite tige avec trois feuilles.
static func pousse() -> Mesh:
	return Modeles.forme("plant_patate")


func pose() -> void:
	if not ouvert or choix == null or _attente > 0.0:
		return
	if choix.refus != "":
		partie.tableau.dit(choix.refus)
		Sons.joue_ici(self, "non", -16.0)
		return
	_attente = 0.18
	var nom := quoi()
	var p: Piece
	if graine != "":
		p = partie.batiments.pose("jeune", choix, {"espece": graine.trim_prefix("arbre_"), "age": 0.0})
		partie.inventaire.retire(graine, 1)
		Sons.joue(self, "cueille_3", choix.place.origin, -10.0, 0.8)
		partie.a_fait("planter")
		if partie.inventaire.combien_de(graine) <= 0:
			ouvre(false)
	else:
		partie.inventaire.sac.paie(Pieces.FICHES[nom].cout)
		p = partie.batiments.pose(nom, choix)
		Sons.joue(self, "pose_%d" % randi_range(1, 2), choix.place.origin, -8.0, randf_range(0.92, 1.06))
		partie.a_fait(nom)
	Effets.poussiere_de_pose(partie.monde, p.global_position + Vector3.UP * 0.1, 0.5 if Pieces.est_libre(nom) else 2.6)
	vue.frappe.geste("cueille")
	surgit(p)


## La pièce se met en place avec un tout petit rebond.
func surgit(p: Piece) -> void:
	if p.modele == null:
		return
	p.modele.scale = Vector3(1.0, 0.90, 1.0)
	p.create_tween().tween_property(p.modele, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- démonter
func regarde_ce_qu_on_demonte(delta: float) -> void:
	var appuie := Input.is_action_pressed("demonter") and not partie.joueur.fige
	var r := partie.batiments.regarde(vue.camera.global_position, -vue.camera.global_basis.z) if appuie else {}
	var p: Piece = r.collider if not r.is_empty() and r.collider is Piece and r.position.distance_to(vue.camera.global_position) < 5.0 else null
	if p != _visee:
		demonte = 0.0
	vise(p)
	if p == null:
		demonte = 0.0
		return
	demonte += delta / DUREE_DEMONTER
	if demonte >= 1.0:
		demonte = 0.0
		demolit(p)


func vise(p: Piece) -> void:
	if is_instance_valid(_visee) and _visee != p and _visee.modele:
		_visee.modele.set_instance_shader_parameter("voile", Color(0, 0, 0, 0))
	_visee = p
	if p and p.modele:
		p.modele.set_instance_shader_parameter("voile", Color(1.0, 0.18, 0.08, 0.45))


## On récupère la moitié des matériaux, et tout ce que le coffre contenait.
func demolit(p: Piece) -> void:
	_visee = null
	var place := p.global_position
	for q in partie.batiments.enleve(p):
		var cout: Dictionary = Pieces.FICHES[q.quoi].cout
		for m: String in cout:
			partie.inventaire.ajoute(m, ceili(cout[m] / 2.0))
		if q.quoi == "jeune":
			partie.inventaire.ajoute("arbre_" + q.espece, 1)
		if q.sac:
			for c: Variant in q.sac.cases:
				if c != null and partie.inventaire.sac.ajoute(c.quoi, c.combien, c.get("etat", -1)) > 0:
					partie.inventaire.plein.emit()
		if q.culture and q.culture.graine != "":
			partie.inventaire.ajoute(q.culture.graine, 1)
	Sons.joue(self, "demonte", place, -8.0, randf_range(0.9, 1.05))
	Effets.poussiere_de_pose(partie.monde, place + Vector3.UP * 0.3, 1.5)
