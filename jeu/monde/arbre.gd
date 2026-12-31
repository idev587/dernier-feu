class_name Arbre
extends StaticBody3D
## Un arbre qu'on peut abattre. Toutes les espèces se comportent pareil.
##
## Chaque coup creuse le tronc, fait trembler l'arbre et donne des planches.
## Au dernier coup, l'arbre se casse à la hauteur des creux et tombe (voir chute.gd). La souche reste.

const COUPS := 13                       # coups de poing pour l'abattre
const PLANCHES_PAR_COUP := 2
const PLANCHES_DE_LA_CHUTE := 6
const FORCE_HACHE := 3                  # un coup de hache compte pour trois coups de poing
const PLANCHES_HACHE := 8
const GRAINES := 2                      # chaque arbre coupé donne deux graines à replanter

const DIRECTIONS := 32                  # précision du contour du tronc (voir assemble.gd)
const PREMIER_ETAGE := 0.2
const ETAGE := 0.1
const PLUS_HAUT_ETAGE := 2.3            # au-dessus, on se contente du rayon moyen

var coups_restants := COUPS
var chute: Chute = null                 # le haut de l'arbre, une fois qu'il tombe
var creux: Array[Vector4] = []          # x, y, z : où ; w : profondeur (repère de l'arbre)

var _pousse := Vector3.ZERO             # l'arbre plie sous le coup, puis revient en oscillant
var _elan := Vector3.ZERO


func _ready() -> void:
	set_process(false)


func espece() -> String:
	return get_meta("espece", "chene")


## Un coup au point donné (dans le monde), dans la direction où va le poing ou la lame. Renvoie les planches gagnées.
func recoit_un_coup(point: Vector3, direction: Vector3, force := 1, planches := PLANCHES_PAR_COUP, son := "coup") -> int:
	if coups_restants <= 0:
		return 0

	# Un séquoia géant ne tombe jamais. À mains nues : quelques éclats d'écorce, et c'est tout (comme dans ARK) ; à la hache, un peu de bois.
	if has_meta("incassable"):
		Effets.eclats(get_parent(), point, -Vector3(direction.x, 0, direction.z).normalized(), espece())
		Sons.joue(self, "coup_%d" % randi_range(1, 5), point, -4.0, randf_range(0.74, 0.82))
		return 3 if force > 1 else 0
	coups_restants = maxi(coups_restants - force, 0)

	var place := surface(to_local(point))
	creuse(place, force)

	var dehors := global_basis * normale(place)
	var ici := to_global(place)
	Effets.eclats(get_parent(), ici, dehors, espece())
	Effets.feuilles_du_houppier(self, 7)
	Sons.joue(self, "%s_%d" % [son, randi_range(1, 4)], ici, -4.0 if son == "hache" else -2.0, randf_range(0.95, 1.05))

	# L'arbre encaisse : il plie dans le sens du coup.
	var plat := Vector3(direction.x, 0, direction.z).normalized()
	_elan += global_basis.inverse() * plat * 1.5
	set_process(true)

	if coups_restants == 0:
		abat(plat)
	return planches


# ---------------------------------------------------------------- le creux
## Ajoute de la profondeur au creux le plus proche, ou en commence un nouveau.
func creuse(place: Vector3, force := 1) -> void:
	var rayon := centre(place.y).w
	var maximum := clampf(rayon * 0.62, 0.040, 0.20)
	var de_plus := maximum / (COUPS * 0.62) * force

	for i in creux.size():
		var c := creux[i]
		var vieux := Vector3(c.x, c.y, c.z)
		if vieux.distance_to(place) < 0.10 + c.w * 0.9 or creux.size() >= 4 and i == le_plus_proche(place):
			var nouveau := vieux.lerp(place, 0.30)
			creux[i] = Vector4(nouveau.x, nouveau.y, nouveau.z, minf(c.w + de_plus, maximum))
			montre_les_creux()
			return
	creux.append(Vector4(place.x, place.y, place.z, minf(de_plus * 1.5, maximum)))
	montre_les_creux()


