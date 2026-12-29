# Dernier Feu — notes pour Claude

Jeu de survie solo à la première personne, sur PC Windows, fait avec Ilyass **étape par étape**.
Il décrit une étape, Claude la code et la teste, Ilyass joue, il valide, on passe à la suivante.
On n'ajoute **rien** qu'il n'a pas demandé pour l'étape en cours.

## Où on en est
- **V1** : vue à la première personne, vraies mains, terrain plat. Marcher, courir (Shift), sauter, Échap = pause. Pas de barre de vie ni d'interface.
- **V2** : placement des mains refait (poings relâchés, dos visible, avant-bras partant des coins, main droite en avant). Système de « tenues » prêt pour les outils et les armes.
- **V3-V4** : Ilyass a comparé une main, deux mains et mains baissées, et a choisi **deux mains** (poings relâchés, écartés, manches visibles). Il trouve les mains « juste parfaites » : ne plus y toucher sans qu'il le demande.
- **V5** : les 8 arbres et les 8 rochers sont dans le jeu, dans une **clairière d'essai** (`monde/clairiere.gd`), avec herbe, vent, troncs et rochers solides. Ce n'est **pas la map** (elle viendra plus tard) : c'est pour qu'Ilyass voie le rendu et demande des changements.
  Ses consignes : arbres importants, niveau de modélisation de The Forest mais **pas aussi grands** (4 à 9 m), **pas de sapins** (« fait trop hiver »), des arbres normaux à feuilles, un bel univers **joyeux**, tout mélanger.
  Arbres : 1 chêne, 2 érable, 3 bouleaux, 4 saule pleureur, 5 cerisier en fleurs, 6 pommier, 7 vieil arbre noueux, 8 érable doré.
  Rochers : 1 gros rocher moussu, 2 bloc anguleux, 3 dalles empilées, 4 pierre dressée, 5 galets, 6 rocher fleuri, 7 arche, 8 piton. Une autre graine dans `roches.py` donne une autre variante.
  Verdict d'Ilyass : « Le jeu est magnifique, c'est parfait ». Il a demandé d'enlever la clairière mais de **garder les arbres, rochers et décorations en réserve** pour les biomes, plus tard. `clairiere.gd` reste donc là, sans être utilisé.
- **V6** : **abattre un arbre à mains nues**, « comme Ark », pareil pour toutes les espèces. Clic gauche (ou maintenu) : les poings alternent, chaque coup creuse le tronc, fait voler des éclats et donne 2 planches ; au 10e, l'arbre craque, bascule, s'écrase (+6 planches), perd ses feuilles et s'effrite ; la souche éclatée reste. Les planches s'accumulent dans l'inventaire (données seulement, pas encore de fenêtre) et un petit avis montre le total. Terrain : `essai_arbres.gd`, un pré et 20 arbres, rien d'autre.
  Réglages : `Arbre.COUPS`, `PLANCHES_PAR_COUP`, `PLANCHES_DE_LA_CHUTE` ; `Frappe.CADENCE`. À confirmer par Ilyass : les sons (Claude ne peut pas les écouter) et la fluidité.
- **Annoncé par Ilyass pour plus tard** : construire avec les planches, créer des biomes. Idée laissée de côté pour l'instant : la hache et les planches coupées dans le tronc couché.
- Pas encore fait, à proposer sans l'ajouter d'office : jambes et ombre du corps, bruits de pas.

## Le jeu visé (idée validée, on y va petit à petit)
Une île infectée : ramasser, fabriquer, bâtir sa base, tenir la nuit contre des hordes, boss, créatures à dompter.
Ses jeux préférés : Black Ops Zombies, Minecraft, Ark, Grand Fantasia. Look **réaliste**. Il n'aime pas l'effet cubique ni le style BD.
L'ancienne version web (tout codé d'un coup, abandonnée) est sur la branche `ancien-jeu` : bon réservoir de règles, d'équilibrage et d'idées.

## Façon de parler à Ilyass
Français, court : 1-2 phrases puis petites sections en gras avec quelques puces. Honnête. Ne pas lui donner du travail que Claude peut faire.
Code aéré et commenté en français (il est étudiant en génie logiciel).

