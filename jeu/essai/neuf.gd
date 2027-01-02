extends "res://essai/survie.gd"
## Tout ce que la version 15 ajoute : pelle, habits, échelle, forge, serre, arroseur, confort, feux d'artifice...
##   gdl /jeu --fixed-fps 60 -s res://essai/neuf.gd [-- nom de la partie à essayer]

func _initialize() -> void:
	Fluidite.actif = false; Touches.essai = true
	DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	await ouvre()
	Partie.sauve = true
	await attends(0.5)
	var voulu := OS.get_cmdline_user_args()
	for nom: String in ["catalogue", "apprendre", "habits", "creuser", "ateliers", "ranger", "murs", "echelle_", "portillon", "jardin", "dodo", "fete", "outils", "potions", "chemin", "reprise"]:
		if not voulu.is_empty() and not nom in voulu: continue
		print("--- ", nom)
		for q: Dictionary in Schemas.LISTE: partie.progres.connus[q.cle] = true
		partie.batir.ouvre(false); partie.fenetre.ferme(); partie.inventaire.sac.cases.fill(null); partie.inventaire.choisi = -1; partie.inventaire.sac.change.emit()
		partie.vie.effets.clear(); partie.vie.sante = partie.vie.sante_max; partie.vie.faim = 80.0; partie.vie.soif = 80.0; Journee.heure = 11.0
		for q: Piece in partie.batiments.toutes(): if is_instance_valid(q) and not q.is_queued_for_deletion(): partie.batiments.enleve(q)
		await attends(0.1)
		await call(nom)
	print("=== ", "TOUT EST BON" if rates == 0 else "%d PROBLÈMES" % rates)
	Partie.sauve = false
	DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	quit()

func recette(q: String) -> Dictionary: return Recettes.pour(q)

func case_de(q: String) -> int: return partie.inventaire.sac.cases.find_custom(func(c: Variant) -> bool: return c != null and c.quoi == q)

## Peut-on vraiment tout obtenir, en partant des mains nues ?
func catalogue() -> void:
	var a := {"planche": true}
	for e: String in Recolte.GAINS:
		for g: Array in Recolte.GAINS[e]: a["baie_rouge" if g[0] == "baie" else "graine_rouge" if g[0] == "graine_baie" else g[0]] = true
	for c: String in Recolte.COULEURS: a["baie_" + c] = true; a["graine_" + c] = true
	for q: String in ["baie_noire", "baie_blanche", "resine", "champignon", "cristal", "vieux_plan", "pomme", "coco", "coquille", "perle", "pierre", "silex", "minerai", "lait", "oeuf", "oeuf_feconde", "viande", "volaille", "cuir", "plume", "branchage", "viande_noble", "griffe", "moisi", "viande_avariee"]: a[q] = true
	var lieux := {"main": true}; var pieces := {}
	for tour in 30:
		if lieux.size() and pieces.has("mortier") and a.has("pioche_fer"): a["etoile"] = true
		if a.has("pelle"): a["argile"] = true; a["sable"] = true
		if pieces.has("parcelle"):
			for g: String in Culture.PLANTES:
				if a.has(g):
					for d: Array in Culture.PLANTES[g].donne: a[d[0]] = true
		for r: Dictionary in Recettes.LISTE:
			if lieux.has(r.ou) and r.cout.keys().all(func(q: String) -> bool: return q == "baies" or a.has(q)): a[r.quoi] = true
		for q: String in Pieces.ORDRE:
			if Pieces.FICHES[q].cout.keys().all(func(m: String) -> bool: return m == "baies" or a.has(m)):
				pieces[q] = true
				if Recettes.atelier(q) != "": lieux[Recettes.atelier(q)] = true
	for r: Dictionary in Recettes.LISTE: if not a.has(r.quoi): verifie("on peut obtenir " + r.quoi, false, r)
	for q: String in Pieces.ORDRE: if not pieces.has(q): verifie("on peut bâtir " + q, false, Pieces.FICHES[q].cout)
	for q: String in Objets.FICHES:
		if not a.has(q) and not Objets.FICHES[q].genre in [Objets.Genre.ARBRE]: print("     sans source connue : ", q)
		if Objets.image(q) == null or Objets.aide(q) == "": verifie("image et aide de " + q, false, Objets.aide(q))
	for q: String in Pieces.ORDRE:
		if Pieces.image(q) == null or Pieces.solides(q).is_empty(): verifie("pièce " + q, false)
		if Schemas.pour(q) == "" and not q in ["x"]: print("     pièce sans schéma : ", q)
	for q: Dictionary in Schemas.LISTE:
		for d: String in q.donne: if not Pieces.FICHES.has(d) and not Objets.FICHES.has(d): verifie("schéma " + q.cle, false, d)
		if q.has("besoin") and (Schemas.fiche(q.besoin).is_empty() or Schemas.fiche(q.besoin).niveau > q.niveau): verifie("besoin de " + q.cle, false, q.besoin)
	verifie("tout s'obtient", true, "%d recettes, %d pièces, %d objets, %d schémas" % [Recettes.LISTE.size(), Pieces.ORDRE.size(), Objets.FICHES.size(), Schemas.LISTE.size()])

