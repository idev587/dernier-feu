"""Les sons de la survie (V12) : cueillir, piocher, boire, manger, bâtir, le feu → jeu/sons/*.ogg
   Sources libres (CC0) des dépôts zuujis-cc0/opengameart-sound-effect-9, -10, -12 et opengameart-kenney-sound-effect.
   Ilyass n'aime pas les sons secs et forts : tout est doux, sans aigus, sans attaque brutale."""
import subprocess, os
import numpy as np
from scipy.signal import butter, sosfilt
Z = '/home/claude/zuujis-cc0/opengameart-'; J = '/home/claude/depot/jeu/sons/'; F = 44100; r = np.random.default_rng(12)
RUS = Z + 'sound-effect-12/20-rustles-dry-leaves/qubodup-rustle/rustle/rustle%02d.flac'; EAU = Z + 'sound-effect-12/6-short-water-splashes/ezwa-water_splash/ezwa-water_splash/water_splash-%02d.flac'
RPG = Z + 'sound-effect-10/80-cc0-rpg-sfx/80-CC0-RPG-SFX_0/%s.ogg'; BOIS = Z + 'sound-effect-10/100-cc0-metal-and-wood-sfx/100-CC0-wood-metal-SFX/%s.ogg'; SLI = Z + 'sound-effect-10/40-cc0-water-splash-slime-sfx/water-splash-slime-sfx/%s.ogg'
CRO = Z + 'sound-effect-9/7-eating-crunches/crunch_-_tito/crunch.%d.ogg'; ROC = Z + 'sound-effect-9/breaking-rock/rock_break_0.ogg'; KEN = Z + 'kenney-sound-effect/50-rpg-sound-effects/RPGsounds_Kenney/OGG/%s.ogg'


def lit(f, v=1.):
    x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', str(F), '-f', 'f32le', '-'], capture_output=True).stdout, np.float32).astype(float)
    a = np.abs(x) > .03 * np.abs(x).max(); x = x[np.argmax(a):len(a) - np.argmax(a[::-1])]; return np.interp(np.arange(0, len(x) - 1, v), np.arange(len(x)), x) / np.abs(x).max()


def filtre(x, bas=None, haut=None, o=2):
    if bas: x = sosfilt(butter(o, bas, 'high', fs=F, output='sos'), x)
    if haut: x = sosfilt(butter(o, haut, 'low', fs=F, output='sos'), x)
    return x


def doux(x, haut, attaque=.006, bas=60): x = filtre(x, bas, haut); return x * np.minimum(np.arange(len(x)) / (attaque * F), 1)


def ecrit(nom, morceaux, duree, crete=.5, fin=.10):
    x = np.zeros(int(duree * F))
    for y, t, g in morceaux: i = int(t * F); n = min(len(y), len(x) - i); x[i:i + n] += y[:n] / max(np.abs(y).max(), 1e-9) * g
    if fin: k = int(fin * F); x[-k:] *= np.linspace(1, 0, k) ** 1.5
    x = np.tanh(x / np.abs(x).max() * 1.2); x *= crete / np.abs(x).max(); f = f'/tmp/{nom}.raw'; x.astype(np.float32).tofile(f)
    subprocess.check_call(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(F), '-ac', '1', '-i', f, '-c:a', 'libvorbis', '-q:a', '5', J + nom + '.ogg']); print(nom, f'{duree:.2f} s')


