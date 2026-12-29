"""Rameaux : on modélise chaque aiguille et chaque feuille en 3D, puis on les photographie de face.
   Sortie : arbres/<nom>_couleur.png (avec opacité) et arbres/<nom>_relief.png, 4 rameaux par image."""
import ctypes, subprocess, sys
import cv2
import numpy as np
ICI = '/home/claude/depot/atelier/'
subprocess.check_call(['gcc', '-O3', '-march=native', '-ffast-math', '-shared', '-fPIC', '-o', '/tmp/trace.so', ICI + 'outils/trace.c', '-lm'])
L_ = ctypes.CDLL('/tmp/trace.so')
F = np.float32


def srgb(*c):
    return np.array([(x / 255) ** 2.2 for x in c], F)


class Tas:
    """Accumule des morceaux de maillage. Repère : x à droite, y vers le bout du rameau, z vers nous (cm)."""
    def __init__(s, g):
        s.r = np.random.default_rng(g); s.P, s.N, s.C, s.U, s.T, s.G, s.n = [], [], [], [], [], [], 0

    def ajoute(s, P, N, C, T, U=None, G=0):
        P = P.reshape(-1, 3); s.P.append(P); s.N.append(N.reshape(-1, 3)); s.C.append(C.reshape(-1, 3)); s.U.append(np.zeros((len(P), 2)) if U is None else U.reshape(-1, 2))
        T = T.reshape(-1, 3); s.T.append(T + s.n); s.G.append(np.full(len(T), G, np.uint8)); s.n += len(P)

    def tige(s, L, r0, r1, c0, c1, k=6):
        """Tube le long d'une ligne de points."""
        L = np.asarray(L, float); n = len(L); t = np.gradient(L, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
        a = np.cross(t, [0, 0, 1.]); a /= np.linalg.norm(a, axis=1, keepdims=True) + 1e-9; b = np.cross(t, a); th = np.arange(k) / k * 2 * np.pi
        N = np.cos(th)[None, :, None] * a[:, None] + np.sin(th)[None, :, None] * b[:, None]; r = np.linspace(r0, r1, n)[:, None, None]; P = L[:, None] + N * r
        C = np.linspace(0, 1, n)[:, None, None] * c1 + (1 - np.linspace(0, 1, n)[:, None, None]) * c0; C = np.broadcast_to(C, P.shape) * (.85 + .3 * s.r.random((n, k, 1)))
        i = np.arange(n * k).reshape(n, k); j = np.roll(i, -1, 1); T = np.concatenate([np.stack([i[:-1], j[:-1], j[1:]], 2).reshape(-1, 3), np.stack([i[:-1], j[1:], i[1:]], 2).reshape(-1, 3)])
        s.ajoute(P, N, C, T)

    def aiguilles(s, O, D, H, lon, lar, c0, c1, courbe=.12):
        """O origines, D directions, H vers le haut de l'aiguille ; une nervure au milieu, pointe fine."""
        n = len(O); D = D / np.linalg.norm(D, axis=1, keepdims=True); S = np.cross(D, H); S /= np.linalg.norm(S, axis=1, keepdims=True) + 1e-9; H = np.cross(S, D)
        t = np.array([0, .12, .72, 1.]); w = np.array([.55, 1, .85, .06]); lon = np.asarray(lon).reshape(-1, 1, 1); lar = np.asarray(lar).reshape(-1, 1, 1)
        ax = O[:, None] + D[:, None] * (t[None, :, None] * lon) + np.array([0, 0, -1.]) * (t[None, :, None] ** 2 * lon * courbe)
        P = np.stack([ax - S[:, None] * w[None, :, None] * lar / 2, ax + H[:, None] * lar * .18, ax + S[:, None] * w[None, :, None] * lar / 2], 2)       # n,4,3,3
        N = np.stack([H[:, None] - S[:, None] * .9, H[:, None], H[:, None] + S[:, None] * .9], 2) * np.ones((1, 4, 1, 1)); va = s.r.normal(1, .13, (n, 1, 1, 1))
        C = (c0 * (1 - t[:, None, None]) + c1 * t[:, None, None])[None] * va * np.array([.92, 1.12, .92])[None, None, :, None] * np.ones((n, 1, 1, 1))
        b = np.arange(12).reshape(4, 3); q = []
        for i in range(3):
            for j in range(2):
                q += [[b[i, j], b[i, j + 1], b[i + 1, j + 1]], [b[i, j], b[i + 1, j + 1], b[i + 1, j]]]
        s.ajoute(P, N, C, (np.arange(n)[:, None, None] * 12 + np.array(q)[None]).reshape(-1, 3))

    def feuille(s, o, d, h, lon, lar, c, genre, creux=.25, pend=.3):
        d = np.asarray(d, float) / np.linalg.norm(d); S = np.cross(d, h); S /= np.linalg.norm(S) + 1e-9; h = np.cross(S, d)
        nu, nv = 5, 7; u, v = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv)); x = (u - .5) * lar
        P = np.asarray(o) + S * x[..., None] + d * (v * lon)[..., None] + h * (np.abs(u - .5) * 2 * creux * lar * .5)[..., None] - h * (v ** 2 * lon * pend * .5)[..., None] + h * (np.sin(v * 9 + s.r.random() * 6) * (u - .5) * lar * .10)[..., None]
        gu, gv = np.gradient(P, axis=1), np.gradient(P, axis=0); N = np.cross(gu, gv); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-9
        C = np.broadcast_to(c * s.r.normal(1, .06), P.shape) * (1.06 - .22 * (1 - v)[..., None]); i = np.arange(nu * nv).reshape(nv, nu)
        T = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], 2).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], 2).reshape(-1, 3)])
        s.ajoute(P, N, C, T, np.stack([u, v], 2), genre)

    def photo(s, cote, taille, bas=2.):
        """Image carrée : « cote » cm de côté, le pied du rameau en bas au milieu."""
        n = taille * 2; k = n / cote; P = np.concatenate(s.P); Q = np.stack([P[:, 0] * k + n / 2, n - (P[:, 1] + bas) * k, P[:, 2] * k], 1).astype(F)
        N = np.concatenate(s.N) * [1, 1, 1]; T = np.ascontiguousarray(np.concatenate(s.T), np.int32); G = np.concatenate(s.G)
        z = np.full((n, n), -1e9, F); c, m, a = np.zeros((n, n, 3), F), np.zeros((n, n, 3), F), np.zeros((n, n), F)
        ar = [np.ascontiguousarray(x, F) for x in (Q, N, np.concatenate(s.C), np.concatenate(s.U))]; p = lambda x: x.ctypes.data_as(ctypes.c_void_p)
        L_.trace(n, n, len(T), p(T), *[p(x) for x in ar], p(G), p(z), p(c), p(m), p(a))
        # creux plus sombres : un brin caché derrière d'autres reçoit moins de lumière
        zz = np.where(a > 0, z / k, 0); w = cv2.GaussianBlur(a, (0, 0), n / 90) + 1e-3; mo = cv2.GaussianBlur(zz * a, (0, 0), n / 90) / w; oc = np.clip(1 + (zz - mo) * .22, .38, 1.12); dens = cv2.GaussianBlur(a, (0, 0), n / 60); oc *= 1 - .22 * dens
        c *= oc[..., None]
        return c, m, a


