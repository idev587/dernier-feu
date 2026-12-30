extends SceneTree
## Les dimensions de chaque rocher, pour bien l'asseoir par terre (lu par atelier/outils/carte.py).
func _init():
	var r := {}
	for f in Scans.fichiers():
		var n: Node = load(f).instantiate()
		var b: AABB = n.get_node("Pierre").mesh.get_aabb()
		r[f.get_file().get_basename()] = [b.position.x, b.position.y, b.position.z, b.size.x, b.size.y, b.size.z]
		n.free()
	for e in ["moussu", "bloc", "piton", "arche"]:
		var n: Node = Decor.cree(e)
		var b: AABB = n.get_node("Pierre").mesh.get_aabb()
		r[e] = [b.position.x, b.position.y, b.position.z, b.size.x, b.size.y, b.size.z]
		n.free()
	var f := FileAccess.open("res://.essais/boites.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(r))
	f.close()
	for k in r: print(k, " ", Vector3(r[k][3], r[k][4], r[k][5]).snapped(Vector3.ONE * .01), " bas ", snappedf(r[k][1], .01))
	quit()
