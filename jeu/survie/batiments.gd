class_name Batiments
extends Node3D
## Tout ce que le joueur a construit, et les règles de la construction : où une pièce peut aller, ce qui la tient.
##
## Une maison est une grille de cases de 3 m, posée dans le sens de la première fondation.
## Une place dans la grille s'écrit [sorte, i, j, étage, côté] :
##   "sol"  une fondation ou un étage · "mur" le bord d'une case (côté 0 : vers +x, côté 1 : vers +z)
##   "porte" · "toit" · "escalier" · "perron" (côté 0 à 3 : quel bord de la fondation)

const L := Pieces.L
const PORTEE := 8.0                     # jusqu'où on peut construire
const PIEUX := 3.2                      # hauteur maximale sous une fondation

## Une maison : sa grille et ce qui l'occupe.
class Groupe:
	var base: Transform3D
	var cases := {}                     # place dans la grille → Piece

	func centre(i: int, j: int, etage: int) -> Vector3:
		return base * Vector3(i * L, etage * L, j * L)

	func a(cle: Array) -> bool:
		return cases.has(cle)

## Une place possible pour la pièce qu'on tient.
class Choix:
	var groupe: Groupe = null           # vide : une nouvelle maison, ou un objet libre
	var cle: Array = []
	var place: Transform3D
	var mirroir := false
	var refus := ""                     # vide : on peut la poser là

var groupes: Array[Groupe] = []
var libres: Array[Piece] = []
var partie: Partie


func toutes() -> Array[Piece]:
	var l: Array[Piece] = libres.duplicate()
	for g in groupes:
		for p: Piece in g.cases.values():
			l.append(p)
	return l


func pieces_autour(place: Vector3, rayon: float) -> Array[Piece]:
	var l: Array[Piece] = []
	for p in libres:
		if p.global_position.distance_to(place) < rayon:
			l.append(p)
	return l


## A-t-on un toit ou un plancher au-dessus de la tête ?
func a_l_abri(yeux: Vector3) -> bool:
	return au_dessus(yeux) != null


## La pièce juste au-dessus de cet endroit : un toit, un étage...
func au_dessus(yeux: Vector3) -> Piece:
	if groupes.is_empty():
		return null
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(yeux, yeux + Vector3.UP * 7.0, 1))
	return r.collider as Piece if not r.is_empty() else null


# ---------------------------------------------------------------- les bords d'une case
## Les 4 bords d'une case : vers +z, +x, -z, -x. Rend la place du mur dans la grille.
static func bord(i: int, j: int, etage: int, cote: int) -> Array:
	match cote:
		0: return ["mur", i, j, etage, 1]
		1: return ["mur", i, j, etage, 0]
		2: return ["mur", i, j - 1, etage, 1]
	return ["mur", i - 1, j, etage, 0]


## Les deux cases de part et d'autre d'un mur.
static func cases_du_bord(cle: Array) -> Array:
	return [Vector2i(cle[1], cle[2]), Vector2i(cle[1] + (1 if cle[4] == 0 else 0), cle[2] + (1 if cle[4] == 1 else 0))]


static func voisine(i: int, j: int, cote: int) -> Vector2i:
	return Vector2i(i, j) + [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)][cote]


## La place d'un mur dans le monde. dehors : de quel côté est la façade (vrai : vers +x ou +z).
func place_du_bord(g: Groupe, cle: Array, dehors: bool) -> Transform3D:
	var angle := (PI / 2.0 if cle[4] == 0 else 0.0) + (0.0 if dehors else PI)
	var milieu := Vector3(cle[1] * L + (L / 2.0 if cle[4] == 0 else 0.0), cle[3] * L, cle[2] * L + (L / 2.0 if cle[4] == 1 else 0.0))
	return g.base * Transform3D(Basis(Vector3.UP, angle), milieu)


## La façade regarde du côté où il n'y a pas de plancher.
func dehors(g: Groupe, cle: Array) -> bool:
	var c := cases_du_bord(cle)
	for e in range(cle[3], -1, -1):
		var ici := g.a(["sol", c[0].x, c[0].y, e, 0])
		var la := g.a(["sol", c[1].x, c[1].y, e, 0])
		if ici != la:
			return ici
	return true


