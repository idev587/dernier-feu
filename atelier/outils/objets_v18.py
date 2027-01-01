"""Les nouveaux modèles de la version 18 : l'épave, puis les armes et les armures (voir plus bas).
   python3 objets_v18.py [noms]      → jeu/decor/objets/"""
import sys, numpy as np
import objets; from objets import *; from objets import pan, tranche
ICI_ = '/home/claude/depot/jeu/decor/objets/'


def epave():
    """Un vieux bateau de bois échoué, éventré d'un côté."""
    f = Forme(181); g = np.random.default_rng(18); L_ = 7.6; P = 2.7                              # demi-longueur, creux
    def demi(s): return 2.35 * max(1 - abs(s) ** (2.2 if s > 0 else 3.4), .03) ** .75
    def quille(s): return .95 * max(s, 0) ** 3.2 + .55 * max(-s, 0) ** 4
    def point(s, u, c):                                                     # s : -1 (arrière) à 1 (avant) ; u : 0 (quille) à 1 (plat-bord)
        return np.array([s * L_ + (.9 * u * max(s, 0) ** 3), quille(s) + (P - quille(s)) * u ** 1.45 + .55 * s * s * u, c * demi(s) * np.sin(min(u * 1.12, 1) * np.pi / 2) ** .85])
    def normale_(s, u, c): a = point(s, min(u + .05, 1), c) - point(s, max(u - .05, 0), c); b = point(min(s + .03, 1), u, c) - point(max(s - .03, -1), u, c); n = np.cross(b, a) * c; return n / (np.linalg.norm(n) + 1e-9) * (1 if n[2] * c > 0 else -1)
    # la quille et les membrures
    S = np.linspace(-.97, .97, 15)
    for a, b in zip(S[:-1], S[1:]): f.planche(point(a, 0, 1) * [1, 1, 0], point(b, 0, 1) * [1, 1, 0], .22, .30, (0, 1, 0), .62)
    f.planche(point(.97, 0, 1) * [1, 1, 0], np.array([L_ + 1.5, P + 1.35, 0]), .24, .30, (-1, .4, 0), .60); f.planche(point(-.97, 0, 1) * [1, 1, 0], np.array([-L_ - .15, P + .75, 0]), .24, .28, (1, 0, 0), .60)
    for k, s in enumerate(np.linspace(-.90, .90, 17)):
        for c in (-1, 1):
            haut = 1.06 if c < 0 else g.uniform(.45, 1.08)
            U = np.linspace(.02, haut, 7)
            for a, b in zip(U[:-1], U[1:]): p, q = point(s, a, c) * [1, 1, .93], point(s, b, c) * [1, 1, .93]; f.planche(p, q, .15, .13, normale_(s, a, c), g.uniform(.5, .66))
    # le bordé : des planches dans la longueur ; il en manque, surtout à droite et vers l'avant
    for c in (-1, 1):
        for r_ in range(11):
            u = (r_ + .5) / 11; s = -.97
            while s < .95:
                e = min(s + g.uniform(.24, .42), .97); manque = (.10 if c < 0 else .22 + .5 * np.exp(-((s - .25) / .30) ** 2) * (u > .25)) + .25 * (u > .9)
                if g.random() > manque:
                    M = np.linspace(s, e, 4)
                    for a, b in zip(M[:-1], M[1:]): p, q = point(a, u, c), point(b, u, c); w = np.linalg.norm(point((a + b) / 2, min(u + .046, 1), c) - point((a + b) / 2, max(u - .046, 0), c)); f.planche(p, q, w * 1.03, .055, normale_((a + b) / 2, u, c), g.uniform(.62, .86), jeu=0.)
                s = e
    for c in (-1, 1):                                                       # le plat-bord
        M = np.linspace(-.95, .93, 13)
        for a, b in zip(M[:-1], M[1:]):
            if c < 0 or g.random() < .6: f.planche(point(a, 1, c) + [0, .05, 0], point(b, 1, c) + [0, .05, 0], .26, .07, (0, 1, 0), .70, jeu=0.)
    # un reste de pont à l'arrière, et des barrots
    for s in np.linspace(-.82, .55, 9): z = demi(s) * .96; f.planche((s * L_, 1.95, -z), (s * L_, 1.95, z if s < -.1 else z * g.uniform(-.2, .6)), .14, .14, (0, 1, 0), .58)
    for z in np.arange(-1.9, 1.95, .235):
        fin = -.12 * L_ + g.uniform(-1.9, 1.3)
        if g.random() < .84: f.planche((-L_ * .84 + .5 * abs(z), 2.05, z), (fin, 2.05, z), .215, .05, (0, 1, 0), g.uniform(.66, .9))
    # le tableau arrière
    for k in range(7): y = 1.15 + k * .30; z = demi(-.96) * .9 + .30 + .03 * k; f.planche((-L_ * .97, y, -z), (-L_ * .97 + g.normal(0, .03), y, z), .285, .06, (-1, 0, 0), g.uniform(.6, .85))
    # le mât cassé, et son morceau tombé dans le sable
    f.rondin((.6, .5, 0), (.75, 4.3, .12), .19, .17, 12, 6, 'bois', .03, .72, True, .9); f.rondin((2.1, 2.5, .9), (5.9, .35, 5.6), .17, .10, 12, 9, 'bois', .03, .72, True, .9); f.rondin((3.2, 1.55, 3.4), (4.5, 2.05, 1.9), .07, .05, 9, 4, 'bois', .03, .7, True, .9)
    f.tube([np.array([.72, 3.9, .1]), np.array([1.6, 2.6, 1.0]), np.array([2.9, 1.9, 1.9]), np.array([3.6, 1.1, 3.0])], .022, 6, 'corde'); return f


