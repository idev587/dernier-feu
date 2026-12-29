// fait pousser les arbres avec ez-tree (licence MIT) puis garde seulement l'essentiel : le tracé des branches et la place des feuilles
import { Tree } from '/home/claude/src3d/npm/x_dgreenheck-ez-tree-1.1.0.tgz/package/src/lib/tree.js';
import { TreePreset } from '/home/claude/src3d/npm/x_dgreenheck-ez-tree-1.1.0.tgz/package/src/lib/presets/index.js';
import * as THREE from 'three'; import fs from 'fs'; import zlib from 'zlib';
const LISTE = {
  pin1: { p: 'Pine Medium', g: 13977, h: 13.5, n: 11, s: 3.5, o: (b) => { b.children[0] = 74; b.start[1] = .2; b.sections[1] = 4; } },
  pin2: { p: 'Pine Medium', g: 5021, h: 15, n: 10, s: 3.5, o: (b) => { b.children[0] = 78; b.start[1] = .3; b.length[1] = 21; b.sections[1] = 4; } },
  chene1: { p: 'Oak Medium', g: 35729, h: 10.5, n: 8, s: 4.6 }, chene3: { p: 'Oak Medium', g: 777, h: 11.5, n: 8, s: 4.8 },
  bouleau: { p: 'Aspen Medium', g: 18020, h: 11, n: 17, s: 3.7, o: (b) => { b.start[1] = .4; b.children[0] = 13; b.length[1] = 8; } },
  frene: { p: 'Ash Medium', g: 36330, h: 12, n: 7, s: 4.9 },
  mort: { p: 'Oak Medium', g: 4242, h: 7, n: 0, s: 1, o: (b) => { b.gnarliness[1] = .3; b.gnarliness[2] = .35; } },
  buisson: { p: 'Bush 2', g: 45590, h: 1.35, n: 9, s: 5.2 }, buisson2: { p: 'Bush 1', g: 900, h: 1.1, n: 3, s: 5.4 }
};
const bin = [], info = {}; let pos = 0; const i16 = (v) => { const b = Buffer.alloc(2); b.writeInt16LE(Math.max(-32767, Math.min(32767, Math.round(v)))); bin.push(b); pos += 2; }, i8 = (v) => { bin.push(Buffer.from([Math.round(v) & 255])); pos++; };
for (const k in LISTE) {
  const c = LISTE[k], t = new Tree(), P = JSON.parse(JSON.stringify(TreePreset[c.p])); P.seed = c.g; P.leaves.count = c.n; P.leaves.size = c.s; P.leaves.billboard = 'single'; c.o?.(P.branch); const B = [], F = [], g0 = t.generateBranch.bind(t); t.options.copy(P);
  t.generateBranch = (b) => { const o = t.branches.verts.length / 3; g0(b); B.push({ l: b.level, o, ns: b.sectionCount, ng: b.segmentCount }); }; t.generateLeaf = (o, e) => { const s = c.s * (1 + t.rng.random(P.leaves.sizeVariance, -P.leaves.sizeVariance) * .55); F.push([o.clone(), new THREE.Vector3(0, 1, 0).applyEuler(e), new THREE.Vector3(1, 0, 0).applyEuler(e), s]); }; t.generate();
  const V = t.branches.verts, box = new THREE.Box3().setFromArray(V), ech = c.h / (box.max.y + (c.n ? c.s * .5 : 0)); const bx = new THREE.Box3(); for (const f of F) bx.expandByPoint(f[0]); const ce = bx.getCenter(new THREE.Vector3()), ra = bx.getSize(new THREE.Vector3()).multiplyScalar(.5);
  info[k] = { o: pos, nb: B.length, nf: F.length, h: c.h, c: F.length ? [ce.x * ech, ce.y * ech, ce.z * ech].map(v => +v.toFixed(2)) : null, r: F.length ? [ra.x * ech, ra.y * ech, ra.z * ech].map(v => +v.toFixed(2)) : null };
  for (const b of B) { i16(b.l); i16(b.ns + 1); for (let q = 0; q <= b.ns; q++) { const m = [0, 0, 0]; for (let j = 0; j < b.ng; j++) for (let a = 0; a < 3; a++) m[a] += V[(b.o + q * (b.ng + 1) + j) * 3 + a] / b.ng; const w = (b.o + q * (b.ng + 1)) * 3, r = Math.hypot(V[w] - m[0], V[w + 1] - m[1], V[w + 2] - m[2]); for (const v of m) i16(v * ech * 1000); i16(r * ech * 10000); } }
  for (const [o, u, s, z] of F) { i16(o.x * ech * 1000); i16(o.y * ech * 1000); i16(o.z * ech * 1000); i16(z * ech * 1000); for (const v of [u, s]) for (const a of ['x', 'y', 'z']) i8(v[a] * 127); }
  console.log(k, 'branches', B.length, 'feuilles', F.length, 'rayon', info[k].r, 'tronc', (() => { const w = 0; return (Math.hypot(V[0] , V[2]) * ech).toFixed(2); })());
}
const z = zlib.gzipSync(Buffer.concat(bin), { level: 9 }); fs.writeFileSync('build/arbres.bin.gz', z); fs.writeFileSync('build/arbres.json', JSON.stringify(info)); console.log('octets', pos, 'compressé', z.length);
