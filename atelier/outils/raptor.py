"""Le raptor : un corps sculpté, des écailles, et de vraies plumes sur la nuque, les avant-bras et le bout de la queue.
python3 atelier/outils/raptor.py [--vite]      (--vite : seulement un aperçu de la sculpture, /tmp/raptor.jpg)"""
import sys
from sculpte import *
S = '/home/claude/depot/jeu/decor/betes/'
p = lambda x, y, u: (x, y, -u)                # u : vers l'avant

# La tête a son repère : a = le long du museau, b = vers le dessus, x = côté.
POLL = np.array([1.085, 1.985]); ANGLE = np.radians(-13.)
AX = np.array([np.cos(ANGLE), np.sin(ANGLE)]); BX = np.array([-np.sin(ANGLE), np.cos(ANGLE)])


def h_(x, a, b):
    u, y = POLL + AX * a + BX * b; return (x, y, -u)


OEIL, R_OEIL = (.0590, .128, .028), .0195


def sculpte(pas=.005):
    v = Volume((-.34, -.01, -1.66), (.34, 2.16, 2.68), pas); L = lambda *l: [p(*q) for q in l]; av = dict(vers=(0, 0, -1), miroir=True)
    # ---- le tronc : étroit, profond à la poitrine, creux au ventre, et la queue raide qui l'équilibre
    #      u     dos    ventre  demi-largeur
    C = [(.80, 1.54, 1.25, .075), (.70, 1.60, 1.10, .125), (.54, 1.635, 1.02, .165), (.36, 1.640, 1.02, .180), (.16, 1.635, 1.08, .168), (-.02, 1.640, 1.14, .160), (-.20, 1.635, 1.17, .165), (-.38, 1.605, 1.22, .140),
         (-.62, 1.565, 1.285, .108), (-.90, 1.535, 1.33, .086), (-1.25, 1.515, 1.37, .064), (-1.65, 1.510, 1.413, .044), (-2.05, 1.520, 1.457, .029), (-2.42, 1.545, 1.505, .018), (-2.58, 1.555, 1.535, .009)]
    m = [h * .46 + b * .54 for u, h, b, w in C]
    v.tube([p(0, k, c[0]) for c, k in zip(C, m)], [c[3] for c in C], [c[1] - k for c, k in zip(C, m)], [k - c[2] for c, k in zip(C, m)], k=.01, n=2.15)
    v.tube(L((0, 1.615, .60), (0, 1.625, .2), (0, 1.620, -.2), (0, 1.545, -.7)), .020, .024, k=.06)                          # l'échine
    v.tube(L((.060, 1.50, -.30), (.052, 1.46, -.70), (.036, 1.44, -1.15)), [.065, .048, .026], [.085, .060, .032], k=.06, miroir=True)   # les muscles de la queue
    # ---- le cou en S
    v.tube(L((0, 1.36, .52), (0, 1.50, .77), (0, 1.69, .92), (0, 1.86, .985), (0, 1.965, 1.06), (0, 1.985, 1.13)), [.135, .108, .078, .067, .062, .050], [.20, .150, .104, .084, .070, .050], [.20, .145, .100, .082, .070, .052], k=.07, vers=(0, .6, .8))
    v.tube(L((.040, 1.62, .955), (.036, 1.78, 1.02), (.030, 1.90, 1.07)), [.030, .026, .022], [.030, .026, .022], k=.04, miroir=True)
    tete(v)
    # ---- les bras : courts, pliés, trois longs doigts
    v.tube(L((.115, 1.38, .56), (.172, 1.27, .60), (.198, 1.16, .55), (.205, 1.06, .47)), [.050, .050, .042, .032], [.090, .078, .056, .036], k=.07, **av)
    v.tube(L((.205, 1.06, .47), (.208, 1.035, .57), (.205, 1.035, .68), (.200, 1.045, .755)), [.033, .038, .029, .024], [.035, .038, .028, .023], k=.025, miroir=True)
    v.boule(p(.199, 1.040, .775), (.022, .024, .030), .015, miroir=True)
    for dx, dy, f in ((.020, .010, .86), (.002, .000, 1.), (-.018, -.006, .92)):
        d = [(.199 + dx * .7, 1.036 + dy, .785), (.199 + dx * 1.3, 1.020 + dy, .785 + .060 * f), (.199 + dx * 1.5, .985 + dy, .785 + .100 * f), (.199 + dx * 1.5, .945 + dy, .785 + .112 * f)]
        v.tube(L(*d), [.0125, .0110, .0105, .0095], [.0125, .0110, .0105, .0095], k=.008, miroir=True)
        q = d[-1]; v.tube(L(q, (q[0], q[1] - .030, q[2] - .002), (q[0], q[1] - .055, q[2] - .020)), [.0090, .0065, .0015], [.0110, .0080, .0015], k=.004, miroir=True)
    # ---- les pattes : grosse cuisse, tibia fin, long pied, et la griffe en faucille
    v.boule(p(.128, 1.33, .01), (.100, .235, .225), .10, (-16, 0, 6), True); v.boule(p(.153, 1.14, .14), (.090, .195, .168), .09, (-30, 0, 4), True)
    v.tube(L((.140, 1.32, .02), (.172, 1.12, .17), (.186, .955, .285)), [.090, .082, .055], [.150, .125, .066], k=.08, **av)
    v.tube(L((.186, .965, .275), (.186, .84, .150), (.180, .68, -.010), (.174, .535, -.135)), [.064, .074, .051, .038], [.068, .074, .046, .040], [.082, .112, .066, .040], k=.05, **av)
    v.boule(p(.174, .510, -.145), (.036, .046, .044), .03, miroir=True)
    v.tube(L((.174, .530, -.140), (.172, .40, -.080), (.170, .25, -.010), (.169, .125, .045)), [.038, .034, .034, .040], [.040, .034, .033, .038], k=.03, **av)
    v.boule(p(.169, .085, .070), (.045, .042, .048), .03, miroir=True)
    for dx, l, w in ((.034, .165, .0215), (-.010, .185, .0230)):                          # les deux doigts qui portent
        a = [(.169 + dx * .5, .078, .085), (.169 + dx * 1.1, .052, .085 + l * .45), (.169 + dx * 1.45, .026, .085 + l), (.169 + dx * 1.5, .021, .085 + l * 1.10)]
        v.tube(L(*a), [w * 1.15, w, w * .9, w * .8], [w * 1.1, w, w * .85, w * .72], k=.014, miroir=True)
        for t in (.42, .78): v.boule(p(.169 + dx * (.5 + t), .078 - .055 * t, .085 + l * t), (w * 1.02, w * .98, w * .9), .012, miroir=True)
        q = a[-1]; v.tube(L(q, (q[0] + dx * .1, .026, q[2] + .034), (q[0] + dx * .2, .004, q[2] + .066)), [w * .62, w * .48, .002], [w * .72, w * .52, .002], k=.005, miroir=True)
    v.tube(L((.145, .085, .070), (.126, .105, .105), (.118, .128, .128)), [.024, .020, .018], [.024, .021, .020], k=.015, miroir=True)         # le doigt relevé
    v.tube(L((.118, .125, .126), (.115, .160, .160), (.113, .150, .212), (.113, .098, .236)), [.0150, .0130, .0095, .0020], [.0230, .0220, .0160, .0025], k=.006, miroir=True, vers=(0, 1, 0))
    v.tube(L((.160, .085, .035), (.150, .070, .000), (.146, .055, -.030)), [.013, .011, .003], [.013, .011, .003], k=.01, miroir=True)
    # ---- les creux et les bosses des muscles
    for i in range(6): v.gonfle(p(.172 - .003 * i, 1.30 - .008 * i, .47 - .075 * i), (.05, .16, .016), .0032, tourne=(-14, 0, 0))
    v.gonfle(p(.145, 1.35, .28), (.05, .16, .05), -.012); v.gonfle(p(.13, 1.18, -.10), (.06, .10, .06), -.010); v.gonfle(p(.205, 1.24, .12), (.05, .13, .045), .010, tourne=(-24, 0, 0)); v.gonfle(p(.10, 1.50, -.02), (.06, .05, .12), .008)
    v.gonfle(p(.085, 1.62, .80), (.03, .12, .04), -.006); v.gonfle(p(.21, .80, .10), (.03, .09, .03), .006)
    return v


