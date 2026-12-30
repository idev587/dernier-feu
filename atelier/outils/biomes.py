"""Les arbres et les plantes des biomes : palmiers, acacia, jacaranda, hêtre, arbre mort, cactus, buissons, roseaux.
   python3 biomes.py images        feuillages et écorces (2 min)
   python3 biomes.py [noms]        modèles"""
import sys
import cv2
import numpy as np
from arbre import Arbre, feuillu, nuages, boule, un, ss, HAUT, relief, ICI
A = ICI + 'arbres/'


# ---------------------------------------------------------------- images
def images(q):
    from rameaux import Tas, ligne, srgb, un3, planche, rameau_feuillu, rameau_fleurs

    def palme(g, lon=86, sec=0.):
        """Une palme : une longue nervure et des folioles fines, plus courtes aux deux bouts."""
        t = Tas(g); r = t.r; V = [srgb(*c) for c in (((92, 132, 44), (118, 154, 58), (76, 112, 38)) if not sec else ((172, 142, 84), (150, 120, 70), (190, 162, 104)))]; ne = srgb(168, 164, 84) if not sec else srgb(160, 128, 80)
        L = ligne((0, 0, 0), 0, lon, 40, r, 0, .015); t.tige(L, 1.15, .18, ne * .8, ne); n = 62
        for i in range(n):
            f = .15 + .85 * i / (n - 1); k = min(int(f * 39), 38); o = L[k] + (L[k + 1] - L[k]) * ((f * 39) % 1 if k < 38 else 0); l = 31 * (np.sin(np.pi * min(1, .20 + (f - .15) * .80)) ** .75) * (1 - .55 * max(0, f - .72) / .28) + 3
            for c in (-1, 1):
                an = c * (1.20 - .82 * f + r.normal(0, .05)); m = 9; s = np.linspace(0, 1, m); a = an + c * .20 * s ** 2 + r.normal(0, .03); e = l * r.uniform(.90, 1.06); d = np.stack([np.sin(a), np.cos(a), -.25 * s + r.normal(0, .05)], 1) * e / m; P = o + np.r_[np.zeros((1, 3)), np.cumsum(d, 0)[:-1]]; w = 1.75 * np.sin(np.pi * np.clip(.18 + s * .80, 0, 1)) ** .7 * (1 - s) ** .25 + .08
                S = np.stack([np.cos(a), -np.sin(a), 0 * s], 1); Q = np.stack([P - S * w[:, None] / 2, P + [0, 0, .35], P + S * w[:, None] / 2], 1); N = np.stack([S * -.8 + [0, 0, 1], S * 0 + [0, 0, 1.], S * .8 + [0, 0, 1]], 1); cl = V[r.choice(3, p=[.5, .3, .2])] * r.uniform(.88, 1.12); C = cl * (np.array([.86, 1.16, .94])[None, :, None] * (1 + .10 * s)[:, None, None]) * np.ones((m, 3, 1)); i_ = np.arange(m * 3).reshape(m, 3)
                T = np.concatenate([np.stack([i_[:-1, :-1], i_[:-1, 1:], i_[1:, 1:]], 2).reshape(-1, 3), np.stack([i_[:-1, :-1], i_[1:, 1:], i_[1:, :-1]], 2).reshape(-1, 3)]); t.ajoute(Q, N / np.linalg.norm(N, axis=2, keepdims=True), C, T)
        return t

    def hibiscus(g, petale):
        t = rameau_feuillu(g, 1, lon=66, larg=28, taille=(7.4, 5.0), verts=((74, 116, 40), (96, 138, 50), (58, 96, 34)), pend=.25, serre=1.0, pousses=9); r = t.r
        for _ in range(9):
            o = np.array([r.normal(0, 13), r.uniform(16, 66), r.uniform(3.0, 5.5)]); v = un3([r.normal(0, .4), r.normal(.2, .3), 1.]); a = un3(np.cross(v, [.3, 1, .2])); b = np.cross(v, a); e = r.uniform(4.2, 5.6); ph = r.random() * 6.28
            for m in range(5):
                w = ph + m * 1.2566; d = a * np.cos(w) + b * np.sin(w); t.feuille(o + d * .3, d + v * .35, v, e, e * .92, petale * r.uniform(.90, 1.08), 5, .3, .25)
            t.tige([o, o + v * 3.2], .22, .16, srgb(250, 214, 120), srgb(255, 236, 160), 5)
        return t

    def roseau(g):
        t = Tas(g); r = t.r; V = [srgb(112, 140, 60), srgb(140, 160, 76), srgb(90, 118, 50), srgb(176, 162, 96)]
        for i in range(30):
            a = r.normal(0, .16); L = 96 * r.uniform(.45, .95); o = np.array([r.normal(0, 6.5), 0, r.normal(0, 3)]); m = 14; s = np.linspace(0, 1, m); an = a + np.sign(a) * r.uniform(0, .55) * s ** 3; d = np.stack([np.sin(an), np.cos(an), 0 * s], 1) * L / m; P = o + np.cumsum(d, 0); w = r.uniform(1.0, 1.7) * (1 - s) ** .5 + .05; S = np.stack([np.cos(an), -np.sin(an), 0 * s], 1); Q = np.stack([P - S * w[:, None] / 2, P + [0, 0, .2], P + S * w[:, None] / 2], 1); N = np.stack([S * -.6 + [0, 0, 1], S * 0 + [0, 0, 1.], S * .6 + [0, 0, 1]], 1)
            C = V[r.choice(4, p=[.38, .28, .22, .12])] * (np.array([.88, 1.12, .94])[None, :, None] * (.72 + .45 * s)[:, None, None]) * np.ones((m, 3, 1)); i_ = np.arange(m * 3).reshape(m, 3); T = np.concatenate([np.stack([i_[:-1, :-1], i_[:-1, 1:], i_[1:, 1:]], 2).reshape(-1, 3), np.stack([i_[:-1, :-1], i_[1:, 1:], i_[1:, :-1]], 2).reshape(-1, 3)]); t.ajoute(Q, N / np.linalg.norm(N, axis=2, keepdims=True), C, T)
        for i in range(r.integers(4, 7)):                    # les quenouilles
            P = ligne((r.normal(0, 7), 0, 3), r.normal(0, .10), 96 * r.uniform(.70, .92), 14, r, 0, .03); t.tige(P, .32, .26, V[0], V[1], 5); h = P[-1]; d = un3(P[-1] - P[-2]); t.tige([h - d * 13, h - d * 12.4, h - d * 6, h - d * .8, h], .3, .3, srgb(104, 62, 34), srgb(120, 74, 40), 8); t.tige([h - d * 12.6, h - d * 7, h - d * .6], 1.25, 1.2, srgb(100, 60, 33), srgb(126, 78, 44), 10); t.tige([h, h + d * 5], .2, .1, V[3], V[3], 4)
        return t
    if 'palme' in q: planche('palme', [palme(201), palme(202), palme(203), palme(204, sec=1.)], 104)
    if 'hetre' in q: planche('hetre', [rameau_feuillu(211 + i, genre=1, taille=(6.8, 4.5), pend=.3, serre=.95, larg=26, pousses=12, verts=((106, 146, 50), (136, 172, 62), (86, 124, 44))) for i in range(4)], 84)
    if 'acacia' in q: planche('acacia', [rameau_feuillu(221 + i, genre=1, lon=66, taille=(3.5, 1.8), pend=.1, petiole=.6, serre=2.1, larg=30, pousses=15, ouvre=.95, verts=((128, 146, 60), (152, 164, 74), (106, 124, 50))) for i in range(4)], 78)
    if 'jacaranda' in q: planche('jacaranda', [rameau_fleurs(231 + i, rose=((158, 124, 222), (132, 100, 204), (184, 156, 236)), feuilles=.10) for i in range(4)], 80)
    if 'hibiscus' in q: planche('hibiscus', [hibiscus(241 + i, srgb(*c)) for i, c in enumerate(((224, 52, 84), (236, 92, 134), (232, 70, 60), (244, 236, 226)))], 80)
    if 'roseau' in q: planche('roseau', [roseau(251 + i) for i in range(4)], 100)


