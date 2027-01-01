"""De la sculpture au modèle du jeu : peau allégée, dépliage, squelette, poils, images."""
import fast_simplification, xatlas, json, sys
from sculpte import *
from scipy.sparse import coo_matrix, diags
sys.path.insert(0, '/home/claude/depot/jeu/outils')
from maille import ecrit_glb, quatre


def allege(P, F, cible, agr=5.):
    a, b = fast_simplification.simplify(P.astype('f4'), F.astype('i4'), target_count=int(cible), agg=agr)
    k = np.unique(b); m = np.full(len(a), -1); m[k] = np.arange(len(k)); return a[k].astype('f8'), m[b].astype('i8')


def occlusion(P, N, F, n=72, H=640):
    """Combien de ciel chaque point voit, en regardant la bête depuis toutes les directions."""
    g = (1 + 5 ** .5) / 2; i = np.arange(n) + .5; y = 1 - 2 * i / n * .92; r = np.sqrt(1 - y * y); a = 2 * np.pi * i / g
    D = np.stack([r * np.cos(a), y, r * np.sin(a)], 1); s = np.zeros(len(P)); w = np.zeros(len(P)); t = np.ptp(P, 0).max() * 1.2; e = H / t; c = (P.min(0) + P.max(0)) / 2
    for d in D:
        x = un(np.cross(d, [.31, .2, .93])); z = np.cross(d, x); q = P - c; X = q @ x * e + H / 2; Y = q @ z * e + H / 2; Z = -(q @ d)
        zb, _, _ = _trame_(X, Y, Z, F, H, H); co = N @ d; ok = co > .05
        v = Z <= zb[np.clip(Y.astype(int), 0, H - 1), np.clip(X.astype(int), 0, H - 1)] + 2.2 / e
        p = co * (1.0 if d[1] > 0 else .55); s[ok] += (v * p)[ok]; w[ok] += p[ok]
    return s / np.maximum(w, 1e-6)


import sculpte
_trame_ = sculpte._trame


def voisins(n, F):
    E = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); E = np.concatenate([E, E[:, ::-1]])
    A = coo_matrix((np.ones(len(E)), (E[:, 0], E[:, 1])), (n, n)).tocsr(); A.data[:] = 1
    return diags(1 / np.maximum(np.asarray(A.sum(1)).ravel(), 1)) @ A


def poids(P, F, os, diffuse):
    """os : liste de (nom, segments [(a, b, rayon)], filtre(P) → bool). Chaque point prend l'os le plus proche, puis on fond en suivant la peau.
    diffuse : [(tours, masque)]"""
    D = np.full((len(P), len(os)), 1e9)
    for i, (_, segs, filtre) in enumerate(os):
        for a, b, r in segs:
            a, b = np.array(a, 'f8'), np.array(b, 'f8'); t = np.clip(((P - a) @ (b - a)) / max((b - a) @ (b - a), 1e-9), 0, 1)
            D[:, i] = np.minimum(D[:, i], np.linalg.norm(P - a - t[:, None] * (b - a), axis=1) / r)
        if filtre is not None: D[~filtre(P), i] = 1e9
    W = np.eye(len(os))[D.argmin(1)]; A = voisins(len(P), F)
    for tours, m in diffuse:
        m = np.ones(len(P), bool) if m is None else m; M = m[:, None] * .75
        for _ in range(tours): W = W * (1 - M) + (A @ W) * M
    return W


def deplie(P, F, N, taille, marge=6):
    """Dépliage en îlots. Rend les points dédoublés aux coutures : (index d'origine, faces, uv)."""
    at = xatlas.Atlas(); at.add_mesh(P.astype('f4'), F.astype('u4'), N.astype('f4'))
    c = xatlas.ChartOptions(); c.max_cost = 6.; c.normal_deviation_weight = 1.2; c.roundness_weight = .01; c.straightness_weight = 3.; c.normal_seam_weight = 1.; c.max_iterations = 3
    o = xatlas.PackOptions(); o.resolution = taille; o.padding = marge; o.bilinear = True; o.rotate_charts = True
    at.generate(c, o); v, f, uv = at[0]; return v.astype('i8'), f.astype('i8'), uv


def etale(im, ok, n=12):
    """Déborde les couleurs hors des îlots, pour que les bords restent propres."""
    im = im.astype('f4').copy(); ok = ok.copy()
    for _ in range(n):
        k = np.ones((3, 3), 'f4'); w = cv2.filter2D(ok.astype('f4'), -1, k, borderType=cv2.BORDER_CONSTANT); s = cv2.filter2D(im * (ok if im.ndim == 2 else ok[..., None]), -1, k, borderType=cv2.BORDER_CONSTANT)
        if s.ndim < im.ndim: s = s[..., None]
        nv = (~ok) & (w > 0); im[nv] = s[nv] / (w[nv] if im.ndim == 2 else w[nv][:, None]); ok |= nv
    return im


