"""Tout ce que le joueur fabrique : outils, pièces de construction, meubles, cultures, aliments → jeu/decor/objets/*.glb et *.webp
   python3 objets.py [noms] ; puis gdl /jeu --import. Bois, écorce, terre, pierre et aliments : photos et scans libres (CC0, Poly Haven et ambientCG).
   Repères : une pièce de maison fait 3 m ; Y en haut ; le dessus d'un sol est à y = 0 ; un mur va de x = -1.5 à 1.5, son bas à y = 0.
   Un outil : le manche monte le long de Y, la tête regarde vers -Z, la main est à y = 0."""
import json, os, struct, sys, glob
import numpy as np
from PIL import Image
from scipy.spatial import ConvexHull
R = '/home/claude/zuujis-cc0/'; D = '/home/claude/depot/jeu/decor/objets/'; os.makedirs(D, exist_ok=True)
L, H = 3., 3.                                           # largeur et hauteur d'une pièce de maison
RANGS = [(66, 210), (217, 334), (343, 484), (493, 637), (646, 792), (800, 911)]      # les planches de la photo, en millièmes
TUILE = 1.7                                            # largeur réelle de la photo de planches, en mètres


class Forme:
    """Des triangles rangés par matière."""
    def __init__(s, graine=1): s.m = {}; s.r = np.random.default_rng(graine)
    def ajoute(s, mat, p, n, uv, idx, c=(1, 1, 1, 1)):
        p = np.asarray(p, np.float32); n = np.asarray(n, np.float32); n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); c = np.broadcast_to(np.asarray(c, np.float32), (len(p), 4)); l = s.m.setdefault(mat, [[], [], [], [], [], 0]); l[0].append(p); l[1].append(n); l[2].append(np.asarray(uv, np.float32)); l[3].append(c); l[4].append(np.asarray(idx, np.uint32).ravel() + l[5]); l[5] += len(p); return s
    def facettes(s, mat, tri, uv, c=(1, 1, 1, 1)):
        """tri : (n, 3, 3) ; ombrage plat."""
        tri = np.asarray(tri, float); n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); return s.ajoute(mat, tri.reshape(-1, 3), np.repeat(n, 3, 0), np.asarray(uv).reshape(-1, 2), np.arange(len(tri) * 3), np.repeat(np.asarray(c, float), 3, 0) if np.ndim(c) == 2 else c)
    def pose(s, autre, M=np.eye(3), t=(0, 0, 0), teinte=(1, 1, 1, 1)):
        M = np.asarray(M, float); N = np.linalg.inv(M).T
        for mat, l in autre.m.items():
            i = np.concatenate(l[4]); i = i.reshape(-1, 3)[:, ::-1].ravel() if np.linalg.det(M) < 0 else i; s.ajoute(mat, np.vstack(l[0]) @ M.T + np.asarray(t), np.vstack(l[1]) @ N.T, np.vstack(l[2]), i, np.vstack(l[3]) * np.asarray(teinte))
        return s
    def bornes(s): p = np.vstack([np.vstack(l[0]) for l in s.m.values()]); return p.min(0), p.max(0)
    def ecrit(s, nom):
        b = b''; vues, acc, prims, mats = [], [], [], []
        def met(a, cible, typ, comp, bornes=False):
            nonlocal b
            vues.append({'buffer': 0, 'byteOffset': len(b), 'byteLength': a.nbytes, 'target': cible}); x = {'bufferView': len(vues) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
            if bornes: x['min'], x['max'] = a.min(0).tolist(), a.max(0).tolist()
            acc.append(x); b += a.tobytes(); b += b'\0' * (-len(b) % 4); return len(acc) - 1
        for mat, l in s.m.items():
            p, n, u, c, i = np.vstack(l[0]), np.vstack(l[1]), np.vstack(l[2]), np.vstack(l[3]), np.concatenate(l[4]); mats.append({'name': mat, 'doubleSided': True})
            prims.append({'attributes': {'POSITION': met(p, 34962, 'VEC3', 5126, True), 'NORMAL': met(n, 34962, 'VEC3', 5126), 'TEXCOORD_0': met(u, 34962, 'VEC2', 5126), 'COLOR_0': met(c.astype(np.float32), 34962, 'VEC4', 5126)}, 'indices': met(i.astype(np.uint32), 34963, 'SCALAR', 5125), 'material': len(mats) - 1})
        g = json.dumps({'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'mesh': 0, 'name': nom}], 'meshes': [{'primitives': prims, 'name': nom}], 'materials': mats, 'accessors': acc, 'bufferViews': vues, 'buffers': [{'byteLength': len(b)}]}).encode(); g += b' ' * (-len(g) % 4)
        open(D + nom + '.glb', 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(g) + len(b)) + struct.pack('<II', len(g), 0x4E4F534A) + g + struct.pack('<II', len(b), 0x004E4942) + b)
        lo, hi = s.bornes(); print(f"{nom:14} {sum(len(np.concatenate(l[4])) for l in s.m.values()) // 3:6} triangles  {np.round(hi - lo, 2)}")

    # ------------------------------------------------------------ morceaux de bois
    def planche(s, a, b, large, epais, dessus=(0, 1, 0), teinte=1., rang=None, biseau=.006, jeu=.004, mat='bois'):
        """Une planche de a à b. « dessus » : vers où regarde sa grande face. Chaque planche prend une vraie planche de la photo."""
        r = s.r; a, b = np.asarray(a, float), np.asarray(b, float); x = b - a; lg = np.linalg.norm(x); x /= lg; y = np.asarray(dessus, float); y = y - x * (y @ x); y /= np.linalg.norm(y); z = np.cross(x, y)
        tord = r.normal(0, jeu, 4); h = np.array([lg / 2, epais / 2, large / 2]); c = (a + b) / 2; e = min(biseau, epais * .3, large * .3); B = np.stack([x, y, z]); t = teinte * r.uniform(.80, 1.10); u0 = r.random(); k = r.integers(len(RANGS)) if rang is None else rang; v0, v1 = RANGS[k][0] / 1000, RANGS[k][1] / 1000
        if r.random() < .5: v0, v1 = v1, v0
        P, N, U, C, I = [], [], [], [], []
        def carre(q, n, uv, co=1.):
            i = len(P); q = [np.asarray(w, float) for w in q]; s_ = np.cross(q[1] - q[0], q[2] - q[0]) @ n > 0; P.extend(q); N.extend([n] * len(q)); U.extend(uv); C.extend([co] * len(q)); f = [(0, 1, 2), (0, 2, 3)] if len(q) == 4 else [(0, 1, 2)]; I.extend([[i + w for w in (g if s_ else g[::-1])] for g in f])
        def uv(p, f):
            if f == 0: return ((p[2] + p[0]) * .3 + u0, v0 + (v1 - v0) * (.5 + p[1] / max(large, epais) * .9))
            w = p[2] / large if f == 1 else p[1] / max(large, epais); return (p[0] / TUILE + u0 + (0 if f == 1 else .37), v0 + (v1 - v0) * np.clip(.5 + w * .94, .02, .98))
        for f in range(3):
            g1, g2 = [(1, 2), (0, 2), (0, 1)][f]
            for sg in (-1, 1):
                n = np.zeros(3); n[f] = sg; q = []
                for i1, i2 in ((-1, -1), (1, -1), (1, 1), (-1, 1)): p = np.zeros(3); p[f] = sg * h[f]; p[g1] = i1 * (h[g1] - e); p[g2] = i2 * (h[g2] - e); q.append(p)
                carre(q, n, [uv(p, f) for p in q], .62 if f == 0 else 1.)
        for f in range(3):                                       # arêtes adoucies
            g1, g2 = [(1, 2), (0, 2), (0, 1)][f]
            for s1 in (-1, 1):
                for s2 in (-1, 1):
                    n = np.zeros(3); n[g1], n[g2] = s1, s2; q = []
                    for w, k1, k2 in ((-1, 0, 1), (1, 0, 1), (1, 1, 0), (-1, 1, 0)): p = np.zeros(3); p[f] = w * (h[f] - e); p[g1] = s1 * (h[g1] - e * k1); p[g2] = s2 * (h[g2] - e * k2); q.append(p)
                    carre(q, n / np.sqrt(2), [uv(p, 1 if f != 1 else 2) for p in q], 1.12)
        P = np.array(P); f = P[:, 0] / lg; P[:, 1] += tord[0] * f * 2 + tord[1] * (1 - 4 * f * f); P[:, 2] += tord[2] * f * 2; co = np.array(C) * t; return s.ajoute(mat, P @ B + c, np.array(N) @ B, U, I, np.c_[co, co, co, np.ones(len(co))])
    def rondin(s, a, b, r0, r1=None, cotes=12, bouts=4, mat='ecorce', tordu=.04, teinte=1., coupe=True, tuile=.8):
        r = s.r; a, b = np.asarray(a, float), np.asarray(b, float); r1 = r0 if r1 is None else r1; x = b - a; lg = np.linalg.norm(x); x /= lg; u = np.cross(x, [0, 0, 1] if abs(x[2]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); v = np.cross(x, u); ph = r.uniform(0, 6.28, 6); u0, tt = r.random(2)
        t = np.linspace(0, 1, bouts + 1); an = np.linspace(0, 2 * np.pi, cotes + 1); T, A = np.meshgrid(t, an, indexing='ij'); ra = (r0 + (r1 - r0) * T) * (1 + .07 * np.sin(A * 2 + ph[0] + T * 3) + .05 * np.sin(A * 3 + ph[1] - T * 5) + .03 * np.sin(A * 5 + ph[2]))
        ax = a + x * lg * T[..., None] + (u * np.sin(T * 5 + ph[3])[..., None] + v * np.sin(T * 4 + ph[4])[..., None]) * tordu * r0 * 2; d = u * np.cos(A)[..., None] + v * np.sin(A)[..., None]; P = (ax + d * ra[..., None]).reshape(-1, 3)
        uv = np.stack([A / 6.283 * max(1, round(6.283 * r0 / tuile * 1.5)) * .5 + u0, T * lg / tuile + tt], -1).reshape(-1, 2); i = np.arange((bouts) * (cotes + 1)).reshape(bouts, cotes + 1)[:, :-1].ravel(); I = np.c_[i, i + 1, i + cotes + 2, i, i + cotes + 2, i + cotes + 1]; te = teinte * r.uniform(.85, 1.1); s.ajoute(mat, P, d.reshape(-1, 3), uv, I, (te, te, te, 1))
        if coupe:
            for e, sg in ((0, -1), (bouts, 1)):
                bord = P.reshape(bouts + 1, cotes + 1, 3)[e]; c = bord[:-1].mean(0); q = np.vstack([c, bord]); w = np.r_[[[.5, .28]], np.c_[.5 + np.cos(an) * .05, .28 + np.sin(an) * .05]]; j = np.arange(1, cotes + 1); I = np.c_[np.zeros(cotes, int), j, j + 1] if sg > 0 else np.c_[np.zeros(cotes, int), j + 1, j]; s.ajoute('bois', q, np.tile(x * sg, (len(q), 1)), w, I, (.8, .74, .64, 1))
        return s
    def tube(s, pts, r, cotes=6, mat='corde', teinte=(1, 1, 1, 1), tuile=.05, ferme=False):
        """Un tuyau qui suit des points (cordes, tiges). r : un nombre, ou un rayon par point."""
        p = np.asarray(pts, float); n = len(p); r = np.broadcast_to(r, n); d = np.gradient(p, axis=0) if not ferme else np.roll(p, -1, 0) - np.roll(p, 1, 0); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); h = np.array([.13, .97, .2]); u = np.cross(d, h); u /= np.maximum(np.linalg.norm(u, axis=1, keepdims=True), 1e-9); v = np.cross(d, u)
        an = np.linspace(0, 2 * np.pi, cotes + 1); q = u[:, None] * np.cos(an)[None, :, None] + v[:, None] * np.sin(an)[None, :, None]; P = p[:, None] + q * r[:, None, None]; lg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))] / tuile; uv = np.stack(np.broadcast_arrays(an[None] / 6.283, lg[:, None]), -1)
        i = np.arange((n - 1) * (cotes + 1)).reshape(n - 1, -1)[:, :-1].ravel(); return s.ajoute(mat, P.reshape(-1, 3), q.reshape(-1, 3), uv.reshape(-1, 2), np.c_[i, i + 1, i + cotes + 2, i, i + cotes + 2, i + cotes + 1], teinte)
    def eclat(s, points, mat='pierre', teinte=1., tuile=.16):
        """Une pierre taillée : l'enveloppe de quelques points, à facettes franches."""
        p = np.asarray(points, float); h = ConvexHull(p, qhull_options='QJ'); c = p.mean(0); tri = p[h.simplices]; n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); faux = ((tri.mean(1) - c) * n).sum(1) < 0; tri[faux] = tri[faux][:, ::-1]; n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); ax = np.abs(n).argmax(1)
        uv = np.stack([np.where(ax == 0, 1, 0), np.where(ax == 2, 1, 2)], 1); u = np.take_along_axis(tri, uv[:, None, :].repeat(3, 1), 2) / tuile; k = teinte * s.r.uniform(.72, 1.22, len(tri)); return s.facettes(mat, tri, u, np.c_[k, k, k * .98, np.ones(len(k))])


# ---------------------------------------------------------------- lire un modèle scanné
def scan(dossier, taille=None, mat=None, garde=None):
    """Un modèle Poly Haven (gltf) en une Forme, posé par terre et centré. taille : sa plus grande dimension en mètres."""
    g = glob.glob(R + dossier + '/1k/*.gltf')[0]; d = json.load(open(g)); b = open(os.path.dirname(g) + '/' + d['buffers'][0]['uri'], 'rb').read(); T = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}; K = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}; f = Forme()
    def acc(i): a = d['accessors'][i]; v = d['bufferViews'][a['bufferView']]; k = K[a['type']]; return np.frombuffer(b, T[a['componentType']], a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k)
    def rot(q): x, y, z, w = q; return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    def noeud(i, M, t):
        n = d['nodes'][i]; A = M @ rot(n.get('rotation', [0, 0, 0, 1])) @ np.diag(n.get('scale', [1, 1, 1])); w = t + M @ np.array(n.get('translation', [0, 0, 0]), float)
        if 'mesh' in n and (garde is None or garde(n.get('name', ''))):
            for p in d['meshes'][n['mesh']]['primitives']: a = p['attributes']; f.ajoute(mat, acc(a['POSITION']) @ A.T + w, acc(a['NORMAL']) @ np.linalg.inv(A), acc(a['TEXCOORD_0']), acc(p['indices']).ravel())
        for c in n.get('children', []): noeud(c, A, w)
    for i in d['scenes'][d.get('scene', 0)]['nodes']: noeud(i, np.eye(3), np.zeros(3))
    return recentre(f, taille), os.path.dirname(g) + '/textures/'


def recentre(f, taille):
    lo, hi = f.bornes(); k = taille / (hi - lo).max() if taille else 1.; return Forme().pose(f, np.eye(3) * k, -np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) * k)


