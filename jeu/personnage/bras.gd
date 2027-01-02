class_name Bras
extends Node3D
## Les deux bras qu'on voit à l'écran.
##
## Les poses des mains libres viennent de tenues.gd : ici, on les mélange (repos, marche, course, saut).
## Avec un outil, c'est maniement.gd qui décide où il est, et les mains se posent exactement sur le manche.
## Ensuite on calcule l'épaule, le coude et chaque doigt pour que le bras suive.


class Cote:
	var signe: float            # -1 à gauche, 1 à droite
	var tient := 0.0            # 1 : la main est refermée sur l'outil
	var droit := Vector3.ZERO   # vers où vont les doigts autour du manche
	var avant: Tenues.Attitude  # pose d'où on vient quand on change de tenue
	var change := 1.0           # 0 = on vient de changer de tenue, 1 = c'est fini
	var actuelle: Tenues.Attitude
	var os := {}                # numéro de chaque os
	var repos := {}             # rotation de départ de chaque doigt
	var l1: float               # longueur du bras
	var l2: float               # longueur de l'avant-bras
	var torsion: float          # angle de départ entre le coude et le poignet
	var place: Vector3          # position actuelle du poignet (suit avec un ressort)
	var elan := Vector3.ZERO
	var pointe: Vector3
	var dos: Vector3
	var coup: Coup.Etat = null  # le coup de poing en cours
	var autre: Coup.Etat = null # celui de l'autre main : le corps tourne, cette épaule recule


const POUCE := 0.42
const EPAULE := Vector3(0.185, -0.235, 0.055)

const CHAMP_DES_BRAS := 55.0         # les bras ont leur propre angle de vue : pas de mains étirées
const CREUX := Vector2(0.082, 0.030) # du poignet au creux de la main : le long des doigts, puis côté paume
const SERRE := [1.15, 1.17, 1.20, 1.24, 0.60]      # les doigts refermés sur un manche

var tenue := Tenues.mains_vides()
var maniement := Maniement.new()
var modeles := {}                    # nom → modèle dans la main
var _suivant := ""                   # l'outil à sortir quand l'autre sera rangé

var temps := 0.0
var en_l_air := 0.0
var monte := 0.0
var regard := Vector2.ZERO

var cotes: Array[Cote] = []
var squelette: Skeleton3D

@onready var vue: Vue = get_parent().get_parent()


func _ready() -> void:
	var modele: Node3D = preload("res://personnage/bras.glb").instantiate()
	add_child(modele)
	squelette = modele.find_children("*", "Skeleton3D", true, false)[0]
	habille(modele)
	cotes = [prepare("G", -1.0), prepare("D", 1.0)]


func habille(modele: Node) -> void:
	for m: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		var nom := "tissu" if m.name.begins_with("manche") else "peau"
		var matiere: StandardMaterial3D = load("res://personnage/%s.tres" % nom)
		matiere.use_fov_override = true
		matiere.fov_override = CHAMP_DES_BRAS
		m.material_override = matiere
		m.extra_cull_margin = 2.0
		m.layers = 2                    # éclairé par « SoleilDesBras »
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func prepare(lettre: String, signe: float) -> Cote:
	var c := Cote.new()
	c.signe = signe
	for nom in ["epaule", "bras", "avant", "avant2", "main"]:
		c.os[nom] = squelette.find_bone("%s_%s" % [nom, lettre])
	for d in range(1, 6):
		for q in range(1, 4):
			var i := squelette.find_bone("d%d%d_%s" % [d, q, lettre])
			c.os["d%d%d" % [d, q]] = i
			c.repos["d%d%d" % [d, q]] = squelette.get_bone_rest(i).basis.get_rotation_quaternion()

	var e := squelette.get_bone_global_rest(c.os["bras"])
	var k := squelette.get_bone_global_rest(c.os["avant"])
	var p := squelette.get_bone_global_rest(c.os["main"])
	c.l1 = e.origin.distance_to(k.origin)
	c.l2 = k.origin.distance_to(p.origin)
	var charniere := (k.origin - e.origin).cross(p.origin - k.origin).normalized()
	c.torsion = k.basis.y.cross(charniere).signed_angle_to(k.basis.z, k.basis.y)

	var depart := main_de(c).repos
	c.place = depart.poignet * Vector3(signe, 1, 1)
	c.pointe = depart.pointe * Vector3(signe, 1, 1)
	c.dos = depart.dos * Vector3(signe, 1, 1)
	return c