def tete(v):
    H = lambda *l: [h_(*q) for q in l]; up = (0, BX[1], -BX[0]); pl = (np.degrees(ANGLE) * -1 * -1, 0, 0)
    v.tube(H((0, -.05, -.004), (0, .04, -.002), (0, .125, .002), (0, .21, -.004), (0, .31, -.008), (0, .41, -.010), (0, .468, -.012)), [.056, .080, .073, .058, .050, .043, .024], [.054, .072, .072, .062, .054, .046, .026], [.062, .064, .048, .040, .037, .033, .024], k=.05, vers=up, n=2.3)
    v.boule(h_(.046, .045, -.030), (.030, .060, .058), .05, (-13, 0, 0), True)                                                    # la joue, le muscle de la mâchoire
    v.tube(H((.056, .070, .060), (.062, .125, .067), (.052, .185, .057), (.042, .240, .048)), [.014, .016, .012, .007], [.011, .014, .010, .006], k=.018, vers=up, miroir=True)          # l'arcade
    v.tube(H((.020, .25, .052), (.022, .34, .042), (.022, .43, .026)), .010, .009, k=.02, vers=up, miroir=True)                  # l'arête du museau
    v.creuse(*_bo(v, h_(OEIL[0] + .008, OEIL[1], OEIL[2]), .0185), .010); v.creuse(*_bo(v, h_(-OEIL[0] - .008, OEIL[1], OEIL[2]), .0185), .010)
    v.gonfle(h_(.046, .245, -.002), (.02, .030, .040), -.006); v.gonfle(h_(.060, .075, .010), (.02, .03, .03), -.004)
    # la mâchoire du bas, et la fente de la gueule
    v.tube(H((.0, .030, -.084), (0, .12, -.084), (0, .24, -.075), (0, .36, -.066), (0, .446, -.058)), [.068, .062, .047, .039, .022], [.032, .028, .021, .018, .013], [.042, .040, .030, .024, .016], k=.03, vers=up, n=2.4)
    v.tube(H((0, .125, -.0535), (0, .20, -.0505), (0, .33, -.0465), (0, .50, -.0430)), [.095, .09, .08, .07], [.0050, .0056, .0060, .0062], k=.004, vers=up, creuse=True, rond=False, n=3.)
    for s in (1, -1):
        v.tube([h_(s * x, a, b) for x, a, b in ((.030, .425, .016), (.0335, .440, .012), (.030, .452, .004))], [.005, .007, .004], [.005, .007, .004], k=.005, creuse=True)


