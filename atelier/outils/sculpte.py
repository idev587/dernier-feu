"""Boîte à outils pour sculpter une bête : des formes lisses fondues dans un volume, puis une peau.
Repère de travail : x sur le côté, y vers le haut, z vers l'arrière (la bête regarde vers -z, comme dans Godot). Mètres."""
import numpy as np, numba as nb, cv2
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator, CubicSpline
from skimage.measure import marching_cubes


def un(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


class Volume:
    """Un champ de distances sur une grille."""
    def __init__(s, bas, haut, pas):
        s.bas = np.array(bas, 'f4'); s.pas = pas
        s.n = np.ceil((np.array(haut) - s.bas) / pas).astype(int) + 1
        s.d = np.full(s.n, 9., 'f4')

    def boite(s, bas, haut):
        a = np.clip(np.floor((bas - s.bas) / s.pas).astype(int), 0, s.n - 1); b = np.clip(np.ceil((haut - s.bas) / s.pas).astype(int) + 1, a + 1, s.n)
        c = tuple(slice(i, j) for i, j in zip(a, b))
        g = np.stack(np.meshgrid(*[s.bas[k] + s.pas * np.arange(a[k], b[k], dtype='f4') for k in range(3)], indexing='ij'), -1)
        return c, g

    def unit(s, c, f, k):
        a = s.d[c]; h = np.maximum(k - np.abs(a - f), 0) / k
        s.d[c] = np.minimum(a, f) - h * h * h * k / 6 if k > 0 else np.minimum(a, f)

    def creuse(s, c, f, k):
        a = s.d[c]; h = np.maximum(k - np.abs(a + f), 0) / k
        s.d[c] = np.maximum(a, -f) + h * h * h * k / 6

    def tube(s, P, lat, haut, bas=None, k=.03, n=2., vers=(0, 1, 0), miroir=False, creuse=False, rond=True):
        """Un tuyau le long d'une courbe. lat, haut, bas : demi-largeurs à chaque point (haut et bas dans le sens de « vers »)."""
        P = np.array(P, 'f8'); m = len(P); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
        lat = np.broadcast_to(np.array(lat, 'f8'), m); haut = np.broadcast_to(np.array(haut, 'f8'), m); bas = haut if bas is None else np.broadcast_to(np.array(bas, 'f8'), m)
        q = np.linspace(0, t[-1], max(24, int(t[-1] / s.pas / 1.5)))
        C = (CubicSpline(t, P, bc_type='natural')(q) if m > 2 else np.stack([np.interp(q, t, P[:, i]) for i in range(3)], 1))
        I = [PchipInterpolator(t, v)(q) if m > 2 else np.interp(q, t, v) for v in (lat, haut, bas)]
        T = un(np.gradient(C, axis=0)); V = np.broadcast_to(np.array(vers, 'f8'), C.shape); V = un(V - T * (V * T).sum(1, keepdims=True)); L = np.cross(T, V)
        r = max(max(x) for x in I); mg = r + k + s.pas * 3
        for sens in ((1, -1) if miroir else (1,)):
            C2, T2, V2, L2 = [a * np.array([sens, 1, 1]) for a in (C, T, V, L)]
            c, g = s.boite(C2.min(0) - mg, C2.max(0) + mg); p = g.reshape(-1, 3)
            i = cKDTree(C2).query(p, workers=-1)[1]
            pq = t[-1] / (len(C2) - 1)
            for _ in range(2):                                                # entre deux points de la courbe, on glisse : pas d'escaliers
                e = p - C2[i]; x = np.clip(i + (e * T2[i]).sum(1) / pq, 0, len(C2) - 1); i = np.round(x).astype(int)
            a_ = np.minimum(x.astype(int), len(C2) - 2); fr = (x - a_)[:, None]; en = lambda A: A[a_] * (1 - fr) + A[a_ + 1] * fr
            e = p - en(C2); Tx, Vx, Lx = [un(en(A)) for A in (T2, V2, L2)]; Ix = [en(A[:, None])[:, 0] for A in I]
            av = (e * Tx).sum(1); v = (e * Vx).sum(1); l = (e * Lx).sum(1)
            w = np.maximum(Ix[0], 1e-4); h = np.maximum(np.where(v > 0, Ix[1], Ix[2]), 1e-4)
            a0 = np.abs(l / w); a1 = np.abs(v / h)
            bout = np.minimum(w, h) * (1. if rond else .35)                      # les bouts sont arrondis
            a2 = np.abs(av / bout)
            k0 = (a0 ** n + a1 ** n + a2 ** n) ** (1 / n)
            k1 = np.sqrt((a0 / w) ** 2 + (a1 / h) ** 2 + (a2 / bout) ** 2)
            f = (k0 * (k0 - 1) / np.maximum(k1, 1e-4)).reshape(g.shape[:3]).astype('f4')
            (s.creuse if creuse else s.unit)(c, f, k)
        return s

    def boule(s, c, r, k=.03, tourne=(0, 0, 0), miroir=False, creuse=False):
        """Un ellipsoïde. tourne : degrés autour de x, y, z."""
        R = rot(*tourne); r = np.array(r, 'f8')
        for sens in ((1, -1) if miroir else (1,)):
            M = np.diag([sens, 1, 1.]); ce = np.array(c) * [sens, 1, 1]; mg = r.max() + k + s.pas * 3
            q, g = s.boite(ce - mg, ce + mg); p = ((g - ce) @ M) @ R
            k0 = np.linalg.norm(p / r, axis=-1); k1 = np.linalg.norm(p / r ** 2, axis=-1)
            (s.creuse if creuse else s.unit)(q, (k0 * (k0 - 1) / np.maximum(k1, 1e-4)).astype('f4'), k)
        return s

    def gonfle(s, c, r, combien, miroir=True, tourne=(0, 0, 0)):
        """Pousse (ou creuse) doucement la peau autour d'un point."""
        R = rot(*tourne); r = np.array(r, 'f8') * np.ones(3)
        for sens in ((1, -1) if miroir else (1,)):
            ce = np.array(c) * [sens, 1, 1]; q, g = s.boite(ce - r.max() * 2.6, ce + r.max() * 2.6)
            p = ((g - ce) * [sens, 1, 1]) @ R / r
            s.d[q] -= (combien * np.exp(-(p ** 2).sum(-1))).astype('f4')
        return s

    def peau(s):
        v, f, _, _ = marching_cubes(s.d, 0., spacing=(s.pas,) * 3)
        P = v + s.bas; F = f.astype(np.int64)
        if np.einsum('ij,ij->', P[F[:, 0]], np.cross(P[F[:, 1]], P[F[:, 2]])) < 0: F = F[:, ::-1]
        return P, F

    def lit(s, p, champ=None):
        from scipy.ndimage import map_coordinates
        return map_coordinates(s.d if champ is None else champ, ((p - s.bas) / s.pas).T, order=1, mode='nearest')


def rot(ax, ay, az):
    a, b, c = np.radians([ax, ay, az]); X = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    Y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]]); Z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return Y @ X @ Z


