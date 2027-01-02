"""Les modèles de la version 19 : branchages, maison en chaume, armes, armures, maison d'acier, pièges et trésors de fin de jeu.
   python3 objets_v19.py [noms]      → jeu/decor/objets/ (la selle : jeu/decor/betes/)"""
import sys, numpy as np
import objets; from objets import *
from objets import pan, tranche, rond_de_pierre, tour, poutre, boule, manche, ficelle, croise, disque
from objets_v15 import gaine
from objets_v17 import brins, lueur
CUIR, CUIR_F, NOIR_, OR_ = (.84, .74, .66, 1), (.48, .40, .35, 1), (.16, .15, .15, 1), (1.3, .95, .42, 1)
A = lambda *l: np.array(l, float)
ICI_ = '/home/claude/depot/jeu/decor/objets/'          # les images ; les formes vont dans decor/betes/ (le paquet objets.pck est plein)


_planche = Forme.planche
def planche_(s, a, b, large, epais, dessus=(0, 1, 0), teinte=1., rang=None, biseau=.006, jeu=.004, mat='bois'):
    _planche(s, a, b, large, epais, dessus, teinte, rang, biseau, jeu, mat)
    if mat == 'metal': remet(s, mat, .9)
    return s
Forme.planche = planche_


def coussin(f, c, t, mat, bombe=.35, n=10, uv=5., teinte=(1, 1, 1, 1), k=3.6):
    """Un bloc aux coins tout ronds."""
    t = np.asarray(t, float); g = np.linspace(-1, 1, max(n, 6)); m = len(g)
    for ax in range(3):
        for sg in (-1, 1):
            U, V = np.meshgrid(np.tan(g * .785), np.tan(g * .785), indexing='ij'); p = np.zeros((m, m, 3)); a, b = [(1, 2), (2, 0), (0, 1)][ax]; p[..., ax] = sg; p[..., a] = U; p[..., b] = V; q = p / (np.abs(p) ** k).sum(-1, keepdims=True) ** (1 / k); nn = np.sign(q) * np.abs(q) ** (k - 1) / t; nn /= np.linalg.norm(nn, axis=-1, keepdims=True); P = (q * t).reshape(-1, 3)
            i = np.arange(m * (m - 1)).reshape(m - 1, m)[:, :-1].ravel(); I = np.c_[i, i + m, i + m + 1, i, i + m + 1, i + 1]; I = I if sg > 0 else I[:, ::-1]; f.ajoute(mat, P + np.asarray(c, float), nn.reshape(-1, 3), np.c_[P[:, [1, 0, 0][ax]] * uv, P[:, [2, 2, 1][ax]] * uv], I.ravel(), teinte)


def remet(f, mat, tuile):
    """Le dernier morceau ajouté reçoit l'image à plat, depuis le côté qu'il regarde."""
    l = f.m[mat]; p, n = np.array(l[0][-1]), np.abs(np.array(l[1][-1])); ax = n.argmax(1); d = f.r.random(2); l[2][-1] = (np.stack([np.where(ax == 0, p[:, 2], p[:, 0]), np.where(ax == 1, p[:, 2], p[:, 1])], 1) / tuile + d).astype(np.float32)


def images():
    objets.D = ICI_; b = R + 'ambientcg-materials-metal-2/Metal052C/1K-JPG/Metal052C_1K-JPG_'; paire(b + 'Color.jpg', b + 'NormalGL.jpg', b + 'Roughness.jpg', 1024, 'metal'); b = R + 'ambientcg-materials-leather/Leather023/1K-JPG/Leather023_1K-JPG_'; paire(b + 'Color.jpg', b + 'NormalGL.jpg', b + 'Roughness.jpg', 512, 'cuir')
    for n in ('metal', 'cuir'): print(n, np.asarray(Image.open(ICI_ + n + '_couleur.webp').convert('RGB')).mean((0, 1)).round())


def anneau(f, c, r1, r2, r, mat, teinte=(1, 1, 1, 1), axe='y', n=30, cotes=7, tuile=.1):
    t = np.linspace(0, 2 * np.pi, n); q = {'y': np.c_[np.cos(t) * r1, t * 0, np.sin(t) * r2], 'x': np.c_[t * 0, np.cos(t) * r1, np.sin(t) * r2], 'z': np.c_[np.cos(t) * r1, np.sin(t) * r2, t * 0]}[axe]
    f.tube(q + np.asarray(c, float), r, cotes, mat, teinte, tuile, True)


# ---------------------------------------------------------------- ce qu'on ramasse
def branchage():
    """Un fagot de petites branches, lié par une corde, avec quelques feuilles."""
    f = Forme(401); r = f.r
    for k in range(34):
        a = r.uniform(0, 6.283); d = np.sqrt(r.random()) * .040; y = .045 + np.sin(a) * d; z = np.cos(a) * d * 1.25; l = r.uniform(.11, .16); e = r.normal(0, .016, 4); ray = r.uniform(.0028, .0066)
        P = A([-l, y + e[0] * 1.3, z + e[1] * 1.5], [-l * .4, y + e[2] * .2, z], [l * .4, y, z + e[3] * .3], [l * r.uniform(.8, 1.1), y + e[1] * 1.4, z + e[2] * 1.6]); f.tube(P, [ray, ray * .95, ray * .85, ray * .5], 6, 'ecorce', tuple(A(1, 1, 1) * r.uniform(.72, 1.15)) + (1,), .12)
        if r.random() < .5: p = P[2]; q = p + A(r.uniform(.02, .05), r.normal(0, .03), r.normal(0, .03)); f.tube(A(p, (p + q) / 2 + r.normal(0, .004, 3), q), [ray * .6, ray * .45, ray * .2], 5, 'ecorce', (.9, .9, .9, 1), .12)
    for x in (-.035, .035): anneau(f, (x, .045, 0), .050, .058, .0042, 'corde', (.9, .8, .6, 1), 'x')
    return f


def griffe():
    """La grande griffe d'un raptor, avec son bout de peau et une plume."""
    f = Forme(402); t = np.linspace(0, 1, 14); a = t * 1.9 - .35; P = np.c_[-.055 + .075 * np.sin(a) * 1.25, .012 + .075 * (1 - np.cos(a)), t * 0]; f.tube(P, .0175 * (1 - t) ** .62 + .0006, 12, 'brillant', (.085, .070, .060, 0.0), .1)
    gaine(f, P[:3] + A([-.016, -.006, 0], [-.008, -.002, 0], [0, 0, 0]), A([0, .012, 0], [0, .018, 0], [0, .0205, 0]), A([0, 0, .012], [0, 0, .018], [0, 0, .0205]), 'toile', (1, .4), CUIR_F, 16); return f


# ---------------------------------------------------------------- les armes
def lance(pointe='pierre'):
    f = Forme(410); r = f.r; f.rondin((0, -.62, 0), (0, .98, 0), .0150, .0135, 12, 12, 'ecorce', .05, 1.05, True, .22)
    if pointe == 'pierre':
        P = []
        for _ in range(80): t = r.random() ** .8; a = r.uniform(0, 6.283); w = .034 * (1 - t) ** .7 * (.55 + .9 * min(t * 3, 1)) + .002; P.append([np.cos(a) * w * .36 * r.uniform(.85, 1.05), .93 + t * .235, np.sin(a) * w * r.uniform(.88, 1.05)])
        f.eclat(P, 'pierre', 1.05)
    else: lame(f, .95, 1.24, .030, .0075, 'metal', (1.05, 1.07, 1.1, 1), pointe=.45); tour(f, [(.0155, .86), (.0205, .88), (.0195, .97), (.0120, .985)], 'metal', 16, (.2, .6), (.85, .87, .9, 1))
    croise(f, .945, .019, .022, .022); ficelle(f, .885, .915, .0172, .0172, 6); ficelle(f, -.215, -.070, .0166, .0166, 16, 0, .0026); return f


def lame(f, y0, y1, w, e, mat, teinte, pointe=.14, gorge=True, n=26):
    """Une lame à deux tranchants : losange, avec une gorge au milieu."""
    t = np.linspace(0, 1, n); y = y0 + (y1 - y0) * t; W = w * (1 - .16 * t) * np.minimum(1, ((1 - t) / pointe)) ** .62; E = e * (1 - .35 * t) * np.minimum(1, ((1 - t) / (pointe * .8))) ** .8 + .0002
    prof = [(0, -1), (.55, -.34), (1. if not gorge else .62, 0), (.55, .34), (0, 1), (-.55, .34), (-1. if not gorge else -.62, 0), (-.55, -.34)]; T = []
    for k in range(n - 1):
        for j in range(8):
            a, b = prof[j], prof[(j + 1) % 8]; q = [A(p[0] * E[i], y[i], p[1] * W[i]) for p, i in ((a, k), (b, k), (b, k + 1), (a, k + 1))]; T += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
    T = np.array(T); nn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); c = T.mean(1); c[:, 1] = 0; m = (nn * c).sum(1) < 0; T[m] = T[m][:, ::-1]; f.facettes(mat, T, np.stack([T[..., 2] / .1, T[..., 1] / .1], -1), np.tile(teinte, (len(T), 1)))


