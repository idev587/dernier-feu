"""Les rochers : sculptés finement, allégés pour le jeu, puis le relief fin est reporté dans des images.
   python3 roches.py [noms] [--vite]      sorties : rochers/<nom>.glb, <nom>_relief.png, <nom>_masques.png"""
import ctypes, subprocess, sys, time
import cv2
import fast_simplification, xatlas
import numpy as np
from skimage.measure import marching_cubes
from arbre import Arbre, un, ss, HAUT
ICI = '/home/claude/depot/atelier/'
subprocess.check_call(['gcc', '-O3', '-march=native', '-ffast-math', '-fopenmp', '-shared', '-fPIC', '-o', '/tmp/pierre.so', ICI + 'outils/pierre.c', '-lm'])
C_ = ctypes.CDLL('/tmp/pierre.so'); FL, IN, PT = ctypes.c_float, ctypes.c_int, ctypes.c_void_p
f32 = lambda x: np.ascontiguousarray(x, np.float32); i32 = lambda x: np.ascontiguousarray(x, np.int32); ptr = lambda x: x.ctypes.data_as(PT)
REGLAGES = 'tord ftord bosse fbosse strate estrate incl eclats feclats ride fride grain fgrain mousse epais hmousse monte graine'.split()


class R(ctypes.Structure):
    _fields_ = [('nb', IN), ('deb', PT), ('plans', PT), ('kb', PT), ('union_', FL), ('nc', IN), ('creux', PT), ('kc', FL), ('nf', IN), ('fissures', PT)] + [(n, FL) for n in REGLAGES]


def taille(r, centre, rayons, n, coupe=(.82, .98), carre=2., vertical=0., tourne=0., penche=0.):
    """Un bloc taillé par n plans au hasard. carre : 2 = ovale, 6 = presque une boîte. vertical > 0 : surtout des faces debout."""
    d = un(r.normal(size=(5000, 3))); d = d / (np.abs(d) ** carre).sum(1, keepdims=True) ** (1 / carre) * rayons; N, H = [], []
    base = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, 0, 1], [0, 0, -1], [0, -1, 0]]
    for i in range(n):
        v = np.array(base[i], float) + r.normal(0, .16, 3) if i < 6 else r.normal(size=3) / np.array(rayons)
        if i >= 6: v[1] *= 1 - vertical
        v = un(v); s = d @ v; h = s.max() * (r.uniform(*coupe) if i != 5 else 1.); d = d[s <= h]; N.append(v); H.append(h)
        if len(d) < 60: break
    N = np.array(N); a, b = np.cos(tourne), np.sin(tourne); M = np.array([[a, 0, b], [0, 1, 0], [-b, 0, a]]); a, b = np.cos(penche), np.sin(penche); M = np.array([[a, -b, 0], [b, a, 0], [0, 0, 1]]) @ M; N = N @ M.T
    return np.c_[N, np.array(H) + N @ np.asarray(centre, float)]


def fissure(n, h, large=.012, prof=.05):
    return [*un(np.asarray(n, float)), h, large, prof]


