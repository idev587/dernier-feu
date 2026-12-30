"""Les sons des arbres : mélange de vrais sons libres (CC0 : Kenney, OpenGameArt) -> jeu/sons/*.ogg
   python3 sons.py --chute : seulement les trois sons de l'arbre qui tombe"""
import subprocess, os, sys
import numpy as np
from scipy.signal import butter, sosfilt
S = '/home/claude/depot/atelier/sources/sons/'; J = '/home/claude/depot/jeu/sons/'; F = 44100; os.makedirs(J, exist_ok=True); r = np.random.default_rng(4); _c = {}


def lit(n, vitesse=1.):
    """vitesse < 1 : plus grave et plus long."""
    if n not in _c: _c[n] = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', S + n + '.mp3', '-ac', '1', '-ar', str(F), '-f', 'f32le', '-'], capture_output=True).stdout, np.float32).copy()
    x = _c[n]; a = np.abs(x) > .02 * np.abs(x).max(); x = x[np.argmax(a):]
    return np.interp(np.arange(0, len(x) - 1, vitesse), np.arange(len(x)), x)


def filtre(x, bas=None, haut=None, o=2):
    if bas: x = sosfilt(butter(o, bas, 'high', fs=F, output='sos'), x)
    if haut: x = sosfilt(butter(o, haut, 'low', fs=F, output='sos'), x)
    return x


class Piste:
    def __init__(s, d): s.x = np.zeros(int(d * F))
    def met(s, y, t, g=1.):
        i = int(t * F); n = min(len(y), len(s.x) - i)
        if n > 0: s.x[i:i + n] += y[:n] * g
        return s
    def ecrit(s, nom, crete=.85, fin=.08, serre=1.):
        x = s.x; k = int(fin * F); x[-k:] *= np.linspace(1, 0, k); x = np.tanh(x / np.abs(x).max() * 1.6 * serre); x *= crete / np.abs(x).max(); f = f'/tmp/{nom}.raw'; x.astype(np.float32).tofile(f)
        subprocess.check_call(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(F), '-ac', '1', '-i', f, '-c:a', 'libvorbis', '-q:a', '5', J + nom + '.ogg']); print(nom, f'{len(x) / F:.2f} s'); return s


def souffle(d, f0, f1):
    n = int(d * F); b = r.normal(size=n); t = np.linspace(0, 1, n); y = np.zeros(n); k = 24
    for i in range(k):
        a, c = i * n // k, min(n, (i + 2) * n // k); fc = f0 + (f1 - f0) * np.sin(np.pi * i / k); w = np.hanning(c - a); y[a:c] += filtre(b[max(0, a - 2000):c], fc * .6, fc * 1.6)[-(c - a):] * w
    return y / np.abs(y).max() * np.sin(np.pi * t) ** 1.5


def grave(d, f0, f1):
    n = int(d * F); t = np.linspace(0, 1, n); return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t * 7)) / F) * np.exp(-t * 5.5)


SECS = ['twig_snap-1', 'twig_snap-2', 'wood_chop-2', 'wood_chop-4', 'chop']
# un coup de poing dans le bois : le choc sourd, le bois qui répond, quelques fibres qui cassent
for i in range(0 if '--chute' in sys.argv else 5):
    p = Piste(.62); v = r.uniform(.92, 1.08); p.met(lit(f'impactPunch_heavy_00{i}', v), 0, 1.1); p.met(lit(['wood_chop-3', 'wood_chop-5'][i % 2], r.uniform(.80, 1.0)), .004, .62); p.met(lit(f'impactWood_heavy_00{i}', r.uniform(.95, 1.2)), .002, .50); p.met(filtre(lit('chop', r.uniform(.75, .95)), 500), .006, .26)
    for _ in range(3): p.met(filtre(lit(SECS[r.integers(5)], r.uniform(.6, .9)), 700, 7000), r.uniform(.01, .10), r.uniform(.05, .13))
    p.ecrit(f'coup_{i + 1}', .80)
# La chute, version douce : Ilyass n'aimait pas du tout les craquements secs. Plus de bois qui claque ni qui grince,
# seulement un bruissement de feuilles, puis un choc sourd et étouffé. Rien au-dessus de 3 kHz.
def feuillage(d, forme, bas=350, haut=2400, grains=42):
    """Un bruissement : beaucoup de petits froissements doux qui se chevauchent. forme(t) : le volume, de 0 à 1."""
    n = int(d * F); y = np.zeros(n)
    for _ in range(int(d * grains)):
        l = int(r.uniform(.10, .34) * F); i = int(r.uniform(0, max(n - l, 1))); m = min(l, n - i); c = r.uniform(bas * 1.4, haut * .75)
        y[i:i + m] += (filtre(r.normal(size=m + 800), c * .55, c * 1.45, 1)[800:] * np.hanning(m) ** 1.3) * r.uniform(.3, 1.) * forme(i / n)
    y = filtre(filtre(y, bas, haut, 2), None, 3000, 4); return y / np.abs(y).max()


def bois_etouffe(n, v, g=1.): x = filtre(lit(n, v), 70, 900, 3); m = np.minimum(np.arange(len(x)) / (.035 * F), 1); return x / np.abs(x).max() * m * g


# il cède : deux ou trois craquements lointains et ronds, et le feuillage qui frissonne
p = Piste(1.9); p.met(feuillage(1.9, lambda t: .25 + .75 * t), 0, .30)
for t, g in ((.02, .55), (.62, .38), (1.18, .62)): p.met(bois_etouffe('wood_chop-3', .55, g), t)
p.ecrit('craque', .50, .30, .35)
# il tombe : le vent dans les feuilles, qui monte doucement
p = Piste(2.4); p.met(feuillage(2.4, lambda t: t ** 1.6, 300, 2000, 60), 0, 1.); p.met(filtre(r.normal(size=int(2.4 * F)), 120, 480, 2) * np.linspace(0, 1, int(2.4 * F)) ** 2, 0, .35); p.ecrit('chute', .42, .35, .35)
# il touche le sol : un « pouf » grave et mat, puis les feuilles se posent
p = Piste(2.8); m = np.minimum(np.arange(int(.9 * F)) / (.010 * F), 1); p.met(grave(.9, 66, 40) * m, 0, 1.); p.met(bois_etouffe('impactPunch_heavy_000', .45), 0, .42); p.met(grave(.5, 54, 38) * m[:int(.5 * F)], .38, .35)
p.met(feuillage(2.7, lambda t: np.exp(-t * 4.2), 300, 1900, 70), .02, .50); p.ecrit('impact', .62, .9, .35)
if '--chute' in sys.argv: sys.exit()
for i in range(3): Piste(.26).met(souffle(.24, 300, 950 + 200 * i), 0).ecrit(f'geste_{i + 1}', .22, .05, .6)
for i, n in enumerate((0, 2, 4)): Piste(.30).met(filtre(lit(f'impactPlank_medium_00{n}', 1.5 + .12 * i), 120), 0).ecrit(f'planche_{i + 1}', .42, .16, .7)