def epee(mat='metal', teinte=(.80, .78, .78, 1), garde=(.55, .50, .46, 1), long=.84):
    f = Forme(411); lame(f, .085, long, .0255, .0058, mat, teinte); f.rondin((0, -.105, 0), (0, .075, 0), .0125, .0135, 12, 4, 'bois', .02, .5, False, .2)
    t = np.linspace(0, 1, 220); a = t * 17 * 6.283; f.tube(np.c_[np.cos(a) * .0140, -.100 + .168 * t, np.sin(a) * .0155], .0042, 6, 'cuir', CUIR_F, .04)
    z = np.linspace(-1, 1, 15); f.tube(np.c_[z * 0, .080 + .022 * z ** 2, z * .098], .0085 * (1 - .25 * np.abs(z)) + .002 * (np.abs(z) > .9), 9, 'metal', garde, .08); boule(f, A(0, -.120, 0), .0205, garde[:3], 'metal', 2)
    if mat == 'etoile': boule(f, A(0, .083, 0), (.016, .016, .016), (.25, .75, 1.), 'brillant', 2); lueur(f, 2.4)
    return f


def massue():
    """Une grosse racine noueuse, avec des pierres coincées dedans."""
    f = Forme(412); r = f.r; t = np.linspace(0, 1, 22); y = -.20 + .76 * t; e = np.interp(t, [0, .05, .40, .62, .80, .94, 1], [.0195, .0150, .0165, .032, .049, .046, .020]); f.tube(np.c_[.006 * np.sin(t * 7), y, .008 * np.sin(t * 5)], e * (1 + .05 * np.sin(t * 40)), 14, 'ecorce', (.92, .88, .84, 1), .16)
    for k in range(9):
        a = k * 2.4; h = .33 + .018 * k; c = A(np.cos(a) * .044, h, np.sin(a) * .044); W = r.normal(size=(18, 3)); W /= np.linalg.norm(W, axis=1, keepdims=True); f.eclat(c + W * A(.020, .018, .020) * r.uniform(.8, 1.2) + A(np.cos(a), 0, np.sin(a)) * (W @ A(np.cos(a), 0, np.sin(a)))[:, None] * .012, 'pierre', 1.05)
    ficelle(f, .255, .300, .0270, .0270, 7, 0, .0034); ficelle(f, .505, .530, .0440, .0440, 4, 0, .0034); ficelle(f, -.185, -.060, .0172, .0172, 14, 0, .0028); return f


def arc(mat='bois', teinte=(.62, .46, .34, 1)):
    """L'arc seul, sans sa corde (le jeu la tend). La main gauche est à y = -0.145 ; on tire vers -Z."""
    f = Forme(413); yc = -.145; t = np.linspace(-1, 1, 41); h = .66; Y = yc + t * h * (1 - .035 * t ** 2); Z = .010 - .030 * np.exp(-(t / .22) ** 2) + .205 * np.abs(t) ** 1.9 - .05 * np.maximum(np.abs(t) - .84, 0) / .16
    lar = np.interp(np.abs(t), [0, .12, .2, .9, 1], [.0135, .0135, .0185, .0095, .0060]); ep = np.interp(np.abs(t), [0, .12, .22, 1], [.0165, .0155, .0100, .0052]); gaine(f, np.c_[t * 0, Y, Z], np.c_[lar, t * 0, t * 0], np.c_[t * 0, t * 0, ep], mat, (1., 5.), teinte, 14)
    q = np.linspace(0, 1, 150); a = q * 15 * 6.283; f.tube(np.c_[np.cos(a) * .0158, yc - .062 + .124 * q, -.018 + np.sin(a) * .0185], .0040, 6, 'cuir', CUIR_F, .04)
    for s in (-1, 1): ficelle(f, yc + s * .20, yc + s * .225, .0190, .0130, 5, .010 - .0 + .205 * .31 ** 1.9, .0026); ficelle(f, yc + s * h * .935, yc + s * h * .955, .0085, .0080, 4, .010 + .205 * .97 ** 1.9 - .035, .0024)
    return f
# les bouts de la corde, pour le jeu : (0, -.145 ± .633, .172)


def arbalete(acier=False):
    """Main droite sur la poignée (y = 0), main gauche sur la poignée de devant (z = -0.27) ; on tire vers -Z."""
    f = Forme(414); b = .50; P = lambda a_, b_, l, e, d=(0, 1, 0), t=b: f.planche(a_, b_, l, e, d, t, None, .006, .0015)
    P((0, .060, .05), (0, .060, -.40), .046, .050); P((0, .052, .05), (0, .020, .30), .044, .058, t=b * 1.05); P((0, -.030, .315), (0, .060, .315), .046, .030, (0, 0, 1), b * .9)
    f.rondin((0, -.085, .012), (0, .045, -.008), .0175, .0165, 12, 3, 'bois', .02, b * .95, True, .2); f.rondin((0, -.130, -.268), (0, .045, -.272), .0160, .0165, 12, 4, 'bois', .02, b * .95, True, .2); ficelle(f, -.115, -.020, .0178, .0178, 12, -.269, .0026)
    f.tube(A([-.0, .020, -.035], [0, -.004, -.050], [0, -.022, -.030], [0, -.022, .0]), .0036, 6, 'metal', (.8, .8, .82, 1), .08); f.tube(A([0, .030, -.022], [0, .006, -.028], [0, -.006, -.020]), .0032, 6, 'metal', (.9, .85, .7, 1), .08)
    t = np.linspace(-1, 1, 29); m, te = ('metal', (.86, .88, .92, 1)) if acier else ('bois', (.58, .42, .30, 1)); gaine(f, np.c_[t * .33, .078 + 0 * t, -.385 + .135 * np.abs(t) ** 1.8], np.c_[t * 0, np.interp(np.abs(t), [0, 1], [.0175, .0085]), t * 0], np.c_[t * 0, t * 0, np.interp(np.abs(t), [0, 1], [.0105, .0050])], m, (1., 3.), te, 12)
    for s in (-1, 1): a = np.linspace(0, 1, 46) * 3.5 * 6.283; f.tube(np.c_[s * .018 + np.cos(a) * .006, .070 + np.sin(a) * .030, -.375 + np.cos(a) * .020], .0030, 5, 'corde', (.9, .8, .6, 1), .03)
    for z in (-.30, -.10): P((-.026, .060, z), (.026, .060, z), .020, .058, t=.0 + .9) if acier else ficelle_z(f, z)
    boule(f, A(0, .088, -.015), (.012, .010, .012), (.9, .85, .7), 'metal', 1); return f
# la corde : des bouts (±.33, .078, -.25) au cran (0, .092, -.015)


def ficelle_z(f, z): a = np.linspace(0, 1, 60) * 4 * 6.283; f.tube(np.c_[np.sign(np.cos(a)) * np.abs(np.cos(a)) ** .5 * .0265, .060 + np.sign(np.sin(a)) * np.abs(np.sin(a)) ** .5 * .029, z + np.linspace(-.010, .010, 60)], .0026, 5, 'corde', (.9, .8, .6, 1), .03)


def fleche(genre='pierre'):
    """Le long de -Z : l'encoche est à l'origine, la pointe à -0.78."""
    f = Forme(415); r = f.r; f.tube(A([0, 0, .006], [0, 0, -.25], [0, 0, -.50], [0, 0, -.745]), [.0044, .0046, .0046, .0042], 8, 'bois', (.95, .72, .50, 1), .12); c = {'pierre': (.66, .62, .55), 'fer': (.20, .20, .22), 'narco': (.36, .10, .52), 'feu': (.72, .22, .05), 'grappin': (.72, .52, .16)}[genre]
    for k in range(3):
        a = k * 2.0944 + .5; u = A(np.cos(a), np.sin(a), 0); T = []
        for z0, z1, h0, h1 in ((-.022, -.050, .004, .021), (-.050, -.105, .021, .020), (-.105, -.135, .020, .003)):
            q = [A(0, 0, z0), A(0, 0, z1), u * h1 + A(0, 0, z1), u * h0 + A(0, 0, z0)]; T += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
        T = np.array(T); f.facettes('toile', T, T[..., [2, 1]] / .05, np.tile(np.r_[A(*c) * (1.25 if k == 0 else 1.), 1], (len(T), 1)))
    if genre in ('pierre', 'narco', 'feu'):
        P = []
        for _ in range(46): t = r.random() ** .8; a = r.uniform(0, 6.283); w = .0135 * (1 - t) ** .7 + .0008; P.append([np.cos(a) * w * .42, np.sin(a) * w, -.735 - t * .060])
        f.eclat(P, 'pierre', .95); a = np.linspace(0, 1, 50) * 5 * 6.283; f.tube(np.c_[np.cos(a) * .0062, np.sin(a) * .0062, -.715 - np.linspace(0, .024, 50)], .0018, 5, 'corde', (.9, .8, .6, 1), .03)
        if genre == 'narco': coussin(f, A(0, 0, -.690), A(.0095, .0095, .020), 'toile', .4, 7, 6., (.42, .10, .62, 1))
        if genre == 'feu': coussin(f, A(0, 0, -.705), A(.0135, .0135, .028), 'toile', .4, 8, 6., (.20, .12, .08, 1)); boule(f, A(0, 0, -.72), (.010, .010, .020), (1., .42, .06), 'brillant', 1); lueur(f, 3.)
    elif genre == 'fer':
        g = Forme(416); lame(g, 0., .075, .0135, .0036, 'metal', (1., 1.02, 1.05, 1), .7, True, 8); f.pose(g, A([1, 0, 0], [0, 0, 1], [0, -1, 0]), (0, 0, -.735)); f.tube(A([0, 0, -.70], [0, 0, -.745]), [.0062, .0054], 8, 'metal', (.9, .9, .95, 1), .08)
    else:
        for k in range(4):
            a = k * np.pi / 2; u = A(np.cos(a), np.sin(a), 0); t = np.linspace(0, 1, 9); f.tube(A(0, 0, -.79) + u * (np.sin(t * 2.4) * .034)[:, None] + A(0, 0, 1) * ((1 - np.cos(t * 2.4)) * .030 - .0)[:, None], .0042 * (1 - t) + .0008, 6, 'metal', (.9, .9, .95, 1), .08)
        f.tube(A([0, 0, -.70], [0, 0, -.795]), [.0066, .0060], 8, 'metal', (.9, .9, .95, 1), .08); anneau(f, (0, .010, -.700), .007, .007, .0018, 'metal', (.9, .9, .95, 1), 'x', 14, 5)
    return f


