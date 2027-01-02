class_name Vegetation
extends Node3D
## Tout ce qui pousse sur l'île, et les rochers. La place de chaque chose vient de la carte (Carte.objets).
##
## Près du joueur : de vrais arbres, solides, qu'on peut abattre. Au loin : des photos (lointains.gd).
## Les arbres apparaissent et disparaissent un par un en marchant ; ceux qu'on a entamés ou coupés ne sont jamais oubliés.

const ARBRES := ["geant", "sequoia", "jungle_1", "jungle_2", "elance", "arborescente_1", "arborescente_2", "cycas_1", "cycas_2",
	"cocotier_1", "cocotier_2", "paletuvier_1", "paletuvier_2", "chene", "hetre", "vieux", "erable", "dore", "bouleau", "saule", "aride"]
const BUISSONS := ["cycas_bas", "fougere_geante", "bananier", "buisson", "roseaux", "paletuvier_bas", "hibiscus"]

# Les plus hauts arbres restent de vrais arbres plus loin que les autres, sinon on verrait leur photo de trop près.
const PLUS_LOIN := {"geant": 2.0, "sequoia": 1.35, "jungle_1": 1.30, "jungle_2": 1.30, "elance": 1.30, "hetre": 1.20, "chene": 1.15, "vieux": 1.15, "paletuvier_1": 1.15}

const PRES := 84.0                      # en mètres : un arbre devient un vrai arbre (à multiplier par PLUS_LOIN)
const OUBLI := 92.0                     # et redevient une photo
const CASE := 32                        # les arbres sont rangés dans des cases, pour trouver vite les plus proches
const RESERVE := 14                     # par espèce : combien d'arbres on garde de côté pour les replanter plus loin
const BUDGET := 1500                    # microsecondes par image pour planter

# Distances où l'on passe d'une version à la suivante (près, moyen, loin, photo)
const FONDUS := [Vector4(-2, -1, 16, 22), Vector4(16, 22, 36, 44), Vector4(36, 44, 72, 79)]
const FONDUS_BUISSONS := [Vector4(-2, -1, 17, 23), Vector4(17, 23, 38, 46), Vector4(38, 46, 70, 78)]

class Plant:
	var espece: String
	var loin := 1.0                     # voir PLUS_LOIN
	var place: Vector3
	var angle: float
	var taille: float
	var noeuds: Array[Arbre] = []       # vide : c'est une photo
	var coupe := false
	var photo: MultiMesh
	var numero := 0

var plants: Array[Plant] = []
var coupes: Array[Plant] = []           # les arbres abattus, loin du joueur ou dans une partie précédente

var _cases := {}                        # case → plants
var _presents := {}                     # plant → true, ceux qui sont de vrais arbres
var _a_planter: Array[Plant] = []
var _ombres := {}                       # matière des feuilles → la même, pour les ombres
var _reserve := {}                      # arbres déjà fabriqués qui attendent d'être replantés
var _dernier := Vector3.INF
var _buissons := {}                     # case → morceau de buissons déjà posé
var _plan_buissons := {}                # espèce → case → transformations
var _formes := {}
var _nus := {}                          # buissons cueillis ou arrachés : [case, espèce, numéro] → heure où ils repoussent (INF : jamais)
var _prochain_tour := 0.0
var flore: Flore
var scans: Scans


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	regle_les_distances()
	range_les_arbres()
	range_les_buissons()
	pose_les_rochers()
	add_child(Lointains.new(self))

	scans = Scans.new()
	add_child(scans)
	scans.suis(Carte.arrivee)
	flore = Flore.new()
	add_child(flore)

	# Avant la première image, tout ce qui est près doit être là.
	flore.finis(Carte.arrivee)
	cherche(Carte.arrivee)
	while not _a_planter.is_empty():
		plante(_a_planter.pop_back())


func suis(yeux: Vector3) -> void:
	flore.suis(yeux)
	scans.suis(yeux)
	fait_repousser(yeux)
	if yeux.distance_to(_dernier) > 3.0:
		cherche(yeux)
	var limite := Time.get_ticks_usec() + BUDGET
	while not _a_planter.is_empty() and Time.get_ticks_usec() < limite:
		plante(_a_planter.pop_back())


