extends "res://essai/ferme.gd"
## Les raptors, les armes et la monture (version 19), joués sans images.
##   gdl /jeu --fixed-fps 60 -s res://essai/combat.gd [-- nom de la partie à essayer]

func _initialize() -> void:
	Fluidite.actif = false; Touches.essai = true
	DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	await ouvre()
	Partie.sauve = true
	await attends(0.5)
	var voulu := OS.get_cmdline_user_args()
	trouve_un_pre()
	for nom: String in ["bandes", "attaque", "lance_", "parade", "arc_", "arbalete_", "dompter", "monter", "defense", "bolas_", "feu_", "pieges", "planeur_", "grappin", "portails", "totem_", "viande", "bois", "armure", "petit_raptor", "sauve"]:
		if not voulu.is_empty() and not nom in voulu: continue
		print("--- ", nom)
		b = partie.betes
		Vie.invincible = false; partie.vie.renait(); partie.vie.sante = partie.vie.sante_max
		for q: Dictionary in Schemas.LISTE: partie.progres.connus[q.cle] = true
		partie.batir.ouvre(false); partie.fenetre.ferme(); partie.inventaire.sac.cases.fill(null); partie.inventaire.habits.clear(); partie.inventaire.choisi = -1; partie.inventaire.sac.change.emit(); partie.progres.applique()
		Journee.heure = 11.0; Journee.arrete = true
		if p.monture != null: b.descends()
		for a in b.animaux.duplicate():
			if a.a_nous or a.numero > 0:
				if a.bete: a.bete.queue_free()
				b.animaux.erase(a)
		for q: Piece in partie.batiments.toutes(): if is_instance_valid(q) and not q.is_queued_for_deletion(): partie.batiments.enleve(q)
		partie.va(pre); p.fige = false; await attends(0.3)
		await call(nom)
	print("=== ", "TOUT EST BON" if rates == 0 else "%d PROBLÈMES" % rates)
	Partie.sauve = false
	DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	quit()

func raptor(ou: Vector3, a_nous := false) -> Animal:
	var a := donne_une_bete("raptor", "f", ou); a.a_nous = a_nous; a.confiance = 1.0 if a_nous else 0.0
	if not a_nous: a.nom = ""
	a.genes.taille = 1.0; a.genes.force = 1.0; a.genes.vite = 1.0; a.genes.or = false; a.vie = a.vie_max(); await un_corps(a); return a

func prends(quoi: String, q := 0) -> void:
	partie.inventaire.sac.ajoute(quoi, 1, -1, q); var i := case_de(quoi); partie.utilise(i); await attends(0.9)

func vers(a: Animal, haut := 1.4) -> void: regarde(a.bete.global_position + Vector3.UP * haut)

# ----------------------------------------------------------------
func bandes() -> void:
	var r := b.troupeaux.filter(func(t: Betes.Troupeau) -> bool: return t.espece == "raptor")
	var d: Array = r.map(func(t: Betes.Troupeau) -> float: return t.centre.distance_to(Carte.arrivee))
	verifie("des bandes de raptors", r.size() >= 14, r.size()); verifie("aucune près de l'arrivée, une pas trop loin", d.min() >= 235.0 and d.min() < 345.0, d.min())
	print("     en tout ", r.reduce(func(n_: int, t: Betes.Troupeau) -> int: return n_ + t.combien, 0), " raptors")
	p.vole(true); partie.va(r[1].centre + Vector3(30, 25, 0)); await attends(4.0)
	var la := b.animaux.filter(func(a: Animal) -> bool: return a.troupeau == r[1].numero); verifie("ils vivent", la.size() == r[1].combien and la.all(func(a: Animal) -> bool: return a.bete is Predateur), la.size())
	var avant: Array = la.map(func(a: Animal) -> Vector3: return a.bete.global_position); var g := {}
	for k in 400:
		await attends(0.1); for a: Animal in la: g[a.bete._geste] = g.get(a.bete._geste, 0) + 1
	verifie("ils se promènent", range(la.size()).any(func(k: int) -> bool: return la[k].bete.global_position.distance_to(avant[k]) > 2.0), g); p.vole(false)