# ---------------------------------------------------------------- ce qui tient quoi
func est_un_mur(g: Groupe, cle: Array) -> bool:
	return g.a(cle) and Pieces.genre(g.cases[cle].quoi) == Pieces.Genre.MUR


func murs_dessous(g: Groupe, i: int, j: int, etage: int) -> int:
	var n := 0
	for c in 4:
		if est_un_mur(g, bord(i, j, etage - 1, c)):
			n += 1
	return n


## Cette pièce tiendrait-elle ici ?
func tient(g: Groupe, cle: Array, genre: Pieces.Genre) -> bool:
	var i: int = cle[1]
	var j: int = cle[2]
	var k: int = cle[3]
	match genre:
		Pieces.Genre.FONDATION:
			return true
		Pieces.Genre.MUR, Pieces.Genre.BARRIERE:
			var c := cases_du_bord(cle)
			return g.a(["sol", c[0].x, c[0].y, k, 0]) or g.a(["sol", c[1].x, c[1].y, k, 0]) or genre == Pieces.Genre.MUR and k > 0 and est_un_mur(g, ["mur", i, j, k - 1, cle[4]])
		Pieces.Genre.PIGNON:
			return k > 0 and est_un_mur(g, ["mur", i, j, k - 1, cle[4]])
		Pieces.Genre.PLANCHER, Pieces.Genre.TOIT:
			if murs_dessous(g, i, j, k) > 0:
				return true
			# Sans mur dessous, il peut s'appuyer sur un voisin qui, lui, en a un.
			for c in 4:
				var v := voisine(i, j, c)
				if (g.a(["sol", v.x, v.y, k, 0]) or g.a(["toit", v.x, v.y, k, 0])) and murs_dessous(g, v.x, v.y, k) > 0:
					return true
			return false
		Pieces.Genre.PORTE:
			var mur: Array = ["mur", i, j, k, cle[4]]
			return g.a(mur) and g.cases[mur].quoi.begins_with("mur_porte")
		Pieces.Genre.ESCALIER:
			return g.a(["sol", i, j, k, 0])
		Pieces.Genre.PERRON:
			return g.a(["sol", i, j, 0, 0])
	return true


# ---------------------------------------------------------------- trouver la place qu'on regarde
## Cherche la meilleure place pour cette pièce. tours : combien de fois on a appuyé sur R.
func cherche(quoi: String, yeux: Vector3, sens: Vector3, tours: int, lacet: float) -> Choix:
	if Pieces.est_libre(quoi):
		return place_libre(quoi, yeux, sens, tours, lacet)
	var genre := Pieces.genre(quoi)
	var vu := regarde(yeux, sens)
	# Rien derrière ce qu'on regarde : sinon le fantôme se cacherait à l'intérieur de la maison.
	var derriere := 0.7 if genre in [Pieces.Genre.MUR, Pieces.Genre.PIGNON, Pieces.Genre.PORTE, Pieces.Genre.BARRIERE, Pieces.Genre.PERRON] else 2.2
	var loin: float = PORTEE if vu.is_empty() else minf(yeux.distance_to(vu.position) + derriere, PORTEE + 1.0)

	var meilleur: Choix = null
	var moins := 1.55
	for g in groupes:
		if g.base.origin.distance_to(yeux) > 60.0:
			continue
		for c: Array in places_possibles(g, genre):
			var p := place_du_bord(g, c, true).origin if c[0] in ["mur", "porte"] else g.centre(c[1], c[2], c[3])
			var points: Array[Vector3] = [p]
			match genre:
				Pieces.Genre.MUR, Pieces.Genre.PORTE: points = [p + Vector3.UP * 0.4, p + Vector3.UP * 1.5, p + Vector3.UP * 2.5]
				Pieces.Genre.TOIT: points = [p + Vector3.UP * 0.8]
				Pieces.Genre.PIGNON, Pieces.Genre.BARRIERE: points = [p + Vector3.UP * 0.6]
				Pieces.Genre.ESCALIER: points = [p + Vector3.UP * 0.5, p + Vector3.UP * 1.6]
				Pieces.Genre.PERRON: points = [p + g.base.basis * Basis(Vector3.UP, c[4] * PI / 2.0) * Vector3(0, -0.2, L / 2.0 + 0.5)]
			for q in points:
				var avance := (q - yeux).dot(sens)
				if avance < 0.4 or avance > loin:
					continue
				var note := (q - yeux - sens * avance).length() + avance * 0.05
				if note < moins:
					moins = note
					meilleur = Choix.new()
					meilleur.groupe = g
					meilleur.cle = c
	if meilleur:
		oriente(meilleur, genre, tours, lacet)
		if genre == Pieces.Genre.FONDATION:
			meilleur.refus = terrain_convient(meilleur.place)
		if meilleur.refus == "":
			meilleur.refus = gene(quoi, meilleur)
		return meilleur

	if genre == Pieces.Genre.FONDATION:
		return nouvelle_maison(vu, tours, lacet)
	if genre == Pieces.Genre.BARRIERE:
		return place_libre(quoi, yeux, sens, tours, lacet)
	var rien := Choix.new()
	rien.place = Transform3D(Basis(Vector3.UP, lacet), yeux + sens * 4.0 - Vector3.UP * 1.0)
	rien.refus = {Pieces.Genre.MUR: "Vise le bord d'une fondation", Pieces.Genre.PORTE: "Vise un mur avec entrée", Pieces.Genre.PERRON: "Vise le bord d'une fondation",
		Pieces.Genre.ESCALIER: "Vise l'intérieur d'une maison"}.get(genre, "Vise le haut d'un mur")
	return rien


