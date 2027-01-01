extends SceneTree
## Un singe au clavier : il appuie sur n'importe quoi pendant longtemps, et on vérifie que rien ne casse.
##   gdl /jeu --fixed-fps 60 -s res://essai/singe.gd -- graine minutes
var monde: Node
var p: Personnage
var vue: Vue
var partie: Partie
var h := RandomNumberGenerator.new()
var plaintes := {}

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	h.seed = int(a[0]) if a.size() > 0 else 1
	seed(h.seed)
	var minutes := float(a[1]) if a.size() > 1 else 5.0
	Fluidite.actif = false; Partie.sauve = false; Touches.essai = true
	monde = load("res://monde/monde.tscn").instantiate(); root.add_child(monde)
	await process_frame
	p = monde.get_node("Personnage"); vue = p.get_node("Vue"); partie = monde.partie
	for q in {"planche": 900, "fibre": 600, "pierre": 200, "silex": 60, "ble": 40, "compost": 5, "mais": 10, "patate": 6, "carotte": 9}: partie.inventaire.sac.ajoute(q, {"planche": 900, "fibre": 600, "pierre": 200, "silex": 60, "ble": 40, "compost": 5, "mais": 10, "patate": 6, "carotte": 9}[q])
	for g in Culture.PLANTES: partie.inventaire.sac.ajoute(g, 12)
	for o in ["hache", "pioche", "faucille", "seau"]: partie.inventaire.ajoute(o, 1)
	for q: Dictionary in Schemas.LISTE: partie.progres.connus[q.cle] = true
	partie.progres.dons.poids = 60; partie.progres.applique()
	partie.inventaire.sac.ajoute("arbre_chene", 6)
	var compte := {}
	var fin := Partie.temps + minutes * 60.0
	var tenues := {}
	while Partie.temps < fin:
		var de := h.randf()
		var quoi := ""
		if partie.fenetre.ouverte or not partie.vie.vivant or paused:
			if not partie.vie.vivant: quoi = "revenir"; partie.ecran_de_mort.revient()
			elif paused:
				quoi = "reprendre"
				for n in monde.get_children():
					if n is Pause: n.reprend()
			elif de < 0.25: quoi = "ferme"; touche(["inventaire", "pause", "interagir"][h.randi() % 3])
			elif de < 0.75: quoi = "clic dans la fenêtre"; await clic_dans_la_fenetre()
			else: quoi = "glisse"; await glisse()
		elif de < 0.10: quoi = "bâtit"; await batit()
		elif de < 0.13: quoi = "va à un arbre"; await va_a_un_arbre()
		elif de < 0.17: quoi = "va à une construction"; await va_a_une_piece()
		elif de < 0.22: quoi = "marche"; marche()
		elif de < 0.30:
			quoi = "arrête"
			arrete()
		elif de < 0.34: quoi = "saute"; touche("sauter")
		elif de < 0.52: quoi = "regarde"; vue.lacet += h.randf_range(-1.6, 1.6); vue.tangage = clampf(h.randf_range(-1.1, 0.35), -1.5, 1.5)
		elif de < 0.64: quoi = "E"; touche("interagir")
		elif de < 0.74: quoi = "clic"; touche("frapper", h.randf_range(0.05, 1.5))
		elif de < 0.82: quoi = "molette"; roule()
		elif de < 0.87: quoi = "B"; touche("construire")
		elif de < 0.90: quoi = "R"; touche("tourner")
		elif de < 0.92: quoi = "X"; touche("demonter", 1.0)
		elif de < 0.945: quoi = "chiffre"; touche("barre_%d" % h.randi_range(1, 9))
		elif de < 0.958: quoi = "F"; touche("manger")
		elif de < 0.972: quoi = "sac"; touche("inventaire")
		elif de < 0.987: quoi = "P"; touche("voler")
		elif de < 0.989: quoi = "Échap"; touche("pause")
		elif de < 0.994: quoi = "téléporte"; ailleurs()
		else: quoi = "se blesse"; partie.vie.perd(h.randf_range(5, 80), "chute")
		compte[quoi] = compte.get(quoi, 0) + 1
		for i in h.randi_range(2, 22): await process_frame
		controle(quoi)
	print("actions : ", compte)
	print("constructions ", partie.batiments.toutes().size(), ", maisons ", partie.batiments.groupes.size(), ", arbres coupés ", partie.vegetation.abattus().size(), ", rochers cassés ", partie.vegetation.scans.casses.size(), ", objectif « ", partie.objectif(), " »")
	Partie.sauve = true; partie.enregistre(true); var d := partie.lis(); Partie.sauve = false
	print("sauvegarde relue : ", not d.is_empty(), " ", d.get("batiments", {}).get("maisons", []).size(), " maisons")
	DirAccess.remove_absolute(Partie.FICHIER); DirAccess.remove_absolute(Partie.FICHIER + ".avant")
	print("=== ", "RIEN À SIGNALER" if plaintes.is_empty() else str(plaintes))
	quit()

