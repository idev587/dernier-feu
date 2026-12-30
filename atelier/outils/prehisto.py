"""Les plantes et les arbres préhistoriques, dans le style de ARK : séquoias, grands arbres à lianes, fougères arborescentes, cycas, bananiers.
   python3 prehisto.py images [noms]   feuillages et écorces
   python3 prehisto.py [noms]          modèles
   Ensuite : vers_jeu_prehisto.py, gdl /jeu --import, gdl /jeu -s res://outils/assemble.gd -- prehisto"""
import os
import subprocess
import sys

import cv2
import numpy as np

from arbre import Arbre, feuillu, conifere, nuages, un, ss, HAUT, ICI

A = ICI + 'arbres/'
R = '/home/claude/zuujis-cc0/'


# ================================================================ images des feuillages
def images(q):
    from rameaux import Tas, ligne, srgb, un3, planche, rameau_feuillu, rameau_sapin

    def bande(t, P, a, w, cl, z=.35):
        """Une feuille longue et étroite le long des points P. a : angle à chaque point, w : largeur, cl : couleurs."""
        m = len(P)
        S = np.stack([np.cos(a), -np.sin(a), 0 * a], 1)
        Q = np.stack([P - S * w[:, None] / 2, P + [0, 0, z], P + S * w[:, None] / 2], 1)
        N = np.stack([S * -.8 + [0, 0, 1], S * 0 + [0, 0, 1.], S * .8 + [0, 0, 1]], 1)
        C = np.asarray(cl).reshape(-1, 1, 3) * np.array([.84, 1.18, .94])[None, :, None] * np.ones((m, 3, 1))
        i = np.arange(m * 3).reshape(m, 3)
        T = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], 2).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], 2).reshape(-1, 3)])
        t.ajoute(Q, N / np.linalg.norm(N, axis=2, keepdims=True), C, T)

    def fronde_cycas(g, sec=0.):
        """Cycas : une nervure raide et, de chaque côté, des folioles droites et serrées comme un peigne."""
        t = Tas(g); r = t.r; lon = 92
        V = [srgb(*c) for c in (((70, 104, 42), (92, 126, 52), (54, 84, 36)) if not sec else ((160, 124, 70), (134, 100, 58), (182, 148, 92)))]
        L = ligne((0, 0, 0), 0, lon, 40, r, 0, .012); t.tige(L, .95, .16, srgb(120, 120, 60) * .8, srgb(150, 150, 74)); n = 74
        for i in range(n):
            f = .10 + .90 * i / (n - 1); k = min(int(f * 39), 38); o = L[k] + (L[k + 1] - L[k]) * ((f * 39) % 1 if k < 38 else 0)
            l = 21 * (np.sin(np.pi * min(1, .16 + (f - .10) * .86)) ** .60) * (1 - .35 * max(0, f - .75) / .25) + 2
            for c in (-1, 1):
                an = c * (1.22 - .62 * f + r.normal(0, .035)); m = 7; s = np.linspace(0, 1, m); a = an + c * .06 * s; e = l * r.uniform(.93, 1.05)
                d = np.stack([np.sin(a), np.cos(a), .10 - .30 * s], 1) * e / m; P = o + np.r_[np.zeros((1, 3)), np.cumsum(d, 0)[:-1]]
                bande(t, P, a, 1.18 * np.clip((1 - s) * 5, 0, 1) ** .7 * (1 - .35 * s) + .05, V[r.choice(3, p=[.5, .28, .22])] * r.uniform(.88, 1.12) * (1 + .12 * s)[:, None])
        return t

    def fronde_fougere(g):
        """Fougère arborescente : une grande fronde en triangle, chaque branche porte elle-même des dizaines de petites folioles."""
        t = Tas(g); r = t.r; lon = 94; V = [srgb(76, 110, 40), srgb(100, 130, 50), srgb(56, 86, 32)]; L = ligne((0, 0, 0), 0, lon, 40, r, 0, .02); t.tige(L, .80, .12, srgb(96, 78, 44), srgb(124, 140, 62)); n = 30
        for i in range(n):
            f = .14 + .86 * i / (n - 1); k = min(int(f * 39), 38); o = L[k]; l = 40 * (np.sin(np.pi * min(1, .26 + (f - .14) * .78)) ** .85) * (1 - max(0, f - .42) / .60) ** .72 + 1.2
            for c in (-1, 1):
                an = c * (1.28 - .62 * f + r.normal(0, .05)); B = ligne(o, an, l * r.uniform(.92, 1.06), 14, r, .10, .05, r.normal(0, .10)); t.tige(B, .16, .04, V[2], V[1], 4); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(B, axis=0), axis=1))]; x = 1.0; col = V[r.choice(3, p=[.5, .3, .2])] * r.uniform(.88, 1.12)
                while x < s[-1]:
                    q = x / s[-1]; p = np.array([np.interp(x, s, B[:, j]) for j in range(3)]); j = min(np.searchsorted(s, x), 13); d = B[j] - B[j - 1]; ad = np.arctan2(d[0], d[1]); lf = (4.6 * (1 - q) ** .55 + .9) * min(1, .5 + l / 34)
                    for c2 in (-1, 1): a = ad + c2 * r.normal(1.12, .06); dr = np.array([np.sin(a), np.cos(a), r.normal(.02, .10)]); t.feuille(p, dr, np.array([0, 0, 1.]), lf, 1.65, col * r.uniform(.92, 1.10) * (1 + .15 * q), 1, .35, .25)
                    x += 1.55
        return t

    def feuille_banane(g, use=0.):
        """Une très grande feuille : nervure claire, veines de côté, bords un peu déchirés par le vent."""
        t = Tas(g); r = t.r; lon = 96; nv, nu = 60, 9; v = np.linspace(0, 1, nv); L = ligne((0, 0, 0), 0, lon, nv, r, 0, .02); V = srgb(92, 126, 48) if use < .5 else srgb(128, 132, 56); t.tige(L, 1.25, .25, srgb(168, 178, 98), srgb(190, 200, 120), 8)
        larg = 17.5 * np.sin(np.pi * np.clip(.06 + v * .92, 0, 1)) ** .52 * ss(.02, .16, v); d = np.gradient(L, axis=0); an = np.arctan2(d[:, 0], d[:, 1]); S = np.stack([np.cos(an), -np.sin(an), 0 * an], 1)
        for c in (-1, 1):
            coupes = np.sort(r.integers(8, nv - 6, 4)); deb = 0
            for fin in [*coupes, nv - 1]:                     # chaque morceau entre deux déchirures a son propre pli
                if fin - deb < 2: continue
                k = np.arange(deb, fin + 1); u = np.linspace(0, 1, nu); pli = r.normal(0, .10); w = larg[k] * (1 - .035 * np.cos((k - deb) / (fin - deb) * 2 * np.pi)); x = u[None] * w[:, None]
                P = L[k][:, None] + S[k][:, None] * c * x[..., None] + np.array([0, 1., 0]) * (x * .30)[..., None] + np.array([0, 0, 1.]) * (1.1 * np.sin(u * np.pi)[None] * (1 + .5 * pli) - x * (.10 + pli))[..., None]
                gu, gv = np.gradient(P, axis=1), np.gradient(P, axis=0); N = np.cross(gu, gv); N /= np.linalg.norm(N, axis=2, keepdims=True) + 1e-9; N *= np.sign(N[..., 2:3] + 1e-9); veine = .5 + .5 * np.sin((k[:, None] - x * .12) * 2.9); N = N + np.array([0, .30, 0]) * (veine - .5)[..., None]; N /= np.linalg.norm(N, axis=2, keepdims=True)
                C = V * (.86 + .22 * veine[..., None]) * (1.10 - .22 * u[None, :, None]) * (.92 + .16 * r.random()); C = np.where((u[None, :, None] > .93) & (r.random((len(k), 1, 1)) < .35 + use * .5), srgb(132, 98, 52), C); i = np.arange(len(k) * nu).reshape(len(k), nu)
                T = np.concatenate([np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:]], 2).reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, 1:], i[1:, :-1]], 2).reshape(-1, 3)]); t.ajoute(P, N, C, T); deb = fin
        return t

    def liane(g):
        """Des lianes qui pendent : l'attache est en bas de l'image, le bout qui pend en haut."""
        t = Tas(g); r = t.r; V = [srgb(76, 104, 40), srgb(100, 124, 50), srgb(58, 82, 34), srgb(122, 116, 58)]
        for i in range(8):
            l = 98 * r.uniform(.45, .97); B = ligne((r.normal(0, 9), 0, r.normal(0, 2)), r.normal(0, .035), l, 34, r, 0, .05); t.tige(B, .34, .12, srgb(84, 70, 48), srgb(96, 104, 52), 5); s = np.linspace(0, l, 34); x = r.random() * 4
            while x < l:
                p = np.array([np.interp(x, s, B[:, j]) for j in range(3)]); c = r.choice([-1, 1]); e = r.uniform(2.8, 5.2) * (1 - .35 * x / l); a = c * r.uniform(.5, 1.5); d = np.array([np.sin(a), np.cos(a) * .4 + .7, r.normal(.2, .3)]); t.feuille(p, d, np.array([r.normal(0, .4), r.normal(0, .3), 1.]), e, e * .62, V[r.choice(4, p=[.4, .3, .2, .1])], 1, .2, .4); x += r.uniform(.8, 2.4)
        return t
    fait = {
        'cycas': lambda: planche('cycas', [fronde_cycas(301), fronde_cycas(302), fronde_cycas(303), fronde_cycas(304, 1.)], 98),
        'fronde': lambda: planche('fronde', [fronde_fougere(311 + i) for i in range(4)], 98),
        'banane': lambda: planche('banane', [feuille_banane(321), feuille_banane(322), feuille_banane(323, .4), feuille_banane(324, 1.)], 100),
        'liane': lambda: planche('liane', [liane(331 + i) for i in range(4)], 102),
        'sequoia': lambda: planche('sequoia', [rameau_sapin(341 + i, lon=84, larg=34, aig=3.0, fin=.36, vert=(66, 88, 42), jeune=(104, 126, 56), tour=.10, pas=.120, pend=.16, ecart=.86, aere=2.3) for i in range(4)], 92),
        'jungle': lambda: planche('jungle', [rameau_feuillu(351 + i, 1, lon=68, larg=37, taille=(6.4, 3.4), pend=.45, serre=1.35, pousses=19, verts=((76, 104, 42), (100, 126, 50), (56, 80, 34))) for i in range(4)], 86),
        'elance': lambda: planche('elance', [rameau_feuillu(361 + i, 1, lon=66, larg=35, taille=(4.4, 2.8), pend=.55, serre=1.35, pousses=20, verts=((90, 112, 50), (114, 134, 60), (70, 90, 42))) for i in range(4)], 82),
    }
    for n in q or fait: fait[n](); print(n, flush=True)


