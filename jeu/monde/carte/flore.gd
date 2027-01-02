class_name Flore
extends Node3D
## Tout le petit monde végétal autour du joueur : fougères, grandes feuilles, tapis de trèfles, cailloux, branches mortes.
## Comme dans ARK, le sol reste nu presque partout : ça pousse par taches.
##
## L'île est découpée en carreaux de 8 m. Un calcul en arrière-plan décide ce qui pousse dans chaque carreau (selon le biome,
## l'ombre des arbres, l'eau, la neige). Une plante garde la même place à toutes les distances : rien ne surgit quand on avance.
##   0 à 13 m     la plante entière
##   13 à 26 m    la même, allégée
##   21 à 104 m   ses photos croisées (les plus petites s'effacent une à une à partir de 45 m)
##   104 à 330 m  la moitié des grandes plantes, un peu élargies pour couvrir autant de sol

const CARREAU := 8.0
const PAS := 0.60                       # une plante possible tous les 60 cm
const PORTEE := 104.0
const LOIN := 24.0                      # carreaux de la couronne lointaine : trois carreaux de côté
const PORTEE_LOIN := 330.0
const ENTIERE := 13.0
const MOYEN := 26.0                     # au-delà, il n'y a plus que des photos
const POSES := 56.0                     # les cailloux, branches et écorces se voient jusque-là

# nom, nombre de variantes, hauteur (pour le vent), teinte, tailles
const PLANTES := [
	["fougere", 4, 0.45, Color(1.15, 1.19, 1.02), Vector2(1.10, 2.10)],
	["ortie", 3, 0.60, Color(1.30, 1.30, 1.20), Vector2(1.09, 1.96)],
	["oseille", 3, 0.25, Color(1.45, 1.45, 1.33), Vector2(1.28, 2.56)],
	["pervenche", 3, 0.35, Color(1.10, 1.10, 1.10), Vector2(1.36, 2.46)],
	["pissenlit", 3, 0.18, Color(1.47, 1.47, 1.33), Vector2(1.36, 2.40)],
	["ficaire", 3, 0.25, Color(1.25, 1.31, 1.12), Vector2(1.53, 2.72)],
	["arbuste", 4, 0.95, Color(1.00, 1.19, 0.90), Vector2(0.94, 1.82)],
	["buisson_gris", 4, 1.40, Color(1.30, 1.40, 1.14), Vector2(0.81, 1.49)],
	["herbe_haute", 4, 0.40, Color(1.49, 1.51, 1.15), Vector2(1.30, 2.46)],
	["herbe_seche", 3, 0.55, Color(1.15, 1.13, 1.01), Vector2(1.16, 2.17)],
	["marguerite", 3, 0.25, Color(1.37, 1.37, 1.30), Vector2(1.57, 2.71)],
	["jonquille", 3, 0.32, Color(1.21, 1.24, 1.15), Vector2(1.44, 2.40)],
	["grande_feuille", 3, 0.50, Color(1.22, 1.34, 1.06), Vector2(1.00, 1.80)],
	["calathea", 3, 0.40, Color(1.16, 1.28, 1.08), Vector2(1.05, 1.80)],
]
# Celles qu'on voit encore de très loin.
const GRANDES := ["herbe_haute", "herbe_seche", "buisson_gris", "fougere", "grande_feuille", "ortie", "arbuste", "marguerite", "jonquille"]
# Ce qu'on ramasse avec E. Le reste est du décor : seule la faucille le coupe (sinon tout le sol réclamait d'être cueilli).
const A_CUEILLIR := ["arbuste", "buisson_gris", "cailloux", "branches"]
# Posés par terre : pas de photo au loin, ils sont trop petits.
const DEBRIS := [["branches", 3, Vector2(0.7, 1.4)], ["cailloux", 5, Vector2(0.6, 2.4)], ["ecorces", 4, Vector2(0.8, 1.5)]]

static var _noms: Array[String] = []    # toutes les variantes, à la suite
static var _debut := {}                 # espèce → numéro de sa première variante
static var _plantes := 0                # combien de variantes sont des plantes (les suivantes sont des débris)

