"""Les sols de l'île : de vraies photos de sols (Poly Haven et ambientCG, CC0) rangées en étages.
python3 sols_scannes.py  → jeu/sols/sols_couleur.webp (couleur + hauteur) et sols_relief.webp (pente x, pente y, rugosité, creux), 12 étages : 4 × 3
Les photos viennent des miroirs GitHub zuujis-cc0/* (voir atelier/sources/SOURCES.md)."""
import os, glob, subprocess, json
import numpy as np
from PIL import Image

R = '/home/claude/zuujis-cc0/'; J = '/home/claude/depot/jeu/sols/'; os.makedirs(J, exist_ok=True)
G, P = 'polyhaven-textures-ground-and-terrain', 'polyhaven-textures-stone'
#         nom            dépôt                         dossier                 mètres par carreau
SOLS = [('herbe', 'ambientcg-materials-grass', 'Grass004', 2.2), ('pre', G + '-2', 'forrest_ground_01', 2.6), ('sous_bois', G, 'brown_mud_leaves_01', 2.0), ('automne', G + '-3', 'leaves_forest_ground', 1.8),
        ('terre', G + '-4', 'rocks_ground_03', 2.4), ('roche', P + '-3', 'rock_face_03', 5.0), ('roche_moussue', P, 'aerial_rocks_02', 9.0), ('falaise', P, 'cliff_side', 6.0),
        ('galets', G + '-2', 'ganges_river_pebbles', 1.6), ('sable', 'ambientcg-materials-ground-3', 'Ground061', 2.6), ('savane', G + '-2', 'dry_ground_rocks', 2.4), ('neige', 'ambientcg-materials-snow', 'Snow007C', 3.2)]
N = 2048


def trouve(depot, nom, fin):
    f = subprocess.run(['git', '-C', R + depot, 'ls-tree', '-r', '--name-only', 'HEAD', nom + '/'], capture_output=True, text=True).stdout.split('\n')
    for q in fin:
        l = [x for x in f if x.lower().endswith(q.lower()) and '/2k' in x.lower()]
        if l:
            if not os.path.exists(R + depot + '/' + l[0]): subprocess.run(['git', '-C', R + depot, 'checkout', 'HEAD', '--', l[0]], check=True, timeout=300, capture_output=True)
            return Image.open(R + depot + '/' + l[0])
    print('manque', nom, fin, [x for x in f if '2k' in x.lower()][:12])


couleur = Image.new('RGBA', (N * 4, N * 3)); relief = Image.new('RGBA', (N * 2, N * 3 // 2)); infos = []
for e, (nom, depot, dossier, m) in enumerate(SOLS):
    c = trouve(depot, dossier, ['_diff_2k.jpg', '_diffuse_2k.jpg', '_col_01_2k.jpg', '_col_2k.jpg', '_Color.jpg', '_diff_png_2k.jpg']); h = trouve(depot, dossier, ['_disp_2k.jpg', '_Displacement.jpg', '_disp_2k.png']); n = trouve(depot, dossier, ['_nor_gl_2k.jpg', '_NormalGL.jpg'])
    r = trouve(depot, dossier, ['_rough_2k.jpg', '_Roughness.jpg']); o = trouve(depot, dossier, ['_ao_2k.jpg', '_AmbientOcclusion.jpg'])
    c = c.convert('RGB').resize((N, N), Image.LANCZOS)
    H = np.asarray(h.convert('F') if h.mode.startswith('I') else h.convert('L').convert('F')).astype(np.float32); a, b = np.percentile(H, (2, 98)); H = np.clip((H - a) / max(b - a, 1e-3), 0, 1); H = Image.fromarray(np.uint8(H * 255)).resize((N, N), Image.LANCZOS)
    couleur.paste(Image.merge('RGBA', (*c.split(), H)), (e % 4 * N, e // 4 * N))
    n = n.convert('RGB').resize((N // 2, N // 2), Image.BOX).split(); r = r.convert('L').resize((N // 2, N // 2), Image.BOX); o = (o.convert('L') if o else Image.new('L', (N, N), 255)).resize((N // 2, N // 2), Image.BOX)
    relief.paste(Image.merge('RGBA', (n[0], n[1], r, o)), (e % 4 * N // 2, e // 4 * N // 2))
    x = (np.asarray(c).astype(np.float32) / 255); lin = np.where(x < .04045, x / 12.92, ((x + .055) / 1.055) ** 2.4).reshape(-1, 3).mean(0); infos.append((nom, m, [round(float(v), 4) for v in lin])); print(infos[-1], flush=True)
couleur.save(J + 'sols_couleur.webp', quality=93, method=4); relief.save(J + 'sols_relief.webp', quality=95, method=4, exact=True)
couleur.convert('RGB').resize((1600, 1200)).save('/tmp/sols.jpg')
with open('/home/claude/depot/jeu/monde/carte/sols.gdshaderinc', 'w') as f:
    f.write("// Fait par atelier/outils/sols_scannes.py : les étages des photos de sols, leur taille en mètres et leur couleur moyenne.\n")
    for i, (nom, m, l) in enumerate(infos): f.write(f'const int S_{nom.upper()} = {i};\n')
    f.write(f"const float SOL_METRES[{len(infos)}] = float[]({', '.join(str(m) for _, m, _ in infos)});\n")
    f.write(f"const vec3 SOL_MOYENNE[{len(infos)}] = vec3[]({', '.join('vec3(%s, %s, %s)' % tuple(l) for _, _, l in infos)});\n")
