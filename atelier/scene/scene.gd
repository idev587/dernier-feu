extends SceneTree
# godot --path /atelier/scene -s res://scene.gd -- mode sortie taille  arbre,x,z,rot,ech ... | cam x,y,z cx,cy,cz fov
const A := "/atelier/arbres/"
const ARB := {
	"chene": {"e": "chene", "f": "chene", "m": .52, "h": 2.2, "t": Color(1, 1, 1), "t2": Color(1.0, .98, .84)},
	"erable": {"e": "erable", "f": "erable", "m": .34, "h": .9, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .82)},
	"bouleau": {"e": "bouleau", "f": "bouleau", "m": .30, "h": .5, "t": Color(1, 1, 1), "t2": Color(1.0, .96, .78)},
	"saule": {"e": "saule", "f": "saule", "m": .42, "h": 1.4, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80)},
	"cerisier": {"e": "cerisier", "f": "cerisier", "m": .28, "h": .6, "t": Color(1, 1, 1), "t2": Color(1.0, .90, .95), "tr": .55},
	"pommier": {"e": "pommier", "f": "pommier", "m": .32, "h": .6, "t": Color(1, 1, 1), "t2": Color(1.0, .98, .84)},
	"vieux": {"e": "chene", "f": "vieux", "m": .66, "h": 3.4, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .82)},
	"hetre": {"e": "hetre", "f": "hetre", "m": .40, "h": 1.6, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .82)},
	"jacaranda": {"e": "jacaranda", "f": "jacaranda", "m": .20, "h": .5, "t": Color(1, 1, 1), "t2": Color(.92, .90, 1.0), "tr": .55},
	"acacia": {"e": "acacia", "f": "acacia", "m": .10, "h": .4, "t": Color(1, 1, 1), "t2": Color(1.0, .95, .74)},
	"palmier_1": {"e": "palmier", "f": "palme", "m": .0, "h": .1, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80)},
	"palmier_2": {"e": "palmier", "f": "palme", "m": .0, "h": .1, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80)},
	"aride": {"e": "mort", "f": "mort", "m": .0, "h": .1, "t": Color(1, 1, 1), "t2": Color(1, 1, 1)},
	"cactus": {"e": "cactus", "f": "mort", "m": .0, "h": .1, "t": Color(1, 1, 1), "t2": Color(1, 1, 1)},
	"buisson": {"e": "hetre", "f": "hetre", "m": .0, "h": .1, "t": Color(.86, .92, .86), "t2": Color(1.0, .97, .80)},
	"hibiscus": {"e": "hetre", "f": "hibiscus", "m": .0, "h": .1, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .86)},
	"roseaux": {"e": "hetre", "f": "roseau", "m": .0, "h": .1, "t": Color(1, 1, 1), "t2": Color(1.0, .96, .76)},
	"geant": {"e": "sequoia", "f": "sequoia", "m": .20, "h": 1.6, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80), "tr": .45},
	"sequoia": {"e": "sequoia", "f": "sequoia", "m": .10, "h": .6, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80), "tr": .45},
	"jungle_1": {"e": "jungle", "f": "jungle", "m": .45, "h": 2.6, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80)},
	"jungle_2": {"e": "jungle", "f": "jungle", "m": .55, "h": 3.0, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80)},
	"elance": {"e": "elance", "f": "elance", "m": .30, "h": 1.0, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .78)},
	"arborescente_1": {"e": "fibre", "f": "fronde", "m": .20, "h": 1.0, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80)},
	"arborescente_2": {"e": "fibre", "f": "fronde", "m": .20, "h": 1.0, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80)},
	"cycas_1": {"e": "fibre", "f": "cycas", "m": .0, "h": .1, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80), "tr": .45},
	"cycas_2": {"e": "fibre", "f": "cycas", "m": .0, "h": .1, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80), "tr": .45},
	"cycas_bas": {"e": "fibre", "f": "cycas", "m": .0, "h": .1, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80), "tr": .45},
	"fougere_geante": {"e": "fibre", "f": "fronde", "m": .0, "h": .1, "t": Color(1, 1, 1), "t2": Color(1.0, .97, .80)},
	"bananier": {"e": "jungle", "f": "banane", "m": .0, "h": .1, "t": Color(.75, 1.0, .6), "t2": Color(1.0, .97, .80), "tr": .70},
	"dore": {"e": "erable", "f": "dore", "m": .34, "h": .9, "t": Color(1, 1, 1), "t2": Color(1.0, .88, .80), "tr": .6},
}
const ROC := {
	"moussu": {"t": Color(.60, .60, .58), "t2": Color(.70, .66, .58), "l": .45},
	"bloc": {"t": Color(.54, .56, .58), "t2": Color(.64, .62, .58), "l": .30},
	"dalles": {"t": Color(.80, .68, .50), "t2": Color(.70, .56, .42), "s": .80, "l": .20},
	"dressee": {"t": Color(.50, .54, .58), "t2": Color(.60, .60, .58), "s": .25, "l": .85},
	"galets": {"v": 1.0, "l": .10, "ec": .55},
	"fleuri": {"t": Color(.66, .62, .56), "t2": Color(.74, .66, .54), "l": .4},
	"arche": {"t": Color(.84, .70, .52), "t2": Color(.74, .60, .46), "s": .55, "l": .25, "ec": 1.2},
	"piton": {"t": Color(.62, .62, .62), "t2": Color(.72, .67, .60), "s": .45, "l": .40, "ec": 1.2},
}
var racine := Node3D.new()
var texs := {}
var modeles := {}
var qualite := 1.0

