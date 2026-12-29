"""Toile de coton : fils croisés, usure, plis fins. Une image carrée qui se répète (75 mm)."""
import cv2
import numpy as np
T = 1024; N = 128; S = '/home/claude/jeu/personnage/'
r = np.random.default_rng(4)
y, x = np.mgrid[0:T, 0:T].astype(np.float32) / T


def doux(f, g):
    a = np.random.default_rng(g).random((f, f)).astype(np.float32); a = np.pad(a, 2, mode='wrap'); k = T // f
    return cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)[2 * k:2 * k + T, 2 * k:2 * k + T]


o1, o2 = (doux(16, 1) - .5) * .28, (doux(16, 2) - .5) * .28                   # fils pas tout à fait droits
u, v = x * N + o1, y * N + o2; iu, iv = np.floor(u).astype(int) % N, np.floor(v).astype(int) % N; fu, fv = u - np.floor(u), v - np.floor(v)
eu, ev = r.normal(1, .13, N)[iu], r.normal(1, .13, N)[iv]                    # épaisseur de chaque fil
des = ((iu + iv) % 4 < 2)                                                    # sergé
ha = np.sqrt(np.clip(1 - ((fu - .5) / (.52 * eu)) ** 2, 0, 1)) * (.72 + .28 * np.sin(np.pi * ((v * .25 + iu * .25) % 1)) ** 2); hb = np.sqrt(np.clip(1 - ((fv - .5) / (.52 * ev)) ** 2, 0, 1)) * (.62 + .2 * np.cos(np.pi * ((u * .25 + iv * .25) % 1)) ** 2)
H = np.where(des, np.maximum(ha, hb * .75), np.maximum(hb, ha * .75)).astype(np.float32); H += (doux(512, 3) - .5) * .22
w3 = np.pad(H, 8, mode='wrap'); H = cv2.GaussianBlur(w3, (0, 0), .8)[8:-8, 8:-8]
G = H * 1.7 + (doux(8, 5) - .5) * 9 + (doux(32, 6) - .5) * 2.2
dx = (np.roll(G, -1, 1) - np.roll(G, 1, 1)) / 2; dy = (np.roll(G, -1, 0) - np.roll(G, 1, 0)) / 2
n = np.stack([-dx, dy, np.ones_like(H) * 1.0], 2); n /= np.linalg.norm(n, axis=2, keepdims=True)
fil = np.where(des, r.normal(1, .07, N)[iu], r.normal(.97, .07, N)[iv]); taches = .86 + .28 * (doux(4, 7) * .6 + doux(16, 8) * .4)
c = (.55 + .45 * H) * fil * taches * (.94 + .12 * doux(256, 9)); c = np.clip(c / c.mean() * .5, 0, 1)
C = c[..., None] * np.array([.30, .43, .44], np.float32) * 1.05                # bleu, vert, rouge : olive passé
C = C * (1 - .22 * doux(8, 11)[..., None]) + .035 * doux(8, 12)[..., None]
cv2.imwrite(S + 'tissu_couleur.png', np.uint8(np.clip(C, 0, 1) ** (1 / 2.2) * 255 + .5)); cv2.imwrite(S + 'tissu_relief.png', np.uint8((n[..., ::-1] * .5 + .5) * 255 + .5))
