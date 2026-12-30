"""Matières du sol qui manquaient : sable ondulé, galets, feuilles mortes, et les petites vagues de l'eau. Images qui se répètent sans couture."""
import numpy as np, cv2
from scipy.spatial import cKDTree
S = '/home/claude/depot/jeu/monde/carte/'; n = 1024
y, x = np.mgrid[0:n, 0:n] / n


def bruit(sx, sy, g):
    b = np.random.default_rng(g).normal(size=(n, n)).astype(np.float32); f = np.fft.rfft2(b); ky = np.fft.fftfreq(n)[:, None]; kx = np.fft.rfftfreq(n)[None]; f *= np.exp(-2 * np.pi ** 2 * ((kx * sx) ** 2 + (ky * sy) ** 2)); b = np.fft.irfft2(f, (n, n)); return (b - b.mean()) / b.std()


def ecris(nom, h, c, rug, raide):
    """couleur + hauteur (a), relief + rugosité (a), comme la mousse et la terre."""
    f = lambda v: np.uint8(np.clip(v, 0, 1) * 255 + .5); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * raide; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * raide; N = np.dstack([-gx, -gy, np.ones_like(gx)]); N /= np.linalg.norm(N, axis=2, keepdims=True)
    cv2.imwrite(S + nom + '_couleur.png', np.dstack([f(np.clip(c, 0, 1) ** (1 / 2.2))[..., ::-1], f(h)])); cv2.imwrite(S + nom + '_relief.png', np.dstack([f(N * .5 + .5)[..., ::-1], f(np.broadcast_to(rug, (n, n)))]))


# sable : des rides de vent un peu tordues, des grains, quelques éclats de coquillage
t = bruit(60, 60, 1) * .10 + bruit(24, 24, 2) * .035; p = (y * 15 + np.sin(x * 2 * np.pi * 2 + 1) * .22 + t * 2.2) % 1; ri = np.where(p < .68, p / .68, 1 - (p - .68) / .32); ri = ri * ri * (3 - 2 * ri); am = np.clip(.75 + .35 * bruit(70, 70, 3), .15, 1.2); gr = bruit(.8, .8, 4)
h = np.clip(.30 + .42 * ri * am + .035 * gr + .05 * bruit(30, 30, 5), 0, 1); c = np.array([.60, .455, .285]) * (1 + .07 * gr + .06 * bruit(45, 45, 6) + .12 * (ri * am - .4))[..., None]; ec = bruit(1.4, 1.4, 7) > 3.5; c[ec] = [.80, .74, .64]; ecris('sable', h, c, .86, 9.)


