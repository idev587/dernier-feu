"""Plantes, rochers, falaises et bois mort scannés en vrai (Poly Haven, CC0) → jeu/sources/scans/*.bin et jeu/decor/{flore,falaises}/*.webp
   python3 scans.py ; puis gdl /jeu --import et gdl /jeu -s res://outils/assemble_scans.gd
   Les formes trop lourdes sont allégées avec meshoptimizer (/tmp/mo/decime.mjs, copie dans atelier/outils/decime.mjs)."""
import json, glob, os, subprocess, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
R = '/home/claude/zuujis-cc0/'; J = '/home/claude/depot/jeu/'; S = J + 'sources/scans/'
os.makedirs(S, exist_ok=True); [os.makedirs(J + 'decor/' + d, exist_ok=True) for d in ('flore', 'falaises')]
#  nom du jeu: modèle, variantes gardées, triangles maximum, taille, découpe (noir = fond noir, arm = rugosité à 255, pleine = aucune)
PLANTES = {
    'fougere': ('fern_02', [0, 1, 2, 3], 900, 1.15, 'arm'), 'ortie': ('nettle_plant', [4, 5, 0], 850, 3.2, 'noir'), 'oseille': ('weed_plant_02', [0, 1, 2], 450, 2.0, 'noir'),
    'pervenche': ('periwinkle_plant', [0, 1, 4], 650, 1.5, 'noir'), 'pissenlit': ('dandelion_01', [2, 3, 4], 480, 1.7, 'noir'), 'ficaire': ('celandine_01', [0, 1, 4], 440, 1.5, 'noir'),
    'arbuste': ('shrub_03', [0, 1, 2, 3], 650, 2.6, 'pleine'), 'buisson_gris': ('shrub_02', [0, 1, 2, 3], 2200, .95, 'pleine'), 'herbe_haute': ('grass_medium_01', [1, 2, 0, 5], 480, 2.1, 'noir'),
    'herbe_seche': ('grass_medium_02', [1, 2, 4], 560, 1.9, 'noir'), 'marguerite': ('flower_ursinia', [2, 3, 4], 620, 1.9, 'noir'), 'jonquille': ('flower_empodium', [0, 1, 2], 480, 1.5, 'noir'),
    'grande_feuille': ('anthurium_botany_01', [1, 2, 4], 850, 1.25, 'pleine'), 'calathea': ('calathea_orbifolia_01', [1, 2, 3], 650, 1.35, 'pleine')}
#  modèle, variantes, triangles, taille, image, dossier
SOLIDES = {
    'mousse_a': ('rock_moss_set_01', None, 5200, 1., 2048), 'mousse_b': ('rock_moss_set_02', None, 3600, 1., 2048), 'paroi_a': ('rock_face_01', None, 11000, 1., 2048), 'paroi_b': ('rock_face_02', None, 9000, 1., 1024),
    'paroi_c': ('mountainside', None, 20000, 1., 2048), 'falaise_ocre': ('namaqualand_cliff_02', None, 20000, 1., 2048), 'bloc_ocre': ('namaqualand_boulder_04', None, 7000, 1., 1024), 'bloc_ocre_b': ('namaqualand_boulder_03', None, 7000, 1., 1024),
    'tronc_mort': ('dead_tree_trunk_02', None, 8000, 1.15, 1024), 'branche': ('dead_tree_trunk', None, 4500, 1.2, 1024), 'souche_a': ('tree_stump_01', None, 7000, 1., 1024), 'souche_b': ('tree_stump_02', None, 7000, 1., 1024),
    'branches': ('dry_branches_medium_01', None, 900, 1.3, 1024), 'cailloux': ('namaqualand_stones_01', None, 260, 1.6, 1024), 'ecorces': ('bark_debris_01', None, 420, 1.1, 1024)}

# Les gros rochers ronds, façon ARK : de vrais rochers scannés, rendus gris (le jeu ajoute les coulures sombres au pied).
ROCS = {'rond_a': ('namaqualand_boulder_05', None, 6500, 1., 2048), 'rond_b': ('namaqualand_boulder_06', None, 6500, 1., 2048), 'rond_c': ('namaqualand_boulders_01', None, 6000, 1., 2048), 'rond_d': ('namaqualand_boulder_02', None, 8000, 1., 1024), 'amas': ('namaqualand_cliff_01', None, 18000, 1., 2048)}


def gris(im):
    """Une pierre grise un peu chaude, avec du contraste entre le clair et le sombre."""
    c = (np.asarray(im).astype(np.float32) / 255) ** 2.2; g = c @ np.array([.21, .72, .07], np.float32); m = g.mean(); g2 = (g / m) ** 1.12 * .245; t = c / np.maximum(g, 1e-3)[..., None]; t = 1 + (t - 1) * .22; return Image.fromarray(np.uint8(np.clip(g2[..., None] * t * np.array([1.02, 1., .97]), 0, 1) ** (1 / 2.2) * 255 + .5))


