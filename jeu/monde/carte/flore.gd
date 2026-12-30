class_name Flore
extends Node3D
## Tout le petit monde végétal autour du joueur : fougères, orties, fleurs, arbustes, hautes herbes, cailloux, branches mortes.
##
## L'île est découpée en carreaux de 8 m. Un calcul en arrière-plan décide ce qui pousse dans chaque carreau (selon le biome,
## l'ombre des arbres, l'eau, la neige). Tout près : les vraies plantes. Un peu plus loin : leurs photos croisées.

const CARREAU := 8.0
const PAS := 0.60                       # une plante possible tous les 60 cm
const PORTEE := 74.0
const LOIN := 24.0                      # carreaux de la couronne lointaine : seulement les grandes plantes, clairsemées
const PORTEE_LOIN := 165.0
const PRES := 12.0                      # au-delà, il n'y a plus que des photos

# nom, nombre de variantes, hauteur (pour le vent), teinte, tailles
const PLANTES := [
	["fougere", 4, 0.45, Color(1.15, 1.19, 1.02), Vector2(1.31, 2.54)],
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
	["grande_feuille", 3, 0.50, Color(1.72, 1.88, 1.50), Vector2(1.52, 3.04)],
	["calathea", 3, 0.40, Color(1.50, 1.65, 1.42), Vector2(1.44, 2.52)],
]
# Posés par terre : pas de photo au loin, ils sont trop petits.
const DEBRIS := [["branches", 3, Vector2(0.7, 1.4)], ["cailloux", 5, Vector2(0.6, 2.4)], ["ecorces", 4, Vector2(0.8, 1.5)]]

static var _noms: Array[String] = []    # toutes les variantes, à la suite
static var _debut := {}                 # espèce → numéro de sa première variante
static var _plantes := 0                # combien de variantes sont des plantes (les suivantes sont des débris)

var _carreaux := {}                     # carreau → {"tout": tampon des photos, "par": variante → tampon, "noeud": photos posées}
var _demandes := {}                     # carreau → tâche en cours
var _recus: Array = []
var _verrou := Mutex.new()
var _pres: Array[MultiMeshInstance3D] = []
var _photos: ShaderMaterial
var _photos_loin: ShaderMaterial
var _couronne := {}                     # carreau lointain → photos posées (ou rien)
var _place_loin := Vector2i(99999, 0)
var _croix: ArrayMesh
var _place_pres := Vector3.INF
var _refaire := false
static var _bruit: FastNoiseLite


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
	_photos_loin.set_shader_parameter("debut", Vector2(46, 62))
	_photos_loin.set_shader_parameter("fin", Vector2(125, 160))

	for v in _noms.size():
		var n := MultiMeshInstance3D.new()
		n.name = _noms[v].capitalize().replace(" ", "")
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.use_custom_data = true
		n.multimesh.mesh = forme(v)
		n.lod_bias = 0.6
		if not _noms[v].begins_with("buisson") and not _noms[v].begins_with("grande") and not _noms[v].begins_with("fougere") and not _noms[v].begins_with("arbuste"):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_pres.append(n)


static func forme(v: int) -> ArrayMesh:
	var plante := v < _plantes
	var espece := _noms[v].left(_noms[v].rfind("_"))
	var dossier := "flore" if plante else "falaises"
	var m: ArrayMesh = load("res://decor/%s/%s.res" % [dossier, _noms[v]])
	m.surface_set_material(0, matiere(espece, plante))
	return m


static var _matieres := {}