def paquet_de_fleches(genre):
    """Cinq flèches liées, pour l'image du sac."""
    f = Forme(417)
    for k, (x, y, a) in enumerate(((-.030, .008, -5), (-.014, .018, -2), (.002, .007, 1), (.017, .019, 3), (.032, .009, 6))): f.pose(fleche(genre), rot('y', 90 + a) @ np.eye(3) * .36, (-.13, y, x))
    return f


def bolas():
    """Trois pierres au bout de trois cordes ; la main tient le nœud (y = 0)."""
    f = Forme(418); r = f.r; boule(f, A(0, 0, 0), .011, (.75, .62, .42), 'corde', 1)
    for k in range(3):
        a = k * 2.0944 + .4; d = A(np.cos(a) * .050, -.235 - .022 * k, np.sin(a) * .050); t = np.linspace(0, 1, 12)[:, None]; f.tube(d * t + A(0, .012, 0) * np.sin(t * 3.14), .0036, 6, 'corde', (.9, .8, .6, 1), .03); W = r.normal(size=(26, 3)); W /= np.linalg.norm(W, axis=1, keepdims=True); f.eclat(d + A(0, -.022, 0) + W * A(.027, .024, .026), 'pierre', 1.)
        for ax in ('x', 'z'): anneau(f, d + A(0, -.022, 0), .0265, .0268, .0024, 'corde', (.9, .8, .6, 1), ax, 20, 5)
    return f


# ---------------------------------------------------------------- les armures
def casque(mat='metal', teinte=(.9, .92, .96, 1), cuir_=False):
    f = Forme(420); t = np.linspace(0, 1, 13); a = t * 1.50; R1, R2 = .094 * np.cos(a) ** .8 + .001, .112 * np.cos(a) ** .8 + .001; Y = .062 + .098 * np.sin(a) ** 1.05; m = 'cuir' if cuir_ else mat; gaine(f, np.c_[t * 0, Y, t * 0 + .004], np.c_[R1, t * 0, t * 0], np.c_[t * 0, t * 0, R2], m, (2., .7), teinte, 34)
    for s in (-1, 1): coussin(f, A(s * .083, .030, .014), A(.0085, .036, .040), m, .30, 10, 5., tuple(A(*teinte) * A(.92, .92, .92, 1)))
    coussin(f, A(0, .034, .104), A(.062, .034, .0085), m, .30, 10, 5., tuple(A(*teinte) * A(.90, .90, .90, 1))); anneau(f, (0, .060, .004), .0965, .1145, .0062, 'cuir' if cuir_ else 'metal', CUIR_F if cuir_ else (.70, .72, .76, 1), 'y', 36)
    z = np.linspace(-.95, 1.0, 17); f.tube(np.c_[z * 0, .070 + .096 * np.cos(z * 1.35), -np.sin(z * 1.35) * .116 + .004], .0052, 7, 'cuir' if cuir_ else 'metal', CUIR_F if cuir_ else (.72, .74, .78, 1), .06)
    if not cuir_: f.eclat([(x, y, -.113 - .010 * (y > .0)) for x in (-.0075, .0075) for y in (-.006, .078)] + [(0, .03, -.126)], mat, .9, .2)
    else:
        for s in (-1, 1): f.tube(A([s * .080, .000, .004], [s * .060, -.030, -.020], [s * .020, -.046, -.040]), .0045, 6, 'cuir', CUIR_F, .05)
    return f


def plastron(mat='metal', teinte=(.9, .92, .96, 1)):
    f = Forme(421); y = np.linspace(0, .205, 15); k = y / .205; w = np.interp(k, [0, .25, .45, .78, .92, 1.], [.074, .066, .068, .084, .070, .040]); d = np.interp(k, [0, .25, .5, .78, .92, 1.], [.046, .040, .046, .050, .038, .024]); o = y * 0; gaine(f, np.c_[o, y, o], np.c_[w, o, o], np.c_[o, o, d], mat, (2.2, 1.6), teinte, 34)
    z = np.linspace(0, 1, 9); f.tube(np.c_[z * 0, .030 + .140 * z, -.046 - .010 * np.sin(z * 3.14)], .0040, 6, mat, tuple(A(*teinte) * A(1.08, 1.08, 1.08, 1)), .06)
    for s in (-1, 1):
        for j in range(3): coussin(f, A(s * (.086 + .008 * j), .176 - .020 * j, 0), A(.030 - .002 * j, .0115, .038 - .003 * j), mat, .35, 10, 5., tuple(A(*teinte) * A(.96 - .05 * j,) * A(1, 1, 1, 0) + A(0, 0, 0, 1)))
        f.tube(A([s * .040, .198, -.022], [s * .046, .212, 0], [s * .040, .198, .022]), .0062, 6, 'cuir', CUIR_F, .05)
    for j in range(3): yy = .018 - .020 * j; anneau(f, (0, yy, 0), .074 + .004 * j, .046 + .004 * j, .0085, mat, tuple(A(*teinte) * A(.92, .92, .92, 1)), 'y', 34)
    anneau(f, (0, .042, 0), .0705, .0440, .0055, 'cuir', CUIR_F, 'y', 34); boule(f, A(0, .042, -.046), (.010, .009, .004), (1., .8, .4), 'metal', 1); return f


def gantelets(mat='metal', teinte=(.9, .92, .96, 1)):
    f = Forme(422)
    for s in (-1, 1):
        c = A(s * .050, 0, 0); y = np.linspace(.0, .090, 8); o = y * 0; w = np.interp(y, [0, .03, .09], [.026, .027, .040]); gaine(f, np.c_[o, y, o] + c, np.c_[w, o, o], np.c_[o, o, w * .82], mat, (1.2, .8), teinte, 22); anneau(f, c + A(0, .090, 0), .0405, .0335, .0036, mat, tuple(A(*teinte) * A(.85, .85, .85, 1)), 'y', 26)
        coussin(f, c + A(0, -.024, 0), A(.027, .026, .0165), mat, .30, 10, 5., tuple(A(*teinte) * A(.95, .95, .95, 1)))
        for j in range(4):
            x = -.0195 + .013 * j
            for q in range(3): coussin(f, c + A(x, -.060 - .0175 * q, -.002 - .003 * q), A(.0060, .0092, .0070 - .0006 * q), mat, .35, 6, 5., tuple(A(*teinte) * A(1.02, 1.02, 1.02, 1)))
        for q in range(2): coussin(f, c + A(-s * (.030 + .008 * q), -.030 - .016 * q, -.006), A(.0068, .0100, .0072), mat, .35, 6, 5., teinte)
        anneau(f, c + A(0, .020, 0), .0280, .0232, .0034, 'cuir', CUIR_F, 'y', 24)
    return f


def jambieres(mat='metal', teinte=(.9, .92, .96, 1), tissu_=False):
    f = Forme(423); m0 = 'toile'; t0 = teinte if tissu_ or mat in ('toile', 'cuir') else (.34, .25, .18, 1); m0 = mat if mat == 'cuir' else 'toile'
    y = np.linspace(.150, .205, 5); o = y * 0; gaine(f, np.c_[o, y, o], np.c_[np.interp(y, [.15, .205], [.066, .060]), o, o], np.c_[o, o, np.interp(y, [.15, .205], [.040, .036])], m0, (2., .5), t0, 30); anneau(f, (0, .203, 0), .061, .037, .0058, 'cuir', CUIR_F, 'y', 32); boule(f, A(0, .203, -.038), (.009, .008, .004), (1., .8, .4), 'metal', 1)
    for s in (-1, 1):
        k = np.linspace(0, 1, 12); C_ = np.c_[s * (.033 + .012 * k), .165 - .165 * k, 0 * k]; w = np.interp(k, [0, .5, 1], [.034, .027, .022]); gaine(f, C_, np.c_[w, 0 * k, 0 * k], np.c_[0 * k, 0 * k, w * 1.05], m0, (1.1, 1.3), t0, 20)
        if not tissu_ and mat not in ('toile', 'cuir'):
            coussin(f, A(s * .036, .125, -.020), A(.029, .034, .016), mat, .30, 10, 5., teinte); coussin(f, A(s * .0395, .080, -.024), A(.022, .014, .014), mat, .4, 9, 5., tuple(A(*teinte) * A(1.06, 1.06, 1.06, 1))); coussin(f, A(s * .0425, .034, -.016), A(.0225, .030, .014), mat, .30, 10, 5., tuple(A(*teinte) * A(.95, .95, .95, 1)))
            for yy in (.112, .034): anneau(f, (s * (.033 + .012 * (1 - yy / .165)), yy, 0), .0305, .0315, .0026, 'cuir', CUIR_F, 'y', 22, 5)
    return f