var _carreaux := {}                     # carreau → {"tout": tampon des photos, "par": variante → tampon, "noeud": photos posées}
var _demandes := {}                     # carreau → tâche en cours
var _recus: Array = []
var _verrou := Mutex.new()
var _pres: Array[MultiMeshInstance3D] = []      # les plantes entières
var _moyen: Array[MultiMeshInstance3D] = []     # les mêmes, allégées
var _place_moyen := Vector3.INF
var _photos: ShaderMaterial
var _photos_loin: ShaderMaterial
var _couronne := {}                     # carreau lointain → photos posées (ou rien)
var _place_loin := Vector2i(99999, 0)
var _croix: ArrayMesh
var _place_pres := Vector3.INF
static var _especes := {}               # espèce → [première variante, nombre, tailles, grande]
var _refaire := false
static var _bruit: FastNoiseLite

# Ce que le joueur change : les plantes cueillies (elles repoussent) et les endroits où il a construit.
const REPOUSSE := 14.0 * 60.0
var _cueillis := {}                     # carreau → {place de la plante : heure où elle repousse}
var _batis := {}                        # carreau → liste de Vector3(x, z, rayon)
var _prochain_tour := 0.0


static func variantes() -> Array[String]:
	if _noms.is_empty():
		for p: Array in PLANTES:
			_debut[p[0]] = _noms.size()
			for k in int(p[1]):
				_noms.append("%s_%d" % [p[0], k])
		_plantes = _noms.size()
		for p: Array in DEBRIS:
			_debut[p[0]] = _noms.size()
			for k in int(p[1]):
				_noms.append("%s_%d" % [p[0], k])
		for p: Array in PLANTES:
			_especes[p[0]] = [_debut[p[0]], p[1], p[4], p[0] in GRANDES]
		for p: Array in DEBRIS:
			_especes[p[0]] = [_debut[p[0]], p[1], p[2], false]
		_bruit = FastNoiseLite.new()
		_bruit.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_bruit.frequency = 1.0
		_bruit.fractal_type = FastNoiseLite.FRACTAL_NONE
	return _noms


func _ready() -> void:
	name = "Flore"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	variantes()
	_croix = croix()
	_photos = ShaderMaterial.new()
	_photos.shader = preload("res://monde/carte/cartes.gdshader")
	_photos.set_shader_parameter("photos", load("res://decor/flore/photos.webp"))
	var cadres: Array[Vector4] = []
	for c: Array in JSON.parse_string(FileAccess.get_file_as_string("res://monde/carte/cadres.json")):
		cadres.append(Vector4(c[0], c[1], c[2], 0))
	_photos.set_shader_parameter("cadres", cadres)
	_photos_loin = _photos.duplicate()
	_photos.set_shader_parameter("debut", Vector2(MOYEN - 5.0, MOYEN))
	_photos.set_shader_parameter("bornes", Vector2(-1.0, PORTEE))
	_photos_loin.set_shader_parameter("debut", Vector2(-2.0, -1.0))
	_photos_loin.set_shader_parameter("bornes", Vector2(PORTEE, 1e6))

	for v in _noms.size():
		var ombre := _noms[v].begins_with("buisson") or _noms[v].begins_with("grande") or _noms[v].begins_with("fougere") or _noms[v].begins_with("arbuste")
		_pres.append(groupe(v, forme(v), ombre or v >= _plantes, false))       # tout près, même un caillou a son ombre : il est posé, il ne flotte pas
		_moyen.append(groupe(v, legere(forme(v), v), ombre, true))


func groupe(v: int, m: Mesh, ombre: bool, moyen: bool) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.name = _noms[v].capitalize().replace(" ", "") + ("Moyen" if moyen else "")
	n.multimesh = MultiMesh.new()
	n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	n.multimesh.use_custom_data = true
	n.multimesh.mesh = m
	var espece := _noms[v].left(_noms[v].rfind("_"))
	n.material_override = matiere(espece, v < _plantes, moyen)
	if not ombre:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## Le même modèle avec moins de triangles : le moteur a déjà calculé ces versions, on en prend une.
