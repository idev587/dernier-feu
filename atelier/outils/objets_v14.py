"""La suite des objets (version 14) : mortier, établi, baril, remèdes, cristaux, métal d'étoile, longue-vue, huître, météorite.
   python3 objets_v14.py [noms | images]   (mêmes repères que objets.py)
   Matière « brillant » : couleur et lueur (canal alpha) écrites dans les sommets. « etoile » : la pierre du ciel, veinée de bleu."""
import sys
import numpy as np
from PIL import Image
import objets as o
from objets import Forme, rot, tour, disque, poutre, boule, ficelle, ficelle_x, ruban, croise, manche, D, TUILE


def image_etoile():
    """Un métal noir bleuté, comme une météorite polie, traversé de veines claires qui brillent."""
    from scipy.ndimage import gaussian_filter
    r = np.random.default_rng(31); n = 512; b = lambda s: (lambda x: (x - x.mean()) / x.std())(gaussian_filter(r.normal(size=(n, n)), s, mode='wrap')); fin, moyen, grand = b(1.3), b(6), b(28)
    v = np.exp(-(b(20) / .085) ** 2) * (b(26) > -.5); w = np.exp(-(b(11) / .055) ** 2) * (b(22) > .35); veine = np.clip(gaussian_filter(v + .8 * w, .8) * 1.35, 0, 1)[..., None]; h = .9 * moyen + 1.4 * grand + .3 * fin
    c = (.105 + .018 * moyen + .012 * fin)[..., None] * np.array([.86, .98, 1.28]); c = c * (1 - veine) + np.array([.30, .78, 1.]) * (.85 + .1 * fin[..., None]) * veine; Image.fromarray(np.uint8(np.clip(c, 0, 1) ** (1 / 1.5) * 255)).save(D + 'etoile_couleur.webp', quality=92)
    gx = np.roll(h, 1, 1) - np.roll(h, -1, 1); gy = np.roll(h, -1, 0) - np.roll(h, 1, 0); Image.fromarray(np.uint8(np.dstack([np.clip(.5 + gx * .20, 0, 1), np.clip(.5 + gy * .20, 0, 1), np.clip(.36 + .05 * moyen - .10 * veine[..., 0], .15, 1)]) * 255)).save(D + 'etoile_relief.webp', quality=93)


def boule_douce(f, c, t, couleur, n=2): boule(f, np.asarray(c, float), t, couleur[:3], 'brillant', n); l = f.m['brillant']; l[3][-1] = np.tile(np.r_[couleur, [0.] * (4 - len(couleur))].astype(np.float32), (len(l[3][-1]), 1))


def cristal(f, base, vers, lg, r, couleur, cotes=6):
    """Un prisme à six faces, taillé en pointe."""
    d = np.asarray(vers, float); d /= np.linalg.norm(d); u = np.cross(d, [.3, .1, 1]); u /= np.linalg.norm(u); v = np.cross(d, u); a = np.arange(cotes) / cotes * 6.283 + f.r.uniform(0, 1); k = f.r.uniform(.82, 1.15, cotes)[:, None]; an = (u * np.cos(a)[:, None] + v * np.sin(a)[:, None]) * k; b = np.asarray(base, float); bas = b + an * r * .82; haut = b + d * lg * .74 + an * r; bout = b + d * lg + (u * .1 + v * .05) * r; T, C = [], []
    for i in range(cotes):
        j = (i + 1) % cotes; e = f.r.uniform(.72, 1.25); T += [[bas[i], bas[j], haut[j]], [bas[i], haut[j], haut[i]], [haut[i], haut[j], bout]]; C += [np.r_[np.array(couleur[:3]) * e, couleur[3]]] * 2 + [np.r_[np.clip(np.array(couleur[:3]) * e * 1.35, 0, 1), couleur[3] * 1.3]]
    T = np.array(T); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); faux = ((T.mean(1) - (b + d * lg * .4)) * n).sum(1) < 0; T[faux] = T[faux][:, ::-1]; f.facettes('brillant', T, np.zeros((len(T), 3, 2)), np.array(C))