# ---------------------------------------------------------------- les arbres
func range_les_arbres() -> void:
	for e: String in ARBRES:
		var o := Carte.objets(e)
		for i in range(0, o.size(), 5):
			var p := Plant.new()
			p.espece = e
			p.loin = PLUS_LOIN.get(e, 1.0)
			p.place = Vector3(o[i], o[i + 1], o[i + 2])
			p.angle = deg_to_rad(o[i + 3])
			p.taille = o[i + 4]
			plants.append(p)
			var c := case(p.place)
			if not _cases.has(c):
				_cases[c] = []
			_cases[c].append(p)


## Un arbre planté par le joueur est devenu grand : il compte comme les autres.
func ajoute_un_arbre(espece: String, place: Vector3, angle: float, taille: float) -> Plant:
	var p := Plant.new()
	p.espece = espece
	p.loin = PLUS_LOIN.get(espece, 1.0)
	p.place = place
	p.angle = angle
	p.taille = taille
	plants.append(p)
	var c := case(place)
	if not _cases.has(c):
		_cases[c] = []
	_cases[c].append(p)
	(get_node("Lointains") as Lointains).ajoute_un_arbre(p)
	_dernier = Vector3.INF
	return p


## L'arbre le plus proche d'un endroit (debout), ou rien.
func arbre_pres(place: Vector3, rayon: float) -> Plant:
	var ici := case(place)
	var trouve: Plant = null
	for j in range(-1, 2):
		for i in range(-1, 2):
			for p: Plant in _cases.get(ici + Vector2i(i, j), []):
				if not p.coupe and a_plat(p.place, place) < rayon and not (p.noeuds.size() > 0 and p.noeuds.all(func(a: Variant) -> bool: return not is_instance_valid(a) or a.coups_restants <= 0)):
					trouve = p
					rayon = a_plat(p.place, place)
	return trouve


## Tous les arbres abattus, même ceux dont le tronc est encore par terre à côté de nous.
func abattus() -> Array[Plant]:
	var l: Array[Plant] = coupes.duplicate()
	for p: Plant in _presents:
		if not p.noeuds.is_empty() and p.noeuds.all(func(a: Variant) -> bool: return not is_instance_valid(a) or a.coups_restants <= 0):
			l.append(p)
	return l


## Un arbre coupé dans une partie précédente ne revient pas.
func oublie_l_arbre(p: Plant) -> void:
	p.coupe = true
	coupes.append(p)
	Carte.degage(p.place, 1.2 * p.taille)
	if p.photo:
		p.photo.set_instance_custom_data(p.numero, Color(0, 0, 0, 0))
	for a in p.noeuds:
		if is_instance_valid(a):
			a.queue_free()
	p.noeuds.clear()
	_presents.erase(p)


func case(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CASE), floori(p.z / CASE))


func a_plat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Refait la liste de ce qui doit être planté ou retiré autour du joueur.
func cherche(yeux: Vector3) -> void:
	_dernier = yeux
	for p: Plant in _presents.keys():
		if a_plat(p.place, yeux) > OUBLI * p.loin:
			retire(p)

	_a_planter.clear()
	var ici := case(yeux)
	var n := ceili(PRES / CASE)
	var m := ceili(PRES * 2.0 / CASE)
	for j in range(-m, m + 1):
		for i in range(-m, m + 1):
			var c := ici + Vector2i(i, j)
			for p: Plant in _cases.get(c, []):
				if not p.coupe and p.noeuds.is_empty() and a_plat(p.place, yeux) < PRES * p.loin:
					_a_planter.append(p)
			if absi(i) <= n and absi(j) <= n:
				pose_les_buissons(c, yeux)
	_a_planter.sort_custom(func(a: Plant, b: Plant) -> bool: return a_plat(a.place, yeux) > a_plat(b.place, yeux))
	for c: Vector2i in _buissons.keys():
		if absi(c.x - ici.x) > n + 1 or absi(c.y - ici.y) > n + 1:
			for b: Node in _buissons[c]:
				b.queue_free()
			_buissons.erase(c)


func plante(p: Plant) -> void:
	var graine := fposmod(p.place.x * 0.137 + p.place.z * 0.291, 1.0)
	var base := Basis(Vector3.UP, p.angle).scaled(Vector3.ONE * p.taille)
	for f: String in Decor.fichiers([p.espece]):
		var libres: Array = _reserve.get(f, [])
		var a: Arbre = libres.pop_back() if not libres.is_empty() else fabrique(f)
		var ecart: Vector3 = Decor.TOUFFE_DE_BOULEAUX.get(f, Vector3.ZERO)
		a.transform = Transform3D(base, p.place + base * ecart)
		if ecart != Vector3.ZERO:
			a.position.y = Carte.hauteur(a.position.x, a.position.z) - 0.04
		add_child(a)
		for n in a.get_children():
			if n is MeshInstance3D:
				n.set_instance_shader_parameter("graine", graine)
		p.noeuds.append(a)
	_presents[p] = true