func donne() -> void:
	for q in {"planche": 900, "fibre": 400, "pierre": 100, "silex": 30, "ble": 20, "graine_ble": 9, "graine_rouge": 9, "graine_mais": 9, "arbre_chene": 3, "arbre_bouleau": 3}:
		if partie.inventaire.combien_de(q) < 60: partie.inventaire.sac.ajoute(q, {"planche": 900, "fibre": 400, "pierre": 100, "silex": 30, "ble": 20, "graine_ble": 9, "graine_rouge": 9, "graine_mais": 9, "arbre_chene": 3, "arbre_bouleau": 3}[q])
	for o in ["hache", "pioche", "faucille", "seau"]:
		if partie.inventaire.combien_de(o) < 1: partie.inventaire.ajoute(o, 1)
	# et n'importe quoi d'autre : matières, habits, plats, fusées
	var tout := Objets.FICHES.keys()
	for k in 7:
		var q: String = tout[h.randi() % tout.size()]
		if Objets.fiche(q).genre != Objets.Genre.ARBRE and partie.inventaire.combien_de(q) < 3: partie.inventaire.sac.ajoute(q, 200 if Objets.fiche(q).genre == Objets.Genre.MATIERE else 1)
	for q: String in ["brique", "verre", "tissu", "corde", "acier", "clou", "lingot", "resine"]:
		if h.randf() < 0.3 and partie.inventaire.combien_de(q) < 50: partie.inventaire.sac.ajoute(q, 100)

func batit() -> void:
	arrete(); donne()
	partie.batir.ouvre(true)
	for k in h.randi_range(2, 9):
		partie.batir.choisit(h.randi() % (Pieces.ORDRE.size() if h.randf() < 0.8 else 9)); partie.batir.tours = h.randi() % 4
		for essai in 10:
			vue.lacet += h.randf_range(-0.7, 0.7); vue.tangage = h.randf_range(-0.9, 0.5)
			for i in 3: await process_frame
			if partie.batir.choix and partie.batir.choix.refus == "":
				await touche("frapper"); break
		for i in 12: await process_frame
	partie.batir.ouvre(false)

func va_a_un_arbre() -> void:
	arrete(); donne()
	var a: Vegetation.Plant = partie.vegetation.arbre_pres(p.global_position, 40.0)
	if a == null: return
	partie.va(a.place + Vector3(1.5, 0.4, 0)); for i in 10: await process_frame
	vue.lacet = PI / 2; vue.tangage = -0.1
	await touche("frapper", h.randf_range(1.0, 9.0))

func va_a_une_piece() -> void:
	arrete()
	var l := partie.batiments.toutes()
	if l.is_empty(): return
	var q: Piece = l[h.randi() % l.size()]
	partie.va(q.global_position + Vector3(h.randf_range(-2, 2), 0.5, h.randf_range(-2, 2))); for i in 15: await process_frame
	var d := q.global_position + Vector3.UP * 0.3 - vue.camera.global_position
	vue.lacet = atan2(-d.x, -d.z); vue.tangage = atan2(d.y, Vector2(d.x, d.z).length())
	for i in 8: await process_frame
	await touche(["interagir", "interagir", "demonter"][h.randi() % 3], h.randf_range(0.1, 1.2))

func marche() -> void:
	Input.action_press(["avance", "avance", "avance", "gauche", "droite", "recule"][h.randi() % 6])
	if h.randf() < 0.4: Input.action_press("courir")
	if p.vol and h.randf() < 0.7: Input.action_press("sauter" if h.randf() < 0.5 else "descendre")

func arrete() -> void:
	for t in ["avance", "gauche", "droite", "recule", "courir", "sauter", "descendre"]: Input.action_release(t)

