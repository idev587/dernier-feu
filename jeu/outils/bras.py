"""Les bras du personnage : corps MakeHuman (CC0) -> maillage lisse, squelette complet des doigts, manche, GLB."""
import numpy as np
from corps import V0, UV, FB, WD, J, corps, S as SOURCES
from maille import *

R_ = 'macrodetails/caucasian-male-young'
G_ = 'macrodetails/universal-male-young-%s-averageweight'
V = corps([(R_, 1.), (G_ % 'averagemuscle', .55), (G_ % 'maxmuscle', .45), ('armslegs/l-hand-fingers-diameter-incr', .12)])
ECH = 1.78 / (V[:13380, 1].max() - V[:13380, 1].min())
TOUR = np.array([-1, 1, -1.])                            # MakeHuman regarde +z, Godot regarde -z


def m(p):
    return np.asarray(p, np.float64) * ECH * TOUR


DOIGTS = [(d, q) for d in range(1, 6) for q in range(1, 4)]
NOMS = ['epaule', 'bras', 'avant', 'avant2', 'main'] + [f'd{d}{q}' for d, q in DOIGTS]
PAR = {'epaule': -1, 'bras': 0, 'avant': 1, 'avant2': 2, 'main': 3}
for d, q in DOIGTS:
    PAR[f'd{d}{q}'] = 4 if q == 1 else NOMS.index(f'd{d}{q - 1}')


def un(v):
    return v / np.linalg.norm(v)


def rep(y, z):
    """Repère : Y le long de l'os, Z vers le dos de la main, X l'axe de pliure."""
    y = un(y); x = un(np.cross(y, z)); return np.stack([x, y, np.cross(x, y)], 1)


pt = lambda b, e='head': m(J(V, f'{b}.L____{e}'))
ep, cou, poi = pt('upperarm01'), pt('lowerarm01'), pt('wrist')
k = {(d, q): pt(f'finger{d}-{q}') for d, q in DOIGTS}
bout = {d: pt(f'finger{d}-3', 'tail') for d in range(1, 6)}
yM = un(k[3, 1] - poi)
lat = k[2, 1] - k[5, 1]                                   # du petit doigt vers l'index
dos = np.cross(yM, un(lat))
# le dos de la main est du côté opposé à la pliure des doigts
creux = (bout[3] + bout[2] + bout[4]) / 3 - (k[3, 1] + yM * np.linalg.norm(bout[3] - k[3, 1]))
if dos @ creux > 0:
    dos = -dos
dos = un(dos - yM * (dos @ yM))
OS = {}


def os_(n, o, y, z):
    M = np.eye(4); M[:3, :3] = rep(y, z); M[:3, 3] = o; OS[n] = M


hx = un(np.cross(cou - ep, poi - cou))                    # charnière du coude
zb = np.cross(un(cou - ep), hx)
os_('epaule', ep, cou - ep, zb); os_('bras', ep, cou - ep, zb)
os_('avant', cou, poi - cou, dos); os_('avant2', cou + (poi - cou) * .5, poi - cou, dos); os_('main', poi, yM, dos)
for d in range(1, 6):
    ch = [k[d, 1], k[d, 2], k[d, 3], bout[d]]
    for q in range(1, 4):
        y = ch[q] - ch[q - 1]
        if d > 1:
            z = dos + un(lat) * {2: .10, 3: .02, 4: -.06, 5: -.16}[d]
        else:                                             # le pouce est tourné d'environ 60 degrés
            z = un(lat) * .80 + dos * .62
        os_(f'd{d}{q}', ch[q - 1], y, z)
L_OS = [(n, PAR[n], OS[n]) for n in NOMS]

# ---- poids ----
W = np.zeros((len(V0), len(NOMS)))
for b, (i, p) in WD.items():
    if not b.endswith('.L'):
        continue
    n = b[:-2]
    if n.startswith('upperarm'):
        W[i, 1] += p
    elif n == 'lowerarm01':
        W[i, 2] += p
    elif n == 'lowerarm02':
        W[i, 3] += p
    elif n.startswith(('wrist', 'metacarpal')):
        W[i, 4] += p
    elif n.startswith('finger'):
        W[i, NOMS.index(f'd{n[6]}{n[8]}')] += p
FA = np.array([[a for a, _ in q] for q in FB]); FU = np.array([[b for _, b in q] for q in FB])
P = m(V)
peau = W[:, 2:].sum(1)[FA].min(1) > .5


# faces de chaque ongle dans le maillage de base, de la racine vers le bout (gauche, droite)
ONG = {1: [[9038, 9039], [9037, 9036], [9034, 9035]],
       2: [[8364, 9085], [9084, 8365], [8363, 8362], [8360, 8361], [9236, 9237]],
       3: [[8550, 9123], [9122, 8551], [8549, 8548], [8546, 8547], [9274, 9275]],
       4: [[8736, 9161], [9160, 8737], [8735, 8734], [8732, 8733], [9312, 9313]],
       5: [[8922, 9199], [9198, 8923], [8921, 8920], [8918, 8919], [9350, 9351]]}
