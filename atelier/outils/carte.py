"""Sculpte l'île : relief, rivière, mini-lac, étangs, biomes, ombres, et la place de chaque arbre et de chaque rocher.
   python3 carte.py          tout (environ 3 min), résultats dans jeu/carte/
   python3 carte.py --vite   sans l'érosion fine, pour essayer une idée

   Repère du dessin (relief) : x vers l'est, z vers le nord (la montagne), en mètres, centre de l'île en (0, 0). Mer à la hauteur 0.
   Repère du jeu : dans Godot, quand on regarde vers +z, la droite est vers -x. On retourne donc tout à la fin du relief
   (x du jeu = -1 - x du dessin) : la carte vue du ciel et le jeu montrent la même île, sans effet miroir.
   Les tableaux sont rangés [z, x] : une case par mètre, de -N/2 à N/2 - 1.
   L'île a d'abord été dessinée pour 2 km puis agrandie de 30 % : les places sont données sur ce premier dessin
   et multipliées par E. Les largeurs de rivière, la hauteur du relief et la taille des arbres ne changent pas."""
import json, os, sys, time
import numpy as np
from numba import njit, prange
from scipy.ndimage import gaussian_filter1d, gaussian_filter, map_coordinates, distance_transform_edt, zoom
from scipy.spatial import cKDTree as cKDTree_

N = 2816
E = 1.3125
ICI = os.path.dirname(os.path.abspath(__file__)) + '/../'
SORTIE = ICI + '../jeu/carte/'
BROUILLON = ICI + 'carte/'
VITE = '--vite' in sys.argv
os.makedirs(SORTIE, exist_ok=True); os.makedirs(BROUILLON, exist_ok=True)
Z, X = np.mgrid[-N // 2:N // 2, -N // 2:N // 2].astype(np.float32)
XD, ZD = X / E, Z / E                       # place sur le premier dessin
t0 = time.time()


def dis(*a): print(f'{time.time() - t0:6.1f} s ', *a, flush=True)
def doux(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mele(a, b, k): return a + (b - a) * k


# ---------------------------------------------------------------- bruits
@njit(parallel=True, fastmath=True, cache=True)
def _vagues(X, Z, pas, graine):
    H, W = X.shape; R = np.empty((H, W), np.float32)
    for j in prange(H):
        for i in range(W):
            x = X[j, i] / pas + 1000.; z = Z[j, i] / pas + 1000.; x0 = int(np.floor(x)); z0 = int(np.floor(z)); u = x - x0; v = z - z0
            s = 0.
            wu = u * u * u * (u * (u * 6 - 15) + 10); wv = v * v * v * (v * (v * 6 - 15) + 10)
            for a in range(2):
                for b in range(2):
                    h = (x0 + a) * 374761393 + (z0 + b) * 668265263 + graine * 982451653
                    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
                    an = ((h ^ (h >> 16)) & 0xffff) / 65536. * 6.2831853
                    s += (np.cos(an) * (u - a) + np.sin(an) * (v - b)) * (wu if a else 1 - wu) * (wv if b else 1 - wv)
            R[j, i] = s * 1.5
    return R


def vagues(pas, graine, x=None, z=None): return _vagues(X if x is None else x, Z if z is None else z, float(pas), graine)
def somme(pas, graine, n=5, g=.5, x=None, z=None): return sum(vagues(pas / 2 ** k, graine + k, x, z) * g ** k for k in range(n))


def cretes(pas, graine, n=6, g=.5, x=None, z=None):
    """Des arêtes de montagne : les détails s'accrochent surtout aux crêtes."""
    r = 0; poids = 1.; a = 1.
    for k in range(n):
        s = 1 - np.abs(vagues(pas / 2 ** k, graine + k, x, z)) * 1.35; s = np.clip(s, 0, 1) ** 2 * poids; r = r + s * a; poids = np.clip(s * 1.7, 0, 1); a *= g
    return r


# ---------------------------------------------------------------- l'eau : le dessin de la rivière et du lac
SOURCE = [(68, 432), (60, 408), (84, 366), (40, 318), (-8, 292), (-14, 244), (-66, 212), (-88, 168), (-140, 142), (-168, 100)]
LAC = (-214 * E, 34 * E, 86 * E, 54 * E, .35)               # centre x, z, demi-longueur, demi-largeur, angle
AVAL = [(-226, -14), (-206, -66), (-150, -104), (-140, -160), (-78, -204), (-60, -262), (-104, -318), (-86, -382), (-24, -430), (-12, -492), (-58, -556), (-52, -624), (4, -690), (6, -752), (-6, -800)]
SOURCE, AVAL = ([(a * E, b * E) for a, b in P] for P in (SOURCE, AVAL))
NIVEAU_LAC = 21.0
# Les étangs, pour trouver à boire partout : place sur le premier dessin, puis longueur, largeur (en mètres, depuis le centre) et angle
ETANGS = [(-405, -170, 21, 14, .6), (205, -95, 24, 15, -.3), (120, -430, 27, 18, .9),                             # plaines
          (520, 20, 19, 13, .4), (560, 330, 23, 16, 1.2), (400, 210, 16, 12, 0.), (790, 60, 20, 14, .5),             # jungle de l'ouest
          (-450, 110, 24, 15, -.5), (-720, 330, 18, 13, .8),                                                         # hautes terres
          (-560, -300, 26, 17, .3), (-690, -480, 20, 15, 1.1),                                                       # jungle de l'est
          (545, -420, 28, 18, -.2),                                                                                  # séquoias
          (-620, 520, 25, 17, .1), (-300, 420, 18, 13, .9),                                                          # neige et arbres roux
          (430, 420, 19, 13, .5)]                                                                                    # au pied du volcan


ARRIVEE = (96., -352.)                    # là où commence le joueur : une berge de sable au bord de la rivière, face à la montagne
CASCADE = .47                               # où la rivière tombe d'une falaise, entre la source (0) et le lac (1)
HAUT_CASCADE = 24.                          # hauteur de la chute, en mètres
# Des aiguilles de pierre coiffées de verdure : place (premier dessin), rayon et hauteur en mètres

# Les montagnes, comme dans ARK : des cônes géants posés chacun à sa place, qu'on reconnaît de loin et qui servent de repères.
# centre (premier dessin), rayon du pied, hauteur, rayon du sommet (mètres), creux de la pente, nervures
VOLCAN = (190, 560, 440, 350, 40, 1.95, 1.)
PIC_ROUGE = (-640, 170, 270, 205, 9, 1.75, .85)
PIC_BLANC = (-355, 560, 300, 262, 20, 1.45, .9)
PIC_VERT = (715, 215, 265, 165, 12, 1.55, .7)                 # dans la jungle de l'ouest, boisé presque jusqu'en haut
PETITS_PICS = [(455, 585, 210, 118, 8, 1.6, .7), (-90, 640, 170, 86, 6, 1.6, .7), (-560, 480, 170, 84, 10, 1.4, .7), (330, -600, 150, 72, 14, 1.35, .6), (-720, -300, 170, 88, 12, 1.4, .6),
               (640, -385, 118, 46, 5, 1.25, .55), (430, -520, 92, 34, 4, 1.25, .5), (-775, -110, 120, 52, 5, 1.3, .6), (-650, -165, 84, 32, 4, 1.25, .5)]
CRATERE = (44., 21.)                        # profondeur du cratère, rayon du lac de lave (mètres)
MARAIS = (-335, -585, 200, 150, .25, 1.35)  # centre, demi-axes (premier dessin), angle, niveau de l'eau


def courbe(P, pas=3.):
    """Une courbe douce qui passe par tous les points, avec un point tous les 3 m."""
    P = np.array(P, float); P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); S = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]; n = max(2, int(np.linalg.norm(c - b) / pas)); t = np.linspace(0, 1, n, endpoint=False)[:, None]
        S.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(S + [P[-2][None]])


def cours(P):
    """Le tracé d'une rivière : la courbe qui passe par les points, arrondie pour qu'aucun virage ne casse."""
    c = courbe(P); q = np.arange(len(c)); bout = doux(0, 22, np.minimum(q, len(c) - 1 - q))[:, None]; return mele(c, gaussian_filter1d(c, 9, axis=0, mode='nearest'), bout)


def lieu_de_la_cascade():
    c = cours(SOURCE); k = int(len(c) * CASCADE); s = c[k + 3] - c[k - 3]; return c[k], s / np.linalg.norm(s)


def lac_distance(x, z):
    """0 au milieu du lac, 1 sur la rive. La rive n'est pas un ovale parfait."""
    cx, cz, a, b, t = LAC; u = x - cx; v = z - cz; p = (u * np.cos(t) + v * np.sin(t)) / a; q = (-u * np.sin(t) + v * np.cos(t)) / b
    an = np.arctan2(q, p); return np.hypot(p, q) / (1 + .16 * np.sin(an * 2 + .6) + .10 * np.sin(an * 3 + 2.) + .05 * np.sin(an * 5))


# ---------------------------------------------------------------- les biomes : où est quoi (0 à 1)
def bosse(x, z, rx, rz, t=0., flou=.45):
    u = XD - x; v = ZD - z; p = (u * np.cos(t) + v * np.sin(t)) / rx; q = (-u * np.sin(t) + v * np.cos(t)) / rz
    d = np.hypot(p, q) + somme(260, 77, 4) * .28; return 1 - doux(1 - flou, 1 + flou * .55, d)


def montagne(m, graine):
    """Un cône à la pente creuse, strié du sommet au pied par des nervures qui se divisent en descendant."""
    cx, cz, R, haut, tete, creux_, force = m; q0 = int(R * 1.5); i0, j0 = int(cx * E) + N // 2, int(cz * E) + N // 2; ici = (slice(max(j0 - q0, 0), min(j0 + q0, N)), slice(max(i0 - q0, 0), min(i0 + q0, N))); x, z = X[ici], Z[ici]; S = lambda pas, g, n: somme(pas, g, n, x=x, z=z)
    dx, dz = x - cx * E, z - cz * E; an = np.arctan2(dz, dx); r0 = np.hypot(dx, dz); f1, f2, f3 = np.random.default_rng(graine).uniform(0, 6.28, 3)
    r = r0 / (1 + (.13 * np.sin(an * 2 + f1) + .08 * np.sin(an * 3 + f2) + .05 * np.sin(an * 5 + f3)) * doux(tete * .6, tete + R * .25, r0)) + S(150, graine, 3) * R * .11 * doux(tete, R * .5, r0)
    t = np.clip((r - tete) / (R - tete), 0, 1); h = haut * (1 - t) ** creux_
    tourne = an + S(110, graine + 5, 3) * .22 * doux(tete, R * .6, r0); nerf = np.zeros_like(r0)
    for large, a, g in ((46., .72, 0), (17., .28, 20)):
        o = np.log2(np.maximum(2 * np.pi * r0 / large, 1e-3)); tot = np.zeros_like(r0); v = np.zeros_like(r0)
        for k in range(2, 9):
            w = np.clip(1 - np.abs(o - k), 0, 1)
            if w.max() <= 0: continue
            q = 2 ** k / 6.283; n_ = np.abs(_vagues((np.cos(tourne) * q + 40).astype(np.float32), (np.sin(tourne) * q + r0 / (large * 9) + 40).astype(np.float32), 1., graine + 11 + k + g)); v += w * (1 - np.clip(n_ * 1.7, 0, 1)) ** 1.3; tot += w
        nerf += a * v / np.maximum(tot, 1e-3)
    bosses = 1 + .75 * S(75, graine + 31, 3); reste = np.sqrt(np.clip(1 - t, 0, 1)) * (haut / 250) ** .5      # par endroits la paroi est lisse, ailleurs elle est très découpée
    h += (nerf - .42) * 34 * force * bosses * doux(tete * .5, tete + R * .16, r0) * reste + (cretes(34, graine + 41, 4, .5, x, z) - .5) * 9 * force * doux(.02, .12, t) * reste * doux(-.3, .4, S(90, graine + 47, 2))
    H_, T_ = np.zeros((N, N), np.float32), np.ones((N, N), np.float32); H_[ici] = h * (r0 < q0 - 2); T_[ici] = t; return H_, T_


