extends "res://essai/survie.gd"
## L'élevage de la version 17, joué sans images : troupeaux, approche, apprivoiser, enclos, mangeoire, œufs, lait, petits, caisse, sauvegarde.
##   gdl /jeu --fixed-fps 60 -s res://essai/ferme.gd [-- nom de la partie à essayer]
var b: Betes
var pre := Vector3.ZERO

func _initialize() -> void:
	Fluidite.actif = false; Touches.essai = true
	DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	await ouvre()
	Partie.sauve = true
	partie.vie.invincible = true
	await attends(0.5)
	var voulu := OS.get_cmdline_user_args()
	trouve_un_pre()
	for nom: String in ["troupeaux", "approche", "vache_", "enclos", "manger", "oeufs", "lait_", "petits", "caisse", "suivre", "roches", "nuit", "appat", "frapper_", "fiche", "reprise_"]:
		if not voulu.is_empty() and not nom in voulu: continue
		print("--- ", nom)
		b = partie.betes
		for q: Dictionary in Schemas.LISTE: partie.progres.connus[q.cle] = true
		partie.batir.ouvre(false); partie.fenetre.ferme(); partie.inventaire.sac.cases.fill(null); partie.inventaire.choisi = -1; partie.inventaire.sac.change.emit()
		Journee.heure = 11.0; Journee.arrete = true
		for a in b.animaux.duplicate():
			if a.a_nous: if a.bete: a.bete.queue_free()
			if a.a_nous: b.animaux.erase(a)
		for q: Piece in partie.batiments.toutes(): if is_instance_valid(q) and not q.is_queued_for_deletion(): partie.batiments.enleve(q)
		partie.va(pre); await attends(0.3)
		await call(nom)
	print("=== ", "TOUT EST BON" if rates == 0 else "%d PROBLÈMES" % rates)
	Partie.sauve = false
	DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	quit()

func case_de(q: String) -> int: return partie.inventaire.sac.cases.find_custom(func(c: Variant) -> bool: return c != null and c.quoi == q)

## Un pré pre de 25 m sans arbre ni rocher autour.
func trouve_un_pre() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 3
	for k in 40000:
		var x := r.randf_range(-700, 700); var z := r.randf_range(-700, 700); var bon := true
		for d: Vector2 in [Vector2(0, 0), Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12), Vector2(8, 8), Vector2(-8, 8), Vector2(8, -8), Vector2(-8, -8)]:
			if not BleSauvage.convient(x + d.x, z + d.y) or absf(Carte.hauteur(x + d.x, z + d.y) - Carte.hauteur(x, z)) > 1.0: bon = false; break
		for i in range(-23, 15, 2):
			for j in range(-13, 14, 2):
				if bon and Carte.bouche(x + i, z + j): bon = false
		if bon and partie.vegetation.arbre_pres(Vector3(x, 0, z), 16.0) == null and partie.betes.troupeaux.all(func(t: Betes.Troupeau) -> bool: return t.centre.distance_to(Vector3(x, 0, z)) > 60.0) and partie.vegetation.scans.autour(Vector3(x, 0, z), 15.0).is_empty():
			pre = Vector3(x, Carte.hauteur(x, z) + 0.1, z); return
	verifie("un pré pre", false)

func donne_une_bete(espece: String, sexe: String, ou: Vector3, age := 1.0) -> Animal:
	var a := Animal.new(); a.numero = b.nouveau_numero(); a.espece = espece; a.sexe = sexe; a.age = age; a.genes = Especes.genes(espece, Betes.hasard()); a.genes.prod = 1.0; a.a_nous = true; a.confiance = 1.0
	a.nom = b.un_nom(a); a.place = ou; a.place.y = Carte.hauteur(ou.x, ou.z); a.vie = a.vie_max(); a.joie = 0.8; a.faim = 90.0; a.soif = 90.0; b.animaux.append(a); return a

## Un carré de n × n barrières (3 m chacune), avec un portillon.
func cloture(milieu: Vector3, n := 4) -> void:
	for cote in 4:
		for k in n:
			var angle := cote * PI / 2.0; var t := Basis(Vector3.UP, angle); var p := milieu + t * Vector3((k - (n - 1) / 2.0) * 3.0, 0, n * 1.5); p.y = Carte.hauteur(p.x, p.z)
			var c := Batiments.Choix.new(); c.place = Transform3D(t, p); partie.batiments.pose("portillon" if cote == 0 and k == 1 else "barriere", c)

