class_name DernierFeu
extends StaticBody3D
## Le grand brasier, au bord du cratère. On lui apporte du bois et du fer, puis on rallume le dernier feu.
## Une fois allumé, il se voit de toute l'île, pour toujours.

const VEUT := {"planche": 200, "lingot": 20}

var partie: Partie
var donne := {"planche": 0, "lingot": 0}
var allume := false

var _bois: MeshInstance3D
var _flammes: Array[MeshInstance3D] = []
var _halo: MeshInstance3D
var _lumiere: OmniLight3D
var _etincelles: GPUParticles3D
var _fumee: GPUParticles3D
var _force := 0.0
var _t := 0.0


func _ready() -> void:
	name = "DernierFeu"
	collision_layer = 1
	collision_mask = 0
	Modeles.pose(self, "brasier").visibility_range_end = 900.0
	_bois = Modeles.pose(self, "buches")
	_bois.visibility_range_end = 400.0
	for s: Array in [[Pieces.cylindre(1.95, 0.34)[0], Vector3(0, 0.17, 0)], [Pieces.cylindre(1.0, 0.75)[0], Vector3(0, 0.70, 0)], [Pieces.cylindre(1.58, 1.0)[0], Vector3(0, 1.58, 0)]]:
		var c := CollisionShape3D.new()
		c.shape = s[0]
		c.position = s[1]
		add_child(c)
	for k in 3:
		var f := MeshInstance3D.new()
		f.mesh = Foyer.forme()
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.position = [Vector3(0, 1.7, 0), Vector3(0.42, 1.65, 0.25), Vector3(-0.38, 1.65, -0.30)][k]
		f.rotation.y = k * 1.1
		f.extra_cull_margin = 8.0
		_flammes.append(f)
		add_child(f)
	_halo = MeshInstance3D.new()                 # de loin, une lueur : on le voit depuis l'autre bout de l'île
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = preload("res://survie/lueur.gdshader")
	m.render_priority = 9
	q.material = m
	_halo.mesh = q
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.position.y = 4.2
	_halo.extra_cull_margin = 200.0
	add_child(_halo)
	_lumiere = OmniLight3D.new()
	_lumiere.light_color = Color(1.0, 0.62, 0.30)
	_lumiere.omni_range = 60.0
	_lumiere.position.y = 4.5
	add_child(_lumiere)
	montre()


func pret() -> bool:
	return donne.planche >= VEUT.planche and donne.lingot >= VEUT.lingot


func texte() -> String:
	return "" if allume else "Allumer le dernier feu" if pret() else "Nourrir le grand brasier"


func ligne() -> String:
	return "" if allume or pret() else "%d / %d planches   ·   %d / %d lingots de fer" % [donne.planche, VEUT.planche, donne.lingot, VEUT.lingot]


func agit() -> void:
	if allume:
		return
	if pret():
		enflamme()
		return
	var mis := false
	for quoi: String in VEUT:
		var n := mini(partie.inventaire.combien_de(quoi), VEUT[quoi] - donne[quoi])
		if n > 0 and partie.inventaire.retire(quoi, n):
			donne[quoi] += n
			mis = true
	if mis:
		Sons.joue(self, "pose_1", global_position, -6.0, 0.8)
		partie.joueur.get_node("Vue").frappe.geste("cueille")
	else:
		partie.tableau.dit("Il faut %d planches et %d lingots de fer" % [VEUT.planche - donne.planche, VEUT.lingot - donne.lingot])
	montre()


func enflamme() -> void:
	allume = true
	montre()
	partie.tableau.annonce("Le dernier feu brûle", "Tu es le nouveau gardien de l'île")
	Sons.joue(self, "impact", global_position, -8.0, 0.6, 30.0)
	partie.a_fait("dernier_feu")
	partie.progres.gagne(2500.0)
	partie.enregistre()


func montre() -> void:
	_bois.visible = donne.planche > 0
	_bois.scale = Vector3.ONE * lerpf(0.45, 1.0, float(donne.planche) / VEUT.planche)
	_bois.position.y = 1.35 * (1.0 - _bois.scale.y)
	if allume and _etincelles == null:
		_etincelles = Effets.grains(self, global_position + Vector3.UP * 3.0, 60, 3.4, Foyer.etincelle())
		_etincelles.finished.disconnect(_etincelles.queue_free)
		_etincelles.one_shot = false
		_etincelles.explosiveness = 0.0
		Effets.regle(_etincelles, {"boite": Vector3(0.9, 0.4, 0.9), "direction": Vector3.UP, "ouverture": 0.35, "vitesse": Vector2(2.0, 5.0), "taille": Vector2(2.0, 5.0), "gravite": -0.8, "frein": 0.6, "rebond": 0.0, "epaisseur": -100.0})
		_fumee = Effets.nuage(self, global_position + Vector3.UP * 6.0, 22, 9.0, Vector2(1.4, 2.4), 4.5, Vector3(0.6, 0.4, 0.6), Vector3.UP, Vector2(1.6, 2.8), Color(0.26, 0.25, 0.25, 0.16))
		_fumee.finished.disconnect(_fumee.queue_free)
		_fumee.one_shot = false
		_fumee.explosiveness = 0.0
		_fumee.process_material.set_shader_parameter("gravite", -0.5)


func _process(delta: float) -> void:
	_t += delta
	_force = move_toward(_force, 1.0 if allume else 0.0, delta * 0.25)
	var oui := _force > 0.01
	_halo.visible = oui
	_lumiere.visible = oui
	for k in 3:
		_flammes[k].visible = oui
		_flammes[k].scale = Vector3(2.6, 5.2 - k * 1.1, 2.6) * (0.25 + 0.75 * _force) * (1.0 + 0.05 * sin(_t * (3.1 + k)))
	if oui:
		_lumiere.light_energy = _force * lerpf(16.0, 5.0, Journee.lumieres().jour) * (1.0 + 0.10 * sin(_t * 9.0) + 0.08 * sin(_t * 14.3))
		(_halo.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("force", _force * (1.0 + 0.12 * sin(_t * 7.0)))


func donnees() -> Dictionary:
	return {"donne": donne, "allume": allume}


func reprend(d: Dictionary) -> void:
	if d.is_empty():
		return
	donne = d.donne
	allume = d.allume
	_force = 1.0 if allume else 0.0
	montre()
