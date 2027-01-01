"""La vache, le taureau et le veau. Même squelette, mêmes gestes ; seules les mesures changent.
python3 atelier/outils/bovins.py [vache taureau veau] [--vite]"""
import sys, json
from sculpte import *

p = lambda x, y, u: (x, y, -u)                # u : vers l'avant


def sculpte(g, pas=.006):
    """g : 'vache', 'taureau' ou 'veau'. Tout est en mètres, pour un adulte ; le veau a ses propres proportions."""
    T = g == 'taureau'; J = g == 'veau'
    v = Volume((-.56, -.02, -2.02), (.56, 1.90, 1.34), pas)
    L = lambda *l: [p(*q) for q in l]
    g_ = 1.12 if T else .86 if J else 1.0                                  # épaisseur des muscles
    # ---- le tronc : des coupes du poitrail aux fesses (avant → arrière)
    #      u     dos    ventre  demi-largeur
    C = [(.90, 1.16, .82, .085), (.82, 1.25, .74, .165), (.68, 1.36, .665, .222), (.52, 1.425, .625, .256), (.34, 1.415, .600, .302), (.12, 1.385, .575, .348), (-.12, 1.380, .565, .358),
         (-.34, 1.395, .590, .330), (-.52, 1.412, .650, .290), (-.68, 1.414, .730, .262), (-.82, 1.400, .800, .225), (-.93, 1.360, .880, .165), (-1.00, 1.29, .97, .080)]
    if J: C = [(u, h - .012, b, w) for u, h, b, w in C]
    if T: C = [(u, h + .055 * np.exp(-((u - .55) / .22) ** 2) + .02, b - .02 - .03 * np.exp(-((u - .6) / .3) ** 2), w * (1.0 + .14 * np.exp(-((u - .5) / .35) ** 2))) for u, h, b, w in C]
    if J: C = [(u, h - .03, b + (.13 + .06 * np.exp(-((u + .15) / .4) ** 2)), w * (.80 - .06 * np.exp(-((u + .1) / .4) ** 2))) for u, h, b, w in C]
    mil = [(h * .47 + b * .53) for u, h, b, w in C]
    v.tube([p(0, m, u) for (u, h, b, w), m in zip(C, mil)], [c[3] for c in C], [c[1] - m for c, m in zip(C, mil)], [m - c[2] for c, m in zip(C, mil)], k=.01, n=2.25)
    # l'arête du dos, les hanches (les deux os qui pointent), le bout des fesses
    bj = .035 if J else 0.
    v.tube(L((0, 1.395 - bj, .50), (0, 1.365 - bj, .1), (0, 1.375 - bj, -.35), (0, 1.392 - bj, -.75)), .030, .022 if not T else .01, k=.07)
    os_ = .6 if T or J else 1.
    v.boule(p(.212 - 1.6 * bj, 1.318 - bj, -.55), (.040 * os_ + .01, .030 - .2 * bj, .085), .15, (0, 12, -25), True)
    v.boule(p(.092 - .4 * bj, 1.235 - bj, -.950 + bj), (.032, .050, .040), .12, miroir=True)
    v.gonfle(p(.185, 1.335, -.77), (.055, .05, .10), -.014 if not T else .004)
    # ---- épaule et avant-bras
    v.tube(L((.145, 1.31, .46), (.210, 1.13, .55), (.222, .97, .645)), [.045, .062 * g_, .062 * g_], [.085, .125 * g_, .090], [.085, .13 * g_, .10], k=.13, vers=(0, 0, -1), miroir=True)
    v.tube(L((.216, .98, .64), (.216, .88, .575), (.204, .765, .515)), [.066 * g_, .072 * g_, .064], [.085, .098 * g_, .080], k=.12, vers=(0, 0, -1), miroir=True)
    j = [(.198, .80, .525), (.186, .64, .520), (.176, .475, .528), (.172, .415, .530), (.170, .360, .524), (.168, .23, .512), (.166, .158, .512), (.167, .108, .532), (.168, .062, .552)]
    v.tube(L(*j), [.070 * g_, .055 * g_, .042, .0435, .0345, .0285, .0355, .031, .036], [.084 * g_, .058, .042, .045, .034, .030, .038, .033, .042], [.084 * g_, .066 * g_, .050, .043, .040, .036, .043, .035, .038], k=.040, vers=(0, 0, -1), miroir=True, rond=False)
    v.boule(p(.171, .418, .548), (.033, .036, .020), .022, miroir=True)                               # genou
    # ---- fesse, cuisse, jambe
    v.boule(p(.150, 1.06, -.725), (.098 * g_, .255, .205), .10, (-6, 0, 0), True)                     # la cuisse
    v.boule(p(.158, .900, -.700), (.082 * g_, .200, .165), .10, (14, 0, 0), True)
    v.boule(p(.150, .840, -.775), (.060 * g_, .150, .105), .11, (10, 0, 0), True)
    v.boule(p(.214 - bj * .9, .800 + bj, -.500 - bj), (.052, .085, .078), .10 + bj, miroir=True)                              # grasset
    v.tube(L((.190, .86, -.580), (.188, .72, -.672), (.178, .605, -.780), (.170, .535, -.832)), [.074 * g_, .062 * g_, .043, .039], [.110, .088, .056, .050], [.120 * g_, .092 * g_, .050, .042], k=.09, vers=(0, 0, -1), miroir=True)
    v.tube(L((.178, .72, -.775), (.172, .61, -.858), (.168, .540, -.898)), [.018, .015, .023], [.030, .020, .028], k=.065, miroir=True, vers=(0, 0, -1))            # tendon du jarret
    j = [(.170, .575, -.820), (.167, .505, -.850), (.164, .43, -.852), (.162, .26, -.818), (.161, .165, -.800), (.162, .110, -.776), (.163, .062, -.752)]
    v.tube(L(*j), [.042, .0435, .0355, .030, .0365, .0315, .036], [.048, .048, .037, .031, .038, .033, .042], [.044, .052, .044, .039, .044, .035, .038], k=.040, vers=(0, 0, -1), miroir=True, rond=False)
    # ---- sabots : deux doigts fendus, et les deux petits ergots derrière
    for x, u in ((.168, .566), (.163, -.738)):
        for c in (-1, 1):
            v.tube(L((x + .0185 * c, .066, u - .012), (x + .021 * c, .034, u + .010), (x + .0225 * c, -.004, u + .018)), [.019, .0225, .0245], [.030, .044, .058], [.030, .036, .040], k=.006, n=2.6, vers=(0, 0, -1), miroir=True, rond=False)
            v.boule(p(x + .020 * c, .135, u - .078), (.0115, .018, .0115), .010, miroir=True)
    # ---- cou, fanon
    h = .05 if T else 0.
    v.tube(L((0, 1.145, .56), (0, 1.205 + h, .78), (0, 1.285 + h, .98), (0, 1.362 + h * .4, 1.14), (0, 1.400, 1.33)), [.185, .150 * g_ ** 1.5, .114 * g_ ** 1.6, .098 * g_, .070], [.245, .190 + h, .150 + h * .8, .128 + h * .3, .050], np.array([.33, .245, .190, .160, .080]) * (1.22 if T else 1.), k=.11, vers=(0, 1, 0), rond=False)
    f = .55 if J else 1.35 if T else 1.
    if not J: v.tube(L((0, .775, .70), (0, .84, .87), (0, .985, 1.01), (0, 1.13, 1.12), (0, 1.235, 1.20)), [.034, .028, .022, .018, .016], [.05, .05, .045, .04, .03], [.075 * f, .080 * f, .058 * f, .036 * f, .018], k=.055)                       # fanon
    # ---- la tête, modelée à part (elle est tournée vers le bas et l'avant)
    tete(v, g)
    # ---- queue
    v.tube(L((0, 1.350 - bj, -.82), (0, 1.358 - bj * 1.3, -.920), (0, 1.285 - bj, -1.000 + bj), (0, 1.10, -1.022 + bj * .5), (0, .82, -1.022), (0, .62, -1.018)), [.046, .036, .026, .020, .015, .012], [.032, .030, .025, .020, .015, .012], k=.045, vers=(0, 0, 1))
    # ---- pis
    if g == 'vache':
        v.boule(p(0, .690, -.545), (.155, .150, .215), .07)
        v.boule(p(.070, .640, -.475), (.080, .095, .105), .04, miroir=True); v.boule(p(.068, .645, -.640), (.080, .105, .100), .04, miroir=True)
        v.creuse(*_plan(v, (0, .58, .56), (.006, .10, .25)), .02)
        for x, u in ((.074, -.455), (.060, -.640)): v.tube(L((x, .565, u), (x + .004, .515, u + .002), (x + .006, .472, u + .004)), [.0165, .0125, .0110], [.0165, .0125, .0110], k=.014, miroir=True, vers=(0, 0, 1))
        v.tube(L((.10, .640, .10), (.085, .630, -.12), (.095, .655, -.32)), .010, .010, k=.022, miroir=True)                         # veine du lait
    elif T:
        v.boule(p(.0, .735, -.66), (.062, .100, .062), .035); v.boule(p(0, .815, -.62), (.055, .07, .09), .06)
        v.tube(L((0, .625, -.38), (0, .590, -.20), (0, .585, -.05)), .022, .035, k=.05)
    # ---- le relief des muscles et des côtes
    if not J:
        for i in range(7): v.gonfle(p(.335 - .002 * i, 1.00 - .012 * i, .28 - .088 * i), (.055, .22, .017), (.0024 if not T else .001), tourne=(-8, 0, 0))
        v.gonfle(p(.30, 1.20, -.44), (.08, .085, .085), -.022 if not T else -.008)                                          # le creux du flanc
    v.gonfle(p(.235, 1.10, .40), (.05, .22, .035), -.012); v.gonfle(p(.245, .90, .44), (.05, .06, .05), -.008)              # derrière l'épaule
    v.gonfle(p(.205, .95, -.50), (.07, .18, .03), -.008); v.gonfle(p(.175, 1.02, -.93), (.05, .16, .03), -.010)
    v.gonfle(p(.13, 1.18, .80), (.04, .11, .03), -.008)
    return v


