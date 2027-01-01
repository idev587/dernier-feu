class_name Carte
## L'île : ses hauteurs, son eau, et le plan de tout ce qui y pousse. Fabriquée par atelier/outils/carte.py.
## x et z en mètres, de -1408 à 1407, le centre de l'île en (0, 0). La mer est à la hauteur 0.

const COTE := 2816
const MOITIE := 1408

static var hauteurs: PackedFloat32Array
static var niveaux: PackedFloat32Array              # hauteur de l'eau, une case tous les 2 m (-100 : pas d'eau)
static var plan: PackedFloat32Array                 # x, y, z, angle, taille pour chaque objet
static var infos: Dictionary
static var arrivee: Vector3
static var _biomes: PackedByteArray                 # sable, roche, forêt, herbe : une case tous les 2 m
static var _teintes: PackedByteArray                # séquoias, hautes terres, arbres roux, humide
static var _lumiere: PackedByteArray                # soleil, creux, ombre des arbres, neige
static var _lieux: PackedByteArray                  # marais, volcan, pic rouge, sentiers
static var _obstacles: PackedByteArray              # un bit par demi-mètre : rocher, bois mort ou tronc (pour les bêtes)


static func charge() -> void:
	if not hauteurs.is_empty():
		return
	var r: Resource = load("res://carte/carte.res")
	var octets: PackedByteArray = r.get_meta("hauteurs")
	hauteurs = octets.to_float32_array()
	niveaux = (r.get_meta("niveaux") as PackedByteArray).to_float32_array()
	plan = (r.get_meta("plan") as PackedByteArray).to_float32_array()
	_obstacles = r.get_meta("obstacles")
	infos = r.get_meta("infos")
	arrivee = Vector3(infos.arrivee[0], infos.arrivee[1], infos.arrivee[2])

	# Les shaders lisent les mêmes cartes : le sol, l'herbe et les arbres sont toujours d'accord.
	var image := Image.create_from_data(COTE, COTE, false, Image.FORMAT_RF, octets)
	image.generate_mipmaps()
	donne("carte_hauteurs", ImageTexture.create_from_image(image))
	for nom: String in ["biomes", "teintes", "lumiere", "lieux"]:
		donne("carte_" + nom, load("res://carte/%s.png" % nom))
	donne("carte_eau", ImageTexture.create_from_image(Image.create_from_data(COTE >> 1, COTE >> 1, false, Image.FORMAT_RF, r.get_meta("niveaux"))))
	_maisons = Image.create_empty(COTE, COTE, false, Image.FORMAT_L8)
	donne("carte_maisons", ImageTexture.create_from_image(_maisons))
	_biomes = octets_de("carte_biomes")
	_teintes = octets_de("carte_teintes")
	_lumiere = octets_de("carte_lumiere")
	_lieux = octets_de("carte_lieux")


## Un rocher ou un tronc à cet endroit ? Le moteur physique ne connaît que ceux qui sont tout près du joueur ; cette carte les connaît tous.
static func bouche(x: float, z: float) -> bool:
	var i := int((x + MOITIE) * 2.0)
	var j := int((z + MOITIE) * 2.0)
	if i < 0 or j < 0 or i >= COTE * 2 or j >= COTE * 2 or _obstacles.is_empty():
		return false
	return _obstacles[(j * COTE * 2 + i) >> 3] & (1 << (i & 7)) != 0


## Un arbre abattu, un rocher brisé : on peut passer.
static func degage(place: Vector3, rayon: float) -> void:
	if _obstacles.is_empty():
		return
	for j in range(int((place.z - rayon + MOITIE) * 2.0), int((place.z + rayon + MOITIE) * 2.0) + 1):
		for i in range(int((place.x - rayon + MOITIE) * 2.0), int((place.x + rayon + MOITIE) * 2.0) + 1):
			if i >= 0 and j >= 0 and i < COTE * 2 and j < COTE * 2:
				_obstacles[(j * COTE * 2 + i) >> 3] &= ~(1 << (i & 7)) & 255


## Les endroits où quelque chose est construit : l'herbe n'y pousse plus. combien : 1 on bâtit, 0 on enlève.
static var _maisons: Image

static func batit(place: Vector3, rayon: float, combien := 1.0) -> void:
	if _maisons == null:
		return
	for z in range(floori(place.z - rayon), ceili(place.z + rayon) + 1):
		for x in range(floori(place.x - rayon), ceili(place.x + rayon) + 1):
			if Vector2(x - place.x, z - place.z).length() <= rayon and absi(x) < MOITIE and absi(z) < MOITIE:
				_maisons.set_pixel(x + MOITIE, z + MOITIE, Color(combien, combien, combien))


## Une nouvelle partie commence : plus rien n'est construit.
static func oublie_les_maisons() -> void:
	if _maisons != null:
		_maisons.fill(Color.BLACK)
		montre_les_maisons()


## À appeler une fois après avoir bâti : envoie le dessin à la carte graphique.
static func montre_les_maisons() -> void:
	if _maisons != null:
		(_textures["carte_maisons"] as ImageTexture).update(_maisons)


static func octets_de(nom: String) -> PackedByteArray:
	var image := (_textures[nom] as Texture2D).get_image()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	return image.get_data()


static var _textures := {}                          # gardées ici, sinon elles seraient effacées de la mémoire

