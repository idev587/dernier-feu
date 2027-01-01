extends SceneTree
## Tout ce qu'on tient dans la main bouge-t-il sans à-coup, et les mains restent-elles sur le manche ?
##   gdl /jeu --fixed-fps 120 -s res://essai/gestes.gd
var p: Personnage
var bras: Bras
var vue: Vue
var mauvais := 0

func _initialize() -> void:
	Touches.essai = true
	var sol := StaticBody3D.new(); var f := CollisionShape3D.new(); f.shape = WorldBoundaryShape3D.new(); sol.add_child(f); root.add_child(sol)
	p = load("res://personnage/personnage.tscn").instantiate(); root.add_child(p)
	vue = p.get_node("Vue"); bras = vue.get_node("Camera/Bras")
	await process_frame
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for outil: String in ["pioche", "hache", "pioche_fer", "hache_fer", "faucille", "flambeau", "seau", "arrosoir", "pelle", "machette", "gourde", "lampe", "hache_acier"]:
		tiens(outil); await mesure(outil, "sortir", 0.8)
		await mesure(outil, "repos", 0.6)
		if Objets.famille(outil) != "seau":
			vue.frappe.commence(); await mesure(outil, "un coup", 1.3)
			vue.frappe._tenu = true; await mesure(outil, "3 coups de suite", 2.6); vue.frappe._tenu = false; await mesure(outil, "fin", 1.0)
		else:
			for g in ["plonge", "verse", "boit"]: vue.frappe.geste(g); await mesure(outil, g, 1.3)
		vue.frappe.geste("cueille"); await mesure(outil, "cueillir", 0.9)
		Input.action_press("avance"); await mesure(outil, "marcher", 1.2)
		Input.action_press("courir"); await mesure(outil, "courir", 1.6)
		if Objets.famille(outil) != "seau": vue.frappe.commence(); await mesure(outil, "frapper en courant", 1.2)
		Input.action_release("courir"); Input.action_release("avance"); await mesure(outil, "s'arrêter", 0.6)
		vue.souris += Vector2(300, 60); await mesure(outil, "tourner la tête", 0.6)
	tiens(""); await mesure("rien", "ranger", 0.8)
	print("TOUT EST BON" if mauvais == 0 else "%d PROBLÈMES" % mauvais)
	quit()

func tiens(o: String) -> void:
	vue.frappe.outil = o; bras.prend(o)

## Regarde l'outil image par image : aucune image ne doit s'écarter d'un coup de la courbe des précédentes.
func mesure(outil: String, quoi: String, duree: float) -> void:
	var m := bras.maniement
	var tetes := []; var mains := [[], []]; var pire := 0.0; var ou := 0.0; var lache := 0.0; var vifs := []; var temps_ := []; var quand := ""; var dur := 0.0
	var t := 0.0; var vu := m.outil
	while t < duree:
		await process_frame
		t += 1.0 / 120.0
		if m.outil == "": continue
		if m.outil != vu:                       # l'outil a changé, sous l'écran : on repart de zéro
			vu = m.outil; tetes.clear(); vifs.clear(); temps_.clear(); mains[0].clear(); mains[1].clear()
		var coup: Coup.Geste = vue.frappe._gestes[1.0]              # pendant le coup lui-même, l'outil a le droit d'aller très vite
		vifs.append(coup != null and absf(vue.frappe._depuis[1.0] - coup.contact) < 0.13)
		temps_.append("geste %.3f choc %.3f" % [m._t, vue.frappe._depuis[1.0] - (coup.contact if coup else 0.0)])
		tetes.append(m.place * Vector3(0, 0.34, 0) if m.outil == outil else null)
		for c in bras.cotes:
			var os: Transform3D = bras.squelette.get_bone_global_pose(c.os["main"])
			mains[0 if c.signe < 0 else 1].append(os.origin)
			if c.tient >= 1.0:
				var creux: Vector3 = os * Vector3(0, Bras.CREUX.x, -Bras.CREUX.y)
				var voulu: Vector3 = m.place * Vector3(0, m.droite if c.signe > 0 else Maniement.GAUCHE, 0)
				lache = maxf(lache, creux.distance_to(voulu))
	for serie in [tetes, mains[0], mains[1]]:
		for i in range(2, serie.size()):
			if serie[i] == null or serie[i - 1] == null or serie[i - 2] == null: continue
			var saut: float = (serie[i] - 2.0 * serie[i - 1] + serie[i - 2]).length()        # changement de vitesse d'une image à l'autre
			if vifs[i]: dur = maxf(dur, saut)
			elif saut > pire: pire = saut; ou = i / 120.0; quand = temps_[i]
	var mal := pire > ((0.030 if quoi == "frapper en courant" else 0.025) if vue.frappe._gestes[1.0] != null and Objets.famille(outil) != "seau" and vue.frappe._depuis[1.0] < 3.0 else 0.013) or dur > 0.110 or lache > 0.004
	if mal: mauvais += 1
	print("%-11s %-20s à-coup %5.1f mm à %.2f s   coup %5.1f mm   main hors du manche %4.1f mm%s" % [outil, quoi, pire * 1000, ou, dur * 1000, lache * 1000, "   <<< " + quand if mal else ""])