def ecorces():
    from ecorces import fait
    fait('hetre', 'birch', .10, (1.03, 1.0, .95), .235, .55); fait('acacia', 'oak', .55, (1.30, 1.0, .74), .155, 1.05); fait('jacaranda', 'willow', .30, (1.10, 1.0, .88), .20, .9)
    n = 1024; r = np.random.default_rng(3); y, x = np.mgrid[0:n, 0:n] / n; per = lambda f, a: sum(np.sin(2 * np.pi * (x * r.integers(-f, f + 1) + y * r.integers(-f, f + 1)) + r.random() * 6.28) for _ in range(9)) * a
    def bruit(sx, sy, g):
        b = np.random.default_rng(g).normal(size=(n, n)).astype(np.float32); b = cv2.GaussianBlur(np.pad(b, 128, mode='wrap'), (0, 0), sigmaX=sx, sigmaY=sy)[128:-128, 128:-128]; return (b - b.mean()) / b.std()

    def ecris(nom, h, c, rug):
        gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)); nn = np.dstack([-gx, gy, np.full_like(gx, .055)]); nn /= np.linalg.norm(nn, axis=2, keepdims=True); ao = np.clip(.45 + .6 * h, 0, 1); f = lambda v: np.uint8(np.clip(v, 0, 1) * 255 + .5)
        cv2.imwrite(A + f'ecorce_{nom}_couleur.png', f(np.clip(c, 0, 1) ** (1 / 2.2))[..., ::-1]); cv2.imwrite(A + f'ecorce_{nom}_relief.png', f(nn * .5 + .5)[..., ::-1]); cv2.imwrite(A + f'ecorce_{nom}_hauteur.png', f(h)); cv2.imwrite(A + f'ecorce_{nom}_orm.png', cv2.merge([np.zeros((n, n), np.uint8), f(np.full((n, n), rug) + bruit(2, 2, 9) * .03), f(ao)]))
    # palmier : des anneaux laissés par les vieilles palmes, un peu de travers, et des fibres verticales
    v = y * 9 + per(2, .035) + bruit(26, 9, 4) * .05; p = v % 1; an = ss(0, .16, p) * (1 - .45 * ss(.25, 1, p)); fib = bruit(1.3, 26, 5); h = np.clip(.30 + .55 * an + .07 * fib, 0, 1); rang = np.random.default_rng(6).uniform(.86, 1.12, 9)[np.floor(v).astype(int) % 9]
    c = np.array([.235, .185, .128]) * (rang * (.55 + .62 * an) * (1 + .13 * fib) * (1 + .10 * bruit(40, 40, 7)))[..., None]; ecris('palmier', h, c, .88)
    # cactus : une côte par quart d'image, des touffes d'épines claires sur l'arête
    u = (x * 4) % 1; cote = np.cos((u - .5) * 2 * np.pi) * .5 + .5; ep = np.zeros((n, n), np.float32); g = np.random.default_rng(8)
    for k in range(4):
        for j in range(12):
            cx, cy = (k + .5) / 4 * n, (j + .5 * (k % 2) + .25) / 12 * n
            for _ in range(11):
                a = g.random() * 6.28; l = g.uniform(14, 34)
                for dy in (-n, 0, n): cv2.line(ep, (int(cx), int(cy + dy)), (int(cx + np.cos(a) * l), int(cy + dy + np.sin(a) * l)), 1., 1, cv2.LINE_AA)
            for dy in (-n, 0, n): cv2.circle(ep, (int(cx), int(cy + dy)), 5, .8, -1, cv2.LINE_AA)
    h = np.clip(.25 + .5 * cote + .35 * ep + .02 * bruit(3, 3, 11), 0, 1); c = (np.array([.055, .125, .045])[None, None] * (1 - cote[..., None]) + np.array([.115, .215, .075]) * cote[..., None]) * (1 + .08 * bruit(30, 30, 12))[..., None]; c = c * (1 - ep[..., None] * .9) + np.array([.62, .54, .36]) * ep[..., None] * .9; ecris('cactus', h, c, .72)