# ================================================================ écorces : de vraies photos
def ecorces():
    def prend(depot, noms):
        noms = [n for n in noms if not os.path.exists(R + depot + '/' + n)]
        if noms: subprocess.run(['git', '-C', R + depot, 'checkout', 'HEAD', '--'] + noms, check=True, timeout=500)

    def fait(nom, depot, chemins, ton, lum, sat=1., contraste=1., b_h=5):
        """chemins : couleur, relief, hauteur, rugosité, creux. ton, lum : teinte et clarté voulues."""
        prend(depot, [c for c in chemins if c]); lis = lambda c, m=1: cv2.resize(cv2.imread(R + depot + '/' + c, m), (1024, 1024), interpolation=cv2.INTER_AREA)
        c = (lis(chemins[0]).astype(np.float32) / 255) ** 2.2; g = c @ np.array([.07, .72, .21], np.float32); m = g.mean(); c = np.maximum(g / m, .02)[..., None] ** contraste * m * (1 - sat) + c * np.maximum(g / m, .02)[..., None] ** (contraste - 1) * sat; c *= np.array(ton, np.float32)[::-1]; c *= lum / (c @ np.array([.07, .72, .21], np.float32)).mean()
        h = lis(chemins[2], 0).astype(np.float32) / 255; h = np.clip((h - np.percentile(h, 2)) / (np.percentile(h, 98) - np.percentile(h, 2)), 0, 1); r = lis(chemins[3], 0); o = lis(chemins[4], 0) if chemins[4] else np.uint8(np.clip(.45 + .6 * h, 0, 1) * 255)
        cv2.imwrite(A + f'ecorce_{nom}_couleur.png', np.uint8(np.clip(c, 0, 1) ** (1 / 2.2) * 255 + .5)); cv2.imwrite(A + f'ecorce_{nom}_relief.png', lis(chemins[1])); cv2.imwrite(A + f'ecorce_{nom}_hauteur.png', np.uint8(h * 255)); cv2.imwrite(A + f'ecorce_{nom}_orm.png', cv2.merge([np.zeros_like(r), r, o])); print('écorce', nom, flush=True)
    ph = lambda n: [f'{n}/2k/{n}_{k}_2k.jpg' for k in ('diff', 'nor_gl', 'disp', 'rough', 'ao')]; am = lambda n, ao=True: [f'{n}/2K-JPG/{n}_2K-JPG_{k}.jpg' for k in ('Color', 'NormalGL', 'Displacement', 'Roughness')] + [f'{n}/2K-JPG/{n}_2K-JPG_AmbientOcclusion.jpg' if ao else None]
    P = 'polyhaven-textures-wood'
    fait('sequoia', P, ph('chinese_cedar_bark'), (1.42, .98, .74), .135, .8, 1.15)
    fait('jungle', 'ambientcg-materials-bark', am('Bark015'), (1.0, 1.0, .90), .24, .45, 1.1)
    fait('elance', P, ph('bark_bluegum'), (1.04, 1.0, .90), .26, .35, .9)
    fait('fibre', P, ph('bark_willow_02'), (1.12, .98, .80), .060, .6, 1.1)


