"""Petites plantes pour les rochers : fougères, fleurs, herbes. Images faites une fois, puis posées sur la mousse et au pied."""
import os
import numpy as np
from arbre import un, HAUT
ICI = '/home/claude/depot/atelier/'


def images():
    from rameaux import Tas, ligne, srgb, un3
    import rameaux; ecrit = lambda nom, cases, cote: rameaux.planche('../rochers/' + nom, cases, cote, 512)

    def fougere(g, lon=84):
        t = Tas(g); r = t.r; V = [srgb(74, 118, 38), srgb(98, 142, 48), srgb(60, 100, 34)]; A = ligne((0, 0, 0), 0, lon, 30, r, .05, .03); t.tige(A, .45, .08, srgb(110, 92, 50), srgb(110, 140, 56)); y = 9.
        while y < lon - 1:
            f = y / lon; l = 25 * np.sin(np.pi * min(1, .16 + f * .86)) ** .8 * (1 - f) ** .25 + 1.2; i = min(int(f * 29), 28); o = A[i]
            for c in (-1, 1):
                B = ligne(o, c * (1.22 - .45 * f) + r.normal(0, .04), l * r.uniform(.92, 1.06), 10, r, .12, .05, r.normal(0, .06)); t.tige(B, .10, .04, V[0], V[1], 3); x = .8; k = 1; cl_ = V[r.integers(3)]
                while x < l * .97:
                    h = x / l; q = B[min(int(h * 9), 8)]; d = B[min(int(h * 9), 8) + 1] - q; an = np.arctan2(d[0], d[1]) + k * 1.05; m = (2.9 * (1 - h) ** .6 + .7) * (.55 + .6 * (1 - f)); q = q + d * ((h * 9) % 1); t.feuille(q, [np.sin(an), np.cos(an), .05], [r.normal(0, .15), r.normal(0, .15), 1], m, m * .46, cl_ * r.uniform(.92, 1.1), 4, .2, .1); x += .62 if k < 0 else .30; k = -k
            y += 2.5 - 1.1 * f
        return t

    def herbe(g, n=34, cote=80):
        t = Tas(g); r = t.r; V = [srgb(96, 138, 44), srgb(126, 160, 58), srgb(76, 118, 38), srgb(160, 164, 84)]
        for i in range(n):
            a = r.normal(0, .30); L = cote * r.uniform(.45, .92); o = np.array([r.normal(0, 3.2), 0, r.normal(0, 2)]); m = 12; s = np.linspace(0, 1, m); an = a + np.sign(a) * r.uniform(0, .75) * s ** 2; d = np.stack([np.sin(an), np.cos(an), r.normal(0, .1) + 0 * s], 1) * L / m; P = o + np.cumsum(d, 0); w = r.uniform(.55, .95) * (1 - s) ** .55 + .04; S = np.stack([np.cos(an), -np.sin(an), 0 * s], 1); Q = np.stack([P - S * w[:, None] / 2, P + [0, 0, .12], P + S * w[:, None] / 2], 1); N = np.stack([S * -.6 + [0, 0, 1], S * 0 + [0, 0, 1.], S * .6 + [0, 0, 1]], 1); C = V[r.choice(4, p=[.4, .3, .22, .08])] * (.55 + .65 * s)[:, None, None] * np.ones((m, 3, 1)); b = np.arange(m * 3).reshape(m, 3); T = np.concatenate([np.stack([b[:-1, :-1], b[:-1, 1:], b[1:, 1:]], 2).reshape(-1, 3), np.stack([b[:-1, :-1], b[1:, 1:], b[1:, :-1]], 2).reshape(-1, 3)]); t.ajoute(Q, N, C, T)
        return t

    def fleurs(g, petale, coeur, np_, tp, larg, n=11, cote=46):
        t = herbe(g, 9, 30); r = t.r; vert = srgb(92, 132, 46)
        for i in range(n):
            a = r.normal(0, .34); L = cote * r.uniform(.42, .88); P = ligne((r.normal(0, 2.4), 0, r.normal(0, 1.5)), a, L, 12, r, 0, .07); t.tige(P, .16, .10, vert * .8, vert, 4); q = P[-1] + [0, 0, 1.2]; v = un3(np.array([r.normal(0, .35), r.normal(.25, .3), 1.])); a_ = un3(np.cross(v, [.3, 1, .2])); b_ = np.cross(v, a_); e = r.uniform(.8, 1.2)
            for m in range(np_):
                w = m / np_ * 6.283 + r.normal(0, .06); d = a_ * np.cos(w) + b_ * np.sin(w); t.feuille(q + d * tp * .16, d + v * .12, v, tp * e, larg * e, petale * r.uniform(.9, 1.05), 5, .1, .15)
            for m in range(26):
                w = r.random() * 6.28; ra = tp * .30 * np.sqrt(r.random()); t.aiguilles((q + (a_ * np.cos(w) + b_ * np.sin(w)) * ra)[None], v[None], a_[None], np.array([.7]), .42, coeur * .8, coeur * 1.1, 0)
            for m in range(2):
                k = r.integers(1, 6); s_ = r.choice([-1, 1]); t.feuille(P[k], [s_ * .8, .7, .2], [0, 0, 1.], r.uniform(3.5, 6), 1.5, vert * r.uniform(.9, 1.15), 1, .3, .4)
        return t
    ecrit('fougere', [fougere(i) for i in range(4)], 88); ecrit('herbes', [herbe(10 + i) for i in range(4)], 84)
    ecrit('fleurs', [fleurs(21, srgb(222, 220, 212), srgb(240, 186, 40), 15, 2.6, .95), fleurs(22, srgb(236, 180, 30), srgb(214, 150, 26), 6, 1.9, 1.6, 14), fleurs(23, srgb(122, 80, 196), srgb(246, 214, 90), 5, 2.1, 1.7, 13), fleurs(24, srgb(226, 96, 142), srgb(250, 226, 130), 6, 2.2, 1.7, 12)], 46)


