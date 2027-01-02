class_name Culture
extends Node3D
## Ce qui pousse dans une parcelle : on sème, on arrose, ça grandit, on récolte.

const EAU_MAX := 100.0
const DUREE_EAU := 11.0 * 60.0          # une parcelle bien arrosée reste humide 11 minutes
const ARROSAGE := 50.0                  # un coup de seau

# duree : minutes pour être mûr (arrosé, sans compost). rangs : combien de plants par côté.
const PLANTES := {
	"graine_ble": {"nom": "Blé", "duree": 6.0, "modele": "plant_ble", "rangs": 4, "donne": [["ble", 13, 18], ["graine_ble", 3, 5]]},
	"graine_mais": {"nom": "Maïs", "duree": 7.5, "modele": "plant_mais", "rangs": 3, "donne": [["mais", 10, 14], ["graine_mais", 2, 4]]},
	"graine_carotte": {"nom": "Carottes", "duree": 4.5, "modele": "plant_carotte", "rangs": 4, "donne": [["carotte", 12, 17], ["graine_carotte", 2, 4]]},
	"graine_patate": {"nom": "Patates douces", "duree": 6.0, "modele": "plant_patate", "rangs": 2, "donne": [["patate", 11, 15], ["graine_patate", 2, 4]]},
	"graine_oignon": {"nom": "Oignons", "duree": 4.5, "modele": "plant_oignon", "rangs": 4, "donne": [["oignon", 12, 17], ["graine_oignon", 2, 4]]},
	"graine_melon": {"nom": "Melons", "duree": 8.0, "modele": "plant_melon", "rangs": 2, "donne": [["melon", 5, 8], ["graine_melon", 1, 3]]},
	"graine_rouge": {"nom": "Baies rouges", "duree": 7.0, "baie": "rouge", "donne": [["baie_rouge", 24, 34], ["graine_rouge", 1, 2]]},
	"graine_bleue": {"nom": "Baies bleues", "duree": 7.0, "baie": "bleue", "donne": [["baie_bleue", 24, 34], ["graine_bleue", 1, 2]]},
	"graine_jaune": {"nom": "Baies jaunes", "duree": 7.0, "baie": "jaune", "donne": [["baie_jaune", 24, 34], ["graine_jaune", 1, 2]]},
	"graine_violette": {"nom": "Baies violettes", "duree": 7.0, "baie": "violette", "donne": [["baie_violette", 24, 34], ["graine_violette", 1, 2]]},
}
const TERRE := 0.27                     # hauteur de la terre dans le bac

var graine := ""                        # vide : rien n'est semé
var age := 0.0                          # 0 : on vient de semer, 1 : mûr
var eau := 0.0
var compost := 0.0                      # minutes de compost qui restent
var pres_de_l_eau := false              # à côté d'un étang ou de la rivière : la terre s'arrose toute seule

var _montre := -1.0
var _plants: MultiMeshInstance3D
var _baies: MeshInstance3D

@onready var piece: Piece = get_parent()


func _ready() -> void:
	var p := piece.global_position
	for a in 12:
		for d: float in [3.0, 6.0, 9.0]:
			if Carte.hauteurs.size() > 0 and Carte.eau_douce(p.x + cos(a * TAU / 12) * d, p.z + sin(a * TAU / 12) * d) > -50.0:
				pres_de_l_eau = true
	_process(0.0)


func _process(delta: float) -> void:
	eau = EAU_MAX if pres_de_l_eau else maxf(eau - EAU_MAX / DUREE_EAU * delta, 0.0)
	if Journee.pluie > 0.3 and not sous_un_toit():
		eau = minf(eau + 2.0 * Journee.pluie * delta, EAU_MAX)       # la pluie arrose toute seule
	piece.modele.set_instance_shader_parameter("mouille", smoothstep(0.0, 35.0, eau) * 0.75)
	if graine == "":
		return
	if age < 1.0 and eau > 0.0:
		age = minf(age + delta / (PLANTES[graine].duree * 60.0) * (2.0 if compost > 0.0 else 1.0) * (1.25 if garde() else 1.0) * (1.5 if serre() else 1.0), 1.0)
		compost = maxf(compost - delta / 60.0, 0.0)
	if absf(age - _montre) > 0.008 or age >= 1.0 and _montre < 1.0:
		montre()
	for n: GeometryInstance3D in [_plants, _baies]:
		if n:
			n.set_instance_shader_parameter("soif", 1.0 if eau <= 0.0 and age < 1.0 else 0.0)


