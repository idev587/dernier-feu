extends SceneTree
# Joue une petite partie toute seule et prend des photos. godot --fixed-fps 60 -s res://essai/photo.gd -- "scénario"
# scénario : actions séparées par des espaces : +avance -avance s0.5 (attendre) v10,20 (souris) p_nom (photo) i (infos)
func _initialize() -> void:
	joue()

func joue() -> void:
	allege_les_shaders('res://monde')
	allege_les_shaders('res://survie')
	allege_les_shaders('res://betes')
	Partie.sauve = OS.has_environment("SAUVE")      # SAUVE=/jeu/.essais/partie.save : ouvre une vraie partie
	if Partie.sauve:
		var f := FileAccess.open(Partie.FICHIER, FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(OS.get_environment("SAUVE")))
		f.close()
	# Le ciel d'abord (il a besoin d'être vraiment dessiné), puis on le fige. CIEL=2048 pour la vraie finesse.
	# HEURE=21.5 GRIS=1 : l'heure et la pluie de la photo
	Journee.arrete = true
	if OS.get_environment('HEURE') != '': Journee.heure = float(OS.get_environment('HEURE'))
	if OS.get_environment('GRIS') != '':
		Journee.gris = float(OS.get_environment('GRIS'))
		Journee.mouille = 1.0 if Journee.gris > 0.7 else 0.0
	var ciel := Nuages.installe(self, 1024 if OS.get_environment('SANS').contains('fin') else 2048)
	ciel.fige = true
	await ciel.pret
	ciel._en_cours = -1
	RenderingServer.render_loop_enabled = false
	Fluidite.actif = false
	memoire('ciel')
	Accueil.voulu = OS.has_environment("ACCUEIL")
	monde = load("res://monde/monde.tscn").instantiate()
	root.add_child(monde)
	memoire('monde')
	await process_frame
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.anisotropic_filtering_level = Viewport.ANISOTROPY_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	if OS.get_environment('ECHELLE') != '': root.scaling_3d_scale = float(OS.get_environment('ECHELLE'))    # moins de mémoire
	if OS.get_environment('TAILLE') != '':                       # TAILLE=1280x720 : des photos plus petites, bien plus vite
		var tx := OS.get_environment('TAILLE').split('x'); root.mode = Window.MODE_WINDOWED; root.size = Vector2i(int(tx[0]), int(tx[1]))
	match OS.get_environment('LISSE'):
		'non': root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	for n in monde.get_children():
		if n is Fluidite:
			n.niveau = 0
			n.applique()
	if OS.get_environment('ECHELLE') != '': root.scaling_3d_scale = float(OS.get_environment('ECHELLE'))
	monde.get_node('Ciel').environment.sky.radiance_size = Sky.RADIANCE_SIZE_32
	# ma machine d'essai n'a pas de carte graphique : on remplace les images compressées par les originales, plus rapides à lire
	images_de(monde.terrain.grille.material_override)
	for me in monde.eau.matieres: images_de(me)
	for n in ['peau', 'tissu']:
		var m: StandardMaterial3D = load('res://personnage/%s.tres' % n)
		m.albedo_texture = brute('personnage/%s_couleur' % n)
		m.normal_texture = brute('personnage/%s_relief' % n)
		if m.roughness_texture:
			m.roughness_texture = brute('personnage/peau_orm')
			m.ao_texture = m.roughness_texture
	images_brutes(monde.get_node('Vegetation'))
	# les objets fabriqués : on prépare leurs matières avec les images d'origine
	for f in Modeles.fichiers():
		if f.ends_with(".glb"): Modeles.forme(f.get_file().get_basename())
	for nom: String in Modeles._matieres: images_de(Modeles._matieres[nom])
	Betes.prepare()
	for nom: String in Peaux._matieres: images_de(Peaux._matieres[nom])
	for fo in monde.vegetation.scans.formes.values(): images_de(fo.surface_get_material(0))
	memoire('images')
	var e: Environment = monde.get_node('Ciel').environment
	for x in OS.get_environment('SANS').split(','):
		match x:
			'ciel': e.background_mode = Environment.BG_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.6, .7, .9); e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			'ssao': e.ssao_enabled = false
			'ssil': e.ssil_enabled = false
			'rayons': e.volumetric_fog_enabled = false
			'glow': e.glow_enabled = false
			'ombre': monde.get_node('Soleil').shadow_enabled = false
			'herbe': monde.get_node('Herbe').visible = false
			'veg': monde.vegetation.visible = false
			'eau': monde.eau.visible = false
			'sol': monde.get_node('Terrain').visible = false
			'bras': monde.get_node('Personnage/Vue/Camera').cull_mask &= ~2
			'ecran':
				for n in root.find_children('*', 'CanvasLayer', true, false):
					if n.layer > 0: n.process_mode = Node.PROCESS_MODE_DISABLED; n.visible = false
	if OS.get_environment('MESURE') != '': cache_tout()
	printerr('chargé ', Time.get_ticks_msec())
	root.disable_3d = true                      # entre deux photos, on ne dessine pas le monde : c'est cent fois plus rapide
	await process_frame
	var p: CharacterBody3D = monde.get_node("Personnage")
	var vue: Node3D = p.get_node("Vue")
	for a in OS.get_cmdline_user_args()[0].split(" ", false):
		var r := a.substr(1)
		printerr('> ', a, ' ', Time.get_ticks_msec(), ' image ', Engine.get_frames_drawn())
		match a[0]:
			"+": Input.action_press(r)
			"-": Input.action_release(r)
			"s":
				for i in int(float(r) * 60.0):
					await process_frame
					if OS.has_environment("VOIR"): printerr("  image ", Time.get_ticks_msec())
			"v":
				var v := r.split_floats(",")
				vue.lacet = deg_to_rad(v[0])
				vue.tangage = deg_to_rad(v[1])
			"A":                                    # aller devant un modèle : Achene,3[,angle] (à 3 m, face à lui)
				var l := r.split(",")
				for o in monde.get_node("Vegetation").get_children():
					if String(o.name).to_lower().begins_with(l[0]) and (not o is Arbre or o.coups_restants > 0):
						var d := Vector3(p.global_position.x - o.global_position.x, 0, p.global_position.z - o.global_position.z).normalized()
						if l.size() > 2: d = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(float(l[2])))
						p.global_position = o.global_position + d * float(l[1]) + Vector3.UP * .05
						p.velocity = Vector3.ZERO
						p.reset_physics_interpolation()
						vue.lacet = atan2(d.x, d.z)
						vue.tangage = 0
						printerr("devant ", l[0], " ", o.global_position.snappedf(.1))
						break
			"c", "C":                                # souris : c = appuie, C = relâche le bouton gauche
				var cl := InputEventMouseButton.new()
				cl.button_index = MOUSE_BUTTON_LEFT
				cl.pressed = a[0] == "c"
				Input.parse_input_event(cl)
			"B":                                    # va devant le bout du tronc couché de cette espèce
				for o in monde.get_node("Vegetation").get_children():
					if o is Chute and o.espece == r:
						var h: Vector3 = o.to_global(Vector3(o._sommet.x, o._sommet.y, o._sommet.z))
						var y: Vector3 = o.global_basis.y
						y = Vector3(y.x, 0, y.z).normalized()
						p.global_position = Vector3(h.x, 0.05, h.z) + y * 1.0 + y.rotated(Vector3.UP, -PI / 2) * 1.35
						p.velocity = Vector3.ZERO; p.reset_physics_interpolation()
						var d: Vector3 = h - y * 0.7 - p.global_position
						vue.lacet = atan2(-d.x, -d.z); vue.tangage = -atan2(1.55, Vector2(d.x, d.z).length())
			"z": Engine.time_scale = float(r)       # ralenti : z0.1
			"G": vue.frappe.impose = int(r)         # impose le geste : 0 droit, 1 crochet, 2 plongeant
			"t": Chute.duree_tronc = float(r)       # combien de temps reste le tronc au sol
			"F":                                    # frappe un arbre à distance : Fchene,9 — il tombera vers la droite de l'image
				var l := r.split(",")
				for o in monde.get_node("Vegetation").get_children():
					if o is Arbre and String(o.name).to_lower().begins_with(l[0]) and o.coups_restants > 0:
						var droite: Vector3 = vue.camera.global_basis.x
						var vise: Vector3 = o.global_position + Vector3.UP * 1.5 - droite * 0.6 + vue.camera.global_basis.z * 0.25
						for k in int(l[1]):
							o.recoit_un_coup(vise + Vector3.UP * randf_range(-0.05, 0.05), droite)
						break
			"N":                                    # un point impossible devant les yeux (pour vérifier Nettoie) ; N0 : sans le nettoyage
				if r == "0": monde.get_node("Ciel").compositor = null
				else:
					var q := MeshInstance3D.new()
					q.mesh = QuadMesh.new()
					q.mesh.size = Vector2.ONE * 0.012
					var m := ShaderMaterial.new()
					m.shader = Shader.new()
					m.shader.code = "shader_type spatial;\nrender_mode unshaded;\nuniform float z = 0.0;\nvoid fragment() { ALBEDO = vec3(z / z); }"
					q.material_override = m
					vue.camera.add_child(q)
					q.position = Vector3(0, 0.2, -1.5)
			"H":                                    # cache ou remontre un morceau du monde : Hambiance, Hherbe, Hpres, Hmoyen, Hphotos, Hloin, Hlointains, Hbuissons, Harbres
				var fl: Flore = monde.vegetation.flore
				var l: Array = []
				match r:
					"ambiance": l = [monde.ambiance]
					"herbe": l = [monde.herbe]
					"pres": l = fl._pres
					"moyen": l = fl._moyen
					"photos": l = fl.get_children().filter(func(n): return n.material_override == fl._photos)
					"loin": l = fl.get_children().filter(func(n): return n.material_override == fl._photos_loin)
					"lointains": l = monde.vegetation.get_children().filter(func(n): return n is Lointains)
					"buissons":
						for q in monde.vegetation._buissons.values(): l.append_array(q)
					"arbres": l = monde.vegetation.get_children().filter(func(n): return n is Arbre)
				for n in l: n.visible = not n.visible
				printerr("cache ", r, " ", l.size())
			"I":                                    # inventaire et état des arbres
				var restent := []
				for o in monde.get_node("Vegetation").get_children():
					if o is Arbre and o.coups_restants < Arbre.COUPS: restent.append([o.name, o.coups_restants, o.creux])
				printerr("inventaire ", p.get_node("Inventaire").contenu, " arbres ", restent)
			"b":                                    # un raptor devant : brace,avant,droite,cap relatif,geste,instant[,selle] (à l'arrêt)
				var l := r.split(","); var an := Animal.new(); an.numero = 9000 + randi() % 900; an.espece = "raptor"; an.genes = Especes.genes("raptor", Betes.hasard(), l[0].replace("_", " ")); an.genes.taille = 1.0
				var ou: Vector3 = p.global_position + Basis(Vector3.UP, vue.lacet) * Vector3(float(l[2]), 0, -float(l[1])); ou.y = Carte.hauteur(ou.x, ou.z); an.place = ou; an.lacet = vue.lacet + deg_to_rad(float(l[3])); an.vie = 100.0
				if l.size() > 6: an.selle = l[6]
				monde.partie.betes.animaux.append(an); an.bete = Bete.cree(an, monde.partie.betes); monde.partie.betes.add_child(an.bete); an.bete.set_process(false); await process_frame
				an.bete.global_position = ou; an.bete._anim.play(l[4]); an.bete._anim.seek(float(l[5]), true); an.bete._anim.pause()
			"e":                                    # prendre un outil : earc[,munition]
				var l := r.split(","); monde.partie.inventaire.sac.ajoute(l[0], 1)
				if l.size() > 1: monde.partie.inventaire.sac.ajoute(l[1], 40)
				monde.partie.utilise(monde.partie.inventaire.sac.cases.find_custom(func(c): return c != null and c.quoi == l[0]))
			"j":                                    # en selle sur la dernière bête ajoutée
				var an: Animal = monde.partie.betes.animaux[-1]; an.a_nous = true; an.bete.set_process(true); monde.partie.betes.monte_sur(an.bete)
			"n":                                    # poser une pièce : nquoi,avant,droite,angle
				var l := r.split(","); var ou: Vector3 = p.global_position + Basis(Vector3.UP, vue.lacet) * Vector3(float(l[2]), 0, -float(l[1])); ou.y = Carte.hauteur(ou.x, ou.z)
				var ch := Batiments.Choix.new(); ch.place = Transform3D(Basis(Vector3.UP, vue.lacet + deg_to_rad(float(l[3]))), ou); monde.partie.batiments.pose(l[0], ch)
			"D":                                    # distance au modèle : Dchene
				for o in monde.get_node("Vegetation").get_children():
					if o.get_meta("espece", "") == r:
						printerr("distance à ", r, " ", snappedf(Vector2(p.global_position.x - o.global_position.x, p.global_position.z - o.global_position.z).length(), .01), " hauteur ", snappedf(p.global_position.y, .01), " au sol ", p.au_sol)
						break
			"W":                                    # aller quelque part : Wx,z,lacet,tangage[,hauteur au-dessus du sol] (en l'air : le joueur est figé)
				var v := r.split_floats(",")
				var haut := v[4] if v.size() > 4 else 0.0
				p.global_position = Vector3(v[0], maxf(Carte.hauteur(v[0], v[1]), Carte.eau(v[0], v[1]) - 1.45) + 0.05 + haut, v[1])
				p.velocity = Vector3.ZERO
				p.set_physics_process(haut == 0.0)
				p.reset_physics_interpolation()
				vue.lacet = deg_to_rad(v[2]); vue.tangage = deg_to_rad(v[3])
				vue._process(0.0)
				monde.air_du_biome(p.global_position + Vector3.UP * 1.6, 0.0)
				printerr('  exposition ', monde.get_node('Ciel').environment.tonemap_exposure, ' clarté ', monde.get_node('Ciel').environment.ambient_light_energy)
				monde.vegetation.cherche(p.global_position)
				while not monde.vegetation._a_planter.is_empty(): monde.vegetation.plante(monde.vegetation._a_planter.pop_back())
				monde._process(0.0)
				monde.vegetation.flore.finis(vue.camera.global_position)
				if OS.get_environment('MESURE') != '': cache_tout()
				for i in 2: await process_frame
			"P":                                    # se placer : Px,z
				var v := r.split_floats(",")
				p.global_position = Vector3(v[0], Carte.hauteur(v[0], v[1]) + 0.05, v[1])
				p.reset_physics_interpolation()
			"r":
				var v := r.split_floats(",")
				vue.souris += Vector2(v[0], v[1])
			"p":
				RenderingServer.render_loop_enabled = true
				root.disable_3d = false
				var combien := int(OS.get_environment('IMAGES')) if OS.has_environment('IMAGES') else 9      # avec un lissage dans le temps, il faut plusieurs images
				for i in combien:
					if _tourne != 0.0: vue.lacet += _tourne
					await process_frame
				printerr(r, ' ', Time.get_ticks_msec(), ' exposition ', snappedf(monde.get_node('Ciel').environment.tonemap_exposure, 0.01), ' clarté ', snappedf(monde.get_node('Ciel').environment.ambient_light_energy, 0.01), ' ombre ', snappedf(monde._ombre, 0.01), ' arbres ', Carte.sous_les_arbres(p.global_position.x, p.global_position.z), ' soleil ', Carte.soleil(p.global_position.x, p.global_position.z), ' ici ', p.global_position.snappedf(0.1))
				root.get_texture().get_image().save_jpg("/jeu/.essais/%s.jpg" % r, 0.92)
				RenderingServer.render_loop_enabled = false
				root.disable_3d = true
			"!": _tourne = deg_to_rad(float(r))      # pendant les images d'une photo, la caméra tourne de tant de degrés par image
			"T":                                    # pose d'essai : Tmain;poignet;pointe;dos;plis[;ecart]  (main = d ou g)
				var l := r.split(";")
				var v := func(i): var f: PackedFloat64Array = l[i].split_floats(","); return Vector3(f[0], f[1], f[2])
				var att := Tenues.Attitude.new(v.call(1), v.call(2), v.call(3), Array(l[4].split_floats(",")), float(l[5]) if l.size() > 5 else 0.0)
				var br: Bras = vue.get_node("Camera/Bras")
				(br.tenue.droite if l[0] == "d" else br.tenue.gauche).repos = att
			"O":                                    # outil factice dans la main : Ohache, Ofusil, Orien
				vue.frappe.outil = r.trim_prefix("rien"); (vue.get_node("Camera/Bras") as Bras).prend(vue.frappe.outil)
			"k", "l":                               # k = appuie sur une vraie touche, l = la relâche
				var t := InputEventKey.new()
				t.physical_keycode = OS.find_keycode_from_string(r)
				t.pressed = a[0] == "k"
				Input.parse_input_event(t)
			"m":
				var mo := InputEventMouseMotion.new()
				var d := r.split_floats(",")
				mo.relative = Vector2(d[0], d[1])
				Input.parse_input_event(mo)
			"h":                                    # hauteur maximale pendant r secondes
				var h := 0.0
				for i in int(float(r) * 60.0):
					await process_frame
					h = maxf(h, p.global_position.y)
				printerr("hauteur ", snappedf(h, 0.01))
			"M":                                    # qui coûte cher ? les triangles, en cachant un groupe à la fois
				RenderingServer.render_loop_enabled = true
				root.disable_3d = false
				var so: DirectionalLight3D = monde.get_node("Soleil")
				for g in _groupes:
					montre(g, true)
					var mes := []
					for ombre in [true, false]:
						so.shadow_enabled = ombre
						await process_frame
						await process_frame
						await RenderingServer.frame_post_draw
						mes.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) / 1000)
						mes.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
					printerr("  %-10s %6d k triangles, dont ombres %6d k, %d dessins" % [g, mes[0], mes[0] - mes[2], mes[1]])
					montre(g, false)
				so.shadow_enabled = true
			"Q":                                    # allège l'image comme sur un PC trop lent : Q1, Q2 ou Q3
				monde.get_node("Fluidite").niveau = int(r)
				monde.get_node("Fluidite").applique()
			"J":                                    # le joueur reçoit des objets : Jplanche,200
				var l := r.split(",")
				monde.partie.inventaire.ajoute(l[0], int(l[1]))
			"U":                                    # se sert de cet objet (prendre l'outil, manger) : Uhache
				for q in 45:
					var ca = monde.partie.inventaire.sac.cases[q]
					if ca != null and ca.quoi == r: monde.partie.utilise(q); break
			"L":                                    # place une pièce directement : Lcoffre,x,z[,angle] (sur le sol)
				var l := r.split(",")
				var ch := Batiments.Choix.new()
				ch.place = Transform3D(Basis(Vector3.UP, deg_to_rad(float(l[3]) if l.size() > 3 else 0.0)), Vector3(float(l[1]), Carte.hauteur(float(l[1]), float(l[2])) + (0.1 if l[0] == "parcelle" else 0.0), float(l[2])))
				var pi: Piece = monde.partie.batiments.pose(l[0], ch, {"espece": "chene", "age": 0.5})
				if l.size() > 4: pi.culture.seme(l[4]); pi.culture.eau = 90.0; pi.culture.age = float(l[5]); pi.culture._process(0.0)
			"E": construit_une_maison(r.split_floats(","))            # Ex,z,angle[,combien de murs[,1 : en pierre]]
			"$":                                    # la santé, la faim... : $faim,12
				var l := r.split(",")
				monde.partie.vie.set(l[0], float(l[1]))
			"V":                                    # va devant ce plant de blé sauvage : V5 ; ou devant une plante : Vfougere
				var ou: Vector3
				if r.is_valid_int(): ou = monde.partie.ble.places[int(r)]
				else:
					for ca in monde.vegetation.flore._carreaux.values():
						for va in ca.par:
							if Flore.espece_de(va) == r and ou == Vector3.ZERO: ou = Vector3(ca.par[va][3], ca.par[va][7], ca.par[va][11])
				monde.partie.va(ou + Vector3(0.9, 0.1, 0.9)); monde.vegetation.flore.finis(ou); await process_frame
				p.reset_physics_interpolation(); vue._process(0.0)
				var de: Vector3 = ou + Vector3.UP * 0.25 - (p.global_position + Vector3.UP * 1.65)
				vue.lacet = atan2(-de.x, -de.z); vue.tangage = atan2(de.y, Vector2(de.x, de.z).length())
				vue._process(0.0)
			"q":                                    # l'heure et le temps qu'il fait : q21.5 ou q14:1 (pluie)
				var hg := r.split(":")
				Journee.heure = float(hg[0]); Journee.gris = float(hg[1]) if hg.size() > 1 else 0.0; Journee.mouille = 1.0 if Journee.gris > 0.7 else 0.0
				root.disable_3d = true
				RenderingServer.render_loop_enabled = true
				monde.journee.regle(true)
				await process_frame
				ciel.refais()
				await ciel.pret
				ciel._en_cours = -1
				RenderingServer.render_loop_enabled = false
				monde.journee.regle(true)
				for i in 2: await process_frame
				monde.air_du_biome(vue.camera.global_position, 0.0)
			"g":                                    # gcolis,x,z,rareté · gfeu (le brasier brûle) · gcarnet,2 (va devant) · gfilon · gniveau,12
				var gg := r.split(",")
				match gg[0]:
					"colis":
						monde.partie.largage.envoie(int(gg[3]), Vector3(float(gg[1]), Carte.hauteur(float(gg[1]), float(gg[2])), float(gg[2])))
						monde.partie.largage._descend = 0.999; monde.partie.largage._force = 1.0
					"feu": monde.partie.dernier_feu.donne = {"planche": 200, "lingot": 20}; monde.partie.dernier_feu.allume = true; monde.partie.dernier_feu._force = 1.0; monde.partie.dernier_feu.montre()
					"sait":                             # tous les schémas (gsait), ou les premiers (gsait,8)
						for qs in Schemas.LISTE.slice(0, int(gg[1]) if gg.size() > 1 else 99): monde.partie.progres.connus[qs.cle] = true
						monde.partie.progres.savoir = 14; monde.partie.progres.change.emit()
					"etoile":                           # une météorite déjà tombée : getoile,x,z
						monde.partie.meteores.place = Vector3(float(gg[1]), Carte.hauteur(float(gg[1]), float(gg[2])), float(gg[2])); monde.partie.meteores.atterrit()
					"vole":                             # elle traverse le ciel, à ce point du vol : gvole,x,z,0.6
						monde.partie.meteores.tombe(Vector3(float(gg[1]), Carte.hauteur(float(gg[1]), float(gg[2])), float(gg[2]))); monde.partie.meteores._vol = float(gg[3])
					"huitre":                           # sous l'eau, devant une huître (ghuitre,3) ou un coffre englouti (ghuitre,c)
						var tr: Fonds.Trouvable = monde.partie.fonds.tous.filter(func(t): return t.coffre == (gg[1] == "c") and Carte.eau(t.position.x, t.position.z) > t.position.y + 2.7)[0 if gg[1] == "c" else int(gg[1])]
						var pl: Vector3 = tr.global_position + Vector3(1.9, 0.1, 1.2); pl.y = maxf(pl.y, Carte.hauteur(pl.x, pl.z) + 0.1)
						p.set_physics_process(false); monde.partie.va(pl); p.plonge = true; p.nage = true; p.profondeur = Carte.eau(pl.x, pl.z) - pl.y
						await process_frame; vue._process(0.0)
						var dh: Vector3 = tr.global_position + Vector3.UP * 0.2 - (pl + Vector3.UP * 1.65)
						vue.lacet = atan2(-dh.x, -dh.z); vue.tangage = atan2(dh.y, Vector2(dh.x, dh.z).length()); vue._process(0.0)
						monde.vegetation.flore.finis(vue.camera.global_position); monde._process(0.0)
						printerr("huître à ", tr.global_position, " eau ", Carte.eau(pl.x, pl.z))
					"arbre":                            # devant cet arbre : garbre,chene
						var pa = monde.vegetation.plants.filter(func(q): return q.espece == gg[1] and Carte.normale(q.place.x, q.place.z).y > 0.97)[int(gg[2]) if gg.size() > 2 else 0]
						monde.partie.va(pa.place + Vector3(1.5, 0.2, 0.3)); await process_frame
						var da: Vector3 = pa.place - p.global_position; vue.lacet = atan2(-da.x, -da.z); vue.tangage = -0.12; vue._process(0.0)
						monde.vegetation.flore.finis(vue.camera.global_position); monde._process(0.0)
					"pose":                             # une pièce devant nous : gpose,mortier,à droite,devant[,angle]
						var dr: Vector3 = Basis(Vector3.UP, vue.lacet) * Vector3(float(gg[2]), 0, -float(gg[3])) + p.global_position
						var cp := Batiments.Choix.new(); cp.place = Transform3D(Basis(Vector3.UP, vue.lacet + deg_to_rad(float(gg[4]) if gg.size() > 4 else 0.0)), Vector3(dr.x, Carte.hauteur(dr.x, dr.z), dr.z))
						monde.partie.batiments.pose(gg[1], cp)
					"ferme":                            # un enclos garni, au plus près de x,z ; on le regarde de 11 m : gferme,0,-60[,lacet]
						var fm := plat(float(gg[1]), float(gg[2])); vue.lacet = deg_to_rad(float(gg[3]) if gg.size() > 3 else 150.0); vue.tangage = -0.1
						var fp: Vector3 = fm + Basis(Vector3.UP, vue.lacet) * Vector3(0, 0, 11.0); ferme(fm, vue.lacet)
						monde.partie.va(Vector3(fp.x, Carte.hauteur(fp.x, fp.z) + 0.1, fp.z)); vue._process(0.0); monde.vegetation.flore.finis(vue.camera.global_position); monde._process(0.0); printerr("ferme en ", fm)
					"bete":                             # gbete,vache,f,à droite,devant,angle[,âge[,race[,geste]]]
						var bb: Betes = monde.partie.betes; var ba := Animal.new(); ba.numero = bb.nouveau_numero(); ba.espece = gg[1]; ba.sexe = gg[2]; var bh := RandomNumberGenerator.new(); bh.seed = bb.animaux.size() * 7 + 3
						ba.genes = Especes.genes(gg[1], bh, gg[7].replace("_", " ") if gg.size() > 7 and gg[7] != "" else ""); ba.age = float(gg[6]) if gg.size() > 6 and gg[6] != "" else 1.0; ba.a_nous = true; ba.nom = bb.un_nom(ba); ba.vie = ba.vie_max(); ba.ordre = "reste"
						var bp: Vector3 = Basis(Vector3.UP, vue.lacet) * Vector3(float(gg[3]), 0, -float(gg[4])) + p.global_position; ba.place = Vector3(bp.x, Carte.hauteur(bp.x, bp.z), bp.z); ba.lacet = vue.lacet + deg_to_rad(float(gg[5])); bb.animaux.append(ba)
						ba.bete = Bete.cree(ba, bb); bb.add_child(ba.bete); ba.bete.reste = 999.0
						if gg.size() > 8: ba.bete.etat = "occupe"; ba.bete.couchee = gg[8] in ["couche", "dort"]; ba.bete.joue(gg[8], 0.0)
					"cache": root.use_occlusion_culling = gg[1] == "1"; printerr("relief qui cache : ", root.use_occlusion_culling)
					"mesure":                           # combien de dessins et de triangles
						RenderingServer.render_loop_enabled = true; root.disable_3d = false
						for mi in 4: await process_frame
						var vr := root.get_viewport_rid(); var vi := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE; var om := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
						printerr("MESURE ", p.global_position.snappedf(1.0), " regard ", roundi(rad_to_deg(vue.lacet)), " : dessins ", RenderingServer.viewport_get_render_info(vr, vi, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " + ombres ", RenderingServer.viewport_get_render_info(vr, om, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " ; triangles ", RenderingServer.viewport_get_render_info(vr, vi, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, "k + ombres ", RenderingServer.viewport_get_render_info(vr, om, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, "k"); RenderingServer.render_loop_enabled = false; root.disable_3d = true
					"site":                             # gsite,numéro,distance,angle[,hauteur des yeux] : devant un lieu à visiter
						var sl: Array = Sites.liste()[int(gg[1])]; var sm := Vector3(sl[2], Carte.hauteur(sl[2], sl[3]), sl[3]); var sa := deg_to_rad(sl[4] + float(gg[3]))
						var sp: Vector3 = sm + Vector3(sin(sa), 0, cos(sa)) * float(gg[2]); sp.y = Carte.hauteur(sp.x, sp.z) + 0.1 + (float(gg[4]) if gg.size() > 4 else 0.0)
						monde.partie.va(sp); vue.lacet = sa; vue.tangage = -0.04 - (float(gg[4]) if gg.size() > 4 else 0.0) / float(gg[2]); p.vol = gg.size() > 4; vue._process(0.0)
						for si in 4: monde.partie.sites.suis(sp)
						monde.vegetation.flore.finis(vue.camera.global_position); monde._process(0.0); printerr("site ", sl)
					"fiche": monde.partie.fenetre.ouvre_une_bete(monde.partie.betes.a_nous()[int(gg[1])])
					"troupeau":                         # gtroupeau,vache,0,12 : va devant un troupeau sauvage, à 12 m
						var tt: Betes.Troupeau = monde.partie.betes.troupeaux.filter(func(t): return t.espece == gg[1])[int(gg[2])]; var tl: float = vue.lacet
						var tp: Vector3 = tt.centre + Basis(Vector3.UP, tl) * Vector3(0, 0, float(gg[3])); monde.partie.va(Vector3(tp.x, Carte.hauteur(tp.x, tp.z) + 0.1, tp.z)); vue._process(0.0); monde.vegetation.flore.finis(vue.camera.global_position); monde._process(0.0)
					"village": village(p.global_position + Vector3(float(gg[1]), 0, float(gg[2])))      # une maison meublée, un atelier et un jardin : gvillage,0,-12
					"va":                               # gva,x,y,z,lacet,tangage : par rapport à la maison du village
						var mb: Vector3 = monde.partie.batiments.groupes[0].base.origin
						monde.partie.va(mb + Vector3(float(gg[1]), float(gg[2]), float(gg[3]))); vue.lacet = deg_to_rad(float(gg[4])); vue.tangage = deg_to_rad(float(gg[5])); vue._process(0.0)
						monde.vegetation.flore.finis(vue.camera.global_position); monde._process(0.0)
					"sac": monde.partie.inventaire.sac.ajoute(gg[1], int(gg[2])); if Objets.fiche(gg[1]).has("eau"): monde.partie.inventaire.sac.cases[monde.partie.inventaire.sac.cases.find_custom(func(c): return c != null and c.quoi == gg[1])].etat = 8
					"utilise": monde.partie.utilise(monde.partie.inventaire.sac.cases.find_custom(func(c): return c != null and c.quoi == gg[1]))
					"rayon": monde.partie.fenetre._rayon = gg[1]; monde.partie.fenetre._refaire = true
					"artifice":                         # un feu d'artifice déjà éclaté depuis 0,9 s : gartifice,x,z,haut
						var af := Artifice.lance(monde.partie, p.global_position + Vector3(float(gg[1]), float(gg[3]), float(gg[2]))); af._monte = 0.0; af._vitesse = Vector3.ZERO
					"serie": monde.partie.serie.combien = int(gg[1]); monde.partie.serie.reste = 5.0
					"gagne": monde.partie.gagne(gg[1], int(gg[2]), vue.camera.global_position - vue.camera.global_basis.z * 1.3, vue.camera.global_basis.z, gg.size() > 3)
					"boum": Explosion.saute(monde.partie, p.global_position + Basis(Vector3.UP, vue.lacet) * Vector3(0, 0, -float(gg[1])))
					"lunette": vue.longue_vue = float(gg[1]); vue.frappe.set_process(gg[1] == "0")
					"trouve": monde.partie.chiffres.trouvaille(gg[1])
					"bilan": monde.partie.tableau.bilan("Arbre abattu", int(gg[1]))
					"epingle": monde.partie.inventaire.epingle = gg[1]
					"schema": monde.partie.fenetre._schema = gg[1]
					"betes":
						for tr in monde.partie.betes.troupeaux: tr.vu = true
					"habits":
						for hq in ["casque_acier", "plastron_acier", "gantelets_acier", "jambieres_acier", "bottes_acier", "planeur"]: monde.partie.inventaire.sac.ajoute(hq, 1); monde.partie.utilise(monde.partie.inventaire.sac.cases.find_custom(func(cc): return cc != null and cc.quoi == hq))
					"plane":
						p.set_physics_process(true); p.planeur = true; p.plane = true; p.velocity = Vector3(0, -2, -8)
					"niveau": monde.partie.progres.niveau = int(gg[1]); monde.partie.progres.points = 3; monde.partie.progres.xp = 100.0; monde.partie.progres.change.emit()
					"carnet", "filon":
						var c: Node3D = monde.partie.carnets.tous[int(gg[1])] if gg[0] == "carnet" else monde.partie.gisements.tous.reduce(func(m, q): return q if q.global_position.distance_to(Carte.arrivee) < m.global_position.distance_to(Carte.arrivee) else m)
						monde.partie.va(c.global_position + Vector3(1.6, 0.2, 2.2)); await process_frame; vue._process(0.0)
						var de: Vector3 = c.global_position + Vector3.UP * 0.4 - (p.global_position + Vector3.UP * 1.65)
						vue.lacet = atan2(-de.x, -de.z); vue.tangage = atan2(de.y, Vector2(de.x, de.z).length()); vue._process(0.0)
			"R":                                    # RM ouvre la carte, Rr les réglages, R- ferme
				if r == "M": monde.partie.plan.ouvre()
				elif r == "r":
					for n in monde.get_children():
						if n is Pause: n.fond.visible = true; n.change_de_page(true)
				else: monde.partie.plan.ferme()
			"Y": monde.partie.avis.visible = false       # pas de liste des gains sur la photo
			"X":                                    # les objectifs avancent jusqu'à ce numéro : X4
				monde.partie._etape = int(r)
			"K":                                    # choisit la pièce à construire et ouvre le mode : Kmur (K seul : ferme)
				monde.partie.batir.ouvre(r != "")
				if r != "": monde.partie.batir.choisit(Pieces.ORDRE.find(r))
			"o":                                    # ouvre la fenêtre du sac (o), ou d'une pièce (ocoffre), ou ferme (o-)
				if r == "-": monde.partie.fenetre.ferme()
				elif r in ["toi", "defis", "schemas", "fabriquer"]: monde.partie.fenetre._page = r; monde.partie.fenetre.ouvre()
				elif r == "": monde.partie.fenetre.ouvre()
				else: monde.partie.fenetre.ouvre(monde.partie.batiments.libres.filter(func(q): return q.quoi == r)[0])
			"i": printerr("pos ", p.global_position.snappedf(0.01), " v ", snappedf(p.vitesse_au_sol(), 0.01), " sol ", p.au_sol, " pause ", paused, " regard ", snappedf(rad_to_deg(vue.lacet), 0.1), ",", snappedf(rad_to_deg(vue.tangage), 0.1), " souris ", Input.mouse_mode, " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()

func images_de(m: Material) -> void:
	if m is ShaderMaterial and not m.has_meta('brut'):
		m.set_meta('brut', true)
		for u in m.shader.get_shader_uniform_list():
			var t = m.get_shader_parameter(u.name)
			if t is CompressedTexture2D: m.set_shader_parameter(u.name, brute2(t.resource_path))
			if t is CompressedTexture2DArray: m.set_shader_parameter(u.name, etages(t))


## Sans carte graphique, le filtrage de luxe coûte dix fois plus cher. On l'enlève avant que le monde se charge :
## chaque shader n'est ainsi fabriqué qu'une fois (chacun prend beaucoup de mémoire ici).
var _shaders: Array[Shader] = []

func allege_les_shaders(dossier: String) -> void:
	for f in DirAccess.get_files_at(dossier):
		if f.ends_with(".gdshader"):
			var s: Shader = load(dossier + "/" + f)
			if "_anisotropic" in s.code: s.code = s.code.replace("_anisotropic", "")
			_shaders.append(s)
	for d in DirAccess.get_directories_at(dossier):
		allege_les_shaders(dossier + "/" + d)


var _tourne := 0.0
var _etages := {}
func etages(t: TextureLayered) -> Texture2DArray:
	if not _etages.has(t.resource_path):
		var im := Image.load_from_file(ProjectSettings.globalize_path(t.resource_path))
		im.convert(Image.FORMAT_RGBA8)
		var l: Array[Image] = []
		var w := t.get_width()
		var h := t.get_height()
		for i in t.get_layers():
			var c := im.get_width() / w
			var e := im.get_region(Rect2i(i % c * w, i / c * h, w, h))
			if not 'loin' in t.resource_path:            # les arbres au loin gardent leur vraie finesse
				e.shrink_x2()
				if OS.get_environment('NET') == '': e.shrink_x2()
			e.generate_mipmaps()
			l.append(e)
		var r := Texture2DArray.new()
		r.create_from_images(l)
		_etages[t.resource_path] = r
	return _etages[t.resource_path]

## Pour suivre la mémoire pendant un essai (cette machine n'a que 8 Go).
func memoire(quoi: String) -> void:
	var rs := RenderingServer
	printerr("mémoire %s : %d Mo dans le jeu, textures %d Mo, tampons %d Mo" % [quoi, OS.get_static_memory_usage() / 1048576, rs.get_rendering_info(rs.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, rs.get_rendering_info(rs.RENDERING_INFO_BUFFER_MEM_USED) / 1048576])


func images_brutes(n: Node) -> void:
	if n is GeometryInstance3D and n.material_override: images_de(n.material_override)
	if n is MultiMeshInstance3D and n.multimesh.mesh:
		for i in n.multimesh.mesh.get_surface_count(): images_de(n.multimesh.mesh.surface_get_material(i))
	if n is MeshInstance3D:
		for i in n.mesh.get_surface_count():
			var m = n.mesh.surface_get_material(i)
			images_de(m)
	for c in n.get_children(): images_brutes(c)

var lues := {}
func brute2(c: String) -> Texture2D:
	if not lues.has(c):
		var im := Image.load_from_file('/jeu/' + c.trim_prefix('res://'))
		while im.get_width() > (1024 if OS.get_environment('NET') != '' else 512): im.shrink_x2()      # peu de mémoire ici
		im.generate_mipmaps()
		lues[c] = ImageTexture.create_from_image(im)
	return lues[c]

func brute(n: String) -> ImageTexture:
	var im := Image.load_from_file('/jeu/%s.png' % n)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


var monde: Node
var _groupes := ["rien", "herbe", "terrain", "eau", "flore", "lointains", "bois", "feuilles", "rochers", "scans", "buissons", "litiere"]

func cache_tout() -> void:
	for g in _groupes: montre(g, false)

func montre(g: String, oui: bool) -> void:
	var v = monde.vegetation
	match g:
		"herbe": monde.herbe.visible = oui
		"terrain": monde.terrain.grille.visible = oui
		"eau": monde.eau.visible = oui
		"litiere": monde.litiere.visible = oui
		"flore": v.flore.visible = oui
		"touffes":
			for t in v._touffes: t.visible = oui
		"lointains": v.get_node("Lointains").visible = oui
		"scans":
			for r in v.scans._instances: RenderingServer.instance_set_visible(r, oui)
		"bois", "feuilles":
			for o in v.get_children():
				if o is Arbre:
					for n in o.get_children():
						if n is MeshInstance3D and (n.name.begins_with("Bois") or n.name.begins_with("OmbreDuBois")) == (g == "bois"): n.visible = oui
		"rochers":
			for o in v.get_children():
				if o is StaticBody3D and not o is Arbre: o.visible = oui
		"buissons":
			for o in v.get_children():
				if o is MultiMeshInstance3D: o.visible = oui


## Une petite maison de 2 cases sur 2 pour les photos : la porte regarde vers +z (avant de tourner).
func construit_une_maison(v: PackedFloat64Array) -> void:
	var b: Batiments = monde.partie.batiments
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(v[2])), Vector3(v[0], 0, v[1]))
	var haut := -1e6
	for q in [Vector3(0, 0, 0), Vector3(3, 0, 0), Vector3(0, 0, -3), Vector3(3, 0, -3)]: haut = maxf(haut, Batiments.relief(t * Transform3D(Basis.IDENTITY, q)).x)
	t.origin.y = haut + 0.09
	var g := Batiments.Groupe.new(); g.base = t; b.groupes.append(g)
	var pose_ici := func(quoi: String, cle: Array, tours := 0):
		var c := Batiments.Choix.new(); c.groupe = g; c.cle = cle
		b.oriente(c, Pieces.genre(quoi), tours, t.basis.get_euler().y)
		return b.pose(quoi, c)
	var combien: int = int(v[3]) if v.size() > 3 else 99
	var pierre := v.size() > 4 and v[4] > 0.5 and v[4] < 1.5
	var autre := "" if v.size() < 5 or v[4] < 1.5 else "_chaume" if v[4] < 2.5 else "_acier"
	for q in [[0, 0], [1, 0], [0, -1], [1, -1]]: pose_ici.call("fondation" + autre if autre != "" else "fondation_pierre" if pierre else "fondation", ["sol", q[0], q[1], 0, 0])
	pose_ici.call("perron", ["perron", 0, 0, 0, 0])
	var suite := [["mur_porte", ["mur", 0, 0, 0, 1]], ["mur_fenetre", ["mur", 1, 0, 0, 1]], ["mur_fenetre", ["mur", 1, 0, 0, 0]], ["mur", ["mur", 1, -1, 0, 0]], ["mur", ["mur", 1, -2, 0, 1]], ["mur_fenetre", ["mur", 0, -2, 0, 1]], ["mur", ["mur", -1, -1, 0, 0]], ["mur", ["mur", -1, 0, 0, 0]],
		["porte", ["porte", 0, 0, 0, 1]], ["toit", ["toit", 0, 0, 1, 0]], ["toit", ["toit", 1, 0, 1, 0]], ["toit", ["toit", 0, -1, 1, 0]], ["toit", ["toit", 1, -1, 1, 0]],
		["pignon", ["mur", 1, 0, 1, 0]], ["pignon", ["mur", 1, -1, 1, 0]], ["pignon", ["mur", -1, 0, 1, 0]], ["pignon", ["mur", -1, -1, 1, 0]]]
	for k in mini(combien, suite.size()):
		var nom: String = suite[k][0]
		if autre != "": nom = {"porte": "porte" if autre == "_chaume" else "porte_acier", "mur_fenetre": "mur" + autre}.get(nom, nom + autre)
		if pierre: nom = {"toit": "toit_ardoise", "porte": "porte"}.get(nom, nom + "_pierre")
		pose_ici.call(nom, suite[k][1])


## Une maison de brique meublée, son atelier dehors et sa serre : de quoi tout voir d'un coup.
func village(ici: Vector3) -> void:
	ici = plat(ici.x, ici.z)
	var b: Batiments = monde.partie.batiments
	var g := Batiments.Groupe.new()
	var haut := -1e6
	for x in 8: for z in 8: haut = maxf(haut, Carte.hauteur(ici.x - 1.5 + x * 0.86, ici.z - 1.5 + z * 0.86))
	g.base = Transform3D(Basis.IDENTITY, Vector3(ici.x, haut + 0.12, ici.z)); b.groupes.append(g)
	var met := func(quoi: String, cle: Array) -> void:
		var c := Batiments.Choix.new(); c.groupe = g; c.cle = cle; b.oriente(c, Pieces.genre(quoi), 0, 0.0); b.pose(quoi, c)
	for i in 2: for j in 2: met.call("fondation_brique", ["sol", i, j, 0, 0])
	for m: Array in [["mur_porte_brique", 0, 1, 0], ["mur_fenetre_brique", 1, 1, 0], ["mur_vitre", 1, 0, 1], ["mur_fenetre_brique", 1, 1, 1], ["mur_brique", 0, 0, 2], ["mur_brique", 1, 0, 2], ["mur_brique", 0, 0, 3], ["mur_fenetre_brique", 0, 1, 3]]: met.call(m[0], Batiments.bord(m[1], m[2], 0, m[3]))
	for i in 2: for j in 2: met.call("toit_tuile", ["toit", i, j, 1, 0])
	for m: Array in [[1, 0, 1], [1, 1, 1], [0, 0, 3], [0, 1, 3]]:
		var cle := Batiments.bord(m[0], m[1], 1, m[2]); met.call("pignon_brique", cle)
	met.call("porte_fer", ["porte"] + Batiments.bord(0, 1, 0, 0).slice(1)); (g.cases[["porte"] + Batiments.bord(0, 1, 0, 0).slice(1)] as Piece).ouvre(true, true)
	met.call("perron", ["perron", 0, 1, 0, 0])
	var o := g.base.origin
	for l: Array in [["grand_lit", -0.55, 0, -0.35, 0], ["bibliotheque", 2.3, 0, -1.15, 0], ["horloge", 3.75, 0, -1.12, 0], ["armoire", -1.05, 0, 2.4, 90], ["table_ronde", 3.1, 0, 2.7, 0], ["chaise", 2.2, 0, 2.7, 90], ["chaise", 3.1, 0, 3.7, 180], ["bougie", 3.35, 0.78, 2.45, 0], ["the", 2.95, 0.78, 2.85, 20], ["tapis_rouge", 1.35, 0, 1.45, 0], ["fauteuil", 1.35, 0, 0.45, 10], ["plante_pot", 4.0, 0, 0.9, 30], ["tableau", 1.05, 1.35, -1.33, 0], ["miroir", -1.33, 1.0, 0.95, 90], ["commode", 0.85, 0, -0.98, 0], ["vase_bleu", 0.55, 0.85, -0.98, 0], ["livres", 1.1, 0.85, -1.0, 0], ["applique", 1.35, 1.5, 4.84, 0], ["applique", -1.25, 1.5, 4.84, 0]]:
		var c := Batiments.Choix.new(); c.place = Transform3D(Basis(Vector3.UP, deg_to_rad(l[4])), o + Vector3(l[1], l[2], l[3])); b.pose(l[0], c)
	for l: Array in [["forge", -5.5, 0.5, 40], ["brasero", -4.2, 3.6, 0], ["sechoir", -6.8, 3.4, 60], ["rouet", -4.0, 6.0, 30], ["etabli", -7.6, 6.2, 80], ["fut", -2.6, 1.0, 0], ["fut", -2.7, 1.8, 40], ["grand_coffre", -2.7, 3.2, 90], ["table_dehors", 2.6, 8.6, 15], ["drapeau", -2.6, 6.2, 0], ["dalles", 0.0, 6.9, 0], ["dalles", 0.1, 8.5, 5], ["dalles", 0.0, 10.1, -6], ["dalles", 0.1, 11.7, 0], ["parcelle", 7.5, 3.0, 0], ["parcelle", 9.7, 3.0, 0], ["arroseur", 8.6, 4.6, 0], ["tonneau", 6.2, 5.4, 0], ["muret", 8.0, 7.2, 0], ["portillon", 5.0, 7.2, 0], ["banc", 3.4, 5.6, 0]]:
		var c := Batiments.Choix.new(); var v := o + Vector3(l[1], 0, l[2]); c.place = Transform3D(Basis(Vector3.UP, deg_to_rad(l[3])), Vector3(v.x, Carte.hauteur(v.x, v.z), v.z)); var q := b.pose(l[0], c)
		if q.culture: q.culture.seme(["graine_melon", "graine_oignon"][int(l[1] > 8.0)]); q.culture.age = 0.97; q.culture.eau = 90.0; q.culture.montre()


## Un enclos, sa mangeoire, son poulailler, et toute une petite famille.
func ferme(m: Vector3, face: float) -> void:
	var b: Batiments = monde.partie.batiments; var be: Betes = monde.partie.betes
	var met := func(quoi: String, x: float, z: float, angle: float) -> Piece:
		var v := m + Basis(Vector3.UP, face) * Vector3(x, 0, z)
		var c := Batiments.Choix.new(); c.place = Transform3D(Basis(Vector3.UP, face + deg_to_rad(angle)), Vector3(v.x, Carte.hauteur(v.x, v.z), v.z)); return b.pose(quoi, c)
	for k in 5:
		var x := (k - 2) * 3.0; met.call("portillon" if k == 2 else "barriere", x, 6.0, 0.0); met.call("barriere", x, -6.0, 180.0)
		if k < 4: met.call("barriere", -7.5, (k - 1.5) * 3.0, 90.0); met.call("barriere", 7.5, (k - 1.5) * 3.0, -90.0)
	var q: Piece = met.call("mangeoire", -3.2, -4.6, 0.0); q.sac.ajoute("foin", 40); q = met.call("abreuvoir", 0.2, -4.7, 0.0); q.eau = 85.0; q.montre_l_eau()
	met.call("poulailler", 5.6, -3.6, -28.0); q = met.call("nichoir", 5.9, 1.0, -90.0); q.sac.ajoute("oeuf", 4); q.montre_les_oeufs()


## Un coin plat, sec et dégagé, le plus près possible.
func plat(x0: float, z0: float) -> Vector3:
	for r in range(0, 500, 4):
		for a in 16:
			var x := x0 + cos(a * TAU / 16) * r; var z := z0 + sin(a * TAU / 16) * r
			var bon := true
			for i in range(-11, 15, 4):
				for j in range(-5, 18, 4):
					var h := Carte.hauteur(x + i, z + j)
					if h < 2.0 or absf(h - Carte.hauteur(x, z)) > 1.1 or Carte.eau(x + i, z + j) > h - 0.4: bon = false
			if bon and monde.vegetation.arbre_pres(Vector3(x + 1.5, 0, z + 5), 9.0) == null and monde.vegetation.scans.autour(Vector3(x + 1.5, 0, z + 4), 7.0).is_empty(): return Vector3(x, Carte.hauteur(x, z), z)
	return Vector3.ZERO