def etale(c, m, a):
    """Réduit de moitié et étale les couleurs autour des brins (pas de liseré noir ou clair)."""
    h = a.shape[0] // 2; r = lambda x: cv2.resize(x, (h, h), interpolation=cv2.INTER_AREA)
    A = r(a); C = r(c * a[..., None]) / np.maximum(A, 1e-4)[..., None]; M = r(m * a[..., None]) / np.maximum(A, 1e-4)[..., None]; pl = A > .02; moy, mom = C[pl].mean(0), np.array([0, 0, 1.], F)
    Ck, Mk, ok = np.where(pl[..., None], C, 0), np.where(pl[..., None], M, 0), pl.astype(F)
    for s_ in (2, 5, 14, 40):
        w = cv2.GaussianBlur(ok, (0, 0), s_); Cb, Mb = cv2.GaussianBlur(Ck, (0, 0), s_) / np.maximum(w, 1e-4)[..., None], cv2.GaussianBlur(Mk, (0, 0), s_) / np.maximum(w, 1e-4)[..., None]; n = (ok < .5) & (w > .02); Ck[n], Mk[n], ok[n] = Cb[n], Mb[n], 1
    Ck[ok < .5] = moy; Mk[ok < .5] = mom; Mk /= np.linalg.norm(Mk, axis=2, keepdims=True) + 1e-6
    return Ck, Mk, A


