"""Images de la carte pour vérifier le relief : vue du ciel et vues d'avion.  python3 apercu_carte.py [sortie]"""
import sys, json
import numpy as np, cv2
from numba import njit, prange
from scipy.ndimage import gaussian_filter
from carte import N, E as AGRANDI, X, Z, BROUILLON, SOLEIL, SORTIE, cartes, doux, mele, pentes, somme
C = lambda *v: np.array(v, np.float32) / 255


def couleurs(D):
    """Les mêmes cartes que le jeu, plus la couronne des arbres."""
    c0 = cartes(D); H = D['H']; n = somme(60, 3, 4)[..., None]; c = np.ones((N, N, 3), np.float32) * C(122, 126, 66) * (1 + .12 * n)
    def met(col, k): nonlocal c; c = c * (1 - k[..., None]) + C(*col) * (1 + .10 * n) * k[..., None]
    met((150, 150, 74), c0['herbe']); met((66, 82, 38), c0['foret'] * .8); met((104, 72, 50), c0['rouge'] * .8); met((206, 164, 112), c0['sable']); met((128, 122, 114), c0['roche']); met((236, 242, 250), c0['neige'] * (1 - doux(.75, 1.05, c0['pente'])))
    can = cv2.resize(cv2.imread(SORTIE + 'lumiere.png', -1)[..., 0].astype(np.float32) / 255, (N, N)); vert = c0['dore'][..., None]; met((0, 0, 0), can * 0); feuille = C(52, 74, 30) * (1 - vert) + C(190, 120, 36) * vert; c = c * (1 - can[..., None] * .85) + feuille * (1 + .25 * n) * can[..., None] * .85
    return c


def vue_du_ciel(D, chemin, taille=1400, noms=True):
    H = D['H']; c = couleurs(D); gz, gx = np.gradient(gaussian_filter(H, .7)); n = np.dstack([-gx, np.ones_like(H), -gz]); n /= np.linalg.norm(n, axis=2, keepdims=True); L = np.clip((n * SOLEIL).sum(2), 0, 1)
    c = c * (.30 + .95 * L[..., None]); eau = np.clip(D['niveau'] - H, 0, None); mer = np.clip(-H, 0, None) * (H < 0)
    e = np.maximum(eau * (D['niveau'] > -50), mer)[..., None]; m = np.clip(e / .25, 0, 1); prof = 1 - np.exp(-e / 5.); c = c * (1 - m) + m * ((1 - prof) * (c * .45 + C(70, 170, 170) * .55) + prof * C(22, 84, 122))
    i = np.uint8(np.clip(c, 0, 1) * 255)[::-1, ::-1]; i = cv2.resize(i, (taille, taille), interpolation=cv2.INTER_AREA); cv2.imwrite(chemin, i[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 92])


@njit(parallel=True, fastmath=True, cache=True)
def _avion(H, E, C, px, py, pz, lacet, tangage, champ, W, Ha):
    I = np.zeros((Ha, W, 3), np.float32); f = 1 / np.tan(champ / 2); cl, sl = np.cos(lacet), np.sin(lacet); ct, st = np.cos(tangage), np.sin(tangage); n = H.shape[0]
    for j in prange(Ha):
        for i in range(W):
            x = -(i + .5 - W / 2) / (Ha / 2) / f; y = -(j + .5 - Ha / 2) / (Ha / 2) / f; y2 = y * ct + st; z2 = ct - y * st; dx = x * cl + z2 * sl; dz = -x * sl + z2 * cl; l = np.sqrt(dx * dx + y2 * y2 + dz * dz); dx /= l; dy = y2 / l; dz /= l
            ciel0 = .62 + .30 * min(1, max(0, 1 - dy * 3)); t = 1.; ok = False
            while t < 3200:
                a = px + dx * t + N // 2; b = pz + dz * t + N // 2; h = py + dy * t
                if a < 1 or b < 1 or a > n - 3 or b > n - 3:
                    if h < 0: ok = True; I[j, i, 0] = .09; I[j, i, 1] = .33; I[j, i, 2] = .48; break
                    if dy > 0: break
                    t += 6; continue
                ia = int(a); ib = int(b); u = a - ia; w = b - ib; g = max(E[ib, ia], (H[ib, ia] * (1 - u) + H[ib, ia + 1] * u) * (1 - w) + (H[ib + 1, ia] * (1 - u) + H[ib + 1, ia + 1] * u) * w)
                if h < g: ok = True; I[j, i] = C[ib, ia]; break
                t += max(.25, (h - g) * .35)
                if h > 300 and dy > 0: break
            br = 1 - np.exp(-t / 2600.) if ok else 1.
            if ok:
                I[j, i, 0] = I[j, i, 0] * (1 - br) + .70 * br; I[j, i, 1] = I[j, i, 1] * (1 - br) + .80 * br; I[j, i, 2] = I[j, i, 2] * (1 - br) + .90 * br
            else:
                I[j, i, 0] = ciel0 * .72; I[j, i, 1] = ciel0 * .88; I[j, i, 2] = 1.
    return I


