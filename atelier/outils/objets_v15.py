"""La suite des objets (version 15) : briques, verre, meubles, décorations, habits, nouveaux outils et plats.
   python3 objets_v15.py [noms | images]        (mêmes repères que objets.py)
   Les meubles et les décorations sont de vrais objets scannés (Poly Haven et ambientCG, CC0), allégés et remis à l'échelle."""
import sys, os, glob, json
import numpy as np
from PIL import Image
import objets as o
from objets import Forme, rot, tour, disque, poutre, boule, ficelle, ruban, D, R, TUILE, L, H, PENTE, E2, pan, paire, recentre, allege, galet
from objets_v14 import boule_douce, cristal
B = R + 'ambientcg-materials-bricks-5/Bricks097/1K-JPG/Bricks097_1K-JPG_'; T = R + 'ambientcg-materials-roofing-tiles/RoofingTiles012B/1K-JPG/RoofingTiles012B_1K-JPG_'; C = R + 'ambientcg-materials-carpet/Carpet015/1K-JPG/Carpet015_1K-JPG_'; S = R + 'polyhaven-textures-textiles-and-leather-2/hessian_230/1k/hessian_230_'
o.RELIEFS.update({'brique': B + 'Displacement.jpg', 'tuile': T + 'Displacement.jpg'})
IMAGES = {}                                            # matière → (couleur, relief, rugosité, taille)


def images():
    """Les matières de cette version. Celles des modèles scannés s'ajoutent quand on les lit (voir vrai)."""
    for nom, (c, n, r) in {'brique': (B + 'Color.jpg', B + 'NormalGL.jpg', B + 'Roughness.jpg'), 'tuile': (T + 'Color.jpg', T + 'NormalGL.jpg', T + 'Roughness.jpg'), 'tapis': (C + 'Color.jpg', C + 'NormalGL.jpg', C + 'Roughness.jpg'), 'toile': (S + 'diff_1k.jpg', S + 'nor_gl_1k.jpg', S + 'rough_1k.jpg')}.items(): paire(c, n, r, 1024 if nom in ('brique', 'tuile') else 512, nom)


def poudre_blanche():
    a = np.asarray(Image.open(D + 'terre_couleur.webp').convert('L').resize((512, 512), Image.LANCZOS)).astype(float); a = np.clip(205 + (a - a.mean()) * .55, 0, 255).astype(np.uint8); Image.fromarray(np.dstack([a] * 3)).save(D + 'poudre_couleur.webp', quality=90, method=5); Image.open(D + 'terre_relief.webp').resize((512, 512), Image.LANCZOS).save(D + 'poudre_relief.webp', quality=92, method=5)