# ================================================================ arbres
def geant(g=101):                                         # le géant : on ne peut pas l'abattre à mains nues
    a = Arbre(g, 'sequoia', 2.6); a.tronc(33., 1.15, .62, .003, .004, racines=11, saillie=.10, lon_rac=1.7, haut_rac=1.35, gros_rac=.30, grain=.11, k=56); r = a.r
    monte_droit(a, 33., 3.0)
    conifere(a, 33., 10.5, 5.2, lambda t: (np.clip(t / .16, .35, 1)) * (1 - t) ** .62 + .10, pente=(-.36, .60), chute=.50, releve=.40, rameau=1.95, serre=1.15, vide=.12, verticilles=6, espace=(1.25, .62), pend=.30, second=False, double=.75, rayon_br=.017, ao_min=.40); a.ecrit('geant'); a.ecrit_jeu('geant')


def sequoia(g=103):                                           # le jeune : un long tronc nu, les branches seulement en haut
    a = Arbre(g, 'sequoia', 1.5); a.tronc(17.5, .33, .62, .005, .01, racines=8, saillie=.030, lon_rac=.75, haut_rac=.42, gros_rac=.32); r = a.r
    monte_droit(a, 17.5, 1.9)
    conifere(a, 17.5, 7.6, 2.75, lambda t: (np.clip(t / .16, .45, 1)) * (1 - t) ** .60 + .10, pente=(-.28, .60), chute=.48, releve=.38, rameau=1.35, serre=1.05, vide=.18, verticilles=5, espace=(.95, .48), pend=.30, second=False, double=.7, rayon_br=.011, ao_min=.42); a.moignons(3., 7.4, 9, .8, .03, .3); a.ecrit('sequoia'); a.ecrit_jeu('sequoia')