def _bo(v, c, r):
    c = np.array(c); q, g = v.boite(c - r - .03, c + r + .03); return q, (np.linalg.norm(g - c, axis=-1) - r).astype('f4')


def squelette(g='raptor'):
    O = [('corps', None, p(0, 0, 0)), ('tronc', 'corps', p(0, 1.38, .0)), ('poitrine', 'tronc', p(0, 1.40, .34)), ('cou1', 'poitrine', p(0, 1.47, .70)), ('cou2', 'cou1', p(0, 1.72, .925)), ('tete', 'cou2', p(0, 1.945, 1.055)), ('machoire', 'tete', h_(0, .050, -.052)),
         ('queue1', 'tronc', p(0, 1.44, -.36)), ('queue2', 'queue1', p(0, 1.43, -.86)), ('queue3', 'queue2', p(0, 1.45, -1.40)), ('queue4', 'queue3', p(0, 1.485, -1.95))]
    for c, x in (('g', -1), ('d', 1)):
        O += [(f'bras_{c}', 'poitrine', p(.155 * x, 1.30, .585)), (f'avant_{c}', f'bras_{c}', p(.205 * x, 1.06, .470)), (f'main_{c}', f'avant_{c}', p(.200 * x, 1.040, .765)),
              (f'cuisse_{c}', 'tronc', p(.145 * x, 1.345, .01)), (f'jambe_{c}', f'cuisse_{c}', p(.186 * x, .955, .285)), (f'tarse_{c}', f'jambe_{c}', p(.174 * x, .515, -.145)), (f'pied_{c}', f'tarse_{c}', p(.169 * x, .095, .062)), (f'griffe_{c}', f'pied_{c}', p(.124 * x, .108, .108))]
    n = [o[0] for o in O]; return [(a, n.index(b) if b else -1, np.array(c, 'f8')) for a, b, c in O]