# ---------------------------------------------------------------- les modèles scannés
def vrai(dossier, nom, taille=None, faces=None, garde=None, M=np.eye(3), n=512, pose=True, ou={}):
    """Un modèle Poly Haven, avec toutes ses matières : nom, nom_2… (le verre devient « vitre »). faces : combien de triangles on garde."""
    g = glob.glob(R + dossier + '/1k/*.gltf')[0]; d = json.load(open(g)); rep = os.path.dirname(g) + '/'; b = open(rep + d['buffers'][0]['uri'], 'rb').read(); T_ = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}; K = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}; f = Forme(); img = lambda t: rep + d['images'][d['textures'][t['index']]['source']]['uri']; noms = {}
    for i, m in enumerate(d['materials']):
        if m.get('alphaMode') == 'BLEND': noms[i] = 'vitre'; continue
        k = len([x for x in noms.values() if x != 'vitre']); noms[i] = nom if k == 0 else f'{nom}_{k + 1}'; p = m['pbrMetallicRoughness']; c = img(p['baseColorTexture']); IMAGES[noms[i]] = (c, img(m['normalTexture']) if 'normalTexture' in m else None, img(p['metallicRoughnessTexture']) if 'metallicRoughnessTexture' in p else None, n)
    def acc(i): a = d['accessors'][i]; v = d['bufferViews'][a['bufferView']]; k = K[a['type']]; return np.frombuffer(b, T_[a['componentType']], a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k)
    def tourne(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    def noeud(i, A0, t):
        q = d['nodes'][i]; A = A0 @ tourne(q.get('rotation', [0, 0, 0, 1])) @ np.diag(q.get('scale', [1, 1, 1])); w = t + A0 @ np.array(ou.get(q.get('name'), q.get('translation', [0, 0, 0])), float)
        if 'mesh' in q and (garde is None or garde(q.get('name', ''))):
            for p in d['meshes'][q['mesh']]['primitives']: a = p['attributes']; f.ajoute(noms[p.get('material', 0)], acc(a['POSITION']) @ A.T + w, acc(a['NORMAL']) @ np.linalg.inv(A), acc(a['TEXCOORD_0']), acc(p['indices']).ravel())
        for c in q.get('children', []): noeud(c, A, w)
    for i in d['scenes'][d.get('scene', 0)]['nodes']: noeud(i, np.eye(3), np.zeros(3))
    if faces:
        total = sum(len(np.concatenate(l[4])) // 3 for l in f.m.values()); r = Forme()
        for mat, l in f.m.items(): seul = Forme(); seul.m[mat] = l; k = len(np.concatenate(l[4])) // 3; but = max(60, int(faces * k / total)); r.pose(allege(seul, but) if but < k * .92 else seul)
        f = r
    f = Forme().pose(f, M)
    for mat in list(f.m):
        if mat == 'vitre': l = f.m[mat]; l[3] = [np.tile(np.array([.80, .88, .90, .16], np.float32), (len(x), 1)) for x in l[3]]
    return recentre(f, taille) if pose else f


def plat(dossier, nom, taille, **k): f = o.scan_obj('ambientcg-models/%s/LQ-1K-JPG' % dossier, taille, nom); b = R + 'ambientcg-models/%s/LQ-1K-JPG/%s_LQ-1K-JPG_' % (dossier, dossier); IMAGES[nom] = (b + 'Color.jpg', b + 'NormalGL.jpg', None, 512); return f


def ecrit_les_images(noms):
    for nom in noms:
        c, r, a, n = IMAGES[nom]; im = Image.open(c).convert('RGBA' if nom == 'plante_2' else 'RGB'); im.resize((n, n), Image.LANCZOS).save(D + nom + '_couleur.webp', quality=90, method=5)
        v = np.asarray(Image.open(r).convert('RGB').resize((n, n), Image.LANCZOS)) if r else np.full((n, n, 3), 128, np.uint8); g = np.asarray(Image.open(a).convert('RGB').resize((n, n), Image.LANCZOS))[..., 1] if a else np.full((n, n), 190, np.uint8); Image.fromarray(np.dstack([v[..., :2], g])).save(D + nom + '_relief.webp', quality=92, method=5)


def vitre(f, c, t, teinte=(.80, .88, .90, .16)):
    """Une plaque de verre : centre, demi-tailles."""
    for ax in range(3):
        for sg in (-1, 1): a, b = [(1, 2), (0, 2), (0, 1)][ax]; q = np.zeros((4, 3)); q[:, ax] = sg * t[ax]; q[:, a] = np.array([-1, 1, 1, -1]) * t[a]; q[:, b] = np.array([-1, -1, 1, 1]) * t[b]; n = np.zeros(3); n[ax] = sg; s = np.cross(q[1] - q[0], q[2] - q[0]) @ n > 0; f.ajoute('vitre', q + c, np.tile(n, (4, 1)), np.zeros((4, 2)), [0, 1, 2, 0, 2, 3] if s else [0, 2, 1, 0, 3, 2], teinte)
    return f


def bloc(f, c, t, mat, teinte=1., tuile=1., biseau=.0):
    """Une boîte aux arêtes franches."""
    return f.eclat([np.array(c) + np.array([x, y, z]) * np.array(t) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], mat, teinte, tuile)


# ---------------------------------------------------------------- bâtir en brique, en verre, et la suite de la pierre
def brique(f, o_, x, y, lx, ly, n, garde=lambda a, b: True, uv=(0., 0.), t=1.): return pan(f, o_, x, y, lx, ly, n, 'brique', .012, garde, .15, uv, t, False)


def mur_de_brique(f, trous=(), forme=lambda x, y: True, haut=H, pas=None):
    g = lambda sg: (lambda a, b: forme((a - 1.5) * sg, b) and not any(t[0] < (a - 1.5) * sg < t[1] and t[2] < b < t[3] for t in trous)); p = pas or .15
    pan(f, (-1.5, 0, E2), (1, 0, 0), (0, 1, 0), 3, haut, (0, 0, 1), 'brique', .012, g(1), p, (0, 0), 1., False); pan(f, (1.5, 0, -E2), (-1, 0, 0), (0, 1, 0), 3, haut, (0, 0, -1), 'brique', .012, g(-1), p, (.5, 0), 1., False); return f


def cote(f, a, b, n, large=2 * E2, t=.9): a, b, n = (np.asarray(q, float) for q in (a, b, n)); x = b - a; lg = np.linalg.norm(x); x /= lg; z = np.array([0, 0, 1.]); pan(f, a - z * large / 2, z, x, large, lg, n, 'brique', .004, pas=.13, teinte=t, bord=False)


def mur_brique():
    f = mur_de_brique(Forme(150))
    for sg in (-1, 1): cote(f, (sg * 1.5, 0, 0), (sg * 1.5, H, 0), (sg, 0, 0))
    cote(f, (-1.5, H, 0), (1.5, H, 0), (0, 1, 0)); return f


def mur_porte_brique():
    f = mur_de_brique(Forme(151), [(-.60, .60, -1, 2.25)])
    for sg in (-1, 1): cote(f, (sg * 1.5, 0, 0), (sg * 1.5, H, 0), (sg, 0, 0)); poutre(f, (sg * .645, 0, 0), (sg * .645, 2.25, 0), .10, 2 * E2 + .05, (0, 0, 1), .62)
    o.linteau(f, -.86, .86, 2.34, .18, 2 * E2 + .06); cote(f, (-1.5, H, 0), (1.5, H, 0), (0, 1, 0)); return f


def mur_fenetre_brique():
    """Une vraie fenêtre vitrée, à petits carreaux."""
    f = mur_de_brique(Forme(152), [(-.60, .60, 1.05, 2.25)])
    for sg in (-1, 1): cote(f, (sg * 1.5, 0, 0), (sg * 1.5, H, 0), (sg, 0, 0)); poutre(f, (sg * .575, 1.05, 0), (sg * .575, 2.25, 0), .08, 2 * E2 + .03, (0, 0, 1), .62)
    o.linteau(f, -.80, .80, 2.33, .17, 2 * E2 + .06); poutre(f, (-.74, 1.015, 0), (.74, 1.015, 0), .075, 2 * E2 + .14, (0, 0, 1), .62); cote(f, (-1.5, H, 0), (1.5, H, 0), (0, 1, 0))
    for x in (-.18, .18): poutre(f, (x, 1.05, 0), (x, 2.25, 0), .032, .045, (0, 0, 1), .58)
    for y in (1.45, 1.85): poutre(f, (-.55, y, 0), (.55, y, 0), .032, .045, (0, 0, 1), .58)
    return vitre(f, np.array([0, 1.65, 0]), (.54, .60, .004))


def pignon_brique():
    f = Forme(153); k = PENTE / L; mur_de_brique(f, (), lambda x, y: y < (x + 1.5) * k + .02, PENTE, .06); cote(f, (1.5, 0, 0), (1.5, PENTE, 0), (1, 0, 0)); n = np.array([-k, 1, 0]) / np.hypot(k, 1); cote(f, (-1.5, -.01, 0), (1.5, PENTE - .01, 0), n, 2 * E2 + .02); return f


def fondation_brique():
    f = Forme(154); pan(f, (-1.5, 0, 1.5), (1, 0, 0), (0, 0, -1), 3, 3, (0, 1, 0), 'dalle', .010, pas=.15, bord=False, teinte=.92)
    for a, x, n in (((-1.5, -3.4, 1.5), (1, 0, 0), (0, 0, 1)), ((1.5, -3.4, 1.5), (0, 0, -1), (1, 0, 0)), ((1.5, -3.4, -1.5), (-1, 0, 0), (0, 0, -1)), ((-1.5, -3.4, -1.5), (0, 0, 1), (-1, 0, 0))): brique(f, a, x, (0, 1, 0), 3, 3.4, n, uv=(0, .27), t=.94)
    return f


def toit_tuile():
    f = Forme(155); d = np.array([0, PENTE, -L]) / np.hypot(PENTE, L); n = np.array([0, L, PENTE]) / np.hypot(PENTE, L); a = np.array([0, 0, L / 2]) - d * .42; lg = np.hypot(PENTE, L) + .42
    for x in (-1.36, -.45, .45, 1.36): p = np.array([x, 0, 0]) + n * .02; poutre(f, a + p + d * .04, a + p + d * lg, .10, .13, n, .72)
    for k in range(12): c = a + d * (.17 + k * (lg - .34) / 11) + n * .10; f.planche(c - np.array([1.5, 0, 0]), c + np.array([1.5, 0, 0]), (lg - .34) / 11 - .004, .026, n, .74)      # un plancher de planches jointives : on ne voit pas le ciel au travers
    pan(f, a + n * .150 + np.array([-1.5, 0, 0]), (1, 0, 0), d, 3, lg, n, 'tuile', .034, pas=.060, bord=False, carreau=(3.0, lg)); e = a + n * .125
    pan(f, e + np.array([-1.5, 0, 0]) - n * .02, (1, 0, 0), n, 3, .050, -d, 'tuile', .0, pas=.2, bord=False)
    for sg in (-1, 1): pan(f, e + np.array([sg * 1.5, 0, 0]) - n * .02, d, n, lg, .050, (sg, 0, 0), 'tuile', .0, pas=.3, bord=False, teinte=.8)
    return f


def toit_verre():
    """Le toit d'une serre : des chevrons fins et de grands carreaux."""
    f = Forme(156); d = np.array([0, PENTE, -L]) / np.hypot(PENTE, L); n = np.array([0, L, PENTE]) / np.hypot(PENTE, L); a = np.array([0, 0, L / 2]) - d * .42; lg = np.hypot(PENTE, L) + .42
    for x in (-1.46, -.73, 0, .73, 1.46): p = np.array([x, 0, 0]) + n * .06; poutre(f, a + p, a + p + d * lg, .055, .11, n, .66)
    for k in range(5): c = a + d * (.03 + k * (lg - .06) / 4) + n * .075; poutre(f, c - np.array([1.5, 0, 0]), c + np.array([1.5, 0, 0]), .05, .06, n, .62)
    q = np.array([a + n * .125 + np.array([x, 0, 0]) + d * t for x, t in ((-1.5, 0), (1.5, 0), (1.5, lg), (-1.5, lg))]); f.ajoute('vitre', q, np.tile(n, (4, 1)), np.zeros((4, 2)), [0, 1, 2, 0, 2, 3], (.80, .88, .90, .16)); return f


def mur_vitre():
    """Une grande baie vitrée : trois hauts carreaux dans un cadre de bois."""
    f = Forme(157)
    for x in (-1.43, 1.43): poutre(f, (x, 0, 0), (x, H, 0), .14, .15, (0, 0, 1), .70)
    for x in (-.50, .50): poutre(f, (x, .1, 0), (x, H - .1, 0), .075, .10, (0, 0, 1), .66)
    for y, e in ((.06, .12), (H - .06, .12), (1.05, .06), (2.05, .06)): poutre(f, (-1.37, y, 0), (1.37, y, 0), e, .12 if e > .1 else .08, (0, 0, 1), .68)
    return vitre(f, np.array([0, 1.5, 0]), (1.37, 1.40, .004))


def plancher_pierre():
    f = Forme(158); pan(f, (-1.5, 0, 1.5), (1, 0, 0), (0, 0, -1), 3, 3, (0, 1, 0), 'dalle', .010, pas=.15, bord=False); pan(f, (-1.5, -.18, -1.5), (1, 0, 0), (0, 0, 1), 3, 3, (0, -1, 0), 'dalle', .0, pas=.5, bord=False, teinte=.75)
    for a, x, n in (((-1.5, -.18, 1.5), (1, 0, 0), (0, 0, 1)), ((1.5, -.18, 1.5), (0, 0, -1), (1, 0, 0)), ((1.5, -.18, -1.5), (-1, 0, 0), (0, 0, -1)), ((-1.5, -.18, -1.5), (0, 0, 1), (-1, 0, 0))): pan(f, a, x, (0, 1, 0), 3, .18, n, 'moellon', .01, pas=.1, teinte=.9)
    for x in (-.9, .9): poutre(f, (x, -.24, -1.5), (x, -.24, 1.5), .15, .14, (0, 1, 0), .66)
    return f


def escalier_pierre():
    """Mêmes mesures que l'escalier en bois : de z = 1.5 (en bas) à z = -1.5 (en haut, y = 3)."""
    f = Forme(159); n = 13; dy, dz = H / n, L / n
    for i in range(n):
        y, z = H - i * dy, -1.5 + i * dz; pan(f, (-.75, y, z + dz + .03), (1, 0, 0), (0, 0, -1), 1.5, dz + .03, (0, 1, 0), 'dalle', .008, pas=.12, bord=False, uv=(f.r.random(), f.r.random())); pan(f, (-.75, y - dy - .01, z + dz + .02), (1, 0, 0), (0, 1, 0), 1.5, dy + .01, (0, 0, 1), 'moellon', .016, pas=.07, uv=(f.r.random(), f.r.random()), teinte=.9)
    k = H / L
    for sg in (-1, 1): pan(f, (sg * .75, 0, sg * 1.5), (0, 0, -sg), (0, 1, 0), 3, 3, (sg, 0, 0), 'moellon', .02, (lambda a, b, sg=sg: b < (a if sg > 0 else 3 - a) * k + .02), .075, teinte=.95)
    pan(f, (.75, 0, -1.5), (-1, 0, 0), (0, 1, 0), 1.5, 3, (0, 0, -1), 'moellon', .02, pas=.09, teinte=.9); return f


def muret():
    f = Forme(160); g = .17
    for sg in (-1, 1): pan(f, (-sg * 1.5, -.7, sg * g), (sg, 0, 0), (0, 1, 0), 3, 1.62, (0, 0, sg), 'moellon', .045, pas=.07, uv=(0 if sg > 0 else .4, .2))
    for sg in (-1, 1): o.tranche(f, (sg * 1.5, -.7, 0), (sg * 1.5, .92, 0), (sg, 0, 0), 2 * g)
    r = f.r; x = -1.5
    while x < 1.48: w = min(r.uniform(.30, .48), 1.5 - x); w = 1.5 - x if 1.5 - x - w < .14 else w; f.eclat([(x + .004 + (w - .008) * a, .90 + .085 * b + r.uniform(-.008, .008), c * (.215 + r.uniform(-.012, .012))) for a in (0, 1) for b in (0, 1) for c in (-1, 1)], 'pierre', .92, .5); x += w
    return f


def dalles():
    """Cinq pierres plates posées dans l'herbe : un bout de chemin."""
    f = Forme(161); r = f.r
    for x, z, t in ((-.34, -.62, .36), (.36, -.50, .33), (-.02, .02, .40), (-.40, .60, .33), (.36, .58, .37)): a = np.sort(r.uniform(0, 6.283, 11)); q = r.uniform(.82, 1.08, 11) * t; P = np.c_[np.cos(a) * q + x, np.zeros(11), np.sin(a) * q * .84 + z]; f.eclat(np.vstack([P + [0, -.10, 0], P + [0, .028, 0], (P - [x, 0, z]) * .93 + [x, .042, z]]), 'pierre', .98, .55)
    return f


def portillon_poteaux():
    f = Forme(162); r = f.r
    for x in (-.72, .72): f.rondin((x, -.7, 0), (x, 1.24, 0), .066, .058, 11, 5, 'ecorce', .10, 1.); o.croise(f, .55, .060, .060, .03)
    for sg in (-1, 1):
        for y in (.42, .88): f.rondin((sg * 1.5, y, .02), (sg * .72, y, .02), .042, .038, 9, 3, 'ecorce', .2, 1.06)
        f.rondin((sg * 1.44, -.7, 0), (sg * 1.44, 1.10, 0), .060, .052, 10, 4, 'ecorce', .12, 1.)
    return f


def portillon_battant():
    """Le battant : ses gonds sont à l'origine, il part vers +x."""
    f = Forme(163)
    for k in range(6): x = .075 + .222 * k; f.planche((x, .10, 0), (x, 1.06 + .10 * np.sin(np.pi * k / 5), 0), .145, .028, (0, 0, 1), .95)
    for y in (.28, .84): f.planche((.0, y, .027), (1.30, y, .027), .10, .026, (0, 0, 1), .76)
    f.planche((.06, .32, .030), (1.22, .80, .030), .085, .022, (0, 0, 1), .74); return f


def porte_fer():
    """Une porte cloutée, bardée de fer. Mêmes mesures que la porte en bois."""
    f = Forme(164)
    for k in range(6): x = .098 + .182 * k; f.planche((x, .015, 0), (x, 2.235, 0), .178, .052, (0, 0, 1), .66)
    for sg in (-1, 1):
        for y in (.30, 1.12, 1.94):
            f.eclat([(x, y + b * .045, sg * (.027 + c * .008)) for x in (.01, 1.06) for b in (-1, 1) for c in (0, 1)], 'acier', .80, .4)
            for k in range(7): boule(f, np.array([.08 + k * .155, y, sg * .037]), .0125, (.12, .12, .125), 'fruit', 1)
        a = np.linspace(0, 6.283, 22); f.tube(np.c_[.965 + np.cos(a) * .050, 1.42 + np.sin(a) * .060, np.full(22, sg * .052)], .0085, 7, 'acier', (.9, .9, .9, 1), .1)
    return f


def echelle():
    """Trois mètres de haut, droite contre son mur (vers -z)."""
    f = Forme(165)
    for x in (-.24, .24): f.rondin((x, -.05, 0), (x, 3.28, 0), .036, .031, 10, 7, 'ecorce', .15, 1.05)
    for k in range(10): y = .26 + k * .325; f.rondin((-.29, y, .012), (.29, y, .012), .021, .020, 9, 2, 'ecorce', .1, 1.1)
    for k in (0, 3, 6, 9):
        for x in (-.24, .24): a = np.linspace(0, 6.283 * 3, 34); y = .26 + k * .325; f.tube(np.c_[x + np.cos(a) * .039, y + np.linspace(-.018, .018, 34), np.sin(a) * .042], .0045, 5, 'corde', (.95, .95, .95, 1), .04)
    return f


# ---------------------------------------------------------------- les ateliers
def forge():
    """Un foyer de pierre, son soufflet, et l'enclume sur sa bille de bois. Le feu est à y = .86."""
    f = Forme(166); r = f.r; x0 = -.42
    for a, x, lx, n in (((x0 - .50, 0, .40), (1, 0, 0), 1.0, (0, 0, 1)), ((x0 + .50, 0, .40), (0, 0, -1), .80, (1, 0, 0)), ((x0 + .50, 0, -.40), (-1, 0, 0), 1.0, (0, 0, -1)), ((x0 - .50, 0, -.40), (0, 0, 1), .80, (-1, 0, 0))): brique(f, a, x, (0, 1, 0), lx, .78, n)
    for a, b in (((x0 - .55, .83, .34), (x0 + .55, .83, .34)), ((x0 - .55, .83, -.34), (x0 + .55, .83, -.34)), ((x0 - .48, .83, -.27), (x0 - .48, .83, .27)), ((x0 + .48, .83, -.27), (x0 + .48, .83, .27))): a, b = np.array(a), np.array(b); d = (b - a) / np.linalg.norm(b - a); p = np.array([d[2], 0, -d[0]]) * .085; f.eclat([q + p * s + [0, y, 0] for q in (a, b) for s in (-1, 1) for y in (-.05, .05)], 'pierre', .9, .5)
    disque(f, .45, .80, 'terre', (.09, .08, .08, 1), 1, 20)
    for _ in range(46): a = r.uniform(0, 6.283); q = .33 * np.sqrt(r.random()); f.eclat(np.array([x0 + np.cos(a) * q, .815 + .03 * (1 - q / .33), np.sin(a) * q * .8]) + r.normal(0, .020, (10, 3)), 'pierre', .13, .2)
    o_ = f.m['terre']; o_[0][-1] = o_[0][-1] + np.array([x0, 0, 0], np.float32)
    # la hotte
    for a, b, c, d in (((x0 - .5, .88, -.40), (x0 + .5, .88, -.40), (x0 + .17, 1.75, -.34), (x0 - .17, 1.75, -.34)),): f.facettes('brique', [[a, c, b], [a, d, c]], [[[0, .58], [.22, 0], [.66, .58]], [[0, .58], [.11, 0], [.22, 0]]], (.9, .9, .9, 1)); f.facettes('brique', [[a, b, c], [a, c, d]], [[[0, .58], [.66, .58], [.22, 0]], [[0, .58], [.22, 0], [.11, 0]]], (.5, .46, .44, 1))
    tour(f, [(.17, 1.60), (.16, 2.15), (.18, 2.16), (.18, 2.24), (.13, 2.25)], 'brique', 16, (.7, 1.4), (.9, .9, .9, 1), np.eye(3), (x0, 0, -.28))
    # le soufflet, sur le côté
    for s, t in ((1, .62), (-1, .60)): f.eclat([(x0 - .56 - z * .62, .60 + s * (.035 + .085 * z), (.13 if z else .035) * c) for z in (0, 1) for c in (-1, 1)] + [(x0 - .56 - z * .62, .60 + s * (.055 + .085 * z), (.13 if z else .035) * c) for z in (0, 1) for c in (-1, 1)], 'bois', t, 1.2)
    f.eclat([(x0 - .58 - z * .56, .60 + s * (.030 + .082 * z), (.118 if z else .03) * c) for z in (0, 1) for s in (-1, 1) for c in (-1, 1)], 'toile', .42, .4); f.rondin((x0 - .58, .60, 0), (x0 - .40, .66, 0), .022, .014, 9, 2, 'fer', 0, 1.); f.rondin((x0 - 1.20, 0, 0), (x0 - 1.20, .50, 0), .05, .045, 9, 3, 'ecorce', .1, .9); f.rondin((x0 - .74, 0, 0), (x0 - .74, .55, 0), .045, .04, 9, 3, 'ecorce', .1, .9)
    # l'enclume
    c = np.array([.58, .0, .05]); f.rondin(c + [0, -.05, 0], c + [0, .50, 0], .205, .195, 20, 4, 'ecorce', .03, 1.); fer = lambda P, t=.95: f.eclat(np.array(P) + c, 'fer', t, .3); fer([(x * .15, y, z * .11) for x in (-1, 1) for z in (-1, 1) for y in (.50, .545)]); fer([(x * .085, y, z * .062) for x in (-1, 1) for z in (-1, 1) for y in (.545, .64)]); fer([(x * (.14 + .06 * y), .64 + y * .11, z * (.075 + .01 * y)) for x in (-1, 1) for z in (-1, 1) for y in (0, 1)], 1.1); fer([(.19, .66 + y * .085, z * .065) for z in (-1, 1) for y in (0, 1)] + [(.40, .742, 0), (.40, .735, .01), (.40, .735, -.01)], 1.1)
    f.pose(marteau(), rot('y', 30) @ rot('x', 90), c + [-.06, .768, .0]); return f


def marteau():
    f = Forme(167); f.rondin((0, -.16, 0), (0, .15, 0), .0125, .0135, 11, 3, 'ecorce', .03, 1.05, True, .22); f.eclat([(x * .021, .148 + y * .021, z) for x in (-1, 1) for y in (-1, 1) for z in (-.055, .030)], 'fer', 1.1, .3); f.eclat([(x * .020, .148 + y * .008, .030 + z) for x in (-1, 1) for y in (-1, 1) for z in (0, .045)], 'fer', 1.1, .3); return f


def sechoir():
    """Des claies de bois sous un petit toit de branches : les fruits y sèchent au soleil."""
    f = Forme(168); r = f.r
    for x in (-.62, .62):
        for z in (-.32, .32): f.rondin((x, -.1, z), (x, 1.34 + (.14 if z < 0 else 0), z), .034, .030, 9, 4, 'ecorce', .1, 1.)
    for y in (.42, .78, 1.10):
        for z in (-.32, .32): f.rondin((-.66, y, z), (.66, y, z), .020, .019, 8, 3, 'ecorce', .15, 1.05)
        for k in range(17): x = -.58 + k * .0725; f.rondin((x, y + .022, -.36), (x, y + .022, .36), .0085, .0080, 6, 1, 'ecorce', .1, 1.15)
        for _ in range(34): c = np.array([r.uniform(-.54, .54), y + .038, r.uniform(-.28, .28)]); boule(f, c, np.array([.022, .010, .019]) * r.uniform(.8, 1.3), [(.30, .05, .03), (.42, .20, .03), (.13, .03, .10)][r.integers(3)], 'fruit', 1)
    for k in range(13): x = -.72 + k * .12; f.planche((x, 1.52, -.44), (x, 1.34, .46), .118, .020, (0, 1, .2), r.uniform(.7, .95))
    return f


def arroseur():
    """Un pied de fer et son tourniquet à trois bras. La tête est à y = .78."""
    f = Forme(169); f.rondin((0, -.3, 0), (0, .05, 0), .05, .045, 10, 2, 'ecorce', .05, .9); tour(f, [(.085, .0), (.085, .018), (.030, .030), (.017, .06), (.0155, .68), (.030, .69), (.034, .72), (.026, .745), (.010, .755)], 'acier', 18, (.3, 2.), (.9, .9, .92, 1))
    for k in range(3): a = k * 2.094; t = np.linspace(0, 1, 9); R_ = .02 + .22 * t; w = a + .9 * t ** 2; f.tube(np.c_[np.cos(w) * R_, .722 + .03 * np.sin(t * np.pi), np.sin(w) * R_], .0075, 7, 'laiton', (1, 1, 1, 1), .1); e = np.array([np.cos(a + .9) * .24, .722, np.sin(a + .9) * .24]); boule(f, e, .013, (.16, .15, .13), 'fruit', 1)
    return f


# ---------------------------------------------------------------- tapis, drapeau, petites lumières
def tapis(rond=False, graine=170):
    f = Forme(graine); n = 20; lx, lz = 1.15, .80; X, Z = np.meshgrid(np.linspace(-lx, lx, n), np.linspace(-lz, lz, n), indexing='ij'); Y = .012 + .004 * np.sin(X * 7 + 1) * np.sin(Z * 9); i = np.arange(n * (n - 1)).reshape(n - 1, n)[:, :-1].ravel(); I = np.c_[i, i + 1, i + n + 1, i, i + n + 1, i + n]; f.ajoute('tapis', np.stack([X, Y, Z], -1).reshape(-1, 3), np.tile([0, 1, 0], (n * n, 1)), np.stack([X, Z], -1).reshape(-1, 2) / .7, I, np.c_[(lambda k: np.c_[k, k, k])(np.where((np.abs(X) > lx * .86) | (np.abs(Z) > lz * .80), .42, np.where((np.abs(X) > lx * .78) | (np.abs(Z) > lz * .70), 1.5, 1.)).ravel()), np.ones(n * n)])
    for sg in (-1, 1):
        for k in range(44): z = -lz + .02 + k * (2 * lz - .04) / 43; a = np.array([sg * lx, .010, z]); f.tube([a, a + [sg * .035, -.002, f.r.uniform(-.008, .008)], a + [sg * .075, -.006, f.r.uniform(-.016, .016)]], .0032, 4, 'corde', (1.2, 1.15, 1., 1), .05)
    return f


def drapeau():
    f = Forme(171); f.rondin((0, -.5, 0), (0, 3.5, 0), .036, .024, 10, 8, 'ecorce', .12, 1.05); boule(f, np.array([0, 3.53, 0]), .045, (.55, .36, .08), 'fruit', 2); n, m = 18, 9; U, V = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing='ij'); X = .03 + 1.15 * U; Y = 3.40 - .76 * V - .10 * U ** 2; Z = .10 * U * np.sin(U * 7.5 + V * 1.2); P = np.stack([X, Y, Z], -1).reshape(-1, 3); gu = np.stack(np.gradient(np.stack([X, Y, Z], -1), axis=0), 0); gv = np.gradient(np.stack([X, Y, Z], -1), axis=1); N = np.cross(gu, gv).reshape(-1, 3); i = np.arange(m * (n - 1)).reshape(n - 1, m)[:, :-1].ravel(); I = np.c_[i, i + 1, i + m + 1, i, i + m + 1, i + m]
    f.ajoute('toile', P, N, np.stack([U * 2.2, V * 1.4], -1).reshape(-1, 2), I[:, ::-1], (1.9, .28, .20, 1)); f.ajoute('toile', P, -N, np.stack([U * 2.2, V * 1.4], -1).reshape(-1, 2), I, (1.9, .28, .20, 1))
    for y in (3.38, 2.68): a = np.linspace(0, 6.283 * 2, 24); f.tube(np.c_[np.cos(a) * .034, y + np.linspace(-.01, .01, 24), np.sin(a) * .034], .005, 5, 'corde', (1, 1, 1, 1), .04)
    return f


# ---------------------------------------------------------------- ce qu'on range dans le sac
def corde():
    f = Forme(180)
    for k in range(7): a = np.linspace(0, 6.283, 41); q = .050 + .006 * np.cos(k * 2.1); f.tube(np.c_[np.cos(a) * q, .010 + k * .0125 + .002 * np.sin(a * 2 + k), np.sin(a) * q * .94], .0088, 8, 'corde', (1.15, 1.08, .95, 1), .05)
    t = np.linspace(0, 1, 16); f.tube(np.c_[.050 + .055 * t, .088 - .076 * t ** .7, .03 * np.sin(t * 3)], .0088, 8, 'corde', (1.15, 1.08, .95, 1), .05)
    for w in (.6, 3.4): a = np.linspace(0, 6.283 * 3, 42); c = np.array([np.cos(w) * .050, .047, np.sin(w) * .047]); d = np.array([np.cos(w), 0, np.sin(w)]); f.tube(c + np.outer(np.cos(a) * .0135, d) + np.outer(np.sin(a) * .052, [0, 1, 0]) + np.outer(np.linspace(-.012, .012, 42), [-d[2], 0, d[0]]), .0034, 5, 'corde', (.85, .8, .7, 1), .04)
    return f


def pli(f, c, t, n=3, teinte=(1, 1, 1, 1), mat='toile'):
    """Une étoffe pliée : des épaisseurs molles l'une sur l'autre."""
    for k in range(n): o.coussin(f, np.array(c) + [0, t[1] * (2 * k + 1), 0], np.array([t[0] * (1 - .015 * k), t[1] * 1.12, t[2] * (1 - .02 * k)]), mat, .22, 10, 5., teinte)
    return f


def tissu(): return pli(Forme(181), (0, 0, 0), (.085, .0125, .062), 4, (1.5, 1.42, 1.25, 1))
def gaine(f, C, A, P, mat, uv, teinte, n=26):
    """Un tissu tendu autour d'une ligne : centres C, demi-axes A et P (un par anneau)."""
    C, A, P = (np.asarray(x, float) for x in (C, A, P)); m = len(C); t = np.linspace(0, 2 * np.pi, n + 1); X = C[:, None] + np.cos(t)[None, :, None] * A[:, None] + np.sin(t)[None, :, None] * P[:, None]
    du = np.cos(t)[None, :, None] * A[:, None] / (A ** 2).sum(1)[:, None, None] + np.sin(t)[None, :, None] * P[:, None] / (P ** 2).sum(1)[:, None, None]; N = du / np.linalg.norm(du, axis=2, keepdims=True); U = np.stack(np.broadcast_arrays(t[None] / 6.283 * uv[0], np.linspace(0, 1, m)[:, None] * uv[1]), -1)
    i = (np.arange(m - 1)[:, None] * (n + 1) + np.arange(n)[None]).ravel(); I = np.c_[i, i + 1, i + n + 2, i, i + n + 2, i + n + 1]; q = X.reshape(-1, 3); k = np.cross(q[I[:, 1]] - q[I[:, 0]], q[I[:, 2]] - q[I[:, 0]]); I = I if (k * N.reshape(-1, 3)[I[:, 0]]).sum() > 0 else I[:, ::-1]
    f.ajoute(mat, q, N.reshape(-1, 3), U.reshape(-1, 2), I.ravel(), teinte); return f


def tenue(teinte=(1.25, .95, .62, 1), acier=False):
    """Une tunique de toile, avec sa ceinture de corde. acier : des épaulières et un plastron."""
    f = Forme(182); r = f.r; y = np.linspace(0, .200, 15); k = y / .200
    w = np.interp(k, [0, .30, .42, .75, .90, .97, 1.], [.082, .070, .062, .078, .074, .048, .030]); d = np.interp(k, [0, .30, .42, .75, .90, 1.], [.040, .034, .030, .038, .032, .020]); o_ = np.zeros(15)
    gaine(f, np.c_[o_, y, o_], np.c_[w, o_, o_], np.c_[o_, o_, d], 'toile', (2.2, 1.7), teinte)
    for sg in (-1, 1):
        q = np.linspace(0, 1, 8); c = np.c_[sg * (.050 + .078 * q), .172 - .074 * q ** 1.15, .004 * np.sin(q * 5)]; e_ = np.array([sg * .078, -.080, 0]); e_ /= np.linalg.norm(e_); g = np.array([-e_[1], e_[0], 0]); e2 = np.interp(q, [0, .2, 1], [.030, .029, .026]); gaine(f, c, g[None] * e2[:, None], np.array([0, 0, 1.])[None] * (e2 * .82)[:, None], 'toile', (1., .9), teinte, 18)
    t = np.linspace(0, 6.283, 30); f.tube(np.c_[np.cos(t) * .031, .200 + .006 * np.sin(t), np.sin(t) * .021], .0042, 6, 'corde', (.95, .85, .65, 1), .05)
    for dy in (-.004, .004): f.tube(np.c_[np.cos(t) * .0655, .083 + dy + .001 * np.sin(t * 5), np.sin(t) * .0335], .0042, 6, 'corde', (.72, .60, .42, 1), .05)
    f.tube([(.012, .083, .034), (.016, .066, .040), (.014, .040, .041), (.018, .022, .042)], .0034, 6, 'corde', (.72, .60, .42, 1), .05)
    if acier:
        for sg in (-1, 1): boule(f, np.array([sg * .060, .176, 0]), .036, (.8, .86, .95), 'acier', 2)
        y = np.linspace(.100, .172, 7); k = np.linspace(0, 1, 7); gaine(f, np.c_[y * 0, y, y * 0 + .004], np.c_[np.interp(k, [0, .5, 1], [.052, .060, .050]), y * 0, y * 0], np.c_[y * 0, y * 0, np.interp(k, [0, .5, 1], [.037, .042, .036])], 'acier', (2., 1.), (.8, .86, .95, 1))
    return f


def poudre_claire():
    """Le même tas que la poudre noire, mais dans une matière presque blanche : la farine et le sable la teintent."""
    f = __import__('objets_v14').poudre(); f.m['poudre'] = f.m.pop('terre'); f.m['poudre'][3] = [np.ones_like(x) for x in f.m['poudre'][3]]; return f


def argile():
    f = Forme(183); r = f.r
    for c, t in (((0, .030, 0), .046), ((.052, .018, .022), .028), ((-.046, .019, .026), .029)): W = r.normal(size=(60, 3)); W /= np.linalg.norm(W, axis=1, keepdims=True); f.eclat(np.array(c) + W * t * [1, .72, .9] * r.uniform(.94, 1.04, (60, 1)), 'terre', 1.55, .25)
    for l in (f.m['terre'],): l[3] = [x * np.array([1.18, .80, .62, 1], np.float32) for x in l[3]]
    return f


def briques():
    f = Forme(184); r = f.r
    for c, a in (((-.048, .022, .012), 4), ((.050, .022, -.010), -7), ((.004, .066, .004), 84)): M = rot('y', a); t = np.array([.042, .0215, .082]); g = Forme(int(200 + c[0] * 1000)); g.eclat([np.array([x, y, z]) * t * (1 + r.normal(0, .012, 3)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)] + [np.array([x, y, z]) * t * .985 for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], 'pierre', 1., .18); f.pose(g, M, c, (1.20, .50, .33, 1))
    return f


def verres():
    f = Forme(185)
    for k, (a, y) in enumerate(((0, .004), (9, .013), (-7, .022))): g = vitre(Forme(), np.zeros(3), (.078, .0035, .060), (.55, .80, .76, .42)); f.pose(g, rot('y', a), (0, y, 0))
    return f


def clous():
    f = Forme(186); r = f.r
    for k in range(13): a = r.uniform(0, 6.283); c = np.array([r.uniform(-.045, .045), .006 + .008 * (k % 3), r.uniform(-.035, .035)]); d = np.array([np.cos(a), r.uniform(-.06, .10), np.sin(a)]) * .050; f.rondin(c - d, c + d * .75, .0030, .0030, 6, 1, 'acier', 0, 1.1, False, .1); f.rondin(c + d * .75, c + d, .0030, .0006, 6, 1, 'acier', 0, 1.1, False, .1); f.rondin(c - d * 1.03, c - d * .97, .0075, .0078, 9, 1, 'acier', 0, 1.2, False, .1); f.eclat([c - d * 1.03 + r.normal(0, .0026, 3) for _ in range(8)], 'acier', 1.2, .1)
    return f


def coco():
    f = Forme(187); r = f.r; W = r.normal(size=(240, 3)); W /= np.linalg.norm(W, axis=1, keepdims=True); f.eclat(W * [.056, .060, .056] * r.uniform(.965, 1.02, (240, 1)) + [0, .060, 0], 'ecorce', .95, .12)
    for _ in range(60): a = W[r.integers(240)] * [.056, .060, .056] + [0, .060, 0]; d = np.array([r.normal(0, .010), .020, r.normal(0, .010)]); f.tube([a, a + d * .5 + (a - [0, .06, 0]) * .03, a + d], .0011, 3, 'paille', (.75, .62, .5, 1), .1)
    for k in range(3): w = k * 2.094; boule(f, np.array([np.cos(w) * .017, .1165, np.sin(w) * .017]), np.array([.0065, .003, .0065]), (.030, .016, .008), 'fruit', 1)
    return f


def sac_a_dos(teinte=(1.05, .78, .50, 1), gros=1.):
    f = Forme(188); o.coussin(f, np.array([0, .100, 0]), np.array([.072, .096, .042]), 'toile', .30, 14, 4., teinte); o.coussin(f, np.array([0, .178, .006]), np.array([.076, .022, .052]), 'toile', .35, 12, 4., tuple(np.array(teinte) * [.78, .78, .78, 1]))
    for x in (-.033, .033): o.coussin(f, np.array([x * 1.05, .066, .050]), np.array([.029, .036, .017]), 'toile', .35, 10, 4., tuple(np.array(teinte) * [.88, .88, .88, 1]))
    for x in (-.040, .040): t = np.linspace(0, 1, 14); f.tube(np.c_[np.full(14, x), .030 + .150 * t, -.040 - .030 * np.sin(np.pi * t)], .0065, 6, 'corde', (.60, .44, .28, 1), .05); f.tube(np.c_[np.full(6, x * .8), np.linspace(.172, .118, 6), .056 + .004 * np.sin(np.linspace(0, 3, 6))], .0050, 5, 'corde', (.52, .36, .22, 1), .05); boule(f, np.array([x * .8, .122, .063]), np.array([.009, .007, .004]), (.55, .40, .12), 'fruit', 1)
    if gros > 1: f.rondin((-.085, .212, .004), (.085, .212, .004), .024, .024, 14, 2, 'paille', .02, 1.1, True, .2); [f.tube(np.c_[np.full(20, x), .212 + np.cos(np.linspace(0, 6.283, 20)) * .026, .004 + np.sin(np.linspace(0, 6.283, 20)) * .026], .0035, 5, 'corde', (.6, .44, .28, 1), .05) for x in (-.05, .05)]
    return f


def masque():
    """Un masque de plongée : deux hublots cerclés de laiton, une jupe souple et sa sangle."""
    f = Forme(189); a = np.linspace(0, 6.283, 33)
    for x in (-.036, .036):
        f.tube(np.c_[x + np.cos(a) * .030, .046 + np.sin(a) * .028, np.full(33, .026)], .0052, 9, 'laiton', (1, 1, 1, 1), .1); f.ajoute('vitre', np.vstack([[x, .046, .027], np.c_[x + np.cos(a) * .028, .046 + np.sin(a) * .026, np.full(33, .027)]]), np.tile([0, 0, 1], (34, 1)), np.zeros((34, 2)), np.array([[0, j, j + 1] for j in range(1, 33)]), (.45, .78, .85, .40))
        q = np.array([[[x + np.cos(w) * k, .046 + np.sin(w) * k * .93, z] for w in a] for k, z in ((.033, .024), (.040, .010), (.043, -.012))]); i = np.array([[r_ * 33 + c, r_ * 33 + c + 1, r_ * 33 + c + 34, r_ * 33 + c, r_ * 33 + c + 34, r_ * 33 + c + 33] for r_ in range(2) for c in range(32)]); n = np.tile(np.c_[np.cos(a), np.sin(a), np.full(33, .4)], (3, 1)); f.ajoute('fruit', q.reshape(-1, 3), n, np.zeros((99, 2)), i.reshape(-1, 3)[:, ::-1], (.028, .026, .026, 1))
    f.eclat([(x, y, z) for x in (-.011, .011) for y in (.040, .058) for z in (.012, .030)], 'laiton', 1., .1); t = np.linspace(0, np.pi, 24); f.tube(np.c_[np.cos(t) * .076, .046 + 0 * t, -.010 - np.sin(t) * .062], .0055, 6, 'corde', (.32, .28, .25, 1), .05); return f


def palmes():
    f = Forme(190)
    for x, a in ((-.045, 9), (.048, -8)):
        g = Forme(3); n = 10; t = np.linspace(0, 1, n); w = .022 + .030 * t ** 1.2
        for s, e in ((1, .0045), (-1, .0045)): P = np.array([[u * k, .012 + .018 * (1 - q) ** 2 + s * e * (1 - .6 * q), -.03 - .135 * q] for q, k in zip(t, w) for u in np.linspace(-1, 1, 7)]); i = np.array([[r_ * 7 + c, r_ * 7 + c + 1, r_ * 7 + c + 8, r_ * 7 + c, r_ * 7 + c + 8, r_ * 7 + c + 7] for r_ in range(n - 1) for c in range(6)]).reshape(-1, 3); g.ajoute('fruit', P, np.tile([0, s, .1], (len(P), 1)), np.zeros((len(P), 2)), i if s > 0 else i[:, ::-1], (.045, .11, .10, 1))
        for u in (-.9, -.3, .3, .9): g.tube(np.array([[u * k, .022 + .018 * (1 - q) ** 2, -.03 - .135 * q] for q, k in zip(t, w)]), .0034, 5, 'fruit', (.030, .070, .065, 1), 1.)
        o.coussin(g, np.array([0, .026, .012]), np.array([.026, .022, .050]), 'fruit', .45, 9, 1., (.040, .095, .088, 1)); f.pose(g, rot('y', a), (x, 0, .05))
    return f


def fusee(teinte=(.10, .32, 1.30, 1), bande=(1.5, 1.25, .30, 1)):
    """Une fusée de papier sur sa baguette."""
    f = Forme(191); f.rondin((-.13, .010, .018), (.10, .016, .018), .0034, .0034, 7, 2, 'ecorce', .03, 1.15, True, .2); M = rot('z', -90); tour(f, [(.0005, -.052), (.0185, -.052), (.0190, .045), (.0225, .046), (.0005, .088)], 'papier', 22, (.25, 4.), teinte, M, (.055, .026, 0))
    for y in (-.040, -.006, .030): tour(f, [(.0192, y - .004), (.0200, y), (.0192, y + .004)], 'papier', 22, (.3, 2.), bande, M, (.055, .026, 0))
    f.tube([(.003, .026, 0), (-.012, .024, .004), (-.024, .018, -.003), (-.034, .012, .003)], .0017, 5, 'corde', (1, 1, 1, 1), .05); ficelle_ = np.linspace(0, 6.283 * 3, 40); f.tube(np.c_[np.linspace(.03, .045, 40), .023 + np.cos(ficelle_) * .0235, .006 + np.sin(ficelle_) * .0235], .0018, 4, 'corde', (.9, .9, .9, 1), .04); return f


def gourde():
    """Une gourde de bois cerclée, tenue par sa corde. Son goulot est en haut ; l'anse passe dans la main (y = 0)."""
    f = Forme(192); c = np.array([0, -.165, 0]); q = [(.001, -.105), (.045, -.100), (.070, -.070), (.078, -.020), (.068, .030), (.040, .062), (.022, .078), (.020, .100), (.0245, .102), (.0245, .110), (.016, .111)]; tour(f, q, 'ecorce', 30, (.45, 3.), (1.10, .92, .72, 1), np.eye(3), c); f.rondin(c + [0, .108, 0], c + [0, .134, 0], .0145, .0160, 12, 2, 'bois', 0, 1.)
    for y, r_ in ((-.055, .0755), (.018, .0725)): a = np.linspace(0, 6.283 * 2, 50); f.tube(np.c_[np.cos(a) * r_, c[1] + y + np.linspace(-.005, .005, 50), np.sin(a) * r_], .0048, 6, 'corde', (.9, .78, .6, 1), .05)
    t = np.linspace(0, np.pi, 20); f.tube(np.c_[0 * t, c[1] + .018 + np.sin(t) * .150, np.cos(t) * .073], .0055, 6, 'corde', (.9, .78, .6, 1), .05); return f


def pichet(): f = vrai('polyhaven-models-food-and-kitchen/jug_01', 'pichet', .17); return f


def outil(f, taille, tourne, main):
    """Comme objets.scan_outil : le manche le long de Y, la tête en haut, la main à y = 0."""
    f = Forme().pose(f, tourne); lo, hi = f.bornes(); k = taille / (hi[1] - lo[1]); P = np.vstack([np.vstack(l[0]) for l in f.m.values()]); bas = P[P[:, 1] < lo[1] + (hi[1] - lo[1]) * .35]; c = (bas.min(0) + bas.max(0)) / 2; return Forme().pose(f, np.eye(3) * k, (-c[0] * k, -lo[1] * k - main, -c[2] * k))


def acier(f): return Forme().pose(f, np.eye(3), (0, 0, 0), (.86, 1.02, 1.30, 1))
def plante_oignon():
    f = Forme(195); f.pose(vrai('polyhaven-models-food-and-kitchen/yellow_onion', 'oignon', .12, 900), np.eye(3), (0, -.045, 0)); o.fanes(f, np.array([0, .05, 0]), 7, .30); return f


def plante_melon():
    """Une plante qui court par terre, avec un melon au milieu des feuilles."""
    f = Forme(196); f.pose(o.patate(), np.diag([1.25, .55, 1.25])); f.pose(plat('3DMelon001', 'melon', .30), rot('y', 40) @ rot('z', 12), (.16, -.01, .10)); return f


F_ = 'polyhaven-models-furniture/'; K_ = 'polyhaven-models-containers-and-storage/'; A_ = 'polyhaven-models-decor-and-art/'; Z_ = 'polyhaven-models-lighting/'; N_ = 'polyhaven-models-food-and-kitchen/'
e = lambda *k: np.diag([float(x) for x in k])
TOUT = {
    'mur_brique': mur_brique, 'mur_porte_brique': mur_porte_brique, 'mur_fenetre_brique': mur_fenetre_brique, 'pignon_brique': pignon_brique, 'pignon_brique_b': lambda: Forme().pose(pignon_brique(), e(-1, 1, 1)), 'fondation_brique': fondation_brique, 'toit_tuile': toit_tuile, 'toit_verre': toit_verre, 'mur_vitre': mur_vitre,
    'plancher_pierre': plancher_pierre, 'escalier_pierre': escalier_pierre, 'muret': muret, 'dalles': dalles, 'portillon_battant': portillon_battant, 'portillon_poteaux': portillon_poteaux, 'portillon': lambda: portillon_poteaux().pose(portillon_battant(), np.eye(3), (-.65, 0, 0)), 'porte_fer': porte_fer, 'echelle': echelle,
    'forge': forge, 'sechoir': sechoir, 'arroseur': arroseur, 'rouet': lambda: vrai('polyhaven-models-tools-and-equipment/spinning_wheel_01', 'rouet', None, 13000, n=1024), 'brasero': lambda: vrai('polyhaven-models-electronics-and-appliances/barrel_stove', 'brasero', None, 5200, n=1024),
    'grand_lit': lambda: vrai(F_ + 'GothicBed_01', 'grand_lit', None, 9000, n=1024), 'grande_table': lambda: vrai(F_ + 'wooden_table_02', 'grande_table', None, None, None, e(1.65, .98, 1.28), 1024), 'table_ronde': lambda: vrai(F_ + 'round_wooden_table_01', 'table_ronde', None, 4500, None, e(.95, .78, .95)), 'table_dehors': lambda: vrai(F_ + 'wooden_picnic_table', 'table_dehors', None, 5200, None, e(.90, .98, .78)),
    'tabouret': lambda: vrai(F_ + 'wooden_stool_02', 'tabouret', None, 3600, None, e(2.5, 2.5, 2.5)), 'banc': lambda: vrai(F_ + 'painted_wooden_bench', 'banc', None, None, None, e(1.25, 1., 1.)), 'fauteuil': lambda: vrai(F_ + 'Rockingchair_01', 'fauteuil', None, 7000), 'bibliotheque': lambda: vrai(F_ + 'wooden_bookshelf_worn', 'bibliotheque', None, 4200, None, e(.95, 1., .72)),
    'armoire': lambda: vrai(F_ + 'vintage_cabinet_01', 'armoire', None, 13000, None, e(.90, .90, .95)), 'commode': lambda: vrai(F_ + 'vintage_wooden_drawer_01', 'commode', None, 4000, None, e(.76, .78, .72)), 'grand_coffre': lambda: vrai(K_ + 'treasure_chest', 'grand_coffre', None, 15000, None, e(1.28, 1.28, 1.05), 1024), 'panier': lambda: vrai(K_ + 'wicker_basket_02', 'panier', .62, 9000), 'fut': lambda: vrai(K_ + 'wine_barrel_01', 'fut', None, 6000),
    'bougie': lambda: vrai(Z_ + 'wooden_candlestick', 'bougie', .27, 3500), 'lanterne_bois': lambda: vrai(Z_ + 'wooden_lantern_01', 'lanterne_bois', .56, None), 'applique': lambda: vrai(Z_ + 'street_lamp_02', 'applique', .86, 8000), 'lampe': lambda: vrai(Z_ + 'Lantern_01', 'lampe', .30, 9000),
    'tapis': tapis, 'drapeau': drapeau, 'tableau': lambda: vrai(A_ + 'fancy_picture_frame_01', 'tableau', 1.05, None, n=1024), 'miroir': lambda: vrai(A_ + 'ornate_mirror_01', 'miroir', 1.05, 5000), 'horloge': lambda: vrai('polyhaven-models-electronics-and-appliances/vintage_grandfather_clock_01', 'horloge', 2.15, None, n=1024), 'vase': lambda: vrai(A_ + 'ceramic_vase_02', 'vase', .36, None), 'vase_bleu': lambda: vrai(A_ + 'antique_ceramic_vase_01', 'vase_bleu', .48, 7000),
    'cactus': lambda: vrai('polyhaven-models-nature-5/potted_plant_04', 'cactus', .36, 5000), 'plante_pot': lambda: vrai('polyhaven-models-nature-5/potted_plant_02', 'plante', None, 15000, n=1024), 'livres': lambda: vrai('polyhaven-models-office-and-stationery/book_encyclopedia_set_01', 'livres', None, 5000, lambda n: any(n.endswith(f'_{k:02d}') or n.endswith(f'book{k:02d}') for k in range(1, 9)) or True), 'echecs': lambda: vrai('polyhaven-models-leisure/chess_set', 'echecs', .58, 16000), 'the': lambda: vrai(N_ + 'tea_set_01', 'the', None, 12000, lambda n: 'square' not in n, ou={'tea_set_01_' + k: v for k, v in {'plate_large_circular_03': (0, 0, 0), 'teapot_01': (0, .012, 0), 'teapot_01_lid': (0, .012, 0), 'sugar_cup_01': (.17, 0, -.06), 'sugar_cup_01_lid': (.17, 0, -.06), 'saucer_circular_03': (-.17, 0, .09), 'cup_small_01': (-.17, .010, .09), 'saucer_circular_04': (.10, 0, .16), 'cup_small_02': (.10, .010, .16)}.items()}), 'coussins': lambda: vrai(A_ + 'throw_pillows_01', 'coussins', .78, None),
    'elephant': lambda: vrai(A_ + 'carved_wooden_elephant', 'elephant', .36, None), 'cheval': lambda: vrai(A_ + 'horse_statue_01', 'cheval', .46, 8000), 'coquillage': lambda: vrai(A_ + 'lambis_shell', 'coquillage', .34, 5000), 'cible': lambda: vrai('polyhaven-models-leisure/dartboard', 'cible', .52, 3000), 'bouclier': lambda: vrai('polyhaven-models-weapons/kite_shield', 'bouclier', .98, 5000),
    'pelle': lambda: outil(vrai('polyhaven-models-tools-and-equipment/rusted_spade_01', 'pelle', None, 5000, pose=False), .86, rot('x', 180), .36), 'machette': lambda: outil(vrai('polyhaven-models-weapons/machete', 'machette', None, None, pose=False), .58, np.eye(3), .075), 'hache_acier': lambda: acier(o.TOUT['hache_fer']()), 'pioche_acier': lambda: acier(o.TOUT['pioche_fer']()), 'gourde': gourde,
    'ob_corde': corde, 'ob_tissu': tissu, 'ob_argile': argile, 'ob_brique': briques, 'ob_verre': verres, 'ob_clou': clous, 'ob_coco': coco, 'ob_tenue': tenue, 'ob_tenue_acier': lambda: tenue((.52, .50, .50, 1), True), 'ob_poudre_claire': poudre_claire, 'ob_sac_dos': sac_a_dos, 'ob_grand_sac': lambda: sac_a_dos((.62, .74, .50, 1), 2.), 'ob_masque': masque, 'ob_palmes': palmes, 'ob_fusee': fusee, 'ob_fusee_rouge': lambda: fusee((1.9, .05, .05, 1), (1.9, 1.9, 1.9, 1)), 'ob_pichet': pichet,
    'ob_chapeau': lambda: vrai('polyhaven-models-apparel-and-personal-items/fishermans_hat', 'chapeau', .20, 5000), 'ob_gants': lambda: vrai('polyhaven-models-apparel-and-personal-items/garden_gloves_01', 'gants', .19, None), 'ob_bottes': lambda: vrai('polyhaven-models-apparel-and-personal-items/rubber_boots', 'bottes', .24, 7000, lambda n: 'dirt' not in n),
    'ob_pomme': lambda: plat('3DApple002', 'pomme', .09), 'ob_melon': lambda: plat('3DMelon001', 'melon', .20), 'ob_oignon': lambda: vrai(N_ + 'yellow_onion', 'oignon', .10, 2600), 'ob_biscuit': lambda: plat('3DCookie002', 'biscuit', .11), 'ob_brioche': lambda: plat('3DBread001', 'brioche', .14), 'ob_couronne': lambda: plat('3DBread005', 'couronne', .14), 'ob_muffin': lambda: plat('3DCake001', 'muffin', .11), 'ob_croissant': lambda: plat('3DPastry001', 'croissant', .15), 'ob_gateau': lambda: vrai(N_ + 'carrot_cake', 'gateau', .22, 7000),
    'plant_oignon': plante_oignon, 'plant_melon': plante_melon}
if __name__ == '__main__':
    v = sys.argv[1:]
    if not v or 'images' in v: images(); poudre_blanche()
    for n, g in TOUT.items():
        if not v or n in v: g().ecrit(n)
    ecrit_les_images(IMAGES)
