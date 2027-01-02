class_name Partie
extends Node
## La partie en cours : elle relie le joueur, son sac, le monde et les fenêtres. Objectifs, mort, sauvegarde.

const FICHIER := "user://partie.save"
const FORMAT := 1
const CHAQUE := 45.0                    # sauvegarde automatique, en secondes
const DOUILLET := 12                    # à partir de ce confort autour du lit, on se réveille bien reposé

# Les premiers pas, l'un après l'autre : [ce qu'on lit, ce qu'il faut faire, combien de fois]
const OBJECTIFS := [
	["Frappe un arbre pour avoir du bois  (clic gauche)", "bois", 5],
	["Arrache des plantes pour avoir des fibres  (E, garde appuyé)", "fibre", 16],
	["Ramasse des pierres, par terre ou sur un rocher  (E)", "pierre", 5],
	["Fabrique une pioche  (B)", "fabriquer_pioche", 1],
	["Vise le point qui brille quand tu frappes : il rapporte plus", "bon_coup", 5],
	["Améliore une compétence  (B, puis Toi)", "competence", 1],
	["Apprends le schéma de la hache  (B, puis Schémas)", "schema_hache", 1],
	["Trouve du silex dans les pierres", "silex", 2],
	["Fabrique une hache  (B)", "fabriquer_hache", 1],
	["Bois dans l'eau douce : la rivière, le lac ou un étang  (E)", "boire", 1],
	["Mange des baies ou des bananes  (F)", "manger", 1],
	["Fais un feu de camp  (G)", "feu", 1],
	["Pose ta première fondation  (G)", "fondation", 1],
	["Monte des murs et un toit", "murs", 5],
	["Pose une parcelle et sème des graines", "semer", 1],
	["Fabrique un seau et arrose tes cultures", "arroser", 1],
	["Construis un mortier  (G, puis 8 : Ateliers)", "mortier", 1],
	["Prépare un remède ou un narcotique dans ton mortier", "remede", 1],
	["Fabrique un lit : tu reviendras là si tu meurs", "dormir", 1],
	["Fais ta première récolte", "recolter", 1],
	["Approche une poule sauvage, accroupi (C), et donne-lui des graines ou des baies  (E)", "apprivoiser", 1],
	["Construis une mangeoire et un nichoir  (G, puis 0)", "nichoir", 1],
	["Entoure tes bêtes de barrières, et ramasse un œuf", "ramasser_oeuf", 1],
	["Apprivoise une vache des plaines  (blé, maïs, carottes ou pommes)", "apprivoiser_vache", 1],
	["Trais ta vache, le seau à la main  (E)", "traire", 1],
	["Fais naître un petit : une femelle, un mâle, de la place et à manger", "naissance", 1],
	["Tresse une corde  (B)", "fabriquer_corde", 1],
	["Construis un rouet et tisse du tissu", "fabriquer_tissu", 1],
	["Couds-toi un chapeau, et mets-le  (clic droit)", "habit", 1],
	["Frappe un arbre à la pioche : il donne des branchages", "branchage", 20],
	["Fabrique une lance : les raptors rôdent loin de ton arrivée", "fabriquer_lance", 1],
	["Abats un raptor  (clic droit : parer)", "chasse_raptor", 1],
	["Fabrique une pelle et creuse de l'argile près de l'eau", "argile", 8],
	["Cuis un pain au feu de camp  (3 gerbes de blé)", "fabriquer_pain", 1],
	["Suis une colonne de lumière et ouvre un colis", "balise", 1],
	["Explore l'île : trouve 4 lieux  (M : la carte)", "lieu", 4],
	["Lis un vieux carnet, posé sur des pierres", "carnet", 1],
	["Construis un four", "four", 1],
	["Fabrique un arc  (clic droit : viser, R : changer de flèche)", "fabriquer_arc", 1],
	["Cuis des briques dans ton four", "fabriquer_brique", 1],
	["Trouve du minerai de fer dans les montagnes  (pioche)", "minerai", 10],
	["Fonds des lingots de fer dans ton four", "lingot", 5],
	["Construis un établi", "etabli", 1],
	["Fabrique un outil en fer à l'établi", "outil_en_fer", 1],
	["Meuble ta chambre, et réveille-toi bien reposé", "bien_repose", 1],
	["Assomme un raptor (massue, flèches au narcotique), puis donne-lui de la viande  (E)", "apprivoiser_raptor", 1],
	["Mets-lui une selle et monte dessus  (E)", "monter", 1],
	["Construis une forge, et fais de l'acier", "fabriquer_acier", 1],
	["Plonge et ouvre une huître au fond de l'eau  (C pour descendre)", "coquillage", 1],
	["Cuisine un vrai plat dans une marmite", "plat_de_marmite", 1],
	["Une nuit, suis une étoile filante jusqu'à sa météorite", "meteorite", 1],
	["Rallume le dernier feu, au sommet du volcan", "dernier_feu", 1],
]

static var temps := 0.0                 # secondes jouées depuis le début de la partie
static var sauve := true                # les essais coupent la sauvegarde

var monde: Node3D
var joueur: Personnage
var vegetation: Vegetation
var inventaire: Inventaire
var vie: Vie
var recolte: Recolte
var batir: Batir
var batiments: Batiments
var ble: BleSauvage
var tableau: Tableau
var avis: Avis
var fenetre: Fenetre
var ecran_de_mort: EcranDeMort
var exploration: Exploration
var plan: Plan
var progres: Progres
var gisements: Gisements
var carnets: Carnets
var sites: Sites
var largage: Largage
var dernier_feu: DernierFeu
var serie: Serie
var chiffres: Chiffres
var fonds: Fonds
var meteores: Meteores
var betes: Betes

var lit: Piece = null
var fait := {}                          # objectif → combien de fois

var _prochaine := CHAQUE
var _etape := 0
var _molette := 0.0
var _jour := 0
var _soir := 0                          # on prévient une fois par jour que la nuit arrive
var _prevenu := {}                      # faim, soif : on prévient une fois, quand ça devient bas
var _joue_ici := false                  # vrai une fois la partie vraiment commencée