def planche(nom, cases, cote, taille=1024):
    n = taille * 2; C, M, A = np.zeros((n, n, 3), F), np.zeros((n, n, 3), F), np.zeros((n, n), F)
    for i, t in enumerate(cases):
        c, m, a = etale(*t.photo(cote, taille)); y, x = i // 2 * taille, i % 2 * taille; C[y:y + taille, x:x + taille], M[y:y + taille, x:x + taille], A[y:y + taille, x:x + taille] = c, m, a
        e = 3; A[y:y + e, x:x + taille] = A[y + taille - e:y + taille, x:x + taille] = 0; A[y:y + taille, x:x + e] = A[y:y + taille, x + taille - e:x + taille] = 0
    im = np.dstack([np.clip(C[..., ::-1], 0, 1) ** (1 / 2.2), np.clip(A * 1.15, 0, 1)]); cv2.imwrite(ICI + f'arbres/{nom}_couleur.png', np.uint8(im * 255 + .5))
    cv2.imwrite(ICI + f'arbres/{nom}_relief.png', np.uint8((M[..., ::-1] * .5 + .5) * 255 + .5)); print(nom, 'plein à', round(float((A > .5).mean()), 3))


# ---------------------------------------------------------------- conifères
def ligne(o, ang, lon, n, r, chute=0., tord=.06, z0=0.):
    """Une pousse : part de o, dans le plan du rameau, avec un angle par rapport à y."""
    a = ang + np.cumsum(r.normal(0, tord, n)) * .35; d = np.stack([np.sin(a), np.cos(a), np.full(n, z0)], 1) * lon / (n - 1); d[0] = 0; P = np.asarray(o) + np.cumsum(d, 0); P[:, 2] -= chute * np.linspace(0, 1, n) ** 2 * lon
    return P


def habille(t, L, pas, lon, lar, c0, c1, tour, avant=.75, jeune=0., pointe=None):
    """Aiguilles tout le long d'une pousse. tour : 1 = tout autour, 0 = à plat sur les côtés."""
    r = t.r; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]; n = max(int(s[-1] / pas), 3); q = np.sort(r.random(n)) * s[-1]
    O = np.stack([np.interp(q, s, L[:, i]) for i in range(3)], 1); g = np.gradient(L, axis=0); T = np.stack([np.interp(q, s, g[:, i]) for i in range(3)], 1); T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
    cote = np.cross(T, [0, 0, 1.]); cote /= np.linalg.norm(cote, axis=1, keepdims=True) + 1e-9; haut = np.cross(cote, T)
    ph = r.random(n) * 2 * np.pi; plat = np.where(r.random(n) < .5, 0, np.pi) + r.normal(0, .42, n); ph = np.where(r.random(n) < tour, ph, plat); R = np.cos(ph)[:, None] * cote + np.sin(ph)[:, None] * haut * np.where(np.sin(ph) < 0, .55, 1)[:, None]
    av = avant * r.normal(1, .16, n) * (1 + .9 * (q / s[-1]) ** 6); D = R + T * av[:, None]; f = (q / s[-1])[:, None]; l = lon * r.normal(1, .10, n) * (1 - .35 * (q / s[-1]) ** 5) * np.minimum(1, .55 + q / 2.5)
    k = np.clip(jeune * f ** 1.5 * 1.3, 0, 1); c = c0 * (1 - k) + (pointe if pointe is not None else c1) * k
    t.aiguilles(O, D, R * .35 + haut + r.normal(0, .25, (n, 3)), l, lar * r.normal(1, .1, n), c[:, None, None, :] * .8, c[:, None, None, :] * 1.12 + 0 * c1)