func fabrique(fichier: String) -> Arbre:
	var a: Arbre = Decor.cree(fichier)
	a.set_meta("fichier", fichier)
	var k: float = PLUS_LOIN.get(fichier, 1.0)
	for n in a.get_children():
		if n is MeshInstance3D:
			var v := int(String(n.name).right(1))
			var f: Vector4 = FONDUS[v] * k
			if n.name.begins_with("Bois"):
				n.lod_bias = 0.6
				n.visibility_range_begin = 0.0 if v == 0 else (f.x + f.y) / 2.0
				n.visibility_range_end = (f.z + f.w) / 2.0 if v == 0 else FONDUS[2].w * k
			else:
				n.visibility_range_begin = maxf(f.x - 3.0, 0.0)
				n.visibility_range_end = f.w + 3.0
			if n.name in ["Feuilles0", "Feuilles1"]:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Pareil pour les troncs : des formes simplifiées font l'ombre. C'était le plus gros travail de toute l'image.
	var bois := a.get_node_or_null("Bois1") as MeshInstance3D
	if bois:
		_ombre_du_bois.shader = preload("res://monde/ombre_du_bois.gdshader")
		for v in 2:
			(a.get_node("Bois%d" % v) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var o := MeshInstance3D.new()
			o.name = "OmbreDuBois%d" % v
			o.mesh = forme_de_l_ombre(bois.mesh, 0.060 if v == 0 else 0.125)
			o.material_override = _ombre_du_bois
			o.extra_cull_margin = 0.5
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			o.visibility_range_begin = 0.0 if v == 0 else bois.visibility_range_begin
			o.visibility_range_end = bois.visibility_range_begin if v == 0 else 46.0 * k
			a.add_child(o)

	# L'ombre du feuillage vient toujours de la version la plus légère : dix fois moins de triangles, et ça ne se voit pas.
	var leger := a.get_node_or_null("Feuilles2") as MeshInstance3D
	if leger:
		leger.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ombre := MeshInstance3D.new()
		ombre.name = "OmbreDesFeuilles"
		ombre.mesh = leger.mesh
		ombre.lod_bias = 100.0
		ombre.extra_cull_margin = 0.5
		ombre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		ombre.visibility_range_end = 68.0 * k
		for s in ombre.mesh.get_surface_count():
			var m := ombre.mesh.surface_get_material(s)
			if not _ombres.has(m):
				_ombres[m] = m.duplicate()
				_ombres[m].set_shader_parameter("distances", Vector4(-2, -1, 58 * k, 65 * k))
			ombre.set_surface_override_material(s, _ombres[m])
		a.add_child(ombre)
	return a


static var _formes_des_ombres := {}
var _ombre_du_bois := ShaderMaterial.new()

## La même forme avec bien moins de triangles (le moteur a déjà calculé ces versions), et rien d'autre que les points qui servent.
func forme_de_l_ombre(m: ArrayMesh, erreur: float) -> ArrayMesh:
	var cle := [m, erreur]
	if _formes_des_ombres.has(cle):
		return _formes_des_ombres[cle]
	var r := ArrayMesh.new()
	for s in m.get_surface_count():
		var surface := RenderingServer.mesh_get_surface(m.get_rid(), s)
		var t := m.surface_get_arrays(s)
		var index: PackedInt32Array = t[Mesh.ARRAY_INDEX]
		for l: Dictionary in surface.get("lods", []):
			if l.edge_length <= erreur:
				var octets: PackedByteArray = l.index_data
				if surface.vertex_count > 65535:
					index = octets.to_int32_array()
				else:
					index = PackedInt32Array()
					index.resize(octets.size() / 2)
					for i in index.size():
						index[i] = octets.decode_u16(i * 2)
		var points: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
		var normales: PackedVector3Array = t[Mesh.ARRAY_NORMAL]
		var neuf := {}
		var p := PackedVector3Array()
		var n := PackedVector3Array()
		for i in index.size():
			var v := index[i]
			if not neuf.has(v):
				neuf[v] = p.size()
				p.append(points[v])
				n.append(normales[v])
			index[i] = neuf[v]
		var l_ := []
		l_.resize(Mesh.ARRAY_MAX)
		l_[Mesh.ARRAY_VERTEX] = p
		l_[Mesh.ARRAY_NORMAL] = n
		l_[Mesh.ARRAY_INDEX] = index
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l_)
	_formes_des_ombres[cle] = r
	return r


