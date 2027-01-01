class_name Regard
extends SkeletonModifier3D
## La tête suit du regard ce qui l'intéresse, par-dessus le geste en cours.

var vers := Vector2.ZERO                # de combien tourner la tête : côté, haut (radians)
var force := 0.0
var _ici := Vector2.ZERO
var _os := []                           # [numéro de l'os, sa part]


func regle(s: Skeleton3D, parts: Dictionary) -> void:
	for n: String in parts:
		_os.append([s.find_bone(n), parts[n]])


func _process_modification_with_delta(delta: float) -> void:
	_ici = _ici.lerp(vers * force, 1.0 - exp(-4.5 * delta))
	if _ici.length_squared() < 0.0001:
		return
	var s := get_skeleton()
	for o: Array in _os:
		if o[0] >= 0:
			s.set_bone_pose_rotation(o[0], Quaternion(Vector3.UP, _ici.x * o[1]) * Quaternion(Vector3.RIGHT, _ici.y * o[1]) * s.get_bone_pose_rotation(o[0]))
