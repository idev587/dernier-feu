"""Écorces : photos (ez-tree, MIT) recolorées, plus une image de hauteur pour le relief réel."""
import cv2, numpy as np
S = '/home/claude/depot/atelier/sources/ecorces/'; D = '/home/claude/depot/atelier/arbres/'
def fait(nom, src, sat, ton, lum, cont=1., b_h=2.2):
    c = (cv2.imread(S + src + '_color_1k.jpg').astype(np.float32) / 255) ** 2.2; n = cv2.imread(S + src + '_normal_1k.jpg'); a = cv2.imread(S + src + '_ao_1k.jpg', 0).astype(np.float32) / 255; r = cv2.imread(S + src + '_roughness_1k.jpg', 0)
    g = c @ np.array([.07, .72, .21], np.float32); m = g.mean(); g3 = np.maximum(g / m, .02)[..., None]; c = (g3 ** cont * m) * (1 - sat) + c * g3 ** (cont - 1) * sat; c = c * np.array(ton, np.float32)[::-1]; c *= lum / (c @ np.array([.07, .72, .21], np.float32)).mean()
    p = lambda x, s: cv2.GaussianBlur(np.pad(x, 64, mode='wrap'), (0, 0), s)[64:-64, 64:-64]; f = p(a, b_h); f = np.clip((f - np.percentile(f, 2)) / (np.percentile(f, 98) - np.percentile(f, 2)), 0, 1); h = .75 * f + .25 * np.clip(g / np.percentile(g, 97), 0, 1)
    cv2.imwrite(D + f'ecorce_{nom}_couleur.png', np.uint8(np.clip(c, 0, 1) ** (1 / 2.2) * 255 + .5)); cv2.imwrite(D + f'ecorce_{nom}_relief.png', n); cv2.imwrite(D + f'ecorce_{nom}_hauteur.png', np.uint8(h * 255)); cv2.imwrite(D + f'ecorce_{nom}_orm.png', cv2.merge([np.zeros_like(r), r, np.uint8(a * 255)]))
fait('chene', 'oak', .62, (1.10, 1.0, .82), .135, 1.0); fait('erable', 'oak', .35, (1.10, 1.0, .85), .140, 1.0); fait('bouleau', 'birch', .45, (1.05, 1.0, .92), .50, 1.25)
fait('saule', 'willow', .50, (1.12, 1.0, .82), .145, 1.0); fait('pommier', 'willow', .40, (1.12, 1.0, .84), .165, 1.0); fait('cerisier', 'birch', .5, (1.34, .96, .76), .090, .85); fait('mort', 'willow', .18, (1.04, 1.0, .94), .26, 1.1)
