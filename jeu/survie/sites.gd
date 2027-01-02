class_name Sites
extends Node3D
## Les lieux à visiter : cabanes, camps, tours, ruines, temple, cercles de pierres, épaves. Chacun a un coffre à fouiller.
## Leur place vient de la carte (atelier/outils/carte.py, SITES) ; ici on les bâtit avec les mêmes modèles que nos maisons, vieillis et moussus.
## Un lieu n'existe vraiment (images et solides) que si on est à moins de 560 m.

const VUS := 560.0
const REMPLI := 45.0 * 60.0             # un coffre vidé se remplit de nouveau après 45 minutes de jeu

# Ce qu'on trouve, selon le lieu : [objet, au moins, au plus, chance]
const TROUVAILLES := {
	"cabane": [["fleche", 8, 20, 0.6], ["viande_sechee", 2, 5, 0.5], ["hache", 1, 1, 0.6], ["ragout", 1, 2, 0.5], ["corde", 4, 8, 0.8], ["tissu", 4, 9, 0.8], ["clou", 8, 20, 0.6], ["graine_carotte", 3, 6, 0.5], ["baume", 1, 3, 0.5], ["flambeau", 1, 1, 0.5], ["planche", 20, 45, 1.0]],
	"camp": [["lance", 1, 1, 0.4], ["bolas", 1, 3, 0.5], ["fleche", 10, 25, 0.7], ["branchage", 20, 50, 0.9], ["pioche", 1, 1, 0.5], ["pain", 1, 3, 0.6], ["cuir", 4, 9, 0.7], ["corde", 3, 7, 0.7], ["narcotique", 1, 3, 0.5], ["silex", 6, 14, 1.0], ["fibre", 20, 50, 1.0], ["lingot", 1, 4, 0.5]],
	"tour": [["arc", 1, 1, 0.35], ["fleche_fer", 6, 16, 0.7], ["casque_fer", 1, 1, 0.15], ["longue_vue", 1, 1, 0.35], ["lingot", 3, 8, 0.9], ["verre", 4, 9, 0.6], ["clou", 10, 24, 0.7], ["corde", 4, 9, 0.7], ["tissu", 3, 8, 0.6], ["vieux_plan", 1, 1, 0.35]],
	"ruines": [["epee", 1, 1, 0.20], ["massue", 1, 1, 0.3], ["fleche_narco", 4, 10, 0.5], ["brique", 15, 35, 0.8], ["lingot", 3, 9, 0.9], ["minerai", 8, 20, 0.7], ["perle", 1, 3, 0.4], ["vieux_plan", 1, 1, 0.45], ["cristal", 1, 3, 0.4], ["stimulant", 1, 2, 0.5]],
	"ferme": [["graine_ble", 6, 14, 1.0], ["graine_mais", 4, 9, 0.9], ["graine_patate", 4, 9, 0.9], ["graine_oignon", 4, 9, 0.8], ["graine_melon", 2, 5, 0.7], ["compost", 5, 12, 1.0], ["arrosoir", 1, 1, 0.35], ["foin", 10, 25, 0.8]],
	"cercle": [["griffe", 2, 5, 0.6], ["etoile", 1, 3, 0.5], ["cristal", 2, 5, 0.8], ["perle", 1, 4, 0.5], ["lingot", 4, 9, 0.7], ["vieux_plan", 1, 1, 0.5]],
	"temple": [["epee_acier", 1, 1, 0.25], ["plastron_acier", 1, 1, 0.15], ["elixir_titan", 1, 1, 0.5], ["etoile", 2, 5, 0.9], ["acier", 3, 8, 0.9], ["cristal", 3, 7, 0.9], ["vieux_plan", 1, 2, 1.0], ["perle", 2, 6, 0.8]],
	"epave": [["fleche_grappin", 1, 3, 0.5], ["arbalete", 1, 1, 0.20], ["corde", 8, 18, 1.0], ["tissu", 6, 14, 1.0], ["lingot", 2, 6, 0.7], ["clou", 12, 30, 0.9], ["perle", 1, 4, 0.6], ["poudre_noire", 3, 8, 0.6], ["coco", 2, 5, 0.6]],
}
const RUINES := ["vieux_mur", "vieux_mur_porte", "vieux_mur_fenetre", "ruine_a", "ruine_b", "ruine_c", "ruine_d", "ruine_e", "ruine_porte", "creneaux", "contrefort", "colonne", "colonne_cassee", "eboulis", "autel", "monolithe"]
const EXPERIENCE := {"cabane": 60.0, "camp": 60.0, "tour": 90.0, "ruines": 110.0, "ferme": 70.0, "cercle": 130.0, "temple": 260.0, "epave": 110.0}