## Toutes les places encore vides où cette sorte de pièce tiendrait.
func places_possibles(g: Groupe, genre: Pieces.Genre) -> Array:
	var vues := {}
	var essaie := func(cle: Array) -> void:
		if not vues.has(cle) and not g.a(cle) and tient(g, cle, genre):
			vues[cle] = true
	for cle: Array in g.cases:
		var i: int = cle[1]
		var j: int = cle[2]
		var k: int = cle[3]
		match genre:
			Pieces.Genre.FONDATION:
				if cle[0] == "sol" and k == 0:
					for c in 4:
						var v := voisine(i, j, c)
						if not g.a(["perron", i, j, 0, c]):
							essaie.call(["sol", v.x, v.y, 0, 0])
			Pieces.Genre.MUR, Pieces.Genre.BARRIERE:
				if cle[0] == "sol":
					for c in 4:
						essaie.call(bord(i, j, k, c))
				elif cle[0] == "mur" and genre == Pieces.Genre.MUR:
					essaie.call(["mur", i, j, k + 1, cle[4]])
			Pieces.Genre.PIGNON:
				if cle[0] == "mur":
					essaie.call(["mur", i, j, k + 1, cle[4]])
			Pieces.Genre.PLANCHER, Pieces.Genre.TOIT:
				var sorte := "sol" if genre == Pieces.Genre.PLANCHER else "toit"
				var autre := "toit" if genre == Pieces.Genre.PLANCHER else "sol"
				var ou: Array = []
				if cle[0] == "mur":
					ou = cases_du_bord(cle)
					k += 1
				elif cle[0] in ["sol", "toit"] and k > 0:
					ou = [voisine(i, j, 0), voisine(i, j, 1), voisine(i, j, 2), voisine(i, j, 3)]
				for c: Vector2i in ou:
					if not g.a([autre, c.x, c.y, k, 0]):
						essaie.call([sorte, c.x, c.y, k, 0])
			Pieces.Genre.PORTE:
				if cle[0] == "mur":
					essaie.call(["porte", i, j, k, cle[4]])
			Pieces.Genre.ESCALIER:
				if cle[0] == "sol":
					essaie.call(["escalier", i, j, k, 0])
			Pieces.Genre.PERRON:
				if cle[0] == "sol" and k == 0:
					for c in 4:
						var v := voisine(i, j, c)
						if not g.a(["sol", v.x, v.y, 0, 0]):
							essaie.call(["perron", i, j, 0, c])
	return vues.keys()