def touffe(a, r, o, quoi, t, var):
    """Une plante : quelques cartes en éventail autour de o."""
    v0 = r.random() * 6.28; n = {'fougere': r.integers(6, 10), 'herbes': 3, 'fleurs': 3}[quoi]; case = r.integers(4)
    for i in range(n):
        an = v0 + i / n * (6.283 if quoi == 'fougere' else np.pi) + r.normal(0, .18); d = np.array([np.cos(an), 0, np.sin(an)])
        if quoi == 'fougere': a.rameau(o, un(d * .62 + HAUT * r.uniform(.8, 1.5)), un(HAUT * .8 - d * .6), t * r.uniform(.65, 1.1), axe=o - HAUT * t * .6, ao=.95, var=var, ou=quoi, chute=r.uniform(.55, .95), pli=.12, larg=.78, nl=4)
        else: a.rameau(o + d * t * .04, un(HAUT + d * r.normal(0, .12)), d, t * r.uniform(.85, 1.1), axe=o - HAUT * t * .8, ao=1., var=var, ou=quoi, chute=r.uniform(-.15, .25), pli=0, larg=1., nl=2, case=case if quoi == 'fleurs' else None)


PLAN = dict(moussu=(3, 0, 5, 2, 9), bloc=(0, 0, 0, 1, 8), dalles=(2, 1, 4, 1, 7), dressee=(0, 0, 0, 2, 8), galets=(0, 0, 0, 0, 14), fleuri=(5, 13, 12, 2, 9), arche=(3, 4, 9, 3, 12), piton=(5, 3, 8, 3, 12))     # sur le rocher : fougères, fleurs, herbes ; au pied : fougères, herbes et fleurs


def plante(o):
    if not os.path.exists(ICI + 'rochers/fleurs_couleur.png'): images()
    a, r = o.A, np.random.default_rng(int(o.d['graine'])); a.r = r; a.m.update(fougere=[], fleurs=[], herbes=[]); Q, N, F = o.Q, o.N, o.F; c = Q[F].mean(1); n = un(N[F].mean(1)); A = np.linalg.norm(np.cross(Q[F[:, 1]] - Q[F[:, 0]], Q[F[:, 2]] - Q[F[:, 0]]), axis=1); fo, fl, he, pf, ph = PLAN[o.nom]; haut = (n[:, 1] > .80) & (c[:, 1] > .22); g = 1.35 if o.nom in ('arche', 'piton') else 1.
    if haut.any():
        p = A * haut; p = p / p.sum(); pris = []
        for quoi, nb, t in (('fougere', fo, .40), ('fleurs', fl, .24), ('herbes', he, .26)):
            for _ in range(nb * 12):
                k = r.choice(len(c), p=p)
                if all(np.linalg.norm(c[k] - q) > .15 for q in pris):
                    pris.append(c[k]); touffe(a, r, c[k] - n[k] * .015, quoi, t * g * r.uniform(.7, 1.15), r.random()); nb -= 1
                if nb <= 0: break
    bas = np.where((Q[:, 1] > -.03) & (Q[:, 1] < .07))[0]
    for quoi, nb, t in (('fougere', pf, .52), ('herbes', ph, .32), ('fleurs', ph // 3, .27)):
        for _ in range(nb):
            k = r.choice(bas); d = N[k] * [1, 0, 1]; touffe(a, r, np.array([Q[k, 0], -.01, Q[k, 2]]) + un(d) * r.uniform(.02, .10), quoi, t * r.uniform(.7, 1.15), r.random())
    a.m = {k: v for k, v in a.m.items() if v}


if __name__ == '__main__': images()
