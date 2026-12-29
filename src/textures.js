// Les matières du jeu : de vraies photos (couleur + relief), rangées dans deux textures à étages, une seule matière pour tout le monde
import * as THREE from 'three';
import { MAT, FEU } from '../build/mat/liste.js';

export const T = 512, NOMS = Object.keys(MAT), COUCHE = Object.fromEntries(NOMS.map((n, i) => [n, i]));
// brillance de chaque matière (0 mat, 1 miroir)
const BRI = { metal: .5, acier: .72, tole: .42, rouille: .16, cuir: .34, verre: .95, peinture: .36, platre: .06, pierre: .14, roche: .16, rocher: .14, falaise: .14, planche: .13, planche2: .16, baie: .6, chair: .55, peau: .3, main: .3, os: .28, noir: .3, neige: .3, champi: .45, infecte: .5, terre: .07, litiere: .12, feuille: .28, feuille2: .22, sable: .05, minerai: .4, soufre: .35, brique: .1, toit: .12, ecorce: .08, ecorcepin: .08, ecorcechene: .1, herbe: .1, blanc: .2, papier: .08, plume: .2, plastique: .5 };
const decode = (u8, type = 'image/webp') => createImageBitmap(new Blob([u8], { type }), { premultiplyAlpha: 'none', colorSpaceConversion: 'none' });
const toile = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return [c, c.getContext('2d', { willReadFrequently: true })]; };

function etage(D, n, coul) { const t = new THREE.DataArrayTexture(D, T, T, n); t.format = THREE.RGBAFormat; if (coul) t.colorSpace = THREE.SRGBColorSpace; t.wrapS = t.wrapT = THREE.RepeatWrapping; t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true; t.anisotropy = 8; t.needsUpdate = true; t.onUpdate = () => { t.image.data = null; t.onUpdate = null; }; return t; }

export const Textures = {
  // lit les images; suit(k) donne l'avancement de 0 à 1
  async charge(suit = () => {}) {
    const N = NOMS.length, P = T * T, C = new Uint8Array(P * 4 * N), R = new Uint8Array(P * 4 * N), [, x] = toile(T * 2, T), H = new Float32Array(P); let fait = 0;
    const une = async (nom, i) => {
      const { c, h, k, a } = MAT[nom], [ic, ih] = await Promise.all([decode(c), decode(h)]); x.clearRect(0, 0, T * 2, T); x.drawImage(ic, 0, 0, T, T); x.drawImage(ih, T, 0, T, T); ic.close?.(); ih.close?.(); const d = x.getImageData(0, 0, T * 2, T).data, o = i * P * 4, br = (BRI[nom] ?? (a ? nom[0] === 'h' ? .3 : nom === 'c_yeux' ? .7 : nom === 'c_divers' ? .24 : .03 : 0)) * 255, f = k * 3.1 / 255;
      for (let j = 0, p = 0; j < T; j++) for (let q = 0; q < T; q++, p++) { const s = (j * T * 2 + q) * 4; C[o + p * 4] = d[s]; C[o + p * 4 + 1] = d[s + 1]; C[o + p * 4 + 2] = d[s + 2]; H[p] = d[s + T * 4 + 1]; }
      for (let j = 0, p = 0; j < T; j++) { const jh = ((j + T - 1) % T) * T, jb = ((j + 1) % T) * T, jl = j * T, j3 = ((j + T - 4) % T) * T, j4 = ((j + 4) % T) * T; for (let q = 0; q < T; q++, p++) { const g = (q + T - 1) % T, e = (q + 1) % T, nx = (H[jl + g] - H[jl + e]) * f, ny = (H[jh + q] - H[jb + q]) * f, l = 1 / Math.sqrt(nx * nx + ny * ny + 1), h0 = H[p], cav = h0 - (H[j3 + q] + H[j4 + q] + H[jl + (q + 4) % T] + H[jl + (q + T - 4) % T]) * .25, m = p * 4 + o; R[m] = 127.5 + nx * l * 127; R[m + 1] = 127.5 + ny * l * 127; R[m + 2] = Math.max(0, Math.min(255, 190 + cav * k * 1.3)); R[m + 3] = h0; C[m + 3] = br * (.55 + h0 / 255 * .6); } } suit(++fait / N);
    };
    for (let i = 0; i < N; i += 6) await Promise.all(NOMS.slice(i, i + 6).map((n, k) => une(n, i + k)));
    // images à trous : rameaux, herbes, fleurs
    this.decoupes = {}; await Promise.all(Object.keys(FEU).map(async n => { const b = await createImageBitmap(new Blob([FEU[n]], { type: 'image/webp' }), { premultiplyAlpha: 'none', colorSpaceConversion: 'none', imageOrientation: 'flipY' }), t = this.decoupes[n] = new THREE.Texture(b); t.flipY = false; t.premultiplyAlpha = false; t.colorSpace = THREE.SRGBColorSpace; t.generateMipmaps = true; t.minFilter = THREE.LinearMipmapLinearFilter; t.anisotropy = 8; t.userData.n = b.width; t.needsUpdate = true; }));
    this.coul = etage(C, N, true); this.rel = etage(R, N, false);
  }
};
