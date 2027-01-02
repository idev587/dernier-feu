"""Les gestes des bêtes : marcher, brouter, se coucher, picorer, battre des ailes… Tout est calculé ici (les pieds restent posés par terre),
puis rangé en animations par jeu/outils/gestes.gd.   python3 atelier/outils/gestes.py [vache …] [--vue vache marche]"""
import sys, json, struct
from sculpte import *
import bovins, volailles, raptor
sys.path.insert(0, '/home/claude/depot/jeu/outils')
from maille import quat
pi2 = 2 * np.pi
sin, cos = lambda t: np.sin(pi2 * t), lambda t: np.cos(pi2 * t)
def doux(a, b, t): return float(ss(a, b, t))
def bosse(a, b, c, d, t): return float(ss(a, b, t) * (1 - ss(c, d, t)))
def cles(t, *k):
    """Passe par des valeurs, en douceur : cles(t, (0, a), (.5, b), (1, c))."""
    for (t0, a), (t1, b) in zip(k[:-1], k[1:]):
        if t <= t1: return np.array(a, 'f8') + (np.array(b, 'f8') - np.array(a, 'f8')) * doux(t0, t1, t) if t1 > t0 else np.array(b, 'f8')
    return np.array(k[-1][1], 'f8')


class Os:
    def __init__(s, O):
        s.nom = [o[0] for o in O]; s.par = [o[1] for o in O]; s.p = np.array([o[2] for o in O]); s.i = {n: k for k, n in enumerate(s.nom)}
        s.v = np.array([s.p[k] - (s.p[a] if a >= 0 else 0) for k, a in enumerate(s.par)])

    def fk(s, A, D):
        """A : angles (degrés) de chaque os, D : déplacement de son attache. Rend les rotations et les places dans le monde."""
        R, P = np.zeros((len(s.nom), 3, 3)), np.zeros((len(s.nom), 3))
        for k, a in enumerate(s.par):
            r = rot(*A[k]); v = s.v[k] + D[k]
            R[k], P[k] = (R[a] @ r, P[a] + R[a] @ v) if a >= 0 else (r, v)
        return R, P


def atteint(P0, a0, V, but, angle, prefere, raideur, t0=None, K=60.):
    """Une patte ou un cou, vu de côté : trouve les angles pour que le bout arrive à « but », en restant près de la pose préférée.
    V : les os (avant, haut) ; angle : l'angle du bout dans le monde (ou None). Radians, nombres complexes."""
    n = len(V); th = np.array(prefere if t0 is None else t0, 'f8'); prefere = np.array(prefere, 'f8'); am = 1e-2
    def ecart(th): an = a0 + np.cumsum(th); e = np.exp(1j * an) * V; d = P0 + e.sum() - but; return e, np.r_[d.real * K, d.imag * K, (th - prefere) * raideur]
    e, r = ecart(th)
    for _ in range(40):
        J = np.zeros((2 + n, n))
        for j in range(n): q = 1j * e[j:].sum(); J[0, j], J[1, j] = q.real * K, q.imag * K; J[2 + j, j] = raideur[j]
        H = J.T @ J; d = np.linalg.solve(H + am * np.diag(np.diag(H)) + 1e-9 * np.eye(n), J.T @ r); d = np.clip(d, -.4, .4); e2, r2 = ecart(th - d)
        if r2 @ r2 < r @ r: th, e, r, am = th - d, e2, r2, max(am * .3, 1e-6)
        else: am = min(am * 5, 1e4)
        if np.abs(d).max() < 1e-5: break
    return th


class Bete:
    def __init__(s, g):
        s.g = g; s.vache = g in ('vache', 'taureau', 'veau'); s.o = Os((bovins if s.vache else raptor if g == 'raptor' else volailles).squelette(g)); s.n = len(s.o.nom); i = s.o.i; p = s.o.p
        if s.vache:
            s.e = p[i['canon_ar_g']][1] / .535; s.pattes = {}
            for c in 'gd': s.pattes['av_' + c] = ['epaule_' + c, 'bras_' + c, 'avant_' + c, 'canon_' + c, 'pied_' + c]; s.pattes['ar_' + c] = ['cuisse_' + c, 'jambe_' + c, 'canon_ar_' + c, 'pied_ar_' + c]
            s.raide = {'av': [3.2, 2.2, 1., .8], 'ar': [1.6, 1., .9]}
        elif g == 'raptor': s.e = 1.; s.pattes = {'p_' + c: ['cuisse_' + c, 'jambe_' + c, 'tarse_' + c, 'pied_' + c] for c in 'gd'}; s.raide = {'p': [1.4, .9, .8]}
        else:
            s.e = p[i['tarse_g']][1] / .1085; s.pattes = {'p_' + c: ['cuisse_' + c, 'jambe_' + c, 'tarse_' + c, 'pied_' + c] for c in 'gd'}; s.raide = {'p': [1.6, 1., .9]}

    def pose(s, A_, T=(0, 0, 0), pieds=None, cou=None, D_=None, corps=None):
        """A_ : {os: angles}. T : déplacement du tronc (x, haut, avant). pieds : {patte: (avance, lève, angle du pied, {os: préférence})}, sinon les angles de A_.
        cou : (os, bout (avance, haut) dans le monde, angle de la tête dans le monde, préférences, raideurs)"""
        A, D = np.zeros((s.n, 3)), np.zeros((s.n, 3)); i = s.o.i
        for k, v in A_.items():
            if k in i: A[i[k]] = v if np.ndim(v) else (v, 0, 0)
        D[i['tronc']] = (T[0], T[1], -T[2])
        for k, v in (D_ or {}).items():
            if k in i: D[i[k]] = (v[0], v[1], -v[2])
        if corps is not None: A[i['corps']] = corps[0]; D[i['corps']] = (corps[1][0], corps[1][1], -corps[1][2])
        def chaine(noms, but, angle, pref, raid):
            R, P = s.o.fk(A, D); k = [i[x] for x in noms]; a = s.o.par[k[0]]; a0 = np.arctan2(R[a][1, 2] * -1, R[a][2, 2]) if a >= 0 else 0.; f = lambda v: complex(-v[2], v[1]); V = np.array([f(s.o.v[x] + D[x]) for x in k[1:]])
            th = atteint(f(P[k[0]]), a0, V, complex(*but), angle, np.radians(pref), np.array(raid)); A[k[:-1], 0] = np.degrees(th)
            if angle is not None: A[k[-1], 0] = angle - np.degrees(a0 + th.sum())
        if cou is not None: chaine(*cou)
        for c, pi_ in (pieds or {}).items():
            av, le, an, pref = pi_[:4]; noms = s.pattes[c]; r = s.o.p[i[noms[-1]]]; chaine(noms, (-r[2] + av, r[1] + le), an, [pref.get(x.rsplit('_', 1)[0], 0.) for x in noms[:-1]], pi_[4] if len(pi_) > 4 else s.raide[c.split('_')[0]])
        return A, D


