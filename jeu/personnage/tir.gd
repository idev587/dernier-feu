class_name Tir
extends Node
## L'arc et l'arbalète : tendre, viser, lâcher, recharger, choisir ses flèches. Et la parade, avec une arme de mêlée.

signal tire(quoi: String)

var bande := 0.0                        # la corde : 0 au repos, 1 tendue à fond
var vise := 0.0                         # 0 : l'arme est basse, 1 : on regarde le long de la flèche
var recharge := 0.0                     # secondes avant de pouvoir tirer
var choisie := "fleche"
var pare := false                       # clic droit avec une lance, une épée ou une massue

var _tendait := false
var _dit := 0.0

@onready var frappe: Frappe = get_parent()


func partie() -> Partie:
	return frappe.partie


## Les flèches qu'on a pour cet outil, avec leur nombre.
func munitions() -> Array:
	return Armes.munitions(frappe.outil).filter(func(q: String) -> bool: return combien(q) > 0)


func combien(quoi: String) -> int:
	return partie().inventaire.combien_de(quoi) if partie() else 0


## La flèche posée sur la corde ("" : plus rien).
func encochee() -> String:
	if not Armes.tire(frappe.outil):
		return ""
	if choisie in Armes.munitions(frappe.outil) and combien(choisie) > 0:
		return choisie
	var l := munitions()
	return l[0] if not l.is_empty() else ""


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("tourner") and Armes.tire(frappe.outil) and Touches.en_jeu() and not frappe.construit:
		var l := munitions()
		if l.size() > 1:
			choisie = l[(l.find(encochee()) + 1) % l.size()]
			recharge = maxf(recharge, 0.35)
			Sons.joue_ici(self, "clic", -4.0)
			partie().tableau.dit("%s  ×%d" % [Objets.nom(choisie), combien(choisie)])
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_dit -= delta
	var m := frappe.bras.maniement
	var outil := frappe.outil
	var libre := Touches.en_jeu() and not frappe.joueur.fige and not frappe.construit and m.outil == outil and not m.range_
	var droit := libre and Input.is_action_pressed("annuler")
	pare = droit and Objets.famille(outil) in ["lance", "epee", "massue"]
	if not Armes.tire(outil):
		bande = 0.0
		_tendait = false
		vise = move_toward(vise, 1.0 if pare and not m.occupe() else 0.0, delta * 7.0)
		m.vise = vise
		frappe.vue.zoom = move_toward(frappe.vue.zoom, 0.0, delta * 5.0)
		return

	var f: Dictionary = Armes.TIR[outil]
	var arc := Objets.famille(outil) == "arc"
	recharge = maxf(recharge - delta, 0.0)
	var quoi := encochee()
	var appuie := libre and Input.is_action_pressed("frapper")
	vise = move_toward(vise, 1.0 if droit or arc and (appuie and quoi != "" or bande > 0.02) else 0.0, delta * 5.5)
	frappe.vue.zoom = move_toward(frappe.vue.zoom, 1.0 if droit else 0.0, delta * 5.0)
	if appuie and quoi == "" and _dit <= 0.0:
		_dit = 3.0
		partie().tableau.dit("Plus de flèches : il faut des branchages et du silex (B pour en fabriquer)")
	if arc:
		if appuie and recharge <= 0.0 and quoi != "":
			if not _tendait:
				_tendait = true
				Sons.joue_ici(self, "arc_tend")
			bande = minf(bande + delta / f.tend, 1.0)
		elif _tendait:
			_tendait = false
			if libre and bande > 0.28:
				lache(quoi, lerpf(0.35, 1.0, smoothstep(0.28, 1.0, bande)), f)
			else:
				bande = 0.0
		elif bande > 0.0:
			bande = move_toward(bande, 0.0, delta * 9.0)
	else:
		bande = 0.0 if recharge > 0.12 * f.recharge else 1.0                # la corde est remise à la fin
		if appuie and recharge <= 0.0 and quoi != "":
			lache(quoi, 1.0, f)
	m.vise = vise
	m.bande = bande


func lache(quoi: String, force: float, f: Dictionary) -> void:
	var c := frappe.vue.camera
	partie().inventaire.retire(quoi, 1)
	partie().inventaire.use()
	var ecart := lerpf(0.020, 0.0020, vise) + frappe.joueur.vitesse_au_sol() * 0.0011
	if Objets.famille(frappe.outil) == "arc":
		ecart = lerpf(0.030, 0.0035, force) + frappe.joueur.vitesse_au_sol() * 0.0011
	var sens := (-c.global_basis.z + c.global_basis.x * randfn(0.0, ecart) + c.global_basis.y * randfn(0.0, ecart)).normalized()
	var d_ou := c.global_position + sens * 0.25 - c.global_basis.y * 0.05 + c.global_basis.x * 0.02
	Fleche.lance(partie(), quoi, d_ou, sens * f.vite * force + Vector3.UP * 0.9, f.fort * force * partie().inventaire.rendement())
	recharge = f.recharge
	bande = 0.0
	var arc := Objets.famille(frappe.outil) == "arc"
	Sons.joue_ici(self, "arc_lache" if arc else "arbalete")
	frappe.vue.tremble(0.10 if arc else 0.24)
	frappe.vue.recul_champ = 0.02 if arc else 0.04
	frappe.bras.maniement.recule(0.5 if arc else 1.3)
	if not arc:
		get_tree().create_timer(0.30, false).timeout.connect(func() -> void:
			if Objets.famille(frappe.outil) == "arbalete":
				Sons.joue_ici(self, "recharge")
				frappe.bras.maniement.recharge(f.recharge - 0.35))
	tire.emit(quoi)