def monte_droit(a, H, y1):
    """Le tronc d'un conifère : une seule tige, du sol jusqu'à la pointe."""
    h = np.r_[np.linspace(y1, H * .55, 26), np.linspace(H * .55, H * .985, 26)[1:]]; h = np.r_[y1 - .015, h[1:]]; a.dessine(np.array([a.q(x) for x in h]), np.array([a.ray(x) for x in h]), y1); a.axe = [q for q in a.axe if q[1] < 6]


def lianes(a, C, bas, haut, n, l0, l1, large=.5):
    """Accroche des lianes sous les branches. C : points d'attache possibles."""
    r = a.r; C = C[(C[:, 1] > bas) & (C[:, 1] < haut)]; C = C[r.permutation(len(C))]; pris = []
    for c in C:
        if len(pris) >= n: break
        if any(np.linalg.norm((c - p)[[0, 2]]) < .8 for p in pris): continue
        l = min(r.uniform(l0, l1), c[1] - 1.9); an = r.random() * 6.28; f = np.array([np.cos(an), 0, np.sin(an)])
        if l < 1.2: continue
        pris.append(c); a.rameau(c, -HAUT + f * r.normal(0, .03), f, l, axe=np.array([c[0] * .3, c[1] - l * .5, c[2] * .3]), ao=.80, var=r.random(), chute=.04, pli=.10, ou='lianes', larg=large / l * 2.2 if l > 2.2 * large else 1., nl=4)


