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
- **V7** : nouveau **ciel** (vrais nuages en volume qui avancent avec le vent), **coup de poing** refait (droit, crochet, plongeant, jamais deux fois le même de suite ; même vitesse, il la trouve « à peu près parfaite »), **13 coups** par arbre, sons de la chute baissés de 10 dB. L'arbre couché perd feuilles et branches 1 s plus tôt qu'avant et ne laisse que son **tronc nu au sol** ; tronc et souche disparaissent après **3 minutes** (`Chute.duree_tronc`).
  Avis d'Ilyass sur la V6 : « Parfait », mais il trouve les **bruitages « dégueulasses »** : il veut s'en occuper plus tard, ne pas y toucher d'ici là.
  Avis d'Ilyass sur la V7 : « C'est bien ».
- **V8** : la **vraie map**, une île inspirée de ARK (le jeu, pas « Arc »). Il a demandé : rochers, arbres, rivière, lac, **plusieurs étangs** (plus tard il faudra boire), montagne, collines, **plaines (« c'est important »)**, un coin de **neige**, savane (« si tu veux »), **pas de dunes ni de biome de sable** (il n'aime pas), map **agrandie de 30 %** pour y mettre plus tard des zones plus difficiles. **Pas d'animaux, rien d'autre.** Le bruit de l'arbre qui tombe est remplacé (il le détestait) par un bruissement et un choc sourd.
  En voyant les premières photos : « le monde a l'air vide, fade », il veut un monde **bien texturé** (sol, relief, vue au loin) et rempli de tout ce qu'il y a dans la nature. D'où les vrais scans (Poly Haven, ambientCG) : sols, plantes, falaises, bois mort. **Ne plus lui montrer de photos de chantier sans végétation.**
  L'île : 2,8 km de côté, 4,1 km² de terre, sommet à 307 m, environ 27 500 arbres (14 espèces), 8 500 rochers et bois morts scannés, 15 étangs, une cascade de 17 m, des falaises et 9 aiguilles rocheuses.
  Avis d'Ilyass sur la V8 : « C'est bien, mais je suis pas fan » du décor ; **la taille de la map est parfaite** ; **« beaucoup trop d'herbes »** ; il veut **vraiment le même style que ARK Survival Evolved** (« on dirait préhistorique », « c'est tellement bien fait »), textures et déplacements compris.
- **V8.1** : **déplacements comme dans ARK** : marche 4,93 m/s, sprint 8,92, nage 3,0 (chiffres du wiki) ; élan et freinage progressifs (`prend_de_l_elan`), les yeux glissent au-dessus des petites bosses (`Vue.suit_le_sol`), balancement des pas remis à l'endroit. À confirmer par Ilyass.
- **V9** : **le décor refait façon ARK**. On ne copie pas leurs fichiers, on refait le même style avec nos modèles et des scans CC0. Ce qui fait ce style : **sol presque nu** (mousse olive, terre, sable) et herbe **seulement par plaques** (11 % de l'île) ; plantes préhistoriques (cycas, fougères arborescentes, bananiers, grandes fougères) ; grands arbres droits et serrés, avec des lianes ; **séquoias géants** (33 m, incassables à mains nues comme dans ARK) ; gros rochers gris ronds en famille ; larges berges et plages de sable ; brume bleue au loin, humide dans la jungle.
  Biomes : jungle à l'est et au sud-ouest, séquoias au sud-est (à la place de la savane), hautes terres rocheuses à l'ouest, plaines avec des bois, bande d'arbres roux juste avant la neige. Départ sur une berge de sable, face à la montagne. La rivière est plus large. **44 500 arbres (19 espèces), 24 700 rochers et bois morts.**
  Le sable des berges et des plages n'est pas un biome de dunes (il n'en veut pas). Toujours pas de sapins : les jeunes séquoias n'ont de branches qu'en haut.
  Avis d'Ilyass sur l'image de la V9 : « trop cartoonesque », « peut-être un peu trop illuminé », pas assez proche de ARK. Il veut s'en rapprocher « le plus possible », en regardant des photos de qualité.