## Rangement
| Dossier | Contenu |
|---|---|
| `jeu/` | le projet Godot 4.6.3 (GDScript) |
| `jeu/monde/` | `monde.gd` lumière, ciel, sol · `decor.gd` donne un arbre ou un rocher (`Decor.pose(parent, "chene", place, tourne, taille)`) · `clairiere.gd` terrain d'essai · `herbe.gd` · matières (`ecorce`, `feuillage`, `rocher`, `herbe`, `sol`) · `vent.gdshaderinc` et `pre.gdshaderinc` partagés · `matieres/` réglages fabriqués par `assemble.gd` |
| `jeu/monde/` (abattre) | `arbre.gd` coups, creux, forme exacte du tronc · `chute.gd` craque → bascule → vraie physique → couché → s'effrite · `entaille.gdshaderinc` creux et dents de la cassure (partagé par l'écorce et `cassure.gdshader`) · `effets.gd` + `effets/` éclats, feuilles, poussière · `planche_volante.gd` · `sons.gd` |
| `jeu/sons/` | fabriqués par `atelier/outils/sons.py` à partir de sons libres (CC0) |
| `jeu/decor/` | les modèles et images finis (gros fichiers) : ne pas les modifier à la main |
| `jeu/personnage/` | `personnage.gd` déplacements · `vue.gd` caméra · `tenues.gd` toutes les poses des mains · `frappe.gd` les coups de poing (minutage, visée tolérante, petit pas vers le tronc) · `inventaire.gd` · `bras.gd` mélange les poses, calcule coudes et doigts · `touches.gd` |
| `jeu/interface/` | pause · `chargement.gd` premier écran : ouvre `arbres.pck` et `rochers.pck`, puis lance le monde |
| `jeu/essai/` | `photo.gd` : partie d'essai automatique avec photos · `chutes.tscn` : fait tomber toutes les espèces sans images et mesure comment elles se couchent (`gdl /jeu --fixed-fps 60 res://essai/chutes.tscn`) · `icone.gd` : image d'inventaire à partir du vrai modèle |
| `jeu/outils/` | fabrication des bras et de la peau (`bras.py`, `peau.py`, `tissu.py`), `prepare.sh`, `publie.py` (à lancer depuis le dépôt) |
| `atelier/` | fabrication des arbres (hors du jeu) : `outils/rameaux.py` feuilles et fleurs → `ecorces.py` écorces → `foret.py` arbres (`arbre.py` = boîte à outils) ; tout se régénère dans `atelier/arbres/` (non versionné) ; `scene/` = matières et photos (`arb`) |
| | rochers : `outils/pierre.c` + `roches.py` (sculpture fine, modèle léger de 12 000 à 24 000 triangles, relief et ombres reportés en images) ; `vegetation.py` = fougères, fleurs, herbes ; `photos_roches.sh` et `planche_roches.py` = images. Compter 15 min pour tout refaire, `--vite` pour un aperçu |
| `atelier/` → `jeu/` | `foret.py` (30 s) et/ou `roches.py`, puis `vers_jeu.py` (images réduites, formes solides → `jeu/sources/`, non versionné), puis `gdl /jeu --import` et `gdl /jeu -s res://outils/assemble.gd` (scènes `.scn` avec trois versions par arbre, collisions, matières). Changer seulement une teinte ou la mousse : éditer `assemble.gd` et le relancer |
| `lanceur/` | la petite fenêtre qui met le jeu à jour puis le lance |
| `installation/` | `Installer.bat` + `installer.ps1`, utilisés une seule fois |

## Travailler
1. `bash jeu/outils/prepare.sh` (environ 1 min 30 la première fois) : installe Godot 4.6.3 dans un dossier isolé et les commandes `gdl`, `gd`, `joue`.
2. Coder, puis tester : `joue "s0.5 pa kW kShift s1.5 pb i" 1200x675` → photos `jeu/.essais/a.jpg`, `b.jpg`.
   Avant : `rm jeu/essai/.gdignore` ; après (avant de publier) : `touch jeu/essai/.gdignore`. `A espèce,distance[,angle]` va devant un modèle, `D espèce` donne la distance, `P x,z` déplace, `i` donne aussi les triangles.
   `s` attendre · `p` photo · `k`/`l` appuyer/relâcher une touche · `v lacet,tangage` · `m dx,dy` souris · `h` hauteur max · `i` infos · `c`/`C` appuyer/relâcher le clic gauche · `Fchene,9` donne 9 coups à distance (il tombe vers la droite) · `I` inventaire et arbres entamés.
   Le rendu est logiciel (environ 12 s par photo avec le décor) : la fluidité réelle ne se mesure que sur le PC d'Ilyass (RTX 4060 portable, 32 Go).