## Dans quel sens poser la pièce : le jeu choisit le plus logique, R le change.
func oriente(c: Choix, genre: Pieces.Genre, tours: int, lacet: float) -> void:
	var g := c.groupe
	var i: int = c.cle[1]
	var j: int = c.cle[2]
	var k: int = c.cle[3]
	match genre:
		Pieces.Genre.FONDATION, Pieces.Genre.PLANCHER:
			c.place = Transform3D(g.base.basis, g.centre(i, j, k))
		Pieces.Genre.MUR, Pieces.Genre.BARRIERE:
			c.place = place_du_bord(g, c.cle, dehors(g, c.cle) != (tours % 2 == 1))
		Pieces.Genre.PORTE:
			c.place = g.cases[["mur", i, j, k, c.cle[4]]].global_transform * Transform3D(Basis.IDENTITY, Vector3(-0.55, 0, 0))
		Pieces.Genre.PIGNON:
			var facade := dehors(g, c.cle) != (tours / 2 % 2 == 1)
			c.place = place_du_bord(g, c.cle, facade)
			c.mirroir = tours % 2 == 1
			# S'il y a déjà un toit à côté, le pignon suit sa pente.
			for case: Vector2i in cases_du_bord(c.cle):
				var toit: Array = ["toit", case.x, case.y, k, 0]
				if g.a(toit):
					var haut: Vector3 = -g.cases[toit].global_basis.z
					var ici: Vector3 = c.place.basis.x
					if absf(ici.dot(haut)) > 0.5:
						c.mirroir = (ici.dot(haut) < 0.0) != (tours % 2 == 1)
		Pieces.Genre.TOIT:
			c.place = Transform3D(g.base.basis * Basis(Vector3.UP, (sens_du_toit(g, i, j, k) + tours) * PI / 2.0), g.centre(i, j, k))
		Pieces.Genre.ESCALIER:
			var devant := roundi((lacet - g.base.basis.get_euler().y) / (PI / 2.0))
			c.place = Transform3D(g.base.basis * Basis(Vector3.UP, (devant + tours) * PI / 2.0), g.centre(i, j, k))
		Pieces.Genre.PERRON:
			c.place = g.base * Transform3D(Basis(Vector3.UP, c.cle[4] * PI / 2.0), Vector3(i * L, 0, j * L)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, L / 2.0))


## Un toit penche vers le mur. À côté d'un toit déjà posé, il continue sa pente, ou la referme en face.
func sens_du_toit(g: Groupe, i: int, j: int, k: int) -> int:
	for c in 4:
		var v := voisine(i, j, c)
		var toit: Array = ["toit", v.x, v.y, k, 0]
		if g.a(toit):
			var s := posmod(roundi((g.cases[toit].global_basis.get_euler().y - g.base.basis.get_euler().y) / (PI / 2.0)), 4)
			if (s + c) % 2 == 1:
				return s                                    # côte à côte : même pente
			return posmod(s + 2, 4)                         # dos à dos : la pente d'en face
	for c in 4:                                             # sinon : le bas du toit sur un mur, le haut vers une case couverte
		if est_un_mur(g, bord(i, j, k - 1, c)) and not est_un_mur(g, bord(i, j, k - 1, (c + 2) % 4)):
			return c
	for c in 4:
		if est_un_mur(g, bord(i, j, k - 1, c)):
			return c
	return 0