def patte(ph, part, pas, leve, plie, an=(18, -26)):
    """Où est le pied à ce moment du pas : il recule posé par terre, puis il revient en l'air. Rend (avance, lève, angle, combien il est plié)."""
    ph %= 1.
    if ph < part: k = ph / part; return pas * (.5 - k), 0., an[1] * .55 * doux(.72, 1., k), 0.
    k = (ph - part) / (1 - part); m = k * k * (3 - 2 * k); return pas * (-.5 + m * 1.04 - .04 * np.sin(np.pi * k)), leve * np.sin(np.pi * k ** .8) ** 1.1, an[1] * (.55 + .9 * np.sin(np.pi * min(k * 1.5, 1.))) * (1 - doux(.45, .95, k)) + an[0] * bosse(.55, .85, .9, 1., k), np.sin(np.pi * k ** .75)


# ---------------------------------------------------------------- la vache
def queue(t, am=1., v=1, ph=0.):
    return {f'queue{k}': (am * (1.5 + 1.5 * sin(t * v + .1 * k)), 0, am * (3 + 3.5 * k) * sin(t * v + ph - .09 * k)) for k in (1, 2, 3, 4)}


def chasse_mouche(t, a, b, cote=1):
    """Un coup de queue sur le flanc."""
    k = np.clip((t - a) / (b - a), 0, 1); w = np.sin(np.pi * k); return {f'queue{j}': (-4 * w, 0, cote * w * np.sin(k * np.pi * 2.2 + .5 - .35 * j) * (22, 30, 34, 30)[j - 1]) for j in (1, 2, 3, 4)}


def plus(*L):
    r = {}
    for d in L:
        for k, v in d.items(): r[k] = np.array(r.get(k, (0, 0, 0)), 'f8') + (np.array(v, 'f8') if np.ndim(v) else np.array([v, 0, 0.]))
    return r


def allure(b, t, T, v, part, ph, leve, bob, hoche, tangue=0., tete=0., cou_=0., dur=1.):
    """Une allure de la vache : ph = à quel moment chaque pied se pose (arrière g, avant g, arrière d, avant d)."""
    e = b.e; pas = v * T * part; P = {}
    for c, f in zip(('ar_g', 'av_g', 'ar_d', 'av_d'), ph):
        av, le, an, pl = patte(t - f, part, pas, leve * e, 1.); ar = c[:2] == 'ar'
        P[c] = (av + (.02 * e if ar else 0), le, an, {'canon_ar': -18 * pl * dur, 'jambe': -10 * pl * dur, 'cuisse': 12 * pl * dur} if ar else {'epaule': 4 * pl, 'bras': -6 * pl, 'avant': 16 * pl * dur, 'canon': -46 * pl * dur})
    k = 1 if tangue else 2; bo = bob * e * (cos(t * k + .1) if tangue else -cos(t * 2 - .12))
    A = plus(queue(t, .8 if not tangue else .5), {'tronc': (tangue * sin(t + .05), 1.2 * sin(t), 1.4 * sin(t + .2)), 'poitrine': (-tangue * .4 * sin(t + .1), -1.6 * sin(t), -1. * sin(t + .2)), 'bassin': (tangue * .5 * sin(t + .2), 1.6 * sin(t), 1.5 * sin(t + .25)),
             'cou1': (cou_ + hoche * sin(t * k + .05), 0, 0), 'cou2': (hoche * .6 * sin(t * k), 0, 0), 'tete': (tete - hoche * 1.1 * sin(t * k - .05), 1.5 * sin(t), 0), 'oreille_g': (0, 0, -3 * sin(t * k)), 'oreille_d': (0, 0, 3 * sin(t * k))})
    return b.pose(A, (0.006 * e * sin(t), bo - .012 * e, 0), P)


FERME = [.8, .8, 1.5, 7.]


def bas(b, t, mufle, tete, baisse=.035, tangue=-5., ecart=.16, D=1.10, extra=None, garrot=-9.):
    """La tête en bas (brouter, boire) : le garrot descend, le cou s'allonge, une patte de devant avance."""
    e = b.e; o = b.o; i = o.i; lt = o.v[i['tete']]; an = tete; nez = np.array([.37, -.37]) * e                                        # le mufle, vu depuis l'attache de la tête (avance, haut)
    if b.g == 'veau': nez = nez * 1.05
    c, s_ = np.cos(np.radians(an)), np.sin(np.radians(an)); n2 = (nez[0] * c - nez[1] * s_, nez[0] * s_ + nez[1] * c); but = (mufle[0] * e - n2[0], mufle[1] * e - n2[1]); al = lambda n: tuple(o.v[i[n]] * (D - 1) * [1, 1, -1])
    return b.pose(plus({'tronc': tangue, 'poitrine': garrot, 'oreille_g': (0, 0, -6), 'oreille_d': (0, 0, 6)}, extra or {}), (0, -baisse * e, 0),
                  {'av_g': (ecart * e, 0, 0, {}, FERME), 'av_d': (-ecart * .8 * e, 0, 0, {}, FERME), 'ar_g': (-.05 * e, 0, 0, {}), 'ar_d': (.06 * e, 0, 0, {})}, (['cou1', 'cou2', 'tete'], but, an, [-58, -22], [1., 1.2]), {'cou2': al('cou2'), 'tete': al('tete')})


DEBOUT = {'epaule': 0, 'bras': 0, 'avant': 0, 'canon': 0, 'pied': 0, 'cuisse': 0, 'jambe': 0, 'canon_ar': 0, 'pied_ar': 0}
PLIE = {'epaule': -14, 'bras': 22, 'avant': 66, 'canon': -160, 'pied': -18, 'cuisse': 44, 'jambe': -24, 'canon_ar': 66, 'pied_ar': 8}