func piece(quoi: String, ou: Vector3, angle := 0.0) -> Piece:
	var c := Batiments.Choix.new(); ou.y = Carte.hauteur(ou.x, ou.z); c.place = Transform3D(Basis(Vector3.UP, angle), ou); return partie.batiments.pose(quoi, c)

func un_corps(a: Animal) -> void:
	for k in 60:
		if a.bete != null: return
		await attends(0.1)

# ----------------------------------------------------------------
func troupeaux() -> void:
	var v := b.troupeaux.filter(func(t: Betes.Troupeau) -> bool: return t.espece == "vache"); var c := b.troupeaux.filter(func(t: Betes.Troupeau) -> bool: return t.espece == "poule")
	verifie("des troupeaux de vaches et de poules", v.size() >= 12 and c.size() >= 20, [v.size(), c.size()])
	var pres := func(l: Array) -> float: return l.map(func(t: Betes.Troupeau) -> float: return t.centre.distance_to(Carte.arrivee)).min()
	verifie("pas trop loin de l'arrivée", pres.call(v) < 240.0 and pres.call(c) < 150.0, [pres.call(v), pres.call(c)])
	var total := 0; for t: Betes.Troupeau in b.troupeaux: total += t.combien
	print("     bêtes sauvages sur l'île : ", total)
	partie.va(v[0].centre + Vector3(30, 0.2, 0)); partie.joueur.global_position.y = Carte.hauteur(v[0].centre.x + 30, v[0].centre.z) + 0.2; await attends(4.0)
	var la := b.animaux.filter(func(a: Animal) -> bool: return a.troupeau == v[0].numero)
	verifie("le troupeau vit", la.size() == v[0].combien and la.all(func(a: Animal) -> bool: return a.bete != null), [la.size(), v[0].combien])
	var races := {}; var etats := {}
	for a: Animal in la: races[a.genes.race] = races.get(a.genes.race, 0) + 1
	var avant: Array = la.map(func(a: Animal) -> Vector3: return a.bete.global_position); var bouge := 0; var haut := 0.0
	for k in 300:
		await attends(0.2)
		for a: Animal in la:
			if a.bete: etats[a.bete._geste] = etats.get(a.bete._geste, 0) + 1; haut = maxf(haut, absf(a.bete.global_position.y - Carte.hauteur(a.bete.global_position.x, a.bete.global_position.z)))
	for k in la.size(): if la[k].bete.global_position.distance_to(avant[k]) > 1.5: bouge += 1
	verifie("elles bougent, broutent, restent par terre", bouge >= 2 and etats.size() >= 3 and haut < 0.3, [bouge, etats, races, snappedf(haut, 0.01)])
	partie.va(Vector3(v[0].centre.x + 500.0, 60.0, v[0].centre.z)); await attends(1.5)
	verifie("loin, on les oublie", b.animaux.filter(func(a: Animal) -> bool: return a.troupeau == v[0].numero).is_empty())
	partie.va(pre); await attends(1.5)

func va_pres(a: Animal, d: float) -> void:
	var vers := (partie.joueur.global_position - a.bete.global_position); vers.y = 0; var ou := a.bete.global_position + vers.normalized() * d; ou.y = Carte.hauteur(ou.x, ou.z) + 0.05; partie.va(ou); vue.lacet = atan2(ou.x - a.bete.global_position.x, ou.z - a.bete.global_position.z); await attends(0.15)

func regarde_la(a: Animal) -> void:
	var c := a.bete.global_position + Vector3.UP * (1.0 if a.espece == "vache" else 0.22); var y := vue.camera.global_position; vue.lacet = atan2(y.x - c.x, y.z - c.z); vue.tangage = atan2(c.y - y.y, Vector2(c.x - y.x, c.z - y.z).length()); await attends(0.12)