## Beaucoup de temps passe d'un coup (on a dormi).
func avance(secondes: float) -> void:
	var arrose_ := secondes if pres_de_l_eau or arrosee() else minf(secondes, eau / EAU_MAX * DUREE_EAU)
	if graine != "" and age < 1.0:
		var vite := minf(compost * 60.0, arrose_)
		age = minf(age + (arrose_ + vite) / (PLANTES[graine].duree * 60.0), 1.0)
		compost = maxf(compost - vite / 60.0, 0.0)
	eau = EAU_MAX if pres_de_l_eau or arrosee() else maxf(eau - EAU_MAX / DUREE_EAU * secondes, 0.0)
	montre()


## Un épouvantail à moins de 10 m : ça pousse un quart plus vite.
func garde() -> bool:
	if Time.get_ticks_msec() * 0.001 > _cherche_garde:
		_cherche_garde = Time.get_ticks_msec() * 0.001 + 6.0
		_garde = piece.partie != null and piece.partie.batiments.pieces_autour(piece.global_position, 10.0).any(func(p: Piece) -> bool: return p.quoi == "epouvantail")
	return _garde


var _garde := false
var _cherche_garde := 0.0
var _toit := false
var _verre := false
var _regarde_le_toit := 0.0

func sous_un_toit() -> bool:
	if Time.get_ticks_msec() * 0.001 > _regarde_le_toit:
		_regarde_le_toit = Time.get_ticks_msec() * 0.001 + 5.0
		var dessus: Piece = piece.partie.batiments.au_dessus(piece.global_position + Vector3.UP * 0.8) if piece.partie != null else null
		_toit = dessus != null
		_verre = dessus != null and dessus.quoi == "toit_verre"
	return _toit


## Sous un toit de verre : il fait bon, tout pousse moitié plus vite.
func serre() -> bool:
	sous_un_toit()
	return _verre


## Un arroseur qui a de l'eau s'occupe d'elle.
func arrosee() -> bool:
	return piece.partie != null and piece.partie.batiments.pieces_autour(piece.global_position, Piece.ARROSE).any(func(p: Piece) -> bool: return p.quoi == "arroseur" and p._marche)


func mure() -> bool:
	return graine != "" and age >= 1.0


func seme(quoi: String) -> void:
	graine = quoi
	age = 0.0
	montre()


func arrose() -> void:
	eau = minf(eau + ARROSAGE, EAU_MAX)


## Récolte. Les buissons à baies repartent à mi-chemin ; le reste est à ressemer.
func recolte(partie: Partie, facteur := 1.0) -> void:
	if not mure():
		return
	for g: Array in PLANTES[graine].donne:
		partie.gagne(g[0], randi_range(g[1], g[2]) * facteur, global_position + Vector3(randf_range(-0.6, 0.6), 0.6, randf_range(-0.6, 0.6)), Vector3.UP, true)
	Effets.feuilles(partie.monde, global_position + Vector3.UP * 0.5, Vector3(0.7, 0.25, 0.7), "saule", 16, 1.6)
	partie.a_fait("recolter")
	if PLANTES[graine].has("baie"):
		age = 0.5
	else:
		graine = ""
		age = 0.0
	montre()


