# D'où viennent les modèles et les photos

Tout est CC0 1.0 (libre, aucune condition). Miroirs GitHub : `zuujis-cc0/polyhaven-models-nature*`, `polyhaven-textures-*`, `ambientcg-materials-*`.

- **Écorces** (`outils/prehisto.py`) : chinese_cedar_bark, bark_bluegum, bark_willow_02 (Poly Haven) ; Bark015 (ambientCG).
- **Gros rochers ronds** (`outils/scans.py`) : namaqualand_boulder_02, _05, _06, namaqualand_boulders_01, namaqualand_cliff_01 (Poly Haven).
- **Sols** (`outils/sols_scannes.py`) : Ground003, Ground023, Ground026, Ground037, Ground048, Snow007C (ambientCG) ; brown_mud_leaves_01, rocks_ground_03, rock_face_03, aerial_rocks_02, cliff_side, ganges_river_pebbles (Poly Haven).
- **Plantes** (`outils/scans.py`) : fern_02, nettle_plant, weed_plant_02, periwinkle_plant, dandelion_01, celandine_01, shrub_02, shrub_03, grass_medium_01, grass_medium_02, flower_ursinia, flower_empodium, anthurium_botany_01, calathea_orbifolia_01 (Poly Haven).
- **Rochers, falaises, bois mort** : rock_moss_set_01, rock_moss_set_02, rock_face_01, rock_face_02, mountainside, namaqualand_cliff_02, namaqualand_boulder_03, namaqualand_boulder_04, dead_tree_trunk, dead_tree_trunk_02, tree_stump_01, tree_stump_02, dry_branches_medium_01, namaqualand_stones_01, bark_debris_01 (Poly Haven).
- **Objets et constructions** (`outils/objets.py`) : brown_planks_09, bark_brown_02, farm_soil, rock_08 (photos), wooden_bucket_01, wooden_crate_01, sweet_potato, bananas, wooden_bowl_02 (scans, Poly Haven) ; 3DBread009 (ambientCG). Le reste (outils, pièces de maison, blé, maïs, légumes, baies, corde, paille) est modelé par le script.
- **Objets de la version 15** (`outils/objets_v15.py`) : vrais meubles et objets scannés de Poly Haven (GothicBed_01, wooden_table_02, round_wooden_table_01, wooden_picnic_table, wooden_stool_02, painted_wooden_bench, Rockingchair_01, wooden_bookshelf_worn, vintage_cabinet_01, vintage_wooden_drawer_01, treasure_chest, wicker_basket_02, wine_barrel_01, spinning_wheel_01, barrel_stove, wooden_candlestick, wooden_lantern_01, street_lamp_02, Lantern_01, fancy_picture_frame_01, ornate_mirror_01, vintage_grandfather_clock_01, ceramic_vase_02, antique_ceramic_vase_01, potted_plant_02, potted_plant_04, book_encyclopedia_set_01, chess_set, tea_set_01, throw_pillows_01, carved_wooden_elephant, horse_statue_01, lambis_shell, dartboard, kite_shield, rusted_spade_01, machete, jug_01, yellow_onion, carrot_cake, fishermans_hat, garden_gloves_01, rubber_boots ; toile hessian_230) et d'ambientCG (Bricks097, RoofingTiles012B, Carpet015, 3DApple002, 3DMelon001, 3DCookie002, 3DBread001, 3DBread005, 3DCake001, 3DPastry001). Le reste est modelé par le script.

- **Feuilles mortes** (`outils/feuilles_mortes.py`) : LeafSet006, LeafSet008, LeafSet011, LeafSet012 (ambientCG).
- **Titre du jeu** : police Cinzel, The Cinzel Project Authors (licence SIL Open Font 1.1, `jeu/interface/titre.woff2`).

## Sons
Depuis la version 15, **tous** les sons viennent de vrais enregistrements, coupés et mélangés par `outils/sons_vrais.py`. Rien n'est synthétisé, il n'y a plus aucun jingle.
- OpenGameArt, **CC0** (miroir `zuujis-cc0/opengameart-sound-effect-*`) : pas, coups, bois, pierre, métal, eau, papier, tissu, coffres, tonnerre, explosions, pelle, rouet, feux d'artifice. Auteurs des paquets principaux : rubberduck, qubodup, ezwa, Fantozzi, Kenney, Corsica_S, IgnasD, bart.
- Projet Blanket (`rafaelmardojai/blanket`) : oiseaux (kvgarlic, CC0), vent (felix.blume, CC0), ruisseau (gluckose, CC0), nuit d'été (Lisa Redfern, domaine public), cheminée (ezwa, domaine public), et **vagues (Luftrum, CC BY, freesound.org/people/Luftrum/sounds/48412, retouchées par Porrumentzio)** : le seul son qui demande qu'on cite son auteur. C'est écrit en bas de la page « Réglages » du jeu.
- **Animaux de la ferme (version 17)** : extraits d'ESC-50 (`karolpiczak/ESC-50`), en ne gardant que ceux qui viennent d'un enregistrement **CC0** de freesound.org (numéros freesound) :
  - vaches : 81269 (ra_gun), 163727, 174860, 202111 (felix.blume), 194899 (lolamadeus), 181955 (qubodup) ;
  - poules : 187549 (felix.blume), 197103 (musicradiocreative), 232495 (eksaa) ;
  - coqs : 149189 (videog), 81270 (ra_gun), 200334 et 200339 (jsbarrett), 233160 (JarredGibb) ;
  - poussins : 116135 (Barbamiz) ;
  - cloche : paquet « 100 CC0 SFX » de rubberduck. La traite, la pâture, les ailes et la ponte sont montées avec les paquets CC0 déjà cités.

## Animaux
Vache, taureau, veau, poule, coq et poussin : **sculptés en Python** (`outils/bovins.py`, `outils/volailles.py`), aucun modèle extérieur. Poil, plumes, taches et couleurs : dessinés par le code.
- V19, sons : OpenGameArt **CC0** (même miroir) — « bat-screeches », « bear-growls », « swishes-sound-pack », « 20-sword-sound-effects », « wet-towel », « fantasy-weapons-and-apparel » ; poules de ESC-50. Voix du raptor, arc, arbalète, épées, pièges, portail : découpés et mélangés par `sons_vrais.py`.
- V19, matières : ambientCG **CC0** — Metal052C (acier), Leather023 (cuir).