def aig_couleurs(t):
    pass


# Tas.aiguilles accepte aussi une couleur par aiguille
_a = Tas.aiguilles
def _aig(s, O, D, H, lon, lar, c0, c1, courbe=.12):
    if np.ndim(c0) == 4:
        va = s.r.normal(1, .13, (len(O), 1, 1, 1)); n0 = sum(len(p) for p in s.P); _a(s, O, D, H, lon, lar, np.ones(3), np.ones(3), courbe)
        tt = np.array([0, .12, .72, 1.])[None, :, None, None]; s.C[-1] = ((c0 * (1 - tt) + c1 * tt) * va * np.array([.90, 1.14, .90])[None, None, :, None]).reshape(-1, 3)
    else:
        _a(s, O, D, H, lon, lar, c0, c1, courbe)
Tas.aiguilles = _aig


def rameau_sapin(g, lon=86, larg=26, aig=2.1, fin=.17, vert=(56, 74, 46), jeune=(92, 110, 62), tour=.45, pas=.085, pend=.10, ecart=.74, vide=.05, aere=2.6):
    """Rameau : un axe, de longues pousses fines qui partent vers l'avant, de petites pousses dessus. Du vide entre elles."""
    t = Tas(g); r = t.r; v, j, bois, bois2 = srgb(*vert), srgb(*jeune), srgb(84, 66, 50), srgb(112, 88, 58); A = ligne((0, 0, 0), 0, lon, 24, r, pend * .5, .07); t.tige(A, .42, .10, bois, bois2); habille(t, A[9:], pas, aig, fin, v, j, tour, avant=1.1, jeune=.5, pointe=j)

    def fuseau(L, n0, l):                                    # aiguilles plus courtes vers le bout : la pousse finit en pointe
        m = len(L); c = max(m // 2, 3); habille(t, L[n0:c + 1], pas, aig * n0_, fin, v, j, tour, avant=1.05, jeune=.3, pointe=j); habille(t, L[c - 1:], pas, aig * n0_ * .80, fin, v, j, tour, avant=1.35, jeune=.8, pointe=j)
    y = 6.; cote = 1
    while y < lon - 4:
        f = y / lon; l = larg * (1 - f) ** .62 * min(1, .50 + f * 3.) * r.uniform(.62, 1.30) + 3; i = f * 23; o = A[int(i)] + (A[min(int(i) + 1, 23)] - A[int(i)]) * (i % 1)
        if r.random() > vide:
            B = ligne(o, cote * r.normal(ecart, .11) * (1 - .25 * f), l, 14, r, r.normal(pend, .15), .09, r.normal(0, .14)); t.tige(B, .20, .06, bois2, bois2 * .9 + v * .1, 5); n0_ = 1.; fuseau(B, 1, l); x = l * .22 + r.random() * 3; c2 = r.choice([-1, 1])
            while x < l * .72:
                q = x / l; m = l * r.uniform(.22, .46) * (1 - q * .7) + 1.5; h = q * 13; o2 = B[int(h)] + (B[min(int(h) + 1, 13)] - B[int(h)]) * (h % 1); d = B[min(int(h) + 1, 13)] - B[int(h)]; an = np.arctan2(d[0], d[1]); K = ligne(o2, an + c2 * r.normal(.66, .10), m, 8, r, r.normal(pend * 1.4, .15), .08, r.normal(0, .22)); t.tige(K, .11, .05, bois2, v, 4); n0_ = .85; fuseau(K, 0, m); x += r.uniform(1.5, 2.6) * aere; c2 = -c2
        y += r.uniform(1.1, 2.3) * aere * (1 - .3 * f); cote = -cote
    return t


def rameau_pin(g, lon=74, vert=(70, 88, 54), jeune=(104, 118, 68), aig=9.0, fin=.17, touffes=9):
    """Pin : des bois nus et, au bout, de grosses touffes de longues aiguilles."""
    t = Tas(g); r = t.r; v, j, bois, bois2 = srgb(*vert), srgb(*jeune), srgb(92, 70, 52), srgb(128, 98, 66); A = ligne((0, 0, 0), 0, lon, 24, r, .02, .10); t.tige(A, .75, .30, bois, bois2); bouts = [(A[10:], 26)]
    for i in range(touffes):
        f = .22 + .70 * i / touffes + r.normal(0, .02); k = int(f * 23); cote = 1 if i % 2 else -1; l = (30 * (1 - f) + 12) * r.normal(1, .12); B = ligne(A[k], cote * r.normal(.78, .12), l, 14, r, -.05, .13, r.normal(0, .22)); t.tige(B, .36, .20, bois, bois2, 5); bouts.append((B[5:], l * .62))
        if l > 18:
            K = ligne(B[6], cote * r.normal(.25, .2) + cote * -.25, l * .5, 9, r, -.05, .12, r.normal(0, .2)); t.tige(K, .24, .16, bois, bois2, 5); bouts.append((K[3:], l * .3))
    for L, l in bouts:
        habille(t, L, .032, aig, fin, v, j, .85, avant=1.25, jeune=.35, pointe=j)
    return t


def rameau_mort(g, lon=80, bois=(116, 104, 92), dens=1.):
    """Branche morte : seulement du bois, fin et cassant."""
    t = Tas(g); r = t.r; b = srgb(*bois)

    def pousse(o, an, l, e, niv, z):
        n = max(int(l / 3.2), 5); L = ligne(o, an, l, n, r, .06, .16, z); t.tige(L, e, e * .35, b * .8, b * 1.1, 6 if niv == 0 else 4)
        if niv < 3:
            x = l * .12
            while x < l * .95:
                i = min(int(x / l * (n - 1)), n - 2); d = L[i + 1] - L[i]; pousse(L[i], np.arctan2(d[0], d[1]) + r.choice([-1, 1]) * r.normal(.85, .2), max((l - x) * r.uniform(.28, .62), 3), e * .5, niv + 1, r.normal(0, .18)); x += r.uniform(.07, .17) * l / dens
    pousse((0, 0, 0), 0, lon, .55, 0, 0.)
    return t


# ---------------------------------------------------------------- feuillus
def rameau_feuillu(g, genre, lon=72, larg=26, taille=(6.5, 5.2), verts=((84, 112, 48), (112, 136, 58), (68, 94, 44)), poids=(.5, .3, .2), pend=.35, pousses=10, petiole=2., serre=1., bois=(92, 74, 56), ouvre=.80):
    """Rameau de feuilles : un axe, des pousses, une feuille à chaque noeud. Contour irrégulier, un peu de ciel entre les feuilles."""
    t = Tas(g); r = t.r; b1, b2 = srgb(*bois) * .8, srgb(*bois) * 1.2; V = [srgb(*c) for c in verts]; A = ligne((0, 0, 0), 0, lon, 22, r, .05, .13); t.tige(A, .40, .10, b1, b2); axes = [A[7:]]
    for i in range(pousses):
        f = .14 + .80 * i / pousses + r.normal(0, .02); k = int(np.clip(f, 0, .97) * 21); cote = 1 if i % 2 else -1; l = (larg * (1 - f) ** .6 + 7) * r.uniform(.65, 1.30); B = ligne(A[k], cote * r.normal(ouvre, .14), l, 12, r, .06, .16, r.normal(0, .25)); t.tige(B, .20, .06, b1, b2, 5); axes.append(B[3:])
        if l > 17:
            K = ligne(B[5], cote * r.normal(ouvre, .1) + r.choice([-1, 1]) * r.normal(.7, .15), l * r.uniform(.3, .5), 7, r, .06, .12, r.normal(0, .25)); t.tige(K, .11, .05, b1, b2, 4); axes.append(K[2:])
    for L in axes:
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]; x = r.random() * 2; cote = 1; pas = taille[0] / serre * .52
        while x <= s[-1] + .01:
            o = np.array([np.interp(x, s, L[:, i]) for i in range(3)]); i = min(np.searchsorted(s, x), len(L) - 1); d = L[i] - L[i - 1] if i else L[1] - L[0]; bout = x > s[-1] - pas; an = np.arctan2(d[0], d[1]) + (0 if bout else cote * r.normal(.80, .26)); z = r.normal(.12, .38)
            dr = np.array([np.sin(an), np.cos(an) - pend * .7, z]); dr /= np.linalg.norm(dr); e = r.uniform(.72, 1.16); p = o + dr * petiole * e; t.tige([o, o + dr * petiole * .5 * e, p], .05, .04, b2, V[0], 3)
            t.feuille(p, dr + [0, -pend * .4, 0], np.array([r.normal(0, .45), r.normal(.25, .38), 1.]), taille[0] * e, taille[1] * e, V[r.choice(len(V), p=poids)], genre, r.uniform(.05, .45), r.uniform(.1, .7)); x += r.uniform(.75, 1.3) * pas; cote = -cote
    return t


