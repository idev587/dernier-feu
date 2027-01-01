class_name Betes
extends Node3D
## Toutes les bêtes de l'île : les troupeaux sauvages, et celles qui sont à nous. Ce qu'elles mangent, ce qu'elles donnent, leurs petits.
##
## Une bête est d'abord un Animal (des chiffres). Elle n'a un corps (Bete) que lorsqu'on est assez près pour la voir.

const CALQUE_PETITES := 8               # les poules ne nous bloquent pas le passage, mais on peut les viser
const PORTE_DU_POULAILLER := Vector3(0, 0, 1.55)
const MAXI := 60                        # au-delà, la ferme est pleine : plus de naissances
const COUVEE := 5.0 * 60.0              # pour qu'un œuf éclose sous une poule
const NIDS := ["nichoir", "poulailler"]
const RETOUR := 22.0 * 60.0             # une place vide dans un troupeau se remplit après ce temps

## Un groupe sauvage. Ses membres sont toujours les mêmes (ils viennent d'une graine) ; on retient seulement ce qui a changé.
class Troupeau:
	var numero := 0
	var espece := ""
	var centre := Vector3.ZERO
	var combien := 4
	var graine := 0
	var partis := {}                    # membre → heure où un autre prend sa place
	var confiances := {}                # membre → confiance déjà gagnée
	var vu := false                     # on l'a croisé : il est sur la carte
	var eveil := false

var partie: Partie
var troupeaux: Array[Troupeau] = []
var animaux: Array[Animal] = []         # les nôtres, et les sauvages tout près
var enclos: Array[Enclos] = []
var oeufs := {}                         # œuf fécondé → {"g": gènes, "t": secondes déjà couvées}
var piste: Array[Vector3] = []          # par où le joueur est passé : ceux qui suivent prennent le même chemin
var immobile := 0.0

var _prochain_numero := 1
var _prochain_oeuf := 1
var _seconde := 0.0
var _regarde := 0.0
var _troupe := 0.0
var _famille := 0.0
var _recherche: Enclos.Recherche = null
var _a_chercher: Array[Vector3] = []
var _enclos_neufs: Array[Enclos] = []
var _perimes := 2.0                     # secondes avant de retrouver les enclos (-1 : rien n'a changé)
var _pieces := 0
var _couves := 0.0


func _ready() -> void:
	name = "Betes"
	seme_les_troupeaux()


## Charge tout d'avance, pendant l'écran de chargement : pas de saccade devant la première vache.
static func prepare() -> void:
	for n: String in ["vache", "taureau", "veau", "poule", "coq", "poussin"]:
		Peaux.gestes(n)
		Peaux.modele(n).free()


# ---------------------------------------------------------------- les troupeaux sauvages
func seme_les_troupeaux() -> void:
	if Carte.hauteurs.is_empty():
		return
	var h := RandomNumberGenerator.new()
	h.seed = 4242
	for genre: Array in [["vache", 15, 130.0], ["poule", 26, 75.0]]:
		var faits := 0
		for essai in 30000:
			if faits >= genre[1]:
				break
			var x := h.randf_range(-1150, 1150)
			var z := h.randf_range(-1150, 1150)
			if faits < 2:                                  # un groupe de chaque pas trop loin de l'arrivée
				var angle := h.randf() * TAU
				var d := h.randf_range(75, 210) if genre[0] == "vache" else h.randf_range(38, 120)
				x = Carte.arrivee.x + cos(angle) * d
				z = Carte.arrivee.z + sin(angle) * d
			if not (BleSauvage.convient(x, z) if genre[0] == "vache" else convient_aux_poules(x, z)):
				continue
			var ici := Vector3(x, Carte.hauteur(x, z), z)
			if troupeaux.any(func(t: Troupeau) -> bool: return t.espece == genre[0] and t.centre.distance_to(ici) < genre[2] or t.centre.distance_to(ici) < 30.0):
				continue
			var t := Troupeau.new()
			t.numero = troupeaux.size()
			t.espece = genre[0]
			t.centre = ici
			t.combien = h.randi_range(3, 6) if genre[0] == "vache" else h.randi_range(4, 7)
			t.graine = h.randi()
			troupeaux.append(t)
			faits += 1