class Coffre extends StaticBody3D:
	var site: int

var partie: Partie
var vides := {}                         # numéro du lieu → heure où son coffre se remplira
var _batis := {}                        # numéro du lieu → son nœud
var _tour := 0.0


func _ready() -> void:
	name = "Sites"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


static func liste() -> Array:
	return Carte.infos.get("sites", [])


func _process(delta: float) -> void:
	_tour -= delta
	if _tour > 0.0:
		return
	_tour = 0.7
	suis(partie.joueur.global_position)


func suis(ici: Vector3) -> void:
	var l := liste()
	for i in l.size():
		var d := Vector2(ici.x - l[i][2], ici.z - l[i][3]).length()
		if d < VUS and not _batis.has(i):
			_batis[i] = batit(i)
			return                              # un seul à la fois : pas de saccade
		if d > VUS + 60.0 and _batis.has(i):
			_batis[i].queue_free()
			_batis.erase(i)


# ---------------------------------------------------------------- bâtir
var _noeud: Node3D
var _hasard := RandomNumberGenerator.new()
var _milieu: Vector3
var _tourne: Basis

func batit(i: int) -> Node3D:
	var s: Array = liste()[i]
	_noeud = Node3D.new()
	_noeud.name = "Site%d" % i
	_hasard.seed = i * 7919 + 13
	_milieu = Vector3(s[2], Carte.hauteur(s[2], s[3]), s[3])
	_tourne = Basis(Vector3.UP, deg_to_rad(s[4]))
	_noeud.position = _milieu
	add_child(_noeud)
	call(s[1])
	coffre(i, s[1])
	return _noeud


## Pose un modèle. x, z : en mètres depuis le milieu du lieu ; z > 0 : du côté du sentier. y : au-dessus du sol (ou du sol bâti, si bati).
func met(nom: String, x: float, z: float, angle := 0.0, y := 0.0, penche := Vector3.ZERO, taille := 1.0, bati := false, solide := true) -> MeshInstance3D:
	var p := _tourne * Vector3(x, 0, z)
	p.y = y if bati else Carte.hauteur(_milieu.x + p.x, _milieu.z + p.z) - _milieu.y + y
	var n := MeshInstance3D.new()
	n.mesh = Modeles.forme(nom)
	n.basis = _tourne * Basis.from_euler(Vector3(deg_to_rad(penche.x), deg_to_rad(angle), deg_to_rad(penche.z))).scaled(Vector3.ONE * taille)
	n.position = p
	var gros := n.mesh.get_aabb().size.length() * taille
	n.visibility_range_end = VUS if gros > 2.6 else clampf(gros * 75.0, 60.0, 220.0)
	if gros < 1.2:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_instance_shader_parameter("vieux", _hasard.randf_range(0.55, 1.0))
	_noeud.add_child(n)
	if solide:
		var corps := StaticBody3D.new()
		corps.transform = n.transform
		for f: Array in solide_de(nom):
			var c := CollisionShape3D.new()
			c.shape = f[0]
			c.transform = f[1]
			corps.add_child(c)
		_noeud.add_child(corps)
	return n


static var _solides := {}

## Les pierres des ruines se touchent comme on les voit ; le reste a les mêmes formes que nos constructions.
static func solide_de(nom: String) -> Array:
	if not nom in RUINES:
		return Pieces.fabrique(nom)
	if not _solides.has(nom):
		_solides[nom] = [[Modeles.forme(nom).create_trimesh_shape() if not nom in ["monolithe", "contrefort"] else Modeles.forme(nom).create_convex_shape(), Transform3D.IDENTITY]]
	return _solides[nom]


## Un rocher sculpté (pierre dressée, bloc...).
func pierre(nom: String, x: float, z: float, angle: float, taille: float, enfonce := 0.1, penche := Vector3.ZERO) -> void:
	var r := Decor.cree(nom)
	var p := _tourne * Vector3(x, 0, z)
	p.y = Carte.hauteur(_milieu.x + p.x, _milieu.z + p.z) - _milieu.y - enfonce * taille
	r.transform = Transform3D(_tourne * Basis.from_euler(Vector3(deg_to_rad(penche.x), deg_to_rad(angle), deg_to_rad(penche.z))).scaled(Vector3.ONE * taille), p)
	(r.get_node("Pierre") as MeshInstance3D).visibility_range_end = VUS
	_noeud.add_child(r)


