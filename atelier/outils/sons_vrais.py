"""Tous les sons du jeu, à partir de VRAIS enregistrements libres (voir atelier/sources/SOURCES.md). Aucune note fabriquée,
aucun écho ajouté, aucun aigu coupé : on découpe, on superpose deux ou trois prises, et on règle la force.
  python3 sons_vrais.py            tout refaire
  python3 sons_vrais.py hache pic  seulement ces familles
La force est déjà la bonne dans chaque fichier (niveau = force ressentie, en dB) : dans le jeu, Sons.joue(…, 0.0) suffit."""
import subprocess, os, sys, glob
import numpy as np
from scipy.signal import butter, sosfilt, iirnotch, filtfilt
F = 48000
Z = '/home/claude/zuujis-cc0/'; B = '/home/claude/sources_blanket/data/resources/sounds/'; J = '/home/claude/depot/jeu/sons/'
TOUS = sorted(f for d, _, n in os.walk(Z) if '/.git' not in d and 'sound' in d for f in (os.path.join(d, x) for x in n) if f.lower().endswith(('.wav', '.ogg', '.flac', '.mp3')))
_lus = {}


def chemin(q):
    if q.startswith('~'): return B + q[1:]
    if q.startswith('@'): return '/home/claude/esc/audio/' + q[1:] + '.wav'          # ESC-50 : seulement les prises CC0 (voir SOURCES.md)
    c = [f for f in TOUS if q.lower() in f.lower()]
    assert c, 'introuvable : ' + q
    c.sort(key=lambda f: (not f.endswith(('.wav', '.flac')), len(f))); return c[0]


