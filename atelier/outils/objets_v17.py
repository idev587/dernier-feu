"""Les objets de la ferme (version 17) : mangeoire, abreuvoir, nichoir, poulailler, couveuse, caisse, œufs, lait, viande, cuir, foin…
   python3 objets_v17.py [noms]   → jeu/decor/betes/ (paquet betes.pck, avec les animaux)"""
import sys
import numpy as np
import objets as o
from objets import Forme, rot, tour, disque, poutre, boule, ruban, coussin, tas_de_graines, gerbe
o.D = '/home/claude/depot/jeu/decor/betes/'
PAILLE = np.array([.62, .47, .20])


def lueur(f, l, couleur=None):
    """La lueur (et la couleur) du dernier morceau brillant ajouté."""
    c = np.array(f.m['brillant'][3][-1]); c[:, 3] = l
    if couleur is not None: c[:, :3] = couleur
    f.m['brillant'][3][-1] = c


def brins(f, c, t, n, long=.16, ep=.0022, teinte=1.25, haut=.5):
    """Des brins de paille qui dépassent, dans une boîte de centre c et de demi-tailles t."""
    r = f.r
    for _ in range(n):
        p = np.array(c) + r.uniform(-1, 1, 3) * t; d = np.array([r.normal(), abs(r.normal()) * haut, r.normal()]); d /= np.linalg.norm(d); q = p + d * long * r.uniform(.5, 1.1); m = (p + q) / 2 + [0, .012, 0]; k = teinte * r.uniform(.75, 1.15); f.tube([p, m, q], ep, 3, 'paille', (k, k, k * .95, 1), .1)
    return f


def nid(f, c, rx, rz, ep=.05, n=90):
    """Une couronne de paille creusée au milieu."""
    a = np.linspace(0, 6.283, 30); f.tube(np.c_[c[0] + np.cos(a) * rx, np.full(30, c[1] + ep * .7), c[2] + np.sin(a) * rz], ep, 8, 'paille', (1.05, 1.05, 1., 1), .25, True); disque(f, 1, 0, 'paille', (.9, .9, .85, 1), 1, 24, .6) if 0 else None
    coussin(f, np.array([c[0], c[1] + min(.004, rx * .1), c[2]]), np.array([rx * .80, min(.022, rx * .18), rz * .80]), 'paille', .9, 11, 2.); return brins(f, (c[0], c[1] + ep, c[2]), np.array([rx * 1.05, ep * .6, rz * 1.05]), n, min(.11, rx * .7), min(.0022, rx * .016))


def mangeoire(plein=False):
    f = Forme(301)
    if plein:                                                       # ce qu'il y a dedans, montré seulement quand elle n'est pas vide
        coussin(f, np.array([0, .285, 0]), np.array([.80, .055, .215]), 'paille', .35, 16, 1.6); return brins(f, (0, .33, 0), np.array([.78, .02, .2]), 190, .17)
    for z in (-1, 1):
        for k, (y, e) in enumerate(((.20, .17), (.335, .245))): f.planche((-.90, y, z * e), (.90, y, z * e), .150, .030, (0, .45, z), .92)
        f.planche((-.92, .425, z * .275), (.92, .425, z * .275), .060, .050, (0, 1, 0), 1.05)
    f.planche((-.90, .135, 0), (.90, .135, 0), .32, .034, (0, 1, 0), .8)
    for x in (-1, 1):
        f.planche((x * .885, .22, -.17), (x * .885, .22, .17), .17, .036, (x, 0, 0), .95); f.planche((x * .885, .36, -.25), (x * .885, .36, .25), .13, .036, (x, 0, 0), 1.); poutre(f, (x * .78, 0, -.30), (x * .78, .40, .31), .070, .070, (0, 0, 1), .80); poutre(f, (x * .70, 0, .30), (x * .70, .40, -.31), .070, .070, (0, 0, 1), .80)
    poutre(f, (-.72, .10, 0), (.72, .10, 0), .060, .060, (0, 1, 0), .76); return f


def abreuvoir():
    """Une grande auge cerclée de fer. Le jeu ajoute l'eau entre y = .14 et y = .42."""
    f = Forme(302)
    for z in (-1, 1):
        for k, y in enumerate((.145, .285, .415)): f.planche((-.90, y, z * .275), (.90, y, z * .275), .142, .042, (0, 0, z), .88 - .05 * (k == 0))
        f.planche((-.94, .492, z * .285), (.94, .492, z * .285), .075, .030, (0, 1, 0), 1.05)
    for x in (-1, 1):
        for k, y in enumerate((.145, .285, .415)): f.planche((x * .895, y, -.27), (x * .895, y, .27), .142, .042, (x, 0, 0), .9)
        f.planche((x * .91, .492, -.31), (x * .91, .492, .31), .075, .030, (0, 1, 0), 1.05)
        for z in (-1, 1): poutre(f, (x * .76, 0, z * .22), (x * .76, .085, z * .22), .10, .10, (0, 0, 1), .76)
        for z in (-1, 1): f.planche((x * .45, .08, z * .3005), (x * .45, .49, z * .3005), .045, .006, (0, 0, z), 1., None, .001, 0, 'fer')
    f.planche((-.88, .095, 0), (.88, .095, 0), .54, .036, (0, 1, 0), .62); return f


