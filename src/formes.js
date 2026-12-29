// Fabrique de modèles. Chaque morceau a une matière, une teinte, et peut suivre un os. La forme dépend de la matière :
// une bûche est ronde, une pierre est un caillou, un coussin est moelleux, une planche garde ses arêtes.
import * as THREE from 'three';
import { hex, bruit, TAU } from './util.js';
import { COUCHE } from './textures.js';

const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(), P = new THREE.Vector3(), S = new THREE.Vector3(1, 1, 1), V = new THREE.Vector3(), N3 = new THREE.Matrix3();

// boîte aux arêtes adoucies : liste de triangles [position, normale]
const memoB = new Map();
export function biseau(x, y, z, b) {
  const cle = [x, y, z, b].map(v => v.toFixed(3)).join(); if (memoB.has(cle)) return memoB.get(cle);
  const X = x / 2, Y = y / 2, Z = z / 2, p = [], n = [];
  const v = (sx, sy, sz, k) => k === 0 ? [sx * X, sy * (Y - b), sz * (Z - b)] : k === 1 ? [sx * (X - b), sy * Y, sz * (Z - b)] : [sx * (X - b), sy * (Y - b), sz * Z];
  const q = (a, B, c, d) => {
    const u = [B[0] - a[0], B[1] - a[1], B[2] - a[2]], w = [c[0] - a[0], c[1] - a[1], c[2] - a[2]], m = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]], o = [0, 1, 2].map(i => a[i] + B[i] + c[i] + (d ? d[i] : 0)), ok = m[0] * o[0] + m[1] * o[1] + m[2] * o[2] > 0, l = Math.hypot(...m) || 1, s = ok ? 1 : -1, no = m.map(t => t / l * s), f = ok ? [a, B, c] : [a, c, B];
    for (const t of f) { p.push(...t); n.push(...no); } if (d) for (const t of ok ? [a, c, d] : [a, d, c]) { p.push(...t); n.push(...no); }
  };
  for (const s of [-1, 1]) { q(v(s, -1, -1, 0), v(s, 1, -1, 0), v(s, 1, 1, 0), v(s, -1, 1, 0)); q(v(-1, s, -1, 1), v(1, s, -1, 1), v(1, s, 1, 1), v(-1, s, 1, 1)); q(v(-1, -1, s, 2), v(1, -1, s, 2), v(1, 1, s, 2), v(-1, 1, s, 2)); }
  if (b > 0) for (const a of [-1, 1]) for (const c of [-1, 1]) { q(v(a, c, -1, 0), v(a, c, 1, 0), v(a, c, 1, 1), v(a, c, -1, 1)); q(v(a, -1, c, 0), v(a, 1, c, 0), v(a, 1, c, 2), v(a, -1, c, 2)); q(v(-1, a, c, 1), v(1, a, c, 1), v(1, a, c, 2), v(-1, a, c, 2)); for (const d of [-1, 1]) q(v(a, c, d, 0), v(a, c, d, 1), v(a, c, d, 2)); }
  const r = { p, n }; memoB.set(cle, r); return r;
}