def gltf(modele):
    g = sorted(glob.glob(R + f'polyhaven-models-nature*/{modele}/[12]k/*.gltf'))[-1]; d = json.load(open(g)); b = open(os.path.join(os.path.dirname(g), d['buffers'][0]['uri']), 'rb').read(); T = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}; K = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
    def acc(i): a = d['accessors'][i]; v = d['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); k = K[a['type']]; assert not v.get('byteStride') or v['byteStride'] == k * T[a['componentType']]().nbytes; return np.frombuffer(b, T[a['componentType']], a['count'] * k, o).reshape(-1, k)
    L = []
    for n in d['nodes']:
        if 'mesh' not in n: continue
        P, I, o = [], [], 0
        for p in d['meshes'][n['mesh']]['primitives']: a = p['attributes']; q = np.c_[acc(a['POSITION']), acc(a['NORMAL']), acc(a['TEXCOORD_0'])].astype(np.float32); P.append(q); I.append(acc(p['indices']).ravel().astype(np.uint32) + o); o += len(q)
        q = np.vstack(P).copy(); r = n.get('rotation')
        if r: x, y, z, w = r; M = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]); q[:, :3] = q[:, :3] @ M.T; q[:, 3:6] = q[:, 3:6] @ M.T
        q[:, :3] *= n.get('scale', [1, 1, 1]); L.append((q, np.concatenate(I), n.get('translation', [0, 0, 0])[1]))
    return L, os.path.dirname(g) + '/textures/'


def decime(q, i, cible, erreur, sortie):
    with open('/tmp/mo/e.bin', 'wb') as f: np.array([len(q), len(i)], np.uint32).tofile(f); q.astype('<f4').tofile(f); i.astype('<u4').tofile(f)
    return subprocess.run(['node', '/tmp/mo/decime.mjs', '/tmp/mo/e.bin', sortie, str(cible), str(erreur)], capture_output=True, text=True, cwd='/tmp/mo').stdout.strip()


def image(t, quoi, n): f = glob.glob(t + f'*_{quoi}_*.jpg') + glob.glob(t + f'*_{quoi}_*.png'); return Image.open(f[0]).convert('RGB').resize((n, n), Image.LANCZOS) if f else None


def etale(c, a):
    k = ndimage.distance_transform_edt(a < 128, return_distances=False, return_indices=True); return c[k[0], k[1]]


infos = {}
for groupe, L in (('flore', PLANTES), ('falaises', SOLIDES), ('prehisto', ROCS)):
    for nom, (modele, var, cible, taille, x) in L.items():
        if len(sys.argv) > 1 and nom not in sys.argv[1:]: continue
        V, t = gltf(modele); n = 1024 if groupe == 'flore' else x; diff = image(t, 'diff', n); nor = image(t, 'nor_gl', 1024); arm = image(t, 'arm', 1024); rug = (arm.split()[1] if arm else image(t, 'rough', 1024).split()[0])
        if groupe == 'flore':
            c = np.asarray(diff); a = np.full(c.shape[:2], 255, np.uint8)
            if x == 'noir': a = np.uint8(np.clip((c.max(2).astype(float) - 14) * 14, 0, 255)); a = np.uint8(ndimage.grey_closing(a, 3))
            if x == 'arm': a = np.uint8(np.clip((236 - np.asarray(arm)[..., 1].astype(float)) * 9, 0, 255))
            c = etale(c, a) if x != 'pleine' else c; diff = Image.merge('RGBA', (*Image.fromarray(c).split(), Image.fromarray(a)))
        if groupe == 'prehisto': diff = gris(diff)
        diff.save(J + f'decor/{groupe}/{nom}_couleur.webp', quality=92, method=4, exact=True); r = nor.split(); Image.merge('RGB', (r[0], r[1], rug)).save(J + f'decor/{groupe}/{nom}_relief.webp', quality=94, method=4)
        res = []
        for k, v in enumerate(var or range(len(V))):
            q, i, ty = V[v]; q = q.copy(); q[:, :3] *= taille
            if groupe == 'flore': pied = q[q[:, 1] < q[:, 1].min() + .25 * np.ptp(q[:, 1]) + .01]; q[:, 0] -= np.median(pied[:, 0]); q[:, 2] -= np.median(pied[:, 2])
            else: q[:, 0] -= (q[:, 0].min() + q[:, 0].max()) / 2; q[:, 2] -= (q[:, 2].min() + q[:, 2].max()) / 2; q[:, 1] -= q[:, 1].min()
            if nom.startswith(('paroi', 'falaise', 'amas')):                       # la face scannée regarde vers +z : on peut l'appuyer contre une pente
                t3 = i.reshape(-1, 3); a, b, c_ = (q[t3[:, z], :3] for z in range(3)); m = np.cross(b - a, c_ - a).sum(0); an = np.arctan2(m[0], m[2]); co, si = np.cos(-an), np.sin(-an); M = np.array([[co, 0, si], [0, 1, 0], [-si, 0, co]]); q[:, :3] = q[:, :3] @ M.T; q[:, 3:6] = q[:, 3:6] @ M.T; print('  face', np.round(m / np.linalg.norm(m), 2), 'tournée de', round(float(-np.degrees(an))))
                q[:, 0] -= (q[:, 0].min() + q[:, 0].max()) / 2; q[:, 2] -= (q[:, 2].min() + q[:, 2].max()) / 2
            T = np.ptp(q[:, :3], axis=0); e = decime(q, i, cible, .25 if groupe == 'flore' else .06, S + f'{nom}_{k}.bin'); s = ''
            if groupe != 'flore' and nom not in ('branches', 'cailloux', 'ecorces'): s = decime(q, i, 420, .25, S + f'{nom}_{k}_solide.bin')
            res.append([round(float(z), 2) for z in T]); print(nom, k, e, s, res[-1], 'bas', round(float(q[:, 1].min()), 2), flush=True)
        infos[nom] = {'groupe': groupe, 'variantes': len(res), 'tailles': res}
f = S + 'infos.json'; vieux = json.load(open(f)) if os.path.exists(f) else {}; vieux.update(infos); json.dump(vieux, open(f, 'w'), indent=1)