def _plan(v, c, r):
    """Un sillon très plat (entre les deux moitiés du pis)."""
    c = np.array(c); r = np.array(r); q, g = v.boite(c - r * 1.5 - .03, c + r * 1.5 + .03); d = (g - c) / r
    k0 = np.linalg.norm(d, axis=-1); k1 = np.linalg.norm(d / r, axis=-1)
    return q, (k0 * (k0 - 1) / np.maximum(k1, 1e-4)).astype('f4')


# La tête a son propre repère : a = le long du front vers le mufle, b = vers le dessus du nez, x = côté.
POLL = np.array([1.285, 1.475]); ANGLE = np.radians(-47.)
AX = np.array([np.cos(ANGLE), np.sin(ANGLE)]); BX = np.array([-np.sin(ANGLE), np.cos(ANGLE)])


def h_(x, a, b, e=1.):
    u, y = POLL + (AX * a + BX * b) * e; return (x * e, y, -u)


def tete(v, g):
    T = g == 'taureau'; J = g == 'veau'; e = .98 if J else 1.06 if T else 1.; gr = 1.14 if T else 1.
    H = lambda *l: [h_(*q, e) for q in l]; up = (0, BX[1], -BX[0])
    c = .82 if J else 1.                                                    # le veau a la face courte
    # crâne et chanfrein
    v.tube(H((0, .00, -.062), (0, .09 * c, -.066), (0, .18 * c, -.074), (0, .28 * c, -.072), (0, .38 * c, -.066), (0, .470 * c, -.066)), np.array([.090, .106, .098, .078, .070, .074]) * e * gr, np.array([.050, .062, .068, .062, .052, .046]) * e, np.array([.085, .098, .098, .082, .066, .058]) * e, k=.07 * e, n=2.4, vers=up)
    v.boule(h_(0, -.016, -.030, e), np.array([.074 * gr, .048, .040]) * e, .05, (0, 0, 0))                                  # le chignon
    # mufle large et carré
    v.boule(h_(0, .472 * c, -.058, e), np.array([.084, .048, .054]) * e, .05 * e, (43, 0, 0)); v.boule(h_(0, .462 * c, -.108, e), np.array([.060, .048, .034]) * e, .035 * e, (43, 0, 0))
    # mâchoires et joues
    v.tube(H((.064, .05, -.140), (.058, .16 * c, -.172), (.044, .28 * c, -.150), (.030, .40 * c, -.124)), np.array([.030, .028, .024, .022]) * e, np.array([.070, .056, .040, .028]) * e, k=.065 * e, vers=up, miroir=True)
    v.boule(h_(.066, .115 * c, -.125, e), np.array([.038, .078, .070]) * e, .06 * e, (43, 0, 0), True)
    # arcades, orbites, yeux
    v.boule(h_(.090, .130 * c, -.036, e), np.array([.024, .030, .022]) * e, .035 * e, (43, 0, 0), True)
    v.boule(h_(.094, .145 * c, -.062, e), np.array([.020, .030, .026]) * e, .025 * e, (43, 0, 0), True)
    for s_ in (1, -1): v.creuse(*_bo(v, h_(s_ * .116, .144 * c, -.056, e), .0195 * e), .008)
    v.gonfle(h_(.090, .215 * c, -.060, e), .030 * e, -.005); v.gonfle(h_(.044, .31 * c, -.018, e), (.016 * e, .05 * e, .05 * e), .003)
    # narines en virgule, bouche
    for s in (1, -1):
        v.tube([h_(s * x, a * c, b, e) for x, a, b in ((.034, .512, -.040), (.050, .500, -.030), (.064, .476, -.034))], np.array([.0055, .0075, .0050]) * e, np.array([.009, .012, .008]) * e, k=.008, vers=up, creuse=True)
        v.tube([h_(s * x, a * c, b, e) for x, a, b in ((.002, .512, -.098), (.040, .492, -.099), (.062, .440, -.101), (.064, .380, -.104), (.060, .335, -.103))], .0060 * e, .0026 * e, k=.008, vers=up, creuse=True)
    # cornes (la vache en a de petites, le taureau de plus grandes ; le veau a juste deux bosses)
    if T: v.tube([h_(*q, e) for q in ((.085, .000, -.030), (.155, -.010, -.022), (.225, .020, .020), (.262, .050, .085))], [.030, .026, .018, .005], [.030, .026, .018, .005], k=.012, miroir=True)
    elif J: v.boule(h_(.070, .012, -.014, e), .018, .02, miroir=True)
    else: v.tube([h_(*q, e) for q in ((.080, .002, -.026), (.120, -.006, -.014), (.162, .012, .016), (.184, .034, .056))], [.0205, .0175, .012, .004], [.0205, .0175, .012, .004], k=.010, miroir=True)
    # oreilles : des feuilles creuses, sur le côté, un peu en arrière
    o = .9 if J else 1.
    for s in (1, -1):
        P = [h_(s * x, a, b, e) for x, a, b in ((.086, .040, -.062), (.125, .034, -.066), (.185 * o + .012, .030, -.072), (.240 * o + .012, .038, -.084), (.290 * o + .010, .056, -.100))]
        v.tube(P, np.array([.020, .032, .048, .040, .010]) * e, np.array([.018, .014, .0115, .0100, .008]) * e, k=.014 * e, vers=(0, .55, -.84))
        v.tube([np.array(q) + np.array([0, .004, -.0115]) * e for q in P[1:]], np.array([.014, .034, .027, .003]) * e, np.array([.0095, .0085, .0070, .002]) * e, k=.006, vers=(0, .55, -.84), creuse=True)