## Met toute la survie en place dans le monde.
func installe(monde_: Node3D) -> void:
	name = "Partie"
	temps = 0.0
	Carte.oublie_les_maisons()
	Modeles.prepare()
	monde = monde_
	joueur = monde.personnage
	vegetation = monde.vegetation
	vie = joueur.vie
	var vue: Vue = joueur.get_node("Vue")

	inventaire = Inventaire.new()
	inventaire.name = "Inventaire"
	joueur.add_child(inventaire)

	ble = BleSauvage.new()
	monde.add_child(ble)
	batiments = Batiments.new()
	batiments.name = "Batiments"
	batiments.partie = self
	monde.add_child(batiments)

	recolte = Recolte.new()
	recolte.name = "Recolte"
	recolte.partie = self
	vue.add_child(recolte)
	batir = Batir.new()
	batir.name = "Batir"
	batir.partie = self
	vue.add_child(batir)
	vue.frappe.partie = self

	progres = Progres.new()
	progres.partie = self
	monde.add_child(progres)
	inventaire.habille.connect(progres.applique)
	vie.effets_changes.connect(progres.applique)
	joueur.barreau.connect(func() -> void:
		vue.frappe.geste("cueille")
		Sons.joue_ici(self, "pas_bois", 1.0))
	progres.monte.connect(func(n: int) -> void:
		var neuf := Progres.nouveautes(n)
		tableau.annonce("Niveau %d" % n, "+1 compétence   ·   +%d points de schéma" % Schemas.points_du_niveau(n) + ("   ·   Nouveau : " + ", ".join(neuf) if not neuf.is_empty() else ""), true)
		Sons.joue_ici(self, "niveau"))
	progres.apprend.connect(func(cle: String) -> void:
		a_fait("schema")
		a_fait("schema_" + cle))
	progres.defi.connect(func(nom: String, n: int) -> void:
		tableau.dit("Défi réussi : %s %s   ·   +%d d'expérience" % [nom, ["I", "II", "III"][n - 1], int(Progres.PRIX[n - 1])])
		Sons.joue_ici(self, "ecrit"))
	gisements = Gisements.new()
	monde.add_child(gisements)
	carnets = Carnets.new()
	carnets.partie = self
	monde.add_child(carnets)
	sites = Sites.new()
	sites.partie = self
	monde.add_child(sites)
	largage = Largage.new()
	largage.partie = self
	monde.add_child(largage)
	dernier_feu = DernierFeu.new()
	dernier_feu.partie = self
	dernier_feu.position = Vector3(-229.2, Carte.hauteur(-229.2, 690.0), 690.0)
	monde.add_child(dernier_feu)

	fonds = Fonds.new()
	fonds.partie = self
	monde.add_child(fonds)
	meteores = Meteores.new()
	meteores.partie = self
	monde.add_child(meteores)

	Betes.prepare()
	betes = Betes.new()
	betes.partie = self
	monde.add_child(betes)

	exploration = Exploration.new()
	exploration.partie = self
	monde.add_child(exploration)
	exploration.decouvert.connect(func(nom: String) -> void:
		if nom != "depart":
			tableau.annonce(Exploration.lieux()[nom][0], "Nouveau lieu découvert  ·  %d sur %d" % [exploration.vus.size(), Exploration.lieux().size()])
			Sons.joue_ici(self, "page", -2.0)
			a_fait("lieu"))

	avis = Avis.new()
	avis.name = "Avis"
	monde.add_child(avis)
	serie = Serie.new()
	serie.partie = self
	monde.add_child(serie)
	chiffres = Chiffres.new()
	chiffres.partie = self
	monde.add_child(chiffres)
	tableau = Tableau.new()
	tableau.name = "Tableau"
	tableau.partie = self
	monde.add_child(tableau)
	fenetre = Fenetre.new()
	fenetre.name = "Fenetre"
	fenetre.partie = self
	monde.add_child(fenetre)
	plan = Plan.new()
	plan.name = "Plan"
	plan.partie = self
	monde.add_child(plan)
	ecran_de_mort = EcranDeMort.new()
	ecran_de_mort.partie = self
	monde.add_child(ecran_de_mort)

	inventaire.change.connect(avis.montre)
	inventaire.deborde.connect(func(quoi: String, n: int) -> void: pose_un_sac([{"quoi": quoi, "combien": n}]))
	inventaire.fabriquee.connect(fabriquee)
	inventaire.plein.connect(func() -> void: tableau.dit("Ton sac est plein"))
	inventaire.casse.connect(func(quoi: String) -> void:
		tableau.dit("%s s'est cassé%s" % [Objets.nom(quoi), "e" if Objets.famille(quoi) in ["hache", "pioche", "faucille"] else ""] if quoi != "flambeau" else "Ta torche s'est éteinte")
		Sons.joue_ici(self, "casse"))
	inventaire.en_main.connect(func(quoi: String) -> void:
		vue.frappe.outil = quoi
		(vue.get_node("Camera/Bras") as Bras).prend(quoi))
	vie.mort.connect(meurt)
	vie.s_endort.connect(s_endort)
	joueur.plonge_dans.connect(func(vitesse: float) -> void: Sons.joue_ici(self, "plouf", clampf(-13.0 + vitesse * 1.6, -13.0, 2.0)))
	joueur.decolle.connect(func(oui: bool) -> void:
		tableau.dit("Tu voles : Espace monte, Ctrl descend, Maj va vite  (P pour arrêter)" if oui else "Tu ne voles plus"))
	joueur.descend_de_monture.connect(betes.descends)
	vie.blesse.connect(func(combien: float, cause: String) -> void:
		if cause == "chute":
			vue.tremble(clampf(combien / 40.0, 0.3, 1.0))
			Sons.joue_ici(self, "retombe", 5.0, 0.85))

	reprend()
	_joue_ici = true
	presente_les_touches()
	cadeau_du_nouvel_an()
	if _nouveau_systeme:
		apres_l_accueil(4.0, func() -> void: tableau.annonce("Les schémas sont là", "B : dépense tes %d points de compétence et %d points de schéma" % [progres.points, progres.savoir]))


## Un message du début : il attend que l'écran titre soit fermé.
func apres_l_accueil(secondes: float, action: Callable) -> void:
	while Accueil.voulu or Accueil.ouvert:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if not is_inside_tree():                           # on a commencé une nouvelle partie entre-temps
		return
	await get_tree().create_timer(secondes, false).timeout
	if is_inside_tree():
		action.call()


## Les touches ont changé dans la version 18 : on le dit une fois, au début de chaque partie.
func presente_les_touches() -> void:
	if not sauve or fait.has("touches_18"):
		return
	fait.touches_18 = 1
	apres_l_accueil(14.0, func() -> void: tableau.annonce("Les touches de ARK", "B : sac et schémas     G : construire     H gardé enfoncé : toutes les touches"))


## Le 31 décembre et les deux jours d'après, une seule fois : quelques feux d'artifice pour fêter ça.
func cadeau_du_nouvel_an() -> void:
	var d := Time.get_date_dict_from_system()
	if not sauve or fait.has("nouvel_an") or not (d.month == 12 and d.day == 31 or d.month == 1 and d.day <= 3):
		return
	fait.nouvel_an = 1
	inventaire.sac.ajoute("feu_artifice", 8)
	apres_l_accueil(5.0, func() -> void: tableau.annonce("Bonne année !", "8 feux d'artifice sont dans ton sac : clic droit dessus pour les lancer"))


