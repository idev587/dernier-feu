extends SceneTree
## Range les gestes calculés par atelier/outils/gestes.py dans decor/betes/*_gestes.res.   gdl /jeu -s res://outils/gestes.gd
func _init() -> void:
	for bete in ["vache", "taureau", "veau", "poule", "coq", "poussin", "raptor"]:
		var f := "res://.essais/gestes_%s.json" % bete
		if not FileAccess.file_exists(f):
			continue
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f))
		var l := AnimationLibrary.new()
		for nom: String in j.gestes:
			var g: Dictionary = j.gestes[nom]
			var a := Animation.new()
			a.length = g.duree
			a.loop_mode = Animation.LOOP_LINEAR if g.boucle else Animation.LOOP_NONE
			a.set_meta("vitesse", float(g.vitesse))
			var n := int(g.images) - 1
			# chaque geste parle de tous les os, sinon ceux du geste d'avant restent de travers
			for i in j.os.size():
				var os: String = j.os[i]
				var p := a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(p, "Skeleton3D:" + os)
				var v: Array = g.rot.get(os, [[0, 0, 0, 1]])
				for k in v.size():
					a.rotation_track_insert_key(p, g.duree * k / n, Quaternion(v[k][0], v[k][1], v[k][2], v[k][3]).normalized())
				p = a.add_track(Animation.TYPE_POSITION_3D)
				a.track_set_path(p, "Skeleton3D:" + os)
				v = g.pos.get(os, [j.repos[i]])
				for k in v.size():
					a.position_track_insert_key(p, g.duree * k / n, Vector3(v[k][0], v[k][1], v[k][2]))
			l.add_animation(nom, a)
		var e := ResourceSaver.save(l, "res://decor/betes/%s_gestes.res" % bete, ResourceSaver.FLAG_COMPRESS)
		print(bete, " ", l.get_animation_list().size(), " gestes ", e)
	quit()