# ---------------------------------------------------------------- les ruines : de vieux murs épais, cassés en escalier
VE = .21                                                                    # demi-épaisseur

def vieux_mur(f, marches, trous=()):
    """marches : [(x0, x1, hauteur)...], de gauche à droite. trous : portes et fenêtres (x0, x1, y0, y1)."""
    def haut(x):
        for a, b, h in marches:
            if a <= x < b: return h
        return 0
    dedans = lambda x, y: y < haut(x) and not any(t[0] < x < t[1] and t[2] < y < t[3] for t in trous)
    H_ = max(m[2] for m in marches)
    pan(f, (-1.5, 0, VE), (1, 0, 0), (0, 1, 0), 3, H_, (0, 0, 1), garde=lambda a, b: dedans(a - 1.5, b), pas=.07); pan(f, (1.5, 0, -VE), (-1, 0, 0), (0, 1, 0), 3, H_, (0, 0, -1), garde=lambda a, b: dedans(1.5 - a, b), uv=(.33, .2), pas=.07)
    for k, (a, b, h) in enumerate(marches):
        if h > .05: tranche(f, (a, h, 0), (b, h, 0), (0, 1, 0), 2 * VE, t=.95)
        for x, sg, autre in ((a, -1, marches[k - 1][2] if k else 0), (b, 1, marches[k + 1][2] if k + 1 < len(marches) else 0)):
            if h > autre + .05: tranche(f, (x, autre, 0), (x, h, 0), (sg, 0, 0), 2 * VE, t=.85)
    for x0, x1, y0, y1 in trous:
        for x, sg in ((x0, 1), (x1, -1)): tranche(f, (x, max(y0, 0), 0), (x, y1, 0), (sg, 0, 0), 2 * VE, t=.8)
        if y0 > 0: tranche(f, (x0, y0, 0), (x1, y0, 0), (0, 1, 0), 2 * VE, t=.9)
        pierre_taillee(f, ((x0 + x1) / 2, y1 + .11, 0), (x1 - x0 + .5, .26, 2 * VE + .10), .95)                  # le linteau, d'une seule pierre
    for a, b, h in marches:                                               # quelques pierres encore posées sur la cassure
        if h > .05 and f.r.random() < .75: w = f.r.uniform(.20, .34); pierre_taillee(f, (f.r.uniform(a + w / 2, max(b - w / 2, a + w / 2 + .01)), h + .08, f.r.normal(0, .04)), (w, f.r.uniform(.14, .22), f.r.uniform(.24, .36)), f.r.uniform(.8, 1.1), f.r.uniform(-14, 14))
    return f


