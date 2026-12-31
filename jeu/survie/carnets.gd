class_name Carnets
extends Node3D
## L'histoire de l'île, en douze carnets laissés dans les grands endroits. Le dernier mène au feu du volcan.

const TEXTES := [
	["depart", "Jour 1", "La mer m'a laissé ici. Pas un bruit, pas un bateau.\nLa rivière est bonne à boire. C'est déjà ça."],
	["lac", "Jour 9", "J'ai bâti près du lac.\nLa nuit, une lueur rouge danse en haut du volcan. Quelqu'un entretient un feu là-haut."],
	["cascade", "Jour 16", "Derrière le bruit de l'eau, j'ai trouvé un carnet plus vieux que le mien.\nIl parle de sept gardiens. Un feu chacun."],
	["plaines", "Jour 23", "Les gardiens allumaient leur feu chaque soir, pour les bateaux.\nUn par un, ils sont partis. Un par un, les feux se sont éteints."],
	["marais", "Jour 31", "Le marais m'a pris une botte, et presque la jambe.\nLe premier foyer était ici. Il n'en reste que des pierres froides."],
	["jungle_est", "Jour 40", "Il pleut depuis quatre jours.\nUn feu sans toit ne tient pas. Voilà comment le deuxième est mort."],
	["sequoias", "Jour 52", "Ces arbres étaient là bien avant les gardiens.\nJ'ai dormi contre le plus gros. Je n'ai plus peur de la nuit."],
	["pic_rouge", "Jour 66", "La roche rouge est pleine de fer.\nLes gardiens en faisaient leurs outils. J'ai retrouvé leur four, écroulé."],
	["pic_blanc", "Jour 80", "Là-haut, le froid mord.\nLe cinquième gardien a tenu trente hivers ici, tout seul."],
	["roux", "Jour 97", "Ici, les feuilles tombent sans jamais finir.\nCette nuit, j'ai vu la lueur du volcan faiblir."],
	["jungle_ouest", "Jour 110", "Je suis monté hier. Le dernier gardien était très vieux.\nIl m'a montré comment garder la flamme. « Elle n'est pas pour nous. Elle est pour celui qui cherche. »"],
	["cratere", "Jour 3 652", "C'est moi, le vieux, maintenant. Mes mains ne portent plus le bois.\nLe dernier feu s'éteint ce soir. Si tu lis ceci : apporte 200 planches et 20 lingots au grand brasier. Rallume-le."],
]

var partie: Partie
var lus := {}
var tous: Array[Carnet] = []

var _page: Control
var _depuis := 0.0


func _ready() -> void:
	name = "Carnets"
	for i in TEXTES.size():
		var l: Array = Exploration.LIEUX[TEXTES[i][0]]
		var c := Carnet.new()
		c.numero = i
		c.position = Vector3(-222.7, Carte.hauteur(-222.7, 698.3), 698.3) if TEXTES[i][0] == "cratere" else place_autour(l[1], l[2], 6.0 if TEXTES[i][0] == "depart" else 0.0, minf(l[3] * 0.8, 95.0), i)
		c.rotation.y = i * 1.7
		tous.append(c)
		add_child(c)


## Un endroit plat, au sec, dégagé, le plus près possible d'un sentier. Toujours le même.
func place_autour(x: float, z: float, de: float, jusqu_a: float, graine: int) -> Vector3:
	var h := RandomNumberGenerator.new()
	h.seed = 900 + graine
	var bon := Vector3(x, Carte.hauteur(x, z), z)
	var note := -INF
	for k in 260:
		var a := h.randf() * TAU
		var d := lerpf(de, jusqu_a, sqrt(h.randf()))
		var p := Vector3(x + cos(a) * d, 0, z + sin(a) * d)
		p.y = Carte.hauteur(p.x, p.z)
		if p.y < 0.8 or Carte.eau(p.x, p.z) > p.y - 0.25 or Carte.sous_les_arbres(p.x, p.z) > 0.75:
			continue
		var n := Carte.normale(p.x, p.z).y
		var v := n * 12.0 - d / jusqu_a * 0.8 + smoothstep(0.02, 0.4, Carte.lieu(p.x, p.z, 3)) * 0.9 - Carte.lieu(p.x, p.z, 3) * 0.5
		if partie.vegetation.arbre_pres(p, 2.6) != null or not partie.vegetation.scans.autour(p, 3.0).is_empty():
			v -= 6.0
		if n < 0.90:
			v -= 5.0
		if partie.monde.volcan and Vector2(p.x - partie.monde.volcan.centre.x, p.z - partie.monde.volcan.centre.z).length() < partie.monde.volcan.rayon + 14.0:
			continue
		if v > note:
			note = v
			bon = p
	return bon


func lis(i: int) -> void:
	if is_instance_valid(_page) and _depuis > 0.4:           # E encore : on referme
		ferme()
		partie.recolte._repete = 0.5
		return
	if not lus.has(i):
		lus[i] = true
		partie.a_fait("carnet")
	montre(i)


## La page s'affiche par-dessus le jeu ; elle se ferme toute seule quand on s'éloigne, ou avec E.
func montre(i: int) -> void:
	ferme()
	var t: Array = TEXTES[i]
	var p := PanelContainer.new()
	var s := Style.boite(Color(0.80, 0.70, 0.52, 0.97), 6)
	s.content_margin_left = 54
	s.content_margin_right = 54
	s.content_margin_top = 38
	s.content_margin_bottom = 40
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 24
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.offset_top = -40
	p.rotation_degrees = -0.6
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	v.add_child(Style.texte(t[1], 34, Color(0.28, 0.13, 0.06)))
	var l := Style.texte(t[2], 26, Color(0.17, 0.11, 0.07))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 640
	v.add_child(l)
	var bas := Style.texte("Carnet %d sur %d   ·   %d lus" % [i + 1, TEXTES.size(), lus.size()], 18, Color(0.17, 0.11, 0.07, 0.60))
	v.add_child(bas)
	partie.tableau.add_child(p)
	Touches.laisse_passer(p)
	p.modulate.a = 0.0
	p.create_tween().tween_property(p, "modulate:a", 1.0, 0.25)
	_page = p
	_depuis = 0.0
	Sons.joue_ici(self, "cueille_2", -14.0, 0.75)


func ferme() -> void:
	if is_instance_valid(_page):
		_page.queue_free()
	_page = null


func _process(delta: float) -> void:
	if _page == null:
		return
	_depuis += delta
	var loin := true
	for c in tous:
		if c.global_position.distance_to(partie.joueur.global_position) < 5.0:
			loin = false
	if loin or not partie.vie.vivant or _depuis > 0.4 and Input.is_action_just_pressed("annuler"):
		ferme()
		partie.recolte._repete = 0.5
