extends SceneTree
## Joue une vraie partie de survie sans images : cueillir, fabriquer, couper, piocher, bâtir, semer, récolter, cuire, mourir, revenir, sauvegarder.
##   gdl /jeu --fixed-fps 60 -s res://essai/survie.gd
var monde: Node
var p: Personnage
var vue: Vue
var partie: Partie
var rates := 0

func _initialize() -> void:
	Fluidite.actif = false
	Touches.essai = true
	DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	await ouvre()
	Partie.sauve = true
	await attends(0.5)
	print("--- départ : ", etat(), "  blé : ", partie.ble._groupes.size(), " carrés, le plus proche à ", snappedf(partie.ble._groupes.map(func(g): return g.position.distance_to(p.global_position)).min(), 1.0), " m")
	if not 'corps' in OS.get_cmdline_user_args():
		await cueillette()
		await arbre_et_rocher()
		await eau()
		await maison()
		await agriculture()
		await clavier()
	await corps()
	await sauvegarde()
	print("=== ", "TOUT EST BON" if rates == 0 else "%d PROBLÈMES" % rates)
	Partie.sauve = false
	DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	quit()

func ouvre() -> void:
	monde = load("res://monde/monde.tscn").instantiate()
	root.add_child(monde)
	await process_frame
	p = monde.get_node("Personnage"); vue = p.get_node("Vue"); partie = monde.partie
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func verifie(quoi: String, bon: bool, detail: Variant = "") -> void:
	if not bon: rates += 1
	print("  ", "ok   " if bon else "RATÉ ", quoi, "  ", detail)

func etat() -> String:
	var l := {}
	for c in partie.inventaire.sac.cases:
		if c != null: l[c.quoi] = l.get(c.quoi, 0) + c.combien
	return "vie %d endurance %d faim %d soif %d  %s" % [partie.vie.sante, partie.vie.endurance, partie.vie.faim, partie.vie.soif, l]

func attends(s: float) -> void:
	for i in int(s * 60.0): await process_frame

func regarde(ou: Vector3) -> void:
	var d := ou - (p.global_position + Vector3.UP * Vue.YEUX)
	vue.lacet = atan2(-d.x, -d.z)
	vue.tangage = atan2(d.y, Vector2(d.x, d.z).length())
	await attends(0.15)

func touche(nom: String, combien := 0.05) -> void:
	var e := InputEventAction.new(); e.action = nom; e.pressed = true; Input.parse_input_event(e)
	await attends(combien)
	e = InputEventAction.new(); e.action = nom; e.pressed = false; Input.parse_input_event(e)
	await attends(0.05)

func n(q: String) -> int: return partie.inventaire.combien_de(q)

func plat(x0: float, z0: float) -> Vector3:                 # un coin plat et vide, près d'ici
	for r in range(0, 400, 4):
		for a in 16:
			var x := x0 + cos(a * TAU / 16) * r; var z := z0 + sin(a * TAU / 16) * r
			var bon := Carte.hauteur(x, z) > 2.0 and Carte.eau(x, z) < Carte.hauteur(x, z) - 0.5
			for d in [Vector2(7, 0), Vector2(-7, 0), Vector2(0, 7), Vector2(0, -7), Vector2(5, 5), Vector2(-5, -5)]:
				if absf(Carte.hauteur(x + d.x, z + d.y) - Carte.hauteur(x, z)) > 0.9: bon = false
			if bon and partie.vegetation.arbre_pres(Vector3(x, 0, z), 9.0) == null and partie.vegetation.scans.autour(Vector3(x, 0, z), 9.0).is_empty(): return Vector3(x, Carte.hauteur(x, z), z)
	return Vector3.ZERO