def pierre_taillee(f, c, taille, teinte=1., angle=0., penche=0.):
    """Un bloc aux coins usés."""
    g = f.r; t = np.array(taille) / 2; P = []
    for i in (-1, 1):
        for j in (-1, 1):
            for k in (-1, 1):
                q = np.array([i, j, k]) * t * g.uniform(.93, 1.03, 3); e = min(t) * g.uniform(.16, .34)
                P += [q - [i * e, 0, 0], q - [0, j * e, 0], q - [0, 0, k * e]]
    f.eclat(np.array(P) @ (rot('y', angle) @ rot('z', penche)).T + np.array(c), 'moellon', teinte, .95); return f


def profil(r, bas, haut, creux=None):
    """Une ligne de cassure : des marches de 30 à 60 cm de large. bas et haut : hauteur à gauche et à droite."""
    l = []; x = -1.5
    while x < 1.5 - 1e-6:
        b = min(x + r.uniform(.28, .56), 1.5); b = 1.5 if 1.5 - b < .2 else b; u = ((x + b) / 2 + 1.5) / 3; h = bas + (haut - bas) * u + r.normal(0, .16)
        if creux: h -= creux[1] * np.exp(-((u - creux[0]) / .20) ** 2)
        l.append((x, b, float(np.clip(round(h / .19) * .19, .19, 3.)))); x = b
    return l

def ruine(graine, bas, haut, trous=(), creux=None): f = Forme(graine); return vieux_mur(f, profil(f.r, bas, haut, creux), trous)
def plein(graine, trous=()): return vieux_mur(Forme(graine), [(-1.5, 1.5, 3.)], trous)


def creneaux():
    f = Forme(199); return vieux_mur(f, [(-1.5, -1.05, 1.25), (-1.05, -.45, .62), (-.45, .45, 1.25), (.45, 1.05, .62), (1.05, 1.5, 1.25)])


def contrefort():
    """Le pilier d'angle d'une tour : 3 m de haut, plus large en bas."""
    f = Forme(198); y = 0.
    while y < 2.98:
        h = min(f.r.uniform(.24, .36), 3. - y); w = .74 - .10 * y / 3; pierre_taillee(f, (0, y + h / 2, 0), (w * f.r.uniform(.96, 1.05), h * 1.01, w * f.r.uniform(.96, 1.05)), f.r.uniform(.84, 1.08), f.r.normal(0, 1.5)); y += h
    return f


def colonne(haut=3.6, chapiteau=True, graine=197):
    """Des tambours empilés, usés ; une base carrée et un chapiteau."""
    f = Forme(graine); pierre_taillee(f, (0, .11, 0), (1.05, .24, 1.05), .95); y = .22
    while y < haut - .01:
        h = min(f.r.uniform(.52, .74), haut - y); r0 = .37 - .05 * y / 3.6; an = np.linspace(0, 2 * np.pi, 37); rr = lambda r_: r_ * (1 - .035 * np.abs(np.sin(an * 8)))      # de fines cannelures
        dx, dz = f.r.normal(0, .012, 2); bords = [(y, r0 * .94), (y + .03, r0), (y + h - .03, r0 - .004), (y + h, r0 * .94)]; P = np.array([[np.cos(a) * r_ + dx, yy, np.sin(a) * r_ + dz] for yy, rb in bords for a, r_ in zip(an, rr(rb))]); N = np.array([[np.cos(a), q, np.sin(a)] for q in (-.7, 0, 0, .7) for a in an])
        U = np.array([[a / 6.283 * 2.5, yy / .95] for yy, _ in bords for a in an]); i = np.arange(3 * 37).reshape(3, 37)[:, :-1].ravel(); f.ajoute('moellon', P, N, U, np.stack([i, i + 37, i + 38, i, i + 38, i + 1], 1).ravel(), (*(f.r.uniform(.86, 1.06),) * 3, 1)); y += h
        k = len(P) // 4; c = np.array([dx, y, dz]); Q = np.vstack([c, P[-37:]]); j = np.arange(1, 37); f.ajoute('moellon', Q, np.tile([0, 1, 0], (38, 1)), Q[:, [0, 2]] / .95, np.stack([np.zeros(36, int), j + 1, j], 1).ravel(), (.9, .9, .9, 1))
    if chapiteau: pierre_taillee(f, (0, haut + .10, 0), (.86, .22, .86), 1.); pierre_taillee(f, (0, haut + .30, 0), (1.08, .20, 1.08), .95)
    return f


