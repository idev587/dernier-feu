"""Boîte à outils pour fabriquer un arbre : troncs, racines, branches, rameaux, puis fichier GLB."""
import glob, json, os, struct
import cv2
import numpy as np
from scipy.spatial import cKDTree
ICI = '/home/claude/depot/atelier/'
HAUT = np.array([0, 1., 0])


def un(v):
    v = np.asarray(v, float); return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)


def ss(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


_relief = {}
def relief(nom):
    """Hauteur de l'écorce, tirée de la photo : creux sombres, plaques claires."""
    if nom not in _relief:
        a = cv2.imread(ICI + f'arbres/ecorce_{nom}_hauteur.png', 0).astype(float) / 255; _relief[nom] = cv2.GaussianBlur(a, (0, 0), 3)
    return _relief[nom]


def lit(im, u, v):
    n = im.shape[0]; x, y = (u % 1) * n, (v % 1) * n; i, j = x.astype(int) % n, y.astype(int) % n; a, b = x - np.floor(x), y - np.floor(y); i2, j2 = (i + 1) % n, (j + 1) % n
    return (im[j, i] * (1 - a) + im[j, i2] * a) * (1 - b) + (im[j2, i] * (1 - a) + im[j2, i2] * a) * b


class Arbre:
    def __init__(s, graine, ecorce, tuile=1.1):
        s.r = np.random.default_rng(graine); s.ecorce, s.tuile = ecorce, tuile; s.m = {'bois': [], 'feuilles': [], 'mort': [], 'fruits': []}; s.palmes = False

    def _pose(s, ou, P, N, T, U, C, F, g=9.):
        """g : grosseur du bois en mètres, ou nombre de colonnes d'une carte de feuillage (sert aux versions allégées)."""
        s.m.setdefault(ou, []).append((P, N, T, U, C, F, g))

    # ---------------------------------------------------------------- bois
    def tube(s, L, R, k=8, lobes=None, saillie=0., ao=None, v0=0., rep=None, bout=False, cassure=0.):
        """Tube le long de L (n,3), rayon R (n). lobes(theta, i) multiplie le rayon ; saillie : relief réel de l'écorce en mètres."""
        L = np.asarray(L, float); R = np.asarray(R, float); n = len(L); t = un(np.gradient(L, axis=0)); a = np.zeros((n, 3)); ref = np.array([1., 0, 0]) if abs(t[0, 0]) < .8 else np.array([0, 0, 1.]); a[0] = un(np.cross(ref, t[0]))
        for i in range(1, n):
            a[i] = un(a[i - 1] - t[i] * (a[i - 1] @ t[i]))
        b = np.cross(t, a); th = np.arange(k + 1) / k * 2 * np.pi; D = np.cos(th)[None, :, None] * a[:, None] + np.sin(th)[None, :, None] * b[:, None]
        lon = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]; rep = rep or max(1, round(2 * np.pi * R[:max(2, n // 3)].mean() / s.tuile)); u = np.broadcast_to(th / (2 * np.pi) * rep, (n, k + 1)); v = np.broadcast_to(-(lon[:, None] + v0) / s.tuile, (n, k + 1))
        r = np.repeat(R[:, None], k + 1, 1)
        if lobes is not None:
            r = r * np.stack([lobes(th, i) for i in range(n)])
        occ = np.ones((n, k + 1))
        if saillie:
            h = lit(relief(s.ecorce), u, v); r = r + (h - .62) * saillie * np.minimum(1, R[:, None] / R[0] * 1.3); occ = .55 + .45 * ss(.15, .75, h)
        P = L[:, None] + D * r[..., None]; du = np.gradient(P, axis=1); du[:, 0] = du[:, -1] = (P[:, 1] - P[:, -2]) / 2; dv = np.gradient(P, axis=0); N = un(np.cross(dv, du)); N *= np.sign((N * D).sum(2, keepdims=True).mean() + 1e-9)
        T = un(du - N * (du * N).sum(2, keepdims=True)); w = np.sign((np.cross(N, T) * dv).sum(2)); w[w == 0] = 1
        A = occ * (1 if ao is None else np.asarray(ao).reshape(-1, 1)); C = np.stack([A, np.full_like(A, cassure), np.zeros_like(A), np.ones_like(A)], 2)
        i = np.arange(n * (k + 1)).reshape(n, k + 1); F = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], 2).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], 2).reshape(-1, 3)])
        # sens des faces : vers l'extérieur
        f = F[len(F) // 3]; Q = P.reshape(-1, 3); 
        if np.cross(Q[f[1]] - Q[f[0]], Q[f[2]] - Q[f[0]]) @ N.reshape(-1, 3)[f[0]] < 0:
            F = F[:, ::-1]
        s._pose('bois', Q, N.reshape(-1, 3), np.concatenate([T, w[..., None]], 2).reshape(-1, 4), np.stack([u, v], 2).reshape(-1, 2), C.reshape(-1, 4), F, float(R.max()))
        if bout:                                             # bois cassé au bout
            c = L[-1] + t[-1] * R[-1] * s.r.uniform(.2, 1.4); E = P[-1]; pt = np.concatenate([E, [c]]); nn = un(np.concatenate([un(E - L[-1]) * .5 + t[-1], [t[-1]]])); m = len(E); F2 = np.stack([np.arange(m - 1), np.full(m - 1, m), np.arange(1, m)], 1); f = F2[0]
            if np.cross(pt[f[1]] - pt[f[0]], pt[f[2]] - pt[f[0]]) @ t[-1] < 0:
                F2 = F2[:, ::-1]
            tg = np.concatenate([un(np.cross(nn, t[-1] + .01)), np.ones((m + 1, 1))], 1); s._pose('bois', pt, nn, tg, (pt[:, [0, 2]] - L[-1][[0, 2]]) * 2, np.tile([.8, 1., 0, 1], (m + 1, 1)), F2, float(R.max()))
        return P

    # ---------------------------------------------------------------- rameaux : cartes courbes
    def rameau(s, o, d, haut, taille, axe=None, rayon=1., ao=1., var=.5, chute=.35, pli=.18, ou='feuilles', larg=1., nl=2, case=None):
        """Pose un rameau (image) qui part de o vers d. haut : face du dessus. axe : point du tronc au même niveau (pour l'éclairage)."""
        r = s.r; d = un(d); S = un(np.cross(d, haut)); H = np.cross(S, d); c = r.integers(4) if case is None else case; cu, cv = (c % 2) * .5, (c // 2) * .5; mir = -1 if r.random() < .5 else 1
        t = np.linspace(0, 1, nl + 1); x = np.array([-.5, 0, .5]); an = chute * t; ax = np.zeros((nl + 1, 3)); pas = taille / nl
        for i in range(1, nl + 1):
            a_ = (an[i] + an[i - 1]) / 2; ax[i] = ax[i - 1] + (d * np.cos(a_) - H * np.sin(a_)) * pas
        P = o + ax[:, None] - d * taille * .02 + S * (x[None, :, None] * taille * larg) - H * (np.abs(x)[None, :, None] * 2 * pli * taille * .5)
        n0 = un(np.cross(np.gradient(P, axis=1), np.gradient(P, axis=0))); n0 *= np.sign((n0 * H).sum(2, keepdims=True) + 1e-9)
        if axe is not None:                                 # lumière douce : la normale suit la forme de la couronne
            dehors = P - axe; dehors[..., 1] *= .3; N = un(un(dehors) * .85 + HAUT * .50 + n0 * .28)
        else:
            N = n0
        U = np.stack([np.broadcast_to(cu + (x * mir + .5) * .5, (nl + 1, 3)), np.broadcast_to((cv + (1 - t) * .5)[:, None], (nl + 1, 3))], 2); T = un(S * mir - N * (N @ S)[..., None] * mir); dv = np.gradient(P, axis=0); w = np.sign((np.cross(N, T) * dv).sum(2)); w[w == 0] = 1
        C = np.stack([np.full((nl + 1, 3), ao) * (.80 + .20 * t[:, None]), np.full((nl + 1, 3), var), np.broadcast_to(t[:, None], (nl + 1, 3)), np.ones((nl + 1, 3))], 2); i = np.arange((nl + 1) * 3).reshape(-1, 3)
        F = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], 2).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], 2).reshape(-1, 3)])
        s._pose(ou, P.reshape(-1, 3), N.reshape(-1, 3), np.concatenate([T, w[..., None]], 2).reshape(-1, 4), U.reshape(-1, 2), C.reshape(-1, 4), F, 3)

    # ---------------------------------------------------------------- tronc et racines
    def tronc(s, H, R, conicite=.8, sinus=.010, penche=0., racines=6, k=48, saillie=.03, lon_rac=.9, haut_rac=.30, gros_rac=.36, grain=None):
        """Prépare le tronc. Il est sculpté plus tard (dessine), quand on connaît la branche maîtresse qui le prolonge."""
        r = s.r; ph = r.random(4) * 6.28; az0 = r.random() * 6.28; A = H * sinus
        q = lambda h: np.stack([A * (np.sin(h / H * 5.1 + ph[0]) - np.sin(ph[0])) + A * .4 * (np.sin(h / H * 13 + ph[1]) - np.sin(ph[1])) + penche * h * np.cos(az0) * (.4 + .6 * h / H), h, A * (np.sin(h / H * 4.3 + ph[2]) - np.sin(ph[2])) + A * .4 * (np.sin(h / H * 11 + ph[3]) - np.sin(ph[3])) + penche * h * np.sin(az0) * (.4 + .6 * h / H)], -1)
        ray = lambda h: R * np.maximum(1 - np.clip(h, 0, H) / H, 0) ** conicite + .004
        bosse = lambda th, h: 1 + .030 * np.sin(3 * th + h * .9 + ph[0]) + .020 * np.sin(5 * th - h * 1.7 + ph[1])
        s.H, s.q, s.ray = H, q, ray; az = (np.arange(racines) + r.uniform(-.30, .30, racines)) / racines * 2 * np.pi; brins = []
        for a_ in az:
            f = r.uniform(.55, 1.25)

            def court(p, an, l, r0, y0, n=15, r1=.012):
                t = np.linspace(0, 1, n); c = an + np.cumsum(r.normal(0, .20, n)) * np.linspace(.15, 1, n); X = p + np.cumsum(np.stack([np.cos(c), 0 * t, np.sin(c)], 1) * l / (n - 1), 0); X[:, 1] = y0 * (1 - t) ** 2.8 - r0 * .30 * (1 - t) ** .75 + .22 * r0 * np.sin(t * 9 + an) * (1 - t) - (.03 + r0 * .35) * ss(.55, 1.05, t); brins.append((X, r0 * (1 - t) ** .95 * (1 + .10 * np.sin(t * 13 + an)) + r1)); return X, c
            r0 = R * gros_rac * f; X, c = court(np.array([np.cos(a_), 0, np.sin(a_)]) * R * .52, a_, lon_rac * f + R * .5, r0, haut_rac * f)
            if r.random() < .55:
                j = r.integers(5, 8); u = r.choice([-1, 1]) * r.uniform(.5, .85); court(X[j] * [1, 0, 1], c[j] + u, lon_rac * f * .55, r0 * .52, max(X[j, 1], 0) * .9, 11, .010)
        pas = grain or max(R / 8.5, .011)

        def dessine(haut=None, rh=None, y1=None):
            s._sculpte(R, bosse, brins, haut_rac, saillie, y1, lon_rac, pas); s._monte(R, bosse, haut, rh, y1, saillie, k)
            s.axe = [[*q(h), float(ray(h)) * (1 + .35 * np.exp(-h / .15))] for h in np.linspace(0, y1, max(2, int(y1 / .35) + 1))] + [[*c, float(e)] for c, e in list(zip(haut, rh))[4::4] if c[1] < 4 and e > .05]
        s.dessine = dessine; return q, ray

    def _rep(s, R):
        return max(1, round(2 * np.pi * R * .92 / s.tuile))

    def _sculpte(s, R, bosse, brins, haut_rac, saillie, y1, lon, pas):
        """Pied de l'arbre : tronc et racines fondus ensemble comme de l'argile, puis transformés en surface."""
        from skimage.measure import marching_cubes
        L = R + lon * 1.35; xs = np.arange(-L, L + pas, pas); ys = np.r_[np.arange(-.05, y1, pas)]; py = (y1 + .05) / (len(ys)); ys = -.05 + py * np.arange(len(ys) + 1); G = np.stack(np.meshgrid(xs, ys, xs, indexing='ij'), -1).astype(np.float32); sh = G.shape[:3]
        def champ(P):
            c = s.q(P[:, 1].astype(float)); dx, dz = P[:, 0] - c[:, 0], P[:, 2] - c[:, 2]; th = np.arctan2(dz, dx); y = np.maximum(P[:, 1], 0); f = 1 - ss(y1 * .45, y1 * .92, y); d = np.hypot(dx, dz) - s.ray(y) * bosse(th, y) - R * .20 * np.exp(-y / (haut_rac * .8)) * f
            for X, r_ in brins:                              # chaque racine : une suite de cônes, un peu plus hauts que larges
                m = np.full(len(P), 9., np.float32)
                for i in range(len(X) - 1):
                    A, B = X[i], X[i + 1]; ab = B - A; t = np.clip(((P - A) @ ab) / (ab @ ab), 0, 1); w = P - A - t[:, None] * ab; w[:, 1] *= .80; m = np.minimum(m, np.sqrt((w * w).sum(1)) - (r_[i] + (r_[i + 1] - r_[i]) * t))
                m = m + ss(y1 * .45, y1 * .85, y) * R; e = R * .34; h = np.clip(.5 + .5 * (d - m) / e, 0, 1); d = d * (1 - h) + m * h - e * h * (1 - h)
            return d + (.05 * R * np.sin(P[:, 0] * 9 / (R * 5 + .5) * 2 + 1) * np.sin(P[:, 2] * 8 / (R * 5 + .5) * 2 + 2) * np.sin(P[:, 1] * 7) * f)
        D = np.concatenate([champ(p) for p in np.array_split(G.reshape(-1, 3), 8)]).reshape(sh).astype(np.float32); V, F, _, _ = marching_cubes(D, 0.); V = V * [pas, py, pas] + [-L, -.05, -L]
        def grad(V):
            h = pas * .6; g = np.stack([champ(V + np.eye(3)[i] * h) - champ(V - np.eye(3)[i] * h) for i in range(3)], 1); return un(g)
        N = grad(V); c = s.q(V[:, 1]); th = np.arctan2(V[:, 2] - c[:, 2], V[:, 0] - c[:, 0]); rep = s._rep(R)
        # couture de la texture derrière le tronc
        tf = th[F]; cr = (tf.max(1) - tf.min(1)) > np.pi; F = F.copy(); nv = len(V); m = np.full(nv, -1); add = []
        for f in np.where(cr)[0]:
            for j in range(3):
                v = F[f, j]
                if th[v] < 0:
                    if m[v] < 0: m[v] = nv + len(add); add.append(v)
                    F[f, j] = m[v]
        add = np.array(add, int); V, N, th = np.concatenate([V, V[add]]), np.concatenate([N, N[add]]), np.concatenate([th, th[add] + 2 * np.pi]); c = s.q(V[:, 1]); d = np.hypot(V[:, 0] - c[:, 0], V[:, 2] - c[:, 2]); e = np.maximum(d - s.ray(np.maximum(V[:, 1], 0)) * 1.08, 0) * (1 - ss(y1 * .5, y1 * .9, V[:, 1])); u = th / (2 * np.pi) * rep; v = -(V[:, 1] - e) / s.tuile
        h_ = lit(relief(s.ecorce), u, v); dep = (h_ - .62) * saillie * np.exp(-e / (lon * .6)) * ss(-.02, .10, V[:, 1]); V = V + N * dep[:, None]
        # relief de l'écorce dans les normales : petites différences sur la surface
        S = un(np.cross(np.tile([0, 1., 0], (len(V), 1)), N) + 1e-6); S = np.where((S * np.stack([-np.sin(th), 0 * th, np.cos(th)], 1)).sum(1, keepdims=True) < 0, -S, S); B = np.cross(N, S); w = -np.sign(B[:, 1]); w[w == 0] = 1
        fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); nn = np.zeros_like(V)
        if (fn * N[F[:, 0]]).sum() < 0: fn = -fn
        for j in range(3): np.add.at(nn, F[:, j], fn)
        nn[add] = nn[m[add] * 0 + add] = nn[add]; nn = un(nn) * (1 - ss(y1 * .85, y1, V[:, 1]))[:, None] + N * (ss(y1 * .85, y1, V[:, 1]) + .8)[:, None]; N2 = un(nn)
        occ = (.55 + .45 * ss(.15, .75, h_)) * (.55 + .45 * ss(-.02, haut_rac * .8, V[:, 1] + .25 * np.minimum(e, .4))); C = np.stack([occ, 0 * occ, 0 * occ, 0 * occ + 1], 1); f = F[len(F) // 2]
        if np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]]) @ N[f[0]] < 0: F = F[:, ::-1]
        s._pose('bois', V, N2, np.concatenate([S, w[:, None]], 1), np.stack([u, v], 1), C, F)

    def _monte(s, R, bosse, L, rr, y1, saillie, k):
        """La suite du tronc et la branche maîtresse, en anneaux qui se penchent peu à peu."""
        th = np.arange(-(k // 2), k - k // 2 + 1) / k * 2 * np.pi; n = len(L); t = un(np.gradient(L, axis=0)); ax, az, av = np.array([1., 0, 0]), np.array([0, 0, 1.]), HAUT; lon = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]; P, D = [], []
        for i in range(n):
            b_ = float(ss(-1, 14, i)); g = un(HAUT * (1 - b_) + t[i] * b_); w = np.cross(av, g); c_ = av @ g; rot = lambda x: x * c_ + np.cross(w, x) + w * (w @ x) / (1 + c_); ax, az, av = rot(ax), rot(az), g; d = np.cos(th)[:, None] * ax + np.sin(th)[:, None] * az; D.append(d); P.append(L[i] + d * (rr[i] * bosse(th, L[i][1]))[:, None])
        P, D = np.array(P), np.array(D); u = np.broadcast_to(th / (2 * np.pi) * s._rep(R), (n, k + 1)); v = np.broadcast_to(-(L[0][1] + lon)[:, None] / s.tuile, (n, k + 1)); h_ = lit(relief(s.ecorce), u, v); P = P + D * ((h_ - .62) * saillie * np.minimum(1, rr / R * 1.2)[:, None])[..., None]
        du = np.gradient(P, axis=1); du[:, 0] = du[:, -1] = (P[:, 1] - P[:, -2]) / 2; dv = np.gradient(P, axis=0); N = un(np.cross(du, dv)); N *= np.sign((N * D).sum(2).mean()); N = un(N + D * .5); T = un(du - N * (du * N).sum(2, keepdims=True)); w = np.sign((np.cross(N, T) * dv).sum(2)); w[w == 0] = 1; w = -w * np.sign(np.sum(-w)) if False else w
        occ = .55 + .45 * ss(.15, .75, h_); C = np.stack([occ, 0 * occ, 0 * occ, 0 * occ + 1], 2); i = np.arange(n * (k + 1)).reshape(n, k + 1); F = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], 2).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], 2).reshape(-1, 3)]); Q = P.reshape(-1, 3); f = F[(n // 2) * k]
        if np.cross(Q[f[1]] - Q[f[0]], Q[f[2]] - Q[f[0]]) @ N.reshape(-1, 3)[f[0]] < 0: F = F[:, ::-1]
        s.w_tronc = w.mean(); s._pose('bois', Q, N.reshape(-1, 3), np.concatenate([T, w[..., None]], 2).reshape(-1, 4), np.stack([u, v], 2).reshape(-1, 2), C.reshape(-1, 4), F)

    def moignons(s, h0, h1, n, lmax=.7, rmax=.026, brindilles=.35):
        """Restes de branches mortes sur le bas du tronc."""
        r = s.r
        for h in np.sort(r.uniform(h0, h1, n)):
            c, ra = s.q(h), s.ray(h); a = r.random() * 6.28; d = un([np.cos(a), r.normal(-.05, .28), np.sin(a)]); l = r.uniform(.10, 1) ** 1.6 * lmax; m = max(4, int(l / .10)); t = np.linspace(0, 1, m); X = c + d * (ra * .9 + t[:, None] * l) + np.cumsum(r.normal(0, .012, (m, 3)), 0) - HAUT * (t[:, None] ** 2 * l * .18); e = r.uniform(.45, 1) * rmax
            s.tube(X, e * (1 - .55 * t), 7, ao=.8 + 0 * t, rep=1, bout=True)
            if r.random() < brindilles and l > .22:
                s.rameau(X[-2], d + HAUT * r.normal(0, .3), un(np.cross(d, r.normal(size=3))), r.uniform(.35, .8), ou='mort', chute=.3, pli=0, var=r.random())

    # ---------------------------------------------------------------- écriture
    def ecrit(s, nom):
        """Un seul modèle complet, pour les photos."""
        glb(ICI + f'arbres/{nom}.glb', {nom: s.m})

    def ecrit_jeu(s, nom):
        """Trois versions pour le jeu : de près, à moyenne distance, au loin. Moins de rameaux, mais plus grands."""
        r = np.random.default_rng(1); n = {}
        # une couronne de palmes a peu de feuilles : on les garde presque toutes, sinon elle paraît déplumée de loin
        versions = [(1., 1., 0.), (.62, 1.25, .014), (.30, 1.75, 0.)] if not s.palmes else [(1., 1., 0.), (.92, 1.05, 0.), (.72, 1.20, 0.)]
        for v, (garde, grandit, bois) in enumerate(versions):
            if v < 2: n[f'bois_{v}'] = {'bois': [k for k in s.m['bois'] if k[6] >= bois]}   # au loin, le moteur simplifie tout seul
            m = n[f'feuilles_{v}'] = {}
            for ou in ('feuilles', 'mort'):
                m[ou] = [k if v == 0 else carte(k, grandit, v == 2, s.palmes) for k in s.m.get(ou, []) if v == 0 or (r.random() < garde and (ou != 'mort' or v == 1))]
            for ou in ('lianes', 'seches'):                  # elles pendent : si on les agrandissait, elles toucheraient le sol
                if s.m.get(ou): m[ou] = [k if v == 0 else carte(k, 1., v == 2) for k in s.m[ou] if v == 0 or r.random() < (.75, .45)[v - 1]]
            if not m.get('feuilles') and not m.get('mort'): del n[f'feuilles_{v}']
            if n.get(f'bois_{v}') and not n[f'bois_{v}']['bois']: del n[f'bois_{v}']                # une plante sans bois
            if s.m.get('fruits'): n[f'fruits_{v}'] = {'fruits': s.m['fruits'] if v < 2 else [k for k in s.m['fruits'] if r.random() < .6]}
        glb(ICI + f'pour_le_jeu/{nom}.glb', n); json.dump({'axe': [[round(float(x), 3) for x in a] for a in s.axe]}, open(ICI + f'pour_le_jeu/{nom}.json', 'w'))


def carte(k, e, simple, palme=False):
    """Agrandit une carte de feuillage autour de son attache ; simple : seulement ses quatre coins (une palme garde sa courbe)."""
    P, N, T, U, C, F, col = k; n = len(P) // col; Q = P.reshape(n, col, 3)
    Q = Q[0].mean(0) + (Q - Q[0].mean(0)) * e if col == 3 else Q.mean(1, keepdims=True) + (Q - Q.mean(1, keepdims=True)) * e
    li = np.arange(n) if not simple else np.unique(np.linspace(0, n - 1, 4).astype(int)) if palme else np.array([0, n - 1]) if col == 3 else np.array([0, n // 2, n - 1]); co = np.array([0, col - 1]) if simple or col == 2 else np.arange(col); g = lambda x: x.reshape(n, col, -1)[li][:, co].reshape(len(li) * len(co), -1); i = np.arange(len(li) * len(co)).reshape(len(li), len(co))
    return Q[li][:, co].reshape(-1, 3), g(N), g(T), g(U), g(C), np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], 2).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], 2).reshape(-1, 3)]), col