def au_sol(b, A_, F, H, dx=0., cou=None):
    """Pose la bête par terre : on cherche la hauteur et la pente du tronc pour que quelque chose la porte devant et derrière. F, H : pliage des pattes (0 à 1)."""
    e = b.e; o = b.o; i = o.i; A = dict(A_)
    for c, x in (('g', -1), ('d', 1)):
        for n in ('epaule', 'bras', 'avant', 'canon', 'pied'): A[f'{n}_{c}'] = (PLIE[n] * F, 0, x * {'epaule': 3, 'avant': 4}.get(n, 0) * F)
        for n in ('cuisse', 'jambe', 'canon_ar', 'pied_ar'): A[f'{n}_{c}'] = (PLIE[n] * H, x * {'cuisse': -10}.get(n, 0) * H, x * {'cuisse': 16, 'canon_ar': -6}.get(n, 0) * H)
    y = 0.; a = 0.; ba = np.array(A.get('tronc', (0, 0, 0)), 'f8') * np.ones(3)
    for _ in range(40):
        A['tronc'] = (ba[0] + a, ba[1], ba[2]); aa, D = b.pose(A, (0, y, dx)); R, P = o.fk(aa, D)
        av = [P[i['canon_' + c]][1] - .052 * e for c in 'gd'] + [(P[i['pied_' + c]] + R[i['pied_' + c]] @ (np.array([0, -.150, -.03]) * e))[1] for c in 'gd'] + [(P[i['poitrine']] + R[i['poitrine']] @ np.array([0, -.53, .0]))[1] * 1. if b.g != 'veau' else (P[i['poitrine']] + R[i['poitrine']] @ np.array([0, -.36, 0]))[1]]
        ar = [P[i['canon_ar_' + c]][1] - .050 * e for c in 'gd'] + [(P[i['pied_ar_' + c]] + R[i['pied_ar_' + c]] @ (np.array([0, -.155, -.03]) * e))[1] for c in 'gd'] + [(P[i['bassin']] + R[i['bassin']] @ np.array([0, -.50 if b.g != 'veau' else -.36, 0.]))[1]]
        f, h = min(av), min(ar); y -= (f + h) / 2 * .7; a -= np.degrees((f - h) / (1.25 * (.8 if b.g == 'veau' else 1))) * .6
    for j, (a_, z_) in enumerate(((-16, 0), (-34, 10), (-26, 24), (-6, 30)), 1): A[f'queue{j}'] = np.array(A.get(f'queue{j}', (0, 0, 0)), 'f8') + np.array([a_, 0, z_]) * H ** 2
    return b.pose(A, (0, y, dx), None, cou, {'pis': (0, .13 * e * H, 0)})