def rameau_fleurs(g, lon=72, rose=((250, 214, 224), (244, 184, 204), (252, 232, 236)), pousses=8, feuilles=.10):
    """Cerisier : des bouquets de fleurs à cinq pétales tout le long du bois."""
    t = Tas(g); r = t.r; b1, b2 = srgb(74, 52, 46), srgb(104, 74, 62); V = [srgb(*c) for c in rose]; A = ligne((0, 0, 0), 0, lon, 22, r, .03, .15); t.tige(A, .50, .14, b1, b2); axes = [A[5:]]
    for i in range(pousses):
        f = .16 + .78 * i / pousses + r.normal(0, .02); k = int(np.clip(f, 0, .97) * 21); cote = 1 if i % 2 else -1; l = (24 * (1 - f) ** .6 + 7) * r.uniform(.6, 1.3); B = ligne(A[k], cote * r.normal(.80, .16), l, 12, r, .02, .18, r.normal(0, .25)); t.tige(B, .24, .08, b1, b2, 5); axes.append(B[2:])
    for L in axes:
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]; x = r.random() * 2
        while x <= s[-1] + .01:
            o = np.array([np.interp(x, s, L[:, i]) for i in range(3)]); c = V[r.choice(3, p=[.5, .3, .2])]
            for _ in range(r.integers(3, 6)):                # un bouquet
                v = un3(r.normal(size=3) + [0, .1, .55]); q = o + v * r.uniform(1.2, 2.5); t.tige([o, (o + q) / 2 + [0, .1, 0], q], .05, .05, srgb(120, 130, 70), srgb(150, 110, 90), 3); a_ = un3(np.cross(v, [.3, 1, .2])); b_ = np.cross(v, a_); ph = r.random() * 6.28; T_ = r.uniform(1.25, 1.65)
                for m in range(5):
                    w = ph + m * 1.2566; d = a_ * np.cos(w) + b_ * np.sin(w); t.feuille(q, d + v * r.uniform(.15, .5), v, T_, T_ * .98, c * r.uniform(.94, 1.04), 5, .25, -.2)
                t.aiguilles(np.repeat(q[None], 7, 0), v + r.normal(0, .45, (7, 3)), np.tile(a_, (7, 1)), np.full(7, .75), .09, srgb(214, 120, 140), srgb(240, 214, 120), 0)
            if r.random() < feuilles * 3:
                d = un3(np.array([r.normal(), r.normal(.6, .5), .4])); t.feuille(o + d, d, np.array([r.normal(0, .4), .2, 1.]), 3.6, 1.9, srgb(*((132, 128, 62) if r.random() < .5 else (150, 104, 66))), 1, .4, .3)
            x += r.uniform(1.7, 3.2)
    return t