def _bo(v, c, r):
    c = np.array(c); q, g = v.boite(c - r - .03, c + r + .03); return q, (np.linalg.norm(g - c, axis=-1) - r).astype('f4')


LONG = {'vache': .90, 'taureau': .95, 'veau': .80}


def tasse(P, g):
    """Raccourcit le tronc sans toucher aux pattes ni à la tête."""
    P = np.array(P, 'f8'); u = -P[..., 2]; f = LONG[g]
    P[..., 2] = -np.where(u > .40, u, np.where(u > -.50, .40 - (.40 - u) * f, u + .90 * (1 - f))); return P



def squelette(g):
    """Les os, tous parallèles au monde au repos : tourner autour de x penche en avant ou en arrière."""
    J = g == 'veau'; e = .98 if J else 1.06 if g == 'taureau' else 1.
    O = [('corps', None, p(0, .0, 0)), ('tronc', 'corps', p(0, 1.15, -.12)), ('bassin', 'tronc', p(0, 1.20, -.52)), ('poitrine', 'tronc', p(0, 1.15, .36)),
         ('cou1', 'poitrine', p(0, 1.20, .68)), ('cou2', 'cou1', p(0, 1.31, .97)), ('tete', 'cou2', p(0, 1.395, 1.235)), ('machoire', 'tete', h_(0, .055, -.125, e)),
         ('queue1', 'bassin', p(0, 1.345, -.91)), ('queue2', 'queue1', p(0, 1.18, -1.015)), ('queue3', 'queue2', p(0, .95, -1.022)), ('queue4', 'queue3', p(0, .72, -1.02))]
    for c, x in (('g', -1), ('d', 1)):                       # g : à gauche de la bête (x négatif, elle regarde vers -z)
        O += [(f'oreille_{c}', 'tete', h_(.088 * x, .040, -.062, e)),
              (f'epaule_{c}', 'poitrine', p(.17 * x, 1.24, .49)), (f'bras_{c}', f'epaule_{c}', p(.215 * x, .97, .635)), (f'avant_{c}', f'bras_{c}', p(.203 * x, .765, .515)),
              (f'canon_{c}', f'avant_{c}', p(.172 * x, .415, .530)), (f'pied_{c}', f'canon_{c}', p(.166 * x, .150, .514)),
              (f'cuisse_{c}', 'bassin', p(.155 * x, 1.10, -.72)), (f'jambe_{c}', f'cuisse_{c}', p(.198 * x, .82, -.515)), (f'canon_ar_{c}', f'jambe_{c}', p(.170 * x, .535, -.850)), (f'pied_ar_{c}', f'canon_ar_{c}', p(.161 * x, .158, -.798))]
    if g == 'vache': O.append(('pis', 'bassin', p(0, .74, -.55)))
    n = [o[0] for o in O]; return [(a, n.index(b) if b else -1, tasse(np.array(c), g)) for a, b, c in O]