def gestes_vache(b):
    e = b.e; J = b.g == 'veau'; f = e ** .5; G = {}
    def mache(t, k=1.): return {'machoire': (-5.5 * k * max(0, sin(t)) - 1. * k, 4.5 * k * cos(t), 0)}
    respire = lambda t: {'poitrine': .35 * sin(t)}
    # debout, tranquille : elle respire, remue une oreille, chasse une mouche, change d'appui
    def repos(t):
        o = 14 * bosse(.20, .23, .24, .27, t) - 9 * bosse(.27, .30, .30, .34, t); o2 = 16 * bosse(.62, .65, .66, .69, t); pd = bosse(.10, .25, .55, .70, t); q = {c: (x * e, 0, 0, {}, FERME) if c[:2] == 'av' else (x * e, 0, 0, {}) for c, x in (('av_g', .05), ('av_d', -.04), ('ar_g', -.07), ('ar_d', .05))}
        return b.pose(plus(queue(t, .5), chasse_mouche(t, .36, .52), chasse_mouche(t, .78, .95, -1), respire(t * 2), {'cou1': -3 + 1.5 * sin(t), 'tete': (2 + 1.5 * sin(t + .2), 3 * sin(t + .1), 0), 'oreille_g': (0, o, -o * .5), 'oreille_d': (0, -o2, o2 * .5), 'tronc': (0, 0, 1.2 * (pd - .4))}), (.012 * e * (pd - .5), -.012 * e, 0), q)
    G['repos'] = (7.0, repos, 1, 0)
    G['marche'] = (1.22 * f, lambda t: allure(b, t, 1.22 * f, 1.10 * f, .64, (0, .25, .5, .75), .085, .010, 3.2), 1, 1.10 * f)
    G['trot'] = (.74 * f, lambda t: allure(b, t, .74 * f, 2.6 * f, .42, (0, .5, .5, 0), .13, .022, 2.2, tete=4, cou_=3), 1, 2.6 * f)
    G['galop'] = (.50 * f, lambda t: allure(b, t, .50 * f, 5.6 * f, .29, (0, .47, .12, .60), .20, .050, 6., tangue=5., tete=14, cou_=-8, dur=1.2), 1, 5.6 * f)
    # brouter : arracher l'herbe par petits coups, mâcher, avancer le mufle
    def broute(t):
        k = (t * 6) % 1; c = bosse(0, .25, .3, .55, k); w = .07 * sin(t); return bas(b, t, (1.40 + w - .03 * c, .045 + .020 * c), -34 + 5 * c, baisse=.055, tangue=-7.5, garrot=-17., D=1.20, extra=plus(queue(t, .6), chasse_mouche(t, .3, .48), mache(t * 9, .7), {'cou1': (0, 4 * sin(t), 0), 'cou2': (0, 4 * sin(t), 0)}))
    G['broute'] = (5.4, broute, 1, 0)
    G['auge'] = (4.0, lambda t: bas(b, t, (1.56 + .03 * sin(t), (.44 if not J else .40) + .02 * sin(t * 3)), -30 + 3 * sin(t * 3), baisse=.02, tangue=-1, ecart=.07, D=1.03, extra=plus(queue(t, .6), mache(t * 6))), 1, 0)
    G['boit'] = (4.0, lambda t: bas(b, t, (1.56, (.40 if not J else .37) + .008 * sin(t * 4)), -32, baisse=.025, tangue=-1, ecart=.08, D=1.03, extra=plus(queue(t, .5), {'machoire': -2 - 1.5 * sin(t * 4)})), 1, 0)
    # boire à la rivière : le mufle au ras du sol
    G['boit_bas'] = (4.0, lambda t: bas(b, t, (1.42, .02 + .008 * sin(t * 4)), -34, baisse=.06, tangue=-7.5, garrot=-18., D=1.20, extra=plus(queue(t, .5), {'machoire': -2 - 1.5 * sin(t * 4)})), 1, 0)
    # se coucher : les genoux d'abord ; se lever : l'arrière d'abord
    G['se_couche'] = (2.6, lambda t: au_sol(b, plus(queue(t, .4), {'cou1': -16 * bosse(0, .35, .55, .95, t), 'tete': 12 * bosse(0, .35, .6, 1, t)}), doux(.02, .48, t), doux(.40, 1., t)), 0, 0)
    G['couche'] = (6.0, lambda t: au_sol(b, plus(queue(t, .25), {'cou1': (4 + 1.5 * sin(t), 0, 0), 'tete': (2 * sin(t + .3), 5 * sin(t), 0), 'oreille_g': (0, 14 * bosse(.3, .33, .34, .38, t), 0), 'oreille_d': (0, -14 * bosse(.7, .73, .74, .78, t), 0)}, mache(t * 7), respire(t * 2)), 1, 1), 1, 0)
    G['dort'] = (5.0, lambda t: au_sol(b, plus({'cou1': (0, 8, 0), 'cou2': (0, 8, 0), 'oreille_g': (0, 0, 14), 'oreille_d': (0, 0, -14)}, respire(t)), 1, 1, 0., (['cou1', 'cou2', 'tete'], (1.16 * e, .245 * e), 24, [-50, -10], [1., 1.])), 1, 0)
    G['se_leve'] = (2.2, lambda t: au_sol(b, plus(queue(t, .5), {'cou1': -20 * bosse(0, .25, .45, .85, t), 'tete': 14 * bosse(0, .3, .5, .9, t)}), 1 - doux(.45, 1., t), 1 - doux(.0, .55, t)), 0, 0)
    # meugler : le cou s'allonge, la gueule s'ouvre
    G['beugle'] = (2.2, lambda t: b.pose(plus(queue(t, .4), (lambda k: {'cou1': 7 * k, 'cou2': 9 * k, 'tete': 24 * k, 'machoire': -17 * bosse(.18, .34, .68, .88, t) - 1.5 * sin(t * 9) * k, 'oreille_g': (0, 0, 12 * k), 'oreille_d': (0, 0, -12 * k), 'poitrine': 1.5 * k})(bosse(.02, .25, .72, 1., t))), (0, -.012 * e, 0), {c: (x * e, 0, 0, {}, FERME) if c[:2] == 'av' else (x * e, 0, 0, {}) for c, x in (('av_g', .05), ('av_d', -.04), ('ar_g', -.07), ('ar_d', .05))}), 0, 0)
    # coup de tête (le taureau qui charge), caresse, mort
    G['coup'] = (.75, lambda t: b.pose({'tronc': -5 * bosse(0, .3, .4, 1, t), 'cou1': cles(t, (0, 0), (.32, -40), (.55, 16), (1, 0)), 'cou2': cles(t, (0, 0), (.32, -20), (.55, 14), (1, 0)), 'tete': cles(t, (0, 0), (.32, -14), (.55, 34), (1, 0))}, (0, -.03 * e, .10 * e * bosse(.2, .5, .55, 1, t)), {c: (x * e, 0, 0, {}, FERME) if c[:2] == 'av' else (x * e, 0, 0, {}) for c, x in (('av_g', .10), ('av_d', -.08), ('ar_g', -.10), ('ar_d', .06))}), 0, 0)
    G['caresse'] = (3.2, lambda t: b.pose(plus(queue(t, .8), (lambda k: {'cou1': (-4 * k, 0, 0), 'cou2': (4 * k, 0, 5 * k), 'tete': (8 * k, 0, (9 + 3 * sin(t * 2)) * k), 'oreille_g': (0, 0, 20 * k), 'oreille_d': (0, 0, -20 * k)})(bosse(0, .2, .8, 1, t))), (0, -.012 * e, 0), {c: (x * e, 0, 0, {}, FERME) if c[:2] == 'av' else (x * e, 0, 0, {}) for c, x in (('av_g', .05), ('av_d', -.04), ('ar_g', -.07), ('ar_d', .05))}), 0, 0)
    def meurt(t):
        k = doux(.15, .72, t); r = 86 * k + 4 * np.sin(np.pi * np.clip((t - .72) / .28, 0, 1)) * (1 - t) * 3; pv = np.array([0, .96 if not J else .93, 0.]); cible = .345 if not J else .24; y = pv[1] + (cible - pv[1]) * doux(.2, .74, t); Rz = rot(0, 0, r); d = np.array([-.25 * k * e, y, 0]) - Rz @ pv
        A = {'cou1': (-18 * k, 0, 0), 'cou2': (-8 * k, 0, 0), 'tete': (10 * k, 0, -10 * k)}
        for c, x in (('g', -1), ('d', 1)):
            w = 1. if c == 'g' else .8; A.update({f'bras_{c}': 8 * k * w, f'avant_{c}': (18 * k * w + 30 * bosse(.1, .4, .5, .9, t), 0, x * 3 * k), f'canon_{c}': -30 * k * w - 30 * bosse(.1, .4, .5, .9, t), f'cuisse_{c}': -8 * k * w, f'canon_ar_{c}': -16 * k * w})
        return b.pose(A, (0, 0, 0), None, corps=((0, 0, r), (d[0], d[1], 0)))
    G['meurt'] = (1.7, meurt, 0, 0)
    return G