def glb(chemin, noeuds):
    """Écrit un fichier GLB. noeuds : {nom: {matière: [morceaux (P, N, T, U, C, F)]}}"""
    bin_, vues, acc, mats, mail, nds = bytearray(), [], [], [], [], []

    def aj(a, typ, comp, borne=False):
        while len(bin_) % 4: bin_.append(0)
        vues.append({'buffer': 0, 'byteOffset': len(bin_), 'byteLength': a.nbytes}); bin_.extend(a.tobytes()); c = {'bufferView': len(vues) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
        if borne: c['min'], c['max'] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(c); return len(acc) - 1
    bilan = []
    for nom, m in noeuds.items():
        prims, tri = [], {}
        for ou, M in m.items():
            if not M: continue
            d = np.cumsum([0] + [len(k[0]) for k in M]); P, N, T, U, C = [np.concatenate([k[i] for k in M]).astype(np.float32) for i in range(5)]; F = np.concatenate([k[5] + d[i] for i, k in enumerate(M)]).astype(np.uint32); tri[ou] = len(F)
            if ou not in mats: mats.append(ou)
            prims.append({'attributes': {'POSITION': aj(P, 'VEC3', 5126, True), 'NORMAL': aj(N, 'VEC3', 5126), 'TANGENT': aj(T, 'VEC4', 5126), 'TEXCOORD_0': aj(U, 'VEC2', 5126), 'COLOR_0': aj(C, 'VEC4', 5126)}, 'indices': aj(F.reshape(-1), 'SCALAR', 5125), 'material': mats.index(ou)})
        mail.append({'name': nom, 'primitives': prims}); nds.append({'name': nom, 'mesh': len(mail) - 1}); bilan.append(tri)
    g = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nds)))}], 'nodes': nds, 'meshes': mail, 'materials': [{'name': x} for x in mats], 'accessors': acc, 'bufferViews': vues}
    while len(bin_) % 4: bin_.append(0)
    g['buffers'] = [{'byteLength': len(bin_)}]; j = json.dumps(g, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4); os.makedirs(os.path.dirname(chemin), exist_ok=True)
    with open(chemin, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(j) + len(bin_)) + struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(bin_), b'BIN\0') + bytes(bin_))
    print(os.path.basename(chemin), bilan, flush=True)