# ---------------------------------------------------------------- arbres
def hetre(g=23):                                              # grand arbre de forêt : fût droit et lisse, feuillage haut
    a = Arbre(g, 'hetre', .95); a.tronc(12.0, .27, .34, .007, .02, racines=9, saillie=.007, lon_rac=1.15, haut_rac=.42, gros_rac=.36); r = a.r
    feuillu(a, 4.0, nuages(r, [0, 7.9, 0], np.array([2.95, 3.0, 2.95]), 26, 1.02, bas=-.75), pas=.21, dens=42, tue=.39, rameau=.60, par_noeud=2.0, r_tronc=.215, vers_haut=.22); a.moignons(1.8, 3.6, 4, .5, .02, .2); a.ecrit('hetre'); a.ecrit_jeu('hetre')


def jacaranda(g=27):                                          # une ombrelle violette
    a = Arbre(g, 'jacaranda', .8); a.tronc(7.0, .20, .35, .026, .08, racines=7, saillie=.012, lon_rac=.80, haut_rac=.26, gros_rac=.36); r = a.r
    feuillu(a, 1.7, nuages(r, [.1, 4.9, 0], np.array([3.0, 1.7, 2.9]), 21, .84, bas=-.25, plat=.62), pas=.18, dens=50, tue=.33, bout=.0030, rameau=.54, r_tronc=.165, vers_haut=.18, tord=.20, ao_min=.58, pend=.0, par_noeud=2.4); a.ecrit('jacaranda'); a.ecrit_jeu('jacaranda')