func retire(p: Plant) -> void:
	# Un arbre entamé garde ses marques, un arbre coupé reste coupé.
	var debout := 0
	var intact := true
	for a in p.noeuds:
		if is_instance_valid(a) and a.coups_restants > 0:
			debout += 1
		if not is_instance_valid(a) or not a.creux.is_empty():
			intact = false
	if debout == 0:
		p.coupe = true
		Carte.degage(p.place, 1.2 * p.taille)
		coupes.append(p)
		if p.photo:
			p.photo.set_instance_custom_data(p.numero, Color(0, 0, 0, 0))
		_presents.erase(p)
		return
	if not intact:
		return
	for a in p.noeuds:
		remove_child(a)
		var f: String = a.get_meta("fichier")
		if not _reserve.has(f):
			_reserve[f] = []
		if _reserve[f].size() < RESERVE:
			_reserve[f].append(a)
		else:
			a.queue_free()
	p.noeuds.clear()
	_presents.erase(p)


## Les modèles ont été faits pour un pré de 20 arbres ; dans une forêt, on passe plus tôt aux versions légères.
func regle_les_distances() -> void:
	for f: String in Decor.fichiers(ARBRES):
		var a := fabrique(f)
		_reserve[f] = [a]
		for n in a.get_children():
			if n is MeshInstance3D and n.name.begins_with("Feuilles"):
				for s in n.mesh.get_surface_count():
					var m := n.get_active_material(s) as ShaderMaterial
					m.set_shader_parameter("distances", FONDUS[int(String(n.name).right(1))] * float(PLUS_LOIN.get(f, 1.0)))


func _exit_tree() -> void:
	for l: Array in _reserve.values():
		for a: Node in l:
			a.free()
	_reserve.clear()


# ---------------------------------------------------------------- les buissons
func range_les_buissons() -> void:
	for e: String in BUISSONS:
		var par_case := {}
		var o := Carte.objets(e)
		for i in range(0, o.size(), 5):
			var place := Vector3(o[i], o[i + 1], o[i + 2])
			var c := case(place)
			if not par_case.has(c):
				par_case[c] = []
			par_case[c].append(Transform3D(Basis(Vector3.UP, deg_to_rad(o[i + 3])).scaled(Vector3.ONE * o[i + 4]), place))
		_plan_buissons[e] = par_case

		_formes[e] = []
		for v in 3:
			var forme: ArrayMesh = load("res://decor/%s/%s_%d.res" % ["nature" if e in ["buisson", "roseaux", "hibiscus"] else "prehisto", e, v])
			var m := forme.surface_get_material(0).duplicate() as ShaderMaterial
			m.set_shader_parameter("distances", FONDUS_BUISSONS[v])
			forme.surface_set_material(0, m)
			_formes[e].append(forme)


func pose_les_buissons(c: Vector2i, _yeux: Vector3) -> void:
	if _buissons.has(c):
		return
	var l: Array[Node] = []
	for e: String in BUISSONS:
		var liste: Array = _plan_buissons[e].get(c, [])
		if liste.is_empty():
			continue
		var milieu := Vector3((c.x + 0.5) * CASE, 0, (c.y + 0.5) * CASE)
		milieu.y = Carte.hauteur(milieu.x, milieu.z)
		for v in 3:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = _formes[e][v]
			mm.instance_count = liste.size()
			for i in liste.size():
				mm.set_instance_transform(i, place_du_buisson(c, e, i, milieu))
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.position = milieu
			n.extra_cull_margin = 1.0
			var f: Vector4 = FONDUS_BUISSONS[v]
			n.visibility_range_begin = maxf(f.x - CASE * 0.8, 0.0)
			n.visibility_range_end = f.w + CASE * 0.8
			if v == 2:
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.set_meta("espece", e)
			add_child(n)
			l.append(n)
	_buissons[c] = l


func place_du_buisson(c: Vector2i, e: String, i: int, milieu: Vector3) -> Transform3D:
	var t: Transform3D = _plan_buissons[e][c][i]
	t.origin -= milieu
	if _nus.has([c, e, i]):
		t.basis = Basis.from_scale(Vector3.ONE * 0.0001)
	return t