func tex(n: String, normale := false) -> Texture2D:
	if not texs.has(n):
		var im := Image.load_from_file(n)
		im.generate_mipmaps(normale)
		texs[n] = ImageTexture.create_from_image(im)
	return texs[n]

func matiere_feuilles(nom: String, d: Dictionary, ou := A) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://feuillage.gdshader")
	m.set_shader_parameter("couleur", tex(ou + nom + "_couleur.png"))
	m.set_shader_parameter("relief", tex(ou + nom + "_relief.png"))
	m.set_shader_parameter("teinte", d.t)
	m.set_shader_parameter("teinte2", d.t2)
	m.set_shader_parameter("traverse", d.get("tr", .62))
	if nom == "mort":
		m.set_shader_parameter("traverse", 0.0)
		m.set_shader_parameter("seuil", .25)
	return m

func modele(nom: String) -> Mesh:
	if modeles.has(nom): return modeles[nom]
	if ROC.has(nom.split("-")[0]): return roche(nom)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(A + nom + ".glb", st)
	var sc := doc.generate_scene(st)
	var mi: MeshInstance3D = sc.find_children("*", "MeshInstance3D", true, false)[0]
	var me := mi.mesh as ArrayMesh
	var d: Dictionary = ARB[nom]
	for i in me.get_surface_count():
		var n := me.surface_get_material(i).resource_name
		var m: ShaderMaterial
		if n == "bois":
			m = ShaderMaterial.new()
			m.shader = load("res://ecorce.gdshader")
			var b: String = A + "ecorce_" + d.e
			m.set_shader_parameter("couleur", tex(b + "_couleur.png"))
			m.set_shader_parameter("relief", tex(b + "_relief.png", true))
			m.set_shader_parameter("orm", tex(b + "_orm.png"))
			m.set_shader_parameter("mousse", tex("/jeu/monde/mousse_couleur.png"))
			m.set_shader_parameter("force_mousse", d.m)
			m.set_shader_parameter("haut_mousse", d.h)
		elif n == "fruits":
			var fm := StandardMaterial3D.new()
			fm.albedo_color = Color(.50, .035, .028)
			fm.roughness = .32
			fm.rim_enabled = true
			fm.rim = .06
			me.surface_set_material(i, fm)
			continue
		else:
			if n == "lianes":
				m = matiere_feuilles("liane", {"t": Color.WHITE, "t2": Color(1.0, .97, .80)})
			elif n == "seches":
				m = matiere_feuilles(d.f, {"t": Color(1.55, .86, .62), "t2": Color(1.35, .92, .70), "tr": .3})
			else:
				m = matiere_feuilles("mort" if n == "mort" else d.f, d if n != "mort" else {"t": Color(.95, .92, .86), "t2": Color(.75, .72, .68)})
		me.surface_set_material(i, m)
	modeles[nom] = me
	return me