def bottes_d_armure(mat='metal', teinte=(.9, .92, .96, 1)):
    f = Forme(424)
    for s in (-1, 1):
        c = A(s * .045, 0, 0); k = np.linspace(0, 1, 9); gaine(f, np.c_[0 * k, .030 + .120 * k, .018 - .004 * k] + c, np.c_[np.interp(k, [0, .3, 1], [.024, .0225, .034]), 0 * k, 0 * k], np.c_[0 * k, 0 * k, np.interp(k, [0, .3, 1], [.030, .025, .036])], mat, (1.2, 1.), teinte, 22)
        coussin(f, c + A(0, .020, -.022), A(.0265, .019, .056), mat, .35, 12, 5., tuple(A(*teinte) * A(.94, .94, .94, 1))); coussin(f, c + A(0, .004, -.018), A(.0285, .0050, .062), 'toile', .2, 9, 5., (.20, .13, .09, 1)); anneau(f, c + A(0, .150, .014), .0345, .0365, .0042, 'cuir', CUIR_F, 'y', 24)
        for j in range(3): anneau(f, c + A(0, .026 + .003 * j, -.040 - .014 * j), .0272 - .002 * j, .016, .0026, mat, tuple(A(*teinte) * A(.82, .82, .82, 1)), 'z', 20, 5)
    return f


def selle(acier=False):
    """La selle du raptor, dans le repère de la bête (x côté, y haut, z vers l'arrière), pour l'accrocher à son dos."""
    f = Forme(425); c0 = CUIR if not acier else (.42, .36, .34, 1)
    def dos(u, a, e=0.):                                                     # un point de la peau : u vers l'avant, a angle depuis le haut
        d = np.interp(u, [-.2, -.02, .16, .36, .54], [1.635, 1.640, 1.635, 1.640, 1.635]); v = np.interp(u, [-.2, -.02, .16, .36, .54], [1.17, 1.14, 1.08, 1.02, 1.02]); w = np.interp(u, [-.2, -.02, .16, .36, .54], [.165, .160, .168, .180, .165]); m = d * .46 + v * .54; h = d - m if np.cos(a) > 0 else m - v
        n = 2.15; s, c = np.sin(a), np.cos(a); return A(np.sign(s) * np.abs(s) ** (2 / n) * (w + e), m + np.sign(c) * np.abs(c) ** (2 / n) * (h + e), -u)
    def nappe(u0, u1, a0, a1, e, mat, teinte, nu=12, na=18, ep=.018, bord=None):
        for ee, sg in ((e, 1), (e - ep, -1)):
            G = np.array([[dos(u, a, ee) + (bord(k, j) if bord else 0) for j, a in enumerate(np.linspace(a0, a1, na))] for k, u in enumerate(np.linspace(u0, u1, nu))]); du, da = np.gradient(G, axis=0), np.gradient(G, axis=1); nn = np.cross(da, du); nn /= np.linalg.norm(nn, axis=-1, keepdims=True) + 1e-9; ou = G - G.mean((0, 1)) * A(0, 0, 0) - A(0, 1.35, 0); ou[..., 2] = 0
            if (nn * ou).sum() * sg < 0: nn = -nn
            i = np.arange((nu - 1) * na).reshape(nu - 1, na)[:, :-1].ravel(); I = np.c_[i, i + 1, i + na + 1, i, i + na + 1, i + na]; uv = np.stack(np.meshgrid(np.linspace(0, 1, nu) * 1.6, np.linspace(0, 1, na) * 1.6, indexing='ij'), -1); f.ajoute(mat, G.reshape(-1, 3), nn.reshape(-1, 3), uv.reshape(-1, 2), I, teinte)
    nappe(-.06, .44, -1.25, 1.25, .020, 'toile', (.30, .10, .08, 1) if not acier else (.10, .13, .20, 1))                      # le tapis de selle
    nappe(.02, .36, -.92, .92, .046, 'cuir', c0)                                                                        # le cuir
    coussin(f, A(0, 1.700, -.19), A(.105, .030, .150), 'cuir', .35, 14, 4., tuple(A(*c0) * A(.85, .85, .85, 1)))         # l'assise
    t = np.linspace(-1, 1, 13); f.tube(np.c_[t * .105, 1.765 - .055 * t ** 2, -.02 + .020 * t ** 2], .022 * (1 - .3 * np.abs(t)), 10, 'cuir', tuple(A(*c0) * A(.7, .7, .7, 1)), .08)
    f.tube(np.c_[t * .060, 1.748 - .050 * t ** 2, -.365 - .0 * t], .019 * (1 - .3 * np.abs(t)), 10, 'cuir', tuple(A(*c0) * A(.7, .7, .7, 1)), .08); f.rondin((0, 1.74, -.368), (0, 1.805, -.385), .014, .019, 10, 2, 'bois', .02, .5)
    for u in (.10, .32): q = np.linspace(.6, 2 * np.pi - .6, 40); f.tube(np.array([dos(u, a, .012) for a in q]), .0125, 7, 'cuir', CUIR_F, .08); p = dos(u, 1.9, .020); boule(f, p, (.008, .018, .018), (1., .82, .45), 'metal', 1)
    q = np.linspace(-1, 1, 21); f.tube(np.array([dos(.44 + .25 * (1 - abs(k) ** 1.5), 1.25 * k + (.9 if k > 0 else -.9) * (1 - abs(k)) * .6, .018) for k in q]), .0105, 7, 'cuir', CUIR_F, .08)           # la sangle de poitrail
    for s in (-1, 1):
        a0 = dos(.19, s * .95, .050); b0 = A(s * .262, 1.06, -.235); f.tube(np.array([a0, (a0 + b0) / 2 + A(s * .012, 0, 0), b0 + A(0, .06, 0)]), .0095, 6, 'cuir', CUIR_F, .08); f.tube(A([0, .062, 0], [0, .03, -.050], [0, -.030, -.052], [0, -.036, 0], [0, -.030, .052], [0, .03, .050], [0, .062, 0]) + b0, .0078, 7, 'metal', (.9, .88, .84, 1), .08)
        coussin(f, dos(-.02, s * 1.32, .075), A(.040, .085, .088), 'cuir', .30, 11, 4., tuple(A(*c0) * A(.9, .9, .9, 1)))      # la sacoche
        if acier: coussin(f, dos(.24, s * .98, .066), A(.014, .115, .125), 'metal', .22, 12, 3., (.72, .76, .84, 1))
    return f


# ---------------------------------------------------------------- la maison en chaume
def bottes_de_paille(f, o, X, Y, Z, lx, ly, trous=(), garde=None, pas=.34, teinte=1.):
    """Des bottes de paille posées en rangs, comme des tuiles : chaque rang recouvre celui du dessous. o : le coin en bas ; Y monte, Z sort."""
    r = f.r; X, Y, Z = (np.asarray(v, float) / np.linalg.norm(v) for v in (X, Y, Z)); o = np.asarray(o, float); n = int(np.ceil(ly / pas))
    for k in range(n):
        x = -r.uniform(0, .08)
        while x < lx - .03:
            w = r.uniform(.17, .29); c = x + w / 2; y0 = k * pas + r.uniform(-.035, .035) - (.05 if k else 0); y1 = min(y0 + pas * 1.5, ly + .02); x += w * .90; cc = min(max(c, w * .42), lx - w * .42)
            if garde and not garde(cc, (y0 + y1) / 2): continue
            if any(a - .02 < cc < b + .02 and c_ < (y0 + y1) / 2 < d for a, b, c_, d in trous): continue
            e = r.uniform(.028, .050); pe = r.normal(0, .030); a = o + X * (cc + pe) + Y * max(y0, 0.) + Z * (e * .9 + .022); b = o + X * (cc - pe) + Y * y1 + Z * e * .35; botte(f, a, b, w * .56, e, Z, teinte * r.uniform(.80, 1.16))
            for _ in range(4): p = a + X * r.uniform(-.5, .5) * w + Z * r.uniform(-.2, .5) * e; q = p - Y * r.uniform(.02, .075) + X * r.normal(0, .02) + Z * r.uniform(-.01, .025); f.tube(A(p + Y * .05, p, q), [.0026, .0026, .0012], 4, 'paille', tuple(A(1, 1, 1) * r.uniform(.8, 1.25)) + (1,), .1)