func _process(delta: float) -> void:
	temps += delta
	ble.suis(joueur.global_position)
	previens()
	la_viande_s_abime(delta)
	brule_la_torche(delta)
	regarde_autour(delta)
	if Journee.jours != _jour:
		if _jour > 0 and Journee.jours > _jour:
			a_fait("nuit")
		_jour = Journee.jours
	if _assise != null:
		reste_assis(delta)
	_prochaine -= delta
	if _prochaine <= 0.0:
		_prochaine = CHAQUE
		enregistre()


# ---------------------------------------------------------------- gagner quelque chose
const COMPTES := ["branchage", "argile", "pierre", "fibre", "silex", "minerai", "etoile"]

## Ce qu'on récolte jaillit, puis vole jusqu'au sac ; le compte monte quand ça arrive. Rend ce qu'on a vraiment gagné.
## fort : c'était un point faible. tresor : le nombre est exact (trouvaille, graines), les bonus ne comptent pas.
func gagne(quoi: String, combien: float, place: Vector3, dehors := Vector3.UP, fort := false, tresor := false) -> int:
	var genre := Objets.genre(quoi)
	var n := maxi(roundi(combien) if tresor or genre in [Objets.Genre.GRAINE, Objets.Genre.ARBRE] else progres.plus(combien), 1)
	if quoi == "planche":
		a_fait("bois")
	elif quoi in COMPTES:
		a_fait(quoi, n)
	chiffres.saute(quoi, n, place, fort)
	var reste := inventaire.sac.ajoute(quoi, n)
	if reste > 0:
		inventaire.plein.emit()
		inventaire.deborde.emit(quoi, reste)
	var entre := n - reste
	var vols := mini(clampi(roundi(sqrt(n)) + 1, 1, 8), entre)
	if PlancheVolante.en_vol > 50:                  # une énorme récolte d'un coup : pas la peine d'en faire voler cent
		vols = mini(vols, 1)
	for i in vols:
		var part := entre * (i + 1) / vols - entre * i / vols
		PlancheVolante.lance(monde, place, dehors, 0.035 * i, quoi, i).arrivee.connect(func() -> void: avis.montre(quoi, part, inventaire.combien_de(quoi), false))
	return n


## Un objet sort de l'atelier.
func fabriquee(quoi: String, qualite: int) -> void:
	var recette := Recettes.pour(quoi)
	if quoi == "lingot":
		a_fait("lingot")
	elif quoi in Recettes.REMEDES:
		a_fait("remede")
	elif Objets.genre(quoi) == Objets.Genre.NOURRITURE:
		a_fait("plat")
		if recette.ou == "marmite":
			a_fait("plat_de_marmite")
	else:
		a_fait("fabriquer", 1, prix(recette.cout))
	if quoi.ends_with("_fer"):
		a_fait("outil_en_fer")
	if qualite > 0:
		chiffres.trouvaille(quoi, "Qualité : " + Objets.QUALITES[qualite][0], Objets.QUALITES[qualite][2])
	var ou := inventaire.sac.cases.slice(0, Inventaire.BARRE).find_custom(func(c: Variant) -> bool: return c != null and c.quoi == quoi)
	if Objets.genre(quoi) == Objets.Genre.OUTIL and ou >= 0:
		tableau.dit("%s : touche %d" % [Objets.nom(quoi), ou + 1])


## Ce que les meubles et les décorations apportent autour de ce lit. Chaque sorte ne compte qu'une fois ; sans toit, rien ne compte.
func confort(p: Piece) -> int:
	if not batiments.a_l_abri(p.global_position + Vector3.UP * 1.6):
		return 0
	var vus := {}
	for q in batiments.pieces_autour(p.global_position, 8.0):
		if absf(q.global_position.y - p.global_position.y) < 2.7:
			vus[q.quoi] = Pieces.CONFORT.get(q.quoi, 0)
	var total := 0
	for n: int in vus.values():
		total += n
	return total


const PRES := 14.0                      # les coffres à moins de 14 m servent pour fabriquer et construire
var _regard := 0.0
var _lourd := false

## De temps en temps : quels coffres sont tout près, et le sac est-il trop lourd ?
func regarde_autour(delta: float) -> void:
	joueur.charge = inventaire.poids / inventaire.poids_max
	_regard -= delta
	if _regard > 0.0:
		return
	_regard = 0.5
	var l: Array[Sac] = []
	for p in batiments.libres:
		if Pieces.CASES.has(p.quoi) and p.quoi != "caisse" and p.sac != null and p.global_position.distance_to(joueur.global_position) < PRES:
			l.append(p.sac)
	inventaire.coffres = l
	if joueur.charge > 1.0 and not _lourd:
		tableau.dit("Ton sac est trop lourd : tu ne peux plus courir")
	_lourd = joueur.charge > 1.0


func _unhandled_input(e: InputEvent) -> void:
	if joueur == null or joueur.fige or batir.ouvert or not Touches.en_jeu():
		return
	if joueur.monture != null:               # en selle, les mains tiennent la selle
		if e.is_action_pressed("manger"):
			fenetre.ouvre_une_bete((joueur.monture as Predateur).a)
		return
	for i in Inventaire.BARRE:
		if e.is_action_pressed("barre_%d" % (i + 1)):
			utilise(i)
	if e.is_action_pressed("manger") and not ouvre_devant():
		mange_un_peu()
	if e.is_action_pressed("ranger"):
		range_ou_reprend()
	for m: Array in [["suivre_une", "suis", false], ["suivre_toutes", "suis", true], ["rester_une", "reste", false], ["rester_toutes", "reste", true]]:
		if e.is_action_pressed(m[0]):
			betes.siffle(m[1], m[2])
	if Touches.molette(e) != 0.0:
		_molette += Touches.molette(e)
		if absf(_molette) >= 1.0:
			change_d_outil(int(signf(_molette)))
			_molette = 0.0


## F : ouvre ce qu'on regarde (coffre, feu, établi, bête, vieux coffre). Rend faux s'il n'y a rien à ouvrir.
func ouvre_devant() -> bool:
	var r := recolte
	r.cherche(0.3)
	if r.cible.get("quoi", "") == "bete" and is_instance_valid(r.cible.bete) and not r.cible.bete.a.a_nous and r.cible.bete.a.endormie > 0.0:
		return betes.rendors(r.cible.bete.a)
	if r.cible.get("quoi", "") in ["piece", "site"] or r.cible.get("quoi", "") == "bete" and is_instance_valid(r.cible.bete) and r.cible.bete.a.a_nous:
		if r.cible.quoi == "bete":
			fenetre.ouvre_une_bete(r.cible.bete.a)
		else:
			r.agit()
		return true
	return false