def zones(g, O):
    """Quels os tiennent quel bout de peau."""
    d = {a: c for a, _, c in O}; z = lambda u: tasse(np.array(p(0, 0, u)), g)[2]; R = []
    def os(n, segs, f=None): R.append((n, segs, f))
    os('corps', [((0, -9, 0), (0, -9, .1), 1.)])
    haut = lambda P: P[:, 1] > .58
    os('tronc', [(tasse(p(0, .98, .12), g), tasse(p(0, .98, -.34), g), 1.)], haut); os('bassin', [(tasse(p(0, 1.06, -.55), g), tasse(p(0, 1.10, -.92), g), .92)], haut)
    os('poitrine', [(tasse(p(0, 1.00, .32), g), p(0, 1.02, .66), .98)], haut)
    os('cou1', [(p(0, 1.15, .72), p(0, 1.24, .90), .82)], lambda P: P[:, 2] < z(.60)); os('cou2', [(p(0, 1.26, .99), p(0, 1.33, 1.14), .62)], lambda P: P[:, 2] < z(.80))
    e = .98 if g == 'veau' else 1.06 if g == 'taureau' else 1.
    tetef = lambda P: P[:, 2] < z(1.10)
    os('tete', [(h_(0, .0, -.055, e), h_(0, .48, -.045, e), .46)], tetef); os('machoire', [(h_(0, .12, -.185, e), h_(0, .46, -.128, e), .26)], tetef)
    for k in (1, 2, 3, 4):
        a = d[f'queue{k}']; b = d.get(f'queue{k + 1}', tasse(np.array(p(0, .50, -1.02)), g)); os(f'queue{k}', [(a, b, .16)], lambda P: (np.abs(P[:, 0]) < .060) & (P[:, 2] > z(-.885)))
    for c, x in (('g', -1), ('d', 1)):
        co = lambda P, x=x: P[:, 0] * x > -.004
        os(f'oreille_{c}', [(h_(.110 * x, .036, -.064, e), h_(.30 * x, .05, -.10, e), .30)], lambda P, x=x: (P[:, 0] * x > .100 * e) & (P[:, 2] < z(1.15)))
        L = [d[f'{n}_{c}'] for n in ('epaule', 'bras', 'avant', 'canon', 'pied')]; fin = np.array(p(.168 * x, .02, .56))
        ra = [.50, .42, .36, .30, .30]; fi = [lambda P, x=x: (P[:, 0] * x > .10) & (P[:, 1] > .60), lambda P, x=x: (P[:, 0] * x > .09) & (P[:, 1] > .60), co, co, co]
        av = lambda P: P[:, 2] < z(.10)
        for i, n in enumerate(('epaule', 'bras', 'avant', 'canon', 'pied')): os(f'{n}_{c}', [(L[i], L[i + 1] if i < 4 else fin, ra[i])], lambda P, f=fi[i]: f(P) & av(P))
        L = [d[f'{n}_{c}'] for n in ('cuisse', 'jambe', 'canon_ar', 'pied_ar')]; fin = tasse(np.array(p(.163 * x, .02, -.745)), g); ar = lambda P: P[:, 2] > z(-.25)
        fi = [lambda P, x=x: (P[:, 0] * x > .085), lambda P, x=x: (P[:, 0] * x > .07) & (P[:, 1] < .90), co, co]
        for i, n in enumerate(('cuisse', 'jambe', 'canon_ar', 'pied_ar')): os(f'{n}_{c}', [(L[i], L[i + 1] if i < 3 else fin, (.74, .46, .30, .30)[i])], lambda P, f=fi[i]: f(P) & ar(P))
    if g == 'vache': os('pis', [(tasse(p(0, .66, -.47), g), tasse(p(0, .66, -.64), g), .62)], lambda P: (np.abs(P[:, 0]) < .135) & (P[:, 1] < .74))
    n = [o[0] for o in O]; q = {a: (a, b, c) for a, b, c in R}; return [q[a] for a in n]


