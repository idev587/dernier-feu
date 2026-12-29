// L'île : relief lisse, sols, végétation, ressources et collisions
import * as THREE from 'three';
import { clamp, lerp, smooth, bruit, fbm, graine, hash, TAU } from './util.js';
import { COUCHE } from './textures.js';
import { matiere, maille, instances, Rendu, decoupes, UN } from './rendu.js';
import { VEG } from './vegetation.js';

export const MONDE = 800, N = 401, PAS = MONDE / (N - 1), B = .5, G = 1440, DEMI = G * B / 2; // un point du relief tous les 50 cm
export const COEUR = { x: -30, z: -205, r: 74 }, MONT = { x: 170, z: -65 };
export const LIEUX = [
  { id: 'camp', nom: 'Plage du naufrage', x: 12, z: 226, r: 12 }, { id: 'phare', nom: 'Le vieux phare', x: -212, z: 150, r: 14 }, { id: 'hameau', nom: 'Hameau abandonné', x: -58, z: 118, r: 28 }, { id: 'avion', nom: 'L’avion écrasé', x: 98, z: 96, r: 18 },
  { id: 'antenne', nom: 'Le poste radio', x: 60, z: -62, r: 14 }, { id: 'mine', nom: 'La vieille mine', x: 226, z: 14, r: 13 }, { id: 'scierie', nom: 'La scierie', x: -176, z: -8, r: 18 }, { id: 'coeur', nom: 'Le Cœur infecté', x: COEUR.x, z: COEUR.z, r: 0 }
];
const SENTIERS = [[[12, 226], [2, 190], [-24, 150], [-58, 118]], [[-58, 118], [-100, 80], [-150, 40], [-176, -8]], [[-58, 118], [-120, 134], [-170, 158], [-212, 150]], [[-24, 150], [40, 128], [98, 96]], [[98, 96], [150, 74], [190, 34], [226, 14]], [[98, 96], [92, 30], [60, -62]], [[60, -62], [30, -110], [-4, -150]]];
const chemin = (x, z) => { let m = 99; for (const S of SENTIERS) for (let i = 1; i < S.length; i++) { const [a, b] = S[i - 1], [c, d] = S[i], t = clamp(((x - a) * (c - a) + (z - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2), 0, 1); m = Math.min(m, Math.hypot(x - lerp(a, c, t), z - lerp(b, d, t))); } return m; };

function brut(x, z) {
  const a = Math.atan2(z, x), r = Math.hypot(x, z) / (285 + 34 * Math.sin(a * 3 + .6) + 18 * Math.sin(a * 5 + 2) + (fbm(x * .012 + 5, z * .012) - .5) * 60);
  let h = lerp(-16, 0, smooth(1.32, 1.02, r)) + lerp(0, 3.4, smooth(1.04, .84, r)) + (fbm(x * .009 + 40, z * .009 + 12) - .42) * 15 * smooth(.98, .6, r) + (bruit(x * .05, z * .05) - .5) * 1.1 * smooth(1, .8, r);
  const m = Math.hypot(x - MONT.x, (z - MONT.z) * .9), k = smooth(135, 12, m); h += k * k * 60 * (.72 + .5 * fbm(x * .022, z * .022 + 70)) + smooth(110, 50, m) * Math.abs(bruit(x * .045 + 3, z * .045) - .5) * 15;
  const c = Math.hypot(x + 128, z - 28); h += smooth(110, 20, c) * 7;
  const t = Math.hypot(x - COEUR.x, z - COEUR.z) + (bruit(x * .06, z * .06) - .5) * 16; h = lerp(h, 2.4 + (bruit(x * .1, z * .1) - .5) * 1.4, smooth(COEUR.r, COEUR.r - 16, t)); h += Math.max(0, 1 - Math.abs(t - COEUR.r) / 17) * 8 * smooth(1.05, .85, r) * smooth(5, 16, chemin(x, z)); return h;
}
const H = new Float32Array(N * N), F = new Float32Array(N * N * 4), aplat = LIEUX.filter(l => l.r).map(l => ({ x: l.x, z: l.z, r: l.r, y: l.id === 'phare' ? 7 : Math.max(2.1, brut(l.x, l.z)) }));
for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const x = i * PAS - MONDE / 2, z = j * PAS - MONDE / 2; let h = brut(x, z); for (const p of aplat) { const d = Math.hypot(x - p.x, z - p.z); if (d < p.r * 1.9) h = lerp(h, p.y, smooth(p.r * 1.9, p.r, d)); } H[j * N + i] = h; }
const lit = (T, k, n, x, z) => { const u = clamp((x / MONDE + .5) * (N - 1), 0, N - 1.001), v = clamp((z / MONDE + .5) * (N - 1), 0, N - 1.001), i = Math.floor(u), j = Math.floor(v), f = u - i, g = v - j, a = (j * N + i) * n + k; return lerp(lerp(T[a], T[a + n], f), lerp(T[a + N * n], T[a + (N + 1) * n], f), g); };
const hl = (x, z) => lit(H, 0, 1, x, z);
export const pente = (x, z) => { const e = 1.5; return Math.hypot((hl(x + e, z) - hl(x - e, z)) / (2 * e), (hl(x, z + e) - hl(x, z - e)) / (2 * e)); };
export const infecte = (x, z) => smooth(COEUR.r + 26, COEUR.r - 14, Math.hypot(x - COEUR.x, z - COEUR.z) + (bruit(x * .05 + 9, z * .05) - .5) * 40);
export const foret = (x, z) => clamp(smooth(150, 70, Math.hypot(x + 135, (z - 10) * .85)) + smooth(70, 20, Math.hypot(x - 20, z + 95)) * .8 + (bruit(x * .02 + 3, z * .02 + 8) - .5) * .9, 0, 1);
const cote = (x, z) => { const a = Math.atan2(z, x); return Math.hypot(x, z) / (285 + 34 * Math.sin(a * 3 + .6) + 18 * Math.sin(a * 5 + 2)); };
// champs : sable, roche, infecté, terre battue
for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const x = i * PAS - MONDE / 2, z = j * PAS - MONDE / 2, h = H[j * N + i], k = (j * N + i) * 4; if (h < -6) { F[k] = 1; continue; } F[k] = smooth(2.7, 1.9, h) * smooth(.74, .84, cote(x, z)); F[k + 1] = clamp(smooth(.72, 1.05, pente(x, z)) + smooth(25, 33, h), 0, 1); F[k + 2] = infecte(x, z); let t = smooth(2.1, .7, chemin(x, z) + (bruit(x * .4, z * .4) - .5) * 1.2); for (const p of aplat) t = Math.max(t, smooth(p.r * .8, p.r * .35, Math.hypot(x - p.x, z - p.z)) * .85); F[k + 3] = t; }