func attaque() -> void:
	var a := await raptor(pre + Vector3(0, 0, -20)); var s := partie.vie.sante; var g := {}; var t := 0.0
	while t < 14.0 and partie.vie.sante > s - 20.0: await attends(0.1); t += 0.1; g[a.bete._geste] = g.get(a.bete._geste, 0) + 1
	verifie("il nous voit, il fonce et il mord", partie.vie.sante < s - 8.0, ["en %.1f s" % t, "%d de vie" % partie.vie.sante, g])
	var fois := 0; s = partie.vie.sante; t = 0.0
	while t < 10.0 and partie.vie.vivant: await attends(0.1); t += 0.1
	print("     dix secondes sans se défendre : ", roundi(s - partie.vie.sante), " de mal")
	Vie.invincible = true; p.vole(true); partie.va(pre + Vector3(0, 30, 90)); await attends(4.0)
	verifie("hors de portée, il abandonne", a.bete == null or a.bete.cible == null, a.bete.etat if a.bete else "")
	p.vole(false)

func lance_() -> void:
	var a := await raptor(pre + Vector3(0, 0, -9)); await prends("lance"); var t := 0.0; var coups := 0; var v := a.vie; Vie.invincible = true
	while t < 40.0 and not a.morte:
		if a.bete: vers(a)
		await touche("frapper", 0.05); await attends(0.2); t += 0.25
		if a.vie < v: coups += 1; v = a.vie
	verifie("la lance en vient à bout", a.morte, ["%.0f s" % t, "%d coups" % coups]); await attends(1.5)
	verifie("il reste par terre", a.bete != null and a.bete._geste == "meurt", a.bete._geste if a.bete else "")
	var d := a.bete.global_position; p.global_position = d + Vector3(1.3, 0.1, 0); await attends(0.3)
	regarde(d + Vector3.UP * 0.35); await attends(0.4); verifie("on peut le dépecer", partie.recolte.cible.get("texte", "") == "Dépecer", partie.recolte.cible)
	await touche("interagir"); await attends(1.2); verifie("viande, cuir, plumes, griffes", n("viande") >= 3 and n("viande_noble") >= 1 and n("cuir") >= 2 and n("plume") >= 3 and n("griffe") >= 1, etat())

func parade() -> void:
	var a := await raptor(pre + Vector3(0, 0, -12)); await prends("epee"); Input.action_press("annuler"); var s := partie.vie.sante; var mords := 0; var t := 0.0; var derniere := 0.0
	while t < 16.0:
		if a.bete: vers(a)
		await attends(0.1); t += 0.1
		if partie.vie.sante < s - 0.05: mords += 1; derniere = maxf(derniere, s - partie.vie.sante)
		s = partie.vie.sante
	Input.action_release("annuler"); verifie("clic droit : les morsures sont parées", mords > 0 and derniere < 6.0, [mords, "au pire %.1f" % derniere])

func arc_() -> void:
	partie.inventaire.sac.ajoute("fleche", 40); partie.inventaire.sac.ajoute("fleche_fer", 10); await prends("arc"); Vie.invincible = true
	var tir := vue.frappe.tir; verifie("la flèche est encochée", tir.encochee() == "fleche", tir.encochee())
	var cible := piece("mur" if false else "coffre", pre + Vector3(0, 0, -14)); regarde(cible.global_position + Vector3.UP * 0.75); await attends(0.3)
	Input.action_press("frapper"); await attends(1.1); verifie("l'arc est tendu", tir.bande > 0.98, tir.bande); Input.action_release("frapper"); await attends(0.7)
	var f: Array = monde.get_children().filter(func(q: Node) -> bool: return q is Fleche); verifie("une flèche est partie et s'est plantée", f.size() == 1 and f[0].plantee, f.size())
	if f.size() == 1: print("     plantée à ", f[0].global_position.snapped(Vector3.ONE * 0.01), " visé ", cible.global_position + Vector3.UP * 0.75)
	await touche("tourner"); verifie("R : une autre flèche", tir.encochee() == "fleche_fer", tir.encochee())
	var a := await raptor(pre + Vector3(0, 0, -24)); var t := 0.0; var touches_ := 0; var v := a.vie
	while t < 40.0 and not a.morte:
		Input.action_press("frapper"); for k in 10: vers(a, 1.25); await attends(0.1)
		vers(a, 1.25); Input.action_release("frapper"); await attends(0.45); t += 1.45
		if a.vie < v: touches_ += 1; v = a.vie
	verifie("l'arc l'abat", a.morte, ["%.0f s" % t, "%d flèches" % touches_])

func arbalete_() -> void:
	partie.inventaire.sac.ajoute("fleche_narco", 20); await prends("arbalete"); Vie.invincible = true; var a := await raptor(pre + Vector3(0, 0, -22)); var t := 0.0; var avant := n("fleche_narco")
	while t < 30.0 and a.endormie <= 0.0 and not a.morte:
		vers(a, 1.25); await touche("frapper"); await attends(0.25); t += 0.3
	verifie("les flèches au narcotique l'endorment", a.endormie > 0.0 and not a.morte, ["%.0f s" % t, avant - n("fleche_narco"), "vie %d" % a.vie])
	await attends(2.5); verifie("il s'écroule", a.bete.couchee and a.bete._geste in ["tombe", "assomme"], a.bete._geste)