var _range := -1                         # ce qu'on tenait avant de le ranger

func range_ou_reprend() -> void:
	if inventaire.choisi >= 0:
		_range = inventaire.choisi
		inventaire.choisit(inventaire.choisi)
	elif _range >= 0 and inventaire.sac.cases[_range] != null and Objets.genre(inventaire.sac.cases[_range].quoi) == Objets.Genre.OUTIL:
		inventaire.choisit(_range)


# ---------------------------------------------------------------- se servir des objets
## Se sert de ce qu'il y a dans une case : prendre un outil, manger, planter un arbre.
func utilise(i: int) -> void:
	var c = inventaire.sac.cases[i]
	if c == null:
		if i < Inventaire.BARRE and inventaire.choisi >= 0:
			inventaire.choisit(inventaire.choisi)              # une case vide : on range l'outil
		return
	match Objets.genre(c.quoi):
		Objets.Genre.OUTIL:
			if joueur.monture != null:
				tableau.dit("Descends d'abord  (E)")
				return
			if i >= Inventaire.BARRE:
				i = met_dans_la_barre(i)
			inventaire.choisit(i)
			Sons.joue_ici(self, "grimpe", -3.0)
		Objets.Genre.NOURRITURE:
			mange(i)
		Objets.Genre.ARBRE:
			fenetre.ferme()
			batir.ouvre(true, c.quoi)
		Objets.Genre.GRAINE:
			tableau.dit("Ça se sème dans une parcelle de culture  (G)")
			fenetre.dis("Ça se sème dans une parcelle de culture (touche G).")
		Objets.Genre.PLAN:
			lis_un_plan(i)
		Objets.Genre.HABIT:
			var quoi: String = c.quoi
			inventaire.porte(i)
			a_fait("habit")
			Sons.joue_ici(self, "fabrique_tissu", -4.0)
			tableau.dit(Objets.nom(quoi) + "  ·  " + Objets.HABITS[quoi][2])
		Objets.Genre.FETE:
			lance_une_fusee(i)
		Objets.Genre.ELEVAGE:
			match c.quoi:
				"caisse_pleine": betes.ouvre_la_caisse(i)
				"appat": betes.pose_un_appat(i)
				"caisse_vide": tableau.dit("Regarde une de tes bêtes : E, puis « Mettre en caisse »")
				"cloche": sonne_la_cloche()
				_: tableau.dit(Objets.aide(c.quoi))


var _cloche := 0.0

func sonne_la_cloche() -> void:
	if temps < _cloche:
		return
	_cloche = temps + 2.0
	fenetre.ferme()
	(joueur.get_node("Vue") as Vue).frappe.geste("cueille")
	Sons.joue_ici(self, "cloche")
	var n := betes.sonne()
	tableau.dit("Aucune de tes bêtes n'est assez près" if n == 0 else "%d bête%s te sui%s" % [n, "s" if n > 1 else "", "vent" if n > 1 else "t"])


## Une fusée part juste devant nous. Sous un toit, non.
func lance_une_fusee(i: int) -> void:
	var quoi: String = inventaire.sac.cases[i].quoi
	if batiments.a_l_abri(joueur.global_position + Vector3.UP * 1.7) or joueur.plonge:
		tableau.dit("Il faut être dehors, sous le ciel")
		return
	inventaire.sac.enleve_de(i)
	fenetre.ferme()
	var devant := Basis(Vector3.UP, joueur.orientation) * Vector3.FORWARD * 2.2
	(joueur.get_node("Vue") as Vue).frappe.geste("cueille")
	Artifice.lance(self, joueur.global_position + devant + Vector3.UP * 0.3, quoi == "fusee_detresse")


## Un vieux plan apprend un schéma au hasard, sans rien dépenser.
func lis_un_plan(i: int) -> void:
	var cle := progres.au_hasard()
	if cle == "":
		tableau.dit("Tu connais déjà tous les schémas")
		return
	inventaire.sac.enleve_de(i)
	progres.apprends(cle, true)
	tableau.annonce(Schemas.fiche(cle).nom, "Nouveau schéma, appris dans un vieux plan")
	Sons.joue_ici(self, "page")


## Un outil rangé au fond du sac passe dans la barre : une case vide, sinon à la place de la dernière. Rend sa nouvelle case.
func met_dans_la_barre(i: int) -> int:
	var j := inventaire.sac.cases.slice(0, Inventaire.BARRE).find(null)
	if j < 0:
		j = Inventaire.BARRE - 1
	inventaire.sac.deplace(i, inventaire.sac, j)
	return j


func mange(i: int) -> void:
	var quoi: String = inventaire.sac.cases[i].quoi
	if quoi == "potion_oubli":
		inventaire.sac.enleve_de(i)
		progres.oublie()
		fenetre.ferme()
		tableau.annonce("Tu as tout oublié", "Tes points sont revenus : replace-les comme tu veux  (B)")
		Sons.joue_ici(self, "boire", 0.0, 0.9)
		return
	if not vie.avale(quoi):
		tableau.dit("Tu n'as pas faim")
		fenetre.dis("Tu n'as pas faim.")
		return
	inventaire.sac.enleve_de(i)
	a_fait("manger")
	(joueur.get_node("Vue") as Vue).frappe.geste("mange")
	Sons.joue_ici(self, Objets.bouchee(quoi))


## Touche F : mange ce qui convient le mieux, sans gaspiller la soupe pour un petit creux.
func mange_un_peu() -> void:
	if vie.soif < vie.soif_max - 20.0 and vie.soif / vie.soif_max <= vie.faim / vie.faim_max:      # on a surtout soif : une gorgée de la gourde
		for c in inventaire.sac.cases:
			if c != null and c.quoi == "gourde" and c.etat > 0:
				c.etat -= 1
				inventaire.sac.change.emit()
				vie.boit(24.0)
				(joueur.get_node("Vue") as Vue).frappe.geste("boit")
				Sons.joue_ici(self, "boire")
				a_fait("boire")
				return
	var meilleur := -1
	var note := 0.0
	for i in inventaire.sac.cases.size():
		var c = inventaire.sac.cases[i]
		if c == null or Objets.genre(c.quoi) != Objets.Genre.NOURRITURE or Objets.fiche(c.quoi).get("torpeur", 0.0) > 5.0:
			continue
		var f := Objets.fiche(c.quoi)
		var utile := 0.0
		var perdu := 0.0
		for quoi: String in ["faim", "soif"]:
			var manque: float = vie.get(quoi + "_max") - vie.get(quoi)
			utile += minf(f.get(quoi, 0.0), manque)
			perdu += maxf(f.get(quoi, 0.0) - manque, 0.0)
		if utile > 0.5 and utile - perdu * 1.5 > note:
			note = utile - perdu * 1.5
			meilleur = i
	if meilleur >= 0:
		var quoi: String = inventaire.sac.cases[meilleur].quoi
		mange(meilleur)
		avis.dit(quoi, "mangé")
	elif vie.faim > vie.faim_max - 4.0:
		tableau.dit("Tu n'as pas faim")
	else:
		tableau.dit("Tu n'as rien à manger : cherche des baies ou des bananes")