## Une maison sur la grille de 3 m. plan : des cases [i, j] avec un sol ; murs : [modèle, i, j, côté 0 à 3].
func sols(nom: String, cases: Array, h: float) -> void:
	for c: Array in cases:
		met(nom, c[0] * 3.0, c[1] * 3.0, 0.0, h, Vector3.ZERO, 1.0, true)

func murs(l: Array, h: float) -> void:
	for m: Array in l:
		var cote: int = m[3]
		var d: Vector3 = [Vector3(0, 0, 1.5), Vector3(1.5, 0, 0), Vector3(0, 0, -1.5), Vector3(-1.5, 0, 0)][cote]
		met(m[0], m[1] * 3.0 + d.x, m[2] * 3.0 + d.z, cote * 90.0, h, Vector3.ZERO, 1.0, true)


## La hauteur où poser un sol plat : juste au-dessus du point le plus haut du terrain dessous.
func niveau(rayon: float) -> float:
	var haut := -1e6
	for k in 16:
		var v := Vector2.from_angle(k * TAU / 16.0) * rayon * (1.0 if k % 2 == 0 else 0.6)
		haut = maxf(haut, Carte.hauteur(_milieu.x + v.x, _milieu.z + v.y))
	return maxf(haut, _milieu.y) - _milieu.y + 0.16


func de(a: float, b: float) -> float:
	return _hasard.randf_range(a, b)


# ---------------------------------------------------------------- les genres de lieux
var _coffre_ici := Vector3.ZERO         # où va le coffre ; y = 0 : sur le terrain, sinon hauteur bâtie
var _coffre_angle := 0.0
var _coffre_bati := false

func range_le_coffre(x: float, z: float, angle: float, y := 0.0, bati := false) -> void:
	_coffre_ici = Vector3(x, y, z)
	_coffre_angle = angle
	_coffre_bati = bati


func cabane() -> void:
	var h := niveau(4.0)
	sols("fondation", [[-0.5, -0.5], [0.5, -0.5], [-0.5, 0.5], [0.5, 0.5]], h)
	murs([["mur_porte", -0.5, 0.5, 0], ["mur_fenetre", 0.5, 0.5, 0], ["mur", 0.5, 0.5, 1], ["mur_fenetre", 0.5, -0.5, 1], ["mur", 0.5, -0.5, 2], ["mur", -0.5, -0.5, 2], ["mur", -0.5, -0.5, 3]], h)
	# le toit tient encore d'un côté ; de l'autre, il est tombé
	for x: float in [-1.5, 1.5]:
		met("toit", x, -1.5, 180.0, h + 3.0, Vector3.ZERO, 1.0, true)
	met("toit", 1.5, 1.5, 0.0, h + 3.0, Vector3.ZERO, 1.0, true)
	met("toit", -4.3, 1.9, 96.0, 0.35, Vector3(-32, 0, 6))
	met("perron", -1.5, 3.9, 0.0, h - 0.05, Vector3.ZERO, 1.0, true)
	met("lit", 2.1, -1.7, 0.0, h, Vector3.ZERO, 1.0, true)
	met("table", -1.6, -2.2, 4.0, h, Vector3.ZERO, 1.0, true)
	met("tabouret", -0.6, -1.5, 30.0, h, Vector3.ZERO, 1.0, true, false)
	met("bougie", -1.8, -2.2, 0.0, h + 0.79, Vector3.ZERO, 1.0, true, false)
	met("tonneau", 3.7, 2.2, 20.0)
	met("banc", 0.9, 3.7, 180.0)
	met("caisse", -3.9, -1.9, 24.0)
	met("feu", 1.2, 7.0, 0.0)
	range_le_coffre(0.3, -2.4, 0.0, h, true)


