// Déplacements, collisions et rayons (visée, balles)
import { Ile, haut } from './ile.js';

// hauteur du sol ou de la construction sous un point; seules les surfaces plus basses que yMax comptent
Ile.solY = (x, z, yMax = 99) => sous(x, z, yMax, 0, .05);
// escaliers : la hauteur dépend de l'avancée
export function hautPente(b, x, z) { const k = b.pente === 0 ? (b.z1 - z) / (b.z1 - b.z0) : b.pente === 1 ? (b.x1 - x) / (b.x1 - b.x0) : b.pente === 2 ? (z - b.z0) / (b.z1 - b.z0) : (x - b.x0) / (b.x1 - b.x0); return b.y0 + (b.y1 - b.y0) * Math.max(0, Math.min(1, Math.ceil(k * 8) / 8)); }

// surface sous un corps : terrain, planchers et escaliers, si on peut y monter (marche)
export function sous(x, z, y, marche, r = .2) {
  let s = haut(x, z); Ile.mursPres(x, z, r, b => { if (b.passe || x < b.x0 - r || x > b.x1 + r || z < b.z0 - r || z > b.z1 + r) return; if (b.escalier !== undefined) { const h = hautPente({ ...b, pente: b.escalier }, x, z); if (h <= y + marche && h > s) s = h; } else if (b.y1 <= y + marche && b.y1 > s) s = b.y1; }); return s;
}
export function plafond(x, z, y, h, r = .25) { let p = 1e9; Ile.mursPres(x, z, r, b => { if (b.passe || b.escalier !== undefined || b.y0 < y + h * .6 || x < b.x0 - r || x > b.x1 + r || z < b.z0 - r || z > b.z1 + r) return; p = Math.min(p, b.y0); }); return p; }

const PENTE = .82; // plus raide que ça, on ne grimpe pas
// déplace e (x, y, z) de dx, dz sans traverser les murs, les arbres ni les falaises. Renvoie le mur touché.
export function bouge(e, dx, dz, r, h, marche) {
  let touche = null; e.bute = 0; const pas = Math.max(1, Math.ceil(Math.hypot(dx, dz) / .3)); dx /= pas; dz /= pas;
  for (let q = 0; q < pas; q++) {
    // les falaises arrêtent chaque axe séparément : on glisse le long
    { const y0 = haut(e.x, e.z), air = e.y > y0 + .5, ok = (x, z, sx, sz) => haut(x + sx * r * .6, z + sz * r * .6) - e.y <= marche && (air || haut(x + sx * .5, z + sz * .5) - y0 <= PENTE); if (ok(e.x + dx, e.z, Math.sign(dx), 0)) e.x += dx; else e.bute = 1; if (ok(e.x, e.z + dz, 0, Math.sign(dz))) e.z += dz; else e.bute = 1; }
    Ile.mursPres(e.x, e.z, r, b => {
      if (b.passe || b.ouvert || b.escalier !== undefined || b.y1 <= e.y + marche || b.y0 >= e.y + h) return; const px = Math.max(b.x0, Math.min(b.x1, e.x)), pz = Math.max(b.z0, Math.min(b.z1, e.z)), ex = e.x - px, ez = e.z - pz, d2 = ex * ex + ez * ez; if (d2 >= r * r) return; touche = b;
      if (d2 > 1e-8) { const d = Math.sqrt(d2), k = (r - d) / d; e.x += ex * k; e.z += ez * k; } else { const l = [e.x - b.x0 + r, b.x1 - e.x + r, e.z - b.z0 + r, b.z1 - e.z + r], m = Math.min(...l), i = l.indexOf(m); if (i === 0) e.x -= m; else if (i === 1) e.x += m; else if (i === 2) e.z -= m; else e.z += m; }
    });
    Ile.autour(e.x, e.z, 2.6, o => { if (o.mort || !o.r || o.y + o.h < e.y + marche * .8) return; const ex = e.x - o.x, ez = e.z - o.z, R = r + o.r, d2 = ex * ex + ez * ez; if (d2 >= R * R || d2 < 1e-6) return; const d = Math.sqrt(d2), k = (R - d) / d; e.x += ex * k; e.z += ez * k; e.bute = 2; });
  }
  return touche;
}