def eventail(f, o_, M, R, creux, dehors, dedans, cotes=22, rangs=9):
    """Une demi-coquille nervurée, côté bombé vers le haut. dehors, dedans : couleurs."""
    u = np.linspace(.04, 1, rangs)[:, None]; v = np.linspace(-1.25, 1.25, cotes)[None]; ner = 1 + .045 * np.cos(np.linspace(0, 2 * np.pi * 9, cotes))[None] * u; bord = 1 + .04 * np.cos(np.linspace(0, 2 * np.pi * 9, cotes))[None]; X = np.sin(v) * u * R * bord; Z = -np.cos(v) * u * R * bord * .92; Y = np.sin(np.pi * u ** .72 * .92) * creux * ner * np.cos(v * .55); P = np.stack([X, np.broadcast_to(Y, X.shape), Z], -1)
    i = np.arange((rangs - 1) * cotes).reshape(rangs - 1, cotes)[:, :-1].ravel(); I = np.c_[i, i + 1, i + cotes + 1, i, i + cotes + 1, i + cotes]
    for sens, coul, mat in ((1, dehors, 'fruit'), (-1, dedans, 'brillant')):
        Q = P.reshape(-1, 3) - np.array([0, .0016 if sens < 0 else 0, 0]); T = Q[I.reshape(-1, 3)]; n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); N = np.zeros_like(Q); [np.add.at(N, I.reshape(-1, 3)[:, k], n) for k in range(3)]; N *= sens * np.sign(N[:, 1].sum()); ban = (.78 + .22 * np.cos(u * 26)) * np.ones_like(X); c = np.clip(np.asarray(coul[:3]) * ban.reshape(-1, 1), 0, 1); f.ajoute(mat, Q @ np.asarray(M).T + o_, N @ np.asarray(M).T, np.zeros((len(Q), 2)), I if sens > 0 else I[:, ::-1], np.c_[c, np.full(len(c), coul[3] if len(coul) > 3 else (1. if mat == 'fruit' else 0.))])


# ---------------------------------------------------------------- ce qu'on construit
def mortier():
    """Un bol de pierre sur une bille de bois, son pilon posé dedans. Le bord est à y = .62."""
    f = Forme(120); r = f.r; f.rondin((0, -.10, 0), (.005, .33, 0), .245, .225, 22, 5, 'ecorce', .03, 1., True, .8); ficelle(f, .20, .255, .238, .238, 3, 0, .012)
    prof = [(.075, .325), (.105, .335), (.112, .360), (.128, .385), (.176, .440), (.205, .510), (.214, .585), (.216, .608), (.205, .622)]; tour(f, prof, 'pierre', 34, (.35, 3.), (1.02, 1., .97, 1), creux=.018, nb=17); tour(f, [(.205, .622), (.186, .612), (.178, .560), (.150, .490), (.100, .435), (.045, .415), (.001, .412)], 'pierre', 34, (.35, 3.), (.72, .70, .68, 1))
    for _ in range(46): a = r.uniform(0, 6.283); q = .10 * np.sqrt(r.random()); f.eclat([np.array([np.cos(a) * q, .432 + .35 * q * q / .1 + r.uniform(0, .010), np.sin(a) * q]) + r.normal(0, .0060, 3) for _ in range(9)], 'fruit', 1.); l = f.m['fruit']; l[3][-1] = np.tile(np.r_[np.array([.13, .20, .05]) * r.uniform(.6, 1.6), 1.].astype(np.float32), (len(l[3][-1]), 1))
    a, b = np.array([-.030, .440, .020]), np.array([.225, .820, -.110]); f.rondin(a, a + (b - a) * .30, .040, .032, 14, 4, 'pierre', .03, .92, True, .3); f.rondin(a + (b - a) * .28, b, .0225, .0265, 12, 4, 'ecorce', .05, 1.05, True, .25); boule(f, a, (.041, .036, .041), (.5, .49, .47), 'fruit', 2); return f


