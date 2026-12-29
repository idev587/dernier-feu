"""Planche numérotée des rochers."""
import sys; sys.path.insert(0, '/home/claude/depot/atelier/outils')
from PIL import Image, ImageDraw, ImageEnhance, ImageFont
import subprocess
F = subprocess.run(['fc-list', ':', 'file'], capture_output=True, text=True).stdout.split('\n')
def police(t, gras=True):
    for f in F:
        if ('Inter-Bold.' if gras else 'Inter-Regular.') in f: return ImageFont.truetype(f.split(':')[0], t)
    return ImageFont.load_default(t)
N = [('Gros rocher moussu', '1,5 m'), ('Bloc anguleux', '1,5 m'), ('Dalles empilées', '1,7 m'), ('Pierre dressée', '2,5 m'), ('Galets de rivière', '0,4 m'), ('Rocher fleuri', '0,9 m'), ('Arche de pierre', '3,3 m'), ('Piton rocheux', '4,2 m')]
if len(sys.argv) > 1: N = [(n, h) for (n, _), h in zip(N, sys.argv[1:])]
L, H, M = 940, 808, 16; P = Image.new('RGB', (4 * L + 5 * M, 2 * H + 3 * M), (247, 246, 242))
for i, (n, h) in enumerate(N):
    im = Image.open(f'/home/claude/sortie/{"ra" if i < 4 else "rb"}_{i % 4}.png').convert('RGB').resize((L, H), Image.LANCZOS); im = ImageEnhance.Color(im).enhance(1.06); d = ImageDraw.Draw(im, 'RGBA')
    d.ellipse((28, 28, 128, 128), fill=(255, 255, 255, 240)); t = str(i + 1); f = police(66); b = d.textbbox((0, 0), t, font=f); d.text((78 - (b[0] + b[2]) / 2, 78 - (b[1] + b[3]) / 2), t, font=f, fill=(28, 34, 30))
    f = police(40); f2 = police(34, False); w = d.textlength(n, font=f); w2 = d.textlength(h, font=f2); d.rounded_rectangle((28, H - 92, 28 + w + w2 + 66, H - 26), 33, fill=(255, 255, 255, 235)); d.text((52, H - 59), n, font=f, fill=(28, 34, 30), anchor='lm'); d.text((52 + w + 16, H - 58), h, font=f2, fill=(95, 105, 98), anchor='lm')
    P.paste(im, (M + i % 4 * (L + M), M + i // 4 * (H + M)))
P.save('/home/claude/livraison/Dernier_Feu_rochers.jpg', quality=90); P.resize((1920, int(1920 * P.height / P.width)), Image.LANCZOS).save('/tmp/b/z.jpg', quality=88)