// --- rayons --- o origine, d direction normée
export function rayBoite(o, d, b) { let t0 = 0, t1 = 1e9; for (const [k, a, c] of [['x', b.x0, b.x1], ['y', b.y0, b.y1], ['z', b.z0, b.z1]]) { if (Math.abs(d[k]) < 1e-9) { if (o[k] < a || o[k] > c) return -1; continue; } let u = (a - o[k]) / d[k], v = (c - o[k]) / d[k]; if (u > v) [u, v] = [v, u]; t0 = Math.max(t0, u); t1 = Math.min(t1, v); if (t0 > t1) return -1; } return t0; }
// filtre qui voit aussi ce qu'on peut traverser : porte ouverte, pieux
export const TOUT = Object.assign(() => true, { passe: 1 }), PIECE = Object.assign(b => !!b.o, { passe: 1 }), OUVERTE = Object.assign(b => !!(b.battant && b.ouvert), { passe: 1 });
export function rayMurs(o, d, max, f = null) { let m = max, r = null; const pas = 2; const vus = new Set(); for (let t = 0; t < m + pas; t += pas) Ile.mursPres(o.x + d.x * t, o.z + d.z * t, 1.6, b => { if (vus.has(b) || b.passe && !f?.passe || f && !f(b)) return; vus.add(b); const L = b.trou && !f ? b.trou : [b]; for (const q of L) { const k = rayBoite(o, d, q); if (k >= 0 && k < m) { m = k; r = b; } } }); return r ? { t: m, b: r } : null; }
export function raySol(o, d, max) { const e = .35; let t = 0, av = 0; while (t < max) { const x = o.x + d.x * t, y = o.y + d.y * t, z = o.z + d.z * t; if (y < haut(x, z)) { let a = av, b = t; for (let i = 0; i < 6; i++) { const m = (a + b) / 2; if (o.y + d.y * m < haut(o.x + d.x * m, o.z + d.z * m)) b = m; else a = m; } return b; } av = t; t += e * (1 + t * .02); } return -1; }
export function rayNoeuds(o, d, max, marge = .12) { let m = max, r = null; const vus = new Set(); for (let t = 0; t < max + 4; t += 4) Ile.autour(o.x + d.x * t, o.z + d.z * t, 4.2, n => { if (n.mort || vus.has(n)) return; vus.add(n); const R = (n.r || .45) + marge, dx = n.x - o.x, dz = n.z - o.z, l = Math.hypot(d.x, d.z); if (l < 1e-4) { if (Math.hypot(dx, dz) < R) { const k = (n.y + n.h * .5 - o.y) / d.y; if (k > 0 && k < m) { m = k; r = n; } } return; } const u = (dx * d.x + dz * d.z) / (l * l), px = d.x * u - dx, pz = d.z * u - dz, c = Math.hypot(px, pz); if (c > R) return; const k = Math.max(0, u - Math.sqrt(R * R - c * c) / l); if (k > m) return; const y = o.y + d.y * k, y2 = o.y + d.y * (u + Math.sqrt(R * R - c * c) / l); if (Math.min(y, y2) > n.y + n.h || Math.max(y, y2) < n.y - .2) return; m = k; r = n; }); return r ? { t: m, n: r } : null; }
// touche un monstre ou un animal : corps en cylindre, tête en boule
export function rayEtre(o, d, e, max, marge = 0) { const h = e.d.h * (e.ech || 1), R = e.d.r * (e.ech || 1) + marge, bas = e.d.h < 1.3 || e.bete, tx = e.x + Math.sin(e.rot) * (bas ? R * 1.3 : .16 * h / 1.7), tz = e.z + Math.cos(e.rot) * (bas ? R * 1.3 : .16 * h / 1.7), ty = e.y + h * (bas ? .78 : .86), rt = (bas ? .2 : .17) * Math.max(1, h / 1.7) + marge * .5; let b = -1, tete = false; { const vx = tx - o.x, vy = ty - o.y, vz = tz - o.z, u = vx * d.x + vy * d.y + vz * d.z, q = vx * vx + vy * vy + vz * vz - u * u; if (u > 0 && q < rt * rt) { b = Math.max(0, u - Math.sqrt(rt * rt - q)); tete = true; } } const l = Math.hypot(d.x, d.z); if (l > 1e-4) { const dx = e.x - o.x, dz = e.z - o.z, u = (dx * d.x + dz * d.z) / (l * l), c = Math.hypot(d.x * u - dx, d.z * u - dz); if (c < R) { const s = Math.sqrt(R * R - c * c) / l, k = Math.max(0, u - s), y = o.y + d.y * k, y2 = o.y + d.y * (u + s); if (u + s > 0 && Math.max(y, y2) > e.y && Math.min(y, y2) < e.y + h * .95 && (b < 0 || k < b - .25)) { b = k; tete = false; } } } return b >= 0 && b <= max ? { t: b, tete } : null; }