def zones(O):
    d = {a: c for a, _, c in O}; R = {}
    def os(n, a, b, r, f=None): R[n] = (n, [(np.array(a, 'f8'), np.array(b, 'f8'), r)], f)
    U = lambda P: -P[:, 2]; haut = lambda P: P[:, 1] > .98
    os('corps', (0, -9, 0), (0, -9, .1), 1.); os('tronc', p(0, 1.38, .16), p(0, 1.42, -.26), .9, lambda P: P[:, 1] > 1.05); os('poitrine', p(0, 1.32, .34), p(0, 1.34, .62), .95, haut)
    os('cou1', p(0, 1.50, .76), p(0, 1.66, .90), .66, lambda P: U(P) > .50); os('cou2', p(0, 1.74, .94), p(0, 1.88, 1.00), .52, lambda P: U(P) > .70)
    def bas(P): a = (U(P) - POLL[0]) * AX[0] + (P[:, 1] - POLL[1]) * AX[1]; b = (U(P) - POLL[0]) * BX[0] + (P[:, 1] - POLL[1]) * BX[1]; return (a > .075) & (b < -.0500 + .008 * np.clip((a - .12) / .35, 0, 1)) & (b > -.14)
    os('tete', h_(0, .02, .01), h_(0, .46, .0), .46, lambda P: (U(P) > .98) & ~bas(P)); os('machoire', h_(0, .10, -.085), h_(0, .46, -.07), .20, bas)
    for k in (1, 2, 3, 4): os(f'queue{k}', d[f'queue{k}'], d.get(f'queue{k + 1}', np.array(p(0, 1.545, -2.6))), .6, lambda P: (U(P) < -.26) & (np.abs(P[:, 0]) < .15))
    for c, x in (('g', -1), ('d', 1)):
        co = lambda P, x=x: P[:, 0] * x > .05; br = lambda P, x=x: (P[:, 0] * x > .125) & (U(P) > .36) & (P[:, 1] < 1.36)
        os(f'bras_{c}', d[f'bras_{c}'], d[f'avant_{c}'], .34, br); os(f'avant_{c}', d[f'avant_{c}'], d[f'main_{c}'], .26, br); os(f'main_{c}', d[f'main_{c}'], p(.20 * x, .97, .86), .26, br)
        ja = lambda P, x=x: (P[:, 0] * x > .05) & (U(P) < .42) & (P[:, 1] < 1.50)
        os(f'cuisse_{c}', d[f'cuisse_{c}'], d[f'jambe_{c}'], .62, lambda P, x=x: (P[:, 0] * x > .070) & (U(P) < .42) & (P[:, 1] < 1.48)); os(f'jambe_{c}', d[f'jambe_{c}'], d[f'tarse_{c}'], .50, lambda P, f=ja: f(P) & (P[:, 1] < 1.0)); os(f'tarse_{c}', d[f'tarse_{c}'], d[f'pied_{c}'], .34, lambda P, f=ja: f(P) & (P[:, 1] < .58))
        gr = lambda P, x=x: (P[:, 0] * x < .1385) & (P[:, 0] * x > .05) & (U(P) > .098) & (P[:, 1] > .070) & (P[:, 1] < .22)
        os(f'pied_{c}', d[f'pied_{c}'], p(.175 * x, .03, .22), .34, lambda P, f=ja, g=gr: f(P) & (P[:, 1] < .15) & ~g(P)); os(f'griffe_{c}', d[f'griffe_{c}'], p(.113 * x, .15, .20), .30, gr)
    return [R[o[0]] for o in O]


def cellules(P, echelle, graine):
    """Des écailles : à quel point on est loin du bord de la sienne, et un nombre au hasard pour chacune."""
    g = P * echelle; c0 = np.floor(g); d1 = np.full(len(P), 9., 'f4'); d2 = d1.copy(); ident = np.zeros(len(P), 'f4'); K = np.array([[127.1, 269.5, 113.5], [311.7, 183.3, 271.9], [74.7, 246.1, 124.6]]) + graine
    for o in np.ndindex(3, 3, 3):
        c = c0 + np.array(o) - 1; h = np.sin(c @ K) * 43758.5453; h = h - np.floor(h); d = np.linalg.norm(c + .12 + h * .76 - g, axis=1).astype('f4'); pr = d < d1
        d2 = np.where(pr, d1, np.minimum(d2, d)); d1 = np.where(pr, d, d1); ident = np.where(pr, h[:, 0].astype('f4'), ident)
    return d2 - d1, ident