def relief():
    dis('grandes formes')
    # contour de l'île : des caps et des baies
    an = np.arctan2(Z, X); r = np.hypot(XD * .97, ZD * 1.02)
    bord = 868 + 62 * np.sin(an * 2 + .9) + 38 * np.sin(an * 3 + 2.2) + 30 * np.sin(an * 5 + .4) + somme(420, 5, 5) * 120
    bord -= 150 * np.exp(-((XD - 640) ** 2 + (ZD + 640) ** 2) / 170. ** 2) + 100 * np.exp(-((XD + 860) ** 2 + (ZD - 360) ** 2) / 120. ** 2) + 90 * np.exp(-((XD + 60) ** 2 + (ZD + 900) ** 2) / 120. ** 2)
    cote = np.minimum((bord - r) * E, N / 2 - 70 - np.maximum(np.abs(X), np.abs(Z)) + somme(90, 7, 3) * 14)      # > 0 : à terre, en mètres depuis la côte ; toujours de l'eau au bord de la carte

    # vastes ondulations : la terre monte doucement vers le nord
    dans = np.clip(cote, 0, None)
    H = 26 * (1 - np.exp(-dans / 210.)) + 1.8 * doux(0, 40, cote)
    H += doux(60, 420, cote) * (somme(520, 11, 4) * 10 + 7)

    # biomes
    B = {}
    dx = somme(260, 41, 4) * 95; dz = somme(260, 47, 4) * 95; x2, z2 = (X + dx).astype(np.float32), (Z + dz).astype(np.float32)
    mont = lambda x, z, rx, rz, t: np.exp(-(((x2 / E - x) * np.cos(t) + (z2 / E - z) * np.sin(t)) / rx) ** 2 - ((-(x2 / E - x) * np.sin(t) + (z2 / E - z) * np.cos(t)) / rz) ** 2)
    monts = [VOLCAN, PIC_ROUGE, PIC_BLANC, PIC_VERT] + PETITS_PICS; cones = [montagne(m, 500 + 40 * k) for k, m in enumerate(monts)]
    massif = np.maximum.reduce([c[0] for c in cones]); dis('montagnes')
    vallee = 1 - .60 * np.exp(-((XD - 40) / 62) ** 2 - ((ZD - 395) / 120) ** 2); massif *= vallee          # la vallée d'où sort la rivière
    B['montagne'] = np.maximum.reduce([doux(.10, .34, c[0] / m[3]) for c, m in zip(cones, monts)])
    B['volcan'] = 1 - doux(.62, .98, cones[0][1]); B['rouge'] = 1 - doux(.66, .98, cones[1][1])
    B['neige'] = np.maximum(bosse(-475, 575, 345, 245, .1, .30), 1 - doux(.62, .95, cones[2][1]))
    B['sequoia'] = bosse(560, -440, 265, 215, -.4)
    B['foret'] = bosse(610, 110, 270, 270, .3)
    B['rocaille'] = bosse(-600, 130, 240, 210, .2)
    B['sud'] = bosse(-560, -440, 275, 235, .4)
    B['dore'] = np.clip(bosse(-470, 500, 470, 330, .1, .35) - B['neige'] * 1.2, 0, 1) * (1 - np.clip(massif / 60, 0, 1))      # une bande d'arbres roux, juste avant la neige
    B['plaine'] = np.maximum(bosse(120, -150, 330, 260, .3), bosse(-140, -420, 210, 260, 0.))

    # le plateau de neige : plus haut que le reste, avec de grandes congères rondes
    H += B['neige'] * (1 - B['montagne']) * doux(60, 330, cote) * (30 + somme(260, 83, 3) * 10)

    # collines rondes dans les bosquets et la forêt, presque plat dans les plaines
    coll = np.clip(somme(230, 21, 3, .42) + .25, 0, None) ** 1.25
    H += coll * 46 * np.clip(B['rocaille'] * 1.15 + B['foret'] * .75 + B['sud'] * .9 + .32, 0, 1.2) * doux(30, 260, cote) * (1 - .66 * B['plaine'])
    H += np.clip(somme(180, 31, 3) + .1, 0, None) * 16 * B['sequoia'] * doux(40, 200, cote)
    B['raide'] = np.zeros_like(H)
    # des falaises : le terrain se casse le long de longues lignes, et on trouve toujours un passage en pente douce à côté
    ligne = somme(430, 161, 3, .42) > .10; zone_ = doux(.02, .30, somme(330, 171, 2) + .10) * doux(70, 200, cote) * (1 - B['montagne']) * (1 - .55 * B['sequoia'])
    pres_du_depart = np.hypot(XD + 317, ZD + 62); pres_du_lac = np.hypot(XD + 214, ZD - 34); zone_ = zone_ * doux(120, 210, pres_du_depart) * doux(130, 210, pres_du_lac)
    from scipy.ndimage import label
    for sens in (True, False):                                 # les îlots et les trous trop petits disparaissent
        pieces, n_ = label(ligne == sens); petits = np.bincount(pieces.ravel()) < 90000; petits[0] = False; ligne = ligne ^ petits[pieces]
    d_ = (distance_transform_edt(ligne) - distance_transform_edt(~ligne)).astype(np.float32); trace = (np.abs(d_) < 1.6) & (doux(.05, .45, zone_) > .25); pieces, n_ = label(trace, np.ones((3, 3))); taille_ = np.bincount(pieces.ravel()); garde = taille_ > 420; garde[0] = False; dis('falaises gardées', int(garde.sum()), 'sur', n_)
    # chaque endroit prend la force de la ligne la plus proche : la falaise monte d'un coup, puis le terrain redescend tout doucement derrière
    idx = distance_transform_edt(np.abs(d_) >= 1.6, return_distances=False, return_indices=True); force_ = (doux(.05, .45, zone_) * garde[pieces]).astype(np.float32)[idx[0], idx[1]]; force_ = gaussian_filter(force_, 24)
    d_ = mele(gaussian_filter(d_, 3), gaussian_filter(d_, 16), doux(18, 50, np.abs(d_))); u_ = d_ + somme(150, 163, 2) * 12 + somme(58, 164, 3) * 8 + (cretes(34, 166, 3) - .5) * 4; large = mele(4.5, 11, doux(-.35, .35, somme(120, 168, 2))); replat = mele(1, 9, doux(-.2, .4, somme(150, 169, 2)))
    haut_ = mele(14, 27, doux(-.2, .3, somme(300, 175, 2))); gradins = .46 * doux(-replat - large, -replat, u_) + .54 * doux(0, large, u_)          # deux marches, et entre les deux un replat plus ou moins large
    H += force_ * gradins * haut_ * (1 - doux(20, 260, d_)); B['raide'] = np.maximum(B['raide'], np.exp(-(u_ / 13) ** 2) * doux(.1, .5, force_))

    # les montagnes, et de longs contreforts à leurs pieds
    ar = cretes(260, 51, 7, .50, x2, z2); H += massif * doux(10, 150, cote) + doux(6, 60, massif) * (1 - doux(110, 240, massif)) * (ar - .35) * 22 * doux(15, 120, cote)

    # la falaise de la cascade, en travers de la rivière
    C, sens = lieu_de_la_cascade(); s = (X - C[0]) * sens[0] + (Z - C[1]) * sens[1] + somme(46, 181, 3) * 7; lat = -(X - C[0]) * sens[1] + (Z - C[1]) * sens[0]; loin_ = doux(14, 120, np.abs(lat)); s = s + loin_ * (somme(170, 183, 3) * 62 + (cretes(60, 184, 3) - .5) * 20) - np.clip(np.abs(lat) - 20, 0, None) ** 1.35 * .055
    haut = HAUT_CASCADE * (1 - doux(-3.5 - 5 * loin_, 2.5 + 5 * loin_, s)) * np.exp(-(lat / 175) ** 2) * (1 - doux(190, 360, -s)); H += haut; B['raide'] = np.maximum(B['raide'], np.exp(-(s / 9) ** 2) * np.exp(-(lat / 175) ** 4))

    # le marais : tout plat, à fleur d'eau, avec des chenaux et des buttes
    cx, cz, a, b, t, niv = MARAIS; B['marais'] = bosse(cx, cz, a, b, t, .16); large = bosse(cx, cz, a * 1.55, b * 1.7, t, .40); H = mele(H, np.minimum(H, 5.5 + np.clip(H - 5.5, 0, None) * .22), large); B['raide'] *= 1 - B['marais']; fond_ = niv - .14 + somme(58, 191, 4) * .95 - .95 * np.exp(-(somme(120, 195, 3) / .10) ** 2) + 1.7 * doux(.20, .46, somme(44, 197, 3))
    H = mele(H, fond_, doux(.05, .75, B['marais']))

    # le bord de mer : plage en pente douce, falaises au nord et à l'est, fond marin
    falaise = np.clip(doux(-.05, .5, np.sin(an - .35)) * .9 + somme(300, 71, 2) * .7, 0, 1) ; falaise *= doux(.35, .75, falaise)
    plage = np.clip(cote / 66., 0, 1); bas = 3.3 * plage ** 1.15
    recul = np.clip(46 + somme(190, 74, 3) * 60, 22, 95); monte_ = np.clip(.20 + somme(150, 75, 2) * .28, .07, .42); libre = massif * doux(26, 150, cote)
    H = np.where(cote > 0, mele(np.minimum(H, bas + np.logaddexp(0, (cote - recul) / 7) * 7 * monte_ + np.clip(cote - recul - 50, 0, None) ** 1.3 * .35 + libre), H * doux(-4, 14, cote), falaise), 0)
    fond = np.where(cote < 0, -np.clip(-cote, 0, None) * mele(.060, .30, falaise), 0); H = H + np.maximum(fond, -34 + somme(120, 73, 3) * 2)
    return H.astype(np.float32), cote.astype(np.float32), {k: v.astype(np.float32) for k, v in B.items()}, falaise.astype(np.float32)


# ---------------------------------------------------------------- érosion : la pluie creuse et dépose
@njit(fastmath=True, cache=True)
def pluie(H, dur, gouttes, graine, inertie=.06, porte=5.5, depose=.28, erode=.30, evapore=.014, rayon=3, vie=60):
    np.random.seed(graine); n = H.shape[0]
    P = [(a, b, max(0., rayon - np.hypot(a, b))) for a in range(-rayon, rayon + 1) for b in range(-rayon, rayon + 1) if np.hypot(a, b) < rayon]; tot = sum([p[2] for p in P])
    for g in range(gouttes):
        x = np.random.random() * (n - 12) + 5; z = np.random.random() * (n - 12) + 5
        if H[int(z), int(x)] < 1.: continue
        dx = 0.; dz = 0.; v = 1.; eau = 1.; sed = 0.
        for _ in range(vie):
            i = int(x); j = int(z); u = x - i; w = z - j
            a = H[j, i]; b = H[j, i + 1]; c = H[j + 1, i]; d = H[j + 1, i + 1]
            gx = (b - a) * (1 - w) + (d - c) * w; gz = (c - a) * (1 - u) + (d - b) * u; h = a * (1 - u) * (1 - w) + b * u * (1 - w) + c * (1 - u) * w + d * u * w
            dx = dx * inertie - gx * (1 - inertie); dz = dz * inertie - gz * (1 - inertie); l = np.hypot(dx, dz)
            if l < 1e-6: break
            dx /= l; dz /= l; x += dx; z += dz
            if x < 5 or z < 5 or x > n - 7 or z > n - 7: break
            i2 = int(x); j2 = int(z); u2 = x - i2; w2 = z - j2
            h2 = H[j2, i2] * (1 - u2) * (1 - w2) + H[j2, i2 + 1] * u2 * (1 - w2) + H[j2 + 1, i2] * (1 - u2) * w2 + H[j2 + 1, i2 + 1] * u2 * w2
            dh = h2 - h; cap = max(-dh, .01) * v * eau * porte
            if sed > cap or dh > 0:
                q = min(dh, sed) if dh > 0 else (sed - cap) * depose; sed -= q
                H[j, i] += q * (1 - u) * (1 - w); H[j, i + 1] += q * u * (1 - w); H[j + 1, i] += q * (1 - u) * w; H[j + 1, i + 1] += q * u * w
            else:
                q = min((cap - sed) * erode, -dh) * dur[j, i]
                for a2, b2, p in P: H[j + b2, i + a2] -= q * p / tot
                sed += q
            v = np.sqrt(max(v * v - dh * 4., 0.01)); eau *= 1 - evapore
            if h2 < -.5: break
    return H


@njit(parallel=True, fastmath=True, cache=True)
def eboule(H, talus, tours):
    """Les pentes trop raides s'éboulent (talus : pente maximale par mètre, selon l'endroit)."""
    n = H.shape[0]
    for _ in range(tours):
        D = np.zeros_like(H)
        for j in prange(1, n - 1):
            for i in range(1, n - 1):
                s = 0.
                for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    e = H[j + b, i + a] - H[j, i]; t = talus[j, i]
                    if e > t: s += (e - t) * .20
                    elif e < -t: s += (e + t) * .20
                D[j, i] = s
        H = H + D
    return H


# ---------------------------------------------------------------- creuser le lit
def pres_du_trace(P, x, z):
    """Pour chaque endroit : la distance au tracé P, et entre quels points on se trouve (k, k2 et la fraction)."""
    from scipy.spatial import cKDTree
    q = np.c_[x, z]; _, k = cKDTree(P).query(q); mieux = None
    for v in (-1, 1):
        k2 = np.clip(k + v, 0, len(P) - 1); s = P[k2] - P[k]; f = np.clip(((q - P[k]) * s).sum(1) / np.maximum((s * s).sum(1), 1e-6), 0, 1); d = np.hypot(*(P[k] + s * f[:, None] - q).T)
        if mieux is None: mieux = [d, k2, f]
        else: m = d < mieux[0]; mieux = [np.where(m, a, b) for a, b in zip((d, k2, f), mieux)]
    return mieux[0].astype(np.float32), k, mieux[1], mieux[2].astype(np.float32)