static func legere(m: ArrayMesh, v: int) -> ArrayMesh:
	var surface := RenderingServer.mesh_get_surface(m.get_rid(), 0)
	var lods: Array = surface.get("lods", [])
	var choix := -1
	for k in lods.size():
		if lods[k].edge_length < (0.13 if v < _plantes else 0.082) and (k == 0 or v >= _plantes):
			choix = k
	if choix < 0:
		return m
	var t := m.surface_get_arrays(0)
	if t.is_empty():
		return m
	var octets: PackedByteArray = lods[choix].index_data
	var points := PackedInt32Array()
	if surface.vertex_count <= 65535:
		points.resize(octets.size() / 2)
		for i in points.size():
			points[i] = octets.decode_u16(i * 2)
	else:
		points = octets.to_int32_array()
	t[Mesh.ARRAY_INDEX] = points
	var l := ArrayMesh.new()
	l.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return l


static func forme(v: int) -> ArrayMesh:
	var plante := v < _plantes
	var dossier := "flore" if plante else "falaises"
	var m: ArrayMesh = load("res://decor/%s/%s.res" % [dossier, _noms[v]])
	return m


static var _matieres := {}

static func matiere(espece: String, plante: bool, moyen: bool) -> ShaderMaterial:
	var cle := espece + ("+" if moyen else "")
	if _matieres.has(cle):
		return _matieres[cle]
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/carte/plante.gdshader") if plante else preload("res://monde/scan.gdshader")
	var dossier := "flore" if plante else "falaises"
	m.set_shader_parameter("couleur", load("res://decor/%s/%s_couleur.webp" % [dossier, espece]))
	m.set_shader_parameter("relief", load("res://decor/%s/%s_relief.webp" % [dossier, espece]))
	m.set_shader_parameter("debut", ENTIERE if moyen else -1.0)
	if plante:
		m.set_shader_parameter("fin", Vector2(MOYEN - 5.0, MOYEN) if moyen else Vector2(ENTIERE - 0.01, ENTIERE))
		for p: Array in PLANTES:
			if p[0] == espece:
				m.set_shader_parameter("hauteur_plante", p[2])
				m.set_shader_parameter("teinte", p[3])
	else:
		m.set_shader_parameter("pose", 0.05)
		m.set_shader_parameter("fin", Vector2(POSES - 16.0, POSES) if moyen else Vector2(ENTIERE - 0.01, ENTIERE))
	_matieres[cle] = m
	return m


## Deux rectangles croisés. UV2.x dit quelle photo : de face (0) ou de côté (1).
static func croix() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var x := Vector3(0.5, 0, 0) if k == 0 else Vector3(0, 0, -0.5)
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			s.set_uv(c)
			s.set_uv2(Vector2(k, 0))
			s.set_normal(Vector3.UP)
			s.add_vertex(x * (c.x * 2.0 - 1.0))
	return s.commit()


# ---------------------------------------------------------------- autour du joueur
func suis(yeux: Vector3) -> void:
	var ici := Vector2i(floori(yeux.x / CARREAU), floori(yeux.z / CARREAU))
	var n := ceili(PORTEE / CARREAU) + 1
	recois()
	fait_repousser(yeux)
	for c: Vector2i in _carreaux.keys():
		if absi(c.x - ici.x) > n + 1 or absi(c.y - ici.y) > n + 1:
			if _carreaux[c].noeud:
				_carreaux[c].noeud.queue_free()
			_carreaux.erase(c)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var c := ici + Vector2i(i, j)
			if i * i + j * j <= (n + 0.5) * (n + 0.5) and not _carreaux.has(c) and not _demandes.has(c):
				_demandes[c] = WorkerThreadPool.add_task(calcule.bind(c))
	if yeux.distance_to(_place_pres) > 1.8 or _refaire:
		_place_pres = yeux
		rassemble(_pres, yeux, ENTIERE + 2.0, ENTIERE + 2.0)
	if yeux.distance_to(_place_moyen) > 4.0 or _refaire:
		_place_moyen = yeux
		rassemble(_moyen, yeux, MOYEN + 4.2, POSES + 4.2)
	_refaire = false
	couronne(yeux)