def boule_oeil(c, r, dehors, n=14):
    """Un œil : une boule dont l'image est centrée vers l'extérieur."""
    a = np.linspace(0, np.pi, n); b = np.linspace(0, 2 * np.pi, n * 2 + 1); A, B = np.meshgrid(a, b, indexing='ij'); d = un(np.array(dehors, 'f8')); x = un(np.cross([0, 1, 0], d)); y = np.cross(d, x)
    P = np.cos(A)[..., None] * d + (np.sin(A) * np.cos(B))[..., None] * x + (np.sin(A) * np.sin(B))[..., None] * y; m = n * 2 + 1
    uv = np.stack([.5 + .5 * A / np.pi * np.cos(B) * 1.0, .5 - .5 * A / np.pi * np.sin(B)], -1); i = np.arange((n - 1) * m).reshape(n - 1, m)[:, :-1].ravel()
    F = np.concatenate([np.stack([i, i + m, i + 1], 1), np.stack([i + 1, i + m, i + m + 1], 1)]); N = P.reshape(-1, 3); Q = N * r + np.array(c)
    a_ = Q[F[:, 0]]; s = np.einsum('ij,ij->i', np.cross(Q[F[:, 1]] - a_, Q[F[:, 2]] - a_), N[F[:, 0]] + N[F[:, 1]] + N[F[:, 2]]); F[s < 0] = F[s < 0][:, ::-1]; return Q, N, uv.reshape(-1, 2), F


def meches(L, r):
    """Des mèches de crin : L = [(points, largeur, côté)] → rubans."""
    P, N, U, F, B = [], [], [], [], []
    for i, (q, w, cote, os) in enumerate(L):
        q = np.array(q, 'f8'); m = len(q); T = un(np.gradient(q, axis=0)); S = un(np.cross(T, np.broadcast_to(np.array(cote, 'f8'), T.shape))); n = np.cross(S, T); t = np.linspace(0, 1, m); k = sum(len(a) for a in P); col = r.integers(4)
        ww = w * np.where(t < .15, .55 + 3 * t, 1.) * (1 - .25 * t)
        for s in (-1, 1): P.append(q + S * (s * ww)[:, None]); N.append(n); U.append(np.stack([np.full(m, (col + .5 + .48 * s) / 4), t], 1)); B += [os] * m
        a = np.arange(m - 1); F += [np.stack([k + a, k + a + 1, k + m + a], 1), np.stack([k + a + 1, k + m + a + 1, k + m + a], 1)]
    return np.concatenate(P), np.concatenate(N), np.concatenate(U), np.concatenate(F), B