def jungle_1(g=107):                                          # le grand arbre de jungle : fût pâle, contreforts, couronne sombre, lianes
    a = Arbre(g, 'jungle', 1.9); a.tronc(16.5, .40, .34, .006, .02, racines=7, saillie=.022, lon_rac=1.75, haut_rac=1.05, gros_rac=.34); r = a.r
    X, R_, prof = feuillu(a, 8.6, nuages(r, [0, 12.6, 0], np.array([4.5, 2.7, 4.4]), 22, 1.55, bas=-.40, plat=.62), pas=.34, dens=20, portee=3.4, tue=.62, bout=.0052, rameau=1.18, par_noeud=2.1, r_tronc=.30, vers_haut=.18, ao_min=.40, pend=.28); lianes(a, X[prof <= 6], 9.4, 13., 13, 2.6, 7.2); a.moignons(3., 8., 5, .7, .03, .2); a.ecrit('jungle_1'); a.ecrit_jeu('jungle_1')


def jungle_2(g=109):                                          # son voisin : plus bas, plus large, tronc qui penche
    a = Arbre(g, 'jungle', 1.6); a.tronc(12.5, .34, .36, .016, .06, racines=8, saillie=.020, lon_rac=1.4, haut_rac=.70, gros_rac=.36); r = a.r
    X, R_, prof = feuillu(a, 4.6, nuages(r, [.2, 8.6, 0], np.array([4.4, 3.0, 4.2]), 24, 1.45, bas=-.55, plat=.66), pas=.32, dens=20, portee=3.2, tue=.60, bout=.0052, rameau=1.12, par_noeud=2.0, r_tronc=.27, vers_haut=.16, ao_min=.40, pend=.25, tord=.22); lianes(a, X[prof <= 6], 5.6, 9.5, 10, 1.8, 4.8); a.ecrit('jungle_2'); a.ecrit_jeu('jungle_2')


def elance(g=113):                                            # les arbres des plaines : très hauts, très minces, feuillage tombant
    a = Arbre(g, 'elance', 1.3); a.tronc(15., .23, .42, .008, .02, racines=6, saillie=.014, lon_rac=.75, haut_rac=.34, gros_rac=.36); r = a.r; C, Q = [], []
    for i in range(19):
        h = 5.8 + 8.6 * (i / 18) ** .9; an = i * 2.399; e = 1.15 * np.sin(np.pi * np.clip((h - 4.6) / 10.6, 0, 1)) ** .6 * r.uniform(.6, 1.15); C.append([np.cos(an) * e, h, np.sin(an) * e]); t = r.uniform(.72, 1.02); Q.append([t, t * .78, t])
    X, R_, prof = feuillu(a, 5.0, (np.array(C), np.array(Q)), pas=.26, dens=30, portee=2.2, tue=.48, bout=.0042, rameau=.86, par_noeud=2.0, r_tronc=.17, vers_haut=.10, ao_min=.44, pend=.55, garde=.35); lianes(a, X[prof <= 4], 5.4, 12., 9, 1.4, 3.2, .4); a.moignons(2.2, 5.6, 8, .6, .022, .3); a.ecrit('elance'); a.ecrit_jeu('elance')


