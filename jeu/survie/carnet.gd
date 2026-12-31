class_name Carnet
extends StaticBody3D
## Un vieux carnet posé sur des pierres. E pour le lire.

var numero := 0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	Modeles.pose(self, "carnet").visibility_range_end = 220.0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.62, 0.62, 0.56)
	c.shape = b
	c.position.y = 0.28
	add_child(c)
