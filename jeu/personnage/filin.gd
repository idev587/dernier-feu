class_name Filin
extends MeshInstance3D
## La corde du grappin : un fil tendu de la main au crochet.

var joueur: Personnage
var bout := Vector3.ZERO


static func tend(joueur_: Personnage, bout_: Vector3) -> Filin:
	var f := Filin.new()
	f.joueur = joueur_
	f.bout = bout_
	f.top_level = true
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var c := CylinderMesh.new()
	c.top_radius = 0.009
	c.bottom_radius = 0.009
	c.height = 1.0
	c.radial_segments = 5
	c.rings = 1
	f.mesh = c
	f.material_override = Modeles.matiere("corde")
	joueur_.add_child(f)
	return f


func _process(_delta: float) -> void:
	if joueur.crochet == Vector3.INF:
		queue_free()
		return
	var v: Camera3D = joueur.get_node("Vue/Camera")
	var de := v.global_position - v.global_basis.y * 0.34 + v.global_basis.x * 0.16 - v.global_basis.z * 0.30
	var sens := bout - de
	var y := sens.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	global_transform = Transform3D(Basis(x, sens, x.cross(y)), (de + bout) * 0.5)