_nf = normales(P, FA)
NONG = {d: _nf[FA[np.array(r[:3]).reshape(-1)]].mean((0, 1)) for d, r in ONG.items()}
for d in range(1, 6):                                      # chaque doigt plie selon son ongle
    for q in range(1, 4):
        M = OS[f'd{d}{q}']; w = {1: .35, 2: .7, 3: 1.}[q] if d > 1 else {1: .5, 2: .9, 3: 1.}[q]
        M[:3, :3] = rep(M[:3, 1], M[:3, 2] * (1 - w) + un(NONG[d]) * w)


def coins_ongles():
    c = np.zeros((len(FA), 4, 3))
    for d, rangs in ONG.items():
        M = OS[f'd{d}3']; ys = []
        for r in rangs:
            v = (P[FA[r]].reshape(-1, 3) - M[:3, 3]) @ M[:3, :3]; ys += [v[:, 1].min(), v[:, 1].max()]
        y0, y1 = min(ys), max(ys)
        for r in rangs:
            for i, f in enumerate(r):
                v = (P[FA[f]] - M[:3, 3]) @ M[:3, :3]; m_ = v[:, 0].mean()
                c[f, :, 0] = np.where((v[:, 0] > m_) == (i == 0), .5, float(i)); c[f, :, 1] = (v[:, 1] - y0) / (y1 - y0); c[f, :, 2] = 1
    return c


CO = coins_ongles()


def sous(sel, n):
    f = FA[sel]; u = np.concatenate([UV[FU[sel]].astype(np.float64), CO[sel]], 2)
    i, g = np.unique(f, return_inverse=True); g = g.reshape(f.shape)
    p, w = P[i], W[i]
    for _ in range(n):
        p, g, u, w = subdivise(p, g, u, w)
    w = np.maximum(w, 0); w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    return p, g, u, w


def range_uv(u):
    """La main remplit l'image, l'avant-bras se loge dans le coin libre."""
    r = u.copy(); c = u.mean(1); tr = []
    av = c[:, 1] > .4                                      # îlot de l'avant-bras
    for s, (x, y, L) in ((~av, (.004, .003, .992)), (av, (.004, .742, .250))):
        q = u[s][..., :2].reshape(-1, 2).copy(); q[:, 1] = -q[:, 1]
        o = q.min(0); q = q - o; e = L / q.max(); r[s, :, :2] = (q * e + (x, y)).reshape(-1, 4, 2)
        tr.append((o, e, (x, y)))
    return r, av, tr


# ---- la manche retroussée ----
def bruit(x, y, g=0):
    """Bruit doux 2D, périodique en y (y de 0 à 1, une dizaine de cases)."""
    r = np.random.default_rng(g).random((64, 64)); n = 10
    y = y * n; i, j = np.floor(x).astype(int), np.floor(y).astype(int); a, b = x - i, y - j
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b); q = lambda u, v: r[u % 64, v % n]
    return (q(i, j) * (1 - a) + q(i + 1, j) * a) * (1 - b) + (q(i, j + 1) * (1 - a) + q(i + 1, j + 1) * a) * b