## Les grandes plantes au loin : on demande les carreaux qui manquent, on jette ceux qui sont derrière.
func couronne(yeux: Vector3) -> void:
	var ici := Vector2i(floori(yeux.x / LOIN), floori(yeux.z / LOIN))
	if ici == _place_loin:
		return
	_place_loin = ici
	var n := ceili(PORTEE_LOIN / LOIN)
	for c: Vector2i in _couronne.keys():
		if absi(c.x - ici.x) > n + 1 or absi(c.y - ici.y) > n + 1:
			if _couronne[c]:
				_couronne[c].queue_free()
			_couronne.erase(c)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var c := ici + Vector2i(i, j)
			var cle := Vector3i(c.x, 1, c.y)
			if i * i + j * j <= (n + 0.5) * (n + 0.5) and not _couronne.has(c) and not _demandes.has(cle):
				_demandes[cle] = WorkerThreadPool.add_task(calcule_loin.bind(c))


## Attend que tout soit prêt (au chargement).
func finis(yeux: Vector3) -> void:
	suis(yeux)
	for c in _demandes:
		if _demandes[c] < 0:
			continue
		WorkerThreadPool.wait_for_task_completion(_demandes[c])
		_demandes[c] = -1
	recois(true)
	_place_pres = yeux
	_place_moyen = yeux
	rassemble(_pres, yeux, ENTIERE + 2.0, ENTIERE + 2.0)
	rassemble(_moyen, yeux, MOYEN + 4.2, POSES + 4.2)


## Range les carreaux que les autres fils ont fini de calculer. Pas tous dans la même image : deux millisecondes et demie, puis on continue à la suivante.
func recois(tout := false) -> void:
	var debut := Time.get_ticks_usec()
	while true:
		_verrou.lock()
		var r: Array = _recus.pop_front() if not _recus.is_empty() else []
		_verrou.unlock()
		if r.is_empty() or not tout and Time.get_ticks_usec() - debut > 2500:
			if not r.is_empty():
				_verrou.lock()
				_recus.push_front(r)
				_verrou.unlock()
			return
		var c = r[0]                                    # Vector2i : carreau proche, Vector3i : carreau lointain
		if _demandes[c] >= 0:
			WorkerThreadPool.wait_for_task_completion(_demandes[c])      # déjà finie : ça rend juste sa place
		_demandes.erase(c)
		if c is Vector3i:
			var loin := tamise(r[1])
			_couronne[Vector2i(c.x, c.z)] = photos_posees(c, loin, r[3], r[4])
			continue
		_carreaux[c] = {"tout": r[1], "par": r[2], "noeud": null, "bas": r[3], "haut": r[4]}
		if _cueillis.has(c) or _batis.has(c):
			filtre(c)
		_carreaux[c].noeud = photos_posees(c, _carreaux[c].tout, r[3], r[4])
		if _place_moyen != Vector3.INF and (Vector2(c) + Vector2(0.5, 0.5)).distance_to(Vector2(_place_moyen.x, _place_moyen.z) / CARREAU) * CARREAU < POSES + 10.0:
			_refaire = true                 # il est tout près : il faut le montrer tout de suite


## Les photos croisées d'un carreau. c : Vector2i pour un carreau proche, Vector3i pour un carreau lointain.
func photos_posees(c: Variant, tampon: PackedFloat32Array, bas: float, haut: float) -> MultiMeshInstance3D:
	if tampon.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _croix
	mm.instance_count = tampon.size() / 16
	mm.buffer = tampon
	var noeud := MultiMeshInstance3D.new()
	noeud.multimesh = mm
	noeud.material_override = _photos if c is Vector2i else _photos_loin
	noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cote := CARREAU if c is Vector2i else LOIN
	var rang: int = c.y if c is Vector2i else c.z
	noeud.custom_aabb = AABB(Vector3(c.x * cote - 1.0, bas - 1.0, rang * cote - 1.0), Vector3(cote + 2.0, haut - bas + 4.0, cote + 2.0))
	add_child(noeud)
	return noeud


# ---------------------------------------------------------------- cueillir et construire
static func carreau(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CARREAU), floori(z / CARREAU))


## Le nom d'une plante : sa place exacte, au centimètre.
static func place_de(x: float, z: float) -> Vector2i:
	return Vector2i(roundi(x * 100.0), roundi(z * 100.0))


func pousse_encore(x: float, z: float) -> bool:
	var c := carreau(x, z)
	if _cueillis.has(c) and _cueillis[c].has(place_de(x, z)):
		return false
	for b: Vector3 in _batis.get(c, []):
		if Vector2(x - b.x, z - b.y).length() < b.z:
			return false
	return true