var _brule := 0.0

## La torche qu'on tient se consume, une seconde à la fois.
func brule_la_torche(delta: float) -> void:
	if inventaire.outil() != "flambeau":
		return
	_brule += delta
	if _brule >= 1.0:
		_brule -= 1.0
		inventaire.use()


const CRUES := ["viande", "volaille", "viande_noble"]
var _pourrit := 70.0

## Dans le sac, la viande crue tourne peu à peu. Dans un coffre, au froid de l'ombre, elle se garde.
func la_viande_s_abime(delta: float) -> void:
	_pourrit -= delta
	if _pourrit > 0.0:
		return
	_pourrit = 70.0
	var n := 0
	for c in inventaire.sac.cases:
		if c != null and c.quoi in CRUES:
			var k := mini(maxi(1, roundi(c.combien * 0.07)), c.combien)
			c.combien -= k
			n += k
	if n == 0:
		return
	for i in inventaire.sac.cases.size():
		if inventaire.sac.cases[i] != null and inventaire.sac.cases[i].combien <= 0:
			inventaire.sac.cases[i] = null
	inventaire.sac.ajoute("viande_avariee", n)
	if not fait.has("viande_abimee"):
		fait.viande_abimee = 1
		tableau.dit("La viande crue s'abîme dans le sac : cuis-la, sèche-la, ou range-la dans un coffre")


func previens() -> void:
	if Journee.heure > 18.9 and Journee.heure < 19.4 and _soir != Journee.jours:
		_soir = Journee.jours
		tableau.dit("La nuit tombe bientôt : rentre dormir, ou prends une torche")
	for l: Array in [["faim", "Tu as faim  (F pour manger)"], ["soif", "Tu as soif : trouve de l'eau douce"]]:
		var v: float = vie.get(l[0])
		if v < 25.0 and not _prevenu.get(l[0], false):
			_prevenu[l[0]] = true
			tableau.dit(l[1])
		elif v > 45.0:
			_prevenu[l[0]] = false


## Une fondation ou un étage posé sous nos pieds : on se retrouve dessus, jamais coincé dedans.
func monte_dessus(p: Piece) -> void:
	if not Pieces.genre(p.quoi) in [Pieces.Genre.FONDATION, Pieces.Genre.PLANCHER]:
		return
	var ici := p.global_transform.affine_inverse() * joueur.global_position
	if absf(ici.x) < 1.95 and absf(ici.z) < 1.95 and ici.y < 0.02 and ici.y > -2.2:
		joueur.global_position.y = p.global_position.y + 0.03
		joueur.velocity.y = 0.0
		joueur.reset_physics_interpolation()


## La molette passe d'un outil à l'autre (et par les mains vides).
func change_d_outil(sens: int) -> void:
	var l := [-1]
	for i in Inventaire.BARRE:
		var c = inventaire.sac.cases[i]
		if c != null and Objets.genre(c.quoi) == Objets.Genre.OUTIL:
			l.append(i)
	var suivant: int = l[posmod(l.find(inventaire.choisi) + sens, l.size())]
	if suivant != inventaire.choisi:
		inventaire.choisit(suivant if suivant >= 0 else inventaire.choisi)


## Clic avec le seau : remplir, arroser, ou boire dedans.
func sert_le_seau() -> void:
	var seau = inventaire.case_en_main()
	var vue: Vue = joueur.get_node("Vue")
	recolte.cherche()
	var c := recolte.cible
	if c.get("quoi", "") == "eau" and c.texte != "Boire":
		recolte._repete = 0.0
		recolte.agit()
		return
	if c.get("quoi", "") == "mer":
		tableau.dit("L'eau de mer est salée")
		return
	if seau.etat <= 0:
		tableau.dit("C'est vide : remplis-le dans l'eau douce, un puits ou un tonneau")
		return
	if c.get("quoi", "") == "piece" and c.piece.quoi in ["tonneau", "puits"]:
		recolte._repete = 0.0
		recolte.agit()
		return
	if seau.quoi == "arrosoir" and arrose_autour(seau):
		return
	if c.get("quoi", "") == "piece" and c.piece.culture:
		if c.piece.culture.eau >= 90.0:
			tableau.dit("La terre est déjà bien humide")
			return
		c.piece.culture.arrose()
		seau.etat -= 1
		inventaire.sac.change.emit()
		vue.frappe.geste("verse")
		Sons.joue(self, "verse", c.piece.global_position)
		Effets.gouttes(monde, c.piece.global_position + Vector3.UP * 0.7, 26)
		a_fait("arroser")
		return
	if vie.soif < vie.soif_max - 3.0:
		seau.etat -= 1
		inventaire.sac.change.emit()
		vie.boit(20.0)
		vue.frappe.geste("boit")
		Sons.joue_ici(self, "boire")
		a_fait("boire")


## L'arrosoir mouille toutes les parcelles devant nous d'un seul geste.
func arrose_autour(seau: Dictionary) -> bool:
	var vue: Vue = joueur.get_node("Vue")
	var sens := -vue.camera.global_basis.z
	var milieu := joueur.global_position + Vector3(sens.x, 0, sens.z).normalized() * 2.4
	var n := 0
	for p in batiments.pieces_autour(milieu, 3.6):
		if p.culture and p.culture.eau < 90.0 and seau.etat > 0:
			p.culture.arrose()
			p.culture.arrose()
			seau.etat -= 1
			n += 1
			Effets.gouttes(monde, p.global_position + Vector3.UP * 0.7, 22)
	if n == 0:
		return false
	inventaire.sac.change.emit()
	vue.frappe.geste("verse")
	Sons.joue(self, "verse", milieu)
	a_fait("arroser", n)
	return true


# ---------------------------------------------------------------- s'asseoir
var _assise: Piece = null

func assois(p: Piece) -> void:
	if joueur.monture != null:
		betes.descends()
	_assise = p
	joueur.vol = false
	tableau.dit("Tu te reposes  ·  avance pour te lever")