func apprendre() -> void:
	var g := partie.progres; var f := partie.fenetre
	g.connus.erase("corde"); g.connus.erase("rouet"); g.niveau = 6; g.savoir = 12
	f.ouvre(); await attends(0.2)
	for ray: Array in Recettes.RAYONS:
		f._rayon = ray[1]; f._refaire = true; await attends(0.1)
		verifie("rayon " + ray[0], f._defile.get_child(0).get_child_count() > 3, f._defile.get_child(0).get_child_count())
	f._rayon = ""; f._page = "schemas"; f._refaire = true; await attends(0.15); verifie("toutes les tuiles", f._tuiles.size() == Schemas.LISTE.size(), f._tuiles.size())
	f._page = "toi"; f._refaire = true; await attends(0.1); f._page = "fabriquer"; f.ferme()
	var b := partie.batir; b.ouvre(true); b.choisit(Pieces.ORDRE.find("rouet")); await attends(0.2)
	verifie("rouet : il faut d'abord la corde", b.choix.refus.contains("Corde"), b.choix.refus)
	g.apprends("corde"); await attends(0.1); verifie("on peut l'apprendre en bâtissant", b.choix.refus.begins_with("E : "), b.choix.refus)
	await touche("interagir"); verifie("E : appris", g.connus.has("rouet") and g.savoir == 5, [g.savoir, b.choix.refus])
	b.ouvre(false)

func habits() -> void:
	var i := partie.inventaire; var v := partie.vie
	for q: String in Objets.HABITS: i.ajoute(q, 1)
	var poids := i.poids_max
	partie.utilise(case_de("sac_dos")); verifie("le sac à dos porte 50 kg", i.poids_max == poids + 50.0 and case_de("sac_dos") < 0, i.poids_max)
	partie.utilise(case_de("grand_sac")); verifie("le grand sac le remplace, l'autre revient dans le sac", i.poids_max == poids + 120.0 and case_de("sac_dos") >= 0 and case_de("grand_sac") < 0, i.habits)
	partie.utilise(case_de("bottes")); partie.utilise(case_de("gants_renforces")); partie.utilise(case_de("tenue_renforcee")); partie.utilise(case_de("chapeau"))
	verifie("bottes, gants, tenue et chapeau comptent", p.rapide > 1.05 and partie.progres.recolte() > 1.29 and v.resistance < 0.81 and v.gorge < 0.71 and v.chutes == 0.5, [p.rapide, partie.progres.recolte(), v.resistance, v.gorge, v.chutes])
	partie.utilise(case_de("palmes")); verifie("palmes à la place des bottes", p.palmes > 1.5 and v.chutes == 1.0 and p.rapide < 1.01, [p.palmes, p.rapide])
	partie.fenetre._page = "toi"; partie.fenetre.ouvre(); await attends(0.2)
	i.enleve("dos"); verifie("on l'enlève", i.poids_max == poids and case_de("grand_sac") >= 0, i.habits)
	partie.fenetre._page = "fabriquer"; partie.fenetre.ferme()
	for ou: String in i.habits.keys(): i.enleve(ou)
	verifie("plus rien sur le dos", i.habits.is_empty() and v.resistance == 1.0)