def dents():
    """Une rangée de dents courbées de chaque côté, en haut et en bas."""
    P, N, F, B, k = [], [], [], [], 0; r = np.random.default_rng(3)
    def dent(c, axe, av, l, w, os):
        nonlocal k
        axe, av = un(np.array(axe, 'f8')), un(np.array(av, 'f8')); co = np.cross(axe, av); m, n = 7, 6; Q, M = [], []
        for i in range(n):
            t = i / (n - 1); ce = np.array(c) + axe * l * t - av * l * .34 * t ** 2; R = w * (1 - t) ** .75 + .0002
            for j in range(m): a = 2 * np.pi * j / m; e = co * np.cos(a) * .62 + av * np.sin(a); Q.append(ce + e * R); M.append(un(e + axe * .25))
        f = [[i * m + j, i * m + (j + 1) % m, (i + 1) * m + j] for i in range(n - 1) for j in range(m)] + [[i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j] for i in range(n - 1) for j in range(m)]
        Q, M, f = np.array(Q), np.array(M), np.array(f); s = np.einsum('ij,ij->i', np.cross(Q[f[:, 1]] - Q[f[:, 0]], Q[f[:, 2]] - Q[f[:, 0]]), M[f[:, 0]]); f[s < 0] = f[s < 0][:, ::-1]
        P.append(Q); N.append(M); F.append(f + k); B.extend([os] * len(Q)); k += len(Q)
    H = lambda x, a, b: np.array(h_(x, a, b)); u_, b_ = np.array([0, AX[1], -AX[0]]), np.array([0, BX[1], -BX[0]])
    for s in (-1, 1):
        for i in range(13):
            t = i / 12; a = .165 + .292 * t; x = np.interp(a, [.16, .21, .31, .41, .468], [.060, .053, .0455, .0375, .015]) - .004; l = (.022 + .010 * np.sin(np.pi * min(1, t * 1.25))) * r.uniform(.72, 1.1)
            dent(H(s * x, a, -.036), -b_ + np.array([s * .10, 0, 0]), u_, l, .0052, 'tete')
        for i in range(12):
            t = i / 11; a = .172 + .258 * t; x = np.interp(a, [.16, .24, .36, .44], [.053, .042, .0335, .0165]) - .003; l = (.016 + .007 * np.sin(np.pi * min(1, t * 1.2))) * r.uniform(.72, 1.1)
            dent(H(s * x, a, -.066 + .010 * t), b_ + np.array([s * .05, 0, 0]), u_, l, .0044, 'machoire')
    return np.concatenate(P), np.concatenate(N), np.concatenate(F), B