def nichoir():
    """Deux nids sous un petit toit. La poule s'assoit à x = ±.24, y = .34."""
    f = Forme(303)
    for x in (-.46, .46):
        for z in (-.24, .24): poutre(f, (x, 0, z), (x, .92 if z < 0 else .74, z), .058, .058, (0, 0, 1), .80)
    for k in range(4): z = -.20 + k * .135; f.planche((-.47, .285, z), (.47, .285, z), .130, .028, (0, 1, 0), .85)
    for k in range(4): y = .36 + k * .14; f.planche((-.47, y, -.255), (.47, y, -.255), .136, .024, (0, 0, -1), .95)
    for x in (-.475, 0, .475):
        for k in range(3): y = .36 + k * .135; f.planche((x, y, -.24), (x, y, .22 - .02 * k), .130, .024, (1, 0, 0), .92)
    f.planche((-.48, .345, .245), (.48, .345, .245), .115, .026, (0, 0, 1), 1.02); f.planche((-.50, .715, .262), (.50, .715, .262), .060, .026, (0, 0, 1), .95)
    for k in range(5): x = -.50 + k * .25; f.planche((x, .965, -.34), (x, .775, .40), .245, .024, (0, 1, .25), f.r.uniform(.85, 1.05))
    for x in (-.24, .24): nid(f, (x, .305, .02), .165, .175, .040, 80)
    return f


def poulailler():
    """Une petite maison sur pilotis, avec sa rampe. La porte est devant (+z), la rampe touche terre à z = 1.55."""
    f = Forme(304); r = f.r; B, M, L, P = .52, 1.42, .92, .62                       # bas, haut des murs, demi-largeur, demi-profondeur
    for x in (-1, 1):
        for z in (-1, 1): poutre(f, (x * (L - .04), 0, z * (P - .04)), (x * (L - .04), M, z * (P - .04)), .085, .085, (0, 0, 1), .76)
        poutre(f, (x * (L - .04), B - .05, -P), (x * (L - .04), B - .05, P), .08, .08, (0, 1, 0), .76)
    for k in range(7): z = -P + .09 + k * .178; f.planche((-L, B, z), (L, B, z), .172, .030, (0, 1, 0), .82)
    n = 6
    for k in range(n):
        y = B + .09 + k * .150; f.planche((-L - .01, y, -P - .012), (L + .01, y, -P - .012), .150, .024, (0, .18, -1), .95)
        for x in (-1, 1): f.planche((x * (L + .012), y, -P - .01), (x * (L + .012), y, P + .01), .150, .024, (x, .18, 0), .95)
        for a, b in (((-L - .01, -.20), (.20, L + .01)) if k < 4 else ((-L - .01, L + .01),)): f.planche((a, y, P + .012), (b, y, P + .012), .150, .024, (0, .18, 1), .98)
    for z in (-1, 1):                                                                 # les pignons
        for k in range(4): w = L * (1 - (k + .5) / 4.3); f.planche((-w, M + .07 + k * .125, z * (P + .012)), (w, M + .07 + k * .125, z * (P + .012)), .125, .024, (0, .18, z), .92)
    a = np.arctan2(.56, L)
    for x in (-1, 1):                                                                 # le toit, en planches qui se recouvrent
        for k in range(5): t0 = k / 5; cx = x * (L + .16) * (1 - t0 - .10); cy = M + .60 - (L + .16) * (1 - t0 - .10) * .56 / L * 1.0 + .012 * k * .4; f.planche((cx, cy, -P - .20), (cx, cy, P + .20), .245, .022, (x * np.sin(a) * 1.15, np.cos(a), 0), r.uniform(.72, .92))
    poutre(f, (0, M + .625, -P - .22), (0, M + .625, P + .22), .11, .05, (0, 1, 0), .82)
    for x in (-.215, .215): poutre(f, (x, B, P + .028), (x, B + .62, P + .028), .045, .035, (0, 0, 1), 1.05)
    poutre(f, (-.25, B + .635, P + .030), (.25, B + .635, P + .030), .050, .040, (0, 1, 0), 1.05)
    f.ajoute('bois', [[-.2, B + .01, P - .02], [.2, B + .01, P - .02], [.2, B + .61, P - .02], [-.2, B + .61, P - .02]], np.tile([0, 0, 1.], (4, 1)), [[0, 0], [.1, 0], [.1, .1], [0, .1]], [0, 1, 2, 0, 2, 3], (.03, .026, .022, 1))           # dedans, il fait noir
    bas, haut = np.array([0, .03, 1.52]), np.array([0, B + .01, P + .02]); v = (haut - bas); nn = np.cross([1., 0, 0], v); nn /= np.linalg.norm(nn); nn *= np.sign(nn[1])
    f.planche(bas, haut, .34, .030, nn, .95)
    for k in range(7): c = bas + v * (.08 + .135 * k) + nn * .024; f.planche(c - [.155, 0, 0], c + [.155, 0, 0], .030, .018, nn, .75)
    brins(f, (0, B + .06, P - .02), np.array([.17, .02, .05]), 40, .12)
    for x in (-1, 1):                                                                 # une petite fenêtre à barreaux de chaque côté
        c = np.array([x * (L + .028), B + .55, 0.]); f.ajoute('bois', [c + [0, -.13, -.17], c + [0, -.13, .17], c + [0, .13, .17], c + [0, .13, -.17]], np.tile([x, 0, 0.], (4, 1)), [[0, 0], [.1, 0], [.1, .1], [0, .1]], [0, 1, 2, 0, 2, 3], (.04, .035, .03, 1))
        for dz in (-.18, .18): f.planche(c + [x * .012, -.16, dz], c + [x * .012, .16, dz], .04, .026, (x, 0, 0), 1.05)
        for dy in (-.145, .145): f.planche(c + [x * .012, dy, -.2], c + [x * .012, dy, .2], .04, .026, (x, 0, 0), 1.05)
        for dz in (-.08, 0, .08): f.rondin(c + [x * .008, -.14, dz], c + [x * .008, .14, dz], .010, .010, 6, 1, 'fer')
    return f