## Le buisson le plus près du regard, à portée de main. Rend {} ou {"espece", "place", "taille", "cle", "ecart"}.
func buisson_devant(yeux: Vector3, sens: Vector3, portee: float, tolere := 0.12) -> Dictionary:
	var meilleur := {}
	var moins := 0.0
	var ici := case(yeux)
	for j in range(-1, 2):
		for i in range(-1, 2):
			var c := ici + Vector2i(i, j)
			for e: String in BUISSONS:
				var l: Array = _plan_buissons[e].get(c, [])
				for k in l.size():
					var t: Transform3D = l[k]
					if a_plat(t.origin, yeux) > portee + 1.5 or _nus.has([c, e, k]):
						continue
					var boite: AABB = _formes[e][0].get_aabb()
					var taille := t.basis.get_scale().x
					var large := minf(boite.size.x, boite.size.z) * 0.30 * taille
					var vers := t.origin + Vector3.UP * minf(boite.size.y * taille * 0.5, 1.0) - yeux
					var loin := vers.dot(sens)
					if loin < 0.2 or a_plat(t.origin, yeux) - large > portee:
						continue
					var ecart := (vers - sens * loin).length() - large - 0.15
					if ecart < tolere and (meilleur.is_empty() or ecart + loin * 0.05 < moins):
						moins = ecart + loin * 0.05
						meilleur = {"espece": e, "place": t.origin, "taille": taille, "cle": [c, e, k], "ecart": ecart}
	return meilleur


func buissons_autour(place: Vector3, rayon: float) -> Array:
	var l := []
	var ici := case(place)
	for j in range(-1, 2):
		for i in range(-1, 2):
			var c := ici + Vector2i(i, j)
			for e: String in BUISSONS:
				var plan: Array = _plan_buissons[e].get(c, [])
				for k in plan.size():
					if a_plat(plan[k].origin, place) < rayon and not _nus.has([c, e, k]):
						l.append({"espece": e, "place": plan[k].origin, "taille": plan[k].basis.get_scale().x, "cle": [c, e, k]})
	return l


## Un buisson disparaît. retour : dans combien de secondes il repousse (INF : jamais, on a construit dessus).
func cueille_un_buisson(cle: Array, retour: float) -> void:
	_nus[cle] = Partie.temps + retour
	montre_le_buisson(cle)


func montre_le_buisson(cle: Array) -> void:
	var c: Vector2i = cle[0]
	var milieu := Vector3((c.x + 0.5) * CASE, 0, (c.y + 0.5) * CASE)
	milieu.y = Carte.hauteur(milieu.x, milieu.z)
	for n: MultiMeshInstance3D in _buissons.get(c, []):
		if n.get_meta("espece") == cle[1]:
			n.multimesh.set_instance_transform(cle[2], place_du_buisson(c, cle[1], cle[2], milieu))
	var photo: Array = photos_des_buissons.get(cle, [])
	if not photo.is_empty():
		photo[0].set_instance_custom_data(photo[1], Color(0, 0, 0, 0) if _nus.has(cle) else photo[2])


func fait_repousser(yeux: Vector3) -> void:
	if Partie.temps < _prochain_tour:
		return
	_prochain_tour = Partie.temps + 5.0
	for cle: Array in _nus.keys():
		if _nus[cle] < Partie.temps and a_plat(_plan_buissons[cle[1]][cle[0]][cle[2]].origin, yeux) > 25.0:
			_nus.erase(cle)
			montre_le_buisson(cle)


var photos_des_buissons := {}           # [case, espèce, numéro] → [multimesh, numéro de sa photo, ses données]


# ---------------------------------------------------------------- les rochers
## Les rochers sculptés dont la carte se sert vraiment (les autres restent en réserve, on ne les charge pas).
static func rochers_presents() -> Array:
	return ["moussu", "bloc", "arche", "piton"]


func pose_les_rochers() -> void:
	for e: String in rochers_presents():
		var o := Carte.objets(e)
		for i in range(0, o.size(), 5):
			var r := Decor.cree(e)
			r.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(o[i + 3])).scaled(Vector3.ONE * o[i + 4]), Vector3(o[i], o[i + 1], o[i + 2]))
			# un petit caillou ne se voit pas de loin, un grand rocher se voit de partout
			var pierre: MeshInstance3D = r.get_node("Pierre")
			var gros := pierre.mesh.get_aabb().size.length() * o[i + 4]
			pierre.visibility_range_end = clampf(gros * 150.0, 140.0, 4000.0)
			add_child(r)