## Garde seulement les plantes qui sont encore là.
func tamise(tampon: PackedFloat32Array) -> PackedFloat32Array:
	if _cueillis.is_empty() and _batis.is_empty():
		return tampon
	var l := PackedFloat32Array()
	for i in range(0, tampon.size(), 16):
		if pousse_encore(tampon[i + 3], tampon[i + 11]):
			l.append_array(tampon.slice(i, i + 16))
	return l


func filtre(c: Vector2i) -> void:
	_carreaux[c].tout = tamise(_carreaux[c].tout)
	for v: int in _carreaux[c].par.keys():
		_carreaux[c].par[v] = tamise(_carreaux[c].par[v])


## Refait un carreau après un changement.
func refais(c: Vector2i) -> void:
	if not _carreaux.has(c):
		return
	filtre(c)
	if _carreaux[c].noeud:
		_carreaux[c].noeud.queue_free()
	_carreaux[c].noeud = photos_posees(c, _carreaux[c].tout, _carreaux[c].bas, _carreaux[c].haut)
	_refaire = true


## Ce qui pousse le plus près du regard, à portée de main. Rend {} ou {"espece", "place", "taille", "ecart"}.
func devant(yeux: Vector3, sens: Vector3, portee: float, tolere := 0.12) -> Dictionary:
	var meilleur := {}
	var moins := 0.0
	var ici := carreau(yeux.x + sens.x * portee * 0.5, yeux.z + sens.z * portee * 0.5)
	for j in range(-1, 2):
		for i in range(-1, 2):
			var c := ici + Vector2i(i, j)
			if not _carreaux.has(c):
				continue
			var par: Dictionary = _carreaux[c].par
			for v: int in par:
				if not espece_de(v) in A_CUEILLIR:
					continue
				var t: PackedFloat32Array = par[v]
				var haut: float = 0.05 if v >= _plantes else hauteur_de(v)
				for k in range(0, t.size(), 16):
					if absf(t[k + 3] - yeux.x) > portee or absf(t[k + 11] - yeux.z) > portee:
						continue
					var taille := t[k + 5]
					var vers := Vector3(t[k + 3], t[k + 7] + haut * taille * 0.5, t[k + 11]) - yeux
					var loin := vers.dot(sens)
					if loin < 0.3 or Vector2(vers.x, vers.z).length() > portee:
						continue
					var ecart := (vers - sens * loin).length() - (0.10 + 0.22 * minf(haut * taille, 0.9))
					var note := ecart + loin * 0.05
					if ecart < tolere and (meilleur.is_empty() or note < moins):
						moins = note
						meilleur = {"espece": espece_de(v), "place": Vector3(t[k + 3], t[k + 7], t[k + 11]), "taille": taille, "ecart": ecart}
	return meilleur


## Toutes les plantes dans un cercle (pour la faucille).
func autour(place: Vector3, rayon: float) -> Array:
	var l := []
	var ici := carreau(place.x, place.z)
	for j in range(-1, 2):
		for i in range(-1, 2):
			var par: Dictionary = _carreaux.get(ici + Vector2i(i, j), {"par": {}}).par
			for v: int in par:
				if v >= _plantes:
					continue
				var t: PackedFloat32Array = par[v]
				for k in range(0, t.size(), 16):
					if Vector2(t[k + 3] - place.x, t[k + 11] - place.z).length() < rayon:
						l.append({"espece": espece_de(v), "place": Vector3(t[k + 3], t[k + 7], t[k + 11]), "taille": t[k + 5]})
	return l


static func espece_de(v: int) -> String:
	return _noms[v].left(_noms[v].rfind("_"))


static func hauteur_de(v: int) -> float:
	var e := espece_de(v)
	for p: Array in PLANTES:
		if p[0] == e:
			return p[2]
	return 0.3


## Une ou plusieurs plantes cueillies : elles disparaissent, et repoussent plus tard.
func cueille(places: Array) -> void:
	var touches := {}
	for p: Vector3 in places:
		var c := carreau(p.x, p.z)
		if not _cueillis.has(c):
			_cueillis[c] = {}
		_cueillis[c][place_de(p.x, p.z)] = Partie.temps + REPOUSSE * randf_range(0.8, 1.2)
		touches[c] = true
	for c: Vector2i in touches:
		refais(c)


