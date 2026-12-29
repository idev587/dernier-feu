// Peint la peau en 3D dans l'image : plis, pores, veines, ongles. Longueurs en millimètres.
#include <math.h>
#include <stdlib.h>
#include <string.h>
typedef float f; typedef const float *cf;
static inline f cl(f x, f a, f b) { return x < a ? a : x > b ? b : x; }
static inline f ss(f a, f b, f x) { f t = cl((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }
static inline unsigned hs(int x, int y, int z, unsigned s) { unsigned h = x * 374761393u + y * 668265263u + z * 2147483647u + s * 1274126177u; h = (h ^ (h >> 13)) * 1274126177u; h ^= h >> 16; h *= 2246822519u; return h ^ (h >> 13); }
static inline f h1(int x, int y, int z, unsigned s) { return (hs(x, y, z, s) & 0xffffff) / 16777216.f; }
static f vn(f x, f y, f z, unsigned s) { int i = floorf(x), j = floorf(y), k = floorf(z); f a = x - i, b = y - j, c = z - k; a = a * a * (3 - 2 * a); b = b * b * (3 - 2 * b); c = c * c * (3 - 2 * c); f r = 0;
  for (int d = 0; d < 8; d++) r += h1(i + (d & 1), j + ((d >> 1) & 1), k + (d >> 2), s) * ((d & 1) ? a : 1 - a) * ((d & 2) ? b : 1 - b) * ((d & 4) ? c : 1 - c); return r; }
static f fb(f x, f y, f z, unsigned s, int n) { f r = 0, a = .5; while (n--) { r += a * vn(x, y, z, s++); x *= 2.03f; y *= 2.03f; z *= 2.03f; a *= .5f; } return r; }
static void wo(f x, f y, f z, unsigned s, f *F1, f *F2) { int i = floorf(x), j = floorf(y), k = floorf(z); f a = 9, b = 9; for (int u = -1; u < 2; u++) for (int v = -1; v < 2; v++) for (int w = -1; w < 2; w++) { int X = i + u, Y = j + v, Z = k + w; f dx = X + .15f + .7f * h1(X, Y, Z, s) - x, dy = Y + .15f + .7f * h1(X, Y, Z, s + 7) - y, dz = Z + .15f + .7f * h1(X, Y, Z, s + 13) - z, d = dx * dx + dy * dy + dz * dz; if (d < a) { b = a; a = d; } else if (d < b) b = d; } *F1 = sqrtf(a); *F2 = sqrtf(b); }
#define D3(a, b) ((a)[0] * (b)[0] + (a)[1] * (b)[1] + (a)[2] * (b)[2])
static f ligne(cf L, int n, f x, f y, f *t) { f m = 1e9; for (int i = 0; i + 1 < n; i++) { f ax = L[i * 2], ay = L[i * 2 + 1], bx = L[i * 2 + 2] - ax, by = L[i * 2 + 3] - ay, u = cl(((x - ax) * bx + (y - ay) * by) / (bx * bx + by * by + 1e-9f), 0, 1), dx = x - ax - u * bx, dy = y - ay - u * by, d = dx * dx + dy * dy; if (d < m) { m = d; *t = (i + u) / (n - 1); } } return sqrtf(m); }

// sorties : couvre (n*n), pos, nor (3 canaux), H (mm), C (8 couches)
void peins(int n, int nt, cf uv, const int *T, cf P, cf N, cf W, cf ong, cf K, cf R, cf RM, cf OM, cf veines, const int *nvein, int nve, cf plis, const int *nplis, int npl, f *couvre, f *pos, f *nor, f *H, f *C) {
  for (int t = 0; t < nt; t++) { cf u = uv + t * 6; f x0 = u[0], y0 = u[1], x1 = u[2], y1 = u[3], x2 = u[4], y2 = u[5], A = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0); if (fabsf(A) < 1e-9f) continue;
    int ax = floorf(fminf(x0, fminf(x1, x2)) - .5f), bx = ceilf(fmaxf(x0, fmaxf(x1, x2)) + .5f), ay = floorf(fminf(y0, fminf(y1, y2)) - .5f), by = ceilf(fmaxf(y0, fmaxf(y1, y2)) + .5f); ax = ax < 0 ? 0 : ax; ay = ay < 0 ? 0 : ay; bx = bx > n - 1 ? n - 1 : bx; by = by > n - 1 ? n - 1 : by;
    for (int j = ay; j <= by; j++) for (int i = ax; i <= bx; i++) { f px = i + .5f, py = j + .5f, b = ((px - x0) * (y2 - y0) - (x2 - x0) * (py - y0)) / A, c = ((x1 - x0) * (py - y0) - (px - x0) * (y1 - y0)) / A, a = 1 - b - c; if (a < -1e-4f || b < -1e-4f || c < -1e-4f) continue; int o = j * n + i; const int *v = T + t * 3; f p[3], m[3], w[6];
      for (int k = 0; k < 3; k++) { p[k] = a * P[v[0] * 3 + k] + b * P[v[1] * 3 + k] + c * P[v[2] * 3 + k]; m[k] = a * N[v[0] * 3 + k] + b * N[v[1] * 3 + k] + c * N[v[2] * 3 + k]; } f l = 1 / sqrtf(D3(m, m) + 1e-12f); for (int k = 0; k < 3; k++) m[k] *= l; for (int k = 0; k < 6; k++) w[k] = a * W[v[0] * 6 + k] + b * W[v[1] * 6 + k] + c * W[v[2] * 6 + k];
      couvre[o] = 1; memcpy(pos + o * 3, p, 12); memcpy(nor + o * 3, m, 12);
      f h = 0, pli = 0, art = 0, vei = 0, pau = 0, ong1 = 0, ongv = 0, cre = 0, tache = 0;
      // repère de la main
      f q[3] = {p[0] - OM[0], p[1] - OM[1], p[2] - OM[2]}, X = q[0] * RM[0] + q[1] * RM[3] + q[2] * RM[6], Y = q[0] * RM[1] + q[1] * RM[4] + q[2] * RM[7], Z = q[0] * RM[2] + q[1] * RM[5] + q[2] * RM[8], dz = m[0] * RM[2] + m[1] * RM[5] + m[2] * RM[8];
      int d = 0; f wf = 0; for (int k = 1; k < 6; k++) if (w[k] > wf) { wf = w[k]; d = k; }
      f dosm = ss(-.15f, .35f, dz), paume = 1 - ss(-.6f, .4f, dz), loin = 1 - ss(.25f, .8f, wf), lx = X, ly = Y, lz = Z, dd = dz;
      if (d && wf > .02f) { cf k = K + (d - 1) * 12, r = R + (d - 1) * 27; f best = 1e9, s = 0, S = 0; int g = 0; f acc = 0, sj[3] = {0};
        for (int e = 0; e < 3; e++) { f dx[3], D[3]; for (int c1 = 0; c1 < 3; c1++) { dx[c1] = k[(e + 1) * 3 + c1] - k[e * 3 + c1]; D[c1] = p[c1] - k[e * 3 + c1]; } f L = sqrtf(D3(dx, dx)), tt = D3(D, dx) / (L * L), tc = cl(tt, e ? 0 : -3, e == 2 ? 3 : 1), e3[3] = {D[0] - tc * dx[0], D[1] - tc * dx[1], D[2] - tc * dx[2]}, di = D3(e3, e3); if (di < best) { best = di; g = e; S = acc + tc * L; } acc += L; if (e < 2) sj[e] = acc; sj[2] = acc; } (void)s;
        cf rr = r + g * 9; f D[3] = {p[0] - k[g * 3], p[1] - k[g * 3 + 1], p[2] - k[g * 3 + 2]}, fx = D[0] * rr[0] + D[1] * rr[3] + D[2] * rr[6], fz = D[0] * rr[2] + D[1] * rr[5] + D[2] * rr[8], nx = m[0] * rr[0] + m[1] * rr[3] + m[2] * rr[6], nz = m[0] * rr[2] + m[1] * rr[5] + m[2] * rr[8], phi = atan2f(nx, nz), on = ong[t * 9 + 2] > .5f ? 1 : 0;
        f fd = ss(-.2f, .35f, nz), fp = 1 - ss(-.45f, 0, nz), mf = ss(.3f, .75f, wf); lx = fx; ly = S; lz = fz; dd = nz;
        if (on) { f u0 = a * ong[t * 9] + b * ong[t * 9 + 3] + c * ong[t * 9 + 6], v0 = a * ong[t * 9 + 1] + b * ong[t * 9 + 4] + c * ong[t * 9 + 7]; ong1 = 1; ongv = v0; h += .012f * (vn(u0 * 26 + d * 9, v0 * 1.2f, 0, 5) - .5f) + .02f * vn(u0 * 5, v0 * 3, d, 6); pau = u0; }
        else {
          f war = (fb(fx * .35f, S * .35f, fz * .35f, 31, 2) - .37f) * 2.2f, fin = d == 1 ? 1.15f : 1;
          for (int e = 0; e < 2; e++) { f c0 = S - sj[e], am = e == 0 ? 1 : .72f, sp = (e == 0 ? 1.55f : 1.15f) * fin; int nl = e == 0 ? 4 : 3;
            for (int z = -nl; z <= nl; z++) { f ov = z == 0 ? 0 : (z > 0 ? 1 : -1) * 1.1f * phi * phi * -1, L = c0 + war * .8f - z * sp * (1 + .18f * (h1(z + 9, d, e, 3) - .5f)) - ov * (1 - fabsf(z) / (nl + 2.f)), wi = .20f + .10f * h1(z + 9, d, e, 4), at = exp(-(L * L) / (wi * wi)) * fd * ss(1.35f, .55f, fabsf(phi)) * (1 - .17f * abs(z)) * (.55f + .7f * vn(fx * .7f, z * 3.1f, d, 8)); h -= .19f * am * at * mf; pli += .55f * am * at * mf; }
            art += fd * exp(-(c0 * c0) / (e == 0 ? 42 : 24)) * am * mf;
            f cp = c0 + (e == 0 ? 1.2f : .4f); for (int z = 0; z < (e == 0 ? 2 : 1); z++) { f L = cp + war * .5f - z * 1.9f + .6f * cosf(phi) , at = exp(-(L * L) / .11f) * fp; h -= .28f * at * mf; pli += .75f * at * mf; } }
          { f L = S - 6.5f + war * .5f - (d == 1 ? -4 : 0), at = exp(-(L * L) / .12f) * fp * mf; h -= .26f * at; pli += .7f * at; }
          if (S > sj[1] + 5 && nz < .2f) { f cy = S - (sj[1] + (sj[2] - sj[1]) * .62f), r0 = sqrtf(fx * fx * 1.5f + cy * cy * .8f) + .9f * (fb(fx * .3f, S * .3f, d, 77, 2) - .37f) + (cy < 0 ? .25f * fabsf(cy) : 0); h += .022f * sinf(r0 * 6.2832f / .52f) * ss(.2f, -.3f, nz); }
        }
      }
      if (!ong1) {
        f gx = lx, gy = ly, gz = lz, F1, F2, w0 = fb(gx * .5f, gy * .5f, gz * .5f, 3, 2) * 1.2f; f fing = ss(.3f, .8f, wf);
        wo((gx + w0) / (1.15f - .15f * fing), (gy + w0) / (.86f - .16f * fing), gz / 1.0f, 11, &F1, &F2); f e1 = 1 - ss(0, .30f, F2 - F1); h -= .042f * e1 * (.5f + .5f * ss(-.3f, .3f, dd)); cre += .5f * e1;
        wo((gx + w0) / .52f, gy / .44f, gz / .5f, 19, &F1, &F2); e1 = 1 - ss(0, .32f, F2 - F1); h -= .017f * e1; cre += .22f * e1;
        f si = fabsf(vn(gx * .16f + 40, gy * .62f + w0 * .6f, gz * .16f, 41) - .5f) * 2, sj2 = fabsf(vn((gx + gy) * .42f, (gx - gy) * .13f, gz * .1f, 43) - .5f) * 2, sk = fabsf(vn((gx - gy) * .42f, (gx + gy) * .13f, gz * .1f, 47) - .5f) * 2; f si1 = powf(1 - si, 14), si2 = powf(1 - sj2, 16) + powf(1 - sk, 16); h -= .055f * si1 + .040f * si2 * loin; cre += .30f * si1 + .25f * si2 * loin;
        wo(gx / 1.5f, gy / 1.5f, gz / 1.5f, 91, &F1, &F2); h -= .03f * ss(.16f, .04f, F1); tache = ss(.13f, .03f, F1);
        if (loin > 0 && Y > -60) { int k0 = 0; for (int l1 = 0; l1 < nve; l1++) { f tt = 0, wv = (fb(X * .12f, Y * .12f, 0, 61, 2) - .37f) * 4, dv = ligne(veines + k0 * 2, nvein[l1], X + wv, Y + wv * .6f, &tt), wi = 2.1f - .5f * tt, gg = exp(-(dv * dv) / (wi * wi)) * dosm * loin * ss(0, .08f, tt) * (1 - ss(.86f, 1, tt)); h += .23f * gg; vei = fmaxf(vei, gg); k0 += nvein[l1]; }
          k0 = 0; for (int l1 = 0; l1 < npl; l1++) { f tt = 0, wv = (fb(X * .2f, Y * .2f, 0, 67, 2) - .37f) * 3, dv = ligne(plis + k0 * 2, nplis[l1], X + wv, Y + wv, &tt), at = exp(-(dv * dv) / .16f) * paume * loin * ss(0, .1f, tt) * (1 - ss(.8f, 1, tt)); h -= .32f * at; pli += .8f * at; k0 += nplis[l1]; }
          for (int z = 0; z < 3; z++) { f L = Y + 1.5f + z * 3.2f + (fb(X * .15f, z, 0, 71, 2) - .37f) * 5, at = exp(-(L * L) / .18f) * paume; h -= .2f * at; pli += .5f * at; } }
        // têtes des os (poing) : peau un peu plus plissée
      }
      H[o] = h; f *c8 = C + o * 8; c8[0] = pli; c8[1] = art; c8[2] = vei; c8[3] = ong1; c8[4] = ongv; c8[5] = cre; c8[6] = paume * (wf > .3f ? ss(.4f, -.6f, dd) : 1); c8[7] = ong1 ? pau : tache;
    } }
}