# ---------------------------------------------------------------- la poule
def gestes_poule(b):
    e = b.e; J = b.g == 'poussin'; T_ = b.g == 'coq'; f = e ** .5; G = {}; o = b.o; i = o.i; r = o.p; av0 = {c: -r[i['pied_' + c]][2] for c in 'gd'}
    tp = np.array([-r[i['tete']][2], r[i['tete']][1]])
    def ailes(ouvre=0., bat=0., pend=0.): return {'aile_d': (bat, ouvre, pend), 'aile_g': (bat, -ouvre, -pend), 'main_d': (bat * .5, ouvre * .25, 0), 'main_g': (bat * .5, -ouvre * .25, 0)}
    def tout(A, T=(0, 0, 0), pieds=None, tete=(0, 0), an=0., pref=(0, 0), long=0.):
        p = {'p_' + c: (0, 0, 0, {}) for c in 'gd'}; p.update(pieds or {}); return b.pose(A, T, p, (['cou1', 'cou2', 'tete'], (tp[0] + tete[0] * e, tp[1] + tete[1] * e), an, list(pref), [1., 1.]), {k: tuple(o.v[i[k]] * long * [1, 1, -1]) for k in ('cou2', 'tete')})
    def pas_(t, T, v, part, leve, bob, am, pench, penche_tete=0., ouvre=0.):
        pas = v * T * part; P = {}
        for c, k in (('g', 0), ('d', .5)): a, l, an, pl = patte(t - k, part, pas, leve * e, 1., (14, -48)); P['p_' + c] = (a + .004 * e, l + .050 * e * max(0., -np.sin(np.radians(an))), an, {'cuisse': 16 * pl, 'jambe': -16 * pl, 'tarse': 8 * pl})
        q = (t * 2 + .15) % 1; h = am * (cles(q, (0, -1), (.30, 1), (1, -1)) if am else 0)                                                   # la tête reste sur place, puis rattrape le corps d'un coup
        return tout(plus({'tronc': (pench, 3 * sin(t), 3.5 * sin(t + .25)), 'queue': (2 * sin(t * 2), -4 * sin(t), 0)}, ailes(ouvre, 3 * sin(t * 2) if ouvre else 0)), (.006 * e * sin(t + .25), bob * e * cos(t * 2) - .004 * e, 0), P, (h + penche_tete, pench * .0015 + .002 * sin(t * 2)), 0)
    v1 = .50 * f if not J else .13; v2 = 2.3 * f if not J else .62; T1 = .56 * f if not J else .26; T2 = .30 * f if not J else .15
    G['marche'] = (T1, lambda t: pas_(t, T1, v1, .62, .030, .004, .020, 0), 1, v1)
    G['course'] = (T2, lambda t: pas_(t, T2, v2, .36, .050, .010, 0., -10, .035, 10), 1, v2)
    # debout : la tête bouge par petits coups secs, comme une vraie poule
    def repos(t):
        L = cles(t, (0, 0), (.08, 0), (.10, 24), (.27, 24), (.29, -14), (.46, -14), (.48, 6), (.66, 6), (.68, -30), (.84, -30), (.87, 0), (1, 0)); H = cles(t, (0, 0), (.27, 0), (.30, .012), (.5, .012), (.53, -.004), (.84, -.004), (.9, 0), (1, 0)); ro = cles(t, (0, 0), (.46, 0), (.49, 14), (.64, 14), (.67, 0), (1, 0))
        A, D = tout(plus({'tronc': (1.0 * sin(t * 2), 0, 0), 'queue': (2 * sin(t), 0, 0)}, ailes(0, -1.2 * sin(t * 2))), (0, -.003 * e + .0012 * e * sin(t * 2), 0), None, (0, H)); A[i['tete']] += [0, L, ro]; A[i['cou2']] += [0, L * .35, 0]; return A, D
    G['repos'] = (5.5, repos, 1, 0)
    # picorer : tout le corps bascule, deux ou trois coups de bec
    def bascule(k): return {'tronc': (-45 if not J else -26) * k, 'queue': 12 * k}, (0, -.034 * k * e, -.022 * k * e)
    bec_sol = (-av0['g'] * 0 + .152 - tp[0] / e, .055 - tp[1] / e) if not J else (.175 - tp[0] / e, .158 - tp[1] / e)
    def picore(t):
        k = bosse(0, .22, .80, 1., t); c = max(bosse(.24, .30, .31, .38, t), bosse(.42, .48, .49, .56, t), bosse(.60, .66, .67, .74, t)); A, T = bascule(k); return tout(plus(A, ailes(), {'bec': -12 * bosse(.5, .6, .9, 1, c)}), T, None, (bec_sol[0] * k, bec_sol[1] * k + (.030 * (1 - c) - .004) * k), (-56 - 8 * c) * k, (-60 * k, -20 * k), .50 * k)
    G['picore'] = (1.7, picore, 1, 0)
    def boit(t):
        k = bosse(0, .20, .45, .62, t); h = bosse(.52, .66, .86, 1., t); A, T = bascule(k * .55); return tout(A, T, None, ((bec_sol[0] + .01) * k - .015 * h, (bec_sol[1] + .085) * k + .012 * h), -46 * k + 40 * h, (-50 * k, -15 * k), .30 * k)
    G['boit'] = (2.4, boit, 1, 0)
    # gratter le sol : deux coups de patte en arrière
    def gratte(t):
        A, T = bascule(.35); P = {}
        for c, a, z in (('d', .05, .45), ('g', .50, .90)):
            k = np.clip((t - a) / (z - a), 0, 1); s_ = np.sin(np.pi * k); q = (k * 2) % 1; P['p_' + c] = ((.045 - .11 * doux(.35, .85, q)) * e * s_ ** .5, .024 * e * s_ * (1 - bosse(.3, .45, .75, .95, q)), -30 * s_ * doux(.3, .9, q), {})
        return tout(plus(A, {'tronc': (0, 0, 5 * sin(t))}), T, P, (.01, -.04), -12)
    G['gratte'] = (1.9, gratte, 1, 0)
    # s'asseoir : sur le nid, ou pour la nuit
    bz = -.100 if not J else -.105
    assis = lambda t, k: (plus({'tronc': (2 * k, 0, 0), 'queue': -3 * k}, ailes(0, 0, -3 * k)), (0, bz * k * e, -.006 * k * e))
    G['se_couche'] = (1.1, lambda t: tout(*assis(t, doux(0, 1, t)), None, (0, bz * doux(0, 1, t))), 0, 0)
    G['couche'] = (5.0, lambda t: (lambda A, D: (A + 0, D))(*tout(plus(assis(t, 1)[0], {'tronc': .8 * sin(t * 2)}), assis(t, 1)[1], None, (0, bz + .004 * sin(t)))), 1, 0)
    def dort(t):
        A, D = tout(*assis(t, 1), None, (-.045, bz - .030 + .0015 * sin(t)), -18, (20, -40)); return A, D
    G['dort'] = (4.0, dort, 1, 0); G['se_leve'] = (.8, lambda t: tout(*assis(t, 1 - doux(0, 1, t)), None, (0, bz * (1 - doux(0, 1, t)))), 0, 0)
    # battre des ailes, chanter, caresse, mort
    G['ailes'] = (.24, lambda t: tout(plus({'tronc': (6, 0, 0)}, ailes(70, 42 * sin(t) - 6)), (0, .012 * e * cos(t), 0), {'p_' + c: (-.02 * e, .03 * e, -40, {'cuisse': 10, 'tarse': -10}) for c in 'gd'}, (.01, .01)), 1, 0)
    def chante(t):
        k = bosse(.10, .30, .74, .95, t); w = bosse(.0, .05, .18, .26, t); return tout(plus({'tronc': (14 * k, 0, 0), 'queue': -6 * k, 'bec': -26 * bosse(.24, .34, .70, .80, t)}, ailes(46 * w, 34 * w * np.sin(t * 60)), {}), (0, .010 * e * k, 0), None, ((-.012 + .020 * k) * k, .030 * k), 24 * k)
    G['chante'] = (2.3, chante, 0, 0)
    G['caresse'] = (1.8, lambda t: (lambda k: tout(plus({'tronc': (0, 0, 4 * k * sin(t * 2)), 'queue': (0, 8 * k * sin(t * 4), 0)}, ailes(0, 0, -5 * k)), (0, -.035 * k * e, 0), None, (-.02 * k, -.045 * k), 6 * k))(bosse(0, .2, .8, 1, t)), 0, 0)
    def meurt(t):
        k = doux(.05, .6, t); ro = 84 * k; pv = np.array([0, .235 if not J else .044 / e, 0]) * (e if not T_ else 1.28); ci = (.092 if not J else .024 / e) * (e if not T_ else 1.2); y = pv[1] + (ci - pv[1]) * doux(.1, .62, t); d = np.array([-.03 * k, y, 0]) - rot(0, 0, ro) @ pv
        A = plus(ailes(0, 0), {'aile_d': (-26 * bosse(.1, .4, .5, 1, t) - 8 * k, 34 * bosse(.1, .4, .5, 1, t) + 10 * k, 0), 'cou1': -14 * k, 'cou2': -10 * k, 'tete': (4 * k, 0, -8 * k)}); A.update({f'{n}_{c}': v * k for c in 'gd' for n, v in (('cuisse', -12), ('jambe', -16), ('tarse', 22), ('pied', -50))}); return b.pose(A, (0, 0, 0), None, corps=((0, 0, ro), (d[0], d[1], 0)))
    G['meurt'] = (1.0, meurt, 0, 0)
    return G


