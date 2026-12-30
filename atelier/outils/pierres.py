"""Les pierres géantes, façon ARK : arches naturelles, dalles en surplomb, gros affleurements déchiquetés, aiguilles.
Sculptées ici dans un volume (une grille de points « dedans / dehors »), puis habillées par le jeu avec les mêmes photos que les falaises.
   python3 pierres.py [noms] ; puis gdl /jeu -s res://outils/assemble_scans.gd -- arche_geante surplomb croupe aiguille"""
import json, os, sys
import numpy as np
from scipy import ndimage
from scipy.ndimage import gaussian_filter, map_coordinates, zoom
from skimage.measure import marching_cubes

sys.argv, noms = [sys.argv[0], 'rien'], sys.argv[1:]          # scans.py ne doit rien refaire
from scans import decime, S

PAS = .34


class Volume:
    def __init__(s, large, haut, profond, graine, sous=5.):
        s.g = np.random.default_rng(graine); f = lambda a, b: np.arange(a, b, PAS, np.float32); s.x, s.y, s.z = np.meshgrid(f(-large, large), f(-sous, haut), f(-profond, profond), indexing='ij'); s.o = (-large, -sous, -profond)

    def bruit(s, pas, n=3, gain=.5, etire=(1, 1, 1)):
        """Un bruit doux en trois dimensions ; etire : taille des taches selon x, y, z."""
        v = np.zeros_like(s.x); a = 1.
        for k in range(n):
            t = [max(int(np.ceil(m * PAS / (pas * e / 2 ** k))) + 3, 4) for m, e in zip(s.x.shape, etire)]; q = s.g.normal(0, .55, t).astype(np.float32); f = [(np.arange(m) * PAS / (pas * e / 2 ** k) + 1).astype(np.float32) for m, e in zip(s.x.shape, etire)]
            b = q
            for axe, u in enumerate(f):                       # interpolation douce, un axe après l'autre
                i = u.astype(int); w = u - i; w = w * w * (3 - 2 * w); sh = [1, 1, 1]; sh[axe] = -1; b = np.take(b, i, axe) * (1 - w.reshape(sh)) + np.take(b, i + 1, axe) * w.reshape(sh)
            v += b * a; a *= gain
        return v

    def couches(s, e=2.1, pente=.12):
        """La pierre se dépose en bancs : certains sont durs et dépassent, d'autres sont creusés."""
        u = (s.y + pente * s.x + s.bruit(14, 2) * 1.6) / e; q = s.g.normal(0, .6, 64); i = np.floor(u).astype(int) % 63; w = u - np.floor(u); w = np.clip((w - .30) / .40, 0, 1); w = w * w * (3 - 2 * w); return q[i] * (1 - w) + q[i + 1] * w

    def facettes(s, d, pas, force, bande=5.):
        """Taille la pierre à plat, comme si elle s'était cassée : chaque morceau a sa propre face."""
        from scipy.spatial import cKDTree
        ici = np.abs(d) < bande; p = np.c_[s.x[ici], s.y[ici], s.z[ici]]; g = s.g; vol = np.prod([s.x.shape[k] * PAS for k in range(3)]); n = int(vol / pas ** 3); lo, hi = p.min(0), p.max(0); C = g.uniform(lo, hi, (n, 3)); N_ = g.normal(0, 1, (n, 3)); N_ /= np.linalg.norm(N_, axis=1, keepdims=True)
        w = np.c_[s.bruit(pas * .8, 2)[ici], s.bruit(pas * .8, 2)[ici], s.bruit(pas * .8, 2)[ici]] * pas * .16; _, k = cKDTree(C).query(p + w, workers=-1); d = d.copy(); d[ici] += ((p - C[k]) * N_[k]).sum(1) * force; return d

    def bloc(s, c, t, R, biseaux=9):
        """Un bloc convexe : une boîte (demi-tailles t, tournée par R) dont on a cassé les coins."""
        g = s.g; q = [s.x - c[0], s.y - c[1], s.z - c[2]]; d = np.full_like(s.x, -99.)
        L = [(R[k] * e, t[k] * g.uniform(.9, 1.1)) for k in range(3) for e in (1, -1)]
        for _ in range(biseaux): n = g.normal(0, 1, 3) / t ** .5; n /= np.linalg.norm(n); m = R.T @ n; L.append((m, float(np.sqrt(((n * t) ** 2).sum())) * g.uniform(.86, 1.08)))
        for m, h in L: d = np.maximum(d, m[0] * q[0] + m[1] * q[1] + m[2] * q[2] - h)
        return d.astype(np.float32)

    def fini(s, d, nom, tri, erreur=.012):
        """d < 0 dans la pierre."""
        d = d.astype(np.float32); d[0] = d[-1] = d[:, 0] = d[:, -1] = d[..., 0] = d[..., -1] = 1.; et, n = ndimage.label(d < 0); gros = np.argmax(np.bincount(et.ravel())[1:]) + 1 if n > 1 else 1; d = np.where((et != gros) & (d < 0), .5, d)
        P, T, N_, _ = marching_cubes(d, 0., spacing=(PAS,) * 3); dedans = gaussian_filter((d < 0).astype(np.float32), 1.9 / PAS); fin = gaussian_filter((d < 0).astype(np.float32), .7 / PAS); c = (P / PAS).T; grad = np.stack([map_coordinates(g, c, order=1) for g in np.gradient(gaussian_filter(d, .8))], 1); N_ = grad / (np.linalg.norm(grad, axis=1, keepdims=True) + 1e-9)
        creux = np.clip(1.25 - 1.15 * (map_coordinates(dedans, c, order=1) - .30) / .35, .25, 1.) * np.clip(1.5 - 1.0 * map_coordinates(fin, c, order=1) / .5, .55, 1.0); P = P + np.array(s.o); a, b, e = (P[T[:, k]] for k in range(3))
        if (np.cross(b - a, e - a) * N_[T[:, 0]]).sum() < 0: T = T[:, [0, 2, 1]]
        q = np.c_[P, N_, creux, np.zeros(len(P))].astype(np.float32); i = T.astype(np.uint32).ravel(); r = decime(q, i, tri, erreur, S + nom + '.bin'); r2 = decime(q, i, 1500, .05, S + nom + '_solide.bin'); t = np.ptp(P, axis=0); print(nom, len(T), r, r2, t.round(1), 'bas', P[:, 1].min().round(1), flush=True); return [round(float(v), 2) for v in t]


