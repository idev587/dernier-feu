class_name Fleche
extends Node3D
## Une flèche qui vole : elle tombe un peu, se plante dans ce qu'elle touche, et se ramasse en passant dessus.

const LOURDE := 9.0                     # elle retombe moins vite qu'une pierre
const DUREE := 90.0                     # plantée, elle reste là un moment

var partie: Partie
var quoi := "fleche"
var fort := 1.0
var vitesse := Vector3.ZERO
var plantee := false
var perdue := false

var _age := 0.0
var _trace: MeshInstance3D
var _sur: Bete = null                   # la bête dans laquelle elle est plantée
var _ici := Transform3D.IDENTITY


static func lance(partie_: Partie, quoi_: String, d_ou: Vector3, vitesse_: Vector3, fort_: float) -> Fleche:
	var f := Fleche.new()
	f.partie = partie_
	f.quoi = quoi_
	f.fort = fort_
	f.vitesse = vitesse_
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	partie_.monde.add_child(f)
	var m := MeshInstance3D.new()
	m.mesh = Modeles.forme(quoi_)
	f.add_child(m)
	f.global_position = d_ou
	f.look_at(d_ou + vitesse_, Vector3.UP if absf(vitesse_.normalized().y) < 0.98 else Vector3.RIGHT)
	f._trace = MeshInstance3D.new()                    # un trait clair derrière elle : on la suit des yeux
	var b := BoxMesh.new()
	b.size = Vector3(0.006, 0.006, 1.6)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1, 1, 1, 0.16) if quoi_ != "fleche_feu" else Color(1.0, 0.55, 0.15, 0.55)
	b.material = mat
	f._trace.mesh = b
	f._trace.position.z = 0.9
	f._trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(f._trace)
	return f


func _physics_process(delta: float) -> void:
	_age += delta
	if plantee:
		if _sur != null:
			if not is_instance_valid(_sur):
				queue_free()
				return
			global_transform = _sur.global_transform * _ici
		elif not perdue and _age > 0.6 and partie.joueur.global_position.distance_to(global_position - Vector3.UP * 0.6) < 1.5:
			partie.gagne(quoi, 1, global_position)
			queue_free()
			return
		if _age > (DUREE if not perdue else 6.0) or _sur != null and _sur.a.morte and _age > 30.0:
			queue_free()
		return
	if _age > 6.0:
		queue_free()
		return
	vitesse.y -= LOURDE * delta
	var d_ou := global_position
	var vers := d_ou + vitesse * delta
	var q := PhysicsRayQueryParameters3D.create(d_ou, vers, 1 | Betes.CALQUE_PETITES, [partie.joueur.get_rid()])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() and not Carte.hauteurs.is_empty():
		var sol := Carte.hauteur(vers.x, vers.z)
		var eau := Carte.eau(vers.x, vers.z)
		if vers.y < sol:                                 # loin du joueur, le sol n'a pas de forme solide
			r = {"position": Vector3(vers.x, sol, vers.z), "normal": Carte.normale(vers.x, vers.z), "collider": null}
		elif vers.y < eau:
			Sons.joue(self, "plouf", Vector3(vers.x, eau, vers.z), -8.0)
			queue_free()
			return
	if r.is_empty():
		global_position = vers
		if quoi == "bolas":
			rotate_object_local(Vector3.UP, delta * 22.0)
		else:
			look_at(vers + vitesse, Vector3.UP if absf(vitesse.normalized().y) < 0.98 else Vector3.RIGHT)
		return
	arrive(r)


func arrive(r: Dictionary) -> void:
	var f: Dictionary = Armes.FLECHES[quoi]
	var sens := vitesse.normalized()
	plantee = true
	_age = 0.0
	_trace.queue_free()
	global_position = r.position + sens * (-0.66 if quoi != "bolas" else 0.0)           # la pointe est à 78 cm devant : elle s'enfonce un peu
	perdue = randf() < f.casse
	if r.collider is Bete:
		_sur = r.collider
		_ici = _sur.global_transform.affine_inverse() * global_transform
		perdue = true
		partie.betes.touche(_sur, r.position, sens, f.mal * fort * Armes.ardeur(partie), f.get("torpeur", 0.0) * sqrt(fort), true)
		if f.has("feu"):
			_sur.brule = f.feu
		if f.has("entrave"):
			_sur.entrave = f.entrave * (1.0 if _sur.a.espece == "raptor" else 0.7)
			_sur.leve_toi()
			Sons.joue(self, "grimpe", r.position)
			queue_free()
			return
		partie.a_fait("bonne_fleche")
		return
	if quoi == "fleche_grappin":
		Sons.joue(self, "pic", r.position, -2.0, 1.3)
		partie.joueur.accroche(r.position + r.normal * 0.45, self)
		return
	var bois: bool = r.collider is Arbre or r.collider is Piece and Pieces.matiere(r.collider.quoi) == "bois"
	Sons.joue(self, "fleche_bois" if bois else "fleche_sol", r.position, 0.0, randf_range(0.94, 1.06))
	if perdue and not f.has("feu"):
		Effets.poussiere_de_pose(partie.monde, r.position, 0.08)