# ---------------------------------------------------------------- le raptor
def gestes_raptor(b):
    o = b.o; i = o.i; r = o.p; G = {}; tp = np.array([-r[i['tete']][2], r[i['tete']][1]])
    def queue_(t, am=1., v=1, ph=0., haut=0.): return {f'queue{k}': (haut * .5 + am * .7 * sin(t * v * 2 + .1 * k), am * (1.2 + 1.5 * k) * sin(t * v + ph - .11 * k), 0) for k in (1, 2, 3, 4)}
    def bras(plie=0., ouvre=0., leve=0., mains=0.):
        A = {}
        for c, x in (('g', -1), ('d', 1)): A[f'bras_{c}'] = (leve - 10 * plie, x * ouvre * .6, x * ouvre); A[f'avant_{c}'] = (18 * plie + leve * .5, x * ouvre * .3, 0); A[f'main_{c}'] = (mains - 14 * plie, 0, 0)
        return A
    def tout(A, T=(0, 0, 0), pieds=None, tete=(0, 0), an=0., pref=(0, 0), gueule=0.):
        p = {'p_' + c: (0, 0, 0, {}) for c in 'gd'}; p.update(pieds or {}); return b.pose(plus(A, {'machoire': -gueule}), T, p, (['cou1', 'cou2', 'tete'], (tp[0] + tete[0], tp[1] + tete[1]), an, list(pref), [1., 1.2]))
    def pas_(t, T, v, part, leve, bas, bob, pench, avance=0., baisse=0., bras_=0., am=1., gueule=0., pl_=1.):
        pas = v * T * part; P = {}
        for c, k in (('g', 0), ('d', .5)):
            a, l, an, pl = patte(t - k, part, pas, leve, 1., (12, -52)); P['p_' + c] = (a + .02, l + .10 * max(0., -np.sin(np.radians(an))), an, {'cuisse': 18 * pl * pl_, 'jambe': -22 * pl * pl_, 'tarse': 14 * pl * pl_})
        h = bob * cos(t * 2 - .10)
        A = plus(queue_(t, am, 1, .25), bras(bras_ + .25 * sin(t * 2), 0, 3 * sin(t * 2)), {'tronc': (pench + 1.2 * sin(t * 2), 2.6 * am * sin(t), 2.0 * am * sin(t + .25)), 'poitrine': (-pench * .15, -3.4 * am * sin(t), -1.4 * am * sin(t + .25)), 'griffe_g': 10, 'griffe_d': 10})
        return tout(A, (.012 * sin(t + .25), h - bas, 0), P, (avance, baisse - bas + h * .35), 1.5 * sin(t * 2), gueule=gueule)
    G['marche'] = (1.02, lambda t: pas_(t, 1.02, 1.55, .62, .16, .045, .018, 0), 1, 1.55)
    G['guette'] = (1.20, lambda t: pas_(t, 1.20, 1.15, .66, .14, .24, .010, -5, .12, -.22, .6, .7), 1, 1.15)
    G['trot'] = (.62, lambda t: pas_(t, .62, 4.2, .44, .26, .07, .030, -3, .06, -.05, .5), 1, 4.2)
    G['course'] = (.42, lambda t: pas_(t, .42, 10.5, .30, .36, .12, .045, -7, .16, -.16, .9, .8, 6 + 3 * sin(t * 2), 1.2), 1, 10.5)
    # debout : elle respire, tourne la tête par petits coups, les griffes tapotent
    def repos(t):
        L = cles(t, (0, 0), (.12, 0), (.15, 26), (.34, 26), (.37, -8), (.55, -8), (.59, -34), (.78, -34), (.82, 0), (1, 0)); H = cles(t, (0, 0), (.34, 0), (.38, .03), (.58, .03), (.62, -.04), (.80, -.04), (.86, 0), (1, 0)); ro = cles(t, (0, 0), (.15, 0), (.19, 9), (.32, 9), (.36, 0), (1, 0))
        ta = [10 + 16 * max(0, np.sin(np.pi * np.clip((t - q) / .025, 0, 1))) for q in (.42, .46, .50)]
        A, D = tout(plus(queue_(t, 1.3), bras(.15 + .15 * sin(t * 3), 0, 2 * sin(t * 3)), {'tronc': (1.1 * sin(t * 3), 1.5 * sin(t), 0), 'griffe_d': max(ta), 'griffe_g': 8}), (.014 * sin(t), -.020 + .006 * sin(t * 3), 0), None, (-.02, H), 0, gueule=2 * bosse(.4, .5, .6, .7, t))
        A[i['tete']] += [0, L * .55, ro]; A[i['cou2']] += [0, L * .35, 0]; A[i['cou1']] += [0, L * .15, 0]; return A, D
    G['repos'] = (6.5, repos, 1, 0)
    # rugir : elle se penche, le cou part en avant, la gueule s'ouvre en grand, les bras s'écartent
    def rugit(t):
        k = bosse(.02, .22, .72, .98, t); g_ = bosse(.16, .28, .64, .80, t); tr = np.sin(t * 90) * g_
        return tout(plus(queue_(t, 1.5, 2, 0, 10 * k), bras(0, 26 * k, 14 * k, -14 * k), {'tronc': (-7 * k, 0, .5 * tr), 'griffe_g': 22 * k, 'griffe_d': 22 * k}), (0, -.09 * k, -.02 * k), {'p_g': (.10 * k, 0, 0, {}), 'p_d': (-.10 * k, 0, 0, {})}, (.14 * k, -.10 * k + .012 * tr), 10 * k + .8 * tr, gueule=38 * g_ + 1.5 * tr)
    G['rugit'] = (2.1, rugit, 0, 0)
    G['appelle'] = (1.1, lambda t: (lambda k: tout(plus(queue_(t, .6), bras(.2), {'tronc': 4 * k}), (0, -.02, 0), None, (.02 * k, .07 * k), 22 * k, gueule=20 * k))(max(bosse(.05, .18, .24, .42, t), bosse(.48, .60, .66, .90, t))), 0, 0)
    # mordre : la tête recule, puis part d'un coup ; la gueule claque à 0,45
    def mord(t):
        av = cles(t, (0, 0), (.22, -.16), (.45, .30), (.60, .26), (1, 0)); ha = cles(t, (0, 0), (.22, .10), (.45, -.34), (.62, -.26), (1, 0)); g_ = cles(t, (0, 0), (.24, 30), (.38, 36), (.46, 2), (1, 0)); pe = cles(t, (0, 0), (.22, 5), (.45, -17), (1, 0)); se = np.sin(t * 60) * bosse(.46, .50, .60, .72, t)
        return tout(plus(queue_(t, .4, 1, 0, -pe * .8), bras(-.3 * bosse(.2, .4, .5, .8, t), 16 * bosse(.1, .35, .55, .9, t), 20 * bosse(.1, .4, .5, .9, t)), {'tronc': pe, 'tete': (0, 6 * se, 8 * se)}), (0, cles(t, (0, 0), (.22, -.05), (.45, -.14), (1, 0)), cles(t, (0, 0), (.22, -.10), (.45, .16), (1, 0))), {'p_g': (.12 * bosse(.1, .4, .6, 1, t), 0, 0, {}), 'p_d': (-.10 * bosse(.1, .4, .6, 1, t), 0, 0, {})}, (av, ha), cles(t, (0, 0), (.22, 10), (.45, -16), (1, 0)), gueule=g_)
    G['mord'] = (.78, mord, 0, 0)
    # sauter dessus : elle se ramasse, bondit les griffes en avant, et se reçoit
    def saute(t):
        ra = bosse(0, .16, .20, .30, t); vo = bosse(.20, .32, .62, .78, t); re = bosse(.72, .82, .84, 1., t); fr = bosse(.34, .50, .60, .74, t)
        P = {'p_' + c: (.10 * vo + (.52 - .10 * x) * fr, (.34 + .22 * fr) * vo + .22 * fr, (-40 + 62 * fr / max(vo, .01) * vo) * vo, {'cuisse': 46 * vo, 'jambe': -40 * vo * (1 - .5 * fr), 'tarse': 20 * vo}) for c, x in (('g', 0), ('d', 1))}
        return tout(plus(queue_(t, .4, 1, 0, -12 * vo), bras(-.4 * vo, 30 * vo, 34 * vo, -18 * vo), {'tronc': (-12 * ra + 20 * vo - 10 * re, 0, 0), 'griffe_g': 10 + 34 * fr, 'griffe_d': 10 + 34 * fr}), (0, -.26 * ra + .10 * vo - .20 * re, -.06 * ra), P, (.06 * vo, -.26 * ra + .24 * vo - .22 * re), 8 * vo, gueule=26 * vo)
    G['saute'] = (.95, saute, 0, 0)
    G['touche'] = (.42, lambda t: (lambda k: tout(plus(queue_(t, .6), bras(.4 * k), {'tronc': (5 * k, 0, 5 * k)}), (0, -.07 * k, -.06 * k), None, (-.12 * k, -.02 * k), 14 * k, gueule=20 * k))(bosse(0, .22, .30, 1., t)), 0, 0)
    # manger par terre : le corps bascule, elle tire et avale
    def mange(t):
        q = (t * 3) % 1; ti = bosse(.15, .35, .45, .75, q); return tout(plus(queue_(t, .8, 1, 0, 14), bras(.3, 0, 10), {'tronc': (-36, 2 * sin(t), 0), 'tete': (0, 8 * ti * np.sin(t * 60), 0)}), (0, -.30, -.10), {'p_g': (.12, 0, 0, {}), 'p_d': (-.10, 0, 0, {})}, (.12 - .10 * ti, -1.47 + .12 * ti), -34 + 14 * ti, (-62, 4), 12 * bosse(.05, .15, .2, .3, q) + 7 * bosse(.55, .65, .75, .9, q))
    G['mange'] = (3.3, mange, 1, 0)
    G['caresse'] = (2.6, lambda t: (lambda k: tout(plus(queue_(t, .8, 2), bras(.3), {'tete': (0, 0, (12 + 4 * sin(t * 3)) * k)}), (0, -.05 * k, 0), None, (.02 * k, -.16 * k), -8 * k, gueule=3 * k))(bosse(0, .2, .8, 1, t)), 0, 0)
    # se coucher comme un oiseau, dormir la tête repliée
    bz = -.86; PL = {'cuisse': 62, 'jambe': -78, 'tarse': 62}
    def assis(k): return (0, bz * k, .05 * k), {'p_' + c: (.12 * k, 0, 0, {n: v * k for n, v in PL.items()}) for c in 'gd'}
    G['se_couche'] = (1.5, lambda t: (lambda k: tout(plus(queue_(t, .4), bras(.5 * k), {'tronc': 3 * k}), *assis(k), (0, bz * k)))(doux(0, 1, t)), 0, 0)
    G['couche'] = (6.0, lambda t: tout(plus(queue_(t, .5), bras(.5), {'tronc': (3 + .8 * sin(t * 3), 0, 0), 'tete': (0, 14 * sin(t), 0)}), *assis(1), (0, bz + .01 * sin(t * 3))), 1, 0)
    def dort(t):
        A, D = tout(plus(queue_(0, .0), bras(.6), {'tronc': (2 + .9 * sin(t * 2), 0, 0)}), *assis(1), (-.26, bz - .30), -30, (-46, -16)); A[i['cou1']] += [0, 22, 0]; A[i['cou2']] += [0, 26, 0]
        for k in (1, 2, 3, 4): A[i[f'queue{k}']] += [-3, 12, 0]
        return A, D
    G['dort'] = (5.0, dort, 1, 0); G['se_leve'] = (1.2, lambda t: (lambda k: tout(plus(queue_(t, .4), bras(.5 * k), {'tronc': 3 * k}), *assis(k), (0, bz * k)))(1 - doux(0, 1, t)), 0, 0)
    # tomber : elle titube, bascule sur le côté, et ne bouge plus (ou respire lentement, assommée)
    def tombe(t, souffle=0.):
        k = doux(.22, .74, t); ti = bosse(0, .12, .2, .4, t); ro = 84 * k + 3 * np.sin(np.pi * np.clip((t - .74) / .26, 0, 1)) * (1 - t) * 3; pv = np.array([0, 1.38, 0.]); y = pv[1] + (.36 - pv[1]) * doux(.25, .76, t); dr = rot(0, 0, ro) @ -pv; d = np.array([0, y, 0]) + dr + np.array([.9 * k, 0, 0]) * 0
        A = plus(bras(.5 * k, -4 * k), {'tronc': (-4 * ti, 0, 7 * ti), 'poitrine': (1.5 * souffle, 0, 0), 'cou1': (-20 * k - 8 * ti, 0, 0), 'cou2': (-6 * k, 0, 0), 'tete': (12 * k, 0, -6 * k), 'machoire': -9 * k})
        for c, x in (('g', -1), ('d', 1)):
            w = 1. if c == 'g' else .78; A.update({f'cuisse_{c}': (20 * k * w, 0, x * 5 * k), f'jambe_{c}': -34 * k * w, f'tarse_{c}': 44 * k * w, f'pied_{c}': -52 * k * w, f'griffe_{c}': 12 * k})
        for j in (1, 2, 3, 4): A[f'queue{j}'] = (-2.5 * k, 3.5 * k * (1 if j > 1 else -1), 0)
        return b.pose(A, (0, -.05 * ti, 0), None, corps=((0, 0, ro), (d[0], d[1], 0)))
    G['meurt'] = (1.5, tombe, 0, 0); G['tombe'] = (1.5, tombe, 0, 0); G['assomme'] = (4.0, lambda t: tombe(1., sin(t)), 1, 0); G['se_releve'] = (1.5, lambda t: tombe(1. - t), 0, 0)
    return G