## Une lisière ou une clairière : un peu d'arbres, pas trop de pente, au sec.
static func convient_aux_poules(x: float, z: float) -> bool:
	for d: Vector2 in [Vector2.ZERO, Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
		var y := Carte.hauteur(x + d.x, z + d.y)
		if y < 3.0 or Carte.eau(x + d.x, z + d.y) > y - 0.3 or Carte.normale(x + d.x, z + d.y).y < 0.94 or Carte.neige(x + d.x, z + d.y) > 0.05 or Carte.sable(x + d.x, z + d.y) > 0.4:
			return false
	return Carte.sous_les_arbres(x, z) > 0.10 or Carte.sous_bois(x, z) > 0.15


## On arrive près d'un troupeau : ses bêtes se mettent à vivre. On s'éloigne : on les oublie.
func eveille(t: Troupeau) -> void:
	t.eveil = true
	for i in t.combien:
		if t.partis.has(i):
			if t.partis[i] > Partie.temps:
				continue
			t.partis.erase(i)
		var h := RandomNumberGenerator.new()
		h.seed = hash([t.graine, i, t.confiances.get(-1 - i, 0)])
		var a := Animal.new()
		a.numero = -1000 * (t.numero + 1) - i
		a.espece = t.espece
		a.troupeau = t.numero
		a.sexe = "m" if i == 0 and (t.espece == "poule" or t.combien > 3) else "f"
		a.age = 1.0 if i < 3 or h.randf() > 0.34 else h.randf_range(0.05, 0.6)
		if a.petit():
			a.sexe = "f" if h.randf() < 0.6 else "m"
		a.genes = Especes.genes(t.espece, h)
		if t.espece == "vache" and i > 0 and h.randf() < 0.55:      # dans un troupeau, on se ressemble
			var premier := RandomNumberGenerator.new()
			premier.seed = hash([t.graine, 1, 0])
			a.genes = Especes.genes(t.espece, h, Especes.genes(t.espece, premier).race)
		a.vie = a.vie_max()
		a.confiance = t.confiances.get(i, 0.0)
		for essai in 8:
			var angle := h.randf() * TAU
			var d := sqrt(h.randf()) * (13.0 if t.espece == "vache" else 6.0)
			a.place = t.centre + Vector3(cos(angle), 0, sin(angle)) * d
			if praticable(a.place, null):
				break
		a.place.y = Carte.hauteur(a.place.x, a.place.z)
		a.lacet = h.randf() * TAU
		animaux.append(a)


func oublie(t: Troupeau) -> void:
	t.eveil = false
	for a in animaux.duplicate():
		if a.troupeau == t.numero and not a.a_nous:
			if a.confiance > 0.02:
				t.confiances[-a.numero - 1000 * (t.numero + 1)] = a.confiance
			if a.bete:
				a.bete.queue_free()
			animaux.erase(a)


## Cette place du troupeau est libre : un autre viendra plus tard.
func quitte_le_troupeau(a: Animal) -> void:
	if a.troupeau < 0:
		return
	var t := troupeaux[a.troupeau]
	var i := -a.numero - 1000 * (t.numero + 1)
	t.partis[i] = Partie.temps + RETOUR * randf_range(0.8, 1.4)
	t.confiances.erase(i)
	t.confiances[-1 - i] = t.confiances.get(-1 - i, 0) + 1          # le suivant sera différent
	a.troupeau = -1


func centre_de(a: Animal) -> Vector3:
	return troupeaux[a.troupeau].centre if a.troupeau >= 0 and not a.a_nous else Vector3.INF


# ---------------------------------------------------------------- à chaque image
func _process(delta: float) -> void:
	if partie == null or partie.joueur == null:
		return
	var ici := partie.joueur.global_position
	suis_la_piste(ici, delta)
	_troupe -= delta
	if _troupe <= 0.0:
		_troupe = 0.6
		for t in troupeaux:
			var d := Vector2(t.centre.x - ici.x, t.centre.z - ici.z).length()
			if not t.eveil and d < 190.0:
				eveille(t)
			elif t.eveil and d > 260.0:
				oublie(t)
			if not t.vu and d < 60.0:
				t.vu = true
	_regarde -= delta
	if _regarde <= 0.0:
		_regarde = 0.10
		donne_les_corps(ici)
	_seconde += delta
	if _seconde >= 1.0:
		vis(_seconde)
		_seconde = 0.0
	cherche_les_enclos(delta)


## Les bêtes proches ont un corps, les autres non. Une seule à la fois : ça ne saccade pas.
func donne_les_corps(ici: Vector3) -> void:
	var un := false
	for a in animaux:
		if a.en_caisse or a.morte and a.bete == null:
			continue
		var d := Vector2(a.place.x - ici.x, a.place.z - ici.z).length()
		var vue: float = a.fiche().vue
		if a.bete == null:
			if d < vue and not un and not rentrees.has(a):
				un = true
				a.bete = Bete.cree(a, self)
				add_child(a.bete)
		else:
			a.place = a.bete.global_position
			a.lacet = a.bete.cap
			if d > vue + 15.0 and not a.morte:
				a.bete.queue_free()
				a.bete = null


func loin_de(p: Vector3) -> float:
	return p.distance_to(partie.joueur.global_position)


func suis_la_piste(ici: Vector3, delta: float) -> void:
	var v := partie.joueur.velocity
	immobile = immobile + delta if Vector2(v.x, v.z).length() < 0.35 else 0.0
	if piste.is_empty() or piste[-1].distance_to(ici) > 1.1:
		if not piste.is_empty() and piste[-1].distance_to(ici) > 14.0:          # un saut : lit, téléportation
			piste.clear()
		piste.append(ici)
		if piste.size() > 90:
			piste.pop_front()


## 0 : il court ou il vole, 1 : il marche, 2 : il est accroupi.
func bruit() -> int:
	var j := partie.joueur
	if j.baisse and not j.en_glissade:
		return 2
	return 0 if j.velocity.length() > 5.6 or j.vol else 1


## Peut-elle aller là ? Pas dans l'eau profonde, pas dans le vide, et pas hors de son enclos.
func praticable(p: Vector3, b: Bete) -> bool:
	if Carte.hauteurs.is_empty():
		return b == null or b.a.enclos == null or b.a.ordre == "suis" or b.a.enclos.contient(p)
	var h := Carte.hauteur(p.x, p.z)
	var petite := b != null and b.a.espece == "poule"
	if Carte.eau(p.x, p.z) > h + (0.12 if petite else 0.40):
		return false
	if Carte.normale(p.x, p.z).y < 0.78 or Carte.bouche(p.x, p.z):
		return false
	return b == null or not b.a.a_nous or b.a.enclos == null or b.a.ordre == "suis" or b.a.enclos.contient(p) or not b.a.enclos.contient(b.global_position)


func pieces_pres(p: Vector3) -> bool:
	for g in partie.batiments.groupes:
		if g.base.origin.distance_squared_to(p) < 2500.0:
			return true
	return false


# ---------------------------------------------------------------- suivre le joueur
func rang(a: Animal) -> int:
	var n := 0
	for b in animaux:
		if b == a:
			return n
		if b.a_nous and b.ordre == "suis" and b.bete != null:
			n += 1
	return n


## Tout droit si rien ne gêne, sinon par là où il est passé.
func chemin_vers_le_joueur(b: Bete) -> Vector3:
	var j := partie.joueur.global_position
	var ici := b.global_position
	if ici.distance_to(j) < 16.0:
		var q := PhysicsRayQueryParameters3D.create(ici + Vector3.UP * (0.6 if b.a.espece == "vache" else 0.2), j + Vector3.UP * 0.7, 1, [b.get_rid(), partie.joueur.get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return j
	var pres := 0
	var mieux := INF
	for i in range(piste.size() - 1, -1, -1):
		var d := piste[i].distance_squared_to(ici)
		if d < mieux:
			mieux = d
			pres = i
	return piste[mini(pres + 2, piste.size() - 1)] if not piste.is_empty() else j


## Trop loin ou coincée : si on ne la voit pas, elle nous rattrape.
func rejoins(b: Bete) -> bool:
	if b._visible or piste.size() < 14 or partie.joueur.vol:
		return false
	var p := piste[piste.size() - 13]
	if p.distance_to(partie.joueur.global_position) < 7.0 or Carte.eau(p.x, p.z) > Carte.hauteur(p.x, p.z) + 0.3:
		return false
	b.global_position = p
	b.global_position.y = b.sol_ici()
	b.but = Vector3.INF
	return true


func alerte(b: Bete, de: Vector3) -> void:
	for a in animaux:
		if a.bete != null and a.bete != b and not a.a_nous and a.troupeau == b.a.troupeau and a.endormie <= 0.0 and a.confiance < 0.5 and a.bete.global_position.distance_to(b.global_position) < (16.0 if a.espece == "vache" else 7.0):
			a.bete._menace = de


func par_numero(n: int) -> Animal:
	for a in animaux:
		if a.numero == n:
			return a
	return null


func a_nous() -> Array[Animal]:
	return animaux.filter(func(a: Animal) -> bool: return a.a_nous and not a.morte)


# ---------------------------------------------------------------- le temps qui passe
## s : secondes. Chaque seconde quand on joue, d'un coup quand on a dormi.
func vis(s: float) -> void:
	_famille -= s
	_couves -= s
	for a in animaux.duplicate():
		if a.morte:
			a.repos -= s
			if a.repos <= 0.0:
				disparait(a)
			continue
		if a.en_caisse:
			continue
		if a.endormie > 0.0:
			a.endormie = maxf(a.endormie - s, 0.0)
		a.bete_calme = maxf(a.bete_calme - s, 0.0)
		a.vie = minf(a.vie + (0.6 if a.faim > 30.0 or not a.a_nous else 0.1) * s, a.vie_max())
		if a.a_nous:
			vis_une(a, s)
		elif a.confiance > 0.0 and a.confiance < 1.0 and a.endormie <= 0.0 and loin_de(a.place) > 25.0:
			a.confiance = maxf(a.confiance - 0.0004 * s, 0.0)
	couvent(s)
	if _famille <= 0.0:
		_famille = 5.0
		marie()


func vis_une(a: Animal, s: float) -> void:
	var f := a.fiche()
	var adulte := not a.petit()
	var dehors := not rentrees.has(a)
	a.faim = maxf(a.faim - 100.0 / f.faim * s, 0.0)
	a.soif = maxf(a.soif - 100.0 / f.soif * s, 0.0)
	# L'herbe et les vers : avec assez de place, elle ne meurt jamais de faim.
	var large := a.enclos == null or a.enclos.aire() > a.enclos.besoin() * 2.2
	if dehors and large and a.faim < 48.0:
		a.faim = minf(a.faim + 100.0 / f.faim * s * 1.6, 48.0)
	if a.enclos == null and a.soif < 40.0:
		a.soif = 40.0
	if a.bete == null or s > 4.0 or a.petit():              # on ne la voit pas : elle se sert toute seule
		var fois := clampi(ceili(s / 60.0), 1, 20)
		for i in fois:
			if a.faim < 55.0:
				var m := mangeoire_de(a)
				if m == null or not croque(a, m):
					break
		for i in fois:
			if a.soif < 55.0:
				var m := abreuvoir_de(a)
				if m == null or not avale(a, m):
					break
	if a.petit() and a.mere > 0 and a.espece == "vache":      # il tète sa mère
		var mere := par_numero(a.mere)
		if mere != null and not mere.morte and mere.place.distance_to(a.place) < 30.0:
			a.faim = maxf(a.faim, 55.0)
			a.soif = maxf(a.soif, 55.0)

	var bien := 0.22 + 0.24 * smoothstep(8.0, 45.0, a.faim) + 0.20 * smoothstep(8.0, 45.0, a.soif) + 0.10 * a.attache
	bien += 0.10 if a.enclos == null or not a.enclos.serre else -0.15
	bien += 0.08 if seule(a) == false else 0.0
	bien += 0.14 if a.calin > 0.0 else 0.0
	a.joie = move_toward(a.joie, clampf(bien, 0.0, 1.0), 0.004 * s)
	a.calin = maxf(a.calin - s, 0.0)
	a.repos = maxf(a.repos - s, 0.0)
	a.vele = maxf(a.vele - s, 0.0)
	if a.couve != null and not is_instance_valid(a.couve):       # on a enlevé son nid pendant qu'elle couvait
		a.couve = null
	var entrain := (0.45 + 0.75 * a.joie) * a.production()

	if adulte and a.sexe == "f" and a.va_bien():
		if a.espece == "vache":
			a.lait = minf(a.lait + s / f.lait * entrain * (1.6 if a.vele > 0.0 else 1.0), 1.0)
		elif a.couve == null:
			a.oeuf += s / f.ponte * entrain
			while a.oeuf >= 1.0 and (a.bete == null or s > 30.0 or a.ordre == "suis" and a.oeuf > 1.4):
				pond(a, nid_libre(a))
	if a.porte > 0.0:
		a.porte -= s * (1.0 if a.faim > 10.0 else 0.5)
		if a.porte <= 0.0:
			a.porte = -1.0
			nait(a.espece, Especes.melange(a.espece, a.genes, a.pere, hasard()), a.place + Vector3(randf_range(-1, 1), 0, randf_range(1.0, 1.6)), a)
			a.vele = 30.0 * 60.0
			a.repos = f.repos
			a.lait = maxf(a.lait, 0.6)
	if a.petit() and a.faim > 8.0:
		a.age = minf(a.age + s / f.grandit * (1.15 if a.attache > 0.5 else 1.0), 1.0)
		if a.age >= 1.0:
			a.vie = a.vie_max()
			partie.tableau.dit("%s est adulte maintenant" % a.s_appelle())
			if a.bete:
				a.bete.habille()


static func hasard() -> RandomNumberGenerator:
	var h := RandomNumberGenerator.new()
	h.randomize()
	return h


func seule(a: Animal) -> bool:
	return not animaux.any(func(b: Animal) -> bool: return b != a and b.a_nous and b.espece == a.espece and not b.en_caisse and b.place.distance_to(a.place) < 25.0)


## On a dormi, ou le temps a sauté : tout avance d'un coup, minute par minute.
func avance(secondes: float) -> void:
	while secondes > 0.0:
		var s := minf(secondes, 60.0)
		vis(s)
		secondes -= s


# ---------------------------------------------------------------- manger et boire
func mangeoire_de(a: Animal) -> Piece:
	return la_plus_proche(a, "mangeoire", func(p: Piece) -> bool: return p.sac.cases.any(func(c: Variant) -> bool: return c != null and a.fiche().mange.has(c.quoi)))


func abreuvoir_de(a: Animal) -> Piece:
	return la_plus_proche(a, "abreuvoir", func(p: Piece) -> bool: return p.eau > 1.5)


func poulailler_de(a: Animal) -> Piece:
	return la_plus_proche(a, "poulailler", func(p: Piece) -> bool: return rentrees.values().count(p) < 12)


## La plus proche de ces pièces : dans son enclos, ou à moins de 16 m si elle est libre.
func la_plus_proche(a: Animal, quoi: String, bonne: Callable) -> Piece:
	if _ratees.has([a.numero, quoi]) and _ratees[[a.numero, quoi]] > Partie.temps:
		return null
	var mieux: Piece = null
	var d := 16.0 if a.enclos == null else 60.0
	for p in partie.batiments.libres:
		if p.quoi != quoi:
			continue
		var e := p.global_position.distance_to(a.place)
		if e < d and (a.enclos == null or a.enclos.contient(p.global_position) or a.enclos.contient(p.global_transform * Vector3(0, 0, 0.9))) and bonne.call(p):
			d = e
			mieux = p
	return mieux

var _ratees := {}                       # elle n'a pas réussi à y aller : elle réessaiera plus tard

func n_y_arrive_pas(a: Animal) -> void:
	for quoi: String in ["mangeoire", "abreuvoir", "poulailler"]:
		_ratees[[a.numero, quoi]] = Partie.temps + 20.0


## Où se mettre pour manger : une vache devant, la tête au-dessus ; une poule directement dedans.
func place_a_table(p: Piece, b: Bete) -> Vector3:
	var x := randf_range(-0.55, 0.55)
	var t := p.global_transform
	if b.a.espece == "poule":
		return t * Vector3(x, 0, randf_range(-0.05, 0.05))
	var cote := 1.0 if (t.affine_inverse() * b.global_position).z > 0.0 else -1.0
	for c: float in [cote, -cote]:
		var ou := t * Vector3(x * 0.6, 0, c * 1.60 * b.a.taille())
		if praticable(ou, b):
			return ou
	return t * Vector3(0, 0, cote * 1.60 * b.a.taille())


## Une bouchée dans la mangeoire. Rend faux quand elle n'a plus faim ou qu'il n'y a plus rien.
func croque(a: Animal, p: Piece) -> bool:
	if a.faim > 94.0:
		return false
	var choix := ""
	for c in p.sac.cases:
		if c != null and a.fiche().mange.has(c.quoi) and (choix == "" or a.fiche().mange[c.quoi][0] > a.fiche().mange[choix][0]):
			choix = c.quoi
	if choix == "":
		return false
	p.sac.retire(choix, 1)
	a.faim = minf(a.faim + a.fiche().mange[choix][0], 100.0)
	p.montre_la_mangeoire()
	return true


func avale(a: Animal, p: Piece) -> bool:
	if a.soif > 94.0 or p.eau < 1.5:
		return false
	var besoin := 7.0 if a.espece == "vache" else 1.2
	p.eau = maxf(p.eau - besoin, 0.0)
	a.soif = minf(a.soif + 34.0, 100.0)
	p.montre_l_eau()
	return true


## Ce qu'elle préfère dans notre sac ("" : rien pour elle).
func a_a_manger(a: Animal) -> String:
	var mieux := ""
	for c in partie.inventaire.sac.cases:
		if c != null and a.fiche().mange.has(c.quoi) and a.fiche().mange[c.quoi][1] > (a.fiche().mange[mieux][1] if mieux != "" else 0.03):
			if c.quoi == "lait" and not a.petit():
				continue
			mieux = c.quoi
	return mieux


# ---------------------------------------------------------------- les œufs et les nids
func nid_libre(a: Animal) -> Piece:
	for quoi: String in NIDS:
		var p := la_plus_proche(a, quoi, func(q: Piece) -> bool: return q.sac.a_de_la_place("oeuf"))
		if p != null:
			return p
	return null


func coq_de(a: Animal) -> Animal:
	for b in animaux:
		if b.a_nous and not b.en_caisse and not b.morte and b.espece == "poule" and b.sexe == "m" and not b.petit() and b.peut_reproduire and (a.enclos != null and b.enclos == a.enclos or b.place.distance_to(a.place) < 14.0):
			return b
	return null


func pond(a: Animal, nid: Piece) -> void:
	a.oeuf = maxf(a.oeuf - 1.0, 0.0)
	var quoi := "oeuf"
	var n := -1
	var coq := coq_de(a)
	if coq != null and a.peut_reproduire and a.joie > 0.45 and a_nous().size() < MAXI and randf() < 0.45:
		quoi = "oeuf_feconde"
		n = _prochain_oeuf
		_prochain_oeuf += 1
		oeufs[n] = {"g": Especes.melange("poule", a.genes, coq.genes, hasard()), "t": 0.0, "mere": a.numero}
	if nid != null and is_instance_valid(nid) and nid.sac.ajoute(quoi, 1, n) == 0:
		nid.montre_les_oeufs()
		return
	if a.bete == null and loin_de(a.place) > 60.0 and randf() < 0.5:
		oeufs.erase(n)
		return
	partie.pose_un_sac([{"quoi": quoi, "combien": 1, "etat": n} if n >= 0 else {"quoi": quoi, "combien": 1}], a.place + Vector3.UP * 0.05)


## Les œufs fécondés : sous une poule, ou dans une couveuse.
func couvent(s: float) -> void:
	for p in partie.batiments.libres:
		if not p.quoi in NIDS and p.quoi != "couveuse":
			continue
		var l := []
		for i in p.sac.cases.size():
			if p.sac.cases[i] != null and p.sac.cases[i].quoi == "oeuf_feconde":
				l.append(i)
		var mere: Animal = null
		for a in animaux:
			if a.couve == p:
				mere = a
		if l.is_empty():
			if mere != null:
				ne_couve_plus(mere)
			continue
		if p.quoi in NIDS and mere == null:
			mere = qui_couve(p)
			if mere == null:
				continue
			mere.couve = p
		for i: int in l:
			var o: Dictionary = oeufs.get(p.sac.cases[i].get("etat", -1), {})
			if o.is_empty():
				o = {"g": Especes.genes("poule", hasard()), "t": 0.0, "mere": 0}
				oeufs[p.sac.cases[i].get("etat", -1)] = o
			o.t += s * (1.35 if p.quoi == "couveuse" else 1.0)
			if o.t >= COUVEE:
				oeufs.erase(p.sac.cases[i].get("etat", -1))
				p.sac.enleve_de(i)
				p.montre_les_oeufs()
				nait("poule", o.g, p.global_transform * Vector3(randf_range(-0.2, 0.2), 0, 0.75 if p.quoi != "poulailler" else 1.7), par_numero(o.get("mere", 0)))
				break


## E sur un nid : on prend les œufs à manger ; ceux qui vont éclore restent.
func ramasse_les_oeufs(p: Piece) -> bool:
	var n := p.sac.combien_de("oeuf")
	if n <= 0:
		return false
	p.sac.retire("oeuf", n)
	partie.joueur.get_node("Vue").frappe.geste("cueille")
	Sons.joue(self, "oeuf", p.global_position + Vector3.UP * 0.4)
	partie.gagne("oeuf", n, p.global_position + Vector3.UP * 0.5, Vector3.UP, false, true)
	partie.a_fait("ramasser_oeuf", n)
	return true


func nid_en_mots(p: Piece) -> String:
	var mots: Array[String] = []
	var n := p.sac.combien_de("oeuf")
	if n > 0:
		mots.append("%d œuf%s" % [n, "s" if n > 1 else ""])
	for c in p.sac.cases:
		if c != null and c.quoi == "oeuf_feconde":
			var o: Dictionary = oeufs.get(c.get("etat", -1), {"t": 0.0})
			var couve: bool = p.quoi == "couveuse" or animaux.any(func(a: Animal) -> bool: return a.couve == p)
			mots.append("un poussin dans %d min" % ceili((COUVEE - o.t) / 60.0 / (1.35 if p.quoi == "couveuse" else 1.0)) if couve else "un œuf fécondé attend une poule")
	return ("vide" if p.quoi != "couveuse" else "mets-y des œufs fécondés") if mots.is_empty() else "  ·  ".join(mots.slice(0, 3))


func qui_couve(p: Piece) -> Animal:
	for a in animaux:
		if a.a_nous and a.espece == "poule" and a.sexe == "f" and not a.petit() and not a.en_caisse and a.couve == null and a.ordre == "libre" and a.joie > 0.35 and a.place.distance_to(p.global_position) < 22.0 and (a.enclos == null or a.enclos.contient(p.global_transform * Vector3(0, 0, 0.9))):
			return a
	return null


func ne_couve_plus(a: Animal) -> void:
	a.couve = null
	if a.bete != null:
		a.bete.leve_toi()
		a.bete.plus_rien()
	rentrees.erase(a)


# ---------------------------------------------------------------- les petits
## De temps en temps : deux adultes heureux, dans le même enclos.
func marie() -> void:
	var miens := a_nous()
	if miens.size() >= MAXI:
		return
	for a in miens:
		if a.espece != "vache" or not pret_pour_un_petit(a) or a.sexe != "f" or a.porte >= 0.0:
			continue
		for b in miens:
			if b.espece != "vache" or b.sexe != "m" or not pret_pour_un_petit(b) or not (a.enclos != null and a.enclos == b.enclos or a.place.distance_to(b.place) < 12.0):
				continue
			if a.enclos != null and a.enclos.serre:
				continue
			a.porte = a.fiche().porte
			a.pere = b.genes
			b.repos = 90.0
			for c: Animal in [a, b]:
				if c.bete != null:
					c.bete.leve_toi()
					c.bete.etat = "parade"
					c.bete.but = Vector3.INF
					c.bete.reste = 4.0
					coeurs(c)
			if a.bete != null and b.bete != null:
				var vers := a.place - b.place
				b.bete.va(a.place - vers.normalized() * 2.0, "marche", 1.2)
			partie.tableau.dit("%s attend un petit" % a.s_appelle())
			break


func pret_pour_un_petit(a: Animal) -> bool:
	return not a.petit() and not a.en_caisse and a.peut_reproduire and a.repos <= 0.0 and a.joie > 0.50 and a.faim > 30.0 and a.soif > 30.0 and a.endormie <= 0.0


## Pourquoi elle n'a pas de petit en ce moment, pour la fiche.
func pourquoi_pas(a: Animal) -> String:
	if a.petit():
		return ""
	if not a.peut_reproduire:
		return "Tu lui as dit de ne pas avoir de petits"
	if a.porte >= 0.0:
		return "Attend un petit : encore %d min" % ceili(a.porte / 60.0)
	if a_nous().size() >= MAXI:
		return "Ta ferme est pleine (%d bêtes)" % MAXI
	if a.repos > 0.0:
		return "Se repose avant un autre petit : %d min" % ceili(a.repos / 60.0)
	if a.joie <= 0.50:
		return "Pas assez heureuse pour avoir un petit" if a.sexe == "f" else "Pas assez heureux pour avoir un petit"
	if a.enclos != null and a.enclos.serre:
		return "Pas assez de place pour un petit de plus"
	var autre := animaux.any(func(b: Animal) -> bool: return b.a_nous and b.espece == a.espece and b.sexe != a.sexe and not b.petit() and not b.en_caisse and (a.enclos != null and b.enclos == a.enclos or b.place.distance_to(a.place) < 13.0))
	if not autre:
		return "Il lui faut %s dans le même enclos" % {"vachef": "un taureau", "vachem": "une vache", "poulef": "un coq", "poulem": "une poule"}[a.espece + a.sexe]
	return "Pond des œufs fécondés : laisse-les au nid" if a.espece == "poule" and a.sexe == "f" else "Prête à avoir un petit" if a.sexe == "f" else "Prêt à avoir des petits"


func nait(espece: String, genes: Dictionary, ou: Vector3, mere: Animal) -> Animal:
	var a := Animal.new()
	a.numero = nouveau_numero()
	a.espece = espece
	a.sexe = "f" if randf() < (0.56 if espece == "vache" else 0.72) else "m"
	a.genes = genes
	a.age = 0.0
	a.a_nous = true
	a.confiance = 1.0
	a.nom = un_nom(a)
	a.place = Vector3(ou.x, Carte.hauteur(ou.x, ou.z) if not Carte.hauteurs.is_empty() else ou.y, ou.z)
	a.faim = 80.0
	a.soif = 80.0
	a.joie = 0.75
	a.mere = mere.numero if mere != null else 0
	if mere != null:
		a.enclos = mere.enclos
		if a.enclos != null:
			a.enclos.betes.append(a)
	a.vie = a.vie_max()
	a.repos = a.fiche().repos * 0.5
	animaux.append(a)
	_perimes = 0.5
	partie.a_fait("naissance")
	partie.tableau.annonce("%s est né%s !" % [a.nom, "e" if a.sexe == "f" else ""], "Un petit %s%s  ·  E : t'en occuper, il s'attachera à toi" % [a.genre().to_lower(), " doré, comme on n'en voit jamais" if a.genes.or else ""], true)
	if loin_de(a.place) < 40.0:
		Sons.joue(self, "veau" if espece == "vache" else "piou", a.place + Vector3.UP * 0.4, 0.0, 1.05, 9.0)
	return a


func nouveau_numero() -> int:
	_prochain_numero += 1
	return _prochain_numero - 1


func un_nom(a: Animal) -> String:
	var l: Array = a.fiche().petits_noms[a.sexe].duplicate()
	for b in animaux:
		l.erase(b.nom)
	return l.pick_random() if not l.is_empty() else "%s %d" % [a.genre(), a.numero]


# ---------------------------------------------------------------- les enclos
## Une clôture ou un mur a bougé : on recommence.
func clotures_changees() -> void:
	_perimes = 0.7


func cherche_les_enclos(delta: float) -> void:
	if _recherche != null:
		_recherche.avance(500)
		if _recherche.fini:
			if _recherche.ferme and _recherche.vus.size() >= 8:
				var e := Enclos.new()
				e.cases = _recherche.vus
				_enclos_neufs.append(e)
			_recherche = null
		return
	while not _a_chercher.is_empty():
		var p: Vector3 = _a_chercher.pop_back()
		if _enclos_neufs.any(func(e: Enclos) -> bool: return e.contient(p)):
			continue
		_recherche = Enclos.Recherche.new(p, partie.batiments)
		return
	if _en_cours:
		_en_cours = false
		enclos = _enclos_neufs
		_enclos_neufs = []
		range_les_betes()
	if _perimes > 0.0:
		_perimes -= delta
		if _perimes <= 0.0:
			_en_cours = true
			_enclos_neufs = []
			for a in a_nous():
				if not a.en_caisse:
					_a_chercher.append(a.place)
			for p in partie.batiments.libres:
				if p.quoi in ["mangeoire", "abreuvoir"]:
					_a_chercher.append(p.global_position)

var _en_cours := false


## Qui vit dans quel enclos, et y a-t-il assez de place ?
func range_les_betes() -> void:
	for a in a_nous():
		if a.en_caisse:
			continue
		a.enclos = null
		for e in enclos:
			if e.contient(a.place):
				a.enclos = e
				e.betes.append(a)
				break
	for e in enclos:
		e.serre = e.besoin() > e.aire() * 1.02


## Une bête a changé d'enclos en nous suivant.
func change_d_enclos(a: Animal) -> void:
	if a.enclos != null:
		a.enclos.betes.erase(a)
		a.enclos.serre = a.enclos.besoin() > a.enclos.aire() * 1.02
	a.enclos = null
	for e in enclos:
		if e.contient(a.place):
			a.enclos = e
			e.betes.append(a)
			e.serre = e.besoin() > e.aire() * 1.02
			return
	_perimes = 0.4


# ---------------------------------------------------------------- le poulailler, la nuit
var rentrees := {}                      # poule → le poulailler où elle dort

func rentre(b: Bete) -> void:
	var p := b._piece
	if not is_instance_valid(p):
		b.plus_rien()
		return
	var a := b.a
	rentrees[a] = p
	a.place = p.global_transform * PORTE_DU_POULAILLER
	b.queue_free()
	a.bete = null
	var pond_ := a.oeuf >= 1.0 and a.sexe == "f" and not a.petit()
	get_tree().create_timer(6.0 if pond_ or a.couve != null else 1.0, false).timeout.connect(func() -> void:
		if pond_ and is_instance_valid(p) and a.oeuf >= 1.0:
			pond(a, p)
			if loin_de(a.place) < 25.0:
				Sons.joue(self, "caquete", a.place + Vector3.UP * 0.6, 0.0, 1.0, 7.0)
		sortent())


## Au matin, ou l'œuf pondu, elles ressortent.
func sortent() -> void:
	var nuit := Journee.heure > 20.1 or Journee.heure < 5.3
	for a: Animal in rentrees.keys():
		if not is_instance_valid(rentrees[a]) or not nuit and (a.couve == null or a.couve != rentrees[a]):
			rentrees.erase(a)


# ---------------------------------------------------------------- s'approcher, nourrir, apprivoiser
## Ce qui s'affiche quand on la regarde : [ce que fait E, la deuxième ligne].
func texte(b: Bete) -> Array:
	var a := b.a
	if a.morte:
		return ["Récupérer" if a.repos > 1.0 else "", ""]
	if a.a_nous:
		if partie.inventaire.outil() == "seau" and a.espece == "vache" and a.sexe == "f" and not a.petit():
			return ["Traire %s" % a.s_appelle(), "%d %% de lait" % int(a.lait * 100.0) if a.va_bien() else a.plainte()]
		var mot := a.plainte()
		return ["S'occuper de %s" % a.s_appelle(), mot if mot != "" else "Attend un petit" if a.porte >= 0.0 else "%d %% grandi" % int(a.age * 100.0) if a.petit() else a.humeur()]
	var quoi := a_a_manger(a)
	var part := "confiance : %d %%" % int(a.confiance * 100.0)
	if a.endormie > 0.0:
		return ["Nourrir : %s" % Objets.nom(quoi).to_lower() if quoi != "" else a.s_appelle() + " endormie" if a.sexe == "f" else a.s_appelle() + " endormi", part + "  ·  dort encore %d s" % int(a.endormie) if quoi != "" else "aime " + a.fiche().prefere]
	if b._mache > 0.0:
		return [a.s_appelle(), part + "  ·  attends, %s mâche" % ("elle" if a.sexe == "f" else "il")]
	return ["Donner : %s" % Objets.nom(quoi).to_lower() if quoi != "" else a.s_appelle(), part if quoi != "" else "aime " + a.fiche().prefere]


func agit(b: Bete) -> void:
	var a := b.a
	if a.morte:
		recupere(a)
	elif a.a_nous:
		if partie.inventaire.outil() == "seau" and a.espece == "vache" and a.sexe == "f" and not a.petit():
			trait_(a)
		else:
			partie.fenetre.ouvre_une_bete(a)
	else:
		var quoi := a_a_manger(a)
		if quoi == "":
			partie.tableau.dit("%s aime %s" % [a.genre(), a.fiche().prefere])
		elif b._mache <= 0.0:
			nourris(a, quoi)


## Siffler ses bêtes, comme dans ARK. ordre : "suis" ou "reste" ; toutes : sinon, seulement celle qu'on regarde.
func siffle(ordre: String, toutes: bool) -> void:
	var l: Array[Animal] = []
	if toutes:
		for a in a_nous():
			if not a.morte and not a.en_caisse and loin_de(a.place) < 70.0:
				l.append(a)
	else:
		var vue: Vue = partie.joueur.get_node("Vue")
		var yeux := vue.camera.global_position
		var sens := -vue.camera.global_basis.z
		var mieux := 0.16
		for a in a_nous():
			if a.bete == null or a.morte:
				continue
			var vers := a.bete.global_position + Vector3.UP * 0.7 * a.taille() - yeux
			if vers.length() < 45.0 and vers.normalized().distance_to(sens) < mieux + 0.8 * a.taille() / maxf(vers.length(), 1.0):
				mieux = vers.normalized().distance_to(sens)
				l = [a]
	if l.is_empty():
		partie.tableau.dit("Aucune de tes bêtes n'est assez près" if toutes else "Regarde une de tes bêtes")
		return
	for a in l:
		a.ordre = ordre
		if a.bete != null:
			a.bete.leve_toi()
			a.bete.plus_rien()
	if l[0].bete != null:
		l[0].bete.crie(0.0)
	var qui := l[0].nom if l.size() == 1 else "Tes %d bêtes" % l.size()
	partie.tableau.dit(("%s te suit" if l.size() == 1 else "%s te suivent") % qui if ordre == "suis" else ("%s reste là" if l.size() == 1 else "%s restent là") % qui)


## Lui donner à manger dans la main.
func nourris(a: Animal, quoi: String) -> void:
	if not partie.inventaire.retire(quoi, 1):
		return
	var vue: Vue = partie.joueur.get_node("Vue")
	vue.frappe.geste("cueille")
	var b := a.bete
	var bon: Array = a.fiche().mange[quoi]
	a.faim = minf(a.faim + bon[0], 100.0)
	if b != null:
		Sons.joue(self, "arrache" if a.espece == "vache" else "cot", b.global_position + Vector3.UP * 0.5, 0.0, 1.0, 5.0)
	if a.a_nous:
		a.joie = minf(a.joie + 0.03, 1.0)
		partie.avis.dit(quoi, "donné")
		return
	var dort := a.endormie > 0.0
	a.confiance += bon[1] * (1.35 if dort else 1.0) * (1.15 if bruit() == 2 else 1.0) * (0.6 if a.genes.or else 1.0)
	a.bete_calme = 25.0
	if b != null:
		b._mache = 2.2 if dort or a.espece == "poule" else 3.6
		b._alerte = 0.0
		if not dort:
			b.but = Vector3.INF
			b.leve_toi()
			b.etat = "occupe"
			b._suite = "repos"
			b.reste = b._mache
			b.joue("auge" if a.espece == "vache" else "picore", 0.3)
	partie.tableau.montre_la_solidite(clampf(a.confiance, 0.0, 1.0))
	if a.confiance >= 1.0:
		apprivoise(a)


func apprivoise(a: Animal) -> void:
	quitte_le_troupeau(a)
	a.numero = nouveau_numero()
	a.a_nous = true
	a.confiance = 1.0
	a.endormie = 0.0
	a.nom = un_nom(a)
	a.faim = maxf(a.faim, 60.0)
	a.soif = maxf(a.soif, 60.0)
	a.joie = 0.65
	a.ordre = "suis"
	a.repos = 60.0
	_perimes = 0.3
	partie.a_fait("apprivoiser")
	partie.a_fait("apprivoiser_" + a.espece)
	coeurs(a)
	if a.bete != null:
		a.bete.plus_rien()
		a.bete.crie(0.0)
	partie.tableau.annonce("%s est à toi !" % a.nom, "%s  ·  %s  ·  %s te suit. E : t'en occuper" % [a.genre(), a.genes.race, "elle" if a.sexe == "f" else "il"])


func caresse(a: Animal) -> void:
	partie.joueur.get_node("Vue").frappe.geste("cueille")
	if a.bete != null and not a.bete.couchee and a.couve == null:
		a.bete.fait("caresse")
	coeurs(a)
	if a.calin <= 0.0:
		a.joie = minf(a.joie + 0.12, 1.0)
		if a.petit():
			a.attache = minf(a.attache + 0.25, 1.0)
			partie.tableau.dit("%s s'attache à toi : %d %%" % [a.nom, roundi(a.attache * 100.0)])
		partie.a_fait("caresse")
	a.calin = 150.0
	if a.bete != null:
		a.bete.crie(-4.0)


func ordonne(a: Animal, ordre: String) -> void:
	var avant := a.ordre
	a.ordre = ordre
	if a.couve != null:
		ne_couve_plus(a)
	if a.bete != null:
		a.bete.leve_toi()
		a.bete.plus_rien()
		if avant == "suis" and ordre != "suis":
			a.place = a.bete.global_position
			change_d_enclos(a)
	if ordre == "suis" and a.enclos != null:
		a.enclos.betes.erase(a)
		a.enclos.serre = a.enclos.besoin() > a.enclos.aire() * 1.02
		a.enclos = null


## La cloche : toutes nos bêtes à moins de 70 m viennent.
func sonne() -> int:
	var n := 0
	for a in a_nous():
		if not a.en_caisse and not rentrees.has(a) and a.couve == null and loin_de(a.place) < 70.0:
			ordonne(a, "suis")
			n += 1
	return n


# ---------------------------------------------------------------- le lait
var _trait := 0.0

func trait_(a: Animal) -> void:
	if Partie.temps < _trait:
		return
	if not a.va_bien():
		partie.tableau.dit(a.plainte() if a.plainte() != "" else "%s n'est pas assez heureuse pour donner du lait" % a.nom)
		return
	if a.lait < 0.25:
		partie.tableau.dit("%s n'a presque plus de lait : reviens dans quelques minutes" % a.nom)
		return
	_trait = Partie.temps + 2.9
	var b := a.bete
	if b != null:
		b.leve_toi()
		b.but = Vector3.INF
		b.etat = "occupe"
		b._suite = "repos"
		b.reste = 3.2
		b.joue("repos", 0.3)
	var vue: Vue = partie.joueur.get_node("Vue")
	var ou := (b.global_transform * Vector3(0, 0.55, 0.50)) if b != null else a.place
	for i in 7:                             # les jets dans le seau, une main après l'autre
		get_tree().create_timer(0.15 + 0.36 * i, false).timeout.connect(func() -> void:
			Sons.joue(self, "trait", ou, 1.0, 1.0 + 0.03 * (i % 2), 5.0)
			if i % 3 == 0:
				vue.frappe.geste("verse"))
	get_tree().create_timer(2.7, false).timeout.connect(func() -> void:
		var n := maxi(roundi(a.lait * 4.0 * a.production() * (1.3 if a.vele > 0.0 else 1.0)), 1)
		a.lait = 0.0
		partie.gagne("lait", n, ou, Vector3.UP, a.genes.or, true)
		partie.a_fait("traire"))


# ---------------------------------------------------------------- la caisse de transport
## Dans la caisse : la bête entre dans notre sac.
func met_en_caisse(a: Animal) -> bool:
	if not partie.inventaire.retire("caisse_vide", 1):
		partie.tableau.dit("Il te faut une caisse de transport")
		return false
	if not partie.inventaire.sac.a_de_la_place("caisse_pleine"):
		partie.inventaire.sac.ajoute("caisse_vide", 1)
		partie.tableau.dit("Ton sac est plein")
		return false
	if a.a_nous and a.couve != null:
		ne_couve_plus(a)
	if not a.a_nous:                        # sauvage et endormie : elle reste sauvage
		quitte_le_troupeau(a)
		a.numero = nouveau_numero()
	if a.enclos != null:
		a.enclos.betes.erase(a)
		a.enclos.serre = a.enclos.besoin() > a.enclos.aire() * 1.02
		a.enclos = null
	a.en_caisse = true
	if a.bete != null:
		a.bete.queue_free()
		a.bete = null
	rentrees.erase(a)
	partie.inventaire.sac.ajoute("caisse_pleine", 1, a.numero)
	Sons.joue_ici(self, "coffre_ferme")
	partie.a_fait("transport")
	return true


## On ouvre la caisse devant nous.
func ouvre_la_caisse(i: int) -> void:
	var c: Dictionary = partie.inventaire.sac.cases[i]
	var a := par_numero(c.get("etat", -1))
	var j := partie.joueur
	var ou := j.global_position + Basis(Vector3.UP, j.orientation) * Vector3.FORWARD * (2.9 if a != null and a.espece == "vache" else 1.5)
	if j.nage or j.vol or not Carte.hauteurs.is_empty() and Carte.eau(ou.x, ou.z) > Carte.hauteur(ou.x, ou.z) + 0.2:
		partie.tableau.dit("Pas ici : trouve un endroit sec et plat")
		return
	partie.inventaire.sac.enleve_de(i)
	partie.inventaire.sac.ajoute("caisse_vide", 1)
	partie.fenetre.ferme()
	if a == null:
		return
	a.en_caisse = false
	a.place = Vector3(ou.x, Carte.hauteur(ou.x, ou.z) if not Carte.hauteurs.is_empty() else ou.y, ou.z)
	a.lacet = j.orientation
	a.ordre = "libre"
	Sons.joue(self, "coffre_ouvre", a.place)
	a.bete = Bete.cree(a, self)
	add_child(a.bete)
	if a.a_nous:
		change_d_enclos(a)


# ---------------------------------------------------------------- l'appât endormant
var appats: Array[Node3D] = []

func pose_un_appat(i: int) -> void:
	var j := partie.joueur
	var ou := j.global_position + Basis(Vector3.UP, j.orientation) * Vector3.FORWARD * 1.5
	if j.nage or j.vol:
		partie.tableau.dit("Pose-le par terre")
		return
	partie.inventaire.sac.enleve_de(i)
	partie.fenetre.ferme()
	ou.y = Carte.hauteur(ou.x, ou.z) if not Carte.hauteurs.is_empty() else ou.y
	var n := Modeles.pose(self, "ob_appat", Transform3D(Basis(Vector3.UP, randf() * TAU) * 1.6, ou))
	appats.append(n)
	j.get_node("Vue").frappe.geste("cueille")
	Sons.joue(self, "pop_doux", ou)
	partie.tableau.dit("Recule : une bête sauvage va venir le manger")
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	n.add_child(t)
	var age := [0.0]
	t.timeout.connect(func() -> void:
		age[0] += 1.0
		if age[0] > 240.0:
			appats.erase(n)
			n.queue_free()
			return
		if loin_de(n.global_position) < 4.5 and bruit() != 2:
			return
		var mieux: Bete = null
		var d := 26.0
		for a in animaux:
			if a.bete != null and not a.a_nous and not a.morte and a.endormie <= 0.0 and a.bete.etat in ["repos", "broute", "couche", "va"]:
				var e := a.bete.global_position.distance_to(n.global_position)
				if e < d:
					d = e
					mieux = a.bete
		if mieux != null and not mieux.has_meta("appat"):
			mieux.set_meta("appat", true)
			mieux.va(n.global_position, "marche", mieux.f.devant * mieux.a.taille() + 0.15, func() -> void:
				mieux.remove_meta("appat")
				if not is_instance_valid(n) or n.is_queued_for_deletion():
					mieux.plus_rien()
					return
				appats.erase(n)
				n.queue_free()
				mieux.fait("broute" if mieux.a.espece == "vache" else "picore")
				mieux.reste = 3.0
				get_tree().create_timer(3.0, false).timeout.connect(func() -> void: endors(mieux.a, 150.0)))
			get_tree().create_timer(14.0, false).timeout.connect(func() -> void:
				if is_instance_valid(mieux) and mieux.has_meta("appat"):
					mieux.remove_meta("appat")))


func endors(a: Animal, secondes: float) -> void:
	if a.morte or a.a_nous:
		return
	a.endormie = maxf(a.endormie, secondes)
	if a.bete != null:
		a.bete._suite = "repos"
		a.bete.etat = "repos"
	partie.a_fait("endormir")
	partie.tableau.dit("%s s'endort : approche-toi et nourris-%s" % [a.genre(), "la" if a.sexe == "f" else "le"])


# ---------------------------------------------------------------- frapper
const DEGATS := {"": 7.0, "hache": 20.0, "pioche": 17.0, "faucille": 15.0, "pelle": 14.0, "flambeau": 9.0}

func frappe(b: Bete, ou: Vector3, sens: Vector3) -> void:
	var a := b.a
	if a.morte:
		recupere(a)
		return
	if a.a_nous:
		partie.tableau.dit("C'est %s, %s est à toi" % [a.nom, "elle" if a.sexe == "f" else "il"])
		return
	var outil := partie.inventaire.outil()
	var fort: float = DEGATS.get(Objets.famille(outil), 8.0) * (1.7 if outil.ends_with("_fer") or outil == "machette" else 2.4 if outil.ends_with("_acier") else 3.2 if outil.ends_with("_etoile") else 1.0)
	a.vie -= fort * (1.0 + 0.05 * partie.progres.dons.get("force", 0))
	a.confiance = maxf(a.confiance - 0.25, 0.0)
	a.endormie = 0.0 if a.endormie < 20.0 else a.endormie - 20.0
	Sons.joue(self, "coup", ou, 1.0, 0.85)
	Effets.poussiere_de_pose(partie.monde, ou, 0.18)
	if a.espece == "poule":
		Effets.feuilles(partie.monde, ou, Vector3.ONE * 0.12, "bouleau", 5, 1.4)
	partie.tableau.montre_la_solidite(clampf(a.vie / a.vie_max(), 0.0, 1.0))
	if a.vie <= 0.0:
		meurt(a)
		return
	b.crie(0.0)
	if a.sexe == "m" and a.espece == "vache" and not a.petit():
		b._colere = 14.0
		if b._colere > 13.0:
			partie.tableau.dit("Le taureau est furieux : écarte-toi !")
	else:
		b._menace = ou - sens
	alerte(b, ou)


func meurt(a: Animal) -> void:
	a.repos = 120.0
	if a.bete != null:
		a.bete.crie(0.0)
		a.bete.meurs()
	quitte_le_troupeau(a)
	if a.enclos != null:
		a.enclos.betes.erase(a)
		a.enclos = null
	a.couve = null


## Ce qu'une bête morte nous laisse.
func recupere(a: Animal) -> void:
	if a.repos <= 1.0:
		return
	a.repos = 0.9
	var ou := a.place + Vector3.UP * 0.5
	for g: Array in a.fiche().butin:
		partie.gagne(g[0], maxf(randi_range(g[1], g[2]) * a.taille() * (0.4 if a.petit() else 1.0), 1.0), ou)
	Sons.joue(self, "pop_doux", ou, 3.0)
	partie.a_fait("chasse")


func disparait(a: Animal) -> void:
	animaux.erase(a)
	if a.bete != null:
		var b := a.bete
		a.bete = null
		Effets.poussiere_de_pose(partie.monde, b.global_position + Vector3.UP * 0.2, 1.0 if a.espece == "vache" else 0.3)
		b.queue_free()


## Un coup de corne.
func encorne(b: Bete) -> void:
	var j := partie.joueur
	var vers := j.global_position - b.global_position
	vers.y = 0.0
	j.velocity += vers.normalized() * 9.0 + Vector3.UP * 4.5
	partie.vie.perd(16.0 * b.a.genes.force, "taureau")
	(j.get_node("Vue") as Vue).tremble(0.8)
	Sons.joue_ici(self, "impact", 0.0)


# ---------------------------------------------------------------- de petits cœurs
func coeurs(a: Animal) -> void:
	if a.bete == null:
		return
	var image: Texture2D = load("res://interface/signes/coeur.svg")
	var haut := 1.75 * a.taille() if a.espece == "vache" else 0.5 * a.taille()
	for i in 5:
		var s := Sprite3D.new()
		s.texture = image
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = (0.0030 if a.espece == "vache" else 0.0016)
		s.modulate = Color(0.95, 0.30, 0.36, 0.0)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)
		s.global_position = a.bete.global_position + Vector3(randf_range(-0.3, 0.3), haut + randf_range(-0.1, 0.1), randf_range(-0.3, 0.3) - 0.2)
		var t := create_tween()
		t.tween_interval(0.16 * i)
		t.tween_property(s, "modulate:a", 0.95, 0.15)
		t.parallel().tween_property(s, "global_position:y", s.global_position.y + 0.55, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(s, "modulate:a", 0.0, 0.5).set_delay(0.8)
		t.tween_callback(s.queue_free)


# ---------------------------------------------------------------- la carte et la sauvegarde
## Ce qu'on voit sur la carte : les troupeaux croisés, et nos bêtes.
## Où trouver sa première poule, puis sa première vache : la boussole montre le troupeau le plus proche, jusqu'à ce qu'on en ait une.
func guide() -> Array:
	var l := []
	for espece: String in ["poule", "vache"]:
		if partie.fait.has("apprivoiser_" + espece):
			continue
		if not partie.fait.has("guide_" + espece):
			if partie.objectif_en_cours() != ("apprivoiser" if espece == "poule" else "apprivoiser_vache"):
				continue
			partie.fait["guide_" + espece] = 1
		var t := troupeau_proche(espece, partie.joueur.global_position)
		if t != null:
			l.append([espece, t.centre, Color(1, 0.96, 0.86)])
	return l


func troupeau_proche(espece: String, ou: Vector3) -> Troupeau:
	var mieux: Troupeau = null
	for t in troupeaux:
		if t.espece == espece and t.partis.size() < t.combien and (mieux == null or t.centre.distance_squared_to(ou) < mieux.centre.distance_squared_to(ou)):
			mieux = t
	return mieux


## Une partie commencée avant les animaux : on montre tout de suite où ils sont.
func presente() -> void:
	partie.fait["guide_poule"] = 1
	partie.fait["guide_vache"] = 1


func signes() -> Array:
	var l := []
	for t in troupeaux:
		if t.vu and t.partis.size() < t.combien:
			l.append([t.espece, t.centre, Color(1, 0.96, 0.86, 0.92)])
	var vus := []
	for a in a_nous():
		if a.en_caisse or vus.any(func(p: Array) -> bool: return p[0] == a.espece and p[1].distance_to(a.place) < 40.0):
			continue
		vus.append([a.espece, a.place])
		l.append([a.espece, a.place, Style.AMBRE])
	return l


func donnees() -> Dictionary:
	for a in animaux:
		if a.bete != null:
			a.place = a.bete.global_position
			a.lacet = a.bete.cap
	var l := []
	for t in troupeaux:
		for a in animaux:
			if a.troupeau == t.numero and not a.a_nous and a.confiance > 0.02:
				t.confiances[-a.numero - 1000 * (t.numero + 1)] = a.confiance
		if t.vu or not t.partis.is_empty() or not t.confiances.is_empty():
			l.append([t.numero, t.partis, t.confiances, t.vu])
	return {"a": animaux.filter(func(a: Animal) -> bool: return (a.a_nous or a.numero > 0) and not a.morte).map(func(a: Animal) -> Dictionary: return a.donnees()),
		"t": l, "o": oeufs, "n": _prochain_numero, "no": _prochain_oeuf}


func reprend(d: Dictionary) -> void:
	if d.is_empty():
		return
	_prochain_numero = d.n
	_prochain_oeuf = d.no
	oeufs = d.o
	for l: Array in d.t:
		if l[0] < troupeaux.size():
			var t := troupeaux[l[0]]
			t.partis = l[1]
			t.confiances = l[2]
			t.vu = l[3]
	for q: Dictionary in d.a:
		animaux.append(Animal.de(q))
	for a in animaux:
		if a.en_caisse and not caisse_quelque_part(a.numero):      # sa caisse a disparu : elle nous attend à la maison
			a.en_caisse = false
			a.place = partie.joueur.global_position
	_perimes = 0.5


func caisse_quelque_part(n: int) -> bool:
	var sacs: Array = [partie.inventaire.sac] + partie.batiments.libres.filter(func(p: Piece) -> bool: return p.sac != null).map(func(p: Piece) -> Sac: return p.sac)
	for s: Sac in sacs:
		for c in s.cases:
			if c != null and c.quoi == "caisse_pleine" and c.get("etat", -1) == n:
				return true
	return false