func camp() -> void:
	met("feu", 0, 0, 0.0)
	# trois abris : un pan de toit posé par terre
	for k in 3:
		var w := deg_to_rad(150.0 + k * 62.0)
		var x := sin(w) * 5.6
		var z := cos(w) * 5.6
		met("toit", x, z, rad_to_deg(w) + 180.0, 0.18, Vector3(de(-5, 5), 0, de(-3, 3)))
		met("lit", x * 0.94, z * 0.94, rad_to_deg(w) + 90.0, 0.02)
	met("banc", 1.9, 1.3, 235.0)
	met("banc", -2.1, 0.9, 120.0)
	met("sechoir", 4.9, 2.6, 60.0)
	met("caisse", -4.9, 2.2, 15.0)
	met("caisse", -5.6, 3.3, 70.0, 0.0, Vector3(0, 0, 90))
	met("baril", -4.3, 3.4, 0.0)
	met("etabli", 4.4, -3.9, 215.0)
	met("drapeau", 2.9, 5.2, 20.0)
	range_le_coffre(-1.1, -4.0, 8.0)


func tour() -> void:
	var h := niveau(4.0)
	var cases := [[-0.5, -0.5], [0.5, -0.5], [-0.5, 0.5], [0.5, 0.5]]
	sols("fondation_pierre", cases, h)
	# trois étages, puis une terrasse crénelée ; l'escalier tourne à chaque étage
	for e in 3:
		var b := h + e * 3.0
		murs([["vieux_mur_porte" if e == 0 else "vieux_mur_fenetre", -0.5, 0.5, 0], ["vieux_mur", 0.5, 0.5, 0], ["vieux_mur_fenetre" if e > 0 else "vieux_mur", 0.5, 0.5, 1], ["vieux_mur", 0.5, -0.5, 1],
			["vieux_mur", 0.5, -0.5, 2], ["vieux_mur_fenetre" if e == 1 else "vieux_mur", -0.5, -0.5, 2], ["vieux_mur", -0.5, -0.5, 3], ["vieux_mur_fenetre" if e == 2 else "vieux_mur", -0.5, 0.5, 3]], b)
		for x: float in [-3.05, 3.05]:
			for z: float in [-3.05, 3.05]:
				met("contrefort", x, z, 0.0 if x * z > 0 else 90.0, b, Vector3.ZERO, 1.0, true)
		if e % 2 == 0:
			met("escalier", 1.5, -1.5, 90.0, b, Vector3.ZERO, 1.0, true)         # monte vers la gauche (-x)
			sols("plancher", [[-0.5, -0.5], [-0.5, 0.5], [0.5, 0.5]], b + 3.0)
		else:
			met("escalier", -1.5, 1.5, 270.0, b, Vector3.ZERO, 1.0, true)
			sols("plancher", [[0.5, -0.5], [-0.5, -0.5], [0.5, 0.5]], b + 3.0)
	var t := h + 9.0
	murs([["creneaux", 0.5, 0.5, 0], ["creneaux", -0.5, 0.5, 0], ["ruine_c", 0.5, 0.5, 1], ["creneaux", 0.5, -0.5, 1], ["creneaux", 0.5, -0.5, 2], ["creneaux", -0.5, -0.5, 2], ["ruine_e", -0.5, -0.5, 3], ["creneaux", -0.5, 0.5, 3]], t + 0.02)
	met("brasero", 2.0, 2.0, 0.0, t, Vector3.ZERO, 1.0, true)
	met("drapeau", -2.2, -2.2, 30.0, t + 0.4, Vector3.ZERO, 1.0, true, false)
	met("escalier_pierre", -1.5, 4.7, 0.0, h - 3.0, Vector3.ZERO, 1.0, true)
	met("eboulis", 4.3, 1.4, 20.0, -0.08)
	met("eboulis", -4.4, -2.6, 130.0, -0.1, Vector3.ZERO, 0.8)
	met("lit", 2.0, 1.6, 0.0, h, Vector3.ZERO, 1.0, true)
	met("caisse", 2.2, 2.1, 15.0, h + 3.0, Vector3.ZERO, 1.0, true)
	range_le_coffre(2.0, -2.1, 0.0, t, true)