def echasses(a, h0, h1, n, l0, l1, gros, fond=-.9):
    """Les racines du palétuvier : elles partent du tronc, s'arquent et plongent dans l'eau tout autour."""
    r = a.r
    for i in range(n):
        an = i * 2.39996 + r.normal(0, .15); y = h0 + (h1 - h0) * ((i * .618) % 1); l = r.uniform(l0, l1); d = np.array([np.cos(an), 0, np.sin(an)]); c = np.array([-d[2], 0, d[0]]) * r.normal(0, .22); t = np.linspace(0, 1, 13)[:, None]
        L = a.q(y) * (1 - t) ** 2 + (a.q(y) + d * l * .62 + HAUT * r.uniform(.05, .38) + c * l) * 2 * t * (1 - t) + (np.array([0, fond, 0]) + d * l + c * l) * t ** 2; e = gros * r.uniform(.7, 1.15) * (1 - .45 * t[:, 0]); a.tube(L, e, 8, saillie=.006, ao=.55 + .35 * t[:, 0], lobes=lambda th, k: 1 + .08 * np.sin(3 * th + k))
        if r.random() < .55:                                 # elles se divisent souvent avant de toucher l'eau
            k = r.integers(5, 8); P = L[k]; d2 = un(d + np.array([-d[2], 0, d[0]]) * r.choice([-1, 1]) * r.uniform(.5, 1.)); F_ = P + d2 * l * .45; F_[1] = fond; t2 = np.linspace(0, 1, 8)[:, None]; a.tube(P * (1 - t2) ** 2 + (P + d2 * l * .34 + HAUT * .10) * 2 * t2 * (1 - t2) + F_ * t2 ** 2, e[k] * .75 * (1 - .4 * t2[:, 0]), 6, saillie=.004, ao=.75)


def paletuvier_1(g=163, nom='paletuvier_1', H=8.2, R=.24, base=3.0, y=5.9, large=(3.7, 1.55, 3.5), n=19, racines=13, port=(1.1, 2.7)):
    """L'arbre du marais : perché sur ses racines, une couronne large et basse d'où pendent des lianes."""
    a = Arbre(g, 'jungle', 1.4); a.tronc(H, R, .40, .022, .08, racines=5, saillie=.018, lon_rac=.5, haut_rac=.30, gros_rac=.30); r = a.r
    X, R_, prof = feuillu(a, base, nuages(r, [.2, y, 0], np.array(large), n, 1.30, bas=-.35, plat=.58), pas=.30, dens=22, portee=3.0, tue=.58, bout=.0050, rameau=1.02, par_noeud=2.0, r_tronc=R * .72, vers_haut=.10, ao_min=.42, pend=.34, tord=.26); lianes(a, X[prof <= 5], 2.8, 7.4, 12, .8, 2.4, .42); echasses(a, .75, 2.3, racines, *port, .085); a.moignons = []; a.ecrit(nom); a.ecrit_jeu(nom)


def paletuvier_2(): paletuvier_1(167, 'paletuvier_2', 6.0, .19, 2.1, 4.1, (3.0, 1.30, 3.2), 15, 11, (.9, 2.2))


# ================================================================ fougères arborescentes, cycas
def rosette(a, c, ax, n, taille, haut_bas=(78, -14), larg=.92, chute=(.55, 1.15), nl=8, sec=.0, r0=.1, axe_bas=1.4, case=None, pli=.30, puissance=.85):
    """Des frondes en couronne : les jeunes montent, les vieilles retombent."""
    r = a.r; a.palmes = True
    for i in range(n):
        f = i / (n - 1); an = i * 2.39996 + r.normal(0, .10); d = np.array([np.cos(an), 0, np.sin(an)]); el = np.radians(haut_bas[0] + (haut_bas[1] - haut_bas[0]) * f ** puissance) + r.normal(0, .06); v = un(d * np.cos(el) + ax * np.sin(el)); vieux = f > 1 - sec
        a.rameau(c + ax * (.08 - .16 * f) + d * r0, v, un(ax * np.cos(el) - d * np.sin(el) + r.normal(0, .05, 3)), taille * (1.0 - .25 * (1 - f) ** 3) * r.uniform(.90, 1.07), axe=c - HAUT * axe_bas, ao=.60 + .42 * ss(1.05, .1, f) if not vieux else .55, var=r.random(), chute=(chute[0] + (chute[1] - chute[0]) * f) * r.uniform(.85, 1.15), pli=pli, larg=larg, nl=nl, case=3 if vieux else r.integers(3) if case is None else case)


