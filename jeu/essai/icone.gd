extends SceneTree
## Fabrique les images de l'inventaire et de la construction à partir des vrais modèles.
##   gd /jeu -s res://essai/icone.gd -- [noms séparés par des virgules]
const CIEL := Color(0.75, 0.83, 1.0)
var v: SubViewport
var c: Camera3D

# objet → [tourne (degrés), penche, zoom]
const POSES := {"fleche": [Vector3(38, -45, 0), 1.0], "fleche_fer": [Vector3(38, -45, 0), 1.0], "fleche_narco": [Vector3(38, -45, 0), 1.0], "fleche_feu": [Vector3(38, -45, 0), 1.0], "fleche_grappin": [Vector3(38, -45, 0), 1.0],
	"lance": [Vector3(0, 118, -44), 0.92, -42.0], "lance_fer": [Vector3(0, 118, -44), 0.92, -42.0], "massue": [Vector3(0, 118, -44), 0.92, -42.0], "epee": [Vector3(0, 118, -44), 0.92, -42.0], "epee_acier": [Vector3(0, 118, -44), 0.92, -42.0], "epee_etoile": [Vector3(0, 118, -44), 0.92, -42.0], "epee_feu": [Vector3(0, 118, -44), 0.92, -42.0],
	"hache_parfaite": [Vector3(0, 118, -44), 0.86, -42.0], "pioche_parfaite": [Vector3(0, 118, -44), 0.94, -42.0], "arc": [Vector3(0, 110, -42), 0.95], "arc_acier": [Vector3(0, 110, -42), 0.95], "arbalete": [Vector3(58, -140, 0), 0.95], "arbalete_acier": [Vector3(58, -140, 0), 0.95], "selle": [Vector3(0, -40, 0), 1.0], "selle_acier": [Vector3(0, -40, 0), 1.0], "planeur": [Vector3(25, 20, 0), 1.0],
	"hache_acier": [Vector3(0, 118, -44), 0.86, -42.0], "pioche_acier": [Vector3(0, 118, -44), 0.94, -42.0], "pelle": [Vector3(0, 35, 0), 0.94, -42.0], "machette": [Vector3(0, 118, 0), 1.0, -42.0], "gourde": [Vector3(0, 30, 0), 1.0], "lampe": [Vector3(0, 30, 0), 1.0], "tenue": [Vector3(0, 25, 0), 1.0], "tenue_renforcee": [Vector3(0, 25, 0), 1.0],
	"hache": [Vector3(0, 118, -44), 0.86, -42.0], "pioche": [Vector3(0, 118, -44), 0.94, -42.0], "faucille": [Vector3(0, 118, -34), 1.0, -38.0], "seau": [Vector3(0, 25, 0), 1.05], "flambeau": [Vector3(0, 30, -30), 0.94, -34.0], "hache_fer": [Vector3(0, 118, -44), 0.86, -42.0], "pioche_fer": [Vector3(0, 118, -44), 0.94, -42.0], "arrosoir": [Vector3(0, 120, 0), 1.0], "hache_etoile": [Vector3(0, 118, -44), 0.86, -42.0], "pioche_etoile": [Vector3(0, 118, -44), 0.94, -42.0], "longue_vue": [Vector3(0, 30, -50), 1.0], "vieux_plan": [Vector3(0, 35, 28), 1.0], "etabli": [Vector3(0, 15, 0), 1.0], "coquille": [Vector3(38, 0, 0), 1.0], "perle": [Vector3(38, 0, 0), 1.0], "epouvantail": [Vector3(0, 25, 0), 1.0], "etagere": [Vector3(0, 10, 0), 1.0], "chaise": [Vector3(0, 0, 0), 1.0], "four": [Vector3(0, 10, 0), 1.0],
	"ble": [Vector3(0, 35, 35), 1.0], "fibre": [Vector3(0, 30, 22), 1.0], "patate": [Vector3(0, 20, 62), 1.0], "patate_cuite": [Vector3(0, 20, 62), 1.0], "mais": [Vector3(0, 25, 25), 1.0], "mais_grille": [Vector3(0, 25, 25), 1.0], "carotte": [Vector3(0, 30, 20), 1.0],
	"porte": [Vector3(0, -20, 0), 1.0], "coffre": [Vector3(0, 15, 0), 1.0]}