def etabli():
    """Un gros établi : plateau épais, étau, enclume, et les outils accrochés au fond. Le dessus est à y = .90."""
    f = Forme(121); r = f.r
    for k in range(4): z = -.27 + k * .18; f.planche((-.95, .865, z), (.95, .865, z), .176, .075, (0, 1, 0), .96)
    for x in (-.80, .80):
        for z in (-.26, .26): poutre(f, (x, -.05, z), (x, .83, z), .12, .12, (0, 0, 1), .78)
        poutre(f, (x, .22, -.24), (x, .22, .24), .09, .09, (0, 1, 0), .74); poutre(f, (x, .78, -.32), (x, .78, .32), .09, .10, (0, 1, 0), .76)
    for k in range(4): z = -.21 + k * .14; f.planche((-.82, .285, z), (.82, .285, z), .134, .030, (0, 1, 0), .82)
    for x in (-.82, .82): poutre(f, (x, .90, -.34), (x, 1.62, -.34), .075, .075, (0, 0, 1), .78)
    for k in range(4): y = .99 + k * .165; f.planche((-.90, y, -.325), (.90, y, -.325), .155, .026, (0, 0, 1), .88)
    poutre(f, (-.93, 1.64, -.33), (.93, 1.64, -.33), .06, .12, (0, 1, 0), .8)
    # l'enclume, sur le dessus
    c = np.array([.46, .903, .02]); fer = lambda P, t=.95: f.eclat(np.array(P) + c, 'fer', t, .3); fer([(x * .105, y, z * .085) for x in (-1, 1) for z in (-1, 1) for y in (0, .035)]); fer([(x * .060, y, z * .048) for x in (-1, 1) for z in (-1, 1) for y in (.030, .105)]); fer([(x, y, z * .058) for x in (-.135, .125) for z in (-1, 1) for y in (.100, .165)], 1.15); fer([(-.130, .108, -.045), (-.130, .108, .045), (-.130, .163, -.045), (-.130, .163, .045), (-.270, .156, 0), (-.265, .150, .008), (-.265, .150, -.008)], 1.1)
    # l'étau, au bord du plateau
    c2 = np.array([-.58, .90, .33]); et = lambda P, t=.95: f.eclat(np.array(P) + c2, 'fer', t, .3); et([(x * .055, y, z) for x in (-1, 1) for y in (0, .115) for z in (-.060, -.025)]); et([(x * .055, y, z) for x in (-1, 1) for y in (-.03, .115) for z in (.020, .055)]); f.rondin(c2 + [0, .035, -.05], c2 + [0, .035, .125], .014, .014, 9, 2, 'fer', 0, 1.2); f.rondin(c2 + [-.065, .035, .118], c2 + [.065, .035, .118], .007, .007, 7, 2, 'fer', 0, 1.2)
    # un marteau posé, et des outils au mur
    M = rot('y', 28) @ rot('x', 90); m = Forme(5); m.rondin((0, -.15, 0), (0, .13, 0), .012, .012, 10, 3, 'ecorce', .03, 1.05, True, .22); m.eclat([(x * .020, .125 + y * .020, z) for x in (-1, 1) for y in (-1, 1) for z in (-.060, .055)], 'fer', 1.1, .3); f.pose(m, M, (-.05, .925, .10))
    f.pose(o.hache(), rot('z', 180) @ rot('y', 90) * 1., (-.50, 1.42, -.285)); f.pose(o.pioche(), rot('z', 172) @ rot('y', 90), (.10, 1.44, -.285))
    for x in (-.50, .10, .56): f.rondin((x, 1.545, -.31), (x, 1.552, -.245), .008, .008, 6, 1, 'fer', 0, 1.2)
    q = np.array([[.40, 1.22, -.300], [.70, 1.27, -.300], [.70, 1.36, -.300], [.40, 1.29, -.300]]); f.facettes('fer', [[q[0], q[1], q[2]], [q[0], q[2], q[3]], [q[2], q[1], q[0]], [q[3], q[2], q[0]]], np.zeros((4, 3, 2)) + .3, (1.5, 1.5, 1.5, 1)); poutre(f, (.70, 1.26, -.298), (.70, 1.38, -.298), .055, .028, (0, 0, 1), .95); f.pose(o.lingot(), rot('y', 20) * 1.1, (.12, .905, -.16)); return f