func creuser() -> void:
	partie.inventaire.ajoute("pelle", 1); partie.utilise(case_de("pelle")); await attends(0.9)
	verifie("la pelle est en main", vue.frappe.outil == "pelle")
	for l: Array in [["sable", func(x: float, z: float) -> bool: return Carte.sable(x, z) > 0.8 and Carte.hauteur(x, z) > 0.8 and Carte.hauteur(x, z) < 4.0],
			["argile", func(x: float, z: float) -> bool: return Carte.sable(x, z) < 0.3 and Carte.hauteur(x, z) > 3.0 and Carte.neige(x, z) < 0.1 and Carte.eau_douce(x + 5, z) > -50.0 and Carte.eau(x, z) < Carte.hauteur(x, z) - 0.3],
			["pierre", func(x: float, z: float) -> bool: return Carte.sable(x, z) < 0.1 and Carte.hauteur(x, z) > 20.0 and Carte.neige(x, z) < 0.1 and range(16).all(func(a: int) -> bool: return Carte.eau_douce(x + cos(a * 0.4) * 11, z + sin(a * 0.4) * 11) < -50.0)]]:
		var ou := Vector3.ZERO; var r := RandomNumberGenerator.new(); r.seed = 7
		for k in 60000:
			var x := r.randf_range(-900, 900); var z := r.randf_range(-900, 900)
			if Carte.normale(x, z).y > 0.97 and l[1].call(x, z): ou = Vector3(x, Carte.hauteur(x, z), z); break
		partie.va(ou + Vector3.UP * 0.1); await attends(0.5)
		vue.tangage = -0.9; await attends(0.3)
		var s := vue.frappe.sous_la_pelle(); var avant := n(l[0])
		partie.recolte.cherche()
		if s.is_empty(): print("     ", ou, " ", vue.frappe.regarde(3.0), " joueur ", p.global_position)
		await touche("frapper", 1.6); await attends(0.6)
		verifie("on creuse : " + l[0], n(l[0]) > avant + 1, [s, n(l[0]) - avant, partie.recolte.cible.get("texte", "")])

func ateliers() -> void:
	var ici := plat(p.global_position.x + 30, p.global_position.z + 30); partie.va(ici + Vector3.UP * 0.1); await attends(0.3)
	partie.inventaire.poids_max = 99999.0
	var x := 0
	for l: Array in [["rouet", "tissu"], ["sechoir", "fruits_secs"], ["forge", "acier"], ["brasero", "pomme_cuite"], ["four", "verre"], ["mortier", "farine"], ["marmite", "confiture"], ["etabli", "hache_fer"]]:
		var a := pose_ici(l[0], ici.x + x * 2.6 - 9.0, ici.z - 2.5); x += 1
		var r := recette(l[1])
		for m: String in r.cout: partie.inventaire.ajoute("baie_rouge" if m == "baies" else m, r.cout[m])
		if a.foyer: a.foyer.a_l_abri = true
		partie.va(a.global_position + Vector3(0, 0.1, 1.8)); await attends(0.2)
		verifie(l[0] + " propose quelque chose", a.texte(partie) != "", a.texte(partie))
		a.agit(partie); await attends(0.2)
		verifie(l[0] + " s'ouvre", partie.fenetre.regarde(a))
		partie.fenetre.fabrique(r); await attends(r.duree + 0.6); verifie("%s donne %s" % [l[0], l[1]], n(l[1]) == r.get("combien", 1), n(l[1]))
		partie.fenetre.ferme()
	# réparer
	var i := partie.inventaire; i.sac.cases.fill(null); i.ajoute("hache_acier", 1); i.sac.cases[case_de("hache_acier")].etat = 300; i.ajoute("acier", 5); i.ajoute("planche", 5); i.ajoute("corde", 2)
	var forge: Piece = partie.batiments.libres.filter(func(q: Piece) -> bool: return q.quoi == "forge")[0]
	partie.va(forge.global_position + Vector3(0, 0.1, 1.8)); partie.fenetre.ouvre(forge); await attends(0.2)
	var b: Button = partie.fenetre._defile.get_child(0).get_child(0).get_child(0).get_child(2)
	verifie("la forge propose de réparer", b.text == "Réparer" and not b.disabled, b.text); b.pressed.emit(); await attends(0.1)
	verifie("la hache est comme neuve", i.sac.cases[case_de("hache_acier")].etat == 1500 and n("acier") == 3, [i.sac.cases[case_de("hache_acier")], n("acier")])
	partie.fenetre.ferme(); partie.progres.applique()