func dompter() -> void:
	var a := await raptor(pre + Vector3(0, 0, -2.6)); partie.inventaire.sac.ajoute("viande", 30); partie.inventaire.sac.ajoute("narcotique", 2); b.endors(a, 60.0); await attends(2.0)
	vers(a, 0.4); await attends(0.3); verifie("E : nourrir, F : narcotique", "Nourrir" in partie.recolte.cible.get("texte", "") and "narcotique" in partie.recolte.cible.get("ligne", ""), partie.recolte.cible)
	await touche("manger"); await attends(0.2); verifie("le narcotique prolonge le sommeil", a.endormie > 80.0 and n("narcotique") == 1, a.endormie)
	var t := 0.0
	while t < 130.0 and not a.a_nous: vers(a, 0.4); await touche("interagir"); await attends(0.5); t += 0.55
	verifie("il est à nous", a.a_nous, ["%.0f s" % t, 30 - n("viande"), a.nom]); await attends(2.5)
	verifie("il se relève et nous suit", not a.bete.couchee and a.ordre == "suis", a.bete._geste)
	partie.inventaire.sac.ajoute("selle", 1); b.selle(a, "selle"); verifie("il porte la selle", a.selle == "selle" and a.bete.selle != null and n("selle") == 0)

func monter() -> void:
	var a := await raptor(pre + Vector3(0, 0, -3), true); a.ordre = "reste"; partie.inventaire.sac.ajoute("selle", 1); b.selle(a, "selle"); await attends(0.5)
	vers(a, 1.2); await attends(0.3); verifie("E : monter", "Monter" in partie.recolte.cible.get("texte", ""), partie.recolte.cible); await touche("interagir"); await attends(1.0)
	verifie("on est dessus", p.monture == a.bete and vue.camera.global_position.y - p.global_position.y > 2.3, vue.camera.global_position.y - p.global_position.y)
	vue.lacet = 0.0; vue.tangage = 0.0; Input.action_press("avance"); Input.action_press("courir"); await attends(1.6); var v := p.vitesse_au_sol()
	verifie("il galope", v > 11.0, "%.1f m/s, geste %s" % [v, a.bete._geste]); verifie("le raptor est sous nous", a.bete.global_position.distance_to(p.global_position) < 0.8, a.bete.global_position.distance_to(p.global_position))
	await touche("sauter"); var y := p.global_position.y; var haut := 0.0
	for k in 60: await attends(0.02); haut = maxf(haut, p.global_position.y - Carte.hauteur(p.global_position.x, p.global_position.z))
	verifie("il saute haut", haut > 1.5, haut); Input.action_release("avance"); Input.action_release("courir"); await attends(1.0)
	var v2 := donne_une_bete("vache", "f", p.global_position + Basis(Vector3.UP, a.bete.cap) * Vector3(0, 0, -3.1)); v2.a_nous = false; v2.vie = v2.vie_max(); await un_corps(v2); v2.bete.entrave = 30.0
	vue.lacet = a.bete.vers_lui(v2.bete); await attends(0.6); await touche("frapper"); await attends(0.9); verifie("clic : il mord", v2.vie < v2.vie_max() - 10.0, v2.vie)
	await touche("interagir"); await attends(0.6); verifie("E : on descend", p.monture == null and p.global_position.distance_to(a.bete.global_position) > 0.6 and vue.camera.global_position.y - p.global_position.y < 1.9, p.global_position.distance_to(a.bete.global_position))

func defense() -> void:
	var ami := await raptor(pre + Vector3(2, 0, 0), true); ami.ordre = "suis"; var a := await raptor(pre + Vector3(0, 0, -16)); Vie.invincible = true; var t := 0.0
	while t < 45.0 and not a.morte and not ami.morte: await attends(0.2); t += 0.2
	print("     ami ", roundi(ami.vie), "  ennemi ", roundi(a.vie)); verifie("notre raptor se bat pour nous", a.vie < a.vie_max() * 0.7 or a.morte, "%.0f s" % t)