def couveuse():
    """Une caisse vitrée, pleine de paille, avec une lampe qui tient les œufs au chaud."""
    f = Forme(305)
    for x in (-.36, .36):
        for z in (-.25, .25): poutre(f, (x, 0, z), (x, .72, z), .050, .050, (0, 0, 1), .78)
    for z in (-1, 1):
        for y in (.20, .33): f.planche((-.38, y, z * .262), (.38, y, z * .262), .128, .024, (0, 0, z), .95)
    for x in (-1, 1):
        for y in (.20, .33, .46, .59): f.planche((x * .372, y, -.25), (x * .372, y, .25), .128, .024, (x, 0, 0), .92)
    for y in (.46, .59): f.planche((-.38, y, -.262), (.38, y, -.262), .128, .024, (0, 0, -1), .9)
    for k in range(3): z = -.18 + k * .18; f.planche((-.37, .145, z), (.37, .145, z), .172, .026, (0, 1, 0), .8)
    f.planche((-.40, .735, -.17), (.40, .735, -.17), .22, .026, (0, 1, 0), .95); f.planche((-.40, .735, .17), (.40, .735, .17), .22, .026, (0, 1, 0), .95); f.planche((-.40, .735, 0), (.40, .735, 0), .13, .026, (0, 1, 0), .9)
    f.planche((-.38, .405, .262), (.38, .405, .262), .032, .026, (0, 0, 1), 1.); f.planche((-.38, .69, .262), (.38, .69, .262), .05, .026, (0, 0, 1), 1.)
    f.ajoute('vitre', [[-.35, .42, .262], [.35, .42, .262], [.35, .67, .262], [-.35, .67, .262]], np.tile([0, 0, 1.], (4, 1)), [[0, 0], [1, 0], [1, 1], [0, 1]], [0, 1, 2, 0, 2, 3], (.85, .9, .9, .12))
    coussin(f, np.array([0, .215, 0]), np.array([.33, .05, .22]), 'paille', .3, 12, 1.8); brins(f, (0, .28, 0), np.array([.3, .02, .2]), 80, .12)
    tour(f, [(.001, .700), (.030, .700), (.034, .675), (.075, .630)], 'fer', 24); boule(f, np.array([0, .636, 0]), .030, np.array([1.0, .62, .22]), 'brillant', 2); lueur(f, 2.2); return f


def caisse(pleine=False):
    """Une caisse à claire-voie, pour emporter une bête."""
    f = Forme(306); s = .30
    for x in (-1, 1):
        for z in (-1, 1): poutre(f, (x * s, 0, z * s * .72), (x * s, .46, z * s * .72), .034, .034, (0, 0, 1), .78)
        for y in (.03, .165, .30, .435): f.planche((x * (s + .016), y, -s * .76), (x * (s + .016), y, s * .76), .058, .014, (x, 0, 0), .98)
    for z in (-1, 1):
        for y in (.03, .165, .30, .435): f.planche((-s * 1.06, y, z * (s * .72 + .020)), (s * 1.06, y, z * (s * .72 + .020)), .058, .014, (0, 0, z), .98)
    for k in range(6): x = -s + .05 + k * .1; f.planche((x, .468, -s * .76), (x, .468, s * .76), .066, .014, (0, 1, 0), 1.); f.planche((x, .008, -s * .74), (x, .008, s * .74), .095, .014, (0, 1, 0), .8)
    t = np.linspace(0, np.pi, 14)
    for x in (-1, 1): f.tube(np.c_[np.full(14, x * (s + .03)), .335 + .055 * np.sin(t) * -1, np.cos(t) * .09], .010, 7, 'corde', (.9, .85, .75, 1), .05)
    coussin(f, np.array([0, .035, 0]), np.array([.25, .022, .17]), 'paille', .2, 9, 2.); brins(f, (0, .06, 0), np.array([.24, .015, .16]), 60, .10)
    if pleine:                                                       # une forme de plumes et de poils, derrière les planches
        coussin(f, np.array([.02, .215, 0]), np.array([.205, .155, .145]), 'toile', .85, 14, 3., (.62, .36, .20, 1)); boule(f, np.array([-.15, .33, .10]), .012, np.array([.02, .015, .012]), 'brillant', 2)
    return f