def baril():
    """Le baril de poudre : cerclé de fer, une bande rouge, et une mèche qui sort du couvercle (son bout est à y = .99)."""
    f = Forme(122); y = np.linspace(0, .84, 13); ra = .245 + .058 * np.sin(np.pi * y / .84); tour(f, np.c_[ra, y], 'bois', 96, (TUILE, 2.6), (.74, .66, .58, 1), creux=.030); disque(f, .238, .815, 'bois', (.78, .70, .60, 1), 1, 40, TUILE); tour(f, [(ra[-1], .84), (ra[-1] - .024, .84), (ra[-1] - .026, .812)], 'bois', 96, (TUILE, 2.6), (.95, .86, .74, 1), creux=.02)
    rr = lambda h: .245 + .058 * np.sin(np.pi * h / .84)
    for h in (.07, .24, .60, .77): r0 = rr(h); tour(f, [(r0 + .002, h - .024), (r0 + .0100, h - .022), (r0 + .0110, h), (r0 + .0100, h + .022), (r0 + .002, h + .024)], 'fer', 48, (.4, 3.), (.85, .82, .80, 1))
    h = np.linspace(.335, .505, 5); tour(f, np.c_[[rr(q) + .0035 for q in h], h], 'bois', 96, (TUILE, 2.6), (1.45, .20, .13, 1), creux=.026)
    f.tube([[.02, .80, .01], [.022, .87, .012], [.05, .915, .02], [.035, .955, .05], [.055, .99, .045]], .0085, 8, 'corde', (1.05, 1.0, .9, 1), .04); return f


def lampe_etoile():
    """Un éclat d'étoile dans une cage de fer, en haut d'un mât. Le cœur est à y = 1.72."""
    f = Forme(123); r = f.r
    for k in range(3): o._galets[60 + k] = 1; f.pose(o.galet(2), rot('y', r.uniform(0, 360)) * .34, (np.cos(k * 2.1) * .14, .02, np.sin(k * 2.1) * .14), (.72, .74, .80, 1))
    tour(f, [(.17, -.05), (.16, .12), (.10, .16), (.055, .20), (.034, .30), (.028, .80), (.034, .86), (.028, .92), (.026, 1.42), (.050, 1.46), (.090, 1.49), (.094, 1.515), (.050, 1.53)], 'fer', 18, (.4, 1.), (1.0, 1., 1.04, 1))
    for k in range(5): a = k / 5 * 6.283; t = np.linspace(0, 1, 13); q = .088 + .055 * np.sin(np.pi * t); f.tube(np.c_[np.cos(a) * q * (1 - t ** 6 * .95), 1.505 + t * .46, np.sin(a) * q * (1 - t ** 6 * .95)], .0072, 6, 'fer', (1.15, 1.15, 1.2, 1), .05)
    f.tube(np.c_[np.cos(np.linspace(0, 6.283, 25)) * .028, 1.985 + np.sin(np.linspace(0, 6.283, 25)) * .028, np.zeros(25)], .006, 6, 'fer', (1.2, 1.2, 1.2, 1), .05); c = (.05, .30, .78, 1.)
    cristal(f, (0, 1.56, 0), (0, 1, 0), .30, .046, c); cristal(f, (.01, 1.57, .01), (.5, 1, .2), .19, .028, c); cristal(f, (-.01, 1.57, 0), (-.5, .9, .3), .18, .026, c); cristal(f, (0, 1.57, -.01), (.05, .9, -.6), .17, .026, c); return f


# ---------------------------------------------------------------- les outils
def dur(f):
    l = f.m.pop('pierre'); l[2] = [u * .45 for u in l[2]]; f.m['etoile'] = l; return f


def hache_etoile():
    f = Forme(124); r = f.r; manche(f, o.BAS_DU_MANCHE, .42); P = []
    for _ in range(150): t = r.random() ** .8; a = r.uniform(0, 6.283); z = .050 - t * .215; e = .022 * (1 - t) ** .75 + .0010; h = .030 + .056 * t ** 1.7; P.append([np.cos(a) * e, .345 + np.sin(a) * h - .016 * t, z])
    f.eclat(P, 'pierre', 1.); f.eclat([[np.cos(a) * .016 * (1 - t) + .0, .345 + np.sin(a) * .020 * (1 - t), .045 + t * .070] for t in (0, .5, 1.) for a in np.linspace(0, 6, 9)], 'pierre', 1.); tour(f, [(.0185, .300), (.0225, .306), (.0225, .384), (.0185, .390)], 'fer', 16, (.3, 1.), (1.25, 1.25, 1.3, 1)); ficelle(f, .245, .296, .0168, .0168, 8, 0, .0026); ficelle(f, -.192, -.092, .0163, .0163, 12, 0, .0026); return dur(f)