def fabrique(n_img=2048, tris=17000):
    from habille import allege, occlusion, poids, deplie, etale, Cuisson, nuage, ecrit_glb, quatre, voisins
    from bovins import boule_oeil
    from volailles import Plumier, seme
    R = np.random.default_rng(21); v = sculpte(); P, F = v.peau(); P = lisse(P, F, 4)[0]
    from scipy.sparse.csgraph import connected_components
    _, l = connected_components(voisins(len(P), F)); F = F[l[F[:, 0]] == np.bincount(l).argmax()]; k = np.unique(F); m = np.full(len(P), -1); m[k] = np.arange(len(k)); P, F = P[k], m[F]; N = normales(P, F); ao = occlusion(P, N, F)
    p_, f_ = allege(P, F, tris, 4.); T3 = cKDTree(P); d, i = T3.query(p_, k=6); w = 1 / (d + 1e-4); w /= w.sum(1, keepdims=True); n_ = un((N[i] * w[..., None]).sum(1)); ao_ = (ao[i] * w).sum(1)
    O = squelette(); nom = [o[0] for o in O]; gueule = lambda Q: (-Q[:, 2] > 1.13) & (Q[:, 1] > 1.75)
    W = poids(p_, f_, zones(O), [(5, None), (22, (p_[:, 1] > .98) & ~gueule(p_)), (5, (p_[:, 1] > .60) & ~gueule(p_)), (2, None)])
    vi, f2, uv = deplie(p_, f_, n_, n_img); P2, N2, W2 = p_[vi], n_[vi], W[vi]; print('  peau', len(P2), 'points', len(f2), 'triangles')
    C = Cuisson(P2, N2, f2, uv, n_img); ok = C.ok; Q = C.P[ok].astype('f8'); NQ = C.N[ok]; u, x, y = -Q[:, 2], np.abs(Q[:, 0]), Q[:, 1]; print('  image remplie à %d %%' % (ok.mean() * 100))
    a_ = (u - POLL[0]) * AX[0] + (y - POLL[1]) * AX[1]; b_ = (u - POLL[0]) * BX[0] + (y - POLL[1]) * BX[1]; tete_ = ss(-.02, .05, a_) * (y > 1.7)
    br = nuage(Q * 6, 3); br2 = nuage(Q * 40, 11, 3)
    # ---- la corne des griffes ; l'intérieur de la gueule
    corne = np.zeros(len(Q)); D = {a: c for a, _, c in O}
    def le_long(l, r0, r1, t0=0.):
        out = np.zeros(len(Q)); X = np.stack([x, y, u], 1); l = np.array(l, 'f8'); n = len(l) - 1
        for j, (s0, s1) in enumerate(zip(l[:-1], l[1:])):
            e = s1 - s0; t = np.clip(((X - s0) @ e) / (e @ e), 0 if j else t0, 1); r = r0 + (r1 - r0) * (j + t) / n; out = np.maximum(out, ss(1.5, 1.2, np.linalg.norm(X - s0 - t[:, None] * e, axis=1) / r))
        return out
    for dx, dy, f in ((.020, .010, .86), (.002, .000, 1.), (-.018, -.006, .92)): q = (.199 + dx * 1.5, .945 + dy, .785 + .112 * f); corne = np.maximum(corne, le_long([(q[0], q[1] - .006, q[2]), (q[0], q[1] - .030, q[2] - .002), (q[0], q[1] - .055, q[2] - .020)], .0115, .006) * (y < q[1] - .001))
    for dx, l in ((.034, .165), (-.010, .185)): qx, qu = .169 + dx * 1.5, .085 + l * 1.10; corne = np.maximum(corne, le_long([(qx, .022, qu + .004), (qx + dx * .1, .026, qu + .034), (qx + dx * .2, .004, qu + .066)], .0185, .008) * ss(qu - .002, qu + .008, u))
    corne = np.maximum(corne, le_long([(.117, .136, .136), (.115, .160, .160), (.113, .150, .212), (.113, .098, .236)], .023, .010)); corne = np.maximum(corne, le_long([(.150, .070, .000), (.146, .055, -.030)], .012, .006) * (u < .002))
    fente = np.interp(a_, [.10, .20, .33, .50], [-.0535, -.0505, -.0465, -.0430]); dedans = tete_ * ss(.0125, .0085, np.abs(b_ - fente)) * ss(.12, .15, a_); nb = NQ[:, 1] * BX[1] - NQ[:, 2] * BX[0]
    dedans = np.maximum(dedans, tete_ * ss(.018, .012, np.abs(b_ - fente)) * ss(.55, .8, np.abs(nb)) * ss(.13, .15, a_) * (x < .060)); dedans *= ss(.030, .020, np.abs(b_ - fente))
    levre = tete_ * ss(.026, .012, np.abs(b_ - fente)) * ss(.10, .14, a_) * (1 - dedans)
    # ---- les écailles : petites sur la tête et les pattes, plus grandes sur le dos, en plaques sous le ventre et sur les pieds
    d1, h1 = cellules(Q, 74., 0.); d2, h2 = cellules(Q * np.array([1, 1, .72]), 46., 5.); d3, h3 = cellules(Q * np.array([.35, 1.0, 1.0]), 34., 9.)
    grand = ss(.15, .55, NQ[:, 1] + .35 * (br - .5)) * (1 - tete_) * ss(1.2, 1.35, y); plaque = np.maximum(ss(-.35, -.72, NQ[:, 1]) * ss(1.0, 1.12, y) * (1 - tete_), ss(.36, .22, y) * ss(.25, .6, -NQ[:, 2] * -1 * -1 + .5) * .9)
    bord = d1 * (1 - grand) + d2 * grand; ha = np.where(grand > .5, h2, h1); bord = bord * (1 - plaque) + d3 * plaque; ha = np.where(plaque > .5, h3, ha)
    bosse = ss(.0, .24, bord); rel = (bosse * np.where(grand > .5, .0019, .0013) * (1 - .25 * plaque)) * (1 - corne) * (1 - dedans)
    plis = np.sin((u * 60 + y * 40) + 5 * br) * .0006 * ss(1.3, 1.5, y) * ss(.60, .75, u) * (1 - tete_)                            # les plis de la peau du cou
    im = lambda a, v0=0.: (lambda z: (z.__setitem__(ok, a), z)[1])(np.full(ok.shape, v0, 'f4'))
    dd, i = T3.query(Q, workers=-1); hs = im(np.einsum('ij,ij->i', P[i] - Q, NQ).clip(-.006, .006)); hs = cv2.GaussianBlur(etale(hs, ok, 6), (0, 0), 1.6); h = hs + im(rel + plis + corne * np.sin(y * 700 + 9 * br) * .00025 + (br2 - .5) * .0005)
    nn = C.normale(h); ao_i = etale(C.lit(ao_[vi]).astype('f4'), ok)
    # ---- le dessin : dos foncé, flancs rayés, ventre clair
    dos = ss(-.35, .55, NQ[:, 1] + .30 * (br - .5) + .8 * (y - 1.42) * (y > 1.1)); w = np.stack([nuage(Q * 2.3 + 4, 61, 2), nuage(Q * 2.3 + 9, 71, 2)], 1) - .5; ph = u * 15.5 + w[:, 0] * 5.5 + (y - 1.4) * 5.0
    raie = ss(.12, .62, np.sin(ph * (1 + .18 * (u < -.4))) + .55 * (nuage(Q * 9, 33, 3) - .5)) * ss(1.04, 1.24, y + .10 * w[:, 1]) * (1 - tete_)
    pat = ss(1.02, .74, y) * (1 - tete_); raie = np.maximum(raie, pat * ss(.45, .8, np.sin(y * 46 + w[:, 1] * 6)) * .55); masque = tete_ * ss(.030, .008, np.abs(b_ - .022 + .10 * np.clip(a_ - .13, -1, 0) - .05 * np.clip(a_ - .13, 0, 1))) * ss(-.02, .05, a_) * ss(.34, .20, a_)
    raie = np.maximum(raie, masque); clair = np.clip(1 - dos, 0, 1) * (1 - .55 * pat); clair = np.maximum(clair, tete_ * ss(-.030, -.070, b_) * .9)
    ton = .5 + .36 * (ha - .5) + .30 * (bosse - .7) + .18 * (br2 - .5); ton = np.where(corne > .5, .45 + .30 * (br2 - .5) + .12 * np.sin(y * 300 + 7 * br), ton)
    o8 = lambda a: (np.clip(etale(a.astype('f4'), ok), 0, 1) * 255 + .5).astype('uint8'); web = lambda f, a, q: cv2.imwrite(S + f, a, [cv2.IMWRITE_WEBP_QUALITY, q])
    web('raptor_relief.webp', np.dstack([o8(nn[..., 2] * .5 + .5), o8(nn[..., 1] * .5 + .5), o8(nn[..., 0] * .5 + .5)]), 94)
    web('raptor_peau.webp', np.dstack([o8(ao_i), o8(im(np.maximum(dedans, .5 * levre))), o8(im(ton, .5))]), 94)                    # R ton, V gueule (½ : lèvre), B ombre
    web('raptor_dessin.webp', cv2.resize(np.dstack([o8(im(corne)), o8(im(clair)), o8(im(raie))]), (n_img // 2, n_img // 2), interpolation=cv2.INTER_AREA), 94)     # R raies, V ventre clair, B corne
    # ---- les plumes
    pl = Plumier(P[::4], N[::4], None); pl.W = W[cKDTree(p_).query(pl.P)[1]]; os_ = lambda n: np.eye(len(O))[nom.index(n)]; U = lambda a: -a[:, 2]
    def flux(a):                                                   # vers l'arrière, et vers le bas du cou
        c = ss(.55, .80, U(a)) * ss(1.45, 1.6, a[:, 1]); return un(np.stack([a[:, 0] * 1.6, -.9 * c - .05, np.ones(len(a)) * (1 - .25 * c)], 1))
    nuque = lambda a: (a[:, 1] > 1.52) & (U(a) > .44) & (U(a) < 1.16) & (np.abs(a[:, 0]) < .030 + .060 * ss(1.9, 1.6, a[:, 1])) & (pl.N[pl.T.query(a)[1]][:, 1] - pl.N[pl.T.query(a)[1]][:, 2] * -1 > .55)
    b = seme(P, N, F, nuque, .0190, R); t = ss(1.60, 1.90, b[:, 1]); e = np.abs(b[:, 0]); pl.rangee(b, flux(b) + np.array([0, .75, 0]) * (t * (1 - e / .09))[:, None], (.125 + .070 * t) * (1 - 2.2 * e), .030, R.integers(2, 4, len(b)), np.stack([.55 + 0 * t, .35 * (e < .02), 0 * t], 1), (.002, .016), .45, m=5, flux=flux, ecart=.16, tombe=.10)
    b = seme(P, N, F, lambda a: nuque(a) & (np.abs(a[:, 0]) < .022), .020, R); t = ss(1.52, 1.85, b[:, 1]); pl.rangee(b, np.array([0, .55, .8]) + np.array([0, .5, -.35]) * t[:, None], .17 + .07 * t, .034, 4, (0, 1., 0), suit=0, ecart=.16, m=6, col=3, tombe=.28, bomb=.25)
    for c, x in (('g', -1), ('d', 1)):                              # les avant-bras : deux rangs, plus longs vers le poignet
        for rg, (l0, l1, la, ca, zo) in enumerate(((.12, .25, .040, 4, (0, 1., 0)), (.07, .13, .034, 3, (.2, .3, 0)))):
            n = 11; t = np.linspace(.02, 1, n); b = D[f'avant_{c}'] * (1 - t)[:, None] + D[f'main_{c}'] * t[:, None] + np.array([x * (.020 + .006 * rg), .004, .012]); dr = np.stack([np.full(n, x * .30), -.22 - .10 * t, 1.0 - .55 * t], 1)
            pl.rangee(b, dr, l0 + (l1 - l0) * t ** .8, la, ca, zo, suit=0, ecart=.04, m=6, col=3, os=np.stack([os_(f'avant_{c}') * (1 - .7 * max(0, k - .7) / .3) + os_(f'main_{c}') * (.7 * max(0, k - .7) / .3) for k in t]), tombe=.16, bomb=.2)
    for x in (-1, 1):                                               # l'éventail au bout de la queue
        n = 17; t = np.linspace(0, 1, n); uu = -1.72 - .86 * t; b = np.stack([x * np.interp(uu, [-2.58, -1.72], [.006, .034]), np.interp(uu, [-2.58, -2.05, -1.65], [1.548, 1.492, 1.466]), -uu], 1)
        dr = np.stack([x * (.95 - .80 * t), np.full(n, .10), np.ones(n)], 1); pl.rangee(b, dr, .17 + .17 * np.sin(np.pi * (.15 + .72 * t)), .046, 4, (0, 1., 0), suit=0, ecart=.04, m=6, col=3, os=np.stack([os_('queue4') if k > .28 else os_('queue3') * .5 + os_('queue4') * .5 for k in t]), tombe=.14, bomb=.2)
        b2 = b[::2] + np.array([0, .012, 0]); pl.rangee(b2, dr[::2] + np.array([0, .12, 0]), .11, .036, 3, (.2, .4, 0), suit=0, ecart=.08, m=4, col=3, os=np.stack([os_('queue4')] * len(b2)), tombe=.10, bomb=.2)
    b = seme(P, N, F, lambda a: (U(a) < -1.5) & (pl.N[pl.T.query(a)[1]][:, 1] > .1), .026, R); pl.rangee(b, np.array([0, .10, 1.]), .085, .034, R.integers(0, 2, len(b)), (.3, .2, 0), (.001, .006), .7, ecart=.12)
    A = pl.tout(); print('  plumes', len(A[0]), 'points', len(A[4]), 'triangles')
    # ---- tout ranger
    M = []
    def une(nm, P_, N_, U_, T_, W_, mat, C_=None):
        J_, w = quatre(W_); q = dict(nom=nm, P=P_, N=N_, UV=U_, T=T_, J=J_, W=w, mat=mat)
        if C_ is not None: q['C'] = C_
        M.append(q)
    col = np.ones((len(P2), 4)); col[:, 0] = ao_[vi]; une('Peau', P2, N2, uv, f2, W2, 'peau', col); une('Plumes', A[0], A[1], A[2], A[4], A[5], 'plumes', A[3])
    Y = [boule_oeil(h_(s * OEIL[0], OEIL[1], OEIL[2]), R_OEIL, np.array(h_(s * (OEIL[0] + .9), OEIL[1] + .34, OEIL[2] + .06)) - np.array(h_(s * OEIL[0], OEIL[1], OEIL[2]))) for s in (-1, 1)]; k = len(Y[0][0])
    une('Yeux', np.concatenate([Y[0][0], Y[1][0]]), np.concatenate([Y[0][1], Y[1][1]]), np.concatenate([Y[0][2], Y[1][2]]), np.concatenate([Y[0][3], Y[1][3] + k]), np.tile(os_('tete'), (2 * k, 1)), 'oeil')
    a, b, f, B = dents(); une('Dents', a, b, np.zeros((len(a), 2)), f, np.stack([os_(q) for q in B]), 'dent')
    M_ = [(a, b, np.block([[np.eye(3), np.array(c)[:, None]], [np.zeros((1, 3)), 1]])) for a, b, c in O]; ecrit_glb(S + 'raptor.glb', M_, M)
    np.savez('/tmp/raptor.npz', P=P2, N=N2, F=f2, W=W2, uv=uv, PP=A[0], PN=A[1], PF=A[4])


if __name__ == '__main__':
    if '--vite' in sys.argv:
        v = sculpte(.009 if '--fin' not in sys.argv else .005); P, F = v.peau(); P = lisse(P, F, 3)[0]; N = normales(P, F); a, b, f, _ = dents(); P = np.concatenate([P, a]); F = np.concatenate([F, f + len(N)]); C = np.concatenate([np.full((len(N), 3), .55), np.full((len(a), 3), .9)]); N = np.concatenate([N, b])
        t = dict(centre=(0, 1.93, -1.28), large=.85); i = [vue(P, F, N, C, lacet=l) for l in (90, 40)]; j = [vue(P, F, N, C, lacet=0), vue(P, F, N, C, lacet=90, **t)]; k = [vue(P, F, N, C, lacet=35, **t), vue(P, F, N, C, lacet=60, centre=(.1, .25, -.05), large=1.0)]
        cv2.imwrite('/tmp/raptor.jpg', np.vstack([np.hstack(q) for q in (i, j, k)])); sys.exit()
    fabrique()