static func matiere(espece: String, plante: bool) -> ShaderMaterial:
	if _matieres.has(espece):
		return _matieres[espece]
	var m := ShaderMaterial.new()
	m.shader = preload("res://monde/carte/plante.gdshader") if plante else preload("res://monde/scan.gdshader")
	var dossier := "flore" if plante else "falaises"
	m.set_shader_parameter("couleur", load("res://decor/%s/%s_couleur.webp" % [dossier, espece]))
	m.set_shader_parameter("relief", load("res://decor/%s/%s_relief.webp" % [dossier, espece]))
	if plante:
		for p: Array in PLANTES:
			if p[0] == espece:
				m.set_shader_parameter("hauteur_plante", p[2])
				m.set_shader_parameter("teinte", p[3])
	_matieres[espece] = m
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
	var n := ceili(PORTEE / CARREAU)
	recois()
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
		plante_de_pres(yeux)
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
		WorkerThreadPool.wait_for_task_completion(_demandes[c])
		_demandes[c] = -1
	recois()
	plante_de_pres(yeux)


func recois() -> void:
	_verrou.lock()
	var l := _recus
	_recus = []
	_verrou.unlock()
	for r: Array in l:
		var c = r[0]                                    # Vector2i : carreau proche, Vector3i : carreau lointain
		if _demandes[c] >= 0:
			WorkerThreadPool.wait_for_task_completion(_demandes[c])      # déjà finie : ça rend juste sa place
		_demandes.erase(c)
		var tampon: PackedFloat32Array = r[1]
		var noeud: MultiMeshInstance3D = null
		if not tampon.is_empty():
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = _croix
			mm.instance_count = tampon.size() / 16
			mm.buffer = tampon
			noeud = MultiMeshInstance3D.new()
			noeud.multimesh = mm
			noeud.material_override = _photos if c is Vector2i else _photos_loin
			noeud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bas: float = r[3]
			var cote := CARREAU if c is Vector2i else LOIN
			var rang: int = c.y if c is Vector2i else c.z
			noeud.custom_aabb = AABB(Vector3(c.x * cote - 1.0, bas - 1.0, rang * cote - 1.0), Vector3(cote + 2.0, r[4] - bas + 4.0, cote + 2.0))
			add_child(noeud)
		if c is Vector3i:
			_couronne[Vector2i(c.x, c.z)] = noeud
			continue
		_carreaux[c] = {"par": r[2], "noeud": noeud}
		_refaire = true


## Rassemble les vraies plantes des carreaux les plus proches : une seule liste par variante.
func plante_de_pres(yeux: Vector3) -> void:
	_place_pres = yeux
	_refaire = false
	var par := {}
	for c: Vector2i in _carreaux:
		var centre := (Vector2(c) + Vector2(0.5, 0.5)) * CARREAU
		if centre.distance_to(Vector2(yeux.x, yeux.z)) > PRES + CARREAU * 0.7:
			continue
		var p: Dictionary = _carreaux[c].par
		for v: int in p:
			if not par.has(v):
				par[v] = PackedFloat32Array()
			par[v].append_array(p[v])
	for v in _pres.size():
		var mm := _pres[v].multimesh
		if not par.has(v):
			_pres[v].visible = false
			continue
		_pres[v].visible = true
		mm.instance_count = par[v].size() / 16
		mm.buffer = par[v]
		_pres[v].custom_aabb = AABB(Vector3(yeux.x - 30, yeux.y - 40, yeux.z - 30), Vector3(60, 80, 60))