def creuse_l_eau(H, cote):
    haut = cours(SOURCE); bas = cours(AVAL)
    lire = lambda P, H=H: map_coordinates(gaussian_filter(H, 5), [P[:, 1] + N // 2, P[:, 0] + N // 2], order=1)
    # le niveau de l'eau descend toujours, en suivant le terrain d'assez près
    kc = int(len(haut) * CASCADE); h = lire(haut) - 1.2 - HAUT_CASCADE * (np.arange(len(haut)) < kc) * np.clip(np.arange(len(haut)) / 40, 0, 1) - HAUT_CASCADE * .5 * np.exp(-((np.arange(len(haut)) - kc) / 2.5) ** 2) * 0; h = np.minimum.accumulate(h); h = np.maximum(h, NIVEAU_LAC); h[0] = max(h[0], h[1]); dernier = doux(.80, 1., np.linspace(0, 1, len(h))); h = mele(h, NIVEAU_LAC, dernier); h = np.minimum.accumulate(gaussian_filter(h, 5, mode='nearest')); h[-1] = NIVEAU_LAC
    h = h + HAUT_CASCADE * (np.arange(len(h)) < kc) * np.clip(np.arange(len(h)) / 40, 0, 1)      # la marche, d'un coup
    b = np.minimum(lire(bas) - 1.0, NIVEAU_LAC); b[0] = NIVEAU_LAC; b = np.minimum.accumulate(b); b = np.clip(b, .0, None); b = np.minimum.accumulate(gaussian_filter(b, 6, mode='nearest')); b = np.minimum(b, NIVEAU_LAC); k = int(np.argmax(map_coordinates(cote, [bas[:, 1] + N // 2, bas[:, 0] + N // 2], order=1) < 30)) or len(b); b = np.maximum(b * doux(len(b), k - 40, np.arange(len(b))), 0.)
    b = np.minimum.accumulate(b)
    lh = np.linspace(4.5, 13., len(haut)) * np.clip(.25 + np.arange(len(haut)) / 12, 0, 1); lb = np.linspace(15., 24., len(bas)); lb[-40:] = np.linspace(lb[-40], 44, 40)          # largeur (m)
    lh = lh * (1 + .16 * np.sin(np.arange(len(haut)) * .13)); lh[kc:kc + 7] = np.maximum(lh[kc:kc + 7], [15, 16, 15, 13, 11, 9, 7.5]); lb = lb * (1 + .24 * np.sin(np.arange(len(bas)) * .11 + 1) + .10 * np.sin(np.arange(len(bas)) * .047))
    P = np.vstack([haut, bas]); niv = np.r_[h, b]; larg = np.r_[lh, lb]; brin = np.r_[np.zeros(len(haut)), np.ones(len(bas))]
    # pour chaque case : le point de rivière le plus proche
    lit = np.ones((N, N), bool); id_ = np.zeros((N, N), np.int32); fin = 2
    for q in range(len(P)):
        i, j = int(round(P[q, 0])) + N // 2, int(round(P[q, 1])) + N // 2; lit[j, i] = False; id_[j, i] = q
    pres = distance_transform_edt(lit) < 100; J, I = np.nonzero(pres); d, k, k2, f = pres_du_trace(P, X[J, I], Z[J, I]); nv = mele(niv[k], niv[k2], f); lg = mele(larg[k], larg[k2], f)
    def lisse(v, s_=11):                                      # loin du lit, le niveau et la largeur varient en douceur, même à l'intérieur d'un virage
        g_, m_ = np.zeros((N, N), np.float32), np.zeros((N, N), np.float32); g_[J, I] = v; m_[J, I] = 1; return (gaussian_filter(g_, s_) / np.maximum(gaussian_filter(m_, s_), 1e-4))[J, I]
    q_ = doux(2, 16, d - lg / 2); nv = mele(nv, lisse(nv), q_); lg = mele(lg, lisse(lg), q_)
    d = d + somme(26, 81, 3)[J, I] * 1.6 * doux(1, 6, d) + somme(70, 84, 2)[J, I] * 4.5 * doux(3, 10, d) * brin[k]
    b = lg / 2; prof = 1.05 + .75 * brin[k]
    fond = nv - prof * (1 - (np.clip(d / b, 0, 1)) ** 2) - .05
    raide = nv + .22 * doux(b, b + 2.5, d) + np.clip(d - b - 2.0, 0, None) * .16 + (np.clip(d - b - 9, 0, None) / 13) ** 1.7 * 2.2
    plate = nv + .10 * doux(b, b + 2.5, d) + np.clip(d - b - 1.0, 0, None) * .062 + (np.clip(d - b - 17, 0, None) / 15) ** 1.7 * 2.4          # en aval : de larges bancs de sable
    berge = mele(raide, plate, brin[k])
    cible = np.where(d < b, fond, np.minimum(berge, np.maximum(H[J, I], nv + .25)))
    av = brin[k]; k = (1 - doux(b + 9 + 12 * av, b + 46 + 26 * av, d)) * doux(-4, 30, cote[J, I]); v = H[J, I].copy(); cible = np.where(cote[J, I] < 14, np.minimum(cible, np.maximum(v, -.9)), cible); cible = np.where(cote[J, I] < 0, np.minimum(cible, v), cible)
    neuf = np.where(d < b + 1, cible, np.where(v > cible, mele(v, cible, k), np.maximum(v, cible * k + v * (1 - k)))); E_ = np.zeros((N, N), np.float32); E_[J, I] = neuf - v; pied = (cote[J, I] > 4)
    C, _ = lieu_de_la_cascade(); chute = 1 - doux(45, 85, np.hypot(X[J, I] - C[0], Z[J, I] - C[1])); e1, e2 = gaussian_filter(E_, 7)[J, I], gaussian_filter(E_, 20)[J, I]      # plus on s'éloigne du lit, plus le creusement est adouci
    ecart = mele(mele(neuf - v, e1, doux(b + 3, b + 12, d)), e2, doux(b + 14, b + 40, d)) * (1 - doux(72, 98, d)); ecart = mele(ecart, neuf - v, chute); f_ = v + ecart; f_ = np.where((d > b + 1.5) & pied, np.maximum(f_, nv + .16 - .05 * np.clip(d - b - 9, 0, None) - .0030 * np.clip(d - b - 9, 0, None) ** 2), f_); H[J, I] = f_
    # le mini-lac : une cuvette, avec une rive en pente douce
    dl = lac_distance(X, Z); bord = (dl - 1) * 66
    cuve = NIVEAU_LAC - 5.2 * (1 - np.clip(dl, 0, 1) ** 2.2) - .06; rive = NIVEAU_LAC + .08 + np.clip(bord, 0, None) * .060 + (np.clip(bord - 22, 0, None) / 20) ** 1.6 * 2.
    k = 1 - doux(24, 76, bord); H2 = np.where(dl < 1, np.minimum(cuve, NIVEAU_LAC - .06), mele(H, np.where(H > rive, rive, np.maximum(H, NIVEAU_LAC + .08 + np.clip(bord, 0, 40) * .02)), k))
    # l'entrée et la sortie de la rivière restent ouvertes
    lit_d = np.full((N, N), 1e3, np.float32); lit_d[J, I] = d - b; ouvre = (lit_d < 1.) & (dl > 1); H2[ouvre] = np.minimum(H2[ouvre], H[ouvre])
    niveau = np.full((N, N), -100., np.float32); m = d < b + 5; niveau[J[m], I[m]] = nv[m]; niveau[dl < 1.10] = NIVEAU_LAC; niveau[(cote < 45) & (H2 < 2)] = np.maximum(niveau[(cote < 45) & (H2 < 2)], 0.)
    mer = int(np.argmax(map_coordinates(cote, [bas[:, 1] + N // 2, bas[:, 0] + N // 2], order=1) < 7)) or len(bas)      # la rivière s'arrête où la mer commence
    riv = [[[round(float(p[0]), 2), round(float(p[1]), 2), round(float(n), 3), round(float(l), 2)] for p, n, l in zip(a, b_, c)] for a, b_, c in ((haut[:kc], niv[:kc], larg[:kc]), (haut[kc:], niv[kc:len(haut)], larg[kc:len(haut)]), (bas[:mer], niv[len(haut):][:mer], larg[len(haut):][:mer]))]
    return H2.astype(np.float32), niveau, lit_d, dl.astype(np.float32), riv


def coin_plat(H, lit_d, x, z, rayon, cherche=130):
    """L'endroit le plus plat autour de (x, z), au sec et assez loin de la rivière."""
    from scipy.ndimage import maximum_filter, minimum_filter
    i, j, R, r = int(x) + N // 2, int(z) + N // 2, int(cherche + rayon + 8), int(rayon / 4); h = H[j - R:j + R:4, i - R:i + R:4]; e = maximum_filter(h, 2 * r + 1) - minimum_filter(h, 2 * r + 1); bas = minimum_filter(h, 2 * r + 1); l = lit_d[j - R:j + R:4, i - R:i + R:4]
    q = np.arange(-R, R, 4.); u, v = np.meshgrid(q, q); d = np.hypot(u, v); note = e + d * .035 + 1e3 * ((bas < 4) | (l < rayon + 25) | (d > cherche)); k = np.unravel_index(int(np.argmin(note)), note.shape); return float(i - N // 2 + q[k[1]]), float(j - N // 2 + q[k[0]])


def creuse_le_cratere(H):
    """Des parois raides, un rebord déchiqueté, et au fond un lac de lave."""
    cx, cz, R, haut, tete, _, _ = VOLCAN; prof, feu = CRATERE; dx, dz = X - cx * E, Z - cz * E; r = np.hypot(dx, dz); ici = r < tete * 1.6; an = np.arctan2(dz, dx)
    bord = float(np.median(H[(r > tete - 4) & (r < tete + 4)])); rr = r + somme(26, 611, 3) * 6 * doux(feu, tete * .7, r); dedans = bord - prof + (np.clip(rr - feu + 2, 0, None) / (tete - feu)) ** .62 * prof * 1.02 + somme(9, 613, 3) * 2.2 * doux(feu, feu + 8, r)
    fond = bord - prof - 3.0 * (1 - np.clip(r / feu, 0, 1) ** 2); dedans = np.where(r < feu - 2, fond, dedans); creneau = H + (somme(34, 617, 3) * 20 + 17 * np.sin(an + 1.9) - 7) * np.exp(-((r - tete - 1) / 14) ** 2)
    H = np.where(ici, np.where(r < tete + 1, np.minimum(dedans, creneau), creneau), H); return H.astype(np.float32), dict(centre=[round(cx * E, 2), round(cz * E, 2)], niveau=round(bord - prof + .15, 2), rayon=feu + 3, bord=round(bord, 1), tete=tete)


def fait_le_marais(H, niveau, B):
    """L'eau du marais : une seule nappe, dont les bords passent sous la terre ferme."""
    cx, cz, a, b, t, niv = MARAIS; m = B['marais']; ceinture = (m > .02) & (m < .30); H = np.where(ceinture, np.maximum(H, niv + .10 + 1.1 * doux(.30, .14, m)), H).astype(np.float32); niveau[(m > .02) & (H < niv + .02)] = niv; rv = []
    for w in np.linspace(0, 2 * np.pi, 145)[:-1]:
        l = np.linspace(.3, 2.2, 400); px, pz = l * a * E * np.cos(w), l * b * E * np.sin(w); qx, qz = cx * E + px * np.cos(t) - pz * np.sin(t), cz * E + px * np.sin(t) + pz * np.cos(t); v = map_coordinates(m, [qz + N // 2, qx + N // 2], order=1); k = int(np.argmax(v < .16)); rv.append([round(float(qx[k]), 2), round(float(qz[k]), 2)])
    return H, dict(centre=[round(cx * E, 2), round(cz * E, 2)], niveau=niv, rive=rv)


# ---------------------------------------------------------------- les sentiers : ils relient les lieux et montent en lacets sur les montagnes
def taille_un_sentier(H, P, haut, demi, monte, descend, chemin):
    """Pose une bande plate le long du tracé P (points tous les 2 m environ), avec des talus de chaque côté."""
    lit = np.ones((N, N), bool); lit[np.clip(np.round(P[:, 1]).astype(int) + N // 2, 0, N - 1), np.clip(np.round(P[:, 0]).astype(int) + N // 2, 0, N - 1)] = False; J, I = np.nonzero(distance_transform_edt(lit) < 28); d, k, k2, f = pres_du_trace(P, X[J, I], Z[J, I]); hp = mele(haut[k], haut[k2], f); demi = demi[k] if np.ndim(demi) else demi; d = np.maximum(d + somme(18, 631, 2)[J, I] * .7, 0)
    e = np.clip(d - demi, 0, None); v = H[J, I]; bout = (k < 3) | (k > len(P) - 4); fondu = np.where(bout, 1 - doux(demi, demi + 5, d), 1 - doux(9, 25, d + somme(14, 635, 2)[J, I] * 4)); casse = (cretes(11, 637, 3)[J, I] - .5) * 1.5 * doux(1, 5, e)
    # un nouveau sentier ne coupe pas ceux qui existent déjà
    neuf = np.clip(v, hp - e * descend + np.minimum(casse, 0), hp + e * monte + np.maximum(casse, 0)); deja = 1 - doux(4, 11, distance_transform_edt(chemin < .2)[J, I]) if chemin.any() else 0.; fondu = fondu * (1 - deja * doux(.25, 1.1, np.abs(neuf - v)))
    H[J, I] = mele(v, neuf, fondu); chemin[J, I] = np.maximum(chemin[J, I], 1 - doux(demi * .75, demi * 1.7, d)); return H


def adoucit(h, pas=.80):
    """La hauteur le long d'un sentier, sans jamais monter ni descendre de plus de pas mètres tous les 2 m : on coupe les bosses, on comble les creux."""
    a, b = np.array(h, float), np.array(h, float)
    for i in range(1, len(h)): a[i] = min(a[i], a[i - 1] + pas); b[i] = max(b[i], b[i - 1] - pas)
    for i in range(len(h) - 2, -1, -1): a[i] = min(a[i], a[i + 1] + pas); b[i] = max(b[i], b[i + 1] - pas)
    return gaussian_filter1d((a + b) / 2, 2, mode='nearest')


def lacet(H, m, depart, sens, pente=.33, jambe=105):
    """Monte en zigzag sur un seul versant, toujours à la même pente (jambe : nombre de pas de 2 m entre deux virages)."""
    cx, cz, R, haut, tete = m[0] * E, m[1] * E, m[2], m[3], m[4]; L = gaussian_filter(H, 12); gz, gx = np.gradient(L); q = lambda a, x, z: float(map_coordinates(a, [[z + N // 2], [x + N // 2]], order=1)[0])
    x, z = cx + np.cos(depart) * R * .86, cz + np.sin(depart) * R * .86; P = [(x, z)]; dx = dz = 0.
    fait, an0, virages = 0, None, []
    for _ in range(1100):
        r = np.hypot(x - cx, z - cz); an = np.arctan2(z - cz, x - cx); an0 = an if an0 is None else an0; fait += 1
        if fait > 18 and (fait > jambe or abs((an - an0 + np.pi) % (2 * np.pi) - np.pi) > 1.15): sens, fait, an0 = -sens, 0, an; virages.append(len(P) + 1)
        if r < tete + 3: break
        a, b = q(gx, x, z), q(gz, x, z); s = np.hypot(a, b) + 1e-6; f = min(1., pente / s); ux, uz = (cx - x) / r, (cz - z) / r; w = .65 * doux(.12, .5, s); gxn, gzn = (a / s * w + ux * (1 - w)), (b / s * w + uz * (1 - w)); l = np.hypot(gxn, gzn); gxn /= l; gzn /= l; c = np.sqrt(1 - f * f); vx, vz = gxn * f - gzn * c * sens, gzn * f + gxn * c * sens
        dx = dx * .8 + vx * .2 if dx or dz else vx; dz = dz * .8 + vz * .2 if dx or dz else vz; l = np.hypot(dx, dz); x += dx / l * 2; z += dz / l * 2; P.append((x, z))
    P = np.array(P); P = P[:int(np.argmin(np.hypot(P[:, 0] - cx, P[:, 1] - cz))) + 1]; h = map_coordinates(H, [P[:, 1] + N // 2, P[:, 0] + N // 2], order=1); h = adoucit(np.maximum.accumulate(gaussian_filter(h, 9, mode='nearest'))); q = np.arange(len(P)); large = 2.1 + 2.6 * np.exp(-(np.min([np.abs(q - v) for v in virages + [-99]], 0) / 4.) ** 2); return P, h, large      # une petite terrasse dans chaque virage


def trace_les_sentiers(H, niveau, B, cote):
    """Des sentiers de terre entre les lieux de l'île. Ils évitent les pentes et l'eau, et se rejoignent quand c'est pratique."""
    from skimage.graph import route_through_array
    chemin = np.zeros((N, N), np.float32); pieds = []; traces = []
    for m, w, sens in ((VOLCAN, np.arctan2(34 - VOLCAN[1], -120 - VOLCAN[0]), 1), (PIC_ROUGE, np.arctan2(34 - PIC_ROUGE[1], -214 - PIC_ROUGE[0]), -1), (PIC_BLANC, np.arctan2(300 - PIC_BLANC[1], -330 - PIC_BLANC[0]), 1), (PIC_VERT, np.arctan2(60 - PIC_VERT[1], 420 - PIC_VERT[0]), 1)):
        P, h, large = lacet(H, m, w, sens); H = taille_un_sentier(H, P, h, large, 2.7, 2.3, chemin); pieds.append(tuple(P[0])); traces.append(P[::2]); dis('lacet', len(P) * 2, 'm, de', h[0].round(), 'à', h[-1].round())
    c = 8; h = gaussian_filter(H, 5)[c // 2::c, c // 2::c]; gz, gx = np.gradient(h, c); p = np.hypot(gx, gz); eau = (niveau - H)[c // 2::c, c // 2::c]; cout = 1 + (p / .13) ** 2 + 30 * (eau > .15) * (1 - doux(1.6, 2.6, eau) * 0) + 60 * (eau > 2.4) + 200 * (cote[c // 2::c, c // 2::c] < 20) + .5 * np.clip(somme(90, 641, 2)[c // 2::c, c // 2::c], -1, 1) + 1.5 * np.clip(somme(170, 643, 2)[c // 2::c, c // 2::c], -.6, 1) + .9; cout += 60 * (B['marais'][c // 2::c, c // 2::c] > .5); cout = np.clip(cout, .5, None)
    case = lambda x, z: (int((z + N // 2) / c), int((x + N // 2) / c)); depart = (-1 - ARRIVEE[0], ARRIVEE[1] + 14)
    V, R_, W, F = pieds; lieux = [(depart, V), (V, W), (depart, R_), (R_, (-560 * E, -200 * E)), (depart, (-200 * E, -470 * E)), ((-200 * E, -470 * E), (-520 * E, -440 * E)), (depart, (380 * E, -300 * E)), ((380 * E, -300 * E), (620 * E, -520 * E)), ((380 * E, -300 * E), F), (F, V), ((-560 * E, -200 * E), (-520 * E, -440 * E)), ((620 * E, -520 * E), (205 * E, -540 * E))]
    long_ = 0; detour = [somme(74, g, 2) * 9 for g in (645, 647)]      # personne ne marche en ligne droite
    for a, b in lieux:
        t, _ = route_through_array(cout, case(*a), case(*b), fully_connected=True, geometric=True); t = np.array(t); cout[t[:, 0], t[:, 1]] = np.minimum(cout[t[:, 0], t[:, 1]], .45); P = np.c_[(t[:, 1] + .5) * c - N // 2, (t[:, 0] + .5) * c - N // 2].astype(float); P = gaussian_filter1d(P, 2.2, axis=0, mode='nearest'); q_ = np.arange(len(P)); f_ = doux(0, 6, np.minimum(q_, len(P) - 1 - q_)); P[:, 0] += f_ * map_coordinates(detour[0], [P[:, 1] + N // 2, P[:, 0] + N // 2], order=1); P[:, 1] += f_ * map_coordinates(detour[1], [P[:, 1] + N // 2, P[:, 0] + N // 2], order=1); P = courbe(P, 2.)
        q = lambda m_: map_coordinates(m_, [P[:, 1] + N // 2, P[:, 0] + N // 2], order=1); hs = q(H); n_ = map_coordinates(niveau, [P[:, 1] + N // 2, P[:, 0] + N // 2], order=0); hs = np.where(n_ > hs, np.maximum(hs, n_ - .45), hs); hs = adoucit(gaussian_filter(hs, 6, mode='nearest')); q_ = np.arange(len(P)); hs = np.maximum(hs, np.maximum(q(H)[-1] - .8 * (len(P) - 1 - q_), q(H)[0] - .8 * q_)); H = taille_un_sentier(H, P, hs, 1.5, .55, .5, chemin); long_ += len(P) * 2; traces.append(P[::2])
    dis('sentiers', long_, 'm'); return H.astype(np.float32), chemin, [[[round(-1 - float(a), 1), round(float(b), 1)] for a, b in P] for P in traces]


def creuse_les_etangs(H, niveau, lit_d):
    """Chaque étang a sa cuvette, sa rive en pente douce et son niveau (celui du terrain le plus bas autour)."""
    H = H.copy(); etangs = []
    for i, (x, z, a, b, t) in enumerate(ETANGS):
        cx, cz = coin_plat(H, lit_d, x * E, z * E, a * 1.25 + 12); R = int(a * 1.5 + 52); j0, i0 = int(cz) + N // 2 - R, int(cx) + N // 2 - R; ici = (slice(j0, j0 + 2 * R), slice(i0, i0 + 2 * R)); u = X[ici] - cx; v = Z[ici] - cz; phase = i * 1.7
        def dist(u, v):
            p = (u * np.cos(t) + v * np.sin(t)) / a; q = (-u * np.sin(t) + v * np.cos(t)) / b; w = np.arctan2(q, p); rr = np.hypot(p, q); f = 1 - .85 * doux(1.05, 2.4, rr); return rr / (1 + f * (.13 * np.sin(w * 2 + phase) + .075 * np.sin(w * 3 + phase * 2.3) + .03 * np.sin(w * 5 + phase)))
        d = dist(u, v); h = H[ici]; niv = float(np.percentile(h[(d > 1) & (d < 1.45)], 7)) - .10; bord = (d - 1) * (a + b) / 2
        fond = niv - (1.5 + .035 * (a + b)) * (1 - np.clip(d, 0, 1) ** 2.0) - .05; rive = niv + .08 + np.clip(bord, 0, None) * .085 + (np.clip(bord - 9, 0, None) / 15) ** 1.6 * 2.
        k = 1 - doux(6, 46, bord); H[ici] = np.where(d < 1, fond, mele(h, np.where(h > rive, rive, np.maximum(h, niv + .08 + np.clip(bord, 0, 30) * .02)), k)); lit_d[ici] = np.minimum(lit_d[ici], bord); niveau[ici] = np.where(d < 1.14, niv, niveau[ici])
        w = np.linspace(0, 2 * np.pi, 73)[:-1]; l = np.linspace(.5, 1.9, 300); rv = []
        for c in w: px, pz = l * a * np.cos(c), l * b * np.sin(c); qx, qz = px * np.cos(t) - pz * np.sin(t), px * np.sin(t) + pz * np.cos(t); m = int(np.argmax(dist(qx, qz) > 1.11)); rv.append([round(float(cx + qx[m]), 2), round(float(cz + qz[m]), 2)])
        etangs.append({'centre': [round(cx, 2), round(cz, 2)], 'niveau': round(niv, 3), 'rive': rv})
    return H.astype(np.float32), etangs


# ---------------------------------------------------------------- lumière cuite : le soleil ne bouge pas
SOLEIL = np.array([np.cos(np.radians(34)) * np.sin(np.radians(-56)), np.sin(np.radians(34)), np.cos(np.radians(34)) * np.cos(np.radians(-56))])      # le même que dans nuages.gd


@njit(parallel=True, fastmath=True, cache=True)
def ombres(H, sx, sy, sz):
    """Ombre portée du relief : on remonte vers le soleil et on regarde si une crête le cache."""
    n = H.shape[0]; R = np.ones((n, n), np.float32); l = np.hypot(sx, sz); ux = sx / l; uz = sz / l; pente = sy / l
    for j in prange(n):
        for i in range(n):
            h = H[j, i] + .4; k = 1.; t = 3.
            while t < 420:
                x = i + ux * t; z = j + uz * t
                if x < 1 or z < 1 or x > n - 2 or z > n - 2: break
                a = int(x); b = int(z); u = x - a; w = z - b; g = (H[b, a] * (1 - u) + H[b, a + 1] * u) * (1 - w) + (H[b + 1, a] * (1 - u) + H[b + 1, a + 1] * u) * w
                e = h + pente * t - g; k = min(k, .5 + e / (t * .035 + .8) * .5)
                if k <= 0: k = 0.; break
                t += 1.5 + t * .02
            R[j, i] = k
    return R


@njit(parallel=True, fastmath=True, cache=True)
def creux(H, rayons, dirs=12):
    """Ombre douce des creux : quelle part du ciel on voit."""
    n = H.shape[0]; R = np.empty((n, n), np.float32)
    for j in prange(n):
        for i in range(n):
            s = 0.
            for d in range(dirs):
                a = d * 6.2831853 / dirs; ca = np.cos(a); sa = np.sin(a); m = 0.
                for r in rayons:
                    x = int(i + ca * r); z = int(j + sa * r)
                    if x < 0 or z < 0 or x >= n or z >= n: break
                    m = max(m, (H[z, x] - H[j, i]) / r)
                s += 1 - m / np.sqrt(1 + m * m)
            R[j, i] = s / dirs
    return R


def pentes(H, s=1.):
    G = gaussian_filter(H, s) if s else H; gz, gx = np.gradient(G); return np.hypot(gx, gz), gx, gz


if __name__ == '__main__' and '--plan' not in sys.argv:                       # --plan : refaire seulement la végétation
    H, cote, B, falaise = relief()
    if not VITE:
        dis('la pluie'); dur = np.clip(.05 + B['montagne'] * .95 + (B['rocaille'] + B['foret'] + B['sud']) * .10, .01, 1.).astype(np.float32)
        H = pluie(H, dur, int(3_400_000 * E * E), 3); dis('éboulis')
    talus = (np.clip(.52 + .85 * B['montagne'] + .8 * falaise, .4, 1.5) + B['raide'] * 5.).astype(np.float32); H = eboule(H, talus, 30 if VITE else 60)
    H = mele(H, gaussian_filter(H, 5), np.clip(B['plaine'] * .9 + B['sequoia'] * .4 + B['neige'] * (1 - B['montagne']) * .5, 0, .95) * (cote > 0) * (1 - B['raide'])); H = mele(H, gaussian_filter(H, 3.2), (1 - B['montagne']) * (1 - falaise * .7) * (1 - B['raide'])); H = mele(H, gaussian_filter(H, 1.1), .6 * (1 - .5 * B['raide']))
    H, cratere = creuse_le_cratere(H)
    dis('la rivière et le lac'); H, niveau, lit_d, dl, riv = creuse_l_eau(H, cote)
    H, etangs = creuse_les_etangs(H, niveau, lit_d); H, marais = fait_le_marais(H, niveau, B)
    H = np.where(np.minimum(np.minimum(lit_d, (dl - 1) * 66), 99) > 14, H, gaussian_filter(H, .8)).astype(np.float32)
    H, B['chemin'], sentiers = trace_les_sentiers(H, niveau, B, cote)
    M = lambda a: a[:, ::-1].copy(); H, cote, niveau, lit_d, dl, falaise = map(M, (H, cote, niveau, lit_d, dl, falaise)); B = {k: M(v) for k, v in B.items()}; riv = [[[round(-1 - q[0], 2)] + q[1:] for q in b] for b in riv]      # du dessin au jeu
    for e in etangs + [marais]: e['centre'][0] = round(-1 - e['centre'][0], 2); e['rive'] = [[round(-1 - a, 2), b] for a, b in e['rive']]
    cratere['centre'][0] = round(-1 - cratere['centre'][0], 2)
    np.savez(BROUILLON + 'relief.npz', H=H, cote=cote, niveau=niveau, lit_d=lit_d, dl=dl, falaise=falaise, **{'b_' + k: v for k, v in B.items()}); C, sens = lieu_de_la_cascade(); cascade = {'place': [round(-1 - float(C[0]), 2), round(float(C[1]), 2)], 'sens': [round(-float(sens[0]), 4), round(float(sens[1]), 4)], 'haut': riv[0][-1][2], 'bas': riv[1][0][2], 'largeur': riv[0][-1][3]}; print(cascade)
    json.dump({'riviere': riv, 'etangs': etangs, 'marais': marais, 'cratere': cratere, 'sentiers': sentiers, 'cascade': cascade}, open(BROUILLON + 'eau.json', 'w'))
    dis('sommet', H.max().round(1), 'fond', H.min().round(1), 'terre', round(float((H > 0).sum() / 1e6), 2), 'km²')


# ---------------------------------------------------------------- ce qui pousse où
ARBRES = 'geant sequoia jungle_1 jungle_2 elance arborescente_1 arborescente_2 cycas_1 cycas_2 cocotier_1 cocotier_2 chene hetre vieux erable dore bouleau saule aride paletuvier_1 paletuvier_2'.split()
ROCHERS = 'moussu bloc dalles dressee galets fleuri arche piton'.split()
DIVERS = 'cycas_bas fougere_geante bananier buisson roseaux paletuvier_bas hibiscus'.split()
GEANTS = 'arche_geante_0 arche_geante_1 arche_geante_2 surplomb_0 surplomb_1 surplomb_2 croupe_0 croupe_1 croupe_2 aiguille_0 aiguille_1'.split()
RONDS = 'rond_a_0 rond_b_0 rond_c_0 rond_c_1 rond_d_0'.split()
SCANS = [f'mousse_a_{k}' for k in range(6)] + [f'mousse_b_{k}' for k in range(7)] + 'paroi_a_0 paroi_b_0 paroi_c_0 falaise_ocre_0 bloc_ocre_0 bloc_ocre_b_0 tronc_mort_0 branche_0 souche_a_0 souche_b_0 amas_0'.split() + RONDS + GEANTS

# Les arbres dessinés pour les versions d'avant sont agrandis : dans ARK, une forêt fait 15 à 20 m de haut.
GRANDIT = dict(chene=1.55, hetre=1.42, vieux=1.5, erable=1.5, dore=1.5, bouleau=1.4, saule=1.3, aride=1.3, cocotier_1=1.15, cocotier_2=1.15)


@njit(cache=True)
def semis(cx, cz, chance, rayon, essais, graine, case=4.):
    """Sème au hasard en gardant ses distances. chance et rayon : cartes [z, x]."""
    np.random.seed(graine); n = int(N / case) + 1; tete = np.full((n, n), -1, np.int64); suite = np.full(essais, -1, np.int64); PX = np.empty(essais); PZ = np.empty(essais); PR = np.empty(essais); k = 0
    for _ in range(essais):
        x = np.random.random() * (N - 8) + 4; z = np.random.random() * (N - 8) + 4; c = chance[int(z), int(x)]
        if c <= 0 or np.random.random() > c: continue
        r = rayon[int(z), int(x)]; i = int(x / case); j = int(z / case); m = int(r / case) + 1; ok = True
        for b in range(max(0, j - m), min(n, j + m + 1)):
            for a in range(max(0, i - m), min(n, i + m + 1)):
                q = tete[b, a]
                while q >= 0:
                    if (PX[q] - x) ** 2 + (PZ[q] - z) ** 2 < min(r, PR[q]) ** 2: ok = False; break
                    q = suite[q]
                if not ok: break
            if not ok: break
        if ok: PX[k] = x; PZ[k] = z; PR[k] = r; suite[k] = tete[j, i]; tete[j, i] = k; k += 1
    return PX[:k] - N / 2, PZ[:k] - N / 2


def cartes(D):
    """Les images que le jeu lit pour peindre le sol et choisir l'herbe."""
    H = D['H']; B = {k[2:]: D[k] for k in D.files if k.startswith('b_')}; p, gx, gz = pentes(H, .8)
    n1 = somme(38, 201, 4); n2 = somme(9, 211, 3); eau = D['niveau'] - H; bord = np.minimum(D['lit_d'], (D['dl'] - 1) * 66)

    marais = doux(.10, .45, B['marais']); chemin = B['chemin']; mont = B['montagne']
    neige = doux(.34, .62, B['neige'] + n1 * .16 + n2 * .05) * doux(2.5, 6, H)
    # le sable : les plages, et de larges berges le long de la rivière, du lac et des étangs
    plage = (1 - doux(3.0, 4.6, H + n1 * .7)) * (1 - .9 * D['falaise'] * (p > .55))
    berge = (1 - doux(7, 17, bord + n1 * 9 + n2 * 2)) * (1 - doux(.22, .42, p)) * (1 - doux(.15, .5, B['montagne'])) * (H > .3)
    sable = np.maximum(plage, berge) * (1 - neige) * (1 - marais)
    haut = doux(120, 185, H + n1 * 16) * .75; roche = np.clip(np.maximum(doux(.60, .92, p + n2 * .10), haut * doux(.18, .5, p + n1 * .15)), 0, 1); roche = np.maximum(roche, doux(.50, .92, mont + n1 * .12) * doux(.16, .40, p + n2 * .06)) * (1 - marais)

    # la jungle : à l'est et au sud-ouest ; les séquoias : au sud-est
    foret = np.clip(np.maximum(B['foret'], B['sud']) + doux(.25, .6, B['montagne']) * .25, 0, 1); foret = foret * doux(-.35, .35, n1 + foret - .35) * (1 - neige * .85) * (1 - sable); foret = np.maximum(foret * (1 - doux(.75, 1., mont)), marais * .65)
    rouge = np.clip(B['sequoia'] * 1.15, 0, 1) * (1 - sable) * (1 - neige)
    humide = np.maximum((eau > 0) & (H > .3), (1 - doux(.0, 1.3, bord + n2 * .8)) * (H > .6))

    # l'herbe : seulement des plaques, et presque seulement dans les plaines
    libre = np.clip(1 - B['foret'] - B['sud'] - B['sequoia'] - B['neige'] - B['montagne'], 0, 1)
    plaque = doux(.16, .34, somme(64, 401, 3) + n2 * .10)
    herbe = plaque * np.clip(B['plaine'] * 1.0 + libre * .45, 0, 1) * (1 - sable) * (1 - roche) * (1 - .9 * foret) * (1 - rouge) * (1 - humide) * (1 - doux(.20, .42, p)) * (H > 1.8) * (1 - .97 * neige) * (1 - marais) * (1 - chemin)
    T = lambda a, b, c, d: np.uint8(np.clip(np.dstack([a, b, c, d]), 0, 1) * 255 + .5)
    return dict(sable=sable, roche=roche, foret=foret, herbe=herbe, rouge=rouge, rocaille=np.clip(B['rocaille'], 0, 1) * (1 - neige), dore=np.clip(B['dore'], 0, 1) * (1 - neige), humide=humide, neige=neige, pente=p, bord=bord, eau=eau, n1=n1, libre=libre * (1 - marais), marais=marais, chemin=chemin, volcan=B['volcan'], pic_rouge=B['rouge'], T=T)


# Les lieux à visiter (survie/sites.gd les bâtit) : nom, genre, place souhaitée (mètres), rayon dégagé, pente permise
SITES = [('La cabane du garde', 'cabane', 20, -300, 11), ('Le vieux campement', 'camp', 330, -250, 11), ('La tour de guet', 'tour', -160, -330, 9), ('Les ruines du gué', 'ruines', 20, -60, 15),
         ('Le cercle des anciens', 'cercle', 260, 150, 14), ('La ferme abandonnée', 'ferme', -320, -120, 16), ('Le camp des bûcherons', 'camp', 620, 30, 11), ('Les ruines de la jungle', 'ruines', -760, 40, 15),
         ('La tour des séquoias', 'tour', -620, -420, 9), ('Le camp du marais', 'camp', 300, -590, 11), ('La cabane des séquoias', 'cabane', -690, -540, 11), ('Le temple oublié', 'temple', 760, -420, 17),
         ("Les ruines de l'est", 'ruines', 660, -230, 15), ('La tour des hautes terres', 'tour', 540, 150, 9), ('Le refuge des neiges', 'cabane', 500, 620, 11), ('Le cercle du volcan', 'cercle', -90, 370, 14),
         ("L'épave du Goéland", 'epave', 130, -1010, 13), ("L'épave noire", 'epave', -1290, -80, 13), ("L'épave du sud", 'epave', -50, 1130, 13)]
SITES_ = []

def trouve_les_sites(H, D, d_eau, d_chemin, occupe, B, prend):
    """Pour chaque lieu : l'endroit le plus plat autour de la place souhaitée, hors de l'eau et des sentiers (une épave : sur la plage)."""
    l = []; L = gaussian_filter(H, 1.2); gz, gx = np.gradient(L); pente = np.hypot(gx, gz); cote = D['cote']
    for nom, genre, x, z, r in SITES:
        x, z = x * E / 1.3, z * E / 1.3; i, j = int(x) + N // 2, int(z) + N // 2; mieux = None
        R_ = 420 if genre == 'epave' else 240
        for b in range(max(j - R_, 30), min(j + R_, N - 30), 5):
            for a in range(max(i - R_, 30), min(i + R_, N - 30), 5):
                h_ = H[b, a]
                if genre == 'epave':
                    if not (.5 < h_ < 1.9) or D['falaise'][b, a] > .3 or not 2 < cote[b, a] < 45: continue
                elif h_ < 3.5 or d_eau[b, a] < r + 5 or d_chemin[b, a] < r + 3 or d_chemin[b, a] > 75 and genre != 'temple': continue
                k = int(r); q = pente[b - k:b + k + 1:3, a - k:a + k + 1:3]; h = H[b - k:b + k + 1:3, a - k:a + k + 1:3]; note = q.mean() * 3 + q.max() + (h.max() - h.min()) * .16 + np.hypot(a - i, b - j) / R_ * .55 + (0 if genre == 'epave' else d_chemin[b, a] / 75 * .45) + (3 if occupe[b - k:b + k, a - k:a + k].max() > .5 else 0)
                if mieux is None or note < mieux[0]: mieux = (note, a, b)
        if mieux is None: print('  pas de place pour', nom); continue
        _, a, b = mieux; a, b = a - N // 2, b - N // 2; prend(a, b, r + 1); k = int(r); cz_, cx_ = b + N // 2, a + N // 2; d_ = d_chemin[cz_ - 60:cz_ + 61, cx_ - 60:cx_ + 61] if genre != 'epave' else None
        if genre == 'epave': angle = float(np.degrees(np.arctan2(gx[cz_, cx_], gz[cz_, cx_])))
        else: v, u = np.unravel_index(int(np.argmin(d_)), d_.shape); angle = float(np.degrees(np.arctan2(u - 60, v - 60)))      # tourné vers le sentier
        l.append([nom, genre, float(a), float(b), round(angle, 1), r]); print('  ', nom, (a, b), 'note %.2f' % mieux[0], 'sentier à %d m' % d_chemin[cz_, cx_])
    return l


def plante(D, C):
    H = D['H']; cote_ = D['cote']; B = {k[2:]: D[k] for k in D.files if k.startswith('b_')}; p = C['pente']; n1 = C['n1']; bosq = somme(95, 301, 3); g = np.random.default_rng(5)
    seche = (C['eau'] < -.12) & (H > 1.2); mont = B['montagne']; froid = C['neige']; pas_raide = 1 - doux(.45, .75, p); jungle = np.maximum(B['foret'], B['sud']) * (1 - C['marais']); libre = C['libre']; bord = C['bord']; marais = C['marais']; hors_chemin = 1 - doux(.05, .4, C['chemin']); hors_marais = 1 - doux(.05, .3, marais)
    au_sec = 1 - C['sable']                                   # les grands arbres s'arrêtent où le sable commence
    S = {a: [] for a in ARBRES + ROCHERS + DIVERS + SCANS}; h = lambda a, b: float(map_coordinates(H, [[b + N // 2], [a + N // 2]], order=1)[0]); R = lambda a, b: map_coordinates(H, [np.asarray(b) + N // 2, np.asarray(a) + N // 2], order=1)
    def lis(m, x, z): return m[(np.asarray(z) + N // 2).astype(int), (np.asarray(x) + N // 2).astype(int)]
    def seme(chance, rayon, essais, graine): return semis(0, 0, chance.astype(np.float32), np.full((N, N), rayon, np.float32) if np.isscalar(rayon) else rayon.astype(np.float32), int(essais * E * E), graine)

    # une vue dégagée sur le lac et la montagne depuis l'arrivée
    ax, az = ARRIVEE; u = X - ax; v = Z - az; d = np.hypot(u, v); an = np.degrees(np.arctan2(u, v)); vue = 1 - .80 * (1 - doux(6, 15, np.abs(an + 17.6))) * (1 - doux(260, 480, d)); vue = np.minimum(vue, doux(4, 9, d))

    # ---------------- les pierres géantes : arches, dalles, affleurements, aiguilles. Les arbres poussent autour.
    G = lambda m, a, b: float(m[min(max(int(b) + N // 2, 0), N - 1), min(max(int(a) + N // 2, 0), N - 1)]); L = gaussian_filter(H, 2.5); gz, gx = np.gradient(L); pl = np.hypot(gx, gz); vers = lambda a, b: np.degrees(np.arctan2(-G(gx, a, b), -G(gz, a, b)))
    d_chemin = distance_transform_edt(C['chemin'] < .15).astype(np.float32); d_eau = np.minimum(distance_transform_edt(~((C['eau'] > 0) & (H > .3))), 200).astype(np.float32); occupe = np.zeros((N, N), np.float32); LARGE = gaussian_filter(H, 9); gz9, gx9 = np.gradient(LARGE); p9 = np.hypot(gx9, gz9); saillant = H - gaussian_filter(H, 30)
    def prend(a, b, q): i, j, k = int(a) + N // 2, int(b) + N // 2, int(q) + 2; z = (slice(max(j - k, 0), j + k), slice(max(i - k, 0), i + k)); occupe[z] = np.maximum(occupe[z], np.hypot(X[z] - a, Z[z] - b) < q)
    def geant(nom, a, b, angle, t, enfonce, rayon):
        S[nom].append([a, h(a, b) - enfonce, b, angle % 360, t])
        if rayon: prend(a, b, rayon)
    def une_arche(nom, a, b, angle, t, bas=.4):
        u_ = np.radians(angle); e = dict(arche_geante_0=17., arche_geante_1=13., arche_geante_2=22.)[nom] * t; pieds = [(a + np.cos(u_) * e * q, b - np.sin(u_) * e * q) for q in (-1, 1)]; y_ = min(h(*q) for q in pieds); S[nom].append([a, y_ - bas, b, angle % 360, t]); [prend(*q, 8.5 * t) for q in pieds]; print('  arche', nom, round(a), round(y_, 1), round(b), 'angle', round(angle % 360))
    # la première, à cheval sur la rivière, se voit depuis le départ
    riv = np.array(json.load(open(BROUILLON + 'eau.json'))['riviere'][2])[:, :2]; k = int(np.argmin(np.hypot(riv[:, 0] - 183, riv[:, 1] + 211))); s_ = riv[k + 4] - riv[k - 4]; une_arche('arche_geante_2', *riv[k], np.degrees(np.arctan2(-s_[1], s_[0])) + 90, 1.12, .2)
    for ang, nom, t, prof_ in ((-75, 'arche_geante_0', 1.45, 1.2), (200, 'arche_geante_2', 1.25, 1.5), (18, 'arche_geante_1', 1.5, 1.8)):      # trois arches les pieds dans la mer (0° : est, 90° : nord)
        q = np.arange(400, 1390, 1.); xs, zs = q * np.cos(np.radians(ang)), q * np.sin(np.radians(ang)); k = len(q) - 1 - int(np.argmax(R(xs, zs)[::-1] > -prof_)); une_arche(nom, xs[k], zs[k], -ang + 90 + g.normal(0, 14), t, .8)
    for cx_, cz_, nom, t in ((560, 60, 'arche_geante_1', 1.35), (-560, -300, 'arche_geante_0', 1.3), (690, 640, 'arche_geante_0', 1.2)):          # et trois à terre, dans le coin le plus plat des alentours
        a, b = coin_plat(np.where(occupe + (d_chemin < 6) * 1. > 0, H + 50, H), np.minimum(D['lit_d'], d_eau), cx_, cz_, 24 * t, 170); une_arche(nom, a, b, g.uniform(-50, 50), t, .5)
    dur_ = (d_eau > 24) * (d > 75) * (occupe < .5) * hors_marais
    c = dur_ * doux(9, 15, d_chemin) * (H > 4) * (H < 150) * doux(.10, .22, p9) * (1 - doux(.45, .65, p9)) * doux(.5, 3., saillant) * (.55 * libre + .8 * B['rocaille'] + .5 * jungle + .35 * B['sequoia'] + .4 * froid); a_, b_ = seme(c, 95., 26_000, 71); dis('dalles', len(a_))
    for a, b in zip(a_, b_): t = float(g.uniform(.55, 1.25)); pt = G(p9, a, b); geant(f'surplomb_{g.integers(3)}', a, b, np.degrees(np.arctan2(-G(gx9, a, b), -G(gz9, a, b))) + g.normal(0, 16), t, pt * 7 * t + .4, 9.5 * t)
    c = dur_ * (occupe < .5) * doux(14, 22, d_chemin) * (H > 3) * (H < 190) * (1 - doux(.5, .8, p9)) * (.30 * jungle + .45 * B['sequoia'] + .50 * B['rocaille'] + .9 * doux(.02, .3, mont) * (1 - doux(.75, .95, mont)) + .40 * froid + .10 * libre) * doux(-.2, .3, somme(150, 335, 2)); a_, b_ = seme(c, 62., 30_000, 73); dis('affleurements', len(a_))
    for a, b in zip(a_, b_): t = float(np.clip(np.exp(g.normal(-.12, .34)), .5, 1.7)); pt = G(p9, a, b); geant(f'croupe_{g.integers(3)}', a, b, g.random() * 360, t, pt * 11 * t + .6 * t, 11.5 * t)
    c = np.float32((H < -.8) & (H > -9) & (cote_ > -70)) * (.05 + .9 * doux(.3, .8, D['falaise'])); a_, b_ = seme(c, 58., 20_000, 75); dis('aiguilles en mer', len(a_))
    for a, b in zip(a_, b_): t = float(g.uniform(.45, 1.25)); geant(f'aiguille_{g.integers(2)}', a, b, g.random() * 360, t, .4, 0); [geant(f'aiguille_{g.integers(2)}', a + g.normal(0, 9), b + g.normal(0, 9), g.random() * 360, t * g.uniform(.3, .6), .5, 0) for _ in range(g.integers(0, 3))]
    c = dur_ * (occupe < .5) * doux(12, 18, d_chemin) * (H > 6) * (H < 170) * (1 - doux(.45, .7, p9)) * (.5 * B['rocaille'] + .4 * doux(.05, .3, mont)); a_, b_ = seme(c, 105., 12_000, 77); dis('aiguilles à terre', len(a_))
    for a, b in zip(a_, b_): t = float(g.uniform(.5, 1.1)); geant(f'aiguille_{g.integers(2)}', a, b, g.random() * 360, t, .8 + G(p9, a, b) * 5 * t, 6.5 * t)
    seche = seche & (occupe < .5)
    SITES_.extend(trouve_les_sites(H, D, d_eau, d_chemin, occupe, B, prend)); seche = seche & (occupe < .5)
    # des clairières dans toutes les forêts (20 à 60 m), et les sentiers respirent : on voit où on va
    clairiere = doux(.22, .33, somme(130, 381, 3)); ouvert = (1 - clairiere) * (.12 + .88 * doux(5, 13, d_chemin))

    # ---------------- les grands arbres
    ch, ra = np.zeros((N, N), np.float32), np.full((N, N), 7., np.float32)
    def zone(k, chance, rayon): nonlocal ch, ra; ch = np.maximum(ch, k * chance); ra = np.where(k * chance >= ch - 1e-6, rayon, ra)
    bois = doux(.045, .16, bosq)                               # dans les plaines : des bois bien serrés, et de grands vides entre eux
    zone(libre, .0016 + .80 * bois, 5.2); zone(doux(.2, .5, jungle), .80 * doux(-.50, -.12, bosq), 6.5); zone(doux(.2, .5, B['sequoia']), .52, 11.5); zone(doux(.25, .6, B['dore']), .56 * doux(-.15, .25, bosq), 7.4)
    zone(doux(.35, .65, B['neige']) * (1 - doux(70, 115, H) * mont), .06 + .50 * doux(.05, .5, bosq), 7.2); zone(doux(.1, .4, mont) * (1 - doux(.55, .9, mont + C['n1'] * .2) * (1 - doux(.4, .7, jungle))) * (1 - doux(120, 165, H)), .62 * doux(-.35, .15, bosq), 6.6)
    ch *= ouvert * seche * pas_raide * vue * (1 - doux(.5, .9, C['roche'])) * au_sec * hors_chemin * hors_marais; ch = np.where(bord < 3, 0, ch); x, z = seme(ch, ra, 900_000, 11); dis('arbres', len(x))
    M = dict(libre=dict(chene=.34, elance=.20, hetre=.46), jungle=dict(jungle_1=.38, jungle_2=.34, hetre=.16, chene=.12), sequoia=dict(geant=.46, sequoia=.54), dore=dict(dore=.80, erable=.20), neige=dict(bouleau=.42, aride=.34, hetre=.24), montagne=dict(hetre=.54, elance=.16, vieux=.30))
    P = dict(libre=lis(libre, x, z) * .8, jungle=lis(jungle, x, z) * 1.3, sequoia=lis(B['sequoia'], x, z) * 1.4, dore=lis(B['dore'], x, z) * 1.2, neige=lis(froid, x, z) * 3., montagne=lis(mont, x, z) * 1.1)
    K = list(P); W = np.array([P[k] for k in K]) ** 3 + 1e-9; W /= W.sum(0); q = np.argmax(np.cumsum(W, 0) > g.random(len(x)), 0)
    # les espèces poussent par familles : le même bruit choisit la même espèce entre voisins
    fam = np.clip(.5 + .62 * _vagues(np.float32(x)[None], np.float32(z)[None], 34., 321)[0] + g.normal(0, .17, len(x)), 0, .9999); esp = np.empty(len(x), object)
    for i in range(len(x)):
        m = M[K[q[i]]]; l, w = list(m), np.array(list(m.values())); hasard = g.random() if K[q[i]] in ('sequoia', 'jungle') else fam[i]; esp[i] = l[int(np.searchsorted(np.cumsum(w / w.sum()), hasard * .999999))]
    y = R(x, z); t = np.clip(g.normal(1., .12, len(x)), .78, 1.28); pe = lis(p, x, z)
    for e in ARBRES: m = esp == e; f = GRANDIT.get(e, 1.); S[e] = [np.c_[x[m], y[m] - (.04 + pe[m] * .10) * f - (.30 + pe[m] * 2.4 if e == 'geant' else 0.), z[m], g.random(m.sum()) * 360, t[m] * f]]
    grands = cKDTree_(np.c_[x, z])

    # ---------------- les plantes préhistoriques, entre les grands arbres et sur les berges
    plage = (1 - doux(4.2, 7.0, H)) * (H > 1.5) * (1 - D['falaise'] * .7) * (1 - doux(.15, .4, B['neige'])); berge = C['sable'] * (H > 1.5) * (bord > 1.5); chaud = (1 - doux(.05, .3, froid)) * (1 - doux(40, 90, H))
    def petits(chance, rayon, essais, graine, choix, ecart, tailles):
        """Sème des arbres plus petits, à bonne distance des gros troncs. choix : espèce → part."""
        a, b = seme(chance * seche * pas_raide * chaud * hors_chemin * hors_marais * doux(7, 12, d) * (.10 + .90 * vue), rayon, essais, graine); ok = (grands.query(np.c_[a, b])[0] > ecart) & (g.random(len(a)) < lis(ouvert, a, b) * .8 + .2); a, b = a[ok], b[ok]; e_ = g.choice(list(choix), len(a), p=np.array(list(choix.values())) / sum(choix.values()))
        for e in choix: m = e_ == e; S[e].append(np.c_[a[m], R(a[m], b[m]) - .06, b[m], g.random(m.sum()) * 360, g.uniform(*tailles, m.sum()) * GRANDIT.get(e, 1.)])
        return len(a)
    f1 = somme(70, 311, 3); f2 = somme(34, 313, 3)
    dis('palmiers', petits(plage * .50 * doux(.08, .42, f1) + berge * .10 * doux(.12, .4, f1), 4.8, 700_000, 61, dict(cocotier_1=.42, cocotier_2=.34, cycas_2=.24), 2.5, (.80, 1.25)))
    dis('cycas', petits((berge * .30 + plage * .22 + .05 * libre * doux(4, 9, bord) * (1 - doux(16, 40, bord))) * doux(.12, .38, f2), 3.6, 700_000, 63, dict(cycas_1=.62, cycas_2=.38), 1.8, (.70, 1.25)))
    dis('fougères arborescentes', petits(jungle * .30 * doux(-.05, .30, f2) + B['sequoia'] * .05 + libre * bois * .05, 5.2, 500_000, 65, dict(arborescente_1=.58, arborescente_2=.42), 2.2, (.75, 1.25)))
    # le marais : des palétuviers les pieds dans l'eau
    fond = C['eau']; a, b = seme(doux(.35, .7, marais) * (fond < .95) * (fond > -1.6) * (.10 + .60 * doux(-.05, .30, somme(52, 343, 3))) * hors_chemin * (occupe < .5), 7.6, 500_000, 68); q = g.random(len(a)) < .55; dis('palétuviers', len(a))
    for e, m in (('paletuvier_1', q), ('paletuvier_2', ~q)): S[e].append(np.c_[a[m], R(a[m], b[m]) - .10, b[m], g.random(m.sum()) * 360, g.uniform(.85, 1.35, m.sum())])
    # quelques saules au bord du lac et près de la cascade
    a, b = seme((bord > 5) * (1 - doux(12, 20, bord)) * (H > 12) * seche * (1 - froid) * doux(.15, .4, f1) * .05 * vue, 16., 200_000, 67); S['saule'].append(np.c_[a, R(a, b) - .06, b, g.random(len(a)) * 360, g.uniform(.9, 1.2, len(a)) * 1.3])
    for e in ARBRES: S[e] = np.concatenate(S[e])

    def basses(nom, chance, rayon, essais, graine, tailles):
        a, b = seme(chance * seche * pas_raide * hors_chemin * doux(4, 8, d) * (.35 + .65 * vue) * doux(2.5, 7, d_chemin), rayon, essais, graine); S[nom] = np.c_[a, R(a, b) - .05, b, g.random(len(a)) * 360, g.uniform(*tailles, len(a))]; dis(nom, len(a))
    f3 = somme(26, 341, 3); f4 = somme(30, 351, 3)
    basses('cycas_bas', chaud * (berge * .22 * doux(.10, .32, f3) + plage * .16 * doux(.14, .36, f3) + jungle * .07 * doux(.15, .4, f3) + libre * .025 * doux(.26, .42, f3)), 2.6, 900_000, 19, (.65, 1.35))
    basses('fougere_geante', chaud * (jungle * .24 * doux(.08, .32, f4) + B['sequoia'] * .13 * doux(.10, .34, f4) + libre * bois * .08 * doux(.12, .32, f4)), 2.8, 900_000, 23, (.65, 1.40))
    basses('bananier', chaud * (jungle * .08 * doux(.16, .38, -f3) + berge * .07 * doux(.2, .4, -f3) + plage * .07 * doux(.16, .35, -f3)), 3.4, 500_000, 29, (.70, 1.45))
    basses('buisson', (jungle * .09 + B['sequoia'] * .09 + .07 * libre * bois + .018 * libre + .06 * B['dore'] + .08 * doux(.1, .5, mont) * (H < 130)) * (1 - .75 * froid) * doux(.05, .4, somme(42, 353, 3)) * au_sec, 4.2, 500_000, 31, (.75, 1.6))
    # des buissons à fleurs, par petits groupes, là où la lumière entre : lisières, berges, clairières
    basses('hibiscus', chaud * (.10 * jungle + .08 * berge + .07 * plage + .05 * libre * doux(-.05, .10, bosq) * (1 - doux(.12, .3, bosq))) * doux(.22, .42, somme(38, 357, 3)), 4.2, 260_000, 39, (.60, 1.15))
    a, b = seme(doux(.2, .5, marais) * (fond > -.12) * (fond < .55) * doux(.0, .22, somme(30, 373, 3)) * .9 * hors_chemin, 1.5, 1_500_000, 35); S['paletuvier_bas'] = np.c_[a, R(a, b) - .06, b, g.random(len(a)) * 360, g.uniform(.7, 1.6, len(a))]; dis('petits palétuviers', len(a))
    c = ((C['eau'] > -.10) & (C['eau'] < .42) & (H > .5)) * doux(.20, .44, somme(24, 371, 2)) * (1 - froid); a, b = seme(c, .95, 2_000_000, 33); S['roseaux'] = np.c_[a, R(a, b) - .04, b, g.random(len(a)) * 360, g.uniform(.7, 1.15, len(a))]

    # ---------------- les gros rochers gris, en famille : un énorme, et des plus petits serrés autour
    def pose(nom, a, b, enfonce, angle, t):
        if abs(a) < N / 2 - 9 and abs(b) < N / 2 - 9: S[nom].append([a, h(a, b) - enfonce, b, angle % 360, t])
    TAILLE = dict(rond_a_0=(3.6, .54), rond_b_0=(3.9, .65), rond_c_0=(7.4, .25), rond_c_1=(7.4, .21), rond_d_0=(2.1, .88))       # pour un rocher d'environ 4 m : agrandissement, hauteur du modèle
    def rond(a, b, grosseur, enfonce=.18, nom=None): nom = nom or RONDS[g.integers(5)]; nom = ('rond_a_0', 'rond_b_0', 'rond_d_0')[g.integers(3)] if grosseur > .55 and nom.startswith('rond_c') else nom; f, ht = TAILLE[nom]; t = f * grosseur; pose(nom, a, b, enfonce * ht * t + .15 * G(p, a, b) * t * ht * 2, g.random() * 360, t)
    rivage = (H > -.9) * (H < 5.) * (1 - doux(.15, .4, B['neige']));      # la plage, jusqu'au bord de l'eau
    bancs = berge * (bord > 0) * (bord < 16); pied = doux(.14, .30, gaussian_filter(p, 6)) * (p < .45)
    c = (bancs * .60 + .10 * marais + rivage * .75 + libre * .10 + .55 * B['rocaille'] * doux(-.1, .3, n1) + .10 * jungle + .16 * B['sequoia'] + .30 * pied + .16 * froid) * (H > -.9) * hors_chemin * (occupe < .5) * (C['eau'] < .3) * (H < 150) * doux(9, 16, d) * (.35 + .65 * vue) * doux(-.10, .25, somme(80, 331, 3)); a_, b_ = seme(c, 21., 40_000, 41); dis('familles de rochers', len(a_))
    for a, b in zip(a_, b_):
        G0 = float(np.exp(g.normal(-.12, .42))); G0 = min(G0, 1.9); rond(a, b, G0)
        for k in range(g.integers(2, 8)):
            w = g.random() * 6.283; r_ = G0 * g.uniform(1.3, 3.4) + .6; rond(a + r_ * np.cos(w), b + r_ * np.sin(w), G0 * g.uniform(.16, .62), .12)
    c = (.025 * libre + .20 * bancs + .28 * rivage + .07 * jungle + .18 * B['rocaille'] + .14 * pied) * (H > -.6) * hors_chemin * (C['eau'] < .5) * doux(5, 9, d); a_, b_ = seme(c, 6., 60_000, 43); dis('rochers isolés', len(a_))
    for a, b in zip(a_, b_): rond(a, b, float(np.clip(np.exp(g.normal(-1.55, .45)), .08, .7)), .14)
    # quelques-uns dans la rivière et les étangs, à moitié dans l'eau
    c = np.float32((C['eau'] > .15) & (C['eau'] < 1.6) & (H > .5)) * .5; a_, b_ = seme(c, 12., 30_000, 45); dis('rochers dans la rivière', len(a_))
    for a, b in zip(a_, b_): rond(a, b, float(np.clip(np.exp(g.normal(-.75, .5)), .2, 1.3)), .10)
    # de grands amas empilés dans les hautes terres et au pied de la montagne
    c = (.6 * B['rocaille'] + .5 * pied + .18 * libre + .25 * B['sequoia']) * (p > .10) * (p < .5) * (H > 6) * (H < 160) * hors_chemin * (occupe < .5) * doux(40, 60, d) * (bord > 14); a_, b_ = seme(c, 46., 9_000, 47); dis('amas', len(a_))
    for a, b in zip(a_, b_): t = float(g.uniform(.55, 1.5)); pose('amas_0', a, b, 1.3 * t, vers(a, b) + g.normal(0, 14), t); [rond(a + g.normal(0, 5) * t, b + g.normal(0, 5) * t, t * g.uniform(.25, .8), .12) for _ in range(5)]

    # au départ : une belle famille de rochers à gauche, et une plus petite au bord de l'eau
    for a, b, t in ((100., -339.5, 1.35), (103.2, -342.2, .62), (98.0, -337.0, .40), (101.6, -344.6, .26), (90.2, -330., .75), (88.6, -331.8, .36), (91.5, -332.4, .22)): rond(a, b, t, .14, 'rond_a_0' if t > 1 else 'rond_d_0' if t > .5 else None)

    # ---------------- les anciens rochers sculptés : surtout en montagne
    ch = (.03 + .9 * C['roche'] * mont + .25 * doux(.2, .6, mont) + .05 * jungle + .10 * B['rocaille']) * (H > .4) * (C['eau'] < .5) * doux(8, 16, d) * np.clip(.35 + 1.2 * somme(60, 333, 3), .06, 1) * .8 * (1 - .9 * doux(130, 190, H)) * (1 - .92 * doux(.1, .4, B['rouge'])) * hors_chemin; rx, rz = seme(ch, 11., 42_000, 13); dis('rochers', len(rx))
    for a, b in zip(rx, rz): e = ('moussu', 'bloc', 'piton')[g.choice(3, p=(.40, .42, .18))]; m_ = G(mont, a, b); t = float(np.clip(np.exp(g.normal(.1, .32)) * (1 + 1.1 * m_ * (g.random() < .5)), .6, 3.2)); S[e].append([a, h(a, b) - .07 * t - G(p, a, b) * .55 * t, b, g.random() * 360, t])
    dessus = H - gaussian_filter(H, 14); gros = (C['roche'] * mont * (H > 40) * (H < 190) * (p < 1.3) * (dessus < 1.) * (d_chemin > 9)).astype(np.float32) * .4 * (1 - doux(.1, .4, B['rouge'])); bx, bz = seme(gros, 26., 6000, 17); dis('gros blocs', len(bx))
    for a, b in zip(bx, bz): e = ('bloc', 'piton')[g.integers(2)]; t = float(g.uniform(3.2, 6.8)); S[e].append([a, h(a, b) - .75 * t, b, g.random() * 360, t])

    # ---------------- les scans : pans de roche contre les falaises, rochers moussus en forêt, îlots, bois mort
    from scipy.ndimage import maximum_filter, minimum_filter; denivele = maximum_filter(H, 15) - minimum_filter(H, 15); sec_ = (B['sequoia'] > .45) | (B['rouge'] > .30)
    c = np.float32((pl > .85) & (H > 1.5) & (H < 330) & (D['lit_d'] > 2) & (d_chemin > 6)) * .9 * (1 - doux(.12, .40, mont)) * (occupe < .5); a_, b_ = seme(c, 7.5, 130_000, 37); dis('pans de falaise', len(a_))
    for a, b in zip(a_, b_):
        dh = G(denivele, a, b); an = vers(a, b) + g.normal(0, 9); u_ = np.radians(an); q = g.random()
        if G(sec_, a, b): nom, hh, pr = ('falaise_ocre_0', 7.2, 6.6) if q < .45 and dh > 9 else ('bloc_ocre_0', 1.9, 2.5)
        else: nom, hh, pr = ('paroi_c_0', 10.5, 5.2) if q < .30 and dh > 9 else ('paroi_a_0', 3.56, 3.8) if q < .80 else ('paroi_b_0', 2.47, 2.1)
        t = float(np.clip(dh / hh * g.uniform(.72, .98), .8, 3.1)); r_ = pr * t * .08; a2, b2 = a - np.sin(u_) * r_, b - np.cos(u_) * r_; S[nom].append([a2, min(h(a, b), G(L, a, b)) - hh * t * .60, b2, an % 360, t])
    c = (.30 * jungle + .20 * B['sequoia'] + .22 * mont) * (H > 2.5) * (bord > 5) * (H < 170) * hors_chemin * doux(18, 30, d) * (.3 + .7 * vue); a_, b_ = seme(c, 40., 9000, 49); dis('rochers moussus', len(a_))
    for a, b in zip(a_, b_):
        gros_ = g.uniform(1.3, 2.7)
        for k in range(g.integers(3, 7)): r_ = 0 if k == 0 else gros_ * g.uniform(1.4, 4.2); w = g.random() * 6.283; t = gros_ * (1 if k == 0 else g.uniform(.25, .72)); pose(f'mousse_a_{g.integers(6)}' if k < 3 else f'mousse_b_{g.integers(7)}', a + r_ * np.cos(w), b + r_ * np.sin(w), .30 * t, g.random() * 360, t)
    c = np.float32((H < -1.2) & (H > -7) & (cote_ > -75)) * .22; a_, b_ = seme(c, 46., 9000, 53); dis('îlots', len(a_))
    for a, b in zip(a_, b_):
        t = g.uniform(1.2, 2.6)
        for k in range(4): rond(a + g.normal(0, 2.6) * t * (k > 0), b + g.normal(0, 2.6) * t * (k > 0), t * (1 if k == 0 else g.uniform(.3, .7)), .05)
    c = (jungle * .50 + B['sequoia'] * .50 + B['dore'] * .3 + .10 * libre * bois + .18 * doux(.2, .5, mont) + .10 * B['neige'] + .22 * berge + .40 * rivage + .55 * marais) * (seche | (marais > .5) & (fond < .5)) * (1 - doux(.25, .4, p)) * (bord > 2) * doux(9, 14, d); a_, b_ = seme(c, 14., 30_000, 55); dis('bois mort', len(a_))
    for a, b in zip(a_, b_): q = g.random(); sur_sable = G(C['sable'], a, b) > .5; nom, e_ = ('branche_0', .06) if sur_sable else ('tronc_mort_0', .22) if q < .36 else ('branche_0', .06) if q < .62 else ('souche_a_0', .10) if q < .81 else ('souche_b_0', .10); pose(nom, a, b, e_, vers(a, b) + 180 * g.integers(2) + g.normal(0, 7), float(g.uniform(.8, 1.7)))      # couché en travers de la pente
    # autour de la cascade : de gros rochers mouillés
    ca = json.load(open(BROUILLON + 'eau.json'))['cascade']; cx, cz = ca['place']; sx, sz = ca['sens']
    for k in range(30): w = g.uniform(4.5, 15) * (1 if k % 2 else -1); av = g.uniform(1.5, 17); rond(cx + sx * av - sz * w, cz + sz * av + sx * w, float(g.uniform(.25, .95)), .15)
    S = {k: np.asarray(v, np.float32).reshape(-1, 5) for k, v in S.items()}; return assieds(S, H, C['chemin'])


def assieds(S, H, chemin):
    """Dernière vérification : aucun rocher ne flotte au-dessus d'une pente, ne bouche un sentier, ni n'avale un arbre."""
    boites = json.load(open('/home/claude/depot/atelier/outils/boites.json')); lire = lambda a, b: map_coordinates(H, [np.clip(b, -N / 2 + 2, N / 2 - 3) + N // 2, np.clip(a, -N / 2 + 2, N / 2 - 3) + N // 2], order=1); plein = np.zeros((N, N), bool); q = np.array([-.36, 0, .36]); u, v = [w.ravel() for w in np.meshgrid(q, q)]; enleves = baisses = bouche = 0
    gz_, gx_ = np.gradient(gaussian_filter(H, 1.5)); raideur = np.hypot(gx_, gz_); sentier_large = distance_transform_edt(chemin < .35) < 1.8
    contre_un_mur = ('paroi', 'falaise', 'arche_geante', 'surplomb', 'aiguille', 'croupe')
    for nom, (x0, y0, z0, lx, ly, lz) in boites.items():
        o = S.get(nom)
        if o is None or not len(o): continue
        w = np.radians(o[:, 3])[:, None]; t = o[:, 4][:, None]; px, pz = (x0 + lx / 2 + u * lx) * t, (z0 + lz / 2 + v * lz) * t; bas = lire(o[:, :1] + px * np.cos(w) + pz * np.sin(w), o[:, 2:3] - px * np.sin(w) + pz * np.cos(w)); garde = np.ones(len(o), bool); haut = ly * o[:, 4]
        if not nom.startswith(contre_un_mur):
            centre = lire(o[:, 0], o[:, 2]); veut = np.minimum(o[:, 1], bas.min(1) - .03 * haut); borne = np.maximum(veut, centre - .60 * haut); garde = (borne - veut < .10 * haut + .05) & (raideur[(o[:, 2] + N // 2).astype(int).clip(0, N - 1), (o[:, 0] + N // 2).astype(int).clip(0, N - 1)] < .80); baisses += int((borne < o[:, 1] - .05).sum()); o[:, 1] = borne
            rayon = np.minimum(lx, lz) * o[:, 4] * .5; i, j = (o[:, 0] + N // 2).astype(int), (o[:, 2] + N // 2).astype(int); gros = haut > .35; d_ = distance_transform_edt(chemin < .35); coince = gros & (d_[np.clip(j, 0, N - 1), np.clip(i, 0, N - 1)] < rayon * .9 + .4); bouche += int((coince & garde).sum()); garde &= ~coince
        elif nom.startswith(('paroi', 'falaise')):          # un pan de falaise est très large : aucun coin ne doit toucher un sentier
            a_, b_ = [z_.ravel()[None] for z_ in np.meshgrid(np.linspace(-.5, .5, 9), np.linspace(-.5, .5, 5))]; px, pz = (x0 + lx / 2 + a_ * lx) * t, (z0 + lz / 2 + b_ * lz) * t; ax_, az_ = o[:, :1] + px * np.cos(w) + pz * np.sin(w), o[:, 2:3] - px * np.sin(w) + pz * np.cos(w)
            touche = (sentier_large[(az_ + N // 2).astype(int).clip(0, N - 1), (ax_ + N // 2).astype(int).clip(0, N - 1)] & (o[:, 1:2] + haut[:, None] > lire(ax_, az_) + .3)).any(1); bouche += int(touche.sum()); garde &= ~touche
        enleves += int((~garde).sum()); o = S[nom] = o[garde]
        if nom.startswith(('arche', 'aiguille')): continue
        for a, y, b, _, t_ in o[(ly * o[:, 4] > .9)]: rr = min(lx, lz) * t_ * .42; k = int(rr) + 1; i, j = int(a) + N // 2, int(b) + N // 2; z = (slice(max(j - k, 0), j + k + 1), slice(max(i - k, 0), i + k + 1)); plein[z] |= np.hypot(X[z] - a, Z[z] - b) < rr
    n = m = 0
    for e in ARBRES + DIVERS:
        o = S[e]; dedans = plein[(o[:, 2] + N // 2).astype(int), (o[:, 0] + N // 2).astype(int)]; S[e] = o[~dedans]
        if e in ARBRES: n += int(dedans.sum())
        else: m += int(dedans.sum())
    dis('rochers baissés', baisses, 'enlevés', enleves, '(dont sur un sentier', bouche, ') ; arbres dans un rocher', n, 'buissons', m); return S


def obstacles(S):
    """Où les bêtes ne peuvent pas marcher : rochers, bois morts et troncs, au demi-mètre près (un bit par case). Le moteur physique n'est là que tout près du joueur ; cette carte, partout."""
    import cv2
    boites = json.load(open('/home/claude/depot/atelier/outils/boites.json')); M = np.zeros((N * 2, N * 2), np.uint8); px = lambda a, b: (int(round((a + N / 2) * 2 * 16)), int(round((b + N / 2) * 2 * 16)))
    for nom, (x0, y0, z0, lx, ly, lz) in boites.items():
        for a, y, b, an, t in S.get(nom, ()):
            if ly * t < .38: continue
            w = np.radians(an); c, s_ = np.cos(w), np.sin(w)
            if nom.startswith('arche'):                              # seulement les deux pieds
                e = dict(arche_geante_0=17., arche_geante_1=13., arche_geante_2=22.)[nom] * t
                for q in (-1, 1): cv2.circle(M, px(a + c * e * q, b - s_ * e * q), int(6.5 * t * 2 * 16), 1, -1, shift=4)
                continue
            u = np.linspace(0, 2 * np.pi, 25)[:-1]; k = .97 if nom.startswith(('paroi', 'falaise', 'surplomb')) else .86; ca, sa = np.cos(u), np.sin(u); m = np.maximum(np.abs(ca) ** 3.2 + np.abs(sa) ** 3.2, 1e-6) ** (-1 / 3.2)
            lxx, lzz = (x0 + lx / 2 + ca * m * lx / 2 * k) * t, (z0 + lz / 2 + sa * m * lz / 2 * k) * t; pts = np.array([px(a + i * c + j * s_, b - i * s_ + j * c) for i, j in zip(lxx, lzz)], np.int32); cv2.fillPoly(M, [pts], 1, shift=4)
    gros = dict(geant=2.3, sequoia=1.15, jungle_1=.95, jungle_2=.8, paletuvier_1=1.1, paletuvier_2=.9, vieux=.6, chene=.5)
    for e in ARBRES:
        for a, _, b, _, t in S[e]: cv2.circle(M, px(a, b), int(max(gros.get(e, .33) * t, .3) * 2 * 16), 1, -1, shift=4)
    np.packbits(M, axis=1, bitorder='little').tofile(BROUILLON + 'obstacles.bin'); dis('obstacles : %.1f %% des cases' % (M.mean() * 100))


def ecrit(D):
    """Tout ce que le jeu lira : hauteurs, images des biomes, plan des arbres et des rochers."""
    import cv2
    H = D['H']; C = cartes(D); dis('ombres'); om = ombres(np.maximum(H, 0), *SOLEIL.astype(np.float64)); ao = creux(np.maximum(H, D['niveau'] - .2), np.array([2., 5, 11, 22, 45, 80])); S = plante(D, C)
    can = np.zeros((N, N), np.float32); r_ = dict(cocotier_1=1.6, cocotier_2=1.8, aride=1., paletuvier_1=3.4, paletuvier_2=2.9, bouleau=1.5, hetre=2.7, geant=4.6, sequoia=2.0, jungle_1=4.6, jungle_2=4.5, elance=1.5, arborescente_1=1.8, arborescente_2=2.0, cycas_1=1.0, cycas_2=1.2)
    ht = dict(cocotier_1=6.3, cocotier_2=7.8, aride=3.6, bouleau=5.4, hetre=7.0, geant=20., sequoia=12., jungle_1=12., jungle_2=8.6, elance=9.5, arborescente_1=3.5, arborescente_2=5.3, cycas_1=1.8, cycas_2=4.3, paletuvier_1=5.9, paletuvier_2=4.1, chene=5.0, vieux=4.4, erable=5.6, dore=4.6, saule=3.8)      # hauteur du milieu de la couronne
    loin_ = -SOLEIL[[0, 2]] / SOLEIL[1]                       # l'ombre d'une couronne tombe à côté de l'arbre, à l'opposé du soleil
    for e in ARBRES:
        for a, _, b, _, t in S[e]:
            r = r_.get(e, 3.) * t; haut_ = ht.get(e, 5.) * t
            for q in (.72, 1.0, 1.26): cv2.circle(can, (int(a + loin_[0] * haut_ * q + N / 2 + .5), int(b + loin_[1] * haut_ * q + N / 2 + .5)), max(int(r * (.92 if q == 1. else .72) + .5), 1), 1., -1, cv2.LINE_AA)
    can = gaussian_filter(can, 1.2); q = lambda a: cv2.resize(np.float32(a), (N // 2, N // 2), interpolation=cv2.INTER_AREA); T = C['T']
    for nom, im in (('biomes', T(*(q(C[k]) for k in ('sable', 'roche', 'foret', 'herbe')))), ('teintes', T(*(q(C[k]) for k in ('rouge', 'rocaille', 'dore', 'humide')))), ('lieux', T(*(q(C[k]) for k in ('marais', 'volcan', 'pic_rouge', 'chemin')))), ('lumiere', T(q(om), q(ao), q(can), q(C['neige'])))): cv2.imwrite(SORTIE + nom + '.png', im[..., [2, 1, 0, 3]])
    obstacles(S); (np.round(H * 128) / 128).astype('<f4').tofile(BROUILLON + 'hauteurs.f32'); cv2.resize(D['niveau'], (N // 2, N // 2), interpolation=cv2.INTER_NEAREST).astype('<f4').tofile(BROUILLON + 'niveaux.f32')
    plan = {}; o = 0; f = open(BROUILLON + 'plan.f32', 'wb')
    for k, v in S.items(): f.write(v.astype('<f4').tobytes()); plan[k] = [o, len(v)]; o += len(v)
    f.close(); cx, cz, a, b, t = LAC; an = np.linspace(0, 2 * np.pi, 121)[:-1]; rive = []
    for w in an:                                               # le contour du lac, un peu plus large que l'eau pour passer sous la berge
        l = np.linspace(.6, 1.6, 200); px = cx + l * (np.cos(w) * a * np.cos(t) - np.sin(w) * b * np.sin(t)); pz = cz + l * (np.cos(w) * a * np.sin(t) + np.sin(w) * b * np.cos(t)); k = int(np.argmax(lac_distance(px, pz) > 1.09)); rive.append([round(-1 - float(px[k]), 2), round(float(pz[k]), 2)])
    json.dump({'plan': plan, **json.load(open(BROUILLON + 'eau.json')), 'lac': {'centre': [-1 - cx, cz], 'niveau': NIVEAU_LAC, 'rive': rive}, 'sites': SITES_, 'arrivee': [ARRIVEE[0], float(H[int(ARRIVEE[1]) + N // 2, int(ARRIVEE[0]) + N // 2]), ARRIVEE[1]]}, open(BROUILLON + 'carte.json', 'w')); dis({k: len(v) for k, v in S.items()}); np.savez(BROUILLON + 'plan.npz', **S); return S


if __name__ == '__main__': ecrit(np.load(BROUILLON + 'relief.npz'))
