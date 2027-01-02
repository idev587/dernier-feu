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
	for q: Dictionary in Schemas.LISTE: partie.progres.connus[q.cle] = true
	partie.progres.dons.poids = 40; partie.progres.applique()
	await attends(0.5)
	print("--- départ : ", etat(), "  blé : ", partie.ble._groupes.size(), " carrés, le plus proche à ", snappedf(partie.ble._groupes.map(func(g): return g.position.distance_to(p.global_position)).min(), 1.0), " m")
	if 'schemas' in OS.get_cmdline_user_args():
		await schemas()
	elif not 'corps' in OS.get_cmdline_user_args():
		await cueillette()
		await arbre_et_rocher()
		await eau()
		await maison()
		await agriculture()
		await clavier()
		await confort()
		await vol()
		await le_ciel()
		if not 'court' in OS.get_cmdline_user_args(): await atelier()
		await schemas()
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
			for i in range(-11, 12, 2):
				for j in range(-11, 12, 2):
					if bon and Carte.bouche(x + i, z + j): bon = false
			for q in partie.batiments.libres:
				if Vector2(q.global_position.x - x, q.global_position.z - z).length() < 12.0: bon = false
			for g in partie.batiments.groupes:
				if Vector2(g.base.origin.x - x, g.base.origin.z - z).length() < 20.0: bon = false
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
	for r in Recettes.de("main").filter(func(q): return q.quoi != "longue_vue"):
		for m: String in r.cout: partie.inventaire.ajoute(m, r.cout[m])
		verifie("fabrique " + r.quoi, partie.inventaire.fabrique(r))
	await attends(40.0)
	verifie("les outils sont là", n("hache") == 1 and n("pioche") == 1 and n("faucille") == 1 and n("seau") == 1, etat())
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
			verifie("la hache abat un chêne en 5 coups au plus", coups <= 5 and coups >= 3, [coups, n("planche") - avant])
			await attends(7.0)
			verifie("deux graines d'arbre", n("arbre_chene") == 2, [n("arbre_chene"), n("planche") - avant])
		else:
			var roc: Scans.Roc = null
			for l in partie.vegetation.scans._cases.values():
				for r in l:
					if r.cassable() and not r.est_en_bois() and r.gros > 1.6 and r.gros < 3.0 and Carte.normale(r.place.origin.x, r.place.origin.z).y > 0.97 and Carte.eau(r.place.origin.x, r.place.origin.z) < -50 and partie.vegetation.scans.autour(r.place.origin, 5.0).size() == 1: roc = r; break
				if roc: break
			var ou := roc.place.origin
			for d: float in [0.9, 0.6, 0.3, 0.1, -0.2]:            # on s'approche jusqu'à pouvoir le toucher
				partie.va(ou + Vector3(roc.gros * 0.5 + d, 0.4, 0)); await attends(0.5); await regarde(ou + Vector3.UP * 0.3)
				var r := vue.frappe.vise()
				if not r.is_empty() and vue.frappe.roc_de(r) == roc: break
			var avant := n("pierre"); var coups := 0
			while not roc.casse and coups < 22: await regarde(ou + Vector3.UP * 0.3); await touche("frapper"); await attends(0.9); coups += 1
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
	partie.fenetre.ouvre(feu); await attends(0.1); partie.fenetre.fabrique(Recettes.de("feu").filter(func(r): return r.quoi == "pain")[0]); partie.fenetre.ferme()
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
	var bord := p.global_position                          # au bord de la rivière, les pieds dans l'eau
	var ici := Carte.arrivee
	partie.va(ici + Vector3.UP * 6.0); await attends(2.0)
	print("       tombé de ", ici, " à ", p.global_position, " sol ", Carte.hauteur(ici.x, ici.z))
	verifie("tomber de 6 m fait mal", partie.vie.sante < 95.0 and partie.vie.vivant, partie.vie.sante)
	var objets := partie.inventaire.sac.cases.filter(func(c): return c != null).size()
	var lit: Piece = partie.batiments.libres.filter(func(q): return q.quoi == "lit")[0]
	lit.agit(partie)
	partie.va(bord); await attends(0.3)                     # il meurt les pieds dans l'eau : son sac flotte, on doit pouvoir le reprendre
	partie.vie.perd(500.0, "faim"); await attends(1.5)
	verifie("mort", not partie.vie.vivant and partie.inventaire.sac.est_vide() and p.fige)
	partie.ecran_de_mort.revient(); await attends(0.5)
	verifie("on revient dans son lit", partie.vie.vivant and p.global_position.distance_to(lit.global_position) < 1.5 and not p.fige, p.global_position.distance_to(lit.global_position))
	var sacs: Array = partie.batiments.libres.filter(func(q): return q.quoi == "sac")
	sacs = [sacs.back()] if not sacs.is_empty() else []
	verifie("le sac est resté", sacs.size() == 1 and sacs[0].sac.cases.filter(func(c): return c != null).size() == objets, sacs.size())
	if sacs.size() == 1:
		partie.va(sacs[0].global_position + Vector3(1.2, 0.2, 0)); await attends(1.2); await regarde(sacs[0].global_position + Vector3.UP * 0.2)
		print("     « ", partie.recolte.cible.get("texte"), " »  sac ", sacs[0].global_position, " joueur ", p.global_position, " vise ", vue.frappe.regarde(3.4).get("collider"), " libre ", partie.recolte.libre(), " outil ", partie.inventaire.outil(), " assis ", p.assis)
		await touche("interagir"); await attends(0.2); partie.fenetre.tout_prendre(); await attends(0.1); partie.fenetre.ferme(); await attends(0.3)
		verifie("on reprend tout", partie.inventaire.sac.cases.filter(func(c): return c != null).size() == objets and not is_instance_valid(sacs[0]), etat())

func sauvegarde() -> void:
	print("--- sauvegarde")
	partie.largage.retire()                                # un colis encore fermé ne se garde pas, exprès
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
	verifie("clic droit : on mange", partie.vie.faim > 50.5, partie.vie.faim)
	var libres := partie.batiments.libres.size()
	b = vide.get_global_rect().get_center(); var bord := Vector2(12, 300)
	await souris(b); await souris(b, MOUSE_BUTTON_LEFT, true)
	for k in 6: await souris(b.lerp(bord, (k + 1) / 6.0), 0, true)
	await souris(bord, MOUSE_BUTTON_LEFT, false)
	verifie("lâché dehors : posé par terre", vide.contenu() == null and partie.batiments.libres.size() == libres + 1)
	partie.inventaire.sac.ajoute("planche", 30); partie.inventaire.sac.ajoute("fibre", 30); await attends(0.1)
	var bouton: Button = f._defile.find_children("*", "Button", true, false).filter(func(q: Button) -> bool: return q.text == "Fabriquer")[0]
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