def avion(D, vues, chemin, W=960, Ha=540):
    H = D['H']; c = couleurs(D); gz, gx = np.gradient(gaussian_filter(H, .5)); n = np.dstack([-gx, np.ones_like(H), -gz]); n /= np.linalg.norm(n, axis=2, keepdims=True); L = np.clip((n * SOLEIL).sum(2), 0, 1); c = c * (.30 + .95 * L[..., None])
    E = np.where(D['niveau'] > -50, D['niveau'], -100).astype(np.float32); E = np.maximum(E, 0.); pr = np.clip(E - H, 0, None)[..., None]; m = np.clip(pr / .2, 0, 1); c = c * (1 - m) + m * (C(30, 104, 130) * (1 - np.exp(-pr / 3)) + c * .5 * np.exp(-pr / 3))
    L_ = []
    for x, y, z, la, ta in vues:
        sol = max(H[int(z) + N // 2, int(x) + N // 2], 0); L_.append(_avion(H, E, c.astype(np.float32), x, sol + y, z, np.radians(la), np.radians(ta), np.radians(62), W, Ha))
    k = 2; r = [np.hstack(L_[i:i + k]) for i in range(0, len(L_), k)]; cv2.imwrite(chemin, np.uint8(np.clip(np.vstack(r), 0, 1) * 255)[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 90])


if __name__ == '__main__':
    D = np.load(BROUILLON + 'relief.npz'); s = sys.argv[1] if len(sys.argv) > 1 else '/tmp/carte'
    vue_du_ciel(D, s + '_ciel.jpg'); avion(D, [(96, 2, -352, -17, 5), (281, 30, 60, -40, 2), (0, 260, -1300, 0, -8), (1100, 160, 300, -90, -4), (-1000, 160, -200, 40, -6), (100, 200, 1380, 170, -8), (440, 6, -640, 10, 2), (330, 60, -930, 20, -4)], s + '_avion.jpg')


def avec_noms(entree, sortie):
    """Ajoute le nom des endroits sur la vue du ciel."""
    from PIL import Image, ImageDraw, ImageFont
    im = Image.open(entree).convert('RGB'); W = im.width; d = ImageDraw.Draw(im); f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', W // 46)
    for nom, x, z in (('Volcan', 190, 610), ('Pic blanc', -355, 600), ('Pic rouge', -640, 215), ('Pic vert', 715, 250), ('Arbres roux', -260, 440), ('Cascade', 15, 262), ('Lac', -214, 34), ('Jungle', 600, 60), ('Jungle', -590, -330), ('Plaines', 160, -150), ('Marais', -335, -585), ('Séquoias géants', 540, -440), ('Départ', -74, -268)):
        x, z = x * AGRANDI, z * AGRANDI
        p = ((x + N // 2) / N * W, (N // 2 - z) / N * W); d.text(p, nom, font=f, anchor='mm', fill=(255, 255, 255), stroke_width=W // 380, stroke_fill=(20, 30, 36))
    im.save(sortie, quality=92)