# ==================================================================== les formes d'arbres
def conifere(a, H, bas, larg, profil, pente=(-.30, .75), chute=.55, releve=.45, rameau=.95, serre=1., vide=.12, verticilles=5, espace=(.62, .26), pend=.35, second=True, double=.8, rayon_br=.0085, ao_min=.42):
    """Branches en étages. bas : hauteur de la première branche verte. larg : longueur de la plus grande branche."""
    r = a.r; h = bas; manque = r.random() * 6.28
    while h < H * .975:
        t = (h - bas) / (H - bas); nb = max(3, int(round(verticilles * r.uniform(.75, 1.25) * (1 - .3 * t)))); az = r.random() * 6.28
        for i in range(nb):
            if r.random() < vide * (1.6 if t < .3 else .8): continue
            hh = h + r.normal(0, .10); c, ra = a.q(hh), a.ray(hh); an = az + i / nb * 6.28 + r.normal(0, .22); l = max(larg * profil(t) * r.normal(1, .16) * (1 + .12 * np.cos(an - manque)), .28); e0 = pente[0] + (pente[1] - pente[0]) * t ** 1.2 + r.normal(0, .09)
            n = max(6, int(l / .28)); s = np.linspace(0, 1, n); el = e0 - chute * s * min(1, l / 2.5) + releve * s ** 2.2 * min(1, l / 2.5); aa = an + np.cumsum(r.normal(0, .035, n)); D = np.stack([np.cos(aa) * np.cos(el), np.sin(el), np.sin(aa) * np.cos(el)], 1); X = c + np.array([np.cos(an), 0, np.sin(an)]) * ra * .6 + np.cumsum(D * l / n, 0) - D[0] * l / n
            re = (.008 + rayon_br * l) * (1 - s) ** .8 + .004; a.tube(X, re, 7 if l > 1.4 else 5, ao=.5 + .5 * s, rep=1); garnit(a, X, l, t, c, profil, larg, rameau, serre, pend, second, double, ao_min)
        h += (espace[0] + (espace[1] - espace[0]) * t) * r.uniform(.75, 1.25)
    for i in range(4):                                       # flèche
        c = a.q(H * .965); a.rameau(c, un([r.normal(0, .12), 1, r.normal(0, .12)]), un([np.cos(i * 1.57), 0, np.sin(i * 1.57)]), rameau * .62, axe=c - HAUT, chute=.05, ao=1, var=r.random(), larg=.7)