func _init() -> void:
	v = SubViewport.new()
	v.size = Vector2i(512, 512); v.transparent_bg = true; v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.msaa_3d = Viewport.MSAA_4X
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; v.scaling_3d_scale = 1.0      # FSR 2 (réglage du jeu) efface la transparence
	root.add_child(v)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = CIEL; e.ambient_light_energy = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.15
	var we := WorldEnvironment.new(); we.environment = e; v.add_child(we)
	var s := DirectionalLight3D.new(); s.light_color = Color(1.0, 0.93, 0.82); s.light_energy = 1.45; s.shadow_enabled = true
	s.rotation_degrees = Vector3(-48, 60, 0); s.directional_shadow_max_distance = 30.0; v.add_child(s)
	c = Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; v.add_child(c)
	c.look_at_from_position(Vector3(0.45, 0.55, 0.80) * 12.0, Vector3.ZERO)
	var a := OS.get_cmdline_user_args()
	var voulus: PackedStringArray = a[0].split(",") if a.size() > 0 else PackedStringArray()
	for q: String in Objets.FICHES:
		if Objets.FICHES[q].has("modele") and (voulus.is_empty() or q in voulus):
			await image(q, Modeles.forme(Objets.FICHES[q].modele, Objets.FICHES[q].get("teinte", Color.WHITE)), q)
	if voulus.is_empty() or "gland" in voulus: await image("gland", Modeles.forme("ob_gland"), "gland")
	for q: String in Pieces.ORDRE:
		if voulus.is_empty() or "piece_" + q in voulus: await image("piece_" + q, Pieces.forme(q), q)
	quit()

func image(nom: String, forme: Mesh, pose: String) -> void:
	var m := MeshInstance3D.new(); m.mesh = forme; m.lod_bias = 100; v.add_child(m)
	var p: Array = POSES.get(pose, [Vector3(0, 0, 0), 1.0])
	m.rotation_degrees = p[0]
	if p.size() > 2: m.basis = Basis(c.global_basis.z, deg_to_rad(p[2])) * m.basis
	# cadrage : on projette tous les points
	var lo := Vector2.INF; var hi := -Vector2.INF
	var vers := c.global_basis.inverse() * m.basis
	for i in forme.get_surface_count():
		for q: Vector3 in forme.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if nom in ["hache", "pioche", "flambeau", "hache_fer", "pioche_fer", "hache_etoile", "pioche_etoile"] and q.y < 0.05: continue      # le bas du manche sort de l'image : la tête est plus grosse
			if nom.begins_with("piece_fondation") and q.y < -1.1 or nom == "piece_lanterne" and q.y < 1.35 or nom == "piece_lampe_etoile" and q.y < 1.30 or nom in ["piece_mortier", "piece_etabli"] and q.y < 0.0 or nom in ["piece_barriere", "piece_torche", "piece_parcelle", "piece_compost", "piece_puits", "piece_lanterne", "piece_marmite", "piece_epouvantail"] and q.y < -0.35: continue
			var r: Vector3 = vers * q; lo = lo.min(Vector2(r.x, r.y)); hi = hi.max(Vector2(r.x, r.y))
	var milieu := (lo + hi) / 2.0
	m.position = -(c.global_basis.x * milieu.x + c.global_basis.y * milieu.y)
	c.size = maxf(hi.x - lo.x, hi.y - lo.y) * 1.06 / p[1]
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.fix_alpha_edges()
	im.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	im.save_png("res://interface/objets/%s.png" % nom)
	m.free()
