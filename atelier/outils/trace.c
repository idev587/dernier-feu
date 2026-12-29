// Dessine des triangles vus de face (sans perspective) avec profondeur : couleur, normale, opacité.
// Les feuilles sont découpées ici, au pixel près, à partir de leurs coordonnées (u en travers, v en longueur).
#include <math.h>
#include <string.h>
typedef float f;
static inline f cl(f x, f a, f b) { return x < a ? a : x > b ? b : x; }
static inline f ss(f a, f b, f x) { f t = cl((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }
static inline f dent(f x) { x -= floorf(x); return x < .75f ? x / .75f : (1 - x) / .25f; }

// Renvoie 1 si le point est dans la feuille ; nerv = nervures (0..1), rel = pente gauche-droite pour le relief
static int feuille(int genre, f u, f v, f *nerv, f *rel) {
  f x = u - .5f, a = fabsf(x), n = 0, r = 0; int in = 0;
  if (genre == 1) {                               // bouleau : ovale pointu, dentelé
    f w = .40f * powf(sinf(3.14159f * powf(cl(v, 0, 1), .62f)), .85f) * (1 - .25f * v); w *= 1 + .10f * (dent(v * 13) - .5f); in = v > 0 && v < 1 && a < w;
    f k = (v - a * 1.1f) * 8.5f, d = fabsf(k - floorf(k + .5f)) / 8.5f; n = fmaxf(1 - ss(.004f, .022f, a), (1 - ss(.003f, .014f, d)) * .75f * ss(.02f, .08f, a)); r = (k - floorf(k)) - .5f;
  } else if (genre == 2) {                        // chêne : lobes ronds
    f t = cl(v, 0, 1), w = .36f * powf(sinf(3.14159f * powf(t, 1.25f)), .7f); w *= .74f + .36f * powf(.5f + .5f * cosf((t * 5.2f - .15f) * 6.2832f), .7f); in = v > .0f && v < 1 && a < fmaxf(w, v < .10f ? .012f : 0);
    f k = (v - a * .75f) * 5.2f - .15f, d = fabsf(k - floorf(k + .5f)) / 5.2f; n = fmaxf(1 - ss(.005f, .022f, a), (1 - ss(.004f, .016f, d)) * .8f * ss(.02f, .06f, a)); r = (k - floorf(k)) - .5f;
  } else if (genre == 4) {                        // saule : longue et fine
    f t = cl(v, 0, 1), w = .46f * powf(sinf(3.14159f * powf(t, .75f)), .9f); in = v > 0 && v < 1 && a < w; n = 1 - ss(.03f, .10f, a); r = u - .5f;
  } else if (genre == 5) {                        // pétale : rond, une petite encoche au bout
    f t = cl(v, 0, 1), w = .50f * powf(sinf(3.14159f * powf(t, 1.7f)), .62f); f bout = 1 - .10f * (1 - ss(0, .14f, a)); in = v > .02f && v < bout && a < w; f d = fabsf(sinf(atan2f(x, v + .15f) * 16)); n = -.55f * ss(.0f, .9f, v) + (1 - d) * .10f - .1f; r = 0;
  } else {                                        // érable : cinq pointes dentées
    static const f A[5] = {0, .92f, -.92f, 1.95f, -1.95f}, L[5] = {.74f, .60f, .60f, .34f, .34f}, W[5] = {.17f, .15f, .15f, .10f, .10f}; f cy = .27f, dx = x, dy = v - cy; f bn = 9;
    for (int i = 0; i < 5; i++) { f s = sinf(A[i]), c = cosf(A[i]), l = dx * s + dy * c, q = fabsf(dx * c - dy * s), t = l / L[i]; f nd = 9; if (t > 0 && t < 1) { f w = W[i] * powf(sinf(3.14159f * powf(1 - t, .75f) * .96f), .8f) * (1 + .42f * (dent(t * 3.1f + .15f) - .35f)); if (t < .35f) w = fmaxf(w, W[i] * (1.05f - t)); if (q < w) in = 1; nd = q; f k = (l - q * .8f) * 11, d = fabsf(k - floorf(k + .5f)) / 11; if (q < w) n = fmaxf(n, (1 - ss(.002f, .011f, d)) * .55f); } if (nd < bn) bn = nd; }
    n = fmaxf(n, 1 - ss(.004f, .014f, bn)); if (v > 0 && v < cy && a < .009f) { in = 1; n = 1; } if (dx * dx + dy * dy < .010f) in = 1; r = 0;
  }
  *nerv = n; *rel = r; return in;
}

// P (n,3) en pixels, N (n,3), C (n,3) ; U (n,2) ; G genre par triangle (0 = plein) ; T (t,3). Sorties : z, coul (3), nor (3), a
void trace(int larg, int haut, int nt, const int *T, const f *P, const f *N, const f *C, const f *U, const unsigned char *G, f *z, f *coul, f *nor, f *al) {
  for (int t = 0; t < nt; t++) { const f *a = P + T[t * 3] * 3, *b = P + T[t * 3 + 1] * 3, *c = P + T[t * 3 + 2] * 3; f A = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1]); if (fabsf(A) < 1e-7f) continue;
    int x0 = (int)floorf(fminf(a[0], fminf(b[0], c[0])) - .5f), x1 = (int)ceilf(fmaxf(a[0], fmaxf(b[0], c[0]))), y0 = (int)floorf(fminf(a[1], fminf(b[1], c[1])) - .5f), y1 = (int)ceilf(fmaxf(a[1], fmaxf(b[1], c[1])));
    if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 > larg - 1) x1 = larg - 1; if (y1 > haut - 1) y1 = haut - 1;
    for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) { f px = x + .5f, py = y + .5f, v = ((px - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (py - a[1])) / A, w = ((b[0] - a[0]) * (py - a[1]) - (px - a[0]) * (b[1] - a[1])) / A, u = 1 - v - w; if (u < 0 || v < 0 || w < 0) continue;
      int o = y * larg + x; f d = u * a[2] + v * b[2] + w * c[2]; if (d <= z[o]) continue; int i0 = T[t * 3], i1 = T[t * 3 + 1], i2 = T[t * 3 + 2]; f ne = 0, re = 0;
      if (G[t]) { f uu = u * U[i0 * 2] + v * U[i1 * 2] + w * U[i2 * 2], vv = u * U[i0 * 2 + 1] + v * U[i1 * 2 + 1] + w * U[i2 * 2 + 1]; if (!feuille(G[t], uu, vv, &ne, &re)) continue; }
      z[o] = d; al[o] = 1; f nn[3], s = 0; for (int k = 0; k < 3; k++) { nn[k] = u * N[i0 * 3 + k] + v * N[i1 * 3 + k] + w * N[i2 * 3 + k]; f cc = u * C[i0 * 3 + k] + v * C[i1 * 3 + k] + w * C[i2 * 3 + k]; coul[o * 3 + k] = cc * (1 + ne * .38f) ; }
      if (nn[2] < 0) { nn[0] = -nn[0]; nn[1] = -nn[1]; nn[2] = -nn[2]; } nn[1] += re * .35f; for (int k = 0; k < 3; k++) s += nn[k] * nn[k]; s = 1 / sqrtf(s + 1e-9f); for (int k = 0; k < 3; k++) nor[o * 3 + k] = nn[k] * s; } }
}