func cueillette() -> void:
	print("--- cueillette")
	var f := partie.vegetation.flore
	var vues := {}
	for c in f._carreaux:
		for v in f._carreaux[c].par:
			var e := Flore.espece_de(v)
			if not vues.has(e): vues[e] = f._carreaux[c].par[v]
	for e in vues:
		var t: PackedFloat32Array = vues[e]
		var place := Vector3(t[3], t[7], t[11])
		var ou := place + Vector3(1.1, 0.1, 0.4); ou.y = Carte.hauteur(ou.x, ou.z) + 0.1
		partie.va(ou); f.finis(ou)
		await attends(0.2)
		await regarde(place + Vector3.UP * (0.02 if e in ["cailloux", "branches", "ecorces"] else 0.15))
		var c: Dictionary = partie.recolte.cible
		var avant := etat()
		var la: bool = f.pousse_encore(place.x, place.z)
		await touche("interagir"); await attends(0.5)
		if e in ["cailloux", "fougere", "arbuste"]: verifie("cueille " + e, etat() != avant, [c.get("espece", "rien"), etat()])
	verifie("on ramasse des choses variées", partie.inventaire.sac.cases.filter(func(c): return c != null).size() >= 4, etat())
	var g: Node3D = partie.ble._groupes[0]
	var i := 5
	var place: Vector3 = partie.ble.places[i]
	partie.va(place + Vector3(1.0, 0.1, 0.0)); await attends(0.2); await regarde(place + Vector3.UP * 0.5)
	verifie("on voit le blé sauvage", partie.recolte.cible.get("quoi", "") == "ble", partie.recolte.cible)
	await touche("interagir", 2.5)
	verifie("du blé et des graines", n("ble") >= 2, [n("ble"), n("graine_ble")])
	for b in Vegetation.BUISSONS:
		var c0: Vector2i = partie.vegetation._plan_buissons[b].keys()[0]
		var t: Transform3D = partie.vegetation._plan_buissons[b][c0][0]
		partie.va(t.origin + Vector3(1.8, 0.4, 0.2)); await attends(0.4); await regarde(t.origin + Vector3.UP * 0.6)
		var avant := etat(); var cible: String = partie.recolte.cible.get("texte", "rien")
		await touche("interagir"); await attends(0.4)
		print("     ", b, " → « ", cible, " » ", "a donné" if etat() != avant else "RIEN")

func arbre_et_rocher() -> void:
	print("--- outils")
	for q in {"planche": 60, "fibre": 60, "pierre": 20, "silex": 12}: partie.inventaire.ajoute(q, {"planche": 60, "fibre": 60, "pierre": 20, "silex": 12}[q])
	for r in Recettes.de("main"): verifie("fabrique " + r.quoi, partie.inventaire.fabrique(r))
	await attends(10.0)
	verifie("les quatre outils sont là", n("hache") == 1 and n("pioche") == 1 and n("faucille") == 1 and n("seau") == 1, etat())
	for quoi in ["hache", "pioche"]:
		for i in 45:
			if partie.inventaire.sac.cases[i] != null and partie.inventaire.sac.cases[i].quoi == quoi:
				if partie.inventaire.choisi != i: partie.utilise(i)
				break
		await attends(0.4)
		verifie("en main : " + quoi, vue.frappe.outil == quoi, partie.inventaire.choisi)
		var place: Vector3
		if quoi == "hache":
			for q in partie.vegetation.plants:
				if q.espece == "chene" and Carte.normale(q.place.x, q.place.z).y > 0.97: place = q.place; break
			partie.va(place + Vector3(1.5, 0.2, 0.0)); await attends(0.4); await regarde(place + Vector3.UP * 1.4)
			var avant := n("planche"); var arbres := partie.vegetation.arbre_pres(place, 0.5)
			var coups := 0
			while partie.vegetation.arbre_pres(place, 0.5) != null and coups < 12:
				await touche("frapper"); await attends(0.85); coups += 1
			verifie("la hache abat un chêne en 5 coups", coups == 5, [coups, n("planche") - avant])
			await attends(7.0)
			verifie("deux graines d'arbre", n("arbre_chene") == 2, [n("arbre_chene"), n("planche") - avant])
		else:
			var roc: Scans.Roc = null
			for l in partie.vegetation.scans._cases.values():
				for r in l:
					if r.cassable() and not r.est_en_bois() and r.gros > 1.6 and r.gros < 3.0 and Carte.normale(r.place.origin.x, r.place.origin.z).y > 0.97 and Carte.eau(r.place.origin.x, r.place.origin.z) < -50: roc = r; break
				if roc: break
			var ou := roc.place.origin
			partie.va(ou + Vector3(roc.gros * 0.5 + 0.9, 0.4, 0)); await attends(0.5); await regarde(ou + Vector3.UP * 0.4)
			var avant := n("pierre"); var coups := 0
			while not roc.casse and coups < 22: await touche("frapper"); await attends(0.9); coups += 1
			verifie("la pioche casse un rocher", roc.casse, [roc.nom, snappedf(roc.gros, 0.1), "coups", coups, "/", roc.solidite(), "pierres", n("pierre") - avant, "silex", n("silex")])
	# faucille
	for i in 45:
		if partie.inventaire.sac.cases[i] != null and partie.inventaire.sac.cases[i].quoi == "faucille": partie.utilise(i); break
	var g: Vector3 = partie.ble.places[BleSauvage.PAR_PLAQUE + 3]
	partie.va(g + Vector3(1.6, 0.1, 0)); await attends(0.4); await regarde(g + Vector3.UP * 0.3)
	var b := n("ble")
	await touche("frapper"); await attends(0.8)
	verifie("la faucille fauche plusieurs plants", n("ble") - b >= 4, n("ble") - b)

