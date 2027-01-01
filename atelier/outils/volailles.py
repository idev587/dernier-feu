"""La poule, le coq et le poussin : un corps sculpté, puis des centaines de vraies plumes posées une par une, en tuiles.
python3 atelier/outils/volailles.py [poule coq poussin] [--vite]"""
import sys, os
from sculpte import *
S = '/home/claude/depot/jeu/decor/betes/'


def mesures(g):
    """(x, y, u) d'une poule → le point de la bête voulue (z = -u). Le coq est plus grand, plus haut sur pattes, le cou dressé."""
    if g == 'coq':
        def q(x, y, u):
            y2 = y * 1.45 if y < .115 else y * 1.2 + .0288; h = float(ss(.29, .385, y) * ss(.03, .085, u)); b = float(ss(.02, .13, u) * ss(.18, .25, y))
            return np.array([x * 1.2, y2 + .062 * h + .016 * b, -(u * 1.2 + .012 * h)])
        return q, 1.2
    return (lambda x, y, u: np.array([x, y, -u])), 1.


def sculpte(g, pas):
    q, e = mesures(g); J = g == 'poussin'; T = g == 'coq'; L = lambda *l: [q(*a) for a in l]
    if J:
        v = Volume((-.045, -.004, -.062), (.045, .108, .058), pas)
        v.boule((0, .0440, .006), (.0275, .0265, .0345), .01).boule((0, .047, -.012), (.0235, .023, .022), .014)
        v.tube([(0, .052, -.012), (0, .070, -.021)], [.0195, .0175], [.018, .017], k=.010); v.boule((0, .0785, -.0235), (.0185, .0180, .0205), .008); v.boule((0, .046, .036), (.011, .011, .012), .014)
        v.boule((.0255, .046, .002), (.0060, .0125, .0185), .006, (18, 0, 0), True)
        v.tube([(0, .0755, -.040), (0, .0750, -.0450), (0, .0732, -.0490)], [.0042, .0031, .0009], [.0036, .0026, .0008], k=.002); v.boule((0, .0726, -.0425), (.0031, .0012, .0048), .001)
        v.tube([(.0125, .034, .000), (.0135, .0215, .004), (.0135, .0165, .005)], [.0095, .0060, .0030], .0095 * np.array([1, .62, .32]), k=.005, vers=(0, 0, -1), miroir=True)
        v.tube([(.0135, .0190, .0055), (.0135, .010, .002), (.0135, .0030, -.001)], .0021, .0021, k=.002, vers=(0, 0, -1), miroir=True)
        for a in ([(.0135, .0026, -.001), (.0135, .0018, -.010), (.0135, .0012, -.0185)], [(.0135, .0026, -.001), (.0092, .0018, -.008), (.0062, .0012, -.0145)], [(.0135, .0026, -.001), (.0180, .0018, -.0075), (.0212, .0012, -.0135)], [(.0135, .0026, -.001), (.0130, .0016, .0070)]):
            v.tube(a, np.linspace(.0017, .0009, len(a)), np.linspace(.0016, .0008, len(a)), k=.0015, miroir=True)
        return v
    v = Volume((-.115 * e, -.006, -.235 * e), (.115 * e, .445 if not T else .665, .215 * e), pas)
    C = [(.082, .312, .172, .064), (.04, .311, .153, .0795), (-.01, .300, .150, .0825), (-.06, .297, .161, .076), (-.105, .303, .186, .059), (-.14, .313, .222, .040), (-.168, .324, .258, .020)]
    if T: C = [(u, h, b + .022 * float(ss(.05, -.12, u)), w * .93) for u, h, b, w in C]
    m = [(h + b) / 2 for u, h, b, w in C]; P = L(*[(0, k, u) for (u, *_), k in zip(C, m)])
    v.tube(P, [c[3] * e for c in C], [(c[1] - k) * e for c, k in zip(C, m)], [(k - c[2]) * e for c, k in zip(C, m)], k=.01, n=2.1)
    v.boule(q(0, .234, .084), np.array([.056, .061, .050]) * e, .035)                                           # le bréchet
    v.boule(q(0, .205, -.100), np.array([.050, .040, .045]) * e, .045)                                         # le duvet du derrière
    # le cou en cône, la tête
    v.tube(L((0, .262, .068), (0, .310, .096), (0, .350, .110), (0, .384, .116)), np.array([.058, .0425, .0285, .0180]) * e, np.array([.060, .044, .0285, .0180]) * e, k=.03, vers=(0, .35, -1))
    v.boule(q(0, .388, .124), np.array([.0178, .0185, .0250]) * e, .008); v.boule(q(.0085, .381, .130), np.array([.0095, .0085, .012]) * e, .006, miroir=True)
    b0 = q(0, .387, .143)
    v.tube([b0, b0 + np.array([0, -.0018, -.0115]) * e, b0 + np.array([0, -.0060, -.0205]) * e, b0 + np.array([0, -.0108, -.0240]) * e], np.array([.0092, .0066, .0036, .0008]) * e, np.array([.0078, .0060, .0036, .0008]) * e, k=.003)
    v.tube([b0 + np.array([0, -.0085, .002]) * e, b0 + np.array([0, -.0096, -.009]) * e, b0 + np.array([0, -.0104, -.0178]) * e], np.array([.0068, .0050, .0014]) * e, np.array([.0026, .0022, .0009]) * e, k=.0012)
    v.boule(b0 + np.array([.0042, .0016, -.0075]) * e, (.0016, .0009, .0022), .0015, miroir=True, creuse=True)
    # la crête, les barbillons, les oreillons
    k = 1.95 if T else 1.; o = q(0, .402, .124)
    v.tube([o + np.array([0, -.002, -.027]) * e, o + np.array([0, .004, -.012]) * e, o + np.array([0, .004, .010]) * e, o + np.array([0, .001 + .004 * k, .024 + .006 * (k - 1)]) * e], .0026 * e, np.array([.005, .0075, .0085, .004]) * k ** .7 * e, k=.0035)
    for i, h in enumerate((.0095, .0140, .0165, .0150, .0100)):
        zc = (-.0235 + .0104 * i) * (1 + .22 * (k - 1)) + .002; c = o + np.array([0, .004 + h * .55 * k, zc + .0022 * i * k ** .5]) * e
        v.boule(c, np.array([.0023, h * .80 * k, .0050 * k ** .55]) * e, .0035, (14 + 5 * i, 0, 0))
    b = q(.0078, .368, .1445); v.boule(b + np.array([0, -.0085 * k ** .8 + .003, 0]) * e, np.array([.0024, .0115 * k ** .85, .0072 * k ** .5]) * e, .004, (-8, 0, 10), True)
    v.boule(q(.0178, .3775, .1165), np.array([.0030, .0070, .0055]) * e, .003, miroir=True)
    # l'aile repliée, sous ses plumes
    v.boule(q(.0700, .262, .004), np.array([.0190, .046, .078]) * e, .018, (-9, 0, 6), True); v.boule(q(.0610, .262, -.070), np.array([.0150, .032, .060]) * e, .016, (-16, 0, 6), True)
    # les pattes : la cuisse en plumes, le tarse en écailles, quatre doigts et leurs griffes
    v.tube(L((.046, .222, .030), (.052, .172, .024), (.050, .135, -.004), (.048, .110, -.018)), np.array([.036, .031, .0165, .0088]) * e, np.array([.050, .037, .0185, .0088]) * e, k=.028, vers=(0, 0, -1), miroir=True)
    v.boule(q(.048, .1085, -.0205), np.array([.0080, .0092, .0086]) * e, .005, miroir=True)
    r = np.array([.0066, .0056, .0054, .0066]) * e; v.tube(L((.048, .108, -.020), (.048, .075, -.010), (.048, .040, .002), (.048, .0135, .0115)), r, r * 1.18, k=.003, vers=(0, 0, -1), miroir=True)
    pied = q(.048, .0095, .0125); D = lambda *l: [pied + np.array([x, y, -u]) * e for x, y, u in l]
    for a, w in ((D((0, 0, 0), (.0008, .0005, .020), (.0012, -.0025, .040), (.0014, -.0040, .056)), .0046), (D((0, 0, 0), (-.0090, .0002, .0165), (-.0155, -.0025, .030), (-.0195, -.0042, .041)), .0042), (D((0, 0, 0), (.0105, .0002, .0150), (.0185, -.0025, .0275), (.0240, -.0042, .0375)), .0042), (D((0, .003, -.002), (-.002, .0005, -.012), (-.0035, -.0040, -.0215)), .0036)):
        n = len(a); v.tube(a, np.linspace(w, w * .72, n) * e, np.linspace(w * .95, w * .66, n) * e, k=.0035, miroir=True)
        d = un(a[-1] - a[-2]); v.tube([a[-1] - d * .002, a[-1] + d * .0055 * e + [0, .0008, 0], a[-1] + d * .0115 * e + [0, -.0026, 0]], np.array([.0020, .0016, .0005]) * e, np.array([.0022, .0017, .0005]) * e, k=.001, miroir=True)
        for t in (.38, .70): c = a[0] + (a[-1] - a[0]) * t; v.gonfle(c, .0045 * e, .0006)
    if T: a = q(.042, .052, -.006); v.tube([a, a + np.array([-.004, .001, .012]), a + np.array([-.006, .007, .024])], [.0055, .0038, .0008], [.0055, .0038, .0008], k=.003, miroir=True)
    return v