# galets : des pierres rondes de toutes les couleurs, serrées les unes contre les autres
def galets(nb, g):
    r = np.random.default_rng(g); C = r.random((nb, 2)); T = np.vstack([C + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    for _ in range(14):                                       # on les écarte pour des tailles régulières
        d, k = cKDTree(T).query(C, 5); C = (C + sum((C - T[k[:, m]]) / (d[:, m:m + 1] + 1e-6) * np.maximum(1 / np.sqrt(nb) - d[:, m:m + 1], 0) for m in range(1, 5)) * .35) % 1; T = np.vstack([C + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    q = np.stack([x + bruit(16, 16, g + 1) * .004, y + bruit(16, 16, g + 2) * .004], -1).reshape(-1, 2); d, k = cKDTree(T).query(q, 2); b = (d[:, 1] - d[:, 0]) * np.sqrt(nb); return np.clip(b.reshape(n, n), 0, 1), (k[:, 0] % nb).reshape(n, n), r
b, k, r = galets(330, 11); b2, k2, r2 = galets(2300, 12); dome = np.sqrt(np.clip(1 - (1 - np.clip(b * 1.5, 0, 1)) ** 2, 0, 1)); d2 = np.sqrt(np.clip(1 - (1 - np.clip(b2 * 1.6, 0, 1)) ** 2, 0, 1)) * .34; ha = r.uniform(.55, 1.05, 330)[k]; gros = dome * ha; m = gros > d2 + .10; h = np.where(m, gros, d2)
pal = np.array([[.27, .25, .23], [.36, .33, .29], [.20, .20, .21], [.42, .36, .28], [.30, .27, .25], [.24, .22, .19], [.48, .45, .40]]); c = np.where(m[..., None], pal[r.integers(0, 7, 330)][k], pal[r2.integers(0, 7, 2300)][k2] * .8) * (1 + .10 * bruit(2, 2, 13) + .08 * bruit(9, 3, 14))[..., None] * (.35 + .70 * np.clip(h * 1.5, 0, 1))[..., None]; ecris('galets', h, c, .62, 11.)

# litière de forêt : feuilles brunes et rousses éparpillées sur la terre
r = np.random.default_rng(21); C = np.zeros((n, n, 3), np.float32); C[:] = np.array([.055, .040, .026]); C *= (1 + .25 * bruit(5, 5, 22))[..., None].astype(np.float32); Hh = (.12 + .04 * bruit(4, 4, 23)).astype(np.float32); pal = np.array([[.20, .105, .040], [.145, .080, .036], [.26, .155, .060], [.110, .066, .034], [.17, .12, .045], [.10, .10, .035]], np.float32)
for i in range(2600):
    cx, cy = r.random(2) * n; a = r.random() * 6.28; L = r.uniform(20, 40); w = L * r.uniform(.36, .62); s = np.linspace(0, 1, 13); pr = np.sin(np.pi * s) ** .8 * w / 2 * (1 - .25 * s); ax = np.array([np.cos(a), np.sin(a)]); pe = np.array([-ax[1], ax[0]]); P = np.vstack([(ax * (v - .5) * L + pe * q) for v, q in zip(s, pr)] + [(ax * (v - .5) * L - pe * q) for v, q in zip(s[::-1], pr[::-1])]); co = pal[r.integers(6)] * r.uniform(.7, 1.3); hh = .18 + .75 * i / 2600 * r.uniform(.7, 1)
    for ox in (-n, 0, n):
        for oy in (-n, 0, n):
            if -40 < cx + ox < n + 40 and -40 < cy + oy < n + 40:
                Q = np.int32((P + [cx + ox, cy + oy]) * 16); cv2.fillPoly(C, [Q], co.tolist(), cv2.LINE_AA, 4); cv2.fillPoly(Hh, [Q], float(hh), cv2.LINE_AA, 4); e = np.array([cx + ox, cy + oy]); cv2.line(C, tuple(np.int32((e - ax * L * .5) * 16).tolist()), tuple(np.int32((e + ax * L * .45) * 16).tolist()), (co * .6).tolist(), 1, cv2.LINE_AA, 4)
C = C * (1 + .10 * bruit(1.5, 1.5, 24))[..., None] * (.55 + .6 * Hh)[..., None]; ecris('litiere', np.clip(Hh, 0, 1), C, .90, 4.)


# petites vagues : somme de trains de vagues dans tous les sens, relief seulement
r = np.random.default_rng(31); f = np.zeros((n, n)); 
for i in range(130):
    k = r.uniform(3, 46); a = r.normal(.6, .9); kx, ky = np.round([k * np.cos(a), k * np.sin(a)]); q = np.hypot(kx, ky) + 1e-3; f += np.sin(2 * np.pi * (kx * x + ky * y) + r.random() * 6.28) * q ** -1.35
f = f / f.std(); f = np.sign(f) * np.abs(f) ** 1.0; gx = (np.roll(f, -1, 1) - np.roll(f, 1, 1)) * 8; gy = (np.roll(f, -1, 0) - np.roll(f, 1, 0)) * 8; N = np.dstack([-gx, -gy, np.ones_like(gx) * 1.0]); N /= np.linalg.norm(N, axis=2, keepdims=True); ec = np.clip(.5 + .22 * f, 0, 1)
cv2.imwrite(S + 'vagues.png', np.dstack([np.uint8((N * .5 + .5) * 255 + .5)[..., ::-1], np.uint8(ec * 255)]))
# écume et reflets du fond : des cellules claires
b, _, _ = galets(420, 41); b3, _, _ = galets(1500, 43); ecume = np.clip(1 - b * 2.2, 0, 1) * .7 + np.clip(1 - b3 * 2.4, 0, 1) * .5; caus = np.clip(1 - b * 1.7, 0, 1) ** 2.2; cv2.imwrite(S + 'ecume.png', np.dstack([np.zeros((n, n), np.uint8), np.uint8(caus * 255), np.uint8(np.clip(ecume, 0, 1) * 255)]))