func approche() -> void:
	var t: Betes.Troupeau = b.troupeaux.filter(func(t: Betes.Troupeau) -> bool: return t.espece == "poule")[0]
	partie.va(t.centre + Vector3(14, 0, 0)); partie.joueur.global_position.y = Carte.hauteur(t.centre.x + 14, t.centre.z) + 0.1; await attends(3.0)
	var l := b.animaux.filter(func(a: Animal) -> bool: return a.troupeau == t.numero and a.bete != null and not a.petit())
	verifie("un groupe de poules", l.size() >= 3, l.size())
	var a: Animal = l[1]
	await va_pres(a, 1.7); await attends(4.0)
	verifie("debout et trop près : elle fuit", a.bete.etat == "fuit" or a.bete.loin_du_joueur() > 3.5, [a.bete.etat, a.bete.loin_du_joueur()])
	# accroupi, avec des graines
	partie.inventaire.ajoute("graine_ble", 30); Input.action_press("descendre"); await attends(0.5)
	verifie("accroupi", partie.joueur.baisse, b.bruit())
	var fois := 0
	for k in 200:
		if a.a_nous: break
		if a.bete == null: await attends(0.2); continue
		if a.bete.loin_du_joueur() > 2.2: await va_pres(a, 1.9)
		await regarde_la(a); partie.recolte.cherche()
		if partie.recolte.cible.get("quoi", "") == "bete" and partie.recolte.cible.bete.a == a and partie.recolte.cible.texte.begins_with("Donner"): await touche("interagir"); fois += 1
		await attends(0.4)
	Input.action_release("descendre")
	verifie("nourrie à la main, elle est à nous", a.a_nous and a.nom != "" and a.ordre == "suis", [fois, a.confiance, a.nom, n("graine_ble")])
	verifie("sa place au troupeau se libère", t.partis.size() == 1, t.partis)
	await attends(1.0); partie.recolte.cherche()

func vache_() -> void:
	var t: Betes.Troupeau = b.troupeaux.filter(func(t: Betes.Troupeau) -> bool: return t.espece == "vache")[0]
	partie.va(t.centre + Vector3(20, 0, 0)); partie.joueur.global_position.y = Carte.hauteur(t.centre.x + 20, t.centre.z) + 0.1; await attends(3.0)
	partie.inventaire.ajoute("ble", 30); Input.action_press("descendre"); await attends(0.3)
	var l := b.animaux.filter(func(a: Animal) -> bool: return a.troupeau == t.numero and a.bete != null and not a.petit() and a.sexe == "f"); var a: Animal = l[0]
	await va_pres(a, 10.0); await attends(9.0)
	print("     curieuse : ", a.bete.etat, " à ", snappedf(a.bete.loin_du_joueur(), 0.1), " m")
	var fois := 0
	for k in 220:
		if a.a_nous: break
		if a.bete.loin_du_joueur() > 2.6: await va_pres(a, 2.3)
		await regarde_la(a); partie.recolte.cherche()
		if partie.recolte.cible.get("quoi", "") == "bete" and partie.recolte.cible.bete.a == a and partie.recolte.cible.texte.begins_with("Donner"): await touche("interagir"); fois += 1
		await attends(0.4)
	Input.action_release("descendre")
	verifie("la vache est à nous", a.a_nous, [fois, a.confiance, a.nom])

func enclos() -> void:
	cloture(pre, 4); var a := donne_une_bete("vache", "f", pre + Vector3(1, 0, 1)); var c := donne_une_bete("poule", "f", pre + Vector3(-2, 0, 1)); var dehors := donne_une_bete("poule", "f", pre + Vector3(20, 0, 3))
	await attends(2.5)
	verifie("l'enclos est trouvé", a.enclos != null and c.enclos == a.enclos and dehors.enclos == null, [b.enclos.size(), a.enclos.aire() if a.enclos else 0])
	if a.enclos: verifie("sa place est juste", absf(a.enclos.aire() - 130.0) < 20.0, a.enclos.aire())
	var sortie := 0.0
	for k in 300:
		await attends(0.2)
		for q: Animal in [a, c]:
			if q.bete: var d := q.bete.global_position - pre; sortie = maxf(sortie, maxf(absf(d.x), absf(d.z)))
	verifie("elles restent dedans une minute", sortie < 6.2, sortie)
	var porte: Piece = partie.batiments.libres.filter(func(p: Piece) -> bool: return p.quoi == "barriere")[3]
	var ou := porte.transform; partie.batiments.enleve(porte); await attends(2.5)
	verifie("une barrière en moins : plus d'enclos", a.enclos == null, b.enclos.size())
	for k in 12: donne_une_bete("vache", "f", pre + Vector3(k * 0.5 - 2, 0, -2))
	var q := Batiments.Choix.new(); q.place = ou; partie.batiments.pose("barriere", q); await attends(3.0)
	verifie("réparé, mais trop serré à quatorze", a.enclos != null and a.enclos.serre, [a.enclos.betes.size() if a.enclos else -1])