func ranger() -> void:
	var ici := plat(p.global_position.x + 30, p.global_position.z - 30); partie.va(ici + Vector3.UP * 0.1); await attends(0.3)
	for q: String in Pieces.CASES:
		if q == "caisse": continue
		var c := pose_ici(q, ici.x + 1.5, ici.z - 1.5); c.agit(partie); await attends(0.15)
		verifie("%s : %d cases" % [q, Pieces.CASES[q]], partie.fenetre._autres.size() == Pieces.CASES[q] and c.texte(partie) != "", c.texte(partie))
		c.sac.ajoute("planche", 30); partie.fenetre.ferme(); partie._regard = 0.0; await attends(0.1)
		verifie("  ce qu'il contient sert à fabriquer", partie.inventaire.combien_en_tout("planche") == 30, partie.inventaire.combien_en_tout("planche"))
		partie.batir.demolit(c); await attends(0.1); partie.inventaire.sac.cases.fill(null)

var _maison: Batiments.Groupe

func maison_de(ici: Vector3, murs: Array) -> void:
	_maison = Batiments.Groupe.new(); _maison.base = Transform3D(Basis.IDENTITY, ici + Vector3.UP * 0.5); partie.batiments.groupes.append(_maison)
	met("fondation_brique", ["sol", 0, 0, 0, 0])
	for c in 4: if murs[c] != "": met(murs[c], Batiments.bord(0, 0, 0, c))

func met(quoi: String, cle: Array) -> Piece:
	var c := Batiments.Choix.new(); c.groupe = _maison; c.cle = cle; partie.batiments.oriente(c, Pieces.genre(quoi), 0, 0.0); return partie.batiments.pose(quoi, c)

func murs() -> void:
	var ici := plat(p.global_position.x - 40, p.global_position.z + 10)
	maison_de(ici, ["mur_brique", "mur_porte_brique", "mur_fenetre_brique", "mur_vitre"])
	var c := _maison.base.origin
	met("toit_tuile", ["toit", 0, 0, 1, 0]); met("porte_fer", ["porte"] + Batiments.bord(0, 0, 0, 1).slice(1))
	partie.va(c + Vector3(0, 0.1, 0)); await attends(0.4); partie.batir.ouvre(true); partie.inventaire.ajoute("planche", 90); partie.inventaire.ajoute("tissu", 30); partie.inventaire.ajoute("baie_rouge", 90); partie.inventaire.ajoute("lingot", 20); partie.inventaire.ajoute("verre", 20)
	for q: String in ["tableau", "applique", "miroir", "cible", "bouclier"]:
		partie.batir.choisit(Pieces.ORDRE.find(q)); partie.inventaire.ajoute("fibre", 40)
		var x: float = {"tableau": 0.0, "applique": -1.1, "miroir": 0.95, "cible": 0.0, "bouclier": -0.7}[q]; var y: float = {"cible": 2.5, "bouclier": 1.0}.get(q, 1.6)
		await regarde(c + Vector3(x, y, 1.4)); await attends(0.1)
		verifie(q + " contre le mur", partie.batir.choix.refus == "", [partie.batir.choix.refus, partie.batir.choix.place.origin - c])
		await touche("frapper"); await attends(0.35)
	var accroches := partie.batiments.libres.filter(func(q: Piece) -> bool: return Pieces.FICHES[q.quoi].get("mural", false))
	verifie("cinq choses accrochées", accroches.size() == 5, accroches.map(func(q: Piece) -> String: return q.quoi))
	verifie("elles regardent vers la pièce", accroches.all(func(q: Piece) -> bool: return q.global_basis.z.z < -0.9))
	await regarde(c + Vector3(0, 0.02, -0.6)); partie.batir.choisit(Pieces.ORDRE.find("tableau")); await attends(0.1); verifie("pas par terre", partie.batir.choix.refus != "", partie.batir.choix.refus)
	partie.batir.ouvre(false)
	var fois := n("tissu"); partie.batir.demolit(_maison.cases[Batiments.bord(0, 0, 0, 0)]); await attends(0.5)
	verifie("sans mur, tout revient dans le sac", partie.batiments.libres.filter(func(q: Piece) -> bool: return Pieces.FICHES[q.quoi].get("mural", false)).is_empty() and n("tissu") == fois + 2, n("tissu") - fois)
	var porte: Piece = _maison.cases[["porte"] + Batiments.bord(0, 0, 0, 1).slice(1)]; porte.agit(partie); await attends(0.6); verifie("la porte cloutée s'ouvre", porte.ouverte and absf(porte.modele.rotation.y) > 1.5)