# ---------------------------------------------------------------- le terrain
func regarde(yeux: Vector3, sens: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(yeux, yeux + sens * PORTEE, 1, [partie.joueur.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)


static func hauteur(p: Vector3) -> float:
	return 0.0 if Carte.hauteurs.is_empty() else Carte.hauteur(p.x, p.z)


## Le plus haut et le plus bas du sol sous une fondation.
static func relief(t: Transform3D) -> Vector2:
	var haut := -1e6
	var bas := 1e6
	for z: float in [-1.5, -0.75, 0.0, 0.75, 1.5]:
		for x: float in [-1.5, -0.75, 0.0, 0.75, 1.5]:
			var h := hauteur(t * Vector3(x, 0, z))
			haut = maxf(haut, h)
			bas = minf(bas, h)
	return Vector2(haut, bas)


static func terrain_convient(t: Transform3D) -> String:
	var r := relief(t)
	if r.x > t.origin.y + 0.02:
		return "Le sol est trop haut ici : commence plus haut dans la pente"
	if t.origin.y - r.y > PIEUX:
		return "Le sol est trop bas ici"
	return ""


func nouvelle_maison(vu: Dictionary, tours: int, lacet: float) -> Choix:
	var c := Choix.new()
	c.cle = ["sol", 0, 0, 0, 0]
	if vu.is_empty():
		c.refus = "Vise le sol"
		c.place = Transform3D(Basis(Vector3.UP, lacet), partie.joueur.global_position + Basis(Vector3.UP, lacet) * Vector3(0, 0.2, -4))
		return c
	c.place = Transform3D(Basis(Vector3.UP, lacet + tours * PI / 12.0), vu.position)
	var r := relief(c.place)
	c.place.origin.y = r.x + 0.09

	# Sur une pente douce, on se met un peu plus haut : il y aura de la place pour les cases d'à côté.
	for j in range(-1, 2):
		for i in range(-1, 2):
			var voisin := relief(c.place * Transform3D(Basis.IDENTITY, Vector3(i * L, 0, j * L))).x + 0.09
			c.place.origin.y = maxf(c.place.origin.y, minf(voisin, r.x + 0.55))
	if r.x - r.y > PIEUX - 0.1:
		c.refus = "C'est trop en pente"
	elif vu.collider is Piece:
		c.refus = "Vise le sol"
	else:
		c.refus = gene("fondation", c)
	return c


## Un objet qu'on pose où on veut : meuble, feu, parcelle, barrière, jeune arbre.
func place_libre(quoi: String, yeux: Vector3, sens: Vector3, tours: int, lacet: float) -> Choix:
	var c := Choix.new()
	var vu := regarde(yeux, sens)
	c.place = Transform3D(Basis(Vector3.UP, lacet + tours * PI / 8.0), yeux + sens * 3.0)
	if vu.is_empty():
		c.refus = "Trop loin"
		return c
	if quoi == "echelle":
		return contre_la_paroi(c, vu)
	if Pieces.FICHES[quoi].get("mural", false):
		return accroche_au_mur(c, quoi, vu)
	c.place.origin = vu.position
	var sur_piece: bool = vu.collider is Piece
	var terrain: bool = not sur_piece and absf(vu.position.y - hauteur(vu.position)) < 0.35

	if quoi in Pieces.CLOTURES:            # elle se colle au bout de la clôture d'à côté
		for p in libres:
			if not p.quoi in Pieces.CLOTURES:
				continue
			for bout: float in [-1.5, 1.5]:
				var coin := p.global_transform * Vector3(bout, 0, 0)
				if Vector2(coin.x - vu.position.x, coin.z - vu.position.z).length() < 2.3:
					var vers: Vector3 = vu.position - coin
					var angle := atan2(-vers.z, vers.x)
					var droit := p.global_basis.get_euler().y
					angle = droit + roundf((angle - droit) / (PI / 8.0)) * PI / 8.0          # par crans, pour des angles bien nets
					c.place = Transform3D(Basis(Vector3.UP, angle), coin + Basis(Vector3.UP, angle) * Vector3(1.5, 0, 0))
					c.place.origin.y = hauteur(c.place.origin)
	if quoi == "dalles" and terrain:       # un chemin suit la pente
		var n: Vector3 = vu.normal
		var x := c.place.basis.x.slide(n).normalized()
		c.place.basis = Basis(x, n, x.cross(n))
	if vu.normal.y < (0.62 if quoi in Pieces.CLOTURES or quoi in ["jeune", "torche", "drapeau", "dalles"] else 0.84):
		c.refus = "C'est trop en pente"
	elif not terrain and (quoi in Pieces.CLOTURES or quoi in ["parcelle", "jeune", "compost", "puits", "epouvantail", "arroseur", "dalles"]):
		c.refus = "Il faut le poser sur la terre"
	elif quoi == "puits" and vu.position.y > 120.0:
		c.refus = "Trop haut dans la montagne : pas d'eau ici"
	elif not Carte.hauteurs.is_empty() and Carte.eau(vu.position.x, vu.position.z) > vu.position.y + 0.05:
		c.refus = "Pas dans l'eau"
	elif quoi == "parcelle":
		var h := [hauteur(c.place * Vector3(-1, 0, -1)), hauteur(c.place * Vector3(1, 0, -1)), hauteur(c.place * Vector3(-1, 0, 1)), hauteur(c.place * Vector3(1, 0, 1))]
		if h.max() - h.min() > 0.62:
			c.refus = "C'est trop en pente"
		c.place.origin.y = (h.max() + h.min()) / 2.0 + 0.02
	elif quoi == "jeune" and partie.vegetation and partie.vegetation.arbre_pres(vu.position, 2.4) != null:
		c.refus = "Trop près d'un autre arbre"
	if c.refus == "":
		c.refus = gene(quoi, c)
	return c


## Un tableau, un miroir, une lampe : à plat contre le mur qu'on regarde, centré là où on vise.
func accroche_au_mur(c: Choix, quoi: String, vu: Dictionary) -> Choix:
	var n: Vector3 = vu.normal
	if not vu.collider is Piece or absf(n.y) > 0.2:
		c.refus = "Vise un mur de ta maison"
		c.place.origin = vu.position
		return c
	n = Vector3(n.x, 0, n.z).normalized()
	var taille: Vector3 = Pieces.FICHES[quoi].large
	c.place = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), vu.position + n * (taille.z / 2.0 + 0.012) - Vector3.UP * taille.y / 2.0)
	c.refus = gene(quoi, c)
	return c