def union(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)


def tourne(lacet, tangage, roulis):
    a, b, c = lacet, tangage, roulis; A = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); B = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]]); C = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]]); return (A @ B @ C).T


def arche(nom, portee, haut, gros, prof, graine, penche=0.):
    v = Volume(portee + gros * 2.4, haut + gros * 1.9, prof * 2.1, graine); x = v.x + v.bruit(16, 2) * 1.8 - penche * v.y; y = v.y; z = v.z + v.bruit(18, 2) * 2.2; f = np.arctan2(np.maximum(y, 0) / haut, x / portee); rho = np.hypot(x / portee, np.maximum(y, 0) / haut); co = np.abs(np.cos(f))
    e = gros * (.62 + .55 * co ** 2 + .16 * np.sin(f * 3 + graine)) + 2.6 * np.exp(-np.maximum(y, 0) / 3.2); p = prof * (.72 + .42 * co ** 2) + 2.2 * np.exp(-np.maximum(y, 0) / 3.); l = np.hypot(portee * np.cos(f), haut * np.sin(f)); d = (np.hypot((rho - 1) * l / e, z / p) - 1) * np.minimum(e, p)
    d += v.bruit(9, 3) * 1.6 - v.couches(2.3, .20) * .62 + (np.abs(v.bruit(6, 2, .5, (1, 3.5, 1))) - .35) * -.9; d = v.facettes(d, 7., .15); d = v.facettes(d, 2.8, .10, 3.); return v.fini(d + v.bruit(2.2, 3) * .26, nom, 11000)


def surplomb(nom, graine, n=5):
    """De grandes dalles empilées, qui dépassent d'un côté (vers +z)."""
    v = Volume(15.5, 15., 13, graine); g = v.g; d = np.full_like(v.x, 9.); b1, b2 = v.bruit(7, 3), v.bruit(3, 2); y0 = -3.5
    for k in range(n):
        ep = g.uniform(1.0, 1.7); lx, lz = g.uniform(8.0, 11.5) * (1 - .05 * k), g.uniform(6.0, 8.5) * (1 - .05 * k); cx, cz = g.normal(0, 1.6), -1.2 + k * .75 + g.normal(0, .7); a, inc, ro = g.normal(0, .35), g.normal(.04, .05), g.normal(0, .05); x, z = (v.x - cx) * np.cos(a) + (v.z - cz) * np.sin(a), -(v.x - cx) * np.sin(a) + (v.z - cz) * np.cos(a)
        y = v.y - (y0 + ep) - inc * z - ro * x - b1 * .30; r = np.hypot(np.abs(x) / lx, np.abs(z) / lz) if k % 2 else (np.abs(x / lx) ** 3.4 + np.abs(z / lz) ** 3.4) ** (1 / 3.4); q = np.maximum((r - 1) * min(lx, lz) + b1 * 1.5, np.abs(y) - ep); d = union(d, q + b2 * .20, .35); y0 += ep * 1.88
    d = v.facettes(d + (np.abs(v.bruit(4.5, 2, .5, (1, 4, 1))) - .3) * -.55, 4.6, .09); return v.fini(d + v.bruit(1.8, 3) * .20, nom, 9000)