func manger() -> void:
	cloture(pre, 4); var m := piece("mangeoire", pre + Vector3(3.2, 0, -3.6)); var w := piece("abreuvoir", pre + Vector3(-3.0, 0, -3.6))
	var a := donne_une_bete("vache", "f", pre + Vector3(1, 0, 2)); var c := donne_une_bete("poule", "f", pre + Vector3(-2, 0, 2)); await attends(2.5)
	verifie("la mangeoire vide se voit", not m._contenu.visible)
	m.sac.ajoute("foin", 20); m.sac.ajoute("grain", 20); w.eau = 60.0; w.montre_l_eau(); verifie("pleine aussi", m._contenu.visible and w._surface.visible)
	a.faim = 30.0; a.soif = 90.0; c.faim = 30.0; c.soif = 90.0; var g := {}
	for k in 400:
		await attends(0.1)
		for q: Animal in [a, c]: if q.bete: g[q.espece + " " + q.bete._geste] = true
		if a.faim > 90.0 and c.faim > 90.0: break
	verifie("elles vont manger toutes seules", a.faim > 90.0 and c.faim > 90.0 and g.has("vache auge"), [a.faim, c.faim, m.sac.combien_de("foin"), m.sac.combien_de("grain"), g.keys()])
	a.soif = 20.0; c.soif = 20.0
	for k in 400:
		await attends(0.1)
		if a.soif > 80.0 and c.soif > 80.0: break
	verifie("et boire", a.soif > 80.0 and c.soif > 80.0, [a.soif, c.soif, w.eau])
	var d := b.donnees(); var reste_avant := w.eau
	b.avance(3600.0); verifie("une heure plus tard, elles vont bien", a.faim > 30.0 and a.vie > 10.0, [a.faim, a.soif, a.joie, w.eau, m.sac.combien_de("foin")])

func oeufs() -> void:
	cloture(pre, 4); var nid := piece("nichoir", pre + Vector3(0, 0, -4.8)); var a := donne_une_bete("poule", "f", pre + Vector3(1, 0, 1)); await attends(2.5)
	a.oeuf = 1.0
	for k in 300:
		await attends(0.1)
		if nid.sac.combien_de("oeuf") > 0: break
	verifie("elle pond dans le nichoir", nid.sac.combien_de("oeuf") == 1, [a.bete.etat if a.bete else "", nid.texte(partie), nid.deuxieme_ligne()])
	nid.agit(partie); await attends(0.5); verifie("E : l'œuf est dans le sac", n("oeuf") == 1 and nid.sac.combien_de("oeuf") == 0, n("oeuf"))
	var coq := donne_une_bete("poule", "m", pre + Vector3(-1, 0, 2)); b.clotures_changees(); await attends(2.0)
	var fecond := 0
	for k in 14: b.pond(a, nid); if nid.sac.combien_de("oeuf_feconde") > 0: fecond += 1; break
	verifie("avec un coq, un œuf fécondé", fecond > 0 and not b.oeufs.is_empty(), b.oeufs.size())
	nid.sac.retire("oeuf", nid.sac.combien_de("oeuf"))
	for k in 250:
		await attends(0.1)
		if a.couve == nid and a.bete.etat == "nid": break
	verifie("la poule le couve", a.couve == nid and a.bete.etat == "nid", [a.bete.etat, nid.deuxieme_ligne()])
	var avant := b.a_nous().size(); b.avance(Betes.COUVEE + 60.0); await attends(1.0)
	verifie("un poussin est né", b.a_nous().size() == avant + 1 and b.a_nous()[-1].petit() and b.a_nous()[-1].enclos == a.enclos, b.a_nous().map(func(q: Animal) -> String: return q.nom + " " + q.genre()))
	await attends(2.0); verifie("la poule se relève", a.couve == null, a.bete.etat)
	var petit: Animal = b.a_nous()[-1]; verifie("il a un petit corps", petit.bete != null and petit.bete._nom_du_modele == "poussin", petit.modele())
	b.avance(13.0 * 60.0); await attends(5.0); verifie("il grandit", petit.age >= 1.0 and petit.bete._nom_du_modele in ["poule", "coq"], [petit.age, petit.bete._nom_du_modele if petit.bete else ""])
	# sans nid : par terre
	partie.batiments.enleve(nid); a.oeuf = 1.0; a.ordre = "libre"
	for k in 200:
		await attends(0.1)
		if partie.batiments.libres.any(func(p: Piece) -> bool: return p.est_un_oeuf()): break
	var o := partie.batiments.libres.filter(func(p: Piece) -> bool: return p.est_un_oeuf())
	verifie("sans nid, l'œuf est par terre", o.size() >= 1, [o.size(), a.oeuf, a.ordre, a.couve, a.bete.etat if a.bete else "sans corps", a.bete.reste if a.bete else 0, a.morte, a.faim, a.soif, partie.batiments.libres.map(func(q: Piece) -> String: return q.quoi)])
	if not o.is_empty(): var avant_ := n("oeuf") + n("oeuf_feconde"); o[0].agit(partie); await attends(0.8); verifie("on le ramasse", n("oeuf") + n("oeuf_feconde") == avant_ + 1 and not is_instance_valid(o[0]), [n("oeuf"), o[0].texte(partie) if is_instance_valid(o[0]) else "parti"])