func eau() -> void:
	print("--- eau")
	partie.vie.soif = 40.0
	var e: Array = Carte.infos.etangs[0].centre if Carte.infos.has("etangs") and Carte.infos.etangs[0] is Dictionary else [Carte.infos.lac.centre[0], Carte.infos.lac.centre[1]]
	var ou := Vector3(e[0], 0, e[1])
	var milieu := ou; var vers := Vector3.RIGHT
	for a in 16:
		vers = Vector3(cos(a * TAU / 16), 0, sin(a * TAU / 16)); ou = milieu
		while Carte.eau_douce(ou.x, ou.z) > -50.0: ou += vers * 0.25
		ou += vers * 0.5
		if partie.vegetation.scans.autour(ou, 3.0).is_empty() and partie.vegetation.arbre_pres(ou, 3.0) == null and Carte.hauteur(ou.x, ou.z) - Carte.eau_douce(ou.x - vers.x, ou.z - vers.z) < 0.6: break
	partie.va(Vector3(ou.x, Carte.hauteur(ou.x, ou.z) + 0.1, ou.z)); await attends(0.3)
	await regarde(Vector3(ou.x - vers.x * 1.4, Carte.eau_douce(ou.x - vers.x * 1.4, ou.z - vers.z * 1.4), ou.z - vers.z * 1.4))
	verifie("on voit l'eau", partie.recolte.cible.get("quoi", "") == "eau", partie.recolte.cible)
	if partie.inventaire.choisi >= 0: partie.inventaire.choisit(partie.inventaire.choisi)
	await attends(0.2)
	var s := partie.vie.soif
	await touche("interagir", 1.0)
	verifie("on boit", partie.vie.soif > s + 20.0, partie.vie.soif)
	for i in 45:
		if partie.inventaire.sac.cases[i] != null and partie.inventaire.sac.cases[i].quoi == "seau": partie.utilise(i); break
	await attends(0.4)
	await touche("frapper"); await attends(0.5)
	verifie("le seau se remplit", partie.inventaire.case_en_main().etat == 5, partie.inventaire.case_en_main())

func pose(quoi: String, cible: Vector3, tours := 0) -> Piece:
	partie.batir.ouvre(true); partie.batir.choisit(Pieces.ORDRE.find(quoi)); partie.batir.tours = tours
	await regarde(cible); await attends(0.1)
	var c := partie.batir.choix
	var avant := partie.batiments.toutes()
	partie.batir._attente = 0.0; partie.batir.pose()
	var bon := partie.batiments.toutes().size() == avant.size() + 1
	verifie("pose " + quoi, bon, [c.refus, c.cle, partie.batiments.toutes().size()])
	return partie.batiments.toutes().filter(func(q): return not q in avant)[0] if bon else null