## Les améliorations de la V12.2, et des cas tordus.
func confort() -> void:
	print("--- confort et cas tordus")
	# des pierres à la main sur un rocher
	var roc: Scans.Roc = null
	for l in partie.vegetation.scans._cases.values():
		for r in l:
			if not r.casse and not r.est_en_bois() and r.nom.begins_with("rond") and r.gros > 1.5 and r.gros < 4.0 and Carte.normale(r.place.origin.x, r.place.origin.z).y > 0.97 and Carte.eau(r.place.origin.x, r.place.origin.z) < -50 and partie.vegetation.scans.autour(r.place.origin, 5.0).size() == 1: roc = r; break
		if roc: break
	var ou := roc.place.origin
	if partie.inventaire.choisi >= 0: partie.inventaire.choisit(partie.inventaire.choisi)
	partie.va(ou + Vector3(roc.gros * 0.5 + 0.7, 0.4, 0)); await attends(0.5); await regarde(ou + Vector3.UP * 0.5)
	print("     « ", partie.recolte.cible.get("texte", "rien"), " » ", roc.nom)
	var avant := n("pierre"); await touche("interagir", 4.0)
	verifie("E sur un rocher donne des pierres", n("pierre") - avant >= 4, n("pierre") - avant)
	# F
	partie.vie.faim = 60.0; partie.vie.soif = 90.0; partie.inventaire.sac.ajoute("soupe", 1); partie.inventaire.sac.ajoute("baie_rouge", 5)
	var s := n("soupe"); var baies := partie.inventaire.sac.combien_de("baies"); await touche("manger")
	verifie("F mange ce qui convient", partie.vie.faim > 61.0, [partie.vie.faim, "soupe", s, n("soupe"), "baies", baies, partie.inventaire.sac.combien_de("baies")])
	# une fondation posée sous ses propres pieds
	var plat_ := plat(p.global_position.x + 60, p.global_position.z + 20)
	partie.va(plat_ + Vector3.UP * 0.1); await attends(0.4)
	partie.inventaire.sac.ajoute("planche", 400)
	var f: Piece = await pose("fondation", p.global_position + Vector3(0.05, 0.0, -0.4)); partie.batir.ouvre(false); await attends(0.5)
	verifie("une fondation sous les pieds : on est dessus", f != null and absf(p.global_position.y - f.global_position.y) < 0.12, p.global_position.y - (f.global_position.y if f else 0.0))
	if f == null: return
	var g: Batiments.Groupe = f.groupe; var b := g.base
	# un coffre dessus, puis on enlève la fondation : il ne flotte pas
	partie.va(b * Vector3(0, 0.05, 1.2)); await attends(0.2)
	var coffre: Piece = await pose("coffre", b * Vector3(0, 0, -0.6)); partie.batir.ouvre(false)
	coffre.sac.ajoute("pierre", 12)
	partie.va(b * Vector3(0, 0.6, 4.0)); await attends(0.2)
	partie.batir.demolit(f); await attends(1.5)
	verifie("le coffre descend par terre", is_instance_valid(coffre) and absf(coffre.global_position.y - Carte.hauteur(coffre.global_position.x, coffre.global_position.z)) < 0.25, coffre.global_position.y - Carte.hauteur(coffre.global_position.x, coffre.global_position.z))
	# monter à l'étage par l'escalier
	var autre := plat(b.origin.x + 16, b.origin.z)
	partie.va(autre + Vector3(0, 0.6, 3.5)); await attends(0.3)
	f = await pose("fondation", autre)
	if f == null: return
	g = f.groupe; b = g.base
	partie.va(b * Vector3(0, 0.1, 0)); await attends(0.2)
	await pose("fondation", b * Vector3(3, 0, 0)); await pose("fondation", b * Vector3(-3, 0, 0))
	partie.va(b * Vector3(0, 0.1, 1.0)); await attends(0.2)
	await pose("mur", b * Vector3(4.5, 1.3, 0)); await pose("mur", b * Vector3(3, 1.3, -1.5))
	await pose("plancher", b * Vector3(3, 3, 0))
	partie.va(b * Vector3(-2.5, 0.1, 0)); vue.lacet = b.basis.get_euler().y - PI / 2; vue.tangage = 0.0; await attends(0.2)
	var e: Piece = await pose("escalier", b * Vector3(0, 0.9, 0)); partie.batir.ouvre(false)
	if e:
		print("     l'escalier monte vers ", (b.basis.inverse() * -e.global_basis.z).snappedf(0.1))
		vue.lacet = b.basis.get_euler().y - PI / 2; vue.tangage = 0.0
		Input.action_press("avance")
		for k in 110:
			await process_frame
			if (b.affine_inverse() * p.global_position).y > 2.97: break
		await attends(0.15); Input.action_release("avance"); await attends(0.3)
		var loc := b.affine_inverse() * p.global_position
		verifie("on monte à l'étage en marchant", absf(loc.y - 3.0) < 0.15 and loc.x > 1.4, loc.snappedf(0.1))
	# sac plein : rien ne se perd
	var garde := partie.inventaire.sac.donnees(); var sacs := partie.batiments.libres.filter(func(q): return q.quoi == "sac").size()
	for i in 45: partie.inventaire.sac.cases[i] = {"quoi": "pierre", "combien": 200}
	partie.inventaire.ajoute("pioche", 1, true)
	verifie("sac plein : l'objet fabriqué est posé par terre", partie.batiments.libres.filter(func(q): return q.quoi == "sac").size() == sacs + 1)
	partie.inventaire.sac.reprend(garde)
	# ranger
	partie.inventaire.sac.cases[40] = {"quoi": "fibre", "combien": 7}; partie.inventaire.sac.cases[33] = {"quoi": "fibre", "combien": 5}
	var total := {}
	for c in partie.inventaire.sac.cases:
		if c != null: total[c.quoi] = total.get(c.quoi, 0) + c.combien
	partie.inventaire.sac.trie(Inventaire.BARRE)
	var apres := {}
	for c in partie.inventaire.sac.cases:
		if c != null: apres[c.quoi] = apres.get(c.quoi, 0) + c.combien
	var pareil := total.size() == apres.size()
	for k in total:
		if apres.get(k, 0) != total[k]: pareil = false
	var rang := partie.inventaire.sac.cases.slice(Inventaire.BARRE); var trou := rang.find(null)
	verifie("ranger ne perd rien", pareil and (trou < 0 or rang.slice(trou).all(func(c: Variant) -> bool: return c == null)), [total, apres])
	verifie("la boussole connaît la maison et les sacs", partie.reperes().size() >= 2, partie.reperes().map(func(r): return r[0]))
	partie.va(coffre.global_position + Vector3(0, 0.3, 1.7)); await attends(0.3)
	partie.fenetre.ouvre(coffre); await attends(0.1); partie.fenetre.tout_deposer(); await attends(0.1)
	verifie("tout déposer garde les outils et la nourriture", coffre.sac.combien_de("pierre") > 12 and n("hache") >= 1, [coffre.sac.combien_de("pierre"), n("hache")])
	partie.fenetre.tout_prendre(); partie.fenetre.ferme(); await attends(0.1)
	partie.batiments.enleve(coffre)