def un3(v):
    v = np.asarray(v, float); return v / (np.linalg.norm(v) + 1e-9)


def rameau_saule(g, lon=86, verts=((120, 146, 64), (146, 168, 82), (98, 126, 56))):
    """Saule : de longs fils qui pendent, avec des feuilles fines."""
    t = Tas(g); r = t.r; V = [srgb(*c) for c in verts]; b = srgb(150, 140, 74)
    for i in range(r.integers(4, 6)):
        x0 = r.normal(0, 1.5); L = ligne((x0, 0, r.normal(0, 1)), r.normal(0, .10), lon * r.uniform(.62, 1.0), 26, r, 0, .07); t.tige(L, .16, .05, b * .8, b, 4); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))]; x = 2 + r.random() * 2; cote = 1
        while x < s[-1]:
            o = np.array([np.interp(x, s, L[:, k]) for k in range(3)]); k = min(np.searchsorted(s, x), 25); d = L[k] - L[k - 1]; an = np.arctan2(d[0], d[1]) + cote * r.normal(.50, .16); e = r.uniform(.75, 1.15); t.feuille(o, np.array([np.sin(an), np.cos(an), r.normal(.1, .3)]), np.array([r.normal(0, .5), r.normal(0, .3), 1.]), 6.4 * e, 1.05 * e, V[r.choice(3, p=[.5, .3, .2])], 4, .3, r.uniform(0, .4)); x += r.uniform(.9, 1.7); cote = -cote
    return t