# ---------------------------------------------------------------- les plumes
def planche_de_plumes():
    """Huit plumes dessinées barbe par barbe. rouge : ton, vert : distance au bord, bleu : à quel point c'est duveteux, transparence. Et leur relief."""
    from scipy.ndimage import map_coordinates, distance_transform_edt
    R = np.random.default_rng(8); w, h = 256, 512; A = np.zeros((h * 2, w * 4, 4), 'f4'); N = np.zeros((h * 2, w * 4, 3), 'f4')
    #       demi-largeur selon t,                                        angle des barbes, duvet en bas, accrocs, décalage du rachis
    F = [(lambda t: .88 * ss(-.05, .30, t) * (1 - ss(.70, 1.0, t) ** 2.2) ** .5, 1.0, .42, 5, 0), (lambda t: .84 * ss(-.05, .35, t) * (1 - ss(.66, 1.0, t) ** 2.0) ** .5, 1.1, .46, 9, .04),
         (lambda t: .80 * ss(-.04, .25, t) * (1 - t ** 2.1) ** .85, 1.6, .22, 6, 0), (lambda t: .90 * ss(-.05, .22, t) * (1 - ss(.74, 1.0, t) ** 2.6) ** .5, .9, .28, 4, .10),
         (lambda t: .88 * ss(-.03, .12, t) * (1 - ss(.80, 1.0, t) ** 2.0) ** .5, 1.5, .06, 4, .34), (lambda t: .90 * ss(-.03, .16, t) * (1 - ss(.82, 1.0, t) ** 2.4) ** .5, 1.3, .10, 6, .12),
         (lambda t: .80 * ss(-.03, .14, t) * (1 - t ** 3.2) ** .7, 1.4, .08, 12, .05), None]
    y, x = np.mgrid[0:h, 0:w]; t = (y + .5) / h; s = (x + .5) / w * 2 - 1; br = lambda f, g: map_coordinates(np.random.default_rng(g).random((64, 64)), [(f[0]) % 64, (f[1]) % 64], order=1, mode='grid-wrap')
    for k, f in enumerate(F):
        o = (slice(k // 4 * h, k // 4 * h + h), slice(k % 4 * w, k % 4 * w + w))
        if f is None:                                             # le duvet : des brins fins qui partent dans tous les sens
            a = np.zeros((h, w), 'f4'); to = np.full((h, w), .5, 'f4')
            for i in range(230):
                an = R.normal() * .62; l = R.uniform(.45, .97) * h; c = R.normal() * .5; x0 = w / 2 + R.normal() * 5; q = np.array([[x0 + np.sin(an + c * j / 24) * l * j / 24 * .46, l * j / 24 * np.cos(an * .7)] for j in range(25)]); q[:, 0] = np.clip(q[:, 0], 5, w - 5)
                v = float(np.clip(.5 + R.normal() * .2, .05, .95)); cv2.polylines(a, [np.int32(q * 8)], False, 1., 2 if R.random() < .7 else 1, cv2.LINE_AA, 3); cv2.polylines(to, [np.int32(q * 8)], False, v, 2, cv2.LINE_AA, 3)
            A[o] = np.stack([to, np.ones_like(a), np.ones_like(a), a], -1); N[o] = un(np.stack([(s * .35), 0 * s, np.ones_like(s)], -1)); continue
        L_, pente, du, acc, dec = f; c0 = -dec * .55 + .05 * np.sin(t * 2.5); e = s - c0; W = L_(t); gW = np.where(e < 0, W + c0, W - c0); gW = np.maximum(gW, 0)
        u = np.abs(e) / np.maximum(gW, 1e-3); ph = (t - np.abs(e) * .5 * pente * .5) * (86 if k in (4, 5) else 62); tr = np.floor(ph); ha = np.random.default_rng(k).random(400)[(tr.astype(int) + 200 * (e > 0)) % 400]
        duv = (1 - ss(du * .6, du * 1.25, t)); bord = 1 - .13 * ha - .10 * br([ph * 1.0, np.sign(e) * 9], k + 5)
        a = (u < bord).astype('f4') * (t < .995) * (gW > .01)
        a = np.where(duv > .3, a * (np.abs((ph % 1) - .5) < .5 - .36 * duv * np.clip(u * 1.6, 0, 1)), a)                             # en bas, les barbes se défont
        for i in range(acc):                                      # des accrocs : les barbes se séparent par endroits
            t0 = R.uniform(du, .93); sg = R.choice([-1, 1]); pr = R.uniform(.25, .75); ep = R.uniform(.004, .013); d = np.abs(t - np.abs(e) * .25 * pente - t0 + .25 * pente * 0); a *= ~((e * sg > 0) & (u > pr) & (d < ep * (u - pr) / (1 - pr)))
        rac = np.exp(-(e / (.020 * (1.25 - t))) ** 2); a = np.maximum(a, (np.abs(e) < .022 * (1.3 - t)) * (t < .96))
        sil = np.sin(ph * 2 * np.pi); ton = .5 + .11 * sil + .16 * (ha - .5) + .24 * rac - .10 * np.exp(-((np.abs(e) - .05) / .03) ** 2) + .10 * (br([t * 9, s * 3], k + 40) - .5)
        bd = distance_transform_edt(np.pad(a > .5, 1))[1:-1, 1:-1] / (w * .5)
        A[o] = np.stack([ton, np.clip(bd * 2.2, 0, 1), np.clip(duv, 0, 1), a], -1)
        H = .30 * (1 - u ** 2) * np.maximum(gW, .02) * .5 + .030 * rac + .0065 * sil * (1 - duv); H = cv2.GaussianBlur(H.astype('f4'), (0, 0), 1.); gx = cv2.Sobel(H, cv2.CV_32F, 1, 0, ksize=3) / 8 * w / 2; gy = cv2.Sobel(H, cv2.CV_32F, 0, 1, ksize=3) / 8 * h / 4
        N[o] = un(np.stack([-gx, gy * .45, np.ones_like(gx)], -1))
    # déborder la couleur sous la transparence : pas de liseré sombre
    from habille import etale
    ok = A[..., 3] > .5; B = np.dstack([etale(A[..., :3], ok, 10), cv2.GaussianBlur(A[..., 3], (0, 0), .6)]); N = etale(N, ok, 10); m = ~ok & (np.abs(N).sum(-1) < .1); N[m] = [0, 0, 1]
    cv2.imwrite(S + 'plumes.png', (np.clip(B[..., [2, 1, 0, 3]], 0, 1) * 255).astype('uint8')); cv2.imwrite(S + 'plumes_relief.png', ((un(N) * .5 + .5) * 255).astype('uint8')[..., ::-1])


class Plumier:
    """Pose des plumes sur la peau, une par une ; chacune suit la forme du corps."""
    def __init__(s, P, N, W, graine=5):
        s.P, s.N, s.W = P, N, W; s.T = cKDTree(P); s.r = np.random.default_rng(graine); s.L = []; s.pieds = []

    def rangee(s, B, D, lon, lar, case, zone, leve=(-.0015, .0022), suit=.55, col=2, m=4, ecart=.10, tombe=0., bomb=.25, flux=None, os=None, ton=.17, serre=None):
        """B : pieds des plumes, D : direction de chacune. suit : jusqu'où la plume colle au corps (part de sa longueur). tombe : elle retombe."""
        n = len(B); r = s.r; lon = np.broadcast_to(lon, n) * r.uniform(.88, 1.12, n); lar = np.broadcast_to(lar, n) * r.uniform(.9, 1.1, n); case = np.broadcast_to(case, n); zone = np.broadcast_to(np.array(zone, 'f8'), (n, 3)); ha = np.clip(.5 + r.normal(size=n) * ton, 0, 1)
        i0 = s.T.query(B)[1]; Wb = s.W[i0] if os is None else os; D = np.array(np.broadcast_to(D, (n, 3)), 'f8'); no = s.N[i0]; D = un(D - no * (D * no).sum(1, keepdims=True) * (1 if suit > 0 else 0)); a = r.normal(size=n) * ecart; D = un(D * np.cos(a)[:, None] + np.cross(no, D) * np.sin(a)[:, None])
        c = B.copy(); G = []; t = np.linspace(0, 1, m)
        for k in range(m):
            i = s.T.query(c)[1]; Ni = s.N[i]; h = ((c - s.P[i]) * Ni).sum(1)
            if t[k] <= suit: c = c - Ni * (h - (leve[0] + (leve[1] - leve[0]) * t[k]))[:, None]; no = Ni
            la = un(np.cross(D, no)); G.append((c.copy(), la, un(np.cross(la, D)) if suit <= 0 else no))
            if k < m - 1:
                f = D if flux is None else un(D + flux(c) * .8)
                f = f + np.array([0, -1., 0]) * tombe * (t[k + 1] ** 1.3)
                if t[k + 1] <= suit: f = f - no * (f * no).sum(1, keepdims=True)
                D = un(f); c = c + D * (lon / (m - 1))[:, None]
        v0 = sum(len(x[0]) for x in s.L); P_, N_, U_, C_ = [], [], [], []
        for k in range(m):
            q, la, no = G[k]
            for j in range(col):
                e = -1 + 2 * j / (col - 1); P_.append(q + la * (e * lar * .5)[:, None] - no * (abs(e) * lar * .5 * bomb * (.3 + .7 * t[k]))[:, None]); N_.append(un(no + la * e * .15)); U_.append(np.stack([(case % 4 + .5 + .485 * e) / 4, (case // 4 + .004 + .992 * t[k]) / 2], 1)); C_.append(np.concatenate([zone[:, :2], ha[:, None], zone[:, 2:]], 1))
        P_, N_, U_, C_ = [np.stack(x, 1).reshape(n * m * col, -1) for x in (P_, N_, U_, C_)]; f = []
        for k in range(m - 1):
            for j in range(col - 1): a, b, c_, d = k * col + j, k * col + j + 1, (k + 1) * col + j, (k + 1) * col + j + 1; f += [[a, b, c_], [b, d, c_]]
        f = (np.array(f)[None] + (np.arange(n) * m * col)[:, None, None]).reshape(-1, 3) + v0; s.L.append((P_, N_, U_, C_, f, np.repeat(Wb, m * col, 0))); s.pieds.append((B, D, lon, lar, ha))

    def tout(s): return [np.concatenate([x[k] for x in s.L]) for k in range(6)]


def seme(P, N, F, filtre, ecart, r):
    """Des points bien répartis sur la peau."""
    a = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); ar = np.linalg.norm(a, axis=1) / 2; n = int(ar.sum() / ecart ** 2 * 9); i = r.choice(len(F), n, p=ar / ar.sum()); u, v = r.random((2, n)); k = u + v > 1; u[k], v[k] = 1 - u[k], 1 - v[k]
    q = P[F[i, 0]] * (1 - u - v)[:, None] + P[F[i, 1]] * u[:, None] + P[F[i, 2]] * v[:, None]; q = q[filtre(q)]; T = cKDTree(q); pris = np.zeros(len(q), bool); mort = np.zeros(len(q), bool)
    for j in range(len(q)):
        if mort[j]: continue
        pris[j] = True; mort[T.query_ball_point(q[j], ecart)] = True
    return q[pris]


def squelette(g):
    q, e = mesures(g)
    if g == 'poussin':
        O = [('corps', None, (0, 0, 0)), ('tronc', 'corps', (0, .044, .006)), ('cou1', 'tronc', (0, .052, -.010)), ('cou2', 'cou1', (0, .062, -.016)), ('tete', 'cou2', (0, .072, -.021)), ('bec', 'tete', (0, .0735, -.040)), ('queue', 'tronc', (0, .047, .030))]
        for c, x in (('g', -1), ('d', 1)): O += [(f'aile_{c}', 'tronc', (.024 * x, .053, -.010)), (f'main_{c}', f'aile_{c}', (.028 * x, .046, .006)), (f'cuisse_{c}', 'tronc', (.0120 * x, .038, -.004)), (f'jambe_{c}', f'cuisse_{c}', (.0135 * x, .029, -.006)), (f'tarse_{c}', f'jambe_{c}', (.0135 * x, .0190, .0055)), (f'pied_{c}', f'tarse_{c}', (.0135 * x, .0030, -.001))]
    else:
        m = lambda x, y, u, s=1: tuple(q(x, y, u) * [s, 1, 1])
        O = [('corps', None, (0, 0, 0)), ('tronc', 'corps', m(0, .235, 0)), ('cou1', 'tronc', m(0, .272, .072)), ('cou2', 'cou1', m(0, .322, .099)), ('tete', 'cou2', m(0, .376, .114)), ('bec', 'tete', m(0, .380, .136)), ('queue', 'tronc', m(0, .300, -.110))]
        for c, x in (('g', -1), ('d', 1)): O += [(f'aile_{c}', 'tronc', m(.066, .285, .055, x)), (f'main_{c}', f'aile_{c}', m(.080, .260, -.030, x)), (f'cuisse_{c}', 'tronc', m(.046, .212, .005, x)), (f'jambe_{c}', f'cuisse_{c}', m(.051, .168, .042, x)), (f'tarse_{c}', f'jambe_{c}', m(.048, .1085, -.0205, x)), (f'pied_{c}', f'tarse_{c}', m(.048, .0125, .0120, x))]
    n = [o[0] for o in O]; return [(a, n.index(b) if b else -1, np.array(c, 'f8')) for a, b, c in O]


def fabrique(g):
    from habille import allege, occlusion, poids, deplie, etale, Cuisson, nuage, ecrit_glb, quatre, voisins
    from bovins import boule_oeil
    print('—', g); J = g == 'poussin'; T = g == 'coq'; q, e = mesures(g); R = np.random.default_rng(11)
    v = sculpte(g, {'poule': .0013, 'coq': .0016, 'poussin': .0005}[g]); P, F = v.peau(); P = lisse(P, F, 3)[0]
    from scipy.sparse.csgraph import connected_components
    _, l = connected_components(voisins(len(P), F)); F = F[l[F[:, 0]] == np.bincount(l).argmax()]; k = np.unique(F); m = np.full(len(P), -1); m[k] = np.arange(len(k)); P, F = P[k], m[F]; N = normales(P, F)
    p_, f_ = allege(P, F, 3600 if J else 8200, 3.); t3 = cKDTree(P); d, i = t3.query(p_, k=6); w = 1 / (d + 1e-5); w /= w.sum(1, keepdims=True); n_ = un((N[i] * w[..., None]).sum(1)); ao = occlusion(p_, n_, f_, 48, 420)
    O = squelette(g); nom = [o[0] for o in O]; d = {a: c for a, _, c in O}; u = 1. if not J else 1.
    seg = lambda a, b, r: [(a, b, r)]; E = e if not J else .235; bout = lambda x: d[x]
    B = [('corps', seg((0, -9, 0), (0, -9, .1), 1), None), ('tronc', seg(d['tronc'] + np.array([0, 0, -.035]) * E, d['tronc'] + np.array([0, .01, .07]) * E, 1.), None), ('cou1', seg(d['cou1'], d['cou2'], .62), lambda P: P[:, 1] > d['cou1'][1] - .01 * E), ('cou2', seg(d['cou2'], d['tete'], .50), lambda P: P[:, 1] > d['cou2'][1] - .01 * E),
         ('tete', seg(d['tete'] + np.array([0, .012, 0]) * E, d['tete'] + np.array([0, .03, -.02]) * E, .46), lambda P: P[:, 1] > d['tete'][1] - .022 * E), ('bec', seg(d['bec'] + np.array([0, -.002, -.008]) * E, d['bec'] + np.array([0, -.004, -.022]) * E, .05), lambda P: (P[:, 2] < d['bec'][2] - .002 * E) & (P[:, 1] < d['bec'][1] - (.0005 if not J else .0008) * E) & (np.abs(P[:, 0]) < .007 * e)),
         ('queue', seg(d['queue'] + np.array([0, 0, .02]) * E, d['queue'] + np.array([0, .015, .06]) * E, .62), lambda P: P[:, 2] > d['queue'][2])]
    for c, x in (('g', -1), ('d', 1)):
        co = lambda P, x=x: P[:, 0] * x > 0; ha = d[f'cuisse_{c}'][1]
        aile = (lambda P, x=x: (P[:, 0] * x > .0235) & (P[:, 1] > .034) & (P[:, 1] < .058) & (P[:, 2] < .022) & (P[:, 2] > -.016)) if J else (lambda P, x=x: False)
        B += [(f'aile_{c}', seg(d[f'aile_{c}'], d[f'main_{c}'], .3), aile), (f'main_{c}', seg(d[f'main_{c}'], d[f'main_{c}'] + np.array([0, -.01, .05]) * E, .3), aile),
              (f'cuisse_{c}', seg(d[f'cuisse_{c}'], d[f'jambe_{c}'], .52), lambda P, x=x: (P[:, 0] * x > .012 * E) & (P[:, 1] < d['cuisse_g'][1])), (f'jambe_{c}', seg(d[f'jambe_{c}'], d[f'tarse_{c}'], .48), lambda P, x=x: (P[:, 0] * x > .004 * E) & (P[:, 1] < d['jambe_g'][1] + .02 * E)),
              (f'tarse_{c}', seg(d[f'tarse_{c}'], d[f'pied_{c}'], .16), lambda P, x=x: (P[:, 0] * x > .002 * E) & (P[:, 1] < d['tarse_g'][1] + .004 * E)), (f'pied_{c}', seg(d[f'pied_{c}'], d[f'pied_{c}'] + np.array([0, -.006, -.04]) * E, .16), lambda P, x=x: (P[:, 0] * x > 0) & (P[:, 1] < d['pied_g'][1] + .006 * E))]
    B = {a: (a, s_, (lambda P: np.zeros(len(P), bool)) if f is not None and isinstance(f(np.zeros((1, 3))), bool) else f) for a, s_, f in B}; B = [B[a] for a in nom]
    W = poids(p_, f_, B, [(2, None), (9, p_[:, 1] > d['tarse_g'][1] + .008 * E), (4, p_[:, 1] > d['cou2'][1])])
    vi, f2, uv = deplie(p_, f_, n_, 1024 if not J else 512, 4); P2, N2, W2 = p_[vi], n_[vi], W[vi]; print('  peau', len(P2), 'points', len(f2), 'triangles')
    # ---- où sont la peau nue, le bec, les pattes ?
    oe = q(.0168, .3925, .1285) if not J else np.array([.0158, .0805, -.0335]); ro = (.0046 * e if T else .0044) if not J else .0031
    def zones(X):
        x, y, z = np.abs(X[..., 0]), X[..., 1], X[..., 2]; doe = np.linalg.norm(np.stack([x, y, z], -1) - oe, axis=-1); b = nuage(X * 220 / e, 7, 2)
        bz = d['bec'][2]; bec = ss(bz - .0045 * E, bz - .0070 * E, z + .002 * E * (b - .5)) * (y < d['bec'][1] + .016 * E) * (y > d['bec'][1] - .012 * E) * (x < .0085 * e)
        patte = ss(d['tarse_g'][1] + .010 * E, d['tarse_g'][1] + .004 * E, y + .003 * E * (b - .5)); rouge = np.zeros_like(x)
        if not J:
            o = q(0, .402, .124); k = 1.95 if T else 1.; rouge = ss(.0004, .0012, (y - o[1]) / e - .0035 + .30 * np.clip((z - o[2]) / e - .012, 0, 1)) * (x < .0062 * e) * (z < o[2] + .05 * e)
            face = ss(.0145, .0115, np.linalg.norm((np.stack([x, y, z], -1) - oe - np.array([0, -.002, -.001]) * e) / e * np.array([.6, 1.05, .85]), axis=-1) + .002 * (b - .5)) * (x > .006 * e); fb = q(.0078, .368, .1445) + np.array([0, -.0085 * k ** .8 + .003, 0]) * e; bar = ss(1.45, 1.2, np.linalg.norm((np.stack([x, y, z], -1) - fb) / (np.array([.0060, .0115 * k ** .85, .0072 * k ** .5]) * e), axis=-1)) * ss(fb[2] + .0070 * e, fb[2] + .0055 * e, z)
            fo = q(.0178, .3775, .1165); oreil = ss(1.25, 1.0, np.linalg.norm((np.stack([x, y, z], -1) - fo) / (np.array([.0050, .0078, .0062]) * e), axis=-1)); rouge = np.maximum.reduce([rouge, face, bar, oreil]) * (1 - bec)
        return rouge, bec * (1 - 0), patte, doe
    nu = lambda X: np.maximum.reduce(zones(X)[:3])
    # ---- les plumes
    pl = Plumier(P[::3] if not J else P, N[::3] if not J else N, None); ii = cKDTree(p_).query(pl.P)[1]; pl.W = W[ii]; X = lambda a: np.stack([(a[:, 0]) / e, a[:, 1], a[:, 2]], 1)
    def inv(y):                                                    # hauteur du coq → hauteur d'une poule
        return np.where(y < .1668, y / 1.45, (y - .0288) / 1.2) if T else y
    yp = lambda a: inv(a[:, 1]); up = lambda a: -a[:, 2] / e
    def flux(a):
        y, U_, x = yp(a), up(a), np.abs(a[:, 0]) / e; co = ss(.285, .315, y - .25 * np.clip(.05 - U_, 0, 1)) * (U_ > .02); D_ = np.stack([a[:, 0] * 0, np.full(len(a), -.30), np.ones(len(a))], 1); qz = ss(-.06, -.14, U_)[:, None]; D_ = D_ * (1 - qz) + np.array([0, .25, 1]) * qz
        pg = ss(.085, .115, U_)[:, None] * (y < .30)[:, None]; D_ = D_ * (1 - pg) + np.array([0, -.9, .25]) * pg; cu = (ss(.185, .165, y) * (x > .02) * (U_ > -.06))[:, None]; D_ = D_ * (1 - cu) + np.array([0, -1., .35]) * cu
        c_ = co[:, None]; return un(D_ * (1 - c_) + np.array([0, -1., .30]) * c_)
    Yeux = [boule_oeil(oe * [s_, 1, 1] - np.array([s_ * ro * .28, 0, 0]), ro, (s_, .06, -.22 if not J else -.42), 10) for s_ in (-1, 1)]; GR = []
    if J:
        flx = lambda a: un(np.stack([a[:, 0] * 2, np.full(len(a), -.55), np.ones(len(a))], 1)); z_ = lambda a: nu(a) < .75
        b = seme(P, N, F, lambda a: z_(a) & (a[:, 1] > .021) & (zones(a)[3] > ro * 1.05), .0026, R); dt = np.linalg.norm(b - np.array([0, .0785, -.0235]), axis=1) < .024; pr = np.linalg.norm(b - d['bec'], axis=1)
        l = np.where(dt, .0090, .0150) * ss(.000, .014, pr).clip(.55, 1); pl.rangee(b, flx(b), l, l * .9, 7, (0, 0, 1.), (-.0008, .0034), .40, ecart=.40, m=4, flux=flx, ton=.13); GR.append(None)
        b = seme(P, N, F, lambda a: (np.abs(a[:, 0]) > .027) & (a[:, 1] > .036) & (a[:, 1] < .056) & (a[:, 2] < .016) & (a[:, 2] > -.014), .0042, R); pl.rangee(b, (0, -.35, 1), .016, .0075, 1, (0, .25, 1.), (.0006, .0028), .4, ecart=.12, flux=flx)
    else:
        sur = lambda a: nu(a) < .35; x_ = lambda a: np.abs(a[:, 0]) / e
        cou = lambda a: (yp(a) > .318 - .55 * np.clip(.075 - up(a), 0, .05)) & (up(a) > .028); aile = lambda a: (x_(a) > .050) & (yp(a) > .215) & (yp(a) < .306) & (up(a) < .068) & (up(a) > -.125) & (pl.N[pl.T.query(a)[1]][:, 0] * np.sign(a[:, 0]) > .45)
        cuis = lambda a: (yp(a) < .172) & (x_(a) > .018) & (up(a) > -.05); duv = lambda a: (yp(a) < .245) & (up(a) < -.085)
        # le duvet et les cuisses d'abord (dessous), puis le corps, l'aile, le cou, la tête
        b = seme(P, N, F, lambda a: sur(a) & (duv(a) | (cuis(a) & (yp(a) < .165))) & (yp(a) > .118), .0105 * e, R); pl.rangee(b, flux(b), np.where(cuis(b), .026, .038) * e, np.where(cuis(b), .020, .034) * e, 7, (.15, 0, 1.), (-.002, .0055), .5, flux=flux, ecart=.28)
        b = seme(P, N, F, lambda a: sur(a) & cuis(a) & (yp(a) > .116), .0098 * e, R); pl.rangee(b, flux(b), .024 * e, .0165 * e, R.integers(0, 2, len(b)), (0, 0, 0.), (-.0016, .0026), .7, flux=flux, ecart=.10)
        b = seme(P, N, F, lambda a: sur(a) & ~cou(a) & ~cuis(a) & ~aile(a), .0112 * e, R); dr = ss(.02, -.10, up(b)) * ss(.275, .295, yp(b)) * (1. if T else .35)
        pl.rangee(b, flux(b), (.030 + .012 * ss(.06, -.08, up(b))) * e, (.0235 + .002 * R.random(len(b))) * e, R.integers(0, 2, len(b)), np.stack([dr, 0 * dr + .55 * ss(-.11, -.15, up(b)), 0 * dr], 1), (-.0016, .0030), .8, flux=flux, ecart=.08)
        if T:                                                      # les lancettes : elles retombent de chaque côté des reins
            b = seme(P, N, F, lambda a: sur(a) & (yp(a) > .272) & (up(a) < .005) & (up(a) > -.135) & ~cou(a), .0088 * e, R); D_ = un(np.stack([np.sign(b[:, 0]) * .55, np.full(len(b), -.25), np.ones(len(b))], 1)); pl.rangee(b, D_, R.uniform(.060, .088, len(b)) * e, .0098 * e, 2, (1, 0, 0.), (.0005, .0050), .55, m=6, tombe=.42, ecart=.16)
        # l'aile : trois rangs de couvertures, les grandes plumes dessous
        fa = lambda a: np.broadcast_to(un(np.array([0, -.28, 1.])), a.shape)
        for c, x in (('g', -1), ('d', 1)):
            wa, wm = np.eye(len(O))[nom.index(f'aile_{c}')], np.eye(len(O))[nom.index(f'main_{c}')]
            def pose(nb, u0, u1, y0, y1, lon, lar, case, zone, pente, dx, os_, leve):
                t = np.linspace(0, 1, nb); b = np.stack([q(.086 + dx, y0 + (y1 - y0) * k, u0 + (u1 - u0) * k) * [x, 1, 1] for k in t]); j = pl.T.query(b)[1]; b = b + pl.N[j] * ((pl.P[j] - b) * pl.N[j]).sum(1)[:, None] + pl.N[j] * np.linspace(leve, leve + .0045, nb)[:, None]
                D_ = np.stack([un(np.array([-x * .10, -.10 - pente * (1 - k), 1.])) for k in t]); pl.rangee(b, D_, np.interp(t, [0, 1], lon) * e, lar * e, case, zone, suit=0, ecart=.02, m=5, col=3, os=np.stack([os_(k) for k in t]), tombe=.10, bomb=.16); GR.append(len(pl.L) - 1)
            pose(7, -.020, -.072, .226, .268, (.090, .088), .024, 4, (0, .9, 0), .30, .002, lambda k: wm, .0022)               # les rémiges, serrées comme un éventail fermé
            pose(9, .030, -.062, .232, .292, (.092, .084), .027, 4, (0, .35, 0), .34, .004, lambda k: wa * .35 + wm * .65, .0050)
            b = seme(P, N, F, lambda a: (a[:, 0] * x > 0) & aile(a), .0125 * e, R); l = .032 + .020 * ss(.03, -.05, up(b)); pl.rangee(b + pl.N[pl.T.query(b)[1]] * .0045, fa(b), l * e, (.0225 + .004 * ss(.03, -.05, up(b))) * e, 3, np.stack([(.55 if T else 0.) * ss(.275, .295, yp(b)), .10 + .25 * ss(.0, -.08, up(b)), 0 * l], 1), (.0045, .0085), .75, flux=fa, ecart=.05, bomb=.18, os=np.stack([wa * (1 - k) + wm * k for k in ss(.02, -.05, up(b))]))
        # la queue
        wq = np.eye(len(O))[nom.index('queue')]; nb = 7
        for i in range(nb):
            for x in (-1, 1):
                t = i / (nb - 1); b = q(.005 + .019 * t, .316 - .036 * t, -.142 - .006 * t)[None] * [x, 1, 1]; an = np.radians((50 if not T else 62) - 34 * t); D_ = np.array([x * (.05 + .20 * t), np.sin(an), np.cos(an)])
                pl.rangee(b, D_, (.118 - .020 * abs(t - .35)) * e * (1. if not T else .95), .030 * e, 5, (0, 1., 0), suit=0, ecart=.0, m=6, col=3, os=wq[None], tombe=.16, bomb=.22); GR.append(len(pl.L) - 1)
        b = seme(P, N, F, lambda a: (up(a) < -.118) & (yp(a) > .262), .0105 * e, R); D_ = np.stack([np.sign(b[:, 0]) * .12, .30 + .45 * ss(.27, .32, yp(b)), np.ones(len(b))], 1); pl.rangee(b, D_, (.046 if not T else .055) * e, .022 * e, 3, np.stack([0 * b[:, 0], np.full(len(b), .8), 0 * b[:, 0]], 1), (-.001, .004), .35, ecart=.10, m=4, os=np.repeat(wq[None], len(b), 0), tombe=.1)
        if T:                                                      # les faucilles du coq
            for i, (l, an, x0) in enumerate([(.30, 74, .006), (.285, 70, .012), (.22, 66, .016), (.20, 60, .019), (.175, 54, .021), (.155, 47, .023), (.14, 40, .024), (.125, 33, .024)]):
                for x in (-1, 1): a = np.radians(an + R.normal() * 3); pl.rangee((q(x0, .322 - .004 * i, -.140 + .004 * i) * [x, 1, 1])[None], np.array([x * (.06 + .05 * i), np.sin(a), np.cos(a)]), l * e, (.030 - .0012 * i) * e, 6, (0, 1., 0), suit=0, ecart=.03, m=12, col=3, os=wq[None], tombe=.62 - .02 * i, bomb=.30); GR.append(len(pl.L) - 1)
        b = seme(P, N, F, lambda a: sur(a) & cou(a) & (yp(a) < .378), (.0066 if not T else .0068) * e, R); hc = ss(.375, .30, yp(b)); pl.rangee(b, flux(b), (.020 + (.026 if not T else .046) * hc) * e, (.0068 + .0035 * hc) * e, 2, (1, 0, 0.), (-.0012, .0034), .72, m=5, flux=flux, ecart=.07)
        b = seme(P, N, F, lambda a: sur(a) & (yp(a) >= .366) & (nu(a) < .2), .0042 * e, R); D_ = un(b - oe * np.stack([np.sign(b[:, 0]), b[:, 0] * 0 + 1, b[:, 0] * 0 + 1], 1) * 0 - q(0, .386, .150)); pl.rangee(b, D_ + np.array([0, -.5, .6]), .0105 * e, .0062 * e, 0, (.9, 0, 0.), (-.0006, .0012), .9, m=3, flux=None, ecart=.10)
    p_ = p_ - n_ * ((1 - ss(.05, .6, nu(p_))) * (.0032 * e if not J else .0011))[:, None]; P2 = p_[vi]                # la peau rentre un peu : ce sont les plumes qu'on voit
    # ---- l'image de la peau : ce qui est nu, et de loin le dessin des plumes
    n = 1024 if not J else 512; C = Cuisson(P2, N2, f2, uv, n); Xq = C.P; ro_, be, pa, _ = zones(Xq)
    Bp = np.concatenate([a[0] for a in pl.pieds]); Dp = np.concatenate([a[1] for a in pl.pieds]); Lp, Wp, Hp = [np.concatenate([a[i] for a in pl.pieds]) for i in (2, 3, 4)]; ton = np.full(C.ok.shape, .5, 'f4'); qk = Xq[C.ok]; dd, jj = cKDTree(Bp).query(qk, k=14, workers=-1); best = np.full(len(qk), -1e9); tt = np.full(len(qk), .42, 'f4'); al_ = np.full(len(qk), .5, 'f4')
    for k in range(14):
        j = jj[:, k]; r_ = qk - Bp[j]; al = (r_ * Dp[j]).sum(1) / Lp[j]; tr = np.linalg.norm(r_ - Dp[j] * (r_ * Dp[j]).sum(1)[:, None], axis=1) / (Wp[j] * .5); ins = (al > -.05) & (al < 1) & (tr < np.sqrt(np.clip(1 - ss(.55, 1., al) ** 2, 0, 1))); pos = (Bp[j] * Dp[j]).sum(1); m_ = ins & (-pos > best) ; best[m_] = -pos[m_]; al_[m_] = al[m_].clip(0, 1); tt[m_] = (.34 + .38 * Hp[j] + .18 * ss(.0, .7, al) - .20 * ss(.78, 1., np.maximum(al, tr)))[m_]
    ton[C.ok] = tt; long_ = np.zeros_like(ton); long_[C.ok] = al_; br = nuage(Xq * 420 / e, 3, 2); ec = 420 / E * .5
    yb = Xq[..., 1] * ec * 2.1; ecaille = np.minimum(np.abs(yb % 1 - .5) * 2, 1); dos = ss(.1, .6, C.N[..., 1]); ec2 = np.abs((-Xq[..., 2] * ec * 1.6) % 1 - .5) * 2; ecaille = np.where(dos > .5, ec2, ecaille)
    ton = np.where(ro_ > .5, .35 + .5 * br, np.where(pa > .5, .30 + .40 * ss(.0, .35, 1 - ecaille) + .25 * (br - .5), np.where(be > .5, .5 + .3 * (br - .5), ton)))
    dd, i = t3.query(Xq[C.ok], workers=-1); hs = np.zeros_like(ton); hs[C.ok] = np.einsum('ij,ij->i', P[i] - Xq[C.ok], C.N[C.ok]).clip(-.002, .002); hs = cv2.GaussianBlur(etale(hs, C.ok, 6), (0, 0), .8)
    grain = np.where(ro_ > .5, (nuage(Xq * 900 / e, 5, 2) - .5) * .0011 * e, np.where(pa > .5, .00035 * E * ss(.0, .35, 1 - ecaille), np.where(be > .5, 0, (ton - .5) * .0012 * E))); nn = C.normale((hs + grain).astype('f4'))
    o8 = lambda a: (np.clip(etale(a.astype('f4'), C.ok), 0, 1) * 255 + .5).astype('uint8'); cv2.imwrite(S + g + '_peau.png', np.dstack([o8(np.maximum(pa, be)), o8(np.maximum(ro_, be)), o8(ton), o8(long_)])); cv2.imwrite(S + g + '_relief.webp', np.dstack([o8(nn[..., 2] * .5 + .5), o8(nn[..., 1] * .5 + .5), o8(nn[..., 0] * .5 + .5)]), [cv2.IMWRITE_WEBP_QUALITY, 95])
    # ---- le fichier
    M = []
    def une(nm, P, N, U, T_, W, mat, C=None):
        J_, w = quatre(W); a = dict(nom=nm, P=P, N=N, UV=U, T=T_, J=J_, W=w, mat=mat)
        if C is not None: a['C'] = C
        M.append(a)
    a = np.zeros((len(P2), 4)); a[:, 3] = ao[vi]; a[:, 2] = ss(d['tarse_g'][1], d['tarse_g'][1] + .02 * E, P2[:, 1])
    if not J: a[:, 0] = cou(P2) * 1.; a[:, 1] = .8 * ss(-.11, -.15, up(P2)) + .35 * aile(P2)
    une('Peau', P2, N2, uv, f2, W2, 'peau', a)
    k = len(Yeux[0][0]); une('Yeux', *[np.concatenate([y[i] for y in Yeux]) for i in range(3)], np.concatenate([Yeux[0][3], Yeux[1][3] + k]), np.repeat(np.eye(len(O))[nom.index('tete')][None], 2 * k, 0), 'oeil')
    def bloc(ids):
        P_, N_, U_, C_, F_, W_ = [], [], [], [], [], []; k = 0; base = 0
        for j, l in enumerate(pl.L):
            if j in ids: P_.append(l[0]); N_.append(l[1]); U_.append(l[2]); C_.append(l[3]); W_.append(l[5]); F_.append(l[4] - base + k); k += len(l[0])
            base += len(l[0])
        return [np.concatenate(x) for x in (P_, N_, U_, F_, W_, C_)]
    gr = {i for i in GR if i is not None}
    for nm, ids in (('Plumes', set(range(len(pl.L))) - gr), ('Grandes', gr)):
        if ids: a, b, c, f, w, co = bloc(ids); print('  ' + nm, len(f), 'triangles'); une(nm, a, b, c, f, w, 'plumes', co)
    ecrit_glb(S + g + '.glb', [(a, b, np.block([[np.eye(3), np.array(c)[:, None]], [np.zeros((1, 3)), 1]])) for a, b, c in O], M)


if __name__ == '__main__':
    L = [a for a in sys.argv[1:] if a[0] != '-'] or ['poule', 'coq', 'poussin']; os.makedirs(S, exist_ok=True)
    if '--vite' in sys.argv:
        R = []
        for g in L:
            v = sculpte(g, {'poule': .0017, 'coq': .0021, 'poussin': .0006}[g]); P, F = v.peau(); P = lisse(P, F, 2)[0]; N = normales(P, F); h = P[:, 1].max()
            tc = {'poule': (0, .385, -.13), 'coq': (0, .55, -.17), 'poussin': (0, .075, -.03)}[g]
            R.append(np.hstack([vue(P, F, N, lacet=90, W=560, H=560, large=h * 1.15), vue(P, F, N, lacet=25, W=560, H=560, large=h * 1.15), vue(P, F, N, lacet=60, W=560, H=560, centre=tc, large=h * .42)]))
        cv2.imwrite('/tmp/bete2.jpg', np.vstack(R)); sys.exit()
    planche_de_plumes()
    for g in L: fabrique(g)
