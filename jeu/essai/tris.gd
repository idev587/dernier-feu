extends SceneTree
func _init():
	for d in ["flore","falaises","nature","prehisto"]:
		for f in DirAccess.get_files_at("res://decor/"+d):
			if not f.ends_with(".res"): continue
			var m = load("res://decor/%s/%s" % [d,f])
			if not m is ArrayMesh: continue
			var s = RenderingServer.mesh_get_surface(m.get_rid(),0)
			var l = []
			for q in s.get("lods",[]): l.append([snappedf(q.edge_length,.001), q.index_data.size()/(2 if s.vertex_count<65536 else 4)/3])
			print(d,"/",f," tris ",s.index_count/3," som ",s.vertex_count," taille ",m.get_aabb().size.snapped(Vector3.ONE*.01)," lods ",l)
	quit()