func vol() -> void:
	print("--- voler")
	var depart := plat(p.global_position.x + 30, p.global_position.z - 30)
	partie.va(depart + Vector3.UP * 0.1); await attends(0.4)
	partie.vie.sante = 100.0; partie.vie.endurance = 100.0
	await touche("voler"); verifie("P : il vole", p.vol)
	Input.action_press("sauter"); await attends(2.0); Input.action_release("sauter"); await attends(1.0)
	var haut := p.global_position.y - Carte.hauteur(p.global_position.x, p.global_position.z)
	verifie("Espace monte", haut > 20.0, haut)
	var y := p.global_position.y; await attends(1.0)
	verifie("il reste en l'air sans rien faire", absf(p.global_position.y - y) < 0.2, p.global_position.y - y)
	vue.tangage = 0.0; vue.lacet = 0.0
	var la := p.global_position; Input.action_press("avance"); Input.action_press("courir"); await attends(4.0)
	Input.action_release("avance"); Input.action_release("courir")
	verifie("Maj va vite", p.global_position.distance_to(la) > 140.0, p.global_position.distance_to(la))
	verifie("voler ne fatigue pas", partie.vie.endurance > 99.0, partie.vie.endurance)
	Partie.sauve = true; partie.enregistre(true); var d := partie.lis()
	verifie("la sauvegarde sait qu'il vole", d.get("vol", false))
	var sacs := partie.batiments.libres.size(); partie.pose_un_sac([{"quoi": "pierre", "combien": 1}])
	var sac: Piece = partie.batiments.libres.back()
	verifie("un objet jeté en volant tombe par terre", partie.batiments.libres.size() > sacs and sac.global_position.y < p.global_position.y - 10.0 and sac.global_position.y > Carte.hauteur(sac.global_position.x, sac.global_position.z) - 0.1, sac.global_position.y - p.global_position.y)
	await touche("voler"); await attends(6.0)
	verifie("P encore : il redescend sans se faire mal", not p.vol and (p.au_sol or p.nage) and partie.vie.sante > 99.0, [p.vol, p.au_sol, partie.vie.sante])
	verifie("et il est bien sur le sol", p.global_position.y > Carte.hauteur(p.global_position.x, p.global_position.z) - 0.3, p.global_position.y - Carte.hauteur(p.global_position.x, p.global_position.z))
	# en piqué vers le sol, puis au ras de l'eau
	await touche("voler"); Input.action_press("sauter"); await attends(1.5); Input.action_release("sauter")
	vue.tangage = -1.4; Input.action_press("avance"); Input.action_press("courir"); await attends(2.5)
	Input.action_release("avance"); Input.action_release("courir")
	verifie("en piqué, il ne passe pas sous la terre", p.global_position.y > Carte.hauteur(p.global_position.x, p.global_position.z) - 0.3, p.global_position.y - Carte.hauteur(p.global_position.x, p.global_position.z))
	await touche("voler"); await attends(1.5)
	# après ça, une vraie chute fait toujours mal
	partie.vie.sante = 100.0; partie.va(p.global_position + Vector3.UP * 14.0); await attends(3.0)
	verifie("une vraie chute fait toujours mal", partie.vie.sante < 95.0, partie.vie.sante)
	partie.vie.sante = 100.0