func le_plus_proche(place: Vector3) -> int:
	var meilleur := 0
	for i in creux.size():
		if Vector3(creux[i].x, creux[i].y, creux[i].z).distance_to(place) < Vector3(creux[meilleur].x, creux[meilleur].y, creux[meilleur].z).distance_to(place):
			meilleur = i
	return meilleur


func montre_les_creux() -> void:
	# Le premier emplacement doit toujours être rempli : le shader s'en sert pour savoir s'il y a quelque chose à faire.
	for n in morceaux("Bois"):
		for i in creux.size():
			n.set_instance_shader_parameter("coup_%d" % (i + 1), creux[i])


# ---------------------------------------------------------------- la forme du tronc
## Milieu du tronc à une hauteur donnée : x, y, z et rayon moyen.
func centre(y: float) -> Vector4:
	var axe: Array = get_meta("axe")
	for i in axe.size() - 1:
		if axe[i + 1][1] >= y and axe[i][1] <= y:
			var f: float = (y - axe[i][1]) / maxf(axe[i + 1][1] - axe[i][1], 0.001)
			return Vector4(lerpf(axe[i][0], axe[i + 1][0], f), y, lerpf(axe[i][2], axe[i + 1][2], f), lerpf(axe[i][3], axe[i + 1][3], f))
	var b: Array = axe[0] if y < axe[0][1] else axe[axe.size() - 1]
	return Vector4(b[0], y, b[2], b[3])


## Rayon exact du tronc dans une direction.
func rayon_vers(y: float, angle: float) -> float:
	var contour: PackedFloat32Array = get_meta("contour")
	var etages := contour.size() / DIRECTIONS
	var e := clampf((y - PREMIER_ETAGE) / ETAGE, 0.0, etages - 1.001)
	var a := fposmod(angle / TAU * DIRECTIONS, DIRECTIONS)
	var e0 := int(e)
	var a0 := int(a)
	var bas := lerpf(contour[e0 * DIRECTIONS + a0], contour[e0 * DIRECTIONS + (a0 + 1) % DIRECTIONS], a - a0)
	var haut := lerpf(contour[(e0 + 1) * DIRECTIONS + a0], contour[(e0 + 1) * DIRECTIONS + (a0 + 1) % DIRECTIONS], a - a0)
	return lerpf(bas, haut, e - e0)


func normale(p: Vector3) -> Vector3:
	var c := centre(p.y)
	return Vector3(p.x - c.x, 0, p.z - c.z).normalized()


## Ramène un point sur l'écorce, à la même hauteur.
func surface(p: Vector3) -> Vector3:
	var y := clampf(p.y, 0.25, 2.2)
	var c := centre(y)
	var n := normale(Vector3(p.x, y, p.z))
	return Vector3(c.x, y, c.z) + n * rayon_vers(y, atan2(n.z, n.x))


## Les modèles de l'arbre dont le nom commence par ce mot : Bois, Feuilles ou Fruits.
func morceaux(debut: String) -> Array[MeshInstance3D]:
	var l: Array[MeshInstance3D] = []
	for n in get_children():
		if n is MeshInstance3D and n.name.begins_with(debut):
			l.append(n)
	return l


# ---------------------------------------------------------------- l'arbre bouge
func _process(delta: float) -> void:
	var pas := minf(delta, 0.02)
	_elan += (-_pousse * 760.0 - _elan * 9.0) * pas       # ressort : environ 4 balancements par seconde
	_pousse += _elan * pas
	if _pousse.length() < 0.0004 and _elan.length() < 0.01:
		_pousse = Vector3.ZERO
		set_process(false)
	plie(_pousse)


func plie(v: Vector3) -> void:
	for n in get_children():
		if n is MeshInstance3D:
			n.set_instance_shader_parameter("pousse", v)


# ---------------------------------------------------------------- la fin
func abat(vers: Vector3) -> void:
	remove_from_group("arbres")
	set_process(false)
	plie(Vector3.ZERO)

	# La cassure se fait à la hauteur du creux le plus profond.
	var pire := creux[0]
	for c in creux:
		if c.w > pire.w:
			pire = c
	chute = Chute.new()
	chute.name = "Chute"
	get_parent().add_child(chute)
	chute.commence(self, clampf(pire.y, 0.45, 1.7), vers)