3. Publier : augmenter `config/version` dans `jeu/project.godot`, puis `python3 jeu/outils/publie.py "Ce qu'il y a de nouveau" --envoie`.

## Mise à jour chez Ilyass
- Le lanceur lit la branche **`jeu`** de ce dépôt (public) : `version.json`, `jeu.pck` (petit, change à chaque fois), `arbres.pck` et `rochers.pck` (gros, retéléchargés seulement si leur contenu change). Il télécharge si l'empreinte a changé, sinon il lance le jeu. Rien à faire de son côté.
- `publie.py --envoie` remplace la branche `jeu` par un seul commit (pas d'historique, pour que le dépôt reste léger). Limite de GitHub : 100 Mo par fichier ; `arbres.pck` est déjà à 87 Mo, donc un nouveau groupe de modèles = un nouveau `.pck` (ajouter un preset dans `export_presets.cfg` et une ligne dans `GROS` de `publie.py`).
- Son vrai bureau est `OneDrive\Bureau` (et non `Desktop`, qu'il ne voit pas).
- Installé dans `%LOCALAPPDATA%\DernierFeu`. Garder Godot 4.6.3 tant que l'installateur n'est pas changé : le moteur du PC et celui des tests doivent être pareils.

## Ajouter un outil ou une arme
1. Dans `tenues.gd`, écrire une nouvelle tenue (`Tenues.tient(poignet, manche, pointe)` place une main sur un manche).
2. Accrocher le modèle à `cotes[1].prise/Point` (main droite) : Y = haut du manche, -Z = vers l'avant, X = droite.
3. `bras.change_tenue(tenue)` fait la transition. Mettre le modèle sur le calque 2 avec `use_fov_override` à 55 comme les bras.
Déjà vérifié avec des formes simples : `joue "s0.6 Ohache s0.8 pa Ofusil s0.8 pb"`. Placement qui marche : outil en bas à droite, tête vers le centre, milieu de l'écran libre.

## Pièges connus
- Un carré noir qui bave à l'écran = une valeur invalide dans un shader (division par zéro, `normalize` d'un vecteur nul, `pow` d'un nombre négatif). Vérifier surtout les creux profonds et la fin de vie des particules.
- Un `RigidBody3D` ne supporte pas l'échelle : planter les arbres à taille 1. Le joueur est sur le calque 2 pour que l'arbre qui tombe ne le projette pas.
- Les bouleaux poussent par trois : `Decor.pose(..., "bouleau", ...)` plante trois arbres séparés.
- Les effets et les sons sont préparés au chargement (`Effets.prepare`, `Sons.prepare`) : y ajouter tout nouvel effet, sinon le premier usage saccade.
- Essayer le jeu emballé ici est très lent (images compressées) : couper `render_loop_enabled` et ne dessiner que les photos.
- Fichiers GLB : les faces vues de l'extérieur doivent tourner dans le sens inverse des aiguilles d'une montre, sinon on voit l'intérieur (troncs sombres et troués).
- Arbres : trois versions (près, 19 m, 47 m). Les rameaux s'échangent un par un dans `feuillage.gdshader` grâce à la position des yeux (`oeil`, variable globale mise à jour par `monde.gd`) : ne pas utiliser `CAMERA_POSITION_WORLD`, qui est fausse dans les ombres.
- Vue d'arrivée : environ 5,5 millions de triangles, dont la moitié pour l'herbe. Fluidité à confirmer par Ilyass.
- Les lumières `RenvoiDeLHerbe` et `ClarteDuCiel` éclairent le monde mais pas les mains (calque 1 seulement).
- Les bras ont leur propre angle de vue (55°), sinon les mains sont étirées par la caméra.
- Les bras sont sur le calque 2 et ont leur propre lumière (`SoleilDesBras`) : leurs ombres ne tombent pas sur le sol.
- Images compressées (BC7) et filtrage anisotrope : très lents sans carte graphique, `photo.gd` les remplace pendant les essais.
- La main droite est le miroir de la gauche (`bras.py`).