def un_oeuf(f, c, M=np.eye(3), couleur=(.66, .43, .27), taille=1., taches=0):
    """La vraie forme d'un œuf : un bout plus pointu que l'autre."""
    t = np.linspace(0, np.pi, 17); y = -np.cos(t); ra = np.sin(t) * (1 - .17 * y); q = np.c_[ra * .0215, y * .0285] * taille; k = f.r.uniform(.92, 1.08); tour(f, q, 'fruit', 26, (1, 1), (couleur[0] * k, couleur[1] * k, couleur[2] * k, 1), np.asarray(M) @ np.eye(3), c)
    for _ in range(taches):
        a = f.r.uniform(0, 6.283); h = f.r.uniform(-.8, .8); s = np.sqrt(1 - h * h) * (1 - .17 * h) * .0210 * taille; p = np.array([np.cos(a) * s, h * .0278 * taille, np.sin(a) * s]); boule(f, np.asarray(c) + np.asarray(M) @ p, np.array([.0013, .0013, .0013]) * taille * f.r.uniform(.5, 1.3), np.array([.20, .10, .055]), 'fruit', 1)
    return f


def oeufs(taches=0, couleurs=((.66, .43, .27), (.72, .52, .36), (.80, .74, .64))):
    f = Forme(307); nid(f, (0, 0, 0), .062, .062, .013, 50)
    for (x, z, a), c in zip(((-.021, .014, 20), (.024, .012, 140), (.002, -.026, 260)), couleurs): un_oeuf(f, np.array([x, .030, z]), rot('y', a) @ rot('x', 74), c, 1., taches)
    return f


def oeuf_seul(): return un_oeuf(Forme(308), np.array([0, .0215, 0]), rot('x', 78))


def feconde():
    f = Forme(309); nid(f, (0, 0, 0), .050, .050, .013, 60); un_oeuf(f, np.array([0, .046, 0]), rot('z', 12), (.78, .62, .46), 1.5, 46); return f


def lait():
    f = Forme(310); b = [(.001, .002), (.040, .002), (.046, .009), (.0465, .088), (.041, .108), (.0235, .134), (.0215, .150)]; tour(f, b, 'brillant', 36, (1, 1), (.86, .84, .78, .06)); tour(f, [(.0215, .149), (.0255, .152), (.0262, .162), (.0215, .166)], 'verre', 28, (1, 1), (.42, .48, .47, .01)); f.rondin((0, .156, 0), (0, .182, 0), .0195, .0210, 14, 2, 'bois', 0, 1.1)
    a = np.linspace(0, 6.283 * 2, 60); f.tube(np.c_[np.cos(a) * .0250, .139 + a * .0006, np.sin(a) * .0250], .0021, 5, 'corde', (.95, .9, .8, 1), .03); return f


def beurre():
    f = Forme(311); f.planche((-.085, .006, 0), (.085, .006, 0), .115, .012, (0, 1, 0), .9); coussin(f, np.array([-.012, .034, 0]), np.array([.052, .0225, .032]), 'brillant', .10, 12, 1., (.88, .62, .17, .02)); coussin(f, np.array([.055, .031, .004]), np.array([.0045, .019, .030]), 'brillant', .10, 8, 1., (.92, .67, .20, .02)); return f