func ruines() -> void:
	var h := niveau(5.5)
	var cases := []
	for j in range(-1, 2):
		for i in range(-1, 2):
			if not (i == 1 and j == 1):
				cases.append([i, j])
	sols("fondation_pierre", cases, h)
	murs([["ruine_porte", 0, 1, 0], ["ruine_c", -1, 1, 0], ["ruine_b", -1, 1, 3], ["ruine_d", -1, 0, 3], ["ruine_a", -1, -1, 3], ["vieux_mur", -1, -1, 2], ["vieux_mur_fenetre", 0, -1, 2], ["vieux_mur", 1, -1, 2],
		["vieux_mur_porte", 1, -1, 1], ["ruine_e", 1, 0, 1], ["ruine_c", 0, 0, 1]], h)
	murs([["ruine_a", 0, -1, 2], ["ruine_d", 1, -1, 2], ["ruine_b", 1, -1, 1], ["ruine_e", -1, -1, 2]], h + 3.0)
	met("plancher_pierre", 3.0, -3.0, 0.0, h + 3.0, Vector3.ZERO, 1.0, true)
	met("colonne_cassee", 1.5, 1.5, 0.0, h, Vector3.ZERO, 1.0, true)
	met("colonne", 4.5, 4.9, 12.0, -0.1, Vector3(3, 0, -4))
	met("colonne_cassee", 7.2, 2.0, 0.0, 0.0, Vector3.ZERO, 1.1)
	met("colonne", 9.2, 6.4, 24.0, 0.30, Vector3(88, 0, 0))
	met("escalier_pierre", 0.0, 5.9, 0.0, h - 3.0, Vector3.ZERO, 1.0, true)
	# ce qui est tombé
	met("eboulis", -1.9, 3.2, 0.0, h, Vector3.ZERO, 0.8, true)
	met("eboulis", -5.9, 1.2, 60.0, -0.1, Vector3.ZERO, 1.15)
	met("eboulis", 5.2, -1.4, 200.0, -0.1, Vector3.ZERO, 1.3)
	met("eboulis", 2.6, -6.2, 120.0, -0.1)
	met("ruine_c", -8.2, 4.4, 28.0, -0.2, Vector3(3, 0, 0))
	met("ruine_e", -9.0, -3.2, 96.0, -0.1, Vector3(-4, 0, 0))
	met("ruine_b", 9.4, -4.6, 70.0, -0.35, Vector3(5, 0, 0))
	met("brasero", -3.6, 3.6, 0.0, h, Vector3.ZERO, 1.0, true)
	range_le_coffre(3.1, -3.5, 0.0, h, true)


func ferme() -> void:
	var h := niveau(3.0)
	sols("fondation", [[-1.5, -1.0], [-0.5, -1.0]], h)
	murs([["mur_porte", -0.5, -1.0, 0], ["mur_fenetre", -1.5, -1.0, 0], ["mur", -0.5, -1.0, 1], ["mur", -0.5, -1.0, 2], ["mur_fenetre", -1.5, -1.0, 2], ["mur", -1.5, -1.0, 3]], h)
	met("toit", -4.5, -3.0, 0.0, h + 3.0, Vector3.ZERO, 1.0, true)
	met("toit", -1.5, -3.0, 0.0, h + 3.0, Vector3(3, 0, -4), 1.0, true)
	met("perron", -1.5, -0.55, 0.0, h - 0.05, Vector3.ZERO, 1.0, true)
	met("lit", -5.2, -3.1, 90.0, h, Vector3.ZERO, 1.0, true)
	met("puits", 4.6, -3.2, 25.0)
	# le champ, et sa clôture à moitié tombée
	for j in 2:
		for i in 4:
			if _hasard.randf() < 0.85:
				met("parcelle", -1.5 + i * 2.6, 3.4 + j * 2.9, 0.0, 0.02, Vector3.ZERO, 1.0, false, false)
				for k in 3:
					met(["plant_ble", "plant_carotte", "plant_mais", "plant_patate"][_hasard.randi() % 4], -1.5 + i * 2.6 + de(-0.7, 0.7), 3.4 + j * 2.9 + de(-0.7, 0.7), de(0, 360), 0.12, Vector3.ZERO, de(0.7, 1.05), false, false)
	for k in 5:
		if k != 2:
			met("barriere", -3.0 + k * 3.0, 9.4, de(-6, 6), 0.0, Vector3(de(-10, 10), 0, 0))
		if k < 3 and k != 1:
			met("barriere", 10.4, 1.8 + k * 3.0, 90.0 + de(-6, 6), 0.0, Vector3(de(-14, 14), 0, 0))
			met("barriere", -4.4, 1.8 + k * 3.0, 90.0 + de(-6, 6))
	met("epouvantail", 2.4, 4.8, 160.0)
	met("compost", 7.9, 0.0, 10.0)
	met("poulailler", 8.8, -4.8, -35.0)
	met("tonneau", 0.6, -4.9, 0.0)
	range_le_coffre(-2.0, -4.0, 0.0, h, true)