func lait_() -> void:
	var a := donne_une_bete("vache", "f", pre + Vector3(0, 0, -3)); a.ordre = "reste"; a.lait = 1.0; await un_corps(a); partie.inventaire.ajoute("seau", 1); partie.utilise(case_de("seau")); await attends(0.8)
	await va_pres(a, 1.7); await regarde_la(a); partie.recolte.cherche()
	verifie("le seau à la main : traire", partie.recolte.cible.get("texte", "").begins_with("Traire"), partie.recolte.cible.get("texte", ""))
	await touche("interagir"); await attends(3.6); verifie("du lait", n("lait") >= 3 and a.lait < 0.05, [n("lait"), a.lait])
	await touche("interagir"); await attends(3.2); verifie("plus tout de suite", n("lait") <= 6, n("lait"))
	b.avance(900.0); verifie("il revient", a.lait > 0.5, a.lait)

func petits() -> void:
	cloture(pre, 5); var a := donne_une_bete("vache", "f", pre + Vector3(2, 0, 1)); var t := donne_une_bete("vache", "m", pre + Vector3(-3, 0, 1)); await attends(2.5); b._famille = 0.0; await attends(2.0)
	verifie("elle attend un petit", a.porte > 0.0, [b.pourquoi_pas(a), b.pourquoi_pas(t)])
	a.porte = 1.0; await attends(2.5); var v: Animal = b.a_nous()[-1]
	verifie("un veau", v.petit() and v.espece == "vache" and v.mere == a.numero and a.vele > 0.0, [v.nom, v.genes.race, v.genre()])
	await un_corps(v); verifie("il a son corps de veau", v.bete != null and v.bete._nom_du_modele == "veau", v.taille())
	b.caresse(v); v.calin = 0.0; b.caresse(v); await attends(0.5); verifie("il s'attache", absf(v.attache - 0.5) < 0.01, v.attache)
	b.avance(21.0 * 60.0); await attends(5.0); verifie("il devient adulte", not v.petit() and v.bete._nom_du_modele in ["vache", "taureau"], [v.age, v.bete._nom_du_modele])
	var ors := 0; for k in 400: if Especes.melange("vache", {"race": "Fauve", "robe": Color.RED, "fond": Color.WHITE, "part": 1.0, "blanc": 0.5, "mufle": 0.5, "motif": 0.5, "taille": 1.0, "prod": 1.0, "force": 1.0, "vite": 1.0, "or": true}, a.genes, Betes.hasard()).or: ors += 1
	verifie("un parent doré : souvent des petits dorés", ors > 110 and ors < 240, ors)

func caisse() -> void:
	var a := donne_une_bete("vache", "f", pre + Vector3(0, 0, -3)); await un_corps(a); partie.inventaire.ajoute("caisse_vide", 1)
	verifie("dans la caisse", b.met_en_caisse(a) and a.en_caisse and n("caisse_pleine") == 1 and n("caisse_vide") == 0, partie.inventaire.sac.cases.filter(func(c: Variant) -> bool: return c != null))
	await attends(0.3); verifie("plus de corps", a.bete == null)
	partie.inventaire.sac.deplace(case_de("caisse_pleine"), partie.inventaire.sac, 30); verifie("la caisse retient laquelle", partie.inventaire.sac.cases[30].get("etat", -1) == a.numero)
	var loin := pre + Vector3(18, 0, 0); loin.y = Carte.hauteur(loin.x, loin.z) + 0.1; partie.va(loin); await attends(0.3)
	partie.utilise(case_de("caisse_pleine")); await attends(0.4)
	verifie("on l'ouvre ailleurs", not a.en_caisse and a.bete != null and a.bete.global_position.distance_to(loin) < 5.0 and n("caisse_vide") == 1, [a.place.distance_to(loin), n("caisse_vide")])

