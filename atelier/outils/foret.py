"""Les arbres proposés (tous à feuilles, 4 à 9 m). python3 foret.py [noms]"""
import sys
import numpy as np
from arbre import Arbre, feuillu, nuages, boule, un, ss, HAUT


def chene(g=5):                                               # 1. grand chêne rond
    a = Arbre(g, 'chene', .95); a.tronc(8.4, .34, .30, .010, .035, racines=9, saillie=.034, lon_rac=1.35, haut_rac=.46, gros_rac=.36); r = a.r
    feuillu(a, 1.9, nuages(r, [0, 5.2, 0], np.array([3.5, 2.7, 3.4]), 24, 1.12, bas=-.42), pas=.21, dens=44, tue=.38, rameau=.62, par_noeud=2.1, r_tronc=.27, vers_haut=.05); a.ecrit('chene'); a.ecrit_jeu('chene')


def erable(g=11):                                             # 2. érable : tronc droit, couronne ovale et dense
    a = Arbre(g, 'erable', .9); a.tronc(9, .235, .45, .008, .02, racines=8, saillie=.018, lon_rac=.95, haut_rac=.32, gros_rac=.36); r = a.r
    feuillu(a, 2.4, nuages(r, [0, 5.9, 0], np.array([2.35, 3.0, 2.35]), 26, .92, bas=-.80), pas=.19, dens=46, tue=.36, rameau=.56, par_noeud=1.9, r_tronc=.195, vers_haut=.25); a.ecrit('erable'); a.ecrit_jeu('erable')


def bouleaux(g=4):                                            # 3. trois bouleaux ensemble
    tout = None
    for i, (x, z, H, R, p) in enumerate([(0, 0, 8.8, .10, .025), (.50, .25, 7.6, .080, .13), (-.30, .46, 6.8, .066, .15)]):
        a = Arbre(g * 10 + i, 'bouleau', .55); a.tronc(H, R, .75, .010, p, racines=5, saillie=.004, lon_rac=.30, haut_rac=.10, gros_rac=.36); r = a.r; b = H * .30; C, Q = [], []
        for h in np.linspace(H * .42, H * .95, 18 - i * 2):
            t = (h / H - .42) / .55; e = (1.15 * np.sin(np.pi * min(1, .28 + t * .72)) + .12) * H / 8.8; an = r.random() * 6.28; C.append(a.q(h) + np.array([np.cos(an) * e * .75, 0, np.sin(an) * e * .75])); Q.append([.58, .54, .58])
        feuillu(a, b, (np.array(C), np.array(Q)), pas=.16, dens=70, tue=.30, bout=.0026, rameau=.42, pend=.75, r_tronc=float(a.ray(b)), vers_haut=.75, par_noeud=1.9, ao_min=.5); a.moignons(.9, H * .28, 4, .25, .006, .3)
        a.ecrit_jeu(f'bouleau_{i + 1}')                          # dans le jeu : trois arbres, qu'on abat un par un
        for m in a.m.values():
            for k in m: k[0][:] += [x, 0, z]
        if tout is None: tout = a
        else:
            for ou in a.m: tout.m[ou] += a.m[ou]
    tout.ecrit('bouleau')


def saule(g=6):                                               # 4. saule pleureur
    a = Arbre(g, 'saule', .85); a.tronc(6.8, .30, .35, .020, .09, racines=8, saillie=.022, lon_rac=1.1, haut_rac=.40, gros_rac=.36); r = a.r; Ca, Ra = nuages(r, [0, 5.0, 0], np.array([2.5, 1.35, 2.5]), 17, .85, bas=-.05)
    X, R, prof = feuillu(a, 1.9, (Ca, Ra), pas=.18, dens=34, tue=.38, r_tronc=.24, vers_haut=.35, feuilles=False); cen = np.array([0, 4.2, 0])
    for i in np.where(prof <= 7)[0]:
        if X[i][1] < 2.6: continue
        rr = np.hypot(X[i][0], X[i][2]) / 2.9
        for _ in range(int((2.3 if prof[i] <= 2 else .95) + r.random())):
            o = X[i] + r.normal(0, .08, 3); de = un(np.array([o[0], 0, o[2]]) + r.normal(0, .5, 3)); L = min(r.uniform(1.5, 3.1) * (.62 + .5 * rr), o[1] - r.uniform(.35, 1.3)); m = 7; t = np.linspace(0, 1, m); dec = .34 * (1 - np.exp(-t * 5)) * r.uniform(.5, 1.5); P = o + de * dec[:, None] * np.array([1, 0, 1]) + HAUT * (.16 * np.sin(np.minimum(t * 4.5, np.pi)) - t * L)[:, None]; P[:, [0, 2]] += (np.sin(t * 5 + r.random() * 6) * .035 * t)[:, None]
            voile(a, P, un(de + r.normal(0, .7, 3) * [1, 0, 1]), .62 * r.uniform(.8, 1.2), cen, np.clip(.42 + .62 * rr, 0, 1.03) * r.uniform(.92, 1.05), r.random())
    for i in np.where(prof <= 1)[0]:                      # le dessus : des fils couchés qui retombent tout de suite
        for _ in range(2):
            o = X[i] + r.normal(0, .06, 3); de = un(np.array([o[0], 0, o[2]]) + r.normal(0, .9, 3) * [1, 0, 1]); L = r.uniform(.7, 1.5); t = np.linspace(0, 1, 7); P = o - de * .12 + de * (.42 * (1 - np.exp(-t * 3.2)))[:, None] + HAUT * (.07 * np.sin(np.minimum(t * 6, np.pi)) - t ** 1.5 * L)[:, None]; voile(a, P, un(de + r.normal(0, .9, 3) * [1, 0, 1]), .60, cen, r.uniform(.92, 1.04), r.random())
    a.ecrit('saule'); a.ecrit_jeu('saule')