def croupe(nom, graine, lx=14., h=13., lz=11., n=17):
    """Un gros affleurement : des blocs énormes, tous penchés du même côté, serrés les uns contre les autres."""
    v = Volume(lx * 1.45, h * 1.4, lz * 1.45, graine); g = v.g; pli, rou, lac = g.uniform(.12, .34), g.normal(0, .14), g.random() * 6.28; d = np.full_like(v.x, 9.)
    for k in range(n):
        f = np.sqrt((k + .3) / n); a = k * 2.39996 + lac; c = np.array([np.cos(a) * f * lx * .78, 0, np.sin(a) * f * lz * .78]); ht = h * (1 - .72 * f ** 1.6) * g.uniform(.80, 1.12); t = np.array([g.uniform(.24, .40) * lx, ht * .62 + 2, g.uniform(.20, .34) * lx]); c[1] = ht - t[1]
        d = union(d, v.bloc(c, t, tourne(lac + g.normal(0, .22), pli + g.normal(0, .06), rou + g.normal(0, .06))), .25)
    d += v.bruit(6, 3) * .80 - v.couches(2.4, .25) * .30; d = v.facettes(d, 3.8, .12, 3.); return v.fini(d + v.bruit(1.3, 2) * .09, nom, 10500)


def aiguille(nom, graine, h=27., r0=6.2, n=9):
    """Une tour de pierre : de hautes colonnes cassées, collées ensemble."""
    v = Volume(r0 * 2.2, h * 1.12, r0 * 2.2, graine, 6.); g = v.g; p, q, lac = g.normal(0, .07), g.normal(0, .07), g.random() * 6.28; d = np.full_like(v.x, 9.)
    for k in range(n):
        f = np.sqrt((k + .1) / n); a = k * 2.39996 + lac; ht = h * (1 - .58 * f ** 1.6) * g.uniform(.84, 1.02); c = np.array([np.cos(a) * f * r0 * .80, 0, np.sin(a) * f * r0 * .80]); t = np.array([g.uniform(.36, .54) * r0, ht / 2 + 4, g.uniform(.34, .50) * r0]); c[1] = ht - t[1]; d = union(d, v.bloc(c, t, tourne(a, p + g.normal(0, .035), q + g.normal(0, .035)), 11), .25)
    r = np.hypot(v.x - p * v.y, v.z - q * v.y); d = np.maximum(d, r - r0 * (1.75 - 1.05 * np.clip(v.y / h, 0, 1))); d += v.bruit(6, 3) * .70 - v.couches(3.0, .16) * .40; d = v.facettes(d, 3.4, .12, 3.); return v.fini(d + v.bruit(1.3, 2) * .08, nom, 9500)


MODELES = {
    'arche_geante': [lambda n: arche(n, 17., 16., 5.2, 5.6, 7), lambda n: arche(n, 13., 19., 4.6, 5.0, 11, .10), lambda n: arche(n, 22., 14., 5.4, 6.4, 23)],
    'surplomb': [lambda n: surplomb(n, 31), lambda n: surplomb(n, 37, 4), lambda n: surplomb(n, 41, 6)],
    'croupe': [lambda n: croupe(n, 53), lambda n: croupe(n, 59, 11., 17., 10.), lambda n: croupe(n, 61, 18., 10., 11.)],
    'aiguille': [lambda n: aiguille(n, 83), lambda n: aiguille(n, 73, 20., 5.2)]}
if __name__ == '__main__':
    f = S + 'infos.json'; infos = json.load(open(f))
    for nom, L in MODELES.items():
        if noms and nom not in noms: continue
        infos[nom] = {'groupe': 'geants', 'variantes': len(L), 'tailles': [F(f'{nom}_{k}') for k, F in enumerate(L)]}
    json.dump(infos, open(f, 'w'), indent=1)
