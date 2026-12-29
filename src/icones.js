// Les icônes sont de vraies photos des modèles du jeu
import * as THREE from 'three';
import { Rendu, maille } from './rendu.js';
import { Ile } from './ile.js';
import { OUTILS, RESSOURCES, CONSTR } from './objets.js';
import { RECETTES, OBJETS, PIECES } from './donnees.js';

const T = 160, S = 80; export const ICO = {};
export function faitIcones() {
  const r = Rendu.r, rt = new THREE.WebGLRenderTarget(T, T, { samples: 4 }), sc = new THREE.Scene(), cam = new THREE.OrthographicCamera(-1, 1, 1, -1, .01, 50), px = new Uint8Array(T * T * 4), c = document.createElement('canvas'), d = document.createElement('canvas'); c.width = c.height = T; d.width = d.height = S; const g = c.getContext('2d'), h = d.getContext('2d'), im = g.createImageData(T, T), sol = new THREE.DirectionalLight('#fff1dc', 3.4), hem = new THREE.HemisphereLight('#dcecff', '#b09a80', 2.3); sol.position.set(2.4, 4, 3); sc.add(sol, hem); const ombre = r.shadowMap.enabled; r.shadowMap.enabled = false;
  const L = []; for (const k in OBJETS) if (OUTILS[k] || RESSOURCES[k]) L.push([k, (RESSOURCES[k] || OUTILS[k])(), !!OUTILS[k] && !RESSOURCES[k]]); for (const k in PIECES) L.push(['p_' + k, CONSTR[k](0), false, 1]);
  for (const [k, b, outil, bat] of L) {
    if (!b.fin) continue; let geo; try { geo = b.fin(); } catch { continue; } if (!geo.attributes.position?.count) continue; const m = maille(geo, Ile.mat, false), p = new THREE.Group(); p.add(m); sc.add(p); geo.computeBoundingBox(); const feu = OBJETS[k]?.arme === 'feu'; if (outil) { if (feu) { p.rotation.set(0, Math.PI / 2, 0); m.position.set(0, 0, 0); p.rotation.set(.05, Math.PI / 2 + .25, 0); const q = new THREE.Group(); q.add(p); q.rotation.z = .42; sc.add(q); } else { const q = new THREE.Group(); p.rotation.y = -1.25; q.add(p); q.rotation.z = -.72; sc.add(q); } } else p.rotation.set(0, bat ? -.62 : -.7, 0);
    const racine = p.parent === sc ? p : p.parent; racine.updateMatrixWorld(true); cam.position.set(0, bat ? 5 : outil ? .8 : 5.4, 10).multiplyScalar(1.2); cam.lookAt(0, 0, 0); cam.updateMatrixWorld(true); const V = new THREE.Vector3(), A = geo.attributes.position; let x0 = 9e9, x1 = -9e9, y0 = 9e9, y1 = -9e9; for (let i = 0; i < A.count; i += 2) { V.fromBufferAttribute(A, i).applyMatrix4(m.matrixWorld).applyMatrix4(cam.matrixWorldInverse); x0 = Math.min(x0, V.x); x1 = Math.max(x1, V.x); y0 = Math.min(y0, V.y); y1 = Math.max(y1, V.y); }
    const cx = (x0 + x1) / 2, cy = (y0 + y1) / 2, w = Math.max(x1 - x0, y1 - y0) / 2 * 1.08; Object.assign(cam, { left: cx - w, right: cx + w, top: cy + w, bottom: cy - w }); cam.updateProjectionMatrix(); r.setRenderTarget(rt); r.setClearColor(0, 0); r.clear(); r.render(sc, cam); r.readRenderTargetPixels(rt, 0, 0, T, T, px);
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) { const a = ((T - 1 - y) * T + x) * 4, q = (y * T + x) * 4, al = px[a + 3] / 255 || 1; for (let i = 0; i < 3; i++) { const v = Math.min(1, px[a + i] / 255 / al * .92); im.data[q + i] = 255 * (v <= .0031308 ? v * 12.92 : 1.055 * Math.pow(v, 1 / 2.4) - .055); } im.data[q + 3] = px[a + 3]; } g.putImageData(im, 0, 0); h.clearRect(0, 0, S, S); h.imageSmoothingQuality = 'high'; h.drawImage(c, 0, 0, S, S); ICO[k] = d.toDataURL('image/png'); racine.removeFromParent(); geo.dispose();
  }
  r.shadowMap.enabled = ombre; r.setRenderTarget(null); rt.dispose();
}
