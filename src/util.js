// Petites fonctions de maths utilisées partout
export const TAU = Math.PI * 2;
export const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
export const lerp = (a, b, t) => a + (b - a) * t;
export const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
export const damp = (a, b, k, dt) => lerp(a, b, 1 - Math.exp(-k * dt));
export const rand = (a = 1, b) => b === undefined ? Math.random() * a : a + Math.random() * (b - a);
export const randi = (a, b) => Math.floor(rand(a, b + 1));
export const pick = (L) => L[Math.floor(Math.random() * L.length)];
export const chance = (p) => Math.random() < p;
export const dist2 = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
export const angle = (a) => { a %= TAU; return a > Math.PI ? a - TAU : a < -Math.PI ? a + TAU : a; };
export const versAngle = (a, b, max) => a + clamp(angle(b - a), -max, max);
export const fmt = (n) => Math.round(n).toLocaleString('fr-CA');

// hasard répétable : la même graine donne toujours la même île
export function graine(s) {
  return () => { s |= 0; s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
}
const H = (x, z) => { let h = Math.imul(x | 0, 374761393) + Math.imul(z | 0, 668265263) | 0; h = Math.imul(h ^ h >>> 13, 1274126177); return ((h ^ h >>> 16) >>> 0) / 4294967296; };
export const hash = H;
export function bruit(x, z) {
  const i = Math.floor(x), j = Math.floor(z), f = x - i, g = z - j, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g);
  return lerp(lerp(H(i, j), H(i + 1, j), u), lerp(H(i, j + 1), H(i + 1, j + 1), u), v);
}
export function fbm(x, z, n = 4) { let a = .5, s = 0, t = 0; for (let i = 0; i < n; i++) { s += bruit(x, z) * a; t += a; a *= .5; x = x * 2.03 + 17.1; z = z * 2.03 - 9.7; } return s / t; }

// couleur « #rrggbb » → [r, g, b] entre 0 et 1, sans conversion
export const hex = (h) => { const n = parseInt(h.slice(1), 16); return [(n >> 16) / 255, (n >> 8 & 255) / 255, (n & 255) / 255]; };
export const mixe = (a, b, t) => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
