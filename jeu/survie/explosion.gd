class_name Explosion
## Un baril de poudre saute : il casse les rochers, les filons et les arbres autour, et nous blesse. Jamais les murs.

const RAYON := 7.0


static func saute(partie: Partie, place: Vector3) -> void:
	var monde := partie.monde
	var ici := place + Vector3.UP * 0.5
	Sons.joue(monde, "explosion", ici, 0.0, randf_range(0.92, 1.04), 60.0)
	Effets.nuage(monde, ici, 34, 3.4, Vector2(0.9, 2.2), 3.0, Vector3.ONE * 0.6, Vector3.UP, Vector2(2.0, 8.0), Color(0.24, 0.22, 0.21, 0.42))
	Effets.nuage(monde, place + Vector3.UP * 0.2, 26, 2.6, Vector2(0.8, 1.6), 2.6, Vector3(1.4, 0.1, 1.4), Vector3.UP, Vector2(1.0, 6.0), Color(0.62, 0.56, 0.45, 0.30))
	Effets.etincelles(monde, ici, Vector3.UP, 90)
	Effets.eclats(monde, ici, Vector3.UP, "")
	Effets.eclats_de_pierre(monde, ici, Vector3.UP)
	eclair(monde, ici)

	var vue := partie.joueur.get_node("Vue") as Vue
	var loin := partie.joueur.global_position.distance_to(place)
	vue.tremble(clampf(9.0 / maxf(loin, 5.0), 0.05, 1.0))
	if loin < RAYON:
		var force := 1.0 - loin / RAYON
		partie.vie.perd(95.0 * force * partie.vie.resistance, "explosion")
		var vers := (partie.joueur.global_position - place)
		partie.joueur.velocity += Vector3(vers.x, 0, vers.z).normalized() * 7.0 * force + Vector3.UP * 5.0 * force

	var pierres := 0
	var bois := 0
	for r in partie.vegetation.scans.autour(place, RAYON):
		if not r.cassable() or absf(r.place.origin.y - place.y) > 8.0:
			continue
		var reste := r.solidite() - r.coups
		partie.vegetation.scans.brise(r)
		if r.est_en_bois():
			bois += reste * 4
		else:
			pierres += reste * 9
			partie.a_fait("roc")
		Effets.eclats_de_pierre(monde, r.place.origin + Vector3.UP * 0.4, Vector3.UP)
	if pierres > 0:
		partie.gagne("pierre", pierres, ici, Vector3.UP, true)
		partie.gagne("silex", ceili(pierres * 0.16), ici, Vector3.UP)
		if randf() < 0.45:
			partie.serie.trouve("cristal", randi_range(1, 3), ici, Vector3.UP)
	if bois > 0:
		partie.gagne("planche", bois, ici, Vector3.UP)
	for g in partie.gisements.tous:
		if g.reste > 0 and g.global_position.distance_to(place) < RAYON:
			partie.gagne("minerai", g.reste * 5, g.global_position + Vector3.UP * 0.6, Vector3.UP, true)
			g.recoit(99)
			partie.a_fait("roc")

	# Les arbres tombent, chacun du côté opposé au baril.
	for p: Vegetation.Plant in partie.vegetation._presents.keys():
		if p.place.distance_to(place) > RAYON * 0.8:
			continue
		for a: Variant in p.noeuds.duplicate():
			if not is_instance_valid(a) or a.coups_restants <= 0 or a.has_meta("incassable"):
				continue
			var arbre: Arbre = a
			var vers := arbre.global_position - place
			vers = Vector3(vers.x, 0, vers.z).normalized() if vers.length() > 0.2 else Vector3.RIGHT
			arbre.recoit_un_coup(arbre.global_position - vers * 0.3 + Vector3.UP * 1.0, vers, 99, 0)
			vue.frappe._part = 1.0
			vue.frappe.attend_la_chute(arbre, true)
			partie.a_fait("arbre")

	# Un autre baril tout près saute à son tour, un court instant après.
	for p in partie.batiments.libres.duplicate():
		if p.quoi == "baril" and p.global_position.distance_to(place) < RAYON * 0.7 and p.global_position.distance_to(place) > 0.1:
			p.allume(0.25)


## Un éclair orange, très bref.
static func eclair(monde: Node, place: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.28)
	l.omni_range = 30.0
	l.light_energy = 22.0
	monde.add_child(l)
	l.global_position = place + Vector3.UP
	var boule := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(5.0, 2.6, 0.9, 0.9)
	s.material = m
	boule.mesh = s
	boule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(boule)
	boule.scale = Vector3.ONE * 0.4
	var t := l.create_tween()
	t.tween_property(boule, "scale", Vector3.ONE * 3.6, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(m, "albedo_color", Color(1.0, 0.25, 0.05, 0.0), 0.22)
	t.parallel().tween_property(l, "light_energy", 0.0, 0.42)
	t.tween_callback(l.queue_free)
