"""Range les espèces des biomes (biomes.py) et la carte (carte.py) dans le jeu.
   Ensuite : gdl /jeu --import, puis gdl /jeu -s res://outils/assemble.gd -- nature"""
import os, shutil
import cv2, numpy as np
import vers_jeu
from vers_jeu import image, JEU, S
from arbre import ICI
A = ICI + 'arbres/'; os.makedirs(JEU + 'decor/nature', exist_ok=True)
MODELES = 'hetre jacaranda acacia palmier_1 palmier_2 aride cactus buisson hibiscus roseaux fougeres fleurs hautes'.split()

if __name__ == '__main__':
    for n in ('palme', 'hetre', 'acacia', 'jacaranda', 'hibiscus', 'roseau'): image(A + n + '_couleur.png', f'nature/{n}_couleur', 1536); image(A + n + '_relief.png', f'nature/{n}_relief', 1024, True)
    for n in ('hetre', 'acacia', 'jacaranda', 'palmier', 'cactus', 'mort'): image(A + f'ecorce_{n}_couleur.png', f'nature/ecorce_{n}')
    for n, d in (('palmier', 'anneaux'), ('cactus', 'cotes')): image(A + f'ecorce_{n}_relief.png', f'nature/ecorce_{d}_relief', 512, True); image(A + f'ecorce_{n}_orm.png', f'nature/ecorce_{d}_orm', 512)
    for n in MODELES:
        for e in ('.glb', '.json'): shutil.copy(ICI + 'pour_le_jeu/' + n + e, S + 'nature_' + n + e)
    print(sum(os.path.getsize(JEU + 'decor/nature/' + f) for f in os.listdir(JEU + 'decor/nature')) // 1024, 'Ko')