## Plus rien ne pousse dans ce cercle (une construction, une parcelle).
func batit(place: Vector3, rayon: float) -> void:
	for c in carreaux_du_cercle(place, rayon):
		if not _batis.has(c):
			_batis[c] = []
		_batis[c].append(Vector3(place.x, place.z, rayon))
		refais(c)


func debatit(place: Vector3) -> void:
	for c: Vector2i in _batis.keys():
		var avant: int = _batis[c].size()
		_batis[c] = _batis[c].filter(func(b: Vector3) -> bool: return Vector2(b.x - place.x, b.y - place.z).length() > 0.05)
		if _batis[c].size() != avant:
			recalcule(c)
		if _batis[c].is_empty():
			_batis.erase(c)


func carreaux_du_cercle(place: Vector3, rayon: float) -> Array:
	var l := []
	var a := carreau(place.x - rayon, place.z - rayon)
	var b := carreau(place.x + rayon, place.z + rayon)
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			l.append(Vector2i(i, j))
	return l


## Oublie un carreau : il sera recalculé en arrière-plan, avec ses plantes d'origine.
func recalcule(c: Vector2i) -> void:
	if _carreaux.has(c):
		if _carreaux[c].noeud:
			_carreaux[c].noeud.queue_free()
		_carreaux.erase(c)
		_refaire = true


## Ce qu'on a cueilli repousse, mais jamais sous les yeux du joueur.
func fait_repousser(yeux: Vector3) -> void:
	if Partie.temps < _prochain_tour:
		return
	_prochain_tour = Partie.temps + 5.0
	for c: Vector2i in _cueillis.keys():
		if ((Vector2(c) + Vector2(0.5, 0.5)) * CARREAU).distance_to(Vector2(yeux.x, yeux.z)) < 30.0:
			continue
		var pret := false
		for p: Vector2i in _cueillis[c].keys():
			if _cueillis[c][p] < Partie.temps:
				_cueillis[c].erase(p)
				pret = true
		if pret:
			recalcule(c)
		if _cueillis[c].is_empty():
			_cueillis.erase(c)


## Rassemble les vraies plantes des carreaux les plus proches : une seule liste par variante.
func rassemble(groupes: Array[MultiMeshInstance3D], yeux: Vector3, portee: float, portee_debris: float) -> void:
	var par := {}
	var ici := Vector2(yeux.x, yeux.z)
	var n := ceili(maxf(portee, portee_debris) / CARREAU) + 1
	var milieu := Vector2i(floori(yeux.x / CARREAU), floori(yeux.z / CARREAU))
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var c := milieu + Vector2i(i, j)
			if not _carreaux.has(c):
				continue
			# distance entre le joueur et le bord du carreau
			var bord := ((ici - (Vector2(c) + Vector2(0.5, 0.5)) * CARREAU).abs() - Vector2.ONE * CARREAU * 0.5).max(Vector2.ZERO).length()
			if bord > portee_debris:
				continue
			var p: Dictionary = _carreaux[c].par
			for v: int in p:
				if bord > portee and v < _plantes:
					continue
				if not par.has(v):
					par[v] = PackedFloat32Array()
				par[v].append_array(p[v])
	var boite := AABB(yeux - Vector3(portee_debris + 8, 60, portee_debris + 8), Vector3(portee_debris * 2 + 16, 120, portee_debris * 2 + 16))
	for v in groupes.size():
		var mm := groupes[v].multimesh
		groupes[v].visible = par.has(v)
		if not par.has(v):
			continue
		mm.instance_count = 0                  # repartir de zéro : sinon le moteur croit que chaque plante a bougé depuis la place d'une autre
		mm.instance_count = par[v].size() / 16
		mm.buffer = par[v]
		groupes[v].custom_aabb = boite


# ---------------------------------------------------------------- ce qui pousse dans un carreau (en arrière-plan)
func calcule(c: Vector2i) -> void:
	var photos := PackedFloat32Array()
	var par := {}
	var bornes := Vector2(1e6, -1e6)
	bornes = pousse(c, photos, par, false, bornes)
	_verrou.lock()
	_recus.append([c, photos, par, bornes.x, bornes.y])
	_verrou.unlock()