def fromage():
    f = Forme(312); a0, a1 = .55, 6.283; n = 46; a = np.linspace(a0, a1, n); R, H = .085, .052; cr, pa = (.80, .52, .15, 1), (.90, .72, .30, 1)
    y = np.array([.0, .004, H / 2, H - .004, H]); ra = np.array([R - .005, R, R + .0018, R, R - .005]); P = np.stack([np.cos(a)[None] * ra[:, None], np.repeat(y[:, None], n, 1), np.sin(a)[None] * ra[:, None]], -1); N = np.stack([np.cos(a)[None] * np.ones((5, 1)), np.repeat(np.array([-.5, 0, 0, 0, .5])[:, None], n, 1), np.sin(a)[None] * np.ones((5, 1))], -1)
    i = (np.arange(4)[:, None] * n + np.arange(n - 1)[None]).ravel(); f.ajoute('fruit', P.reshape(-1, 3), N.reshape(-1, 3), np.zeros((5 * n, 2)), np.c_[i, i + n, i + n + 1, i, i + n + 1, i + 1].ravel(), cr)
    for yy, s in ((H, 1), (0, -1)): q = np.vstack([[0, yy, 0], np.c_[np.cos(a) * (R - .005), np.full(n, yy), np.sin(a) * (R - .005)]]); j = np.arange(1, n); I = np.c_[0 * j, j + 1, j] if s > 0 else np.c_[0 * j, j, j + 1]; f.ajoute('fruit', q, np.tile([0, s, 0.], (n + 1, 1)), np.zeros((n + 1, 2)), I.ravel(), cr if s < 0 else (.86, .60, .20, 1))
    for an, s in ((a0, -1), (a1, 1)):
        d = np.array([np.cos(an), 0, np.sin(an)]); nn = np.array([-np.sin(an), 0, np.cos(an)]) * s; nn = nn; q = np.array([[0, 0, 0], d * (R - .002), d * (R - .002) + [0, H, 0], [0, H, 0]]); I = [0, 1, 2, 0, 2, 3]; k = np.cross(q[1] - q[0], q[2] - q[0]) @ nn; f.ajoute('fruit', q, np.tile(nn, (4, 1)), np.zeros((4, 2)), I if k > 0 else I[::-1], pa)
        for _ in range(9): u, v = f.r.uniform(.15, .9), f.r.uniform(.15, .85); boule(f, d * (R * u) + np.array([0, H * v, 0]) + nn * .0006, np.array([.005, .005, .005]) * f.r.uniform(.5, 1.2) * np.array([1, 1, 1]), np.array([.62, .44, .13]), 'fruit', 1)
    return f


def nuage(p, pas, graine):
    """Un bruit doux dans l'espace, entre -1 et 1."""
    r = np.random.default_rng(graine); q = np.asarray(p) / pas; i = np.floor(q).astype(int); t = q - i; t = t * t * (3 - 2 * t); g = r.uniform(-1, 1, (32, 32, 32)); v = 0
    for c in range(8): o = np.array([c & 1, c >> 1 & 1, c >> 2]); j = (i + o) % 32; v = v + g[j[:, 0], j[:, 1], j[:, 2]] * np.prod(np.where(o, t, 1 - t), 1)
    return v


def chair_sculptee(f, d, bas, haut, pas, couleur, creux=.0):
    """Une peau autour d'une forme (d : la distance à la forme), avec une couleur par point (0 à 1)."""
    from skimage.measure import marching_cubes
    g = np.stack(np.meshgrid(*[np.arange(bas[k], haut[k], pas) for k in range(3)], indexing='ij'), -1); P, F, _, _ = marching_cubes(d(g.reshape(-1, 3)).reshape(g.shape[:3]), 0., spacing=(pas,) * 3); P = P + np.array(bas)
    e = pas * .5; N = np.stack([d(P + np.eye(3)[k] * e) - d(P - np.eye(3)[k] * e) for k in range(3)], 1)
    if (np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]) * N[F[:, 0]]).sum() < 0: F = F[:, ::-1]
    f.ajoute('brillant', P, N, np.zeros((len(P), 2)), F.ravel(), np.c_[couleur(P), np.zeros(len(P))])


def melange(a, b, t): t = np.clip(t, 0, 1)[:, None]; return np.asarray(a) * (1 - t) + np.asarray(b) * t
def doux(a, b, k): h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k / 4


def viande(cuite=False):
    """Une côte : la noix persillée, son gras jauni sur le bord, son os."""
    f = Forme(313); H = .0115
    def bord(p):                                                       # distance au bord de la tranche, vue de dessus (négative dedans)
        a = np.arctan2(p[:, 2], p[:, 0]); g = .088 * (1 + .17 * np.cos(a - .6) + .11 * np.cos(2 * a + .4) + .035 * np.cos(3 * a) + .012 * np.sin(7 * a + 1)); return (np.hypot(p[:, 0] / 1.15, p[:, 2]) - g)
    def d(p):
        b = bord(p); h = H * (1 - .16 * np.exp(-((b + .011) / .004) ** 2)) + .0011 * nuage(p, .013, 3) + .0016 * nuage(p, .035, 4); y = np.abs(p[:, 1] - .016) - h; q = np.maximum(np.stack([b + .006, y + .006], 1), 0); return np.hypot(q[:, 0], q[:, 1]) + np.minimum(np.maximum(b + .006, y + .006), 0) - .006
    def coul(p):
        b = bord(p); q = p * np.array([1, .35, 1]); tordu = q + .010 * np.stack([nuage(q, .028, 5), 0 * b, nuage(q, .028, 6)], 1)
        veine = np.clip(1 - np.abs(nuage(tordu, .017, 7)) * 9, 0, 1) * np.clip(nuage(q, .030, 8) * 2.2 + .55, 0, 1); coin = np.clip(1 - np.abs(nuage(tordu, .046, 9)) * 13, 0, 1); ton = 1 + .22 * nuage(q, .020, 10) + .16 * nuage(q, .006, 11)
        maigre = melange((.155, .060, .028), (.245, .105, .045), nuage(q, .022, 12) * .5 + .5) if cuite else melange((.230, .026, .024), (.330, .052, .043), nuage(q, .022, 12) * .5 + .5)
        gras = np.tile((.46, .27, .105) if cuite else (.62, .47, .34), (len(p), 1)); c = melange(maigre, gras, np.maximum(veine * .72, coin * .85)); c = melange(c, gras * .96, (b + .0125 + .003 * nuage(q, .02, 13)) / .0025) * ton[:, None]
        if cuite:
            s = (p[:, 0] + p[:, 2] * .28) / .030; raie = np.exp(-((s - np.round(s)) / .115) ** 2) * (p[:, 1] > .016) * np.clip(1.15 + nuage(q, .018, 14), 0, 1); c = melange(c, (.028, .014, .009), raie * .88)
        return c
    chair_sculptee(f, d, (-.140, -.002, -.125), (.140, .036, .125), .0029, coul)
    os_ = np.array([-.064, 0, .030]); tour(f, [(.0135, .001), (.0150, .004), (.0152, .0285), (.0135, .0305), (.0075, .0300), (.0070, .024)], 'brillant', 24, (1, 1), (.50, .38, .24, 0) if cuite else (.66, .56, .44, 0), np.eye(3), os_); tour(f, [(.0072, .0275), (.0040, .0285), (.0005, .0287)], 'brillant', 16, (1, 1), (.20, .08, .04, 0) if cuite else (.42, .15, .11, 0), np.eye(3), os_); return f


