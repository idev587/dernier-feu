"""Range les photos des arbres lointains (jeu/outils/lointains.gd) dans deux planches à étages pour le jeu.
python3 lointains.py   → jeu/decor/prehisto/loin_couleur.webp et loin_pentes.webp (28 étages : 7 × 4), formats dans jeu/monde/carte/formats.json"""
import json, re
import numpy as np
from PIL import Image
from scipy import ndimage

DEPOT = '/home/claude/depot/jeu/'
ESPECES = re.search(r'ESPECES := \[(.*?)\]', open(DEPOT + 'monde/carte/lointains.gd').read(), re.S).group(1)
ESPECES = re.findall(r'"(\w+)"', ESPECES)
COTE, P = 8, 192
L = COTE * P

def etale(c, a):
    """Prolonge les couleurs hors du feuillage : pas de liseré sombre quand l'image rapetisse."""
    s = c.copy()
    for j in range(COTE):
        for i in range(COTE):
            z = (slice(j * P, j * P + P), slice(i * P, i * P + P))
            vide = a[z] < 40
            if vide.all():
                continue
            k = ndimage.distance_transform_edt(vide, return_distances=False, return_indices=True)
            s[z] = c[z][k[0], k[1]]
            f = ndimage.gaussian_filter(s[z].astype(np.float32), (2, 2, 0))
            s[z][vide] = f[vide]
    return s

G = 1024                                     # côté d'un étage dans le jeu (puissance de 2, sinon Godot l'agrandit)
couleur = Image.new('RGBA', (G * 7, G * 4))
pentes = Image.new('RGBA', (G * 7 // 2, G * 2))
for e, nom in enumerate(ESPECES):
    p = [np.asarray(Image.open(DEPOT + f'.essais/loin/{nom}_{k}.png')) for k in range(3)]
    a = p[0][..., 3]
    # l'image a été réduite avec son fond transparent (noir) : on divise pour le retirer des bords
    q = [np.clip(x[..., :3].astype(np.float32) / np.maximum(x[..., 3:].astype(np.float32) / 255, 0.02), 0, 255) for x in p]
    if nom == 'hibiscus':                                   # de loin, rouge et vert se mélangent en brun : fleurs plus claires, feuilles plus vives
        fleur = np.clip((q[0][..., :1] - q[0][..., 1:2] * 1.25) / 30, 0, 1); q[0] = np.clip(q[0] * (1 - fleur) * np.array([1.0, 1.22, .95]) + fleur * np.array([244, 142, 168]), 0, 255)
    c = etale(q[0], a); n = etale(q[1], p[1][..., 3]); o = etale(q[2], p[2][..., 3])
    im = Image.fromarray(np.dstack([c, a]).round().clip(0, 255).astype(np.uint8), 'RGBA'); im = Image.merge('RGBA', [x.resize((G, G), Image.LANCZOS) for x in im.split()])
    couleur.paste(im, (e % 7 * G, e // 7 * G))
    m = Image.fromarray(np.dstack([n, o[..., :1]]).round().clip(0, 255).astype(np.uint8), 'RGBA')
    m = Image.merge('RGBA', [x.resize((G // 2, G // 2), Image.BOX) for x in m.split()])
    pentes.paste(m, (e % 7 * G // 2, e // 7 * G // 2))
    print(nom, 'couvre', round((a > 127).mean(), 3), 'bord', c[a > 200].mean(0).round(), c[(a > 40) & (a < 120)].mean(0).round())
couleur.save(DEPOT + 'decor/prehisto/loin_couleur.webp', quality=95, method=4, exact=True); pentes.save(DEPOT + 'decor/prehisto/loin_pentes.webp', quality=94, method=4, exact=True)
f = json.load(open(DEPOT + '.essais/loin/formats.json'))
json.dump({k: [round(x, 4) for x in f[k]] for k in ESPECES}, open(DEPOT + 'monde/carte/formats.json', 'w'))
