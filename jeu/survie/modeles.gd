class_name Modeles
## Les modèles de tout ce qu'on fabrique, tient ou construit. Ils viennent de decor/objets/ (atelier/outils/objets.py).

const DOSSIER := "res://decor/objets/"

static var _formes := {}                # nom → mesh, avec ses matières
static var _matieres := {}


## Le modèle, prêt à poser. teinte : pour les baies et les graines, qui partagent la même forme.
static func forme(nom: String, teinte := Color.WHITE) -> Mesh:
	var cle := nom if teinte == Color.WHITE else nom + str(teinte)
	if _formes.has(cle):
		return _formes[cle]
	var scene: Node = load(chemin(nom)).instantiate()
	var trouve: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
	var m: Mesh = (scene if scene is MeshInstance3D else trouve[0]).mesh
	if teinte != Color.WHITE:
		m = m.duplicate()
	for i in m.get_surface_count():
		m.surface_set_material(i, matiere(m.surface_get_material(i).resource_name, teinte))
	scene.free()
	_formes[cle] = m
	return m


## Les objets de la ferme sont rangés avec les animaux.
static func chemin(nom: String) -> String:
	var ici := DOSSIER + nom + ".glb"
	return ici if ResourceLoader.exists(ici) else Peaux.DOSSIER + nom + ".glb"


## Tous les fichiers de decor/objets/, pour les charger d'avance.
static func fichiers() -> Array[String]:
	var l: Array[String] = []
	for f in ResourceLoader.list_directory(DOSSIER):
		l.append(DOSSIER + f)
	return l


const METAL := {"metal": 0.72, "laiton": 0.70, "fer": 0.75, "acier": 0.70, "hache_fer": 0.12, "pioche_fer": 0.12, "arrosoir": 0.80, "filon": 0.12, "etoile": 0.35, "pelle": 0.30, "machette": 0.55, "brasero": 0.45, "applique": 0.40, "lampe": 0.55, "lanterne_bois": 0.10, "bouclier": 0.35, "miroir": 1.0}
const SANS_TEINTE := ["bol", "verre", "bois", "papier", "corde", "ecorce", "vitre"]     # le plat ou le remède change de couleur, pas son bol ni son bouchon
const BRILLANTS := {"fruit": "fruit", "brillant": "brillant", "verre": "brillant", "vitre": "vitre"}       # sans photo : la couleur est dans les sommets
const DECOUPES := ["plante_2"]


## Prépare tous les modèles pendant le chargement : pas de saccade la première fois qu'on en pose un.
static func prepare() -> void:
	for f in fichiers():
		if f.ends_with(".glb"):
			forme(f.get_file().get_basename())
	for f in Peaux.fichiers():
		if f.ends_with(".glb") and not f.get_file().get_basename() in Peaux.CORPS:
			forme(f.get_file().get_basename())


static func matiere(nom: String, teinte := Color.WHITE) -> Material:
	if nom in SANS_TEINTE:
		teinte = Color.WHITE
	var cle := nom if teinte == Color.WHITE else nom + str(teinte)
	if _matieres.has(cle):
		return _matieres[cle]
	var m := ShaderMaterial.new()
	var image := nom
	if nom == "laiton":                 # l'acier, doré
		image = "acier"
		teinte = Color(1.75, 1.32, 0.70)
	if nom == "feuille":
		m.shader = preload("res://survie/feuille_cultivee.gdshader")
	elif BRILLANTS.has(nom):
		m.shader = load("res://survie/%s.gdshader" % BRILLANTS[nom])
		m.set_shader_parameter("teinte", teinte)
	else:
		m.shader = preload("res://survie/objet.gdshader") if not nom in DECOUPES else preload("res://survie/plante_en_pot.gdshader")
		m.set_shader_parameter("couleur", load(DOSSIER + image + "_couleur.webp"))
		m.set_shader_parameter("relief", load(DOSSIER + image + "_relief.webp"))
		m.set_shader_parameter("teinte", teinte)
		m.set_shader_parameter("metal", METAL.get(nom, 0.0))
		m.set_shader_parameter("lisse", 0.12 if nom == "miroir" else 0.42)
		m.set_shader_parameter("lueur", 3.2 if nom == "etoile" else 0.0)
	m.resource_name = nom
	_matieres[cle] = m
	return m


## Le même modèle, pour les mains : il a l'angle de vue des bras et leur lumière.
static func en_main(nom: String) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var f := Objets.fiche(nom) if Objets.FICHES.has(nom) else {}
	n.mesh = forme(nom) if ResourceLoader.exists(chemin(nom)) else forme(f.modele, f.get("teinte", Color.WHITE))      # l'épée de feu : celle d'étoile, en rouge
	n.layers = 2
	n.extra_cull_margin = 2.0
	n.lod_bias = 100.0
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for i in n.mesh.get_surface_count():
		var m := n.mesh.surface_get_material(i).duplicate() as ShaderMaterial
		m.set_shader_parameter("champ", Bras.CHAMP_DES_BRAS)
		n.set_surface_override_material(i, m)
	return n


## Pose un modèle dans le monde.
static func pose(parent: Node, nom: String, t := Transform3D.IDENTITY, teinte := Color.WHITE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = forme(nom, teinte)
	n.transform = t
	parent.add_child(n)
	return n