def botte(f, a, b, w, e, Z, t):
    """Une botte aplatie : bombée dessus, évasée en bas, ouverte derrière."""
    a, b = A(*a), A(*b); d = b - a; lg = np.linalg.norm(d); d /= lg; x = np.cross(Z, d); x /= np.linalg.norm(x); an = np.linspace(-1.45, 1.45, 6); u0, v0 = f.r.random(2); P, N, U = [], [], []
    for k, (q, ev, h) in enumerate(((0., 1.10, 1.15), (.12, 1.0, 1.0), (1., .86, .62))):
        for j, g_ in enumerate(an): n = x * np.sin(g_) + Z * np.cos(g_); P.append(a + d * lg * q + x * np.sin(g_) * w * ev + Z * np.cos(g_) ** .6 * e * h); N.append(n / np.linalg.norm(n)); U.append([u0 + j / 5 * w * 2 / .55, v0 + q * lg / .55])
    I = [[k * 6 + j, k * 6 + j + 7, k * 6 + j + 1] for k in range(2) for j in range(5)] + [[k * 6 + j, k * 6 + j + 6, k * 6 + j + 7] for k in range(2) for j in range(5)]
    P.append(a + Z * .004); N.append(-d); U.append([u0, v0]); I += [[18, j, j + 1] for j in range(5)]; g = f.r.uniform(.0, 1.) ** 2; f.ajoute('paille', np.array(P), np.array(N), np.array(U), np.array(I), (t * (.66 - .18 * g), t * (.60 - .13 * g), t * (.54 - .05 * g), 1))


def perches(f, l, r0=.042):
    for a, b in l: f.rondin(a, b, r0, r0 * .88, 9, 5, 'ecorce', .06, .95, True, .4)


def mur_chaume(trous=(), graine=430):
    f = Forme(graine); bottes_de_paille(f, (-1.5, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1), 3., H, trous); P = [((x, 0, -.012), (x, H, -.012)) for x in (-1.43, 1.43)]; P += [((-1.46, y, -.055), (1.46, y, -.055)) for y in (.10, H - .10)]
    if not trous: P += [((-.48, 0, -.02), (-.48, H, -.02)), ((.48, 0, -.02), (.48, H, -.02)), ((-1.46, 1.45, -.055), (1.46, 1.45, -.055))]
    else: P = [((x, 0, -.012), (x, H, -.012)) for x in (-1.43, 1.43)] + [((-1.46, H - .10, -.055), (1.46, H - .10, -.055))]; P += [((x, 0, .0), (x, 2.34, .0)) for x in (-.655, .655)] + [((-.74, 2.31, .0), (.74, 2.31, .0))] + [((s * 1.46, y, -.055), (s * .66, y, -.055)) for s in (-1, 1) for y in (.10, 1.3)]
    perches(f, P); bottes_de_paille(f, (1.5, 0, -.03), (-1, 0, 0), (0, 1, 0), (0, 0, -1), 3., H, [(-b, -a, c, d) for a, b, c, d in [(x0 - 1.5 * 0, x1, c, d) for x0, x1, c, d in []]] or [(3. - b, 3. - a, c, d) for a, b, c, d in trous], None, .62, .74)
    for a, b in P[:4]:
        m = (A(*a) + A(*b)) / 2; ax = 'y' if abs(b[1] - a[1]) > abs(b[0] - a[0]) else 'x'
        for q in (-.9, .9): p = m + (A(*b) - A(*a)) * q / 2; anneau(f, p, .050, .050, .010, 'corde', (.85, .74, .55, 1), ax, 16, 5)
    return f


def fondation_chaume():
    f = Forme(431); r = f.r; f.planche((-1.47, -.060, 0), (1.47, -.060, 0), 2.94, .05, (0, 1, 0), .80, None, .01, .002, 'paille')
    for k in range(15): z = -1.40 + k * .2; f.rondin((-1.48, -.055 + r.normal(0, .004), z), (1.48, -.055 + r.normal(0, .004), z), .052, .046, 8, 6, 'ecorce', .05, .9 * r.uniform(.85, 1.1), True, .5)
    for k in range(150): a = r.uniform(0, 6.283); c = A(r.uniform(-1.42, 1.42), .004 + r.uniform(0, .006), r.uniform(-1.42, 1.42)); d = A(np.cos(a), 0, np.sin(a)) * r.uniform(.08, .20); f.tube(A(c - d, c + d), .0034, 3, 'paille', tuple(A(1, 1, 1) * r.uniform(.75, 1.2)) + (1,), .1)
    for x in (-1.38, 1.38): f.rondin((x, -.145, -1.5), (x, -.145, 1.5), .070, .062, 9, 5, 'ecorce', .05, .85, True, .5)
    for x in (-1.30, 0, 1.30):
        for z in (-1.30, 1.30): f.rondin((x, -3.4, z), (x, -.06, z), .085, .070, 9, 6, 'ecorce', .10, .9, False)
    for s in (-1, 1): bottes_de_paille(f, (-s * 1.48, -.52, s * 1.44), (s, 0, 0), (0, 1, 0), (0, 0, s), 2.96, .44, (), None, .22, .8); bottes_de_paille(f, (s * 1.44, -.52, s * 1.48), (0, 0, -s), (0, 1, 0), (s, 0, 0), 2.96, .44, (), None, .22, .8)
    return f


def toit_chaume():
    f = Forme(432); d = A(0, PENTE, -L) / np.hypot(PENTE, L); n = A(0, L, PENTE) / np.hypot(PENTE, L); lg = np.hypot(PENTE, L) + .42; a = A(0, 0, L / 2) - d * .42
    perches(f, [(a + A(x, 0, 0) + n * .03, a + A(x, 0, 0) + n * .03 + d * lg) for x in (-1.40, -.47, .47, 1.40)], .046); perches(f, [(a + d * q + n * .085 - A(1.5, 0, 0), a + d * q + n * .085 + A(1.5, 0, 0)) for q in np.linspace(.15, lg - .15, 6)], .030)
    bottes_de_paille(f, a - A(1.5, 0, 0) + n * .11, (1, 0, 0), d, n, 3., lg, (), None, .36, .92); return f


def pignon_chaume():
    f = Forme(433); h = lambda x: (x + 1.5) * PENTE / L - .02; bottes_de_paille(f, (-1.5, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1), 3., PENTE, (), lambda x, y: y < h(x - 1.5) - .06, .26)
    perches(f, [((1.42, 0, -.012), (1.42, PENTE - .05, -.012)), ((-1.40, .06, -.04), (1.44, .06, -.04)), ((-1.42, .02, -.03), (1.42, PENTE * .95, -.03)), ((.45, .05, -.02), (.45, h(.45) - .05, -.02))], .040); return f


# ---------------------------------------------------------------- la maison d'acier
TOLE, POUTRE_ = (.50, .54, .60, 1), (.40, .42, .46, 1)
def tole(f, a, b, large, e, n, t=.72): f.planche(a, b, large, e, n, t, None, .006, .0, 'metal')
def rivets(f, l, n):
    for p in l: boule(f, A(*p) + A(*n) * .004, .0135, (.62, .64, .70), 'metal', 0)


def mur_acier(trous=()):
    f = Forme(440); g = [(-1.5, -.75), (-.75, 0), (0, .75), (.75, 1.5)]
    for k, (x0, x1) in enumerate(g):
        for y0, y1 in ((0, 1.5), (1.5, H)):
            if trous and abs((x0 + x1) / 2) < .7:
                if y0 == 0: continue
                y0 = 2.30
            tole(f, ((x0 + x1) / 2, y0 + .006, .050), ((x0 + x1) / 2, y1 - .006, .050), .738, .022, (0, 0, 1), .70); rivets(f, [(x0 + q, y, .062) for q in (.06, .69) for y in np.linspace(y0 + .09, y1 - .09, 6 if y1 - y0 > 1 else 3)], (0, 0, 1))
            tole(f, ((x0 + x1) / 2, y0 + .006, -.050), ((x0 + x1) / 2, y1 - .006, -.050), .738, .018, (0, 0, 1), .52)
    for x in ((-1.44, -.0, 1.44) if not trous else (-1.44, -.70, .70, 1.44)): poutre_acier(f, (x, 0, 0), (x, H, 0) if abs(x) != .70 else (x, 2.33, 0), .11, .13)
    for y in (.05, H - .05): 
        if not trous or y > 1: poutre_acier(f, (-1.44, y, 0), (1.44, y, 0), .10, .13)
        else: [poutre_acier(f, (s * 1.44, y, 0), (s * .70, y, 0), .10, .13) for s in (-1, 1)]
    if trous: poutre_acier(f, (-.74, 2.315, 0), (.74, 2.315, 0), .10, .15)
    return f
def poutre_acier(f, a, b, l, e): f.planche(a, b, l, e, (0, 0, 1) if abs(a[2] - b[2]) < .1 else (0, 1, 0), .50, None, .012, .0, 'metal')