## L'échelle se dresse contre ce qu'on regarde, les pieds par terre. Au-dessus d'une autre échelle, elle la continue.
func contre_la_paroi(c: Choix, vu: Dictionary) -> Choix:
	var n: Vector3 = vu.normal
	if vu.collider is Piece and vu.collider.quoi == "echelle":
		var dessous: Piece = vu.collider
		c.place = dessous.global_transform.translated_local(Vector3.UP * 3.25)
		for p in libres:
			if p.quoi == "echelle" and p.global_position.distance_to(c.place.origin) < 0.5:
				c.refus = "Il y a déjà une échelle au-dessus"
		return c
	if absf(n.y) > 0.45:
		c.refus = "Vise un mur, ou une paroi de rocher"
		c.place.origin = vu.position
		return c
	n = Vector3(n.x, 0, n.z).normalized()
	var ici: Vector3 = vu.position + n * 0.07
	var r := regarde_en_bas(ici + n * 0.10)
	if r.is_empty():
		c.refus = "Trop haut"
	else:
		ici.y = r.position.y
	c.place = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), ici)
	if c.refus == "":
		c.refus = gene("echelle", c)
	return c


func regarde_en_bas(ou: Vector3, loin := 7.0) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ou, ou + Vector3.DOWN * loin, 1, [partie.joueur.get_rid()]))


