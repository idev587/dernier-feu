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
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt, zoom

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
ETANGS = [(-405, -170, 21, 14, .6), (205, -95, 24, 15, -.3), (120, -430, 27, 18, .9), (-250, -480, 20, 14, .2),      # plaines
          (560, 70, 19, 13, .4), (680, 250, 23, 16, 1.2), (430, 210, 16, 12, 0.),                                    # grande forêt
          (-590, 60, 24, 15, -.5), (-690, 210, 18, 13, .8),                                                          # collines en fleurs
          (-500, -400, 26, 17, .3), (-650, -520, 20, 15, 1.1),                                                       # bois d'automne
          (545, -420, 28, 18, -.2),                                                                                  # savane : le seul point d'eau
          (-520, 560, 25, 17, .1), (-380, 440, 18, 13, .9),                                                          # neige
          (330, 420, 19, 13, .5)]                                                                                    # au pied de la montagne


CASCADE = .47                               # où la rivière tombe d'une falaise, entre la source (0) et le lac (1)
HAUT_CASCADE = 17.                          # hauteur de la chute, en mètres
# Des aiguilles de pierre coiffées de verdure : place (premier dessin), rayon et hauteur en mètres
AIGUILLES = [(-748, -92, 34, 48), (-698, -150, 25, 37), (-782, -172, 28, 42), (-835, -98, 21, 33), (792, -72, 32, 45), (742, 8, 22, 34), (-905, -20, 24, 40), (-120, -640, 24, 31), (330, 265, 26, 36)]


def courbe(P, pas=3.):
    """Une courbe douce qui passe par tous les points, avec un point tous les 3 m."""
    P = np.array(P, float); P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]]); S = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]; n = max(2, int(np.linalg.norm(c - b) / pas)); t = np.linspace(0, 1, n, endpoint=False)[:, None]
        S.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(S + [P[-2][None]])


def lieu_de_la_cascade():
    c = courbe(SOURCE); k = int(len(c) * CASCADE); s = c[k + 3] - c[k - 3]; return c[k], s / np.linalg.norm(s)


def lac_distance(x, z):
    """0 au milieu du lac, 1 sur la rive. La rive n'est pas un ovale parfait."""
    cx, cz, a, b, t = LAC; u = x - cx; v = z - cz; p = (u * np.cos(t) + v * np.sin(t)) / a; q = (-u * np.sin(t) + v * np.cos(t)) / b
    an = np.arctan2(q, p); return np.hypot(p, q) / (1 + .16 * np.sin(an * 2 + .6) + .10 * np.sin(an * 3 + 2.) + .05 * np.sin(an * 5))


