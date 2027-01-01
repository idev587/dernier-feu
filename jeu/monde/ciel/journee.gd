class_name Journee
extends Node
## L'heure qu'il est, et le temps qu'il fait. Règle le soleil, la lune, la brume et la lumière de tout le monde.
##
## Le jour dure 21 minutes et la nuit 8. Le soleil et la lune partagent la même lumière : elle change de place
## quand elle est éteinte, au crépuscule. Les shaders lisent « jour », « pluie », « soleil_vrai », « lune » et « vers_soleil ».

const LEVER := 6.0
const COUCHER := 20.0
const DUREE_JOUR := 21.0 * 60.0
const DUREE_NUIT := 8.0 * 60.0
const DEPART := 9.0                     # l'heure d'une nouvelle partie

const CUIT := Vector2(-0.829, 0.559)    # vers où était le soleil quand les ombres du relief ont été calculées

signal changement(nuit: bool)

static var heure := DEPART
static var jours := 1                   # le numéro du jour
static var gris := 0.0                  # le ciel couvert : 0 à 1
static var pluie := 0.0                 # la pluie qui tombe : 0 à 1
static var mouille := 0.0               # le sol mouillé, qui sèche doucement
static var arrete := false              # pour les essais et les photos : l'heure ne bouge plus

var exposition := 1.0
var ambiante := 1.0
var eclair := 0.0                       # la lumière d'un éclair, qui retombe aussitôt

var _monde: Node3D
var _reglages: Environment
var _ciel: ShaderMaterial
var _lumieres := {}                     # nom → [lumière, force de base]
var _dernier := {}
var _reveil := 0.0
var _pas := 0.0
var _nuit := false


func installe(monde: Node3D) -> void:
	name = "Journee"
	_monde = monde
	_reglages = monde.get_node("Ciel").environment
	_ciel = _reglages.sky.sky_material
	for nom: String in ["Soleil", "SoleilDesBras", "RenvoiDeLHerbe", "ClarteDuCiel"]:
		var l: DirectionalLight3D = monde.get_node(nom)
		_lumieres[nom] = [l, l.light_energy, l.light_color]
	_nuit = nuit()
	regle(true)


func _process(delta: float) -> void:
	if not arrete:
		avance(delta)
	eclair = move_toward(eclair, 0.0, delta * 3.2)
	_pas -= delta
	_reveil -= delta
	if _pas <= 0.0 or eclair > 0.0:
		_pas = 0.4                          # les ombres avancent par tout petits pas : elles ne tremblent pas
		regle()
	else:
		annonce()
	if nuit() != _nuit:
		_nuit = nuit()
		changement.emit(_nuit)


static func avance(secondes: float) -> void:
	var avant := heure
	heure += secondes * ((COUCHER - LEVER) / DUREE_JOUR if heure >= LEVER and heure < COUCHER else (24.0 - COUCHER + LEVER) / DUREE_NUIT)
	if heure >= 24.0:
		heure -= 24.0
	if avant < LEVER and heure >= LEVER:
		jours += 1


## Combien de secondes de jeu d'ici cette heure-là.
static func secondes_jusqu_a(h: float) -> float:
	var total := 0.0
	var ici := heure
	while absf(ici - h) > 0.02 and total < 5000.0:
		total += 1.0
		ici += (COUCHER - LEVER) / DUREE_JOUR if ici >= LEVER and ici < COUCHER else (24.0 - COUCHER + LEVER) / DUREE_NUIT
		if ici >= 24.0:
			ici -= 24.0
	return total


static func nuit(h := heure) -> bool:
	return h < LEVER - 0.2 or h > COUCHER + 0.2


static func l_heure() -> String:
	return "%d h %02d" % [int(heure), int(fmod(heure, 1.0) * 6.0) * 10]


## La brume du petit matin, qui se lève vers dix heures.
static func brume_du_matin(h := heure) -> float:
	return smoothstep(5.0, 6.6, h) * (1.0 - smoothstep(7.8, 10.4, h))


