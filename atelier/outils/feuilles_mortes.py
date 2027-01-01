"""Les seize feuilles mortes posées par terre (jeu/monde/carte/feuilles_mortes.webp) : de vraies feuilles scannées (ambientCG, CC0),
découpées une à une, redressées et rangées dans une planche de 4 × 4.   python3 atelier/outils/feuilles_mortes.py ; puis gdl /jeu --import"""
import cv2, glob, numpy as np
B = '/home/claude/zuujis-cc0/ambientcg-atlases/'
T = 256
feuilles = []


def prend(jeu, combien):
    """Les plus grandes feuilles d'un jeu de photos."""
    d = glob.glob(B + jeu + '/2K-JPG/*_Color.jpg')[0]
    c = cv2.imread(d).astype('f4'); o = cv2.imread(d.replace('Color', 'Opacity'), 0)
    _, l, st, _ = cv2.connectedComponentsWithStats((o > 110).astype('uint8'))
    ids = sorted([i for i in range(1, len(st)) if st[i, 4] > 15000], key=lambda i: -st[i, 4])
    for i in ids[:combien]:
        x, y, w, h = st[i, :4]; x0, y0 = max(x - 8, 0), max(y - 8, 0)
        cc = c[y0:y + h + 8, x0:x + w + 8].copy(); oo = (o * (l == i))[y0:y + h + 8, x0:x + w + 8].astype('f4')
        if w > h:                                  # couchée : on la redresse, tige en bas
            cc = cv2.rotate(cc, cv2.ROTATE_90_COUNTERCLOCKWISE); oo = cv2.rotate(oo, cv2.ROTATE_90_COUNTERCLOCKWISE)
        if max(cc.shape) < 900:                    # la couleur déborde autour de la feuille : pas de liseré noir
            cc = cv2.inpaint(np.clip(cc, 0, 255).astype('uint8'), cv2.dilate(1 - (oo > 128).astype('uint8'), np.ones((3, 3))), 3, cv2.INPAINT_TELEA).astype('f4')
        h2, w2 = oo.shape; e = (T - 6) / max(h2, w2)
        petit = lambda a: cv2.resize(a, (max(1, int(w2 * e)), max(1, int(h2 * e))), interpolation=cv2.INTER_AREA)
        a, b = petit(cc), petit(oo); yy, xx = (T - b.shape[0]) // 2, (T - b.shape[1]) // 2
        couleur = np.zeros((T, T, 3), 'f4') + a[b > 128].mean(0); alpha = np.zeros((T, T), 'f4')
        couleur[yy:yy + b.shape[0], xx:xx + b.shape[1]] = np.where((b > 60)[..., None], a, couleur[0, 0]); alpha[yy:yy + b.shape[0], xx:xx + b.shape[1]] = b
        feuilles.append((couleur, alpha))


prend('LeafSet011', 6); prend('LeafSet012', 4); prend('LeafSet008', 4); prend('LeafSet006', 2)
planche = np.zeros((T * 4, T * 4, 4), 'f4')
for i, (c, o) in enumerate(feuilles[:16]):
    y, x = i // 4 * T, i % 4 * T; planche[y:y + T, x:x + T, :3] = c; planche[y:y + T, x:x + T, 3] = o
cv2.imwrite('/home/claude/depot/jeu/monde/carte/feuilles_mortes.webp', planche.clip(0, 255).astype('uint8'), [cv2.IMWRITE_WEBP_QUALITY, 92])