def pioche_etoile():
    f = Forme(125); r = f.r; manche(f, o.BAS_DU_MANCHE, .42)
    for sg in (-1, 1):
        Q = []
        for _ in range(90): t = r.random() ** .8; a = r.uniform(0, 6.283); e = .0205 * (1 - t) ** .70 + .0014; Q.append([np.cos(a) * e, .358 + np.sin(a) * e * 1.2 - .068 * t ** 1.9, sg * (-.012 + t * (.232 if sg < 0 else .205))])
        f.eclat(Q, 'pierre', 1.)
    tour(f, [(.0185, .315), (.0235, .322), (.0235, .392), (.0185, .399)], 'fer', 16, (.3, 1.), (1.25, 1.25, 1.3, 1)); ficelle(f, .262, .312, .0168, .0168, 8, 0, .0026); ficelle(f, -.192, -.092, .0163, .0163, 12, 0, .0026); return dur(f)


def longue_vue():
    """Trois tubes qui s'emboîtent, le long de Y ; on regarde par le bas."""
    f = Forme(126); lai = (1., 1., 1., 1); tour(f, [(.0175, -.140), (.0225, -.138), (.0225, -.118), (.0185, -.112), (.0185, -.020)], 'laiton', 26, (.3, 1.), lai); tour(f, [(.0215, -.024), (.0240, -.020), (.0240, -.006), (.0225, .0), (.0225, .110)], 'laiton', 26, (.3, 1.), lai); tour(f, [(.0262, .100), (.0285, .104), (.0285, .118), (.0268, .122), (.0268, .236), (.0300, .240), (.0300, .262), (.0275, .265)], 'laiton', 26, (.3, 1.), lai)
    tour(f, [(.0270, .123), (.0292, .127), (.0292, .231), (.0270, .235)], 'bois', 26, (.30, .16), (.52, .46, .42, 1)); ficelle(f, .004, .096, .0232, .0232, 13, 0, .0024); q = np.linspace(0, 6.283, 25)
    for y, sg, ra in ((.262, 1, .0272), (-.139, -1, .0172)): f.ajoute('brillant', np.vstack([[0, y, 0], np.c_[np.cos(q) * ra, np.full(25, y), np.sin(q) * ra]]), np.tile([0, sg, 0], (26, 1)), np.zeros((26, 2)), np.c_[np.zeros(24, int), np.arange(1, 25), np.arange(2, 26)] if sg < 0 else np.c_[np.zeros(24, int), np.arange(2, 26), np.arange(1, 25)], (.10, .16, .22, .02))
    return f


# ---------------------------------------------------------------- ce qu'on range dans le sac
def charbon():
    f = Forme(130); r = f.r
    for c, k in (((0, .026, 0), 1.), ((.056, .018, .030), .72), ((-.052, .018, .026), .75), ((.012, .015, -.052), .62)): W = r.normal(size=(22, 3)); W /= np.linalg.norm(W, axis=1, keepdims=True); f.eclat(np.array(c) + W * [.040, .026, .030] * k * r.uniform(.82, 1.06, (22, 1)), 'pierre', .115, .10)
    return f


def resine():
    f = Forme(131)
    for c, t in (((0, .026, 0), (.036, .027, .030)), ((.034, .017, .022), (.021, .018, .020)), ((-.030, .016, .020), (.019, .017, .018)), ((.006, .049, -.006), (.018, .015, .016))): boule_douce(f, c, t, (.52, .15, .010, .06), 3)
    f.eclat([(x, y, z) for x in (-.062, .066) for y in (0, .008) for z in (-.036, .044)], 'ecorce', 1., .2); return f


def cristaux():
    f = Forme(132); c = (.40, .30, .62, .10); f.eclat(f.r.normal(size=(34, 3)) * [.028, .010, .024] + [0, .012, 0], 'pierre', .8, .1)
    for b, v, l, q in (((0, .012, 0), (.04, 1, .02), .115, .0165), ((.018, .012, .008), (.55, 1, .15), .082, .0125), ((-.018, .012, .006), (-.60, 1, .10), .078, .0125), ((.004, .012, .018), (.05, .8, .65), .066, .0110), ((-.006, .012, -.018), (-.15, .9, -.60), .072, .0115)): cristal(f, b, v, l, q, c)
    return f


