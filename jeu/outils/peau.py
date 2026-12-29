"""Peint la peau des mains (couleur, relief, brillance) et écrit les images du jeu."""
import ctypes, glob, subprocess
import cv2
from bras import *
subprocess.check_call(['gcc', '-O3', '-march=native', '-ffast-math', '-shared', '-fPIC', '-o', '/tmp/peau.so', '/home/claude/jeu/outils/peau.c', '-lm'])
lib = ctypes.CDLL('/tmp/peau.so')
N_, T_ = 4096, 2048
SORTIE = '/home/claude/jeu/personnage/'


def ptr(a):
    return a.ctypes.data_as(ctypes.POINTER(ctypes.c_float if a.dtype == np.float32 else ctypes.c_int))


def f32(a):
    return np.ascontiguousarray(a, np.float32)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def main():
    p, g, u, w = sous(peau, 2); u, av, tr = range_uv(u); n = normales(p, g)
    T = np.ascontiguousarray(np.concatenate([g[:, [0, 1, 2]], g[:, [0, 2, 3]]]), np.int32)
    U = np.concatenate([u[:, [0, 1, 2]], u[:, [0, 2, 3]]])
    w6 = np.concatenate([w[:, 2:5].sum(1, keepdims=True)] + [w[:, 5 + i * 3:8 + i * 3].sum(1, keepdims=True) for i in range(5)], 1)
    K = np.stack([np.stack([k[d, 1], k[d, 2], k[d, 3], bout[d]]) for d in range(1, 6)]) * 1000
    R = np.stack([np.stack([OS[f'd{d}{q}'][:3, :3] for q in (1, 2, 3)]) for d in range(1, 6)])
    vei = [[(-23, 80), (-20, 66), (-13, 50), (-8, 30), (-5, 8), (-8, -24), (-14, -70)], [(-7, 84), (-8, 68), (-13, 50)], [(11, 86), (9, 68), (7, 54), (12, 34), (20, 12), (24, -14), (20, -60)],
           [(7, 54), (0, 57), (-7, 54), (-13, 50)], [(30, 50), (27, 36), (18, 20), (20, 12)], [(-28, 62), (-24, 44), (-20, 20), (-22, -10)], [(-8, 30), (0, 14), (6, -14), (4, -60)]]
    pli = [[(36, 64), (22, 62), (9, 48), (4, 28), (7, 8)], [(36, 65), (14, 59), (-6, 49), (-26, 36)], [(-38, 64), (-18, 65), (2, 71), (13, 84)], [(2, 12), (1, 34), (3, 58)]]
    def courbe(L, n=8):                                     # passe une courbe douce par les points
        L = np.array(L, float); Q = np.concatenate([2 * L[:1] - L[1:2], L, 2 * L[-1:] - L[-2:-1]]); r = []
        for i in range(1, len(Q) - 2):
            for t in np.arange(n) / n:
                a, b, c, d = Q[i - 1:i + 3]; r.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        return r + [L[-1]]
    vei = [courbe(x) for x in vei]; pli = [courbe(x) for x in pli]
    pl = lambda L: (f32(np.concatenate([np.array(x, np.float32) for x in L])), np.array([len(x) for x in L], np.int32))
    (ve, nv), (pp, npl) = pl(vei), pl(pli)
    cou_ = np.zeros((N_, N_), np.float32); pos = np.zeros((N_, N_, 3), np.float32); nor = np.zeros_like(pos); H = np.zeros_like(cou_); C = np.zeros((N_, N_, 8), np.float32)
    a = [f32(U[..., :2] * N_), T, f32(p * 1000), f32(n), f32(w6), f32(U[..., 2:]), f32(K), f32(R), f32(OS['main'][:3, :3]), f32(OS['main'][:3, 3] * 1000)]
    lib.peins(N_, len(T), *[ptr(x) for x in a], ptr(ve), ptr(nv), len(nv), ptr(pp), ptr(npl), len(npl), *[ptr(x) for x in (cou_, pos, nor, H, C)])
    M = cou_ > 0
    # creux doux tout autour de l'ongle
    on = C[..., 3]; di = cv2.distanceTransform((on < .5).astype(np.uint8), cv2.DIST_L2, 5); de = cv2.distanceTransform((on > .5).astype(np.uint8), cv2.DIST_L2, 5)
    mm = np.sqrt((np.gradient(pos, axis=1) ** 2).sum(2)); mm = np.where(M & (mm < .2), mm, .068)
    dmm = di * mm; bour = np.exp(-((dmm - .75) / .55) ** 2) * (di > 0) * (C[..., 4] >= 0); H += .16 * bour - .22 * np.exp(-(dmm / .22) ** 2) * (di > 0) - .10 * np.exp(-(de * mm / .25) ** 2) * (de > 0) * (C[..., 4] < .8)
    # étale au-delà des bords pour éviter les coutures
    inv = (~M).astype(np.uint8); _, lab = cv2.distanceTransformWithLabels(inv, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.where(M); tab = np.zeros(lab.max() + 1, np.int64); tab[lab[ys, xs]] = ys * N_ + xs; src = tab[lab].reshape(-1)
    et = lambda A: A.reshape(N_ * N_, -1)[src].reshape(A.shape)
    Pu = np.gradient(pos, axis=1); Pv = np.gradient(pos, axis=0); hu = np.gradient(H, axis=1); hv = np.gradient(H, axis=0)
    lim = (np.abs(Pu).max(2) < .6) & (np.abs(Pv).max(2) < .6) & (cv2.erode(M.astype(np.uint8), np.ones((3, 3))) > 0)
    d3 = np.einsum('ijk,ijk->ij', nor, np.cross(Pu, Pv)); d3 = np.where(np.abs(d3) < 1e-6, 1e-6, d3)
    gr = (hu[..., None] * np.cross(Pv, nor) + hv[..., None] * np.cross(nor, Pu)) / d3[..., None]
    n2 = nor - gr; n2 /= np.linalg.norm(n2, axis=2, keepdims=True) + 1e-9
    t = Pu - nor * np.einsum('ijk,ijk->ij', nor, Pu)[..., None]; t /= np.linalg.norm(t, axis=2, keepdims=True) + 1e-9
    b = np.cross(nor, t); sg = np.sign(np.einsum('ijk,ijk->ij', b, Pv)); b *= -sg[..., None]
    tn = np.stack([np.einsum('ijk,ijk->ij', n2, x) for x in (t, b, nor)], 2); tn[~lim] = (0, 0, 1)
    tn = et(np.where(M[..., None], tn, 0)); tn = cv2.resize(tn, (T_, T_), interpolation=cv2.INTER_AREA); tn /= np.linalg.norm(tn, axis=2, keepdims=True) + 1e-9
    # couleur : photo (basse définition) + détails peints
    ph = sum(k_ * cv2.imread(SOURCES + q)[..., :3].astype(np.float32) for q, k_ in (('peau1.png', .45), ('peau2.png', .30), ('peau3.png', .25)))
    ph = cv2.GaussianBlur(ph, (0, 0), .8); yy, xx = np.mgrid[0:N_, 0:N_].astype(np.float32); X = (xx + .5) / N_; Y = (yy + .5) / N_
    ia8 = np.zeros((N_, N_), np.uint8); [cv2.fillPoly(ia8, [np.int32(q_ * N_ * 16)], 1, shift=4) for q_ in u[av][..., :2]]; ia = cv2.dilate(ia8, np.ones((5, 5))) > 0; mx = np.zeros_like(X); my = np.zeros_like(Y)
    for s_, (o, e, q) in zip((~ia, ia), tr):
        mx[s_] = ((X[s_] - q[0]) / e + o[0]) * 512 - .5; my[s_] = (1 + ((Y[s_] - q[1]) / e + o[1])) * 512 - .5
    c = cv2.remap(ph, mx, my, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE) / 255
    c = np.clip(c, 0, 1) ** 2.2; moy = c[M].mean(0); pli_, art, ve_, on, ov, cre, pau, ta = [C[..., i] for i in range(8)]
    # la photo donne les nuances ; le ton général suit la forme (dos plus foncé, paume plus claire), sans couture
    m8 = M.astype(np.float32)
    def flou(A, z):
        q_ = cv2.resize(A, (N_ // 8, N_ // 8), interpolation=cv2.INTER_AREA); return cv2.resize(cv2.GaussianBlur(q_, (0, 0), z / 8), (N_, N_), interpolation=cv2.INTER_LINEAR)
    for zone in (ia, ~ia):
        mz = m8 * zone; fz = flou(c * mz[..., None], 170) / np.maximum(flou(mz, 170), 1e-3)[..., None]; c = np.where(zone[..., None], np.clip(c / np.maximum(fz, 1e-3), .55, 1.5), c)
    yp = (pos - OS['main'][:3, 3].astype(np.float32) * 1000) @ OS['main'][:3, 1].astype(np.float32)   # efface la photo le long de la couture du poignet
    ut = [np.abs(yp[(M & ia)].max() - yp), np.abs(yp[(M & ~ia)].min() - yp)]; c = 1 + (c - 1) * ss(3, 26, np.where(ia, ut[0], ut[1]))[..., None]
    dos_c = np.array([.205, .325, .545], np.float32); pau_c = np.array([.300, .405, .635], np.float32)
    c = c ** .85 * (dos_c * (1 - pau[..., None]) + pau_c * pau[..., None]); lum = c.mean(2, keepdims=True)
    F = lambda *v: np.array(v, np.float32)                                              # bleu, vert, rouge
    c *= 1 - np.clip(pli_, 0, 1)[..., None] * F(.52, .46, .30); c *= 1 - np.clip(cre, 0, 1)[..., None] * F(.17, .14, .08)
    c *= 1 + (F(.80, .84, 1.05) - 1) * np.clip(art, 0, 1)[..., None] * .8; c *= 1 + (F(1.02, .97, .84) - 1) * ve_[..., None]
    c *= 1 - (ta * (on < .5))[..., None] * F(.12, .10, .06)
    ot = np.where(on > .5, C[..., 7], 0); base = F(.29, .37, .61); lun = ss(.20, .10, ov + 1.1 * (ot - .5) ** 2); bl = ss(.86, .90, ov - .25 * (ot - .5) ** 2)
    co = base * (1 + .10 * (ot[..., None] - .5)) * (1 - lun[..., None]) + F(.42, .50, .68) * lun[..., None]; co = co * (1 - bl[..., None]) + F(.46, .56, .66) * bl[..., None]
    co *= (1 - .10 * ss(.05, 0, np.abs(ov - .87)))[..., None]; oa = cv2.GaussianBlur(on, (0, 0), 1.6)[..., None]; c = c * (1 - oa) + co * oa
    c *= 1 - (np.exp(-(dmm / .30) ** 2) * (di > 0))[..., None] * F(.45, .42, .30)
    c = et(np.where(M[..., None], c, 0)); c = cv2.resize(c.astype(np.float32), (T_, T_), interpolation=cv2.INTER_AREA)
    rg = .43 + .12 * np.clip(cre, 0, 1) + .12 * np.clip(pli_, 0, 1) - .05 * art + .04 * pau; rg = rg * (1 - oa[..., 0]) + .27 * oa[..., 0]
    hb = cv2.GaussianBlur(et(np.where(M, H, 0)), (0, 0), 9); ao = np.clip(1 - (hb - et(np.where(M, H, 0))) * 2.2, .45, 1)
    rg = cv2.resize(et(np.where(M, rg, .5)).astype(np.float32), (T_, T_), interpolation=cv2.INTER_AREA); ao = cv2.resize(ao.astype(np.float32), (T_, T_), interpolation=cv2.INTER_AREA)
    import os; os.makedirs(SORTIE, exist_ok=True)
    cv2.imwrite(SORTIE + 'peau_couleur.png', np.uint8(np.clip(c, 0, 1) ** (1 / 2.2) * 255 + .5))
    cv2.imwrite(SORTIE + 'peau_relief.png', np.uint8((tn[..., ::-1] * .5 + .5) * 255 + .5))
    cv2.imwrite(SORTIE + 'peau_orm.png', np.uint8(np.stack([np.zeros_like(rg), rg, ao], 2) * 255 + .5))
    print('peau ok', M.mean())


if __name__ == '__main__':
    main()