def scan_obj(dossier, taille, mat):
    g = glob.glob(R + dossier + '/*.obj')[0]; V, T, N, F = [], [], [], []
    for l in open(g):
        a = l.split()
        if not a: continue
        if a[0] == 'v': V.append([float(x) for x in a[1:4]])
        elif a[0] == 'vt': T.append([float(a[1]), 1 - float(a[2])])
        elif a[0] == 'vn': N.append([float(x) for x in a[1:4]])
        elif a[0] == 'f':
            q = [[int(y) - 1 for y in x.split('/')] for x in a[1:]]
            for i in range(1, len(q) - 1): F += [q[0], q[i], q[i + 1]]
    F = np.array(F); u, inv = np.unique(F, axis=0, return_inverse=True); f = Forme(); f.ajoute(mat, np.array(V)[u[:, 0]], np.array(N)[u[:, 2]], np.array(T)[u[:, 1]], inv.ravel()); return recentre(f, taille)


def allege(f, faces, uv=True):
    """Moins de triangles, même silhouette (une seule matière). uv=False : la photo sera projetée par faces."""
    import pymeshlab as ml
    mat, l = next(iter(f.m.items())); p, u, i = np.vstack(l[0]), np.vstack(l[2]), np.concatenate(l[4]).reshape(-1, 3)
    if not uv: _, a, b = np.unique(p.round(6), axis=0, return_index=True, return_inverse=True); p, u, i = p[a], u[a], b.ravel()[i]; i = i[(i[:, 0] != i[:, 1]) & (i[:, 1] != i[:, 2]) & (i[:, 0] != i[:, 2])]
    ms = ml.MeshSet(); ms.add_mesh(ml.Mesh(p.astype(float), i.astype(np.int32), v_tex_coords_matrix=u.astype(float)))
    if uv: ms.compute_texcoord_transfer_vertex_to_wedge(); ms.meshing_decimation_quadric_edge_collapse_with_texture(targetfacenum=faces); m = ms.current_mesh(); i = m.face_matrix(); q = m.vertex_matrix(); n = normales(q, i); g = Forme(); return g.ajoute(mat, q[i.ravel()], n[i.ravel()], m.wedge_tex_coord_matrix(), np.arange(i.size))
    ms.meshing_decimation_quadric_edge_collapse(targetfacenum=faces); m = ms.current_mesh(); i = m.face_matrix(); q = m.vertex_matrix(); n = normales(q, i); t = q[i]; k = np.abs(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])).argmax(1); ax = np.stack([np.where(k == 0, 1, 0), np.where(k == 2, 1, 2)], 1); return Forme().ajoute(mat, t.reshape(-1, 3), n[i.ravel()], (np.take_along_axis(t, ax[:, None, :].repeat(3, 1), 2) * 1.1).reshape(-1, 2), np.arange(i.size))


def normales(q, i):
    t = q[i]; n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); r = np.zeros_like(q)
    for k in range(3): np.add.at(r, i[:, k], n)
    return r


def rot(axe, deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a); return {'x': np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), 'y': np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), 'z': np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[axe]


# ---------------------------------------------------------------- les images
def image(im, n, nom, q=90): im.convert('RGB').resize((n, n), Image.LANCZOS).save(D + nom + '.webp', quality=q, method=5)


def paire(diff, nor, rough, n, nom, arm=False):
    """couleur, puis relief : pente x, pente y, rugosité."""
    image(Image.open(diff), n, nom + '_couleur'); a = np.asarray(Image.open(nor).convert('RGB').resize((n, n), Image.LANCZOS)); r = np.asarray(Image.open(rough).convert('RGB').resize((n, n), Image.LANCZOS))[..., 1 if arm else 0]; Image.fromarray(np.dstack([a[..., :2], r])).save(D + nom + '_relief.webp', quality=92, method=5)


def corrige(nom, gain, sature=1.):
    im = np.asarray(Image.open(D + nom + '_couleur.webp').convert('RGB')).astype(float); g = (im @ [.3, .59, .11])[..., None]; Image.fromarray(np.uint8(np.clip((g + (im - g) * sature) * np.array(gain), 0, 255))).save(D + nom + '_couleur.webp', quality=90, method=5)


def images():
    W = R + 'polyhaven-textures-wood/'; b = W + 'brown_planks_09/2k/brown_planks_09_'; paire(b + 'diff_2k.jpg', b + 'nor_gl_2k.jpg', b + 'rough_2k.jpg', 2048, 'bois'); b = W + 'bark_brown_02/1k/bark_brown_02_'; paire(b + 'diff_1k.jpg', b + 'nor_gl_1k.jpg', b + 'rough_1k.jpg', 1024, 'ecorce')
    b = R + 'polyhaven-textures-ground-and-terrain-2/farm_soil/1k/farm_soil_'; paire(b + 'diff_1k.jpg', b + 'nor_gl_1k.jpg', b + 'rough_1k.jpg', 1024, 'terre'); corrige('terre', (.62, .60, .58), .55); corrige('bois', (.70, .635, .56), .92)
    b = R + 'polyhaven-textures-stone-3/rock_08/1k/rock_08_'; paire(b + 'diff_1k.jpg', b + 'nor_gl_1k.jpg', b + 'rough_1k.jpg', 1024, 'pierre'); im = np.asarray(Image.open(D + 'pierre_couleur.webp').convert('RGB')).astype(float); g = im @ [.3, .59, .11]; g = 118 + (g - g.mean()) * 1.25; Image.fromarray(np.uint8(np.clip(np.dstack([g * 1.03, g, g * .95]) * .75 + im * (118 / im.mean()) * .25, 0, 255))).save(D + 'pierre_couleur.webp', quality=90)
    for nom, d, n in (('seau', 'polyhaven-models-containers-and-storage/wooden_bucket_01', 1024), ('coffre', 'polyhaven-models-containers-and-storage/wooden_crate_01', 1024), ('patate', 'polyhaven-models-food-and-kitchen/sweet_potato', 512), ('bol', 'polyhaven-models-food-and-kitchen/wooden_bowl_02', 512), ('banane', 'polyhaven-models-food-and-kitchen/bananas', 512)):
        t = R + d + '/1k/textures/'; paire(glob.glob(t + '*_diff_*')[0], glob.glob(t + '*_nor_gl_*')[0], glob.glob(t + '*_arm_*')[0], n, nom, True)
    b = R + 'ambientcg-models/3DBread009/LQ-1K-JPG/3DBread009_LQ-1K-JPG_'; image(Image.open(b + 'Color.jpg'), 512, 'pain_couleur'); a = np.asarray(Image.open(b + 'NormalGL.jpg').convert('RGB').resize((512, 512))); Image.fromarray(np.dstack([a[..., :2], np.full((512, 512), 200, np.uint8)])).save(D + 'pain_relief.webp', quality=92)
    images_du_fer(); images_de_pierre()
    # corde et paille : des centaines de brins tirés un par un
    r = np.random.default_rng(3); n = 512
    def brins(combien, fin, couleurs, biais):
        h = np.zeros((n, n), np.float32); c = np.zeros((n, n, 3), np.float32) + np.array(couleurs[0]) * .25; y = np.arange(n)
        for i in range(combien):
            x0 = r.uniform(0, n); a = r.normal(0, biais); w = r.uniform(*fin); o = r.uniform(0, 6.28); xs = x0 + a * (y - n / 2) + np.sin(y / n * 6.283 + o) * biais * 40; co = np.array(couleurs[r.integers(len(couleurs))]) * r.uniform(.62, 1.25); z = i / combien; y0 = r.integers(n); lg = int(r.uniform(.35, .95) * n)
            for k in np.arange(-int(w + 1), int(w + 2)):
                f = np.clip(1 - (k / w) ** 2, 0, 1) ** .5; m = np.zeros(n, bool); m[(np.arange(lg) + y0) % n] = True; X = (np.round(xs) + k).astype(int) % n; v = z + f * .10; ok = m & (v > h[y, X]) if f > 0 else m & False; h[y[ok], X[ok]] = v; c[y[ok], X[ok]] = co * (.45 + .6 * f)
        gx = np.roll(h, 1, 1) - np.roll(h, -1, 1); gy = np.roll(h, -1, 0) - np.roll(h, 1, 0); return Image.fromarray(np.uint8(np.clip(c, 0, 1) ** (1 / 2.2) * 255)), Image.fromarray(np.uint8(np.dstack([np.clip(.5 + gx * 2.2, 0, 1), np.clip(.5 + gy * 2.2, 0, 1), np.full((n, n), .82)]) * 255))
    for nom, a in (('paille', (1500, (1.6, 4.2), [(.50, .36, .13), (.42, .29, .10), (.58, .44, .19), (.33, .24, .09)], .10)), ('corde', (700, (3., 7.), [(.36, .27, .14), (.30, .22, .11), (.43, .33, .18)], .38))): co, re = brins(*a); co.save(D + nom + '_couleur.webp', quality=90); re.save(D + nom + '_relief.webp', quality=92)


def images_du_fer():
    """Le fer forgé (sombre, martelé, un peu de rouille), et le papier jauni d'un carnet, couvert d'une petite écriture."""
    from scipy.ndimage import gaussian_filter
    r = np.random.default_rng(8); n = 512; b = lambda s: (lambda x: (x - x.mean()) / x.std())(gaussian_filter(r.normal(size=(n, n)), s, mode='wrap')); grand, moyen, fin = b(34), b(9), b(1.2); ray = gaussian_filter(r.normal(size=(n, n)), (.6, 14), mode='wrap'); ray /= ray.std(); h = moyen * .9 + grand * .4 + fin * .10 + ray * .10
    rouille = np.clip((grand * .6 + moyen * .5 + fin * .25 - 1.05) * 1.6, 0, 1)[..., None]; g = (.205 + .020 * moyen + .012 * fin + .022 * ray)[..., None]; c = g * np.array([1., .985, .965]) * (1 - rouille) + np.array([.30, .135, .055]) * (1 + .20 * fin[..., None]) * rouille
    Image.fromarray(np.uint8(np.clip(c, 0, 1) ** (1 / 1.55) * 255)).save(D + 'fer_couleur.webp', quality=90); gx = np.roll(h, 1, 1) - np.roll(h, -1, 1); gy = np.roll(h, -1, 0) - np.roll(h, 1, 0); Image.fromarray(np.uint8(np.dstack([np.clip(.5 + gx * .55, 0, 1), np.clip(.5 + gy * .55, 0, 1), np.clip(.46 + .05 * moyen + .30 * rouille[..., 0], 0, 1)]) * 255)).save(D + 'fer_relief.webp', quality=92)
    c2 = (.50 + .035 * moyen + .020 * fin + .045 * ray)[..., None] * np.array([.97, .985, 1.]); Image.fromarray(np.uint8(np.clip(c2, 0, 1) ** (1 / 1.55) * 255)).save(D + 'acier_couleur.webp', quality=90); Image.open(D + 'fer_relief.webp').save(D + 'acier_relief.webp', quality=92)
    p = np.ones((n, n, 3)) * np.array([.80, .70, .50]) * (1 + .035 * grand + .02 * moyen + .015 * fin)[..., None]
    for y in range(26, n - 20, 21):
        x = 24
        while x < n - 40:
            w = min(r.integers(14, 62), n - 12 - x); t = np.arange(w); yy = (y + 3.2 * np.sin(t * .9 + r.uniform(0, 6)) + 1.5 * np.sin(t * 2.1)).astype(int); p[yy, x + t] *= .35; p[yy + 1, x + t] *= .55; x += w + r.integers(6, 13)
    Image.fromarray(np.uint8(np.clip(p, 0, 1) * 255)).save(D + 'papier_couleur.webp', quality=90); Image.fromarray(np.uint8(np.dstack([np.clip(.5 + (np.roll(moyen, 1, 1) - np.roll(moyen, -1, 1)) * .1, 0, 1), np.full((n, n), .5), np.full((n, n), .9)]) * 255)).save(D + 'papier_relief.webp', quality=92)


def images_de_pierre():
    for nom, d, n, g, sa in (('moellon', 'polyhaven-textures-stone-4/stone_wall_04', 1024, (.74, .705, .665), .8), ('dalle', 'polyhaven-textures-stone-2/large_grey_tiles', 1024, (.70, .68, .65), .85), ('ardoise', 'polyhaven-textures-stone-4/roof_slates_03', 1024, (.62, .645, .69), .9)):
        b = R + d + '/2k/' + d.split('/')[1] + '_'; paire(b + 'diff_2k.jpg', b + 'nor_gl_2k.jpg', b + 'rough_2k.jpg', n, nom); corrige(nom, g, sa)
    for nom, d, n in (('hache_fer', 'wooden_axe_03', 1024), ('pioche_fer', 'picke_dirty_01', 1024), ('arrosoir', 'watering_can_metal_01', 512)): t = R + 'polyhaven-models-tools-and-equipment/' + d + '/1k/textures/'; paire(glob.glob(t + '*_diff_*')[0], glob.glob(t + '*_nor_gl_*')[0], glob.glob(t + '*_arm_*')[0], n, nom, True)
    image_du_filon()


def image_du_filon():
    """La même pierre, tachée de rouille brune et traversée de veines de métal gris. Pas d'orange vif : ça ressemblait à de la lave."""
    from scipy.ndimage import gaussian_filter
    r = np.random.default_rng(5); n = 512; b = lambda s: (lambda x: (x - x.mean()) / x.std())(gaussian_filter(r.normal(size=(n, n)), s, mode='wrap')); c = np.asarray(Image.open(D + 'pierre_couleur.webp').convert('RGB').resize((n, n))).astype(float) / 255 * .80
    e = b(22); v = np.exp(-(e / .30) ** 2) * (b(12) > -.6); v2 = np.exp(-(b(14) / .13) ** 2) * (b(30) > .1); tache = np.clip(np.exp(-(e / .95) ** 2) * (.62 + .30 * b(9)), 0, .85)[..., None]; c = c * (1 - tache) + c * np.array([1.28, .86, .60]) * tache
    t = np.clip((v + v2 * .7) * (.80 + .16 * b(1.4)), 0, .92)[..., None]; c = c * (1 - t) + np.array([.37, .215, .135]) * (1 + .16 * b(1.8)[..., None]) * t
    m = np.clip(gaussian_filter((v * (b(3.) > .55) + v2 * (b(3.) > .8)).astype(float), .7) * 1.25, 0, 1)[..., None]; c = c * (1 - m) + np.array([.66, .65, .64]) * (1 + .10 * b(1.1)[..., None]) * m; Image.fromarray(np.uint8(np.clip(c, 0, 1) * 255)).save(D + 'filon_couleur.webp', quality=90)
    a = np.asarray(Image.open(D + 'pierre_relief.webp').convert('RGB').resize((n, n))).copy(); a[..., 2] = np.uint8(np.clip(a[..., 2] * (1 - .62 * m[..., 0]), 0, 255)); Image.fromarray(a).save(D + 'filon_relief.webp', quality=92)


# ---------------------------------------------------------------- les outils
BAS_DU_MANCHE = -.215        # la main gauche est à -.145, la droite glisse entre -.045 et .13 (voir personnage/maniement.gd)