def coquille():
    f = Forme(133); de, da = (.40, .345, .30), (.50, .455, .44, .01); eventail(f, np.array([-.012, .0, .040]), rot('y', 14), .080, .026, de, da); eventail(f, np.array([.052, .030, .038]), rot('y', -38) @ rot('x', 158), .062, .020, de, da); return f


def perle():
    f = Forme(134); eventail(f, np.array([0, .034, .036]), rot('x', 176), .074, .024, (.40, .345, .30), (.50, .455, .44, .01)); boule_douce(f, (0, .034, 0), .0165, (.040, .036, .060, .0), 3); boule_douce(f, (.030, .030, .012), .0115, (.040, .036, .060, .0), 3); boule_douce(f, (-.026, .030, .014), .0125, (.10, .09, .13, .015), 3); return f


def poudre():
    f = Forme(135); r = f.r; tour(f, [(.066, .0), (.058, .007), (.040, .024), (.022, .038), (.008, .044), (.001, .045)], 'terre', 30, (.12, 2.), (1.25, 1.25, 1.25, 1))
    for _ in range(90): a = r.uniform(0, 6.283); q = .078 * np.sqrt(r.random()); h = max(0., .045 * (1 - q / .066)); f.eclat(np.array([np.cos(a) * q, h + .001, np.sin(a) * q]) + r.normal(0, .0022, (8, 3)), 'terre', 1.25, .05)
    return f


def fiole():
    """Une fiole de verre épais, bouchée au liège. Le liquide prend la couleur du remède."""
    f = Forme(136); tour(f, [(.001, .001), (.026, .001), (.036, .008), (.0405, .026), (.038, .046), (.026, .064), (.0145, .074), (.0130, .096)], 'brillant', 28, (1, 1), (.46, .46, .46, .05)); tour(f, [(.0130, .094), (.0175, .096), (.0180, .104), (.0130, .107)], 'verre', 24, (1, 1), (.17, .21, .20, .01)); f.rondin((0, .100, 0), (0, .124, 0), .0118, .0128, 12, 2, 'bois', 0, 1.1); ficelle(f, .070, .079, .0158, .0158, 3, 0, .0019)
    a = np.linspace(-.52, .52, 11); h = np.array([.014, .024, .034, .044]); R0 = np.interp(h, [.008, .026, .046, .064], [.036, .0405, .038, .026]) + .0012      # une étiquette de papier qui suit la courbe du verre
    P = np.array([[np.sin(q) * k, y, np.cos(q) * k] for y, k in zip(h, R0) for q in a]); N = np.array([[np.sin(q), .1, np.cos(q)] for y in h for q in a]); U = np.array([[q * .16 + .3, y * 4] for y in h for q in a]); i = np.array([[r_ * 11 + c, r_ * 11 + c + 1, r_ * 11 + c + 12, r_ * 11 + c, r_ * 11 + c + 12, r_ * 11 + c + 11] for r_ in range(3) for c in range(10)]); f.ajoute('papier', P, N, U, i.reshape(-1, 3), (.86, .78, .62, 1)); return f


def champignon():
    f = Forme(137); r = f.r
    for x, z, h, q, p in ((0, 0, .066, .034, (.02, 0)), (.042, .018, .044, .024, (.03, .01)), (-.036, .024, .036, .021, (-.02, .02))):
        t = np.linspace(0, 1, 6); f.tube(np.c_[x + p[0] * .4 * t ** 2, h * t, z + p[1] * .4 * t ** 2], q * np.array([.42, .36, .30, .28, .29, .31]), 12, 'fruit', (.52, .44, .32, 1), 1.); c = (x + p[0] * .4, h - .004, z + p[1] * .4); M = rot('z', -p[0] * 500) @ rot('x', p[1] * 500); tour(f, [(q, .0), (q * 1.02, q * .10), (q * .92, q * .34), (q * .66, q * .58), (q * .34, q * .70), (.0005, q * .74)], 'fruit', 26, (1, 1), (.27, .105, .036, 1), M, c); tour(f, [(.001, q * .06), (q * .6, q * .02), (q, .0)], 'fruit', 26, (1, 1), (.72, .62, .46, 1), M, c)
    return f


def eclat_d_etoile():
    f = Forme(138); r = f.r
    for c, k in (((0, .034, 0), 1.), ((.052, .020, .030), .62), ((-.048, .021, .028), .66)): W = r.normal(size=(20, 3)); W /= np.linalg.norm(W, axis=1, keepdims=True); f.eclat(np.array(c) + W * [.038, .036, .034] * k * r.uniform(.84, 1.08, (20, 1)), 'etoile', 1.35, .16)
    return f