func maison() -> void:
	print("--- maison")
	partie.inventaire.sac.ajoute("planche", 900); partie.inventaire.sac.ajoute("fibre", 280); partie.inventaire.sac.ajoute("pierre", 40)
	var ou := plat(Carte.arrivee.x, Carte.arrivee.z)
	partie.va(ou + Vector3(0, 0.1, 4.5)); await attends(0.4); vue.lacet = 0.0; await attends(0.1)
	await pose("fondation", ou)
	var g := partie.batiments.groupes[0]
	var c := g.base.origin
	await pose("fondation", c + g.base.basis * Vector3(3, 0, 0))
	partie.va(c + g.base.basis * Vector3(1.5, 0.1, 0)); await attends(0.2)
	await pose("fondation", c + g.base.basis * Vector3(0, 0, -3))
	await pose("fondation", c + g.base.basis * Vector3(3, 0, -3))
	partie.va(c + g.base.basis * Vector3(0, 0.1, 0.4)); await attends(0.2)
	verifie("une seule maison de 4 fondations", partie.batiments.groupes.size() == 1 and g.cases.size() == 4, g.cases.keys())
	await pose("perron", c + g.base.basis * Vector3(0, -0.1, 2.2))
	# on monte par le perron
	partie.batir.ouvre(false)
	partie.va(c + g.base.basis * Vector3(0, 0.2, 0.2) ); await attends(0.4)
	verifie("debout sur le plancher", absf(p.global_position.y - c.y) < 0.12, p.global_position.y - c.y)
	var dedans := c + g.base.basis * Vector3(1.5, 0, -1.5)
	partie.va(dedans + Vector3.UP * 0.1); await attends(0.3)
	await pose("mur_porte", c + g.base.basis * Vector3(0, 1.3, 1.5))
	await pose("porte", c + g.base.basis * Vector3(0, 1.3, 1.5))
	await pose("mur_fenetre", c + g.base.basis * Vector3(3, 1.3, 1.5))
	for m in [Vector3(4.5, 1.3, 0), Vector3(4.5, 1.3, -3), Vector3(3, 1.3, -4.5), Vector3(0, 1.3, -4.5), Vector3(-1.5, 1.3, -3), Vector3(-1.5, 1.3, 0)]: await pose("mur", c + g.base.basis * m)
	for m in [Vector3(0, 3.6, 0), Vector3(3, 3.6, 0), Vector3(0, 3.6, -3), Vector3(3, 3.6, -3)]: await pose("toit", c + g.base.basis * m)
	var pentes := {}
	for cle in g.cases:
		if cle[0] == "toit": pentes[cle] = posmod(roundi((g.cases[cle].global_basis.get_euler().y - g.base.basis.get_euler().y) / (PI / 2)), 4)
	verifie("le toit a deux pentes", pentes.values().count(0) == 2 and pentes.values().count(2) == 2, pentes)
	partie.batir.ouvre(false)
	# les pignons, de dehors
	for cote in [[-1.5, -6.0], [4.5, 9.0]]:
		partie.va(c + g.base.basis * Vector3(cote[1], 0, -1.5) + Vector3.UP * 0.6); await attends(0.5)
		for z in [0.0, -3.0]: await pose("pignon", c + g.base.basis * Vector3(cote[0], 3.7, z))
	for cle in g.cases:
		if g.cases[cle].quoi == "pignon": print("     pignon ", cle, " miroir ", g.cases[cle].mirroir, " haut vers ", (g.base.basis.inverse() * g.cases[cle].global_basis.x * (-1.0 if g.cases[cle].mirroir else 1.0)).snappedf(0.1), " façade ", (g.base.basis.inverse() * g.cases[cle].global_basis.z).snappedf(0.1))
	partie.batir.ouvre(false)
	partie.va(dedans + Vector3.UP * 0.1); await attends(0.3)
	await pose("coffre", c + g.base.basis * Vector3(3.6, 0.0, 0.7))
	await pose("lit", c + g.base.basis * Vector3(3.3, 0.0, -3.0))
	partie.batir.ouvre(false)
	# la porte
	var porte: Piece = g.cases[["porte", 0, 0, 0, 1]]
	partie.va(c + g.base.basis * Vector3(0, 0.1, -0.4)); await attends(0.2); await regarde(c + g.base.basis * Vector3(0, 1.2, 1.5))
	verifie("on voit la porte", partie.recolte.cible.get("texte", "") == "Ouvrir", partie.recolte.cible)
	await touche("interagir"); await attends(0.8)
	verifie("elle s'ouvre", porte.ouverte)
	vue.lacet = g.base.basis.get_euler().y + PI; vue.tangage = 0.0
	Input.action_press("avance"); await attends(1.6); Input.action_release("avance")
	var loc := g.base.affine_inverse() * p.global_position
	verifie("on sort par la porte et on descend", loc.z > 3.5, loc.snappedf(0.1))
	vue.lacet = g.base.basis.get_euler().y
	Input.action_press("avance"); await attends(1.8); Input.action_release("avance")
	loc = g.base.affine_inverse() * p.global_position
	verifie("on rentre sans sauter", loc.z < 0.5 and absf(loc.y) < 0.15, loc.snappedf(0.1))
	# coffre
	var coffre: Piece = partie.batiments.libres.filter(func(q): return q.quoi == "coffre")[0]
	partie.fenetre.ouvre(coffre); await attends(0.2)
	verifie("le coffre s'ouvre", partie.fenetre.ouverte and partie.fenetre._autres.size() == 36 and p.fige)
	var avant := n("pierre")
	partie.fenetre.envoie(partie.fenetre._cases.filter(func(q): return q.contenu() != null and q.contenu().quoi == "pierre")[0]); await attends(0.1)
	verifie("on y range des pierres", coffre.sac.combien_de("pierre") > 0 and n("pierre") < avant, [coffre.sac.combien_de("pierre"), n("pierre")])
	partie.fenetre.ferme()
	# démonter un mur porteur : ce qui tient dessus tombe
	var total := g.cases.size()
	partie.batir.demolit(g.cases[["mur", 1, 0, 0, 0]])
	verifie("démonter un mur fait tomber son pignon", total - g.cases.size() == 2, total - g.cases.size())
	partie.va(dedans + Vector3.UP * 0.1); await attends(0.2)
	await pose("mur", c + g.base.basis * Vector3(4.5, 1.3, 0))
	partie.batir.ouvre(false)

