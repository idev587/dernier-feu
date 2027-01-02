class_name Armes
## Ce que font les armes et les outils quand on frappe une bête, et les flèches.

# nom → [dégâts, torpeur, portée en mètres]. Ce qui n'est pas là vaut comme sa famille.
const COUPS := {
	"": [7.0, 3.0, 1.75], "hache": [18.0, 0.0, 2.35], "pioche": [15.0, 0.0, 2.35], "faucille": [14.0, 0.0, 2.35], "pelle": [13.0, 2.0, 2.35], "flambeau": [9.0, 0.0, 2.35],
	"hache_fer": [28.0, 0.0, 2.35], "pioche_fer": [24.0, 0.0, 2.35], "hache_acier": [38.0, 0.0, 2.35], "pioche_acier": [32.0, 0.0, 2.35], "hache_etoile": [52.0, 0.0, 2.35], "pioche_etoile": [44.0, 0.0, 2.35],
	"hache_parfaite": [70.0, 0.0, 2.35], "pioche_parfaite": [60.0, 0.0, 2.35], "machette": [26.0, 0.0, 2.35],
	"lance": [24.0, 0.0, 3.35], "lance_fer": [42.0, 0.0, 3.35], "massue": [11.0, 30.0, 2.45],
	"epee": [36.0, 0.0, 2.60], "epee_acier": [62.0, 0.0, 2.60], "epee_etoile": [95.0, 0.0, 2.65], "epee_feu": [140.0, 0.0, 2.70],
}

# Ce qui tire : vitesse de la flèche (m/s), force, secondes pour tendre (arc) ou recharger (arbalète).
const TIR := {
	"arc": {"vite": 42.0, "fort": 1.0, "tend": 0.80, "recharge": 0.35}, "arc_acier": {"vite": 54.0, "fort": 1.5, "tend": 0.62, "recharge": 0.30},
	"arbalete": {"vite": 60.0, "fort": 1.85, "tend": 0.0, "recharge": 1.70}, "arbalete_acier": {"vite": 74.0, "fort": 2.9, "tend": 0.0, "recharge": 1.35},
}

# mal, torpeur, feu : secondes pendant lesquelles ça brûle. casse : la chance de la perdre.
const FLECHES := {
	"fleche": {"mal": 26.0, "casse": 0.30}, "fleche_fer": {"mal": 46.0, "casse": 0.12}, "fleche_narco": {"mal": 7.0, "torpeur": 42.0, "casse": 1.0},
	"fleche_feu": {"mal": 18.0, "feu": 8.0, "casse": 1.0}, "fleche_grappin": {"mal": 8.0, "casse": 0.15}, "bolas": {"mal": 2.0, "casse": 0.40, "entrave": 14.0},
}
const BRULE := 6.0                      # dégâts par seconde, quand on brûle


static func coup(outil: String) -> Array:
	return COUPS.get(outil, COUPS.get(Objets.famille(outil), COUPS[""]))


static func tire(outil: String) -> bool:
	return TIR.has(outil)


## Une arme faite pour se battre (et pas pour couper du bois).
static func est_une_arme(outil: String) -> bool:
	return Objets.famille(outil) in ["lance", "massue", "epee", "arc", "arbalete", "bolas"]


## Les flèches qui vont avec cet outil.
static func munitions(outil: String) -> Array:
	return [] if not TIR.has(outil) else FLECHES.keys().filter(func(f: String) -> bool: return f != "bolas" and (f != "fleche_grappin" or Objets.famille(outil) == "arbalete"))


## Combien on frappe plus fort : compétence, repas, potions.
static func ardeur(partie: Partie) -> float:
	var e := partie.vie.effets
	return (1.0 + 0.05 * partie.progres.dons.get("force", 0)) * (1.6 if e.has("titan") or e.has("maitre") else 1.3 if e.has("muscle") else 1.0)