def normales(P, F):
    a = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); N = np.zeros_like(P)
    for k in range(3): np.add.at(N, F[:, k], a)
    return un(N)


def lisse(P, F, tours=6, l=.5, m=-.52):
    """Adoucit sans rétrécir (Taubin)."""
    from scipy.sparse import coo_matrix, diags
    n = len(P); E = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); E = np.concatenate([E, E[:, ::-1]])
    A = coo_matrix((np.ones(len(E)), (E[:, 0], E[:, 1])), (n, n)).tocsr(); A.data[:] = 1; A = diags(1 / np.maximum(A.sum(1).A1 if hasattr(A.sum(1), 'A1') else np.asarray(A.sum(1)).ravel(), 1)) @ A
    for _ in range(tours):
        P = P + l * (A @ P - P); P = P + m * (A @ P - P)
    return P, A


@nb.njit(cache=True)
def _trame(X, Y, Z, F, H, W):
    zb = np.full((H, W), 1e9); id_ = np.full((H, W), -1); ba = np.zeros((H, W, 3))
    for t in range(len(F)):
        a, b, c = F[t]; x0, y0, x1, y1, x2, y2 = X[a], Y[a], X[b], Y[b], X[c], Y[c]
        d = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if d == 0: continue
        for y in range(max(0, int(min(y0, y1, y2))), min(H - 1, int(max(y0, y1, y2)) + 1) + 1):
            for x in range(max(0, int(min(x0, x1, x2))), min(W - 1, int(max(x0, x1, x2)) + 1) + 1):
                px = x + .5; py = y + .5
                u = ((px - x0) * (y2 - y0) - (x2 - x0) * (py - y0)) / d; v = ((x1 - x0) * (py - y0) - (px - x0) * (y1 - y0)) / d
                if u < -1e-4 or v < -1e-4 or u + v > 1.0001: continue
                z = Z[a] * (1 - u - v) + Z[b] * u + Z[c] * v
                if z < zb[y, x]: zb[y, x] = z; id_[y, x] = t; ba[y, x, 0] = 1 - u - v; ba[y, x, 1] = u; ba[y, x, 2] = v
    return zb, id_, ba


def vue(P, F, N, C=None, lacet=0, tangage=8, W=700, H=560, centre=None, large=None, fil=False):
    """Une image d'aperçu : lumière rasante, ciel, et ombre dans les creux."""
    R = rot(0, lacet, 0) @ rot(0, 0, 0); q = (P - (P.min(0) + P.max(0)) / 2 if centre is None else P - np.array(centre)) @ R
    t = np.radians(tangage); q = np.stack([q[:, 0], q[:, 1] * np.cos(t) - q[:, 2] * np.sin(t), q[:, 1] * np.sin(t) + q[:, 2] * np.cos(t)], 1)
    n = N @ R; n = np.stack([n[:, 0], n[:, 1] * np.cos(t) - n[:, 2] * np.sin(t), n[:, 1] * np.sin(t) + n[:, 2] * np.cos(t)], 1)
    e = W / (large or max(np.ptp(q[:, 0]), np.ptp(q[:, 1]) * W / H) * 1.08)
    zb, i, b = _trame(q[:, 0] * e + W / 2, H / 2 - q[:, 1] * e, -q[:, 2], F.astype(np.int64), H, W)
    ok = i >= 0; f = F[np.maximum(i, 0)]; nn = un((n[f] * b[..., None]).sum(2))
    c = (C[f] * b[..., None]).sum(2) if C is not None else np.full((H, W, 3), .62)
    l = un(np.array([-.55, .65, .55])); li = np.clip(nn @ l, 0, 1) * .95 + (.5 + .5 * nn[..., 1]) * .28 + np.clip(nn @ un(np.array([.9, .1, .3])), 0, 1) * .12
    z = np.where(ok, zb, np.nan); z2 = np.where(ok, zb, np.nanmax(z) if ok.any() else 0); oc = np.clip((z2 - cv2.GaussianBlur(z2, (0, 0), W / 110)) * 9, 0, .55)
    im = np.clip(c * (li * (1 - oc))[..., None], 0, 1) ** (1 / 2.0); im[~ok] = [.80, .84, .88]
    return (im * 255).astype('uint8')[..., ::-1]