class Roche:
    def __init__(s, nom, blocs, ks, union=.08, creux=(), kc=.2, fissures=(), **k):
        s.nom = nom; s.pl = f32(np.concatenate(blocs)); s.deb = i32(np.cumsum([0] + [len(b) for b in blocs])); s.kb = f32(ks); s.cr = f32(np.array(creux).reshape(-1, 6)); s.fi = f32(np.array(fissures).reshape(-1, 6)); s.blocs = blocs
        d = dict(tord=.06, ftord=1.1, bosse=.05, fbosse=1.4, strate=0, estrate=.2, incl=.08, eclats=.02, feclats=2., ride=.008, fride=4., grain=.0035, fgrain=13., mousse=.3, epais=.035, hmousse=.6, monte=.2, graine=1.); d.update(k); s.d = d
        s.r = R(len(blocs), ptr(s.deb), ptr(s.pl), ptr(s.kb), union, len(s.cr), ptr(s.cr), kc, len(s.fi), ptr(s.fi), *[float(d[n]) for n in REGLAGES])

    def fait(s, demi, haut, triangles, image, pas=None, ecart=.05):
        t0 = time.time(); demi = np.array(demi, float); pas = pas or max(demi[0], haut / 2, demi[1]) / 62; o = np.array([-demi[0], -.10, -demi[1]]); n = np.ceil((np.array([demi[0], haut, demi[1]]) - o) / pas).astype(int) + 1; g = np.zeros(n, np.float32)
        C_.grille(ctypes.byref(s.r), *[int(x) for x in n], ptr(f32(o)), FL(pas), ptr(g)); g[0], g[-1], g[:, -1], g[:, :, 0], g[:, :, -1] = .1, .1, .1, .1, .1; V, F, _, _ = marching_cubes(g, 0.); V = V * pas + o
        # on garde les morceaux qui touchent presque le sol
        from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
        nc, lab = connected_components(coo_matrix((np.ones(len(F) * 2), (np.r_[F[:, 0], F[:, 1]], np.r_[F[:, 1], F[:, 2]])), shape=(len(V),) * 2), False); garde = np.array([(lab == i).sum() > 60 and V[lab == i, 1].min() < .05 for i in range(nc)]); F = F[garde[lab[F[:, 0]]]]; brut = len(F)
        Vs, Fs = fast_simplification.simplify(f32(V), i32(F), target_count=min(triangles, len(F) - 1), agg=3); N = np.zeros_like(f32(Vs)); C_.normales(ctypes.byref(s.r), len(Vs), ptr(f32(Vs)), ptr(N), FL(pas * .8))
        fn = np.cross(Vs[Fs[:, 1]] - Vs[Fs[:, 0]], Vs[Fs[:, 2]] - Vs[Fs[:, 0]]); Fs = Fs[:, ::-1] if (fn * N[Fs[:, 0]]).sum() < 0 else Fs; fn = np.cross(Vs[Fs[:, 1]] - Vs[Fs[:, 0]], Vs[Fs[:, 2]] - Vs[Fs[:, 0]]); m = np.zeros_like(N); [np.add.at(m, Fs[:, j], fn) for j in range(3)]; N = un(un(m) + N * .8)
        at = xatlas.Atlas(); at.add_mesh(f32(Vs), Fs.astype(np.uint32), f32(N)); co = xatlas.ChartOptions(); co.max_cost = 3.; co.normal_deviation_weight = 1.2; po = xatlas.PackOptions(); po.resolution = image; po.padding = 5; po.bilinear = True; at.generate(co, po); vm, F2, UV = at[0]; Q, N2 = f32(Vs[vm]), f32(N[vm]); F2 = i32(F2); UV = f32(UV)
        e1, e2 = Q[F2[:, 1]] - Q[F2[:, 0]], Q[F2[:, 2]] - Q[F2[:, 0]]; u1, u2 = UV[F2[:, 1]] - UV[F2[:, 0]], UV[F2[:, 2]] - UV[F2[:, 0]]; dt = u1[:, 0] * u2[:, 1] - u2[:, 0] * u1[:, 1]; dt = np.where(np.abs(dt) < 1e-12, 1e-12, dt); Tg = (e1 * u2[:, 1:2] - e2 * u1[:, 1:2]) * np.sign(dt)[:, None]; T = np.zeros_like(Q); sg = np.zeros(len(Q)); [np.add.at(T, F2[:, j], Tg) for j in range(3)]; [np.add.at(sg, F2[:, j], dt) for j in range(3)]; T = un(T - N2 * (T * N2).sum(1, keepdims=True)); T4 = f32(np.c_[T, np.where(sg < 0, -1, 1)])
        rel, mas = np.zeros((image, image, 3), np.float32), np.zeros((image, image, 4), np.float32); h = image // 2; dm2, dk = np.zeros((h, h, 2), np.float32), np.zeros((h, h), np.float32); C_.cuit(ctypes.byref(s.r), image, len(F2), ptr(F2), ptr(Q), ptr(N2), ptr(T4), ptr(f32(UV * image)), FL(ecart), ptr(rel), ptr(mas), ptr(dm2), ptr(dk))
        w0 = dk.copy()                                       # ombres et arêtes, calculées une fois sur quatre puis étalées
        for sig in (.8, 2, 5, 14, 40):
            w = cv2.GaussianBlur(w0, (0, 0), sig); m = (dk < .5) & (w > 1e-3); dm2[m] = (cv2.GaussianBlur(dm2 * dk[..., None], (0, 0), sig) / np.maximum(cv2.GaussianBlur(dk, (0, 0), sig), 1e-6)[..., None])[m]; dk[m] = 1; w0 = dk
        mas[..., :2] = cv2.resize(dm2, (image, image), interpolation=cv2.INTER_CUBIC)
        ok = mas[..., 3].copy(); rel[ok < .5] = 0; mas[ok < .5] = 0; a, b, k = rel.copy(), mas[..., :3].copy(), ok.copy()
        for sig in (1.2, 3, 8, 24, 70):
            w = cv2.GaussianBlur(k, (0, 0), sig); m = (k < .5) & (w > 1e-3); a[m] = (cv2.GaussianBlur(a * k[..., None], (0, 0), sig) / np.maximum(w, 1e-6)[..., None])[m]; b[m] = (cv2.GaussianBlur(b * k[..., None], (0, 0), sig) / np.maximum(w, 1e-6)[..., None])[m]; k[m] = 1
        a[k < .5] = [0, 0, 1]; a = un(a); cv2.imwrite(ICI + f'rochers/{s.nom}_relief.png', np.uint8((a[..., ::-1] * .5 + .5) * 255 + .5)); cv2.imwrite(ICI + f'rochers/{s.nom}_masques.png', np.uint8(np.clip(b[..., ::-1], 0, 1) * 255 + .5))
        # teinte propre à chaque bloc (galets, morceaux tombés)
        q = np.stack([(Q @ B[:, :3].T - B[:, 3]).max(1) for B in s.blocs], 1).argmin(1); rn = np.random.default_rng(3); te = rn.random(len(s.blocs)); C = np.stack([te[q], rn.random(len(s.blocs))[q], 0 * q, 0 * q + 1.], 1)
        A = Arbre(int(s.d['graine'] * 7), 'chene'); A.m = {'pierre': []}; A._pose('pierre', Q, N2, T4, UV, C, F2); s.Q, s.N, s.F, s.A = Q, N2, F2, A
        print(f'  {s.nom}: sculpture {brut} triangles -> jeu {len(F2)}, mousse {mas[..., 2].sum() / ok.sum():.0%}, {time.time() - t0:.0f} s', flush=True); return s

    def ecrit(s):
        import arbre; s.A.ecrit('../rochers/' + s.nom)


