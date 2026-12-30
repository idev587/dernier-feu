// node decime.mjs entree.bin sortie.bin cible erreur   — garde les coutures des images (positions, normales, uv)
import { MeshoptSimplifier as S } from 'meshoptimizer';
import fs from 'fs';
await S.ready;
const [,, ent, sor, cible, err] = process.argv;
const b = fs.readFileSync(ent); const nv = b.readUInt32LE(0), ni = b.readUInt32LE(4);
const v = new Float32Array(b.buffer.slice(b.byteOffset + 8, b.byteOffset + 8 + nv * 32)); const idx = new Uint32Array(b.buffer.slice(b.byteOffset + 8 + nv * 32, b.byteOffset + 8 + nv * 32 + ni * 4));
const pos = new Float32Array(nv * 3), att = new Float32Array(nv * 5);
for (let i = 0; i < nv; i++) { for (let k = 0; k < 3; k++) { pos[i * 3 + k] = v[i * 8 + k]; att[i * 5 + k] = v[i * 8 + 3 + k]; } att[i * 5 + 3] = v[i * 8 + 6]; att[i * 5 + 4] = v[i * 8 + 7]; }
let r = idx; const but = Math.floor(+cible) * 3;
if (ni > but) { [r] = S.simplifyWithAttributes(idx, pos, 3, att, 5, [.4, .4, .4, .8, .8], null, but, +err, []);
  if (r.length > but * 1.6) { [r] = S.simplifySloppy(r, pos, 3, null, but, +err * 3); } }
const m = new Map(), n = []; const o = new Uint32Array(r.length); for (let i = 0; i < r.length; i++) { let q = m.get(r[i]); if (q === undefined) { q = n.length; m.set(r[i], q); n.push(r[i]); } o[i] = q; }
const s = Buffer.alloc(8 + n.length * 32 + o.length * 4); s.writeUInt32LE(n.length, 0); s.writeUInt32LE(o.length, 4);
n.forEach((q, i) => { for (let k = 0; k < 8; k++) s.writeFloatLE(v[q * 8 + k], 8 + i * 32 + k * 4); }); o.forEach((q, i) => s.writeUInt32LE(q, 8 + n.length * 32 + i * 4)); fs.writeFileSync(sor, s); console.log(ni / 3, '->', o.length / 3);