def volaille(rotie=False):
    """Une poule prête à cuire : poitrine, cuisses repliées, ailes contre le corps."""
    f = Forme(314)
    def ell(p, c, t, lac=0., pen=0.):
        M = rot('y', lac) @ rot('z', pen); q = (p - np.array(c)) @ M; t = np.array(t); k0 = np.linalg.norm(q / t, axis=1); k1 = np.linalg.norm(q / t ** 2, axis=1); return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
    def d(p):
        z = np.abs(p[:, 2]); q = np.c_[p[:, 0], p[:, 1], z]
        v = ell(p, (-.004, .050, 0), (.084, .047, .050)); v = doux(v, ell(p, (-.036, .064, 0), (.052, .040, .047)), .020); v = v + .0042 * np.exp(-(z / .0042) ** 2) * np.clip((p[:, 1] - .07) / .02, 0, 1)      # le creux du bréchet
        v = doux(v, ell(q, (.040, .045, .046), (.046, .027, .0235), 18, 20), .010); v = doux(v, ell(q, (.082, .061, .044), (.030, .0135, .0130), -8, 30), .012); v = doux(v, ell(q, (.108, .077, .041), (.011, .0115, .0115)), .010)
        v = doux(v, ell(q, (-.046, .055, .050), (.034, .013, .012), -14, -12), .008); v = doux(v, ell(q, (-.026, .047, .060), (.030, .010, .0085), 12, 10), .007); v = doux(v, ell(p, (-.084, .060, 0), (.022, .016, .017)), .016)
        return v + .0009 * nuage(p, .012, 21) + .0005 * nuage(p, .0052, 22)
    def coul(p):
        q = p.copy(); q[:, 2] = np.abs(q[:, 2]); n1, n2, n3 = nuage(p, .030, 23), nuage(p, .011, 24), nuage(p, .0048, 25); haut = np.clip((p[:, 1] - .045) / .05, 0, 1); e = .006; creux = np.clip(-(d(p + np.array([0, e, 0])) - e * .2) / e, 0, 1)
        if rotie:
            c = melange((.50, .235, .062), (.235, .078, .018), haut * .55 + n1 * .5 + n2 * .28); c = melange(c, (.060, .022, .010), np.clip((p[:, 0] - .098) / .012, 0, 1) * .8 + np.clip(n2 * 1.6 - .75, 0, 1) * .5)
        else:
            c = melange((.66, .47, .345), (.60, .36, .265), .45 + n1 * .6 + n2 * .25); c = melange(c, (.52, .22, .17), np.clip((p[:, 0] - .095) / .016, 0, 1) * .6)
        return c * (1 + .10 * n3 + .06 * n2)[:, None] * (1 - .30 * creux)[:, None]
    chair_sculptee(f, d, (-.112, -.002, -.080), (.124, .112, .080), .0032, coul)
    for z in (-1, 1): boule(f, np.array([.119, .083, z * .041]), np.array([.0058, .0052, .0052]), np.array([.62, .54, .42]), 'brillant', 2)
    return f


def cuir():
    f = Forme(315); r = f.r
    for k in range(3): coussin(f, np.array([0, .010 + .0195 * k, 0]), np.array([.092 - .004 * k, .0105, .066 - .003 * k]), 'toile', .18, 12, 4.5, (.74 - .05 * k, .36, .16, 1))
    for z in (-.030, .030): a = np.linspace(0, 6.283, 40); f.tube(np.c_[np.cos(a) * .096, .031 + np.sin(a) * .034, np.full(40, z)], .0028, 5, 'corde', (.8, .72, .6, 1), .03, True)
    return f


