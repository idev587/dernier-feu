"""Les sons qui récompensent : coups d'outil, objets qui arrivent dans le sac, notes d'une série, trouvailles, niveau, explosion…
Vrais sons libres (CC0, Kenney) mélangés, et petites notes de kalimba synthétisées.   python3 sons_recolte.py [noms]"""
import subprocess, os, sys
import numpy as np
from scipy.signal import butter, sosfilt
F = 44100; r = np.random.default_rng(14); K = '/home/claude/depot/atelier/sources/sons/kenney/'; S = '/home/claude/depot/atelier/sources/sons/'; J = '/home/claude/depot/jeu/sons/'; _c = {}


def lit(f, vitesse=1.):
    if f not in _c: _c[f] = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', str(F), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).copy()
    x = _c[f]; x = x[np.argmax(np.abs(x) > .02 * np.abs(x).max()):]; x = x / np.abs(x).max()
    return np.interp(np.arange(0, len(x) - 1, vitesse), np.arange(len(x)), x)


def filtre(x, bas=None, haut=None, o=2):
    if bas: x = sosfilt(butter(o, bas, 'high', fs=F, output='sos'), x)
    if haut: x = sosfilt(butter(o, haut, 'low', fs=F, output='sos'), x)
    return x


def t(d): return np.arange(int(d * F)) / F


def kalimba(f, d=.9, g=1.):
    """Une lame de kalimba : une note ronde, un petit « toc » de bois au début, rien d'agressif."""
    x = t(d); y = np.sin(2 * np.pi * f * x) * np.exp(-x * 5.2) + .30 * np.sin(2 * np.pi * f * 2.003 * x) * np.exp(-x * 9) + .10 * np.sin(2 * np.pi * f * 5.43 * x) * np.exp(-x * 30)
    y *= 1 - np.exp(-x * 900); toc = filtre(r.normal(size=len(x)), 500, 2600) * np.exp(-x * 260); return (y + .10 * toc) * g


def souffle(d, forme, bas, haut): return filtre(r.normal(size=int(d * F)), bas, haut) * forme(t(d))


class Piste:
    def __init__(s, d): s.x = np.zeros(int(d * F))
    def met(s, y, quand=0., g=1.):
        i = int(quand * F); n = min(len(y), len(s.x) - i)
        if n > 0: s.x[i:i + n] += y[:n] * g
        return s
    def salle(s, part=.16):
        """Un tout petit écho d'air libre : le son ne tombe pas à plat."""
        y = np.zeros_like(s.x)
        for d, g in ((.023, .5), (.037, .42), (.053, .33), (.079, .24), (.113, .17), (.151, .11)):
            k = int(d * F); y[k:] += filtre(s.x, 200, 3200)[:-k] * g
        s.x = s.x + y * part * 2; return s
    def ecrit(s, nom, crete=.80, fin=.06, serre=1.0):
        x = s.x.copy(); k = int(fin * F); x[-k:] *= np.linspace(1, 0, k); x = np.tanh(x / np.abs(x).max() * 1.25 * serre); x *= crete / np.abs(x).max(); f = f'/tmp/{nom}.raw'; x.astype(np.float32).tofile(f)
        subprocess.check_call(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(F), '-ac', '1', '-i', f, '-c:a', 'libvorbis', '-q:a', '5', J + nom + '.ogg'])
        e = np.abs(np.fft.rfft(x)) ** 2; fr = np.fft.rfftfreq(len(x), 1 / F); print(f'{nom:14s} {len(x) / F:.2f} s   grave {e[fr < 250].sum() / e.sum():.0%}   milieu {e[(fr > 250) & (fr < 1500)].sum() / e.sum():.0%}   présence {e[(fr > 1500) & (fr < 4000)].sum() / e.sum():.0%}   aigu {e[fr > 4000].sum() / e.sum():.0%}   centre {int((e * fr).sum() / e.sum())} Hz')