- **V10** : **la lumière réglée sur de vraies captures de ARK, et le relief refait**.
  - *Lumière* : mesurée avec `atelier/outils/mesure_image.py` (clarté médiane 0,20 à 0,48 dans ARK ; la V9 était à 0,55–0,65). Soleil bas (34°) et presque en face à l'arrivée ; ciel et lumières d'appoint divisés par trois ; feuilles qui ne s'éclairent plus toutes seules (elles laissent passer le soleil seulement à contre-jour, `contre_jour()`) ; tableau de couleurs `Teintes` (verts olive, noirs profonds) ; image plus nette et coins assombris (`finition.gdshader`) ; l'œil s'habitue à l'ombre (`monde.air_du_biome`) ; eau claire gris-bleu au lieu de turquoise ; sable brun ; brume bleue.
  - *Relief* : montagnes en cônes géants avec des nervures (`montagne()`), **volcan** de 390 m avec lac de lave et fumée (tomber dedans ramène au bord), pic rouge, pic blanc, pic boisé ; **marais** au sud-ouest avec palétuviers et algues ; sept **arches**, dalles, affleurements, aiguilles en mer (`outils/pierres.py`, paquet `geants.pck`) ; **sentiers** entre les lieux et jusqu'en haut des montagnes ; cascade de 24 m refaite. Même taille de carte.
  Avis d'Ilyass sur la V10 : graphismes « bien », mais « il y a un truc qui manque » ; des morceaux de la map mal formés ; les plantes n'apparaissent que de trop près. PC : 42 à 68 images par seconde (RTX 4060 portable, 1920 × 1200).
- **V11** : **la map corrigée, tout se voit beaucoup plus loin, plus de détails**.
  - *Relief* (`carte.py`) : falaises tracées à partir d'une vraie distance (`d_`), donc plus de petits bouts ni de couvercles ; vallée de la rivière et rives fondues dans le terrain ; étangs et lac sans bourrelet ; embouchure ; le pic vert n'est plus raboté par la plage ; sentiers en lacets sur un seul versant, avec talus fondus, pente limitée (`adoucit`) et virages élargis. `assieds()` passe après la plantation : aucun rocher ne flotte, ne bouche un sentier ni n'avale un arbre (dimensions dans `atelier/outils/boites.json`, refaites par `jeu/essai/boites.gd`).
  - *Distances* (`flore.gd`, tableau en tête du fichier) : une plante garde la même place de 0 à 330 m. Cailloux et branches jusqu'à 46 m, buissons et roseaux jusqu'à 800 m, herbe jusqu'à 124 m, rochers deux fois plus loin. Photos des arbres lointains deux fois plus fines, en deux planches (`decor/loin_a`, `loin_b`, chacune son paquet).
  - *Détails* : lianes qui pendent des falaises et des arches (`outils/rideaux.gd`), buissons à fleurs, pollen dans les rayons de soleil et feuilles qui tombent (`ambiance.gd`), ombre sous les cailloux.
  - *Fluidité* : SSIL retiré, SSAO et ombres douces un cran plus bas pour payer les distances. `fluidite.txt` note maintenant les millisecondes (carte graphique et processeur), les dessins, les triangles et l'endroit : à lire avant la prochaine optimisation.