def calcule(g, ips=20):
    b = Bete(g); G = (gestes_vache if b.vache else gestes_raptor if g == 'raptor' else gestes_poule)(b); S = {}
    for n, (T, f, boucle, v) in G.items():
        m = max(int(np.ceil(T * (ips if T > .6 else 44))), 8); im = [f(k / m) for k in range(m + 1)]
        if boucle: im[-1] = im[0]
        S[n] = dict(T=T, boucle=boucle, v=v, im=im)
    return b, S


def ecrit(g):
    b, S = calcule(g); J = {'os': b.o.nom, 'repos': b.o.v.round(5).tolist(), 'gestes': {}}
    for n, c in S.items():
        A = np.array([x[0] for x in c['im']]); D = np.array([x[1] for x in c['im']]); os = {}; pos = {}
        for k, o in enumerate(b.o.nom):
            if np.abs(A[:, k]).max() > .02: q = np.array([quat(rot(*a)) for a in A[:, k]]); s = np.sign((q[1:] * q[:-1]).sum(1)); q[1:] *= np.cumprod(np.where(s == 0, 1, s))[:, None]; os[o] = (q if np.ptp(q, 0).max() > 1e-4 else q[:1]).round(5).tolist()
            if np.abs(D[:, k]).max() > 1e-5: w = b.o.v[k] + D[:, k]; pos[o] = (w if np.ptp(w, 0).max() > 1e-5 else w[:1]).round(5).tolist()
        J['gestes'][n] = dict(duree=round(c['T'], 4), boucle=c['boucle'], vitesse=round(c['v'], 4), images=len(A), rot=os, pos=pos)
    json.dump(J, open(f'/home/claude/depot/jeu/.essais/gestes_{g}.json', 'w'), separators=(',', ':')); print(g, len(J['gestes']), 'gestes')