def manche(f, bas=-.13, haut=.40, r=.0145): f.rondin((0, bas, 0), (0, haut, 0), r * 1.06, r * .94, 14, 9, 'ecorce', .03, 1.05, True, .22)


def ficelle(f, y0, y1, rx, rz, tours, z=0., r=.0032):
    t = np.linspace(0, 1, tours * 14); a = t * tours * 6.283; f.tube(np.c_[np.cos(a) * rx, y0 + (y1 - y0) * t + .002 * np.sin(a * 3), z + np.sin(a) * rz], r, 6, 'corde', (1, 1, 1, 1), .03)


def croise(f, y, rx, rz, haut, z=0., r=.0032):
    for sg in (-1, 1):
        for k in range(3): a = np.linspace(0, 6.283, 26); f.tube(np.c_[np.cos(a) * (rx + k * .0012), y + sg * np.sin(a) * haut + (k - 1) * .0065, z + np.sin(a) * rz], r, 6, 'corde', (1, 1, 1, 1), .03)


def hache():
    f = Forme(15); r = f.r; manche(f, BAS_DU_MANCHE); P = []
    for _ in range(95):                                     # une lame de pierre : épaisse au manche, mince au tranchant
        t = r.random(); a = r.uniform(0, 6.283); z = .052 - t * .190; e = .024 * (1 - t) ** .75 + .0012; h = .036 + .024 * t ** 1.4; P.append([np.cos(a) * e * r.uniform(.86, 1.05), .335 + np.sin(a) * h * r.uniform(.90, 1.04) - .010 * t, z + r.normal(0, .003)])
    f.eclat(P, 'pierre', 1.); croise(f, .335, .027, .034, .030); ficelle(f, .268, .296, .0170, .0170, 5); ficelle(f, .374, .392, .0165, .0165, 3); ficelle(f, -.192, -.092, .0163, .0163, 12, 0, .0026); return f


def pioche():
    f = Forme(12); r = f.r; manche(f, BAS_DU_MANCHE, .41); P = []
    for sg in (-1, 1):
        Q = []
        for _ in range(60): t = r.random() ** .8; a = r.uniform(0, 6.283); e = .0215 * (1 - t) ** .62 + .0022; Q.append([np.cos(a) * e * r.uniform(.88, 1.05), .350 + np.sin(a) * e * 1.15 - .050 * t ** 1.8, sg * (-.012 + t * (.205 if sg < 0 else .165))])
        f.eclat(Q, 'pierre', 1.)
    croise(f, .350, .026, .032, .028); ficelle(f, .290, .316, .0172, .0172, 5); ficelle(f, .384, .402, .0165, .0165, 3); ficelle(f, -.192, -.092, .0163, .0163, 12, 0, .0026); return f


def faucille():
    f = Forme(13); r = f.r; f.rondin((0, -.10, 0), (0, .12, 0), .0155, .0145, 14, 5, 'ecorce', .03, 1.05, True, .22)
    p = np.array([[0, .115 + .245 * np.sin(t * 1.62) ** 1.0, -.012 - .215 * (1 - np.cos(t * 1.95)) / 1.3] for t in np.linspace(0, 1, 22)]); f.tube(p, np.linspace(.0140, .0062, 22), 10, 'ecorce', (1.05, 1.05, 1.05, 1), .22)
    d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); n = np.c_[np.zeros(22), -d[:, 2], d[:, 1]]; vers = np.array([0, .20, -.16]) - p; n *= np.where((vers * n).sum(1, keepdims=True) >= 0, 1, -1)
    for k in range(5, 20, 2):
        q = p[k]; Q = [q + d[k] * r.uniform(-.017, .017) + n[k] * (.004 + u * .026) + np.array([r.uniform(-1, 1) * .0052 * (1 - u) ** .7, 0, 0]) for u in r.random(18)]; f.eclat(Q, 'pierre', .8, .09)
    ficelle(f, .096, .128, .0175, .0175, 6); ficelle(f, -.05, .045, .0170, .0170, 11, 0, .0026); return f


def flambeau():
    """La torche qu'on tient : un bâton, de la fibre enroulée au bout, noircie par le feu. La flamme est à y = .40."""
    f = Forme(17); f.rondin((0, -.15, 0), (.004, .36, 0), .0150, .0165, 12, 8, 'ecorce', .05, 1., True, .22); ficelle(f, -.05, .045, .0175, .0175, 11, 0, .0026)
    for k, (y0, y1, r, t, w) in enumerate(((.270, .372, .0245, 9, .0062), (.282, .362, .0300, 7, .0068), (.296, .350, .0345, 5, .0070))):
        a = np.linspace(0, 1, t * 16); an = a * t * 6.283 + k; f.tube(np.c_[np.cos(an) * r + .003, y0 + (y1 - y0) * a + .003 * np.sin(an * 2.3), np.sin(an) * r], w, 6, 'corde', (.42 - .10 * k, .34 - .09 * k, .28 - .08 * k, 1), .035)
    return f


def seau():
    f, _ = scan('polyhaven-models-containers-and-storage/wooden_bucket_01', .40, 'seau'); lo, hi = f.bornes(); f = Forme().pose(f, np.eye(3), (0, -hi[1], 0)); return f


# ---------------------------------------------------------------- la maison
def poutre(f, a, b, c=.14, e=None, dessus=(0, 1, 0), t=.80): f.planche(a, b, c, e or c, dessus, t, None, .010, .002)


def rangee(f, x0, x1, y0, y1, z, e=.038, t=1., trous=()):
    """Un pan de planches horizontales entre deux hauteurs. trous : (x0, x1, y0, y1) à laisser vides."""
    n = max(1, round((y1 - y0) / .235)); h = (y1 - y0) / n
    for i in range(n):
        ya, yb = y0 + i * h, y0 + (i + 1) * h; bouts = [(x0, x1)]
        for tx0, tx1, ty0, ty1 in trous:
            if ya < ty1 - .02 and yb > ty0 + .02: bouts = [q for a, b in bouts for q in ((a, min(b, tx0)), (max(a, tx1), b)) if q[1] - q[0] > .03]
        for a, b in bouts:
            j = f.r.uniform(-.004, .004); f.planche((a, (ya + yb) / 2, z + j), (b, (ya + yb) / 2, z + j), h - .006, e, (0, 0, 1), t)


def plateau(f, n=13, y=0., e=.045, t=1., x0=-L / 2, x1=L / 2, z0=-L / 2, z1=L / 2):
    w = (z1 - z0) / n; r = f.r
    for i in range(n):
        z = z0 + (i + .5) * w; c = x0 + (x1 - x0) * r.uniform(.3, .7) if r.random() < .6 else None; d = r.uniform(-.003, .001)
        for a, b in ([(x0, x1)] if c is None else [(x0, c - .002), (c + .002, x1)]): f.planche((a + .004, y - e / 2 + d, z), (b - .004, y - e / 2 + d, z), w - .007, e, (0, 1, 0), t)


def fondation():
    f = Forme(21); plateau(f)
    for z in (-1.40, 0, 1.40): poutre(f, (-1.5, -.135, z), (1.5, -.135, z), .15, .17)
    for x in (-1.41, 1.41): poutre(f, (x, -.125, -1.5), (x, -.125, 1.5), .15, .16)
    for x in (-1.32, 1.32):
        for z in (-1.32, 1.32): f.rondin((x, -3.4, z), (x, -.05, z), .125, .105, 12, 6, 'ecorce', .10, .95, False)
    f.rondin((0, -3.4, 0), (0, -.10, 0), .115, .10, 10, 5, 'ecorce', .10, .9, False)
    for sg in (-1, 1):
        for y in (-.32, -.52): f.planche((-1.49, y, sg * 1.455), (1.49, y, sg * 1.455), .185, .032, (0, 0, 1), .86); f.planche((sg * 1.455, y, -1.44), (sg * 1.455, y, 1.44), .185, .032, (1, 0, 0), .86)
    return f


def cadre(f, trous=(), haut=H):
    for x in (-1.425, 1.425): poutre(f, (x, 0, -.012), (x, haut, -.012), .13, .15, (0, 0, 1), .74)
    poutre(f, (-1.36, .055, -.03), (1.36, .055, -.03), .11, .10, (0, 0, 1), .74); poutre(f, (-1.36, haut - .055, -.03), (1.36, haut - .055, -.03), .11, .10, (0, 0, 1), .74)


def mur():
    f = Forme(22); rangee(f, -1.5, 1.5, 0, H, .055); cadre(f); poutre(f, (0, .11, -.03), (0, H - .11, -.03), .10, .09, (0, 0, 1), .74); poutre(f, (-1.36, 1.5, -.035), (-.05, 1.5, -.035), .09, .07, (0, 0, 1), .72); poutre(f, (.05, 1.5, -.035), (1.36, 1.5, -.035), .09, .07, (0, 0, 1), .72); return f


def mur_porte():
    f = Forme(23); rangee(f, -1.5, 1.5, 0, H, .055, trous=[(-.60, .60, -1, 2.25)])
    for x in (-1.425, 1.425): poutre(f, (x, 0, -.012), (x, H, -.012), .13, .15, (0, 0, 1), .74)
    for x in (-.655, .655): poutre(f, (x, 0, .010), (x, 2.36, .010), .12, .17, (0, 0, 1), .70)
    poutre(f, (-.72, 2.305, .012), (.72, 2.305, .012), .12, .18, (0, 0, 1), .70); poutre(f, (-1.36, H - .055, -.03), (1.36, H - .055, -.03), .11, .10, (0, 0, 1), .74)
    for sg in (-1, 1): poutre(f, (sg * 1.36, .055, -.03), (sg * .72, .055, -.03), .11, .10, (0, 0, 1), .74)
    return f


def mur_fenetre():
    f = Forme(24); rangee(f, -1.5, 1.5, 0, H, .055, trous=[(-.55, .55, 1.17, 2.12)]); cadre(f)
    for x in (-.60, .60): poutre(f, (x, .11, .006), (x, H - .11, .006), .10, .155, (0, 0, 1), .70)
    for y in (1.13, 2.16): poutre(f, (-.66, y, .012), (.66, y, .012), .10, .19, (0, 0, 1), .70)
    poutre(f, (0, 1.18, 0), (0, 2.11, 0), .045, .045, (0, 0, 1), .66); poutre(f, (-.55, 1.645, 0), (.55, 1.645, 0), .045, .045, (0, 0, 1), .66)
    for sg in (-1, 1):                                     # les volets, ouverts contre le mur
        for k in range(4): x = sg * (.70 + .125 * k); f.planche((x, 1.19, .100), (x, 2.10, .100), .118, .024, (0, 0, 1), .84)
        for y in (1.38, 1.92): f.planche((sg * .645, y, .124), (sg * 1.13, y, .124), .085, .022, (0, 0, 1), .70)
    return f


def porte():
    """Origine : sur les gonds, en bas. La porte part vers +x."""
    f = Forme(25)
    for k in range(6): x = .098 + .182 * k; f.planche((x, .015, 0), (x, 2.235, 0), .176, .038, (0, 0, 1), .92)
    for sg in (-1, 1):
        for y in (.38, 1.86): f.planche((.02, y, sg * .034), (1.09, y, sg * .034), .135, .030, (0, 0, sg), .74)
        f.planche((.10, .47, sg * .034), (1.01, 1.77, sg * .034), .12, .026, (0, 0, sg), .74); a = np.linspace(0, 6.283, 20); f.tube(np.c_[.985 + np.cos(a) * .012, 1.10 + np.sin(a) * .065, sg * (.060 + .012 * np.cos(a * 2))], .0085, 7, 'corde', (.8, .8, .8, 1), .04)
    return f


def plancher():
    f = Forme(26); plateau(f)
    for x in (-1.38, -.46, .46, 1.38): poutre(f, (x, -.13, -1.5), (x, -.13, 1.5), .11, .165)
    return f


PENTE = 2.0                                            # un toit monte de 2 m sur 3


def toit():
    f = Forme(27); r = f.r; d = np.array([0, PENTE, -L]) / np.hypot(PENTE, L); n = np.array([0, L, PENTE]) / np.hypot(PENTE, L); a = np.array([0, 0, L / 2]) - d * .42; lg = np.hypot(PENTE, L) + .42
    for x in (-1.36, -.45, .45, 1.36): p = np.array([x, 0, 0]) + n * .02; poutre(f, a + p + d * .04, a + p + d * lg, .10, .13, n, .72)
    for k in range(9): c = a + d * (.15 + k * (lg - .2) / 8) + n * .10; poutre(f, c - np.array([1.5, 0, 0]), c + np.array([1.5, 0, 0]), .07, .035, n, .72)
    rangs = 11; pas = lg / rangs
    for k in range(rangs):                                 # des bardeaux : chaque rang recouvre celui du dessous
        x = -1.5
        while x < 1.5 - .02:
            w = min(r.uniform(.13, .27), 1.5 - x); w = 1.5 - x if 1.5 - x - w < .09 else w; o = r.uniform(-.03, .03) if k else r.uniform(-.05, .02); p0 = a + d * (k * pas + o) + n * (.165 + r.uniform(0, .008)); p1 = a + d * min(k * pas + pas * 1.55, lg) + n * .128; e = np.array([x + w / 2, 0, 0]); f.planche(p0 + e, p1 + e, w - .008, .022, n, r.uniform(.70, 1.02)); x += w
    return f


def pignon():
    f = Forme(28); n = 8; h = PENTE / n
    for i in range(n): x = -1.5 + (i + .45) * L / n; y = (i + .5) * h; f.planche((x, y, .055), (1.5, y, .055), h - .006, .038, (0, 0, 1), 1.)
    poutre(f, (1.425, 0, -.012), (1.425, PENTE - .06, -.012), .13, .15, (0, 0, 1), .74); poutre(f, (-1.36, .055, -.03), (1.36, .055, -.03), .11, .10, (0, 0, 1), .74); poutre(f, (-1.42, .02, -.03), (1.40, PENTE * .94, -.03), .10, .09, (0, 0, 1), .74); return f


def marches(f, n, haut, long_, large, y0, z0, limon=True):
    dy, dz = haut / n, long_ / n
    for i in range(n): y, z = y0 - (i + 1) * dy + dy, z0 + (i + .5) * dz; f.planche((-large / 2, y - .022, z), (large / 2, y - .022, z), dz + .035, .044, (0, 1, 0), .98); f.planche((-large / 2 + .03, y - dy / 2 - .02, z - dz / 2 + .015), (large / 2 - .03, y - dy / 2 - .02, z - dz / 2 + .015), dy - .03, .022, (0, 0, 1), .78)
    if limon:
        for sg in (-1, 1): d = np.array([0, -haut, long_]) / np.hypot(haut, long_); m = np.array([0, long_, haut]) / np.hypot(haut, long_); p = np.array([sg * (large / 2 + .018), y0 - .02, z0]) - m * .10; f.planche(p - d * .02, p + d * np.hypot(haut, long_), .30, .05, (sg, 0, 0), .78)