def eboulis(graine=196, n=34, rayon=1.5):
    """Un tas de pierres tombées, plus haut au milieu."""
    f = Forme(graine); g = f.r
    for k in range(n): a = g.uniform(0, 6.283); r_ = rayon * g.random() ** .7; t = g.uniform(.16, .46) * (1.15 - .5 * r_ / rayon); pierre_taillee(f, (np.cos(a) * r_, max(.46 * (1 - r_ / rayon), 0) * g.uniform(.4, 1.1) + t * .18, np.sin(a) * r_), (t * 1.25, t * .8, t), g.uniform(.78, 1.1), g.uniform(0, 360), g.uniform(-35, 35))
    return f


def autel():
    f = Forme(195); pierre_taillee(f, (0, .16, 0), (2.5, .34, 1.35), .95); pierre_taillee(f, (-.72, .56, 0), (.42, .5, .78), .9); pierre_taillee(f, (.72, .56, 0), (.42, .5, .78), .92); pierre_taillee(f, (0, .92, 0), (2.25, .24, 1.05), 1.05); return f


def monolithe(graine=194, haut=3.4):
    """Une grande pierre taillée, gravée de signes, plantée droite."""
    f = Forme(graine); g = f.r; y = 0.; P = []
    for yy, w, e in ((-.6, .62, .34), (.3, .66, .36), (haut * .55, .58, .30), (haut * .93, .44, .24), (haut, .30, .16)):
        for k in range(14): a = k / 14 * 6.283; c, s = np.cos(a), np.sin(a); m = (abs(c) ** 4 + abs(s) ** 4) ** -.25; P.append([c * m * w * g.uniform(.95, 1.03), yy + g.normal(0, .03), s * m * e * g.uniform(.94, 1.04)])
    f.eclat(np.array(P), 'pierre', 1.0, .55); return f


PORTE_ = [(-.62, .62, -1, 2.2)]; FENETRE_ = [(-.36, .36, 1.05, 2.15)]
MODELES = {'epave': epave, 'vieux_mur': lambda: plein(180), 'vieux_mur_porte': lambda: plein(181, PORTE_), 'vieux_mur_fenetre': lambda: plein(182, FENETRE_), 'ruine_a': lambda: ruine(183, 2.9, 1.3), 'ruine_b': lambda: ruine(184, 1.5, 2.8),
           'ruine_c': lambda: ruine(185, 1.2, .5), 'ruine_d': lambda: ruine(186, 2.7, 2.6, FENETRE_, (.8, .5)), 'ruine_e': lambda: ruine(187, .6, .9), 'ruine_porte': lambda: vieux_mur(Forme(188), [(-1.5, -1.1, 1.7), (-1.1, -.8, 2.3), (-.8, .9, 2.66), (.9, 1.2, 2.5), (1.2, 1.5, 2.9)], PORTE_),
           'creneaux': creneaux, 'contrefort': contrefort, 'colonne': colonne, 'colonne_cassee': lambda: colonne(1.5, False, 193), 'eboulis': eboulis, 'autel': autel, 'monolithe': monolithe}
if __name__ == '__main__':
    for n in sys.argv[1:] or MODELES: MODELES[n]().ecrit(n)