## Assis, on récupère vite. Le moindre pas nous relève.
func reste_assis(delta: float) -> void:
	if not is_instance_valid(_assise) or not vie.vivant or Input.get_vector("gauche", "droite", "avance", "recule").length() > 0.2 or Input.is_action_just_pressed("sauter"):
		if is_instance_valid(_assise):
			joueur.global_position = _assise.global_transform * Vector3(0, 0.05, 0.62)
			joueur.velocity = Vector3.ZERO
		joueur.assis = false
		_assise = null
		return
	joueur.assis = true
	joueur.global_position = _assise.global_transform * Vector3(0, -0.50, 0.06 if _assise.quoi != "banc" else 0.02)
	joueur.velocity = Vector3.ZERO
	vie.endurance = minf(vie.endurance + 25.0 * delta, vie.endurance_max)
	vie.sante = minf(vie.sante + 1.2 * delta, vie.sante_max)


static func prix(cout: Dictionary) -> float:
	var total := 0.0
	for q: String in cout:
		total += cout[q] * {"fibre": 0.4, "lingot": 5.0, "silex": 1.5, "acier": 14.0, "tissu": 6.0, "corde": 4.0, "verre": 3.0, "cristal": 6.0, "etoile": 12.0, "clou": 0.5}.get(q, 1.0)
	return total


## Un arbre planté est devenu grand : il devient un arbre comme les autres, qu'on peut couper.
func arbre_adulte(p: Piece) -> void:
	var a := vegetation.ajoute_un_arbre(p.espece, p.global_position, p.global_rotation.y, p.taille_de_l_arbre())
	plantes.append(a)
	batiments.enleve(p)

var plantes: Array[Vegetation.Plant] = []       # les arbres plantés par le joueur, devenus grands


# ---------------------------------------------------------------- objectifs
func a_fait(quoi: String, combien := 1, valeur := 0.0) -> void:
	progres.a_fait(quoi, combien, valeur)
	if Pieces.FICHES.has(quoi):
		quoi = {Pieces.Genre.MUR: "murs", Pieces.Genre.TOIT: "murs", Pieces.Genre.FONDATION: "fondation"}.get(Pieces.genre(quoi), quoi)
	fait[quoi] = fait.get(quoi, 0) + combien
	while _etape < OBJECTIFS.size() and fait.get(OBJECTIFS[_etape][1], 0) >= OBJECTIFS[_etape][2]:
		_etape += 1
		if _joue_ici:
			Sons.joue_ici(self, "ecrit")


func objectif_en_cours() -> String:
	return OBJECTIFS[_etape][1] if _etape < OBJECTIFS.size() else ""


func objectif() -> String:
	if _etape >= OBJECTIFS.size():
		return ""
	var o: Array = OBJECTIFS[_etape]
	return o[0] if o[2] == 1 else "%s   %d/%d" % [o[0], mini(fait.get(o[1], 0), o[2]), o[2]]


# ---------------------------------------------------------------- mourir et revenir
func meurt(cause: String) -> void:
	joueur.vol = false
	joueur.fige = true
	fenetre.ferme()
	plan.ferme()
	batir.ouvre(false)
	if joueur.monture != null:
		betes.descends()
	joueur.crochet = Vector3.INF
	joueur.fige = true
	_totem = totem_pret()
	if _totem != null:                      # le totem nous ramène avec tout ce qu'on porte
		inventaire.choisi = -1
		inventaire.sac.change.emit()
		ecran_de_mort.montre(cause, true)
		enregistre()
		return
	var garde := inventaire.sac.cases.filter(func(c: Variant) -> bool: return c != null)
	inventaire.sac.cases.fill(null)
	inventaire.choisi = -1
	inventaire.file.clear()
	inventaire.sac.change.emit()
	if not garde.is_empty():
		pose_un_sac(garde)
	ecran_de_mort.montre(cause)
	enregistre()


var _totem: Piece = null

func totem_pret() -> Piece:
	for p in batiments.libres:
		if p.quoi == "totem" and p.charge >= 1.0:
			return p
	return null


## Ce que montre la boussole : [signe, où, couleur].
func reperes() -> Array:
	var l := []
	if is_instance_valid(lit):
		l.append(["maison", lit.global_position, Style.AMBRE])
	elif not batiments.groupes.is_empty():
		l.append(["maison", batiments.groupes[0].base.origin, Style.AMBRE])
	for p in batiments.libres:
		if p.quoi == "sac" and is_instance_valid(p) and p.sac != null and not p.sac.est_vide() and not p.est_un_oeuf():
			l.append(["sac", p.global_position, Color(1.0, 0.55, 0.45)])
	for p in batiments.libres:
		if p.quoi == "drapeau":
			l.append(["drapeau", p.global_position, Color(1.0, 0.45, 0.36)])
	if not largage.repere().is_empty():
		l.append(largage.repere())
	if not meteores.repere().is_empty():
		l.append(meteores.repere())
	if carnets.lus.has(11) and not dernier_feu.allume or dernier_feu.allume:
		l.append(["feu", dernier_feu.global_position, Color(1.0, 0.55, 0.22)])
	if exploration.repere != Vector3.INF:
		l.append(["repere", exploration.repere, Color(0.55, 0.85, 1.0)])
	l.append_array(betes.guide())
	return l


# ---------------------------------------------------------------- dormir
## La torpeur est au maximum : on s'écroule sur place. La nuit, on se réveille au matin ; le jour, trois heures plus tard.
func s_endort() -> void:
	if joueur.nage or joueur.vol:
		tableau.dit("Tu luttes pour ne pas t'endormir")
		return
	fenetre.ferme()
	batir.ouvre(false)
	dort(null)


var endormi := false                    # les yeux fermés : rien d'autre ne doit arriver

## On s'endort jusqu'au matin : les cultures poussent, on guérit, on a un peu faim en se levant.
## Sans lit (narcotique) : pareil la nuit, mais une sieste de trois heures en plein jour.
func dort(p: Piece) -> void:
	if endormi:
		return
	endormi = true
	if joueur.monture != null:
		betes.descends()
	if p != null:
		lit = p
	var sieste := p == null and Journee.heure > Journee.LEVER and Journee.heure < 18.8
	joueur.fige = true
	var noir := CanvasLayer.new()
	noir.layer = 8
	var fond := ColorRect.new()
	fond.color = Color(0, 0, 0, 0)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	noir.add_child(fond)
	monde.add_child(noir)
	var t := create_tween()
	t.tween_property(fond, "color:a", 1.0, 0.8)
	await t.finished
	passe_le_temps(Journee.secondes_jusqu_a(Journee.heure + 3.0 if sieste else Journee.LEVER + 0.7), true)
	monde.journee.saute()
	var debut := Time.get_ticks_msec()
	while not Nuages.installe(get_tree()).fini and Time.get_ticks_msec() - debut < 4000:
		await get_tree().process_frame
	joueur.fige = false
	endormi = false
	vie.torpeur = 0.0
	var doux := confort(p) if p != null and is_instance_valid(p) else 0
	if doux >= DOUILLET:
		vie.effets.repose = 60.0 * minf(8.0 + doux, 30.0)
		vie.effets_changes.emit()
		a_fait("bien_repose")
	enregistre()
	Sons.joue_ici(self, "pose_douce", -3.0)
	t = create_tween()
	t.tween_interval(0.3)
	t.tween_property(fond, "color:a", 0.0, 1.6)
	t.tween_callback(noir.queue_free)
	tableau.annonce("Jour %d" % Journee.jours, ("Bien reposé : +20 %% d'expérience pendant %d minutes" % int(vie.effets.repose / 60.0) if doux >= DOUILLET else "Tu as bien dormi") if p != null else "Tu te réveilles par terre")