def acacia(g=31):                                             # le parasol de la savane : branches en V, sommet tout plat
    a = Arbre(g, 'acacia', .9); a.tronc(6.6, .195, .32, .018, .06, racines=6, saillie=.018, lon_rac=.70, haut_rac=.20, gros_rac=.34); r = a.r; C, Q = [], []
    for i in range(24):
        an = i * 2.399; e = 3.3 * np.sqrt((i + .5) / 24); C.append([np.cos(an) * e + .1, 5.15 - .035 * e * e + r.normal(0, .10), np.sin(an) * e]); Q.append([.86, .26, .86])
    for i in range(6):                                        # des repères invisibles : les branches montent en V vers le bord
        an = i * 1.047 + .3
        for f in (.22, .40, .60, .80): C.append([np.cos(an) * 2.7 * f, 1.75 + 3.1 * f ** .75, np.sin(an) * 2.7 * f]); Q.append([.10, .10, .10])
    feuillu(a, 1.45, (np.array(C), np.array(Q)), pas=.20, dens=62, tue=.34, bout=.0030, rameau=.46, r_tronc=.155, vers_haut=.05, tord=.13, garde=.50, ao_min=.55, pend=-.05, par_noeud=2.6, portee=1.5, face=.9); a.ecrit('acacia'); a.ecrit_jeu('acacia')


def _palmier(nom, g, H, courbe, R, taille, n):
    a = Arbre(g, 'palmier', .75); r = a.r; m = int(H / .055); t = np.linspace(0, 1, m); az = r.random() * 6.28; pen = courbe * H * (t ** 1.7 * .75 + .25 * np.sin(t * 2.6) * t); w = np.sin(t * 5 + 1) * .05 * t; L = np.stack([np.cos(az) * pen - np.sin(az) * w, t * H - .12, np.sin(az) * pen + np.cos(az) * w], 1); h = L[:, 1]
    e = R * (1 - .22 * t) + R * .85 * np.exp(-np.maximum(h, 0) / .22) + R * .28 * ss(.94, 1., t); a.tube(L, e, 34, saillie=.022, ao=.70 + .30 * ss(-.05, .5, h), lobes=lambda th, i: 1 + .03 * np.sin(3 * th + i * .02) + .10 * np.exp(-max(h[i], 0) / .12) * np.sin(9 * th))
    for i in range(16):                                       # petites racines au pied
        an = i / 16 * 6.283 + r.normal(0, .1); d = np.array([np.cos(an), 0, np.sin(an)]); s = np.linspace(0, 1, 6)[:, None]; l = r.uniform(.12, .34); a.tube(L[2] * [1, 0, 1] + d * (R * 1.25 + s * l) + HAUT * (.10 * (1 - s) ** 2 - .03), .028 * (1 - .75 * s[:, 0]), 6, rep=1)
    c = L[-1]; ax = un(L[-1] - L[-4])
    for i in range(n):
        f = i / (n - 1); an = i * 2.39996 + r.normal(0, .10); d = np.array([np.cos(an), 0, np.sin(an)]); el = np.radians(78 - 92 * f ** .85) + r.normal(0, .06); v = un(d * np.cos(el) + ax * np.sin(el)); sec = f > .93; l = taille * (1.02 - .22 * (1 - f) ** 3) * r.uniform(.92, 1.06)
        a.rameau(c + ax * (.10 - .22 * f) + d * R * .7, v, un(ax * np.cos(el) - d * np.sin(el) + r.normal(0, .06, 3)), l, axe=c - HAUT * 1.6, ao=.62 + .40 * ss(1.05, .1, f) if not sec else .55, var=r.random(), chute=(.55 + 1.15 * f) * r.uniform(.85, 1.15), pli=.34, larg=.92, nl=8, case=3 if sec else r.integers(3))
    for i in range(9):                                        # des noix de coco sous les palmes
        an = r.random() * 6.28; boule(a, c + np.array([np.cos(an) * (R + .10), -.20 + r.normal(0, .06), np.sin(an) * (R + .10)]), r.uniform(.085, .105), teinte=r.random())
    k = np.linspace(2, m - 10, 15).astype(int); a.axe = [[*L[j].tolist(), float(e[j])] for j in k]; a.axe[0][1] = 0.; a.ecrit(nom); a.ecrit_jeu(nom)