def lisse(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def manche(fin=.925, na=112):
    """Tube de tissu autour du bras, avec des plis au coude et un revers roulé. Renvoie P, F, UV, W, C."""
    from scipy.spatial import cKDTree
    sel = W.sum(1)[FA].min(1) > .6
    p, g, _, w = sous(sel, 1)
    L1, L2 = np.linalg.norm(cou - ep), np.linalg.norm(poi - cou)
    kd = cKDTree(p)
    # profil : (longueur le long du bras en m, écart au bras en m, plis)
    bas = L1 + L2 * fin
    s_ = list(np.linspace(-.02, bas - .052, 150)); dr = [None] * len(s_)
    rev = [(-.050, 7.4), (-.0485, 6.0), (-.047, 5.9), (-.0455, 7.6), (-.040, 8.1), (-.030, 8.2), (-.020, 8.0), (-.010, 7.8), (-.0062, 7.7), (-.0052, 7.0), (-.0042, 7.0), (-.0032, 7.6),
           (-.0012, 7.3), (0, 6.2), (-.0008, 4.9), (-.004, 4.2), (-.014, 3.6), (-.034, 3.0)]
    for a, b in rev:
        s_.append(bas + a); dr.append(b / 1000)
    n = len(s_); th = np.arange(na + 1) / na
    y1, y2 = un(cou - ep), un(poi - cou)
    A = np.zeros((n, na + 1, 3)); C = np.ones((n, na + 1)); lon = np.zeros(n)
    xb, zb_ = hx, None
    for i, s in enumerate(s_):
        t = lisse(L1 - .07, L1 + .07, s); y = un(y1 * (1 - t) + y2 * t)
        c = ep + y1 * s if s < L1 else cou + y2 * (s - L1)
        z = un(np.cross(hx, y)); x = np.cross(y, z)
        a = th * 2 * np.pi; di = np.cos(a)[:, None] * z + np.sin(a)[:, None] * x
        # rayon de la peau : avance vers la surface
        r = np.full(na + 1, .035)
        for _ in range(12):
            q = c + di * r[:, None]; dd, ii = kd.query(q, k=6); m_ = p[ii].mean(1); r = r + ((m_ - q) * di).sum(1) * .8
        r = np.clip(r, .018, .075)
        r = .5 * r + .5 * np.convolve(np.concatenate([r[-13:-1], r, r[1:13]]), np.ones(25) / 25, 'valid')
        if dr[i] is None:
            coude = np.exp(-((s - L1) / .055) ** 2); tas = lisse(bas - .13, bas - .055, s)
            f1 = 1 - np.abs(2 * bruit(np.full(na + 1, s * 34) + 1.6 * np.sin(a + 1), th, 1) - 1); f2 = 1 - np.abs(2 * bruit(np.full(na + 1, s * 62) - 2.2 * np.cos(a), th, 2) - 1)
            f3 = bruit(np.full(na + 1, s * 13), th, 3) - .5
            pli = (f1 ** 1.7 * .0070 * (.35 + .9 * coude + .30 * tas) + f2 ** 1.8 * .0026 * (.4 + .6 * coude + .35 * tas) + f3 * .006 * (1 - .5 * tas) - .0012 * tas)
            r = r + .0085 + .0035 * (1 - t) + pli; C[i] = .62 + .38 * np.clip(pli / .006, 0, 1)
        else:
            pli = (bruit(np.full(na + 1, s * 20), th, 5) - .5) * .0030 * (1 if i < n - 6 else .4); r = r + dr[i] + pli
            C[i] = {151: .55, 152: .55, 159: .7, 160: .7, 163: .7, 164: .4, 165: .25, 166: .2, 167: .15}.get(i, 1)
        A[i] = c + di * r[:, None]
    A[:, -1] = A[:, 0]; lon = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(A, axis=0), axis=2).mean(1))])
    I = np.arange(n * (na + 1)).reshape(n, na + 1)
    F = np.stack([I[:-1, :-1], I[:-1, 1:], I[1:, 1:], I[1:, :-1]], 2).reshape(-1, 4)
    PP = A.reshape(-1, 3)
    # raccord : la normale est la même des deux côtés de la couture
    F0 = np.where(F % (na + 1) == na, F - na, F); N = normales(PP, F0); N = N.reshape(n, na + 1, 3); N[:, -1] = N[:, 0]; N = N.reshape(-1, 3)
    cen = np.repeat(np.array([ep + y1 * s if s < L1 else cou + y2 * (s - L1) for s in s_]), na + 1, 0)
    if ((PP - cen) * N)[:100 * (na + 1)].sum() < 0:
        F = F[:, ::-1]; N = -N
    UVm = np.stack([np.tile(th * 4, n), np.repeat(lon / .075, na + 1)], 1)
    dd, ii = kd.query(PP, k=24); wm = w[ii].mean(1); wm[:, 5:] = 0; wm /= wm.sum(1, keepdims=True)
    col = np.repeat(C.reshape(-1, 1), 4, 1); col[:, 3] = 1
    return PP, N, F, UVm, wm, col


def exporte(chemin):
    p, g, u, w = sous(peau, 2); u, _, _ = range_uv(u); n = normales(p, g)
    # on enlève la peau cachée sous la manche
    t = (p - cou) @ un(poi - cou) / np.linalg.norm(poi - cou); g_ = t[g].max(1) > .80; g, u = g[g_], u[g_]
    a, b, c, d, f = soude_uv(p, n, w, g, u[..., :2]); Tm = triangles(f)
    ut, inv = np.unique(Tm, return_inverse=True); a, b, c, d, Tm = a[ut], b[ut], c[ut], d[ut], inv.reshape(Tm.shape)
    mp, mn, mf, mu, mw, mc = manche(); mt = triangles(mf)
    S = np.array([-1, 1, 1.]); os_l, mailles = [], []
    for cote, mir in (('G', False), ('D', True)):
        dec = len(os_l)
        for nom in NOMS:
            M = OS[nom].copy()
            if mir:
                M[:3, 3] = M[:3, 3] * S; M[:3, :3] = rep(M[:3, 1] * S, M[:3, 2] * S)
            os_l.append((f'{nom}_{cote}', PAR[nom] + dec if PAR[nom] >= 0 else -1, M))
        for nom, P_, N_, W_, U_, T_, C_ in (('mains', a, b, c, d, Tm, None), ('manche', mp, mn, mw, mu, mt, mc)):
            J_, w4 = quatre(W_); s = S if mir else 1.; T2 = T_[:, ::-1] if mir else T_
            q = dict(nom=f'{nom}_{cote}', P=P_ * s, N=N_ * s, UV=U_, T=T2, J=J_ + dec, W=w4, mat='peau' if nom == 'mains' else 'tissu')
            if C_ is not None:
                q['C'] = C_
            mailles.append(q)
    ecrit_glb(chemin, os_l, mailles)
    print('bras :', sum(len(m['P']) for m in mailles), 'sommets')


if __name__ == '__main__':
    exporte('/home/claude/jeu/personnage/bras.glb')
