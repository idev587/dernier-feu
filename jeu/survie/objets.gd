class_name Objets
## Le catalogue : tout ce qu'on peut avoir dans son sac.
##
## Pour ajouter un objet : une ligne ici (et son poids dans POIDS), son modèle dans atelier/outils/objets.py, puis « gd /jeu -s res://essai/icone.gd ».

enum Genre { MATIERE, NOURRITURE, GRAINE, ARBRE, OUTIL, PLAN, HABIT, FETE, ELEVAGE }

const ROUGE := Color(0.62, 0.035, 0.045)
const BLEU := Color(0.055, 0.085, 0.42)
const JAUNE := Color(0.85, 0.50, 0.035)
const VIOLET := Color(0.24, 0.035, 0.34)
const NOIR := Color(0.022, 0.018, 0.040)
const BLANC := Color(0.80, 0.78, 0.66)

# nom : ce qui s'affiche. pile : combien au maximum dans une case. modele : fichier de decor/objets/.
# Nourriture : faim, soif et vie rendues. Outil : usure = nombre de coups avant qu'il casse.
const FICHES := {
	"planche": {"nom": "Planches de bois", "genre": Genre.MATIERE, "pile": 200},
	"fibre": {"nom": "Fibres", "genre": Genre.MATIERE, "pile": 300, "modele": "ob_fibre", "aide": "Sur tous les buissons (E), et bien plus vite à la faucille."},
	"branchage": {"nom": "Branchages", "genre": Genre.MATIERE, "pile": 300, "modele": "ob_branchage", "aide": "Frappe un arbre à la pioche : tu en auras beaucoup plus qu'à la hache. Pour la maison en chaume et les flèches."},
	"griffe": {"nom": "Griffes de raptor", "genre": Genre.MATIERE, "pile": 50, "modele": "ob_griffe", "aide": "Se trouve sur les raptors. Pour les meilleures armes."},
	"pierre": {"nom": "Pierres", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_pierre"},
	"silex": {"nom": "Silex", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_silex"},
	"ble": {"nom": "Blé", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_ble"},
	"minerai": {"nom": "Minerai de fer", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_minerai"},
	"lingot": {"nom": "Lingots de fer", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_lingot"},
	"compost": {"nom": "Compost", "genre": Genre.MATIERE, "pile": 50, "modele": "ob_compost"},

	"charbon": {"nom": "Charbon de bois", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_charbon"},
	"resine": {"nom": "Résine", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_resine"},
	"cristal": {"nom": "Cristaux", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_cristal"},
	"coquille": {"nom": "Coquilles", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_coquille"},
	"perle": {"nom": "Perles noires", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_perle"},
	"poudre_feu": {"nom": "Poudre à feu", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_poudre", "teinte": Color(1.35, 0.86, 0.52)},
	"poudre_noire": {"nom": "Poudre noire", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_poudre", "teinte": Color(0.20, 0.20, 0.22)},
	"ciment": {"nom": "Ciment", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_poudre", "teinte": Color(1.25, 1.52, 1.95)},
	"etoile": {"nom": "Métal d'étoile", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_etoile"},
	"corde": {"nom": "Corde", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_corde"},
	"tissu": {"nom": "Tissu", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_tissu"},
	"argile": {"nom": "Argile", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_argile"},
	"sable": {"nom": "Sable", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_poudre_claire", "teinte": Color(0.95, 0.76, 0.46)},
	"brique": {"nom": "Briques", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_brique"},
	"verre": {"nom": "Verre", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_verre"},
	"clou": {"nom": "Clous", "genre": Genre.MATIERE, "pile": 300, "modele": "ob_clou"},
	"acier": {"nom": "Lingots d'acier", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_lingot", "teinte": Color(0.90, 0.97, 1.08)},
	"farine": {"nom": "Farine", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_poudre_claire", "teinte": Color(1.12, 1.08, 1.0)},
	"vieux_plan": {"nom": "Vieux plan", "genre": Genre.PLAN, "pile": 20, "modele": "ob_plan"},

	"baie_rouge": {"nom": "Baies rouges", "genre": Genre.NOURRITURE, "pile": 100, "faim": 1.5, "soif": 1.0, "modele": "ob_baie", "teinte": ROUGE},
	"baie_bleue": {"nom": "Baies bleues", "genre": Genre.NOURRITURE, "pile": 100, "faim": 1.0, "soif": 1.8, "modele": "ob_baie", "teinte": BLEU},
	"baie_jaune": {"nom": "Baies jaunes", "genre": Genre.NOURRITURE, "pile": 100, "faim": 1.8, "soif": 0.6, "modele": "ob_baie", "teinte": JAUNE},
	"baie_violette": {"nom": "Baies violettes", "genre": Genre.NOURRITURE, "pile": 100, "faim": 1.2, "soif": 1.0, "vie": 1.0, "modele": "ob_baie", "teinte": VIOLET},
	"baie_noire": {"nom": "Baies noires", "genre": Genre.NOURRITURE, "pile": 100, "faim": 1.0, "torpeur": 9.0, "modele": "ob_baie", "teinte": NOIR, "aide": "Elles endorment. Écrasées dans un mortier, elles font du narcotique."},
	"baie_blanche": {"nom": "Baies blanches", "genre": Genre.NOURRITURE, "pile": 100, "faim": 1.0, "soif": -5.0, "torpeur": -7.0, "endurance": 6.0, "modele": "ob_baie", "teinte": BLANC, "aide": "Elles réveillent, mais donnent soif. Il en faut pour le stimulant."},
	"champignon": {"nom": "Champignons", "genre": Genre.NOURRITURE, "pile": 50, "faim": 6.0, "torpeur": 4.0, "modele": "ob_champignon", "aide": "Se trouve sur le bois mort et au pied des fougères. Nourrit un peu, endort un peu."},
	"banane": {"nom": "Bananes", "genre": Genre.NOURRITURE, "pile": 50, "faim": 6.0, "soif": 2.0, "modele": "ob_banane"},
	"carotte": {"nom": "Carottes", "genre": Genre.NOURRITURE, "pile": 50, "faim": 10.0, "soif": 4.0, "modele": "ob_carotte"},
	"mais": {"nom": "Maïs", "genre": Genre.NOURRITURE, "pile": 50, "faim": 7.0, "soif": 1.0, "modele": "ob_mais"},
	"patate": {"nom": "Patates douces", "genre": Genre.NOURRITURE, "pile": 50, "faim": 5.0, "modele": "ob_patate"},
	"pomme": {"nom": "Pommes", "genre": Genre.NOURRITURE, "pile": 50, "faim": 8.0, "soif": 5.0, "modele": "ob_pomme", "aide": "Tombent parfois des chênes, des hêtres et des érables qu'on abat."},
	"coco": {"nom": "Noix de coco", "genre": Genre.NOURRITURE, "pile": 30, "faim": 9.0, "soif": 18.0, "modele": "ob_coco", "aide": "Tombent des cocotiers, sur les plages. Ça se boit et ça se mange."},
	"oignon": {"nom": "Oignons", "genre": Genre.NOURRITURE, "pile": 50, "faim": 4.0, "modele": "ob_oignon"},
	"melon": {"nom": "Melons d'eau", "genre": Genre.NOURRITURE, "pile": 20, "faim": 12.0, "soif": 24.0, "modele": "ob_melon"},
	"mais_grille": {"nom": "Maïs grillé", "genre": Genre.NOURRITURE, "pile": 50, "faim": 20.0, "vie": 4.0, "modele": "ob_mais", "teinte": Color(0.78, 0.50, 0.30)},
	"patate_cuite": {"nom": "Patate braisée", "genre": Genre.NOURRITURE, "pile": 50, "faim": 24.0, "vie": 5.0, "modele": "ob_patate", "teinte": Color(0.62, 0.46, 0.36)},
	"pain": {"nom": "Pain", "genre": Genre.NOURRITURE, "pile": 50, "faim": 34.0, "vie": 6.0, "modele": "ob_pain"},
	"soupe": {"nom": "Soupe de légumes", "genre": Genre.NOURRITURE, "pile": 20, "faim": 48.0, "soif": 34.0, "vie": 25.0, "modele": "ob_soupe"},
	"ragout": {"nom": "Ragoût du fermier", "genre": Genre.NOURRITURE, "pile": 20, "faim": 62.0, "soif": 18.0, "vie": 20.0, "effet": ["recolte", 420.0], "modele": "ob_soupe", "teinte": Color(0.60, 0.50, 0.50)},
	"compote": {"nom": "Compote de baies", "genre": Genre.NOURRITURE, "pile": 20, "faim": 24.0, "soif": 26.0, "effet": ["vitesse", 360.0], "modele": "ob_soupe", "teinte": Color(0.55, 0.07, 0.45)},
	"tisane": {"nom": "Tisane violette", "genre": Genre.NOURRITURE, "pile": 20, "soif": 45.0, "vie": 10.0, "effet": ["soin", 240.0], "modele": "ob_soupe", "teinte": Color(0.24, 0.13, 1.4)},
	"bouillie": {"nom": "Bouillie à la banane", "genre": Genre.NOURRITURE, "pile": 20, "faim": 46.0, "soif": 8.0, "effet": ["souffle", 300.0], "modele": "ob_soupe", "teinte": Color(1.0, 1.45, 2.2)},
	"tarte": {"nom": "Tarte aux baies", "genre": Genre.NOURRITURE, "pile": 20, "faim": 55.0, "vie": 10.0, "effet": ["savoir", 480.0], "modele": "ob_tarte"},

	"pomme_cuite": {"nom": "Pomme au feu", "genre": Genre.NOURRITURE, "pile": 50, "faim": 18.0, "soif": 5.0, "vie": 4.0, "modele": "ob_pomme", "teinte": Color(0.72, 0.52, 0.36)},
	"fruits_secs": {"nom": "Baies séchées", "genre": Genre.NOURRITURE, "pile": 200, "faim": 7.0, "modele": "ob_graine_baie", "teinte": Color(0.42, 0.07, 0.10), "aide": "Presque rien à porter : parfait pour les longs voyages."},
	"banane_seche": {"nom": "Bananes séchées", "genre": Genre.NOURRITURE, "pile": 200, "faim": 13.0, "modele": "ob_graine_mais", "teinte": Color(1.35, 1.15, 0.9), "aide": "Presque rien à porter : parfait pour les longs voyages."},
	"champignon_sec": {"nom": "Champignons séchés", "genre": Genre.NOURRITURE, "pile": 200, "faim": 11.0, "modele": "ob_champignon", "teinte": Color(0.40, 0.36, 0.34), "aide": "Une fois secs, ils n'endorment plus."},
	"salade_fruits": {"nom": "Salade de fruits", "genre": Genre.NOURRITURE, "pile": 20, "faim": 32.0, "soif": 38.0, "effet": ["soin", 200.0], "modele": "ob_soupe", "teinte": Color(1.5, 0.62, 0.42)},
	"jus_baies": {"nom": "Jus de baies", "genre": Genre.NOURRITURE, "pile": 20, "soif": 42.0, "modele": "ob_pichet", "teinte": Color(0.86, 0.72, 0.92)},
	"jus_melon": {"nom": "Jus de melon", "genre": Genre.NOURRITURE, "pile": 20, "soif": 65.0, "endurance": 40.0, "modele": "ob_pichet", "teinte": Color(1.0, 0.80, 0.72)},
	"biscuit": {"nom": "Biscuits", "genre": Genre.NOURRITURE, "pile": 50, "faim": 15.0, "vie": 2.0, "modele": "ob_biscuit"},
	"brioche": {"nom": "Brioche", "genre": Genre.NOURRITURE, "pile": 50, "faim": 38.0, "vie": 7.0, "modele": "ob_brioche"},
	"croissant": {"nom": "Croissants", "genre": Genre.NOURRITURE, "pile": 50, "faim": 24.0, "vie": 4.0, "effet": ["vitesse", 150.0], "modele": "ob_croissant"},
	"muffin": {"nom": "Muffins aux baies", "genre": Genre.NOURRITURE, "pile": 50, "faim": 28.0, "soif": 4.0, "effet": ["souffle", 180.0], "modele": "ob_muffin"},
	"couronne": {"nom": "Couronne aux pommes", "genre": Genre.NOURRITURE, "pile": 20, "faim": 46.0, "vie": 8.0, "effet": ["souffle", 420.0], "modele": "ob_couronne"},
	"gateau": {"nom": "Gâteau aux carottes", "genre": Genre.NOURRITURE, "pile": 10, "faim": 80.0, "vie": 20.0, "effet": ["savoir", 900.0], "modele": "ob_gateau"},
	"soupe_oignon": {"nom": "Soupe à l'oignon", "genre": Genre.NOURRITURE, "pile": 20, "faim": 52.0, "soif": 30.0, "vie": 20.0, "effet": ["soin", 420.0], "modele": "ob_soupe", "teinte": Color(0.95, 0.85, 0.75)},
	"gratin": {"nom": "Gratin du jardin", "genre": Genre.NOURRITURE, "pile": 20, "faim": 72.0, "vie": 15.0, "effet": ["recolte", 600.0], "modele": "ob_soupe", "teinte": Color(1.5, 1.35, 0.8)},
	"confiture": {"nom": "Confiture", "genre": Genre.NOURRITURE, "pile": 30, "faim": 20.0, "soif": 6.0, "effet": ["savoir", 300.0], "modele": "ob_fiole", "teinte": Color(0.70, 0.03, 0.10)},

	"baume": {"nom": "Baume de soin", "genre": Genre.NOURRITURE, "pile": 20, "vie": 55.0, "modele": "ob_fiole", "teinte": Color(0.10, 0.62, 0.16)},
	"narcotique": {"nom": "Narcotique", "genre": Genre.NOURRITURE, "pile": 50, "torpeur": 55.0, "modele": "ob_fiole", "teinte": Color(0.16, 0.05, 0.42), "aide": "Deux doses et tu t'endors sur place : pratique pour passer la nuit sans lit. Garde-en, ça servira à endormir plus gros que toi."},
	"stimulant": {"nom": "Stimulant", "genre": Genre.NOURRITURE, "pile": 50, "soif": -12.0, "torpeur": -60.0, "endurance": 100.0, "effet": ["vitesse", 120.0], "modele": "ob_fiole", "teinte": Color(0.95, 0.72, 0.10), "aide": "Réveille d'un coup : endurance pleine et 2 minutes de vitesse. Donne soif."},
	"potion_souffle": {"nom": "Potion de souffle", "genre": Genre.NOURRITURE, "pile": 20, "effet": ["poumons", 300.0], "modele": "ob_fiole", "teinte": Color(0.05, 0.40, 0.90), "aide": "Pendant 5 minutes, l'oxygène dure quatre fois plus longtemps sous l'eau."},
	"elixir": {"nom": "Élixir du bûcheron", "genre": Genre.NOURRITURE, "pile": 20, "effet": ["elixir", 480.0], "modele": "ob_fiole", "teinte": Color(0.85, 0.16, 0.04), "aide": "Pendant 8 minutes, +50 % sur tout ce que tu récoltes."},
	"potion_force": {"nom": "Potion du porteur", "genre": Genre.NOURRITURE, "pile": 20, "effet": ["porteur", 600.0], "modele": "ob_fiole", "teinte": Color(0.95, 0.30, 0.03), "aide": "Pendant 10 minutes, tu portes 80 kg de plus."},
	"potion_plume": {"nom": "Potion de plume", "genre": Genre.NOURRITURE, "pile": 20, "effet": ["plume", 300.0], "modele": "ob_fiole", "teinte": Color(0.80, 0.90, 0.95), "aide": "Pendant 5 minutes, aucune chute ne te fait mal."},
	"potion_chat": {"nom": "Potion du chat", "genre": Genre.NOURRITURE, "pile": 20, "effet": ["nuit", 600.0], "modele": "ob_fiole", "teinte": Color(0.35, 0.85, 0.05), "aide": "Pendant 10 minutes, tu vois clair la nuit."},
	"potion_oubli": {"nom": "Potion d'oubli", "genre": Genre.NOURRITURE, "pile": 10, "modele": "ob_fiole", "teinte": Color(0.70, 0.70, 0.78), "aide": "Reprend tous tes points de compétence et de schéma, pour les replacer autrement."},

	"viande_noble": {"nom": "Viande noble", "genre": Genre.NOURRITURE, "pile": 50, "faim": 5.0, "vie": -6.0, "modele": "ob_viande", "teinte": Color(1.0, 0.52, 0.46), "aide": "Le meilleur morceau : un seul par grosse bête, ou presque. Les raptors en raffolent."},
	"steak_noble": {"nom": "Rôti noble", "genre": Genre.NOURRITURE, "pile": 20, "faim": 70.0, "vie": 30.0, "effet": ["muscle", 600.0], "modele": "ob_steak", "teinte": Color(1.0, 0.82, 0.72)},
	"viande_avariee": {"nom": "Viande avariée", "genre": Genre.NOURRITURE, "pile": 100, "faim": 1.0, "vie": -18.0, "modele": "ob_viande", "teinte": Color(0.42, 0.55, 0.30), "aide": "La viande crue s'abîme dans ton sac, pas dans un coffre. Immangeable, mais parfaite pour le narcotique et le compost."},
	"viande_sechee": {"nom": "Viande séchée", "genre": Genre.NOURRITURE, "pile": 100, "faim": 26.0, "vie": 3.0, "modele": "ob_viande_sechee", "aide": "Ne s'abîme jamais et ne pèse presque rien : la meilleure nourriture pour voyager."},
	"brochette": {"nom": "Brochettes", "genre": Genre.NOURRITURE, "pile": 50, "faim": 44.0, "vie": 10.0, "effet": ["souffle", 300.0], "modele": "ob_brochette"},
	"burger": {"nom": "Burger", "genre": Genre.NOURRITURE, "pile": 20, "faim": 95.0, "vie": 20.0, "effet": ["vitesse", 720.0], "modele": "ob_burger"},
	"ragout_chasseur": {"nom": "Ragoût du chasseur", "genre": Genre.NOURRITURE, "pile": 20, "faim": 90.0, "soif": 25.0, "vie": 30.0, "effet": ["muscle", 1200.0], "modele": "ob_soupe", "teinte": Color(0.42, 0.24, 0.20)},
	"tourte": {"nom": "Tourte à la viande", "genre": Genre.NOURRITURE, "pile": 20, "faim": 85.0, "vie": 20.0, "effet": ["recolte", 1200.0], "modele": "ob_tarte", "teinte": Color(0.72, 0.50, 0.42)},
	"elixir_titan": {"nom": "Élixir du titan", "genre": Genre.NOURRITURE, "pile": 20, "effet": ["titan", 480.0], "modele": "ob_fiole", "teinte": Color(0.62, 0.02, 0.02), "aide": "Pendant 8 minutes, tu frappes 60 % plus fort et tu encaisses un tiers de mal en moins."},
	"elixir_vie": {"nom": "Élixir de vie", "genre": Genre.NOURRITURE, "pile": 20, "vie": 400.0, "effet": ["soin", 600.0], "modele": "ob_fiole", "teinte": Color(0.95, 0.30, 0.55), "aide": "Toute ta santé d'un coup, et tu guéris vite pendant 10 minutes."},
	"elixir_maitre": {"nom": "Élixir du maître", "genre": Genre.NOURRITURE, "pile": 20, "faim": 100.0, "soif": 100.0, "effet": ["maitre", 900.0], "modele": "ob_fiole", "teinte": Color(1.0, 0.80, 0.20), "aide": "Pendant 15 minutes : récolte, vitesse, force et expérience, tout à la fois."},

	"graine_ble": {"nom": "Graines de blé", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_ble"},
	"graine_mais": {"nom": "Graines de maïs", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_mais"},
	"graine_carotte": {"nom": "Graines de carotte", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_carotte"},
	"graine_patate": {"nom": "Germes de patate", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_patate"},
	"graine_oignon": {"nom": "Graines d'oignon", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_baie", "teinte": Color(0.07, 0.06, 0.06)},
	"graine_melon": {"nom": "Graines de melon", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_carotte", "teinte": Color(0.45, 0.32, 0.25)},
	"graine_rouge": {"nom": "Graines de baies rouges", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_baie", "teinte": Color(0.50, 0.16, 0.10)},
	"graine_bleue": {"nom": "Graines de baies bleues", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_baie", "teinte": Color(0.16, 0.18, 0.36)},
	"graine_jaune": {"nom": "Graines de baies jaunes", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_baie", "teinte": Color(0.66, 0.44, 0.12)},
	"graine_violette": {"nom": "Graines de baies violettes", "genre": Genre.GRAINE, "pile": 100, "modele": "ob_graine_baie", "teinte": Color(0.27, 0.13, 0.30)},

	# les armes : ce qu'elles font est dans armes.gd
	"lance": {"nom": "Lance", "genre": Genre.OUTIL, "pile": 1, "usure": 150, "modele": "lance", "aide": "Touche de loin. Recule en piquant : un raptor ne pourra pas t'atteindre."},
	"lance_fer": {"nom": "Lance en fer", "genre": Genre.OUTIL, "pile": 1, "usure": 480, "modele": "lance_fer", "aide": "Comme la lance, en presque deux fois plus fort."},
	"massue": {"nom": "Massue", "genre": Genre.OUTIL, "pile": 1, "usure": 180, "modele": "massue", "aide": "Fait peu de mal, mais assomme. Pour apprivoiser un raptor sans le tuer."},
	"bolas": {"nom": "Bolas", "genre": Genre.OUTIL, "pile": 10, "modele": "bolas", "aide": "Clic pour la lancer dans les pattes d'un raptor : il ne bouge plus pendant 14 secondes."},
	"arc": {"nom": "Arc", "genre": Genre.OUTIL, "pile": 1, "usure": 260, "modele": "arc", "aide": "Garde le clic pour tendre, lâche pour tirer. Clic droit : viser. R : changer de flèches."},
	"arc_acier": {"nom": "Arc en acier", "genre": Genre.OUTIL, "pile": 1, "usure": 900, "modele": "arc_acier", "aide": "Tire plus loin, plus vite, et moitié plus fort."},
	"arbalete": {"nom": "Arbalète", "genre": Genre.OUTIL, "pile": 1, "usure": 600, "modele": "arbalete", "aide": "Très forte, mais longue à recharger. Clic droit : viser. R : changer de flèches."},
	"arbalete_acier": {"nom": "Arbalète en acier", "genre": Genre.OUTIL, "pile": 1, "usure": 1500, "modele": "arbalete_acier", "aide": "L'arme la plus forte de loin."},
	"epee": {"nom": "Épée en fer", "genre": Genre.OUTIL, "pile": 1, "usure": 520, "modele": "epee", "aide": "Rapide et forte."},
	"epee_acier": {"nom": "Épée en acier", "genre": Genre.OUTIL, "pile": 1, "usure": 1100, "modele": "epee_acier", "aide": "Deux fois plus forte que le fer."},
	"epee_etoile": {"nom": "Épée d'étoile", "genre": Genre.OUTIL, "pile": 1, "usure": 2400, "modele": "epee_etoile", "aide": "Forgée dans une météorite."},
	"epee_feu": {"nom": "Lame du Dernier Feu", "genre": Genre.OUTIL, "pile": 1, "usure": 5000, "modele": "epee_etoile", "teinte": Color(1.9, 0.62, 0.20), "aide": "L'arme du niveau 100. Ce qu'elle touche prend feu."},
	"fleche": {"nom": "Flèches", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_fleche", "aide": "Pour l'arc et l'arbalète. Celles qui ne cassent pas se ramassent : passe dessus."},
	"fleche_fer": {"nom": "Flèches en fer", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_fleche_fer", "aide": "Presque deux fois plus fortes."},
	"fleche_narco": {"nom": "Flèches au narcotique", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_fleche_narco", "aide": "Endorment un raptor en cinq ou six flèches. Ensuite, nourris-le de viande."},
	"fleche_feu": {"nom": "Flèches enflammées", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_fleche_feu", "aide": "La cible brûle pendant 8 secondes."},
	"fleche_grappin": {"nom": "Grappins", "genre": Genre.MATIERE, "pile": 20, "modele": "ob_fleche_grappin", "aide": "Avec une arbalète : vise une falaise, un arbre ou un toit, et il te tire jusque là. Espace pour lâcher."},
	"hache_parfaite": {"nom": "Hache parfaite", "genre": Genre.OUTIL, "pile": 1, "usure": 6000, "modele": "hache_etoile", "teinte": Color(1.5, 1.15, 0.55), "aide": "Un coup, un arbre. Six fois plus de bois."},
	"pioche_parfaite": {"nom": "Pioche parfaite", "genre": Genre.OUTIL, "pile": 1, "usure": 6000, "modele": "pioche_etoile", "teinte": Color(1.5, 1.15, 0.55), "aide": "Six fois plus de pierre, de fer et de branchages."},

	"hache": {"nom": "Hache en pierre", "genre": Genre.OUTIL, "pile": 1, "usure": 160, "modele": "hache", "aide": "Abat un arbre en 5 coups et donne bien plus de bois."},
	"pioche": {"nom": "Pioche en pierre", "genre": Genre.OUTIL, "pile": 1, "usure": 160, "modele": "pioche", "aide": "Casse les rochers : pierres et silex."},
	"hache_fer": {"nom": "Hache en fer", "genre": Genre.OUTIL, "pile": 1, "usure": 700, "modele": "hache_fer", "aide": "Abat un arbre en 3 coups, avec deux fois plus de bois."},
	"pioche_fer": {"nom": "Pioche en fer", "genre": Genre.OUTIL, "pile": 1, "usure": 700, "modele": "pioche_fer", "aide": "Casse les rochers et le minerai deux fois plus vite."},
	"hache_acier": {"nom": "Hache en acier", "genre": Genre.OUTIL, "pile": 1, "usure": 1500, "modele": "hache_acier", "aide": "Abat un arbre en 2 coups, avec trois fois plus de bois."},
	"pioche_acier": {"nom": "Pioche en acier", "genre": Genre.OUTIL, "pile": 1, "usure": 1500, "modele": "pioche_acier", "aide": "Trois fois plus de pierre et de minerai."},
	"pelle": {"nom": "Pelle", "genre": Genre.OUTIL, "pile": 1, "usure": 260, "modele": "pelle", "aide": "Creuse le sol : de l'argile près de l'eau, du sable sur les plages, des pierres ailleurs."},
	"machette": {"nom": "Machette", "genre": Genre.OUTIL, "pile": 1, "usure": 900, "modele": "machette", "aide": "Fauche deux fois plus large que la faucille, et rapporte plus."},
	"gourde": {"nom": "Gourde", "genre": Genre.OUTIL, "pile": 1, "eau": 8, "modele": "gourde", "aide": "8 gorgées à emporter. F boit dedans tout seul quand tu as soif."},
	"lampe": {"nom": "Lampe tempête", "genre": Genre.OUTIL, "pile": 1, "modele": "lampe", "aide": "Une belle lumière à la main, qui ne s'éteint jamais."},
	"hache_etoile": {"nom": "Hache d'étoile", "genre": Genre.OUTIL, "pile": 1, "usure": 2500, "modele": "hache_etoile", "aide": "Forgée dans une météorite. Un arbre tombe en un ou deux coups, avec quatre fois plus de bois."},
	"pioche_etoile": {"nom": "Pioche d'étoile", "genre": Genre.OUTIL, "pile": 1, "usure": 2500, "modele": "pioche_etoile", "aide": "Forgée dans une météorite. Quatre fois plus de pierre et de minerai."},
	"longue_vue": {"nom": "Longue-vue", "genre": Genre.OUTIL, "pile": 1, "modele": "longue_vue", "aide": "Garde le clic enfoncé pour voir de très loin."},
	"arrosoir": {"nom": "Arrosoir", "genre": Genre.OUTIL, "pile": 1, "eau": 15, "modele": "arrosoir", "aide": "Trois fois plus d'eau qu'un seau, et il arrose toutes les parcelles autour."},
	"faucille": {"nom": "Faucille", "genre": Genre.OUTIL, "pile": 1, "usure": 200, "modele": "faucille", "aide": "Coupe toutes les plantes devant toi d'un seul geste."},
	"flambeau": {"nom": "Torche", "genre": Genre.OUTIL, "pile": 1, "usure": 900, "modele": "flambeau", "aide": "Éclaire autour de toi. Elle brûle 15 minutes quand tu la tiens."},
	"seau": {"nom": "Seau", "genre": Genre.OUTIL, "pile": 1, "eau": 5, "modele": "seau", "aide": "Se remplit dans l'eau douce. Pour boire et arroser."},

	# ce qu'on porte sur soi : voir HABITS
	"chapeau": {"nom": "Chapeau de toile", "genre": Genre.HABIT, "pile": 1, "modele": "ob_chapeau"},
	"masque": {"nom": "Masque de plongée", "genre": Genre.HABIT, "pile": 1, "modele": "ob_masque"},
	"tenue": {"nom": "Tenue de toile", "genre": Genre.HABIT, "pile": 1, "modele": "ob_tenue"},
	"tenue_renforcee": {"nom": "Tenue renforcée", "genre": Genre.HABIT, "pile": 1, "modele": "ob_tenue_acier"},
	"gants": {"nom": "Gants de travail", "genre": Genre.HABIT, "pile": 1, "modele": "ob_gants"},
	"gants_renforces": {"nom": "Gants renforcés", "genre": Genre.HABIT, "pile": 1, "modele": "ob_gants", "teinte": Color(0.75, 0.62, 0.55)},
	"sac_dos": {"nom": "Sac à dos", "genre": Genre.HABIT, "pile": 1, "modele": "ob_sac_dos"},
	"grand_sac": {"nom": "Grand sac d'aventure", "genre": Genre.HABIT, "pile": 1, "modele": "ob_grand_sac"},
	"veste_cuir": {"nom": "Veste de cuir", "genre": Genre.HABIT, "pile": 1, "modele": "ob_tenue", "teinte": Color(0.50, 0.27, 0.15)},
	"chapeau_plume": {"nom": "Chapeau à plumes", "genre": Genre.HABIT, "pile": 1, "modele": "ob_chapeau", "teinte": Color(0.72, 0.42, 0.26)},
	"pantalon": {"nom": "Pantalon de toile", "genre": Genre.HABIT, "pile": 1, "modele": "ob_pantalon"},
	"casque_cuir": {"nom": "Casque en cuir", "genre": Genre.HABIT, "pile": 1, "modele": "ob_casque_cuir"},
	"gants_cuir": {"nom": "Gants en cuir", "genre": Genre.HABIT, "pile": 1, "modele": "ob_gants_cuir"},
	"jambieres_cuir": {"nom": "Jambières en cuir", "genre": Genre.HABIT, "pile": 1, "modele": "ob_jambieres_cuir"},
	"bottes_cuir": {"nom": "Bottes en cuir", "genre": Genre.HABIT, "pile": 1, "modele": "ob_bottes_cuir"},
	"casque_fer": {"nom": "Casque en fer", "genre": Genre.HABIT, "pile": 1, "modele": "ob_casque_fer"},
	"plastron_fer": {"nom": "Plastron en fer", "genre": Genre.HABIT, "pile": 1, "modele": "ob_plastron_fer"},
	"gantelets_fer": {"nom": "Gantelets en fer", "genre": Genre.HABIT, "pile": 1, "modele": "ob_gantelets_fer"},
	"jambieres_fer": {"nom": "Jambières en fer", "genre": Genre.HABIT, "pile": 1, "modele": "ob_jambieres_fer"},
	"bottes_fer": {"nom": "Bottes en fer", "genre": Genre.HABIT, "pile": 1, "modele": "ob_bottes_fer"},
	"casque_acier": {"nom": "Casque en acier", "genre": Genre.HABIT, "pile": 1, "modele": "ob_casque_acier"},
	"plastron_acier": {"nom": "Plastron en acier", "genre": Genre.HABIT, "pile": 1, "modele": "ob_plastron_acier"},
	"gantelets_acier": {"nom": "Gantelets en acier", "genre": Genre.HABIT, "pile": 1, "modele": "ob_gantelets_acier"},
	"jambieres_acier": {"nom": "Jambières en acier", "genre": Genre.HABIT, "pile": 1, "modele": "ob_jambieres_acier"},
	"bottes_acier": {"nom": "Bottes en acier", "genre": Genre.HABIT, "pile": 1, "modele": "ob_bottes_acier"},
	"casque_etoile": {"nom": "Casque d'étoile", "genre": Genre.HABIT, "pile": 1, "modele": "ob_casque_etoile"},
	"plastron_etoile": {"nom": "Plastron d'étoile", "genre": Genre.HABIT, "pile": 1, "modele": "ob_plastron_etoile"},
	"gantelets_etoile": {"nom": "Gantelets d'étoile", "genre": Genre.HABIT, "pile": 1, "modele": "ob_gantelets_etoile"},
	"jambieres_etoile": {"nom": "Jambières d'étoile", "genre": Genre.HABIT, "pile": 1, "modele": "ob_jambieres_etoile"},
	"bottes_etoile": {"nom": "Bottes d'étoile", "genre": Genre.HABIT, "pile": 1, "modele": "ob_bottes_etoile"},
	"planeur": {"nom": "Planeur", "genre": Genre.HABIT, "pile": 1, "modele": "planeur"},
	"bottes": {"nom": "Bottes", "genre": Genre.HABIT, "pile": 1, "modele": "ob_bottes"},
	"palmes": {"nom": "Palmes", "genre": Genre.HABIT, "pile": 1, "modele": "ob_palmes"},

	# l'élevage
	"oeuf": {"nom": "Œufs", "genre": Genre.NOURRITURE, "pile": 50, "faim": 5.0, "modele": "ob_oeuf", "aide": "Ça se gobe, mais c'est bien meilleur cuit. Pour les omelettes, les crêpes et le flan."},
	"oeuf_feconde": {"nom": "Œuf fécondé", "genre": Genre.ELEVAGE, "pile": 1, "modele": "ob_oeuf_feconde", "aide": "Un poussin grandit dedans. Laisse-le dans un nichoir : une poule le couvera. Ou mets-le dans une couveuse."},
	"lait": {"nom": "Lait", "genre": Genre.NOURRITURE, "pile": 50, "faim": 7.0, "soif": 24.0, "vie": 2.0, "modele": "ob_lait"},
	"beurre": {"nom": "Beurre", "genre": Genre.NOURRITURE, "pile": 50, "faim": 8.0, "modele": "ob_beurre", "aide": "Du lait battu au mortier. Pour les crêpes, l'omelette et le steak."},
	"fromage": {"nom": "Fromage", "genre": Genre.NOURRITURE, "pile": 50, "faim": 30.0, "vie": 6.0, "modele": "ob_fromage"},
	"viande": {"nom": "Viande crue", "genre": Genre.NOURRITURE, "pile": 50, "faim": 4.0, "vie": -6.0, "modele": "ob_viande", "aide": "Crue, elle rend malade. Fais-la griller au feu."},
	"steak": {"nom": "Steak grillé", "genre": Genre.NOURRITURE, "pile": 50, "faim": 45.0, "vie": 10.0, "modele": "ob_steak"},
	"volaille": {"nom": "Poulet cru", "genre": Genre.NOURRITURE, "pile": 50, "faim": 3.0, "vie": -6.0, "modele": "ob_volaille", "aide": "Cru, il rend malade. Fais-le rôtir au feu."},
	"poulet_roti": {"nom": "Poulet rôti", "genre": Genre.NOURRITURE, "pile": 20, "faim": 55.0, "vie": 14.0, "modele": "ob_poulet_roti"},
	"oeuf_plat": {"nom": "Œuf au plat", "genre": Genre.NOURRITURE, "pile": 50, "faim": 18.0, "vie": 4.0, "modele": "ob_oeuf_plat"},
	"omelette": {"nom": "Omelette", "genre": Genre.NOURRITURE, "pile": 20, "faim": 46.0, "vie": 10.0, "effet": ["vitesse", 300.0], "modele": "ob_omelette"},
	"crepes": {"nom": "Crêpes au beurre", "genre": Genre.NOURRITURE, "pile": 20, "faim": 52.0, "vie": 8.0, "effet": ["savoir", 420.0], "modele": "ob_crepes"},
	"flan": {"nom": "Flan", "genre": Genre.NOURRITURE, "pile": 20, "faim": 40.0, "soif": 12.0, "effet": ["soin", 360.0], "modele": "ob_flan"},
	"boeuf_carottes": {"nom": "Bœuf aux carottes", "genre": Genre.NOURRITURE, "pile": 20, "faim": 95.0, "soif": 20.0, "vie": 30.0, "effet": ["recolte", 900.0], "modele": "ob_soupe", "teinte": Color(0.62, 0.34, 0.22)},
	"cuir": {"nom": "Cuir", "genre": Genre.MATIERE, "pile": 100, "modele": "ob_cuir"},
	"plume": {"nom": "Plumes", "genre": Genre.MATIERE, "pile": 200, "modele": "ob_plume"},
	"foin": {"nom": "Foin", "genre": Genre.ELEVAGE, "pile": 100, "modele": "ob_foin", "aide": "Le repas préféré des vaches : mets-le dans une mangeoire."},
	"grain": {"nom": "Mélange de grains", "genre": Genre.ELEVAGE, "pile": 100, "modele": "ob_grain", "aide": "Le repas préféré des poules : mets-le dans une mangeoire, ou donne-le à la main."},
	"appat": {"nom": "Appât endormant", "genre": Genre.ELEVAGE, "pile": 20, "modele": "ob_appat", "aide": "Clic droit : pose-le devant une bête sauvage et recule. Elle le mange et s'endort 2 minutes : nourris-la pendant ce temps."},
	"caisse_vide": {"nom": "Caisse de transport", "genre": Genre.ELEVAGE, "pile": 5, "modele": "ob_caisse", "aide": "Pour emporter une bête : regarde-la, E, puis « Mettre en caisse »."},
	"caisse_pleine": {"nom": "Caisse occupée", "genre": Genre.ELEVAGE, "pile": 1, "modele": "ob_caisse_pleine", "aide": "Il y a une bête dedans. Clic droit : ouvre la caisse devant toi."},
	"cloche": {"nom": "Cloche", "genre": Genre.ELEVAGE, "pile": 1, "modele": "ob_cloche", "aide": "Clic droit : toutes tes bêtes à moins de 70 m viennent et te suivent."},

	"croquette": {"nom": "Croquettes à raptor", "genre": Genre.ELEVAGE, "pile": 50, "modele": "ob_croquette", "aide": "Viande, maïs, œuf et baies : un raptor endormi s'apprivoise en trois bouchées."},
	"selle": {"nom": "Selle de raptor", "genre": Genre.ELEVAGE, "pile": 1, "modele": "selle", "aide": "E sur ton raptor, puis « Seller ». Ensuite E pour monter dessus."},
	"selle_acier": {"nom": "Selle blindée", "genre": Genre.ELEVAGE, "pile": 1, "modele": "selle_acier", "aide": "Ton raptor encaisse deux fois mieux, et toi aussi quand tu es dessus."},

	"feu_artifice": {"nom": "Feux d'artifice", "genre": Genre.FETE, "pile": 50, "modele": "ob_fusee", "aide": "Clic droit pour le lancer. La nuit, on le voit de toute l'île."},
	"fusee_detresse": {"nom": "Fusée de détresse", "genre": Genre.FETE, "pile": 10, "modele": "ob_fusee_rouge", "aide": "Clic droit pour la lancer : un colis arrive aussitôt, tout près."},
}

# Les habits : où ça se porte, ce que ça change, et comment on le dit. Un seul habit par endroit.
const ENDROITS := {"tete": "Tête", "corps": "Corps", "mains": "Mains", "jambes": "Jambes", "pieds": "Pieds", "dos": "Dos"}
const HABITS := {
	"chapeau": ["tete", {"soif": 0.30}, "À l'ombre, tu as soif 30 % moins vite."],
	"masque": ["tete", {"oxygene": 0.80, "vue": 1.0}, "Tu vois loin sous l'eau, et l'oxygène dure presque deux fois plus."],
	"tenue": ["corps", {"mal": 0.08, "faim": 0.10}, "8 % de mal en moins, et un peu moins faim."],
	"pantalon": ["jambes", {"mal": 0.05, "soif": 0.10}, "5 % de mal en moins, et un peu moins soif."],
	"tenue_renforcee": ["corps", {"mal": 0.20, "faim": 0.10}, "20 % de mal en moins, et un peu moins faim."],
	"veste_cuir": ["corps", {"mal": 0.13, "faim": 0.10}, "13 % de mal en moins, et un peu moins faim."],
	"casque_cuir": ["tete", {"mal": 0.06}, "6 % de mal en moins."],
	"gants_cuir": ["mains", {"mal": 0.04, "recolte": 0.10}, "4 % de mal en moins, et +10 % de récolte."],
	"jambieres_cuir": ["jambes", {"mal": 0.08}, "8 % de mal en moins."],
	"bottes_cuir": ["pieds", {"mal": 0.04, "vitesse": 0.05, "chute": 0.40}, "4 % de mal en moins, 5 % plus vite, et des chutes plus douces."],
	"casque_fer": ["tete", {"mal": 0.09}, "9 % de mal en moins."],
	"plastron_fer": ["corps", {"mal": 0.19}, "19 % de mal en moins."],
	"gantelets_fer": ["mains", {"mal": 0.06, "recolte": 0.15}, "6 % de mal en moins, et +15 % de récolte."],
	"jambieres_fer": ["jambes", {"mal": 0.12}, "12 % de mal en moins."],
	"bottes_fer": ["pieds", {"mal": 0.06, "chute": 0.50}, "6 % de mal en moins, et des chutes deux fois plus douces."],
	"casque_acier": ["tete", {"mal": 0.11}, "11 % de mal en moins."],
	"plastron_acier": ["corps", {"mal": 0.25}, "25 % de mal en moins."],
	"gantelets_acier": ["mains", {"mal": 0.07, "recolte": 0.25}, "7 % de mal en moins, et +25 % de récolte."],
	"jambieres_acier": ["jambes", {"mal": 0.15}, "15 % de mal en moins."],
	"bottes_acier": ["pieds", {"mal": 0.08, "vitesse": 0.05, "chute": 0.60}, "8 % de mal en moins, 5 % plus vite, et des chutes bien plus douces."],
	"casque_etoile": ["tete", {"mal": 0.13, "oxygene": 0.80, "vue": 1.0}, "13 % de mal en moins, et tu vois et respires mieux sous l'eau."],
	"plastron_etoile": ["corps", {"mal": 0.29, "poids": 60.0}, "29 % de mal en moins, et 60 kg de plus à porter."],
	"gantelets_etoile": ["mains", {"mal": 0.08, "recolte": 0.45}, "8 % de mal en moins, et +45 % de récolte."],
	"jambieres_etoile": ["jambes", {"mal": 0.18, "vitesse": 0.05}, "18 % de mal en moins, et 5 % plus vite."],
	"bottes_etoile": ["pieds", {"mal": 0.10, "vitesse": 0.10, "chute": 0.90}, "10 % de mal en moins, 10 % plus vite, et presque plus mal en tombant."],
	"planeur": ["dos", {"poids": 30.0, "plane": 1.0}, "En l'air, appuie sur Espace pour ouvrir la voile : tu planes. 30 kg de plus à porter."],
	"chapeau_plume": ["tete", {"soif": 0.30, "vitesse": 0.04}, "Tu as soif 30 % moins vite, et tu marches un peu plus vite."],
	"gants": ["mains", {"recolte": 0.15}, "+15 % sur tout ce que tu récoltes."],
	"gants_renforces": ["mains", {"recolte": 0.30}, "+30 % sur tout ce que tu récoltes."],
	"sac_dos": ["dos", {"poids": 50.0}, "Tu portes 50 kg de plus."],
	"grand_sac": ["dos", {"poids": 120.0}, "Tu portes 120 kg de plus."],
	"bottes": ["pieds", {"vitesse": 0.06, "chute": 0.50}, "Tu vas 6 % plus vite, et les chutes font deux fois moins mal."],
	"palmes": ["pieds", {"nage": 0.55}, "Tu nages 55 % plus vite."],
}

# Les graines d'arbre : une par espèce, « arbre_chene », « arbre_bouleau »...
const ARBRES := {
	"chene": "chêne", "hetre": "hêtre", "vieux": "vieil arbre", "erable": "érable", "dore": "érable doré", "bouleau": "bouleau", "saule": "saule",
	"aride": "arbre sec", "elance": "grand arbre", "jungle_1": "arbre de jungle", "jungle_2": "arbre à lianes", "arborescente_1": "fougère arborescente",
	"arborescente_2": "fougère arborescente", "cycas_1": "cycas", "cycas_2": "cycas", "cocotier_1": "cocotier", "cocotier_2": "cocotier",
	"paletuvier_1": "palétuvier", "paletuvier_2": "palétuvier",
}

# Un outil en fer se tient et s'utilise comme son petit frère.
const FAMILLES := {"lance_fer": "lance", "epee_acier": "epee", "epee_etoile": "epee", "epee_feu": "epee", "arc_acier": "arc", "arbalete_acier": "arbalete", "hache_parfaite": "hache", "pioche_parfaite": "pioche", "hache_acier": "hache", "pioche_acier": "pioche", "machette": "faucille", "gourde": "seau", "lampe": "flambeau", "hache_fer": "hache", "pioche_fer": "pioche", "hache_etoile": "hache", "pioche_etoile": "pioche", "arrosoir": "seau"}
const EFFETS := {"muscle": "Coups +30 %", "titan": "Titan : coups +60 %", "maitre": "Le meilleur de tout", "porteur": "Porteur +80 kg", "plume": "Léger comme une plume", "nuit": "Yeux de chat", "repose": "Bien reposé : expérience +20 %", "poumons": "Grand souffle", "elixir": "Récolte +50 %", "recolte": "Récolte +35 %", "vitesse": "Vitesse +12 %", "soin": "Guérison rapide", "souffle": "Endurance sans fin", "savoir": "Expérience +50 %"}

# Combien pèse un objet, en kilos. Le reste : 0,1 kg.
const POIDS := {"branchage": 0.04, "griffe": 0.05, "viande_noble": 0.4, "steak_noble": 0.3, "viande_avariee": 0.1, "viande_sechee": 0.05, "brochette": 0.2, "burger": 0.3, "ragout_chasseur": 0.4, "tourte": 0.4, "croquette": 0.1, "selle": 6.0, "selle_acier": 14.0,
	"lance": 2.0, "lance_fer": 2.5, "massue": 3.0, "bolas": 0.6, "arc": 1.2, "arc_acier": 1.8, "arbalete": 3.5, "arbalete_acier": 4.5, "epee": 2.0, "epee_acier": 2.2, "epee_etoile": 1.8, "epee_feu": 1.8, "fleche": 0.03, "fleche_fer": 0.04, "fleche_narco": 0.03, "fleche_feu": 0.04, "fleche_grappin": 0.3, "hache_parfaite": 2.5, "pioche_parfaite": 3.0,
	"pantalon": 0.6, "casque_cuir": 0.8, "gants_cuir": 0.4, "jambieres_cuir": 1.4, "bottes_cuir": 1.0, "casque_fer": 3.0, "plastron_fer": 8.0, "gantelets_fer": 2.0, "jambieres_fer": 5.0, "bottes_fer": 3.0, "casque_acier": 2.6, "plastron_acier": 7.0, "gantelets_acier": 1.8, "jambieres_acier": 4.5, "bottes_acier": 2.6,
	"casque_etoile": 1.6, "plastron_etoile": 4.0, "gantelets_etoile": 1.0, "jambieres_etoile": 2.6, "bottes_etoile": 1.6, "planeur": 4.0,
	"planche": 0.25, "fibre": 0.02, "pierre": 0.35, "silex": 0.10, "ble": 0.04, "minerai": 0.60, "lingot": 0.80, "compost": 0.30, "charbon": 0.08, "resine": 0.05,
	"cristal": 0.30, "coquille": 0.12, "perle": 0.02, "poudre_feu": 0.06, "poudre_noire": 0.06, "ciment": 0.15, "etoile": 0.80, "champignon": 0.05, "corde": 0.10, "tissu": 0.10, "argile": 0.30, "sable": 0.25, "brique": 0.30, "verre": 0.15, "clou": 0.01, "acier": 0.80, "farine": 0.05, "melon": 1.0, "coco": 0.5,
	"oeuf": 0.05, "oeuf_feconde": 0.1, "lait": 0.35, "beurre": 0.1, "fromage": 0.3, "viande": 0.4, "steak": 0.3, "volaille": 0.6, "poulet_roti": 0.5, "cuir": 0.3, "plume": 0.005, "foin": 0.25, "grain": 0.05, "appat": 0.3, "caisse_vide": 4.0, "caisse_pleine": 25.0, "cloche": 0.6, "veste_cuir": 2.0, "chapeau_plume": 0.2,
	"chapeau": 0.2, "masque": 0.5, "tenue": 1.0, "tenue_renforcee": 3.0, "gants": 0.3, "gants_renforces": 0.6, "sac_dos": 1.0, "grand_sac": 2.0, "bottes": 1.0, "palmes": 0.8, "fruits_secs": 0.01, "banane_seche": 0.01, "champignon_sec": 0.01,
	"hache_acier": 3.0, "pioche_acier": 3.5, "pelle": 2.0, "machette": 1.2, "gourde": 0.8, "lampe": 1.0,
	"hache": 2.0, "pioche": 2.5, "hache_fer": 3.0, "pioche_fer": 3.5, "hache_etoile": 2.5, "pioche_etoile": 3.0, "faucille": 1.2, "seau": 1.5, "arrosoir": 2.0, "flambeau": 0.8, "longue_vue": 0.8}

const MATIERES := {"branchage": "bois", "lance_fer": "metal", "epee": "metal", "fleche": "bois", "fleche_fer": "bois", "fleche_narco": "bois", "fleche_feu": "bois", "fleche_grappin": "metal", "hache_parfaite": "metal", "pioche_parfaite": "metal", "argile": "pierre", "brique": "pierre", "verre": "pierre", "clou": "metal", "acier": "metal", "pelle": "metal", "machette": "metal", "lampe": "metal", "coco": "bois", "planche": "bois", "charbon": "bois", "pierre": "pierre", "silex": "pierre", "minerai": "pierre", "cristal": "pierre", "coquille": "pierre", "perle": "pierre", "etoile": "pierre", "lingot": "metal"}

# Un outil fabriqué peut être mieux que prévu : [nom, combien il récolte et dure en plus, couleur].
const QUALITES := [["", 1.0, Color(1, 1, 1, 0)], ["Solide", 1.25, Color(0.47, 0.82, 0.38)], ["Rare", 1.55, Color(0.34, 0.62, 1.0)], ["Épique", 1.95, Color(0.76, 0.42, 1.0)], ["Légendaire", 2.6, Color(1.0, 0.70, 0.22)]]

static var _images := {}


## De quoi c'est fait, pour l'oreille : « bois », « pierre », « metal » ou « doux ».
static func matiere(quoi: String) -> String:
	if MATIERES.has(quoi):
		return MATIERES[quoi]
	return "metal" if quoi.ends_with("_fer") or quoi.ends_with("_etoile") or quoi.ends_with("_acier") else "bois" if genre(quoi) == Genre.OUTIL else "doux"


## Le bruit d'une bouchée : ça croque, ça se mâche ou ça se boit.
static func bouchee(quoi: String) -> String:
	var f := fiche(quoi)
	if f.get("modele", "") in ["ob_fiole", "ob_soupe", "ob_pichet", "ob_lait"]:
		return "boire"
	return "mange" if quoi in ["carotte", "mais", "mais_grille", "pain", "biscuit", "tarte", "pomme", "oignon", "croissant", "fruits_secs", "champignon_sec"] else "mache"


static func poids(quoi: String) -> float:
	return POIDS.get(quoi, 0.03 if quoi.begins_with("baie_") else 0.01 if quoi.begins_with("graine_") or quoi.begins_with("arbre_") else 0.1)


## Tire au sort la qualité d'un outil qu'on vient de fabriquer. bonus : les points d'artisanat.
static func tire_une_qualite(bonus := 0) -> int:
	var t := randf() + bonus * 0.012
	return 4 if t > 0.985 else 3 if t > 0.93 else 2 if t > 0.80 else 1 if t > 0.52 else 0


## « Hache en fer · Rare »
static func nom_entier(c: Dictionary) -> String:
	var q: int = c.get("q", 0)
	return nom(c.quoi) + ("  ·  " + QUALITES[q][0] if q > 0 else "")


static func famille(outil: String) -> String:
	return FAMILLES.get(outil, outil)


static func fiche(quoi: String) -> Dictionary:
	if quoi.begins_with("arbre_"):
		var espece: String = ARBRES.get(quoi.trim_prefix("arbre_"), "arbre")
		var de := "d'" if espece[0] in "aeéêiouh" and espece != "hêtre" else "de "
		return {"nom": "Graine " + de + espece, "genre": Genre.ARBRE, "pile": 50, "image": "gland", "aide": "À planter dans la terre. L'arbre met 25 minutes à grandir."}
	if quoi == "moisi":                     # dans une recette : l'un ou l'autre
		return {"nom": "Viande avariée (ou champignon)", "genre": Genre.NOURRITURE, "pile": 100, "image": "viande_avariee"}
	return FICHES.get(quoi, {"nom": quoi, "genre": Genre.MATIERE, "pile": 1})


static func nom(quoi: String) -> String:
	return fiche(quoi).nom


static func genre(quoi: String) -> Genre:
	return fiche(quoi).genre


static func pile(quoi: String) -> int:
	return fiche(quoi).pile


static func image(quoi: String) -> Texture2D:
	var fichier: String = fiche(quoi).get("image", quoi)
	if not _images.has(fichier):
		_images[fichier] = load("res://interface/objets/%s.png" % fichier)
	return _images[fichier]


## Ce que ça fait, en quelques mots.
static func aide(quoi: String) -> String:
	var f := fiche(quoi)
	if f.has("aide"):
		return f.aide
	match f.genre:
		Genre.NOURRITURE:
			var l: Array[String] = []
			for effet: Array in [["faim", "nourriture"], ["soif", "eau"], ["vie", "santé"]]:
				if f.has(effet[0]):
					l.append("+%s %s" % [String.num(f[effet[0]], 1).trim_suffix(".0"), effet[1]])
			if f.has("effet"):
				l.append("%s pendant %d min" % [EFFETS[f.effet[0]], int(f.effet[1] / 60.0)])
			return ", ".join(l)
		Genre.GRAINE:
			return "À semer dans une parcelle de culture."
		Genre.HABIT:
			return HABITS[quoi][2] + "  Clic droit : mettre."
		Genre.PLAN:
			return "Clic droit : apprend un schéma au hasard, sans dépenser de points."
	if quoi in ["cuir", "plume"]:
		return {"cuir": "La peau des vaches. Solide : pour une veste et des bottes.", "plume": "Les poules en laissent. Pour un beau chapeau et des coussins."}[quoi]
	return {"corde": "Des fibres tressées, à la main ou au rouet. Pour les échelles, les habits et les beaux outils.", "tissu": "Se tisse au rouet. Pour les habits, les sacs et les tapis.", "argile": "Se creuse à la pelle, près de l'eau. Au four, elle devient des briques.",
		"sable": "Se creuse à la pelle, sur les plages et les berges. Au four, il devient du verre.", "brique": "Pour une belle maison de brique, la forge et la poterie.", "verre": "Pour les fenêtres, la serre, les lampes et le masque de plongée.", "clou": "Dix clous dans un lingot. Pour les gros meubles.",
		"acier": "Du fer et du charbon, à la forge. Trois fois plus solide que la pierre.", "farine": "Du blé écrasé au mortier. Pour le pain, les gâteaux et les biscuits.", "charbon": "Ce qui reste d'une planche brûlée dans un feu ou un four. Pour la poudre noire.", "resine": "Coule parfois d'un arbre. Pour le baume, l'élixir et les beaux manches.", "cristal": "Se cache dans les rochers. Pour la longue-vue et la lampe d'étoile.",
		"coquille": "Les huîtres, au fond du lac et de la mer. Pour le ciment.", "perle": "Rare, dans les huîtres. Pour la potion d'oubli et la lampe d'étoile.", "poudre_feu": "Pour le stimulant et la poudre noire.", "poudre_noire": "Ne la laisse pas près du feu. Pour les barils.",
		"ciment": "Tient les pierres ensemble. Pour le puits.", "etoile": "Tombé du ciel. Plus dur que le fer, et il brille la nuit.", "planche": "Pour construire et fabriquer.", "fibre": "Pour attacher et tresser.", "pierre": "Pour les outils et le feu.", "silex": "Pour les lames.",
		"ble": "Trois gerbes font un pain, au feu de camp.", "minerai": "Se fond dans un four. On en trouve dans les montagnes, à la pioche.", "lingot": "Pour les outils solides, la marmite, les lanternes.", "compost": "Une parcelle pousse deux fois plus vite avec."}.get(quoi, "")