def escalier():
    """Monte de z = +1.5 (en bas, y = 0) à z = -1.5 (en haut, y = 3)."""
    f = Forme(29); g = Forme(29); marches(g, 13, H, L, 1.5, H, -1.5); f.pose(g)
    for sg in (-1, 1): poutre(f, (sg * .77, 0, -1.40), (sg * .77, H - .3, -1.40), .11, .11, (0, 0, 1), .74)
    return f


def perron():
    """Collé au bord d'une fondation (y = 0, z = 0), il descend vers +z jusque sous la terre."""
    f = Forme(30); marches(f, 10, 2.1, 2.8, 1.4, -.02, 0.02); return f


def barriere():
    f = Forme(31); r = f.r
    for x in (-1.42, 0, 1.42): f.rondin((x, -.7, 0), (x + r.normal(0, .01), 1.13 + r.uniform(-.03, .03), 0), .062, .052, 10, 5, 'ecorce', .12, 1.)
    for y in (.42, .88): f.rondin((-1.5, y + r.normal(0, .015), .055), (1.5, y + r.normal(0, .015), .055), .044, .037, 9, 7, 'ecorce', .25, 1.08)
    for x in (-1.42, 0, 1.42):
        for y in (.42, .88): a = np.linspace(0, 6.283 * 3, 40); f.tube(np.c_[x + np.cos(a) * .058, y + np.linspace(-.022, .022, 40), .028 + np.sin(a) * .080], .0055, 5, 'corde', (.9, .9, .9, 1), .04)
    return f


_galets = {}


def galet(n):
    """Un caillou rond et bosselé, de taille 1. n : finesse (2 ou 3)."""
    f = Forme(70 + len(_galets)); r = f.r; g = Forme(); boule(g, np.zeros(3), 1., (1, 1, 1), 'pierre', n); l = g.m['pierre']; v = np.vstack(l[0]); i = np.concatenate(l[4]).reshape(-1, 3); v = v / np.linalg.norm(v, axis=1, keepdims=True); q = np.ones(len(v))
    for k in range(7): d = r.normal(size=3); d /= np.linalg.norm(d); q = np.minimum(q, r.uniform(.70, .92) / np.maximum(v @ d, .05))
    for k in range(6): d = r.normal(size=3) * 2.2; q *= 1 + .035 * np.sin(v @ d + r.uniform(0, 6))
    p = v * q[:, None] * [.58, .36, .46]; p[:, 1] += .22; t = p[i]; m = normales(p, i); m /= np.linalg.norm(m, axis=1, keepdims=True); fl = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); k = np.abs(fl).argmax(1); fl /= np.linalg.norm(fl, axis=1, keepdims=True); ax = np.stack([np.where(k == 0, 1, 0), np.where(k == 2, 1, 2)], 1)
    return f.ajoute('pierre', t.reshape(-1, 3), m[i].reshape(-1, 3) + np.repeat(fl, 3, 0) * .7, (np.take_along_axis(t, ax[:, None, :].repeat(3, 1), 2) * .9).reshape(-1, 2), np.arange(i.size))



def feu():
    f = Forme(32); r = f.r; G = []
    for k in range(4): _galets[k] = 1; G.append(galet(2))
    for k in range(11): a = k / 11 * 6.283 + r.normal(0, .06); t = r.uniform(.25, .34); f.pose(G[k % 4], rot('y', r.uniform(0, 360)) @ rot('x', r.uniform(-14, 14)) * t, (np.cos(a) * .44, -.03, np.sin(a) * .44), (.92, .90, .88, 1))
    a = np.linspace(0, 6.283, 25); q = np.vstack([[0, .045, 0], np.c_[np.cos(a) * .42, .008 + np.zeros(25), np.sin(a) * .42]]); j = np.arange(1, 25); f.ajoute('terre', q, np.tile([0, 1, 0], (26, 1)), np.r_[[[.5, .5]], np.c_[.5 + np.cos(a) * .35, .5 + np.sin(a) * .35]], np.c_[np.zeros(24, int), j + 1, j], (.30, .29, .29, 1))
    for k in range(6): a = k / 6 * 6.283 + r.normal(0, .15); c, s_ = np.cos(a), np.sin(a); f.rondin((c * .34, .03, s_ * .34), (-c * .02, .30 + r.uniform(-.02, .05), -s_ * .02), .042, .034, 9, 4, 'ecorce', .2, .50)
    for k in range(3): a = r.uniform(0, 6.283); f.rondin((np.cos(a) * .30, .055, np.sin(a) * .30), (-np.cos(a) * .28, .075 + k * .03, -np.sin(a) * .28), .038, .032, 9, 4, 'ecorce', .2, .42)
    return f


def coffre(): f, _ = scan('polyhaven-models-containers-and-storage/wooden_crate_01', 1.05, 'coffre'); lo, hi = f.bornes(); return Forme().pose(f, rot('y', 90)) if hi[2] - lo[2] > hi[0] - lo[0] else f


def coussin(f, c, t, mat, bombe=.35, n=14, uv=1.6, teinte=(1, 1, 1, 1)):
    """Un gros coussin : une boîte gonflée."""
    g = np.linspace(-1, 1, n)
    for ax in range(3):
        for sg in (-1, 1):
            U, V = np.meshgrid(g, g, indexing='ij'); p = np.zeros((n, n, 3)); a, b = [(1, 2), (2, 0), (0, 1)][ax]; p[..., ax] = sg; p[..., a] = U; p[..., b] = V; q = np.sign(p) * np.abs(p) ** 1.; ray = np.linalg.norm(p, axis=-1, keepdims=True); rond = p / ray * np.maximum(np.abs(p).max(-1, keepdims=True), 1e-6); q = p * (1 - bombe) + rond * bombe * 1.12; q = q * t + f.r.normal(0, .0035, q.shape) * (np.abs(U) < .98)[..., None] * (np.abs(V) < .98)[..., None]; nn = p * (1 - bombe * 1.2) * (np.abs(p) > .999) + rond * bombe * 1.6; P = q.reshape(-1, 3)
            i = np.arange(n * (n - 1)).reshape(n - 1, n)[:, :-1].ravel(); I = np.c_[i, i + n, i + n + 1, i, i + n + 1, i + 1]; I = I if sg > 0 else I[:, ::-1]; f.ajoute(mat, P + c, nn.reshape(-1, 3) / t, np.c_[P[:, [1, 0, 0][ax]] * uv, P[:, [2, 2, 1][ax]] * uv], I, teinte)


def lit():
    f = Forme(33); r = f.r
    for x in (-.48, .48):
        for z, h in ((-1.0, .78), (1.0, .46)): f.rondin((x, 0, z), (x, h, z), .055, .048, 11, 4, 'ecorce', .08, 1.)
        f.rondin((x, .24, -1.06), (x, .24, 1.06), .043, .040, 10, 6, 'ecorce', .15, 1.)
    for z, y in ((-1.0, .24), (1.0, .24), (-1.0, .66), (1.0, .38)): f.rondin((-.55, y, z), (.55, y, z), .036, .034, 10, 4, 'ecorce', .15, 1.05)
    for k in range(8): z = -.86 + k * .245; f.planche((-.47, .265, z), (.47, .265, z), .16, .028, (0, 1, 0), .8)
    coussin(f, np.array([0, .385, .02]), np.array([.445, .115, .965]), 'paille', .30, 18, 1.5); coussin(f, np.array([0, .535, -.74]), np.array([.32, .075, .17]), 'corde', .55, 12, 2.4, (1.25, 1.2, 1.1, 1)); coussin(f, np.array([0, .475, .38]), np.array([.465, .055, .56]), 'corde', .22, 16, 2.0, (.95, .92, .85, 1))
    for k in range(150): a = np.array([r.choice([-1, 1]) * r.uniform(.40, .47), r.uniform(.30, .46), r.uniform(-.9, .95)]); f.tube([a, a + np.array([np.sign(a[0]) * r.uniform(.03, .10), r.uniform(-.09, .02), r.uniform(-.06, .06)])], .0022, 3, 'paille', (1.2, 1.2, 1.2, 1), .1)
    return f


def sol_bombe(f, cx, cz, dx, dz, y, n=28, sillons=4, haut=.045, tuile=.9, teinte=(1, 1, 1, 1)):
    X, Z = np.meshgrid(np.linspace(-dx, dx, n), np.linspace(-dz, dz, n), indexing='ij'); r = f.r; h = np.zeros((n, n))
    for _ in range(9): a = r.uniform(0, 6.283); k = r.uniform(5, 17); h += np.sin((np.cos(a) * X + np.sin(a) * Z) * k + r.uniform(0, 6.28)) * .006
    bord = np.minimum(1, np.minimum(dx - np.abs(X), dz - np.abs(Z)) / .12); h = h + haut * np.cos(X / dx * np.pi * sillons) * bord; Y = y + h; gx, gz = np.gradient(Y, X[:, 0], Z[0]); i = np.arange(n * (n - 1)).reshape(n - 1, n)[:, :-1].ravel(); f.ajoute('terre', np.stack([X + cx, Y, Z + cz], -1).reshape(-1, 3), np.stack([-gx, np.ones_like(gx), -gz], -1).reshape(-1, 3), np.stack([X, Z], -1).reshape(-1, 2) / tuile, np.c_[i, i + n + 1, i + n, i, i + 1, i + n + 1], teinte)


def parcelle():
    f = Forme(34); sol_bombe(f, 0, 0, .94, .94, .235)
    for sg in (-1, 1):
        for k, y in enumerate((-.38, -.14, .10, .245)): h = .23 if k < 3 else .09; f.planche((-1.0, y, sg * .975), (1.0, y, sg * .975), h, .045, (0, 0, sg), .95); f.planche((sg * .975, y, -.95), (sg * .975, y, .95), h, .045, (sg, 0, 0), .95)
    for x in (-1, 1):
        for z in (-1, 1): f.rondin((x * .985, -.6, z * .985), (x * .985, .36 + f.r.uniform(0, .03), z * .985), .052, .046, 10, 3, 'ecorce', .1, 1.05)
    return f


def compost():
    f = Forme(35); r = f.r
    for x in (-.55, .55):
        for z in (-.55, .55): f.rondin((x, -.4, z), (x, 1.02 + r.uniform(-.02, .04), z), .050, .045, 10, 4, 'ecorce', .1, 1.)
    for sg in (-1, 1):
        for k in range(5): y = .12 + k * .195; f.planche((-.60, y, sg * .605), (.60, y, sg * .605), .125, .026, (0, 0, sg), .92); f.planche((sg * .605, y + .02, -.58), (sg * .605, y + .02, .58), .125, .026, (sg, 0, 0), .92)
    sol_bombe(f, 0, 0, .57, .57, .72, 18, .5, .07, .6, (.62, .55, .45, 1))
    for _ in range(130): a = np.array([r.uniform(-.5, .5), .74 + r.uniform(0, .07), r.uniform(-.5, .5)]); d = r.normal(0, .06, 3); d[1] *= .35; f.tube([a, a + d], .003, 3, 'paille', (.9, .95, .7, 1), .1)
    return f


def torche():
    f = Forme(36); f.rondin((0, -.5, 0), (.01, 1.55, 0), .034, .030, 11, 7, 'ecorce', .2, 1.); ficelle(f, 1.36, 1.60, .046, .046, 13, 0, .010); ficelle(f, 1.40, 1.56, .040, .040, 9, 0, .010)
    for k in range(3): a = k / 3 * 6.283 + .4; f.rondin((np.cos(a) * .22, -.10, np.sin(a) * .22), (np.cos(a) * .02, .34, np.sin(a) * .02), .020, .016, 8, 3, 'ecorce', .15, 1.)
    return f


def tour(f, profil, mat, cotes=32, tuile=(1., 1.), teinte=(1, 1, 1, 1), M=np.eye(3), o=(0, 0, 0), creux=0., nb=16):
    """Une forme tournée autour de Y. profil : (rayon, hauteur) de bas en haut. creux : profondeur des joints entre nb douves."""
    q = np.asarray(profil, float); an = np.linspace(0, 6.283185, cotes + 1); d = np.gradient(q, axis=0); nr, ny = d[:, 1], -d[:, 0]; k = (an * nb / 6.283185) % 1; ra = 1 - creux * np.exp(-(np.minimum(k, 1 - k) / .055) ** 2)
    P = np.stack([np.cos(an)[None] * q[:, :1] * ra, np.repeat(q[:, 1:], cotes + 1, 1), np.sin(an)[None] * q[:, :1] * ra], -1).reshape(-1, 3); N = np.stack([np.cos(an)[None] * nr[:, None], np.repeat(ny[:, None], cotes + 1, 1), np.sin(an)[None] * nr[:, None]], -1).reshape(-1, 3)
    lg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; uv = np.stack(np.broadcast_arrays(lg[:, None] / tuile[0], an[None] / 6.283185 * tuile[1]), -1).reshape(-1, 2); i = np.arange((len(q) - 1) * (cotes + 1)).reshape(len(q) - 1, -1)[:, :-1].ravel(); som = np.repeat(np.where(creux > 0, 1 - .55 * np.exp(-(np.minimum(k, 1 - k) / .05) ** 2), 1.)[None], len(q), 0).reshape(-1)
    M = np.asarray(M, float); return f.ajoute(mat, P @ M.T + np.asarray(o), N @ M.T, uv, np.c_[i, i + cotes + 1, i + cotes + 2, i, i + cotes + 2, i + 1], np.c_[som * teinte[0], som * teinte[1], som * teinte[2], np.ones(len(P))])


def disque(f, r, y, mat, teinte=(1, 1, 1, 1), haut=1, cotes=32, tuile=1.):
    a = np.linspace(0, 6.283185, cotes + 1); q = np.vstack([[0, y, 0], np.c_[np.cos(a) * r, np.full(cotes + 1, y), np.sin(a) * r]]); j = np.arange(1, cotes + 1); return f.ajoute(mat, q, np.tile([0, haut, 0], (cotes + 2, 1)), q[:, [0, 2]] / tuile + .5, np.c_[np.zeros(cotes, int), j + 1, j] if haut > 0 else np.c_[np.zeros(cotes, int), j, j + 1], teinte)


def tonneau():
    """Il se remplit quand il pleut. L'eau est ajoutée par le jeu, entre y = .10 et y = .86."""
    f = Forme(80); y = np.linspace(0, .95, 13); ra = .285 + .062 * np.sin(np.pi * y / .95); tour(f, np.c_[ra, y], 'bois', 96, (TUILE, 2.6), (.80, .74, .66, 1), creux=.030)
    tour(f, np.c_[ra[::-1] - .026, y[::-1]], 'bois', 48, (TUILE, 2.6), (.42, .38, .34, 1), creux=.02); tour(f, [(ra[-1], .95), (ra[-1] - .026, .95)], 'bois', 96, (TUILE, 2.6), (.95, .86, .74, 1), creux=.02); disque(f, .28, .07, 'bois', (.35, .32, .28, 1), 1, 32, TUILE)
    for h in (.085, .285, .665, .865):
        r0 = .285 + .062 * np.sin(np.pi * h / .95); tour(f, [(r0 + .002, h - .026), (r0 + .0105, h - .024), (r0 + .0115, h), (r0 + .0105, h + .024), (r0 + .002, h + .026)], 'fer', 48, (.4, 3.), (.85, .82, .80, 1))
    return f