def garnit(a, X, l, t, c, profil, larg, rameau, serre, pend, second, double, ao_min, niv=0):
    r = a.r; n = len(X); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(X, axis=0), axis=1))]; x = l * (.20 if niv == 0 else .12) + r.random() * .1; cote = r.choice([-1, 1]); lm = max(larg * profil(t), .4)
    pt = lambda q: np.array([np.interp(q, s, X[:, k]) for k in range(3)]); dr = lambda q: un(pt(min(q + .08, s[-1])) - pt(max(q - .08, 0)))

    def pose(o, d, taille):
        rr = np.hypot(*(o - c)[[0, 2]]) / lm; ao = np.clip(ao_min + (1 - ao_min) * ss(.10, .95, rr) * (.82 + .18 * t), 0, 1) * r.uniform(.92, 1.05); H_ = un(HAUT + r.normal(0, .34, 3)); d = un(d - HAUT * pend * r.uniform(.5, 1.3)); v = r.random(); a.rameau(o, d, H_, taille, axe=c, ao=ao, var=v, chute=r.uniform(.25, .6), pli=r.uniform(.12, .34))
        if r.random() < double:
            S = un(np.cross(d, H_)); k = r.choice([-1, 1]) * r.uniform(.8, 1.25); a.rameau(o + d * taille * .10, d - HAUT * pend * .5, un(H_ * np.cos(k) + S * np.sin(k)), taille * r.uniform(.72, .92), axe=c, ao=ao * .93, var=v, chute=r.uniform(.2, .5), pli=.15, larg=.85)
    while x < s[-1] * .97:
        f = x / s[-1]; o, d = pt(x), dr(x); S = un(np.cross(d, HAUT)) * cote
        if second and niv == 0 and l > 1.7 and f < .72:      # petite branche de côté
            l2 = l * (.36 * (1 - f) + .10) * r.normal(1, .15); m = max(4, int(l2 / .2)); q = np.linspace(0, 1, m)[:, None]; d2 = un(d * r.uniform(.55, .95) + S); Y = o + d2 * q * l2 - HAUT * (q ** 2 * l2 * pend * .6) + np.cumsum(r.normal(0, .012, (m, 3)), 0); a.tube(Y, (.0035 + .006 * l2) * (1 - q[:, 0]) ** .8 + .003, 4, ao=.6 + 0 * q[:, 0], rep=1); garnit(a, Y, l2, t, c, profil, larg, rameau * .92, serre, pend, False, double * .8, ao_min, 1); x += .30 * rameau / serre * r.uniform(.8, 1.2)
        else:
            pose(o, un(d * r.uniform(.6, 1.1) + S), rameau * (.62 + .38 * (1 - f)) * r.uniform(.85, 1.12) * min(1, .55 + l * .3))
            if r.random() < .60: pose(o, un(d * 1.3 + S * r.normal(0, .5) + HAUT * .5), rameau * .62 * r.uniform(.85, 1.12))
            x += .165 * rameau / serre * r.uniform(.8, 1.2)
        cote = -cote
    pose(pt(s[-1] * .93), dr(s[-1]), rameau * r.uniform(.8, 1.0) * min(1, .55 + l * .3))


