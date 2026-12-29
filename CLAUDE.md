# Dernier Feu — notes pour Claude

Jeu de survie solo à la première personne, sur PC Windows, fait avec Ilyass **étape par étape**.
Il décrit une étape, Claude la code et la teste, Ilyass joue, il valide, on passe à la suivante.
On n'ajoute **rien** qu'il n'a pas demandé pour l'étape en cours.

## Où on en est
- **V1** : vue à la première personne, vraies mains, terrain plat. Marcher, courir (Shift), sauter, Échap = pause. Pas de barre de vie ni d'interface.
- **V2** : placement des mains refait (poings relâchés, dos visible, avant-bras partant des coins, main droite en avant). Système de « tenues » prêt pour les outils et les armes.
- **V3-V4** : Ilyass a comparé une main, deux mains et mains baissées, et a choisi **deux mains** (poings relâchés, écartés, manches visibles). Il trouve les mains « juste parfaites » : ne plus y toucher sans qu'il le demande.
- **Arbres (en cours, pas encore dans le jeu)** : huit modèles dans `atelier/`. Ilyass les a validés (« parfait ») et veut **les huit**, mélangés dans le jeu.
  Ses consignes : arbres importants, niveau de modélisation de The Forest mais **pas aussi grands** (4 à 9 m), **pas de sapins** (« fait trop hiver »), des arbres normaux à feuilles, un bel univers **joyeux**.
  Numéros : 1 chêne, 2 érable, 3 bouleaux, 4 saule pleureur, 5 cerisier en fleurs, 6 pommier, 7 vieil arbre noueux, 8 érable doré.
- **Rochers (en cours, pas encore dans le jeu)** : huit modèles dans `atelier/`, planche numérotée envoyée : 1 gros rocher moussu, 2 bloc anguleux, 3 dalles empilées, 4 pierre dressée, 5 galets, 6 rocher fleuri, 7 arche, 8 piton. Une autre graine dans `roches.py` donne une autre variante du même type.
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
| `jeu/monde/` | sol, ciel, lumière |
| `jeu/personnage/` | `personnage.gd` déplacements · `vue.gd` caméra · `tenues.gd` toutes les poses des mains · `bras.gd` mélange les poses, calcule coudes et doigts · `touches.gd` |
| `jeu/interface/` | pause |
| `jeu/essai/` | `photo.gd` : partie d'essai automatique avec photos |
| `jeu/outils/` | fabrication des bras et de la peau (`bras.py`, `peau.py`, `tissu.py`), `prepare.sh`, `publie.py` (à lancer depuis le dépôt) |
| `atelier/` | fabrication des arbres (hors du jeu) : `outils/rameaux.py` feuilles et fleurs → `ecorces.py` écorces → `foret.py` arbres (`arbre.py` = boîte à outils) ; tout se régénère dans `atelier/arbres/` (non versionné) ; `scene/` = matières et photos (`arb`) |
| | rochers : `outils/pierre.c` + `roches.py` (sculpture fine, modèle léger de 12 000 à 24 000 triangles, relief et ombres reportés en images) ; `vegetation.py` = fougères, fleurs, herbes ; `photos_roches.sh` et `planche_roches.py` = images. Compter 15 min pour tout refaire, `--vite` pour un aperçu |
| `lanceur/` | la petite fenêtre qui met le jeu à jour puis le lance |
| `installation/` | `Installer.bat` + `installer.ps1`, utilisés une seule fois |

## Travailler
1. `bash jeu/outils/prepare.sh` (environ 1 min 30 la première fois) : installe Godot 4.6.3 dans un dossier isolé et les commandes `gdl`, `gd`, `joue`.
2. Coder, puis tester : `joue "s0.5 pa kW kShift s1.5 pb i" 1200x675` → photos `jeu/.essais/a.jpg`, `b.jpg`.
   `s` attendre · `p` photo · `k`/`l` appuyer/relâcher une touche · `v lacet,tangage` · `m dx,dy` souris · `h` hauteur max · `i` infos.
   Le rendu est logiciel (environ 4 s par photo) : la fluidité réelle ne se mesure que sur le PC d'Ilyass (RTX 4060 portable, 32 Go).
3. Publier : augmenter `config/version` dans `jeu/project.godot`, puis `python3 jeu/outils/publie.py "Ce qu'il y a de nouveau" --envoie`.

## Mise à jour chez Ilyass
- Le lanceur lit la branche **`jeu`** de ce dépôt (public) : `version.json` + `jeu.pck`. Il télécharge si l'empreinte a changé, sinon il lance le jeu. Rien à faire de son côté.
- `publie.py --envoie` remplace la branche `jeu` par un seul commit (pas d'historique, pour que le dépôt reste léger). Limite de GitHub : 100 Mo par fichier ; au-delà, découper en plusieurs `.pck` (le lanceur accepte plusieurs fichiers, `jeu.pck` est celui qui démarre).
- Son vrai bureau est `OneDrive\Bureau` (et non `Desktop`, qu'il ne voit pas).
- Installé dans `%LOCALAPPDATA%\DernierFeu`. Garder Godot 4.6.3 tant que l'installateur n'est pas changé : le moteur du PC et celui des tests doivent être pareils.

## Ajouter un outil ou une arme
1. Dans `tenues.gd`, écrire une nouvelle tenue (`Tenues.tient(poignet, manche, pointe)` place une main sur un manche).
2. Accrocher le modèle à `cotes[1].prise/Point` (main droite) : Y = haut du manche, -Z = vers l'avant, X = droite.
3. `bras.change_tenue(tenue)` fait la transition. Mettre le modèle sur le calque 2 avec `use_fov_override` à 55 comme les bras.
Déjà vérifié avec des formes simples : `joue "s0.6 Ohache s0.8 pa Ofusil s0.8 pb"`. Placement qui marche : outil en bas à droite, tête vers le centre, milieu de l'écran libre.

## Pièges connus
- Fichiers GLB : les faces vues de l'extérieur doivent tourner dans le sens inverse des aiguilles d'une montre, sinon on voit l'intérieur (troncs sombres et troués).
- Arbres : 50 000 à 120 000 triangles chacun de près ; prévoir des versions allégées au loin et du vent avant de les mettre dans le jeu.
- Les bras ont leur propre angle de vue (55°), sinon les mains sont étirées par la caméra.
- Les bras sont sur le calque 2 et ont leur propre lumière (`SoleilDesBras`) : leurs ombres ne tombent pas sur le sol.
- Images compressées (BC7) et filtrage anisotrope : très lents sans carte graphique, `photo.gd` les remplace pendant les essais.
- La main droite est le miroir de la gauche (`bras.py`).