func le_ciel() -> void:
	print("--- jour, nuit, pluie, carte, sommeil")
	Partie.sauve = true
	var j: Journee = monde.journee
	verifie("une nouvelle partie commence le matin", Journee.heure > 8.5 and Journee.heure < 12.0, Journee.l_heure())
	for h in 48:                                       # toutes les heures donnent une lumière correcte
		var d := Journee.lumieres(h * 0.5, fmod(h * 0.37, 1.0))
		if d.astre.y < 0.04 or d.force < 0.0 or is_nan(d.exposition) or is_nan(d.astre.x) or d.exposition < 0.5:
			verifie("lumière à %s h" % (h * 0.5), false, d)
	var t := Journee.secondes_jusqu_a(20.0)
	verifie("le jour dure bien 21 minutes en tout", absf(t - (20.0 - Journee.heure) * 90.0) < 4.0, t)
	Journee.heure = 19.95; await attends(8.0)
	verifie("la nuit tombe toute seule", Journee.heure > 20.0, Journee.heure)
	Journee.heure = 23.5; await attends(0.6)
	verifie("la nuit, le soleil n'éclaire plus et la lune oui", monde.get_node("Soleil").light_color.b > monde.get_node("Soleil").light_color.r and monde.get_node("Soleil").light_energy > 0.1, monde.get_node("Soleil").light_energy)
	# la pluie
	var ici := plat(p.global_position.x + 40, p.global_position.z)
	partie.va(ici + Vector3.UP * 0.1); await attends(0.3)
	var c := Batiments.Choix.new(); c.place = Transform3D(Basis.IDENTITY, Vector3(ici.x + 4, Carte.hauteur(ici.x + 4, ici.z), ici.z));
	var champ := partie.batiments.pose("parcelle", c)
	var c2 := Batiments.Choix.new(); c2.place = Transform3D(Basis.IDENTITY, Vector3(ici.x - 4, Carte.hauteur(ici.x - 4, ici.z), ici.z));
	var feu := partie.batiments.pose("feu", c2)
	await attends(0.3)
	verifie("le feu brûle quand il fait beau", feu.foyer.brule())
	champ.culture.pres_de_l_eau = false; champ.culture.eau = 0.0
	Meteo.change(true); Journee.gris = 0.98; await attends(9.0)
	verifie("il pleut", Journee.pluie > 0.9 and Journee.mouille > 0.1, [Journee.pluie, Journee.mouille])
	verifie("la pluie arrose la parcelle", champ.culture.eau > 10.0, champ.culture.eau)
	verifie("la pluie éteint un feu sans toit, qui garde son bois", not feu.foyer.brule() and feu.foyer.bois > 100.0, feu.foyer.bois)
	monde.meteo.eclate(); await attends(0.2)
	Meteo.change(false); Journee.gris = 0.0; await attends(3.0)
	verifie("après la pluie, le feu reprend", feu.foyer.brule() and Journee.pluie < 0.01)
	# la carte
	await touche("carte"); verifie("M ouvre la carte", partie.plan.ouvert and p.fige)
	partie.plan.marque(Vector2(300, 400)); verifie("un clic pose un repère", partie.exploration.repere != Vector3.INF and partie.reperes().any(func(r: Array) -> bool: return r[0] == "repere"))
	partie.plan._zoom = 3.0; partie.plan.regle(); partie.plan.marque(partie.plan.sur_le_cadre(partie.exploration.repere)); verifie("un clic dessus l'enlève, même zoomé", partie.exploration.repere == Vector3.INF)
	partie.plan.marque(Vector2(100, 100))
	await touche("carte"); verifie("M la referme", not partie.plan.ouvert and not p.fige)
	partie.va(Vector3(281, 30, 45)); await attends(1.0)
	verifie("le lac est découvert", partie.exploration.vus.has("lac"), partie.exploration.vus.keys())
	verifie("la carte se dévoile", partie.exploration.vu_ici(281, 45) and partie.exploration.part() < 0.8, partie.exploration.part())
	# la torche
	partie.va(ici + Vector3.UP * 0.1); partie.inventaire.ajoute("flambeau", 1); await attends(0.2)
	var k: int = partie.inventaire.sac.cases.find_custom(func(o: Variant) -> bool: return o != null and o.quoi == "flambeau")
	partie.utilise(k); await attends(2.6)
	verifie("la torche se consume dans la main", partie.inventaire.outil() == "flambeau" and int(partie.inventaire.case_en_main().etat) < 899, partie.inventaire.case_en_main())
	partie.inventaire.case_en_main().etat = 1; await attends(1.5)
	verifie("à la fin, elle s'éteint", partie.inventaire.outil() == "")
	# dormir
	var c3 := Batiments.Choix.new(); c3.place = Transform3D(Basis.IDENTITY, Vector3(ici.x, Carte.hauteur(ici.x, ici.z + 4), ici.z + 4));
	var lit := partie.batiments.pose("lit", c3)
	Journee.heure = 12.0; verifie("à midi, on ne dort pas", lit.texte(partie) == "Dormir ici", lit.texte(partie))
	Journee.heure = 21.0; verifie("le soir, on peut dormir", lit.texte(partie) == "Dormir jusqu'au matin")
	partie.inventaire.ajoute("graine_ble", 1); champ.culture.seme("graine_ble"); champ.culture.eau = 100.0; champ.culture.age = 0.0
	var jour_avant := Journee.jours; var faim := partie.vie.faim; partie.vie.sante = 40.0
	lit.agit(partie); await attends(1.0)
	for i in 20000:
		if not p.fige: break
		await process_frame
	verifie("on se réveille le matin", Journee.heure > 6.4 and Journee.heure < 7.5 and Journee.jours == jour_avant + 1 and not p.fige, [Journee.l_heure(), Journee.jours])
	verifie("on a guéri et un peu faim", partie.vie.sante > 95.0 and partie.vie.faim < faim, [partie.vie.sante, partie.vie.faim])
	verifie("le blé a poussé pendant la nuit", champ.culture.age > 0.4, champ.culture.age)
	# tout est gardé
	Journee.heure = 15.5; partie.enregistre(true); var d := partie.lis()
	verifie("l'heure et la carte sont gardées", absf(d.ciel.heure - 15.5) < 0.05 and "lac" in d.exploration.vus and d.exploration.repere != Vector3.INF, [d.ciel, d.exploration.vus])
	var e := Exploration.new(); e.partie = partie; root.add_child(e); e.reprend(d.exploration)
	verifie("la carte relue est la même", e.vu_ici(281, 45) and absf(e.part() - partie.exploration.part()) < 0.01 and e.vus.has("lac")); e.queue_free()
	for q in [champ, feu, lit]: partie.batiments.enleve(q)
	partie.exploration.repere = Vector3.INF; Journee.heure = 10.0
	partie.vie.sante = 100.0; partie.vie.faim = 90.0; partie.vie.soif = 90.0


func pose_ici(quoi: String, x: float, z: float) -> Piece:
	var c := Batiments.Choix.new()
	c.place = Transform3D(Basis.IDENTITY, Vector3(x, Carte.hauteur(x, z), z))
	return partie.batiments.pose(quoi, c)