func main_de(c: Cote) -> Tenues.Main:
	return tenue.droite if c.signe > 0.0 else tenue.gauche


## Prend un outil ("" : range tout). Celui qu'on tenait redescend d'abord sous l'écran.
func prend(outil: String) -> void:
	_suivant = outil
	if maniement.outil == "":
		sors_le_suivant()
	elif maniement.outil != outil or maniement.range_:
		maniement.range_le()


## Chaque modèle est fabriqué une seule fois, puis montré ou caché.
func sors_le_suivant() -> void:
	if modeles.has(maniement.outil):
		modeles[maniement.outil].visible = false
	maniement.outil = ""
	if _suivant == "":
		for c in cotes:                     # les mains reviennent doucement à leur place
			c.avant = c.actuelle
			c.change = 0.0
		return
	if not modeles.has(_suivant):
		var porte := Node3D.new()
		var modele := Modeles.en_main(_suivant)
		if _suivant == "seau":              # on le tient par l'anse : elle est couchée dans la paume
			modele.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)) * 0.62, Vector3(-0.004, 0, 0))
		elif _suivant == "arrosoir":        # par la poignée de derrière, le bec devant
			modele.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, -0.082, -0.195))
		elif _suivant == "gourde":          # par sa corde
			modele.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)) * 0.95, Vector3.ZERO)
		elif _suivant == "lampe":           # elle pend au bout de son anse
			modele.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)) * 0.80, Vector3(-0.237, 0, 0))
			var f := Flambeau.new()
			f.lampe = true
			modele.add_child(f)
		elif _suivant == "flambeau":
			modele.add_child(Flambeau.new())
		elif Armes.tire(_suivant):
			var c := Corde.pour(Objets.famille(_suivant))
			c.name = "Corde"
			modele.add_child(c)
		porte.add_child(modele)
		squelette.add_child(porte)
		modeles[_suivant] = porte
	modeles[_suivant].visible = true
	maniement.prends(_suivant)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	delta = minf(delta, 0.045)              # après une saccade, les bras reprennent calmement au lieu de s'emballer
	temps += delta
	var j := vue.joueur
	en_l_air = lerpf(en_l_air, 0.0 if j.au_sol or j.vol else 1.0, 1.0 - exp(-(9.0 if j.au_sol or j.vol else 12.0) * delta))
	monte = lerpf(monte, 0.5 if j.vol else smoothstep(-2.5, 2.5, j.velocity.y), 1.0 - exp(-10.0 * delta))
	regard = regard.lerp((vue.souris * 0.00042).limit_length(0.05), 1.0 - exp(-11.0 * delta))

	if maniement.est_range():
		sors_le_suivant()
	if maniement.outil != "":
		maniement.avance(delta, vue, en_l_air, monte, regard)
		modeles[maniement.outil].transform = maniement.place
		if Armes.tire(maniement.outil):
			var t := vue.frappe.tir
			(modeles[maniement.outil].get_child(0).get_node("Corde") as Corde).suis(maniement.bande, t.encochee(), t.recharge <= 0.12 or Objets.famille(maniement.outil) == "arbalete" and t.bande > 0.5, delta)

	for c in cotes:
		var libre := attitude(c, delta)
		tiens_l_outil(c, delta)
		if c.tient <= 0.0:
			place_le_bras(c, libre, delta)
			continue
		var k := smoothstep(0.0, 1.0, c.tient)
		var prise := main_sur_le_manche(c, maniement.droite if c.signe > 0.0 else Maniement.GAUCHE, maniement.ecart(c.signe > 0.0))
		c.actuelle = prise
		place_le_bras(c, libre.melange(prise, k), delta, k)