def nuages(r, centre, rayon, n, taille, bas=-.55, plat=.72, dedans=.25):
    """Masses de feuilles : des boules aplaties posées sur la forme générale de la couronne. Renvoie centres et rayons."""
    C, R = [], []; i = np.arange(n) + .5; y = 1 - (1 - bas) * i / n; a = i * 2.39996 + r.random() * 6.28; k = np.sqrt(np.maximum(1 - y * y, 0))
    for q in np.stack([np.cos(a) * k, y, np.sin(a) * k], 1):
        t = taille * r.uniform(.78, 1.25); e = 1 - .55 * t / np.mean(rayon) + r.normal(0, .07); C.append(np.asarray(centre) + un(q + r.normal(0, .13, 3)) * rayon * e); R.append([t, t * plat, t])
    for _ in range(int(n * dedans)):
        C.append(np.asarray(centre) + r.normal(0, .28, 3) * rayon); R.append([taille, taille * plat, taille])
    return np.array(C), np.array(R)


def feuillu(a, bas, amas, pas=.2, dens=60, portee=2., tue=.36, gros=2.3, bout=.0034, rameau=.5, par_noeud=1.6, pend=.2, ao_min=.42, vers_haut=.1, r_tronc=None, face=.6, fil=0., hier=.0, tord=.16, garde=.45, feuilles=True):
    """Le tronc se divise et chaque branche pousse vers les masses de feuilles (colonisation de l'espace)."""
    r = a.r; Ca, Ra = amas; cen = Ca.mean(0); ec = (np.abs(Ca - cen) + Ra).max(0); A = []
    for c, q in zip(Ca, Ra):
        m = max(int(dens * q[0] ** 2 * 6), 14); A.append(c + un(r.normal(size=(m, 3))) * r.random((m, 1)) ** (1 / 2.6) * q * .92)
    A = np.concatenate(A); X = [np.array(a.q(h)) for h in np.arange(0, bas + .01, pas)]; pere = [-1] + list(range(len(X) - 1)); vif = np.ones(len(A), bool)
    for _ in range(170):
        if not vif.any(): break
        XX = np.array(X); T = cKDTree(XX); d, i = T.query(A[vif]); ok = d < portee
        if not ok.any(): ok = d < d.min() + pas
        ii = i[ok]; S = np.zeros((len(X), 3)); np.add.at(S, ii, un(A[vif][ok] - XX[ii])); nb = 0
        for j in np.unique(ii):
            if np.linalg.norm(S[j]) < 1e-6: continue
            av = un(XX[j] - XX[pere[j]]) if pere[j] >= 0 else HAUT; g = un(un(S[j]) + av * garde + r.normal(0, tord, 3) + HAUT * vers_haut); X.append(X[j] + g * pas); pere.append(j); nb += 1
        d, _ = cKDTree(np.array(X)).query(A); vif &= d > tue
        if nb == 0 or len(X) > 9000: break
    X, pere = np.array(X), np.array(pere); n = len(X); fils = [[] for _ in range(n)]
    for i in range(1, n): fils[pere[i]].append(i)
    q = np.zeros(n); prof = np.zeros(n)
    for i in range(n - 1, -1, -1): q[i] = bout ** gros if not fils[i] else sum(q[j] for j in fils[i]); prof[i] = 0 if not fils[i] else 1 + max(prof[j] for j in fils[i])
    R = q ** (1 / gros); nb0 = int(bas / pas); rb = R[nb0]
    if r_tronc: k = np.clip((R - bout * 2) / (rb - bout * 2), 0, 1); R = R * (1 - k) + R / rb * r_tronc * k
    pile = [(0, -1)]
    while pile:
        i, p = pile.pop(); ch = [i] if p < 0 else [p, i]
        while fils[ch[-1]]:
            f = sorted(fils[ch[-1]], key=lambda j: -q[j]); pile += [(j, ch[-1]) for j in f[1:]]; ch.append(f[0])
        L = X[ch].copy(); rr = R[ch].copy(); 
        if p >= 0: rr[0] = min(rr[0] * .9, rr[1] * 1.45)
        if len(L) > 3:
            for _ in range(3): L[1:-1] = L[1:-1] * .5 + (L[:-2] + L[2:]) * .25
        if p < 0:                                            # la branche maîtresse prolonge le tronc
            y1 = bas * .55; y = L[:, 1]; k0 = int(np.argmax(y > y1)); m0 = np.concatenate([[a.q(y1 - .015)], L[k0:]]); r0 = np.concatenate([[a.ray(y1 - .015)], np.where(y[k0:] < bas, a.ray(y[k0:]) * (1 - ss(y1, bas, y[k0:])) + rr[k0:] * ss(y1, bas, y[k0:]), rr[k0:])]); t = np.arange(len(m0)); t2 = np.linspace(0, len(m0) - 1, int(len(m0) * 2.5)); m1 = np.stack([np.interp(t2, t, m0[:, c]) for c in range(3)], 1); r1 = np.interp(t2, t, r0)
            for _ in range(14): m1[1:-1] = m1[1:-1] * .5 + (m1[:-2] + m1[2:]) * .25; r1[1:-1] = r1[1:-1] * .5 + (r1[:-2] + r1[2:]) * .25
            a.dessine(m1, r1, y1); continue
        if len(L) >= 2 and rr.max() > bout * 1.02:
            if rr[0] > .05 and len(L) > 3:                   # plus de points sur les grosses branches : l'écorce a un vrai relief
                t = np.arange(len(L)); t2 = np.linspace(0, len(L) - 1, len(L) * 3); L = np.stack([np.interp(t2, t, L[:, k]) for k in range(3)], 1); rr = np.interp(t2, t, rr)
                for _ in range(2): L[1:-1] = L[1:-1] * .5 + (L[:-2] + L[2:]) * .25
            a.tube(L, rr, int(np.clip(rr[0] * 330, 4, 30)), ao=.60 + .40 * np.clip(np.linalg.norm((L - cen) / ec, axis=1), 0, 1), saillie=.016 * min(1, rr[0] / .12) if rr[0] > .05 else 0)
    a.noeuds, a.rayons, a.prof = X, R, prof
    if not feuilles: return X, R, prof
    T = cKDTree(Ca)
    for i in np.where((prof <= 3) & (np.arange(n) > nb0))[0]:
        d = un(X[i] - X[pere[i]]); m = int(par_noeud * (1.7 if prof[i] == 0 else 1.) + r.random()); _, ks = T.query(X[i], 3); ks = np.atleast_1d(ks); kk = ks[np.argmin([np.linalg.norm((X[i] - Ca[k]) / Ra[k]) for k in ks])]; loc = (X[i] - Ca[kk]) / Ra[kk]; e1 = np.linalg.norm(loc); gl = (X[i] - cen) / ec; e2 = np.linalg.norm(gl)
        ao = np.clip(ao_min + (1 - ao_min) * (.55 * ss(.15, 1., e1) * (.72 + .28 * np.clip(loc[1] + .5, 0, 1)) + .45 * ss(.25, .95, e2) * (.70 + .30 * np.clip(gl[1] + .6, 0, 1))), 0, 1.05)
        for _ in range(m):
            v = un(d * .55 + r.normal(0, .60, 3) + un(X[i] - Ca[kk]) * .65 - HAUT * pend); dehors = un(un(X[i] - Ca[kk]) * .8 + HAUT * .45 + r.normal(0, .35, 3)); h = dehors if r.random() < face else r.normal(size=3); h = un(h - v * (h @ v) + 1e-6)
            a.rameau(X[i] - v * rameau * .10, v, h, rameau * r.uniform(.78, 1.18), axe=Ca[kk] * .55 + (cen - HAUT * ec[1] * .35) * .45, ao=ao * r.uniform(.93, 1.05), var=r.random(), chute=r.uniform(.1, .7), pli=r.uniform(.0, .35))
    return X, R, prof


def boule(a, c, t, ou='fruits', teinte=1.):
    """Petite sphère (fruit)."""
    la, lo = np.meshgrid(np.linspace(0, np.pi, 7), np.linspace(0, 2 * np.pi, 10), indexing='ij'); D = np.stack([np.sin(la) * np.cos(lo), np.cos(la), np.sin(la) * np.sin(lo)], 2); P = c + D * t * np.array([1, .92, 1]); P[..., 1] -= t * .22 * np.exp(-((la / .5) ** 2)); i = np.arange(70).reshape(7, 10); F = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], 2).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], 2).reshape(-1, 3)]); T = np.tile([1., 0, 0, 1], (70, 1)); U = np.stack([lo / 6.28, la / 3.14], 2).reshape(-1, 2); C = np.tile([1, teinte, 0, 1.], (70, 1)); Q = P.reshape(-1, 3); f = F[25]
    if np.cross(Q[f[1]] - Q[f[0]], Q[f[2]] - Q[f[0]]) @ D.reshape(-1, 3)[f[0]] < 0: F = F[:, ::-1]
    a._pose(ou, Q, D.reshape(-1, 3), T, U, C, F)