## Fait avancer le monde d'un coup : l'heure, la pluie, ce qui pousse, le feu, la faim.
func passe_le_temps(secondes: float, en_dormant := false) -> void:
	temps += secondes
	Journee.avance(secondes) if secondes < 5.0 else avance_l_heure(secondes)
	Meteo.reste -= secondes
	if Meteo.reste <= 0.0:
		Meteo.change(false)
		Journee.gris = 0.0
	for p in batiments.toutes():
		if p.culture:
			p.culture.avance(secondes)
		if p.foyer and p.foyer.bois < INF:
			p.foyer.bois = maxf(p.foyer.bois - secondes, 0.0)
		if p.quoi == "jeune":
			p.age = minf(p.age + secondes / Piece.DUREE_ARBRE, 0.999)
			p.montre_l_arbre()
	betes.avance(secondes)
	if en_dormant:
		vie.sante = minf(vie.sante + 60.0, vie.sante_max)
		vie.endurance = vie.endurance_max
		vie.faim = maxf(vie.faim - 100.0 * secondes / Vie.DUREE_FAIM * 0.5, minf(vie.faim, 15.0))
		vie.soif = maxf(vie.soif - 100.0 * secondes / Vie.DUREE_SOIF * 0.5, minf(vie.soif, 15.0))


func avance_l_heure(secondes: float) -> void:
	while secondes > 0.0:
		Journee.avance(minf(secondes, 4.0))
		secondes -= 4.0


## Pose un sac par terre, avec ces objets dedans (à nos pieds, ou à l'endroit donné).
func pose_un_sac(objets: Array, place := joueur.global_position) -> void:
	if not Carte.hauteurs.is_empty():
		var h := Carte.hauteur(place.x, place.z)
		if place.y > h + 0.6 and not Carte.eau(place.x, place.z) > place.y:      # en l'air : il tombe sur ce qu'il y a dessous
			var rayon := PhysicsRayQueryParameters3D.create(place + Vector3.UP * 0.4, Vector3(place.x, h - 0.5, place.z), 1, [joueur.get_rid()])
			var vu := joueur.get_world_3d().direct_space_state.intersect_ray(rayon)
			place.y = maxf(vu.position.y if not vu.is_empty() else h, h)
		if cause_perdue(place):
			place = monde.volcan._sur if monde.volcan._sur != Vector3.ZERO else Carte.arrivee
		elif Carte.eau(place.x, place.z) > h + 0.45:
			place.y = maxf(Carte.eau(place.x, place.z) - 0.25, h)          # il flotte, on peut le reprendre en nageant
		elif place.y < h + 0.6:
			place.y = h
	for p in batiments.libres:                                            # un sac déjà juste à côté : on complète celui-là
		if p.quoi == "sac" and p.global_position.distance_to(place) < 1.5 and objets.size() == 1 and p.est_un_oeuf() == (objets[0].quoi in ["oeuf", "oeuf_feconde"]):
			p.sac.ajoute(objets[0].quoi, objets[0].combien, objets[0].get("etat", -1), objets[0].get("q", 0))
			return
	var c := Batiments.Choix.new()
	c.place = Transform3D(Basis(Vector3.UP, randf() * TAU), place)
	var p := Piece.cree("sac", self)
	p.sac = Sac.new(Inventaire.CASES)
	for i in objets.size():
		p.sac.cases[i] = objets[i]
	batiments.libres.append(p)
	p.transform = c.place
	batiments.add_child(p)


func cause_perdue(place: Vector3) -> bool:
	return monde.volcan != null and Vector2(place.x - monde.volcan.centre.x, place.z - monde.volcan.centre.z).length() < monde.volcan.rayon + 6.0 and place.y < monde.volcan.centre.y + 3.0


func revient() -> void:
	var ou := Carte.arrivee + Vector3.UP * 0.1
	if is_instance_valid(lit):
		ou = lit.global_position + Vector3.UP * 0.75
	if is_instance_valid(_totem):
		ou = _totem.global_transform * Vector3(0, 0.4, -1.3)
		_totem.charge = 0.0
	_totem = null
	vie.renait()
	va(ou)
	joueur.fige = false


func va(ou: Vector3, en_selle := false) -> void:
	if joueur.monture != null and not en_selle:
		betes.descends()
	joueur.global_position = ou
	joueur.velocity = Vector3.ZERO
	joueur.glisse = Vector3.ZERO
	joueur.reset_physics_interpolation()
	(joueur.get_node("Vue") as Vue)._process(0.0)
	monde.terrain.pose_les_solides(ou)
	vegetation.scans.suis(ou)
	vegetation.cherche(ou)
	while not vegetation._a_planter.is_empty():
		vegetation.plante(vegetation._a_planter.pop_back())


# ---------------------------------------------------------------- la sauvegarde
var _ecrit: Thread = null               # l'écriture en cours, sur un autre fil : le disque est lent, le jeu ne doit pas l'attendre

func enregistre(tout_de_suite := false) -> void:
	if not sauve or not _joue_ici:
		return
	if _ecrit != null and _ecrit.is_alive() and not tout_de_suite:
		return
	var debut := Time.get_ticks_usec()
	var coupes := PackedVector2Array()
	for p in vegetation.abattus():
		coupes.append(Vector2(p.place.x, p.place.z))
	var rocs := []
	for r in vegetation.scans.casses:
		rocs.append([r.place.origin.x, r.place.origin.z, r.retour])
	var d := {
		"format": FORMAT, "version": ProjectSettings.get_setting("application/config/version"), "temps": temps,
		"place": joueur.global_position if vie.vivant else Carte.arrivee, "lacet": (joueur.get_node("Vue") as Vue).lacet, "vol": joueur.vol, "vivant": vie.vivant,
		"vie": vie.donnees(), "sac": inventaire.sac.donnees(), "choisi": inventaire.choisi,
		"batiments": batiments.donnees(), "coupes": coupes, "rocs": rocs, "fait": fait,
		"ciel": Meteo.donnees(), "exploration": exploration.donnees(), "sites": sites.donnees(), "progres": progres.donnees(), "gisements": gisements.donnees(), "carnets": carnets.lus.keys(), "dernier_feu": dernier_feu.donnees(), "colis": largage.reste, "fonds": fonds.donnees(), "meteores": meteores.donnees(), "betes": betes.donnees(), "epingle": inventaire.epingle, "habits": inventaire.habits,
		"plantes": plantes.filter(func(p: Vegetation.Plant) -> bool: return not coupes.has(Vector2(p.place.x, p.place.z))).map(func(p: Vegetation.Plant) -> Dictionary: return {"espece": p.espece, "place": p.place, "angle": p.angle, "taille": p.taille}),
	}
	var octets := var_to_bytes(d)
	attend_l_ecriture()
	Fluidite.fait("sauvegarde")
	if tout_de_suite:
		ecris(octets)
	else:
		_ecrit = Thread.new()
		_ecrit.start(ecris.bind(octets), Thread.PRIORITY_LOW)
	Fluidite.mesure("sauvegarde", Time.get_ticks_usec() - debut)


