class_name Gisement
extends StaticBody3D
## Un rocher traversé de fer, dans les montagnes. À la pioche, il donne du minerai, puis il revient plus tard.

const SOLIDITE := 8
const RETOUR := 18.0 * 60.0

var reste := SOLIDITE
var retour := 0.0                       # à quelle heure de jeu il revient
var numero := 0
var taille := 1.0
var etoile := false                     # une météorite : du métal d'étoile, et elle ne revient pas
var solide := SOLIDITE

var _modele: MeshInstance3D
var _forme: CollisionShape3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_modele = Modeles.pose(self, "meteorite" if etoile else "gisement")
	_modele.visibility_range_end = 400.0 if etoile else 330.0
	_forme = CollisionShape3D.new()
	_forme.shape = Gisements.forme_solide("meteorite" if etoile else "gisement")
	_forme.scale = Vector3.ONE * taille
	add_child(_forme)
	montre()


func montre() -> void:
	visible = reste > 0
	_forme.disabled = reste <= 0
	# il rapetisse un peu à chaque coup
	_modele.scale = Vector3.ONE * taille * lerpf(0.72, 1.0, float(reste) / solide)


func recoit(force: int) -> void:
	reste = maxi(reste - force, 0)
	if reste <= 0:
		retour = INF if etoile else Partie.temps + RETOUR
	montre()
