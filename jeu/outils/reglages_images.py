"""Règle l'importation des images de decor/objets et decor/betes (compressées, avec mipmaps) et des petites images de l'interface (nettes en tout petit).
   python3 jeu/outils/reglages_images.py ; puis gdl /jeu --import"""
import glob, re
J = '/home/claude/depot/jeu/'
for f in glob.glob(J + 'decor/objets/*.webp.import') + glob.glob(J + 'decor/betes/*.webp.import') + glob.glob(J + 'decor/betes/*.png.import') + glob.glob(J + 'interface/objets/*.png.import') + glob.glob(J + 'interface/signes/*.svg.import'):
    s = open(f).read(); avant = s; decor = 'decor' in f
    for cle, v in {'compress/mode': 2 if decor else 0, 'compress/high_quality': 'true' if decor else 'false', 'compress/normal_map': 2, 'mipmaps/generate': 'true', 'detect_3d/compress_to': 0}.items(): s = re.sub(rf'^{re.escape(cle)}=.*$', f'{cle}={v}', s, flags=re.M)
    if s != avant: open(f, 'w').write(s)