func echelle_() -> void:
	var ici := plat(p.global_position.x - 40, p.global_position.z - 10)
	maison_de(ici, ["mur_brique", "mur", "mur", "mur"]); met("plancher_pierre", ["sol", 0, 0, 1, 0]); await attends(0.2)
	var c := _maison.base.origin; var i := partie.inventaire; i.ajoute("planche", 30); i.ajoute("corde", 6)
	partie.va(Vector3(c.x, ici.y + 0.1, c.z + 4.2)); await attends(0.3); partie.batir.ouvre(true); partie.batir.choisit(Pieces.ORDRE.find("echelle")); await regarde(c + Vector3(0, 1.2, 1.6)); await attends(0.1)
	verifie("l'échelle se dresse contre le mur", partie.batir.choix.refus == "", partie.batir.choix.refus); await touche("frapper"); await attends(0.3); partie.batir.ouvre(false)
	var e: Piece = Personnage.echelles[0] if not Personnage.echelles.is_empty() else null
	verifie("elle est là", e != null and e.global_basis.z.z > 0.9, e.global_position - c if e else null)
	if e == null: return
	partie.va(Vector3(e.global_position.x, ici.y + 0.1, e.global_position.z + 1.0)); vue.lacet = 0.0; vue.tangage = 0.1; await attends(0.3)
	var sante := partie.vie.sante
	Input.action_press("avance"); await attends(0.9); var mi := p.global_position.y - ici.y; var dessus: bool = p.echelle != null; Input.action_release("avance"); await attends(0.5)
	verifie("on monte, puis on s'arrête sans glisser", mi > 1.2 and dessus and absf(p.global_position.y - ici.y - mi) < 0.35, [mi, p.global_position.y - ici.y])
	Input.action_press("avance"); for k in 200: if p.global_position.y < c.y + 2.95 or p.global_position.z > c.z + 0.6: await process_frame
	Input.action_release("avance"); await attends(0.4)
	verifie("on arrive en haut, sur l'étage", p.global_position.y > c.y + 2.9 and p.au_sol, [p.global_position - c, p.au_sol])
	# redescendre en reculant
	partie.va(e.global_position + Vector3(0, 2.4, 0.45)); vue.lacet = 0.0; await attends(0.1); Input.action_press("recule"); await attends(1.5); Input.action_release("recule")
	verifie("on redescend sans se faire mal", p.au_sol and partie.vie.sante >= sante - 0.5, [p.global_position.y - ici.y, partie.vie.sante])