func cercle() -> void:
	for k in 9:
		var w := k * TAU / 9.0 + 0.35
		if k == 6:                               # celle-ci est tombée
			met("monolithe", sin(w) * 9.4, cos(w) * 9.4, rad_to_deg(w), 0.28, Vector3(86, 0, 0), 1.15)
		else:
			met("monolithe", sin(w) * 8.2, cos(w) * 8.2, rad_to_deg(w) + de(-9, 9), de(-0.25, 0.0), Vector3(de(-5, 5), 0, de(-4, 4)), de(0.95, 1.35))
	for k in 6:
		var w := k * TAU / 6.0
		met("dalles", sin(w) * 2.5, cos(w) * 2.5, rad_to_deg(w), 0.0)
	met("dalles", 0, 5.0, 0.0)
	met("dalles", 0.1, 7.2, 8.0)
	met("dalles", -0.1, 9.6, -5.0)
	met("autel", 0, 0, 0.0, -0.12)
	met("bougie", -0.8, 0.1, 0.0, 0.93, Vector3.ZERO, 1.3, false, false)
	met("bougie", 0.7, -0.2, 0.0, 0.93, Vector3.ZERO, 1.0, false, false)
	range_le_coffre(0.0, -3.4, 0.0)


func temple() -> void:
	var h := niveau(8.0)
	var bas := []
	for j in range(-2, 3):
		for i in range(-2, 3):
			bas.append([i, j])
	sols("fondation_pierre", bas, h)
	# deux rangées de colonnes, des murs à moitié tombés, et au fond une plate-forme avec l'autel
	murs([["vieux_mur", -2, -2, 2], ["vieux_mur_fenetre", -1, -2, 2], ["vieux_mur", 0, -2, 2], ["vieux_mur_fenetre", 1, -2, 2], ["vieux_mur", 2, -2, 2], ["vieux_mur", -2, -2, 3], ["vieux_mur_fenetre", -2, -1, 3], ["ruine_a", -2, 0, 3],
		["ruine_e", -2, 1, 3], ["ruine_b", -2, 2, 3], ["vieux_mur", 2, -2, 1], ["ruine_b", 2, -1, 1], ["ruine_c", 2, 0, 1], ["ruine_d", 2, 1, 1], ["ruine_a", 2, 2, 1], ["vieux_mur", -2, 2, 0], ["ruine_porte", 0, 2, 0], ["ruine_a", 2, 2, 0]], h)
	murs([["ruine_b", -2, -2, 2], ["vieux_mur_fenetre", -1, -2, 2], ["vieux_mur", 0, -2, 2], ["ruine_a", 1, -2, 2], ["ruine_a", -2, -2, 3], ["ruine_e", 2, -2, 1]], h + 3.0)
	murs([["ruine_c", 0, -2, 2]], h + 6.0)
	for k in 4:
		var z := 5.2 - k * 3.0
		met("colonne" if k != 1 else "colonne_cassee", -3.9, z, k * 31.0, h, Vector3.ZERO, 1.0, true)
		met("colonne" if k != 2 else "colonne_cassee", 3.9, z, k * 47.0, h, Vector3.ZERO, 1.0, true)
	met("colonne", 1.2, 0.4, 62.0, h + 0.42, Vector3(89, 0, 0), 1.0, true)
	sols("fondation_pierre", [[0, -1.6], [-1, -1.6], [1, -1.6]], h + 0.55)
	met("autel", 0.0, -4.6, 0.0, h + 0.55, Vector3.ZERO, 1.0, true)
	for x: float in [-2.6, 2.6]:
		met("brasero", x, -3.9, 0.0, h + 0.55, Vector3.ZERO, 1.3, true)
	met("escalier_pierre", -0.8, 9.0, 0.0, h - 3.0, Vector3.ZERO, 1.0, true)
	met("escalier_pierre", 0.8, 9.0, 0.0, h - 3.0, Vector3.ZERO, 1.0, true)
	met("eboulis", 5.6, 1.0, 0.0, h, Vector3.ZERO, 1.1, true)
	met("eboulis", -5.4, 3.4, 90.0, h, Vector3.ZERO, 0.9, true)
	met("eboulis", 9.0, 0.6, 30.0, -0.1, Vector3.ZERO, 1.5)
	met("eboulis", -9.2, 3.6, 70.0, -0.1, Vector3.ZERO, 1.3)
	met("ruine_c", 11.4, 5.4, 35.0, -0.2, Vector3(4, 0, 0))
	met("ruine_b", -11.6, -4.0, 80.0, -0.4, Vector3(-5, 0, 0))
	for x: float in [-4.6, 4.6]:
		met("colonne" if x < 0 else "colonne_cassee", x, 11.6, 0.0, -0.1, Vector3(2, 0, 3))
		met("colonne_cassee" if x < 0 else "colonne", x, 15.6, 40.0, -0.1, Vector3(-3, 0, 1))
	range_le_coffre(0.0, -6.0, 0.0, h + 0.55, true)