## Des vaches qui vivent, fuient et nous suivent au milieu des rochers : jamais dedans.
func roches() -> void:
	print("--- entre les rochers")
	# l'endroit le plus encombré à moins de 400 m : plein de rochers, et de la place entre eux
	var pire := Vector3.ZERO; var plus := 0
	for k in 900:
		var x := partie.joueur.global_position.x + randf_range(-400, 400); var z := partie.joueur.global_position.z + randf_range(-400, 400)
		if Carte.eau(x, z) > Carte.hauteur(x, z) or Carte.normale(x, z).y < 0.9 or Carte.bouche(x, z): continue
		var n := 0
		for j in range(-10, 11):
			for i in range(-10, 11):
				if Carte.bouche(x + i, z + j): n += 1
		if n > plus and n < 150: plus = n; pire = Vector3(x, Carte.hauteur(x, z), z)
	partie.va(pire + Vector3(0, 0.3, 0)); await attends(0.5)
	var l: Array[Animal] = []
	for k in 6:
		for essai_ in 60:
			var q := pire + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
			if b.praticable(q, null) and not [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)].any(func(d: Vector3) -> bool: return Carte.bouche(q.x + d.x, q.z + d.z)):
				l.append(donne_une_bete("vache" if k < 4 else "poule", "f", q)); break
	await attends(1.0)
	var dedans := {}; var fois := 0; var loin := 0.0; var avant := l.map(func(a: Animal) -> Vector3: return a.place)
	for tour in 60:
		if tour % 8 == 3:
			for a in l: if a.bete != null: a.bete.fuis(a.bete.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
		if tour == 40:
			for a in l: a.ordre = "suis"
		for i in 30:
			await physics_frame
			for a in l:
				if a.bete == null: continue
				fois += 1
				var n: int = a.bete.touche(a.bete.global_position, a.bete.cap)
				if n > 1: dedans[n] = dedans.get(n, 0) + 1
	for k in l.size(): loin += Vector2(l[k].place.x - avant[k].x, l[k].place.z - avant[k].z).length()
	var total := 0
	for n in dedans: total += dedans[n]
	verifie("elles ne traversent pas les rochers", fois > 1000 and total < fois * 0.004, [plus, fois, dedans])
	verifie("et elles bougent quand même", loin > 12.0, loin)


func suivre() -> void:
	var a := donne_une_bete("vache", "f", pre + Vector3(0, 0, -3)); var c := donne_une_bete("poule", "f", pre + Vector3(1, 0, -2)); await un_corps(a); await un_corps(c); b.ordonne(a, "suis"); b.ordonne(c, "suis"); vue.lacet = PI / 2.0
	Input.action_press("avance"); await attends(6.0); Input.action_release("avance"); await attends(11.0)
	verifie("elles nous suivent", a.bete.loin_du_joueur() < 7.0 and c.bete.loin_du_joueur() < 6.0, [partie.joueur.global_position.distance_to(pre), a.bete.loin_du_joueur(), c.bete.loin_du_joueur(), a.bete.etat, a.bete.allure, a.bete.vitesse, a.bete.but, a.bete.global_position, partie.joueur.global_position, b.piste.size()])
	# dans un enclos, par le portillon ouvert
	partie.va(pre); cloture(pre + Vector3(-14, 0, 0), 4); await attends(1.0)
	var gate: Piece = partie.batiments.libres.filter(func(p: Piece) -> bool: return p.quoi == "portillon")[0]; gate.ouvre(true); await attends(0.6)
	var g := gate.global_position; var dehors := g + gate.global_basis.z * 4.0; dehors.y = Carte.hauteur(dehors.x, dehors.z) + 0.1; a.bete.global_position = dehors + Vector3(1, 0, 3); c.bete.global_position = dehors + Vector3(-1, 0, 2); partie.va(dehors); await attends(0.5); vue.lacet = gate.global_rotation.y
	Input.action_press("avance"); await attends(1.9); Input.action_release("avance"); await attends(0.4)
	verifie("on est entré", (partie.joueur.global_position - (pre + Vector3(-14, 0, 0))).length() < 5.0, partie.joueur.global_position - (pre + Vector3(-14, 0, 0)))
	await attends(9.0); var dedans := func(q: Animal) -> bool: var d := q.bete.global_position - (pre + Vector3(-14, 0, 0)); return maxf(absf(d.x), absf(d.z)) < 6.0
	verifie("elles entrent derrière nous", dedans.call(a) and dedans.call(c), [a.bete.global_position - pre, c.bete.global_position - pre, a.bete.etat])
	b.ordonne(a, "libre"); b.ordonne(c, "libre"); await attends(3.0); verifie("elles habitent là", a.enclos != null and c.enclos == a.enclos)
	partie.inventaire.ajoute("cloche", 1); partie.utilise(case_de("cloche")); await attends(0.2); verifie("la cloche les appelle", a.ordre == "suis" and c.ordre == "suis")

func nuit() -> void:
	cloture(pre, 4); var maison := piece("poulailler", pre + Vector3(0, 0, -3.6)); var l := [donne_une_bete("poule", "f", pre + Vector3(1, 0, 2)), donne_une_bete("poule", "f", pre + Vector3(-1, 0, 2)), donne_une_bete("vache", "f", pre + Vector3(3, 0, 2))]; await attends(2.5); Journee.heure = 21.5
	for k in 700:
		await attends(0.1)
		if b.rentrees.size() == 2 and l[2].bete.couchee: break
	verifie("les poules rentrent, la vache se couche", b.rentrees.size() == 2 and l[2].bete.couchee, [b.rentrees.size(), l[0].bete.etat if l[0].bete else "dedans", l[2].bete._geste])
	b.avance(600.0); verifie("elles pondent dedans", maison.sac.combien_de("oeuf") + maison.sac.combien_de("oeuf_feconde") > 0, maison.sac.combien_de("oeuf"))
	Journee.heure = 7.0; b.sortent(); await attends(1.5); verifie("au matin, elles sortent", b.rentrees.is_empty() and l[0].bete != null, b.rentrees.size())

func appat() -> void:
	var t: Betes.Troupeau = b.troupeaux.filter(func(t: Betes.Troupeau) -> bool: return t.espece == "vache")[1]
	partie.va(t.centre + Vector3(13, 0, 0)); partie.joueur.global_position.y = Carte.hauteur(t.centre.x + 13, t.centre.z) + 0.1; Input.action_press("descendre"); await attends(4.0); partie.inventaire.ajoute("appat", 2); vue.lacet = PI / 2.0; await attends(0.1)
	partie.utilise(case_de("appat")); await attends(0.3); verifie("l'appât est posé", b.appats.size() == 1)
	var ou := partie.joueur.global_position + Vector3(9, 0, 0); ou.y = Carte.hauteur(ou.x, ou.z) + 0.1; partie.va(ou)
	var qui: Animal = null
	for k in 600:
		await attends(0.1)
		for a in b.animaux: if a.endormie > 0.0: qui = a
		if qui: break
	Input.action_release("descendre")
	verifie("une bête le mange et s'endort", qui != null, b.animaux.map(func(a: Animal) -> String: return a.bete.etat if a.bete else "-"))
	if qui == null: return
	await attends(3.0); verifie("elle est couchée", qui.bete.couchee and qui.bete._geste == "dort", qui.bete._geste)
	partie.inventaire.ajoute("carotte", 20); await va_pres(qui, 2.3); var c0 := qui.confiance
	for k in 40:
		if qui.a_nous: break
		await regarde_la(qui); partie.recolte.cherche(); if partie.recolte.cible.get("quoi", "") == "bete": await touche("interagir")
		await attends(0.5)
	verifie("endormie, on l'apprivoise vite", qui.a_nous, [qui.confiance, n("carotte"), qui.endormie])

func frapper_() -> void:
	var t: Betes.Troupeau = b.troupeaux.filter(func(t: Betes.Troupeau) -> bool: return t.espece == "vache" and t.combien > 3)[2]
	partie.va(t.centre + Vector3(13, 0, 0)); partie.joueur.global_position.y = Carte.hauteur(t.centre.x + 13, t.centre.z) + 0.1; await attends(3.0)
	var l := b.animaux.filter(func(a: Animal) -> bool: return a.troupeau == t.numero and a.bete != null)
	var taureau: Animal = l.filter(func(a: Animal) -> bool: return a.sexe == "m" and not a.petit())[0]; partie.vie.invincible = false; partie.vie.sante = partie.vie.sante_max; var avant := partie.vie.sante
	await va_pres(taureau, 6.0); b.frappe(taureau.bete, taureau.bete.global_position, Vector3.FORWARD); await attends(8.0)
	verifie("le taureau se défend", partie.vie.sante < avant - 5.0, [avant, partie.vie.sante, taureau.bete.etat]); partie.vie.invincible = true; partie.vie.sante = partie.vie.sante_max
	var a: Animal = l.filter(func(a: Animal) -> bool: return a.sexe == "f" and not a.petit())[0]; var v := a.vie; b.frappe(a.bete, a.bete.global_position, Vector3.FORWARD); await attends(1.0); verifie("la vache fuit", a.bete.etat in ["fuit", "occupe"] and a.vie < v, a.bete.etat)
	a.vie = 1.0; b.frappe(a.bete, a.bete.global_position, Vector3.FORWARD); await attends(2.0); verifie("elle tombe", a.morte and a.bete._geste == "meurt", a.bete._geste)
	b.recupere(a); await attends(0.6); verifie("viande et cuir", n("viande") >= 6 and n("cuir") >= 3, [n("viande"), n("cuir")]); await attends(2.0); verifie("elle disparaît", not b.animaux.has(a))
	var mien := donne_une_bete("vache", "f", partie.joueur.global_position + Vector3(0, 0, -3)); await un_corps(mien); v = mien.vie; b.frappe(mien.bete, mien.place, Vector3.FORWARD); verifie("on ne blesse pas les nôtres", mien.vie == v)

func fiche() -> void:
	var f := partie.fenetre; var a := donne_une_bete("vache", "f", pre + Vector3(0, 0, -3)); var c := donne_une_bete("poule", "m", pre + Vector3(1, 0, -2), 0.1); await un_corps(a); await un_corps(c); partie.inventaire.ajoute("ble", 5); partie.inventaire.ajoute("caisse_vide", 1); partie.inventaire.ajoute("graine_ble", 5)
	for q: Animal in [a, c]:
		f.ouvre_une_bete(q); await attends(1.0); verifie("la fiche de " + q.nom, f.ouverte and f._jauges.size() >= 4 and f._mots.text.length() > 10, f._mots.text.replace("\n", " | "))
		var boutons := f._droite.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return not x.is_queued_for_deletion()).map(func(x: Button) -> String: return x.text); print("     ", boutons)
		f.ferme(); await attends(0.2); verifie("fermée", f.animal == null and not partie.joueur.fige)