## La main droite tient toujours l'outil. La gauche tient la hache et la pioche, sauf quand elle ramasse, mange ou boit.
func tiens_l_outil(c: Cote, delta: float) -> void:
	if maniement.outil == "":
		c.tient = 0.0
	elif c.signe > 0.0:
		c.tient = 1.0
	else:
		var veut := maniement.gauche if c.coup == null else 0.0
		c.tient = move_toward(c.tient, veut, delta / 0.16)


## Referme la main sur le manche, à cette hauteur. L'avant-bras décide de l'angle du poignet : il reste le plus droit possible.
## Comme partout, on raisonne sur la main droite ; la gauche est son miroir.
func main_sur_le_manche(c: Cote, ici: float, a_cote := Vector3.ZERO) -> Tenues.Attitude:
	var miroir := Vector3(c.signe, 1, 1)
	var point := (maniement.place * (Vector3(0, ici, 0) + a_cote)) * miroir
	var manche := maniement.place.basis.y.normalized() * miroir
	var bras_ := (point - coude(EPAULE, point, c, maniement.coudes, 1.0)).normalized()
	# Quand l'avant-bras est presque dans l'axe du manche, la main garde l'angle qu'elle avait : sinon elle se retournerait d'un coup.
	var droit := bras_ - manche * bras_.dot(manche)
	droit = (droit + (c.droit - manche * c.droit.dot(manche)) * 0.6 * (1.0 - smoothstep(0.25, 0.65, droit.length()))).normalized()
	c.droit = droit
	var penche := clampf(asin(clampf(bras_.dot(manche), -1.0, 1.0)) * 0.55, -0.16, 0.42)      # le poignet se plie un peu, pas plus
	var doigts := droit * cos(penche) + manche * sin(penche)
	var dos := (droit * sin(penche) - manche * cos(penche)).cross(doigts)
	var a := Tenues.Attitude.new(point - doigts * CREUX.x + dos * CREUX.y, doigts, dos, SERRE, -0.15)
	return a


## Où tombe le coude quand le poignet est là. ecarte : 0 le long du corps, 1 levé sur le côté.
func coude(epaule: Vector3, poignet: Vector3, c: Cote, ecarte: float, signe: float) -> Vector3:
	var vers := poignet - epaule
	var d := clampf(vers.length(), 0.12, (c.l1 + c.l2) * 0.995)
	var axe := vers.normalized()
	var long := (c.l1 * c.l1 - c.l2 * c.l2 + d * d) / (2.0 * d)
	var haut := sqrt(maxf(c.l1 * c.l1 - long * long, 0.0001))
	var bas := Vector3((0.62 + 0.85 * ecarte) * signe, -1.0, 0.18)
	bas = (bas - axe * bas.dot(axe)).normalized()
	return epaule + axe * long + bas * haut