VERTS = dict(chene=((92, 122, 46), (120, 146, 56), (74, 104, 42)), erable=((104, 142, 50), (134, 168, 62), (84, 120, 46)), bouleau=((122, 152, 56), (152, 176, 72), (100, 132, 50)), pommier=((100, 134, 56), (128, 156, 70), (82, 114, 50)), vieux=((106, 138, 52), (138, 162, 62), (86, 118, 46)), dore=((226, 158, 40), (236, 120, 36), (240, 190, 62)), hetre=((112, 150, 54), (140, 172, 66), (92, 128, 48)))
if __name__ == '__main__':
    q = sys.argv[1:] or ['chene', 'erable', 'bouleau', 'pommier', 'vieux', 'dore', 'cerisier', 'saule', 'mort']
    f = lambda nom, n, cote, **k: planche(nom, [rameau_feuillu(n + i, verts=VERTS[nom], **k) for i in range(4)], cote)
    if 'chene' in q: f('chene', 41, 84, genre=2, taille=(9.0, 7.0), pend=.25, petiole=.8, serre=1.05)
    if 'erable' in q: f('erable', 51, 88, genre=3, taille=(8.6, 9.6), pend=.5, petiole=3.6, serre=.95)
    if 'dore' in q: f('dore', 71, 88, genre=3, taille=(8.6, 9.6), pend=.5, petiole=3.6, serre=.95, poids=(.45, .25, .30))
    if 'bouleau' in q: f('bouleau', 31, 82, genre=1, taille=(5.4, 4.6), pend=.75, serre=.95, larg=22, pousses=11)
    if 'pommier' in q: f('pommier', 81, 82, genre=1, taille=(7.2, 4.6), pend=.25, serre=1.05)
    if 'vieux' in q: f('vieux', 91, 82, genre=1, taille=(6.0, 3.8), pend=.2, serre=1.1, larg=24, pousses=12)
    if 'cerisier' in q: planche('cerisier', [rameau_fleurs(101 + i) for i in range(4)], 80)
    if 'saule' in q: planche('saule', [rameau_saule(111 + i) for i in range(4)], 90)
    if 'mort' in q: planche('mort', [rameau_mort(61), rameau_mort(62, dens=1.3), rameau_mort(63, lon=70), rameau_mort(64, dens=.8)], 88)
