"""Les sons des arbres : mélange de vrais sons libres (CC0 : Kenney, OpenGameArt) -> jeu/sons/*.ogg"""
import subprocess, os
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
for i in range(5):
    p = Piste(.62); v = r.uniform(.92, 1.08); p.met(lit(f'impactPunch_heavy_00{i}', v), 0, 1.1); p.met(lit(['wood_chop-3', 'wood_chop-5'][i % 2], r.uniform(.80, 1.0)), .004, .62); p.met(lit(f'impactWood_heavy_00{i}', r.uniform(.95, 1.2)), .002, .50); p.met(filtre(lit('chop', r.uniform(.75, .95)), 500), .006, .26)
    for _ in range(3): p.met(filtre(lit(SECS[r.integers(5)], r.uniform(.6, .9)), 700, 7000), r.uniform(.01, .10), r.uniform(.05, .13))
    p.ecrit(f'coup_{i + 1}', .80)
# l'arbre craque avant de tomber
p = Piste(2.5); p.met(lit('impactWood_heavy_000', .55), 0, .9); p.met(lit('wood_chop-1', .75), .02, .55)
for t, n, v, g in ((.12, 'creak2', .42, .62), (.75, 'creak1', .40, .62), (1.25, 'creak3', .34, .55), (1.55, 'creak2', .46, .45)): p.met(filtre(lit(n, v), 90, 3500), t, g)
for k in range(26): t = 2.1 * (k / 26) ** .62 + r.uniform(0, .05); p.met(filtre(lit(SECS[r.integers(5)], r.uniform(.45, .85)), 300, 6500), t, r.uniform(.18, .46) * (.45 + .8 * t / 2.1))
p.met(lit('wood_chop-1', .55), 2.0, .8); p.met(lit('impactWood_heavy_003', .5), 2.0, 1.0); p.ecrit('craque', .85, .25)
# la chute : le feuillage fend l'air, de plus en plus fort
p = Piste(2.6)
for k in range(16): t = 2.2 * (k / 16) ** .7; p.met(filtre(lit(f'leaves-{r.integers(1, 6)}', r.uniform(.45, .75)), 250, 6000), t, .08 + .55 * (t / 2.2) ** 2)
p.met(souffle(2.5, 180, 520) * np.linspace(.1, 1, int(2.5 * F)) ** 2, 0, .8); p.ecrit('chute', .55, .3, .7)
# l'arbre touche le sol
p = Piste(3.4); p.met(grave(.9, 74, 31), 0, 1.5); p.met(lit('impactPunch_heavy_000', .42), 0, 1.0); p.met(lit('impactWood_heavy_002', .45), .01, 1.1); p.met(lit('wood_chop-1', .5), .02, .7); p.met(grave(.5, 60, 34), .42, .7); p.met(lit('impactWood_heavy_004', .6), .42, .6)
for k in range(22): t = 1.7 * (k / 22) ** 1.7; p.met(filtre(lit(f'leaves-{r.integers(1, 6)}', r.uniform(.5, .95)), 200, 7000), t, r.uniform(.25, .55) * np.exp(-t * 1.1))
for k in range(18): t = 1.3 * (k / 18) ** 1.4; p.met(filtre(lit(SECS[r.integers(5)], r.uniform(.45, .8)), 250, 6000), t, r.uniform(.12, .35) * np.exp(-t * 1.2))
p.ecrit('impact', .92, .8)
for i in range(3): Piste(.26).met(souffle(.24, 300, 950 + 200 * i), 0).ecrit(f'geste_{i + 1}', .22, .05, .6)
for i, n in enumerate((0, 2, 4)): Piste(.30).met(filtre(lit(f'impactPlank_medium_00{n}', 1.5 + .12 * i), 120), 0).ecrit(f'planche_{i + 1}', .42, .16, .7)
