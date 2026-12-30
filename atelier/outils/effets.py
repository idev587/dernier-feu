"""Images des effets : une feuille par espèce (4 x 2) et un nuage de poussière -> jeu/monde/effets/"""
import cv2
import numpy as np
from rameaux import Tas, srgb, etale, VERTS
J = '/home/claude/depot/jeu/monde/effets/'; T = 256; im = np.zeros((2 * T, 4 * T, 4), np.uint8)
F = [('chene', 2, 9., 6.9), ('erable', 3, 9.2, 9.6), ('bouleau', 1, 9., 7.), ('saule', 4, 10., 1.9), ('cerisier', 5, 9., 8.6), ('pommier', 1, 9.4, 5.8), ('vieux', 1, 9.4, 5.6), ('dore', 3, 9.2, 9.6)]
for i, (n, g, L, l) in enumerate(F):
    t = Tas(i + 3); c = srgb(250, 200, 216) if n == 'cerisier' else srgb(*VERTS.get(n, ((132, 158, 70),))[0]); t.feuille([0, 0, 0], [0, 1, 0], [0, 0, 1], L, l, c, g, .15, .05)
    if g != 5: t.tige([[0, -1.6, 0], [0, 0, 0]], .10, .08, srgb(120, 110, 60), srgb(120, 110, 60), 4)
    c, m, a = etale(*t.photo(12., T, 1.9)); y, x = i // 4 * T, i % 4 * T; im[y:y + T, x:x + T] = np.uint8(np.dstack([np.clip(c[..., ::-1], 0, 1) ** (1 / 2.2), np.clip(a, 0, 1)]) * 255)
cv2.imwrite(J + 'feuilles.png', im)
r = np.random.default_rng(2); n = 256; b = np.zeros((n, n), np.float32)
for o in range(6): k = 3 * 2 ** o; b += cv2.resize(r.random((k, k)).astype(np.float32), (n, n), interpolation=cv2.INTER_CUBIC) / 2 ** (o * .85)
b = (b - b.min()) / (b.max() - b.min()); y, x = np.mgrid[:n, :n] / (n - 1) * 2 - 1; d = np.hypot(x, y); a = np.clip(1.15 - d * 1.25 + (b - .5) * .9, 0, 1) ** 1.5 * (d < 1) * np.clip((1 - d) * 6, 0, 1); g = np.uint8(205 + 50 * b)
cv2.imwrite(J + 'poussiere.png', np.dstack([g, g, g, np.uint8(a * 255)]))

# la fumée du volcan : une grosse bouffée ronde, éclairée d'en haut à droite
def bruit(n, pas, r):
    s = 0; a = 1.
    for k in range(6): m = max(int(n / pas * 2 ** k), 1) + 3; s = s + cv2.resize(r.normal(0, 1, (m, m)).astype(np.float32), (n, n), interpolation=cv2.INTER_CUBIC) * a; a *= .56
    return s
r = np.random.default_rng(9); n = 512; y, x = np.mgrid[0:n, 0:n] / n * 2 - 1; q = np.zeros((n, n), np.float32)
for _ in range(34): a, d, t = r.random() * 6.28, r.random() ** .6 * .56, r.uniform(.16, .34); q = np.maximum(q, np.sqrt(np.clip(1 - ((x - np.cos(a) * d) ** 2 + (y - np.sin(a) * d) ** 2) / t ** 2, 0, 1)) * t * (1.25 - d))
q = cv2.GaussianBlur(q, (0, 0), 7) + bruit(n, 150, r) * .022 * np.clip(1.1 - np.hypot(x, y), 0, 1); gy, gx = np.gradient(cv2.GaussianBlur(q, (0, 0), 3) * n / 2); L = (.45 * -gx + .75 * gy + 1.0) / np.sqrt(gx ** 2 + gy ** 2 + 1.); L = np.clip(.62 + .34 * -(-L), .35, 1.05); a = np.clip((q - .035) / .20, 0, 1) ** 1.2 * np.clip((1 - np.hypot(x, y)) / .22, 0, 1)
g = np.uint8(np.clip(L, 0, 1) * 255); cv2.imwrite(J + 'fumee.png', np.dstack([g, g, g, np.uint8(a * 235)]))