## Hauteur du soleil dans le ciel, en degrés (négative la nuit).
static func hauteur_du_soleil(h: float) -> float:
	if h >= LEVER and h < COUCHER:
		return 44.0 * pow(sin(PI * (h - LEVER) / (COUCHER - LEVER)), 0.8)
	var x := (h - COUCHER if h >= COUCHER else h + 24.0 - COUCHER) / (24.0 - COUCHER + LEVER)
	return -26.0 * pow(sin(PI * x), 0.8)


static func direction(haut: float, tour: float) -> Vector3:
	return Basis.from_euler(Vector3(-deg_to_rad(haut), deg_to_rad(tour), 0)) * Vector3.BACK


## Tout ce que la lumière doit être à cette heure, sous ce ciel.
static func lumieres(h := heure, couvert := gris) -> Dictionary:
	var e := hauteur_du_soleil(h)
	var tour := lerpf(20.0, -100.0, (h - LEVER) / (COUCHER - LEVER)) if h >= LEVER and h < COUCHER else 200.0
	if tour > 180.0:                        # sous l'horizon, il fait le tour par derrière
		var x := (h - COUCHER if h >= COUCHER else h + 24.0 - COUCHER) / (24.0 - COUCHER + LEVER)
		tour = lerpf(-100.0, -340.0, x)
	var soleil := direction(e, tour)
	var xl := clampf((h - 18.5 if h >= 12.0 else h + 5.5) / 13.0, 0.0, 1.0)
	var lune := direction(lerpf(-8.0, 46.0, pow(sin(PI * xl), 0.7)), lerpf(16.0, -96.0, xl))

	var jour := smoothstep(-8.0, 9.0, e)
	var soir := smoothstep(-11.0, -2.0, e) * (1.0 - smoothstep(3.0, 15.0, e))
	var clair_de_lune := smoothstep(-5.0, -11.0, e) * (1.0 - 0.75 * couvert)
	var plein := smoothstep(-1.0, 13.0, e)

	var d := {"soleil": soleil, "lune": lune, "jour": jour, "soir": soir * (1.0 - 0.7 * couvert), "etoiles": smoothstep(-5.0, -12.0, e), "gris": couvert}
	if e > -3.0:
		var or_ := Color(1.0, 0.44, 0.15).lerp(Color(1.0, 0.70, 0.42), smoothstep(0.0, 9.0, e)).lerp(Color(1.0, 0.915, 0.79), smoothstep(6.0, 26.0, e))
		d.astre = direction(maxf(e, 3.0), tour)
		d.couleur = or_.lerp(Color(0.90, 0.94, 1.0), couvert * 0.8)
		d.force = plein * (1.0 - 0.88 * couvert)
	else:
		d.astre = lune
		d.couleur = Color(0.60, 0.74, 1.0)
		d.force = 0.21 * clair_de_lune
	var nuit_ := 1.0 - jour
	d.exposition = lerpf(1.0, 1.75, nuit_) * lerpf(1.0, 1.34, couvert * jour) * (1.0 + 0.12 * soir)
	d.ambiante = (lerpf(0.30, 1.0, jour) + soir * 0.62) * lerpf(1.0, 1.5, couvert * jour)
	d.ambiante_couleur = Color(0.60, 0.62, 0.50).lerp(Color(0.52, 0.42, 0.50), soir).lerp(Color(0.22, 0.32, 0.58), nuit_ * (1.0 - soir)).lerp(Color(0.52, 0.58, 0.62), couvert * jour * 0.7)
	var brume := Color(0.022, 0.036, 0.074).lerp(Color(0.47, 0.58, 0.76), jour)
	brume = brume.lerp(Color(0.74, 0.44, 0.32), soir * 0.62)
	d.brume = brume.lerp(Color(0.40, 0.45, 0.50) * maxf(jour, 0.07), couvert * 0.85)
	d.appoint = lerpf(0.10, 1.0, jour) * lerpf(1.0, 0.8, couvert)
	var direct := Vector3(0.030, 0.040, 0.066).lerp(Vector3(1.0, 0.955, 0.885), jour)
	d.nuage_direct = direct.lerp(Vector3(1.05, 0.47, 0.22), soir * 0.85) * (1.0 - 0.62 * couvert)
	var fond := Vector3(0.020, 0.024, 0.034).lerp(Vector3.ONE, jour)
	d.nuage_fond = fond.lerp(Vector3(0.62, 0.44, 0.50), soir * 0.7) * (1.0 - 0.45 * couvert)
	return d