func agriculture() -> void:
	print("--- agriculture et feu")
	var g := partie.batiments.groupes[0]
	var ou := plat(g.base.origin.x + 26, g.base.origin.z + 6)
	partie.inventaire.sac.ajoute("pierre", 30)
	partie.va(ou + Vector3(0, 0.1, 2.6)); await attends(0.5)
	var parcelle: Piece = await pose("parcelle", ou)
	await pose("feu", ou + Vector3(2.6, 0, 0.6))
	await pose("compost", ou + Vector3(-2.7, 0, 0.4))
	partie.batir.ouvre(false)
	if parcelle == null: return
	partie.fenetre.ouvre(parcelle); await attends(0.1); partie.fenetre.seme("graine_ble"); await attends(0.1)
	verifie("semé", parcelle.culture.graine == "graine_ble")
	await regarde(parcelle.global_position + Vector3.UP * 0.3)
	var eau := parcelle.culture.eau
	for i in 45:
		if partie.inventaire.sac.cases[i] != null and partie.inventaire.sac.cases[i].quoi == "seau" and partie.inventaire.choisi != i: partie.utilise(i)
	await attends(0.4); await touche("frapper"); await attends(0.3)
	if parcelle.culture.eau <= 0.0: print("     cible ", partie.recolte.cible, " main ", partie.inventaire.case_en_main())
	verifie("arrosé au seau", parcelle.culture.eau > eau + 10.0 or parcelle.culture.pres_de_l_eau, [parcelle.culture.eau, parcelle.culture.texte(partie), parcelle.culture.etat()])
	parcelle.culture.age = 0.995; await attends(4.0)
	verifie("mûr", parcelle.culture.mure(), parcelle.culture.etat())
	var b := n("ble"); partie.recolte.cherche(); print("     « ", partie.recolte.cible.get("texte"), " »")
	await touche("interagir"); await attends(0.3)
	verifie("récolté", n("ble") > b + 5, n("ble") - b)
	var feu: Piece = partie.batiments.libres.filter(func(q): return q.quoi == "feu")[0]
	partie.fenetre.ouvre(feu); await attends(0.1); partie.fenetre.fabrique(Recettes.de("feu")[0]); partie.fenetre.ferme()
	await attends(6.5)
	verifie("du pain", n("pain") == 1, etat())
	partie.vie.faim = 30.0
	for i in 45:
		if partie.inventaire.sac.cases[i] != null and partie.inventaire.sac.cases[i].quoi == "pain": partie.utilise(i); break
	verifie("on le mange", partie.vie.faim > 60.0 and n("pain") == 0, partie.vie.faim)
	# un arbre à planter
	var libre := plat(ou.x + 40, ou.z)
	partie.va(libre + Vector3(0, 0.1, 0.0)); await attends(0.2)
	for i in 45:
		if partie.inventaire.sac.cases[i] != null and partie.inventaire.sac.cases[i].quoi == "arbre_chene": partie.utilise(i); break
	await regarde(libre + Vector3(1.0, 0, 3.0)); await attends(0.1)
	partie.batir._attente = 0; print("     refus : ", partie.batir.choix.refus); partie.batir.pose(); await attends(0.2)
	var jeune: Array = partie.batiments.libres.filter(func(q): return q.quoi == "jeune")
	verifie("un arbre planté", jeune.size() == 1 and n("arbre_chene") == 1)
	partie.batir.ouvre(false)
	if jeune.size() == 1:
		var place: Vector3 = jeune[0].global_position
		jeune[0].age = 0.9999; await attends(1.0)
		var a := partie.vegetation.arbre_pres(place, 0.5)
		verifie("il devient un vrai arbre", a != null and a.noeuds.size() > 0, a)