func schemas() -> void:
	print("--- schémas, mortier, remèdes, poids, plongée, météorite, poudre")
	var g := partie.progres; var i := partie.inventaire; var v := partie.vie
	partie.batir.ouvre(false); partie.fenetre.ferme()
	var ici := plat(p.global_position.x + 70, p.global_position.z + 40)
	partie.va(ici + Vector3.UP * 0.1); await attends(0.3)
	i.sac.cases.fill(null); i.choisi = -1; i.sac.change.emit()
	# tout objet et toute pièce a un schéma, ou n'en a pas besoin ; et chaque schéma donne quelque chose qui existe
	for q: Dictionary in Schemas.LISTE:
		verifie("schéma " + q.cle, q.donne.all(func(x: String) -> bool: return Pieces.FICHES.has(x) or not Recettes.pour(x).is_empty()) and Schemas.image(q.cle) != null and (not q.has("besoin") or Schemas.fiche(q.besoin).niveau <= q.niveau))
	for q: String in Pieces.ORDRE: verifie("on apprend à bâtir " + q, Schemas.pour(q) != "")
	var total := 0
	for q: Dictionary in Schemas.LISTE: total += q.points
	var gagnes := 0
	for n in range(2, 101): gagnes += Schemas.points_du_niveau(n)
	verifie("au niveau 100, on a pu tout apprendre", gagnes >= total, [gagnes, total])
	verifie("les colis donnent des choses qui existent", Largage.LOTS.all(func(l: Array) -> bool: return Objets.FICHES.has(l[0])))
	# les premiers niveaux viennent vite
	print("     expérience pour passer au niveau suivant : ", range(1, 31, 3).map(func(n: int) -> int: return roundi(Progres.palier(n))))
	# le mortier
	var mortier := pose_ici("mortier", ici.x + 2.5, ici.z); await attends(0.1)
	await regarde(mortier.global_position + Vector3.UP * 0.4)
	verifie("on voit le mortier", partie.recolte.cible.get("texte", "") == "Écraser et mélanger", partie.recolte.cible)
	await touche("interagir"); await attends(0.2); verifie("sa fenêtre s'ouvre", partie.fenetre.ouverte and partie.fenetre.piece == mortier)
	i.ajoute("baie_noire", 25); i.ajoute("champignon", 5); await attends(0.1)
	partie.fenetre.fabrique(Recettes.pour("narcotique"), 5); await attends(15.0)
	verifie("cinq narcotiques d'un coup", n("narcotique") == 5 and n("baie_noire") == 0, etat()); partie.fenetre.ferme()
	i.ajoute("silex", 4); i.ajoute("pierre", 2); i.fabrique(Recettes.pour("poudre_feu")); await attends(2.0)
	verifie("une fournée de poudre à feu en donne deux", n("poudre_feu") == 2, n("poudre_feu"))
	# s'endormir n'importe où
	Journee.heure = 21.0; v.sante = 60.0; var jour := Journee.jours; v.torpeur = 0.0
	partie.mange(ou_est("narcotique")); await attends(0.3); verifie("la torpeur monte", v.torpeur > 40.0, v.torpeur)
	partie.mange(ou_est("narcotique")); await attends(1.0); await reveil()
	verifie("on s'endort par terre jusqu'au matin", Journee.jours == jour + 1 and Journee.heure > 6.0 and Journee.heure < 9.0 and not p.fige, [Journee.jours, Journee.heure])
	Journee.heure = 12.0; v.s_endort.emit(); await attends(1.0); await reveil(); verifie("en plein jour : une sieste de trois heures", Journee.heure > 14.6 and Journee.heure < 16.4, Journee.heure)
	i.ajoute("stimulant", 1); v.torpeur = 80.0; v.endurance = 5.0; partie.mange(ou_est("stimulant")); await attends(0.1)
	verifie("le stimulant réveille", v.torpeur < 21.0 and v.endurance > 90.0 and v.effets.has("vitesse"), [v.torpeur, v.endurance])
	i.ajoute("baume", 1); v.sante = 30.0; partie.mange(ou_est("baume")); verifie("le baume soigne", v.sante > 84.0, v.sante)
	# les coffres à côté
	i.sac.cases.fill(null); i.sac.change.emit()
	var coffre := pose_ici("coffre", ici.x - 3, ici.z); coffre.sac.ajoute("planche", 50); coffre.sac.ajoute("fibre", 50); await attends(0.7)
	i.ajoute("planche", 4)
	verifie("on fabrique avec ce qu'il y a dans le coffre", i.fabrique(Recettes.pour("seau")) and coffre.sac.combien_de("planche") == 44 and n("planche") == 0, [coffre.sac.combien_de("planche"), n("planche")]); await attends(3.0)
	partie.va(plat(ici.x, ici.z + 34) + Vector3.UP * 0.1); await attends(0.7); verifie("de loin, le coffre ne compte plus", i.coffres.is_empty())
	# le poids
	var dons: int = g.dons.poids; g.dons.poids = 0; g.applique(); i.sac.cases.fill(null); i.ajoute("planche", 200); await attends(0.2)
	verifie("50 kg de planches", absf(i.poids - 50.0) < 0.01, i.poids)
	i.ajoute("pierre", 260); await attends(0.2); var la := p.global_position
	Input.action_press("avance"); Input.action_press("courir"); await attends(1.0); Input.action_release("avance"); Input.action_release("courir")
	verifie("trop chargé, on ne court plus", p.charge > 1.0 and p.global_position.distance_to(la) < 4.3, [p.charge, p.global_position.distance_to(la)])
	g.dons.poids = dons; g.applique(); i.sac.cases.fill(null); i.sac.change.emit()
	# un vieux plan, l'oubli
	g.connus.erase("lampe_etoile"); i.ajoute("vieux_plan", 1); partie.utilise(ou_est("vieux_plan")); verifie("un vieux plan apprend le schéma qui manque", g.connus.has("lampe_etoile") and n("vieux_plan") == 0)
	var tout := g.savoir + total; var pts: int = g.points + g.dons.values().reduce(func(a: int, b: int) -> int: return a + b)
	i.ajoute("potion_oubli", 1); partie.mange(ou_est("potion_oubli"))
	verifie("la potion d'oubli rend tout", g.savoir == tout and g.points == pts and g.connus.size() == 2, [g.savoir, tout, g.points, pts, g.connus.size()])
	for q: Dictionary in Schemas.LISTE: g.connus[q.cle] = true
	g.savoir -= total; g.dons.poids = dons; g.applique()
	# les qualités
	var q := [0, 0, 0, 0, 0]
	for k in 4000: q[Objets.tire_une_qualite()] += 1
	print("     qualités sur 4000 outils : ", q)
	i.sac.ajoute("hache", 1, -1, 4); verifie("une hache légendaire dure plus", i.sac.cases[ou_est("hache")].etat == int(Objets.fiche("hache").usure * 2.6), i.sac.cases[ou_est("hache")])
	partie.utilise(ou_est("hache")); await attends(0.5); verifie("et rapporte plus", i.rendement() == 2.6)
	# plonger
	var huitre: Fonds.Trouvable = partie.fonds.tous.filter(func(t: Fonds.Trouvable) -> bool: return not t.coffre and Carte.eau_douce(t.position.x, t.position.z) > -50.0 and t.position.y < Carte.eau(t.position.x, t.position.z) - 2.6)[0]
	print("     ", partie.fonds.tous.size(), " trouvailles au fond, dont ", partie.fonds.tous.filter(func(t: Fonds.Trouvable) -> bool: return t.coffre).size(), " coffres")
	partie.va(Vector3(huitre.position.x + 0.6, Carte.eau(huitre.position.x, huitre.position.z) - 1.3, huitre.position.z)); await attends(0.4); verifie("on nage", p.nage)
	Input.action_press("descendre"); await attends(1.6); await regarde(huitre.global_position + Vector3.UP * 0.2)
	verifie("on plonge et on voit l'huître", p.plonge and partie.recolte.cible.get("quoi", "") == "fond", [p.profondeur, partie.recolte.cible])
	var souffle := v.oxygene; await touche("interagir"); await attends(0.4)
	verifie("l'huître donne des coquilles", n("coquille") >= 2 and not huitre.plein(), n("coquille"))
	await attends(1.0); verifie("l'oxygène descend", v.oxygene < souffle - 2.0 and v.sous_l_eau, v.oxygene)
	v.oxygene = 0.5; var vie := v.sante; await attends(1.5); verifie("sans air, on perd de la vie", v.sante < vie - 3.0, [vie, v.sante])
	Input.action_release("descendre"); Input.action_press("sauter"); await attends(4.0); Input.action_release("sauter")
	verifie("on remonte et on respire", v.oxygene > 60.0 and not v.sous_l_eau, v.oxygene); v.sante = v.sante_max
	# une météorite
	partie.va(ici + Vector3(0, 0.1, -12)); await attends(0.3); var m := partie.meteores
	m.tombe(ici + Vector3(0, 0, -30) if false else plat(ici.x - 30, ici.z - 60)); await attends(6.5)
	verifie("la météorite est tombée", m.pierre != null and m._colonne.visible, m.place)
	i.sac.cases.fill(null); i.choisi = -1; i.sac.change.emit(); i.ajoute("pioche", 1); partie.utilise(ou_est("pioche"))
	partie.va(m.place + Vector3(2.2, 0.4, 0)); await attends(0.5); await regarde(m.pierre.global_position + Vector3.UP * 0.6)
	await touche("frapper"); await attends(0.9); verifie("la pierre ne l'entame pas", n("etoile") == 0 and g.compte.get("meteorite", 0) >= 1)
	i.ajoute("pioche_fer", 1); partie.utilise(ou_est("pioche_fer")); await attends(0.4)
	var coups := 0
	while m.pierre != null and coups < 14: await touche("frapper"); await attends(0.85); coups += 1
	verifie("à la pioche en fer, du métal d'étoile", n("etoile") >= 6 and m.pierre == null, [coups, n("etoile")])
	# un baril de poudre
	var arbre: Vegetation.Plant = null
	for a in partie.vegetation.plants:
		if a.espece == "chene" and not a.coupe and Carte.normale(a.place.x, a.place.z).y > 0.97 and partie.batiments.pieces_autour(a.place, 20.0).is_empty(): arbre = a; break
	partie.va(arbre.place + Vector3(14, 0.3, 0)); await attends(0.6)
	var mur := pose_ici("coffre", arbre.place.x + 3.0, arbre.place.z + 1.0); var baril := pose_ici("baril", arbre.place.x + 1.6, arbre.place.z); await attends(0.2)
	var bois := n("planche"); vie = v.sante; baril.agit(partie); verifie("la mèche brûle", baril.meche > 3.0); await attends(4.4)
	verifie("le baril a sauté, l'arbre tombe, le coffre tient", not is_instance_valid(baril) and partie.vegetation.arbre_pres(arbre.place, 0.5) == null and is_instance_valid(mur) and v.sante == vie, [v.sante, vie])
	await attends(8.0); verifie("et on ramasse le bois", n("planche") > bois + 20, n("planche") - bois)
	i.epingle = "etabli"; await attends(0.2); verifie("l'épingle s'affiche", partie.tableau._epingle.visible)
	i.epingle = ""
	partie.va(ici + Vector3(0, 0.1, 6)); await attends(0.5)


