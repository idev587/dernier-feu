from PIL import Image, ImageDraw, ImageFont, ImageEnhance
import glob, os, subprocess
F = [f for f in subprocess.run(['fc-list', ':', 'file'], capture_output=True, text=True).stdout.split('\n')]
def police(t, gras=True):
    for n in (('Rubik-Bold', 'Poppins-SemiBold', 'Inter-Bold', 'Lato-Bold', 'DejaVuSans-Bold') if gras else ('Rubik-Regular', 'Poppins-Regular', 'Inter-Regular', 'Lato-Regular', 'DejaVuSans')):
        for f in F:
            if n + '.' in f: return ImageFont.truetype(f.split(':')[0], t)
    return ImageFont.load_default(t)
N = [('Grand chêne', '8 m'), ('Érable', '9,5 m'), ('Bouleaux', '9 m'), ('Saule pleureur', '6,5 m'), ('Cerisier en fleurs', '6 m'), ('Pommier', '4,5 m'), ('Vieil arbre noueux', '7 m'), ('Érable doré', '7,5 m')]
L, H, M = 940, 1034, 16; P = Image.new('RGB', (4 * L + 5 * M, 2 * H + 3 * M), (247, 246, 242))
for i, (n, h) in enumerate(N):
    im = Image.open(f'/home/claude/sortie/{"ha" if i < 4 else "hb"}_{i % 4}.png').convert('RGB').resize((L, H), Image.LANCZOS); im = ImageEnhance.Color(im).enhance(1.06); d = ImageDraw.Draw(im, 'RGBA')
    d.ellipse((28, 28, 128, 128), fill=(255, 255, 255, 240)); t = str(i + 1); f = police(66); b = d.textbbox((0, 0), t, font=f); d.text((78 - (b[0] + b[2]) / 2, 78 - (b[1] + b[3]) / 2), t, font=f, fill=(28, 34, 30))
    f = police(40); f2 = police(34, False); w = d.textlength(n, font=f); w2 = d.textlength(h, font=f2); d.rounded_rectangle((28, H - 92, 28 + w + w2 + 66, H - 26), 33, fill=(255, 255, 255, 235)); d.text((52, H - 59), n, font=f, fill=(28, 34, 30), anchor='lm'); d.text((52 + w + 16, H - 58), h, font=f2, fill=(95, 105, 98), anchor='lm')
    P.paste(im, (M + i % 4 * (L + M), M + i // 4 * (H + M)))
os.makedirs('/home/claude/livraison', exist_ok=True); P.save('/home/claude/livraison/Dernier_Feu_arbres.jpg', quality=90); P.resize((1920, int(1920 * P.height / P.width)), Image.LANCZOS).save('/tmp/b/z.jpg', quality=88); print(P.size, police(40).path)