def table():
    f = Forme(81)
    for k in range(5): z = -.36 + k * .18; f.planche((-.80, .765, z), (.80, .765, z), .176, .042, (0, 1, 0), 1.02)
    for x in (-.62, .62):
        for z in (-.30, .30): poutre(f, (x, 0, z), (x, .745, z), .085, .085, (0, 0, 1), .80)
        poutre(f, (x, .70, -.40), (x, .70, .40), .075, .085, (0, 1, 0), .76); poutre(f, (x, .20, -.27), (x, .20, .27), .06, .06, (0, 1, 0), .76)
    poutre(f, (-.60, .20, 0), (.60, .20, 0), .06, .06, (0, 1, 0), .76); return f


def chaise():
    f = Forme(82)
    for k in range(3): z = -.145 + k * .145; f.planche((-.225, .45, z), (.225, .45, z), .142, .032, (0, 1, 0), 1.)
    for x in (-.185, .185): poutre(f, (x, 0, .18), (x, .435, .18), .052, .052, (0, 0, 1), .82); poutre(f, (x, 0, -.19), (x * 1.0, 1.02, -.245), .052, .052, (0, 0, 1), .82); poutre(f, (x, .22, -.17), (x, .22, .17), .036, .036, (0, 1, 0), .78)
    for y in (.66, .80, .94): f.planche((-.20, y, -.228 - (y - .66) * .055), (.20, y, -.228 - (y - .66) * .055), .092, .022, (0, 0, 1), .96)
    poutre(f, (-.17, .30, .18), (.17, .30, .18), .036, .036, (0, 1, 0), .78); return f


def etagere():
    """Contre un mur : le dos est à z = -.19."""
    f = Forme(83)
    for x in (-.60, .60): f.planche((x, 0, 0), (x, 1.78, 0), .36, .040, (1, 0, 0), .84)
    for y in (.10, .62, 1.14, 1.66): f.planche((-.585, y, .092), (.585, y, .092), .180, .034, (0, 1, 0), 1.); f.planche((-.585, y, -.090), (.585, y, -.090), .180, .034, (0, 1, 0), 1.)
    for k in range(6): x = -.49 + k * .196; f.planche((x, .06, -.172), (x, 1.70, -.172), .190, .018, (0, 0, 1), .70)
    return f


def epouvantail():
    f = Forme(84); r = f.r; f.rondin((0, -.7, 0), (.02, 1.62, 0), .045, .036, 11, 7, 'ecorce', .2, 1.); f.rondin((-.72, 1.22, .01), (.72, 1.26, -.01), .030, .026, 9, 6, 'ecorce', .3, 1.)
    coussin(f, np.array([0, 1.02, 0]), np.array([.235, .30, .14]), 'corde', .55, 18, 2.4, (.62, .44, .30, 1)); coussin(f, np.array([.015, 1.56, .01]), np.array([.135, .155, .13]), 'corde', .92, 16, 3., (1.35, 1.22, .98, 1))
    for sg in (-1, 1):
        for k in range(3): coussin(f, np.array([sg * (.30 + .11 * k), 1.225 + .006 * k * sg, 0]), np.array([.075, .078 - .006 * k, .078 - .006 * k]), 'corde', .5, 9, 2.8, (.62, .44, .30, 1))
        for _ in range(34): a = np.array([sg * .60, 1.24, 0]) + r.normal(0, .022, 3); f.tube([a, a + np.array([sg * r.uniform(.08, .20), r.uniform(-.10, .05), r.normal(0, .05)])], .0032, 3, 'paille', (1.15, 1.1, .9, 1), .1)
        boule(f, np.array([.015 + sg * .048, 1.585, .127]), .013, (.03, .025, .02), 'fruit', 1)
    for _ in range(46): a = r.uniform(0, 6.283); q = np.array([np.cos(a) * .16, .76, np.sin(a) * .10]); f.tube([q, q + np.array([np.cos(a) * .06, -r.uniform(.10, .26), np.sin(a) * .05])], .0036, 3, 'paille', (1.15, 1.1, .9, 1), .1)
    M = rot('z', 7) @ rot('x', -6); tour(f, [(.30, -.012), (.27, .0), (.15, .018), (.128, .05), (.112, .13), (.075, .165), (.004, .172)], 'paille', 40, (.30, 5.), (.95, .86, .66, 1), M, (.015, 1.665, .0)); tour(f, [(.128, .012), (.15, .008), (.30, -.018)], 'paille', 40, (.30, 5.), (.5, .45, .34, 1), M, (.015, 1.665, .0)); tour(f, [(.137, .028), (.131, .062)], 'corde', 30, (.2, 4.), (.30, .10, .07, 1), M, (.015, 1.668, .0)); return f


def caisse():
    """Un colis tombé du ciel : bois clair, coins et cerclages de fer."""
    f = Forme(85); c = .42
    for ax in range(3):
        for sg in (-1, 1):
            for k in range(5):
                u = -c + (k + .5) * 2 * c / 5; a, b, n = np.zeros(3), np.zeros(3), np.zeros(3); n[ax] = sg; g1, g2 = [(2, 1), (0, 2), (0, 1)][ax]; a[ax] = b[ax] = sg * c; a[g1], b[g1] = -c, c; a[g2] = b[g2] = u; a[1] += c; b[1] += c; f.planche(a, b, 2 * c / 5 - .006, .032, n, 1.08)
    for x in (-1, 1):
        for y in (0, 1):
            for z in (-1, 1): p = np.array([x * c, y * 2 * c, z * c]); f.planche(p + [x * .012, -.006 if y == 0 else .006, z * .012], p + [-x * .16, -.006 if y == 0 else .006, z * .012], .075, .075, (0, 1, 0), .9, 0, .006, 0, 'fer'); f.planche(p + [x * .013, 0, z * .013], p + [x * .013, (.16 if y == 0 else -.16), z * .013], .070, .070, (0, 0, 1), .9, 0, .006, 0, 'fer'); f.planche(p + [x * .012, -.007 if y == 0 else .007, z * .012], p + [x * .012, -.007 if y == 0 else .007, -z * .16], .072, .072, (0, 1, 0), .9, 0, .006, 0, 'fer')
    for x in (-.17, .17):
        for z in (-1, 1): poutre(f, (x, .02, z * (c + .022)), (x, 2 * c - .02, z * (c + .022)), .060, .020, (0, 0, 1), .62)
    a = np.linspace(0, 6.283, 40); f.tube(np.c_[np.cos(a) * .11, 2 * c + .075 + np.sin(a) * .085, 0 * a], .014, 8, 'corde', (.9, .85, .75, 1), .05); return f


def carnet():
    """Des pierres empilées, et dessus un vieux carnet ouvert."""
    f = Forme(86); r = f.r; G = []
    for k in range(4): _galets[10 + k] = 1; G.append(galet(2))
    for k, (x, y, z, t) in enumerate(((-.22, -.05, .10, .52), (.20, -.06, .14, .50), (.02, -.05, -.20, .56), (-.12, .13, -.04, .46), (.14, .13, .02, .44), (0, .28, .02, .42))): f.pose(G[k % 4], rot('y', r.uniform(0, 360)) @ rot('x', r.uniform(-9, 9)) * t, (x, y, z), (.95, .93, .90, 1))
    f.eclat([(np.cos(a) * r.uniform(.23, .28), .455 + h, np.sin(a) * r.uniform(.18, .22)) for a in np.linspace(0, 6.1, 15) for h in (0, .045)], 'pierre', 1.05, .3); y0 = .512
    for sg in (-1, 1):
        d = np.array([np.cos(.12), np.sin(.12), 0]) * [sg, 1, 1]; n = np.array([-sg * np.sin(.12), np.cos(.12), 0]); f.planche(np.array([0, y0, 0]), np.array([0, y0, 0]) + d * .125, .185, .007, n, 1., 0, .002, 0, 'corde'); l = f.m['corde']; l[3][-1] = l[3][-1] * np.array([.42, .20, .12, 1], np.float32)
        for h in range(3): f.planche(np.array([0, y0 + .010, 0]) + n * h * .0035, np.array([0, y0 + .010, 0]) + d * (.117 - .003 * h) + n * h * .0035, .172, .0045, n, 1., 0, .001, 0, 'papier')
    f.tube([[.0, y0 + .02, -.085], [.004, y0 + .026, .0], [.012, y0 + .012, .10], [.03, y0 - .02, .15]], .0035, 5, 'corde', (.60, .12, .08, 1), .04); return f


# ---------------------------------------------------------------- la pierre
CARREAU = 1.5                                          # la photo de pierres se répète tous les 1,5 m : deux murs voisins se suivent sans couture
_HAUT = {}
RELIEFS = {'moellon': R + 'polyhaven-textures-stone-4/stone_wall_04/1k/stone_wall_04_disp_1k.jpg', 'dalle': R + 'polyhaven-textures-stone-2/large_grey_tiles/1k/large_grey_tiles_disp_1k.jpg', 'ardoise': R + 'polyhaven-textures-stone-4/roof_slates_03/1k/roof_slates_03_disp_1k.jpg'}


def releve(nom, chemin):
    """La hauteur de chaque point de la photo, de 0 à 1."""
    if nom not in _HAUT: h = np.asarray(Image.open(chemin).convert('L').resize((256, 256), Image.BOX)).astype(float); lo, hi = np.percentile(h, (1, 99)); _HAUT[nom] = np.clip((h - lo) / (hi - lo), 0, 1)
    return _HAUT[nom]


def lit_haut(h, u, v): n = len(h); a, b = (u % 1) * n, (v % 1) * n; i, j = a.astype(int) % n, b.astype(int) % n; fa, fb = a % 1, b % 1; return (h[j, i] * (1 - fa) + h[j, (i + 1) % n] * fa) * (1 - fb) + (h[(j + 1) % n, i] * (1 - fa) + h[(j + 1) % n, (i + 1) % n] * fa) * fb


def pan(f, o, x, y, lx, ly, n, mat='moellon', fond=.040, garde=lambda a, b: True, pas=.058, uv=(0., 0.), teinte=1., bord=True, carreau=CARREAU):
    """Une surface en relief : o + x·a + y·b, avec les vraies bosses de la photo. garde(a, b) : les endroits pleins."""
    h = releve(mat, RELIEFS[mat])
    o, x, y, n = (np.asarray(q, float) for q in (o, x, y, n)); na, nb = max(2, round(lx / pas)), max(2, round(ly / pas)); A, B = np.meshgrid(np.linspace(0, lx, na + 1), np.linspace(0, ly, nb + 1), indexing='ij'); cu, cv = carreau if isinstance(carreau, tuple) else (carreau, carreau); U, V = A / cu + uv[0], -B / cv + uv[1]; H_ = lit_haut(h, U, V) - .75
    if bord: H_ *= np.clip(np.minimum(np.minimum(A, lx - A), np.minimum(B, ly - B)) / .03, 0, 1)
    P = o + x * A[..., None] + y * B[..., None] + n * (H_ * fond)[..., None]; ga, gb = np.gradient(H_ * fond, lx / na, ly / nb); N = n - x * ga[..., None] - y * gb[..., None]; i = np.arange(na * (nb + 1)).reshape(na, nb + 1)[:, :-1]; plein = np.array([[garde((a + .5) * lx / na, (b + .5) * ly / nb) for b in range(nb)] for a in range(na)]); i = i[plein]; sens = np.cross(x, y) @ n > 0; I = np.c_[i, i + nb + 1, i + nb + 2, i, i + nb + 2, i + 1]; I = I if sens else I.reshape(-1, 3)[:, ::-1]
    return f.ajoute(mat, P.reshape(-1, 3), N.reshape(-1, 3), np.stack([U, V], -1).reshape(-1, 2), I, (teinte, teinte, teinte, 1))


E2 = .13                                               # la moitié de l'épaisseur d'un mur de pierre


def pierre_murale(f, trous=(), forme=lambda x, y: True, haut=H):
    g = lambda sg: (lambda a, b: forme((a - 1.5) * sg, b) and not any(t[0] < (a - 1.5) * sg < t[1] and t[2] < b < t[3] for t in trous))
    pan(f, (-1.5, 0, E2), (1, 0, 0), (0, 1, 0), 3, haut, (0, 0, 1), garde=g(1)); pan(f, (1.5, 0, -E2), (-1, 0, 0), (0, 1, 0), 3, haut, (0, 0, -1), garde=g(-1), uv=(.33, 0)); return f


def tranche(f, a, b, n, large=2 * E2, mat='moellon', t=.8):
    """Le côté étroit d'un mur, entre deux points."""
    a, b, n = (np.asarray(q, float) for q in (a, b, n)); x = b - a; lg = np.linalg.norm(x); x /= lg; z = np.array([0, 0, 1.]); pan(f, a - z * large / 2, x, z, lg, large, n, mat, .012, pas=.09, teinte=t)


def mur_pierre():
    f = pierre_murale(Forme(90))
    for sg in (-1, 1): tranche(f, (sg * 1.5, 0, 0), (sg * 1.5, H, 0), (sg, 0, 0))
    tranche(f, (-1.5, H, 0), (1.5, H, 0), (0, 1, 0)); return f


def linteau(f, x0, x1, y, e=.17, prof=.32): poutre(f, (x0, y, 0), (x1, y, 0), e, prof, (0, 1, 0), .74)


def mur_porte_pierre():
    f = pierre_murale(Forme(91), [(-.60, .60, -1, 2.27)])
    for sg in (-1, 1): tranche(f, (sg * 1.5, 0, 0), (sg * 1.5, H, 0), (sg, 0, 0)); poutre(f, (sg * .655, 0, 0), (sg * .655, 2.27, 0), .11, 2 * E2 + .05, (sg, 0, 0) if False else (0, 0, 1), .72)
    linteau(f, -.86, .86, 2.36, .19, 2 * E2 + .07); tranche(f, (-1.5, H, 0), (1.5, H, 0), (0, 1, 0)); return f


def mur_fenetre_pierre():
    f = pierre_murale(Forme(92), [(-.55, .55, 1.17, 2.12)])
    for sg in (-1, 1): tranche(f, (sg * 1.5, 0, 0), (sg * 1.5, H, 0), (sg, 0, 0)); poutre(f, (sg * .585, 1.17, 0), (sg * .585, 2.12, 0), .08, 2 * E2 + .03, (0, 0, 1), .72)
    linteau(f, -.78, .78, 2.20, .17, 2 * E2 + .06); poutre(f, (-.72, 1.135, 0), (.72, 1.135, 0), .07, 2 * E2 + .14, (0, 0, 1), .72); poutre(f, (0, 1.17, 0), (0, 2.12, 0), .045, .045, (0, 0, 1), .66); poutre(f, (-.55, 1.645, 0), (.55, 1.645, 0), .045, .045, (0, 0, 1), .66); tranche(f, (-1.5, H, 0), (1.5, H, 0), (0, 1, 0)); return f


