"""La carte qu'on ouvre dans le jeu (touche M) → jeu/interface/carte/ile.webp. Nord en haut (z négatif), 2 m par point.
   Elle est peinte à partir des mêmes données que l'île : python3 carte_jeu.py"""
import numpy as np, cv2, os
from scipy.ndimage import gaussian_filter
ICI = os.path.dirname(os.path.abspath(__file__)) + '/'; JEU = ICI + '../../jeu/'; C = lambda *v: np.array(v, np.float32) / 255
D = np.load(ICI + '../carte/relief.npz'); T = 1408
H = cv2.resize(D['H'].astype(np.float32), (T, T), interpolation=cv2.INTER_AREA); niveau = cv2.resize(D['niveau'].astype(np.float32), (T, T), interpolation=cv2.INTER_NEAREST)
lis = lambda n: cv2.cvtColor(cv2.imread(JEU + f'carte/{n}.png', -1), cv2.COLOR_BGRA2RGBA).astype(np.float32) / 255
b, t, l, u = (lis(n) for n in ('biomes', 'teintes', 'lumiere', 'lieux')); r = np.random.default_rng(3)
bruit = lambda s: (lambda x: (x - x.mean()) / x.std())(gaussian_filter(r.normal(size=(T, T)), s)).astype(np.float32)
doux = lambda a, c, x: np.clip((x - a) / (c - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (c - a), 0, 1))
g1, g2, g3 = bruit(26), bruit(7), bruit(1.6)

c = np.ones((T, T, 3), np.float32) * C(142, 148, 92) * (1 + .05 * g1 + .04 * g2)[..., None]
def met(col, k): global c; k = np.clip(k, 0, 1)[..., None]; c = c * (1 - k) + C(*col) * (1 + .05 * g2 + .03 * g3)[..., None] * k
met((168, 158, 104), b[..., 3] * .5); met((112, 118, 70), b[..., 2] * .7); met((124, 92, 68), t[..., 0] * .75); met((216, 192, 146), b[..., 0]); met((146, 138, 126), b[..., 1])
met((118, 92, 84), u[..., 1] * .85); met((178, 116, 84), u[..., 2] * .8); met((104, 104, 72), u[..., 0] * .85); met((236, 238, 240), doux(.25, .7, l[..., 3]))
# les forêts : de petites couronnes rondes, dessinées une par une
arbres = l[..., 2]; k = np.clip(gaussian_filter(arbres, 1.2) * 1.15 - .05 + .10 * g3, 0, 1); roux = t[..., 2]
met((78, 98, 56), k * .92 * (1 - roux)); met((182, 118, 52), k * .92 * roux); couronne = bruit(1.1) * doux(.2, .7, k); c = c * (1 + .13 * couronne)[..., None]
# le relief : lumière du nord-ouest, comme sur toutes les cartes
Hs = gaussian_filter(H, 1.0); gz, gx = np.gradient(Hs, 2.0); n = np.dstack([-gx * 1.5, np.ones_like(H), -gz * 1.5]); n /= np.linalg.norm(n, axis=2, keepdims=True); L = (n * (np.array([-.55, .66, -.51]) / np.linalg.norm([-.55, .66, -.51]))).sum(2)
c = c * (.42 + .78 * np.clip(L, 0, 1.1) ** 1.15)[..., None] * (1 + .10 * np.clip((H - 20) / 160, 0, 1))[..., None]
# courbes de niveau, tous les 15 m
v = Hs / 15; w = np.hypot(gx, gz) * 2 / 15 + 1e-4; trait = np.clip(1 - np.abs(v - np.round(v)) / (w * .75), 0, 1) * (H > 3) * np.clip(1.6 - w * 2.2, 0, 1); c = c * (1 - .13 * trait)[..., None]
# l'eau
e = np.maximum(np.clip(niveau - H, 0, None) * (niveau > -50), np.clip(-H, 0, None)); m = np.clip(e / .35, 0, 1); p = 1 - np.exp(-e / 7.)
mer = C(116, 168, 172)[None, None] * (1 - p[..., None]) + C(44, 88, 112)[None, None] * p[..., None]; mer = mer * (1 + .02 * g1 + .015 * g2)[..., None]; c = c * (1 - m[..., None]) + mer * m[..., None]
rive = np.abs(gaussian_filter(m, 1.0) - .5) < .22; c[rive] = c[rive] * .55 + C(40, 48, 50) * .45 * .6
au_large = cv2.distanceTransform(np.uint8(m > .5), cv2.DIST_L2, 5)                      # de fines vagues parallèles à la côte
for d, f in ((7, .16), (14, .11), (23, .07)): q = np.clip(1 - np.abs(au_large - d) / 1.1, 0, 1) * (H < 0) * f; c = c * (1 - q[..., None]) + C(214, 232, 230) * q[..., None]
# les sentiers, en clair
q = doux(.35, .8, u[..., 3]) * (1 - m); c = c * (1 - .72 * q[..., None]) + C(226, 206, 164) * .72 * q[..., None]
gris = c.mean(2, keepdims=True); c = (gris + (c - gris) * .88) * C(255, 250, 238)
os.makedirs(JEU + 'interface/carte', exist_ok=True); im = np.uint8(np.clip(c, 0, 1) * 255); cv2.imwrite(JEU + 'interface/carte/ile.webp', im[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 90]); print(im.shape, os.path.getsize(JEU + 'interface/carte/ile.webp') // 1024, 'Ko')
