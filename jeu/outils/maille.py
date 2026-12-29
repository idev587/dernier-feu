"""Outils de maillage : subdivision Catmull-Clark, normales, écriture d'un fichier GLB avec squelette."""
import json
import struct
import numpy as np


def subdivise(P, F, UV, W):
    """Une subdivision Catmull-Clark. P sommets, F quads, UV (faces, 4, 2), W poids par sommet."""
    n, m = len(P), len(F)
    A = np.concatenate([P, W], 1).astype(np.float64)
    c = A[F].mean(1)                                             # centre de chaque face
    E = np.stack([F, np.roll(F, -1, 1)], 2).reshape(-1, 2)        # arêtes de chaque face
    cle = np.sort(E, 1)
    U, inv = np.unique(cle, axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    nb = np.bincount(inv, minlength=len(U))
    fac = np.repeat(np.arange(m), 4)
    sf = np.zeros((len(U), A.shape[1])); np.add.at(sf, inv, c[fac])
    mil = A[U].mean(1)
    ar = np.where((nb == 2)[:, None], (A[U].sum(1) + sf) / 4, mil)
    # anciens sommets
    val = np.bincount(F.reshape(-1), minlength=n)
    Fm = np.zeros_like(A); np.add.at(Fm, F.reshape(-1), c[fac]); Fm /= np.maximum(val, 1)[:, None]
    Rm = np.zeros_like(A); ve = np.bincount(U.reshape(-1), minlength=n)
    np.add.at(Rm, U[:, 0], mil); np.add.at(Rm, U[:, 1], mil); Rm /= np.maximum(ve, 1)[:, None]
    k = np.maximum(val, 1)[:, None]
    nv = (Fm + 2 * Rm + (k - 3) * A) / k
    bord = U[nb == 1]
    if len(bord):
        s = np.zeros_like(A); q = np.zeros(n)
        np.add.at(s, bord[:, 0], A[bord[:, 1]]); np.add.at(s, bord[:, 1], A[bord[:, 0]])
        np.add.at(q, bord[:, 0], 1); np.add.at(q, bord[:, 1], 1)
        b = q == 2
        nv[b] = A[b] * .75 + s[b] * .125
        b = (q > 0) & (q != 2); nv[b] = A[b]
    N = np.concatenate([nv, ar, c])
    ia = n + inv.reshape(m, 4); ic = n + len(U) + np.arange(m)
    G, V2 = [], []
    uc = UV.mean(1); um = (UV + np.roll(UV, -1, 1)) / 2
    for i in range(4):
        j = (i + 3) % 4
        G.append(np.stack([F[:, i], ia[:, i], ic, ia[:, j]], 1))
        V2.append(np.stack([UV[:, i], um[:, i], uc, um[:, j]], 1))
    G = np.stack(G, 1).reshape(-1, 4); V2 = np.stack(V2, 1).reshape(-1, 4, UV.shape[2])
    d = P.shape[1]
    return N[:, :d], G, V2, N[:, d:]


def normales(P, F):
    """Normale lissée de chaque sommet (faces à 3 ou 4 sommets)."""
    a = P[F[:, 2]] - P[F[:, 0]]
    b = (P[F[:, 3]] - P[F[:, 1]]) if F.shape[1] == 4 else (P[F[:, 2]] - P[F[:, 1]])
    n = np.cross(a, b) if F.shape[1] == 4 else np.cross(P[F[:, 1]] - P[F[:, 0]], a)
    N = np.zeros_like(P)
    for k in range(F.shape[1]):
        np.add.at(N, F[:, k], n)
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)


def soude_uv(P, N, W, F, UV):
    """Un sommet par couple (position, uv) : ce que la carte graphique attend."""
    cle = np.concatenate([F.reshape(-1, 1).astype(np.float64), np.round(UV.reshape(-1, 2), 6)], 1)
    U, i, inv = np.unique(cle, axis=0, return_index=True, return_inverse=True)
    v = F.reshape(-1)[i]
    return P[v], N[v], W[v], UV.reshape(-1, 2)[i], inv.reshape(F.shape)


def triangles(F):
    return F if F.shape[1] == 3 else np.concatenate([F[:, [0, 1, 2]], F[:, [0, 2, 3]]])


def quat(M):
    """Matrice 3x3 (colonnes = axes) vers quaternion x, y, z, w."""
    t = np.trace(M)
    if t > 0:
        s = np.sqrt(t + 1) * 2
        q = [(M[2, 1] - M[1, 2]) / s, (M[0, 2] - M[2, 0]) / s, (M[1, 0] - M[0, 1]) / s, s / 4]
    else:
        i = int(np.argmax(np.diag(M))); j, k = (i + 1) % 3, (i + 2) % 3
        s = np.sqrt(max(1 + M[i, i] - M[j, j] - M[k, k], 1e-12)) * 2
        q = [0, 0, 0, (M[k, j] - M[j, k]) / s]
        q[i] = s / 4; q[j] = (M[j, i] + M[i, j]) / s; q[k] = (M[k, i] + M[i, k]) / s
    q = np.array(q)
    return (q / np.linalg.norm(q)).tolist()