// --- relief fin : la grille à 2 m est lissée, puis on ajoute les petites bosses et les rochers
const W1 = G + 1, HF = new Float32Array(W1 * W1), SOL = new Uint8Array(G * G); export const SABLE = 0, HERBE = 1, TERRE = 2, ROCHE = 3, INFECTE = 4, NEIGE = 5;
const cub = (a, b, c, d, t) => b + .5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a)));
{
  const R = B / PAS, dec = (MONDE - G * B) / 2 / PAS, L4 = new Float32Array(N * W1); // lissage en deux passes
  for (let j = 0; j < N; j++) for (let i = 0; i < W1; i++) { const u = i * R + dec, k = Math.floor(u), q = j * N, g = (n) => H[q + clamp(n, 0, N - 1)]; L4[j * W1 + i] = cub(g(k - 1), g(k), g(k + 1), g(k + 2), u - k); }
  for (let j = 0; j < W1; j++) { const v = j * R + dec, k = Math.floor(v), t = v - k, r = (n) => clamp(n, 0, N - 1) * W1, a = r(k - 1), b = r(k), c = r(k + 1), d = r(k + 2), z = j * B - DEMI; for (let i = 0; i < W1; i++) {
    let h = cub(L4[a + i], L4[b + i], L4[c + i], L4[d + i], t); const x = i * B - DEMI; if (h > -1.2) { let pl = 0; for (const p of aplat) { const e = Math.hypot(x - p.x, z - p.z); if (e < p.r * 1.5) pl = Math.max(pl, smooth(p.r * 1.5, p.r * 1.05, e)); } const ro = lit(F, 1, 4, x, z), te = lit(F, 3, 4, x, z), inf = lit(F, 2, 4, x, z), sa = lit(F, 0, 4, x, z); h += ((bruit(x * .42, z * .42) - .5) * .26 + (bruit(x * 1.3 + 9, z * 1.3) - .5) * .09) * (1 - te * .7) * (1 - sa * .6) * (1 - pl) * smooth(-.4, .8, h); if (ro > .02) { const c1 = 1 - Math.abs(bruit(x * .16 + 30, z * .16) * 2 - 1), c2 = 1 - Math.abs(bruit(x * .47, z * .47 + 12) * 2 - 1); h += ro * (1 - pl) * ((c1 * c1 - .4) * 1.5 + (c2 - .5) * .55); } if (inf > .1) h += inf * (bruit(x * .55 + 4, z * .55) - .4) * .5 * (1 - pl); h -= te * .1 * (1 - pl); } HF[j * W1 + i] = h;
  } }
}
for (let j = 0; j < G; j++) for (let i = 0; i < G; i++) { const x = (i + .5) * B - DEMI, z = (j + .5) * B - DEMI, h = HF[j * W1 + i], k = j * G + i; if (h < -2) { SOL[k] = SABLE; continue; } const r = (hash(i, j) - .5) * .2, t = lit(F, 2, 4, x, z), ro = lit(F, 1, 4, x, z); SOL[k] = t + r > .5 ? INFECTE : ro + r > .55 ? h + r * 9 > 40 ? NEIGE : ROCHE : lit(F, 0, 4, x, z) + r > .5 ? SABLE : lit(F, 3, 4, x, z) + r > .45 ? TERRE : HERBE; }
const cel = (x) => clamp(Math.floor((x + DEMI) / B), 0, G - 1);
export const haut = (x, z) => { const u = clamp((x + DEMI) / B, 0, G - .001), v = clamp((z + DEMI) / B, 0, G - .001), i = Math.floor(u), j = Math.floor(v), f = u - i, g = v - j, k = j * W1 + i, a = HF[k], b = HF[k + 1], c = HF[k + W1], d = HF[k + W1 + 1]; return f + g < 1 ? a + (b - a) * f + (c - a) * g : d + (c - d) * (1 - f) + (b - d) * (1 - g); }, solDe = (x, z) => SOL[cel(z) * G + cel(x)];
// raideur du terrain sous un point (1 = 45°)
export const raide = (x, z, e = .5) => Math.hypot(haut(x + e, z) - haut(x - e, z), haut(x, z + e) - haut(x, z - e)) / (2 * e);
export const brutH = hl;
export function zone(x, z) { const s = solDe(x, z), h = hl(x, z); if (lit(F, 2, 4, x, z) > .5) return 'coeur'; if (s === SABLE) return 'plage'; if (h > 17 || Math.hypot(x - MONT.x, z - MONT.z) < 78) return 'mont'; return foret(x, z) > .5 ? 'foret' : 'prairie'; }
export const NOMS_ZONE = { coeur: 'Le Cœur infecté', plage: 'La côte', mont: 'La montagne', foret: 'La forêt', prairie: 'Les plaines' };