func bolas_() -> void:
	var a := await raptor(pre + Vector3(0, 0, -11)); partie.inventaire.sac.ajoute("bolas", 3); partie.utilise(case_de("bolas")); await attends(0.9); Vie.invincible = true; var t := 0.0
	while t < 10.0 and a.bete.entrave <= 0.0: vers(a, 0.9); await touche("frapper"); await attends(0.5); t += 0.5
	verifie("la bolas l'immobilise", a.bete.entrave > 8.0, [a.bete.entrave, n("bolas")]); var ou := a.bete.global_position; p.global_position = pre + Vector3(0, 0.1, 9); await attends(2.0)
	verifie("il ne bouge plus", a.bete.global_position.distance_to(ou) < 0.3, a.bete.global_position.distance_to(ou))

func feu_() -> void:
	var f := piece("feu", pre + Vector3(0, 0, -1.5)); f.foyer.bois = 500.0; var a := await raptor(pre + Vector3(0, 0, -22)); var s := partie.vie.sante; var pres := 99.0
	for k in 120: await attends(0.1); pres = minf(pres, a.bete.distance_de(p) if a.bete else 99.0)
	verifie("le feu de camp le tient à distance", partie.vie.sante > s - 4.0 and pres > 4.5, [pres, s - partie.vie.sante, a.bete.etat])

func pieges() -> void:
	var l := [-2.6, -1.3, 0.0, 1.3, 2.6].map(func(x: float) -> Piece: return piece("piege", pre + Vector3(x, 0, -6))); var q: Piece = l[2]; var a := await raptor(pre + Vector3(0, 0, -18)); Vie.invincible = true; var t := 0.0
	while t < 15.0 and l.all(func(k: Piece) -> bool: return k.arme):
		await attends(0.1); t += 0.1
		if int(t * 10) % 10 == 0 and a.bete: print("     ", (a.bete.global_position - pre).snappedf(0.1), " ", a.bete.etat, " ", a.bete._geste, " cible ", a.bete.cible != null)
	for k: Piece in l: if not k.arme: q = k
	verifie("le piège se referme", not q.arme and a.bete.entrave > 15.0, ["%.0f s" % t, a.bete.entrave]); verifie("E : réarmer", q.texte(partie) == "Réarmer le piège"); q.agit(partie); verifie("réarmé", q.arme)
	a.bete.entrave = 0.0; partie.batiments.enleve(q); partie.va(pre + Vector3(0, 0, 8)); a.bete.global_position = pre + Vector3(0, 0, -9)
	for k in 3: piece("pieux", pre + Vector3((k - 1) * 2.9, 0, 2.0))
	var v := a.vie; await attends(8.0); print("     contre les pieux : ", roundi(v - a.vie), " de mal")

func planeur_() -> void:
	partie.inventaire.sac.ajoute("planeur", 1); partie.utilise(case_de("planeur")); await attends(0.2); verifie("le planeur est sur le dos", p.planeur); Vie.invincible = false
	p.global_position = pre + Vector3(0, 45, 0); p.velocity = Vector3.ZERO; await attends(0.4); vue.lacet = 0.0; vue.tangage = 0.0; await touche("sauter"); await attends(1.5); verifie("Espace : la voile s'ouvre", p.plane and p.velocity.y > -3.0, p.velocity)
	await attends(2.0); var v := p.vitesse_au_sol(); verifie("il avance", v > 7.0, v); vue.tangage = -0.7; await attends(1.0); verifie("en piqué, plus vite", p.vitesse_au_sol() > v + 2.0, p.velocity); vue.tangage = 0.0
	var s := partie.vie.sante; var t := 0.0
	while t < 40.0 and not p.au_sol and not p.nage: await attends(0.1); t += 0.1
	verifie("on se pose sans mal", partie.vie.sante >= s - 1.0 and not p.plane or p.nage, [partie.vie.sante, "%.0f s" % t])

func grappin() -> void:
	partie.inventaire.sac.ajoute("fleche_grappin", 3); await prends("arbalete")
	for h in 2: partie.batiments.reprend({}) if false else null
	var mur := StaticBody3D.new(); var f := CollisionShape3D.new(); f.shape = BoxShape3D.new(); f.shape.size = Vector3(6, 14, 3); mur.add_child(f); monde.add_child(mur); mur.global_position = pre + Vector3(0, 6.0, -18); await attends(0.3)
	regarde(pre + Vector3(0, 11.4, -16.5)); await attends(0.9); await touche("frapper"); await attends(0.5); verifie("le filin tire", p.crochet != Vector3.INF, p.crochet); var t := 0.0
	while t < 5.0 and p.crochet != Vector3.INF: await attends(0.05); t += 0.05
	await attends(1.2); verifie("on arrive en haut", p.global_position.y > pre.y + 11.5, [p.global_position - pre, "%.1f s" % t]); mur.queue_free()