def ecrit_glb(chemin, os, mailles, anims=()):
    """os : liste de (nom, parent, matrice 4x4 globale). mailles : dict(nom, P, N, UV, T, J, W, mat).
    anims : liste de (nom, durée, {os: [(t, quaternion local)]})."""
    bin_ = bytearray(); vues = []; acc = []

    def ajoute(a, typ, comp, cible=None, borne=False):
        while len(bin_) % 4:
            bin_.append(0)
        v = {'buffer': 0, 'byteOffset': len(bin_), 'byteLength': a.nbytes}
        if cible:
            v['target'] = cible
        bin_.extend(a.tobytes()); vues.append(v)
        c = {'bufferView': len(vues) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
        if borne:
            c['min'] = np.atleast_1d(a.min(0)).tolist(); c['max'] = np.atleast_1d(a.max(0)).tolist()
        acc.append(c)
        return len(acc) - 1

    noms = [o[0] for o in os]; noeuds = []; glob = [np.asarray(o[2], np.float64) for o in os]
    for k, (n, p, m) in enumerate(os):
        l = np.linalg.inv(glob[p]) @ glob[k] if p >= 0 else glob[k]
        noeuds.append({'name': n, 'translation': l[:3, 3].tolist(), 'rotation': quat(l[:3, :3])})
    for k, o in enumerate(os):
        if o[1] >= 0:
            noeuds[o[1]].setdefault('children', []).append(k)
    mats, malls = [], []
    ibm = np.stack([np.linalg.inv(g).T for g in glob]).astype(np.float32)
    iib = ajoute(ibm.reshape(-1, 16), 'MAT4', 5126)
    racines = [k for k, o in enumerate(os) if o[1] < 0]
    corps = {'name': 'Squelette', 'children': racines[:]}
    noeuds.append(corps); ic = len(noeuds) - 1
    for m in mailles:
        a = {'POSITION': ajoute(m['P'].astype(np.float32), 'VEC3', 5126, 34962, True),
             'NORMAL': ajoute(m['N'].astype(np.float32), 'VEC3', 5126, 34962),
             'TEXCOORD_0': ajoute(m['UV'].astype(np.float32), 'VEC2', 5126, 34962),
             'JOINTS_0': ajoute(m['J'].astype(np.uint16), 'VEC4', 5123, 34962),
             'WEIGHTS_0': ajoute(m['W'].astype(np.float32), 'VEC4', 5126, 34962)}
        if 'C' in m:
            a['COLOR_0'] = ajoute(m['C'].astype(np.float32), 'VEC4', 5126, 34962)
        i = ajoute(m['T'].reshape(-1).astype(np.uint32), 'SCALAR', 5125, 34963)
        if m['mat'] not in mats:
            mats.append(m['mat'])
        malls.append({'name': m['nom'], 'primitives': [{'attributes': a, 'indices': i, 'material': mats.index(m['mat'])}]})
        noeuds.append({'name': m['nom'], 'mesh': len(malls) - 1, 'skin': 0}); corps['children'].append(len(noeuds) - 1)
    g = {'asset': {'version': '2.0', 'generator': 'maille.py'}, 'scene': 0, 'scenes': [{'nodes': [ic]}], 'nodes': noeuds,
         'meshes': malls, 'materials': [{'name': n, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .6}} for n in mats],
         'skins': [{'joints': list(range(len(os))), 'inverseBindMatrices': iib}],
         'accessors': acc, 'bufferViews': vues}
    if anims:
        g['animations'] = []
        for n, d, pistes in anims:
            s, c = [], []
            for o, L in pistes.items():
                t = ajoute(np.array([x[0] for x in L], np.float32), 'SCALAR', 5126, None, True)
                q = ajoute(np.array([x[1] for x in L], np.float32), 'VEC4', 5126)
                s.append({'input': t, 'output': q, 'interpolation': 'LINEAR'})
                c.append({'sampler': len(s) - 1, 'target': {'node': noms.index(o), 'path': 'rotation'}})
            g['animations'].append({'name': n, 'samplers': s, 'channels': c})
    while len(bin_) % 4:
        bin_.append(0)
    g['buffers'] = [{'byteLength': len(bin_)}]
    j = json.dumps(g, separators=(',', ':')).encode()
    j += b' ' * (-len(j) % 4)
    with open(chemin, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(j) + len(bin_)))
        f.write(struct.pack('<I4s', len(j), b'JSON') + j)
        f.write(struct.pack('<I4s', len(bin_), b'BIN\0') + bytes(bin_))


def quatre(W):
    """Garde les 4 os les plus forts de chaque sommet."""
    J = np.argsort(-W, 1)[:, :4]
    w = np.take_along_axis(W, J, 1)
    return J, w / np.maximum(w.sum(1, keepdims=True), 1e-9)