# ---------------------------------------------------------------- ce qui pousse dans un carreau (en arrière-plan)
func calcule(c: Vector2i) -> void:
	var h := RandomNumberGenerator.new()
	h.seed = hash(c)
	var photos := PackedFloat32Array()
	var par := {}
	var bas := 1e6
	var haut := -1e6
	var n := int(CARREAU / PAS)
	for j in n:
		for i in n:
			var x := c.x * CARREAU + (i + h.randf()) * CARREAU / n
			var z := c.y * CARREAU + (j + h.randf()) * CARREAU / n
			var de := h.randf()
			var choix := h.randf()
			var taille := h.randf()
			var angle := h.randf() * TAU
			var quoi := espece_ici(x, z, de, choix)
			if quoi == "":
				continue
			var y := Carte.hauteur(x, z)
			bas = minf(bas, y)
			haut = maxf(haut, y)
			var v: int = _debut[quoi]
			var nombre := 0
			var entre := Vector2.ONE
			for p: Array in PLANTES:
				if p[0] == quoi:
					nombre = p[1]
					entre = p[4]
			for p: Array in DEBRIS:
				if p[0] == quoi:
					nombre = p[1]
					entre = p[2]
			v += int(h.randf() * 0.999 * nombre)
			var t := lerpf(entre.x, entre.y, taille * taille)
			var cs := cos(angle) * t
			var sn := sin(angle) * t
			# les petites plantes et les cailloux épousent la pente, les grandes poussent droit
			var pente := Carte.normale(x, z)
			var px := -pente.x / pente.y * 0.7
			var pz := -pente.z / pente.y * 0.7
			var ligne := PackedFloat32Array([cs, 0, sn, x, cs * px - sn * pz, t, sn * px + cs * pz, y - 0.015, -sn, 0, cs, z, v, h.randf(), 0, 0])
			if v < _plantes:
				photos.append_array(ligne)
			if not par.has(v):
				par[v] = PackedFloat32Array()
			par[v].append_array(ligne)
	_verrou.lock()
	_recus.append([c, photos, par, bas, haut])
	_verrou.unlock()


## La couronne lointaine : un essai tous les 1,9 m, et on ne garde que ce qui se voit de loin.
const GRANDES := {"herbe_haute": 1.35, "herbe_seche": 1.35, "arbuste": 1.25, "buisson_gris": 1.25, "fougere": 1.30, "grande_feuille": 1.25, "ortie": 1.25, "marguerite": 1.7, "jonquille": 1.5, "pervenche": 1.5}

func calcule_loin(c: Vector2i) -> void:
	var h := RandomNumberGenerator.new()
	h.seed = hash(c) + 77
	var photos := PackedFloat32Array()
	var bas := 1e6
	var haut := -1e6
	var n := 13
	for j in n:
		for i in n:
			var x := c.x * LOIN + (i + h.randf()) * LOIN / n
			var z := c.y * LOIN + (j + h.randf()) * LOIN / n
			var quoi := espece_ici(x, z, h.randf(), h.randf())
			var angle := h.randf() * TAU
			var plus: float = GRANDES.get(quoi, 0.0)
			if plus == 0.0:
				continue
			var y := Carte.hauteur(x, z)
			bas = minf(bas, y)
			haut = maxf(haut, y)
			var v: int = _debut[quoi] + int(h.randf() * 2.99)
			for p: Array in PLANTES:
				if p[0] == quoi:
					plus *= p[4].y
			var cs := cos(angle) * plus
			var sn := sin(angle) * plus
			photos.append_array(PackedFloat32Array([cs, 0, sn, x, 0, plus, 0, y - 0.03, -sn, 0, cs, z, v, h.randf(), 0, 0]))
	_verrou.lock()
	_recus.append([Vector3i(c.x, 1, c.y), photos, {}, bas, haut])
	_verrou.unlock()