## La couronne lointaine : les mêmes plantes, au même endroit, mais seulement une grande sur deux.
func calcule_loin(c: Vector2i) -> void:
	var photos := PackedFloat32Array()
	var bornes := Vector2(1e6, -1e6)
	for j in 3:
		for i in 3:
			bornes = pousse(c * 3 + Vector2i(i, j), photos, {}, true, bornes)
	_verrou.lock()
	_recus.append([Vector3i(c.x, 1, c.y), photos, {}, bornes.x, bornes.y])
	_verrou.unlock()


func pousse(c: Vector2i, photos: PackedFloat32Array, par: Dictionary, loin: bool, bornes: Vector2) -> Vector2:
	# rien à faire en mer ou au fond de l'eau
	if Carte.hauteur((c.x + 0.5) * CARREAU, (c.y + 0.5) * CARREAU) < -4.0:
		return bornes
	var h := RandomNumberGenerator.new()
	h.seed = hash(c)
	var n := int(CARREAU / PAS)
	for j in n:
		for i in n:
			var x := c.x * CARREAU + (i + h.randf()) * CARREAU / n
			var z := c.y * CARREAU + (j + h.randf()) * CARREAU / n
			var de := h.randf()
			var taille := h.randf()
			var angle := h.randf() * TAU
			var quoi := espece_ici(x, z, de)
			if quoi == "":
				continue
			var fiche: Array = _especes[quoi]
			var v: int = fiche[0] + int(h.randf() * 0.999 * fiche[1])
			var a := h.randf()
			var reste := 1.0 if fiche[3] and a < 0.5 else 0.0      # celle-ci se voit encore de très loin
			if loin and reste == 0.0:
				continue
			var y := Carte.hauteur(x, z)
			bornes = Vector2(minf(bornes.x, y), maxf(bornes.y, y))
			var t := lerpf(fiche[2].x, fiche[2].y, taille * taille)
			var cs := cos(angle) * t
			var sn := sin(angle) * t
			# les petites plantes et les cailloux épousent la pente, les grandes poussent droit
			var pente := Carte.normale(x, z)
			var px := -pente.x / pente.y * 0.7
			var pz := -pente.z / pente.y * 0.7
			var ligne := PackedFloat32Array([cs, 0, sn, x, cs * px - sn * pz, t, sn * px + cs * pz, y - (0.015 if v < _plantes else 0.026 * t), -sn, 0, cs, z, v, a, reste, 0])
			if v < _plantes:
				photos.append_array(ligne)
			if loin:
				continue
			if not par.has(v):
				par[v] = PackedFloat32Array()
			par[v].append_array(ligne)
	return bornes