# ==================================================================== les huit rochers
def moussu(g=3):
    r = np.random.default_rng(g); B = [taille(r, [0, .50, 0], [1.22, .92, 1.02], 24, (.82, .98), 2.5), taille(r, [1.02, .16, .48], [.55, .42, .48], 20, (.84, .98), 2.5), taille(r, [-.98, .08, .62], [.34, .26, .30], 18, (.84, .98), 2.5)]
    return Roche('moussu', B, [.15, .10, .06], .05, fissures=[fissure([.9, .15, .4], .25, .014, .055), fissure([-.3, .8, .5], .62, .010, .030)], tord=.10, bosse=.10, eclats=.045, feclats=1.9, ride=.020, fride=3.4, mousse=.50, epais=.05, monte=.30, graine=g), dict(demi=(1.85, 1.5), haut=1.65, triangles=14000)


def bloc(g=45):
    r = np.random.default_rng(g); B = [taille(r, [0, .56, 0], [1.02, 1.0, .90], 26, (.70, .93), 2.4, tourne=r.uniform(0, 3), penche=.18), taille(r, [.66, .24, .52], [.56, .46, .46], 20, (.72, .93), 2.4, tourne=r.uniform(0, 3), penche=-.22), taille(r, [1.28, .15, .30], [.32, .26, .28], 16, (.72, .93), 2.4, tourne=1.1, penche=-.3), taille(r, [-1.0, .10, .70], [.30, .24, .26], 15, (.72, .93), 2.4, tourne=.2), taille(r, [-.28, .04, 1.12], [.15, .12, .14], 13, (.72, .93), 2.4)]
    return Roche('bloc', B, [.012, .011, .010, .009, .008], .006, fissures=[fissure([.35, .85, .3], .62, .010, .045)], tord=.016, bosse=.014, eclats=.034, feclats=2.3, ride=.013, fride=4.6, grain=.0040, mousse=.12, epais=.03, monte=.34, hmousse=.35, graine=g), dict(demi=(1.75, 1.5), haut=1.7, triangles=13000)