# Les fumées, la poussière et les embruns n'ont pas d'ombre ni de lumière : sans ça, ils brilleraient en pleine nuit.
static var _mates := []                 # [matière, sa couleur en plein jour]
static var _mate := -1.0

static func suit(m: StandardMaterial3D) -> void:
	_mates.append([m, m.albedo_color])
	_mate = -1.0


func regle_les_fumees(d: Dictionary) -> void:
	var clair := lerpf(0.045, 1.0, d.jour) * lerpf(1.0, 0.62, d.gris)
	if absf(clair - _mate) < 0.008:
		return
	_mate = clair
	for l: Array in _mates:
		var c: Color = l[1]
		var teinte := Color(0.80, 0.90, 1.15).lerp(Color.WHITE, d.jour)
		l[0].albedo_color = Color(c.r * clair * teinte.r, c.g * clair * teinte.g, c.b * clair * teinte.b, c.a)


func regle(tout := false) -> void:
	var d := lumieres()
	regle_les_fumees(d)
	_dernier = d
	exposition = d.exposition
	ambiante = d.ambiante * (1.0 + eclair * 2.5)
	var astre: Vector3 = d.astre
	for nom: String in ["Soleil", "SoleilDesBras"]:
		var l: DirectionalLight3D = _lumieres[nom][0]
		l.global_basis = Basis.looking_at(-astre, Vector3.UP)
		l.light_color = d.couleur
		l.light_energy = _lumieres[nom][1] * d.force
		l.visible = d.force > 0.002
		l.light_specular = lerpf(0.40, 1.0, d.jour)          # la lune se reflète sans éblouir
	for nom: String in ["RenvoiDeLHerbe", "ClarteDuCiel"]:
		var l: DirectionalLight3D = _lumieres[nom][0]
		l.light_energy = _lumieres[nom][1] * d.appoint * (1.0 + eclair * 5.0)
		l.light_color = _lumieres[nom][2].lerp(Color(0.55, 0.70, 1.0), (1.0 - d.jour) * 0.8)
	_reglages.ambient_light_color = d.ambiante_couleur
	_reglages.fog_light_color = d.brume * (1.0 + eclair * 1.5)
	_reglages.fog_density = lerpf(0.00050, 0.0021, pluie) if pluie > 0.0 else 0.00050
	_reglages.volumetric_fog_albedo = Color(0.66, 0.79, 1.0).lerp(Color(1.0, 0.80, 0.62), d.soir * 0.7)
	_reglages.volumetric_fog_ambient_inject = 0.25 * maxf(d.jour, 0.05)
	annonce()
	RenderingServer.global_shader_parameter_set("soleil_vrai", d.soleil)
	RenderingServer.global_shader_parameter_set("lune", d.lune)
	RenderingServer.global_shader_parameter_set("vers_soleil", astre)
	# les reflets du ciel sur les choses se refont de temps en temps, plus souvent quand la lumière change vite
	if tout or _reveil <= 0.0:
		var bouge: bool = d.soir > 0.02 or (gris > 0.02 and gris < 0.98)
		_reveil = 3.0 if bouge else 20.0
		_ciel.set_shader_parameter("reveil", randf())
		Fluidite.fait("reflets")


func annonce() -> void:
	var d := _dernier
	RenderingServer.global_shader_parameter_set("jour", Vector4(d.jour, d.soir, d.etoiles, d.gris))
	var cuit := smoothstep(0.30, 0.88, Vector2(d.astre.x, d.astre.z).normalized().dot(CUIT)) if d.jour > 0.02 else 0.0
	RenderingServer.global_shader_parameter_set("pluie", Vector4(pluie, mouille, eclair, cuit))


## Après un grand saut dans le temps : les nuages et la lumière d'un coup.
func saute() -> void:
	Nuages.installe(get_tree()).refais()
	regle(true)