def lit_glb(f):
    d = open(f, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); B = d[28 + n:]; R = []
    def a(k): c = j['accessors'][k]; v = j['bufferViews'][c['bufferView']]; t = {5126: 'f4', 5125: 'u4', 5123: 'u2'}[c['componentType']]; m = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[c['type']]; return np.frombuffer(B, t, c['count'] * m, v.get('byteOffset', 0)).reshape(-1, m)
    for m in j['meshes']: p = m['primitives'][0]; t = p['attributes']; R.append((m['name'], a(t['POSITION']), a(t['NORMAL']), a(p['indices']).reshape(-1, 3).astype('i8'), a(t['JOINTS_0']).astype(int), a(t['WEIGHTS_0'])))
    return R


def voir(g, n, lacet=90, combien=8, sortie='/tmp/geste.jpg', large=None):
    b, S = calcule(g); M = lit_glb(f'/home/claude/depot/jeu/decor/betes/{g}.glb'); L = []
    for geste in n.split(','):
        c = S[geste]; L2 = []; m = len(c['im']) - 1; h = b.o.p[:, 1].max(); la = large or h * (1.95 if b.vache else 2.6 if g == 'raptor' else 1.75)
        for k in np.linspace(0, m * (1 - 1 / combien) if c['boucle'] else m, combien).astype(int):
            A, D = c['im'][k]; R, P = b.o.fk(A, D); Ps, Ns, Fs = [], [], []; o = 0
            for nom, p, no, f, J, W in M:
                q = np.einsum('ij,ijkl,ijl->ik', W, R[J], p[:, None] - b.o.p[J]) + (P[J] * W[..., None]).sum(1); Ps.append(q); Ns.append(un(np.einsum('ij,ijkl,il->ik', W, R[J], no))); Fs.append(f + o); o += len(p)
            L2.append(np.ascontiguousarray(vue(np.concatenate(Ps), np.concatenate(Fs), np.concatenate(Ns), lacet=lacet, tangage=4, W=300, H=230, centre=(0, h * .52, -(.25 if b.vache else .02) * h * .6), large=la))); cv2.line(L2[-1], (0, int(115 + h * .52 / (la * 1.08) * 300)), (299, int(115 + h * .52 / (la * 1.08) * 300)), (90, 120, 90), 1); cv2.putText(L2[-1], geste, (6, 16), 0, .42, (60, 40, 30), 1, cv2.LINE_AA)
        L.append(np.hstack(L2))
    cv2.imwrite(sortie, np.vstack(L))


if __name__ == '__main__':
    if '--vue' in sys.argv:
        k = sys.argv.index('--vue'); voir(sys.argv[k + 1], sys.argv[k + 2], *(float(x) for x in sys.argv[k + 3:k + 4])); sys.exit()
    for g in [a for a in sys.argv[1:] if a[0] != '-'] or ['vache', 'taureau', 'veau', 'poule', 'coq', 'poussin', 'raptor']: ecrit(g)