func attitude(c: Cote, delta: float) -> Tenues.Attitude:
	var m := main_de(c)

	# Le bras droit part devant quand la jambe gauche avance, et l'inverse.
	var balance := sin(vue.phase) * c.signe
	var marche := vue.pas * (1.0 - vue.course)
	var souffle := sin(temps * 1.45 + c.signe * 0.35)

	var a := m.repos.melange(m.repos, 0.0)
	a.poignet += Vector3(0.004 * balance, 0.0, -0.030 * balance) * marche
	a.poignet.y += (0.011 * absf(balance) - 0.012) * marche + 0.0034 * souffle * (1.0 - vue.course)
	a.pointe += Vector3(0.0, 0.09 * balance * marche + 0.012 * souffle, 0.0)

	# Les doigts bougent un peu tout seuls, et de temps en temps la main se délie.
	var geste := maxf(0.0, sin(temps * 0.55 + c.signe * 1.3) - 0.72) / 0.28 * (1.0 - vue.pas)
	for i in 5:
		var vague := smoothstep(0.0, 1.0, geste * 1.5 - (3 - mini(i, 3)) * 0.12)
		a.plis[i] += 0.030 * sin(temps * 0.9 + i * 1.1 + c.signe * 2.0) + 0.06 * marche - vague * (0.08 if i == 4 else 0.26)

	if vue.course > 0.001:
		var t := 0.5 + 0.5 * balance
		var foulee := m.derriere.melange(m.devant, t)
		foulee.poignet += Vector3(0.012, -0.030, -0.030) * sin(t * PI)       # le poignet décrit un arc
		a = a.melange(foulee, vue.course)

	if en_l_air > 0.001:
		a = a.melange(m.chute.melange(m.montee, monte), en_l_air)

	if c.change < 1.0 and c.avant != null:
		c.change = minf(c.change + delta / 0.30, 1.0)
		a = c.avant.melange(a, smoothstep(0.0, 1.0, c.change))
	c.actuelle = a
	return frappe_avec(c, a)


## Mélange le coup de poing à la pose du moment.
func frappe_avec(c: Cote, a: Tenues.Attitude) -> Tenues.Attitude:
	c.coup = vue.frappe.coup(c.signe)
	c.autre = vue.frappe.coup(-c.signe)
	var part := c.coup.poids if c.coup else 0.0

	# La main libre remonte en garde, et recule quand l'autre épaule avance.
	a = a.melange(Tenues.garde(), vue.frappe.garde() * 0.75 * (1.0 - part))
	if c.autre:
		a.poignet += Vector3(0.012, 0.010, 0.050) * c.autre.torse * c.autre.poids * (1.0 - part)
	if c.coup:
		a = a.melange(c.coup.main, part)

	# Quelque chose juste devant nous ? On ramène les mains pour ne pas les enfoncer dedans.
	var tendu := c.coup.tendu * part if c.coup else 0.0
	var serre := clampf(0.72 - vue.frappe.devant, 0.0, 0.40) * (1.0 - tendu)
	a.poignet += Vector3(0.10, -0.28, 0.80) * serre
	return a