def palmier_1(): _palmier('palmier_1', 41, 6.4, .30, .135, 2.7, 24)
def palmier_2(): _palmier('palmier_2', 43, 7.9, .09, .150, 2.9, 27)


def aride(g=47):                                              # arbre mort du désert : du bois gris et tordu, sans feuilles
    a = Arbre(g, 'mort', .8); a.tronc(5.0, .20, .38, .045, .13, racines=7, saillie=.020, lon_rac=.95, haut_rac=.30, gros_rac=.40); r = a.r
    X, R, prof = feuillu(a, 1.35, nuages(r, [.1, 3.5, 0], np.array([2.1, 1.35, 2.0]), 11, .55, bas=-.3), pas=.15, dens=16, tue=.34, bout=.0055, rameau=.5, r_tronc=.165, tord=.36, vers_haut=.12, garde=.6, feuilles=False)
    for i in np.where((prof <= 1) & (X[:, 1] > 1.9))[0]:
        if r.random() < .30: d = un(X[i] - np.array([0, 2.4, 0]) + r.normal(0, .5, 3)); a.rameau(X[i], d, un(np.cross(d, r.normal(size=3))), r.uniform(.35, .65), ou='mort', chute=.2, pli=0, var=r.random())
    # le jeu a besoin d'un feuillage, même minuscule, pour savoir où est le houppier
    for i in np.where(prof == 0)[0][::9]: a.rameau(X[i], HAUT + r.normal(0, .5, 3), un(r.normal(size=3)), .05, ou='feuilles', var=.5)
    a.ecrit('aride'); a.ecrit_jeu('aride')


def cactus(g=53):                                             # grand cactus à bras
    a = Arbre(g, 'cactus', .46); r = a.r; cot = 12

    def bras(P, R0):
        t = np.linspace(0, 1, len(P)); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; bout = np.clip((s[-1] - s) / (R0 * 1.15), 0, 1); e = R0 * np.sqrt(np.maximum(1 - (1 - bout) ** 2, .0004)); a.tube(P, e, cot * 6, lobes=lambda th, i: 1 + .105 * np.cos(cot * th - np.pi), saillie=.004, rep=cot / 4, ao=.75 + .25 * ss(0, .4, P[:, 1]))
    y = np.r_[np.linspace(-.1, 2.75, 40), 2.75 + .24 * np.sin(np.linspace(.05, 1, 14) * np.pi / 2)]; bras(np.stack([.03 * np.sin(y * 1.3), y, .02 * np.cos(y * 1.7)], 1), .185)
    for an, h, l, m in ((.4, 1.05, .46, 1.15), (3.3, 1.42, .40, .85), (1.9, 1.75, .34, .52)):
        d = np.array([np.cos(an), 0, np.sin(an)]); q = np.linspace(0, 1, 16)[:, None]; co = d * l * np.sin(q * np.pi / 2) + HAUT * (h + l * .8 * (1 - np.cos(q * np.pi / 2))); f = co[-1] + HAUT * np.r_[np.linspace(.05, m, 22), m + .16 * np.sin(np.linspace(.08, 1, 12) * np.pi / 2)][:, None]; bras(np.vstack([co, f]), .115)
    a.axe = [[0, float(h), 0, .185] for h in np.linspace(0, 2.7, 8)]; a.ecrit('cactus'); a.ecrit_jeu('cactus')