## Quelque chose occupe-t-il déjà cette place ? Rend l'explication, ou "".
func gene(quoi: String, c: Choix) -> String:
	var genre := Pieces.genre(quoi)
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	if genre == Pieces.Genre.FONDATION:
		var b := BoxShape3D.new()
		b.size = Vector3(2.8, 1.9, 2.8)
		q.shape = b
		q.transform = c.place * Transform3D(Basis.IDENTITY, Vector3.UP * 1.12)
	elif Pieces.est_libre(quoi) or genre == Pieces.Genre.BARRIERE and c.groupe == null:
		var taille: Vector3 = {"feu": Vector3(0.9, 0.5, 0.9), "coffre": Vector3(1.0, 0.4, 0.48), "lit": Vector3(1.0, 0.6, 2.0), "torche": Vector3(0.1, 1.2, 0.1),
			"parcelle": Vector3(1.9, 0.5, 1.9), "compost": Vector3(1.15, 0.7, 1.15), "barriere": Vector3(2.5, 0.5, 0.05), "portillon": Vector3(2.5, 0.5, 0.05), "muret": Vector3(2.5, 0.5, 0.2), "jeune": Vector3(0.4, 1.0, 0.4)}.get(quoi, Pieces.FICHES[quoi].get("large", Vector3.ONE * 0.3))
		var b := BoxShape3D.new()
		b.size = taille
		q.shape = b
		var monte := 0.42 if quoi in Pieces.CLOTURES or quoi in ["parcelle", "compost"] else 0.12
		if Pieces.FICHES[quoi].get("mural", false) or quoi == "echelle":      # déjà contre un mur : on ne regarde que ce qu'il y a devant
			b.size = Vector3(taille.x - 0.08, taille.y - 0.24, 0.03)
			q.transform = c.place * Transform3D(Basis.IDENTITY, Vector3(0, taille.y / 2.0, 0.04))
		else:
			q.transform = c.place * Transform3D(Basis.IDENTITY, Pieces.FICHES[quoi].get("milieu", Vector3.ZERO) + Vector3.UP * (taille.y / 2.0 + monte))
	elif genre == Pieces.Genre.PERRON or genre == Pieces.Genre.ESCALIER:
		return ""
	else:
		return ""
	# Pas sur nos propres pieds : on se retrouverait coincé dedans. Un tapis ou un chemin, oui.
	if Pieces.est_libre(quoi) and quoi != "echelle" and Pieces.FICHES[quoi].get("large", Vector3.ONE).y > 0.10:
		var b := q.shape as BoxShape3D
		var ici := q.transform.affine_inverse() * partie.joueur.global_position
		if absf(ici.x) < b.size.x / 2.0 + 0.22 and absf(ici.z) < b.size.z / 2.0 + 0.22 and ici.y < b.size.y / 2.0 - 0.10 and ici.y > -b.size.y / 2.0 - 1.7:
			return "Recule un peu"
	for r in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if r.collider is Arbre:
			return "Un arbre gêne : coupe-le d'abord"
		if r.collider is Chute:
			continue
		if r.collider is Piece:
			if genre == Pieces.Genre.FONDATION and r.collider.groupe != null and r.collider.groupe == c.groupe:
				continue
			return "Il n'y a pas la place"
		var roc: Scans.Roc = partie.vegetation.scans.roc(r.rid) if r.collider == null and partie.vegetation else null
		if roc != null or r.collider != null and r.collider.has_node("Pierre"):
			return "Un rocher gêne : casse-le à la pioche" if roc != null and roc.cassable() else "Un gros rocher gêne"
	return ""


# ---------------------------------------------------------------- poser et enlever
func pose(quoi: String, c: Choix, donnees := {}) -> Piece:
	var p := Piece.cree(quoi, partie, c.mirroir)
	p.espece = donnees.get("espece", "")
	p.age = donnees.get("age", 0.0)
	if Pieces.est_libre(quoi) or c.groupe == null and Pieces.genre(quoi) == Pieces.Genre.BARRIERE:
		libres.append(p)
	else:
		if c.groupe == null:
			c.groupe = Groupe.new()
			c.groupe.base = c.place
			groupes.append(c.groupe)
		p.groupe = c.groupe
		p.cle = c.cle
		c.groupe.cases[c.cle] = p
	p.transform = c.place
	add_child(p)
	fait_la_place(p)
	previens_les_betes(quoi)
	return p


## Une clôture, un mur, une porte : les enclos ne sont peut-être plus les mêmes.
func previens_les_betes(quoi: String) -> void:
	if partie.betes != null and (quoi in Pieces.CLOTURES or quoi in ["mangeoire", "abreuvoir"] or Pieces.genre(quoi) in [Pieces.Genre.MUR, Pieces.Genre.PORTE]):
		partie.betes.clotures_changees()


## Rien ne pousse sous une construction.
func rayon_nu(quoi: String) -> float:
	return {"fondation": 2.0, "fondation_pierre": 2.0, "fondation_brique": 2.0, "parcelle": 1.35, "compost": 0.9, "feu": 0.85, "lit": 1.1, "coffre": 0.6, "perron": 0.0, "jeune": 0.35}.get(quoi, Pieces.FICHES[quoi].get("nu", 0.0))