## Refait les plants à la bonne taille.
func montre() -> void:
	_montre = age
	for n: Node in [_plants, _baies]:
		if n:
			n.queue_free()
	_plants = null
	_baies = null
	if graine == "":
		return
	var f: Dictionary = PLANTES[graine]
	var h := RandomNumberGenerator.new()
	h.seed = hash(Vector2i(piece.global_position.x * 10, piece.global_position.z * 10))
	_plants = MultiMeshInstance3D.new()
	_plants.multimesh = MultiMesh.new()
	_plants.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_plants.lod_bias = 1.6
	_plants.visibility_range_end = 160.0

	if f.has("baie"):                   # un vrai buisson, qui se couvre de baies à la fin
		var taille := lerpf(0.10, 0.62, smoothstep(0.0, 0.85, age))
		var buisson: ArrayMesh = piece.partie.vegetation._formes["buisson"][0] if piece.partie and piece.partie.vegetation else null
		if buisson:
			_plants.multimesh.mesh = buisson
			_plants.multimesh.instance_count = 1
			_plants.multimesh.set_instance_transform(0, Transform3D(Basis(Vector3.UP, h.randf() * TAU).scaled(Vector3.ONE * taille), Vector3(0, TERRE, 0)))
			var boite := buisson.get_aabb()
			if age > 0.80:
				var grosse := lerpf(0.4, 1.0, smoothstep(0.80, 1.0, age))
				_baies = Modeles.pose(self, "plant_baies", Transform3D(Basis.from_scale(Vector3(boite.size.x * 0.40, boite.size.y * 0.80, boite.size.z * 0.40) * taille), Vector3(0, TERRE, 0)), Objets.fiche("baie_" + f.baie).teinte)
				_baies.scale *= lerpf(0.94, 1.0, grosse)
	else:
		var rangs: int = f.rangs
		var pas := 1.62 / rangs
		_plants.multimesh.mesh = Modeles.forme(f.modele)
		_plants.multimesh.instance_count = rangs * rangs
		var pousse := smoothstep(0.0, 1.0, age)
		for i in rangs * rangs:
			var place := Vector3((i % rangs + 0.5) * pas - 0.81 + h.randf_range(-0.06, 0.06), TERRE - 0.02, (i / rangs + 0.5) * pas - 0.81 + h.randf_range(-0.06, 0.06))
			var taille := lerpf(0.10, 1.0, pousse) * h.randf_range(0.88, 1.08)
			var large := lerpf(0.30, 1.0, pousse) * taille / lerpf(0.10, 1.0, pousse) * (0.95 if rangs == 4 else 0.85)
			_plants.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, h.randf() * TAU).scaled(Vector3(large, taille, large)), place))
	add_child(_plants)
	if f.has("modele"):
		_plants.set_instance_shader_parameter("verdeur", (1.0 - smoothstep(0.68, 1.0, age)) * (1.0 if f.modele in ["plant_ble", "plant_mais"] else 0.0))


## Ce qu'on lit en regardant la parcelle.
func texte(partie: Partie) -> String:
	if mure():
		return "Récolter : %s" % PLANTES[graine].nom.to_lower()
	var outil := partie.inventaire.outil()
	if Objets.famille(outil) == "seau" and partie.inventaire.case_en_main().etat > 0 and eau < 90.0:
		return "Arroser"
	return "Semer" if graine == "" else PLANTES[graine].nom


## Une deuxième ligne, plus petite : où en est la culture.
func etat() -> String:
	if mure():
		return ""
	var terre := "terre humide" if eau > 30.0 else "terre presque sèche" if eau > 0.0 else "terre sèche : il faut arroser"
	if graine == "":
		return terre
	var minutes: float = PLANTES[graine].duree * (1.0 - age) / (2.0 if compost > 0.0 else 1.0) / (1.5 if serre() else 1.0) / (1.25 if garde() else 1.0)
	return "%d %%  ·  %s  ·  %s" % [int(age * 100.0), "encore %d min" % ceili(minutes) if eau > 0.0 else "ne pousse plus", terre] + ("  ·  compost" if compost > 0.0 else "") + ("  ·  épouvantail" if garde() else "") + ("  ·  serre" if serre() else "")


func donnees() -> Dictionary:
	return {"graine": graine, "age": age, "eau": eau, "compost": compost}


func reprend(d: Dictionary) -> void:
	graine = d.graine
	age = d.age
	eau = d.eau
	compost = d.compost
	montre()