def stipe(a, H, R0, courbe, saillie, bosses=.10, pied=.6, haut=.35):
    """Un tronc sans branche, couvert de vieilles bases de feuilles."""
    r = a.r; m = max(int(H / .05), 12); t = np.linspace(0, 1, m); az = r.random() * 6.28; pen = courbe * H * t ** 1.6; w = np.sin(t * 5 + 1) * .04 * t; L = np.stack([np.cos(az) * pen - np.sin(az) * w, t * H - .12, np.sin(az) * pen + np.cos(az) * w], 1); h = L[:, 1]
    e = R0 * (1 - .12 * t) + R0 * pied * np.exp(-np.maximum(h, 0) / .20) + R0 * haut * ss(.86, 1., t); a.tube(L, e, 30, saillie=saillie, ao=.66 + .34 * ss(-.05, .5, h), lobes=lambda th, i: 1 + bosses * np.sin(5 * th + i * 1.1) * np.sin(i * .9) + bosses * .6 * np.sin(8 * th - i * .7))
    k = np.unique(np.linspace(2, m - 3, 14).astype(int)); a.axe = [[*L[j].tolist(), float(e[j])] for j in k]; a.axe[0][1] = 0.; return L, e


def arborescente_1(g=127, nom='arborescente_1', H=3.6, courbe=.10, n=19, taille=2.35):
    a = Arbre(g, 'fibre', .62); L, e = stipe(a, H, .125, courbe, .050); c, ax = L[-1], un(L[-1] - L[-4]); rosette(a, c, ax, n, taille, haut_bas=(66, -20), larg=.98, chute=(.55, 1.05), r0=.10); r = a.r
    for i in range(9):                                        # de vieilles frondes sèches pendent contre le tronc
        an = r.random() * 6.28; d = np.array([np.cos(an), 0, np.sin(an)]); a.rameau(c - ax * r.uniform(.05, .25) + d * .13, un(d * .35 - HAUT), d, r.uniform(.8, 1.4), axe=c - HAUT, ao=.5, var=r.random(), chute=.1, pli=.4, larg=.45, nl=4, ou='seches')
    a.ecrit(nom); a.ecrit_jeu(nom)


def arborescente_2(): arborescente_1(131, 'arborescente_2', 5.4, .16, 21, 2.55)


def cycas_1(g=137, nom='cycas_1', H=1.7, R0=.15, courbe=.12, n=30, taille=1.55):
    a = Arbre(g, 'fibre', .50); L, e = stipe(a, H, R0, courbe, .055, bosses=.14); c, ax = L[-1], un(L[-1] - L[-4]); rosette(a, c, ax, n, taille, haut_bas=(76, -26), larg=.80, chute=(.35, .85), sec=.10, r0=R0 * .8, puissance=.95, pli=.36); a.ecrit(nom); a.ecrit_jeu(nom)


def cycas_2(): cycas_1(139, 'cycas_2', 4.3, .13, .20, 26, 1.70)


def _cocotier(nom, *reglages):
    """Les palmiers de biomes.py, mais ils gardent leurs palmes de loin."""
    import biomes
    vrai = biomes.Arbre
    def arbre(*a): q = vrai(*a); q.palmes = True; return q
    biomes.Arbre = arbre; biomes._palmier(nom, *reglages); biomes.Arbre = vrai


def cocotier_1(): _cocotier('cocotier_1', 41, 6.4, .30, .135, 2.7, 24)
def cocotier_2(): _cocotier('cocotier_2', 43, 7.9, .09, .150, 2.9, 27)


# ================================================================ plantes basses, posées par centaines
def _plante(nom, a):
    a.axe = [[0, 0, 0, .05], [0, .5, 0, .03]]; a.ecrit(nom); a.ecrit_jeu(nom)