def hache(i):
    """Le fer mord dans le bois : un choc grave et rond, la fibre qui s'ouvre, puis le tronc qui répond."""
    p = Piste(.55); x = t(.4); v = r.uniform(.94, 1.06)
    p.met(filtre(lit(S + f'impactPunch_heavy_00{i % 5}.mp3', .95 * v), 70, 900), 0, .34).met(filtre(lit(S + f'impactWood_heavy_00{i % 5}.mp3', 1.02 * v), 110), .002, .80).met(filtre(lit(K + 'chop.ogg', 1.02 * v), 450, 8000), 0, .95)
    p.met(filtre(lit(K + f'impactWood_light_00{i}.ogg', .74 * v), 250, 6000), .001, .60).met(np.sin(2 * np.pi * 232 * v * x) * np.exp(-x * 30), .002, .16).met(np.sin(2 * np.pi * 418 * v * x) * np.exp(-x * 40), .002, .12)
    p.met(filtre(lit(S + f'twig_snap-{1 + i % 2}.mp3', .8), 900, 7000), .030, .20).salle(.16).ecrit(f'hache_{i + 1}', .86)


def pic(i):
    """La pioche : un « tchac » de pierre, un fond grave, et le métal qui chante à peine."""
    p = Piste(.60); x = t(.4); v = r.uniform(.94, 1.06)
    p.met(filtre(lit(K + f'impactMining_00{i % 5}.ogg', 1.08 * v), 210), 0, .80).met(filtre(lit(S + f'impactPunch_heavy_00{(i + 2) % 5}.mp3', 1.0), 70, 900), 0, .26).met(filtre(lit(K + f'impactGeneric_light_00{i % 5}.ogg', .86 * v), 400, 8000), 0, 1.05)
    p.met(filtre(lit(K + f'impactMetal_light_00{i % 3}.ogg', 1.1 * v), 1500, 8000), .001, .16)
    for _ in range(5): p.met(filtre(lit(K + f'impactGeneric_light_00{r.integers(5)}.ogg', r.uniform(1.3, 1.9)), 900, 8000), r.uniform(.06, .30), r.uniform(.10, .22))
    p.salle(.18).ecrit(f'pic_{i + 1}', .84)


def pops():
    for i in range(3):
        Piste(.16).met(filtre(lit(K + f'impactWood_light_00{i}.ogg', 1.15), 180, 4500), 0, 1.).ecrit(f'pop_bois_{i + 1}', .60, .05)
        Piste(.15).met(filtre(lit(K + f'impactGeneric_light_00{i}.ogg', 1.10), 220, 5000), 0, 1.).ecrit(f'pop_pierre_{i + 1}', .60, .05)
        x = t(.13); Piste(.13).met(filtre(lit(K + f'impactSoft_medium_00{i}.ogg', 1.35), 150, 3600), 0, .8).met(np.sin(2 * np.pi * (330 + 190 * np.exp(-x * 45)) * x) * np.exp(-x * 42), 0, .45).ecrit(f'pop_doux_{i + 1}', .55, .05)