def fabrique(g, n_img=2048, tris=15000):
    from habille import (allege, occlusion, poids, deplie, etale, Cuisson, poils, nuage, ecrit_glb, quatre, voisins)
    print('—', g); J = g == 'veau'; T_ = g == 'taureau'; e = .98 if J else 1.06 if T_ else 1.; c_ = .82 if J else 1.; rng = np.random.default_rng(4)
    v = sculpte(g, .0055); P, F = v.peau(); P = tasse(lisse(P, F, 5)[0], g)
    # seulement le grand morceau : pas de miettes
    from scipy.sparse.csgraph import connected_components
    _, l = connected_components(voisins(len(P), F)); gros = np.bincount(l).argmax(); F = F[l[F[:, 0]] == gros]; k = np.unique(F); m = np.full(len(P), -1); m[k] = np.arange(len(k)); P, F = P[k], m[F]
    N = normales(P, F); ao = occlusion(P, N, F)
    p_, f_ = allege(P, F, tris, 4.); T3 = cKDTree(P); d, i = T3.query(p_, k=6); w = 1 / (d + 1e-4); w /= w.sum(1, keepdims=True); n_ = un((N[i] * w[..., None]).sum(1)); ao_ = (ao[i] * w).sum(1)
    O = squelette(g); W = poids(p_, f_, zones(g, O), [(5, None), (26, p_[:, 1] > .80), (6, (p_[:, 1] > .58))])
    vi, f2, uv = deplie(p_, f_, n_, n_img); P2, N2, W2 = p_[vi], n_[vi], W[vi]; print('  points', len(P2), 'triangles', len(f2))
    # ---- les images
    C = Cuisson(P2, N2, f2, uv, n_img); q = C.P; u = -q[..., 2]; x, y = np.abs(q[..., 0]), q[..., 1]; print('  image remplie à %d %%, %.2f mm par point' % (C.ok.mean() * 100, np.sqrt(np.linalg.norm(np.cross(C.U, C.V), axis=-1)[C.ok].mean()) * 1000))
    a_ = ((u - POLL[0]) * AX[0] + (y - POLL[1]) * AX[1]) / e; b_ = ((u - POLL[0]) * BX[0] + (y - POLL[1]) * BX[1]) / e                    # dans le repère de la tête
    tete_ = (u > 1.12) & (a_ > -.08)
    oe = np.array(h_(.104, .144 * c_, -.056, e)); doeil = np.linalg.norm(np.stack([x, y, q[..., 2]], -1) - oe, axis=-1) / e
    br = nuage(q * 9, 3); br2 = nuage(q * 40, 11, 3)
    # peau nue : mufle, tour des yeux, dedans des oreilles, pis et trayons
    devant = C.N[..., 1] * AX[1] - C.N[..., 2] * AX[0]                # la truffe : seulement ce qui regarde vers l'avant, entre et autour des narines
    nez = ss(.12, .42, devant + .35 * (br - .5)) * ss(.385, .415, a_ / c_) * ss(-.150, -.115, b_) * tete_
    nu = np.maximum(nez, (1 - ss(.019, .027, doeil)) * tete_)
    pis = np.zeros_like(x)
    if g == 'vache': pz = -tasse(np.array(p(0, .6, -.55)), g)[2]; pis = ss(.70, .62, y + .05 * (br - .5)) * ss(.30, .24, np.abs(u - pz)) * ss(.165, .145, x) * (y > .44) * (y < .74)
    nu = np.maximum(nu, pis * .9)
    sabot = ss(.078, .066, y + .008 * (br - .5)) * (u < 1.); ergot = np.zeros_like(x)
    for xx, uu in ((.168, .566), (.163, -tasse(np.array(p(0, 0, -.738)), g)[2])):
        for c in (-1, 1): ergot = np.maximum(ergot, ss(.021, .015, np.linalg.norm(np.stack([x - (xx + .020 * c), y - .130, u - (uu - .083)], -1), axis=-1)))
    corne = np.zeros_like(x)
    if not J:
        lc = [h_(*w_, e) for w_ in (((.085, .0, -.03), (.155, -.01, -.022), (.225, .02, .02), (.262, .05, .085)) if T_ else ((.080, .002, -.026), (.120, -.006, -.014), (.162, .012, .016), (.184, .034, .056)))]
        for s0, s1, r0 in zip(lc[:-1], lc[1:], (.032, .030, .024) if T_ else (.0235, .021, .017)):
            s0, s1 = np.array(s0), np.array(s1); qa = np.stack([x, y, q[..., 2]], -1) - s0; t = np.clip((qa @ (s1 - s0)) / ((s1 - s0) @ (s1 - s0)), 0, 1); corne = np.maximum(corne, (np.linalg.norm(qa - t[..., None] * (s1 - s0), axis=-1) < r0) * (x > (.098 if T_ else .096) * e))
    corne = np.maximum(np.maximum(sabot, ergot), corne)
    # sens du pelage : vers l'arrière et vers le bas ; vers le bas sur les pattes ; du front vers le nez sur la face
    sens = np.stack([0 * x, np.full_like(x, -.55), np.ones_like(x)], -1); sens[y < .62] = [0, -1, .12]; sens[tete_] = [0, AX[1], -AX[0]]
    sens = sens + (np.stack([nuage(q * 2.2, 21), nuage(q * 2.2, 31), nuage(q * 2.2, 41)], -1) - .5) * 1.5
    lon = np.where(tete_, .009, .017) * (1 + .5 * (br - .5)); lon = np.where(y < .5, .011, lon) * (1.35 if J else 1.) * (nu < .5) * (corne < .5)
    ton, hp = poils(C, sens, lon, int(1.9e6 * (n_img / 2048) ** 2))
    # relief : la vraie sculpture, les poils, et le grain de la peau
    d, i = T3.query(q[C.ok], workers=-1); hs = np.zeros_like(x, 'f4'); hs[C.ok] = np.einsum('ij,ij->i', P[i] - q[C.ok], C.N[C.ok]).clip(-.006, .006); hs = cv2.GaussianBlur(etale(hs, C.ok, 6), (0, 0), 1.6)
    grain = (nuage(q * 260, 55, 2) - .5) * .0016
    if True:                                                       # le mufle : des petites écailles humides
        g3 = q * 210; ce = np.floor(g3); dm = np.full(x.shape, 9.)
        for o in np.ndindex(3, 3, 3):
            cc = ce + np.array(o) - 1; hz = np.sin(cc @ np.array([[127.1, 269.5, 113.5], [311.7, 183.3, 271.9], [74.7, 246.1, 124.6]])) * 43758.5453; dm = np.minimum(dm, np.linalg.norm(cc + (hz - np.floor(hz)) * .8 - g3, axis=-1))
        grain = np.where(nez > .5, -np.clip(dm - .25, 0, .6) * .0016, grain)
    stries = np.sin(y * 900 + 9 * br) * .00022
    h = hs + np.where(corne > .5, stries, np.where(nu > .5, grain * 1., hp * .0006 * (1 - nu)))
    nn = C.normale(h); ao_i = etale(C.lit(ao_[vi]).astype('f4'), C.ok)
    ton = np.where(nu > .5, .5 + (br2 - .5) * .5, np.where(corne > .5, .5 + .25 * np.sin(y * 420 + 7 * br) * .6 + (br2 - .5) * .4, ton))
    S = '/home/claude/depot/jeu/decor/betes/'; import os; os.makedirs(S, exist_ok=True); o8 = lambda a: (np.clip(etale(a.astype('f4'), C.ok), 0, 1) * 255 + .5).astype('uint8')
    cv2.imwrite(S + g + '_relief.webp', np.dstack([o8(nn[..., 2] * .5 + .5), o8(nn[..., 1] * .5 + .5), o8(nn[..., 0] * .5 + .5)]), [cv2.IMWRITE_WEBP_QUALITY, 95])
    cv2.imwrite(S + g + '_poil.webp', np.dstack([o8(corne), o8(nu), o8(ao_i), o8(ton)])[..., [0, 1, 2, 3]][..., [2, 1, 3]], [cv2.IMWRITE_WEBP_QUALITY, 94])        # R ton, V peau nue, B ombre
    # taches : deux nuages différents (V, B), les endroits qui blanchissent d'abord (R), la corne (A)
    def champ(gr): w = np.stack([nuage(q * 3 + 5, gr + 60, 2), nuage(q * 3 + 9, gr + 70, 2), nuage(q * 3 + 2, gr + 80, 2)], -1) - .5; return np.clip((nuage(q * 2.9 + w * 1.6 + gr, gr, 3) - .5) * 1.9 + .5, 0, 1)
    face = ss(.055, .015, x + .05 * (br - .5)) * tete_ * ss(-.05, .03, a_); blanc = np.maximum.reduce([ss(.66, .30, y + .16 * (br - .5)) * (u < 1.), ss(.74, .62, y + .2 * (br - .5)), face]); blanc = np.where(nez > .05, np.clip((nuage(q * 34, 91, 3) - .5) * 2.2 + .42, 0, .82), np.where(pis > .3, 1., blanc))
    t4 = np.dstack([o8(champ(2)), o8(champ(1)), o8(blanc), o8(corne)]); t4 = cv2.resize(t4, (n_img // 2, n_img // 2), interpolation=cv2.INTER_AREA); cv2.imwrite(S + g + '_taches.png', t4)
    # ---- yeux et crins
    os_i = {o[0]: k for k, o in enumerate(O)}; M = []
    def une(nom, P, N, U, T, B, mat):
        W = np.zeros((len(P), len(O))); W[np.arange(len(P)), B] = 1 if np.ndim(B) else 1; J_, w = quatre(W); M.append(dict(nom=nom, P=P, N=N, UV=U, T=T, J=J_, W=w, mat=mat))
    J_, w = quatre(W2); col = np.ones((len(P2), 4)); col[:, 0] = ao_[vi]; M.append(dict(nom='Peau', P=P2, N=N2, UV=uv, T=f2, J=J_, W=w, mat='peau', C=col))
    Y = [boule_oeil(h_(s * .1005, .144 * c_, -.056, e), .0205 * e, np.array(h_(s * .1005 + s * .9, .144 * c_ + .24, -.056 + .05, 1.)) - np.array(h_(s * .1005, .144 * c_, -.056, 1.))) for s in (-1, 1)]
    k = 0; PP, NN, UU, FF = [], [], [], []
    for a, b, c, f in Y: PP.append(a); NN.append(b); UU.append(c); FF.append(f + k); k += len(a)
    une('Yeux', np.concatenate(PP), np.concatenate(NN), np.concatenate(UU), np.concatenate(FF), np.full(k, os_i['tete']), 'oeil')
    L = []; bout = tasse(np.array(p(0, .66, -1.02)), g)
    for i in range(34 if not J else 16):                            # le toupet de la queue
        an = rng.uniform(0, 2 * np.pi); rr = .010; l = rng.uniform(.20, .34) * (.6 if J else 1.); h0 = rng.uniform(-.02, .13); b0 = bout + [np.cos(an) * rr, h0, np.sin(an) * rr]; ec = rng.uniform(.015, .045)
        L.append(([b0 + np.array([np.cos(an) * ec * np.sin(t * 2.4), -l * t, np.sin(an) * ec * np.sin(t * 2.4)]) for t in np.linspace(0, 1, 5)], rng.uniform(.010, .018), (np.cos(an), 0, np.sin(an)), os_i['queue4']))
    for i in range(30 if T_ else 20):                               # le toupet du front
        xx = rng.uniform(-.055, .055); a0 = rng.uniform(-.035, .030); l = rng.uniform(.045, .085) * (1.2 if T_ else 1.); b0 = np.array(h_(xx, a0, -.006 - abs(xx) * .15, e)); s = np.array([rng.uniform(-.35, .35) + xx * 3, AX[1], -AX[0]]); up = np.array([0, BX[1], -BX[0]])
        L.append(([b0 + un(s) * l * t + up * (.016 * np.sin(t * 2.6) + .002) for t in np.linspace(0, 1, 4)], rng.uniform(.008, .014), up, os_i['tete']))
    for s in ():                                                     # (les poils dans les oreilles : trop visibles)
        for i in range(7): t = rng.uniform(.0, 1); b0 = np.array(h_(s * (.13 + .10 * t), .034, -.072, e)) + [0, 0, -.004]; L.append(([b0 + np.array([s * .010, -.006 + .03 * rng.uniform(-1, .4), -.030]) * k_ for k_ in np.linspace(0, 1, 3)], .010, (0, 1, 0), os_i[f'oreille_{"g" if s < 0 else "d"}']))
    a, b, c, f, B = meches(L, rng); une('Crins', a, b, c, f, np.array(B), 'crin')
    M_ = [(a, b, np.block([[np.eye(3), np.array(c)[:, None]], [np.zeros((1, 3)), 1]])) for a, b, c in O]
    M[-1]['C'] = np.stack([np.array([1. if b_i >= 6 and O[b_i][0].startswith('queue') else 0. for b_i in B])] * 3 + [np.ones(len(B))], 1)          # rouge : la queue, noir : le front et les oreilles
    ecrit_glb(S + g + '.glb', M_, M); np.savez('/tmp/%s.npz' % g, P=P2, N=N2, F=f2, W=W2, uv=uv); return P2, N2, f2, uv


def tasse_inv(u, g): return u


def crin_image():
    """Quatre mèches de crin côte à côte."""
    r = np.random.default_rng(3); H, W = 512, 512; a = np.zeros((H, W), 'f4'); t = np.full((H, W), .5, 'f4')
    for m in range(4):
        x0 = m * 128 + 64
        for i in range(70):
            x = x0 + r.normal() * 17; l = r.uniform(.55, 1.) * H; c = r.normal() * 22; c2 = r.normal() * 10; to = float(np.clip(.5 + r.normal() * .17, .05, .95)); q = np.array([[x + c * (k / 30) ** 2 + c2 * np.sin(k / 30 * 5), l * k / 30] for k in range(31)]); q[:, 0] = np.clip(q[:, 0], x0 - 60, x0 + 60)
            e = 2 if r.random() < .6 else 1
            cv2.polylines(a, [np.int32(q * 8)], False, 1., e, cv2.LINE_AA, 3); cv2.polylines(t, [np.int32(q * 8)], False, to, e, cv2.LINE_AA, 3)
    cv2.imwrite('/home/claude/depot/jeu/decor/betes/crin.png', np.dstack([t, t, t, a * 1.]) .clip(0, 1).__mul__(255).astype('uint8'))


if __name__ == '__main__':
    L = [a for a in sys.argv[1:] if a[0] != '-'] or ['vache', 'taureau', 'veau']
    if '--vite' in sys.argv:
        g = L[0]; v = sculpte(g, .009); P, F = v.peau(); P = tasse(lisse(P, F, 4)[0], g); N = normales(P, F)
        a = [vue(P, F, N, lacet=l) for l in (90, 35, 210)]; b = [vue(P, F, N, lacet=0)] + [vue(P, F, N, lacet=l, tangage=5, centre=(0, 1.3, -1.45), large=.95) for l in (60, 10)]
        cv2.imwrite('/tmp/bete.jpg', np.vstack([np.hstack(a), np.hstack(b)])); sys.exit()
    crin_image()
    for g in L: fabrique(g, 2048 if g != 'veau' else 1024, 15000 if g != 'veau' else 11000)
