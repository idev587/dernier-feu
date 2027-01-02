class_name Sons
## Joue un son à un endroit du monde. Tous viennent de vrais enregistrements (atelier/outils/sons_vrais.py les découpe et règle leur force).
##
## On demande une famille (« hache », « pas_herbe »…) : une prise est choisie au hasard, jamais deux fois la même de suite.
## La bonne force est déjà dans les fichiers : « force » (en décibels) n'est qu'une retouche.

const FAMILLES := {
	"raptor_cri": 4, "raptor_rugit": 3, "raptor_souffle": 3, "raptor_mord": 3, "raptor_meurt": 2, "arc_tend": 2, "arc_lache": 3, "fleche_bois": 3, "fleche_sol": 3, "arbalete": 2, "recharge": 2, "epee_fend": 4, "chair": 4, "piege_claque": 2, "portail": 1,
	"aile": 3, "allume": 2, "arrache": 4, "artifice": 4, "boire": 3, "bulles": 3, "caquete": 5, "carte_ferme": 1, "carte_ouvre": 1, "casse": 3, "chute": 2, "clic": 3, "cloche": 1, "cocorico": 5, "coffre_ferme": 2,
	"coffre_ouvre": 2, "coquille": 2, "corbeau": 2, "cot": 7, "coup": 6, "craque": 3, "cueille": 8, "demonte": 3, "eau": 3, "eboule": 3, "ecrit": 2,
	"entaille": 4, "explosion": 2, "fabrique_bois": 3, "fabrique_cuisine": 3, "fabrique_metal": 3, "fabrique_pierre": 3, "fabrique_rouet": 2,
	"fabrique_tissu": 3, "ferme": 2, "fusee": 3, "geste": 5, "glissade": 2, "grenouille": 3, "grimpe": 3, "hache": 7, "impact": 3, "mache": 3,
	"mange": 5, "meche": 1, "metal": 4, "meuh": 6, "meuh_bas": 3, "meteore": 1, "nage": 4, "niveau": 1, "non": 2, "oeuf": 2, "oiseau": 8, "ouvre": 2, "page": 4, "pas_bois": 6, "pas_eau": 5,
	"pas_feuilles": 8, "pas_herbe": 8, "pas_neige": 8, "pas_pierre": 6, "pas_sable": 6, "pas_terre": 6, "pelle": 3, "pic": 6, "pierre": 6, "pilon": 3, "piou": 5,
	"planche": 5, "plouf": 3, "pop_bois": 4, "pop_doux": 4, "pop_metal": 3, "pop_pierre": 4, "porte_ferme": 3, "porte_ouvre": 3, "pose": 4,
	"pose_douce": 3, "pose_pierre": 3, "retombe": 3, "saut": 3, "sauterelle": 3, "scie": 3, "taureau": 2, "tonnerre": 3, "trait": 4, "veau": 4, "verre": 3, "verse": 2
}
const BOUCLES := ["air_foret", "air_plaine", "air_vent", "air_rafale", "air_nuit", "air_grillons", "air_mer", "air_lac", "air_ruisseau", "air_cascade", "air_pluie", "air_sous_l_eau", "feu"]
const NATURE := &"Nature"               # le vent, les oiseaux, l'eau, la pluie : à part, pour pouvoir en régler la force
const DEHORS := 20000.0                 # le filtre de la nature, grand ouvert
const DEDANS := 1500.0                  # dans une maison, on entend le dehors à travers les murs

static var _fichiers := {}
static var _derniere := {}              # famille → la prise qu'on vient d'entendre
static var _filtre := DEHORS


## Charge tous les sons d'avance, et empêche l'ensemble de saturer quand plusieurs sons forts se suivent.
static func prepare() -> void:
	for f: String in FAMILLES:
		for i in FAMILLES[f]:
			fichier("%s_%d" % [f, i + 1])
	pistes()


