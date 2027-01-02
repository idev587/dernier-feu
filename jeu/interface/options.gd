class_name Options
## Les réglages du joueur (Échap → Réglages). Gardés dans user://options.cfg.

const FICHIER := "user://options.cfg"

static var souris := 1.0                # vitesse de la souris
static var champ := 70.0                # largeur de la vue, en degrés
static var volume := 1.0
static var nature := 1.0                # le vent, les oiseaux, l'eau, la pluie
static var qualite := -1                # -1 : le jeu s'adapte tout seul ; 0 (la plus belle) à 3 (la plus légère)
static var secousses := true
static var dangers := true              # les raptors nous attaquent
static var compteur := false            # images par seconde à l'écran

static var _lu := false


static func lis() -> void:
	if _lu:
		return
	_lu = true
	var c := ConfigFile.new()
	if c.load(FICHIER) == OK:
		souris = c.get_value("jeu", "souris", souris)
		champ = c.get_value("jeu", "champ", champ)
		volume = c.get_value("jeu", "volume", volume)
		nature = c.get_value("jeu", "nature", nature)
		qualite = c.get_value("jeu", "qualite", qualite)
		secousses = c.get_value("jeu", "secousses", secousses)
		compteur = c.get_value("jeu", "compteur", compteur)
		dangers = c.get_value("jeu", "dangers", dangers)
	applique()


static func garde() -> void:
	var c := ConfigFile.new()
	for q: Array in [["souris", souris], ["champ", champ], ["volume", volume], ["nature", nature], ["qualite", qualite], ["secousses", secousses], ["compteur", compteur], ["dangers", dangers]]:
		c.set_value("jeu", q[0], q[1])
	c.save(FICHIER)
	applique()


static func applique() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
	Sons.pistes()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(Sons.NATURE), linear_to_db(maxf(nature, 0.0001)))