// --- formes rondes ---
const uvFace = (p, u, e, du = 0, dv = 0) => { for (let i = 0; i < p.length; i += 9) { const ax = p[i + 3] - p[i], ay = p[i + 4] - p[i + 1], az = p[i + 5] - p[i + 2], bx = p[i + 6] - p[i], by = p[i + 7] - p[i + 1], bz = p[i + 8] - p[i + 2], nx = Math.abs(ay * bz - az * by), ny = Math.abs(az * bx - ax * bz), nz = Math.abs(ax * by - ay * bx), k = ny > nx && ny > nz ? 1 : nx > nz ? 0 : 2; for (let q = 0; q < 9; q += 3) { const x = p[i + q], y = p[i + q + 1], z = p[i + q + 2]; u.push((k === 0 ? z : x) * e + du, (k === 1 ? z : y) * e + dv); } } return u; };
const memoI = new Map(); // boule faite de triangles égaux
function ico(d) { if (memoI.has(d)) return memoI.get(d); const g = new THREE.IcosahedronGeometry(1, d).attributes.position.array, V = new Map(), v = [], ix = []; for (let i = 0; i < g.length; i += 3) { const k = [g[i], g[i + 1], g[i + 2]].map(q => Math.round(q * 1e4)).join(); if (!V.has(k)) { V.set(k, v.length); const l = Math.hypot(g[i], g[i + 1], g[i + 2]); v.push([g[i] / l, g[i + 1] / l, g[i + 2] / l]); } ix.push(V.get(k)); } const r = { v, ix }; memoI.set(d, r); return r; }
const b3 = (x, y, z) => (bruit(x + 31.7, y + 11.3) + bruit(y + 7.1, z + 23.9) + bruit(z + 3.3, x + 17.7)) / 3 * 2 - 1;
// caillou : boule déformée; o.d finesse, o.g graine, o.f force, o.car plus ou moins carré, o.plat dessous aplati
export function caillou(x, y, z, o = {}) {
  const { v, ix } = ico(o.d ?? 2), g = (o.g ?? 0) * 7.31, f = o.f ?? .2, c = o.car ?? 3.2, P = v.map(([a, b, d]) => { const k = Math.pow(Math.abs(a) ** c + Math.abs(b) ** c + Math.abs(d) ** c, -1 / c), n = b3(a * 1.3 + g, b * 1.3 + g, d * 1.3 + g) * 1.5, r2 = 1 - Math.abs(b3(a * 2.6 + g + 5, b * 2.6 + g, d * 2.6 + g)) * 2.4, m = b3(a * 6 + g, b * 6, d * 6 + g), q = k * (1 + f * (n * .8 + r2 * .34 + m * .22)); let Y = b * q * y / 2; if (o.plat && Y < -y * o.plat) Y = -y * o.plat; return [a * q * x / 2, Y, d * q * z / 2]; });
  const N = P.map(() => [0, 0, 0]), p = [], n = []; for (let i = 0; i < ix.length; i += 3) { const [a, b, d] = [P[ix[i]], P[ix[i + 1]], P[ix[i + 2]]], u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], w = [d[0] - a[0], d[1] - a[1], d[2] - a[2]], m = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]; for (let q = 0; q < 3; q++) for (let e = 0; e < 3; e++) N[ix[i + q]][e] += m[e]; }
  for (const m of N) { const l = Math.hypot(...m) || 1; m[0] /= l; m[1] /= l; m[2] /= l; } for (const i of ix) { p.push(...P[i]); n.push(...N[i]); } return { p, n, u: uvFace(p, [], o.ech ?? .5, o.du, o.dv) };
}
// coussin : boîte toute ronde
export function coussin(x, y, z, o = {}) {
  const k = o.d ?? 3, e = o.car ?? 5, p = [], n = [], pt = (a, b, c) => { const l = Math.pow(Math.abs(a) ** e + Math.abs(b) ** e + Math.abs(c) ** e, 1 / e); a /= l; b /= l; c /= l; const m = [Math.sign(a) * Math.abs(a) ** (e - 1) / x, Math.sign(b) * Math.abs(b) ** (e - 1) / y, Math.sign(c) * Math.abs(c) ** (e - 1) / z], h = Math.hypot(...m) || 1; return [[a * x / 2, b * y / 2, c * z / 2], [m[0] / h, m[1] / h, m[2] / h]]; };
  for (let f = 0; f < 6; f++) for (let i = 0; i < k; i++) for (let j = 0; j < k; j++) { const s = f % 2 ? 1 : -1, c = (a, b) => { const u = Math.tan((a / k * 2 - 1) * .7) / Math.tan(.7), w = Math.tan((b / k * 2 - 1) * .7) / Math.tan(.7); return f < 2 ? pt(s, u, w * s) : f < 4 ? pt(u * s, s, w) : pt(u, w * s, s); }, Q = [c(i, j), c(i + 1, j), c(i + 1, j + 1), c(i, j + 1)]; for (const t of [0, 1, 2, 0, 2, 3]) { p.push(...Q[t][0]); n.push(...Q[t][1]); } }
  for (let i = 0; i < p.length; i += 9) { const a = p.slice(i, i + 9), u = [a[3] - a[0], a[4] - a[1], a[5] - a[2]], w = [a[6] - a[0], a[7] - a[1], a[8] - a[2]], m = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]; if (m[0] * n[i] + m[1] * n[i + 1] + m[2] * n[i + 2] < 0) for (let q = 0; q < 3; q++) { let t = p[i + 3 + q]; p[i + 3 + q] = p[i + 6 + q]; p[i + 6 + q] = t; t = n[i + 3 + q]; n[i + 3 + q] = n[i + 6 + q]; n[i + 6 + q] = t; } }
  return { p, n, u: uvFace(p, [], o.ech ?? .5, o.du, o.dv) };
}
// tige : rondin, manche ou barre, dans le sens le plus long. Renvoie le tour et les deux bouts.
export function tige(x, y, z, o = {}) {
  const D = [x, y, z], a = o.ax ?? (x >= y && x >= z ? 0 : y >= z ? 1 : 2), b = (a + 1) % 3, c = (a + 2) % 3, L = D[a], R1 = D[b] / 2, R2 = D[c] / 2, r = (R1 + R2) / 2, circ = TAU * r, N = o.d ?? (r > .12 ? 14 : r > .05 ? 10 : 8), M = o.lisse ? 1 : Math.max(1, Math.min(6, Math.round(L / (r * 3.2)))), bo = o.lisse ? 0 : o.bosse ?? .07, g = (o.g ?? 0) + L * 3.1 + r * 17, nt = o.uv ? Math.max(1, Math.round(circ * o.uv)) : 0, ke = nt ? nt / circ : 0, e = o.ech ?? .5, p = [], n = [], u = [], P = [], fin = (o.bout ?? .94);
  for (let i = 0; i <= M; i++) { const l = []; for (let j = 0; j < N; j++) { const t = j / N * TAU, k = (1 + bo * b3(Math.cos(t) * 1.4 + g, i * .8 + g, Math.sin(t) * 1.4 + g) * 1.8) * (i === 0 || i === M ? fin : 1); l.push([Math.cos(t) * R1 * k, (i / M - .5) * L, Math.sin(t) * R2 * k]); } P.push(l); }
  const put = (q, m) => { const w = [0, 0, 0], h = [0, 0, 0]; w[a] = q[1]; w[b] = q[0]; w[c] = q[2]; h[a] = m[1]; h[b] = m[0]; h[c] = m[2]; p.push(...w); n.push(...h); }, no = (i, j) => { const A = P[i][(j + 1) % N], B = P[i][(j + N - 1) % N], C = P[Math.min(M, i + 1)][j % N], E = P[Math.max(0, i - 1)][j % N], v = [A[0] - B[0], A[1] - B[1], A[2] - B[2]], w = [C[0] - E[0], C[1] - E[1], C[2] - E[2]], m = [w[1] * v[2] - w[2] * v[1], w[2] * v[0] - w[0] * v[2], w[0] * v[1] - w[1] * v[0]], l = Math.hypot(...m) || 1; return m.map(q => q / l); };
  for (let i = 0; i < M; i++) for (let j = 0; j < N; j++) for (const [q, w] of [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]) { put(P[i + q][(j + w) % N], no(i + q, j + w)); const U = (j + w) / N, V = ((i + q) / M - .5) * L; if (nt) u.push(U * nt, V * ke); else if (o.fil) u.push(V * e, U * circ * e); else u.push(U * circ * e, V * e); }
  const tour = { p, n, u }, bp = [], bn = [], bu = []; for (const i of [0, M]) for (let j = 0; j < N; j++) { const s = i ? 1 : -1, T = i ? [[0, 0, 0], P[i][j], P[i][(j + 1) % N]] : [[0, 0, 0], P[i][(j + 1) % N], P[i][j]]; for (const q of T) { const w = [0, 0, 0], h = [0, 0, 0]; w[a] = P[i][0][1]; w[b] = q[0]; w[c] = q[2]; h[a] = s; bp.push(...w); bn.push(...h); bu.push(.5 + q[0] / R1 * .42, .5 + q[2] / R2 * .42); } } return { tour, bouts: { p: bp, n: bn, u: bu } };
}
const ECO = /^ecorce/, ROCHES = new Set(['roche', 'rocher', 'minerai', 'soufre', 'falaise']), MOUS = new Set(['tissu', 'foin', 'cuir', 'chair', 'baie', 'champi', 'infecte', 'feu', 'poilbrun', 'poilgris', 'poilroux', 'poilclair', 'peau', 'main', 'jean', 'carreau']), BARRES = new Set(['os', 'fibre', 'acier', 'metal', 'rouille']);