def fondation_acier():
    f = Forme(441)
    for i in range(4):
        for j in range(4): f.planche((-1.5 + .75 * i + .006, -.030, -1.125 + .75 * j), (-.75 + .75 * i - .006, -.030, -1.125 + .75 * j), .738, .06, (0, 1, 0), .62, None, .008, 0., 'metal'); rivets(f, [(-1.5 + .75 * i + x, .001, -1.5 + .75 * j + z) for x in (.06, .69) for z in (.06, .69)], (0, 1, 0))
    for s in (-1, 1): poutre_acier(f, (-1.5, -.16, s * 1.42), (1.5, -.16, s * 1.42), .20, .16); poutre_acier(f, (s * 1.42, -.16, -1.5), (s * 1.42, -.16, 1.5), .20, .16)
    for x in (-1.30, 1.30):
        for z in (-1.30, 1.30): f.planche((x, -3.4, z), (x, -.10, z), .24, .24, (0, 0, 1), .8, None, .02, 0., 'metal')
    for s in (-1, 1): f.planche((-1.49, -.42, s * 1.46), (1.49, -.42, s * 1.46), .36, .03, (0, 0, 1), .6, None, .006, 0., 'metal'); f.planche((s * 1.46, -.42, -1.45), (s * 1.46, -.42, 1.45), .36, .03, (1, 0, 0), .6, None, .006, 0., 'metal')
    return f


def toit_acier():
    f = Forme(442); d = A(0, PENTE, -L) / np.hypot(PENTE, L); n = A(0, L, PENTE) / np.hypot(PENTE, L); lg = np.hypot(PENTE, L) + .42; a = A(0, 0, L / 2) - d * .42
    for x in (-1.36, 0, 1.36): f.planche(a + A(x, 0, 0) + n * .03, a + A(x, 0, 0) + n * .03 + d * lg, .10, .12, n, .5, None, .01, 0., 'metal')
    m = 90; x = np.linspace(-1.5, 1.5, m + 1); o = .022 * np.sign(np.sin(x * 2 * np.pi / .25)) * np.abs(np.sin(x * 2 * np.pi / .25)) ** .5
    for sg, e in ((1, .135), (-1, .125)):
        G = np.stack([np.array([a + A(q, 0, 0) + n * (e + oo) + d * l for q, oo in zip(x, o)]) for l in (0, lg)]); tx = np.gradient(G[0], axis=0); nn = np.cross(tx, d); nn /= np.linalg.norm(nn, axis=1, keepdims=True); nn = nn if (nn @ n).sum() * sg > 0 else -nn; i = np.arange(m); f.ajoute('metal', G.reshape(-1, 3), np.vstack([nn, nn]), np.r_[np.c_[x * 2, x * 0], np.c_[x * 2, x * 0 + lg * 2]], np.c_[i, i + 1, i + m + 2, i, i + m + 2, i + m + 1], (.60, .64, .70, 1))
    for q in (.25, lg / 2, lg - .25): rivets(f, [tuple(a + A(xx, 0, 0) + n * .158 + d * q) for xx in np.arange(-1.4375, 1.5, .25)], n)
    return f


def pignon_acier():
    f = Forme(443); m = 4
    for i in range(m):
        x0, x1 = -1.5 + i * .75, -.75 + i * .75; y0, y1 = (x0 + 1.5) * PENTE / L, (x1 + 1.5) * PENTE / L
        for z, t in ((.050, .7), (-.050, .52)): f.eclat([(x0 + .006, 0, z + e) for e in (-.010, .010)] + [(x1 - .006, 0, z + e) for e in (-.010, .010)] + [(x1 - .006, y1, z + e) for e in (-.010, .010)] + [(x0 + .006, max(y0, .004), z + e) for e in (-.010, .010)], 'metal', t, .5)
        rivets(f, [(x1 - .06, y, .062) for y in np.linspace(.08, y1 - .12, 2 + i)], (0, 0, 1))
    poutre_acier(f, (1.44, 0, 0), (1.44, PENTE - .04, 0), .11, .13); poutre_acier(f, (-1.42, .05, 0), (1.42, .05, 0), .10, .13); f.planche((-1.44, .0, 0), (1.44, PENTE * .965, 0), .09, .13, (0, 0, 1), .5, None, .01, 0., 'metal'); return f


def porte_acier():
    """Comme la porte en bois : les gonds sont à l'origine, elle s'étend vers +X."""
    f = Forme(444); w, h = 1.10, 2.23; f.planche((w / 2, .012, 0), (w / 2, h, 0), w, .060, (0, 0, 1), .66, None, .008, 0., 'metal')
    for z in (-.036, .036):
        for y in (.16, h / 2, h - .14): f.planche((.03, y, z), (w - .03, y, z), .13, .014, (0, 0, z), .46, None, .004, 0., 'metal'); rivets(f, [(x, y, z * 1.2) for x in np.linspace(.10, w - .10, 6)], (0, 0, np.sign(z)))
        anneau(f, (w - .17, 1.06, z * 2.4), .070, .070, .0095, 'metal', (.95, .80, .45, 1), 'z', 26); [f.tube(A([w - .17 - np.cos(a) * .07, 1.06 - np.sin(a) * .07, z * 2.4], [w - .17 + np.cos(a) * .07, 1.06 + np.sin(a) * .07, z * 2.4]), .0065, 6, 'metal', (.95, .80, .45, 1), .1) for a in (0, 1.047, 2.094)]; f.tube(A([w - .17, 1.06, 0], [w - .17, 1.06, z * 2.4]), .013, 8, 'metal', (.8, .8, .85, 1), .1)
    return f


# ---------------------------------------------------------------- défendre, et les trésors de fin de jeu
def pieux():
    """Une rangée de pieux taillés en pointe, penchés vers l'ennemi (-Z)."""
    f = Forme(450); r = f.r
    for k in range(9):
        x = -1.36 + .34 * k + r.normal(0, .02); a = A(x + r.normal(0, .03), -.35, .42); b = A(x + r.normal(0, .05), 1.02 + r.normal(0, .07), -.52 + r.normal(0, .05)); d = (b - a) / np.linalg.norm(b - a); f.rondin(a, b - d * .22, .050, .044, 9, 5, 'ecorce', .05, .95, False, .4); f.tube(A(b - d * .23, b - d * .10, b), [.044, .025, .002], 9, 'bois', (.95, .72, .50, 1), .3)
    for z, y in ((.18, .06), (-.14, .46)): f.rondin((-1.48, y, z + .05), (1.48, y, z + .05), .045, .040, 9, 6, 'ecorce', .06, .9, True, .4)
    for s in (-1, 1): f.rondin((s * 1.10, -.3, -.38), (s * 1.10, .58, -.12), .042, .038, 9, 4, 'ecorce', .05, .9, True, .4)
    for k in range(9): anneau(f, (-1.36 + .34 * k, .06, .23), .062, .062, .010, 'corde', (.85, .74, .55, 1), 'x', 14, 5)
    return f


def piege():
    """Un piège à mâchoires, ouvert."""
    f = Forme(451); te = (.52, .46, .42, 1)
    for s in (-1, 1):
        t = np.linspace(0, np.pi, 19); P = np.c_[np.cos(t) * .30, .030 + .012 * np.sin(t), s * np.sin(t) * .30]; f.tube(P, .0125, 8, 'metal', te, .1)
        for a in np.linspace(.22, np.pi - .22, 9): p = A(np.cos(a) * .30, .040, s * np.sin(a) * .30); q = p + A(-np.cos(a) * .012, .062, -s * np.sin(a) * .012); f.tube(A(p, (p + q) / 2, q), [.013, .009, .0012], 6, 'metal', (.66, .62, .60, 1), .08)
        f.tube(A([s * .30, .03, 0], [s * .36, .045, 0], [s * .46, .020, 0]), [.016, .020, .014], 8, 'metal', te, .1)
    f.planche((-.46, .012, 0), (.46, .012, 0), .055, .016, (0, 1, 0), .5, None, .004, 0., 'metal'); disque(f, .085, .034, 'metal', (.60, .55, .52, 1)); tour(f, [(.085, .018), (.085, .034)], 'metal', 24, (.5, .1), te)
    for k in range(7): c = A(.50 + .052 * k, .014, .010 * np.sin(k * 2)); anneau(f, c, .030, .017, .0052, 'metal', te, 'y' if k % 2 else 'z', 14, 5)
    return f