func reveil() -> void:
	var debut := Time.get_ticks_msec()
	while p.fige and Time.get_ticks_msec() - debut < 15000: await process_frame


func ou_est(quoi: String) -> int:
	return partie.inventaire.sac.cases.find_custom(func(c: Variant) -> bool: return c != null and c.quoi == quoi)


func atelier() -> void:
	print("--- niveaux, fer, pierre, cuisine, colis, carnets, brasier")
	var g := partie.progres
	var ici := plat(p.global_position.x - 60, p.global_position.z - 40)
	partie.va(ici + Vector3.UP * 0.1); await attends(0.3)
	var i := partie.inventaire
	i.sac.cases.fill(null); i.choisi = -1; i.sac.change.emit()
	# niveaux
	var avant := g.niveau; var pts := g.points
	g.gagne(Progres.palier(g.niveau) + 1.0)
	verifie("l'expérience fait monter de niveau", g.niveau == avant + 1 and g.points == pts + 1, [g.niveau, g.xp])
	var sante := partie.vie.sante_max
	verifie("un point donne plus de santé", g.depense("sante") and partie.vie.sante_max == sante + 10.0 and g.points == pts)
	verifie("et on voit le nouveau maximum", g.valeur("sante") == "%d" % partie.vie.sante_max, g.valeur("sante"))
	verifie("sans point, on ne peut rien améliorer", g.points > 0 or not g.depense("force"))
	g.points = 5; g.depense("vitesse"); g.depense("force"); g.depense("nourriture"); g.depense("poids"); g.depense("oxygene")
	verifie("vitesse, force, nourriture, poids et oxygène comptent", p.rapide > 1.01 and g.recolte() > 1.04 and partie.vie.faim_max == 110.0 and i.poids_max >= 130.0 and partie.vie.oxygene_max == 120.0, [p.rapide, g.recolte(), partie.vie.faim_max, i.poids_max, partie.vie.oxygene_max])
	g.compte["arbre"] = 4; partie.a_fait("arbre"); verifie("un défi se termine", g.compte.get("defi_arbre", 0) >= 1, g.compte.get("defi_arbre", 0))
	# niveau trop bas pour une pièce
	g.connus.erase("four"); partie.batir.ouvre(true); partie.batir.choisit(Pieces.ORDRE.find("four")); await attends(0.2)
	verifie("le four est bloqué sans son schéma", partie.batir.choix.refus.contains("schéma"), partie.batir.choix.refus)
	g.niveau = 5; g.savoir = 20; verifie("trop bas : on ne peut pas l'apprendre", not g.apprends("four") and g.refus("four") == "Niveau 10", g.refus("four"))
	g.niveau = 12; g.connus.erase("feu"); verifie("il faut d'abord le feu de camp", not g.apprends("four"), g.refus("four"))
	verifie("on apprend le feu puis le four", g.apprends("feu") and g.apprends("four") and g.savoir == 9 and g.connait("four"), g.savoir)
	await touche("barre_2"); verifie("touche 2 : la pierre", partie.batir.quoi() == "fondation_pierre", partie.batir.quoi())
	await touche("barre_8"); verifie("touche 8 : revient au four", partie.batir.quoi() == "four", partie.batir.quoi())
	for k in 40: partie.batir.suivante(1)
	verifie("la molette reste dans la famille", Pieces.famille(partie.batir.quoi()) == 7, partie.batir.quoi())
	partie.batir.ouvre(false)
	g.niveau = 12
	# four
	var four := pose_ici("four", ici.x + 3, ici.z)
	i.ajoute("minerai", 10); i.ajoute("planche", 40)
	partie.fenetre.ouvre(four); await attends(0.2)
	verifie("le four brûle, même sous la pluie", four.foyer.brule() and four.foyer.a_l_abri)
	var fondre: Dictionary = Recettes.LISTE.filter(func(r: Dictionary) -> bool: return r.quoi == "lingot")[0]
	partie.fenetre.fabrique(fondre); partie.fenetre.fabrique(fondre); await attends(11.0)
	verifie("on fond deux lingots", n("lingot") == 2 and n("minerai") == 6, etat())
	partie.fenetre.ferme()
	# marmite et bienfaits
	var marmite := pose_ici("marmite", ici.x + 6, ici.z)
	i.ajoute("baie_rouge", 30); partie.fenetre.ouvre(marmite); await attends(0.2)
	partie.fenetre.fabrique(Recettes.LISTE.filter(func(r: Dictionary) -> bool: return r.quoi == "compote")[0]); await attends(8.0); partie.fenetre.ferme()
	verifie("la compote est prête", n("compote") == 1, etat())
	partie.mange(i.sac.cases.find_custom(func(o: Variant) -> bool: return o != null and o.quoi == "compote")); await attends(0.1)
	verifie("elle donne de la vitesse", partie.vie.effets.has("vitesse"), partie.vie.effets)
	# chaque recette a son image et son objet, chaque pièce sa forme et sa place dans une famille
	for r in Recettes.LISTE: verifie("recette " + r.quoi, Objets.FICHES.has(r.quoi) and Objets.image(r.quoi) != null and r.cout.keys().all(func(q: String) -> bool: return q in ["baies", "moisi"] or Objets.FICHES.has(q)))
	var vues := 0
	for f in Pieces.FAMILLES:
		for q in f[1]: vues += 1; verifie("pièce " + q, Pieces.ORDRE.has(q) and Pieces.solides(q).size() > 0 and Pieces.image(q) != null and Pieces.forme(q) != null)
	verifie("toutes les pièces sont dans une famille", vues == Pieces.ORDRE.size(), vues)
	# tonneau, puits, arrosoir
	var tonneau := pose_ici("tonneau", ici.x, ici.z + 4)
	Meteo.change(true); Journee.gris = 1.0; await attends(12.0); Meteo.change(false); Journee.gris = 0.0
	verifie("le tonneau se remplit sous la pluie", tonneau.eau > 3.0, tonneau.eau)
	tonneau.eau = 50.0; partie.vie.soif = 40.0; tonneau.agit(partie); verifie("on y boit", partie.vie.soif > 50.0 and tonneau.eau < 50.0, [partie.vie.soif, tonneau.eau])
	var puits := pose_ici("puits", ici.x - 5, ici.z)
	i.ajoute("arrosoir", 1); await attends(0.1)
	var a: int = i.sac.cases.find_custom(func(o: Variant) -> bool: return o != null and o.quoi == "arrosoir")
	partie.utilise(a); await attends(0.1); i.case_en_main().etat = 0
	verifie("le puits propose de remplir l'arrosoir", puits.texte(partie).contains("arrosoir"), puits.texte(partie))
	puits.agit(partie); verifie("l'arrosoir est plein", int(i.case_en_main().etat) == 15, i.case_en_main())
	var champs := [pose_ici("parcelle", ici.x - 1.2, ici.z - 3.0), pose_ici("parcelle", ici.x + 1.2, ici.z - 3.0)]
	for ch in champs: ch.culture.pres_de_l_eau = false; ch.culture.eau = 0.0
	partie.va(Vector3(ici.x, Carte.hauteur(ici.x, ici.z) + 0.1, ici.z)); vue.lacet = 0.0; vue.tangage = -0.3; await attends(0.3)
	partie.sert_le_seau(); verifie("l'arrosoir arrose les deux parcelles d'un coup", champs.all(func(ch: Piece) -> bool: return ch.culture.eau > 80.0), champs.map(func(ch: Piece) -> float: return ch.culture.eau))
	var garde := pose_ici("epouvantail", ici.x, ici.z - 5.5); await attends(7.0)
	verifie("l'épouvantail aide les cultures", champs[0].culture.garde())
	# étagère, chaise, lanterne
	var etagere := pose_ici("etagere", ici.x + 3, ici.z + 5); verifie("l'étagère a 18 cases", etagere.sac.cases.size() == 18)
	var chaise := pose_ici("chaise", ici.x + 5, ici.z + 5); chaise.agit(partie); await attends(1.0)
	verifie("on est assis", p.assis and p.global_position.distance_to(chaise.global_position) < 0.8, p.global_position.distance_to(chaise.global_position))
	Input.action_press("avance"); await attends(0.3); Input.action_release("avance"); await attends(0.4)
	verifie("un pas et on se lève, sans être coincé", not p.assis and p.au_sol, [p.assis, p.au_sol])
	var lanterne := pose_ici("lanterne", ici.x + 7, ici.z + 5); await attends(2.0); verifie("la lanterne éclaire", lanterne.foyer._lumiere.light_energy > 0.4, lanterne.foyer._lumiere.light_energy)
	# une maison en pierre
	var gr := Batiments.Groupe.new(); gr.base = Transform3D(Basis.IDENTITY, Vector3(ici.x + 14, Carte.hauteur(ici.x + 14, ici.z) + 0.6, ici.z)); partie.batiments.groupes.append(gr)
	var met := func(quoi: String, cle: Array, mirroir := false) -> Piece:
		var c := Batiments.Choix.new(); c.groupe = gr; c.cle = cle; c.mirroir = mirroir; partie.batiments.oriente(c, Pieces.genre(quoi), 0, 0.0); return partie.batiments.pose(quoi, c)
	met.call("fondation_pierre", ["sol", 0, 0, 0, 0])
	for c in 4: met.call(["mur_pierre", "mur_porte_pierre", "mur_fenetre_pierre", "mur_pierre"][c], Batiments.bord(0, 0, 0, c))
	verifie("une porte tient dans un mur de pierre", partie.batiments.tient(gr, ["porte"] + Batiments.bord(0, 0, 0, 1).slice(1), Pieces.Genre.PORTE))
	met.call("toit_ardoise", ["toit", 0, 0, 1, 0]); await attends(0.2)
	verifie("la maison de pierre tient debout", gr.cases.size() == 6 and partie.batiments.a_l_abri(gr.base.origin + Vector3.UP * 1.5), gr.cases.size())
	# le fer dans la montagne
	var tous := partie.gisements.tous; var pres := INF
	for q in tous: pres = minf(pres, q.global_position.distance_to(Carte.arrivee))
	verifie("il y a du fer sur l'île", tous.size() > 60 and tous.size() < 420, "%d filons, le plus proche à %d m du départ" % [tous.size(), int(pres)])
	var filon: Gisement = tous[0]
	for q in tous:
		if q.global_position.distance_to(Carte.arrivee) < filon.global_position.distance_to(Carte.arrivee): filon = q
	print("      filon : ", filon.global_position)
	i.ajoute("pioche", 1); await attends(0.1); partie.utilise(i.sac.cases.find_custom(func(o: Variant) -> bool: return o != null and o.quoi == "pioche"))
	var fer := n("minerai")
	for k in 8: vue.frappe.frappe_un_gisement(filon, filon.global_position + Vector3.UP * 0.5, Vector3.UP); await process_frame
	verifie("huit coups de pioche vident un filon", filon.reste == 0 and not filon.visible and n("minerai") >= fer + 8, [filon.reste, n("minerai") - fer])
	filon.retour = Partie.temps - 1.0; await attends(4.5); verifie("il revient plus tard", filon.reste == Gisement.SOLIDITE and filon.visible)
	# les carnets : tous posés au sec, à plat, et lisibles
	for c in partie.carnets.tous:
		var q := c.global_position; var pente := Carte.normale(q.x, q.z).y
		verifie("carnet %d (%s)" % [c.numero + 1, Carnets.TEXTES[c.numero][0]], Carte.eau(q.x, q.z) < q.y and pente > 0.80 and partie.vegetation.scans.autour(q, 1.6).is_empty(), [q.snappedf(1), snappedf(pente, 0.01)])
	var carnet: Carnet = partie.carnets.tous[1]
	partie.va(carnet.global_position + Vector3(0, 0.1, 1.6)); await attends(0.5); regarde(carnet.global_position + Vector3.UP * 0.35); await attends(0.3)
	verifie("E propose de lire", partie.recolte.cible.get("quoi", "") == "carnet", partie.recolte.cible)
	await touche("interagir"); await attends(0.2); verifie("la page s'ouvre", partie.carnets._page != null and partie.carnets.lus.has(1))
	await attends(1.0); await touche("interagir"); await attends(0.2); verifie("E la referme", partie.carnets._page == null)
	# un colis
	partie.largage.envoie(3, ici + Vector3(0, 0, 9)); await attends(1.0)
	verifie("un colis descend du ciel", partie.largage.caisse.global_position.y > ici.y + 60.0 and partie.reperes().any(func(r: Array) -> bool: return r[0] == "colis"), partie.largage.caisse.global_position.y - ici.y)
	await attends(27.0); var caisse := partie.largage.caisse
	verifie("il se pose par terre", absf(caisse.global_position.y - Carte.hauteur(caisse.global_position.x, caisse.global_position.z)) < 0.6, caisse.global_position.y)
	verifie("il est bien rempli", caisse.sac.cases.filter(func(o: Variant) -> bool: return o != null).size() >= 7, caisse.sac.cases)
	verifie("il n'est pas dans la sauvegarde", not partie.batiments.donnees().libres.any(func(d: Dictionary) -> bool: return d.quoi == "caisse"))
	partie.va(caisse.global_position + Vector3(0, 0.1, 1.5)); await attends(0.3)
	caisse.agit(partie); await attends(0.2); partie.fenetre.tout_prendre(); await attends(0.1); partie.fenetre.ferme(); await attends(1.0)
	verifie("vidé, il disparaît", not is_instance_valid(partie.largage.caisse) and g.compte.get("balise", 0) == 1)
	for k in 6:
		partie.largage.envoie(); var ou := partie.largage.place
		verifie("place de colis %d" % k, ou != Vector3.INF and Carte.eau(ou.x, ou.z) < ou.y and Carte.normale(ou.x, ou.z).y > 0.9, ou)
		partie.largage.retire(); await process_frame
	# le grand brasier
	var feu := partie.dernier_feu
	partie.va(feu.global_position + Vector3(3.6, 0.2, 2.6)); await attends(1.0)
	verifie("on tient debout à côté du brasier", p.au_sol and not Vie.invincible and partie.vie.vivant, p.global_position)
	regarde(feu.global_position + Vector3.UP * 1.4); await attends(0.3); verifie("E propose de le nourrir", partie.recolte.cible.get("quoi", "") == "dernier_feu", partie.recolte.cible)
	i.sac.cases.fill(null); i.ajoute("planche", 250); i.ajoute("lingot", 12); feu.agit()
	verifie("il prend ce qu'il faut", feu.donne.planche == 200 and feu.donne.lingot == 12 and n("planche") == 50 and not feu.pret(), feu.donne)
	i.ajoute("lingot", 30); feu.agit(); verifie("il est prêt", feu.pret() and n("lingot") == 22, feu.donne)
	feu.agit(); await attends(5.0); verifie("le dernier feu brûle", feu.allume and feu._lumiere.light_energy > 2.0, feu._lumiere.light_energy)
	# la sauvegarde
	partie.enregistre(true); var d := partie.lis()
	verifie("tout est gardé", d.progres.niveau == g.niveau and d.dernier_feu.allume and 1 in d.carnets and d.batiments.libres.any(func(q: Dictionary) -> bool: return q.quoi == "tonneau" and q.eau > 20.0), [d.progres.niveau, d.dernier_feu, d.carnets])
	partie.va(ici + Vector3.UP * 0.1)
	for q in [four, marmite, tonneau, puits, champs[0], champs[1], garde, etagere, chaise, lanterne]: partie.batiments.enleve(q)
	for q in gr.cases.values().duplicate(): if is_instance_valid(q) and gr.cases.values().has(q): partie.batiments.enleve(q)
	i.sac.cases.fill(null); i.choisi = -1; i.sac.change.emit(); partie.vie.effets.clear()
	for don: String in g.dons: g.dons[don] = 40 if don == "poids" else 0
	g.applique()
	partie.vie.sante = 100.0; partie.vie.faim = 90.0; partie.vie.soif = 90.0; Journee.heure = 10.0; partie.largage.reste = INF
	for q in ["planche", "fibre", "pierre", "silex", "banane"]: i.ajoute(q, 12)
	await attends(0.5)