for i, (a, b) in enumerate(((1, 7), (4, 12), (9, 16))): ecrit(f'cueille_{i + 1}', [(doux(lit(RUS % a, 1.1), 5200, .012), 0, 1.), (doux(lit(RUS % b, .9), 3800, .012), .10, .6)], .50, .55, .16)
for i, n in enumerate(('item_stone_01', 'item_stone_03')): ecrit(f'pierre_{i + 1}', [(doux(lit(RPG % n, .9), 4200), 0, 1.)], .40, .45, .14)
for i, n in enumerate(('stones_01', 'stones_02', 'stones_04')): ecrit(f'pioche_{i + 1}', [(doux(lit(ROC, 1.25 + .1 * i), 3400, .003, 90), 0, 1.), (doux(lit(RPG % n, 1.), 3600), .03, .45), (doux(lit(RPG % 'item_stone_02', .7), 2400), 0, .5)], .55, .62, .22)
ecrit('eboule', [(doux(lit(ROC, .55), 1900, .004, 45), 0, 1.), (doux(lit(RPG % 'stones_03', .75), 2600), .10, .6), (doux(lit(RPG % 'stones_01', .65), 2200), .32, .4), (doux(lit(RPG % 'stones_02', .8), 2400), .60, .25)], 1.3, .62, .5)
ecrit('eau', [(doux(lit(EAU % 2, .95), 4600, .01), 0, 1.), (doux(lit(SLI % 'bubble_01', .9), 2600), .30, .35)], .95, .55, .35)
ecrit('boire', [(doux(lit(EAU % 5, 1.25), 4200, .01), 0, .8), (doux(lit(SLI % 'bubble_02', 1.0), 2000), .24, .55), (doux(lit(SLI % 'bubble_03', .9), 1800), .44, .45)], .85, .50, .2)
for i, (a, b) in enumerate(((2, 5), (4, 6))): ecrit(f'mange_{i + 1}', [(doux(lit(CRO % a, .95), 3600), 0, 1.), (doux(lit(CRO % b, .9), 3000), .26, .7)], .62, .50, .15)
for i, (a, b) in enumerate((('wood_hammer_01', 'wood_falling_02'), ('wood_hammer_02', 'wood_falling_04'))): ecrit(f'pose_{i + 1}', [(doux(lit(BOIS % b, .85), 2400, .004), 0, .8), (doux(lit(BOIS % a, .9), 2800, .003), .13, 1.), (doux(lit(BOIS % a, .95), 2600, .003), .33, .7)], .80, .60, .25)
ecrit('demonte', [(doux(lit(BOIS % 'wood_breaking_01', .85), 2400, .006), 0, 1.), (doux(lit(BOIS % 'wood_falling_05', .85), 2200), .18, .8)], .90, .55, .3)
ecrit('porte', [(doux(lit(KEN % 'creak2', .85), 1900, .03), 0, .35), (doux(lit(KEN % 'doorClose_2', .85), 2200, .004), .30, 1.)], .85, .50, .25)
ecrit('fabrique', [(doux(lit(BOIS % 'wood_misc_03', .9), 3000), 0, .9), (doux(lit(KEN % 'cloth2', 1.), 3600, .01), .10, .7), (doux(lit(BOIS % 'wood_hit_04', .8), 2400), .34, .6)], .75, .50, .2)
ecrit('fini', [(doux(lit(KEN % 'dropLeather', .95), 3200), 0, .9), (doux(lit(BOIS % 'wood_misc_05', 1.), 3000), .05, .7)], .45, .50, .15)
ecrit('casse', [(doux(lit(BOIS % 'wood_breaking_02', 1.05), 3200, .003), 0, 1.), (doux(lit(RPG % 'item_stone_04', .9), 2600), .12, .5)], .70, .55, .25)
ecrit('clic', [(doux(lit(BOIS % 'wood_misc_01', 1.4), 3600), 0, 1.)], .10, .35, .06)
ecrit('non', [(doux(lit(BOIS % 'wood_hit_02', .65), 900), 0, 1.)], .22, .40, .12)
ecrit('ouvre', [(doux(lit(KEN % 'handleSmallLeather', 1.), 3800, .01), 0, 1.)], .45, .45, .15)
# le feu : un souffle grave qui ondule et de petits crépitements ronds. La fin rejoint le début : il tourne sans couture.
d = 9.; n = int(d * F); k = int(1.2 * F); b = filtre(r.normal(size=n + k), 55, 420, 2); t = np.arange(n + k) / F; b *= .75 + .25 * np.sin(t * 2 * np.pi / 3.1) * np.sin(t * 1.7); s = filtre(r.normal(size=n + k), 700, 2300, 1) * .10; y = b / np.abs(b).max() * .55 + s / np.abs(s).max() * .10
for _ in range(95):
    i = r.integers(0, n - 4000); m = r.integers(500, 2600); c = filtre(r.normal(size=m + 400), 350, r.uniform(1300, 3000))[400:] * np.exp(-np.arange(m) / (m * .16)) * np.minimum(np.arange(m) / 40, 1); y[i:i + m] += c / np.abs(c).max() * r.uniform(.08, .55) ** 1.5
w = np.linspace(0, 1, k); y[:k] = y[:k] * np.sqrt(w) + y[n:] * np.sqrt(1 - w); ecrit('feu', [(y[:n], 0, 1.)], d, .5, 0)


# ---- V13 : la pluie et le tonnerre, faits de bruit filtré (rien de sec, rien d'aigu)
def boucle(y, n, k): w = np.linspace(0, 1, k); y[:k] = y[:k] * np.sqrt(w) + y[n:n + k] * np.sqrt(1 - w); return y[:n]


d = 11.; n = int(d * F); k = int(1.5 * F); t = np.arange(n + k) / F
y = filtre(r.normal(size=n + k), 300, 2600, 1); y /= np.abs(y).max(); y *= .85 + .15 * np.sin(t * .9) * np.sin(t * .37 + 1)
g = filtre(r.normal(size=n + k), 90, 380, 2); y = y * .75 + g / np.abs(g).max() * .5
for _ in range(900):                                             # des gouttes rondes sur les feuilles, toutes proches
    i = r.integers(0, n + k - 3000); m = r.integers(260, 1500); f0 = r.uniform(380, 1500); q = np.arange(m) / F
    y[i:i + m] += np.sin(2 * np.pi * f0 * q * (1 + q * 6)) * np.exp(-q * r.uniform(60, 160)) * np.minimum(np.arange(m) / 50, 1) * r.uniform(.03, .22)
ecrit('pluie', [(boucle(y, n, k), 0, 1.)], d, .5, 0)
for j, (d, a) in enumerate(((6.5, 1.), (8., .7))):               # un grondement lointain qui roule, sans claquement
    n = int(d * F); t = np.arange(n) / F; y = filtre(r.normal(size=n), 28, 150, 3)
    e = np.zeros(n)
    for _ in range(9): c = r.uniform(.4, d * .62); e += np.exp(-((t - c) / r.uniform(.35, 1.1)) ** 2) * r.uniform(.3, 1.)
    y = y * e * np.minimum(t / .5, 1) * np.exp(-t * .28 * a); z = filtre(r.normal(size=n), 150, 420, 1) * e * np.exp(-t * .9); y = y / np.abs(y).max() + z / np.abs(z).max() * .10
    ecrit(f'tonnerre_{j + 1}', [(y, 0, 1.)], d, .6, 1.2)
