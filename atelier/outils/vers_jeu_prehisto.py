"""Range les espèces préhistoriques (prehisto.py) dans le jeu.
   Ensuite : gdl /jeu --import, puis gdl /jeu -s res://outils/assemble.gd -- prehisto"""
import os
import shutil

from vers_jeu import image, JEU, S
from arbre import ICI
from prehisto import F

A = ICI + 'arbres/'
os.makedirs(JEU + 'decor/prehisto', exist_ok=True)

for n, t in (('palme', 1536), ('cycas', 1024), ('fronde', 1536), ('banane', 1024), ('liane', 1024), ('sequoia', 1536), ('jungle', 1536), ('elance', 1536)):
    image(A + n + '_couleur.png', f'prehisto/{n}_couleur', t)
    image(A + n + '_relief.png', f'prehisto/{n}_relief', 1024 if t > 1024 else 512, True)
for n in ('sequoia', 'jungle', 'elance', 'fibre', 'palmier'):
    image(A + f'ecorce_{n}_couleur.png', f'prehisto/ecorce_{n}')
    image(A + f'ecorce_{n}_relief.png', f'prehisto/ecorce_{n}_relief', 1024 if n in ('sequoia', 'jungle') else 512, True)
    image(A + f'ecorce_{n}_orm.png', f'prehisto/ecorce_{n}_orm', 512)
for n in F:
    for e in ('.glb', '.json'): shutil.copy(ICI + 'pour_le_jeu/' + n + e, S + 'prehisto_' + n + e)
print(sum(os.path.getsize(JEU + 'decor/prehisto/' + f) for f in os.listdir(JEU + 'decor/prehisto')) // 1024, 'Ko')