def dalles(g=24):
    r = np.random.default_rng(g); B, K = [], []; y = -.02
    for i, (lx, lz, x, z) in enumerate([(1.72, 1.22, 0, 0), (1.52, 1.05, -.16, -.10), (1.34, .98, .10, -.20), (1.02, .84, -.30, -.26), (.84, .66, -.18, -.34), (.50, .44, -.42, -.36)]):
        e = r.uniform(.105, .165); B.append(taille(r, [x, y + e, z], [lx, e, lz], 17, (.82, .97), 5., vertical=.93, tourne=r.uniform(-.35, .35), penche=.045 + r.normal(0, .015))); K.append(.024); y += e * 1.86
    B += [taille(r, [1.50, .07, 1.02], [.38, .09, .30], 12, (.80, .96), 5., vertical=.9, tourne=.7, penche=-.10), taille(r, [-1.55, .05, 1.0], [.24, .07, .20], 12, (.80, .96), 5., vertical=.9)]; K += [.02, .016]
    return Roche('dalles', B, K, .010, tord=.05, bosse=.035, strate=.020, estrate=.125, incl=-.045, eclats=.040, feclats=2.0, ride=.010, fride=5., mousse=.30, epais=.032, monte=.2, graine=g), dict(demi=(2.1, 1.65), haut=1.75, triangles=17000)


def dressee(g=5):
    r = np.random.default_rng(g); B = [taille(r, [0, 1.12, 0], [.54, 1.52, .38], 24, (.76, .97), 3., vertical=.50, penche=.09), taille(r, [.62, .10, .32], [.34, .24, .28], 14, (.82, .97), 3.), taille(r, [-.55, .06, .38], [.26, .17, .22], 14, (.82, .97), 3.), taille(r, [.30, .04, .66], [.15, .11, .14], 14, (.84, .97), 3.)]
    return Roche('dressee', B, [.055, .04, .035, .03], .03, fissures=[fissure([.35, .92, .1], 1.62, .009, .035)], tord=.10, bosse=.07, strate=.014, estrate=.34, eclats=.045, feclats=1.9, ride=.018, mousse=.22, epais=.035, hmousse=1.35, monte=.58, graine=g), dict(demi=(1.15, 1.05), haut=2.9, triangles=12000, pas=.021)


def galets(g=14):
    r = np.random.default_rng(g); B, K, P = [], [], []
    for i in range(3000):
        t = [.44, .36, .31, .27][i] if i < 4 else r.uniform(.07, .24) * (1 - i / 6000); a = r.random() * 6.28; d = (r.random() ** 1.1) * 1.05 if i > 3 else [.12, .62, .60, .72][i]; a = [2.6, .2, 3.9, 1.35][i] if i < 4 else a; p = np.array([np.cos(a) * d * 1.15, 0, np.sin(a) * d * .85])
        if all(np.linalg.norm(p - q) > (t + u) * .86 for q, u in P):
            P.append((p, t)); B.append(taille(r, p + [0, t * .30, 0], [t, t * r.uniform(.56, .74), t * r.uniform(.74, .94)], 46, (.955, 1.), 2.1, tourne=r.random() * 3, penche=r.normal(0, .12))); K.append(t * .42)
        if len(P) >= 34: break
    return Roche('galets', B, K, .004, tord=.02, bosse=.012, eclats=.004, feclats=3., ride=.002, fride=6., grain=.0014, fgrain=18., mousse=-.02, epais=.018, monte=.42, hmousse=.10, graine=g), dict(demi=(1.6, 1.3), haut=.72, triangles=15000, pas=.017)