def coffre_fort():
    f = Forme(452); w, h, d = 1.10, 1.25, .80
    for s, n, a, b, l in ((1, (0, 0, 1), (-w / 2, h / 2, d / 2), (w / 2, h / 2, d / 2), h), (-1, (0, 0, -1), (-w / 2, h / 2, -d / 2), (w / 2, h / 2, -d / 2), h)): f.planche(a, b, l, .07, n, .55, None, .02, 0., 'metal')
    for s in (-1, 1): f.planche((s * w / 2, h / 2, -d / 2), (s * w / 2, h / 2, d / 2), h, .07, (s, 0, 0), .55, None, .02, 0., 'metal')
    for y in (.035, h): f.planche((-w / 2 - .03, y, 0), (w / 2 + .03, y, 0), d + .09, .07, (0, 1, 0), .48, None, .02, 0., 'metal')
    f.planche((-.44, h / 2 + .01, d / 2 + .05), (.44, h / 2 + .01, d / 2 + .05), h - .24, .045, (0, 0, 1), .70, None, .012, 0., 'metal'); z = d / 2 + .125; anneau(f, (.02, .68, z), .135, .135, .013, 'metal', OR_, 'z', 30, 8)
    for a in (0, 1.047, 2.094): f.tube(A([.02 - np.cos(a) * .16, .68 - np.sin(a) * .16, z], [.02 + np.cos(a) * .16, .68 + np.sin(a) * .16, z]), .0095, 7, 'metal', OR_, .1)
    f.tube(A([.02, .68, d / 2], [.02, .68, z]), .024, 10, 'metal', (.8, .8, .85, 1), .1); boule(f, A(.02, .68, z), .028, OR_[:3], 'metal', 1); boule(f, A(-.26, .86, d / 2 + .075), (.040, .040, .016), (.8, .82, .88), 'metal', 2)
    rivets(f, [(x, y, d / 2 + .072) for x in (-.40, .40) for y in np.linspace(.16, h - .12, 6)], (0, 0, 1)); [f.rondin((-.47, y, d / 2 + .04), (-.47, y + .16, d / 2 + .04), .028, .028, 9, 1, 'metal', 0., .7) for y in (.22, .85)]; return f


def lampadaire():
    f = Forme(453); T = (.34, .35, .38, 1); tour(f, [(.20, 0), (.20, .05), (.13, .09), (.075, .20), (.050, .30), (.044, 2.55), (.060, 2.58), (.060, 2.63), (.030, 2.66)], 'fer', 24, (.8, 4.), T)
    for s in (-1, 1): t = np.linspace(0, 1, 12); f.tube(np.c_[s * (.03 + .42 * t), 2.42 + .36 * np.sin(t * 2.3), t * 0], .020, 8, 'fer', T, .2); c = A(s * .45, 2.62, 0); tour(f, [(.010, .13), (.090, .09), (.110, .03), (.104, .02)], 'fer', 20, (.5, .3), T, np.eye(3), c); boule(f, c + A(0, -.035, 0), (.078, .098, .078), (1., .80, .48), 'brillant', 2); lueur(f, 4.5); tour(f, [(.050, -.125), (.060, -.115), (.050, -.10)], 'fer', 18, (.4, .2), T, np.eye(3), c)
    boule(f, A(0, 2.71, 0), .045, T[:3], 'fer', 2); return f


def totem():
    """Un totem de bois sculpté, avec un cristal : on revient ici, avec son sac."""
    f = Forme(454); r = f.r; f.rondin((0, -.5, 0), (0, 2.1, 0), .19, .165, 22, 12, 'ecorce', .02, .95, True, .6); rond_de_pierre(f, .26, .48, -.15, .12)
    for k, y in enumerate((.50, 1.02, 1.54)):
        for s in (-1, 1): boule(f, A(s * .075, y + .09, -.172), (.034, .030, .022), (.95, .90, .78), 'brillant', 2); boule(f, A(s * .075, y + .09, -.193), (.013, .016, .008), (.02, .02, .02), 'brillant', 1); f.tube(A([s * .030, y + .145, -.178], [s * .080, y + .160, -.180], [s * .135, y + .125, -.150]), .014, 7, 'bois', (.50, .18, .10, 1) if k % 2 == 0 else (.14, .24, .34, 1), .2)
        f.eclat([(x, y + yy, z) for x, yy, z in ((-.030, .07, -.17), (.030, .07, -.17), (-.045, -.02, -.17), (.045, -.02, -.17), (0, -.01, -.27), (0, .03, -.25))], 'bois', .8, .2); t = np.linspace(-1, 1, 11); f.tube(np.c_[t * .11, y - .085 - .030 * (1 - t ** 2), -.178 + .030 * t ** 2], .017, 7, 'bois', (.55, .14, .08, 1), .2); anneau(f, (0, y - .18, 0), .186, .186, .020, 'bois', (.62, .44, .16, 1) if k % 2 else (.44, .12, .08, 1), 'y', 34, 7, .2)
    for s in (-1, 1): f.planche((s * .15, 1.62, .0), (s * .80, 1.95, .03), .26, .045, (0, 0, -1), .9); [f.planche((s * (.30 + .13 * j), 1.64 + .066 * j, -.03), (s * (.34 + .15 * j), 1.50 + .075 * j, -.03), .09, .022, (0, 0, -1), 1.05) for j in range(4)]
    from objets_v14 import cristal
    cristal(f, A(0, 2.08, 0), (0, 1, 0), .42, .075, (.25, .85, 1., 3.0)); [cristal(f, A(np.cos(a) * .08, 2.08, np.sin(a) * .08), (np.cos(a) * .6, 1, np.sin(a) * .6), .20, .040, (.25, .85, 1., 2.4)) for a in (0.4, 2.5, 4.4)]; return f


def portail():
    """Un grand anneau de métal d'étoile. Le passage lui-même est fait par le jeu."""
    f = Forme(455); rond_de_pierre(f, .0, 1.35, -.45, .10) if False else None; t = np.linspace(0, 2 * np.pi, 15)[:-1] + np.pi / 14
    for k, a in enumerate(t):
        da = np.pi / 14 * .94; P = []
        for q in (-1, 1):
            for R_ in (1.18, 1.46 + .05 * (k % 2)):
                for z in (-1, 1): w = .15 if R_ > 1.3 else .11; P.append([np.cos(a + q * da) * R_, 1.55 + np.sin(a + q * da) * R_, z * w])
        f.eclat(P, 'pierre', .72, .5); c = A(np.cos(a), np.sin(a), 0)
        if k % 2 == 0:
            for z in (-1, 1): boule(f, c * 1.325 + A(0, 1.55, z * .145), (.055, .055, .030), (.25, .80, 1.), 'brillant', 2); lueur(f, 2.6)
    anneau(f, (0, 1.55, 0), 1.185, 1.185, .030, 'etoile', (1.1, 1.1, 1.15, 1), 'z', 64, 9, .3)
    for s in (-1, 1): f.eclat([(s * .55 + x, y, z) for x in (-.42, .42) for y in (-.5, .16) for z in (-.48, .48)] + [(s * .62 + x, .42, z) for x in (-.26, .26) for z in (-.24, .24)], 'pierre', .8, .6)
    f.eclat([(x, y, z * (1. if y < .0 else .86)) for x in (-1.3, 1.3) for y in (-.5, .08) for z in (-.85, .85)], 'pierre', .74, .6); return f


def statue():
    """Le raptor en pierre, sur son socle."""
    d = np.load('/tmp/raptor.npz'); f = Forme(456); P = d['P'] * .62; N, F = d['N'], d['F']; P = P + A(0, .52, 0); ax = np.abs(N).argmax(1); uv = np.stack([np.where(ax == 0, P[:, 2], P[:, 0]), np.where(ax == 1, P[:, 2], P[:, 1])], 1) / .5; f.ajoute('pierre', P, N, uv, F, (1.15, 1.13, 1.08, 1))
    f.eclat([(x, y, z + .05) for x in (-.42, .42) for y in (-.3, .40) for z in (-.72, .72)], 'pierre', 1., .5); f.eclat([(x, y, z + .05) for x in (-.36, .36) for y in (.38, .535) for z in (-.64, .64)], 'pierre', 1.05, .5); return f


def trone():
    f = Forme(457); B = lambda a, b, l, e, n, t=.55: f.planche(a, b, l, e, n, t, None, .014, .002)
    for s in (-1, 1): poutre(f, (s * .46, 0, .40), (s * .46, 1.95, .46), .11, .11, (0, 0, 1), .5); poutre(f, (s * .46, 0, -.38), (s * .46, .78, -.38), .11, .11, (0, 0, 1), .5); poutre(f, (s * .46, .78, -.46), (s * .46, .78, .40), .13, .08, (0, 1, 0), .55); boule(f, A(s * .46, 2.0, .465), .075, OR_[:3], 'laiton', 2); boule(f, A(s * .46, .84, -.44), .060, OR_[:3], 'laiton', 2)
    poutre(f, (-.46, .44, -.38), (.46, .44, -.38), .11, .12, (0, 0, 1), .5); [B((x, .46, -.40), (x, .46, .42), .175, .05, (0, 1, 0), .6) for x in (-.36, -.18, 0, .18, .36)]; [B((x, .48, .40), (x, 1.70 + .16 * (1 - (x / .4) ** 2), .455), .160, .045, (0, 0, -1), .6) for x in (-.33, -.165, 0, .165, .33)]
    coussin(f, A(0, .535, 0), A(.40, .065, .36), 'toile', .30, 16, 2., (.46, .05, .06, 1)); coussin(f, A(0, 1.12, .385), A(.34, .42, .045), 'toile', .25, 16, 2., (.46, .05, .06, 1))
    for k in range(5): a = (k - 2) * .34; f.tube(A([np.sin(a) * .10, 1.82, .44], [np.sin(a) * .34, 1.90 + .30 * np.cos(a), .44]), [.030, .004], 7, 'laiton', OR_, .1)
    return f