class Cuisson:
    """Pour chaque point de l'image : où il est sur la bête, et vers où vont « droite » et « bas » de l'image."""
    def __init__(s, P, N, F, uv, n):
        s.n = n; zb, i, b = _trame_(uv[:, 0] * n, uv[:, 1] * n, np.zeros(len(P)), F, n, n)
        s.ok = i >= 0; s.f = F[np.maximum(i, 0)]; s.b = b
        s.P = s.lit(P); s.N = un(s.lit(N)); s.P[~s.ok] = 0
        a, b_, c = F.T; e1, e2 = P[b_] - P[a], P[c] - P[a]; d1, d2 = uv[b_] - uv[a], uv[c] - uv[a]; de = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]; de = np.where(np.abs(de) < 1e-12, 1e-12, de)
        s.U = ((e1 * d2[:, 1:] - e2 * d1[:, 1:]) / de[:, None])[np.maximum(i, 0)] / n         # mètres pour un point vers la droite
        s.V = ((e2 * d1[:, :1] - e1 * d2[:, :1]) / de[:, None])[np.maximum(i, 0)] / n

    def lit(s, A): return (A[s.f] * (s.b[..., None] if A.ndim > 1 else s.b)).sum(2)

    def vers_image(s, D):
        """Une direction dans l'espace → de combien de points on avance dans l'image, par mètre."""
        uu = (s.U ** 2).sum(-1); vv = (s.V ** 2).sum(-1); uv = (s.U * s.V).sum(-1); du = (D * s.U).sum(-1); dv = (D * s.V).sum(-1); de = np.maximum(uu * vv - uv * uv, 1e-16)
        return np.stack([(du * vv - dv * uv) / de, (dv * uu - du * uv) / de], -1)

    def normale(s, h):
        """Relief (en mètres) → image de normales."""
        h = etale(h, s.ok, 8); gx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=3) / 8; gy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=3) / 8
        lu = np.maximum(np.linalg.norm(s.U, axis=-1), 1e-6); lv = np.maximum(np.linalg.norm(s.V, axis=-1), 1e-6)
        n = un(np.stack([-gx / lu, gy / lv, np.ones_like(h)], -1)); n[~s.ok] = [0, 0, 1]; return n


@nb.njit(cache=True)
def _poils(ok, D, long, n, graine, ton, haut):
    """Dessine n poils un par un, en suivant le sens du pelage ; le dernier posé recouvre les autres."""
    np.random.seed(graine); H, W = ok.shape
    for _ in range(n):
        x = np.random.random() * W; y = np.random.random() * H; i, j = int(y), int(x)
        if not ok[i, j]: continue
        l = long[i, j] * (.6 + .8 * np.random.random())
        if l <= 0: continue
        c = np.random.normal() * .16; t0 = .5 + np.random.normal() * .17; h0 = np.random.random(); m = 24; an = np.random.normal() * .16
        for k in range(m):
            i, j = int(y), int(x)
            if i < 0 or j < 0 or i >= H or j >= W or not ok[i, j]: break
            f = k / m; a = (1 - f) ** .5 * .85; v = t0 + (f - .35) * .22
            ton[i, j] = ton[i, j] * (1 - a) + v * a; haut[i, j] = haut[i, j] * (1 - a) + (h0 * .6 + f * .5) * a
            dx, dy = D[i, j, 0], D[i, j, 1]; q = an + c * f; dx, dy = dx - dy * q, dy + dx * q
            x += dx * l / m; y += dy * l / m


def poils(c, sens, long, n, graine=1):
    """sens : direction du pelage en chaque point (espace), long : longueur en mètres."""
    ton = np.full(c.ok.shape, .5, 'f4'); haut = np.full(c.ok.shape, .2, 'f4'); d = un(sens - c.N * (sens * c.N).sum(-1, keepdims=True))
    _poils(c.ok, c.vers_image(d).astype('f4'), long.astype('f4'), n, graine, ton, haut); return ton, haut


def bruit3(p, graine):
    """Bruit doux dans l'espace, de 0 à 1 environ."""
    r = np.random.default_rng(graine); t = r.random((64, 64, 64), 'f4'); from scipy.ndimage import map_coordinates
    return map_coordinates(t, np.moveaxis(p % 64, -1, 0), order=1, mode='grid-wrap')


def nuage(p, graine, oct=4):
    s = 0; a = .5; t = 0
    for o in range(oct): s = s + a * bruit3(p * 2 ** o + 7.3 * o, graine + o); t += a; a *= .5
    return s / t