# ---------------------------------------------------------------- les biomes : où est quoi (0 à 1)
def bosse(x, z, rx, rz, t=0., flou=.45):
    u = XD - x; v = ZD - z; p = (u * np.cos(t) + v * np.sin(t)) / rx; q = (-u * np.sin(t) + v * np.cos(t)) / rz
    d = np.hypot(p, q) + somme(260, 77, 4) * .28; return 1 - doux(1 - flou, 1 + flou * .55, d)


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
    massif = 186 * mont(150, 590, 205, 150, .15) + 104 * mont(-270, 650, 190, 95, -.18) + 58 * mont(420, 560, 150, 110, -.4) + 34 * mont(60, 520, 420, 210, 0.)
    massif += 74 * mont(-610, 660, 120, 90, .5)                                        # le pic blanc, au bout du plateau de neige
    massif *= 1 - .55 * np.exp(-((XD - 40) / 70) ** 2 - ((ZD - 400) / 120) ** 2)          # la vallée d'où sort la rivière
    B['montagne'] = doux(20, 78, massif)
    B['neige'] = np.maximum(bosse(-475, 575, 345, 245, .1, .30), doux(118, 150, massif * (.75 + .4 * cretes(400, 51, 3, .5, x2, z2))))
    B['savane'] = bosse(560, -440, 265, 215, -.4)
    B['foret'] = bosse(610, 110, 270, 270, .3)
    B['rose'] = bosse(-600, 130, 240, 210, .2)
    B['automne'] = bosse(-560, -440, 275, 235, .4)
    B['plaine'] = np.maximum(bosse(120, -150, 330, 260, .3), bosse(-140, -420, 210, 260, 0.))

    # le plateau de neige : plus haut que le reste, avec de grandes congères rondes
    H += B['neige'] * (1 - B['montagne']) * doux(60, 330, cote) * (30 + somme(260, 83, 3) * 10)

    # collines rondes dans les bosquets et la forêt, presque plat dans les plaines
    coll = np.clip(somme(230, 21, 3, .42) + .25, 0, None) ** 1.25
    H += coll * 34 * np.clip(B['rose'] * 1.15 + B['foret'] * .75 + B['automne'] * .9 + .32, 0, 1.2) * doux(30, 260, cote) * (1 - .66 * B['plaine'])
    H += np.clip(somme(180, 31, 3) + .1, 0, None) * 16 * B['savane'] * doux(40, 200, cote)
    B['raide'] = np.zeros_like(H)
    # quelques buttes de pierre dans la savane, comme des îlots
    for x, z, ra, ha in ((640, -385, 72, 44), (450, -570, 52, 32), (720, -260, 44, 28)):
        d = np.hypot(X - x * E, Z - z * E) / ra + somme(60, 91, 3) * .25; H += ha * (1 - doux(.62, .98, d)) * (1 + .12 * somme(30, 92, 3)); B['raide'] = np.maximum(B['raide'], 1 - doux(1.1, 1.5, d))
    for x, z, ra, ha in AIGUILLES:
        d = np.hypot(X - x * E, Z - z * E) / ra + somme(44, 95, 4) * .34; k = 1 - doux(.66, 1.0, d); H = H * (1 - k) + (np.maximum(H, -3.) + ha * (1 + .10 * somme(24, 96, 3))) * k; B['raide'] = np.maximum(B['raide'], 1 - doux(1.1, 1.6, d))
    # des falaises : le terrain se casse le long de longues lignes, et on trouve toujours un passage en pente douce à côté
    ligne = somme(430, 161, 3, .42) + somme(60, 164, 3) * .055; marche = doux(-.012, .012, ligne - .10) * doux(.02, .30, somme(330, 171, 2) + .10) * doux(70, 200, cote) * (1 - B['montagne']) * (1 - .55 * B['savane'])
    pres_du_depart = np.hypot(XD + 317, ZD + 62); pres_du_lac = np.hypot(XD + 214, ZD - 34); marche = marche * doux(120, 210, pres_du_depart) * doux(130, 210, pres_du_lac)
    H += marche * 15; B['raide'] = np.maximum(B['raide'], np.exp(-((ligne - .10) / .035) ** 2) * doux(.1, .4, marche + gaussian_filter(np.float32(marche), 8)))

    # la montagne : grands contreforts, puis des arêtes de plus en plus fines vers le haut
    ar = cretes(400, 51, 8, .50, x2, z2); fin = cretes(120, 58, 5, .5)
    H += massif * (.52 + .62 * ar) * doux(15, 200, cote) + doux(40, 150, massif) * fin * 13

    # la falaise de la cascade, en travers de la rivière
    C, sens = lieu_de_la_cascade(); s = (X - C[0]) * sens[0] + (Z - C[1]) * sens[1] + somme(46, 181, 3) * 7; lat = -(X - C[0]) * sens[1] + (Z - C[1]) * sens[0]
    haut = HAUT_CASCADE * (1 - doux(-3.5, 2.5, s)) * np.exp(-(lat / 175) ** 2) * (1 - doux(190, 360, -s)); H += haut; B['raide'] = np.maximum(B['raide'], np.exp(-(s / 9) ** 2) * np.exp(-(lat / 175) ** 4))

    # le bord de mer : plage en pente douce, falaises au nord et à l'est, fond marin
    falaise = np.clip(doux(-.05, .5, np.sin(an - .35)) * .9 + somme(300, 71, 2) * .7, 0, 1) ; falaise *= doux(.35, .75, falaise)
    plage = np.clip(cote / 46., 0, 1); bas = 3.1 * plage ** 1.2
    H = np.where(cote > 0, mele(np.minimum(H, bas + np.clip(cote - 26, 0, None) * .42), H * doux(-4, 14, cote), falaise), 0)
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
def creuse_l_eau(H, cote):
    haut = courbe(SOURCE); bas = courbe(AVAL)
    lire = lambda P, H=H: map_coordinates(gaussian_filter(H, 5), [P[:, 1] + N // 2, P[:, 0] + N // 2], order=1)
    # le niveau de l'eau descend toujours, en suivant le terrain d'assez près
    kc = int(len(haut) * CASCADE); h = lire(haut) - 1.2 - HAUT_CASCADE * (np.arange(len(haut)) < kc) * np.clip(np.arange(len(haut)) / 40, 0, 1) - HAUT_CASCADE * .5 * np.exp(-((np.arange(len(haut)) - kc) / 2.5) ** 2) * 0; h = np.minimum.accumulate(h); h = np.maximum(h, NIVEAU_LAC); h[0] = max(h[0], h[1]); dernier = doux(.80, 1., np.linspace(0, 1, len(h))); h = mele(h, NIVEAU_LAC, dernier); h = np.minimum.accumulate(gaussian_filter(h, 5, mode='nearest')); h[-1] = NIVEAU_LAC
    h = h + HAUT_CASCADE * (np.arange(len(h)) < kc) * np.clip(np.arange(len(h)) / 40, 0, 1)      # la marche, d'un coup
    b = np.minimum(lire(bas) - 1.0, NIVEAU_LAC); b[0] = NIVEAU_LAC; b = np.minimum.accumulate(b); b = np.clip(b, .0, None); b = np.minimum.accumulate(gaussian_filter(b, 6, mode='nearest')); b = np.minimum(b, NIVEAU_LAC); k = int(np.argmax(map_coordinates(cote, [bas[:, 1] + N // 2, bas[:, 0] + N // 2], order=1) < 30)) or len(b); b = np.maximum(b * doux(len(b), k - 40, np.arange(len(b))), 0.)
    b = np.minimum.accumulate(b)
    lh = np.linspace(3.2, 6.6, len(haut)) * np.clip(.25 + np.arange(len(haut)) / 12, 0, 1); lb = np.linspace(6.4, 9.5, len(bas)); lb[-40:] = np.linspace(lb[-40], 17, 40)          # largeur (m)
    lh = lh * (1 + .16 * np.sin(np.arange(len(haut)) * .13)); lh[kc:kc + 7] = np.maximum(lh[kc:kc + 7], [15, 16, 15, 13, 11, 9, 7.5]); lb = lb * (1 + .18 * np.sin(np.arange(len(bas)) * .11 + 1))
    P = np.vstack([haut, bas]); niv = np.r_[h, b]; larg = np.r_[lh, lb]; brin = np.r_[np.zeros(len(haut)), np.ones(len(bas))]
    # pour chaque case : le point de rivière le plus proche
    lit = np.ones((N, N), bool); id_ = np.zeros((N, N), np.int32); fin = 2
    for q in range(len(P)):
        i, j = int(round(P[q, 0])) + N // 2, int(round(P[q, 1])) + N // 2; lit[j, i] = False; id_[j, i] = q
    from scipy.spatial import cKDTree
    pres = distance_transform_edt(lit) < 70; J, I = np.nonzero(pres); d, k = cKDTree(P).query(np.c_[X[J, I], Z[J, I]], k=4); w = 1 / (d ** 2 + .3); w /= w.sum(1, keepdims=True); nv = (niv[k] * w).sum(1); lg = (larg[k] * w).sum(1); d = d[:, 0]
    d = d + somme(26, 81, 3)[J, I] * 1.6 * doux(1, 6, d)
    b = lg / 2; prof = 1.05
    fond = nv - prof * (1 - (np.clip(d / b, 0, 1)) ** 2) - .05
    berge = nv + .22 * doux(b, b + 2.5, d) + np.clip(d - b - 2.0, 0, None) * .16 + (np.clip(d - b - 9, 0, None) / 13) ** 1.7 * 2.2
    cible = np.where(d < b, fond, np.minimum(berge, np.maximum(H[J, I], nv + .25)))
    k = (1 - doux(b + 9, b + 46, d)) * doux(-4, 30, cote[J, I]); v = H[J, I]; cible = np.where(cote[J, I] < 8, np.minimum(cible, np.maximum(v, -.9)), cible); H[J, I] = np.where(d < b + 1, cible, mele(v, np.minimum(v, cible) if False else np.where(v > cible, mele(v, cible, k), np.maximum(v, cible * k + v * (1 - k))), 1))
    # le mini-lac : une cuvette, avec une rive en pente douce
    dl = lac_distance(X, Z); bord = (dl - 1) * 66
    cuve = NIVEAU_LAC - 5.2 * (1 - np.clip(dl, 0, 1) ** 2.2) - .06; rive = NIVEAU_LAC + .10 + np.clip(bord, 0, None) * .085 + (np.clip(bord - 14, 0, None) / 20) ** 1.6 * 2.
    k = 1 - doux(16, 62, bord); H2 = np.where(dl < 1, np.minimum(cuve, NIVEAU_LAC - .06), mele(H, np.where(H > rive, rive, np.maximum(H, rive)), k))
    # l'entrée et la sortie de la rivière restent ouvertes
    lit_d = np.full((N, N), 1e3, np.float32); lit_d[J, I] = d - b; ouvre = (lit_d < 1.) & (dl > 1); H2[ouvre] = np.minimum(H2[ouvre], H[ouvre])
    niveau = np.full((N, N), -100., np.float32); m = d < b + 5; niveau[J[m], I[m]] = nv[m]; niveau[dl < 1.10] = NIVEAU_LAC; niveau[(cote < 45) & (H2 < 2)] = np.maximum(niveau[(cote < 45) & (H2 < 2)], 0.)
    riv = [[[round(float(p[0]), 2), round(float(p[1]), 2), round(float(n), 3), round(float(l), 2)] for p, n, l in zip(a, b_, c)] for a, b_, c in ((haut[:kc], niv[:kc], larg[:kc]), (haut[kc:], niv[kc:len(haut)], larg[kc:len(haut)]), (bas, niv[len(haut):], larg[len(haut):]))]
    return H2.astype(np.float32), niveau, lit_d, dl.astype(np.float32), riv


def creuse_les_etangs(H, niveau, lit_d):
    """Chaque étang a sa cuvette, sa rive en pente douce et son niveau (celui du terrain le plus bas autour)."""
    H = H.copy(); etangs = []
    for i, (x, z, a, b, t) in enumerate(ETANGS):
        cx, cz = x * E, z * E; R = int(a * 1.5 + 34); j0, i0 = int(cz) + N // 2 - R, int(cx) + N // 2 - R; ici = (slice(j0, j0 + 2 * R), slice(i0, i0 + 2 * R)); u = X[ici] - cx; v = Z[ici] - cz; phase = i * 1.7
        def dist(u, v):
            p = (u * np.cos(t) + v * np.sin(t)) / a; q = (-u * np.sin(t) + v * np.cos(t)) / b; w = np.arctan2(q, p); return np.hypot(p, q) / (1 + .15 * np.sin(w * 2 + phase) + .11 * np.sin(w * 3 + phase * 2.3) + .05 * np.sin(w * 5 + phase))
        d = dist(u, v); h = H[ici]; niv = float(np.percentile(h[(d > 1) & (d < 1.35)], 18)) - .10; bord = (d - 1) * (a + b) / 2
        fond = niv - (1.5 + .035 * (a + b)) * (1 - np.clip(d, 0, 1) ** 2.0) - .05; rive = niv + .08 + np.clip(bord, 0, None) * .10 + (np.clip(bord - 7, 0, None) / 12) ** 1.6 * 2.
        k = 1 - doux(9, 32, bord); H[ici] = np.where(d < 1, fond, mele(h, np.where(h > rive, rive, np.maximum(h, rive)), k)); lit_d[ici] = np.minimum(lit_d[ici], bord); niveau[ici] = np.where(d < 1.14, niv, niveau[ici])
        w = np.linspace(0, 2 * np.pi, 73)[:-1]; l = np.linspace(.5, 1.9, 300); rv = []
        for c in w: px, pz = l * a * np.cos(c), l * b * np.sin(c); qx, qz = px * np.cos(t) - pz * np.sin(t), px * np.sin(t) + pz * np.cos(t); m = int(np.argmax(dist(qx, qz) > 1.11)); rv.append([round(float(cx + qx[m]), 2), round(float(cz + qz[m]), 2)])
        etangs.append({'centre': [round(cx, 2), round(cz, 2)], 'niveau': round(niv, 3), 'rive': rv})
    return H.astype(np.float32), etangs


# ---------------------------------------------------------------- lumière cuite : le soleil ne bouge pas
SOLEIL = np.array([np.cos(np.radians(46)) * np.sin(np.radians(128)), np.sin(np.radians(46)), np.cos(np.radians(46)) * np.cos(np.radians(128))])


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
        dis('la pluie'); dur = np.clip(.05 + B['montagne'] * .95 + (B['rose'] + B['foret'] + B['automne']) * .10, .01, 1.).astype(np.float32)
        H = pluie(H, dur, int(3_400_000 * E * E), 3); dis('éboulis')
    talus = (np.clip(.52 + .85 * B['montagne'] + .8 * falaise, .4, 1.5) + B['raide'] * 5.).astype(np.float32); H = eboule(H, talus, 30 if VITE else 60)
    H = mele(H, gaussian_filter(H, 5), np.clip(B['plaine'] * .9 + B['savane'] * .4 + B['neige'] * (1 - B['montagne']) * .5, 0, .95) * (cote > 0) * (1 - B['raide'])); H = mele(H, gaussian_filter(H, 3.2), (1 - B['montagne']) * (1 - falaise * .7) * (1 - B['raide'])); H = mele(H, gaussian_filter(H, 1.1), .6 * (1 - .5 * B['raide']))
    dis('la rivière et le lac'); H, niveau, lit_d, dl, riv = creuse_l_eau(H, cote)
    H, etangs = creuse_les_etangs(H, niveau, lit_d)
    H = np.where(np.minimum(np.minimum(lit_d, (dl - 1) * 66), 99) > 14, H, gaussian_filter(H, .8)).astype(np.float32)
    M = lambda a: a[:, ::-1].copy(); H, cote, niveau, lit_d, dl, falaise = map(M, (H, cote, niveau, lit_d, dl, falaise)); B = {k: M(v) for k, v in B.items()}; riv = [[[round(-1 - q[0], 2)] + q[1:] for q in b] for b in riv]      # du dessin au jeu
    for e in etangs: e['centre'][0] = round(-1 - e['centre'][0], 2); e['rive'] = [[round(-1 - a, 2), b] for a, b in e['rive']]
    np.savez(BROUILLON + 'relief.npz', H=H, cote=cote, niveau=niveau, lit_d=lit_d, dl=dl, falaise=falaise, **{'b_' + k: v for k, v in B.items()}); C, sens = lieu_de_la_cascade(); cascade = {'place': [round(-1 - float(C[0]), 2), round(float(C[1]), 2)], 'sens': [round(-float(sens[0]), 4), round(float(sens[1]), 4)], 'haut': riv[0][-1][2], 'bas': riv[1][0][2], 'largeur': riv[0][-1][3]}; print(cascade)
    json.dump({'riviere': riv, 'etangs': etangs, 'cascade': cascade}, open(BROUILLON + 'eau.json', 'w'))
    dis('sommet', H.max().round(1), 'fond', H.min().round(1), 'terre', round(float((H > 0).sum() / 1e6), 2), 'km²')


# ---------------------------------------------------------------- ce qui pousse où
ARBRES = 'chene erable bouleau saule cerisier pommier vieux dore hetre jacaranda acacia palmier_1 palmier_2 aride'.split()
ROCHERS = 'moussu bloc dalles dressee galets fleuri arche piton'.split()
DIVERS = 'cactus buisson hibiscus roseaux'.split()
SCANS = [f'mousse_a_{k}' for k in range(6)] + [f'mousse_b_{k}' for k in range(7)] + 'paroi_a_0 paroi_b_0 paroi_c_0 falaise_ocre_0 bloc_ocre_0 bloc_ocre_b_0 tronc_mort_0 branche_0 souche_a_0 souche_b_0'.split()
ARRIVEE = (317. * E, -62. * E)            # là où commence le joueur : une butte au-dessus du lac, face à la montagne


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
    H = D['H']; B = {k[2:]: D[k] for k in D.files if k.startswith('b_')}; p, gx, gz = pentes(H, .8); n1 = somme(38, 201, 4); n2 = somme(9, 211, 3); eau = D['niveau'] - H; bord = np.minimum(D['lit_d'], (D['dl'] - 1) * 66)
    neige = doux(.34, .62, B['neige'] + n1 * .16 + n2 * .05) * doux(2.5, 6, H); sable = (1 - doux(2.5, 3.7, H + n1 * .5)) * (1 - .9 * D['falaise'] * (p > .55))
    haut = doux(120, 185, H + n1 * 16) * .75; roche = np.clip(np.maximum(doux(.60, .92, p + n2 * .10), haut * doux(.18, .5, p + n1 * .15)), 0, 1)
    foret = np.clip(B['foret'] + B['automne'] * .8 + doux(.25, .6, B['montagne']) * .25, 0, 1); foret = foret * doux(-.35, .35, n1 + foret - .35) * (1 - neige * .85)
    humide = (1 - doux(.4, 3.2, bord + n2 * .8)) * (H > .6); humide = np.maximum(humide, (eau > 0) & (H > .3))
    herbe = np.clip((1 - sable) * (1 - roche) * (1 - .62 * foret) * (1 - humide), 0, 1); herbe *= (H > 1.8) * (1 - .97 * neige); sec = np.clip(B['savane'] * 1.1, 0, 1) * (1 - sable)
    T = lambda a, b, c, d: np.uint8(np.clip(np.dstack([a, b, c, d]), 0, 1) * 255 + .5)
    return dict(sable=sable, roche=roche, foret=foret, herbe=herbe, sec=sec, rose=np.clip(np.maximum(B['rose'], .85 * (1 - doux(22, 46, np.hypot(X - ARRIVEE[0], Z - ARRIVEE[1]) + n1 * 26))), 0, 1) * (1 - neige), automne=np.clip(B['automne'], 0, 1) * (1 - neige), humide=humide, neige=neige, pente=p, bord=bord, eau=eau, n1=n1, T=T)


def plante(D, C):
    H = D['H']; cote_ = D['cote']; B = {k[2:]: D[k] for k in D.files if k.startswith('b_')}; p = C['pente']; n1 = C['n1']; bosq = somme(95, 301, 3); g = np.random.default_rng(5)
    seche = (C['eau'] < -.12) & (H > 1.2); mont = B['montagne']; libre = np.clip(1 - B['foret'] - B['rose'] - B['automne'] - B['savane'] - B['neige'], 0, 1); froid = C['neige']; pas_raide = 1 - doux(.45, .75, p)
    # une vue dégagée sur le lac et la montagne depuis l'arrivée
    ax, az = ARRIVEE; u = X - ax; v = Z - az; d = np.hypot(u, v); an = np.degrees(np.arctan2(u, v)); vue = 1 - .92 * (1 - doux(13, 25, np.abs(an + 25))) * (1 - doux(220, 430, d)); vue = np.minimum(vue, doux(5, 12, d))
    ch, ra = np.zeros((N, N), np.float32), np.full((N, N), 7., np.float32)
    def zone(k, chance, rayon): nonlocal ch, ra; ch = np.maximum(ch, k * chance); ra = np.where(k * chance >= ch - 1e-6, rayon, ra)
    zone(libre * (1 - mont), .010 + .75 * doux(.30, .70, bosq), 7.0); zone(doux(.2, .55, B['foret']), .95, 5.0); zone(doux(.2, .55, B['rose']), .30 + .5 * doux(-.2, .5, bosq), 7.4); zone(doux(.2, .5, B['automne']), .75, 5.4)
    zone(doux(.25, .6, B['savane']), .10 + .22 * doux(.1, .6, bosq), 13.); zone(doux(.35, .65, B['neige']) * (1 - doux(70, 115, H) * mont), .10 + .55 * doux(.05, .6, bosq), 6.6); zone(doux(.1, .5, mont) * (1 - doux(70, 125, H)), .55 * doux(-.15, .35, bosq), 6.0)
    plage = (1 - doux(4.2, 6.5, H)) * (H > 1.7) * (1 - D['falaise'] * .7) * (1 - doux(.15, .4, B['neige'])); zone(plage, .55 * doux(-.05, .5, somme(70, 311, 3)), 4.6); rive = (C['bord'] > 1.8) * (1 - doux(9, 15, C['bord'])) * (H > 5) * (1 - froid) * (1 - B['savane'] * .8); zone(rive, .28 * doux(-.2, .4, somme(40, 313, 2)), 8.)
    ch *= seche * pas_raide * vue * (1 - doux(.5, .9, C['roche'])); ch = np.where(C['bord'] < 1.6, 0, ch); x, z = semis(0, 0, ch.astype(np.float32), ra.astype(np.float32), int(900_000 * E * E), 11); I = lambda m: m[(z + N // 2).astype(int), (x + N // 2).astype(int)]
    dis('arbres', len(x)); esp = np.empty(len(x), object); melange = lambda **k: (list(k), np.array(list(k.values())) / sum(k.values()))
    M = dict(libre=melange(chene=.30, erable=.18, pommier=.16, hetre=.14, cerisier=.08, bouleau=.14), foret=melange(hetre=.42, chene=.20, erable=.17, vieux=.11, bouleau=.10), rose=melange(cerisier=.52, jacaranda=.34, pommier=.14), automne=melange(dore=.78, bouleau=.14, erable=.08), savane=melange(acacia=.88, aride=.12), neige=melange(bouleau=.44, hetre=.20, aride=.24, vieux=.12), montagne=melange(bouleau=.34, hetre=.36, vieux=.18, erable=.12), plage=melange(palmier_1=.55, palmier_2=.45), rive=melange(saule=.72, bouleau=.28))
    P = dict(libre=I(libre) * .8, foret=I(B['foret']) * 1.3, rose=I(B['rose']) * 1.3, automne=I(B['automne']) * 1.4, savane=I(B['savane']) * 1.3, neige=I(froid) * 3., montagne=I(mont) * 1.1, plage=I(plage) * 4., rive=I(rive.astype(np.float32)) * 2.2); K = list(P); W = np.array([P[k] for k in K]) ** 3 + 1e-9; W /= W.sum(0); cu = np.cumsum(W, 0); q = np.argmax(cu > g.random(len(x)), 0)
    # les espèces poussent par familles : le même bruit choisit la même espèce entre voisins
    fam = np.clip(.5 + .62 * _vagues(np.float32(x)[None], np.float32(z)[None], 34., 321)[0] + g.normal(0, .17, len(x)), 0, .9999)
    for i in range(len(x)): l, w = M[K[q[i]]]; esp[i] = l[int(np.searchsorted(np.cumsum(w), fam[i] * .999999))]
    S = {a: [] for a in ARBRES + ROCHERS + DIVERS + SCANS}; h = lambda a, b: float(map_coordinates(H, [[b + N // 2], [a + N // 2]], order=1)[0]); R = lambda a, b: map_coordinates(H, [np.asarray(b) + N // 2, np.asarray(a) + N // 2], order=1)
    y = R(x, z); t = np.clip(g.normal(1., .10, len(x)), .80, 1.24)
    for e in ARBRES: m = esp == e; S[e] = np.c_[x[m], y[m] - .04 - I(p)[m] * .10, z[m], g.random(m.sum()) * 360, t[m]]
    # rochers : petits et moyens un peu partout, de gros blocs sur les pentes de la montagne
    ch = .10 + .9 * C['roche'] * mont + .25 * doux(.2, .6, mont) + .30 * B['savane'] * doux(0, .5, n1) + .18 * plage + .75 * (np.abs(C['bord'] - .5) < 3.5) + .12 * B['foret'] + .06 * B['rose']; ch *= (H > .4) * (C['eau'] < .5) * doux(8, 16, d)
    ch = ch * np.clip(.35 + 1.2 * somme(60, 331, 3), .06, 1) * .9; ch = ch * (1 - .9 * doux(130, 190, H)); rx, rz = semis(0, 0, ch.astype(np.float32), np.full((N, N), 10., np.float32), int(42_000 * E * E), 13); I2 = lambda m: m[(rz + N // 2).astype(int), (rx + N // 2).astype(int)]; pr = np.c_[I2(C['pente'])]; dis('rochers', len(rx))
    for i in range(len(rx)):
        a, b = rx[i], rz[i]; m_, e_, s_, f_, ri = (float(k[int(b) + N // 2, int(a) + N // 2]) for k in (mont, B['foret'] + B['automne'], B['savane'] + plage, B['rose'] + libre * .5, 1. * (C['bord'] < 4.)))
        c = [('moussu', e_ * 1.4 + ri * .5 + .1), ('bloc', m_ + .25), ('dalles', s_ + .06), ('dressee', m_ * .8 + f_ * .3), ('galets', ri * 2.5 + float(plage[int(b) + N // 2, int(a) + N // 2])), ('fleuri', f_ * .9 + .05), ('arche', s_ * .10 + .01), ('piton', m_ * .7 + s_ * .15)]; w = np.array([k for _, k in c]); e = c[g.choice(8, p=w / w.sum())][0]
        t = float(np.exp(g.normal(.02, .32))) * (1 + 1.1 * m_ * (g.random() < .5)); t = float(np.clip(t, .5, 3.2)); t = min(t, 1.1) if e == 'galets' else t; pe = float(C['pente'][int(b) + N // 2, int(a) + N // 2]); S[e].append([a, h(a, b) - .07 * t - pe * .55 * t, b, g.random() * 360, t])
    dessus = H - gaussian_filter(H, 14); gros = (C['roche'] * mont * (H > 40) * (H < 190) * (p < 1.3) * (dessus < 1.)).astype(np.float32) * .4; bx, bz = semis(0, 0, gros, np.full((N, N), 26., np.float32), int(6000 * E * E), 17); dis('gros blocs', len(bx))
    for a, b in zip(bx, bz): e = ('bloc', 'piton', 'dressee', 'dalles')[g.integers(4)]; t = float(g.uniform(3.2, 6.8)); S[e].append([a, h(a, b) - .75 * t, b, g.random() * 360, t])
    for a, b, t, r_ in ((-500 * E, -335 * E, 2.6, 30), (450 * E, -310 * E, 2.2, 110), (20 * E, -800 * E, 1.7, 60)): S['arche'].append([a, h(a, b) - .2, b, r_, t])          # trois arches qu'on repère de loin
    # les scans : pans de roche appuyés contre les falaises, affleurements sur les pentes, îlots dans la mer, bois mort en forêt
    L = gaussian_filter(H, 2.5); gz, gx = np.gradient(L); pl = np.hypot(gx, gz); G = lambda m, a, b: float(m[min(max(int(b) + N // 2, 0), N - 1), min(max(int(a) + N // 2, 0), N - 1)]); vers = lambda a, b: np.degrees(np.arctan2(-G(gx, a, b), -G(gz, a, b)))
    from scipy.ndimage import maximum_filter, minimum_filter; denivele = maximum_filter(H, 15) - minimum_filter(H, 15); sec_ = B['savane'] > .45
    def pose(nom, a, b, enfonce, angle, t): S[nom].append([a, h(a, b) - enfonce, b, angle % 360, t])
    c = np.float32((pl > .85) & (H > 1.5) & (H < 210) & (D['lit_d'] > 2)) * .9; a_, b_ = semis(0, 0, c, np.full((N, N), 7.5, np.float32), int(130_000 * E * E), 37); dis('pans de falaise', len(a_))
    for a, b in zip(a_, b_):
        dh = G(denivele, a, b); an = vers(a, b) + g.normal(0, 9); u = np.radians(an); q = g.random()
        if G(sec_, a, b): nom, hh, pr = ('falaise_ocre_0', 7.2, 6.6) if q < .45 and dh > 9 else ('bloc_ocre_0', 1.9, 2.5)
        else: nom, hh, pr = ('paroi_c_0', 10.5, 5.2) if q < .34 and dh > 9 else ('paroi_a_0', 3.56, 3.8) if q < .78 else ('paroi_b_0', 2.47, 2.1)
        t = float(np.clip(dh / hh * g.uniform(.72, .98), .8, 3.1)); r_ = pr * t * .08; a2, b2 = a - np.sin(u) * r_, b - np.cos(u) * r_; y = min(h(a, b), G(L, a, b)) - hh * t * .60; S[nom].append([a2, y, b2, an % 360, t])
    c = (.05 + .5 * doux(.10, .30, p) + .25 * B['foret'] + .22 * mont) * (H > 2.5) * (C['bord'] > 5) * (H < 170) * doux(18, 30, d) * (.3 + .7 * vue); a_, b_ = semis(0, 0, c.astype(np.float32), np.full((N, N), 44., np.float32), int(9000 * E * E), 41); dis('affleurements', len(a_))
    for a, b in zip(a_, b_):                                                  # un gros rocher, et sa famille autour
        s_ = G(sec_, a, b); gros_ = g.uniform(1.3, 2.7)
        for k in range(g.integers(4, 9)):
            r_ = 0 if k == 0 else gros_ * g.uniform(1.4, 4.2); w = g.random() * 6.283; a2, b2 = a + r_ * np.cos(w), b + r_ * np.sin(w); t = gros_ * (1 if k == 0 else g.uniform(.25, .72)); nom = ('bloc_ocre_0', 'bloc_ocre_b_0')[g.integers(2)] if s_ else f'mousse_a_{g.integers(6)}' if k < 3 else f'mousse_b_{g.integers(7)}'
            if abs(a2) < N / 2 - 9 and abs(b2) < N / 2 - 9: pose(nom, a2, b2, .30 * t, g.random() * 360, t)
    c = np.float32((H < -1.2) & (H > -7) & (cote_ > -75)) * .22; a_, b_ = semis(0, 0, c, np.full((N, N), 46., np.float32), int(9000 * E * E), 43); dis('îlots', len(a_))
    for a, b in zip(a_, b_):
        t = g.uniform(1.5, 2.9); an = g.random() * 360; q = g.integers(3)
        for k in range(3): pose('paroi_c_0' if q == 0 and k < 2 else f'mousse_a_{g.integers(6)}', a + g.normal(0, 1.6) * t * (k > 0), b + g.normal(0, 1.6) * t * (k > 0), 1.1 * t if q == 0 and k < 2 else -.2, an + 180 * k + g.normal(0, 20), t * (.62 if q == 0 and k < 2 else g.uniform(.8, 1.5)))
    c = (B['foret'] * .55 + B['automne'] * .40 + .05 * libre + .18 * doux(.2, .5, mont) + .10 * B['neige']) * seche * (1 - doux(.25, .4, p)) * (C['bord'] > 3) * doux(9, 14, d); a_, b_ = semis(0, 0, c.astype(np.float32), np.full((N, N), 15., np.float32), int(30_000 * E * E), 47); dis('bois mort', len(a_))
    for a, b in zip(a_, b_): q = g.random(); nom, e_ = ('tronc_mort_0', .22) if q < .32 else ('branche_0', .06) if q < .60 else ('souche_a_0', .10) if q < .80 else ('souche_b_0', .10); pose(nom, a, b, e_, g.random() * 360, float(g.uniform(.8, 1.5)))
    # autour de la cascade et le long de la rivière : de gros rochers moussus
    ca = json.load(open(BROUILLON + 'eau.json'))['cascade']; cx, cz = ca['place']; sx, sz = ca['sens']
    for k in range(26):
        w = g.uniform(3.5, 13) * (1 if k % 2 else -1); av = g.uniform(1.5, 15); t = g.uniform(.6, 1.7); a, b = cx + sx * av - sz * w, cz + sz * av + sx * w; pose(f'mousse_a_{g.integers(6)}' if t > 1 else f'mousse_b_{g.integers(7)}', a, b, .30 * t, g.random() * 360, t)
    # cactus, buissons, roseaux
    c = np.where(B['savane'] > .55, .40, 0) * (1 - doux(.2, .45, p)) * doux(0., .5, somme(80, 341, 2)) * (C['bord'] > 6); a, b = semis(0, 0, c.astype(np.float32), np.full((N, N), 15., np.float32), int(60_000 * E * E), 19); S['cactus'] = np.c_[a, R(a, b) - .05, b, g.random(len(a)) * 360, g.uniform(.65, 1.25, len(a))]
    c = (.10 * libre + .55 * B['foret'] + .42 * B['automne'] + .20 * B['rose'] + .10 * B['savane'] + .35 * doux(.1, .5, mont) * (H < 130)) * (1 - .75 * froid) * doux(-.1, .5, somme(42, 351, 3)) * seche * pas_raide * (C['bord'] > 1) * (1 - C['sable']) * doux(9, 14, d) * (.25 + .75 * vue); a, b = semis(0, 0, c.astype(np.float32), np.full((N, N), 2.6, np.float32), int(500_000 * E * E), 23); S['buisson'] = np.c_[a, R(a, b) - .05, b, g.random(len(a)) * 360, g.uniform(.65, 1.35, len(a))]
    c = (.30 * B['rose'] + .16 * libre + .5 * (1 - doux(5.5, 9., H)) * (H > 3.2)) * (1 - froid) * doux(.15, .55, somme(36, 361, 3)) * seche * pas_raide * (C['bord'] > 2) * doux(9, 14, d) * (.25 + .75 * vue); a, b = semis(0, 0, c.astype(np.float32), np.full((N, N), 2.8, np.float32), int(300_000 * E * E), 29); S['hibiscus'] = np.c_[a, R(a, b) - .05, b, g.random(len(a)) * 360, g.uniform(.6, 1.2, len(a))]
    c = ((C['eau'] > -.10) & (C['eau'] < .42) & (H > 3)) * doux(-.15, .30, somme(24, 371, 2)) * (1 - froid); a, b = semis(0, 0, c.astype(np.float32), np.full((N, N), .85, np.float32), int(3_000_000 * E * E), 31); S['roseaux'] = np.c_[a, R(a, b) - .04, b, g.random(len(a)) * 360, g.uniform(.7, 1.15, len(a))]
    return {k: np.asarray(v, np.float32).reshape(-1, 5) for k, v in S.items()}


def ecrit(D):
    """Tout ce que le jeu lira : hauteurs, images des biomes, plan des arbres et des rochers."""
    import cv2
    H = D['H']; C = cartes(D); dis('ombres'); om = ombres(np.maximum(H, 0), *SOLEIL.astype(np.float64)); ao = creux(np.maximum(H, D['niveau'] - .2), np.array([2., 5, 11, 22, 45, 80])); S = plante(D, C)
    can = np.zeros((N, N), np.float32); r_ = dict(palmier_1=1.6, palmier_2=1.8, aride=1., bouleau=1.5, pommier=2., hetre=2.7)
    for e in ARBRES:
        for a, _, b, _, t in S[e]: i, j, r = int(a - .4) + N // 2, int(b + .5) + N // 2, r_.get(e, 3.) * t; cv2.circle(can, (i + 1, j + 2), int(r + .5), 1., -1, cv2.LINE_AA)
    can = gaussian_filter(can, 1.2); q = lambda a: cv2.resize(np.float32(a), (N // 2, N // 2), interpolation=cv2.INTER_AREA); T = C['T']
    for nom, im in (('biomes', T(*(q(C[k]) for k in ('sable', 'roche', 'foret', 'herbe')))), ('teintes', T(*(q(C[k]) for k in ('sec', 'rose', 'automne', 'humide')))), ('lumiere', T(q(om), q(ao), q(can), q(C['neige'])))): cv2.imwrite(SORTIE + nom + '.png', im[..., [2, 1, 0, 3]])
    (np.round(H * 128) / 128).astype('<f4').tofile(BROUILLON + 'hauteurs.f32'); cv2.resize(D['niveau'], (N // 2, N // 2), interpolation=cv2.INTER_NEAREST).astype('<f4').tofile(BROUILLON + 'niveaux.f32')
    plan = {}; o = 0; f = open(BROUILLON + 'plan.f32', 'wb')
    for k, v in S.items(): f.write(v.astype('<f4').tobytes()); plan[k] = [o, len(v)]; o += len(v)
    f.close(); cx, cz, a, b, t = LAC; an = np.linspace(0, 2 * np.pi, 121)[:-1]; rive = []
    for w in an:                                               # le contour du lac, un peu plus large que l'eau pour passer sous la berge
        l = np.linspace(.6, 1.6, 200); px = cx + l * (np.cos(w) * a * np.cos(t) - np.sin(w) * b * np.sin(t)); pz = cz + l * (np.cos(w) * a * np.sin(t) + np.sin(w) * b * np.cos(t)); k = int(np.argmax(lac_distance(px, pz) > 1.09)); rive.append([round(-1 - float(px[k]), 2), round(float(pz[k]), 2)])
    json.dump({'plan': plan, **json.load(open(BROUILLON + 'eau.json')), 'lac': {'centre': [-1 - cx, cz], 'niveau': NIVEAU_LAC, 'rive': rive}, 'arrivee': [ARRIVEE[0], float(H[int(ARRIVEE[1]) + N // 2, int(ARRIVEE[0]) + N // 2]), ARRIVEE[1]]}, open(BROUILLON + 'carte.json', 'w')); dis({k: len(v) for k, v in S.items()}); np.savez(BROUILLON + 'plan.npz', **S); return S


if __name__ == '__main__': ecrit(np.load(BROUILLON + 'relief.npz'))