def planeur():
    """Une voile tendue sur trois perches. Le repère : le milieu, l'avant vers -Z ; envergure 3,4 m."""
    f = Forme(458); n = 15; u = np.linspace(-1, 1, 2 * n + 1); v = np.linspace(0, 1, 9); G = np.array([[A(x * 1.70, .30 - .26 * abs(x) ** 1.3 + .12 * np.sin(np.pi * q) * (1 - abs(x)) ** .5, -.75 + .62 * abs(x) + q * (1.25 - .95 * abs(x))) for q in v] for x in u]); du, dv = np.gradient(G, axis=0), np.gradient(G, axis=1); N = np.cross(dv, du); N /= np.linalg.norm(N, axis=-1, keepdims=True); N *= np.sign(N[..., 1:2] + 1e-9); m = len(v); i = np.arange((len(u) - 1) * m).reshape(-1, m)[:, :-1].ravel()
    bande = np.array([[(.62, .12, .08, 1) if int((abs(x) * 5)) % 2 == 0 else (1.25, 1.10, .82, 1) for q in v] for x in u]).reshape(-1, 4); f.ajoute('toile', G.reshape(-1, 3), N.reshape(-1, 3), (G[..., [0, 2]] * .8).reshape(-1, 2), np.c_[i, i + 1, i + m + 1, i, i + m + 1, i + m], bande)
    for s in (-1, 1): k = np.linspace(0, 1, 9); f.tube(np.array([A(s * x * 1.70, .29 - .26 * x ** 1.3, -.75 + .62 * x) for x in k]), .017, 7, 'ecorce', (1, 1, 1, 1), .3); f.tube(A([s * .32, .27, -.30], [s * .30, -.55, -.10]), .013, 7, 'ecorce', (1, 1, 1, 1), .3); f.tube(A([s * .95, .18, -.25], [s * .30, -.55, -.10]), .004, 5, 'corde', (.9, .8, .6, 1), .05)
    f.tube(A([0, .29, -.75], [0, .38, .0], [0, .27, .50]), .018, 7, 'ecorce', (1, 1, 1, 1), .3); f.tube(A([-.36, -.55, -.10], [.36, -.55, -.10]), .016, 8, 'ecorce', (1, 1, 1, 1), .3); return f


# ---------------------------------------------------------------- la cuisine
def brochette():
    f = Forme(460); r = f.r
    for z in (-.032, .032):
        f.rondin((-.145, .018, z), (.145, .020, z * .9), .0032, .0026, 7, 2, 'bois', .02, .9)
        for k in range(6):
            c = A(-.085 + .034 * k, .020, z); W = r.normal(size=(24, 3)); W /= np.linalg.norm(W, axis=1, keepdims=True)
            if k % 2 == 0: f.eclat(c + W * A(.0165, .0160, .0175), 'pain', .62 * r.uniform(.8, 1.1), .1)
            else: boule(f, c, (.0065, .0165, .0165), [(.86, .70, .42), (.55, .08, .05), (.30, .42, .08)][k // 2], 'fruit', 2)
    return f


def burger():
    f = Forme(461); r = f.r; coussin(f, A(0, .012, 0), A(.060, .012, .060), 'pain', .75, 14, 6., (1.05, .95, .80, 1)); coussin(f, A(0, .033, 0), A(.062, .010, .062), 'pain', .75, 14, 6., (.36, .22, .15, 1)); f.planche((-.052, .045, 0), (.052, .045, 0), .104, .005, (0, 1, 0), 1.4, None, .002, .001, 'toile')
    t = np.linspace(0, 6.283, 60); f.tube(np.c_[np.cos(t) * (.060 + .004 * np.sin(t * 9)), .051 + .004 * np.sin(t * 13), np.sin(t) * (.060 + .004 * np.sin(t * 9))], .0042, 5, 'fruit', (.25, .48, .08, 1), .1); coussin(f, A(0, .070, 0), A(.061, .020, .061), 'pain', .9, 16, 6., (1.15, .92, .66, 1))
    for _ in range(34): a = r.uniform(0, 6.283); d = np.sqrt(r.random()) * .044; boule(f, A(np.cos(a) * d, .0895 - d * d * 7, np.sin(a) * d), (.0026, .0014, .0018), (.95, .88, .70), 'fruit', 0)
    return f


def viande_sechee():
    f = Forme(462); r = f.r
    for k in range(7):
        a = np.radians(r.uniform(-25, 25) + (90 if k % 3 == 2 else 0)); c = A(r.uniform(-.02, .02), .008 + .0065 * k, r.uniform(-.02, .02)); d = A(np.cos(a), 0, np.sin(a)) * r.uniform(.055, .078); q = np.linspace(-1, 1, 9); gaine(f, c + d * q[:, None] + np.c_[q * 0, .004 * np.sin(q * 4 + k), q * 0], np.tile(np.cross(d / np.linalg.norm(d), [0, 1, 0]) * .0155, (9, 1)) * (1 - .25 * q ** 2)[:, None], np.tile(A(0, .0036, 0), (9, 1)), 'pain', (.6, 1.), (.20 * r.uniform(.8, 1.2), .095, .070, 1), 12)
    return f


def croquette():
    f = Forme(463); r = f.r; tour(f, [(.030, .0), (.058, .012), (.072, .036), (.074, .042), (.068, .042), (.052, .016), (.002, .010)], 'bois', 30, (.6, .3), (.72, .50, .34, 1))
    for k in range(26): a = r.uniform(0, 6.283); d = np.sqrt(r.random()) * .050; W = r.normal(size=(16, 3)); W /= np.linalg.norm(W, axis=1, keepdims=True); f.eclat(A(np.cos(a) * d, .036 + r.uniform(0, .014) + .012 * (1 - d / .05), np.sin(a) * d) + W * .0115, 'pain', r.uniform(.5, .9), .1)
    return f


FER, ACIER, ETOILE_ = ((.60, .52, .46, 1), 'metal'), ((1.12, 1.16, 1.24, 1), 'metal'), ((1.05, 1.08, 1.15, 1), 'etoile')
MODELES = {'ob_branchage': branchage, 'ob_griffe': griffe, 'lance': lance, 'lance_fer': lambda: lance('metal'), 'epee': epee, 'epee_acier': lambda: epee('metal', (1.05, 1.07, 1.12, 1), OR_, .90), 'epee_etoile': lambda: epee('etoile', (1.1, 1.12, 1.18, 1), OR_, .94), 'massue': massue, 'arc': arc, 'arc_acier': lambda: arc('metal', (.55, .58, .64, 1)),
           'arbalete': arbalete, 'arbalete_acier': lambda: arbalete(True), 'bolas': bolas, **{'fleche' + ('' if g == 'pierre' else '_' + g): (lambda g=g: fleche(g)) for g in ('pierre', 'fer', 'narco', 'feu', 'grappin')}, **{'ob_fleche' + ('' if g == 'pierre' else '_' + g): (lambda g=g: paquet_de_fleches(g)) for g in ('pierre', 'fer', 'narco', 'feu', 'grappin')},
           'ob_casque_cuir': lambda: casque('cuir', CUIR, True), 'ob_gants_cuir': lambda: gantelets('cuir', CUIR), 'ob_jambieres_cuir': lambda: jambieres('cuir', CUIR), 'ob_bottes_cuir': lambda: bottes_d_armure('cuir', CUIR), 'ob_pantalon': lambda: jambieres('toile', (1.15, .92, .66, 1), True),
           **{f'ob_{n}_{s}': (lambda p=p, t=t, m=m: p(m, t)) for s, (t, m) in (('fer', FER), ('acier', ACIER), ('etoile', ETOILE_)) for n, p in (('casque', casque), ('plastron', plastron), ('gantelets', gantelets), ('jambieres', jambieres), ('bottes', bottes_d_armure))},
           'fondation_chaume': fondation_chaume, 'mur_chaume': mur_chaume, 'mur_porte_chaume': lambda: mur_chaume([(.90, 2.10, -1, 2.28)], 434), 'toit_chaume': toit_chaume, 'pignon_chaume': pignon_chaume, 'fondation_acier': fondation_acier, 'mur_acier': mur_acier, 'mur_porte_acier': lambda: mur_acier(True), 'toit_acier': toit_acier, 'pignon_acier': pignon_acier, 'porte_acier': porte_acier,
           'pieux': pieux, 'piege': piege, 'coffre_fort': coffre_fort, 'lampadaire': lampadaire, 'totem': totem, 'portail': portail, 'statue_raptor': statue, 'trone': trone, 'planeur': planeur, 'ob_brochette': brochette, 'ob_burger': burger, 'ob_viande_sechee': viande_sechee, 'ob_croquette': croquette,
           'selle': selle, 'selle_acier': lambda: selle(True)}
MIROIR = lambda q: Forme().pose(q(), np.diag([-1., 1, 1]))
MODELES.update({'pignon_chaume_b': lambda: MIROIR(pignon_chaume), 'pignon_acier_b': lambda: MIROIR(pignon_acier)})
if __name__ == '__main__':
    if sys.argv[1:] == ['images']: images(); sys.exit()
    for n in sys.argv[1:] or MODELES: MODELES[n]().ecrit(n)