func roche(nom: String) -> Mesh:
	var P := "/atelier/rochers/"
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(P + nom + ".glb", st)
	var sc := doc.generate_scene(st)
	var me := (sc.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh as ArrayMesh
	var d: Dictionary = ROC[nom.split("-")[0]]
	for i in me.get_surface_count():
		var n := me.surface_get_material(i).resource_name
		if n != "pierre":
			var f := matiere_feuilles(n, {"t": Color.WHITE, "t2": Color(1.0, .97, .85), "tr": .30}, P)
			me.surface_set_material(i, f)
			continue
		var m := ShaderMaterial.new()
		m.shader = load("res://rocher.gdshader")
		m.set_shader_parameter("relief", tex(P + nom + "_relief.png", true))
		m.set_shader_parameter("masques", tex(P + nom + "_masques.png"))
		for k in ["pierre_a", "pierre_b"]:
			m.set_shader_parameter(k, tex(P + k + "_couleur.png"))
			m.set_shader_parameter(k + "_n", tex(P + k + "_relief.png", true))
		m.set_shader_parameter("mousse", tex("/jeu/monde/mousse_couleur.png"))
		m.set_shader_parameter("mousse_n", tex("/jeu/monde/mousse_relief.png", true))
		if d.has("t"):
			m.set_shader_parameter("teinte", d.t)
			m.set_shader_parameter("teinte2", d.t2)
		m.set_shader_parameter("strates", d.get("s", 0.0))
		m.set_shader_parameter("lichen", d.get("l", .5))
		m.set_shader_parameter("varie", d.get("v", 0.0))
		m.set_shader_parameter("echelle", d.get("ec", .85))
		me.surface_set_material(i, m)
	modeles[nom] = me
	return me

func plante(nom: String, x: float, z: float, rot := 0.0, ech := 1.0) -> void:
	var m := MeshInstance3D.new()
	m.mesh = modele(nom)
	m.position = Vector3(x, 0, z)
	m.rotation.y = deg_to_rad(rot)
	m.scale = Vector3.ONE * ech
	racine.add_child(m)

func bonhomme(x: float, z: float) -> void:
	# repère d'échelle : une silhouette de 1,75 m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(.34, .36, .40)
	mat.roughness = .9
	for p in [[.105, 1.63, .25, 0, 1.0, 1.1], [.05, 1.49, .2, 0, 1.0, 1.0], [.17, 1.24, .56, 0, 1.12, .66], [.155, .98, .40, 0, 1.08, .72], [.082, .50, .98, -.095, 1.0, 1.0], [.082, .50, .98, .095, 1.0, 1.0], [.050, 1.10, .72, -.235, 1.0, 1.0], [.050, 1.10, .72, .235, 1.0, 1.0], [.05, .045, .26, -.10, 1.0, 1.0, 1], [.05, .045, .26, .10, 1.0, 1.0, 1]]:
		var c := MeshInstance3D.new()
		var k := CapsuleMesh.new()
		k.radius = p[0]
		k.height = p[2]
		c.mesh = k
		c.material_override = mat
		c.position = Vector3(x + p[3], p[1], z + (.05 if p.size() > 6 else 0.0))
		c.scale = Vector3(p[4], 1, p[5])
		if p.size() > 6: c.rotation.x = PI / 2
		elif p[2] == .72: c.rotation.z = .07 * signf(p[3])
		racine.add_child(c)

func herbe(cx: float, cz: float, larg: float, prof: float, nb: int) -> void:
	# Touffes d'herbe, seulement pour la photo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	seed(5)
	for i in 9:
		var an := randf() * TAU
		var p := Vector3(cos(an), 0, sin(an)) * randf_range(0, .09)
		var h := randf_range(.07, .17)
		var d := Vector3(cos(an + randf_range(-1, 1)), 0, sin(an)) * h * randf_range(.2, .7)
		var c := Vector3(-d.z, 0, d.x).normalized() * randf_range(.003, .0055)
		var pts := []
		for k in 4:
			var f := k / 3.0
			pts.append([p + Vector3.UP * h * f * (1.0 - .15 * f) + d * f * f, c * (1.0 - f * .95), f])
		for k in 3:
			for q in [[k, -1], [k, 1], [k + 1, 1], [k, -1], [k + 1, 1], [k + 1, -1]]:
				st.set_normal((Vector3.UP + d * 2.0).normalized())
				st.set_color(Color(pts[q[0]][2], randf(), 0))
				st.add_vertex(pts[q[0]][0] + pts[q[0]][1] * q[1])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = nb
	for i in nb:
		var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(.6, 1.35))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cx + randf_range(-larg, larg), 0, cz + randf_range(-prof, prof))))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; render_mode cull_disabled; varying vec3 nv; varying vec3 pp; void vertex(){ nv = normalize((MODELVIEW_MATRIX * vec4(0.0,1.0,0.0,0.0)).xyz); pp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; } float al(vec2 p){ p = fract(p*vec2(123.34,345.45)); p += dot(p,p+34.345); return fract(p.x*p.y);} float br(vec2 p){ vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(al(i),al(i+vec2(1,0)),f.x),mix(al(i+vec2(0,1)),al(i+vec2(1,1)),f.x),f.y);} void fragment(){ NORMAL = nv; float z = br(pp.xz*0.35)*0.6+br(pp.xz*1.7)*0.4; vec3 c = mix(vec3(0.055,0.13,0.022), vec3(0.17,0.24,0.045), z); ALBEDO = c * mix(0.35, 1.25, COLOR.r); BACKLIGHT = c * COLOR.r * 0.6; ROUGHNESS = 0.8; SPECULAR = 0.15; }"
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	racine.add_child(mi)