func corps() -> void:
	print("--- corps")
	partie.vie.endurance = 100.0; partie.va(Carte.arrivee + Vector3.UP * 0.1); vue.lacet = deg_to_rad(163.0); vue.tangage = 0.0; await attends(0.3)
	Input.action_press("avance"); Input.action_press("courir"); await attends(3.0)
	print("       sol ", Carte.hauteur(p.global_position.x, p.global_position.z), " eau ", Carte.eau(p.global_position.x, p.global_position.z), " prof ", p.profondeur, " essouffle ", partie.vie.essouffle, " devant ", vue.frappe.regarde(3.0), " lacet ", vue.lacet)
	print("       vitesse ", p.vitesse_au_sol(), " course ", p.en_course, " figé ", p.fige, " à ", p.global_position)
	verifie("courir fatigue", partie.vie.endurance < 90.0, partie.vie.endurance)
	Input.action_release("avance"); Input.action_release("courir"); await attends(3.0)
	verifie("on récupère", partie.vie.endurance > 90.0, partie.vie.endurance)
	var ici := p.global_position
	partie.va(ici + Vector3.UP * 6.0); await attends(2.0)
	print("       tombé de ", ici, " à ", p.global_position, " sol ", Carte.hauteur(ici.x, ici.z))
	verifie("tomber de 6 m fait mal", partie.vie.sante < 95.0 and partie.vie.vivant, partie.vie.sante)
	var objets := partie.inventaire.sac.cases.filter(func(c): return c != null).size()
	var lit: Piece = partie.batiments.libres.filter(func(q): return q.quoi == "lit")[0]
	lit.agit(partie)
	partie.vie.perd(500.0, "faim"); await attends(1.5)
	verifie("mort", not partie.vie.vivant and partie.inventaire.sac.est_vide() and p.fige)
	partie.ecran_de_mort.revient(); await attends(0.5)
	verifie("on revient dans son lit", partie.vie.vivant and p.global_position.distance_to(lit.global_position) < 1.5 and not p.fige, p.global_position.distance_to(lit.global_position))
	var sacs: Array = partie.batiments.libres.filter(func(q): return q.quoi == "sac")
	sacs = [sacs.back()] if not sacs.is_empty() else []
	verifie("le sac est resté", sacs.size() == 1 and sacs[0].sac.cases.filter(func(c): return c != null).size() == objets, sacs.size())
	if sacs.size() == 1:
		partie.va(sacs[0].global_position + Vector3(1.2, 0.2, 0)); await attends(0.3); await regarde(sacs[0].global_position + Vector3.UP * 0.2)
		print("     « ", partie.recolte.cible.get("texte"), " »")
		await touche("interagir"); await attends(0.2); partie.fenetre.tout_prendre(); await attends(0.1); partie.fenetre.ferme(); await attends(0.3)
		verifie("on reprend tout", partie.inventaire.sac.cases.filter(func(c): return c != null).size() == objets and not is_instance_valid(sacs[0]), etat())