def voile(a, P, vers, larg, cen, ao, var):
    """Une bande de fils de saule qui pend le long de P."""
    r = a.r; m = len(P); S = un(np.cross(HAUT, vers)); c = r.integers(4); cu, cv = (c % 2) * .5, (c // 2) * .5; x = np.array([-.5, .5]); t = np.linspace(0, 1, m); Q = P[:, None] + S * (x[None, :, None] * larg); de = Q - cen; de[..., 1] *= .25; N = un(un(de) * .9 + HAUT * .45); U = np.stack([np.broadcast_to(cu + (x + .5) * .5, (m, 2)), np.broadcast_to((cv + (1 - t) * .5)[:, None], (m, 2))], 2); T = un(S - N * (N @ S)[..., None]); C = np.stack([np.full((m, 2), ao) * (.72 + .28 * np.minimum(1, t * 2.2 + .2))[:, None], np.full((m, 2), var), np.broadcast_to(t[:, None], (m, 2)), np.ones((m, 2))], 2); i = np.arange(m * 2).reshape(m, 2); F = np.concatenate([np.stack([i[:-1, 0], i[:-1, 1], i[1:, 1]], 1), np.stack([i[:-1, 0], i[1:, 1], i[1:, 0]], 1)]); a._pose('feuilles', Q.reshape(-1, 3), N.reshape(-1, 3), np.concatenate([T, np.ones((m, 2, 1))], 2).reshape(-1, 4), U.reshape(-1, 2), C.reshape(-1, 4), F, 2)


def cerisier(g=8):                                            # 5. cerisier en fleurs
    a = Arbre(g, 'cerisier', .7); a.tronc(5.6, .185, .35, .030, .10, racines=7, saillie=.010, lon_rac=.75, haut_rac=.24, gros_rac=.36); r = a.r
    feuillu(a, 1.25, nuages(r, [.1, 3.75, 0], np.array([2.65, 1.65, 2.5]), 19, .78, bas=-.25, plat=.62), pas=.16, dens=54, tue=.31, bout=.0030, rameau=.50, r_tronc=.155, vers_haut=.10, tord=.24, ao_min=.60, pend=.0, par_noeud=2.5); a.ecrit('cerisier'); a.ecrit_jeu('cerisier')


def pommier(g=9):                                             # 6. pommier avec ses fruits
    a = Arbre(g, 'pommier', .6); a.tronc(4.3, .150, .35, .030, .08, racines=7, saillie=.010, lon_rac=.55, haut_rac=.18, gros_rac=.36); r = a.r
    X, R, prof = feuillu(a, 1.05, nuages(r, [0, 2.95, 0], np.array([1.85, 1.35, 1.8]), 17, .66, bas=-.45), pas=.14, dens=56, tue=.27, bout=.0028, rameau=.40, r_tronc=.125, vers_haut=.05, tord=.22, par_noeud=1.9); cen = np.array([0, 2.8, 0]); c = [i for i in np.where((prof <= 4) & (X[:, 1] > 1.5))[0] if np.linalg.norm((X[i] - cen) / [1.9, 1.4, 1.85]) > .74]; pris = []
    for i in r.permutation(c):
        d = un(X[i] - cen); p = X[i] + d * .13 - HAUT * r.uniform(.04, .12)
        if all(np.linalg.norm(p - q) > .24 for q in pris):
            pris.append(p); boule(a, p, r.uniform(.033, .042), teinte=r.random()); a.tube(np.array([X[i], (X[i] + p) / 2 + HAUT * .03, p + HAUT * .03]), np.array([.003, .003, .003]), 4, rep=1)
            if r.random() < .35: q = p + r.normal(0, .06, 3); boule(a, q, r.uniform(.032, .040), teinte=r.random())
        if len(pris) > 74: break
    a.ecrit('pommier'); a.ecrit_jeu('pommier')


def vieux(g=13):                                              # 7. vieil arbre noueux : gros tronc tordu, grosses racines, couronne en parasol
    a = Arbre(g, 'chene', .95); H = 7.2; a.tronc(H, .44, .25, .040, .13, racines=10, saillie=.045, lon_rac=1.9, haut_rac=.62, gros_rac=.38); r = a.r; c = a.q(4.9)
    feuillu(a, 1.75, nuages(r, c + [0, .1, 0], np.array([3.9, 1.55, 3.7]), 20, 1.05, bas=-.10, plat=.55, dedans=.15), pas=.18, dens=52, tue=.34, gros=2.1, rameau=.52, par_noeud=2.2, r_tronc=.37, vers_haut=.0, tord=.34, garde=.65); a.ecrit('vieux'); a.ecrit_jeu('vieux')


def dore(g=17):                                               # 8. érable doré
    a = Arbre(g, 'erable', .85); a.tronc(7.4, .215, .40, .016, .05, racines=8, saillie=.017, lon_rac=.95, haut_rac=.32, gros_rac=.36); r = a.r
    feuillu(a, 1.7, nuages(r, [0, 4.6, 0], np.array([2.6, 2.45, 2.5]), 22, .92, bas=-.55), pas=.19, dens=40, tue=.37, rameau=.54, r_tronc=.18, vers_haut=.12, ao_min=.52, par_noeud=1.9); a.ecrit('dore'); a.ecrit_jeu('dore')


F = dict(chene=chene, erable=erable, bouleau=bouleaux, saule=saule, cerisier=cerisier, pommier=pommier, vieux=vieux, dore=dore)
if __name__ == '__main__':
    for n in sys.argv[1:] or F: F[n]()
