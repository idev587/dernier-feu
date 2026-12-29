// Sculpture des rochers : une « matière » définie partout dans l'espace (négatif = dans la pierre).
// Blocs taillés par des plans, fondus ensemble, puis strates, éclats, fissures, grain et mousse épaisse.
#include <math.h>
#include <stdlib.h>
#include <omp.h>
typedef float f;
typedef struct { f x, y, z; } v;
static inline v V(f x, f y, f z) { v r = {x, y, z}; return r; }
static inline v add(v a, v b) { return V(a.x + b.x, a.y + b.y, a.z + b.z); }
static inline v mul(v a, f k) { return V(a.x * k, a.y * k, a.z * k); }
static inline f dot(v a, v b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline v un(v a) { return mul(a, 1.f / sqrtf(dot(a, a) + 1e-20f)); }
static inline f cl(f x, f a, f b) { return x < a ? a : x > b ? b : x; }
static inline f ss(f a, f b, f x) { f t = cl((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }
static inline f smin(f a, f b, f k) { if (k <= 0) return fminf(a, b); f h = fmaxf(k - fabsf(a - b), 0) / k; return fminf(a, b) - h * h * k * .25f; }
static inline f smax(f a, f b, f k) { return -smin(-a, -b, k); }
static inline unsigned hh(int x, int y, int z) { unsigned h = (unsigned)x * 374761393u + (unsigned)y * 668265263u + (unsigned)z * 2147483647u; h = (h ^ (h >> 13)) * 1274126177u; return h ^ (h >> 16); }
static inline f al(int x, int y, int z) { return (hh(x, y, z) & 0xffffff) / 16777215.f; }
static inline f gr(unsigned h, f x, f y, f z) { switch (h & 15) { case 0: return x + y; case 1: return -x + y; case 2: return x - y; case 3: return -x - y; case 4: return x + z; case 5: return -x + z; case 6: return x - z; case 7: return -x - z; case 8: return y + z; case 9: return -y + z; case 10: return y - z; case 11: return -y - z; case 12: return x + y; case 13: return -x + y; case 14: return -y + z; default: return -y - z; } }
static f br(v p) {                                 // bruit doux, -1..1
  f fx = floorf(p.x), fy = floorf(p.y), fz = floorf(p.z); int i = fx, j = fy, k = fz; f x = p.x - fx, y = p.y - fy, z = p.z - fz, a = x * x * x * (x * (x * 6 - 15) + 10), b = y * y * y * (y * (y * 6 - 15) + 10), c = z * z * z * (z * (z * 6 - 15) + 10);
#define G(I, J, K) gr(hh(i + I, j + J, k + K), x - I, y - J, z - K)
#define L(A, B, T) ((A) + ((B) - (A)) * (T))
  return L(L(L(G(0, 0, 0), G(1, 0, 0), a), L(G(0, 1, 0), G(1, 1, 0), a), b), L(L(G(0, 0, 1), G(1, 0, 1), a), L(G(0, 1, 1), G(1, 1, 1), a), b), c);
}
static f fbm(v p, int o) { f s = 0, a = .5f; for (int i = 0; i < o; i++) { s += a * br(p); p = V(p.y * 2.03f + 7.1f, p.z * 2.03f - 3.7f, p.x * 2.03f + 1.3f); a *= .5f; } return s; }
static f crete(v p, int o) { f s = 0, a = .5f; for (int i = 0; i < o; i++) { f n = 1 - fabsf(br(p)) * 1.6f; s += a * n * n; p = V(p.y * 2.07f + 4.1f, p.z * 2.07f - 8.7f, p.x * 2.07f + 5.3f); a *= .5f; } return s; }
// éclats : creux arrondis en écailles, comme de la pierre frappée
static f eclat(v p) { int i = floorf(p.x), j = floorf(p.y), k = floorf(p.z); f m1 = 9, m2 = 9; for (int a = -1; a < 2; a++) for (int b = -1; b < 2; b++) for (int c = -1; c < 2; c++) { v q = V(i + a + al(i + a, j + b, k + c) - p.x, j + b + al(i + a + 57, j + b, k + c) - p.y, k + c + al(i + a, j + b + 91, k + c) - p.z); f d = dot(q, q); if (d < m1) { m2 = m1; m1 = d; } else if (d < m2) m2 = d; } return sqrtf(m2) - sqrtf(m1); }

typedef struct {
  int nb; const int *deb; const f *plans; const f *kb;     // blocs : plans (n, h), arrondi des arêtes
  f union_; int nc; const f *creux; f kc;                   // creux : ellipsoïdes retirés (centre, rayons)
  int nf; const f *fissures;                                // fissures : n, h, largeur, profondeur
  f tord, ftord, bosse, fbosse, strate, estrate, incl, eclats, feclats, ride, fride, grain, fgrain;
  f mousse, epais, hmousse, monte, graine;
} R;

static f base(const R *r, v p, int fin) {
  v g = V(p.x + r->graine * 3.17f, p.y + r->graine * 1.7f, p.z - r->graine * 2.3f), q = p;
  if (r->tord > 0) { v w = mul(g, r->ftord); q = add(p, mul(V(fbm(w, 3), fbm(V(w.y + 19, w.z, w.x), 3), fbm(V(w.z, w.x - 33, w.y), 3)), r->tord)); }
  f usure = .35f + 1.3f * ss(-.35f, .45f, br(mul(g, 1.6f)));                 // arêtes parfois vives, parfois usées
  f d = 1e9f;
  for (int b = 0; b < r->nb; b++) { f m = -1e9f, k = r->kb[b] * usure; for (int i = r->deb[b]; i < r->deb[b + 1]; i++) { const f *a = r->plans + i * 4; f h = a[0] * q.x + a[1] * q.y + a[2] * q.z - a[3]; m = smax(m, h, k); } d = b ? smin(d, m, r->union_) : m; }
  for (int i = 0; i < r->nc; i++) { const f *a = r->creux + i * 6; v e = V((q.x - a[0]) / a[3], (q.y - a[1]) / a[4], (q.z - a[2]) / a[5]); f l = sqrtf(dot(e, e)); d = smax(d, -(l - 1) * fminf(a[3], fminf(a[4], a[5])), r->kc); }
  if (d > .6f) return d;
  if (r->bosse > 0) d += r->bosse * fbm(mul(g, r->fbosse), 4);
  if (r->strate > 0) { f s = (q.y + r->incl * q.x + .06f * fbm(mul(g, 1.3f), 3)) / r->estrate; for (int o = 0; o < 2; o++) { f i = floorf(s), t = s - i, a = al((int)i, 7 + o, 3), b = al((int)i + 1, 7 + o, 3), e = ss(.80f, 1.f, t), bord = fminf(t, 1 - t), am = r->strate * (o ? .38f : 1.f), var = .5f + .8f * br(V(g.x * 2 + i * 9, i * 3.3f, g.z * 2)); d += am * (.75f * (a + (b - a) * e - .5f) * var + .55f * expf(-bord * bord / .0035f) * (.4f + .6f * al((int)(i + (t > .5f)), 5, 9))); s = s * 3.37f + 11.3f; } }
  if (r->eclats > 0) { f e = eclat(add(mul(g, r->feclats), V(.4f * br(mul(g, 4)), 0, 0))); d -= r->eclats * (ss(0, .55f, e) - .6f) * (.5f + .7f * br(mul(g, 1.1f))); }
  for (int i = 0; i < r->nf; i++) { const f *a = r->fissures + i * 6; f o = a[0] * p.x + a[1] * p.y + a[2] * p.z - a[3] + .15f * fbm(mul(g, 1.25f), 3) + .012f * br(mul(g, 9)) + .005f * br(mul(g, 31)); f pr = ss(-.22f, .18f, br(add(mul(g, .85f), V(i * 7.3f, 0, 0)))), l = a[4] * (.4f + 1.1f * ss(-.4f, .5f, br(mul(g, 3.1f)))); d += a[5] * pr * expf(-o * o / (l * l)) + a[5] * .42f * ss(-.012f, .012f, o) * pr; }
  if (fin) { if (r->ride > 0) d -= r->ride * (crete(mul(g, r->fride), 4) - .45f); d += r->grain * (fbm(mul(g, r->fgrain), 4) + .5f * br(mul(g, r->fgrain * 9)) ); }
  return d;
}
// mousse épaisse sur le dessus : où elle pousse (0..1)
static f pousse(const R *r, v p, f c) {
  if (r->mousse <= -1) return 0; f e = .035f, ny = (base(r, V(p.x, p.y + e, p.z), 0) - c) / e, nx = (base(r, V(p.x + e, p.y, p.z), 0) - c) / e, nz = (base(r, V(p.x, p.y, p.z + e), 0) - c) / e; f l = sqrtf(nx * nx + ny * ny + nz * nz) + 1e-6f; ny /= l; nx /= l; nz /= l;
  v g = V(p.x + r->graine * 5.1f, p.y, p.z + r->graine); f n = fbm(mul(g, 2.1f), 5) + .30f * fbm(mul(g, 8.f), 3); f bas = 1 - ss(0, r->hmousse, p.y); return ss(0, .30f, r->mousse + (ny - .55f) * .95f + n * .85f + bas * r->monte + (nx * -.35f + nz * -.2f) * .25f - .55f);
}
static f avec(const R *r, v p, f c, f k, f *m) {
  f d = base(r, p, 1); if (k <= .001f) { if (m) *m = 0; return d; } v g = V(p.x + r->graine * 5.1f, p.y, p.z + r->graine); f touffe = .30f + .70f * (1 - ss(0, .7f, 1 - eclat(mul(g, 21))));
  f dm = c - r->epais * k * (.55f + .45f * touffe + .5f * br(mul(g, 7))) + .012f * (1 - k); f s = smin(d, dm, .010f); if (m) *m = ss(-.004f, .006f, d - dm) * ss(.02f, .2f, k); return s;
}
static f champ(const R *r, v p, f *m) { f c = base(r, p, 0); if (m) *m = 0; if (c > .25f || c < -.25f) return c; return avec(r, p, c, pousse(r, p, c), m); }
void grille(const R *r, int nx, int ny, int nz, const f *o, f pas, f *s) {
#pragma omp parallel for schedule(dynamic, 1)
  for (int i = 0; i < nx; i++) for (int j = 0; j < ny; j++) for (int k = 0; k < nz; k++) s[(i * ny + j) * nz + k] = champ(r, V(o[0] + i * pas, o[1] + j * pas, o[2] + k * pas), 0);
}
static v pente(const R *r, v p, f e) { f a = champ(r, V(p.x + e, p.y - e, p.z - e), 0), b = champ(r, V(p.x - e, p.y - e, p.z + e), 0), c = champ(r, V(p.x - e, p.y + e, p.z - e), 0), d = champ(r, V(p.x + e, p.y + e, p.z + e), 0); return un(V(a - b - c + d, -a - b + c + d, -a + b - c + d)); }
void normales(const R *r, int n, const f *P, f *N, f e) {
#pragma omp parallel for schedule(dynamic, 256)
  for (int i = 0; i < n; i++) { v a = pente(r, V(P[i * 3], P[i * 3 + 1], P[i * 3 + 2]), e); N[i * 3] = a.x; N[i * 3 + 1] = a.y; N[i * 3 + 2] = a.z; }
}
// Reporte la sculpture fine sur le modèle léger. Q, N, T : par sommet ; UV en pixels ; sorties relief (3), masques (4 : ombre, arêtes, mousse, plein)
void cuit(const R *r, int taille, int nt, const int *F, const f *Q, const f *N, const f *T, const f *UV, f ecart, f *rel, f *mas, f *dm2, f *demi) {
#pragma omp parallel for schedule(dynamic, 8)
  for (int t = 0; t < nt; t++) { const int *q = F + t * 3; const f *a = UV + q[0] * 2, *b = UV + q[1] * 2, *c = UV + q[2] * 2; f A = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1]); if (fabsf(A) < 1e-9f) continue;
    int x0 = cl(floorf(fminf(a[0], fminf(b[0], c[0])) - 1), 0, taille - 1), x1 = cl(ceilf(fmaxf(a[0], fmaxf(b[0], c[0])) + 1), 0, taille - 1), y0 = cl(floorf(fminf(a[1], fminf(b[1], c[1])) - 1), 0, taille - 1), y1 = cl(ceilf(fmaxf(a[1], fmaxf(b[1], c[1])) + 1), 0, taille - 1);
    for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) { f px = x + .5f, py = y + .5f, w1 = ((px - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (py - a[1])) / A, w2 = ((b[0] - a[0]) * (py - a[1]) - (px - a[0]) * (b[1] - a[1])) / A, w0 = 1 - w1 - w2; int o = y * taille + x; if (w0 < 0 || w1 < 0 || w2 < 0) continue; if (mas[o * 4 + 3] > 0) continue;
      f w[3] = {w0, w1, w2}; v p = V(0, 0, 0), n = p, u = p; for (int k = 0; k < 3; k++) { p = add(p, mul(V(Q[q[k] * 3], Q[q[k] * 3 + 1], Q[q[k] * 3 + 2]), w[k])); n = add(n, mul(V(N[q[k] * 3], N[q[k] * 3 + 1], N[q[k] * 3 + 2]), w[k])); u = add(u, mul(V(T[q[k] * 4], T[q[k] * 4 + 1], T[q[k] * 4 + 2]), w[k])); }
      f sg = T[q[0] * 4 + 3]; n = un(n); u = un(u); v h = mul(V(n.y * u.z - n.z * u.y, n.z * u.x - n.x * u.z, n.x * u.y - n.y * u.x), sg);
      f k0 = pousse(r, p, base(r, p, 0)), s = ecart, d = 0, m = 0; for (int i = 0; i < 24; i++) { v e = add(p, mul(n, s)); d = k0 > .001f ? avec(r, e, base(r, e, 0), k0, 0) : base(r, e, 1); if (d < .0004f) break; s -= fmaxf(d * .75f, .0005f); if (s < -ecart * 1.6f) { s = 0; break; } }
      v P = add(p, mul(n, s)); f k1 = k0; if (k0 > .001f) { champ(r, P, &m); } v g; { f e = .0016f, w4[4]; v q4[4] = {V(P.x + e, P.y - e, P.z - e), V(P.x - e, P.y - e, P.z + e), V(P.x - e, P.y + e, P.z - e), V(P.x + e, P.y + e, P.z + e)}; for (int i = 0; i < 4; i++) w4[i] = k0 > .001f ? champ(r, q4[i], 0) : base(r, q4[i], 1); g = un(V(w4[0] - w4[1] - w4[2] + w4[3], -w4[0] - w4[1] + w4[2] + w4[3], -w4[0] + w4[1] - w4[2] + w4[3])); }
      // repère de la carte : on résout M x = g
      f D = u.x * (h.y * n.z - h.z * n.y) - h.x * (u.y * n.z - u.z * n.y) + n.x * (u.y * h.z - u.z * h.y); f X = (g.x * (h.y * n.z - h.z * n.y) - h.x * (g.y * n.z - g.z * n.y) + n.x * (g.y * h.z - g.z * h.y)) / D, Y = (u.x * (g.y * n.z - g.z * n.y) - g.x * (u.y * n.z - u.z * n.y) + n.x * (u.y * g.z - u.z * g.y)) / D, Z = (u.x * (h.y * g.z - h.z * g.y) - h.x * (u.y * g.z - u.z * g.y) + g.x * (u.y * h.z - u.z * h.y)) / D; v e = un(V(X, Y, fmaxf(Z, .05f)));
      rel[o * 3] = e.x; rel[o * 3 + 1] = e.y; rel[o * 3 + 2] = e.z; mas[o * 4 + 2] = m; mas[o * 4 + 3] = 1; if ((x & 1) || (y & 1)) continue;
      v g2; { f h2 = .012f, a1 = base(r, V(P.x + h2, P.y - h2, P.z - h2), 0), b1 = base(r, V(P.x - h2, P.y - h2, P.z + h2), 0), c1 = base(r, V(P.x - h2, P.y + h2, P.z - h2), 0), d1 = base(r, V(P.x + h2, P.y + h2, P.z + h2), 0); g2 = un(V(a1 - b1 - c1 + d1, -a1 - b1 + c1 + d1, -a1 + b1 - c1 + d1)); }
      // ombre douce des creux
      f oc = 0; int ns = 18; for (int i = 0; i < ns; i++) { f z = (i + .5f) / ns, ph = i * 2.39996f + (hh(x, y, 1) & 255) * .0245f, ra = sqrtf(1 - z * z); v k = un(V(cosf(ph) * ra, sinf(ph) * ra, z)); v ax = fabsf(g2.y) < .9f ? V(0, 1, 0) : V(1, 0, 0), bx = un(V(ax.y * g2.z - ax.z * g2.y, ax.z * g2.x - ax.x * g2.z, ax.x * g2.y - ax.y * g2.x)), by = V(g2.y * bx.z - g2.z * bx.y, g2.z * bx.x - g2.x * bx.z, g2.x * bx.y - g2.y * bx.x); v di = add(add(mul(bx, k.x), mul(by, k.y)), mul(g2, k.z)); f v1 = 1; for (f l = .02f; l < .7f; l *= 2.4f) { v c1 = add(P, mul(di, l)); f dd = base(r, c1, 0); if (c1.y < 0) dd = fminf(dd, c1.y * .8f + .02f); v1 = fminf(v1, cl(.5f + dd / (l * .9f), 0, 1)); } oc += v1; }
      // arêtes : la pierre s'éloigne plus vite que prévu autour du point
      f ar = 0; { v ax = fabsf(g2.y) < .9f ? V(0, 1, 0) : V(1, 0, 0), bx = un(V(ax.y * g2.z - ax.z * g2.y, ax.z * g2.x - ax.x * g2.z, ax.x * g2.y - ax.y * g2.x)), by = V(g2.y * bx.z - g2.z * bx.y, g2.z * bx.x - g2.x * bx.z, g2.x * bx.y - g2.y * bx.x); for (int i = 0; i < 2; i++) { f l = i ? .045f : .014f, so = 0; so += base(r, add(P, mul(bx, l)), 1) + base(r, add(P, mul(bx, -l)), 1) + base(r, add(P, mul(by, l)), 1) + base(r, add(P, mul(by, -l)), 1) - 4 * base(r, P, 1); ar += cl(so / (l * 2.2f), -1, 1); } }
      demi[(y / 2) * (taille / 2) + x / 2] = 1; dm2[((y / 2) * (taille / 2) + x / 2) * 2] = oc / ns; dm2[((y / 2) * (taille / 2) + x / 2) * 2 + 1] = .5f + .25f * ar; } }
}
