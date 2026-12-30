"""Range les photos des plantes (jeu/outils/photos_flore.gd) dans une seule planche de 10 × 10 cases : jeu/decor/flore/photos.webp"""
import glob
import numpy as np
from PIL import Image
from scipy import ndimage
J = '/home/claude/depot/jeu/'; P = 256; o = np.zeros((10 * P, 10 * P, 4), np.uint8)
for f in sorted(glob.glob(J + '.essais/flore/*.png')):
    v, k = (int(x) for x in f.split('/')[-1][:-4].split('_')); a = np.asarray(Image.open(f)).astype(np.float32); al = a[..., 3]; c = np.clip(a[..., :3] / np.maximum(al[..., None] / 255, .02), 0, 255)
    if (al > 40).any(): q = ndimage.distance_transform_edt(al < 40, return_distances=False, return_indices=True); c = c[q[0], q[1]]
    n = v * 2 + k; o[n // 10 * P:n // 10 * P + P, n % 10 * P:n % 10 * P + P] = np.dstack([c, al]).round().astype(np.uint8)
Image.fromarray(o, 'RGBA').save(J + 'decor/flore/photos.webp', quality=93, method=4, exact=True); b = Image.new('RGB', (10 * P, 10 * P), (150, 180, 215)); b.paste(Image.fromarray(o[..., :3]), (0, 0), Image.fromarray(o[..., 3])); b.resize((1600, 1600), Image.LANCZOS).save('/tmp/flore.jpg')