def pignon_pierre():
    f = Forme(93); k = PENTE / L; pierre_murale(f, (), lambda x, y: y < (x + 1.5) * k + .02, PENTE); tranche(f, (1.5, 0, 0), (1.5, PENTE, 0), (1, 0, 0)); n = np.array([-k, 1, 0]) / np.hypot(k, 1); tranche(f, (-1.5, -.01, 0), (1.5, PENTE - .01, 0), n, 2 * E2 + .02, t=.9); return f


def fondation_pierre():
    f = Forme(94); pan(f, (-1.5, 0, 1.5), (1, 0, 0), (0, 0, -1), 3, 3, (0, 1, 0), 'dalle', .010, pas=.075, bord=False)
    for a, x, n in (((-1.5, -3.4, 1.5), (1, 0, 0), (0, 0, 1)), ((1.5, -3.4, 1.5), (0, 0, -1), (1, 0, 0)), ((1.5, -3.4, -1.5), (-1, 0, 0), (0, 0, -1)), ((-1.5, -3.4, -1.5), (0, 0, 1), (-1, 0, 0))): pan(f, a, x, (0, 1, 0), 3, 3.4, n, 'moellon', .035, pas=.085, uv=(0, .27), teinte=.92)
    return f


def toit_ardoise():
    f = Forme(95); d = np.array([0, PENTE, -L]) / np.hypot(PENTE, L); n = np.array([0, L, PENTE]) / np.hypot(PENTE, L); a = np.array([0, 0, L / 2]) - d * .42; lg = np.hypot(PENTE, L) + .42
    for x in (-1.36, -.45, .45, 1.36): p = np.array([x, 0, 0]) + n * .02; poutre(f, a + p + d * .04, a + p + d * lg, .10, .13, n, .72)
    for k in range(13): c = a + d * (.10 + k * (lg - .14) / 12) + n * .10; f.planche(c - np.array([1.5, 0, 0]), c + np.array([1.5, 0, 0]), (lg - .1) / 12.6, .028, n, .74)
    pan(f, a + n * .150 + np.array([-1.5, 0, 0]), (1, 0, 0), d, 3, lg, n, 'ardoise', .022, pas=.055, bord=False, carreau=(3.0, lg)); e = a + n * .125
    pan(f, e + np.array([-1.5, 0, 0]) - n * .02, (1, 0, 0), n, 3, .045, -d, 'ardoise', .0, pas=.2, bord=False)
    for sg in (-1, 1): pan(f, e + np.array([sg * 1.5, 0, 0]) - n * .02, d, n, lg, .045, (sg, 0, 0), 'ardoise', .0, pas=.3, bord=False, teinte=.8)
    return f


def rond_de_pierre(f, r0, r1, y0, y1, mat='moellon', ouvert=None, dedans=True, fond=.05, pas=.065, tours=None):
    """Un mur rond, qui peut se resserrer en haut. ouvert(angle, y) : là où il y a un trou."""
    h = releve(mat, R + 'polyhaven-textures-stone-4/stone_wall_04/1k/stone_wall_04_disp_1k.jpg'); c = max(1, round(6.283 * r0 / CARREAU)) if tours is None else tours
    for sens in ((1, -1) if dedans else (1,)):
        ra0, ra1 = (r0, r1) if sens > 0 else (r0 - .17, r1 - .17); na, nb = round(6.283 * r0 / pas), max(2, round((y1 - y0) / pas)); A, Y = np.meshgrid(np.linspace(0, 6.283185, na + 1), np.linspace(y0, y1, nb + 1), indexing='ij'); U, V = A / 6.283185 * c, -Y / CARREAU; q = (lit_haut(h, U, V) - .75) * fond; ra = ra0 + (ra1 - ra0) * (Y - y0) / (y1 - y0) + q * sens; P = np.stack([np.cos(A) * ra, Y, np.sin(A) * ra], -1); ga, gb = np.gradient(q * sens, 6.283 * r0 / na, (y1 - y0) / nb); T = np.stack([-np.sin(A), 0 * A, np.cos(A)], -1); N = (np.stack([np.cos(A), 0 * A - (ra1 - ra0) / (y1 - y0), np.sin(A)], -1) - T * ga[..., None] - np.array([0, 1, 0]) * gb[..., None]) * sens
        i = np.arange(na * (nb + 1)).reshape(na, nb + 1)[:, :-1]; plein = np.array([[ouvert is None or not ouvert((a + .5) / na * 6.283185, y0 + (b + .5) / nb * (y1 - y0)) for b in range(nb)] for a in range(na)]); i = i[plein]; I = np.c_[i, i + nb + 2, i + nb + 1, i, i + 1, i + nb + 2]; I = I if sens > 0 else I.reshape(-1, 3)[:, ::-1]; f.ajoute(mat, P.reshape(-1, 3), N.reshape(-1, 3), np.stack([U, V], -1).reshape(-1, 2), I, (1, 1, 1, 1) if sens > 0 else (.40, .38, .37, 1))
    return f


def four():
    """Le four à fer : l'ouverture regarde vers +z, le feu est à l'intérieur."""
    f = Forme(96); o = lambda a, y: abs((a - 1.5708 + 3.14159) % 6.283185 - 3.14159) < .46 and .16 < y < .16 + .52 * np.sqrt(max(0, 1 - ((a - 1.5708) / .50) ** 2)); rond_de_pierre(f, .64, .56, 0, .95, ouvert=o); rond_de_pierre(f, .56, .21, .95, 1.42, dedans=False); rond_de_pierre(f, .21, .17, 1.42, 2.05, dedans=False, pas=.05); disque(f, .30, 1.94, 'terre', (.10, .10, .10, 1)) if False else None
    disque(f, .165, 2.02, 'terre', (.05, .05, .05, 1), 1, 20); disque(f, .60, .13, 'terre', (.22, .20, .19, 1), 1, 24)
    for k in range(11): a = k / 10 * 3.14159; c = np.array([np.cos(a) * .345, .20 + np.sin(a) * .50, .655 - .03 * abs(np.cos(a))]); q = Forme(200 + k); _galets.setdefault(20 + k, 1); g = galet(2); f.pose(g, rot('z', np.degrees(a)) @ np.diag([.36, .32, .40]), c - (rot('z', np.degrees(a)) @ [0, .07, 0]), (.86, .84, .82, 1))
    for k in range(7): a = f.r.uniform(-.9, .9); f.rondin((np.sin(a) * .30, .17 + .02 * k, -.10 + f.r.uniform(-.1, .1)), (-np.sin(a) * .25, .19 + .025 * k, .34 + f.r.uniform(-.08, .08)), .042, .036, 9, 3, 'ecorce', .15, .42)
    return f


def marmite():
    """Une grosse marmite de fer sur son trépied. Le feu est à y = .08, le bouillon à y = .70."""
    f = Forme(97); t = np.linspace(-1.25, .55, 13); prof = [(max(.002, .30 * np.cos(q) ** .8), .60 + .27 * np.sin(q)) for q in t]; prof += [(.262, .755), (.285, .775), (.292, .790)]; tour(f, prof, 'fer', 40, (.5, 4.), (1.1, 1.08, 1.05, 1)); tour(f, [(.292, .790), (.268, .790), (.250, .755), (.270, .68), (.262, .58), (.18, .42), (.01, .38)], 'fer', 40, (.5, 4.), (.45, .44, .43, 1))
    for k in range(3): a = k / 3 * 6.283 + .5; f.rondin((np.cos(a) * .52, -.12, np.sin(a) * .52), (np.cos(a + 3.0) * .06, 1.34, np.sin(a + 3.0) * .06), .030, .022, 9, 6, 'ecorce', .18, 1.)
    ficelle(f, 1.17, 1.25, .062, .062, 6, 0, .008); f.tube([[0, 1.20, 0], [.01, 1.08, .0], [0, .99, 0]], .006, 6, 'fer', (1.2, 1.2, 1.2, 1), .05); a = np.linspace(.25, 2.89, 22); f.tube(np.c_[np.cos(a) * .285, .775 + np.sin(a) * .215, 0 * a], .0075, 7, 'fer', (1.2, 1.2, 1.2, 1), .05); G = []
    for k in range(3): _galets[40 + k] = 1; G.append(galet(2))
    for k in range(9): a = k / 9 * 6.283 + f.r.normal(0, .06); t = f.r.uniform(.22, .29); f.pose(G[k % 3], rot('y', f.r.uniform(0, 360)) * t, (np.cos(a) * .40, -.03, np.sin(a) * .40), (.90, .88, .86, 1))
    for k in range(6): a = k / 6 * 6.283; f.rondin((np.cos(a) * .32, .03, np.sin(a) * .32), (-np.cos(a) * .03, .20, -np.sin(a) * .03), .036, .030, 9, 3, 'ecorce', .2, .45)
    return f


def puits():
    """L'eau est ajoutée par le jeu à y = .42."""
    f = Forme(98); rond_de_pierre(f, .80, .78, -.8, .78, fond=.055); tour(f, [(.83, .775), (.83, .83), (.60, .83), (.60, .775)], 'moellon', 48, (1.5, 3.), (.95, .94, .92, 1))
    for sg in (-1, 1): poutre(f, (sg * .70, .5, 0), (sg * .70, 2.12, 0), .12, .12, (0, 0, 1), .78); f.planche((sg * .70, 1.92, -.02), (sg * .70, 2.10, .36), .08, .06, (1, 0, 0), .74); f.planche((sg * .70, 1.92, .02), (sg * .70, 2.10, -.36), .08, .06, (1, 0, 0), .74)
    f.rondin((-.80, 1.62, 0), (.88, 1.62, 0), .052, .050, 11, 5, 'ecorce', .05, 1.); ficelle_x(f, -.16, .16, 1.62, .060, 9, .011); f.tube([[.02, 1.57, .06], [.02, 1.30, .065], [.02, 1.13, .06]], .011, 6, 'corde', (1, 1, 1, 1), .05); f.tube([[.88, 1.62, 0], [.93, 1.62, 0], [.94, 1.45, .10], [1.02, 1.44, .10]], .013, 7, 'fer', (1.2, 1.2, 1.2, 1), .05)
    for sg in (-1, 1):
        d = np.array([0, -.42, sg * .72]); d /= np.linalg.norm(d); n = np.array([0, .72, sg * .42]); n /= np.linalg.norm(n)
        for k in range(5):
            x = -.98
            while x < .96: w = min(f.r.uniform(.13, .24), .98 - x); w = .98 - x if .98 - x - w < .08 else w; o = np.array([x + w / 2, 2.42, 0]); f.planche(o + d * (k * .165 - .01) + n * .035, o + d * (k * .165 + .235) + n * .012, w - .007, .020, n, f.r.uniform(.72, 1.02)); x += w
    b, _ = scan('polyhaven-models-containers-and-storage/wooden_bucket_01', .34, 'seau'); f.pose(b, np.eye(3), (.02, .84, .06)); return f


def ficelle_x(f, x0, x1, y, r, tours, e): t = np.linspace(0, 1, tours * 14); a = t * tours * 6.283; f.tube(np.c_[x0 + (x1 - x0) * t, y + np.cos(a) * r, np.sin(a) * r], e, 6, 'corde', (1, 1, 1, 1), .05)


def lanterne():
    """Un poteau et sa lanterne de fer. La flamme est à (.34, 1.86, 0)."""
    f = Forme(99); f.rondin((0, -.6, 0), (.0, 2.30, 0), .052, .044, 11, 7, 'ecorce', .10, 1.); f.rondin((-.08, 2.18, 0), (.46, 2.20, 0), .030, .026, 9, 4, 'ecorce', .08, 1.); f.rondin((.02, 1.86, 0), (.24, 2.17, 0), .022, .020, 8, 3, 'ecorce', .06, 1.); x = .34; T = (1.3, 1.28, 1.24, 1)
    f.tube([[x, 2.18, 0], [x, 2.09, 0]], .005, 6, 'fer', T, .05)
    for y, r in ((1.735, .088), (1.752, .078), (2.005, .082)): f.planche((x - r, y, 0), (x + r, y, 0), 2 * r, .016, (0, 1, 0), 1.1, 0, .004, 0, 'fer')
    tour(f, [(.115, 2.012), (.070, 2.050), (.028, 2.078), (.012, 2.100)], 'fer', 4, (.2, 1.), T, rot('y', 45), (x, 0, 0))
    for sx in (-1, 1):
        for sz in (-1, 1): f.planche((x + sx * .070, 1.755, sz * .070), (x + sx * .070, 2.0, sz * .070), .013, .013, (0, 0, 1), 1.1, 0, .002, 0, 'fer')
    tour(f, [(.018, 1.76), (.018, 1.815), (.0, 1.816)], 'papier', 12, (.2, 1.), (1.1, 1.08, .98, 1), np.eye(3), (x, 0, 0)); return f


def scan_outil(dossier, mat, taille, tourne, main):
    """Un vrai outil scanné, remis dans notre repère : le manche monte le long de Y, la tête vers -Z, la main à y = 0."""
    f, _ = scan(dossier, None, mat); lo, hi = f.bornes(); f = Forme().pose(f, tourne, (0, 0, 0)); lo, hi = f.bornes(); k = taille / (hi[1] - lo[1]); P = np.vstack([np.vstack(l[0]) for l in f.m.values()]); bas = P[P[:, 1] < lo[1] + (hi[1] - lo[1]) * .35]; c = (bas.min(0) + bas.max(0)) / 2; return Forme().pose(f, np.eye(3) * k, (-c[0] * k, -lo[1] * k - main, -c[2] * k))


def tarte():
    """Une tarte dans sa croûte dorée, couverte de baies."""
    f = Forme(106); r = f.r; tour(f, [(.002, 0), (.075, .0), (.092, .012), (.100, .032), (.097, .040), (.088, .038), (.084, .026)], 'pain', 60, (.10, 3.), (1., .95, .85, 1), creux=.05, nb=22); disque(f, .087, .027, 'fruit', (.16, .012, .030, 1), 1, 40)
    for k in range(64): a = k * 2.39996; q = .080 * np.sqrt((k + .5) / 64); co = [(.52, .02, .035), (.45, .015, .05), (.10, .03, .16)][r.integers(3)]; boule(f, np.array([np.cos(a) * q, .031, np.sin(a) * q]), .0088 * r.uniform(.9, 1.1), np.array(co) * r.uniform(.8, 1.2), 'fruit', 1)
    return f


def lingot():
    f = Forme(101)
    for (x, y, z, a) in ((-.045, 0, 0, 4), (.045, 0, .006, -5), (0, .045, .0, 9)):
        P = [(sx * (.036 if h else .042) , h * .042, sz * (.082 if h else .092)) for sx in (-1, 1) for sz in (-1, 1) for h in (0, 1)]; f.eclat([rot('y', a) @ np.array(q) + [x, y, z] for q in P], 'acier', 1., .25)
    return f


def minerai():
    f = Forme(102); r = f.r
    for k, (x, y, z, t) in enumerate(((0, 0, 0, .062), (.062, -.012, .030, .045), (-.050, -.012, .040, .042), (.018, .030, .012, .040))):
        P = r.normal(size=(24, 3)); P /= np.linalg.norm(P, axis=1, keepdims=True); f.eclat(P * t * [1, .8, 1] * r.uniform(.8, 1.05, (24, 1)) + [x, y + .045, z], 'filon', 1.05, .16)
    return f