// densité naturelle de chaque matière (répétitions par mètre)
const ECH = { tissu: 2.2, jean: 2, cuir: 1.6, carreau: 1.1, os: 1.4, acier: 1, foin: 1, chair: 1.6, main: 3, papier: 1, poilbrun: 1.3, poilgris: 1.3, poilroux: 1.3, poilclair: 1.3, baie: 2, champi: 2, noir: 1.5, boisclair: 1, infecte: .7 };
export class Blocs {
  constructor() { this.p = []; this.n = []; this.c = []; this.t = []; this.o = []; this.pile = [new THREE.Matrix4()]; this.os = 0; }

  // o : t texture, c teinte, p position, r rotation, b biseau, e lueur, os, ech densité de la texture, m masque de teinte par instance
  tri(g, o = {}) {
    const col = hex(o.c || '#ffffff'), k = o.k ?? 1, couche = COUCHE[o.t || 'planche'], ech = o.ech ?? ECH[o.t || 'planche'] ?? .5, np = g.p.length / 3; if (couche === undefined) throw Error('texture ' + o.t);
    M.compose(P.set(...(o.p || [0, 0, 0])), Q.setFromEuler(E.set(...(o.r || [0, 0, 0]), o.ordre || 'XYZ')), S); if (o.mat) M.premultiply(o.mat); M.premultiply(this.pile[this.pile.length - 1]); N3.getNormalMatrix(M);
    for (let i = 0; i < np; i++) {
      const x = g.p[i * 3], y = g.p[i * 3 + 1], z = g.p[i * 3 + 2], a = Math.abs(g.n[i * 3]), b = Math.abs(g.n[i * 3 + 1]), c = Math.abs(g.n[i * 3 + 2]); let u, w;
      if (g.u) { u = g.u[i * 2]; w = g.u[i * 2 + 1]; } else { if (b > a && b > c) { u = x; w = z; } else if (a > c) { u = z; w = y; } else { u = x; w = y; } if (o.tourne) [u, w] = [w, u]; u = u * ech + (o.du || 0); w = w * ech + (o.dv || 0); }
      V.set(x, y, z).applyMatrix4(M); this.p.push(V.x, V.y, V.z); V.set(g.n[i * 3], g.n[i * 3 + 1], g.n[i * 3 + 2]).applyMatrix3(N3).normalize(); this.n.push(V.x, V.y, V.z);
      const q = k * (o.ao ? 1 - o.ao * (y < 0 ? 1 : 0) : 1); if (g.c) this.c.push(col[0] * q * g.c[i * 3], col[1] * q * g.c[i * 3 + 1], col[2] * q * g.c[i * 3 + 2], o.e || 0); else this.c.push(col[0] * q, col[1] * q, col[2] * q, o.e || 0); this.t.push(u, w, couche); this.o.push(o.os ?? this.os, o.m || 0);
    }
    return this;
  }
  // f : force une forme (« boite », « tige », « caillou », « coussin »)
  boite(x, y, z, o = {}) {
    const t = o.t || 'planche', D = [x, y, z].sort((a, b) => a - b), long = D[2] > D[1] * 1.7 && D[1] < D[0] * 1.8, f = o.f || (ECO.test(t) ? long ? 'tige' : 'coussin' : ROCHES.has(t) && D[0] > .03 ? 'caillou' : BARRES.has(t) && D[2] > D[1] * 2.6 && D[1] < D[0] * 1.35 ? 'tige' : MOUS.has(t) && D[0] > .045 && D[0] > D[1] * .09 && !o.ech ? 'coussin' : 'boite'), g = o.g ?? (this.nbF = (this.nbF || 0) + 1);
    if (f === 'tige') { const eco = ECO.test(t), { tour, bouts } = tige(x, y, z, { g, ax: o.ax, bosse: o.bosse, lisse: !eco && t !== 'os' && !o.bosse, uv: eco ? 1.1 : 0, fil: t.startsWith('planche'), ech: o.ech ?? ECH[t], bout: o.bout, d: o.nc }); this.tri(tour, o); return D[1] > .03 || !eco ? this.tri(bouts, { ...o, t: eco ? 'boisclair' : t, k: (o.k ?? 1) * (eco ? .8 : 1) }) : this; }
    if (f === 'caillou') return this.tri(caillou(x * 1.12, y * 1.12, z * 1.12, { g, d: D[2] > .7 ? 3 : D[2] > .16 ? 2 : 1, f: .16, car: 4, ech: o.ech ?? ECH[t] ?? .8, du: o.du, dv: o.dv }), t === 'roche' ? { ...o, t: 'rocher' } : o);
    if (f === 'coussin') return this.tri(coussin(x * 1.04, y * 1.04, z * 1.04, { d: D[2] > .3 ? 3 : 2, car: o.car ?? 4.5, ech: o.ech ?? ECH[t] ?? .8, du: o.du, dv: o.dv }), o); return this.tri(biseau(x, y, z, Math.min(o.b ?? .02, x * .45, y * .45, z * .45)), o);
  }
  // face plate avec sa propre texture entière (visages, affiches)
  image(l, h, o = {}) { const X = l / 2, Y = h / 2; return this.tri({ p: [-X, -Y, 0, X, -Y, 0, X, Y, 0, -X, -Y, 0, X, Y, 0, -X, Y, 0], n: Array(6).fill([0, 0, 1]).flat(), u: [0, 0, 1, 0, 1, 1, 0, 0, 1, 1, 0, 1] }, o); }
  prisme(r1, r2, h, n, o = {}) { const g = new THREE.CylinderGeometry(r1, r2, h, n, 1).toNonIndexed(), h2 = new THREE.BufferGeometry(); h2.setAttribute('position', g.attributes.position); h2.computeVertexNormals(); return this.tri({ p: Array.from(g.attributes.position.array), n: Array.from(h2.attributes.normal.array) }, o); }
  forme(geo, o = {}) { const g = geo.index ? geo.toNonIndexed() : geo; if (!o.lisse) g.computeVertexNormals(); if (o.lisse) { const p = Array.from(g.attributes.position.array), t = { p, n: Array.from(g.attributes.normal.array), u: uvFace(p, [], o.ech ?? ECH[o.t] ?? .8) }; if (o.teinte) { t.c = []; for (let i = 0; i < p.length; i += 9) { const c = o.teinte((p[i] + p[i + 3] + p[i + 6]) / 3, (p[i + 1] + p[i + 4] + p[i + 7]) / 3, (p[i + 2] + p[i + 5] + p[i + 8]) / 3); t.c.push(...c, ...c, ...c); } } return this.tri(t, o); } return this.tri({ p: Array.from(g.attributes.position.array), n: Array.from(g.attributes.normal.array) }, o); }
  groupe(o, f) { const m = new THREE.Matrix4().compose(new THREE.Vector3(...(o.p || [0, 0, 0])), new THREE.Quaternion().setFromEuler(new THREE.Euler(...(o.r || [0, 0, 0]))), typeof (o.e ?? 1) === 'number' ? new THREE.Vector3().setScalar(o.e ?? 1) : new THREE.Vector3(...o.e)); m.premultiply(this.pile[this.pile.length - 1]); this.pile.push(m); f(this); this.pile.pop(); return this; }
  colle(b) { for (const k of ['p', 'n', 'c', 't', 'o']) for (const v of b[k]) this[k].push(v); return this; }

  fin(os = false) {
    const g = new THREE.BufferGeometry(), n = this.p.length / 3, c = new Uint8Array(n * 4); for (let i = 0; i < n * 4; i++) c[i] = Math.max(0, Math.min(255, Math.round(this.c[i] * (i % 4 === 3 ? 255 : 200))));
    g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3)); g.setAttribute('normal', new THREE.BufferAttribute(Int8Array.from(this.n, v => Math.round(v * 127)), 3, true)); g.setAttribute('aC', new THREE.BufferAttribute(c, 4, true)); g.setAttribute('aT', new THREE.Float32BufferAttribute(this.t, 3)); if (os) { const B = new Uint8Array(n * 4), W = new Uint8Array(n * 4); for (let i = 0; i < n; i++) { B[i * 4] = this.o[i * 2]; W[i * 4] = 255; W[i * 4 + 3] = this.o[i * 2 + 1] * 255; } g.setAttribute('aB', new THREE.BufferAttribute(B, 4)); g.setAttribute('aW', new THREE.BufferAttribute(W, 4, true)); }
    g.computeBoundingSphere(); g.computeBoundingBox(); return g;
  }
}