const CH = 64, NC = G / CH; // un morceau = 32 m

export const Ile = {
  noeuds: [], cases: new Map(), murs: [], casesMur: new Map(), morceaux: [], lod: [], file: [],
  construit() {
    this.mat = matiere(); this.matSol = matiere({ sol: true }); this.melange(); this.carteHaut(); this.mer();
    for (let cj = 0; cj < NC; cj++) for (let ci = 0; ci < NC; ci++) { let mx = -999; for (let j = 0; j < CH; j += 4) for (let i = 0; i < CH; i += 4) mx = Math.max(mx, HF[(cj * CH + j) * W1 + ci * CH + i]); const m = { ci, cj, x: (ci + .5) * 32 - DEMI, z: (cj + .5) * 32 - DEMI, n: -1, mailles: {}, vide: mx < -5 }; if (!m.vide) this.morceaux.push(m); }
    for (const m of this.morceaux) this.niveau(m, 3); this.veg = new VEG(this); this.ombres(); this.herbe();
  },
  // la surface d'un morceau; n : 0 fin (50 cm), 1 (1 m), 2 (2 m), 3 (4 m). Une petite jupe cache les raccords.
  geo(m, n) {
    const pas = 1 << n, nb = CH / pas, W = nb + 3, I0 = m.ci * CH, J0 = m.cj * CH, nv = W * W, p = new Float32Array(nv * 3), no = new Int16Array(nv * 3), h = (i, j) => HF[clamp(j, 0, G) * W1 + clamp(i, 0, G)], e = Math.max(1, pas >> 1), ix = nv > 65535 ? new Uint32Array((nb + 2) ** 2 * 6) : new Uint16Array((nb + 2) ** 2 * 6);
    for (let b = 0; b < W; b++) for (let a = 0; a < W; a++) { const jupe = a === 0 || b === 0 || a === W - 1 || b === W - 1, i = I0 + clamp(a - 1, 0, nb) * pas, j = J0 + clamp(b - 1, 0, nb) * pas, k = (b * W + a) * 3; p[k] = i * B - DEMI; p[k + 1] = h(i, j) - (jupe ? .35 * pas : 0); p[k + 2] = j * B - DEMI; const dx = (h(i - e, j) - h(i + e, j)) / (2 * e * B), dz = (h(i, j - e) - h(i, j + e)) / (2 * e * B), l = 32767 / Math.hypot(dx, 1, dz); no[k] = dx * l; no[k + 1] = l; no[k + 2] = dz * l; }
    let q = 0; for (let b = 0; b < W - 1; b++) for (let a = 0; a < W - 1; a++) { const o = b * W + a; ix[q++] = o; ix[q++] = o + W; ix[q++] = o + 1; ix[q++] = o + 1; ix[q++] = o + W; ix[q++] = o + W + 1; }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(p, 3)); g.setAttribute('normal', new THREE.BufferAttribute(no, 3, true)); g.setIndex(new THREE.BufferAttribute(ix, 1)); g.computeBoundingSphere(); g.computeBoundingBox(); return g;
  },
  niveau(m, n) { if (!m.mailles[n]) { const x = maille(this.geo(m, n), this.matSol, n < 2); x.matrixAutoUpdate = false; Rendu.scene.add(x); m.mailles[n] = x; } for (const k in m.mailles) m.mailles[k].visible = +k === n; m.n = n; m.vu = this.t; },
  // quelle matière à quel endroit : deux images de 1 pixel par mètre
  melange() { const n = 800, A = new Uint8Array(n * n * 4), Q = new Uint8Array(n * n * 4), o = (v) => clamp(v, 0, 1) * 255; for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const x = (i + .5) - MONDE / 2, z = (j + .5) - MONDE / 2, h = hl(x, z), k = (j * n + i) * 4; if (h < -4) { A[k] = 255; continue; } const ro = lit(F, 1, 4, x, z), ne = smooth(37, 43, h + (bruit(x * .12, z * .12) - .5) * 8) * ro, inf = lit(F, 2, 4, x, z), sa = lit(F, 0, 4, x, z) * (1 - inf), nu = smooth(.66, .8, bruit(x * .16, z * .16) * .65 + bruit(x * .6, z * .6) * .35) * .85, te = Math.max(lit(F, 3, 4, x, z), nu * (1 - ro)) * (1 - sa) * (1 - inf); A[k] = o(sa); A[k + 1] = o(te * (1 - ro)); A[k + 2] = o((ro - ne) * (1 - inf)); A[k + 3] = o(inf); Q[k] = o(ne * (1 - inf)); Q[k + 1] = o(smooth(.42, .72, foret(x, z) + (bruit(x * .3, z * .3) - .5) * .3) * (1 - ro) * (1 - te) * .95); } for (const [d, u] of [[A, 'uMelA'], [Q, 'uMelB']]) { const t = new THREE.DataTexture(d, n, n, THREE.RGBAFormat); t.minFilter = THREE.LinearMipmapLinearFilter; t.magFilter = THREE.LinearFilter; t.generateMipmaps = true; t.needsUpdate = true; UN[u].value = t; } },
  // ombre douce des arbres, vue de loin
  ombres() { const n = 1024, D = this.dO ||= new Uint8Array(n * n); D.fill(0); for (const o of this.noeuds) { if (o.mort && !(o.chute > 0) || !o.h) continue; const a = o.t === 'arbre', R = (a ? o.m === 'mort' ? 1.2 : o.m.startsWith('pin') ? 2.5 : o.m === 'palmier' ? 2 : 3.6 : o.r ? o.r * .9 : 0) * (a ? o.e : 1); if (!R) continue; const k = n / MONDE, x = (o.x / MONDE + .5) * n, z = (o.z / MONDE + .5) * n, q = R * k + .6, f = o.m === 'mort' ? 90 : 235; for (let j = Math.floor(z - q); j <= z + q; j++) for (let i = Math.floor(x - q); i <= x + q; i++) { const v = clamp((q - Math.hypot(i + .5 - x, j + .5 - z)) / 1.2, 0, 1) * f, p = j * n + i; if (v > D[p]) D[p] = v; } } if (!this.tO) { const t = this.tO = new THREE.DataTexture(D, n, n, THREE.RedFormat); t.minFilter = t.magFilter = THREE.LinearFilter; UN.uOmb.value = t; } this.tO.needsUpdate = true; },
  carteHaut() {
    const D = new Uint16Array(G * G * 2), hf = THREE.DataUtils.toHalfFloat; for (let k = 0; k < G * G; k++) { { const q = Math.floor(k / G) * W1 + k % G; D[k * 2] = hf((HF[q] + HF[q + 1] + HF[q + W1] + HF[q + W1 + 1]) / 4); } D[k * 2 + 1] = hf(SOL[k] === HERBE ? 1 : 0); } const t = this.tH = new THREE.DataTexture(D, G, G, THREE.RGFormat, THREE.HalfFloatType); t.minFilter = t.magFilter = THREE.LinearFilter; t.needsUpdate = true; this.dH = D;
  },
  // enlève ou remet l'herbe sous les constructions
  tond(x0, z0, x1, z1, v) { const hf = THREE.DataUtils.toHalfFloat; for (let j = cel(z0); j <= cel(z1 - .01); j++) for (let i = cel(x0); i <= cel(x1 - .01); i++) this.dH[(j * G + i) * 2 + 1] = v && SOL[j * G + i] === HERBE ? hf(1) : 0; this.tH.needsUpdate = true; },

  herbe() {
    const D = decoupes(), pose = (carte, n, cote, haute, seuil, larg, prs = 'pre(c)', ou = '1.') => {
      const g = new THREE.BufferGeometry(), p = [], u = [], no = []; for (let i = 0; i < 3; i++) { const a = i * 1.05, c = Math.cos(a) * larg / 2, s = Math.sin(a) * larg / 2; p.push(-c, 0, -s, c, 0, s, c, haute, s, -c, 0, -s, c, haute, s, -c, haute, -s); u.push(0, 0, 0, 1, 0, 0, 1, 1, 0, 0, 0, 0, 1, 1, 0, 0, 1, 0); for (let k = 0; k < 6; k++) no.push(0, 1, 0); } g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(no, 3)); g.setAttribute('aT', new THREE.Float32BufferAttribute(u, 3)); g.setAttribute('aC', new THREE.BufferAttribute(new Uint8Array(p.length / 3 * 4).fill(200).map((v, i) => i % 4 === 3 ? 0 : v), 4, true));
      const m = matiere({ carte, deux: true, herbe: true }), avant = m.onBeforeCompile; m.onBeforeCompile = (s) => { avant(s); s.uniforms.uH = { value: this.tH }; s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nuniform highp sampler2D uH; uniform sampler2D uMelB; float hg(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); } float bg(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(hg(i), hg(i + vec2(1, 0)), f.x), mix(hg(i + vec2(0, 1)), hg(i + vec2(1, 1)), f.x), f.y); }')
        .replace('vC4 = vec4(aC.rgb * 1.275, aC.a); vT3 = aT;', `vC4 = vec4(aC.rgb * 1.275, 0.); vT3 = aT; { vec2 b0 = instanceMatrix[3].xz, c = floor((uPos.xz - b0) / ${cote.toFixed(1)} + .5) * ${cote.toFixed(1)} + b0; vec2 t = texture(uH, (c + ${DEMI.toFixed(1)}) * ${(2 / G).toFixed(9)}).rg; float g = hg(floor(c * 9.)), v = bg(c * .16), d = distance(c, uPos.xz), fo = texture(uMelB, c / 800. + .5).g, k = smoothstep(.4, .8, t.g) * ${ou} * step(${seuil}, ${seuil < .5 ? '1. - v * .72 - g * .1' : 'bg(c * .22 + 7.)'}) * smoothstep(${(cote * .5).toFixed(1)}, ${(cote * .36).toFixed(1)}, d) * (.62 + g * .62); float a = g * 6.283; mat2 r = mat2(cos(a), -sin(a), sin(a), cos(a)); transformed.xz = r * transformed.xz; float ht = .5 + v * .55 + .5 * smoothstep(.45, .8, bg(c * .045 + 60.)); transformed *= vec3(k, k * ht, k); vec2 e = c - uPos.xz; float pr = max(0., 1. - length(e) / 1.2); transformed.xz += (vec2(.9, .45) * (sin(uT * 1.5 + c.x * .22 + c.y * .16) * .12 + sin(uT * 3.3 + c.x * 1.7 + c.y) * .04 + smoothstep(.45, .8, bg(c * .07 - uT * vec2(.5, .25))) * .3) + e * pr * .9) * transformed.y; transformed += vec3(c.x, t.r - .02, c.y); float sec = smoothstep(.55, .85, bg(c * .09 + 20.) * .7 + hg(floor(c * 7.)) * .3); vC4.rgb *= (.74 + .42 * g) * mix(vec3(1.), vec3(1.42, 1.12, .92), sec) * ${prs} * mix(.5, 1.1, aT.y); }`)
        .replace('#include <project_vertex>', 'vec4 mvPosition = viewMatrix * vec4(transformed, 1.); gl_Position = projectionMatrix * mvPosition;').replace('#include <worldpos_vertex>', 'vec4 worldPosition = vec4(transformed, 1.);').replace('#include <defaultnormal_vertex>', 'vec3 transformedNormal = (viewMatrix * vec4(0., 1., 0., 0.)).xyz;'); }; m.customProgramCacheKey = () => 'herbe' + seuil + prs + ou;
      const im = instances(g, m, n, false), R = graine(n), q = new THREE.Matrix4(), c = Math.ceil(Math.sqrt(n)); for (let i = 0; i < n; i++) im.setMatrixAt(i, q.makeTranslation(((i % c) + R()) / c * cote, 0, (Math.floor(i / c) + R()) / c * cote)); im.count = n; Rendu.scene.add(im); return im;
    };
    this.brins = pose(D.herbe, 30000, 64, .56, .3, .92, 'pre(c)', '(1. - fo * .75)'); this.fleurs = pose(D.fleurs, 2600, 76, .5, .6, .6, 'vec3(1.1)', '(1. - fo)'); this.fougeres = pose(D.fougere, 3600, 80, .72, .2, 1.25, 'vec3(1.)', 'smoothstep(.45, .8, fo)');
  },
  densite(k) { this.brins.count = Math.floor(30000 * k); this.fleurs.count = Math.floor(2600 * k); this.fougeres.count = Math.floor(3600 * k); },

  mer() {
    const g = new THREE.CircleGeometry(1300, 60).rotateX(-Math.PI / 2), F2 = Rendu.scene.fog, u = this.uMer = { uH: { value: null }, uT: { value: 0 }, uFond: { value: F2.color }, uD: { value: 0 }, uS: Rendu.uC.uS, uL: Rendu.uC.uL, n: { value: 0 }, uC: { value: new THREE.Color() }, uZen: Rendu.uC.uZen, uLueur: Rendu.uC.uLueur, uCouche: Rendu.uC.uCouche, uO: { value: new THREE.Vector3() } }; u.uH.value = this.tH;
    this.eau = new THREE.Mesh(g, new THREE.ShaderMaterial({ transparent: true, uniforms: u, vertexShader: 'varying vec3 vP; void main(){ vec4 p = modelMatrix * vec4(position, 1.); vP = p.xyz; gl_Position = projectionMatrix * viewMatrix * p; }', fragmentShader: `varying vec3 vP; uniform highp sampler2D uH; uniform float uT, uD, n; uniform vec3 uFond, uS, uL, uC, uO, uZen, uLueur; uniform float uCouche; float h(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); } float b(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
    float ha(vec2 p){ vec2 u = (p + ${DEMI.toFixed(1)}) * 2. / ${G.toFixed(1)}; if (max(abs(u.x - .5), abs(u.y - .5)) > .498) return -16.; vec2 q = u * ${G.toFixed(1)} - .5, i = floor(q), f = q - i; float a = texelFetch(uH, ivec2(i), 0).r, c = texelFetch(uH, ivec2(i) + ivec2(1, 0), 0).r, d = texelFetch(uH, ivec2(i) + ivec2(0, 1), 0).r, e = texelFetch(uH, ivec2(i) + ivec2(1, 1), 0).r; return mix(mix(a, c, f.x), mix(d, e, f.x), f.y); }
    float vag(vec2 p){ return b(p * .3 + vec2(uT * .4, uT * .16)) * .5 + b(p * .85 - vec2(uT * .5, -uT * .3)) * .26 + b(p * 2.3 + uT * .8) * .14 + b(p * 5.7 - uT * 1.1) * .07 + b(p * 12. + uT * 1.6) * .03; }
    void main(){ float mar = sin(uT * .5 + b(vP.xz * .05) * 5.) * .14, d = max(0., -ha(vP.xz) + .55 + mar), dist = distance(vP, uO), pr = smoothstep(260., 8., dist); vec2 q = vP.xz; float w = vag(q), e = .12; vec3 no = normalize(vec3((w - vag(q + vec2(e, 0.))) * 1.5 * (.25 + .75 * pr), 1., (w - vag(q + vec2(0., e))) * 1.5 * (.25 + .75 * pr)) * vec3(1. / (e * 8.), 1., 1. / (e * 8.))), r = normalize(vP - uO), re = reflect(r, no); re.y = abs(re.y);
      vec3 k = mix(vec3(.17, .36, .33), vec3(.03, .19, .24), smoothstep(.1, 2.6, d)); k = mix(k, vec3(.008, .05, .09), smoothstep(1.8, 9., d)); k *= uC;
      vec3 ciel = mix(uFond, uZen, pow(smoothstep(0., .7, re.y), .62)) * .92; ciel += uLueur * uCouche * (1. - n) * exp(-re.y * 6.) * .5 * pow(max(dot(re, uS), 0.), 3.); float fr = .03 + .9 * pow(1. - max(dot(-r, no), 0.), 5.); k = mix(k, ciel, clamp(fr, 0., .9));
      float su = max(dot(re, uS), 0.), lu = max(dot(re, uL), 0.); k += uLueur * (pow(su, 420.) * 14. + pow(su, 40.) * .3) * (1. - n) + vec3(.65, .8, 1.) * (pow(lu, 220.) * 4. + pow(lu, 18.) * .12) * n;
      float de = b(vP.xz * 1.1 + vec2(uT * .16, uT * .1)) * .45 + b(vP.xz * 3.1 - uT * .22) * .3 + b(vP.xz * 8.5 + uT * .4) * .25, v = d * .8 - uT * .16 + b(vP.xz * .3) * .7, li = smoothstep(.72, .98, fract(v)) * smoothstep(2.2, .3, d) * smoothstep(.35, .6, de), bo = smoothstep(.34, .0, d) * smoothstep(.3, .55, de), ec = clamp(max(bo, li * .8), 0., 1.); k = mix(k, vec3(.86, .9, .9) * mix(uC, uC * uC * .6 + .1, n), ec * .85);
      float f = 1. - exp(-dist * dist * uD * uD); vec3 cf = uFond + uLueur * pow(max(dot(r, uS), 0.), 6.) * .3 * (1. - n) * (1. + uCouche * 1.4); gl_FragColor = vec4(mix(k, cf, f), max(max(f, ec), mix(.18, .97, smoothstep(.0, 1.9, d)))); }` })); this.eau.position.y = .55; this.eau.renderOrder = 2; Rendu.scene.add(this.eau);
  },

  solEn: (x, z) => solDe(x, z),
  // --- objets solides : boîtes alignées sur la grille ---
  mur(b) { b.k = []; for (let i = Math.floor(b.x0 / 4); i <= Math.floor(b.x1 / 4); i++) for (let j = Math.floor(b.z0 / 4); j <= Math.floor(b.z1 / 4); j++) { const k = i + ',' + j; b.k.push(k); (this.casesMur.get(k) || this.casesMur.set(k, []).get(k)).push(b); } return b; },
  oteMur(b) { for (const k of b.k) { const l = this.casesMur.get(k), i = l.indexOf(b); if (i >= 0) l.splice(i, 1); } },
  mursPres(x, z, r, f) { for (let i = Math.floor((x - r) / 4); i <= Math.floor((x + r) / 4); i++) for (let j = Math.floor((z - r) / 4); j <= Math.floor((z + r) / 4); j++) { const l = this.casesMur.get(i + ',' + j); if (l) for (const b of l) f(b); } },
  range(o) { const k = Math.floor(o.x / 8) + ',' + Math.floor(o.z / 8); (this.cases.get(k) || this.cases.set(k, []).get(k)).push(o); },
  autour(x, z, r, f) { for (let i = Math.floor((x - r) / 8); i <= Math.floor((x + r) / 8); i++) for (let j = Math.floor((z - r) / 8); j <= Math.floor((z + r) / 8); j++) { const l = this.cases.get(i + ',' + j); if (l) for (const o of l) f(o); } },

  maj(dt, P) {
    { const f = smooth(.45, .8, foret(P.x, P.z)) * (1 - infecte(P.x, P.z)) * smooth(30, 18, haut(P.x, P.z)); Rendu.sousBois = this.tout ? f : (Rendu.sousBois ?? f) + (f - (Rendu.sousBois ?? f)) * Math.min(1, dt * .9); } // l'œil s'habitue à l'ombre des arbres
    this.t = (this.t || 0) + dt; this.uMer.uT.value += dt; this.uMer.uD.value = Rendu.scene.fog.density; this.uMer.n.value = Rendu.nuit; this.uMer.uC.value.setRGB(1, 1, 1).lerp(new THREE.Color('#5b76b4').multiplyScalar(.5), Rendu.nuit); this.uMer.uO.value.copy(Rendu.camera.position);
    // finesse du sol selon la distance : un morceau à la fois pour ne pas ralentir
    let faits = 0; if (!this._f || this._px === undefined || Math.hypot(P.x - this._px, P.z - this._pz) > 5) { this._px = P.x; this._pz = P.z; this._f = this.morceaux.map(m => { const d = Math.max(0, Math.max(Math.abs(m.x - P.x), Math.abs(m.z - P.z)) - 16); m.d = d; m.but = d < 34 ? 0 : d < 100 ? 1 : d < 230 ? 2 : 3; return m; }).filter(m => m.but !== m.n).sort((a, b) => a.d - b.d); }
    const t0 = performance.now(); while (this._f.length && (this.tout || faits < 1 || performance.now() - t0 < 2.5)) { const m = this._f.shift(); this.niveau(m, m.but); faits++; for (const k of [0, 1]) if (m.n > k + 1 && m.mailles[k]) { m.mailles[k].geometry.dispose(); m.mailles[k].removeFromParent(); delete m.mailles[k]; } }
    this.veg.maj(dt, P);
  }
};