func portillon() -> void:
	var ici := plat(p.global_position.x + 40, p.global_position.z - 20); var b := pose_ici("portillon", ici.x, ici.z)
	partie.va(ici + Vector3(0, 0.1, 1.6)); vue.lacet = 0.0; await attends(0.3)
	Input.action_press("avance"); await attends(0.8); Input.action_release("avance"); verifie("fermé, il arrête", p.global_position.z > ici.z, p.global_position.z - ici.z)
	partie.va(ici + Vector3(0, 0.1, 1.9)); b.agit(partie); await attends(0.7)
	Input.action_press("avance"); await attends(0.9); Input.action_release("avance"); verifie("ouvert, on passe", p.global_position.z < ici.z - 0.5, [p.global_position - ici, range(p.get_slide_collision_count()).map(func(k: int) -> Variant: return [p.get_slide_collision(k).get_collider(), p.get_slide_collision(k).get_normal(), p.get_slide_collision(k).get_position() - ici]), b.get_children().map(func(q: Node) -> Variant: return [q.name, q.transform.origin, q.get("disabled")])])

func jardin() -> void:
	var ici := plat(p.global_position.x + 50, p.global_position.z); partie.va(ici + Vector3.UP * 0.1); await attends(0.2)
	var champs: Array[Piece] = [pose_ici("parcelle", ici.x + 2.5, ici.z), pose_ici("parcelle", ici.x - 2.5, ici.z)]
	for c in champs: c.culture.pres_de_l_eau = false; c.culture.eau = 10.0
	var a := pose_ici("arroseur", ici.x, ici.z); await attends(4.0); var loin := Carte.eau_douce(ici.x + 14, ici.z) < -50.0
	verifie("sans eau, il ne marche pas", not a._marche or not loin, [a._marche, a.deuxieme_ligne()])
	var t := pose_ici("tonneau", ici.x, ici.z + 4); t.eau = 60.0; await attends(13.0)
	verifie("avec un tonneau, il arrose tout autour", champs.all(func(c: Piece) -> bool: return c.culture.eau > 50.0) and t.eau < 60.0, [champs[0].culture.eau, champs[1].culture.eau, t.eau])
	for g: String in ["graine_oignon", "graine_melon"]:
		champs[0].culture.seme(g); champs[0].culture.age = 1.0; champs[0].culture.montre(); champs[0].culture.recolte(partie); await attends(0.2)
	verifie("oignons et melons", n("oignon") > 7 and n("melon") > 3, [n("oignon"), n("melon")])
	maison_de(ici + Vector3(0, 0, -7), ["", "mur_vitre", "", "mur_vitre"]); met("toit_verre", ["toit", 0, 0, 1, 0])
	var d := Batiments.Choix.new(); d.place = Transform3D(Basis.IDENTITY, _maison.base.origin); var serre := partie.batiments.pose("parcelle", d); serre.culture.pres_de_l_eau = true; await attends(0.3)
	verifie("la serre fait pousser plus vite", serre.culture.serre() and not champs[0].culture.serre())