# ---------------------------------------------------------------- buissons et plantes
def _buisson(nom, g, rx, ry, n, taille):
    a = Arbre(g, 'hetre', .8); r = a.r; bosses = [(np.array([r.normal(0, rx * .42), ry * r.uniform(.40, .62), r.normal(0, rx * .42)]), rx * r.uniform(.50, .72)) for _ in range(6)]
    for i in range(9):
        c, q = bosses[i % 6]; o = np.array([r.normal(0, .06), -.05, r.normal(0, .06)]); t = np.linspace(0, 1, 7)[:, None]; a.tube(o + (c - o) * t + r.normal(0, .02, (7, 3)) * t, .016 * (1 - .7 * t[:, 0]), 5, rep=1, ao=.6 + 0 * t[:, 0])
    k = 0
    while k < n:
        c, q = bosses[r.integers(6)]; d = un(r.normal(size=3) * [1, .8, 1] + [0, .25, 0]); p = c + d * q * [1, ry / rx * .95, 1] * r.uniform(.72, 1.); 
        if p[1] < .04: continue
        if any(np.linalg.norm((p - b) / [1, ry / rx, 1]) < s * .72 for b, s in bosses) and r.random() < .85: continue
        v = un(d * .8 + HAUT * .30 + r.normal(0, .35, 3)); h = un(d * .8 + HAUT * .5 + r.normal(0, .3, 3)); h = un(h - v * (h @ v)); a.rameau(p - v * taille * .35, v, h, taille * r.uniform(.8, 1.2), axe=np.array([0, ry * .35, 0]), ao=np.clip(.50 + .60 * p[1] / (ry * 1.1), 0, 1.03), var=r.random(), chute=r.uniform(.1, .6), pli=r.uniform(.05, .3)); k += 1
    a.axe = [[0, 0, 0, .05], [0, .5, 0, .03]]; a.ecrit(nom); a.ecrit_jeu(nom)


def buisson(): _buisson('buisson', 61, .82, .95, 210, .46)
def hibiscus(): _buisson('hibiscus', 63, .72, .92, 120, .46)


def _touffe(nom, g, quoi):
    """Une plante basse : quelques cartes en éventail. quoi : image."""
    a = Arbre(g, 'hetre'); r = a.r
    if quoi == 'fougere':
        for k in range(3):
            o = np.array([r.normal(0, .22), 0, r.normal(0, .22)]); v0 = r.random() * 6
            for i in range(8): an = v0 + i / 8 * 6.283 + r.normal(0, .15); d = np.array([np.cos(an), 0, np.sin(an)]); a.rameau(o, un(d * .62 + HAUT * r.uniform(.8, 1.4)), un(HAUT * .8 - d * .6), .62 * r.uniform(.7, 1.1), axe=o - HAUT * .4, ao=.95, var=r.random(), chute=r.uniform(.6, 1.), pli=.12, larg=.78, nl=3)
    else:
        nb, t, e = dict(roseau=(9, 1.65, .30), fleurs=(9, .50, .34), herbes=(8, .72, .30))[quoi]
        for i in range(nb): an = r.random() * 6.283; d = np.array([np.cos(an), 0, np.sin(an)]); o = np.array([r.normal(0, e), -.02, r.normal(0, e)]); a.rameau(o, un(HAUT + d * r.normal(0, .10)), d, t * r.uniform(.75, 1.12), axe=o - HAUT * t, ao=1., var=r.random(), chute=r.uniform(-.1, .18), pli=0, larg=1., nl=2)
    a.axe = [[0, 0, 0, .02], [0, .3, 0, .02]]; a.ecrit(nom); a.ecrit_jeu(nom)


def roseaux(): _touffe('roseaux', 71, 'roseau')
def fougeres(): _touffe('fougeres', 73, 'fougere')
def fleurs(): _touffe('fleurs', 75, 'fleurs')
def hautes(): _touffe('hautes', 77, 'herbes')


F = dict(hetre=hetre, jacaranda=jacaranda, acacia=acacia, palmier_1=palmier_1, palmier_2=palmier_2, aride=aride, cactus=cactus, buisson=buisson, hibiscus=hibiscus, roseaux=roseaux, fougeres=fougeres, fleurs=fleurs, hautes=hautes)
if __name__ == '__main__':
    q = sys.argv[1:]
    if q and q[0] == 'images': images(q[1:] or ['palme', 'hetre', 'acacia', 'jacaranda', 'hibiscus', 'roseau']); ecorces()
    else:
        for n in q or F: F[n](); print(n, flush=True)