func portails() -> void:
	var q := piece("portail", pre + Vector3(-8, 0, 0)); await attends(0.3); verifie("un seul : rien", q.autre_portail() == null and "deuxième" in q.texte(partie)); var r := piece("portail", pre + Vector3(9, 0, 3), 1.0); await attends(1.3); verifie("le voile s'allume", q._voile.visible)
	p.global_position = q.global_transform * Vector3(0, 0.3, 1.6); vue.lacet = q.global_rotation.y; Input.action_press("avance"); await attends(0.9); Input.action_release("avance"); await attends(0.2)
	verifie("on sort de l'autre", p.global_position.distance_to(r.global_position) < 5.0, p.global_position.distance_to(r.global_position)); await attends(1.5); verifie("on n'est pas renvoyé", p.global_position.distance_to(r.global_position) < 6.0)

func totem_() -> void:
	var q := piece("totem", pre + Vector3(6, 0, 6)); partie.inventaire.sac.ajoute("planche", 50); partie.vie.perd(9999.0, "raptor"); await attends(1.2); partie.ecran_de_mort.revient(); await attends(0.8)
	verifie("on revient au totem avec son sac", partie.vie.vivant and n("planche") == 50 and p.global_position.distance_to(q.global_position) < 3.0, [n("planche"), p.global_position.distance_to(q.global_position)]); verifie("il se recharge", q.charge < 0.1 and "recharge" in q.texte(partie), q.texte(partie))
	partie.vie.perd(9999.0, "raptor"); await attends(1.2); partie.ecran_de_mort.revient(); await attends(0.5); verifie("la deuxième fois, le sac reste par terre", n("planche") == 0)

func viande() -> void:
	partie.inventaire.sac.ajoute("viande", 30); partie._pourrit = 0.01; await attends(0.2); verifie("la viande crue s'abîme", n("viande") == 28 and n("viande_avariee") == 2, etat())

func bois() -> void:
	var l: Array = partie.vegetation.arbres_autour(pre, 200.0) if partie.vegetation.has_method("arbres_autour") else []
	print("     (voir survie.gd) ", l.size())

func armure() -> void:
	for q: String in ["casque_acier", "plastron_acier", "gantelets_acier", "jambieres_acier", "bottes_acier"]:
		partie.inventaire.sac.ajoute(q, 1); partie.utilise(case_de(q))
	await attends(0.3); verifie("toute l'armure d'acier", partie.inventaire.habits.size() == 5 and partie.vie.resistance < 0.4, partie.vie.resistance)
	var a := await raptor(pre + Vector3(0, 0, -4)); var s := partie.vie.sante; b.morsure(a.bete, p, 1.0); print("     une morsure : ", snappedf(s - partie.vie.sante, 0.1))

func petit_raptor() -> void:
	var a := await raptor(pre + Vector3(3, 0, 0), true); var c := await raptor(pre + Vector3(-3, 0, 0), true); c.sexe = "m"; for q in [a, c]: q.joie = 1.0; q.repos = 0.0; q.faim = 90.0; q.soif = 90.0; q.ordre = "reste"
	verifie("prêts", b.pret_pour_un_petit(a) and b.pret_pour_un_petit(c), b.pourquoi_pas(a)); b.marie(); verifie("elle attend un petit", a.porte > 0.0, b.pourquoi_pas(a)); a.porte = 0.5; await attends(2.5)
	var bebe := b.animaux.filter(func(q: Animal) -> bool: return q.espece == "raptor" and q.petit()); verifie("un bébé raptor", bebe.size() == 1 and bebe[0].taille() < 0.4, bebe.size()); partie.fenetre.ouvre_une_bete(a); await attends(0.4); partie.fenetre.ouvre_une_bete(bebe[0]); await attends(0.4); partie.fenetre.ferme()

func sauve() -> void:
	var a := await raptor(pre + Vector3(3, 0, 0), true); a.ordre = "reste"; partie.inventaire.sac.ajoute("selle_acier", 1); b.selle(a, "selle_acier"); var q := piece("totem", pre + Vector3(6, 0, 6)); q.charge = 0.4; await attends(0.3)
	partie.enregistre(true); partie.attend_l_ecriture(); monde.queue_free(); await attends(0.5); await ouvre(); await attends(2.0); b = partie.betes
	var l := b.animaux.filter(func(k: Animal) -> bool: return k.a_nous); verifie("il est encore là, sellé", l.size() == 1 and l[0].selle == "selle_acier" and l[0].nom == a.nom, l.size())
	var t := partie.batiments.libres.filter(func(k: Piece) -> bool: return k.quoi == "totem"); verifie("le totem aussi", t.size() == 1 and absf(t[0].charge - 0.4) < 0.05)
