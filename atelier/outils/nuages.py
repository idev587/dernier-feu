"""Fabrique la matière des nuages : deux volumes de bruit qui se répètent sans couture.
   formes.raw (128³) : les grosses boules des cumulus · details.raw (64³) : les petites bosses et les bords effilochés.
   Ensuite : gdl /jeu -s res://outils/volumes.gd  (range tout dans jeu/monde/ciel/)."""
import numpy as np
from scipy.spatial import cKDTree
SORTIE = '/home/claude/depot/jeu/sources/'


def grille(n):
    a = (np.arange(n) + .5) / n
    return np.stack(np.meshgrid(a, a, a, indexing='ij'), -1).reshape(-1, 3)


def cellules(P, f, graine):
    """Bruit de cellules inversé : 1 au coeur d'une boule, 0 entre les boules. f boules par côté."""
    r = np.random.default_rng(graine)
    c = (np.stack(np.meshgrid(*[np.arange(f)] * 3, indexing='ij'), -1).reshape(-1, 3) + r.random((f ** 3, 3))) / f
    d, _ = cKDTree(c % 1, boxsize=1).query(P, workers=-1)
    return np.clip(1 - d * f / 1.05, 0, 1)


def vagues(P, f, graine):
    """Bruit de dégradé qui se répète tous les f pas."""
    r = np.random.default_rng(graine); G = r.normal(size=(f, f, f, 3)); G /= np.linalg.norm(G, axis=-1, keepdims=True)
    q = P * f; i = np.floor(q).astype(int); u = q - i; w = u ** 3 * (u * (u * 6 - 15) + 10); s = 0
    for k in range(8):
        o = np.array([k & 1, k >> 1 & 1, k >> 2 & 1]); g = G[tuple(((i + o) % f).T)]
        s = s + (g * (u - o)).sum(-1) * np.prod(np.where(o, w, 1 - w), -1)
    return s


def etire(x, a, b): return np.clip((x - a) / (b - a), 0, 1)


def ecrit(nom, x, n):
    """Le volume, suivi de ses versions de plus en plus petites (pour les nuages lointains)."""
    x = etire(x, *np.quantile(x, (.0005, .9995))).reshape(n, n, n); print(nom, n, x.mean().round(3), x.std().round(3))
    with open(SORTIE + nom + '.raw', 'wb') as f:
        while True:
            f.write(np.uint8(x * 255 + .5).tobytes())
            if len(x) == 1: break
            m = len(x) // 2; x = x.reshape(m, 2, m, 2, m, 2).mean((1, 3, 5))


P = grille(128)
v = sum(vagues(P, f, 10 + f) * a for f, a in ((4, 1), (8, .5), (16, .25), (32, .125), (64, .06)))
v = etire(v, *np.quantile(v, (.001, .999)))
c1 = cellules(P, 4, 1) * .625 + cellules(P, 8, 2) * .25 + cellules(P, 16, 3) * .125
c2 = cellules(P, 8, 4) * .625 + cellules(P, 16, 5) * .25 + cellules(P, 32, 6) * .125
base = etire(v, -(1 - c1) * .9, 1) * .55 + c1 * .45                      # les boules gonflent les vagues
base = (base - (c2 - .5) * -.30)
ecrit('formes', base, 128)
P = grille(64)
ecrit('details', cellules(P, 5, 7) * .56 + cellules(P, 11, 8) * .28 + cellules(P, 22, 9) * .16, 64)