def gisement():
    """Un gros rocher à facettes, traversé de veines rousses et de métal."""
    f = Forme(103); r = f.r
    for (x, y, z, t, n) in ((0, .30, 0, .62, 60), (.48, .16, .22, .40, 44), (-.44, .14, .24, .38, 44), (.10, .12, -.48, .42, 44), (-.28, .52, -.12, .30, 34), (.30, .46, -.10, .26, 30)):
        P = r.normal(size=(n, 3)); P /= np.linalg.norm(P, axis=1, keepdims=True); q = P * t * [1, .92, 1] * r.uniform(.86, 1.06, (n, 1)); q = q @ rot('y', r.uniform(0, 90)).T; f.eclat(q + [x, y, z], 'filon', .92, 1.15)
    return f


def brasier():
    """Le grand brasier des gardiens, au bord du cratère : une base de pierre et une vasque de fer de 3 m."""
    f = Forme(104); rond_de_pierre(f, 1.95, 1.90, -1.6, .34, dedans=False, fond=.07); disque(f, 1.93, .335, 'dalle', (.75, .74, .72, 1), 1, 48, 1.5); rond_de_pierre(f, 1.05, .72, .33, 1.05, dedans=False, fond=.06)
    t = np.linspace(-1.35, .30, 14); prof = [(max(.03, 1.52 * np.cos(q) ** .7), 1.72 + .78 * np.sin(q)) for q in t] + [(1.52, 1.98), (1.60, 2.02), (1.60, 2.08)]; tour(f, prof, 'fer', 64, (1.2, 8.), (1.15, 1.12, 1.08, 1)); tour(f, [(1.60, 2.08), (1.46, 2.08), (1.40, 1.96), (1.30, 1.62), (.9, 1.30), (.02, 1.18)], 'fer', 64, (1.2, 8.), (.40, .38, .37, 1))
    for k in range(8): a = k / 8 * 6.283; c, z = np.cos(a), np.sin(a); f.tube([[c * 1.0, 1.02, z * 1.0], [c * 1.42, 1.22, z * 1.42], [c * 1.62, 1.62, z * 1.62], [c * 1.60, 2.06, z * 1.60]], .042, 7, 'fer', (1.1, 1.05, 1., 1), .2)
    G = []
    for k in range(4): _galets[60 + k] = 1; G.append(galet(2))
    for k in range(9): a = k / 9 * 6.283 + .2; f.pose(G[k % 4], rot('y', f.r.uniform(0, 360)) * f.r.uniform(.8, 1.2), (np.cos(a) * 2.25, -.12, np.sin(a) * 2.25), (.86, .84, .82, 1))
    return f


def buches():
    """Le tas de bois du brasier."""
    f = Forme(105); r = f.r
    for k in range(9): a = k / 9 * 6.283 + r.normal(0, .1); f.rondin((np.cos(a) * 1.10, 1.52, np.sin(a) * 1.10), (np.cos(a + 3.) * .12, 2.75 + r.uniform(-.1, .15), np.sin(a + 3.) * .12), .115, .090, 10, 5, 'ecorce', .15, .80)
    for k in range(7): a = r.uniform(0, 6.283); f.rondin((np.cos(a) * 1.0, 1.50 + k * .05, np.sin(a) * 1.0), (-np.cos(a) * 1.0, 1.55 + k * .05, -np.sin(a) * 1.0), .10, .085, 9, 4, 'ecorce', .15, .75)
    return f


def sac():
    """Le sac laissé à l'endroit où on est mort."""
    f = Forme(37); coussin(f, np.array([0, .21, 0]), np.array([.25, .21, .20]), 'corde', .85, 18, 2.2, (.95, .85, .70, 1)); coussin(f, np.array([0, .43, 0]), np.array([.085, .07, .08]), 'corde', .8, 10, 3., (.95, .85, .70, 1)); a = np.linspace(0, 6.283 * 3, 48); f.tube(np.c_[np.cos(a) * .075, .385 + np.linspace(-.012, .012, 48), np.sin(a) * .070], .008, 6, 'corde', (.55, .48, .38, 1), .04); return f


# ---------------------------------------------------------------- les cultures (couleur du plant mûr dans les sommets, UV.y : 0 au pied, 1 au bout)
def ruban(f, pts, large, couleur, cote=None, n_uv=1., mat='feuille'):
    """Une feuille longue : un ruban plié en gouttière qui suit des points."""
    p = np.asarray(pts, float); n = len(p); d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); c = np.cross(d, [0, 1, 0]) if cote is None else np.tile(cote, (n, 1)).astype(float); c /= np.maximum(np.linalg.norm(c, axis=1, keepdims=True), 1e-9); h = np.cross(c, d); w = np.broadcast_to(large, n)[:, None]; P = np.stack([p - c * w + h * w * .35, p, p + c * w + h * w * .35], 1); N = np.stack([h + c * .45, h, h - c * .45], 1); N *= np.sign(N[..., 1:2].mean() + 1e-6); uv = np.stack(np.broadcast_arrays(np.array([0., .5, 1.])[None], np.linspace(0, 1, n)[:, None]), -1)
    i = (np.arange(n - 1)[:, None] * 3 + np.arange(2)[None]).ravel(); co = np.asarray(couleur, float); co = np.repeat(co, 3, 0) if co.ndim == 2 else np.r_[co, 1.]; co = np.c_[co, np.ones(len(co))] if co.ndim == 2 and co.shape[1] == 3 else co; f.ajoute(mat, P.reshape(-1, 3), N.reshape(-1, 3), uv.reshape(-1, 2), np.c_[i, i + 1, i + 4, i, i + 4, i + 3], co)