## Quelle plante pousse exactement ici ? de : un nombre au hasard entre 0 et 1.
static func espece_ici(x: float, z: float, de: float) -> String:
	var a := int(x + Carte.MOITIE) >> 1
	var b := int(z + Carte.MOITIE) >> 1
	if a < 0 or b < 0 or a >= Carte.MOITIE or b >= Carte.MOITIE:
		return ""
	var k := (b * Carte.MOITIE + a) * 4
	var y := Carte.hauteur(x, z)
	if y < 1.0 or Carte.niveaux[k / 4] > y - 0.03:
		return ""                       # sous l'eau
	if Carte.normale(x, z).y < 0.72:
		return ""                       # trop raide : tout roulerait en bas
	var sable := Carte._biomes[k] / 255.0
	var roche := Carte._biomes[k + 1] / 255.0
	var foret := Carte._biomes[k + 2] / 255.0
	var herbe := Carte._biomes[k + 3] / 255.0
	var rouge := Carte._teintes[k] / 255.0            # sous les séquoias
	var rocaille := Carte._teintes[k + 1] / 255.0     # les hautes terres
	var dore := Carte._teintes[k + 2] / 255.0
	var rive := Carte._teintes[k + 3] / 255.0
	var neige := Carte._lumiere[k + 3] / 255.0
	var ombre := Carte._lumiere[k + 2] / 255.0
	var sentier := Carte._lieux[k + 3] / 255.0

	# Des taches : les plantes poussent par familles, avec beaucoup de sol nu entre elles.
	var t1 := _bruit.get_noise_2d(x * 0.055, z * 0.055) * 0.5 + 0.5
	var t2 := _bruit.get_noise_2d(x * 0.16 + 300.0, z * 0.16) * 0.5 + 0.5
	var t3 := _bruit.get_noise_2d(x * 0.028 + 900.0, z * 0.028 + 70.0) * 0.5 + 0.5
	var pre := (1.0 - foret) * (1.0 - rouge) * (1.0 - roche)
	foret *= 1.0 - sentier
	rouge *= 1.0 - sentier
	pre *= 1.0 - sentier
	var bord := smoothstep(0.02, 0.5, rive) * (1.0 - smoothstep(0.65, 0.95, rive))
	# les fougères forment des nappes bien fermées à l'ombre des arbres, et laissent le reste du sol tranquille
	var touffe := smoothstep(0.60, 0.70, t1) * (0.25 + 0.75 * ombre)
	var froid := (1.0 - neige * 0.93) * (1.0 - sable * 0.97) * (1.0 - roche * 0.85)
	# on retire une à une les chances de chaque plante ; celle qui fait passer sous zéro pousse ici
	de -= 0.009 + sentier * 0.020 + rocaille * 0.035 + roche * 0.07 + smoothstep(0.3, 0.8, rive) * 0.06 + sable * 0.018
	if de <= 0.0:
		return "cailloux"
	de -= 0.0012 + foret * 0.012 + rouge * 0.016 + dore * 0.010 + ombre * 0.008 + sable * 0.009
	if de <= 0.0:
		return "branches"
	de -= froid * (rouge * 0.018 + foret * 0.008 + ombre * 0.006)
	if de <= 0.0:
		return "ecorces"
	de -= froid * (foret * touffe * 0.34 + rouge * touffe * 0.36 + dore * 0.03 * t2 + pre * ombre * touffe * 0.22)
	if de <= 0.0:
		return "fougere"
	de -= froid * (foret * smoothstep(0.66, 0.80, t3) * 0.10 + bord * 0.012)
	if de <= 0.0:
		return "grande_feuille"
	de -= froid * (foret * smoothstep(0.68, 0.82, 1.0 - t3) * 0.09)
	if de <= 0.0:
		return "calathea"
	de -= froid * (foret * smoothstep(0.66, 0.80, 1.0 - t1) * 0.13 + rouge * 0.012)
	if de <= 0.0:
		return "pervenche"
	de -= froid * (rouge * smoothstep(0.58, 0.74, t2) * 0.20 + foret * 0.012)
	if de <= 0.0:
		return "oseille"
	de -= froid * (foret * smoothstep(0.76, 0.88, t2) * 0.06)
	if de <= 0.0:
		return "ortie"
	de -= froid * ((foret * 0.05 + rouge * 0.06) * smoothstep(0.60, 0.78, 1.0 - t2))
	if de <= 0.0:
		return "ficaire"
	de -= froid * (herbe * smoothstep(0.50, 0.70, t2) * 0.055)
	if de <= 0.0:
		return "herbe_haute"
	de -= froid * (rocaille * smoothstep(0.58, 0.76, t1) * 0.06 + herbe * 0.012 + neige * 0.018 + pre * smoothstep(0.70, 0.84, 1.0 - t2) * 0.040)
	if de <= 0.0:
		return "herbe_seche"
	de -= froid * (pre * smoothstep(0.72, 0.86, t2) * 0.030)
	if de <= 0.0:
		return "pissenlit"
	de -= froid * (pre * smoothstep(0.74, 0.86, 1.0 - t1) * 0.06)
	if de <= 0.0:
		return "marguerite"
	de -= froid * (pre * smoothstep(0.66, 0.82, t1) * 0.010 + foret * 0.0025)
	if de <= 0.0:
		return "arbuste"
	de -= froid * ((pre * 0.006 + rocaille * 0.018) * smoothstep(0.54, 0.72, t3))
	if de <= 0.0:
		return "buisson_gris"
	return ""


func _exit_tree() -> void:
	for t: int in _demandes.values():
		if t >= 0:
			WorkerThreadPool.wait_for_task_completion(t)
