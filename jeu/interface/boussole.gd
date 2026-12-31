class_name Boussole
extends Control
## En haut de l'écran : où sont le nord, sa maison et le sac qu'on a laissé en mourant, avec la distance.

const LONG := 560.0
const VUE := deg_to_rad(110.0)          # l'angle que couvre toute la bande
const CARDINAUX := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SO", 270: "O", 315: "NO"}

var partie: Partie

var _signes := {}
var _montre := INF


func _ready() -> void:
	for nom: String in ["maison", "sac", "repere"]:
		_signes[nom] = load("res://interface/signes/%s.svg" % nom)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(LONG, 84)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_left = -LONG / 2.0
	offset_right = LONG / 2.0
	offset_top = 14
	offset_bottom = 98


func _process(_delta: float) -> void:
	# On ne redessine que si on a tourné ou marché.
	var p := partie.joueur.global_position
	var ici := partie.joueur.orientation * 100.0 + p.x * 0.31 + p.z * 0.17 + partie.batiments.libres.size() + partie.batiments.groupes.size() * 7.0 + int(Journee.heure * 6.0) * 3.0 + (0.0 if partie.exploration.repere == Vector3.INF else partie.exploration.repere.x)
	if absf(ici - _montre) > 0.08:
		_montre = ici
		queue_redraw()


## Où tombe cette direction sur la bande (en pixels depuis le milieu), ou INF si c'est derrière nous.
func place_de(angle: float) -> float:
	var ecart := wrapf(angle - cap(), -PI, PI)
	return ecart / VUE * LONG if absf(ecart) < VUE / 2.0 else INF


## Vers où on regarde : 0 au nord, positif vers l'est.
func cap() -> float:
	return -partie.joueur.orientation


func _draw() -> void:
	var police := get_theme_default_font()
	var milieu := LONG / 2.0
	# un voile sombre qui s'efface vers les bouts : on lit même devant un nuage
	var clair := Color(0.02, 0.025, 0.03, 0.0)
	var sombre := Color(0.02, 0.025, 0.03, 0.50)
	for q: Array in [[0.0, milieu, clair, sombre], [milieu, LONG, sombre, clair]]:
		draw_polygon(PackedVector2Array([Vector2(q[0], 0), Vector2(q[1], 0), Vector2(q[1], 42), Vector2(q[0], 42)]), PackedColorArray([q[2], q[3], q[3], q[2]]))
	draw_colored_polygon(PackedVector2Array([Vector2(milieu - 7, 0), Vector2(milieu + 7, 0), Vector2(milieu, 8)]), Color(1.0, 0.80, 0.42))

	for degres in range(0, 360, 15):
		var x := place_de(deg_to_rad(degres))
		if x == INF:
			continue
		var a := doux(x)
		if CARDINAUX.has(degres):
			var grand: bool = degres % 90 == 0
			ecrit(police, CARDINAUX[degres], Vector2(milieu + x, 34), 28 if grand else 19, Color(1, 1, 1, (1.0 if grand else 0.75) * a))
		else:
			draw_line(Vector2(milieu + x, 17), Vector2(milieu + x, 31), Color(0, 0, 0, 0.35 * a), 5.0)
			draw_line(Vector2(milieu + x, 18), Vector2(milieu + x, 30), Color(1, 1, 1, 0.70 * a), 2.5)

	ecrit(police, Journee.l_heure(), Vector2(LONG + 62, 33), 19, Color(1, 1, 1, 0.80))

	var places: Array[Vector2] = []
	for r: Array in partie.reperes():
		var vers: Vector3 = r[1] - partie.joueur.global_position
		var loin := Vector2(vers.x, vers.z).length()
		if loin < 9.0:
			continue
		var ecart := wrapf(atan2(vers.x, -vers.z) - cap(), -PI, PI)
		var x := clampf(ecart / VUE * LONG, -milieu + 14.0, milieu - 14.0)          # derrière nous : il reste au bord, du bon côté
		var y := 0.0
		while places.any(func(q: Vector2) -> bool: return absf(q.x - x) < 52.0 and q.y == y):      # deux signes au même endroit : l'un sous l'autre
			y += 52.0
		places.append(Vector2(x, y))
		var couleur: Color = r[2]
		if not _signes.has(r[0]):
			_signes[r[0]] = load("res://interface/signes/%s.svg" % r[0])
		draw_texture_rect(_signes[r[0]], Rect2(milieu + x - 15, 43 + y, 30, 30), false, Color(0, 0, 0, 0.55))
		draw_texture_rect(_signes[r[0]], Rect2(milieu + x - 13, 45 + y, 26, 26), false, couleur)
		ecrit(police, "%d m" % roundi(loin), Vector2(milieu + x, 91 + y), 19, Color(1, 1, 1, 0.95))


## La bande s'efface vers ses bouts.
func doux(x: float) -> float:
	return 1.0 - smoothstep(LONG * 0.34, LONG * 0.5, absf(x))


func ecrit(police: Font, mot: String, ou: Vector2, taille: int, couleur: Color) -> void:
	var large := police.get_string_size(mot, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	ou.x -= large / 2.0
	draw_string_outline(police, ou, mot, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, 5, Color(0, 0, 0, 0.55 * couleur.a))
	draw_string(police, ou, mot, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)