def lis(q, t0=0., t1=None, v=1.):
    """Une prise, ou un morceau de prise (t0 à t1, en secondes). v : vitesse (1 = telle quelle)."""
    k = (q, t0, t1)
    if k not in _lus:
        r = subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(t0)] + (['-t', str(t1 - t0)] if t1 else []) + ['-i', chemin(q), '-ac', '2', '-ar', str(F), '-f', 'f32le', '-'], capture_output=True).stdout
        _lus[k] = np.frombuffer(r, np.float32).reshape(-1, 2).astype(float); assert len(_lus[k]) > 200, 'vide : ' + q
    x = _lus[k]
    if v != 1.: i = np.arange(0, len(x) - 1, v); x = np.stack([np.interp(i, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
    return x.copy()


def passe(x, bas=None, haut=None, o=2):
    if bas: x = sosfilt(butter(o, bas, 'high', fs=F, output='sos'), x, axis=0)
    if haut: x = sosfilt(butter(o, haut, 'low', fs=F, output='sos'), x, axis=0)
    return x


def sans(x, *notes):
    """Retire un sifflement ou un ronflement électrique, resté dans la prise."""
    for f, q in notes: b, a = iirnotch(f, q, F); x = filtfilt(b, a, x, axis=0)
    return x


def etagere(x, f, db):
    """Un peu plus ou un peu moins d'aigu au-dessus de f, sans jamais le couper."""
    h = passe(x, f, None, 1); return x + h * (10 ** (db / 20) - 1)


def ressenti(x, fen=.1):
    """Force ressentie (pondération K) : la plus forte fenêtre de 0,1 s. Pour une ambiance, la moyenne (fen = 0)."""
    y = passe(x, 60); y = y + passe(y, 1500, None, 1) * .58; e = (y ** 2).mean(1)
    if fen == 0: return 10 * np.log10(e.mean() + 1e-12)
    n = int(fen * F); c = np.cumsum(np.concatenate([[0], np.pad(e, (0, n))])); return 10 * np.log10(((c[n:] - c[:-n]) / n).max() + 1e-12)


def colle(x, avance=.004):
    """Enlève le silence du début : le son part au moment du geste."""
    m = np.abs(x).max(1); i = np.argmax(m > .08 * m.max()); return x[max(0, i - int(avance * F)):]


def couches(*c):
    """Superpose des prises : (son, instant, force). Chacune est d'abord ramenée à la même force."""
    n = max(int(t * F) + len(x) for x, t, g in c); y = np.zeros((n, 2))
    for x, t, g in c: i = int(t * F); y[i:i + len(x)] += x * 10 ** ((g - 20 - ressenti(x)) / 20)
    return y


def fondu(x, debut=.002, fin=.05):
    a, b = int(debut * F), min(int(fin * F), len(x) // 2)
    if a: x[:a] *= np.linspace(0, 1, a)[:, None]
    if b: x[-b:] *= (np.cos(np.linspace(0, np.pi, b)) * .5 + .5)[:, None]
    return x


def boucle(x, c=2.5):
    """Le début et la fin se fondent l'un dans l'autre : ça tourne sans qu'on entende la couture."""
    n = int(c * F); a = np.sin(np.linspace(0, np.pi / 2, n))[:, None]; y = x[:-n].copy(); y[:n] = x[:n] * a + x[-n:] * a[::-1]; return y


def ecrit(nom, x, niveau, stereo=True, bed=False, q=6, fin=.05, plafond=.89):
    if not bed: x = fondu(x, .002, fin)
    x = x * 10 ** ((niveau - ressenti(x, 0 if bed else .1)) / 20); p = np.abs(x).max()
    a, b = plafond * .67, plafond * .33
    if p > plafond: x = np.where(np.abs(x) > a, np.sign(x) * (a + b * np.tanh((np.abs(x) - a) / b)), x)      # seule la pointe du choc est arrondie
    if not stereo: x = x.mean(1, keepdims=True)
    f = f'/tmp/{nom}.raw'; x.astype(np.float32).tofile(f)
    subprocess.check_call(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(F), '-ac', str(x.shape[1]), '-i', f, '-c:a', 'libvorbis', '-q:a', str(q), J + nom + '.ogg']); os.remove(f)
    m = x.mean(1); e = np.abs(np.fft.rfft(m[:F * 20])) ** 2; fr = np.fft.rfftfreq(min(len(m), F * 20), 1 / F); s = e.sum()
    print(f'{nom:18s} {len(x) / F:6.2f} s  crête {p:5.2f}  grave {e[fr < 250].sum() / s:4.0%}  milieu {e[(fr >= 250) & (fr < 2000)].sum() / s:4.0%}  aigu {e[(fr >= 2000) & (fr < 8000)].sum() / s:4.0%}  air {e[fr >= 8000].sum() / s:5.1%}')


FAMILLES = {}
def famille(f): FAMILLES[f.__name__] = f; return f


def serie(nom, niveau, sons, **k):
    for i, x in enumerate(sons): ecrit(f'{nom}_{i + 1}', x, niveau, **k)


# ------------------------------------------------------------------------------------------------ les pas
R = 'rustle%02d.flac'
@famille
def pas():
    """Chaque sol a sa vraie matière. Un pas = le poids du pied (semelle de cuir) + ce qu'il écrase."""
    semelle = [passe(lis(f'step_lth{i}.ogg', v=.92), 60) for i in ('1', '2', '33', '4')]; drap = [lis(f'step_cloth{i}.ogg') for i in (1, 2, 3, 4)]
    feuille = [colle(lis(R % i)) for i in (9, 15, 17, 18, 16, 10, 12, 19)]
    serie('pas_herbe', -35, [couches((semelle[i % 4], 0, 0), (etagere(passe(f[:int(.26 * F)], 250), 5000, -9), .012, -3.5)) for i, f in enumerate(feuille)], fin=.12)
    serie('pas_feuilles', -33, [couches((semelle[(i + 1) % 4], 0, -2), (etagere(f[:int(.42 * F)], 7000, -4), .008, 0)) for i, f in enumerate(feuille)], fin=.18)
    sable = [colle(lis(f'Fantozzi-Sand{c}{i}.flac')) for c in 'LR' for i in (1, 2, 3)]
    serie('pas_sable', -34, [etagere(x, 6000, -3) for x in sable], fin=.1)
    serie('pas_terre', -34, [couches((semelle[i % 4], 0, 1), (etagere(x[:int(.24 * F)], 3500, -8), .006, -5)) for i, x in enumerate(sable)], fin=.1)
    serie('pas_pierre', -33, [etagere(colle(lis(f'Fantozzi-Stone{c}{i}.flac')), 6000, -2) for c in 'LR' for i in (1, 2, 3)], fin=.1)
    bois = [colle(lis(f'footstep_wood_0{i}.ogg')) for i in (1, 2, 3, 4)] + [colle(lis(f'wood0{i}.ogg')) for i in (1, 3)]
    serie('pas_bois', -32, [couches((x, 0, 0), (drap[i % 4], .01, -9)) for i, x in enumerate(bois)], fin=.08)
    serie('pas_neige', -32, [passe(lis(f'Snow_Shoes-{i:02d}.flac'), 70) for i in (2, 6, 7, 8, 16, 28, 35, 37)], fin=.15)
    eau = [colle(lis(q)) for q in ('footstep_wet_01', 'footstep_wet_02', 'footstep_wet_03', 'water_splash-02.flac', 'splash-slime-sfx/40_cc0_water_splash_slime_sfx/splash_14', 'splash-slime-sfx/40_cc0_water_splash_slime_sfx/splash_15')] if 0 else [colle(lis(q)) for q in ('footstep_wet_01', 'footstep_wet_02', 'footstep_wet_03', 'water_splash-02.flac', 'water_splash-03.flac')]
    serie('pas_eau', -31, [couches((x, 0, 0), (passe(semelle[i % 4], 60), 0, -8)) for i, x in enumerate(eau)], fin=.1)
    cuir = lis('rustling.ogg', 6.35, 7.35); tissu = [etagere(passe(lis('rustling.ogg', a, b), 280), 2500, 5) for a, b in ((6.4, 7.0), (11.35, 11.95), (4.1, 4.7))]
    serie('saut', -34, [couches((t[:int(.35 * F)], 0, 0), (semelle[i], 0, -2)) for i, t in enumerate(tissu)], fin=.12)
    serie('retombe', -28, [couches((semelle[i], 0, 1), (passe(lis('wood on wood 2', 1.68 + .53 * i, 1.95 + .53 * i), 40, 400), 0, -2), (etagere(feuille[i][:int(.4 * F)], 6000, -6), .01, -4), (tissu[i][:int(.35 * F)], .02, -7)) for i in range(3)], fin=.15)
    serie('glissade', -30, [couches((etagere(lis(R % i), 6000, -5), 0, 0), (passe(lis('scrape-%d.wav' % j), 150, 3500), .02, -7)) for i, j in ((3, 1), (7, 2))], fin=.35)
    serie('grimpe', -33, [couches((t, 0, 0), (lis(f'step_lth{j}.ogg', v=.85), .16, -2)) for t, j in zip(tissu, ('1', '2', '4'))], fin=.15)


# ------------------------------------------------------------------------------------------------ les gestes et les coups
@famille
def gestes():
    serie('geste', -34, [etagere(passe(colle(lis('air_move.wav', .12, .95, v)), 130), 900, 5) for v in (1.95, 2.15, 2.4, 1.8, 2.6)], fin=.10)


PLANCHE = (3.64, 7.19, 10.69, 14.38, 17.77, 25.33, 28.38, 34.86)          # un couteau qui mord une vraie planche
@famille
def hache():
    """Le fer entre dans le bois : le choc d'un marteau sur une grosse poutre, la lame qui mord, et les fibres qui éclatent."""
    o = []
    for i, t in enumerate(PLANCHE[:7]):
        p = 1.47 + .435 * i; o.append(couches((passe(lis('kitchencuttingboard01', t, t + .42, .86), 110), 0, 0), (passe(colle(lis('workshop - wood hammering.wav', .99 + .435 * i, 1.36 + .435 * i, .90)), 55), .001, -1.5), (colle(lis('wood_cracking_0%d.ogg' % (1 + i % 4))), .018, -9), (colle(lis('bfh1_wood_breaking_0%d.ogg' % (1 + i % 4))), .03, -13)))
    serie('hache', -20, o, fin=.14)
    serie('entaille', -18, [couches((x, 0, 0), (colle(lis(q)), .02, -4)) for x, q in zip(o, ('wood_breaking_01.ogg', 'wood_breaking_02.ogg', 'bfh1_wood_breaking_03', 'bfh1_wood_breaking_04'))], fin=.14)
    serie('coup', -24, [couches((passe(colle(lis('wood on wood 2', .09 + .53 * i, .48 + .53 * i)), 50), 0, 0), (passe(colle(lis('workshop - wood on wood thuds', .33 + .545 * i, .66 + .545 * i)), 90), 0, -4), (lis(f'step_cloth{1 + i % 4}.ogg'), 0, -9)) for i in range(6)], fin=.12)


@famille
def pioche():
    """La pointe de fer sur la roche : l'acier qui claque, la pierre qui s'ouvre, les éclats qui retombent."""
    fer = ('hammer_02.ogg', 'hammer_03.ogg', 'hammer_04.ogg', 'hammer_01.ogg', 'sfx100v2_metal_hit_02', 'hammer_03.ogg'); roc = ('bfh1_rock_falling_04', 'bfh1_rock_falling_07', 'bfh1_rock_falling_08', 'stones_04.ogg', 'bfh1_rock_hit_01', 'item_stone_04')
    serie('pic', -20, [couches((passe(colle(lis(f, v=.80 + .03 * i)), 200), 0, -5), (colle(lis(r, v=.84)), .001, 0), (passe(colle(lis('bfh1_rock_breaking_01', 0, .30, .9 + .04 * i)), 80), 0, -1), (passe(lis('boulder_drop_0.ogg', 0, .3), 45, 500), 0, -6)) for i, (f, r) in enumerate(zip(fer, roc))], fin=.14)
    serie('eboule', -19, [couches((colle(lis('bfh1_rock_breaking_01')), 0, 0), (colle(lis('bfh1_rock_falling_01', v=.85)), .09, -2), (passe(lis('boulder_drop_0.ogg'), 40), 0, -3)), couches((colle(lis('bfh1_rock_breaking_02', v=.85)), 0, 0), (colle(lis('bfh1_rock_falling_03', v=.8)), .12, -2), (passe(lis('boulder_drop_0.ogg', v=.9), 40), 0, -3)), couches((colle(lis('bfh1_rock_breaking_01', v=.88)), 0, 0), (colle(lis('stones_02.ogg', v=.8)), .10, -3), (passe(lis('boulder_drop_0.ogg', v=1.1), 40), .02, -3))], fin=.25)
    serie('pierre', -29, [colle(lis(q, v=.92)) for q in ('item_stone_02', 'item_stone_03', 'bfh1_rock_falling_07', 'bfh1_rock_falling_08', 'bfh1_rock_falling_05', 'sfx100v2_stones_02')], fin=.08)
    serie('metal', -29, [colle(lis(q)) for q in ('bfh1_metal_falling_03', 'bfh1_metal_falling_05', 'sfx100v2_metal_04', 'metal_02.ogg')], fin=.1)


@famille
def arbre():
    """Un vrai gros tronc : les fibres qui lâchent une à une, le feuillage dans l'air, puis le poids qui touche la terre."""
    serie('craque', -25, [couches((lis(c, v=.9), 0, 0), (passe(lis('tree_creak.flac', a, b, .8), 90), 0, -5)) for c, a, b in (('crack01', .1, 2.), ('crack03', 3.0, 4.9), ('crack06', .1, 2.))], fin=.5)
    feuilles = [couches((etagere(lis(R % a, v=.72), 6000, -6), 0, 0), (etagere(lis(R % b, v=.8), 6000, -6), .5, 0), (etagere(lis(R % c, v=.66), 6000, -6), 1.1, 2), (passe(lis('air_move.wav', v=.55), 60), .3, -4)) for a, b, c in ((3, 7, 8), (7, 13, 3))]
    serie('chute', -29, feuilles, fin=.6)
    serie('impact', -17, [couches((passe(lis(q, v=.86), 38), 0, 0), (passe(lis('Muffled Distant Explosion', .0, 1.6), 34, 220), 0, -6), (lis(R % a, v=.7), .03, -8), (lis(R % b, v=.8), .30, -11)) for q, a, b in (('impactwood05', 7, 8), ('impactwood04', 3, 11), ('impactwood20', 13, 7))], fin=.9)


@famille
def cueillette():
    serie('cueille', -30, [couches((etagere(colle(lis(R % i))[:int(.55 * F)], 5500, -7), 0, 0), (colle(lis(f'wood_cracking_0{1 + k % 4}.ogg', v=1.1)), .05 + .02 * (k % 3), -13)) for k, i in enumerate((2, 5, 9, 11, 12, 15, 16, 19))], fin=.2)
    serie('pop_bois', -36, [colle(lis(q)) for q in ('item_wood_02', 'wood_misc_08', 'wood_05.ogg', 'wood_03.ogg')], fin=.08)
    serie('pop_pierre', -36, [colle(lis(q)) for q in ('bfh1_rock_hit_01', 'bfh1_rock_falling_04', 'item_stone_02', 'item_stone_04')], fin=.08)
    serie('pop_doux', -38, [etagere(colle(lis(R % i))[:int(.25 * F)], 5000, -8) for i in (10, 12, 18, 17)], fin=.15)
    serie('pop_metal', -37, [colle(lis(q)) for q in ('bfh1_metal_falling_05', 'bfh1_metal_hit_01', 'sfx100v2_metal_03')], fin=.08)


# ------------------------------------------------------------------------------------------------ bois, maison, atelier
def marteau(t, v=1.): return passe(colle(lis('workshop - wood hammering.wav', t, t + .40, v)), 60)


@famille
def maison():
    serie('planche', -29, [colle(lis(q)) for q in ('wood_falling_02.ogg', 'wood_falling_03.ogg', 'item_wood_01', 'wood_falling_04.ogg', 'bfh1_wood_falling_02')], fin=.1)
    serie('pose', -23, [couches((colle(lis(q)), 0, -1), (marteau(a), .17, 0), (marteau(b), .40, 1)) for q, a, b in (('wood_slam_02', .99, 2.29), ('bfh1_wood_falling_01', 1.43, 3.97), ('wood_slam_03', 3.97, 5.27), ('wood_slam_01', 6.09, 6.52))], fin=.16)
    serie('pose_pierre', -23, [couches((passe(lis('boulder_drop_0.ogg', v=v), 45), 0, 0), (colle(lis(q, v=.85)), .02, -3)) for q, v in (('item_stone_01', 1.1), ('stones_01.ogg', .95), ('bfh1_rock_falling_02', 1.2))], fin=.15)
    serie('pose_douce', -29, [couches((etagere(passe(lis('rustling.ogg', a, a + .5), 200), 2500, 5), 0, 0), (colle(lis(q)), .06, -3)) for a, q in ((6.4, 'wood_05.ogg'), (11.4, 'item_wood_02'), (4.1, 'wood_misc_08'))], fin=.12)
    serie('demonte', -24, [couches((colle(lis(a)), 0, 0), (colle(lis(b)), .11, -1)) for a, b in (('bfh1_wood_breaking_03', 'wood_falling_05.ogg'), ('wood_breaking_01.ogg', 'wood_falling_01.ogg'), ('wood_squeak_01', 'bfh1_wood_falling_01'))], fin=.15)
    serie('porte_ouvre', -27, [couches((passe(lis(a), 50), 0, 0), (passe(lis('creaky_door_hinge', t, t + .9), 200), .08, -9)) for a, t in (('DoorOpen06.flac', .2), ('DoorOpen08.flac', 1.3), ('DoorOpen07.flac', 2.6))], fin=.2)
    serie('porte_ferme', -25, [passe(lis(f'DoorClose{i}.flac'), 45) for i in ('07', '08', '09')], fin=.2)
    serie('coffre_ouvre', -29, [couches((colle(lis('wooded_box_open')), 0, 0), (colle(lis('wood_squeak_02')), .06, -8)), couches((colle(lis('wood_close_02')), .0, -3), (colle(lis('wood_squeak_01')), .03, -6))], fin=.12)
    serie('coffre_ferme', -28, [colle(lis('wood_close_01')), colle(lis('wood_close_02'))], fin=.12)
    serie('casse', -23, [couches((colle(lis(a)), 0, 0), (colle(lis(b)), .05, -3)) for a, b in (('wood_breaking_01.ogg', 'wood_falling_04.ogg'), ('bfh1_wood_breaking_03', 'bfh1_wood_falling_02'), ('wood_breaking_02.ogg', 'wood_falling_02.ogg'))], fin=.12)


@famille
def atelier():
    """Fabriquer : on entend le travail de la matière, pas une clochette."""
    serie('fabrique_bois', -27, [couches((marteau(a), 0, 0), (marteau(a + .43), .22, 0), (marteau(a + .87), .45, 1), (colle(lis(q)), .70, -3)) for a, q in ((.99, 'item_wood_03'), (3.53, 'wood_05.ogg'), (5.23, 'item_wood_02'))], fin=.15)
    serie('fabrique_pierre', -27, [couches(*[(colle(lis(q, v=.95)), .19 * k, g) for k, (q, g) in enumerate(l)]) for l in ([('item_stone_03', 0), ('bfh1_rock_hit_01', -2), ('bfh1_rock_falling_08', 1)], [('bfh1_rock_hit_01', -1), ('item_stone_04', 0), ('bfh1_rock_falling_07', 1)], [('bfh1_rock_falling_04', 0), ('item_stone_02', -1), ('stones_04.ogg', 0)])], fin=.12)
    serie('fabrique_tissu', -30, [couches((etagere(passe(lis('rustling.ogg', a, b), 260), 2500, 6), 0, 0), (colle(lis(R % r))[:int(.4 * F)], .25, -8)) for a, b, r in ((6.3, 7.3, 12), (11.3, 12.3, 10), (4.0, 5.0, 18))], fin=.2)
    serie('fabrique_metal', -25, [passe(lis('workshop - ' + q, a, b), 90) for q, a, b in (('metal hammering 3.wav', 0, 1.35), ('metal hammering 2.wav', 0, 1.3), ('metal hammering 5_2.wav', 0, 1.3))], fin=.25)
    serie('fabrique_cuisine', -29, [couches((colle(lis('stiring_cup_short.wav', a, a + 1.0)), 0, 0), (colle(lis(q)), 0, -5)) for a, q in ((.2, 'dishes_02.ogg'), (1.6, 'dishes_04.ogg'), (2.9, 'dishes_01.ogg'))], fin=.25)
    serie('pilon', -27, [couches((passe(lis(f'scrape-{a}.wav'), 150), 0, 0), (colle(lis(q, v=.8)), .05, -3), (colle(lis(q, v=.86)), .55, -2)) for a, q in ((4, 'item_stone_02'), (5, 'item_stone_04'), (7, 'item_stone_03'))], fin=.25)
    serie('scie', -28, [passe(lis('saw_-_starninjas', a, b), 120) for a, b in ((.3, 1.55), (1.5, 2.75), (2.9, 4.15))], fin=.2)
    serie('allume', -28, [couches((lis('ignition.flac', v=.8), .10, 0), (colle(lis('zipclick.flac')), 0, -2)), couches((lis('ignition.flac', v=.7), .08, 0), (colle(lis('item_stone_03')), 0, -2))], fin=.35)
    serie('verre', -32, [colle(lis(q)) for q in ('bottle-glass-cork-01.wav', 'bottle-close-01.flac', 'sfx100v2_glass_02')], fin=.1)


# ------------------------------------------------------------------------------------------------ manger, boire, eau
@famille
def corps():
    g = [passe(lis(f'swallow-0{i}.flac'), 90) for i in (1, 3, 4, 5)]; glou = [lis(f'bottle-shake-{i}.flac') for i in ('07', '08', '10', '06')]
    serie('boire', -30, [couches((glou[i], 0, -8), (g[i], .10, 0), (g[(i + 1) % 4], .58, -1), (g[(i + 2) % 4], 1.05, -3)) for i in range(3)], fin=.15)
    serie('mange', -30, [colle(lis(q)) for q in ('crunch_1_0.ogg', 'crunch_2_0.ogg', 'crunch_6_0.ogg', 'apple_bite_0', 'crunch.6.ogg')], fin=.15)
    serie('mache', -32, [passe(lis('skippy', 0, None)[:0] if 0 else lis('eating.wav', a, b), 120) for a, b in ((0, .8), (.55, 1.3), (1.0, 1.85))], fin=.15)


@famille
def eau():
    serie('eau', -28, [colle(passe(lis('loop_water_01', 0, 1.5), 80)), colle(passe(lis('loop_water_03', .2, 1.6), 80)), passe(lis('sfx100v2_loop_water_02', 1, 2.5), 80)], fin=.35)
    serie('verse', -28, [couches((passe(lis('loop_water_03', .1, 1.3), 120), 0, 0), (lis(R % 12), .1, -10)), couches((passe(lis('loop_water_01', .4, 1.7), 120), 0, 0), (lis(R % 10), .2, -10))], fin=.4)
    serie('plouf', -21, [couches((passe(lis('cannon_miss_0'), 40), 0, 0), (lis(q), 0, -3)) for q in ('splash1_0.wav', 'splash2_0.wav', 'water_splash-04.flac')], fin=.4)
    serie('nage', -32, [lis('swim.wav', a, b) for a, b in ((0, .75), (.6, 1.3), (1.15, 1.85))] + [lis('water_splash-03.flac')], fin=.2)
    serie('bulles', -33, [lis(q) for q in ('bubbles-single1', 'bubbles-single2', 'sfx_0/bubble_01' if 0 else 'bubble_01.ogg')], fin=.1)
    serie('coquille', -27, [couches((colle(lis('crunch_2_0.ogg', v=.72)), 0, 0), (colle(lis('bfh1_rock_falling_08', v=.9)), .02, -4), (colle(lis('mud_09.ogg')), .18, -6)), couches((colle(lis('crunch_6_0.ogg', v=.70)), 0, 0), (colle(lis('item_stone_03', v=.8)), .02, -4), (colle(lis('mud_07.ogg')), .20, -7))], fin=.2)


# ------------------------------------------------------------------------------------------------ le sac, la carte, le carnet
@famille
def papier():
    t = [etagere(passe(lis('rustling.ogg', a, b), 260), 2500, 6) for a, b in ((6.45, 6.95), (11.35, 11.85), (4.15, 4.6), (2.35, 2.85))]
    serie('ouvre', -35, [couches((t[i], 0, 0), (lis(f'step_lth{j}.ogg'), .03, -6)) for i, j in ((0, '1'), (1, '4'))], fin=.15)
    serie('ferme', -37, [t[2], t[3]], fin=.15)
    serie('clic', -42, [passe(colle(lis(q)), 300) for q in ('wood_02.ogg', 'item_misc_04', 'wood_misc_05')], fin=.06)
    serie('non', -36, [passe(colle(lis(q)), 90) for q in ('wood_misc_07', 'wood_hammer_02')], fin=.08)
    serie('carte_ouvre', -33, [lis('snd_use_map')], fin=.2); serie('carte_ferme', -35, [lis('snd_close_map')], fin=.2)
    pages = [f for f in TOUS if '10-book-page-flips' in f][:10]
    serie('page', -35, [colle(lis(os.path.relpath(f, Z).split('/', 1)[1])) for f in pages[:4]], fin=.15)
    serie('ecrit', -36, [couches((etagere(colle(lis('chalk_drawing_0%d.mp3' % a)), 6000, -6), 0, 0), (lis('Paper Sound - 2.wav'), 0, -7)) for a in (1, 2)], fin=.15)
    serie('niveau', -27, [couches((passe(colle(lis('wood on wood 2', 1.68, 2.15, .8)), 45), 0, 0), (passe(colle(lis('wood on wood 2', 2.73, 3.2, .8)), 45), .21, 1), (colle(lis('book_04.ogg')), .36, -9))], fin=.3)


# ------------------------------------------------------------------------------------------------ orage, explosions
@famille
def tonnerres():
    serie('tonnerre', -24, [passe(lis('rain-thunder.ogg', 21.9, 36.), 28), passe(lis('sfx100v2_thunder_01', v=.82), 28), passe(lis('rain-thunder.ogg', 26.3, 41., .85), 28)], fin=3.)
    serie('explosion', -11, [couches((passe(lis('Chunky Explosion'), 28), 0, 0), (passe(lis('explosion1_0.ogg', 0, 2.4), 60), 0, -3), (colle(lis('bfh1_rock_falling_01', v=.8)), .55, -15), (colle(lis('stones_02.ogg', v=.85)), .85, -18)), couches((passe(lis('Chunky Explosion', v=.9), 28), 0, 0), (passe(lis('explosion3.ogg'), 60), 0, -2), (colle(lis('bfh1_rock_falling_03', v=.8)), .6, -15))], fin=1.)
    gronde = passe(lis('Chunky Explosion', .0, 2.6, .33), 30); n = len(gronde); gronde *= (np.linspace(0, 1, n) ** 1.6)[:, None]; souffle = passe(lis('storm_arwen', 12, 12 + n / F), 120) * (np.linspace(.05, 1, n) ** 2)[:, None]
    serie('meteore', -20, [couches((gronde, 0, 0), (souffle, 0, 0))], fin=.5)
    m = lis('fuse_0'); m = m[int(.05 * F):int(.50 * F)]; h = int(.12 * F); y = np.zeros((int(5.6 * F), 2)); i = 0; rng = np.random.default_rng(3); w = np.sin(np.linspace(0, np.pi, len(m)))[:, None] ** .8
    while i + len(m) < len(y): y[i:i + len(m)] += m * w * rng.uniform(.75, 1.1); i += len(m) - h - int(rng.uniform(0, .1) * F)
    serie('meche', -27, [y], fin=.05)


# ------------------------------------------------------------------------------------------------ l'air du dehors (grandes boucles en stéréo)
@famille
def dehors():
    """De vrais lieux enregistrés en stéréo. On enlève seulement le grondement des routes lointaines, tout en bas."""
    k = dict(bed=True, q=4)
    ecrit('air_foret', boucle(sans(passe(lis('~birds.ogg', 2, 126), 260, None, 3), (4836, 45))), -40, **k)
    ecrit('air_plaine', boucle(sans(passe(lis('park_ambience_birds.wav', 40, 140), 300, None, 3), (445, 40))), -42, **k)
    ecrit('air_vent', boucle(passe(lis('storm_arwen', 8, 108), 170)), -38, **k)
    ecrit('air_rafale', boucle(etagere(passe(lis('~wind.ogg', .2, 14.6), 110), 500, 5)), -36, **k)
    ecrit('air_nuit', boucle(passe(lis('~summer-night.ogg', .5, 48.8), 250, None, 3)), -42, **k)
    ecrit('air_grillons', boucle(passe(lis('cricketsounds090613.wav', 0, 38), 500)), -44, **k)
    ecrit('air_mer', boucle(sans(passe(lis('~waves.ogg', 1, 117), 60), (268, 40)), 4.), -36, **k)
    ecrit('air_lac', boucle(passe(lis('VistulaShort', 20, 100), 110)), -40, **k)
    ecrit('air_ruisseau', boucle(passe(lis('~stream.ogg', 5, 75), 110)), -37, **k)
    ecrit('air_cascade', boucle(passe(lis('park_ambience_river.wav', 30, 75), 60)), -30, **k)
    ecrit('air_pluie', boucle(sans(passe(lis('amb_rain2.flac', 60, 135), 130), (222, 14), (232, 20), (256, 25), (269, 25))), -32, **k)
    sous = passe(lis('park_ambience_river.wav', 100, 130, .45), 35, 420) * 3; b = passe(lis('loop_bubbles_02', 0, 7.2, .8), 150); n = len(sous)
    ecrit('air_sous_l_eau', boucle(couches((sous, 0, 0), (b, 5, -9), (b, 24, -12), (b, 43, -10))[:n]), -36, **k)
    ecrit('feu', boucle(passe(lis('~fireplace.ogg', .3, 25.3), 110), 1.5), -32, stereo=False, plafond=.30, **k)


@famille
def betes():
    """Des chants isolés, posés ici et là dans les arbres : on sait d'où ils viennent."""
    o = lis('birds-isaiah'); serie('oiseau', -34, [passe(o[int(a * F):int(b * F)].copy(), 900) for a, b in ((1.35, 3.0), (3.6, 5.4), (8.2, 9.6), (11.3, 12.9), (16.6, 18.3), (20.1, 21.9), (24.2, 25.9), (27.4, 29.2))], stereo=False, fin=.25)
    serie('corbeau', -38, [passe(lis('crow_0.ogg'), 300), passe(lis('Crows.ogg', 2.0, 5.2), 500)], stereo=False, fin=.3)
    serie('grenouille', -38, [passe(lis(q), 300) for q in ('ribbit_02', 'ribbit_03', 'croak_04')], stereo=False, fin=.1)
    serie('sauterelle', -42, [passe(lis('grasshopper.flac'), 2000), passe(lis('insect0.ogg'), 2500), passe(lis('insect2.ogg'), 2500)], stereo=False, fin=.1)


@famille
def fete():
    """La pelle qui entre dans la terre, le rouet qui tourne, et les feux d'artifice."""
    terre = [colle(lis(f'Fantozzi-Sand{c}{i}.flac')) for c, i in (('L', 1), ('R', 2), ('L', 3))]
    serie('pelle', -27, [couches((etagere(etagere(passe(lis('shovel-sound/shovel_0', v=v * .9), 90), 2600, -8), 7000, -6), 0, 0), (passe(lis('step_lth2.ogg', v=.62), 45, 700), .02, 1), (etagere(passe(t, 80), 3500, -8), .09, -3), (etagere(passe(t[:int(.3 * F)], 120), 3500, -5), .60 / v, -7)) for t, v in zip(terre, (1., .88, 1.1))], fin=.15)
    serie('fabrique_rouet', -31, [couches((passe(lis('spinning-wheel-0/spinning_0', v=v), 90), 0, 0), (passe(lis('spinning-wheel-0/spinning_0', .1, v=v), 90), .98 / v, -1), (etagere(colle(lis(R % r))[:int(.5 * F)], 6000, -5), .35, -9)) for v, r in ((1., 12), (.9, 10))], fin=.25)
    serie('fusee', -24, [couches((passe(lis('shot_0%d.ogg' % i), 60), 0, 0), (etagere(passe(lis('air_move.wav', .12, .95, v), 180), 1200, 6), .03, -3), (etagere(passe(lis('air_move.wav', .12, .95, v * .8), 250), 1500, 7), .38, -6)) for i, v in ((1, .62), (2, .70), (3, .55))], fin=.5)
    petille = passe(lis('fw_04.ogg', .62, 1.78), 700)
    serie('artifice', -17, [couches((passe(lis(a + '.ogg'), 35), 0, 0), (passe(lis('Chunky Explosion', 0, 1.6, v), 28, 900), 0, -5), (petille, .42, -9), (petille[::-1], .95, -14)) for a, v in (('bang_06', 1.), ('bang_10', .9), ('fw_06', 1.1), ('cannon_02', .95))], fin=.7)


# ------------------------------------------------------------------------------------------------ la ferme
@famille
def ferme_():
    """De vraies vaches, de vraies poules, de vrais coqs (prises CC0). Un veau : la même voix, dans une plus petite gorge."""
    meuh = [('1-81269-A-3', .02, 1.86), ('3-163727-A-3', .02, 2.02), ('5-194899-C-3', .62, 2.56), ('5-194899-D-3', .55, 2.28), ('5-194899-B-3', 1.38, 2.52), ('4-174860-B-3', .22, 1.78)]
    prise = lambda f, a, b, v=1., bas=70: passe(lis('@' + f, a, b, v), bas)
    serie('meuh', -23, [prise(*m) for m in meuh], stereo=False, fin=.22)
    serie('meuh_bas', -27, [prise('5-194899-A-3', .62, 1.28), prise('5-194899-D-3', 3.62, 4.42), prise('4-181955-A-3', 3.55, 4.68, 1., 90)], stereo=False, fin=.2)
    serie('taureau', -22, [prise('1-202111-A-3', .58, 1.98, 1., 45), prise('1-202111-A-3', 3.0, 4.36, 1., 45)], stereo=False, fin=.2)
    serie('veau', -26, [prise(f, a, b, v, 130) for (f, a, b), v in zip((meuh[1], meuh[4], meuh[3], ('5-194899-A-3', .62, 1.28)), (1.62, 1.55, 1.70, 1.85))], stereo=False, fin=.15)
    cot = [('3-187549-B-6', .12, .36), ('3-187549-B-6', .58, .84), ('3-187549-A-6', .22, .66), ('4-197103-A-6', .22, .70), ('4-232495-A-6', .78, .98), ('4-232495-A-6', 1.95, 2.48), ('4-232495-A-6', 2.32, 2.92)]
    serie('cot', -34, [prise(f, a, b, 1., 260) for f, a, b in cot], stereo=False, fin=.06)
    serie('caquete', -28, [prise('3-187549-B-6', 1.38, 2.18, 1., 220), prise('3-187549-B-6', 4.02, 4.96, 1., 220), prise('4-232495-A-6', .78, 1.52, 1., 220), prise('4-197103-A-6', .88, 1.60, 1., 260), prise('3-187549-A-6', 2.36, 3.46, 1., 220)], stereo=False, fin=.1)
    serie('cocorico', -23, [prise(f, a, b, 1., 200) for f, a, b in (('3-149189-A-1', 1.66, 3.36), ('2-81270-A-1', 1.92, 4.14), ('5-200334-B-1', .52, 2.42), ('5-200339-A-1', 1.30, 3.24), ('5-233160-A-1', .24, 1.94))], stereo=False, fin=.12)
    def piou(a, b, v=1.): x = lis('@3-116135-A-1', a, b); x = sosfilt(butter(8, 2450, 'high', fs=F, output='sos'), x, axis=0); return x if v == 1. else np.stack([np.interp(np.arange(0, len(x) - 1, v), np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
    un_, deux, trois = piou(1.47, 1.66), piou(1.87, 2.07), piou(.15, .30)
    serie('piou', -37, [couches((un_, 0, 0), (deux, .24, -2)), deux, couches((trois, 0, -2), (un_, .19, 0), (piou(1.47, 1.66, 1.06), .42, -3)), un_, couches((piou(1.87, 2.07, 1.08), 0, 0), (trois, .27, -3))], stereo=False, fin=.04)
    jet = lambda a, v, q='loop_water_03': couches((passe(lis(q, a, a + .26, v), 700), 0, 0), (passe(lis(q, a + .3, a + .5, v * .8), 350, 2600), .05, -6))
    serie('trait', -33, [fondu(jet(a, v), .03, .16) for a, v in ((.2, 1.25), (.55, 1.35), (.9, 1.2), (1.1, 1.4))], stereo=False, fin=.14)
    herbe = [colle(lis(R % i)) for i in (9, 15, 17, 18)]; serie('arrache', -38, [couches((etagere(passe(h[:int(.22 * F)], 400), 6000, -6), 0, 0), (passe(lis('eating.wav', a, a + .35), 200, 3500), .16, -7)) for h, a in zip(herbe, (.0, .55, 1.0, .3))], stereo=False, fin=.12)
    serie('aile', -33, [couches(*[(passe(lis(f'step_cloth{1 + (k + j) % 4}.ogg', 0, .16, 1.15), 180), .085 * k, -1.2 * k) for k in range(5)]) for j in range(3)], stereo=False, fin=.1)
    ecrit('cloche_1', couches((lis('CC0-SFX_0/bell_01', v=.50), 0, 0), (lis('CC0-SFX_0/bell_02', v=.52), .30, -2), (lis('CC0-SFX_0/bell_01', v=.51), .58, -2)), -29, stereo=False, fin=.5)
    serie('oeuf', -36, [couches((colle(lis('wood_05.ogg', v=1.5))[:int(.1 * F)], 0, 0), (etagere(colle(lis(R % i))[:int(.3 * F)], 5000, -8), .02, -2)) for i in (10, 12)], stereo=False, fin=.1)


# ------------------------------------------------------------------------------------------------ la version 19 : le raptor et les armes
@famille
def raptor_():
    """De vraies bêtes, ralenties : une poule et un corbeau dans une gorge deux fois plus grande, une chauve-souris pour l'aigu, un ours pour le souffle."""
    poule = lambda f, a, b, v: passe(lis('@' + f, a, b, v), 110); chauve = lambda i, a, b, v: passe(lis(f'bat_0{i}.flac', a, b, v), 350); ours = lambda i, v: passe(lis(f'bear_0{i}.flac', v=v), 60)
    serie('raptor_cri', -25, [couches((poule('3-187549-B-6', 1.38, 2.18, .62), 0, 0), (chauve(2, .15, .60, .40), .02, -7), (ours(1, 1.3), 0, -9)), couches((poule('4-232495-A-6', .78, 1.52, .58), 0, 0), (chauve(3, .1, .5, .42), .03, -8), (ours(2, 1.35), 0, -9)),
          couches((poule('3-187549-A-6', .22, .66, .55), 0, 0), (ours(1, 1.5), .02, -7)), couches((poule('4-197103-A-6', .88, 1.60, .60), 0, 0), (chauve(1, .2, .6, .36), .04, -9))], stereo=False, fin=.12)
    serie('raptor_rugit', -20, [couches((poule('3-187549-A-6', 2.36, 3.46, .50), 0, 0), (chauve(2, .05, .95, .38), .06, -4), (ours(1, .78), 0, -3), (passe(lis('crow_0.ogg', v=.48), 200), .10, -6)),
          couches((poule('3-187549-B-6', 4.02, 4.96, .47), 0, 0), (chauve(3, .05, .85, .36), .08, -4), (ours(2, .80), 0, -3)), couches((poule('4-197103-A-6', .88, 1.60, .42), 0, 0), (chauve(2, .4, 1.3, .40), .03, -5), (ours(2, .70), 0, -2))], stereo=False, fin=.35)
    serie('raptor_souffle', -33, [passe(ours(1, .62), 90, 3500), passe(ours(2, .66), 90, 3500), passe(ours(1, .74), 90, 3000)], stereo=False, fin=.25)
    serie('raptor_mord', -24, [couches((fondu(passe(colle(lis(q, v=1.25)), 120)[:int(.30 * F)], .002, .12), .05, 0), (ours(i, 1.45)[:int(.55 * F)], 0, -3), (lis(R % k, v=1.3)[:int(.35 * F)], .04, -9)) for q, i, k in (('impactwood05', 1, 9), ('impactwood04', 2, 15), ('impactwood20', 1, 17))], stereo=False, fin=.12)
    serie('raptor_meurt', -22, [couches((poule('3-187549-A-6', 2.36, 3.46, .40), 0, 0), (ours(1, .60), 0, -3), (passe(lis('crow_0.ogg', v=.40), 150), .25, -5)), couches((poule('3-187549-B-6', 1.38, 2.18, .38), 0, 0), (ours(2, .58), .05, -2))], stereo=False, fin=.5)


@famille
def armes_():
    souffle = lambda i, v=1.: passe(colle(lis(f'swish-{i}.wav', v=v)), 120); bois = lambda a, b, v=1.: passe(colle(lis('wood on wood 2', a, b, v)), 70); cuir = lambda a, b: etagere(passe(lis('rustling.ogg', a, b), 250), 2500, 3)
    serie('arc_tend', -38, [fondu(couches((passe(lis('rustling.ogg', 6.35, 7.15, .62), 200, 3500), 0, 0), (bois(.09, .3, .7), .30, -16)), .15, .2), fondu(passe(lis('rustling.ogg', 11.35, 12.15, .58), 200, 3200), .15, .2)], stereo=False, fin=.2)
    serie('arc_lache', -26, [couches((souffle(a, 1.15), .012, 0), (bois(.09 + .53 * i, .26 + .53 * i, .62), 0, -4), (colle(lis(f'arrow-feathers-0{i + 1}.wav')), .02, -9)) for i, a in enumerate((2, 5, 9))], stereo=False, fin=.1)
    serie('fleche_bois', -24, [couches((bois(.09 + .53 * i, .48 + .53 * i, 1.25), 0, 0), (colle(lis(f'arrow-feathers-0{1 + i % 3}.wav')), .03, -12)) for i in (0, 2, 4)], stereo=False, fin=.12)
    serie('fleche_sol', -29, [couches((passe(colle(lis(f'Fantozzi-SandL{i}.flac')), 120), 0, 0), (bois(.09 + .53 * i, .3 + .53 * i, .8), 0, -5)) for i in (1, 2, 3)], stereo=False, fin=.12)
    serie('arbalete', -22, [couches((bois(.09 + .53 * i, .48 + .53 * i, .72), 0, 0), (souffle(a, .95), .015, -1), (lis('sword_clash.%d.ogg' % (i + 1), 0, .06, 1.6), 0, -12)) for i, a in enumerate((11, 13))], stereo=False, fin=.12)
    serie('recharge', -32, [couches((fondu(passe(lis('rustling.ogg', 6.35, 7.2, .6), 180, 3500), .1, .1), 0, 0), (bois(.62, .9, .9), .95, 1), (lis('sword_clash.3.ogg', 0, .05, 1.8), .96, -9)), couches((fondu(passe(lis('rustling.ogg', 11.35, 12.1, .6), 180, 3500), .1, .1), 0, 0), (bois(1.15, 1.4, .9), .90, 1), (lis('sword_clash.5.ogg', 0, .05, 1.8), .91, -9))], stereo=False, fin=.1)
    serie('epee_fend', -29, [couches((etagere(passe(colle(lis('air_move.wav', .12, .95, v)), 220), 1800, 5), 0, 0), (souffle(i, .6), .03, -6)) for i, v in ((1, 2.3), (4, 2.6), (7, 2.1), (10, 2.45))], stereo=False, fin=.1)
    serie('chair', -23, [couches((passe(colle(lis(q)), 60), 0, 0), (passe(colle(lis('workshop - wood on wood thuds', .33 + .545 * i, .66 + .545 * i)), 60, 900), 0, -5)) for i, q in enumerate(('wet_towel_on_floor-02', 'wet_towel_on_floor-05', 'wet_towel_on_floor-08', 'wet_towel_on_floor-11'))], stereo=False, fin=.12)
    serie('piege_claque', -19, [couches((passe(lis('sword_clash.%d.ogg' % i, v=.8), 150), 0, 0), (bois(.62, .95, .8), 0, -4), (lis('sword_clash.%d.ogg' % (i + 1), v=.62), .03, -8)) for i in (2, 6)], stereo=False, fin=.4)
    ecrit('portail_1', couches((fondu(passe(lis('air_move.wav', .05, 1.1, .55), 60), .2, .6), 0, 0), (fondu(passe(lis('CC0-SFX_0/bell_01', v=.25), 60, 1200), .3, .6), .1, -7)), -25, fin=.6)


if __name__ == '__main__':
    for n in (sys.argv[1:] or FAMILLES): FAMILLES[n]()