func sauvegarde() -> void:
	print("--- sauvegarde")
	var avant := [partie.batiments.toutes().size(), partie.inventaire.sac.donnees(), partie.vie.faim, p.global_position, partie._etape, Partie.temps]
	var coupes := partie.vegetation.abattus().size()
	var t0 := Time.get_ticks_usec(); partie.enregistre(); print("     enregistrer : ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	await vitesses()
	print("     fichier : ", FileAccess.get_file_as_bytes(Partie.FICHIER).size() / 1024, " Ko")
	partie._joue_ici = false
	monde.queue_free(); await attends(0.2)
	await ouvre(); await attends(0.5)
	verifie("toutes les constructions reviennent", partie.batiments.toutes().size() == avant[0], [avant[0], partie.batiments.toutes().size()])
	verifie("le sac aussi", str(partie.inventaire.sac.donnees()) == str(avant[1]))
	verifie("au même endroit", p.global_position.distance_to(avant[3]) < 0.6, [p.global_position, avant[3]])
	verifie("les arbres coupés restent coupés", partie.vegetation.plants.filter(func(q): return q.coupe).size() == coupes and coupes > 0, coupes)
	verifie("l'objectif aussi", partie._etape == avant[4], partie.objectif())
	verifie("le lit", partie.lit != null)
	verifie("le sac posé par terre garde son contenu", partie.batiments.libres.filter(func(q): return q.quoi == "sac").all(func(q): return not q.sac.est_vide()))
	# le même après une nouvelle partie
	Partie.sauve = false; partie._joue_ici = false; monde.queue_free(); await attends(0.2); await ouvre(); await attends(0.3)
	verifie("une nouvelle partie repart de zéro", partie.batiments.toutes().is_empty() and partie.inventaire.sac.est_vide() and partie.objectif().begins_with("Frappe"), Partie.temps)


## Combien de temps prennent les calculs faits à chaque image.
func vitesses() -> void:
	var t := Time.get_ticks_usec()
	for i in 50: partie.recolte.cherche()
	print("     chercher ce qu'on regarde : ", (Time.get_ticks_usec() - t) / 50000.0, " ms")
	var g := partie.batiments.groupes[0]
	var pleins := Batiments.Groupe.new(); pleins.base = Transform3D(Basis.IDENTITY, p.global_position)
	var q: Piece = g.cases.values()[0]
	var mur: Piece = g.cases.values().filter(func(x): return x.quoi == "mur")[0]
	for i in 8:
		for j in 8:
			pleins.cases[["sol", i, j, 0, 0]] = q
			for c in 4: pleins.cases[Batiments.bord(i, j, 0, c)] = mur
	partie.batiments.groupes.append(pleins)
	for quoi in ["mur", "toit", "fondation"]:
		t = Time.get_ticks_usec()
		for i in 10: partie.batiments.cherche(quoi, vue.camera.global_position, -vue.camera.global_basis.z, 0, 0.0)
		print("     placer un ", quoi, " dans une maison de ", pleins.cases.size(), " pièces : ", (Time.get_ticks_usec() - t) / 10000.0, " ms")
	partie.batiments.groupes.erase(pleins)


var _souris := Vector2.ZERO

func souris(ou: Vector2, bouton := 0, appuie := false) -> void:
	var e: InputEventMouse
	if bouton == 0:
		e = InputEventMouseMotion.new(); e.relative = ou - _souris; e.button_mask = MOUSE_BUTTON_MASK_LEFT if appuie else 0
	else:
		e = InputEventMouseButton.new(); e.button_index = bouton; e.pressed = appuie; e.button_mask = MOUSE_BUTTON_MASK_LEFT if appuie else 0
	e.position = ou; e.global_position = ou; _souris = ou
	root.push_input(e, true)
	await process_frame

## De vraies touches et une vraie souris, comme un joueur.
func clavier() -> void:
	print("--- clavier et souris")
	var f := partie.fenetre
	await touche("inventaire"); verifie("Tab ouvre le sac", f.ouverte)
	await attends(0.1)
	var pleine: Case = f._cases.filter(func(c): return c.contenu() != null and c.contenu().quoi == "planche")[0]
	var vide: Case = f._cases.filter(func(c): return c.contenu() == null and c.numero > 20)[0]
	var a := pleine.get_global_rect().get_center(); var b := vide.get_global_rect().get_center()
	print("     cases en ", a, " et ", b, " fenêtre ", root.size)
	var combien: int = pleine.contenu().combien
	await souris(a); await souris(a, MOUSE_BUTTON_LEFT, true)
	for k in 6: await souris(a.lerp(b, (k + 1) / 6.0), 0, true)
	await souris(b, MOUSE_BUTTON_LEFT, false)
	verifie("on glisse un objet dans une autre case", pleine.contenu() == null and vide.contenu() != null and vide.contenu().combien == combien, [pleine.contenu(), vide.contenu()])
	var baies: Array = f._cases.filter(func(c): return c.contenu() != null and c.contenu().quoi.begins_with("baie"))
	partie.vie.faim = 50.0
	var c0 := (baies[0] as Case).get_global_rect().get_center()
	await souris(c0); await souris(c0, MOUSE_BUTTON_RIGHT, true); await souris(c0, MOUSE_BUTTON_RIGHT, false)
	verifie("clic droit : on mange", partie.vie.faim > 51.0, partie.vie.faim)
	var libres := partie.batiments.libres.size()
	b = vide.get_global_rect().get_center(); var bord := Vector2(12, 300)
	await souris(b); await souris(b, MOUSE_BUTTON_LEFT, true)
	for k in 6: await souris(b.lerp(bord, (k + 1) / 6.0), 0, true)
	await souris(bord, MOUSE_BUTTON_LEFT, false)
	verifie("lâché dehors : posé par terre", vide.contenu() == null and partie.batiments.libres.size() == libres + 1)
	var bouton: Button = f._droite.find_children("*", "Button", true, false)[0]
	partie.inventaire.sac.ajoute("planche", 30); partie.inventaire.sac.ajoute("fibre", 30); await attends(0.1)
	bouton = f._droite.find_children("*", "Button", true, false)[0]
	var d := bouton.get_global_rect().get_center(); var pioches := n("pioche")
	await souris(d); await souris(d, MOUSE_BUTTON_LEFT, true); await souris(d, MOUSE_BUTTON_LEFT, false)
	await attends(2.4)
	verifie("le bouton fabrique une pioche", n("pioche") == pioches + 1, n("pioche"))
	await touche("pause"); verifie("Échap ferme le sac, sans mettre en pause", not f.ouverte and not paused)
	await touche("construire"); verifie("B ouvre la construction", partie.batir.ouvert)
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_WHEEL_DOWN; e.pressed = true
	var avant := partie.batir.choisie
	Input.parse_input_event(e); await attends(0.05)
	verifie("la molette change de pièce", partie.batir.choisie == posmod(avant + 1, Pieces.ORDRE.size()), partie.batir.quoi())
	await touche("tourner"); verifie("R tourne", partie.batir.tours == 1)
	await touche("pause"); verifie("Échap ferme la construction", not partie.batir.ouvert and not paused)
	await touche("barre_1"); await attends(0.1); var un := vue.frappe.outil
	await touche("barre_1"); await attends(0.1); print("     touche 1 : « ", un, " » puis « ", vue.frappe.outil, " »")
	verifie("la touche 1 prend et range l'outil", un != vue.frappe.outil)
	Input.parse_input_event(e); await attends(0.05); verifie("la molette prend un outil", vue.frappe.outil != "", vue.frappe.outil)
	# démonter avec X
	var ou := plat(p.global_position.x + 25, p.global_position.z)
	partie.va(ou + Vector3(0, 0.1, 2.5)); await attends(0.3)
	var t: Piece = await pose("torche", ou); partie.batir.ouvre(false)
	await regarde(ou + Vector3.UP * 0.8); var total := partie.batiments.libres.size()
	await touche("demonter", 1.1); verifie("X gardé enfoncé démonte", partie.batiments.libres.size() == total - 1)
	await touche("pause"); verifie("Échap met en pause", paused)
	var pa: Pause = monde.get_children().filter(func(q): return q is Pause)[0]; pa.reprend(); await attends(0.05)
	verifie("et on reprend", not paused)