## Quelle plante pousse exactement ici ? de et choix : deux nombres au hasard entre 0 et 1.
static func espece_ici(x: float, z: float, de: float, choix: float) -> String:
	var a := int(x + Carte.MOITIE) >> 1
	var b := int(z + Carte.MOITIE) >> 1
	if a < 0 or b < 0 or a >= Carte.MOITIE or b >= Carte.MOITIE:
		return ""
	var k := (b * Carte.MOITIE + a) * 4
	var y := Carte.hauteur(x, z)
	if y < 1.0 or Carte.niveaux[k / 4] > y - 0.03:
		return ""                       # sous l'eau
	var sable := Carte._biomes[k] / 255.0
	var roche := Carte._biomes[k + 1] / 255.0
	var foret := Carte._biomes[k + 2] / 255.0
	var herbe := Carte._biomes[k + 3] / 255.0
	var sec := Carte._teintes[k] / 255.0
	var rose := Carte._teintes[k + 1] / 255.0
	var automne := Carte._teintes[k + 2] / 255.0
	var rive := Carte._teintes[k + 3] / 255.0
	var neige := Carte._lumiere[k + 3] / 255.0
	var ombre := Carte._lumiere[k + 2] / 255.0

	# des taches : les plantes poussent par familles, avec des vides entre elles
	var t1 := _bruit.get_noise_2d(x * 0.055, z * 0.055) * 0.5 + 0.5
	var t2 := _bruit.get_noise_2d(x * 0.16 + 300.0, z * 0.16) * 0.5 + 0.5
	var t3 := _bruit.get_noise_2d(x * 0.028 + 900.0, z * 0.028 + 70.0) * 0.5 + 0.5
	var pre := herbe * (1.0 - foret) * (1.0 - sec) * (1.0 - automne * 0.6)
	var bord := smoothstep(0.02, 0.5, rive) * (1.0 - smoothstep(0.65, 0.95, rive))
	var dunes := smoothstep(2.6, 3.6, y) * (1.0 - smoothstep(6.0, 9.0, y))
	var w := {
		"fougere": foret * smoothstep(0.35, 0.65, t1) * 0.55 + automne * 0.14 * t2 + bord * 0.10,
		"ortie": foret * smoothstep(0.55, 0.75, t2) * 0.22 + bord * 0.12 + pre * 0.02,
		"oseille": pre * 0.07 + bord * 0.22 + foret * 0.06 + automne * 0.05,
		"pervenche": foret * smoothstep(0.55, 0.72, 1.0 - t1) * 0.30 + rose * 0.10,
		"pissenlit": pre * smoothstep(0.45, 0.70, t2) * 0.14 + rose * 0.05,
		"ficaire": (foret * 0.16 + pre * 0.09) * smoothstep(0.40, 0.65, 1.0 - t2) + bord * 0.08,
		"arbuste": pre * smoothstep(0.60, 0.80, t1) * 0.16 + foret * 0.07 + rose * 0.05 + automne * 0.05,
		"buisson_gris": (pre * 0.030 + sec * 0.018 + dunes * 0.03) * smoothstep(0.50, 0.70, t3),
		"herbe_haute": pre * (0.10 + 0.55 * smoothstep(0.50, 0.68, t3)) + rose * 0.12 + automne * 0.16 + bord * 0.20 + foret * 0.06,
		"herbe_seche": sec * (0.16 + 0.50 * smoothstep(0.40, 0.65, t1)) + dunes * 0.12 + pre * 0.04 + automne * 0.10 + neige * 0.03,
		"marguerite": rose * smoothstep(0.45, 0.65, t1) * 0.28 + pre * smoothstep(0.62, 0.78, 1.0 - t1) * 0.22 + sec * 0.04,
		"jonquille": rose * smoothstep(0.45, 0.65, 1.0 - t1) * 0.25 + pre * smoothstep(0.66, 0.80, t2) * 0.12,
		"grande_feuille": foret * smoothstep(0.52, 0.72, t3) * 0.16 + bord * 0.14 * (1.0 - sec) + dunes * 0.05,
		"calathea": foret * smoothstep(0.55, 0.75, 1.0 - t3) * 0.12,
		"branches": foret * 0.035 + automne * 0.030 + ombre * 0.020,
		"ecorces": foret * 0.018 + ombre * 0.012,
		"cailloux": 0.012 + roche * 0.10 + smoothstep(0.3, 0.8, rive) * 0.16 + sec * 0.04 + (1.0 - herbe) * 0.03 * (1.0 - sable),
	}
	var froid := 1.0 - neige * 0.93
	var somme := 0.0
	for e: String in w:
		if e != "cailloux" and e != "branches":
			w[e] *= froid * (1.0 - sable * (0.0 if e == "herbe_seche" or e == "grande_feuille" else 0.95)) * (1.0 - roche * 0.85)
		somme += w[e]
	if de > somme:
		return ""
	var reste := choix * somme
	for e: String in w:
		reste -= w[e]
		if reste <= 0.0:
			return e
	return ""


func _exit_tree() -> void:
	for t: int in _demandes.values():
		if t >= 0:
			WorkerThreadPool.wait_for_task_completion(t)