func dodo() -> void:
	var ici := plat(p.global_position.x - 50, p.global_position.z + 30); maison_de(ici, ["mur", "mur", "mur", "mur"]); met("toit", ["toit", 0, 0, 1, 0]); var c := _maison.base.origin
	var pose_la := func(q: String, v: Vector3) -> Piece:
		var d := Batiments.Choix.new(); d.place = Transform3D(Basis.IDENTITY, c + v); return partie.batiments.pose(q, d)
	var lit: Piece = pose_la.call("grand_lit", Vector3(-0.6, 0, -0.4)); await attends(0.2); partie.va(c + Vector3(0.8, 0.1, 0.8)); await attends(0.2)
	verifie("un lit seul n'est pas très douillet", partie.confort(lit) == 3, partie.confort(lit))
	for l: Array in [["fauteuil", Vector3(1, 0, -1)], ["tapis_rouge", Vector3(0.6, 0, 0.4)], ["horloge", Vector3(1.1, 0, 0.9)], ["table", Vector3(0.9, 0, 0)], ["bougie", Vector3(0.9, 0.8, 0)], ["vase", Vector3(0.7, 0.8, 0.1)]]: pose_la.call(l[0], l[1])
	await attends(0.2); verifie("meublé, il l'est", partie.confort(lit) >= Partie.DOUILLET, partie.confort(lit))
	Journee.heure = 21.0; lit.agit(partie); var debut := Time.get_ticks_msec()
	while not partie.vie.effets.has("repose") and Time.get_ticks_msec() - debut < 7000: await process_frame
	await attends(3.0); verifie("on se réveille bien reposé, le matin", partie.vie.effets.has("repose") and Journee.heure > 5.0 and Journee.heure < 9.0 and partie.lit == lit, [partie.vie.effets, Journee.heure])
	var avant := partie.progres.xp; partie.progres.gagne(10.0); verifie("et l'expérience monte plus vite", is_equal_approx(partie.progres.xp - avant, 12.0) or partie.progres.xp < avant, partie.progres.xp - avant)
	for q: String in Pieces.SIEGES:
		var s: Piece = pose_la.call(q, Vector3(0.5, 0, 0.9)); s.agit(partie); await attends(0.3); verifie("on s'assoit : " + q, p.assis); Input.action_press("avance"); await attends(0.2); Input.action_release("avance"); await attends(0.3); verifie("  et on se lève", not p.assis); partie.batiments.enleve(s)

func fete() -> void:
	var ici := plat(p.global_position.x, p.global_position.z - 50); partie.va(ici + Vector3.UP * 0.1); await attends(0.3); var i := partie.inventaire
	i.ajoute("feu_artifice", 3); i.ajoute("fusee_detresse", 1); partie.largage.retire(); partie.largage.reste = 900.0
	partie.utilise(case_de("feu_artifice")); await attends(3.5); verifie("le feu d'artifice part", n("feu_artifice") == 2 and partie.monde.find_children("*", "", false, false).any(func(q: Node) -> bool: return q is Artifice and q._eclatee))
	partie.utilise(case_de("fusee_detresse")); await attends(3.5); verifie("la fusée fait venir un colis", partie.largage.caisse != null and n("fusee_detresse") == 0)
	await attends(20.0); verifie("et tout s'éteint", not partie.monde.get_children().any(func(q: Node) -> bool: return q is Artifice))

func outils() -> void:
	var i := partie.inventaire; i.ajoute("gourde", 1); i.sac.cases[case_de("gourde")].etat = 8; partie.vie.soif = 30.0; partie.vie.faim = 90.0
	partie.mange_un_peu(); verifie("F boit dans la gourde", i.sac.cases[case_de("gourde")].etat == 7 and partie.vie.soif > 50.0, partie.vie.soif)
	i.ajoute("lampe", 1); partie.utilise(case_de("lampe")); await attends(1.2); await touche("frapper", 1.0); await attends(3.0)
	verifie("la lampe reste allumée, et ne s'use pas", i.outil() == "lampe" and vue.frappe.bras.modeles.has("lampe"), i.case_en_main())
	for q: String in ["hache_acier", "pioche_acier", "machette"]:
		i.ajoute(q, 1); partie.utilise(case_de(q)); await attends(1.0); verifie(q + " en main", i.outil() == q and vue.frappe.bras.maniement.outil == q and (q == "machette" or vue.frappe.puissance() == 3), vue.frappe.puissance())
	var f := partie.vegetation.flore; var ici := p.global_position; var mieux := 0
	for k in 300:
		var x := ici.x + randf_range(-200, 200); var z := ici.z + randf_range(-200, 200)
		if Carte.eau(x, z) < Carte.hauteur(x, z) and Carte.normale(x, z).y > 0.95 and f.autour(Vector3(x, Carte.hauteur(x, z), z), 1.5).size() > 3: partie.va(Vector3(x, Carte.hauteur(x, z) + 0.1, z + 1.3)); mieux = 1; break
	vue.lacet = 0.0; vue.tangage = -0.7; await attends(0.4); var avant := n("fibre"); await touche("frapper", 0.9); await attends(0.5); verifie("la machette fauche", mieux == 0 or n("fibre") > avant, [mieux, n("fibre") - avant])