## tient : à 1, la main est sur l'outil. Il est déjà placé au millimètre : pas de ressort, pas de retard.
func place_le_bras(c: Cote, a: Tenues.Attitude, delta: float, tient := 0.0) -> void:
	var miroir := Vector3(c.signe, 1, 1)
	var vise := a.poignet * miroir
	vise += Vector3(-regard.x, regard.y, 0.0) * 0.55 * (1.0 - tient)
	vise.y += vue.choc * 0.55 * (1.0 - tient)

	# Ressort : le poignet rattrape sa place avec un léger retard, comme un vrai bras.
	var pas_ := minf(delta, 0.033)
	c.elan += ((vise - c.place) * 420.0 - c.elan * 34.0) * pas_
	c.place += c.elan * pas_
	var suit := 1.0 - exp(-15.0 * delta)

	# Un coup de poing part d'un trait : le ressort s'efface.
	var vif := maxf(c.coup.poids if c.coup else 0.0, tient)
	c.place = c.place.lerp(vise, vif)
	c.elan *= 1.0 - vif
	suit = maxf(suit, vif)
	var mou := 1.0 - tient
	c.pointe = c.pointe.lerp(a.pointe.normalized() * miroir + Vector3(-regard.x, regard.y, 0) * 2.2 * mou, suit)
	c.dos = c.dos.lerp(a.dos.normalized() * miroir + Vector3(regard.x * 2.0, 0, 0) * mou, suit)

	# Épaule, coude, poignet : un triangle dont on connaît les trois côtés.
	var epaule := EPAULE
	var ecarte := maniement.coudes * tient
	if c.coup:
		var loin := maxf(vue.frappe.distance - Frappe.BONNE_DISTANCE, 0.0) * c.coup.tendu
		epaule += (c.coup.epaule + Vector3(0, 0, -loin)) * c.coup.poids
		ecarte = maxf(ecarte, c.coup.coude * c.coup.poids)
	if c.autre:
		epaule.z += 0.045 * c.autre.torse * c.autre.poids
	epaule *= miroir
	var trop_loin := (c.place - epaule).length() - (c.l1 + c.l2) * 0.985
	if tient > 0.0 and trop_loin > 0.0:                 # le corps se penche : la main ne lâche jamais le manche
		epaule += (c.place - epaule).normalized() * trop_loin * tient
	var vers := c.place - epaule
	var poignet := epaule + vers.normalized() * clampf(vers.length(), 0.12, (c.l1 + c.l2) * 0.995)
	var pli := coude(epaule, c.place, c, ecarte, c.signe)

	var y1 := (pli - epaule).normalized()
	var y2 := (poignet - pli).normalized()
	var charniere := y1.cross(y2).normalized()

	var b1 := repere(y1, y1.cross(charniere))
	squelette.set_bone_global_pose(c.os["epaule"], Transform3D(b1, epaule))
	squelette.set_bone_global_pose(c.os["bras"], Transform3D(b1, epaule))

	# L'avant-bras tourne petit à petit, du coude jusqu'au poignet.
	var neutre := y2.cross(charniere).rotated(y2, c.torsion)
	var dos := (c.dos - y2 * c.dos.dot(y2)).normalized()
	var angle := neutre.signed_angle_to(dos, y2)
	squelette.set_bone_global_pose(c.os["avant"], Transform3D(repere(y2, neutre.rotated(y2, angle * 0.28)), pli))
	squelette.set_bone_global_pose(c.os["avant2"], Transform3D(repere(y2, neutre.rotated(y2, angle * 0.78)), pli.lerp(poignet, 0.5)))
	squelette.set_bone_global_pose(c.os["main"], Transform3D(repere(c.pointe.normalized(), c.dos), poignet))

	plie_les_doigts(c, a)


func plie_les_doigts(c: Cote, a: Tenues.Attitude) -> void:
	for doigt in range(1, 6):
		var pli := a.plis[4] if doigt == 1 else a.plis[doigt - 2]
		var parts := [0.55, 0.75, 0.6] if doigt == 1 else [0.80, 1.0, 0.62]
		var cote := 0.0 if doigt == 1 else a.ecart * (3.4 - doigt) * 0.75 * c.signe
		for q in range(1, 4):
			var nom := "d%d%d" % [doigt, q]
			var r := Quaternion(Vector3.RIGHT, -pli * parts[q - 1])
			if q == 1 and cote != 0.0:
				r = Quaternion(Vector3.BACK, cote) * r
			r = c.repos[nom] * r
			if doigt == 1 and q == 1:
				r = Quaternion(Vector3.BACK, -(POUCE - 0.26 + pli * 1.7) * c.signe) * r        # ramène le pouce près de l'index
			if doigt == 1 and a.pouce > 0.0:
				r = r.slerp(pouce_ferme(q, c), a.pouce)
			squelette.set_bone_pose_rotation(c.os[nom], r)


## Le pouce d'un vrai poing : couché sur l'index et le majeur repliés. Angles calculés pour toucher les doigts sans les traverser.
func pouce_ferme(q: int, c: Cote) -> Quaternion:
	var repos: Quaternion = c.repos["d1%d" % q]
	match q:
		1: return Quaternion.from_euler(Vector3(0.038, -0.191 * c.signe, 0.088 * c.signe)) * repos
		2: return repos * Quaternion(Vector3.RIGHT, -0.927)
	return repos * Quaternion(Vector3.RIGHT, -0.567)


## Un repère : Y le long de l'os, Z vers le dos de la main.
static func repere(y: Vector3, z: Vector3) -> Basis:
	var x := y.cross(z).normalized()
	return Basis(x, y, x.cross(y))