def boule(f, c, t, couleur, mat='fruit', n=1, M=np.eye(3)):
    """Une petite boule (icosaèdre), pour les grains et les baies."""
    g = (1 + 5 ** .5) / 2; V = np.array([[-1, g, 0], [1, g, 0], [-1, -g, 0], [1, -g, 0], [0, -1, g], [0, 1, g], [0, -1, -g], [0, 1, -g], [g, 0, -1], [g, 0, 1], [-g, 0, -1], [-g, 0, 1]], float); F = np.array([[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]); V /= np.linalg.norm(V[0])
    for _ in range(n):
        A = V[F]; m = np.stack([(A[:, 0] + A[:, 1]) / 2, (A[:, 1] + A[:, 2]) / 2, (A[:, 2] + A[:, 0]) / 2], 1); m /= np.linalg.norm(m, axis=-1, keepdims=True); T = np.vstack([np.stack([A[:, 0], m[:, 0], m[:, 2]], 1), np.stack([A[:, 1], m[:, 1], m[:, 0]], 1), np.stack([A[:, 2], m[:, 2], m[:, 1]], 1), m]); V, inv = np.unique(T.reshape(-1, 3).round(6), axis=0, return_inverse=True); F = inv.reshape(-1, 3)
    t = np.broadcast_to(t, 3); f.ajoute(mat, (V * t) @ np.asarray(M).T + c, (V / t) @ np.asarray(M).T, np.c_[np.arctan2(V[:, 0], V[:, 2]) / 6.283 + .5, V[:, 1] * .5 + .5], F, np.r_[couleur, 1.])


def ble(tiges=15, graine=41, rayon=.085):
    f = Forme(graine); r = f.r; or_ = np.array([.62, .41, .13]); paille = np.array([.50, .37, .13])
    for k in range(tiges):
        a = r.uniform(0, 6.283); q = rayon * np.sqrt(r.random()); b = np.array([np.cos(a) * q, 0, np.sin(a) * q]); h = r.uniform(.72, .95); pen = np.array([np.cos(a), 0, np.sin(a)]) * r.uniform(.02, .13) + r.normal(0, .025, 3) * [1, 0, 1]; t = np.linspace(0, 1, 5)[:, None]; p = b + np.array([0, h, 0]) * t + pen * t ** 2; te = r.uniform(.8, 1.15); f.tube(p, np.linspace(.0046, .0030, 5), 3, 'feuille', np.r_[paille * te, 1], 1.)
        for _ in range(2): s0 = r.uniform(.15, .6); a2 = r.uniform(0, 6.283); d = np.array([np.cos(a2), 0, np.sin(a2)]); lg = r.uniform(.16, .30); u = np.linspace(0, 1, 5)[:, None]; o = b + np.array([0, h * s0, 0]) + pen * s0 ** 2; ruban(f, o + d * lg * u + np.array([0, 1, 0]) * (lg * .75 * u - lg * 1.15 * u ** 2), np.array([.0075, .0125, .0115, .0075, .0012]), paille * te * 1.05)
        d = p[-1] - p[-2]; d /= np.linalg.norm(d); d = d + np.array([np.cos(a), -.35, np.sin(a)]) * r.uniform(.05, .35); d /= np.linalg.norm(d); c = np.cross(d, [np.sin(a), .1, np.cos(a)]); c /= np.linalg.norm(c); e = np.cross(d, c); lg = r.uniform(.085, .115)
        for j in range(7):                                  # l'épi : des grains en quinconce, et leurs barbes
            for sg in (-1, 1): o = p[-1] + d * (lg * (j + .25 * (sg > 0)) / 7) + (c if j % 2 else e) * sg * .0066; M = np.stack([c, d, e], 1); boule(f, o, (.0060, .0118, .0060), or_ * te * r.uniform(.85, 1.15), 'feuille', 0, M); w = o + d * .055 + (c if j % 2 else e) * sg * .018; f.facettes('feuille', [[o + d * .006 - c * .0009, o + d * .006 + c * .0009, w]], np.array([[[0, 1], [1, 1], [.5, 1]]]), np.r_[or_ * 1.25, 1])
    return f


def mais():
    f = Forme(42); r = f.r; vert = np.array([.115, .205, .040]); h = 1.95; t = np.linspace(0, 1, 9)[:, None]; tige = np.array([0, h, 0]) * t + np.c_[np.sin(t * 3) * .02, 0 * t, np.cos(t * 2.4) * .02]; f.tube(tige, np.linspace(.017, .007, 9), 7, 'feuille', np.r_[vert * 1.35, 1], 1.)
    for k in range(11):
        y = .16 + k * .150; a = k * 2.55 + r.normal(0, .22); d = np.array([np.cos(a), 0, np.sin(a)]); lg = r.uniform(.62, .84) * (1 - .035 * k); u = np.linspace(0, 1, 10)[:, None]; mont = r.uniform(.55, .85); p = np.array([0, y, 0]) + d * lg * (u - .18 * u ** 3) + np.array([0, 1, 0]) * lg * (mont * u - (mont + r.uniform(.25, .60)) * u ** 2.1) + np.cross(d, [0, 1, 0]) * np.sin(u * 5 + k) * .02; w = .040 * np.sin(np.pi * np.clip(u[:, 0] * .86 + .14, 0, 1)) ** .75; w[-1] = .001; ruban(f, p, w, vert * r.uniform(.85, 1.25) * (1 + .25 * u))
    for y, a in ((.82, .5), (1.05, 3.4)): d = np.array([np.cos(a), 0, np.sin(a)]); epi(f, np.array([0, y, 0]) + d * .03, d * .42 + np.array([0, .9, 0]), .21, True)
    for k in range(12): a = r.uniform(0, 6.283); d = np.array([np.cos(a) * .5, 1, np.sin(a) * .5]); lg = r.uniform(.14, .24); u = np.linspace(0, 1, 5)[:, None]; f.tube(tige[-1] + d * lg * u - np.array([0, .10, 0]) * u ** 2, np.linspace(.0040, .0022, 5), 3, 'feuille', (.52, .38, .15, 1), 1.)
    return f


def epi(f, o, d, lg, spathe, grains=(15, 12)):
    r = f.r; d = np.asarray(d, float); d /= np.linalg.norm(d); c = np.cross(d, [.3, .2, .9]); c /= np.linalg.norm(c); e = np.cross(d, c); M = np.stack([c, d, e], 1)
    for j in range(grains[0]):
        s = (j + .5) / grains[0]; ra = lg * .125 * (1 - .75 * max(0, s - .55) ** 1.4 / .45 ** 1.4 * .8)
        for k in range(grains[1]): a = k / grains[1] * 6.283 + (j % 2) * .0; q = c * np.cos(a) + e * np.sin(a); te = r.uniform(.86, 1.12); boule(f, o + d * lg * s + q * ra, (lg * .035, lg * .034, lg * .035), np.array([.66, .37, .045]) * te, 'fruit', 0, np.stack([np.cross(d, q), d, q], 1))
    if spathe:
        for k in range(7): a = k / 7 * 6.283; q = c * np.cos(a) + e * np.sin(a); u = np.linspace(0, 1, 7)[:, None]; p = o - d * .01 + d * lg * 1.05 * u + q * lg * (.16 * np.sin(np.pi * np.clip(u * .9 + .1, 0, 1)) + .30 * np.maximum(u - .55, 0) ** 1.5); ruban(f, p, lg * np.array([.05, .09, .105, .10, .08, .045, .004]), np.array([.20, .29, .075]) * r.uniform(.85, 1.2), np.cross(d, q))
        for k in range(14): a = r.uniform(0, 6.283); q = c * np.cos(a) + e * np.sin(a); f.tube([o + d * lg * .98, o + d * lg * 1.12 + q * lg * .06, o + d * lg * 1.10 + q * lg * .19], .0012, 3, 'feuille', (.36, .18, .07, 1), 1.)


def racine(f, o, lg, ray, M=np.eye(3)):
    """Une carotte, la pointe vers -y."""
    n, m = 12, 14; t = np.linspace(0, 1, n); a = np.linspace(0, 6.283, m + 1); r = f.r; ra = ray * np.clip(1 - t, 0, 1) ** .62 * (1 + .035 * np.sin(t * 60)); ra[0] *= .72; ra[-1] = .0006; T, A = np.meshgrid(t, a, indexing='ij'); P = np.stack([np.cos(A) * ra[:, None], -T * lg, np.sin(A) * ra[:, None]], -1).reshape(-1, 3); N = np.stack([np.cos(A), .30 + 0 * A, np.sin(A)], -1).reshape(-1, 3); i = np.arange((n - 1) * (m + 1)).reshape(n - 1, -1)[:, :-1].ravel(); k = np.repeat(.82 + .25 * r.random(n) + .1 * np.cos(t * 9), m + 1); f.ajoute('fruit', P @ M.T + o, N @ M.T, np.stack([A / 6.283, T], -1).reshape(-1, 2), np.c_[i, i + 1, i + m + 2, i, i + m + 2, i + m + 1], np.c_[.80 * k, .235 * k, .022 * k, np.ones(len(k))])


def fanes(f, o, n=9, h=.30, graine=0):
    r = f.r; vert = np.array([.085, .200, .030])
    for k in range(n):
        a = r.uniform(0, 6.283); d = np.array([np.cos(a), 0, np.sin(a)]); lg = h * r.uniform(.8, 1.15); ec = r.uniform(.25, .75); u = np.linspace(0, 1, 7)[:, None]; p = o + np.array([0, 1, 0]) * lg * (u - .28 * u ** 2.4) + d * lg * ec * u ** 1.5; te = r.uniform(.8, 1.25); f.tube(p, np.linspace(.0024, .0010, 7), 3, 'feuille', np.r_[vert * 1.3 * te, 1], 1.); c = np.cross(d, [0, 1, 0])
        for j in range(11):
            s = .28 + .72 * j / 10; q = np.array([np.interp(s, u[:, 0], p[:, w]) for w in range(3)]); g = np.array([np.interp(min(s + .05, 1), u[:, 0], p[:, w]) for w in range(3)]) - np.array([np.interp(s - .05, u[:, 0], p[:, w]) for w in range(3)]); g /= np.linalg.norm(g); l2 = lg * .30 * np.sin(np.pi * (1 - s) * .9 + .25)
            for sg in (-1, 1):
                v = c * sg * .85 + g * .6; v /= np.linalg.norm(v)
                for z in range(3): b = q + v * l2 * (.25 + .30 * z); w = g * .8 + v * .5 * (1 if z == 2 else .3) + r.normal(0, .15, 3); w /= np.linalg.norm(w); x = l2 * .30; nn = np.cross(v, w); f.ajoute('feuille', [q + v * l2 * .22 * z, b + w * x, b + v * x * .9 - w * x * .15], np.tile(nn * np.sign(nn[1] + 1e-6), (3, 1)), [[0, s], [1, s], [.5, 1]], [0, 1, 2], np.r_[vert * te * r.uniform(.8, 1.25), 1])


def carotte(): f = Forme(43); racine(f, np.array([0, .035, 0]), .10, .021); fanes(f, np.array([0, .03, 0]), 10, .34); return f


def patate():
    f = Forme(44); r = f.r; vert = np.array([.075, .165, .035])
    for k in range(17):
        a = k * 2.4 + r.normal(0, .2); ec = .10 + .30 * (k / 17) ** .6; h = .42 * (1 - .55 * k / 17) * r.uniform(.85, 1.1); d = np.array([np.cos(a), 0, np.sin(a)]); u = np.linspace(0, 1, 5)[:, None]; p = np.array([0, 1, 0]) * h * (u - .25 * u ** 2) + d * ec * u ** 1.3; te = r.uniform(.75, 1.25); f.tube(p, np.linspace(.0042, .0018, 5), 4, 'feuille', np.r_[vert * 1.6 * te, 1], 1.); c = np.cross(d, [0, 1, 0])
        for s, sg in ((1., 0), (.80, 1), (.80, -1), (.58, 1), (.58, -1), (.38, 1), (.38, -1)):
            q = np.array([np.interp(s, u[:, 0], p[:, w]) for w in range(3)]); v = d * .8 + c * sg * 1.1 + np.array([0, r.uniform(.0, .35), 0]); v /= np.linalg.norm(v); lg = .115 * (1 if sg == 0 else .82) * r.uniform(.85, 1.15); w = np.linspace(0, 1, 6)[:, None]; ruban(f, q + v * lg * w - np.array([0, .035, 0]) * w ** 2, lg * .36 * np.array([.12, .78, 1., .86, .48, .02]), vert * te * r.uniform(.85, 1.2))
    return f


def baies_du_buisson():
    """Les baies seules, sur une coquille de rayon 1 (le jeu les pose sur un buisson et les teint)."""
    f = Forme(45); r = f.r
    for _ in range(26):
        a, y = r.uniform(0, 6.283), r.uniform(.05, .92); q = np.sqrt(1 - y * y * .8); c = np.array([np.cos(a) * q, y, np.sin(a) * q]) * r.uniform(.90, 1.03)
        for _ in range(r.integers(2, 5)): boule(f, c + r.normal(0, .035, 3), .034 * r.uniform(.85, 1.15), np.ones(3) * r.uniform(.8, 1.15), 'fruit', 1)
    return f


# ---------------------------------------------------------------- ce qu'on tient, ce qu'on range dans le sac
def grappe(couleur):
    f = Forme(50); r = f.r; vert = np.array([.09, .18, .04]); P = [(0, .020, 0), (.030, .019, .010), (-.026, .020, .016), (.006, .019, .034), (.012, .048, .012), (-.012, .046, -.012), (.022, .021, -.026), (-.020, .019, -.026)]
    for p in P: k = r.uniform(.85, 1.12); boule(f, np.array(p) * .92, .0185 * r.uniform(.92, 1.06), np.array(couleur) * k, 'fruit', 2); boule(f, np.array(p) * .92 + [0, .0185, 0], (.0040, .0020, .0040), (.05, .035, .015), 'fruit', 0)
    f.tube([[0, .055, 0], [.004, .080, -.004], [.016, .100, -.006]], .0018, 5, 'feuille', (.18, .16, .06, 1), 1.)
    for a in (.4, 2.6, 4.6): d = np.array([np.cos(a), .25, np.sin(a)]); u = np.linspace(0, 1, 7)[:, None]; ruban(f, np.array([.004, .074, -.004]) + d * .062 * u - np.array([0, .020, 0]) * u ** 2, .019 * np.array([.10, .70, 1., .95, .70, .36, .02]), vert * r.uniform(.9, 1.3))
    return f


def tas_de_graines(couleur, t=(.010, .0052, .0068), n=26, graine=51):
    f = Forme(graine); r = f.r
    for i in range(n): a = r.uniform(0, 6.283); q = .036 * np.sqrt(r.random()); h = max(0, .020 * (1 - (q / .036) ** 1.5)) * r.random(); M = rot('y', r.uniform(0, 360)) @ rot('x', r.normal(0, 25)) @ rot('z', r.normal(0, 25)); boule(f, np.array([np.cos(a) * q, .006 + h, np.sin(a) * q]), np.array(t) * r.uniform(.85, 1.15), np.array(couleur) * r.uniform(.72, 1.2), 'fruit', 1, M)
    return f


def fibre():
    f = Forme(52); r = f.r; vert = np.array([.20, .25, .075])
    for k in range(46): a = r.uniform(0, 6.283); q = .026 * np.sqrt(r.random()); o = np.array([-.125 + r.normal(0, .014), .026 + np.sin(a) * q, np.cos(a) * q]); u = np.linspace(0, 1, 7)[:, None]; e = np.array([.25 + r.normal(0, .02), np.sin(a) * .010, np.cos(a) * .022]); ruban(f, o + e * u + np.c_[0 * u, -np.sin(u * 3.14) * q * np.sin(a) * .7, -np.sin(u * 3.14) * q * np.cos(a) * .7], .0034 * np.array([.3, .9, 1, 1, 1, .8, .1]), vert * r.uniform(.65, 1.35) * np.array([r.uniform(.9, 1.35), 1, .9]))
    a = np.linspace(0, 6.283 * 3, 44); f.tube(np.c_[np.linspace(-.010, .010, 44), .026 + np.sin(a) * .0165, np.cos(a) * .0170], .0024, 5, 'corde', (.9, .9, .9, 1), .03); return f


def gerbe():
    f = Forme(53); g = ble(22, 54, .022); f.pose(g, rot('z', -90) * .30, (-.13, .025, 0)); a = np.linspace(0, 6.283 * 3, 44); f.tube(np.c_[np.linspace(-.010, .010, 44) - .005, .025 + np.sin(a) * .0125, np.cos(a) * .0125], .0022, 5, 'corde', (.9, .9, .9, 1), .03); return f


def caillou():
    f = Forme(55); p = galet(3); _galets[0] = 1; q = galet(3); f.pose(p, rot('y', 20) * .095, (0, 0, 0)); f.pose(q, rot('y', 140) * .070, (.062, 0, .045)); f.pose(p, rot('y', 250) * .055, (-.058, 0, .048)); return f


def silex():
    f = Forme(56); r = f.r
    for c, k in (((0, .022, 0), 1.), ((.052, .013, .030), .6), ((-.046, .012, .034), .55)): W = r.normal(size=(30, 3)); W /= np.linalg.norm(W, axis=1, keepdims=True); Q = np.array(c) + W * [.040, .017, .026] * k * r.uniform(.80, 1.05, (30, 1)); f.eclat(Q, 'pierre', .42, .07)
    return f


def cailloux_de_compost():
    f = Forme(57); r = f.r
    for _ in range(34): a = r.uniform(0, 6.283); q = .055 * np.sqrt(r.random()); h = .045 * (1 - (q / .055) ** 1.3) * r.random(); c = np.array([np.cos(a) * q, .008 + h, np.sin(a) * q]); f.eclat([c + r.normal(0, .0085, 3) for _ in range(12)], 'terre', .55, .09)
    for _ in range(16): a = r.uniform(0, 6.283); q = r.uniform(.01, .055); c = np.array([np.cos(a) * q, .05 * (1 - q / .06) + .012, np.sin(a) * q]); f.tube([c, c + r.normal(0, .018, 3) * [1, .3, 1]], .0010, 3, 'paille', (1.1, 1.1, .8, 1), .05)
    return f


def gland():
    f = Forme(58)
    for p, a in (((0, .018, 0), 70), ((.040, .016, .022), -60), ((-.030, .016, .030), 100)):
        M = rot('y', a) @ rot('z', 78); boule(f, np.array(p), (.0125, .0185, .0125), (.22, .105, .030), 'fruit', 2, M); boule(f, np.array(p) + M @ [0, .0105, 0], (.0142, .0095, .0142), (.10, .058, .026), 'fruit', 2, M); f.tube([np.array(p) + M @ [0, .019, 0], np.array(p) + M @ [.001, .030, .002]], .0014, 5, 'fruit', (.14, .09, .04, 1), 1.)
    return f


def carottes():
    f = Forme(59)
    for k, (x, z, a) in enumerate(((0, 0, 0), (.030, .030, 9), (-.028, .026, -8))): M = rot('y', a) @ rot('z', 90); o = np.array([-.055 + x * .3, .020, z]); racine(f, o, .135, .019, M); g = Forme(60 + k); fanes(g, np.zeros(3), 4, .085); f.pose(g, rot('y', a) @ rot('z', 90), o)
    return f


def soupe():
    f, _ = scan('polyhaven-models-food-and-kitchen/wooden_bowl_02', .15, 'bol'); lo, hi = f.bornes(); r = f.r; y = hi[1] * .78; a = np.linspace(0, 6.283, 33); ra = (hi[0] - lo[0]) * .43; q = np.vstack([[0, y + .001, 0], np.c_[np.cos(a) * ra, np.full(33, y), np.sin(a) * ra]]); j = np.arange(1, 33); f.ajoute('fruit', q, np.tile([0, 1, 0], (34, 1)), np.r_[[[.5, .5]], np.c_[.5 + np.cos(a) * .5, .5 + np.sin(a) * .5]], np.c_[np.zeros(32, int), j + 1, j], (.50, .20, .035, 1))
    for _ in range(17): a = r.uniform(0, 6.283); w = ra * .82 * np.sqrt(r.random()); c = np.array([np.cos(a) * w, y + .001, np.sin(a) * w]); co = [(.80, .24, .03), (.80, .56, .16), (.10, .22, .03)][r.integers(3)]; f.eclat([c + r.normal(0, .0045, 3) * [1, .55, 1] for _ in range(14)], 'fruit', 1.); l = f.m['fruit']; l[3][-1] = np.broadcast_to(np.r_[co, 1.].astype(np.float32), l[3][-1].shape)
    return f


def mais_seul(): f = Forme(61); epi(f, np.array([-.085, .024, 0]), (1, 0, 0), .165, False, (19, 14)); return f


TOUT = {'hache': hache, 'pioche': pioche, 'faucille': faucille, 'flambeau': flambeau, 'seau': seau, 'fondation': fondation, 'mur': mur, 'mur_porte': mur_porte, 'mur_fenetre': mur_fenetre, 'porte': porte, 'plancher': plancher, 'toit': toit, 'pignon': pignon, 'pignon_b': lambda: Forme().pose(pignon(), np.diag([-1., 1., 1.])), 'escalier': escalier, 'perron': perron, 'barriere': barriere, 'feu': feu, 'coffre': coffre, 'lit': lit, 'parcelle': parcelle, 'compost': compost, 'torche': torche, 'sac': sac, 'tonneau': tonneau, 'table': table, 'chaise': chaise, 'etagere': etagere, 'epouvantail': epouvantail, 'caisse': caisse, 'carnet': carnet, 'mur_pierre': mur_pierre, 'mur_porte_pierre': mur_porte_pierre, 'mur_fenetre_pierre': mur_fenetre_pierre, 'pignon_pierre': pignon_pierre, 'pignon_pierre_b': lambda: Forme().pose(pignon_pierre(), np.diag([-1., 1., 1.])), 'fondation_pierre': fondation_pierre, 'toit_ardoise': toit_ardoise, 'four': four, 'marmite': marmite, 'puits': puits, 'lanterne': lanterne,
        'hache_fer': lambda: scan_outil('polyhaven-models-tools-and-equipment/wooden_axe_03', 'hache_fer', .60, rot('y', 180), .205), 'pioche_fer': lambda: scan_outil('polyhaven-models-tools-and-equipment/picke_dirty_01', 'pioche_fer', .64, rot('y', 90), .210), 'arrosoir': lambda: scan('polyhaven-models-tools-and-equipment/watering_can_metal_01', .42, 'arrosoir')[0], 'gisement': gisement, 'brasier': brasier, 'buches': buches, 'ob_lingot': lingot, 'ob_tarte': tarte, 'ob_minerai': minerai,
        'plant_ble': ble, 'plant_mais': mais, 'plant_carotte': carotte, 'plant_patate': patate, 'plant_baies': baies_du_buisson,
        'ob_baie': lambda: grappe((.9, .9, .9)), 'ob_graine_ble': lambda: tas_de_graines((.36, .21, .065)), 'ob_graine_mais': lambda: tas_de_graines((.52, .28, .030), (.0092, .0058, .0085), 20), 'ob_graine_carotte': lambda: tas_de_graines((.20, .14, .060), (.0070, .0026, .0034), 40), 'ob_graine_patate': lambda: tas_de_graines((.30, .20, .095), (.0125, .0098, .0108), 12), 'ob_graine_baie': lambda: tas_de_graines((.9, .9, .9), (.0062, .0046, .0052), 30),
        'ob_fibre': fibre, 'ob_ble': gerbe, 'ob_pierre': caillou, 'ob_silex': silex, 'ob_compost': cailloux_de_compost, 'ob_gland': gland, 'ob_carotte': carottes, 'ob_soupe': soupe, 'ob_mais': mais_seul,
        'ob_pain': lambda: scan_obj('ambientcg-models/3DBread009/LQ-1K-JPG', .17, 'pain'), 'ob_patate': lambda: Forme().pose(scan('polyhaven-models-food-and-kitchen/sweet_potato', .15, 'patate')[0]), 'ob_banane': lambda: allege(scan('polyhaven-models-food-and-kitchen/bananas', .20, 'banane', lambda n: 'bunch' in n)[0], 3500)}
if __name__ == '__main__':
    v = sys.argv[1:]
    if not v or 'images' in v: images()
    for n, g in TOUT.items():
        if not v or n in v: g().ecrit(n)