def vieux_plan():
    f = Forme(139); a = np.linspace(0, 6.283 * 2.2, 60); ra = .0205 - .0035 * a / a[-1]; x = np.array([-.105, .105]); P = np.array([[q, .022 + np.cos(w) * k, np.sin(w) * k] for q in x for w, k in zip(a, ra)]); N = np.array([[0, np.cos(w), np.sin(w)] for q in x for w in a]); i = np.arange(59); f.ajoute('papier', P, N, np.array([[q * 4, w * .05] for q in x for w in a]), np.c_[i, i + 1, i + 61, i, i + 61, i + 60], (.92, .82, .62, 1)); f.ajoute('papier', P * [1, 1, 1], -N, np.array([[q * 4, w * .05] for q in x for w in a]), np.c_[i, i + 61, i + 1, i, i + 60, i + 61], (.70, .60, .44, 1))
    t = np.linspace(0, 6.283 * 3, 50); f.tube(np.c_[np.linspace(-.012, .012, 50), .022 + np.cos(t) * .0225, np.sin(t) * .0225], .0022, 5, 'corde', (1.3, .34, .22, 1), .03); return f


# ---------------------------------------------------------------- dans le monde
def huitre():
    """Une grosse huître entrouverte, au fond de l'eau. Environ 55 cm."""
    f = Forme(140); de, da = (.235, .215, .185), (.62, .60, .62, .02); r = f.r; eventail(f, np.array([0, .10, .24]), rot('x', 180), .50, .10, de, da, 40, 13); eventail(f, np.array([0, .105, .24]), rot('x', 24), .50, .12, de, da, 40, 13); boule_douce(f, (.0, .09, -.02), (.12, .04, .10), (.50, .40, .36, 0.), 3); boule_douce(f, (.05, .125, -.05), .030, (.10, .09, .13, .05), 3)
    for _ in range(3): o._galets[70 + _] = 1
    for k, (x, z, t) in enumerate(((-.34, .20, .26), (.36, .10, .30), (.10, .42, .22))): f.pose(o.galet(2), rot('y', r.uniform(0, 360)) * t, (x, -.02, z), (.55, .60, .56, 1))
    return f


def meteorite():
    """La pierre tombée du ciel, à moitié enfoncée, entourée d'éclats."""
    f = Forme(141); r = f.r
    for (x, y, z, t, n) in ((0, .42, 0, .82, 80), (.52, .20, .24, .46, 48), (-.50, .22, .22, .48, 48), (.08, .16, -.60, .46, 44), (-.26, .82, -.10, .36, 36)): P = r.normal(size=(n, 3)); P /= np.linalg.norm(P, axis=1, keepdims=True); f.eclat(P * t * [1, .95, 1] * r.uniform(.86, 1.05, (n, 1)) + [x, y, z], 'etoile', 1., 1.05)
    for k in range(16): a = r.uniform(0, 6.283); d = r.uniform(1.0, 2.1); P = r.normal(size=(18, 3)); P /= np.linalg.norm(P, axis=1, keepdims=True); f.eclat(P * r.uniform(.07, .19) + [np.cos(a) * d, .03, np.sin(a) * d], 'etoile' if k % 3 == 0 else 'pierre', 1. if k % 3 == 0 else .35, .5)
    return f


TOUT = {'mortier': mortier, 'etabli': etabli, 'baril': baril, 'lampe_etoile': lampe_etoile, 'hache_etoile': hache_etoile, 'pioche_etoile': pioche_etoile, 'longue_vue': longue_vue, 'ob_charbon': charbon, 'ob_resine': resine, 'ob_cristal': cristaux, 'ob_coquille': coquille, 'ob_perle': perle, 'ob_poudre': poudre, 'ob_fiole': fiole, 'ob_champignon': champignon, 'ob_etoile': eclat_d_etoile, 'ob_plan': vieux_plan, 'huitre': huitre, 'meteorite': meteorite}
if __name__ == '__main__':
    v = sys.argv[1:]
    if not v or 'images' in v: image_etoile()
    for n, g in TOUT.items():
        if not v or n in v: g().ecrit(n)