func epave() -> void:
	met("epave", 0, 0, 74.0, -0.35, Vector3(0, 0, 11), 1.0, false, false)
	# la coque se touche comme une vraie forme
	var corps := StaticBody3D.new()
	corps.transform = (_noeud.get_child(0) as Node3D).transform
	var c := CollisionShape3D.new()
	c.shape = (_noeud.get_child(0) as MeshInstance3D).mesh.create_trimesh_shape()
	corps.add_child(c)
	_noeud.add_child(corps)
	for k in 4:
		met("caisse", de(-7, 7), de(4.5, 8), de(0, 360), -0.16, Vector3(de(-20, 20), 0, de(-20, 20)))
	for k in 3:
		met("baril", de(-8, 8), de(-7, -4), de(0, 360), 0.12, Vector3(90, 0, 0))
	range_le_coffre(1.5, 5.2, 20.0)


# ---------------------------------------------------------------- le coffre
func coffre(i: int, genre: String) -> void:
	var c := Coffre.new()
	c.site = i
	var p := _tourne * Vector3(_coffre_ici.x, 0, _coffre_ici.z)
	p.y = _coffre_ici.y if _coffre_bati else Carte.hauteur(_milieu.x + p.x, _milieu.z + p.z) - _milieu.y
	c.position = p
	c.basis = _tourne * Basis(Vector3.UP, deg_to_rad(_coffre_angle))
	var n := MeshInstance3D.new()
	n.mesh = Modeles.forme("grand_coffre")
	n.scale = Vector3.ONE * (1.25 if genre == "temple" else 1.0)
	n.set_instance_shader_parameter("vieux", 0.25)
	n.visibility_range_end = 160.0
	c.add_child(n)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.25, 0.85, 0.60)
	f.shape = b
	f.position.y = 0.42
	c.add_child(f)
	_noeud.add_child(c)


func plein(i: int) -> bool:
	return not vides.has(i) or vides[i] < Partie.temps


func texte(c: Coffre) -> Array:
	var s: Array = liste()[c.site]
	if plein(c.site):
		return ["Fouiller le coffre", s[0]]
	return ["", "%s  ·  déjà fouillé" % s[0]]


func fouille(c: Coffre) -> void:
	if not plein(c.site):
		return
	var s: Array = liste()[c.site]
	vides[c.site] = Partie.temps + REMPLI
	var haut := c.global_position + Vector3.UP * 0.75
	Sons.joue(self, "coffre" if Sons.FAMILLES.has("coffre") else "planche", c.global_position)
	Effets.etincelles(partie.monde, haut, Vector3.UP, 16)
	var niveau_: float = 1.0 + partie.progres.niveau * 0.012
	var l: Array = TROUVAILLES[s[1]].duplicate()
	l.shuffle()
	var donnes := 0
	for t: Array in l:
		if Objets.FICHES.has(t[0]) and t[2] > 0 and randf() < t[3]:
			var outil := Objets.genre(t[0]) == Objets.Genre.OUTIL
			partie.gagne(t[0], randi_range(t[1], t[2]) * (1.0 if outil or t[2] <= 2 else niveau_), haut, (c.global_basis * Vector3(randf_range(-0.5, 0.5), 1.0, 0.8)).normalized(), false, true)
			donnes += 1
			if donnes >= 5:
				break
	partie.progres.gagne(EXPERIENCE[s[1]])
	partie.a_fait("fouille")


func donnees() -> Dictionary:
	return vides.duplicate()


func reprend(d: Dictionary) -> void:
	vides = d.duplicate()