func potions() -> void:
	var i := partie.inventaire; var v := partie.vie; var poids := i.poids_max
	for q: String in ["potion_force", "potion_plume", "potion_chat"]: i.ajoute(q, 1); partie.utilise(case_de(q)); await attends(0.1)
	verifie("les trois potions agissent", v.effets.has("porteur") and v.effets.has("plume") and v.effets.has("nuit") and i.poids_max == poids + 80.0, v.effets)
	var ici := plat(p.global_position.x, p.global_position.z); partie.va(ici + Vector3.UP * 22.0); p.en_douceur = false; v.sante = v.sante_max; await attends(3.0); verifie("une chute de 22 m sans une égratignure", v.sante > v.sante_max - 1.0, v.sante)
	v.effets.porteur = 0.05; await attends(0.3); verifie("puis la force s'en va", i.poids_max == poids, i.poids_max)

func chemin() -> void:
	var ici := plat(p.global_position.x + 20, p.global_position.z + 60); partie.va(ici + Vector3(0, 0.1, 6)); vue.lacet = 0.0; vue.tangage = 0.0; await attends(0.3); partie.inventaire.habits.clear(); partie.progres.applique()
	Input.action_press("avance"); await attends(0.8); var lent := p.vitesse_au_sol(); Input.action_release("avance")
	for k in 7:
		var pz := ici.z + 6 - k * 1.5; var pn := Carte.normale(ici.x, pz); var dc := Batiments.Choix.new(); var px := Vector3.RIGHT.slide(pn).normalized()
		dc.place = Transform3D(Basis(px, pn, px.cross(pn)), Vector3(ici.x, Carte.hauteur(ici.x, pz), pz)); partie.batiments.pose("dalles", dc)      # couchées sur la pente, comme en jouant
	partie.va(ici + Vector3(0, 0.15, 6)); await attends(0.3); Input.action_press("avance"); await attends(0.9); var vite := p.vitesse_au_sol(); Input.action_release("avance")
	verifie("on va plus vite sur le chemin", vite > lent * 1.10, [lent, vite])

func reprise() -> void:
	var i := partie.inventaire; i.ajoute("bottes", 1); i.ajoute("sac_dos", 1); partie.utilise(case_de("bottes")); partie.utilise(case_de("sac_dos")); i.ajoute("gourde", 1); partie.vie.effets.repose = 400.0
	var ici := plat(p.global_position.x + 20, p.global_position.z - 60); partie.va(ici + Vector3.UP * 0.1); await attends(0.2)
	var b := pose_ici("bibliotheque", ici.x + 2, ici.z); b.sac.ajoute("brique", 44); pose_ici("tapis_bleu", ici.x - 2, ici.z); var po := pose_ici("portillon", ici.x, ici.z - 3); po.agit(partie); await attends(0.6)
	partie.largage.retire(); await attends(0.1); var pieces := partie.batiments.toutes().size(); partie.enregistre(true); await attends(0.2)
	monde.queue_free(); await attends(0.3); verifie("les échelles de l'ancien monde sont oubliées", Personnage.echelles.is_empty(), Personnage.echelles.size())
	await ouvre(); await attends(0.5)
	verifie("toutes les pièces sont là", partie.batiments.toutes().size() == pieces, [partie.batiments.toutes().size(), pieces])
	verifie("et les habits", partie.inventaire.habits == {"pieds": "bottes", "dos": "sac_dos"} and p.rapide > 1.05 and partie.inventaire.habit("poids") == 50.0, partie.inventaire.habits)
	verifie("la bibliothèque aussi", partie.batiments.libres.any(func(q: Piece) -> bool: return q.quoi == "bibliotheque" and q.sac.combien_de("brique") == 44))
	verifie("le portillon est resté ouvert", partie.batiments.libres.any(func(q: Piece) -> bool: return q.quoi == "portillon" and q.ouverte and absf(q.modele.rotation.y) > 1.5))
