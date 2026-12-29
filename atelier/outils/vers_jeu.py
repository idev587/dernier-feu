"""Range tout ce qu'il faut dans le jeu : images réduites, rochers avec leur forme solide.
   Avant : foret.py (arbres) et roches.py (rochers).  Après : godot assemble les scènes (jeu/outils/assemble.gd)."""
import json, os, shutil, struct
import cv2
import fast_simplification
import numpy as np
from arbre import ICI, glb
JEU = '/home/claude/depot/jeu/'; S = JEU + 'sources/'
for d in ('sources', 'decor/arbres', 'decor/rochers'): os.makedirs(JEU + d, exist_ok=True)
FEUILLES = 'chene erable bouleau saule cerisier pommier vieux dore'.split(); MODELES = 'chene erable bouleau_1 bouleau_2 bouleau_3 saule cerisier pommier vieux dore'.split(); ROCHERS = 'moussu bloc dalles dressee galets fleuri arche piton'.split()


def image(src, dst, taille=None, relief=False):
    i = cv2.imread(src, cv2.IMREAD_UNCHANGED)
    if taille and i.shape[0] != taille:
        if i.ndim == 3 and i.shape[2] == 4:                  # l'opacité compte dans la moyenne, sinon les bords deviennent sales
            f = i.astype(np.float32); a = f[..., 3:] / 255 + 1e-3; c = cv2.resize(f[..., :3] * a, (taille,) * 2, interpolation=cv2.INTER_AREA); a2 = cv2.resize(a, (taille,) * 2, interpolation=cv2.INTER_AREA)[..., None]; i = np.uint8(np.clip(np.dstack([c / a2, (a2 - 1e-3) * 255]) + .5, 0, 255))
        else: i = cv2.resize(i, (taille,) * 2, interpolation=cv2.INTER_AREA)
    if relief:
        n = i[..., :3].astype(np.float32) / 127.5 - 1; n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-6; i = np.uint8((n * .5 + .5) * 255 + .5)
    if relief: cv2.imwrite(JEU + 'decor/' + dst + '.png', i, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    else: cv2.imwrite(JEU + 'decor/' + dst + '.webp', i, [cv2.IMWRITE_WEBP_QUALITY, 95])


def lis(chemin):
    b = open(chemin, 'rb').read(); k = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + k]); d = b[28 + k:]; v = g['bufferViews']
    def a(i):
        x = g['accessors'][i]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[x['type']]; t = np.uint32 if x['componentType'] == 5125 else np.float32; return np.frombuffer(d, t, x['count'] * n, v[x['bufferView']]['byteOffset']).reshape(-1, n) if n > 1 else np.frombuffer(d, t, x['count'], v[x['bufferView']]['byteOffset'])
    return {g['materials'][p['material']]['name']: [a(p['attributes'][k]) for k in ('POSITION', 'NORMAL', 'TANGENT', 'TEXCOORD_0', 'COLOR_0')] + [a(p['indices']).reshape(-1, 3)] for p in g['meshes'][0]['primitives']}


if __name__ == '__main__':
    A, R = ICI + 'arbres/', ICI + 'rochers/'
    for n in FEUILLES: image(A + n + '_couleur.png', f'arbres/{n}_couleur', 1536); image(A + n + '_relief.png', f'arbres/{n}_relief', 1024, True)
    image(A + 'mort_couleur.png', 'arbres/mort_couleur', 1024); image(A + 'mort_relief.png', 'arbres/mort_relief', 512, True)
    for n in 'chene erable bouleau saule cerisier pommier'.split(): image(A + f'ecorce_{n}_couleur.png', f'arbres/ecorce_{n}')
    for n, d in (('chene', 'crevasses'), ('bouleau', 'lisse'), ('saule', 'ecailles')): image(A + f'ecorce_{n}_relief.png', f'arbres/ecorce_{d}_relief', None, True); image(A + f'ecorce_{n}_orm.png', f'arbres/ecorce_{d}_orm')
    for n in MODELES:
        for e in ('.glb', '.json'): shutil.copy(ICI + 'pour_le_jeu/' + n + e, S + 'arbre_' + n + e)
    for n in ('pierre_a', 'pierre_b'): image(R + n + '_couleur.png', f'rochers/{n}_couleur'); image(R + n + '_relief.png', f'rochers/{n}_relief', None, True)
    for n in ('fougere', 'fleurs', 'herbes'): image(R + n + '_couleur.png', f'rochers/{n}_couleur'); image(R + n + '_relief.png', f'rochers/{n}_relief', 512, True)
    for n in ROCHERS:
        t = cv2.imread(R + n + '_relief.png').shape[0]; image(R + n + '_relief.png', f'rochers/{n}_relief', None, True); image(R + n + '_masques.png', f'rochers/{n}_masques', t // 2)
        m = lis(R + n + '.glb'); P, F = m['pierre'][0], m['pierre'][5]; u, i = np.unique(np.round(P, 4), axis=0, return_inverse=True); V, T = fast_simplification.simplify(u.astype(np.float32), i.reshape(-1)[F].astype(np.int32), target_count=2200 if n in ('arche', 'piton') else 1300, agg=4); z = np.zeros((len(V), 1))
        glb(S + f'rocher_{n}.glb', {'version_0': {'pierre': [m['pierre']]}, 'plantes': {k: [v] for k, v in m.items() if k != 'pierre'}, 'solide': {'pierre': [(V, V * 0 + [0, 1, 0], np.tile([1., 0, 0, 1], (len(V), 1)), np.zeros((len(V), 2)), np.ones((len(V), 4)), T)]}})
    print(sum(os.path.getsize(os.path.join(d, f)) for d, _, l in os.walk(JEU + 'decor') for f in l) // 2 ** 20, 'Mo dans jeu/decor')