func reprise_() -> void:
	cloture(pre, 4); var nid := piece("nichoir", pre + Vector3(0, 0, -4.8)); var m := piece("mangeoire", pre + Vector3(4, 0, 0), PI / 2); m.sac.ajoute("foin", 9); var w := piece("abreuvoir", pre + Vector3(-4, 0, 0), PI / 2); w.eau = 42.0
	var a := donne_une_bete("vache", "f", pre + Vector3(1, 0, 1)); a.nom = "Zoé"; a.lait = 0.33; a.porte = 500.0; a.pere = a.genes; var c := donne_une_bete("poule", "f", pre + Vector3(-1, 0, 1)); var d := donne_une_bete("vache", "m", pre + Vector3(0, 0, 2)); await attends(1.0); partie.inventaire.ajoute("caisse_vide", 1); b.met_en_caisse(d)
	b.oeufs[77] = {"g": c.genes, "t": 30.0, "mere": c.numero}; nid.sac.ajoute("oeuf_feconde", 1, 77); var confiance := b.animaux.size(); b.troupeaux[3].vu = true; b.troupeaux[3].partis[1] = 99999.0
	partie._joue_ici = true; partie.enregistre(true); await ouvre(); partie.vie.invincible = true; await attends(3.0); b = partie.betes
	var z := b.a_nous().filter(func(q: Animal) -> bool: return q.nom == "Zoé")
	verifie("tout est revenu", b.a_nous().size() == 3 and z.size() == 1 and z[0].porte > 400.0 and absf(z[0].lait - 0.33) < 0.05 and z[0].enclos != null, [b.a_nous().size(), z.size()])
	verifie("la bête en caisse aussi", b.a_nous().any(func(q: Animal) -> bool: return q.en_caisse) and n("caisse_pleine") == 1, n("caisse_pleine"))
	verifie("les œufs et les troupeaux", b.oeufs.has(77) and b.troupeaux[3].vu and b.troupeaux[3].partis.has(1), b.oeufs.keys())
	var p := partie.batiments.libres; verifie("mangeoire, abreuvoir, nichoir", p.any(func(q: Piece) -> bool: return q.quoi == "mangeoire" and q.sac.combien_de("foin") >= 8) and p.any(func(q: Piece) -> bool: return q.quoi == "abreuvoir" and q.eau > 35.0) and p.any(func(q: Piece) -> bool: return q.quoi == "nichoir" and q.sac.combien_de("oeuf_feconde") == 1))