static func donne(nom: String, t: Texture2D) -> void:
	_textures[nom] = t
	RenderingServer.global_shader_parameter_set(nom, t)


static func hauteur(x: float, z: float) -> float:
	var a := clampf(x + MOITIE, 0.0, COTE - 1.001)
	var b := clampf(z + MOITIE, 0.0, COTE - 1.001)
	var i := int(a)
	var j := int(b)
	var u := a - i
	var v := b - j
	var k := j * COTE + i
	return lerpf(lerpf(hauteurs[k], hauteurs[k + 1], u), lerpf(hauteurs[k + COTE], hauteurs[k + COTE + 1], u), v)


static func normale(x: float, z: float) -> Vector3:
	return Vector3(hauteur(x - 1, z) - hauteur(x + 1, z), 2.0, hauteur(x, z - 1) - hauteur(x, z + 1)).normalized()


## Hauteur de la surface de l'eau à cet endroit, ou -100 s'il n'y en a pas.
static func eau(x: float, z: float) -> float:
	if absf(x) > MOITIE - 3 or absf(z) > MOITIE - 3:
		return 0.0
	var h := niveaux[(int(z + MOITIE) >> 1) * (COTE >> 1) + (int(x + MOITIE) >> 1)]
	return maxf(h, 0.0) if hauteur(x, z) < 0.3 else h


## Tous les objets d'une espèce : 5 nombres chacun (x, y, z, angle en degrés, taille).
static func objets(espece: String) -> PackedFloat32Array:
	var d: Array = infos.plan.get(espece, [0, 0])
	return plan.slice(int(d[0]) * 5, (int(d[0]) + int(d[1])) * 5)


## Y a-t-il un peu d'herbe dans ce coin (à 4 m près) ? Sinon, pas la peine de la dessiner.
static func herbe_ici(x: float, z: float, demi := 4) -> bool:
	for j in range(-demi, demi + 1, 4):
		for i in range(-demi, demi + 1, 4):
			var a := clampi(int(x + i + MOITIE) >> 1, 0, MOITIE - 1)
			var b := clampi(int(z + j + MOITIE) >> 1, 0, MOITIE - 1)
			var k := (b * MOITIE + a) * 4
			if _biomes[k + 3] > 18 or _biomes[k] < 150 and _biomes[k + 1] < 150 and _biomes[k + 2] < 150 and _teintes[k] < 150 and _lumiere[k + 3] < 110:      # de belles plaques, ou le gazon ras des prés
				return true
	return false


## 1 : en pleine jungle ou sous les séquoias, 0 : à découvert.
static func sous_bois(x: float, z: float) -> float:
	var a := clampi(int(x + MOITIE) >> 1, 0, MOITIE - 1)
	var b := clampi(int(z + MOITIE) >> 1, 0, MOITIE - 1)
	var k := (b * MOITIE + a) * 4
	return maxf(_biomes[k + 2], _teintes[k]) / 255.0


## 1 : du sable (berges et plages).
static func sable(x: float, z: float) -> float:
	var a := clampi(int(x + MOITIE) >> 1, 0, MOITIE - 1)
	var b := clampi(int(z + MOITIE) >> 1, 0, MOITIE - 1)
	return _biomes[(b * MOITIE + a) * 4] / 255.0


## 1 : dans les bois roux.
static func dore(x: float, z: float) -> float:
	var a := clampi(int(x + MOITIE) >> 1, 0, MOITIE - 1)
	var b := clampi(int(z + MOITIE) >> 1, 0, MOITIE - 1)
	return _teintes[(b * MOITIE + a) * 4 + 2] / 255.0


## 0 : dans l'ombre d'une montagne, 1 : au soleil.
static func soleil(x: float, z: float) -> float:
	var a := clampi(int(x + MOITIE) >> 1, 0, MOITIE - 1)
	var b := clampi(int(z + MOITIE) >> 1, 0, MOITIE - 1)
	return _lumiere[(b * MOITIE + a) * 4] / 255.0


## L'ombre des arbres au-dessus de cet endroit, de 0 à 1.
static func sous_les_arbres(x: float, z: float) -> float:
	var a := clampi(int(x + MOITIE) >> 1, 0, MOITIE - 1)
	var b := clampi(int(z + MOITIE) >> 1, 0, MOITIE - 1)
	return _lumiere[(b * MOITIE + a) * 4 + 2] / 255.0


## 0 : pas de neige, 1 : tout est blanc.
static func neige(x: float, z: float) -> float:
	var a := clampi(int(x + MOITIE) >> 1, 0, MOITIE - 1)
	var b := clampi(int(z + MOITIE) >> 1, 0, MOITIE - 1)
	return _lumiere[(b * MOITIE + a) * 4 + 3] / 255.0


## quoi : 0 marais, 1 volcan, 2 pic rouge, 3 sentier. De 0 à 1.
static func lieu(x: float, z: float, quoi: int) -> float:
	var a := clampi(int(x + MOITIE) >> 1, 0, MOITIE - 1)
	var b := clampi(int(z + MOITIE) >> 1, 0, MOITIE - 1)
	return _lieux[(b * MOITIE + a) * 4 + quoi] / 255.0


## Peut-on boire ici ? Rend la hauteur de l'eau douce, ou -100 (la mer est salée).
static func eau_douce(x: float, z: float) -> float:
	var h := eau(x, z)
	return h if h > 0.6 and h > hauteur(x, z) else -100.0