- **V12** : **la survie** (« on va rajouter des éléments pour que le jeu soit jouable » : manger, boire, ramasser, construire, cueillir des baies comme dans ARK, planter, agriculture, blé). **Pas d'animaux** : il l'a dit clairement, ce sera une autre étape.
  - *Corps* (`personnage/vie.gd`) : santé, endurance, faim (28 min), soif (20 min). On guérit quand on a mangé et bu. Chutes, lave. Mort : le sac reste sur place, retour au lit ou à l'arrivée.
  - *E* (`survie/recolte.gd`, tableau `GAINS`) : toutes les plantes, buissons, cailloux et branches se ramassent (E gardé enfoncé continue), repoussent en 12 à 15 min loin des yeux ; eau douce (la mer est salée) ; 46 carrés de blé sauvage (`ble_sauvage.gd`).
  - *Outils* : hache (chêne en 5 coups, 8 planches par coup), pioche (les rochers cassent et reviennent après 20 min), faucille, seau. Gestes dans `coup.gd` (`Coup.geste`), poses dans `tenues.gd` (`Tenues.avec`). Chaque arbre coupé donne 2 graines à planter (25 min pour grandir). Les séquoias ne tombent jamais, mais donnent un peu de bois à la hache.
  - *Sac* (`survie/sac.gd`, `interface/fenetre.gd`, Tab) : 45 cases dont 9 dans la barre, glisser-déposer, fabrication avec recettes (`recettes.gd`), coffre, feu, compost, parcelle : même fenêtre, panneau de droite différent.
  - *Construction* (B, `survie/batir.gd`, `batiments.gd`, `pieces.gd`) : grille de 3 m, 11 pièces de maison et 6 meubles. Une pièce s'accroche si quelque chose la tient ; en démontant (X), ce qui ne tient plus tombe, moitié remboursée.
  - *Agriculture* (`survie/culture.gd`) : blé, maïs, carottes, patates douces, 4 baies ; arroser au seau (ou automatique près de l'eau douce), compost deux fois plus vite.
  - *Objectifs* en haut à gauche (`Partie.OBJECTIFS`), sauvegarde automatique toutes les 45 s (`user://partie.save`), « Nouvelle partie » dans la pause.
- **V12.1** : la caméra et le clic étaient bloqués dès qu'une invite « E », un outil ou la construction était à l'écran (le point blanc du centre arrêtait la souris). Voir « Pièges connus ».
- **V12.2**, « une belle maintenance » (« trouver des bugs encore que j'ai pas visualisé », « meilleure jouabilité ») + « ajoute vite fait mode vol, touche P » :
  - *Vol* (`Personnage.vole`, P) : on va où on regarde, Espace monte, Ctrl ou C descend, Maj 48 m/s ; ne fatigue pas, on retombe sans se faire mal, gardé dans la sauvegarde ; la fluidité mesurée en vol ne baisse pas les réglages.
  - *Jouabilité* : E sur un rocher donne des pierres, E sur le bois mort des planches ; cercle clair autour de la plante visée ; barre de solidité ; F mange ; boussole avec la maison et le sac perdu (`interface/boussole.gd`) ; « Ranger » et « Tout déposer » ; clic gardé pour bâtir en série ; ce qui déborde du sac tombe par terre au lieu de disparaître ; objectifs avec compte (5/16).
  - *Bugs* : escalier infranchissable en haut, coffre qui flottait quand on enlevait son plancher, joueur coincé dans la fondation posée sous ses pieds, fantôme de construction caché derrière un mur, sac ouvert par Alt+Tab, souris bloquée pendant le retour après la mort.
  - *Fluidité* : MSAA 2× (4× avant) ; `fluidite.txt` plus détaillé ; `banc.txt` : ce que coûte chaque effet sur son PC, mesuré une fois par version pendant le chargement. À lire avec `device_stage_files` (dossier connecté en lecture) avant de toucher aux graphismes.
  Avis d'Ilyass sur la V12 : jouable, il a signalé la caméra. À confirmer par lui : la fluidité, les sons (doux exprès), la difficulté.
- **V13** (31 déc.) : « rajoute tout ce que tu peux rajouter, comme une mise à jour qu'un jeu ferait », **toujours sans animaux**. Publiée par morceaux. Il a d'abord demandé une baie visible dans la main, puis « non, oublie, garde comme c'était ».
  - *Jour et nuit* (`monde/ciel/journee.gd`) : jour 21 min, nuit 8 min. Une seule lumière à ombres sert pour le soleil puis la lune. Tout passe par les valeurs globales `jour`, `soleil_vrai`, `lune`, `vers_soleil`, `pluie` ; `Journee.lumieres(heure, gris)` donne toutes les couleurs. Le soleil reste assez près de la place où les ombres du relief ont été calculées ; `pluie.w` les efface quand il s'en éloigne.
  - *Pluie* (`meteo.gd`, `averse.gdshader`) : arrose les cultures, éteint les feux sans toit (ils gardent leur bois), flaques, orages. Dormir dans un lit dès 18 h 50 (`Partie.dort`, `passe_le_temps`).
  - *Carte* (M, `interface/plan.gd`, `survie/exploration.gd`, image `atelier/outils/carte_jeu.py`) : se dévoile en marchant, 18 lieux nommés, un repère posé au clic, montré par la boussole.
  - *Torche en main* (`flambeau`, `personnage/flambeau.gd`), *Réglages* (`interface/options.gd`, page dans la pause).
- **À proposer ensuite, sans l'ajouter d'office** : animaux, froid.
- **Décidé par Ilyass pour plus tard, ne pas l'ajouter avant qu'il le demande** :
  - des **zones plus difficiles** sur la map. (Règle qui reste : les arbres **ne repoussent pas** tout seuls, on replante leurs graines.)
- On ne frappe pas le tronc couché : il y a pensé, puis il a dit que c'était très bien comme ça.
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
| `jeu/monde/ciel/` | `nuages.gd` dessine le ciel dans trois cartes carrées de 2048, un petit carreau par image, pendant qu'on en voit deux se fondre · `nuages.gdshader` les nuages eux-mêmes (couverture, altitude, lumière) · `air.gdshaderinc` bleu du ciel, vent, dépliage de la voûte · `ciel.gdshader` ce qu'on voit · `formes.res` et `details.res` : bruit 3D fait par `atelier/outils/nuages.py` puis `gdl /jeu -s res://outils/volumes.gd` |
| `jeu/monde/carte/` | l'île dans le jeu. `carte.gd` (classe `Carte` : hauteur, eau, neige, plan des objets ; donne aussi les cartes aux shaders) · `carte.gdshaderinc` partagé · `terrain.gd/.gdshader` grille unique qui suit le joueur, carreaux solides de 64 m autour de lui · `eau.gd/.gdshader` mer, lac, étangs, rivière · `cascade.gdshader` · `vegetation.gd` vrais arbres à moins de 60 m, réutilisés quand on avance · `lointains.gd` + `lointain.gdshader` au-delà : un carré avec la bonne photo parmi 64 · `flore.gd` plantes scannées semées par carreaux en arrière-plan (`espece_ici` décide quoi pousse où), `plante.gdshader` de près, `cartes.gdshader` photos croisées plus loin · `scans.gd` falaises, rochers, troncs (sans nœuds : RenderingServer, solides près du joueur seulement) · `flocons.gd` neige qui tombe en zone froide |
| `jeu/monde/fluidite.gd` | si le jeu passe sous 52 images par seconde, il allège l'image tout seul (sauf en vol) ; mesures dans `user://fluidite.txt` chez Ilyass (`%APPDATA%\Godot\app_userdata\Dernier Feu\`) |
| `jeu/carte/`, `jeu/sols/`, `jeu/decor/{nature,flore,falaises,prehisto}/` | données de l'île, photos des sols, arbres des biomes, plantes et rochers scannés : fabriqués, ne pas modifier à la main |
| `jeu/monde/` (abattre) | `arbre.gd` coups, creux, forme exacte du tronc · `chute.gd` craque → bascule → vraie physique → couché → perd ses branches → tronc nu → s'effrite · `tronc.gdshaderinc` et `interieur.gdshader` ce qui reste du tronc, moignons et bouts cassés · `entaille.gdshaderinc` creux et dents de la cassure (partagé par l'écorce et `cassure.gdshader`) · `effets.gd` + `effets/` éclats, feuilles, poussière · `planche_volante.gd` · `sons.gd` |
| `jeu/sons/` | fabriqués par `atelier/outils/sons.py` à partir de sons libres (CC0) |
| `jeu/decor/` | les modèles et images finis (gros fichiers) : ne pas les modifier à la main |
| `jeu/personnage/` | `personnage.gd` déplacements · `vue.gd` caméra · `tenues.gd` toutes les poses des mains · `frappe.gd` quand et où on frappe (visée tolérante, petit pas vers le tronc) · `coup.gd` le geste, image clé par image clé · `inventaire.gd` · `bras.gd` mélange les poses, calcule coudes et doigts · `touches.gd` |
| `jeu/survie/` | la V12 : `partie.gd` relie tout (joueur, sac, monde, fenêtres, objectifs, mort, sauvegarde) · `objets.gd` catalogue des objets · `recettes.gd` · `sac.gd` · `recolte.gd` touche E · `pieces.gd` catalogue des constructions · `batiments.gd` grille et règles · `batir.gd` mode construction · `piece.gd` une chose construite · `culture.gd` · `foyer.gd` feu · `ble_sauvage.gd` · `modeles.gd` + shaders des objets |
| `jeu/decor/objets/` | outils, pièces de maison, cultures, aliments : fabriqués par `atelier/outils/objets.py` (tout en Python, bois et pierres en photos CC0), puis `gdl /jeu --import`, `python3 jeu/outils/reglages_images.py`, `gdl /jeu --import` ; images de l'inventaire : `gd /jeu -s res://essai/icone.gd -- [noms]`. Paquet `objets.pck` |
| `jeu/interface/` | `style.gd` couleurs et boîtes communes · `tableau.gd` jauges, barre, invites, chantier · `fenetre.gd` + `case.gd` le sac · `avis.gd` gains · `ecran_de_mort.gd` · pause · `chargement.gd` premier écran : ouvre `arbres.pck` et `rochers.pck`, puis lance le monde |
| `jeu/essai/` | `photo.gd` : partie d'essai automatique avec photos · `chutes.tscn` : fait tomber toutes les espèces sans images et mesure comment elles se couchent (`gdl /jeu --fixed-fps 60 res://essai/chutes.tscn`) · `ciel.gd` photographie le ciel seul, `ciel_bouge.gd` vérifie qu'il avance sans saut · `icone.gd` : image d'inventaire à partir du vrai modèle |
| `jeu/outils/` | fabrication des bras et de la peau (`bras.py`, `peau.py`, `tissu.py`), `prepare.sh`, `publie.py` (à lancer depuis le dépôt) |
| `atelier/` | fabrication des arbres (hors du jeu) : `outils/rameaux.py` feuilles et fleurs → `ecorces.py` écorces → `foret.py` arbres (`arbre.py` = boîte à outils) ; tout se régénère dans `atelier/arbres/` (non versionné) ; `scene/` = matières et photos (`arb`) |
| | rochers : `outils/pierre.c` + `roches.py` (sculpture fine, modèle léger de 12 000 à 24 000 triangles, relief et ombres reportés en images) ; `vegetation.py` = fougères, fleurs, herbes ; `photos_roches.sh` et `planche_roches.py` = images. Compter 15 min pour tout refaire, `--vite` pour un aperçu |
| `atelier/` → `jeu/` | `foret.py` (30 s) et/ou `roches.py`, puis `vers_jeu.py` (images réduites, formes solides → `jeu/sources/`, non versionné), puis `gdl /jeu --import` et `gdl /jeu -s res://outils/assemble.gd` (scènes `.scn` avec trois versions par arbre, collisions, matières). Changer seulement une teinte ou la mousse : éditer `assemble.gd` et le relancer |
| **L'île** : `atelier/` → `jeu/` | `outils/carte.py` sculpte tout (4 min ; `--plan` refait seulement les plantations ; `--vite` sans érosion), `apercu_carte.py` en fait des images, puis `gdl /jeu -s res://outils/range_carte.gd` et `gdl /jeu --import`. Réglages en haut du fichier : `ETANGS`, `CASCADE`, `AIGUILLES`, `VOLCAN`, `PIC_…`, `MARAIS`, `ARRIVEE`, biomes dans `relief()`, plantations dans `plante()` |
| Sols, plantes, rochers scannés | clones partiels des dépôts GitHub `zuujis-cc0/polyhaven-*` et `ambientcg-*` (CC0) dans `/home/claude/zuujis-cc0/` (`git clone --filter=blob:none --no-checkout`, puis `git checkout HEAD -- dossier`) · `outils/sols_scannes.py` · `outils/scans.py` (allège avec `decime.mjs`, npm `meshoptimizer`) puis `gdl /jeu -s res://outils/assemble_scans.gd` · photos des plantes : `gd /jeu -s res://outils/photos_flore.gd` puis `outils/photos_flore.py` |
| **Espèces façon ARK** | `outils/prehisto.py images` puis `prehisto.py [noms]` → `vers_jeu_prehisto.py` → `gdl /jeu --import` → `gdl /jeu -s res://outils/assemble.gd -- prehisto` → `decor/prehisto/` (paquet `prehisto.pck`, avec les photos des arbres au loin ; les gros rochers ronds de `scans.py` sont dans `decor/rocs/`, paquet `rocs.pck`). Ajouter une espèce : `prehisto.py`, `REGLAGES_PREHISTO`, `Decor.PREHISTO`, `Vegetation.ARBRES`, `Lointains.ESPECES` (28 au plus : 7 × 4), `Effets.AUTRES_FEUILLES`, `carte.py` |
| **Pierres géantes** | `outils/pierres.py` (arches, dalles, affleurements, aiguilles sculptés dans un volume) → `gdl /jeu -s res://outils/assemble_scans.gd -- arche_geante surplomb croupe aiguille` → `decor/geants/` (paquet `geants.pck`). Habillées par `geant.gdshader` avec les photos des sols |
| Arbres des biomes | `outils/biomes.py` (hêtre, jacaranda, acacia, palmiers, arbre mort, cactus, buissons, roseaux) → `vers_jeu_nature.py` → `gdl /jeu -s res://outils/assemble.gd -- nature` · photos au loin : `gd /jeu -s res://outils/lointains.gd` puis `outils/lointains.py` |
| `lanceur/` | la petite fenêtre qui met le jeu à jour puis le lance |
| `installation/` | `Installer.bat` + `installer.ps1`, utilisés une seule fois |

## Travailler
1. `bash jeu/outils/prepare.sh` (environ 1 min 30 la première fois) : installe Godot 4.6.3 dans un dossier isolé et les commandes `gdl`, `gd`, `joue`.
2. Coder, puis tester : `joue "s0.5 pa kW kShift s1.5 pb i" 1200x675` → photos `jeu/.essais/a.jpg`, `b.jpg`.
   Avant : `rm jeu/essai/.gdignore` ; après (avant de publier) : `touch jeu/essai/.gdignore`. `A espèce,distance[,angle]` va devant un modèle, `D espèce` donne la distance, `P x,z` déplace, `i` donne aussi les triangles.
   `s` attendre · `p` photo · `k`/`l` appuyer/relâcher une touche · `v lacet,tangage` · `m dx,dy` souris · `h` hauteur max · `i` infos · `c`/`C` appuyer/relâcher le clic gauche · `Fchene,9` donne 9 coups à distance (il tombe vers la droite) · `I` inventaire et arbres entamés · `t6` le tronc ne reste que 6 s · `Bchene` va devant le bout du tronc couché · `G0`/`G1`/`G2` impose le geste · `z0.1` ralenti · `Q1` à `Q3` image allégée (`fluidite.gd`). `SANS=herbe,ssil,ssao,fin` va plus vite (`fin` : ciel moins détaillé).
   Le rendu est logiciel (environ 12 s par photo avec le décor) : la fluidité réelle ne se mesure que sur le PC d'Ilyass (RTX 4060 portable, 32 Go).
3. Publier : augmenter `config/version` dans `jeu/project.godot`, puis `python3 jeu/outils/publie.py "Ce qu'il y a de nouveau" --envoie`.

## Mise à jour chez Ilyass
- Le lanceur lit la branche **`jeu`** de ce dépôt (public) : `version.json`, `jeu.pck` (change à chaque fois) et treize gros fichiers retéléchargés seulement si leur contenu change (`arbres`, `rochers`, `nature`, `flore`, `falaises`, `prehisto`, `rocs`, `geants`, `objets`, `loin_a`, `loin_b`, `sols`, `carte`). Il télécharge si l'empreinte a changé, sinon il lance le jeu. Rien à faire de son côté.
- `publie.py --envoie` remplace la branche `jeu` par un seul commit (pas d'historique, pour que le dépôt reste léger). Limite de GitHub : 100 Mo par fichier ; `arbres.pck` est déjà à 87 Mo, donc un nouveau groupe de modèles = un nouveau `.pck` (ajouter un preset dans `export_presets.cfg` et une ligne dans `GROS` de `publie.py`).
- Son vrai bureau est `OneDrive\Bureau` (et non `Desktop`, qu'il ne voit pas).
- Installé dans `%LOCALAPPDATA%\DernierFeu`. Garder Godot 4.6.3 tant que l'installateur n'est pas changé : le moteur du PC et celui des tests doivent être pareils.

## Ajouter un outil ou une arme
1. Dans `tenues.gd`, écrire une nouvelle tenue (`Tenues.tient(poignet, manche, pointe)` place une main sur un manche).
2. Accrocher le modèle à `cotes[1].prise/Point` (main droite) : Y = haut du manche, -Z = vers l'avant, X = droite.
3. `bras.change_tenue(tenue)` fait la transition. Mettre le modèle sur le calque 2 avec `use_fov_override` à 55 comme les bras.
Déjà vérifié avec des formes simples : `joue "s0.6 Ohache s0.8 pa Ofusil s0.8 pb"`. Placement qui marche : outil en bas à droite, tête vers le centre, milieu de l'écran libre.

## Ajouter un objet, une recette, une pièce
- Objet : une ligne dans `Objets.FICHES`, son modèle dans `objets.py`, son image avec `icone.gd`. Recette : une ligne dans `Recettes.LISTE`. Ce que donne une plante : `Recolte.GAINS`.
- Pièce : `Pieces.FICHES` + `ORDRE`, sa forme solide dans `Pieces.fabrique`, et si elle s'accroche à la maison, ses règles dans `Batiments.tient` et `places_possibles`.

## Vérifier la survie
- `gdl /jeu --fixed-fps 60 -s res://essai/survie.gd` joue une partie entière sans images (1 min 15) : cueillir, fabriquer, couper, bâtir, semer, cuire, mourir, sauvegarder, vraies touches et vraie souris. Doit finir par « TOUT EST BON ».
- `essai/souris.gd` : la caméra et le clic passent partout, dans toutes les situations. `essai/singe.gd -- graine minutes` : un joueur au hasard qui bâtit, coupe, vole, meurt ; doit finir par « RIEN À SIGNALER ». `essai/cout.gd` : millisecondes par action. `gdl /jeu --fixed-fps 60 -s res://essai/banc.gd` : le vrai démarrage avec `Fluidite` active. **Un seul à la fois** : ils partagent le fichier de sauvegarde.
- `gd /jeu --windowed --fixed-fps 60 -s res://essai/mains.gd -- hache "0,0.13,0.3"` photographie un geste sans charger l'île (effacer les caches de shaders avant, comme `joue`). `essai/etal.gd` photographie des modèles côte à côte, `essai/compile.gd` compile tous les scripts.
- Dans `joue` : `Jplanche,100` donne · `Uhache` prend l'outil · `Ex,z,angle` pose une maison · `Lparcelle,x,z,angle,graine_ble,1.0` · `o`, `ocoffre`, `o-` fenêtre · `Kmur` construction · `$faim,10` · `X5` objectif · `Y` cache les gains.
- Les essais sans fenêtre n'ont pas de souris capturée : `Touches.essai = true`. `Vie.invincible` et `Partie.sauve = false` pour les essais de marche.

## Pièges connus
- Photos : `HEURE=22 GRIS=1 joue …`, ou dans le scénario `q22.5` et `q14:1` (pluie) pour changer d'heure sans relancer (compter 25 s) ; `RM` carte, `Rr` réglages. Dans les essais, `Journee.arrete = true` fige l'heure.
- Une flamme (mélange additif) doit avoir `render_priority` plus grand que l'eau, sinon la rivière derrière elle l'efface.
- Tout ce qui est seulement affiché doit laisser passer la souris (`Touches.laisse_passer(noeud)`) : un `Panel` arrête la souris par défaut, et la caméra se bloque. Ne jamais utiliser `Viewport.gui_disable_input` : il coupe aussi les touches du jeu.
- Un nœud peut avoir plusieurs matières avec `instance uniform` : leurs `instance_index` doivent être différents (objets : voile 0, mouille 1 ; feuilles cultivées : verdeur 2, soif 3).
- Un carré noir qui bave à l'écran = une valeur invalide dans un shader (division par zéro, `normalize` d'un vecteur nul, `pow` d'un nombre négatif). Vérifier surtout les creux profonds et la fin de vie des particules.
- Un `RigidBody3D` ne supporte pas l'échelle : planter les arbres à taille 1. Le joueur est sur le calque 2 pour que l'arbre qui tombe ne le projette pas.
- Les bouleaux poussent par trois : `Decor.pose(..., "bouleau", ...)` plante trois arbres séparés.
- Le ciel utilise des variables globales (`nuages_heures`, `nuages_parts`) et non des réglages de matière : changer un réglage de la matière du ciel à chaque image referait tout l'éclairage ambiant à chaque fois.
- Pour changer l'aspect d'un arbre tombé sans toucher aux modèles (et sans faire retélécharger 87 Mo) : tout passe par les shaders et les données `axe` et `contour` de l'arbre.
- Le pouce : `Attitude.pouce` à 1 = vrai poing fermé ; sinon il pend dès qu'on voit la paume.
- Les effets et les sons sont préparés au chargement (`Effets.prepare`, `Sons.prepare`) : y ajouter tout nouvel effet, sinon le premier usage saccade.
- Essayer le jeu emballé : `godot --headless --main-pack …/jeu_xxx.pck -s joueur.gd -- dossier=/sortie/…` ; sans `dossier=`, il ne trouve pas les gros fichiers et tout semble cassé.
- Essayer le jeu emballé ici est très lent (images compressées) : couper `render_loop_enabled` et ne dessiner que les photos.
- Tests : 8 Go de mémoire seulement. Une ou deux vues par lancement (`joue "W-740,60,60,-6 pb" 800x450` : `Wx,z,lacet,tangage` téléporte), sinon le noyau tue le jeu. `NET=1` pour des textures plus fines, `MESURE=1 joue "M" 320x180` donne les triangles par groupe. Un essai tué abîme les caches de shaders et bloque le suivant : `joue` les efface.
- Mémoire d'appoint pour les tests : `fallocate -l 8G f; mkswap f; swapon f` (en root) évite presque tous les arrêts.
- `gdl /jeu --fixed-fps 60 -s res://essai/sentiers.gd` suit chaque sentier à pied et tombe dans la lave (à relancer après chaque changement du relief).
- La direction du soleil est écrite à trois endroits qui doivent être d'accord : `Nuages.SOLEIL`, `VERS_LE_SOLEIL` (carte.gdshaderinc) et `SOLEIL` (carte.py, ombres du relief et des arbres).
- `Nettoie` (effet du compositeur) remplace les points invalides de l'image avant le halo : un point impossible ne fait plus de tache blanche. Pour le vérifier : `joue "… N s0.1 pa N0 s0.1 pb"`, et `H<groupe>` cache un groupe de plantes.
- Une feuille à contre-jour est dans l'ombre d'elle-même : `LIGHT_VERTEX` est décalé vers le soleil dans les shaders de plantes, sinon elle reste noire.
- `gdl /jeu --fixed-fps 60 -s res://essai/pas.gd` mesure les déplacements (départ, arrêt, secousses de la vue).
- Sans images : `gdl /jeu --fixed-fps 60 -s res://essai/marche.gd` (court, nage, abat toutes les espèces sur une pente) et `gdl /jeu -s res://essai/flore.gd` (ce qui pousse dans chaque biome).
- Godot agrandit les étages d'une `Texture2DArray` à la puissance de 2 suivante : préparer les planches en 512, 1024 ou 2048.
- Les feuillages (alpha_to_coverage) sont dessinés dans la passe transparente : l'eau ne les voit pas dans l'image de l'écran, d'où le vert de remplacement dans `eau.gdshader`.
- Un reflet de soleil sur une surface trop lisse (rugosité < 0,1) peut devenir infini : point noir avec un halo blanc.
- Un nœud dont le shader utilise `instance uniform` doit avoir les mêmes `instance_index` dans tous ses shaders.
- `cull_disabled` retourne la normale des faces arrière : pour une plante, remettre `NORMAL` vers le haut dans `fragment()`.
- Fichiers GLB : les faces vues de l'extérieur doivent tourner dans le sens inverse des aiguilles d'une montre, sinon on voit l'intérieur (troncs sombres et troués).
- Arbres : trois versions (près, 19 m, 47 m). Les rameaux s'échangent un par un dans `feuillage.gdshader` grâce à la position des yeux (`oeil`, variable globale mise à jour par `monde.gd`) : ne pas utiliser `CAMERA_POSITION_WORLD`, qui est fausse dans les ombres.
- Plaine : 4,6 millions de triangles et 2 270 dessins (V11). Fluidité à confirmer par Ilyass.
- Les lumières `RenvoiDeLHerbe` et `ClarteDuCiel` éclairent le monde mais pas les mains (calque 1 seulement).
- Les bras ont leur propre angle de vue (55°), sinon les mains sont étirées par la caméra.
- Les bras sont sur le calque 2 et ont leur propre lumière (`SoleilDesBras`) : leurs ombres ne tombent pas sur le sol.
- Images compressées (BC7) et filtrage anisotrope : très lents sans carte graphique, `photo.gd` les remplace pendant les essais.
- La main droite est le miroir de la gauche (`bras.py`).