def tout():
    for i in range(4): hache(i)
    for i in range(4): pic(i)
    pops(); D = 523.25
    Piste(.80).met(kalimba(D, .8)).salle(.2).ecrit('note', .62, .2)
    # une trouvaille : quatre notes qui montent, et un reflet de verre très doux
    p = Piste(1.5)
    for k, n in enumerate((7, 12, 16, 19)): p.met(kalimba(D * 2 ** (n / 12), 1.1), .075 * k, .8 + .08 * k)
    p.met(filtre(lit(K + 'glass_002.ogg', .8), 1500, 7000), .24, .10).salle(.4).ecrit('trouvaille', .68, .3)
    # un niveau : un accord plein qui s'ouvre, sur un coup de tambour feutré
    p = Piste(2.4); x = t(2.2)
    for k, n in enumerate((-12, -5, 0, 4, 7, 12, 16)): p.met(kalimba(D * 2 ** (n / 12), 1.9), .045 * k, .75)
    for n, g in ((-24, .30), (-12, .22), (-5, .16), (0, .14), (4, .10)):
        f = D * 2 ** (n / 12); p.met((np.sin(2 * np.pi * f * x) + np.sin(2 * np.pi * f * 1.004 * x)) * (1 - np.exp(-x * 7)) * np.exp(-x * 1.7), .02, g)
    p.met(lit(S + 'impactPunch_heavy_001.mp3', .55), 0, .55).salle(.5).ecrit('niveau', .78, .6)
    p = Piste(1.1); p.met(filtre(lit(K + 'book_flip_2.ogg') if os.path.exists(K + 'book_flip_2.ogg') else lit(K + sorted(f for f in os.listdir(K) if f.startswith('book_flip'))[0]), 250, 7000), 0, .55).met(kalimba(D * 2 ** (7 / 12), .8), .16, .6).met(kalimba(D * 2, .8), .25, .7).salle(.3).ecrit('schema', .66, .2)
    # une explosion : le coup de poitrine, le souffle, puis les débris qui retombent
    p = Piste(3.2); x = t(3.0); p.met(np.sin(2 * np.pi * np.cumsum(28 + 85 * np.exp(-x * 9)) / F) * np.exp(-x * 2.6), 0, 1.25)
    b = r.normal(size=len(x)); y = np.zeros(len(x))
    for f, d, g in ((4200, 22, .7), (1500, 8, .9), (600, 3.4, 1.), (240, 1.9, 1.2)): y += filtre(b, 40, f) / filtre(b, 40, f).std() * np.exp(-x * d) * g * .24
    p.met(y, 0, 1.)
    for _ in range(34): p.met(filtre(lit(K + f'impactGeneric_light_00{r.integers(5)}.ogg', r.uniform(.6, 1.4)), 300, 5000), .35 + r.gamma(2.2, .33), r.uniform(.03, .13))
    p.salle(.5).ecrit('explosion', .92, .7, 1.9)
    # un météore qui passe : un grondement qui enfle
    d = 4.2; x = t(d); forme = lambda x: (x / d) ** 2.6; p = Piste(d); p.met(souffle(d, forme, 60, 420), 0, 1.).met(souffle(d, lambda x: (x / d) ** 4, 420, 1900), 0, .45).ecrit('meteore', .72, .05, 1.3)
    # le pilon dans le mortier : trois tours de pierre contre pierre
    p = Piste(1.05)
    for k in range(3):
        q = .32 * k; p.met(souffle(.27, lambda x: np.sin(np.pi * x / .27) ** 1.4 * (.6 + .4 * np.sin(2 * np.pi * 38 * x)), 700, 3000), q + .03, .30).met(filtre(lit(K + f'impactGeneric_light_00{k}.ogg', .82), 160, 4500), q, .55)
    p.salle(.12).ecrit('pilon', .62, .08)
    # l'eau : on plonge ; puis des bulles
    p = Piste(1.5); p.met(lit(S + 'impactPunch_heavy_003.mp3', .7), 0, .5)
    for f, dd, g in ((2600, 9, .5), (1100, 5, .8), (420, 4, .7)): p.met(souffle(1.4, lambda x: (1 - np.exp(-x * 60)) * np.exp(-x * dd), 120, f), 0, g)
    def bulle(f): y = t(r.uniform(.05, .11)); return np.sin(2 * np.pi * np.cumsum(f * (1 + 2.4 * y / y[-1])) / F) * np.clip(np.sin(np.pi * y / y[-1]), 0, 1) ** 1.5
    for _ in range(20): p.met(bulle(r.uniform(240, 700)), .25 + r.gamma(2, .2), r.uniform(.05, .16))
    p.salle(.2).ecrit('plouf', .78, .3, 1.3)
    p = Piste(1.6)
    for _ in range(16): p.met(bulle(r.uniform(260, 620)), r.uniform(0, 1.35), r.uniform(.3, 1.))
    p.ecrit('bulles', .45, .1)
    p = Piste(4.2); p.met(souffle(4.1, lambda x: .35 + .10 * np.sin(x * 31) + .15 * r.random(len(x)), 2600, 9000), 0, .5)
    for _ in range(70): p.met(souffle(.012, lambda x: np.exp(-x * 400), 1500, 8000), r.uniform(0, 4.), r.uniform(.3, 1.))
    p.ecrit('meche', .34, .05)
    p = Piste(.45); p.met(filtre(lit(S + 'twig_snap-2.mp3', .75), 300, 6000), 0, .7).met(lit(K + 'impactGeneric_light_003.ogg', .75), .01, .7).met(lit(K + 'impactGeneric_light_001.ogg', 1.2), .13, .3).salle(.15).ecrit('coquille', .62, .1)


if __name__ == '__main__': tout()