def fleuri(g=31):
    r = np.random.default_rng(g); B = [taille(r, [0, .28, 0], [1.28, .62, .98], 24, (.80, .97), 2.8, vertical=.3), taille(r, [-1.12, .12, .42], [.46, .34, .40], 18, (.84, .98), 2.6), taille(r, [.92, .10, .72], [.38, .26, .34], 18, (.84, .98), 2.6), taille(r, [.15, .04, 1.05], [.20, .13, .17], 16, (.86, .98), 2.6)]
    return Roche('fleuri', B, [.10, .07, .06, .04], .04, fissures=[fissure([.8, .1, .6], .35, .012, .05)], tord=.09, bosse=.07, eclats=.042, feclats=1.9, ride=.018, mousse=.60, epais=.055, monte=.25, graine=g), dict(demi=(1.85, 1.5), haut=1.15, triangles=13000)


def arche(g=12):
    r = np.random.default_rng(g); B = [taille(r, [0, 1.28, 0], [2.35, 1.85, .82], 26, (.80, .97), 3.2, vertical=.25), taille(r, [-1.75, .55, .10], [.85, 1.05, .82], 18, (.80, .97), 3.), taille(r, [1.85, .40, -.05], [.82, .82, .80], 18, (.80, .97), 3.), taille(r, [2.45, .10, .85], [.42, .30, .36], 13, (.82, .97), 3.), taille(r, [-2.3, .08, 1.0], [.30, .22, .27], 13, (.82, .97), 3.)]
    return Roche('arche', B, [.07, .06, .06, .035, .03], .10, creux=[[.12, .62, 0, 1.08, 1.42, 3.], [.42, 1.35, 0, .70, .62, 3.]], kc=.22, fissures=[fissure([.95, .2, .1], -.95, .013, .06), fissure([.1, .95, .1], 2.25, .012, .05)], tord=.18, ftord=.8, bosse=.12, fbosse=1.0, strate=.045, estrate=.40, incl=.10, eclats=.080, feclats=1.15, ride=.026, fride=2.9, grain=.0045, mousse=.44, epais=.055, monte=.2, hmousse=.9, graine=g), dict(demi=(3.05, 1.6), haut=3.35, triangles=24000, pas=.034, ecart=.08)


def piton(g=17):
    r = np.random.default_rng(g); L = [(0, 0, 4.15, .80), (.80, .16, 3.0, .64), (-.78, .10, 2.35, .62), (.16, .74, 1.75, .60), (-.62, .82, 1.05, .50), (1.24, .76, 1.20, .48), (.1, -.62, 3.0, .6)]; B = [taille(r, [x, h * .34, z], [t, h * .66, t * .92], 20, (.76, .97), 3., vertical=.50, tourne=r.uniform(-.7, .7), penche=r.normal(0, .06)) for x, z, h, t in L] + [taille(r, [1.80, .10, 1.15], [.36, .27, .32], 13, (.80, .96), 3.), taille(r, [-1.40, .08, 1.25], [.28, .20, .24], 13, (.80, .96), 3.)]
    return Roche('piton', B, [.06] * 7 + [.03] * 2, .09, fissures=[fissure([.9, .05, .3], .18, .013, .06), fissure([.1, .97, .15], 2.1, .012, .04)], tord=.17, ftord=.8, bosse=.11, fbosse=1.1, strate=.034, estrate=.50, incl=.09, eclats=.085, feclats=1.2, ride=.026, fride=3., grain=.0045, mousse=.50, epais=.05, monte=.2, hmousse=.8, graine=g), dict(demi=(2.35, 2.1), haut=4.6, triangles=24000, pas=.036, ecart=.08)


TOUS = dict(moussu=moussu, bloc=bloc, dalles=dalles, dressee=dressee, galets=galets, fleuri=fleuri, arche=arche, piton=piton)
if __name__ == '__main__':
    vite = '--vite' in sys.argv; noms = [a for a in sys.argv[1:] if a[0] != '-'] or list(TOUS)
    for n in noms:
        o, k = TOUS[n](); o.fait(image=512 if vite else dict(galets=1024, dressee=1024, dalles=1536, arche=1792, piton=1792).get(n, 1280), **k)
        try:
            import vegetation; vegetation.plante(o)
        except ImportError: pass
        o.ecrit()