## La sortie générale (protégée), et la piste de la nature.
static func pistes() -> void:
	if AudioServer.get_bus_index(NATURE) >= 0:
		return
	AudioServer.lock()                     # le son tourne sur un autre fil : on ne touche pas à ses pistes pendant qu'il les lit
	var limite := AudioEffectHardLimiter.new()
	limite.ceiling_db = -1.0
	limite.pre_gain_db = 4.0
	AudioServer.add_bus_effect(0, limite)
	var sourd := AudioEffectLowPassFilter.new()
	sourd.cutoff_hz = 900.0
	AudioServer.add_bus_effect(0, sourd)
	AudioServer.set_bus_effect_enabled(0, 1, false)
	AudioServer.add_bus()
	var n := AudioServer.bus_count - 1
	AudioServer.set_bus_name(n, NATURE)
	AudioServer.set_bus_send(n, &"Master")
	var murs := AudioEffectLowPassFilter.new()
	murs.cutoff_hz = DEHORS
	murs.db = AudioEffectFilter.FILTER_12DB
	AudioServer.add_bus_effect(n, murs)
	AudioServer.set_bus_effect_enabled(n, 0, false)
	AudioServer.unlock()


## Sous l'eau, tout s'entend de loin et sourd.
static func etouffe(oui: bool) -> void:
	if AudioServer.get_bus_effect_count(0) > 1:
		AudioServer.set_bus_effect_enabled(0, 1, oui)


## 0 : dehors, 1 : dans une maison. Les murs retiennent les aigus de la nature ; nos propres bruits restent clairs.
static func murs(dedans: float) -> void:
	var n := AudioServer.get_bus_index(NATURE)
	var voulu := DEHORS * pow(DEDANS / DEHORS, dedans)
	if n < 0 or absf(voulu - _filtre) < 1.0:
		return
	_filtre = voulu
	AudioServer.set_bus_effect_enabled(n, 0, dedans > 0.01)
	(AudioServer.get_bus_effect(n, 0) as AudioEffectLowPassFilter).cutoff_hz = voulu


static func fichier(nom: String) -> AudioStream:
	if not _fichiers.has(nom):
		_fichiers[nom] = load("res://sons/%s.ogg" % nom)
		if nom in BOUCLES:
			(_fichiers[nom] as AudioStreamOggVorbis).loop = true
	return _fichiers[nom]


## Une prise au hasard dans la famille, jamais celle qu'on vient d'entendre.
static func prise(famille: String) -> AudioStream:
	var n: int = FAMILLES.get(famille, 0)
	if n == 0:
		return fichier(famille)
	var i := randi() % n
	if n > 1 and i == _derniere.get(famille, -1):
		i = (i + 1 + randi() % (n - 1)) % n
	_derniere[famille] = i
	return fichier("%s_%d" % [famille, i + 1])


## force : une retouche, en décibels. hauteur : 1 = normal, plus petit = plus grave. portee : distance (m) où on l'entend encore bien.
static func joue(quelqu_un: Node, nom: String, place: Vector3, force := 0.0, hauteur := 1.0, portee := 12.0, piste := &"Master") -> AudioStreamPlayer3D:
	var s := AudioStreamPlayer3D.new()
	s.stream = prise(nom)
	s.volume_db = force
	s.pitch_scale = hauteur * randf_range(0.965, 1.035)
	s.unit_size = portee
	s.max_db = clampf(force, -24.0, 6.0)         # tout près, jamais plus fort que « force »
	s.attenuation_filter_cutoff_hz = 7000.0      # de loin, l'air mange un peu d'aigu ; de près, rien n'est coupé
	s.attenuation_filter_db = -12.0
	s.panning_strength = 0.8
	s.bus = piste
	s.finished.connect(s.queue_free)
	quelqu_un.get_viewport().add_child(s)
	s.global_position = place
	s.play()
	return s


## Un son qui n'est nulle part en particulier (dans nos oreilles).
static func joue_ici(quelqu_un: Node, nom: String, force := 0.0, hauteur := 1.0) -> void:
	var s := AudioStreamPlayer.new()
	s.stream = prise(nom)
	s.volume_db = force
	s.pitch_scale = hauteur * randf_range(0.97, 1.03)
	s.finished.connect(s.queue_free)
	quelqu_un.get_viewport().add_child(s)
	s.play()