def plume():
    f = Forme(316)
    for k, (a, x, c, l) in enumerate(((-24, -.02, (.42, .17, .06), .19), (6, .004, (.80, .74, .64), .21), (34, .03, (.11, .085, .075), .18))):
        t = np.linspace(0, 1, 13); p = np.c_[x + 0 * t, .006 + .004 * k + .020 * np.sin(t * 2.6), (t - .5) * l]; w = .022 * np.sqrt(np.clip(np.sin(np.clip((t - .14) / .86, 0, 1) * np.pi * .93 + .05), 0, 1)) * (t > .1); M = rot('y', a); ruban(f, p @ M.T, w, c, None); q = p.copy(); q[:, 1] += .0012; f.tube((q @ M.T)[:12], np.linspace(.0018, .0006, 12), 5, 'fruit', (.72, .62, .48, 1))
    return f


def foin():
    """Une botte de foin serrée par deux ficelles."""
    f = Forme(317); coussin(f, np.array([0, .062, 0]), np.array([.125, .060, .078]), 'paille', .12, 16, 5.); brins(f, (0, .062, 0), np.array([.122, .058, .076]), 230, .050, .0011, 1.25, .2)
    for x in (-.055, .055): a = np.linspace(0, 6.283, 50); s = np.stack([np.cos(a), np.sin(a)], 1); s = s / np.maximum(np.abs(s).max(1, keepdims=True), 1e-6) * .96 + s * .06; f.tube(np.c_[np.full(50, x), .062 + s[:, 1] * .062, s[:, 0] * .080], .0024, 5, 'corde', (.9, .8, .6, 1), .03, True)
    return f


def grain():
    f = Forme(318); f.pose(tas_de_graines((.66, .44, .15), (.0085, .0045, .0055), 40, 61)); f.pose(tas_de_graines((.80, .56, .09), (.0075, .0055, .0065), 26, 62), rot('y', 50), (.010, .008, .004)); f.pose(tas_de_graines((.20, .13, .08), (.0055, .0038, .0045), 18, 63), rot('y', 120), (-.008, .010, -.006)); return f


def appat():
    f = Forme(319); brins(f, (0, .016, 0), np.array([.05, .014, .05]), 110, .085, .0014, 1.2, .25)
    for k in range(34): a = k * 2.4; q = .050 * np.sqrt((k + .5) / 34); boule(f, np.array([np.cos(a) * q, .026 + .016 * (1 - q / .05), np.sin(a) * q]), .0078 * f.r.uniform(.85, 1.15), np.array([.040, .020, .085]) * f.r.uniform(.7, 1.4), 'brillant', 1); lueur(f, .05)
    return f


def oeuf_plat():
    f = Forme(320); f.pose(o.scan('polyhaven-models-food-and-kitchen/wooden_bowl_02', .20, 'bol')[0], np.diag([1, .45, 1])); lo, hi = f.bornes(); y = .030; a = np.linspace(0, 6.283, 49); R = .060 * (1 + .09 * np.sin(3 * a + 1) + .05 * np.sin(5 * a))
    for s, h, c in ((1., 0, (.80, .74, .60)), (.90, .003, (.92, .90, .84)), (.55, .0045, (.94, .92, .87))): q = np.vstack([[0, y + h + .001, 0], np.c_[np.cos(a) * R * s, np.full(49, y + h), np.sin(a) * R * s]]); j = np.arange(1, 49); f.ajoute('brillant', q, np.tile([0, 1., 0], (50, 1)), np.zeros((50, 2)), np.c_[0 * j, j + 1, j].ravel(), (*c, 0))
    boule(f, np.array([.006, y + .006, -.004]), np.array([.022, .0115, .022]), np.array([.95, .45, .03]), 'brillant', 3); lueur(f, .05); return f


def omelette():
    f = Forme(321); f.pose(o.scan('polyhaven-models-food-and-kitchen/wooden_bowl_02', .20, 'bol')[0], np.diag([1, .45, 1])); a = np.linspace(0, np.pi, 24); u = np.linspace(-1, 1, 13); P = np.array([[np.cos(t) * .075 * (1 - .15 * abs(v)), .030 + .020 * np.sin(t) ** .6 * (1 - v * v) ** .5 + .004, -.03 + np.sin(t) * .070 * (v * .5 + .5)] for t in a for v in u]); i = (np.arange(23)[:, None] * 13 + np.arange(12)[None]).ravel(); I = np.c_[i, i + 1, i + 14, i, i + 14, i + 13]; n = o.normales(P, I); n = -n if n[:, 1].mean() < 0 else n; k = np.cross(P[I[:, 1]] - P[I[:, 0]], P[I[:, 2]] - P[I[:, 0]])[:, 1].mean(); f.ajoute('brillant', P, n, np.zeros((len(P), 2)), (I if k > 0 else I[:, ::-1]).ravel(), (.95, .60, .10, 0))
    for _ in range(26): t, v = f.r.uniform(.3, 2.8), f.r.uniform(-.8, .8); c = np.array([np.cos(t) * .070, .036 + .020 * np.sin(t) ** .6 * (1 - v * v) ** .5, -.03 + np.sin(t) * .068 * (v * .5 + .5)]); boule(f, c, np.array([.004, .0012, .0022]), np.array([(.10, .24, .04), (.55, .22, .03)][f.r.integers(2)]), 'fruit', 1, rot('y', f.r.uniform(0, 180)))
    return f