func roule() -> void:
	for i in h.randi_range(1, 6):
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN if h.randf() < 0.6 else MOUSE_BUTTON_WHEEL_UP
		e.pressed = true; e.factor = 1.0; Input.parse_input_event(e)

func touche(nom: String, combien := 0.06) -> void:
	var e := InputEventAction.new(); e.action = nom; e.pressed = true; Input.parse_input_event(e)
	for i in maxi(int(combien * 60.0), 1): await process_frame
	e = InputEventAction.new(); e.action = nom; e.pressed = false; Input.parse_input_event(e)

func souris(ou: Vector2, bouton := 0, appuie := false, maj := false) -> void:
	var e: InputEventMouse
	if bouton == 0: e = InputEventMouseMotion.new(); e.relative = Vector2(15, 5)
	else: e = InputEventMouseButton.new(); e.button_index = bouton; e.pressed = appuie; e.shift_pressed = maj
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if appuie else 0
	e.position = ou; e.global_position = ou
	root.push_input(e, true)
	await process_frame

func point() -> Vector2:
	var l: Array = partie.fenetre._cases + partie.fenetre._autres + partie.fenetre._droite.find_children("*", "Button", true, false)
	var c: Control = l[h.randi() % l.size()]
	return c.get_global_rect().get_center() if is_instance_valid(c) else Vector2.ZERO

func clic_dans_la_fenetre() -> void:
	var ou := point(); var b := MOUSE_BUTTON_LEFT if h.randf() < 0.75 else MOUSE_BUTTON_RIGHT
	await souris(ou); await souris(ou, b, true, h.randf() < 0.3); await souris(ou, b, false)

func glisse() -> void:
	var a := point(); var b := point() if h.randf() < 0.93 else Vector2(8, 400)
	await souris(a); await souris(a, MOUSE_BUTTON_LEFT, true)
	for k in 5: await souris(a.lerp(b, (k + 1) / 5.0), 0, true)
	await souris(b, MOUSE_BUTTON_LEFT, false)

func ailleurs() -> void:
	for i in 60:
		var x := h.randf_range(-900, 900); var z := h.randf_range(-900, 900)
		if Carte.hauteur(x, z) > 1.5: partie.va(Vector3(x, maxf(Carte.hauteur(x, z), Carte.eau(x, z) - 1.2) + 0.1, z)); return

func dis(quoi: String, detail: Variant) -> void:
	if not plaintes.has(quoi): print("!! ", quoi, " : ", detail, " à ", Partie.temps)
	plaintes[quoi] = plaintes.get(quoi, 0) + 1

var _bloque := 0.0
var _avant := Vector3.ZERO

func controle(quoi: String) -> void:
	var q := p.global_position
	if not q.is_finite(): dis("position impossible", q)
	if q.y < Carte.hauteur(q.x, q.z) - 0.6: dis("sous le sol", [q, Carte.hauteur(q.x, q.z), quoi])
	if partie.vie.vivant and not partie.endormi and p.fige != partie.fenetre.ouverte: dis("figé sans fenêtre (ou l'inverse)", [p.fige, partie.fenetre.ouverte, quoi])
	if partie.batir.ouvert and partie.fenetre.ouverte: dis("construit avec le sac ouvert", quoi)
	if vue.frappe.construit != partie.batir.ouvert: dis("clic et construction pas d'accord", quoi)
	for s in [partie.inventaire.sac] + partie.batiments.libres.filter(func(x): return x.sac != null).map(func(x): return x.sac):
		for c in s.cases:
			if c != null and (c.combien <= 0 or c.combien > Objets.pile(c.quoi)): dis("pile impossible", [c, quoi])
	for g in partie.batiments.groupes:
		for cle in g.cases:
			if not is_instance_valid(g.cases[cle]): dis("pièce disparue", cle)
			elif not partie.batiments.tient(g, cle, Pieces.genre(g.cases[cle].quoi)): dis("pièce qui ne tient à rien", [cle, g.cases[cle].quoi, quoi])
	if vue.frappe.outil != partie.inventaire.outil(): dis("outil en main différent du sac", [vue.frappe.outil, partie.inventaire.outil(), quoi])
	if partie.vie.vivant and (partie.vie.faim < 0 or partie.vie.sante <= 0): dis("jauge impossible", partie.vie.donnees())
