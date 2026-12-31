class_name Sons
## Joue un son à un endroit du monde. Les fichiers sont dans sons/ (mélangés par atelier/outils/sons.py).


const NOMS := ["coup_1", "coup_2", "coup_3", "coup_4", "coup_5", "craque", "chute", "impact", "geste_1", "geste_2", "geste_3", "planche_1", "planche_2", "planche_3",
	"cueille_1", "cueille_2", "cueille_3", "pierre_1", "pierre_2", "pioche_1", "pioche_2", "pioche_3", "eboule", "eau", "boire", "mange_1", "mange_2",
	"pose_1", "pose_2", "demonte", "porte", "feu", "fabrique", "fini", "casse", "clic", "non", "ouvre", "pluie", "tonnerre_1", "tonnerre_2",
	"hache_1", "hache_2", "hache_3", "hache_4", "pic_1", "pic_2", "pic_3", "pic_4", "pop_bois_1", "pop_bois_2", "pop_bois_3", "pop_pierre_1", "pop_pierre_2", "pop_pierre_3", "pop_doux_1", "pop_doux_2", "pop_doux_3",
	"note", "trouvaille", "niveau", "schema", "explosion", "meteore", "pilon", "plouf", "bulles", "meche", "coquille"]

static var _fichiers := {}


## Charge tous les sons d'avance, et empêche l'ensemble de saturer quand plusieurs sons forts se suivent.
static func prepare() -> void:
	for nom: String in NOMS:
		fichier(nom)
	if AudioServer.get_bus_effect_count(0) == 0:
		var limite := AudioEffectHardLimiter.new()
		limite.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, limite)
		var sourd := AudioEffectLowPassFilter.new()
		sourd.cutoff_hz = 620.0
		sourd.resonance = 0.4
		AudioServer.add_bus_effect(0, sourd)
		AudioServer.set_bus_effect_enabled(0, 1, false)


## Sous l'eau, tout s'entend de loin et sourd.
static func etouffe(oui: bool) -> void:
	if AudioServer.get_bus_effect_count(0) > 1:
		AudioServer.set_bus_effect_enabled(0, 1, oui)


static func fichier(nom: String) -> AudioStream:
	if not _fichiers.has(nom):
		_fichiers[nom] = load("res://sons/%s.ogg" % nom)
	return _fichiers[nom]


## force : en décibels. hauteur : 1 = normal, plus petit = plus grave. portee : distance (m) où on l'entend encore bien.
static func joue(quelqu_un: Node, nom: String, place: Vector3, force := 0.0, hauteur := 1.0, portee := 12.0) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = fichier(nom)
	s.volume_db = force
	s.pitch_scale = hauteur
	s.unit_size = portee
	s.max_db = clampf(force, -24.0, 6.0)         # tout près, jamais plus fort que « force »
	s.attenuation_filter_cutoff_hz = 9000.0
	s.finished.connect(s.queue_free)
	quelqu_un.get_viewport().add_child(s)
	s.global_position = place
	s.play()


## Un son qui n'est nulle part en particulier (dans nos oreilles).
static func joue_ici(quelqu_un: Node, nom: String, force := 0.0, hauteur := 1.0) -> void:
	var s := AudioStreamPlayer.new()
	s.stream = fichier(nom)
	s.volume_db = force
	s.pitch_scale = hauteur
	s.finished.connect(s.queue_free)
	quelqu_un.get_viewport().add_child(s)
	s.play()