def crepes():
    f = Forme(322); r = f.r
    for k in range(7): R = .088 * r.uniform(.95, 1.04); c = np.array([r.normal() * .002, .005 + .0075 * k, r.normal() * .002]); t = r.uniform(.9, 1.1); tour(f, [(R * .1, -.0034), (R * .96, -.0034), (R, 0), (R * .96, .0034), (.001, .0034)], 'pain', 44, (.12, 2.), (1.20 * t, 1.0 * t, .74 * t, 1), rot('y', r.uniform(0, 360)), c)
    coussin(f, np.array([.004, .062, 0]), np.array([.016, .0065, .014]), 'brillant', .15, 9, 1., (.92, .68, .22, .02)); return f


def flan():
    f = Forme(323); tour(f, [(.001, .0), (.070, .0), (.066, .012), (.052, .050), (.046, .054), (.001, .055)], 'brillant', 44, (1, 1), (.88, .66, .30, 0)); tour(f, [(.0525, .049), (.047, .0552), (.001, .0562)], 'brillant', 44, (1, 1), (.32, .10, .015, 0))
    for a in np.linspace(0, 6.283, 9)[:-1]: f.tube([(np.cos(a) * .047, .054, np.sin(a) * .047), (np.cos(a) * .0565, .038 + .004 * np.sin(a * 3), np.sin(a) * .0565), (np.cos(a) * .0625, .020 + .006 * np.cos(a * 5), np.sin(a) * .0625)], [.006, .0045, .003], 7, 'brillant', (.34, .11, .018, 0))
    tour(f, [(.001, .0005), (.088, .0005), (.094, -.002), (.090, -.004)], 'brillant', 44, (1, 1), (.36, .12, .02, 0)); return f


def cloche():
    """Une cloche de vache en laiton, avec son battant et sa lanière."""
    f = Forme(324); M = np.diag([1., 1., .68]); tour(f, [(.050, 0), (.0515, .003), (.049, .012), (.044, .040), (.040, .066), (.034, .082), (.020, .092), (.001, .094)], 'laiton', 44, (.3, 2.), (1, 1, 1, 1), M); tour(f, [(.046, .002), (.040, .040), (.030, .080)], 'laiton', 32, (.3, 2.), (.35, .33, .30, 1), M)
    f.tube([(0, .070, 0), (0, .020, .004), (0, -.004, .006)], [.003, .003, .0075], 8, 'fer'); t = np.linspace(0, np.pi, 18); f.tube(np.c_[np.cos(t) * .020, .090 + np.sin(t) * .022, 0 * t], .0042, 8, 'laiton'); a = np.linspace(-2.6, 2.6, 34); ruban(f, np.c_[np.sin(a) * .050, .165 + np.cos(a) * .058, 0 * a], .0125, (.20, .085, .035), (0, 0, 1)); return f


TOUT = {'mangeoire': mangeoire, 'mangeoire_pleine': lambda: mangeoire(True), 'abreuvoir': abreuvoir, 'nichoir': nichoir, 'poulailler': poulailler, 'couveuse': couveuse, 'ob_caisse': caisse, 'ob_caisse_pleine': lambda: caisse(True), 'ob_oeuf': oeufs, 'ob_oeuf_seul': oeuf_seul, 'ob_oeuf_feconde': feconde,
        'ob_lait': lait, 'ob_beurre': beurre, 'ob_fromage': fromage, 'ob_viande': viande, 'ob_steak': lambda: viande(True), 'ob_volaille': volaille, 'ob_poulet_roti': lambda: volaille(True), 'ob_cuir': cuir, 'ob_plume': plume, 'ob_foin': foin, 'ob_grain': grain, 'ob_appat': appat,
        'ob_oeuf_plat': oeuf_plat, 'ob_omelette': omelette, 'ob_crepes': crepes, 'ob_flan': flan, 'ob_cloche': cloche}
if __name__ == '__main__':
    for n, g in TOUT.items():
        if sys.argv[1:] and n not in sys.argv[1:]: continue
        f = g(); k = {'ob_appat': 1., 'couveuse': 1., 'ob_steak': .66, 'ob_viande': .62, 'ob_volaille': .48, 'ob_poulet_roti': .62, 'ob_lait': .34, 'ob_beurre': .42, 'ob_flan': .42, 'ob_oeuf_plat': .42}.get(n, .60)
        for mat, e in (('brillant', k), ('fruit', .70 if n in ('ob_oeuf', 'ob_oeuf_seul', 'ob_oeuf_feconde', 'ob_grain', 'ob_fromage') else 1.)):
            if mat in f.m: f.m[mat][3] = [np.array(c) * [e, e, e, 1] for c in f.m[mat][3]]
        f.ecrit(n)