func _initialize() -> void:
	root.add_child(racine)
	var a := OS.get_cmdline_user_args()
	var brume := Color(.66, .72, .74)
	var ciel := Sky.new()
	var cm := ShaderMaterial.new()
	cm.shader = load("res://ciel.gdshader")
	cm.set_shader_parameter("brume", Color(.72, .77, .80))
	ciel.sky_material = cm
	ciel.radiance_size = Sky.RADIANCE_SIZE_32
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = ciel
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.0
	e.ambient_light_color = Color(1.0, .95, .84)
	e.ambient_light_sky_contribution = .55
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.0
	e.tonemap_white = 7.0
	e.ssao_enabled = true
	e.ssao_radius = .8
	e.ssao_intensity = 2.0
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_density = .006
	e.fog_light_color = brume
	e.fog_sky_affect = .25
	e.fog_sun_scatter = .15
	e.glow_enabled = true
	e.glow_intensity = .30
	var we := WorldEnvironment.new()
	we.environment = e
	racine.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, 52, 0)
	sol.light_color = Color(1.0, .93, .82)
	sol.light_energy = 2.1
	sol.shadow_enabled = true
	sol.shadow_blur = 1.2
	sol.shadow_bias = .04
	sol.shadow_normal_bias = 1.0
	sol.directional_shadow_max_distance = 110
	racine.add_child(sol)
	# lumière renvoyée par l'herbe, douce et sans ombre
	var renvoi := DirectionalLight3D.new()
	renvoi.rotation_degrees = Vector3(55, -10, 0)
	renvoi.light_color = Color(.95, 1.0, .70)
	renvoi.light_energy = .28
	renvoi.light_specular = 0.0
	renvoi.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	racine.add_child(renvoi)
	var t := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(600, 600)
	t.mesh = pm
	var tm := ShaderMaterial.new()
	tm.shader = load("res://terre.gdshader")
	for k in ["mousse", "terre"]:
		tm.set_shader_parameter(k, tex("/jeu/monde/%s_couleur.png" % k))
		tm.set_shader_parameter(k + "_n", tex("/jeu/monde/%s_relief.png" % k, true))
	t.material_override = tm
	racine.add_child(t)
	var cam := Camera3D.new()
	cam.near = .05
	cam.far = 500
	racine.add_child(cam)
	cam.make_current()
	root.msaa_3d = Viewport.MSAA_4X
	root.scaling_3d_scale = float(OS.get_environment("ECH")) if OS.has_environment("ECH") else 1.0
	var n := 0
	for i in range(1, a.size()):
		var v := a[i].split(",")
		match v[0]:
			"cam":
				cam.fov = float(v[7])
				cam.look_at_from_position(Vector3(float(v[1]), float(v[2]), float(v[3])), Vector3(float(v[4]), float(v[5]), float(v[6])))
				for k in 3: await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(a[0].replace(".png", "_%d.png" % n))
				n += 1
			"homme": bonhomme(float(v[1]), float(v[2]))
			"herbe": herbe(float(v[1]), float(v[2]), float(v[3]), float(v[4]), int(v[5]))
			"soleil": sol.rotation_degrees = Vector3(float(v[1]), float(v[2]), 0)
			"brume": e.fog_density = float(v[1])
			"expo": e.tonemap_exposure = float(v[1])
			"ambiance": e.ambient_light_energy = float(v[1])
			"vide":
				for c in racine.get_children():
					if c is MeshInstance3D and c != t: c.queue_free()
			_: plante(v[0], float(v[1]), float(v[2]), float(v[3]) if v.size() > 3 else 0.0, float(v[4]) if v.size() > 4 else 1.0)
	quit()
