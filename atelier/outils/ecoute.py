"""Regarde ce que le joueur entend (fichiers de essai/ecoute.gd) : force moyenne, coups les plus forts, et l'image du son.
  python3 ecoute.py sortie.png [noms…]"""
import sys, glob, os, numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt
from PIL import Image, ImageDraw
E = '/home/claude/depot/jeu/.essais/'; L = []
def k(x, F): y = sosfilt(butter(2, 60, 'high', fs=F, output='sos'), x, axis=0); return y + sosfilt(butter(1, 1500, 'high', fs=F, output='sos'), y, axis=0) * .58
for f in sorted(glob.glob(E + 'son_*.wav'), key=os.path.getmtime):
    nom = os.path.basename(f)[4:-4]
    if sys.argv[2:] and nom not in sys.argv[2:]: continue
    F, x = wavfile.read(f); x = x.astype(float) / 32768; x = x if x.ndim > 1 else np.stack([x, x], 1); e = (k(x, F) ** 2).mean(1); n = int(.1 * F); m = e[:len(e) // n * n].reshape(-1, n).mean(1); d = 10 * np.log10(m + 1e-12)
    m_ = x.mean(1); s = np.abs(np.fft.rfft(m_)) ** 2; fr = np.fft.rfftfreq(len(m_), 1 / F); t = s.sum() + 1e-20
    print(f'{nom:16s} {len(x) / F:5.1f} s  fond {np.percentile(d, 15):6.1f}  moyenne {10 * np.log10(e.mean() + 1e-12):6.1f}  plus fort {d.max():6.1f}  crête {np.abs(x).max():.2f}  grave {s[fr < 250].sum() / t:4.0%} milieu {s[(fr > 250) & (fr < 2000)].sum() / t:4.0%} aigu {s[(fr > 2000) & (fr < 8000)].sum() / t:4.0%} air {s[fr > 8000].sum() / t:5.1%}  largeur {np.std(x[:, 0] - x[:, 1]) / (np.std(x[:, 0] + x[:, 1]) + 1e-9):.2f}')
    w, h, N = 460, 150, 2048; hop = max(len(m_) // w, 1); g = np.pad(m_, (N // 2, N)); S = np.array([np.abs(np.fft.rfft(g[i:i + N] * np.hanning(N))) for i in range(0, len(m_), hop)][:w]).T; dB = 20 * np.log10(S / 100 + 1e-6); y = np.geomspace(60, 20000, h)[::-1]; i = (y / (F / 2) * (N // 2)).astype(int).clip(0, N // 2); v = np.clip((dB[i] + 90) / 90, 0, 1)
    im = Image.fromarray((np.dstack([v ** .7, v ** 1.5, np.sqrt(v) * .5]) * 255).astype(np.uint8)); ImageDraw.Draw(im).text((4, 3), nom, fill=(255, 255, 255)); L.append(im)
if L:
    c = 3; G = Image.new('RGB', (c * 464, -(-len(L) // c) * 154)); [G.paste(im, ((i % c) * 464, i // c * 154)) for i, im in enumerate(L)]; G.save(sys.argv[1])