func fait_la_place(p: Piece) -> void:
	var r := rayon_nu(p.quoi)
	if p.groupe != null and p.cle[3] > 0 or Pieces.est_libre(p.quoi) and p.global_position.y > hauteur(p.global_position) + 0.3:
		r = 0.0
	if r <= 0.0 or partie.vegetation == null:
		return
	var ici := p.global_position
	partie.vegetation.flore.batit(ici, r)
	for b: Dictionary in partie.vegetation.buissons_autour(ici, r + 0.5):
		partie.vegetation.cueille_un_buisson(b.cle, INF)
	partie.ble.batit(ici, r)
	Carte.batit(ici, r + 0.1)
	Carte.montre_les_maisons()


## Enlève une pièce, et tout ce qui ne tient plus sans elle. Rend la liste de ce qui est tombé.
func enleve(p: Piece) -> Array[Piece]:
	var tombes: Array[Piece] = [p]
	oublie(p)
	if p.groupe != null:
		var encore := true
		while encore:
			encore = false
			for cle: Array in p.groupe.cases.keys():
				var q: Piece = p.groupe.cases[cle]
				if not tient(p.groupe, cle, Pieces.genre(q.quoi)):
					oublie(q)
					tombes.append(q)
					encore = true
		if p.groupe.cases.is_empty():
			groupes.erase(p.groupe)
	return tombes


## Un meuble dont le plancher vient de disparaître descend jusqu'à ce qu'il y a dessous.
func fait_tomber(place: Vector3) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame                 # le temps que les pièces enlevées quittent la physique
	for p in libres.duplicate():
		if not is_instance_valid(p) or p.is_queued_for_deletion() or p.global_position.distance_to(place) > 9.0:
			continue
		if Pieces.FICHES[p.quoi].get("mural", false):      # plus de mur derrière : ce qui y était accroché revient dans le sac
			var ou: Vector3 = p.global_transform * Vector3(0, Pieces.FICHES[p.quoi].large.y / 2.0, 0)
			var mur := PhysicsRayQueryParameters3D.create(ou, ou - p.global_basis.z * 0.45, 1, [p.get_rid(), partie.joueur.get_rid()])
			if get_world_3d().direct_space_state.intersect_ray(mur).is_empty():
				partie.batir.rend(p, 1.0)
				enleve(p)
			continue
		var q := PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 0.30, p.global_position + Vector3.DOWN * 14.0, 1, [p.get_rid(), partie.joueur.get_rid()])
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if not r.is_empty() and p.global_position.y - r.position.y > 0.22:
			p.create_tween().tween_property(p, "global_position:y", r.position.y, clampf(sqrt((p.global_position.y - r.position.y) / 5.0), 0.1, 1.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func oublie(p: Piece) -> void:
	previens_les_betes(p.quoi)
	if p.groupe != null:
		p.groupe.cases.erase(p.cle)
	else:
		libres.erase(p)
	if partie.lit == p:
		partie.lit = null
	if rayon_nu(p.quoi) > 0.0 and partie.vegetation:
		partie.vegetation.flore.debatit(p.global_position)
		Carte.batit(p.global_position, rayon_nu(p.quoi) + 0.1, 0.0)
		Carte.montre_les_maisons()
	p.queue_free()


# ---------------------------------------------------------------- pour la sauvegarde
func donnees() -> Dictionary:
	var maisons := []
	for g in groupes:
		var l := []
		for cle: Array in g.cases:
			var d: Dictionary = g.cases[cle].donnees()
			d.cle = cle
			l.append(d)
		maisons.append({"base": g.base, "pieces": l})
	return {"maisons": maisons, "libres": libres.filter(func(p: Piece) -> bool: return p.quoi != "caisse").map(func(p: Piece) -> Dictionary: return p.donnees())}


func reprend(d: Dictionary) -> void:
	for m: Dictionary in d.maisons:
		var g := Groupe.new()
		g.base = m.base
		groupes.append(g)
		for q: Dictionary in m.pieces:
			var c := Choix.new()
			c.groupe = g
			c.cle = q.cle
			remet(q, c)
	for q: Dictionary in d.libres:
		remet(q, Choix.new())


func remet(d: Dictionary, c: Choix) -> void:
	if not Pieces.FICHES.has(d.quoi):
		return
	c.place = d.place
	c.mirroir = d.get("mirroir", false)
	pose(d.quoi, c, d).reprend(d)