func attend_l_ecriture() -> void:
	if _ecrit != null:
		_ecrit.wait_to_finish()
		_ecrit = null


## D'abord dans un fichier à côté : si le PC s'éteint au milieu, l'ancienne sauvegarde reste bonne.
static func ecris(octets: PackedByteArray) -> void:
	var f := FileAccess.open(FICHIER + ".neuf", FileAccess.WRITE)
	if f == null:
		return
	f.store_32(octets.size())
	f.store_buffer(octets)
	f.close()
	if FileAccess.file_exists(FICHIER):
		DirAccess.rename_absolute(FICHIER, FICHIER + ".avant")
	DirAccess.rename_absolute(FICHIER + ".neuf", FICHIER)


static func lis_l_heure() -> void:
	Meteo.reprend(lis().get("ciel", {}) if sauve else {})


static func lis() -> Dictionary:
	for nom: String in [FICHIER, FICHIER + ".avant"]:
		if FileAccess.file_exists(nom):
			var f := FileAccess.open(nom, FileAccess.READ)
			var d = f.get_var() if f != null and f.get_length() > 8 else null
			if d is Dictionary and d.get("format", 0) == FORMAT:
				return d
	return {}


func reprend() -> void:
	var d := lis() if sauve else {}
	if d.is_empty():
		return
	temps = d.temps
	fait = d.fait
	a_fait("retour")
	exploration.reprend(d.get("exploration", {}))
	inventaire.sac.reprend(d.sac)
	batiments.reprend(d.batiments)
	inventaire.epingle = d.get("epingle", "")
	inventaire.habits = d.get("habits", {})
	if d.has("progres"):
		progres.reprend(d.progres)
	else:                                              # une partie d'avant les niveaux : ce qui est déjà fait compte
		progres.gagne(batiments.toutes().size() * 7.0 + d.coupes.size() * 25.0 + d.rocs.size() * 8.0 + d.temps * 0.05)
	if not d.get("progres", {}).has("connus"):         # une partie d'avant les schémas : on garde ce qu'on savait déjà faire
		apprend_ce_qu_on_a()
		_nouveau_systeme = true
	gisements.reprend(d.get("gisements", []))
	sites.reprend(d.get("sites", {}))
	for i: int in d.get("carnets", []):
		carnets.lus[i] = true
	dernier_feu.reprend(d.get("dernier_feu", {}))
	largage.reste = d.get("colis", largage.reste)
	fonds.reprend(d.get("fonds", []))
	meteores.reprend(d.get("meteores", {}))
	betes.reprend(d.get("betes", {}))
	if not d.has("betes") and not _nouveau_systeme:       # une partie d'avant les animaux : on les lui présente
		betes.presente()
		apres_l_accueil(5.0, func() -> void: tableau.annonce("Il y a des bêtes sur l'île", "Des vaches et des poules : suis les signes de la boussole. Approche accroupi (C), et donne-leur à manger (E)"))

	# Les arbres coupés ne sont plus là, ceux qu'on a plantés y sont.
	var coupes := {}
	for c: Vector2 in d.coupes:
		coupes[Vector2i(roundi(c.x * 4.0), roundi(c.y * 4.0))] = true
	for p in vegetation.plants:
		if coupes.has(Vector2i(roundi(p.place.x * 4.0), roundi(p.place.z * 4.0))):
			vegetation.oublie_l_arbre(p)
	for q: Dictionary in d.plantes:
		plantes.append(vegetation.ajoute_un_arbre(q.espece, q.place, q.angle, q.taille))
	for r: Array in d.rocs:
		for roc in vegetation.scans.autour(Vector3(r[0], 0, r[1]), 0.05):
			vegetation.scans.brise(roc, r[2] - temps)

	if d.vivant:
		vie.reprend(d.vie)
		va(d.place + Vector3.UP * 0.05)
		joueur.vol = d.get("vol", false)
		joueur.en_douceur = true                   # il s'était arrêté en l'air : pas de mauvaise surprise
		(joueur.get_node("Vue") as Vue).lacet = d.lacet
	else:
		revient()
	if d.choisi >= 0 and inventaire.sac.cases[d.choisi] != null:
		inventaire.choisit.call_deferred(d.choisi)


var _nouveau_systeme := false           # la partie vient d'une version sans schémas : on l'explique une fois

func apprend_ce_qu_on_a() -> void:
	var l := batiments.toutes().map(func(p: Piece) -> String: return p.quoi)
	var sacs: Array = [inventaire.sac] + batiments.toutes().filter(func(p: Piece) -> bool: return p.sac != null).map(func(p: Piece) -> Sac: return p.sac)
	for s: Sac in sacs:
		for c in s.cases:
			if c != null and Objets.genre(c.quoi) == Objets.Genre.OUTIL:
				l.append(c.quoi)
	progres.connait_deja(l)
	if fait.get("outils", 0) > 0:
		progres.connait_deja(["hache"])
		fait.fabriquer_hache = 1
		fait.fabriquer_pioche = 1
	if progres.connus.has("hache"):
		fait.schema_hache = 1


static var nouvelle := false            # on vient de tout effacer : on entre directement, sans repasser par l'écran titre

func nouvelle_partie() -> void:
	attend_l_ecriture()
	for nom: String in [FICHIER, FICHIER + ".avant", FICHIER + ".neuf"]:
		if FileAccess.file_exists(nom):
			DirAccess.remove_absolute(nom)
	_joue_ici = false
	nouvelle = true
	get_tree().paused = false
	get_tree().change_scene_to_file("res://interface/chargement.tscn")


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_CLOSE_REQUEST:
		enregistre(true)
	elif quoi == NOTIFICATION_EXIT_TREE:
		attend_l_ecriture()