def cycas_bas(g=149):                                         # le petit cycas, partout au bord de l'eau
    a = Arbre(g, 'fibre', .5); stipe(a, .34, .15, .05, .03, bosses=.12); rosette(a, np.array([0, .24, 0]), HAUT, 20, 1.18, haut_bas=(74, 6), larg=.80, chute=(.40, .85), r0=.10, axe_bas=.6, nl=5, pli=.36); _plante('cycas_bas', a)


def fougere_geante(g=151):                                    # de grandes frondes qui sortent du sol
    a = Arbre(g, 'fibre', .5); rosette(a, np.array([0, .02, 0]), HAUT, 15, 1.40, haut_bas=(76, 22), larg=.96, chute=(.55, 1.05), r0=.04, axe_bas=.6, nl=5); _plante('fougere_geante', a)


def bananier(g=157):                                          # de grandes feuilles larges sur une tige verte
    a = Arbre(g, 'jungle', .8); r = a.r
    for q, (x, z, h, t) in enumerate(((0, 0, 1.15, 1.55), (.38, .22, .62, 1.10), (-.30, .34, .40, .85))):
        L = np.array([[x + .05 * h * s, h * s - .06, z] for s in np.linspace(0, 1, 9)]); a.tube(L, np.linspace(.075, .035, 9) * (.7 + .3 * h), 8, rep=1, ao=.7); rosette(a, L[-1], un(HAUT + np.array([.1, 0, 0])), (9, 6, 5)[q], t, haut_bas=(74, 8), larg=.92, chute=(.45, 1.25), r0=.03, axe_bas=.9, nl=6, pli=.20, sec=.12 if q == 0 else 0.)
    _plante('bananier', a)


def paletuvier_bas(g=173):                                    # le jeune palétuvier : un bouquet de feuilles claires sur des pattes fines
    a = Arbre(g, 'jungle', .6); r = a.r
    for i in range(7):
        an = i * 2.39996; d = np.array([np.cos(an), 0, np.sin(an)]); l = r.uniform(.10, .62); h = r.uniform(.75, 1.25); t = np.linspace(0, 1, 9)[:, None]; P = d * l * .35 * (1 - t) ** 2 * 1.6 + (d * l * .55 + HAUT * h * .55) * 2 * t * (1 - t) + (d * l * 1.25 + HAUT * h) * t ** 2; P = P - HAUT * .55 * (1 - t); a.tube(P + np.stack([np.sin(t[:, 0] * 5 + i) * .05, 0 * t[:, 0], np.cos(t[:, 0] * 6 + i * 2) * .05], 1) * t, .011 * (1 - .5 * t[:, 0]) + .003, 6, rep=1, ao=1.)
        for k in range(9): b = r.random() * 6.28; e = np.array([np.cos(b), 0, np.sin(b)]); el = r.uniform(-.15, 1.2); v = un(e * np.cos(el) + HAUT * np.sin(el)); a.rameau(P[-1] - HAUT * r.uniform(0, .22) + e * .03, v, un(HAUT * np.cos(el) - e * np.sin(el) + r.normal(0, .15, 3)), r.uniform(.42, .66), axe=P[-1] - HAUT * .4, ao=.62 + .38 * el / 1.2, var=r.random(), chute=.55, larg=.95, nl=3)
    _plante('paletuvier_bas', a)


F = dict(paletuvier_1=paletuvier_1, paletuvier_2=paletuvier_2, paletuvier_bas=paletuvier_bas, cocotier_1=cocotier_1, cocotier_2=cocotier_2, geant=geant, sequoia=sequoia, jungle_1=jungle_1, jungle_2=jungle_2, elance=elance, arborescente_1=arborescente_1, arborescente_2=arborescente_2, cycas_1=cycas_1, cycas_2=cycas_2, cycas_bas=cycas_bas, fougere_geante=fougere_geante, bananier=bananier)
if __name__ == '__main__':
    q = sys.argv[1:]
    if q and q[0] == 'images':
        images(q[1:])
        if not q[1:]: ecorces()
    elif q and q[0] == 'ecorces': ecorces()
    else:
        for n in q or F: F[n](); print(n, flush=True)
